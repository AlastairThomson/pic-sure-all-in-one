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
| Output | Wide, long, relational tables | FHIR R4 by preference; OMOP CDM tables and flattened views on request | Same |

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
- **Imaging.** Images are reached only through access-checked links. The steward registers an
  image as de-identified — headers and burned-in annotations — before it may be linked from a
  de-identified tier; the platform enforces the flag and does not de-identify pixels itself.
- **FHIR output** applies the same obligations as tables, because both are rendered from the same
  stored, already-transformed snapshot. Resources carry security labels naming the
  de-identification applied.

## 5.5 Disclosure policy for aggregates

The open tier now does much more than count: it publishes a statistical profile of every variable
and lets anyone build a cohort. Everything it reveals is an aggregate, and every aggregate obeys
one floor.

**The floor (platform-wide, cannot be lowered)**

- A count of 10 or fewer is never revealed. It is shown as **"≤10"**. That includes zero: a
  cohort that matches nobody is indistinguishable from one that matches ten.
- No mean, median or other statistic is released over 10 or fewer participants.
- No individual value is released: no exact minimum or maximum, no listing of rare values. Ranges
  are shown as bands; ages over 89 are grouped.
- The floor applies to every number on the open tier — variable profiles, cohort counts,
  breakdowns by dataset and consent group, distributions and statistics within a cohort — and to
  authorized-tier aggregates wherever a governance profile requires it.

**Why the floor is not sufficient by itself**

The floor protects a *fixed table*. It does not, alone, protect an *interactive* system, because
revealed numbers can be combined:

| Attack | Example | Defeated by |
|---|---|---|
| Subtraction within a table | Total 1,000; categories 600, 395 and one hidden → the hidden one is 5 | Complementary suppression |
| Differencing between queries | "A" is 1,482 and "A and not B" is 1,479 → exactly 3 people have B | Perturbation, sensitive-variable exclusion, monitoring |
| Averaging | Ask the same thing repeatedly, or rephrase it, to cancel noise | Perturbation fixed per set of participants |

Variable profiles are fixed tables, so the floor plus complementary suppression is enough for
them. An open cohort builder is exactly the interactive case, so it needs more. The owner has
confirmed the policy below: the "≤10" label, zero hidden, and perturbation of interactive counts
as a mandatory, platform-wide rule that no steward can switch off.

**The policy**

| Rule | Variable profiles (fixed) | Open cohort queries (interactive) |
|---|---|---|
| Floor | Counts ≤ 10 shown as "≤10" | Counts ≤ 10 shown as "≤10" |
| Counts above the floor | Exact | Always perturbed, within a range of at least ±3; never displayed below 11 |
| Perturbation seed | — | A keyed hash of the *set of participants* selected, so any two queries selecting the same people show the same number however they are phrased or repeated |
| Complementary suppression | A second cell is withheld, or the total is given as a range, whenever one hidden cell could be recovered by subtraction | Not needed: every count above the floor is perturbed |
| Means and medians | Released when more than 10 participants have a value | Same, over the cohort's members |
| Criteria vocabulary | — | Only categories and bands that are themselves publishable; sensitive variables cannot be used |
| Rate and pattern limits | — | Per client and global; sequences of near-identical queries are flagged |

**What a steward may and may not change.** The floor and the perturbation of interactive counts
are both platform-wide minimums. A steward may tighten either for their dataset — a higher
floor, wider perturbation, rounding, or formal differential privacy with a budget. A steward
cannot lower the floor below 10, narrow the perturbation below ±3, or switch perturbation off.
There is no setting, role or API that does so; the minimums are constants in the disclosure
component, not configuration.

**Residual risk.** Perturbation raises the cost of differencing; it does not make it impossible.
An attacker who pads a query with many different unrelated groups obtains independent
perturbations and can average them. Rate limiting, pattern detection and the exclusion of
sensitive variables are the practical defenses, and differential privacy is the formal one. This
should be put to a privacy review before the open cohort builder is exposed to the public
(gate G2 in the [implementation plan](08-implementation-plan.md)).

**Profiles supplied by stewards.** A steward may supply profiles for a dataset whose rows are not
hosted. The platform accepts them only if every figure satisfies the floor and no hidden cell is
recoverable; it cannot verify their accuracy, and labels them as steward-supplied.

## 5.6 Tier isolation

- The open tier is a separate deployment with its own identity and network segment.
- It can read public catalog metadata, including variable profiles, which contain no
  participant-level data. For cohort queries it can call a small set of internal *protected
  aggregate* operations on the protected plane: count, breakdown, distribution, statistics. It
  holds no credentials for fact tables, index segments, snapshots or the identity map.
- The disclosure policy is applied inside the protected plane, before a number crosses to the
  open tier. A compromised open tier can only ask for numbers it could already display.
- Anonymous cohort definitions are stored as documents. They contain criteria, never results.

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
| Singling out through open aggregates | Disclosure floor, complementary suppression, set-seeded perturbation, sensitive-variable exclusion, rate and pattern limits |
| Anonymous load starving approved users | Separate worker pools and admission limits; caching by canonical query |
| Probing snapshot UUIDs | 122-bit random identifiers; uniform not-found; every request authenticated and audited |
| Stolen personal access token | Scoped, expiring, revocable; entitlements still evaluated live; anomalous-use alerts |
| Stale approval used after revocation | Epoch-versioned entitlements with bounded staleness; fail closed |
| Bypassing the filter through storage | No direct links; storage reachable only by delivery identity; per-snapshot keys |
| Compromised open tier | Tier isolation; disclosure policy applied before any number crosses |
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
