# 1. The shape and the requirements

"Tessera" is a placeholder codename for the system specified here. It reproduces the *shape* of
PIC-SURE — how a researcher moves from public discovery to a reusable, access-controlled cohort
data set — and none of its code, tools, or storage engine.

## 1.1 The shape

```mermaid
flowchart LR
  subgraph open["Open plane (aggregates only)"]
    J["State the project: purpose, disease focus, commercial intent"] --> A["Search, with an availability signal on every result"]
    A --> P["Variable profiles and governance cards"]
    P --> B["Build a cohort: counts and distributions per source"]
  end
  B --> C["Build the access request; pre-check; co-sign"]
  C --> D["Routed to each native authority; decision with conditions"]
  D --> E["Binding evaluation; authorization for named people"]
  subgraph auth["Authorized plane (row-level, within the grant)"]
    E --> F["Reopen the cohort: exact counts"]
    F --> G["Create cohort: frozen snapshot, UUID returned"]
  end
  G --> H["GetCohortData(UUID) from an allowed environment: FHIR or tables"]
  W["Withdrawal, lapse, suspension, revocation"] -. "applied on every retrieval" .-> H
```

1. **State the project.** Purpose, disease focus and commercial intent come first, because what
   is available depends on them. A project can be stated without signing in.
2. **Discover (open).** Anyone can search every source's variables. Each result carries an
   **availability signal** for the stated project — available now, available after named
   prerequisites, needs review by a named authority, or not compatible, with the reason. Each
   variable has a **profile** of de-identified statistics, and each source a **governance card**.
3. **Build (open).** Anyone can build a cohort with the full builder and see, per source, how many
   participants match and how many of those are in consent groups compatible with the project.
   Every number is an aggregate under the disclosure policy. No row leaves the protected plane.
4. **Request.** The researcher builds one access request, organized by governance dimension and
   mostly pre-filled. A live pre-check names each unmet requirement and who satisfies it. The
   institutional signing official co-signs.
5. **Decide (external).** The platform routes one request to each native authority and tracks
   them as a portfolio. The authority decides. The platform never decides on a source's behalf.
6. **Grant.** After the decision, accepted conditions and pre-access duties, a binding evaluation
   permits an **authorization**: named people, consent groups, actions, environments, validity.
   Approvals made in other systems arrive as verifiable evidence and take the same last step.
7. **Refine (authorized).** The researcher reopens the cohort built on the open plane. Counts are
   now exact and limited to the consent groups the authorization covers.
8. **Create.** "Create cohort" freezes the result as a **snapshot**: one table, or several tables
   with declared relationships and file links. A UUID is returned immediately.
9. **Retrieve.** `GetCohortData(uuid)` returns the data with its data model, from any environment
   the authorization lists. EHR cohorts are returned as **FHIR** by default and as GA4GH Data
   Connect tables on request; study data as Data Connect tables. CSV, Arrow and Parquet are also
   available. The call is embedded in analysis scripts, so no one writes SQL to get their data.
10. **Stay current.** Every retrieval is checked against the ledger *at that moment*. A withdrawn
    participant, a lapsed training certificate, an expired approval or a suspended source removes
    rows from the next response without anyone recreating the cohort.

**Today and target.** PIC-SURE today offers open search with counts, then approval, then row-level
cohort building. The target moves cohort building in front of approval, and replaces "go and ask
the steward" with a structured request that the platform pre-checks, routes and then enforces.

## 1.2 What carries over from PIC-SURE and what does not

