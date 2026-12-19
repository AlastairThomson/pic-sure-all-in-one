# 4. Query engine: replacing HPDS

PIC-SURE's HPDS exists because phenotype and genotype had to be queried together interactively and
no general-purpose row-store did that well enough. With genotype out of scope, the problem
separates into three workloads that well-understood techniques handle at 250 million lives:

| Workload | Question | Technique |
|---|---|---|
| **Count** | How many participants satisfy these criteria, per source and consent group, and how are variables distributed among them? | Set algebra on compressed bitmaps |
| **Extract** | For this set of participants, give me these variables | Columnar scans with predicate and projection pushdown |
| **Deliver** | Stream a stored result, filtered by who is asking now | Row-group pruning plus a per-row membership test |

None of the three requires a custom database. All three must be numbers that an engine can be
tested against, so the sizing below is stated as estimates and Phase 0 measures them.

## 4.1 Identity space

- Every participant record gets a **participant ordinal** (`pord`): an unsigned 32-bit integer,
  dense, stable across data releases, never reused.
- Ordinals are allocated in extents per consent group where possible, so a consent group is close
  to a contiguous range and compresses to a few runs. Consent groups, not access pathways,
  partition participants: two pathways can offer the same people.
- A **shard** is 2²⁰ consecutive ordinals. Three hundred million participant records — 250
  million EHR lives and 50 million study participants — occupy 287 shards. Every
  index and fact file is organized by shard, so every operation parallelizes by shard and results
  combine by addition or concatenation.
- Source identifiers live in a separate, more tightly controlled identity map that is joined only
  when a snapshot is written.

## 4.2 Bitmap index

For each data release and shard there is an immutable **index segment** holding Roaring bitmaps:

| Bitmap | Key | Contents |
|---|---|---|
| Category | (concept, value) | Participants with at least one observation of that value |
| Presence | concept | Participants with any value |
| Numeric bucket | (concept, bucket) | Participants with at least one value in the bucket; 64 quantile buckets by default |
| Consent group | consent group | Participants in the group |
| Hierarchy roll-up | ancestor concept | Union over descendants, precomputed for frequently used ancestors |

The **revocation overlay** is the only mutable part. It is small, held in PostgreSQL and in memory
on every query and delivery node, and versioned by the governance epoch:

- `revoked` — participants withdrawn, opted out or superseded;
- `reassigned` — participant → new consent group;
- source and consent-group status — active or suspended.

