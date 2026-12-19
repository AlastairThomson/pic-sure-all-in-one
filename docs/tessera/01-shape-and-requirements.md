# 1. The shape and the requirements

"Tessera" is a placeholder codename for the system specified here. It reproduces the *shape* of
PIC-SURE — how a researcher moves from public discovery to a reusable, access-controlled cohort
data set — and none of its code, tools, or storage engine.

## 1.1 The shape

```mermaid
flowchart LR
  subgraph open["Open tier (no sign-in, aggregates only)"]
    A["Search datasets and variables"] --> P["Variable profiles: de-identified statistics"]
    P --> B["Build a cohort: counts and distributions"]
  end
  B --> C["Request access through the data steward"]
  C --> D["Entitlements arrive: passport visas, steward grants"]
  subgraph auth["Authorized tier (row-level, per access unit)"]
    D --> E["Open the same cohort: exact counts"]
    E --> F["Create cohort: frozen snapshot, UUID returned"]
  end
  F --> G["GetCohortData(UUID): FHIR or tables, from any language"]
  H["Consent withdrawn, access expired or revoked"] -. "applied on every retrieval" .-> G
```

1. **Discover (open).** Anyone can search every dataset's variables. Each variable has a
   **profile** of de-identified statistics: participants with a value, mean, median, counts per
   category, counts per range.
2. **Build (open).** Anyone can build a cohort with the full builder — groups, ranges, exclusions,
   concept sets, time windows — and see how many participants match, by dataset and consent group,
   and how variables are distributed within the cohort. Every number is an aggregate. No count of
   10 or fewer is ever revealed, and no row ever leaves the protected plane.
3. **Request (external).** The system never decides who gets access. It tells the researcher which
   datasets and consent groups matched and how the steward (program, NIH Institute or Center, data
   access committee) accepts requests.
4. **Become entitled.** Approval arrives as a machine-readable entitlement: a GA4GH Passport visa
   from a broker such as NIH RAS, a feed from the access committee, or a steward-entered grant.
5. **Refine (authorized).** Signed in, the researcher reopens the cohort built on the open tier.
   Counts are now exact and limited to the rows they are approved for. They pick only the
   variables needed.
6. **Create.** "Create cohort" freezes the result as a **snapshot**: one table, or several tables
   with declared relationships and file links. A UUID is returned immediately.
7. **Retrieve.** `GetCohortData(uuid)` returns the data with its data model. EHR cohorts are
   returned as **FHIR** by default and as GA4GH Data Connect tables on request; study data is
   returned as Data Connect tables. CSV, Arrow and Parquet are also available. The call is
   embedded in analysis scripts, so no one writes SQL to get their data.
8. **Stay current.** Every retrieval is filtered by the caller's entitlements *at that moment*.
   A withdrawn participant, an expired approval or a suspended dataset removes rows from the next
   response without anyone recreating the cohort.

**Today and target.** PIC-SURE today offers open search with counts, then approval, then row-level
cohort building. The target moves cohort building in front of approval: the open tier becomes a
complete, aggregate-only cohort builder, and authorization is needed only to see exact small
counts and to extract rows.

## 1.2 What carries over from PIC-SURE and what does not

