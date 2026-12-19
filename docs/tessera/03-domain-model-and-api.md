# 3. Domain model and API

## 3.1 Domain model

```mermaid
erDiagram
  STEWARD ||--o{ DATASET : stewards
  DATASET ||--o{ ACCESS_UNIT : "is partitioned into"
  DATASET ||--o{ CONCEPT : describes
  DATASET ||--o{ DATA_RELEASE : "is published in"
  CONCEPT ||--o{ VARIABLE_PROFILE : "is summarized by"
  DATA_RELEASE ||--o{ VARIABLE_PROFILE : publishes
  ACCESS_UNIT ||--o{ PARTICIPANT : contains
  PARTICIPANT ||--o{ REVOCATION : "may have"
  USER ||--o{ GRANT : holds
  GRANT }o--|| ACCESS_UNIT : authorizes
  PROJECT ||--o{ GRANT : scopes
  USER }o--o{ PROJECT : "is member of"
  PROJECT ||--o{ COHORT : owns
  COHORT ||--o{ SNAPSHOT : "is materialized as"
  SNAPSHOT }o--|| DATA_RELEASE : "is pinned to"
  SNAPSHOT ||--o{ SNAPSHOT_TABLE : contains
```

| Entity | Notes |
|---|---|
| **Dataset** | Carries a *model profile* — `tabular` for study data, `omop-5.4` for all EHR data — and a *governance profile* ([§5.4](05-governance-and-security.md#54-governance-profiles)). A dataset may be *profile-only*: discoverable through its variable profiles, with no rows hosted |
| **Access unit** | Has use limitations (GA4GH DUO terms), a request route, and a status (`active`, `suspended`) |
| **Participant** | `pord`, access unit, source identifier (held in a protected identity map), optional linked-person identifier |
| **Concept** | Path or ontology code, kind (categorical, numeric, date, text, file link), units, value domain, sensitivity flag, parent concepts |
| **Variable profile** | De-identified statistics for one concept in one dataset and release: participants with and without a value, mean, median, counts per category, counts per range. Computed at publication or supplied by the steward; always checked against the disclosure floor |
| **Data release** | Immutable. States: `staged → validated → published → superseded \| retracted` |
| **Grant** | (user, project, access unit, source, issued, expires, conditions). Evidence, not a decision |
| **Revocation** | (participant, class, effective time, source). Classes: `withdrawn`, `opted_out`, `superseded`, `reassigned` |
| **Project** | Research purpose that approvals are tied to; has members and an end date |
| **Cohort** | Named CDL document with version history |
| **Snapshot** | UUID, cohort version, data release, creator, creation-time scope, state, retention deadline |
| **Snapshot table** | Name, schema, keys, row counts per access unit, content digest |

## 3.2 Cohort Definition Language (CDL)

A cohort is a JSON document validated against a published JSON Schema. The same parser and
validator runs in the backend, in every SDK and (compiled to WebAssembly) in the browser.

A CDL document is **tier-neutral**. On the open tier it yields aggregates under the disclosure
policy; in the authorized tier the same document yields exact counts over the caller's approved
rows and can be materialized. A cohort built anonymously is kept as a document — exported, or
stored under a shareable identifier — and reopened after approval without being rebuilt.

The example from the brief — Black and White male participants, with their cholesterol and A1C
history:

```json
{
  "cdl": "1.0",
  "name": "Male Black or White participants: lipids and glycemia",
  "project": "prj_lipids_glycemia",
  "data_release": "latest",
  "criteria": {
    "all_of": [
      { "concept": "harmonized:demographics/sex", "in": ["Male"] },
      { "concept": "harmonized:demographics/race",
        "in": ["Black or African American", "White"] }
    ]
  },
  "output": {
    "shape": "relational",
    "tables": [
      { "name": "participant",
        "grain": "participant",
        "variables": [
          { "concept": "harmonized:demographics/sex" },
          { "concept": "harmonized:demographics/race" },
          { "concept": "harmonized:demographics/age_at_enrollment" }
        ] },
      { "name": "lab_result",
        "grain": "observation",
        "variables": [
          { "concept": "harmonized:labs/total_cholesterol" },
          { "concept": "harmonized:labs/hemoglobin_a1c" }
        ] }
    ]
  }
}
```

**Criteria**

| Construct | Form | Meaning |
|---|---|---|
| Category | `{"concept": c, "in": [...]}` / `"not_in"` | Any observation of `c` has one of the values |
| Range | `{"concept": c, "range": {"gte": 6.5, "lt": 14}}` | Any observation of `c` falls in the range |
| Presence | `{"concept": c, "exists": true}` / `false` | The participant has, or lacks, any value |
| Concept set | `{"concept_set": {"include": [{"code": "SNOMED:44054006", "descendants": true}], "exclude": [...]}}` | Any event coded within the set |
| Occurrence | `"occurrence": {"at_least": 2}` on a leaf | At least *n* matching observations |
| Selection | `"select": "first" \| "last" \| "min" \| "max"` on a leaf | Test one derived value rather than any |
| Temporal | `"within": {"days": [0, 180], "after": "#index"}` on a leaf | Matching observation falls in a window relative to a labeled criterion |
| Combinators | `all_of`, `any_of`, `none_of` | Nest freely |

**Output**

| `shape` | Result |
|---|---|
| `wide` | One table, one row per participant, one column per variable. A repeating variable needs a `pick` (`first`, `last`, `min`, `max`, `count`, `nearest_to: #label`) |
| `long` | One table, one row per observation: participant, variable, time, value, unit |
| `relational` | Several tables at participant or observation grain, with keys. For EHR datasets, `"model": "omop-5.4"` stores native CDM tables restricted to the cohort and the chosen concept sets. Whether they are *delivered* as FHIR resources or as tables is chosen at retrieval ([§3.6](#36-fhir-representation)) |

`data_release: "latest"` is resolved and pinned when the snapshot is created. Documents are
canonicalized (keys ordered, sets sorted, defaults filled) and hashed; the hash keys count caches,
seeds open-tier noise, and backs idempotency.

Import and export converters are planned for OHDSI CIRCE (ATLAS) definitions. Constructs that
have no CDL equivalent are reported individually and never dropped silently.

## 3.3 The snapshot contract

This is the core promise. Everything else supports it.

| # | Invariant |
|---|---|
| I1 | **Frozen.** Once `ready`, a snapshot's stored rows do not change, except that revoked participants are physically purged |
| I2 | **Live filter.** Every response is the *effective view*: stored rows whose access unit the caller is entitled to now, minus revoked participants |
| I3 | **Never grows.** New access never adds rows that were not stored at creation |
| I4 | **Deterministic.** Row order and page boundaries are stable for a given effective view |
| I5 | **Transparent.** The manifest reports rows stored, returned and withheld, by reason class |
| I6 | **Fail closed.** If entitlements cannot be verified within the allowed staleness, the request is refused |
| I7 | **Referentially intact.** Withholding a participant withholds their rows in every table of the snapshot |
| I8 | **No side doors.** Row-level bytes leave only through the delivery service; stored files are never handed out by direct link |

```mermaid
stateDiagram-v2
  [*] --> queued: create
  queued --> running
  queued --> cancelled: cancel
  running --> ready
  running --> failed
  running --> cancelled: cancel
  failed --> queued: retry
  ready --> blocked: release retracted or dataset suspended
  blocked --> ready: suspension lifted
  ready --> expired: retention deadline
  ready --> deleted: owner deletes
  expired --> purged
  deleted --> purged
  blocked --> purged
  purged --> [*]
```

Withheld-row reason classes: `access_not_current` (the caller holds no current entitlement for the
row's access unit), `participant_revoked` (withdrawal, opt-out or superseded record). Stewards may
configure whether the second class is reported separately or merged into the first.

## 3.4 API surface

REST over HTTPS, JSON by default, described by an OpenAPI 3.1 document that is the source of truth
for servers, SDKs and contract tests. Arrow Flight is offered for high-volume retrieval.

| Area | Operation | Tier |
|---|---|---|
| Catalog | `GET /v1/datasets`, `GET /v1/datasets/{id}`, `GET /v1/datasets/{id}/access` | open |
| Catalog | `GET /v1/concepts/search?q=&facets=`, `GET /v1/concepts/{id}` | open |
| Profiles | `GET /v1/concepts/{id}/profile`, `GET /v1/datasets/{id}/profiles` — de-identified variable statistics | open |
| Open cohorts | `POST /v1/open/count`, `/breakdown`, `/distribution`, `/statistics` — aggregates under the disclosure policy | open |
| Open cohorts | `POST /v1/open/cohort-definitions`, `GET /v1/open/cohort-definitions/{id}` — keep and share a definition; no data | open |
| Counts | `POST /v1/query/count`, `/breakdown`, `/distribution`, `/statistics`, `/preview` — exact, entitled rows only | authorized |
| Identity | `GET /v1/me`, `GET /v1/me/entitlements`, `POST/DELETE /v1/me/tokens` | authorized |
| Projects | `GET/POST /v1/projects`, members | authorized |
| Cohorts | `POST /v1/cohorts` (define and create first snapshot), `GET/PUT /v1/cohorts/{id}` | authorized |
| Snapshots | `POST /v1/cohorts/{id}/snapshots`, `GET/DELETE /v1/snapshots/{uuid}`, `POST /v1/snapshots/{uuid}/cancel` | authorized |
| Snapshots | `GET /v1/snapshots/{uuid}/manifest`, `GET /v1/snapshots/{uuid}/model` | authorized |
| **Retrieval** | **`GET /v1/snapshots/{uuid}/data`** — *GetCohortData* | authorized |
| Retrieval | FHIR R4, rooted at `/v1/snapshots/{uuid}/fhir/`: `metadata`, `{ResourceType}`, `{ResourceType}/{id}`, `Group/{uuid}`, `Group/{uuid}/$export` | authorized |
| Retrieval | Data Connect, rooted at `/v1/snapshots/{uuid}/dc/`: `tables`, `table/{name}/info`, `table/{name}/data`, `search` | authorized |
| Retrieval | `GET /v1/snapshots/{uuid}/export?table=&format=csv\|ndjson\|arrow\|parquet` | authorized |
| Retrieval | Arrow Flight `DoGet` with a ticket naming snapshot and table | authorized |
| Governance | `POST /v1/governance/revocations`, `/grants`, `/suspensions`; `GET /v1/governance/usage` | steward |
| Ingest | `POST /v1/releases`, `/validate`, `/publish`, `/retract` | data engineer |
| Service | `GET /service-info` (GA4GH), `GET /healthz`, `GET /readyz` | open |

Each snapshot is a complete GA4GH Data Connect service at its own base URL, and each EHR snapshot
is also a FHIR server at its own base URL. Standard clients of either kind work against a
snapshot without modification.

## 3.5 GetCohortData

One operation, several representations, chosen by the `Accept` header or a `format` parameter.
When the caller states no preference, the snapshot's model decides:

| Snapshot holds | Default | Also available |
|---|---|---|
| EHR data (`omop-5.4`) | **FHIR R4**: a paged `Bundle` per resource type | Data Connect tables in OMOP CDM structure; flattened FHIR views; NDJSON, CSV, Arrow, Parquet |
| Study data (`tabular`) | **Data Connect** table with its JSON Schema | NDJSON, CSV, Arrow, Parquet |

Both representations of an EHR snapshot are produced from the same stored columnar tables at the
moment of the request, so they always agree and both pass through the live filter.

The tabular form:

```http
GET /v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/data?table=lab_result
Authorization: Bearer <token>
Accept: application/json
```

```json
{
  "data_model": {
    "$schema": "https://json-schema.org/draft/2020-12/schema",
    "$id": "https://tessera.example.org/v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/dc/table/lab_result/info",
    "description": "Laboratory results for the cohort",
    "type": "object",
    "properties": {
      "participant_id": { "type": "string", "x-tessera-key": "foreign", "x-tessera-references": "participant.participant_id" },
      "variable":       { "type": "string" },
      "observed_on":    { "type": "string", "format": "date" },
      "value":          { "type": "number" },
      "unit":           { "type": "string" }
    }
  },
  "data": [
    { "participant_id": "HCS-000017", "variable": "hemoglobin_a1c", "observed_on": "2019-03-14", "value": 6.9, "unit": "%" },
    { "participant_id": "HCS-000017", "variable": "total_cholesterol", "observed_on": "2019-03-14", "value": 212, "unit": "mg/dL" }
  ],
  "pagination": {
    "next_page_url": "https://tessera.example.org/v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/dc/table/lab_result/data?cursor=eyJ2IjoxLC4uLn0"
  }
}
```

Response headers carry the governance outcome:

| Header | Meaning |
|---|---|
| `ETag` | Digest of the effective view. Changes only when what this caller may receive changes |
| `Tessera-Effective-Version` | Governance epoch the response was filtered at |
| `Tessera-Rows-Stored`, `-Returned`, `-Withheld` | Counts for the requested table |
| `Tessera-Withheld-Reasons` | For example `access_not_current=1975, participant_revoked=1` |

For a single-table snapshot `table` may be omitted. For a multi-table snapshot, omitting it
returns a bundle: the relational model and one `data_url` per table.

`If-None-Match` returns `304 Not Modified` when the effective view is unchanged, so scripts can
re-run cheaply and still be correct.

## 3.6 FHIR representation

FHIR is the preferred form for EHR data. The data is stored once, in OMOP; FHIR resources are
rendered from it on request. Nothing is stored as FHIR.

**Mapping**

| OMOP CDM | FHIR R4 |
|---|---|
| `person` | `Patient` |
| `visit_occurrence` | `Encounter` |
| `condition_occurrence` | `Condition` |
| `measurement` | `Observation` (laboratory, vital signs) |
| `observation` | `Observation` |
| `drug_exposure` | `MedicationRequest`, `MedicationAdministration` or `MedicationStatement`, by drug type |
| `procedure_occurrence` | `Procedure` |
| `device_exposure` | `DeviceUseStatement` |
| `specimen` | `Specimen` |
| `death` | `Patient.deceased[x]` |
| Imaging study records | `ImagingStudy`, with an endpoint that resolves to the images |
| `concept` | `CodeableConcept` codings in the source vocabulary: SNOMED CT, LOINC, RxNorm, UCUM units |

Resources conform to base FHIR R4 and to US Core profiles where the tier's de-identification
leaves the required elements. Each resource carries security labels stating how it was
de-identified. Identifiers are the snapshot's pseudonymous identifiers, so references resolve
within a snapshot and nowhere else.

**Paged search**

```http
GET /v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/fhir/Observation?code=http://loinc.org|4548-4
Authorization: Bearer <token>
Accept: application/fhir+json
```

```json
{
  "resourceType": "Bundle",
  "type": "searchset",
  "link": [
    { "relation": "self", "url": "https://tessera.example.org/v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/fhir/Observation?code=http://loinc.org|4548-4" },
    { "relation": "next", "url": "https://tessera.example.org/v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/fhir/Observation?_cursor=eyJ2IjoxLC4uLn0" }
  ],
  "entry": [
    {
      "fullUrl": "https://tessera.example.org/v1/snapshots/3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b/fhir/Observation/m-7f3a91",
      "resource": {
        "resourceType": "Observation",
        "id": "m-7f3a91",
        "status": "final",
        "category": [ { "coding": [ { "system": "http://terminology.hl7.org/CodeSystem/observation-category", "code": "laboratory" } ] } ],
        "code": { "coding": [ { "system": "http://loinc.org", "code": "4548-4", "display": "Hemoglobin A1c/Hemoglobin.total in Blood" } ] },
        "subject": { "reference": "Patient/p-91c2e0" },
        "effectiveDateTime": "2019-03-14",
        "valueQuantity": { "value": 6.9, "unit": "%", "system": "http://unitsofmeasure.org", "code": "%" }
      },
      "search": { "mode": "match" }
    },
    {
      "resource": {
        "resourceType": "OperationOutcome",
        "issue": [ {
          "severity": "information",
          "code": "informational",
          "details": { "text": "1976 resources withheld: access_not_current=1975, participant_revoked=1" }
        } ]
      },
      "search": { "mode": "outcome" }
    }
  ]
}
```

The withheld-row notice travels inside the bundle as an `OperationOutcome` entry, which is the
standard place for a server to tell a FHIR client something about a search. The same figures are
in the response headers.

Search is deliberately small: by resource type, patient, code, category and date, with `_count`
and paging. The capability statement at `fhir/metadata` lists exactly what is supported.

**Bulk export**

The snapshot is exposed as a FHIR `Group` whose members are the cohort. Export follows the FHIR
Bulk Data Access specification:

1. `GET .../fhir/Group/{uuid}/$export?_type=Patient,Condition,Observation` with
   `Prefer: respond-async` returns `202 Accepted` and a status address.
2. The status address returns progress, then a manifest listing NDJSON outputs per resource type.
3. Each output address is a **stream from the delivery service**, not a link to stored files. It
   requires the caller's token and is filtered at the moment it is read, so a withdrawal recorded
   after the export was requested is still honored (invariant I8).

The manifest's `extension` carries the rows-withheld figures.

**Flattened views.** For analysts who want FHIR semantics in tabular form, SQL-on-FHIR view
definitions are exposed as Data Connect tables alongside the OMOP tables.

## 3.7 Relational model descriptor

`GET /v1/snapshots/{uuid}/model` returns tables, keys, relationships and link columns. It follows
the Frictionless Data Package layout so existing tooling can read it:

```json
{
  "profile": "tabular-data-package",
  "name": "3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b",
  "resources": [
    { "name": "participant",
      "path": "dc/table/participant/data",
      "schema": { "primaryKey": ["participant_id"] } },
    { "name": "lab_result",
      "path": "dc/table/lab_result/data",
      "schema": {
        "foreignKeys": [
          { "fields": ["participant_id"],
            "reference": { "resource": "participant", "fields": ["participant_id"] } }
        ] } }
  ]
}
```

File links are columns of kind `file_link` holding GA4GH DRS URIs. Resolving one goes through the
platform, which re-checks the caller's entitlement for the row's access unit at that moment.

## 3.8 Create and retrieve

```mermaid
sequenceDiagram
  autonumber
  actor R as Investigator
  participant API as API
  participant GOV as Governance
  participant ENG as Query engine
  participant W as Extraction workers
  participant DEL as Delivery
  R->>API: POST /v1/cohorts (CDL, Idempotency-Key)
  API->>GOV: entitlements(user, project, create_snapshot)
  GOV-->>API: access units + obligations @ epoch 41
  API->>ENG: resolve members = criteria AND entitled AND NOT revoked
  ENG-->>API: member set frozen, release pinned
  API-->>R: 202 Accepted, snapshot UUID, status URL
  API->>W: extraction tasks per shard
  W-->>API: tables written, manifest committed, state = ready
  Note over R,DEL: Later, from a script. A participant has withdrawn. Epoch is now 57.
  R->>DEL: GET /v1/snapshots/{uuid}/data
  DEL->>GOV: entitlements(user, project, retrieve) @ current epoch
  GOV-->>DEL: access units, revoked set @ epoch 57
  DEL-->>R: effective view as FHIR or tables + withheld counts + ETag
```

## 3.9 Cross-cutting API rules

- **Errors** use RFC 9457 problem details with stable `type` URIs and machine-readable codes
  (`snapshot_not_ready`, `no_current_access`, `entitlement_unverifiable`, `quota_exceeded`).
- **Existence is not leaked.** A snapshot the caller has no project relationship with is answered
  exactly like an unknown UUID: `404`.
- **Not ready** is `409` with `Retry-After` and the status URL. **No current access** to any
  access unit in the snapshot is `403` naming the lapsed access units. **Unverifiable
  entitlements** are `503` with `Retry-After`; nothing is served.
- **Idempotency.** `POST` operations accept `Idempotency-Key`; a repeated key returns the original
  result.
- **Cursors** are opaque, signed, and bound to snapshot, table and caller. They encode a physical
  position, not a filter; the filter is re-evaluated on every page.
- **Versioning.** The path carries the major version. Additive changes are minor. Deprecations are
  announced in a `Deprecation` header for at least two minor releases.
- **Limits** — page size, wide-table column count, concurrent creations — are discoverable at
  `GET /v1/limits`.
- **Hidden columns.** Governance columns (`_pord`, `_au`) are never present in any response, in
  any representation.
- **Open-tier responses** contain aggregates only. Every number has passed the disclosure policy
  before it leaves the protected plane; suppressed values are returned as a marker, never as a
  number.
