# 5. Governance and security

The platform enforces decisions made elsewhere. This section defines how those decisions are
represented, how they reach every request within seconds, and how the two data regimes differ.

## 5.1 Principles

1. **Stewards decide; the platform enforces.** No approval is created inside the platform, except
   grants a steward enters explicitly.
2. **Authorization is evaluated per request, never baked into data.** Tokens identify a user. They
   do not carry entitlements.
3. **Immutable data, mutable overlay.** Access changes never require rebuilding indexes or
   snapshots.
4. **Fail closed.** Unknown, stale or unverifiable means denied.
5. **Minimum necessary.** Researchers choose variables; snapshots hold only those.
6. **Everything that touches data is audited.**

## 5.2 From approval to entitlement

```mermaid
flowchart LR
  subgraph sources["Entitlement sources (adapters)"]
    P["GA4GH Passport broker, e.g. NIH RAS"]
    D["Access-committee feed, e.g. dbGaP, DUOS"]
    M["Steward-entered grants"]
    W["Withdrawal and opt-out feeds"]
  end
  P --> G["Governance service"]
  D --> G
  M --> G
  W --> G
  G --> S[("Grants + overlay, epoch-versioned")]
  G -- "epoch change event" --> N["Query and delivery nodes"]
  N -- "bounded-staleness check" --> S
  C["Policy engine (Cedar)"] --- G
```

- Each **entitlement source** is an adapter that normalizes what it learns into grants:
  (user, project, access unit, source, issued, expires, conditions). GA4GH Passport visa types —
  `ControlledAccessGrants`, `AcceptedTermsAndPolicies`, `ResearcherStatus`, `AffiliationAndRole`,
  `LinkedIdentities` — map directly.
- A change to any grant or to the overlay commits to PostgreSQL and advances the **governance
  epoch** in the same transaction, then publishes an event.
- Query and delivery nodes react to the event within seconds. They do not rely on it: each node
  also re-reads the epoch on a short timer, and refuses to serve once its view is older than the
  configured maximum staleness (60 seconds by default). Event loss delays nothing beyond that
  bound, and a partition causes refusal, not stale access.
- Sources that can only be polled have a per-source maximum age. The steward console shows each
  source's actual freshness.

**Entitlement resolution**

```
entitled(user, project, action, environment)
    = { au | policy permits (user, action, au) in context (project, environment, time) }

effective_rows(snapshot, caller)
    = { row | current_au(row) ∈ entitled(caller, ...)  and  row.pord ∉ revoked }
```

`current_au(row)` is the row's stored access unit unless the overlay has reassigned the
participant.

## 5.3 Policy

Policies are written in Cedar, an open-source authorization language with a Rust implementation
and a formally specified evaluator. Grants and attributes are data; policies are few and
reviewable. Illustrative:

```cedar
// Row-level use requires a current grant for the access unit within the active project.
permit (
  principal,
  action in [Action::"CountExact", Action::"CreateSnapshot", Action::"RetrieveRows"],
  resource is AccessUnit
) when {
  context.project.members.contains(principal) &&
  context.grants.contains(resource) &&
  resource.status == "active"
};

// Enclave-only access units can be retrieved only from an approved environment.
forbid (
  principal,
  action == Action::"RetrieveRows",
  resource is AccessUnit
) when {
  resource.requiresEnclave && !context.environment.approvedEnclave
};
```

A permit decision is paired with **obligations** looked up from the access unit's governance
profile: the transformations and delivery constraints that must accompany the access. Open Policy
Agent is a workable alternative if an organization has standardized on it; the policy engine sits
behind a trait.

## 5.4 Governance profiles

The two regimes in the brief differ in who may say no, what must be transformed, and what
"withdrawal" means. A profile captures those differences so the engine stays the same.

| | **Consented research** | **De-identified real-world data** | **Limited data set / enclave** |
|---|---|---|---|
| Typical source | Cohort studies, trials, registries | EHR extracts in OMOP or FHIR | EHR extracts with real dates and finer geography |
| Access unit | (dataset, consent group) | (dataset, access tier) | (dataset, access tier) |
| Basis for access | Access-committee approval matched to consent-group use limitations (DUO) | Data use agreement, training, registered or controlled tier | Data use agreement, IRB determination |
| Individual control | Consent withdrawal; change of consent group | Opt-out lists; legally protected categories | Same |
| Obligations at extraction | Usually none | Per-person date shift, ages over 89 grouped, geography generalized, free text excluded, pseudonymous identifiers | Pseudonymous identifiers; date and geography rules per agreement |
| Aggregates in authorized tier | Exact | Small cells suppressed where policy requires | Small cells suppressed |
| Delivery constraint | Download permitted | Download permitted, or enclave-only | Enclave-only; export through reviewed airlock |
| Refresh | Versioned study releases | Periodic refresh; records merge, split and disappear | Same |
| Cohort logic | Variable filters | Concept sets with descendants, index events, time windows | Same |
| Output | Wide, long, relational | OMOP CDM subset, FHIR bulk data, flattened views | Same |

Additional real-world-data rules:

- **Protected categories.** Concepts flagged as belonging to a legally protected category (for
  example substance-use treatment records) form their own access unit within a dataset, so they
  require a specific grant and are otherwise invisible.