| Carried over (shape) | Deliberately not carried over |
|---|---|
| Two tiers: open aggregate discovery, authorized row-level | HPDS and any other bespoke storage engine |
| Dictionary-driven search with facets | Genotype and variant querying in v1 (an extension seam is defined in [§4.9](04-query-engine.md#49-extension-seams)) |
| Open counts with small counts hidden | PIC-SURE code, Jenkins-driven installation, WildFly, PSAMA |
| Stewards own access decisions | A local access-approval workflow |
| Query → UUID → retrieve from a script | Results that ignore later consent or access changes |

Added beyond today's shape: cohort building on the open plane, de-identified variable profiles
for every source, FHIR as the preferred form for EHR data, and computable governance: purpose
stated first, availability signals, a pre-checked and routed access request, and grants issued
and enforced by the platform under BDGO.

## 1.3 People

| Persona | Needs |
|---|---|
| **Visitor / prospective investigator** | Find out whether data to answer a question exists, build and size a cohort without an account, and learn where to ask for access |
| **Approved investigator** | Build a cohort over approved data and obtain exactly the variables needed |
| **Analyst / collaborator** | Pull a cohort by UUID into Python, R, SAS, MATLAB, .NET or a mobile app |
| **Source policy steward** | Keep control: author the source profile, record withdrawals, see who used the data |
| **Native authority / access committee** | Receive a complete, pre-checked request; decide; have the decision enforced exactly |
| **Institutional signing official** | Co-sign requests that fall within the institution's standing agreement |
| **Study participant** (indirect) | Have a consent withdrawal or opt-out honored everywhere, promptly |
| **Data engineer / curator** | Load, validate, version and publish datasets and dictionaries |
| **Platform operator** | Deploy on premises or in any cloud, observe, scale, upgrade, recover |
| **Security and privacy officer** | Evidence that access is enforced and audited, and that tiers are isolated |
| **Tool developer** | Stable APIs and SDKs to embed discovery and retrieval in other tools |

## 1.4 Scope

**In scope**

- Open and authorized tiers, web UI and API. The open tier includes variable profiles and full
  cohort building, returning aggregates only.
- Computable governance on the Biomedical Data Governance Ontology (BDGO) draft 0.2: source
  profiles, governance cards, an advisory pre-check with user signals, structured access requests
  routed to native authorities, binding evaluation, authorizations in a ledger, obligations and
  change handling ([§5](05-governance-and-security.md), [§10](10-bdgo-alignment.md)).
- Sources under any regime, each described by its own profile: *consented research data* with
  participant-level consent groups, and *real-world data* under data use agreements,
  de-identification obligations and opt-outs.
- **EHR data is stored in OMOP CDM**, with laboratory results as measurements and imaging as
  study-level records that link to image files.
- **EHR data is delivered as FHIR R4 by preference**, and as GA4GH Data Connect tables in OMOP
  structure on request. Both come from the same stored snapshot.
- Cohort definition, snapshot creation, retrieval, live enforcement of authorizations.
- Ingest of tabular study data with dictionaries, and of OMOP CDM 5.4.
- Rust backend services; SDKs for Python, R, Rust, Kotlin, C#, and Swift; an embeddable UI kit.
- Three deployment architectures ([§6](06-architecture-options.md)).

**Out of scope for v1**

- Genomic variant search (seam only). Image pixel data is linked, never copied.
- Ingest of FHIR as a storage format. Sources that arrive as FHIR are converted to OMOP upstream.
- Adjudicating access requests. The platform routes and enforces; it does not decide.
- Operating analysis workspaces, performing output review, and performing record linkage. The
  platform attests environments, provisions into them, supplies each source's output rules, and
  accepts derived data from an authorized linkage operator.
- Biospecimens, and release or import of trained models.
- Record linkage across datasets (the model supports a linked-person identifier if a steward
  supplies one).

## 1.5 Functional requirements

| ID | Requirement |
|---|---|
| FR-1 | Anonymous search of all dataset and variable metadata, with facets |
| FR-1a | A de-identified profile for every variable in every dataset: participants with a value, mean, median, counts per category, counts per range |
| FR-2 | Cohort building without authorization, with the full criteria language, returning per-source counts, breakdowns by consent group, compatibility with the stated project, and distributions within the cohort. Anonymous unless a source requires a signed-in identity for counts |
| FR-2a | No count of 10 or fewer, and no statistic over 10 or fewer participants, is revealed on the open tier, directly or by arithmetic on other published figures |
| FR-2c | Every interactive count on the open tier above the floor is perturbed. The floor and the perturbation are platform minimums that no steward or operator setting can weaken |
| FR-2b | A cohort built on the open tier can be reopened unchanged in the authorized tier |
| FR-3 | A project states purpose, disease focus and commercial intent before search; every result and governance card shows an availability signal derived from an advisory evaluation, never from a tier label |
| FR-3a | A structured access request organized by governance dimension, pre-filled, with a live pre-check; institutional co-signature; one request routed to each native authority; a portfolio tracker; decisions with conditions; amendments |
| FR-4 | Federated sign-in (OIDC) with identity assurance; evidence collected once and reused; nothing approved locally |
| FR-4a | An authorization is minted only after a binding Permit, names its principals, and is recorded in a ledger with valid time and record time. Advisory and binding evaluation agree on identical input |
| FR-4b | Lapsed evidence suspends dependent authorizations per principal; change events trigger scoped re-evaluation |
| FR-5 | Exact counts, breakdowns and distributions over the rows the caller's authorizations cover |
| FR-6 | Cohort definitions as versioned, portable JSON documents (CDL) |
| FR-7 | Asynchronous snapshot creation returning a UUID; frozen, pinned to a data release |
| FR-8 | Retrieval by UUID as FHIR R4 (default for EHR data: paged bundles and bulk export), GA4GH Data Connect JSON, CSV, NDJSON, Arrow and Parquet |
| FR-9 | Single-table, long-format and multi-table relational results with declared keys and file links |
| FR-10 | Every retrieval checked against current authorizations, the caller's attested environment and revocations; withheld rows reported by reason class |
| FR-11 | Source profiles with obligations (de-identification transforms, allowed environments, aggregate suppression, acknowledgments, reporting duties) and declared withdrawal effects |
| FR-12 | Source-policy-steward console and API: source profile, withdrawals, recorded decisions, suspension, usage reports |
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
| Sources / consent groups | 1,000 / 10,000 | — |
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

Governance terms are BDGO's.

| Term | Meaning |
|---|---|
| **Open plane, authorized plane** | The platform's aggregate-only and row-level halves. Also written "open tier" and "authorized tier" in this specification; they are not a source's data tiers |
| **Source** | A body of data under one steward, for example a cohort study or an EHR network extract (BDGO: dataset) |
| **Dataset version** | An immutable release of a source |
| **Data release** | A platform publication of one or more dataset versions, switched atomically |
| **Consent group** | A partition of a source's participant records sharing one consent-use profile. Every participant record belongs to exactly one |
| **Access pathway** | A route to a distribution of a source under a policy profile, carrying the source's own tier label |
| **Access unit** | One access pathway paired with one consent group |
| **Source profile** | The versioned, steward-confirmed governance description of a source |
| **Governance card** | What a researcher sees of a source profile for one pathway and consent group |
| **Participant record** | One person as seen by one source. The same person in two sources is two records unless linkage is authorized |
| **Participant ordinal (`pord`)** | Dense, stable, never-reused 32-bit internal identifier of a participant record |
| **Concept** | A dictionary entry: a study variable or an ontology code |
| **Project** | A research project with a purpose term, disease focus and commercial intent |
| **Use context** | Who, for which project, which data, which actions, where, when, under which policy versions |
| **Evidence** | A verifiable item that may satisfy a requirement: training, agreement, ethics determination, co-signature, visa |
| **Access request** | One submission to one native authority |
| **Review decision** | A native authority's determination under its mandate |
| **Policy evaluation** | The platform's recorded decision on a use context: Permit, Deny, Indeterminate or NotApplicable, advisory or binding |
| **User signal** | How an advisory decision is shown: available now, available after prerequisites, needs review, not compatible |
| **Authorization** | The operational grant minted after a binding Permit: named principals, data scope, actions, environments, validity |
| **Authority ledger** | The record of authorizations, with valid time and record time |
| **Execution environment** | Where data is processed: a secure workspace, an enclave, an institution-managed system |
| **Revocation overlay** | Small, mutable record of withdrawals, opt-outs, consent-group changes and suspensions, applied on top of immutable data |
| **Governance epoch** | Counter that advances whenever the ledger, its evidence or the overlay changes |
| **Cohort** | A named, versioned definition: criteria plus requested output (BDGO: a data slice's selection expression) |
| **Snapshot** | One frozen materialization of a cohort, identified by a UUID (BDGO: a materialized data slice) |
| **Effective view** | What a caller receives: the snapshot's rows that a current authorization covers, minus participants whose withdrawal is in force |
| **Variable profile** | De-identified statistics for one variable in one source, published with each data release |
| **Disclosure floor** | The platform rule that no count of 10 or fewer, and no statistic over 10 or fewer participants, is revealed |
| **Count-release rule** | A source's own rule for releasing counts; composes with the platform's and can only be stricter |
| **Obligation** | A duty that accompanies or follows access: shift dates, acknowledge the source, report progress, report an incident |
| **CDL** | Cohort Definition Language, the JSON form of a cohort |

## 1.8 Assumptions to confirm

1. A participant appearing in two sources is two records. Counts are given per source; a
   distinct-person count across sources is a linkage and needs every source's authorization.
2. Evidence and decision sources can be polled or push changes at least once a minute; where they
   cannot, the steward accepts the source's own latency as part of "immediately".
3. Data already downloaded cannot be recalled. The design minimizes local copies and notifies
   holders; destruction remains an obligation under the data use agreement.
4. Genomic search is out of scope for v1.
5. The web UI may be written in TypeScript; "Rust for all backend services" does not extend to
   the browser.
6. About 2,000 clinical events and about 10 imaging studies per life.
7. FHIR means R4, the current United States baseline.
8. **Sign-in for discovery.** Cohort building needs no authorization. Whether it needs a
   signed-in identity is each source's choice, anonymous by default. The access journey has the
   researcher sign in first; the brief asks for no authorization. These are reconciled per source.
9. **Withdrawal.** Each consent group declares what a withdrawal does. The default is immediate
   exclusion from every retrieval, as the brief requires; a source may declare a different effect.
10. **Environments.** Retrieval by UUID works from any environment the grant lists. A source that
    allows only a secure workspace is retrieved inside it.
11. **Review tooling.** Native authorities keep their own review tools and exchange a structured
    request and decision with the platform. A platform-hosted review view is optional.
12. The mapping to BDGO covers the concepts named in its specification text. Its dictionary of
    classes, properties and value sets was not available and should be used to complete it.

## 1.9 Decisions confirmed by the owner

| Decision | Detail |
|---|---|
| Suppressed label | Written "≤10". Only counts above 10 are revealed, so a count of exactly 10 is hidden |
| Zero | Hidden like any other count of 10 or fewer. A cohort that matches nobody shows "≤10" |
| Perturbation | Interactive cohort counts on the open tier carry a small, stable perturbation in addition to the floor, because the floor alone can be defeated by subtracting two revealed counts ([§5.5](05-governance-and-security.md#55-disclosure-policy-for-aggregates)). Variable profiles, being fixed tables, are exact above the floor |
| Perturbation is mandatory | It is a platform-wide minimum, like the floor. A steward may widen it for their dataset but cannot narrow it or switch it off |
