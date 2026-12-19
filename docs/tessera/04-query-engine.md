# 4. Query engine: replacing HPDS

PIC-SURE's HPDS exists because phenotype and genotype had to be queried together interactively and
no general-purpose row-store did that well enough. With genotype out of scope, the problem
separates into three workloads that well-understood techniques handle at tens of millions of
participants:

| Workload | Question | Technique |
|---|---|---|
| **Count** | How many participants satisfy these criteria, per dataset and access unit? | Set algebra on compressed bitmaps |
| **Extract** | For this set of participants, give me these variables | Columnar scans with predicate and projection pushdown |
| **Deliver** | Stream a stored result, filtered by who is asking now | Row-group pruning plus a per-row membership test |

None of the three requires a custom database. All three must be numbers that an engine can be
tested against, so the sizing below is stated as estimates and Phase 0 measures them.

## 4.1 Identity space

- Every participant record gets a **participant ordinal** (`pord`): an unsigned 32-bit integer,
  dense, stable across data releases, never reused.
- Ordinals are allocated in extents per access unit where possible, so an access unit is close to
  a contiguous range and compresses to a few runs.
- A **shard** is 2²⁰ consecutive ordinals. Fifty million participants occupy 48 shards. Every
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
| Access unit | access unit | Participants in the unit |
| Hierarchy roll-up | ancestor concept | Union over descendants, precomputed for frequently used ancestors |

The **revocation overlay** is the only mutable part. It is small, held in PostgreSQL and in memory
on every query and delivery node, and versioned by the governance epoch:

- `revoked` — participants withdrawn, opted out or superseded;
- `reassigned` — participant → new access unit, for consent-group changes;
- access-unit status — active or suspended.

Every answer is computed as

```
result = plan(criteria)  AND  union(entitled access units, after reassignment)  AND NOT  revoked
```

so a withdrawal affects counts, new cohorts and stored snapshots without rebuilding anything.

**Numeric ranges.** Buckets fully inside the range are OR-ed. The two edge buckets are refined by
reading that concept's value column for the edge candidates only. The answer is exact, and the
scan touches a small fraction of one column.

**Derived-value predicates** ("maximum A1C ≥ 6.5", "last LDL < 100") use a bit-sliced index over
the derived value, built on demand for concepts where they are popular.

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
| `omop-5.4` | Native CDM tables, partitioned by shard, sorted by (domain concept, person `pord`, date). Vocabulary tables unpartitioned |
| `fhir-r4` | Resources flattened through SQL-on-FHIR view definitions into the same layout; original resources kept for FHIR output |

Parquet page indexes and row-group statistics on concept and `pord` mean that reading *V*
variables for a cohort costs roughly the size of those *V* variables, not the size of the dataset.
That is the property HPDS provides, obtained from a standard format.

## 4.4 Query execution

1. Parse and canonicalize CDL; validate concepts against the pinned release.
2. Split into a bitmap plan and, if needed, an event plan.
3. Order operands by estimated cardinality; evaluate smallest first; short-circuit empty shards.
4. Fan out by shard across query workers; each returns per-access-unit cardinalities, or a bitmap
   when members are needed.
5. Apply entitlement and overlay; aggregate.
6. Apply the tier's disclosure policy to every number that leaves the service.

Breakdowns intersect the result with each access-unit bitmap. Distributions intersect it with each
category or bucket bitmap. Exact numeric statistics are computed asynchronously from the fact
store when requested.

## 4.5 Snapshot extraction

Input: the frozen member bitmap, the requested tables and variables, the obligations in force.

- One task per shard, idempotent and retryable. A task reads the row groups for the requested
  concepts, filters by the member bitmap, pivots or merges by `pord` according to the output
  shape, applies obligations (date shift, age cap, pseudonymous identifiers), and writes Parquet.
- Output is sorted by (access unit, `pord`) with modest row groups, so delivery can skip whole row
  groups for access units the caller lacks.
- Every participant-scoped row carries hidden `_pord` and `_au` columns.
- The manifest — schema, keys, per-access-unit row counts, digests, release, CDL, obligations —
  is written last. A snapshot is `ready` only when the manifest exists.
- Each snapshot is encrypted under its own data key. Destroying the key purges the snapshot.

Wide results beyond a configurable column limit (2,000 by default) are rejected with advice to use
the long or relational shape.

## 4.6 Delivery with the live filter

For each page:

1. Resolve the caller's entitlements at the current governance epoch (cached per epoch).
2. Intersect with the access units present in the snapshot; select row groups by `_au`.
3. Stream rows, dropping any whose `pord` is revoked and any whose reassigned access unit is not
   entitled.
4. Encode as Data Connect JSON, NDJSON, CSV, Arrow or Parquet; set the governance headers.

A bulk Parquet export is produced by the same path into a short-lived, single-use object bound to
the epoch. Stored snapshot files are never exposed by direct link (invariant I8).

Purging revoked participants from stored snapshots is a background rewrite with a steward-set
deadline. Logical exclusion is immediate; physical removal follows.

## 4.7 Sizing estimates

Assumptions: 50 million participants, 100 billion facts, 48 shards. To be measured in Phase 0.

| Quantity | Estimate | Reasoning |
|---|---|---|
| One dense shard bitmap | 128 KiB | 2²⁰ bits |
| One dense bitmap, all participants | ≈ 6 MB | 50 million bits |
| Bitmap algebra for a 10-criterion count | ≈ 10 ms of CPU, warm | 48 shards × 10 operands × 16 containers, about a microsecond each |
| Bitmap index on disk | tens of GB; ≤ 80 GB worst case | ≤ 16 bits per distinct (participant, concept, bucket) membership, assuming 40 billion memberships; dense sets cost 1 bit |
| Fact store, tabular | 200–400 GB | 2–4 bytes per sorted, dictionary-encoded fact |
| Fact store, OMOP events | 0.6–1 TB per 50 billion rows | 12–20 bytes per row |
| Extraction, 10 million participants × 100 variables | tens of core-seconds of decode | 1 billion cells at 20–50 million cells per core-second |
| JSON delivery | hundreds of thousands of rows per core-second | Bounded by serialization |

Count latency is therefore dominated by fetching index segments, not by computing on them. Query
workers keep segment footers in memory, hold hot segments on local NVMe, and pre-warm the most
used concepts when a release is published.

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
synthetic data and the service-level targets in [§1.6](01-shape-and-requirements.md#16-scale-envelope-and-service-level-targets).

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