- **Rare-concept suppression.** Concepts held by fewer than *k* patients can be hidden from
  dictionary counts.
- **Date shifting** is deterministic per (person, project), preserves intervals within a person,
  and is recorded in the manifest as applied without disclosing the offset.
- **Re-identification guard.** Before a row-level snapshot is created in a restricted tier, the
  requested quasi-identifiers are tested for minimum group size. Below the threshold, creation is
  refused or generalized according to policy.
- **Enclave-only retrieval** binds delivery to workload identity and network origin attested by
  the environment, not to anything the caller asserts.

## 5.5 Disclosure policy for aggregates

Configurable per dataset and per tier. The default open-tier policy:

| Rule | Default |
|---|---|
| Suppression | Counts from 1 to 9 are shown as "< 10" |
| Noise | Other non-zero counts are perturbed by up to ±3 |
| Stability | Noise is seeded by a keyed hash of the canonical query and the cell, so repeating or rephrasing a query gives the same number |
| Zero | Reported as 0 (configurable to "< 10") |
| Sensitive variables | Cannot be used as criteria in the open tier |
| Rate limits | Per client and global, with anomaly detection on sequences of near-identical queries |
| Optional | Differential privacy with a per-client budget, for stewards who require a formal guarantee |

Stable noise defeats averaging. Independent noise per canonical query, suppression, and rate
limiting together raise the cost of differencing; they do not make it impossible, which is why
sensitive variables are excluded and why the formal option exists.

## 5.6 Tier isolation

- The open tier is a separate deployment with its own identity and network segment.
- It can read public catalog metadata and call exactly one internal operation, *obfuscated count*,
  on the protected plane. It holds no credentials for fact tables, index segments, snapshots or
  the identity map.
- The disclosure policy is applied inside the protected plane, before a number crosses to the
  open tier. A compromised open tier can only ask for numbers it could already display.

## 5.7 Identity

- OpenID Connect throughout. The platform is a relying party to a broker that federates
  institutional and federal identity providers.
- Interactive use: authorization code with PKCE. Scripts: device authorization, or personal access
  tokens that are scoped (read-only, optionally to named snapshots), expiring and revocable.
  Analysis platforms: token exchange (RFC 8693) on behalf of the signed-in user.
- Service-to-service: mutual TLS with workload identity.

## 5.8 Audit

Every count, preview, creation, retrieval, export, link resolution and governance change produces
an event: who, on behalf of which project, what (canonical query or snapshot and table), which
access units, rows returned and withheld, governance epoch, client, outcome.

- Events are appended to a hash-chained log and anchored periodically to write-once storage, so
  removal or alteration is detectable.
- Stewards query events for their own datasets. Users see their own. Events export to a SIEM.
- Audit records hold identifiers and counts, never data values.

## 5.9 Data protection

- TLS 1.3 in transit; a FIPS 140-3 validated cryptographic module for federal deployments.
- Envelope encryption at rest with keys in a managed key service. One key per dataset and one per
  snapshot, so purge is key destruction.
- The identity map (ordinal ↔ source identifier) has its own key and its own narrow access path.
- Secrets come from a secret store, never from images or configuration files.
- Signed images, software bills of materials, dependency and licence policy checks in CI.

## 5.10 Retention and purge

| Object | Rule |
|---|---|
| Snapshot | Expires with the project or data use agreement, or earlier by quota; owners are warned in advance |
| Revoked participant in stored snapshots | Excluded immediately; physically purged by rewrite within the steward's deadline (30 days by default); purge is audited |
| Superseded data release | Retained while any live snapshot is pinned to it; then removed |
| Audit log | Retained per the applicable records schedule |

Data that has already been downloaded cannot be recalled. The platform reduces the exposure:
SDKs fetch on each run by default, caches are opt-in and revalidated, and users holding an
affected snapshot are notified so that they can meet their agreement's destruction terms.

## 5.11 Threats and controls

| Threat | Control |
|---|---|
| Singling out through open counts | Disclosure policy, sensitive-variable exclusion, rate limiting |
| Probing snapshot UUIDs | 122-bit random identifiers; uniform not-found; every request authenticated and audited |
| Stolen personal access token | Scoped, expiring, revocable; entitlements still evaluated live; anomalous-use alerts |
| Stale approval used after revocation | Epoch-versioned entitlements with bounded staleness; fail closed |
| Bypassing the filter through storage | No direct links; storage reachable only by delivery identity; per-snapshot keys |
| Compromised open tier | Tier isolation; counts obfuscated before crossing |
| Malicious cohort definition | Schema validation, complexity limits, no user-supplied SQL outside the sandboxed snapshot search |
| Insider change to audit | Hash chain with write-once anchors; separation of duties |
| Re-identification from row-level real-world data | Obligations, quasi-identifier guard, enclave-only delivery |

## 5.12 Compliance orientation

The control design targets a FISMA Moderate authorization using NIST SP 800-53 Rev. 5, inherits
platform controls from FedRAMP-authorized cloud services where Option B is used, and supports
users who must meet NIST SP 800-171 for controlled-access data under NIH's security best
practices. It supports HIPAA de-identification (Safe Harbor and Expert Determination) and limited
data set agreements through governance profiles. Confirm the applicable baseline with the
authorizing official before Phase 2; the authorization package is a planned deliverable, not a
by-product.