Which entries are in force follows each consent group's declared withdrawal effect
([§5.3.5](05-governance-and-security.md#535-staying-current)): by default a withdrawal is in
force the moment it is recorded.

Every answer is computed as

```
result = plan(criteria)  AND  union(consent groups in scope, after reassignment)  AND NOT  revoked
```

so a withdrawal affects counts, new cohorts and stored snapshots without rebuilding anything.
"In scope" means: for an authorized caller, the consent groups their valid authorizations cover;
for an open-plane query, every consent group of a source whose profile permits feasibility
counts, with a second result restricted to the groups compatible with the stated project.

**Numeric ranges.** Buckets fully inside the range are OR-ed. The two edge buckets are refined by
reading that concept's value column for the edge candidates only. The answer is exact, and the
scan touches a small fraction of one column.

**Derived-value predicates** ("maximum A1C ≥ 6.5", "last LDL < 100") use a bit-sliced index over
the derived value, built on demand for concepts where they are popular.

**Sums and quantiles over a member set.** A bit-sliced index also yields the exact sum, and by
binary search any quantile, of a variable over an arbitrary set of participants in a few dozen
bitmap operations. That is how the mean and median of a variable *within a cohort* stay
interactive on both tiers without scanning values. Statistics use one value per participant (the
most recent unless stated), so each participant counts once.

**Temporal and same-observation predicates** cannot be answered from participant-level bitmaps.
They run in two phases: the non-temporal part produces a candidate bitmap; the event tables for
the concepts involved are then scanned for candidates only, and the temporal relation is evaluated
per participant in a streaming merge. This is why they carry a looser latency target.

## 4.3 Fact store

Facts are Parquet files in object storage, registered as Apache Iceberg tables so that a data
release is an atomic table snapshot and curators can read the same data with Spark or Trino.

| Model profile | Physical design |
|---|---|
| `tabular` (study data) | Observation tables by value kind — numeric, categorical, date, text, file link — partitioned by shard, sorted by (concept, `pord`, time). One concept's values for one shard are contiguous |
| `omop-5.4` (all EHR data) | Native CDM tables, partitioned by shard, sorted by (domain concept, person `pord`, date). Laboratory results are `measurement` rows. Vocabulary tables unpartitioned |
| Imaging | Study-level records in the OHDSI medical-imaging extension tables, in the same layout, each holding a DRS link to the images. Pixel data stays in the steward's image store |

FHIR is not a storage format here. FHIR resources are rendered from the OMOP tables at delivery
([§3.6](03-domain-model-and-api.md#36-fhir-representation)), so one stored snapshot serves FHIR
and tabular clients alike.

Parquet page indexes and row-group statistics on concept and `pord` mean that reading *V*
variables for a cohort costs roughly the size of those *V* variables, not the size of the dataset.
That is the property HPDS provides, obtained from a standard format.

## 4.4 Query execution

1. Parse and canonicalize CDL; validate concepts against the pinned release.
2. Split into a bitmap plan and, if needed, an event plan.
3. Order operands by estimated cardinality; evaluate smallest first; short-circuit empty shards.
4. Fan out by shard across query workers; each returns per-consent-group cardinalities, or a
   bitmap when members are needed.
5. Apply the scope and the overlay; aggregate per source.
6. On the open plane, release each figure per source under that source's count-release rule and
   the platform disclosure policy, after the overlap control below. A total across sources is the
   sum of the released figures.

Breakdowns intersect the result with each consent-group bitmap. Distributions intersect it with each
category or bucket bitmap. Means and medians come from bit-sliced indexes where they exist and
are otherwise computed asynchronously from the fact store.

**Variable profiles** are not queries. They are computed once per data release, in batch, checked
against the disclosure floor, and stored as public catalog metadata. Serving a profile touches no
participant-level data.

**Feasibility log and overlap control.** Every open-plane query is logged as a feasibility query:
canonical criteria, source, time, the released figure, and the cardinality and a fingerprint of
its result set. Before a new count is released, the log is searched for earlier answers on the
same source whose cardinality is within 10 of the new one; for those few candidates the exact set
difference is computed. If it is a non-empty group of 10 or fewer, the new count is withheld.
Indexing the log by cardinality keeps the check to a handful of bitmap operations. The log is
kept per identity for signed-in callers and per source for all anonymous callers together.

**Open-tier load.** Anonymous cohort building multiplies query volume and removes the natural
limit of an approved user base. Three measures keep it from starving approved users: results are
cached by canonical query, so popular queries cost nothing; open and authorized queries run in
separate worker pools with separate admission limits; and temporal queries from anonymous
clients are queued with a per-client concurrency of one.

## 4.5 Snapshot extraction

Input: the frozen member bitmap, the requested tables and variables, the obligations in force.

- One task per shard, idempotent and retryable. A task reads the row groups for the requested
  concepts, filters by the member bitmap, pivots or merges by `pord` according to the output
  shape, applies obligations (date shift, age cap, pseudonymous identifiers), and writes Parquet.
- Output is sorted by (consent group, `pord`) with modest row groups, so delivery can skip whole
  row groups for consent groups outside the caller's scope.
- Every participant-scoped row carries hidden `_pord` and `_cg` (consent group) columns. The
  pathway a snapshot was created under is a property of the snapshot.
- The manifest — schema, keys, per-consent-group row counts, digests, release, CDL, pathway,
  authorization, obligations, accumulated acknowledgments —
  is written last. A snapshot is `ready` only when the manifest exists.
- Each snapshot is encrypted under its own data key. Destroying the key purges the snapshot.

Wide results beyond a configurable column limit (2,000 by default) are rejected with advice to use
the long or relational shape.

## 4.6 Delivery with the live filter

For each page:

1. Look up, at the current governance epoch (cached per epoch), the valid and unsuspended
   authorizations that name the caller, permit provisioning and list the caller's attested
   environment. With none, refuse.
2. Intersect their consent groups with those present in the snapshot; select row groups by `_cg`.
3. Stream rows, dropping any whose `pord` has a withdrawal in force and any whose reassigned
   consent group is out of scope.
4. Encode as FHIR resources (rendered from the OMOP columns through the mapping), Data Connect
   JSON, NDJSON, CSV, Arrow or Parquet; set the governance headers.

FHIR bulk-export outputs are streams from this same path, one per resource type and row-group
range, so large exports parallelize. A bulk Parquet export is produced into a short-lived,
single-use object bound to the epoch. Stored snapshot files are never exposed by direct link
(invariant I8).

Purging revoked participants from stored snapshots is a background rewrite with a steward-set
deadline. Logical exclusion is immediate; physical removal follows.

## 4.7 Sizing estimates

Assumptions: 250 million EHR lives with 500 billion clinical events (about 2,000 per life) and
2.5 billion imaging-study records; 50 million study participants with 100 billion observation
facts; 287 shards. All figures are estimates to be measured in Phase 0, and the per-life
assumptions matter more than any other input.

| Quantity | Estimate | Reasoning |
|---|---|---|
| One dense shard bitmap | 128 KiB | 2²⁰ bits |
| One dense bitmap, all participants | ≈ 38 MB | 300 million bits |
| Bitmap algebra for a 10-criterion count | ≈ 50 ms of CPU, warm | 287 shards × 10 operands × 16 containers, about a microsecond each; spread across cores |
| Bitmap index on disk | 100–300 GB | About 600 (participant, concept or bucket) memberships per life at ≤ 16 bits each; dense sets cost 1 bit |
| Fact store, OMOP events | 6–10 TB | 500 billion rows at 12–20 bytes |
| Fact store, study data | 200–400 GB | 2–4 bytes per sorted, dictionary-encoded fact |
| Imaging-study records | 100–150 GB | 2.5 billion rows at 40–60 bytes; images themselves are external |
| Variable profiles | Gigabytes at most | A few kilobytes per (dataset, variable) |
| Reading one laboratory concept for every life | Under a core-minute of decode | About 1 billion rows, 15 GB, at several hundred MB per core-second |
| FHIR rendering | Up to a few hundred thousand resources per core-second | Bounded by JSON serialization of resources of roughly 0.5–1 KB |
| Table delivery as JSON | Hundreds of thousands of rows per core-second | Bounded by serialization |

Total curated storage is on the order of 10 TB plus the image store. That is an ordinary size for
object storage, on premises or in a cloud.

Count latency is dominated by fetching index segments, not by computing on them. Query workers
keep segment footers in memory, hold hot segments on local NVMe, and pre-warm the most used
concepts when a release is published. At this scale query workers are assigned ranges of shards,
so each holds only its share of the index locally.

The workload most at risk is the **temporal count**: an index-event query over a common
laboratory concept can touch a billion event rows. A first-occurrence index per
(participant, concept) removes the scan for the most common pattern — "first diagnosis of X" —
and the remainder runs in two phases with progress reporting. Its target is accordingly looser.

## 4.8 Engine options

Every option meets the scale requirement. They differ in how much is built versus operated.

| | **E1 — Embedded Rust lakehouse** | **E2 — Clustered OLAP database** | **E3 — Warehouse pushdown** |
|---|---|---|---|
| Parts | Apache DataFusion, Arrow, Parquet, Iceberg, Roaring bitmaps, inside the Rust services | ClickHouse, or StarRocks / Apache Doris | BigQuery, Snowflake, Databricks SQL, Redshift, Fabric, Athena or Trino |
| Counts | Index segments described above | Bitmap aggregate states in aggregating tables; bitmap functions in SQL | SQL over clustered tables, plus the platform's bitmap or approximate functions; materialized roll-ups |
| Extraction | DataFusion over Parquet | SQL filtered by bitmap membership | SQL to export |
| State to operate | Object storage only; workers are stateless | A stateful database cluster | None of your own |
| Fits | Any of the three architectures; default | Sites that already run the database | Sites whose data already lives in the warehouse |
| Strengths | All Rust; exact fit to the governance model; cheapest to run; same on premises and in every cloud | Mature, fast, little engine code to write | No data movement; elastic |
| Weaknesses | Most engine code to write and tune | Second system to secure and patch; another query dialect | Interactive counts depend on vendor latency and cost per query; behavior varies by vendor |
| Overlay | Native | Applied by the service as a bitmap parameter | Applied by the service as a join or parameter |

**Recommendation.** Build E1 as the reference engine behind a `QueryEngine` trait, and keep E2 and
E3 as adapters. Decide after the Phase 0 bake-off, which runs E1 and ClickHouse against the same
OMOP-shaped synthetic data and the service-level targets in [§1.6](01-shape-and-requirements.md#16-scale-envelope-and-service-level-targets),
at 50 million lives with a measured scaling curve to 250 million.

**Considered and rejected as the fact store:** PostgreSQL, alone or with columnar and bitmap
extensions. It remains the right home for metadata, grants and the overlay. DuckDB is used as an
independent oracle in tests rather than in production, because it is not Rust.

**Correctness strategy.** The bitmap engine is tested differentially: for generated datasets and
generated CDL, its answers must equal those of a naive SQL evaluation in an independent engine.

## 4.9 Extension seams

- **Genomic filters.** A `CriterionProvider` trait lets an external variant store answer a
  criterion with a participant bitmap. The rest of the pipeline is unchanged.
- **Files.** Imaging and sequence files are referenced by DRS URI and never copied into snapshots.
- **Privacy-preserving linkage.** A linked-person identifier, when supplied, enables distinct-person
  counts across datasets.