| Carried over (shape) | Deliberately not carried over |
|---|---|
| Two tiers: open aggregate discovery, authorized row-level | HPDS and any other bespoke storage engine |
| Dictionary-driven search with facets | Genotype and variant querying in v1 (an extension seam is defined in [§4.9](04-query-engine.md#49-extension-seams)) |
| Open counts with small counts hidden | PIC-SURE code, Jenkins-driven installation, WildFly, PSAMA |
| Stewards own access decisions | A local access-approval workflow |
| Query → UUID → retrieve from a script | Results that ignore later consent or access changes |

Added beyond today's shape: cohort building on the open tier, de-identified variable profiles for
every dataset, and FHIR as the preferred form for EHR data.

## 1.3 People

| Persona | Needs |
|---|---|
| **Visitor / prospective investigator** | Find out whether data to answer a question exists, build and size a cohort without an account, and learn where to ask for access |
| **Approved investigator** | Build a cohort over approved data and obtain exactly the variables needed |
| **Analyst / collaborator** | Pull a cohort by UUID into Python, R, SAS, MATLAB, .NET or a mobile app |
| **Data steward / access committee** | Keep control: declare access rules, record withdrawals, see who used the data |
| **Study participant** (indirect) | Have a consent withdrawal or opt-out honored everywhere, promptly |
| **Data engineer / curator** | Load, validate, version and publish datasets and dictionaries |
| **Platform operator** | Deploy on premises or in any cloud, observe, scale, upgrade, recover |
| **Security and privacy officer** | Evidence that access is enforced and audited, and that tiers are isolated |
| **Tool developer** | Stable APIs and SDKs to embed discovery and retrieval in other tools |

## 1.4 Scope

**In scope**

- Open and authorized tiers, web UI and API. The open tier includes variable profiles and full
  cohort building, returning aggregates only.
- Two governance regimes: *consented research data* (participant-level consent groups, steward
  approval) and *real-world data* (EHR data under data use agreements, access tiers,
  de-identification obligations and opt-outs).
- **EHR data is stored in OMOP CDM**, with laboratory results as measurements and imaging as
  study-level records that link to image files.
- **EHR data is delivered as FHIR R4 by preference**, and as GA4GH Data Connect tables in OMOP
  structure on request. Both come from the same stored snapshot.
- Cohort definition, snapshot creation, retrieval, live entitlement enforcement.
- Ingest of tabular study data with dictionaries, and of OMOP CDM 5.4.
- Rust backend services; SDKs for Python, R, Rust, Kotlin, C#, and Swift; an embeddable UI kit.
- Three deployment architectures ([§6](06-architecture-options.md)).

**Out of scope for v1**

- Genomic variant search (seam only). Image pixel data is linked, never copied.
- Ingest of FHIR as a storage format. Sources that arrive as FHIR are converted to OMOP upstream.
- Adjudicating access requests; hosting analysis workspaces.
- Record linkage across datasets (the model supports a linked-person identifier if a steward
  supplies one).

## 1.5 Functional requirements

| ID | Requirement |
|---|---|
| FR-1 | Anonymous search of all dataset and variable metadata, with facets |
| FR-1a | A de-identified profile for every variable in every dataset: participants with a value, mean, median, counts per category, counts per range |
| FR-2 | Anonymous cohort building with the full criteria language, returning counts, breakdowns by dataset and consent group, and distributions within the cohort |
| FR-2a | No count of 10 or fewer, and no statistic over 10 or fewer participants, is revealed on the open tier, directly or by arithmetic on other published figures |
| FR-2c | Every interactive count on the open tier above the floor is perturbed. The floor and the perturbation are platform minimums that no steward or operator setting can weaken |
| FR-2b | A cohort built on the open tier can be reopened unchanged in the authorized tier |
| FR-3 | Per-dataset access instructions and an exportable request packet |
| FR-4 | Federated sign-in (OIDC); entitlements resolved from external sources; nothing approved locally |
| FR-5 | Exact counts, breakdowns and distributions over the caller's entitled rows |
| FR-6 | Cohort definitions as versioned, portable JSON documents (CDL) |
| FR-7 | Asynchronous snapshot creation returning a UUID; frozen, pinned to a data release |
| FR-8 | Retrieval by UUID as FHIR R4 (default for EHR data: paged bundles and bulk export), GA4GH Data Connect JSON, CSV, NDJSON, Arrow and Parquet |
| FR-9 | Single-table, long-format and multi-table relational results with declared keys and file links |
| FR-10 | Every retrieval filtered by current entitlements and revocations; withheld rows reported by reason class |
| FR-11 | Governance profiles with obligations (de-identification transforms, enclave-only retrieval, aggregate suppression) |
| FR-12 | Steward console and API: access model, grants, withdrawals, suspension, usage reports |
| FR-13 | Versioned, atomic data releases with stable participant identity across releases |
| FR-14 | Tamper-evident audit of every count, creation and retrieval |
| FR-15 | SDKs with the same behavior in every language, plus plain-HTTPS access for tools without an SDK |
| FR-16 | Identical behavior across deployment profiles, proven by one conformance suite |

## 1.6 Scale envelope and service-level targets

The platform will ultimately hold **250 million lives of EHR and associated data** (laboratory
results, imaging), alongside consented study data of **tens of millions of participants crossed
with thousands of variables**. These are design targets. Phase 0 of the
[implementation plan](08-implementation-plan.md) exists to measure them on synthetic data before
the engine choice is fixed.

| Dimension | Design target | Basis or headroom |
|---|---|---|
| Participant records, EHR | 250 million | Given |
| Participant records, consented studies | 50 million | Given: "tens of millions" |
| Clinical events (OMOP) | 500 billion | Assumes about 2,000 events per life; 1 trillion headroom |
| Study observation facts | 100 billion | 50 million × thousands of variables, sparse |
| Imaging studies (records and links) | 2.5 billion | Assumes about 10 per life; pixel data stays in the image store |
| Curated study variables | 10,000 per program | — |
| Ontology concepts in use | 1 million | — |
| Datasets / access units | 1,000 / 10,000 | — |
| Concurrent users | 2,000 open, 500 authorized | Open users now build cohorts, not only search |
| Largest snapshot | 50 million participants, or 10 billion event rows | Quota-limited |
| Addressable participants | 4.29 billion | 32-bit ordinals |

The two per-life assumptions drive storage and extraction cost and should be replaced with real
figures as soon as a representative extract is available.

| Interaction | Target at the design scale |
|---|---|
| Dictionary search; variable profile | p95 ≤ 300 ms |
| Count, up to 20 non-temporal criteria, either tier | p95 ≤ 1 s, p99 ≤ 3 s |
| Breakdown or distribution within a cohort | p95 ≤ 2 s |
| Mean and median within a cohort | p95 ≤ 3 s |
| Count with temporal criteria | p95 ≤ 15 s, with progress shown |
| Snapshot creation, 1 million participants × 100 study variables | ≤ 5 minutes |
| Snapshot creation, 1 million patients × 10 concept sets (EHR) | ≤ 10 minutes |
| Snapshot creation, 50 million participants × 100 study variables | ≤ 60 minutes |
| Retrieval, time to first row or resource | p95 ≤ 1 s |
| Retrieval throughput per stream | ≥ 20,000 FHIR resources/s, ≥ 50,000 rows/s as JSON tables, ≥ 1 million rows/s as Arrow |
| Entitlement or withdrawal change takes effect | ≤ 60 s after the platform learns of it (5 s typical) |
| Availability | 99.9 % authorized tier, 99.5 % open tier |
| Recovery | RPO ≤ 15 minutes for metadata, RTO ≤ 4 hours |

## 1.7 Glossary

| Term | Meaning |
|---|---|
| **Dataset** | A body of data under one steward, for example a cohort study or an EHR network extract |
| **Access unit (AU)** | The smallest thing a steward approves access to: a (dataset, consent group) for consented data, a (dataset, access tier) for real-world data. Every participant record belongs to exactly one |
| **Participant record** | One person as seen by one dataset. The same person in two datasets is two records unless a steward supplies a link |
| **Participant ordinal (`pord`)** | Dense, stable, never-reused 32-bit internal identifier of a participant record |
| **Concept** | A dictionary entry: a study variable or an ontology code |
| **Data release** | An immutable, versioned publication of one or more datasets |
| **Entitlement** | The set of access units a user may use for an action in a project, right now |
| **Grant** | One piece of evidence for an entitlement, from one source, with an expiry |
| **Revocation overlay** | Small, mutable record of withdrawals, opt-outs, consent-group changes and suspensions, applied on top of immutable data |
| **Governance epoch** | Counter that advances whenever the overlay or any grant changes |
| **Cohort** | A named, versioned definition: criteria plus requested output |
| **Snapshot** | One frozen materialization of a cohort, identified by a UUID |
| **Effective view** | What a caller receives: the snapshot's rows that the caller is entitled to now, minus revoked participants |
| **Variable profile** | De-identified statistics for one variable in one dataset, published with each data release |
| **Disclosure floor** | The rule that no count of 10 or fewer, and no statistic over 10 or fewer participants, is revealed |
| **Disclosure policy** | The floor plus a steward's further rules for publishing aggregates: a higher floor, perturbation, rounding |
| **Governance profile** | A dataset's regime (consented research, de-identified real-world data, limited data set) and its obligations |
| **Obligation** | Something the system must do when it permits access: shift dates, cap ages, require an enclave |
| **CDL** | Cohort Definition Language, the JSON form of a cohort |

## 1.8 Assumptions to confirm

1. A participant appearing in two datasets is counted twice unless the steward provides linkage.
2. Entitlement sources can be polled or push changes at least once a minute; where they cannot,
   the steward accepts the source's own latency as part of "immediately".
3. Data already downloaded cannot be recalled. The design minimizes local copies and notifies
   holders; destruction remains an obligation under the data use agreement.
4. Genomic search is out of scope for v1.
5. The web UI may be written in TypeScript; "Rust for all backend services" does not extend to
   the browser.
6. About 2,000 clinical events and about 10 imaging studies per life.
7. FHIR means R4, the current United States baseline.

## 1.9 Decisions confirmed by the owner

| Decision | Detail |
|---|---|
| Suppressed label | Written "≤10". Only counts above 10 are revealed, so a count of exactly 10 is hidden |
| Zero | Hidden like any other count of 10 or fewer. A cohort that matches nobody shows "≤10" |
| Perturbation | Interactive cohort counts on the open tier carry a small, stable perturbation in addition to the floor, because the floor alone can be defeated by subtracting two revealed counts ([§5.5](05-governance-and-security.md#55-disclosure-policy-for-aggregates)). Variable profiles, being fixed tables, are exact above the floor |
| Perturbation is mandatory | It is a platform-wide minimum, like the floor. A steward may widen it for their dataset but cannot narrow it or switch it off |
