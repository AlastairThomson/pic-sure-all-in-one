# 5. Governance and security

The platform enforces decisions made elsewhere. This section defines how those decisions are
represented, how a request becomes a grant, how grants reach every operation within seconds, and
what the open plane may reveal. Its vocabulary is the Biomedical Data Governance Ontology (BDGO),
draft 0.2.

## 5.1 Principles

1. **Stewards decide; the platform routes, records and enforces.** It never decides on a source's
   behalf.
2. **Govern the use, not the dataset.** What is evaluated is a *use context*: particular people,
   for a particular project and purpose, using particular data, for particular actions, in a
   particular environment, at a particular time, under particular policy versions.
3. **A decision is not a grant.** A native authority's review decision is one input. The platform
   issues the operational grant only after a binding evaluation permits it.
4. **Advisory equals binding.** The pre-check a researcher sees and the evaluation a grant rests
   on are the same procedure and give the same answer for the same input.
5. **Tier labels are local names.** "Open", "Registered" and "Controlled" mean what each source
   says they mean. No decision is derived from a label.
6. **Immutable data, mutable overlay.** Access changes never require rebuilding indexes or
   snapshots.
7. **Fail closed.** Unknown, stale, unverified or conflicting means no access. Indeterminate is
   not Permit.
8. **Minimum necessary.** Researchers choose variables; snapshots hold only those.
9. **Everything that touches data is audited**, and every grant is recorded with both the time it
   is valid for and the time it was recorded.

## 5.2 The governance model

The governance vocabulary is the **Biomedical Data Governance Ontology (BDGO), draft 0.2**,
supplied by the owner. BDGO is a discussion draft with a provisional namespace; it is not
reproduced in this repository. The platform implements it as its governance schema: stored
objects, API payloads and decision records use BDGO's classes and properties, and can be exported
as RDF and validated with BDGO's SHACL shapes. [§10](10-bdgo-alignment.md) maps every BDGO concept
used here to a component, a table and an API.

### 5.2.1 What is evaluated

```
use context = actors and team
            + project and purpose
            + data versions, distributions and slices
            + actions
            + linkage
            + environment and locations
            + recipients and outputs
            + evaluation time
            + applicable policy versions
```

A dataset is not an access decision. A distribution is not a consent group. An access pathway is
not a risk assessment. An ethics letter is not the committee's mandate, and neither is the grant.

| BDGO layer | Concepts | Realized in the platform as |
|---|---|---|
| Resource | Dataset, dataset version, distribution, data slice, data service, access pathway with its local tier label | Catalog; data releases; a cohort definition is a slice's selection expression; a snapshot is a materialized slice |
| Authority | Policy instrument, authority mandate, consent group with DUO-coded use conditions, legal applicability assessment | Source profile content; consent groups as the row-level partition of participants |
| Policy, evidence, decision | Rule (permission, prohibition, obligation), requirement, evidence artifact, review decision, policy evaluation, authorization | Policy decision point; evidence store; authority ledger |
| Discovery | Feasibility service and query, count-release rule, query budget, source profile, governance card | Open cohort builder; disclosure component; card pages |
| Request | Access request, request portfolio, authorization prerequisite, co-signature, identity-proofing record | Request builder, router and tracker |
| Team | Requesting agents, delegated authorization, consortium, sub-environments | Projects, named principals, delegation |

### 5.2.2 Terms that changed

| Earlier in this specification | Now | Why |
|---|---|---|
| *Access unit* as the atom of authorization, partitioning participants | A **consent group** partitions participants. An **access pathway** is a route to a distribution under a policy profile. An *access unit* is one pathway paired with one consent group: what a governance card describes and what an authorization's data scope lists | The same records can be offered through two pathways, so pathways cannot partition people |
| *Grant* (evidence from a steward) | **Evidence artifact** or **review decision** | Evidence, decisions and grants are distinct and must not be confused |
| *Entitlement* (computed on request) | **Authorization**: minted after a binding Permit, recorded in the ledger, checked at every enforcement point | The grant is an object with a basis, a scope and a lifetime |
| *Governance profile* (a regime) | **Source profile**: the explicit, versioned rules of one source; regimes survive only as authoring templates | Regimes invite a ladder; sources differ in ways a ladder hides |
| *Access tier* | **Access pathway** carrying the source's own tier label | Labels are local names |
| *Hand-off* to the steward | **Access request** routed to each native authority | The platform now carries the request, not just a link |

"Open tier" and "authorized tier" remain in this specification as names for the platform's two
*planes* — aggregate-only and row-level. They are not data tiers.

### 5.2.3 From request to grant

```mermaid
sequenceDiagram
  autonumber
  actor R as Researcher
  participant P as Platform: builder and decision point
  actor SO as Signing official
  participant RT as Request router
  participant NA as Native authority
  participant L as Authority ledger
  R->>P: State the project: purpose, disease focus, commercial intent
  P-->>R: Advisory pre-check: signal, unmet requirements, incompatible consent groups
  R->>P: Build the request, dimension by dimension
  P->>SO: Co-signature requested
  SO-->>P: Co-signature, for the institutional agreement only
  P->>RT: Submit
  RT->>NA: One access request per native authority
  NA-->>RT: Review decision, with conditions
  RT-->>R: Decision and conditions
  R->>P: Accept conditions, complete pre-access duties
  P->>P: Binding evaluation on the final use context
  P->>L: Authorization, with valid time and record time
  L-->>R: Access active for the named users
```

- **Purpose first.** A project states its purpose term, disease focus and commercial intent before
  anything else, because every signal depends on them.
- **One request per native authority**, grouped in a portfolio for the project. Each request has
  its own clock and state. A portfolio has no single "granted" state.
- **Prerequisites.** Where a pathway requires a grant on another pathway first, the dependent
  request is held and sent when the prerequisite is valid.
- **Co-signature** by the institutional signing official is evidence for the institutional
  agreement requirement and for nothing else.
- **The decision belongs to the native authority.** It may approve, approve with conditions,
  approve a narrower scope, ask for clarification (pausing its clock) or decline with reasons.
- **The grant belongs to the platform**, and only after a binding Permit that takes the decision,
  the accepted conditions and the pre-access duties into account.

**Approvals that arrive from elsewhere.** Many approvals will continue to be made in systems the
platform does not route to: a GA4GH Passport visa from a broker such as NIH RAS, a feed from an
access committee, or a decision a source policy steward records by hand. Each is treated as
verifiable evidence of a native review decision. The platform checks issuer, signature, scope and
validity, evaluates the remaining requirements — training, environment, agreements — in binding
mode, and mints the authorization. Nothing is approved locally in either route.

### 5.2.4 What an authorization contains

| Field | Content |
|---|---|
| Principals | Named people. Adding a person is an amendment, never a side effect of project membership |
| Data | Source and release, the consent groups in scope, the pathway and distribution |
| Actions | For example analyze, provision to an environment, export through output review |
| Environments | The execution environments in which the data may be processed |
| Validity | From and until; independent of the lifetimes of training, agreements and ethics determinations |
| Obligations | Standing duties with their clocks: progress report, acknowledgment, incident reporting |
| Basis | The binding evaluation with its pinned policy and profile versions; the review decision and the mandate it was issued under |
| Dependencies | The evidence items whose lapse suspends this grant, per principal |
| Revocation | How and by whom it can be revoked |

A holder with a delegation right may issue a narrower grant: principals already named, fewer
actions or environments, validity inside the parent's. Delegation never adds a person.

## 5.3 The policy decision point

### 5.3.1 Procedure

One procedure, for every protected resource:

| Step | What happens |
|---|---|
| 1. Resolve | The resources, versions, consent groups, users, actions, outputs and applicable policy instruments. Materially missing or conflicting information yields Indeterminate, never a permissive default |
| 2. Hard conditions | Non-waivable consent, legal, contractual and sovereign conditions; purpose compatibility of the project with each consent group; permitted operations |
| 3. Requirements | The requirement expression is evaluated: `ALL` for independent prerequisites, `ANY` for accepted alternatives. Evidence is verified for authority, parties, scope, validity and authenticity. An uploaded letter does not satisfy its own requirement |
| 4. Risk and judgment | Contextual and residual risk under the controls actually implemented. Community, ethical and other judgment-dependent matters are routed to the competent human authority |
| 5. Record | Permit, Deny, Indeterminate or NotApplicable, with explicit reasons and pinned policy versions. Workflow states such as "awaiting evidence" are recorded separately |
| 6. Grant and enforce | A least-privilege, time-bounded authorization only after a Permit and the pre-access duties. Enforcement at count, snapshot, retrieval and export boundaries; then monitoring and re-evaluation |

Consent-group filtering happens in step 2: a project is evaluated against each consent group's
use conditions, compatible groups stay in scope, and incompatible groups are excluded with the
reason. A whole source is not refused because one group is incompatible, and unrestricted records
do not wash away restrictions on others.

### 5.3.2 Modes, decisions and signals

The procedure runs in two modes. **Binding** is the evaluation a grant relies on. **Advisory** is
the pre-check offered while a researcher shapes a cohort or a request: it runs every step on a
draft use context and returns the decision, the unmet requirements, the incompatible consent
groups and a user signal. It never mints an authorization. For identical input the two modes
return the same decision.

| Decision | User signal | Shown to the researcher |
|---|---|---|
| Permit under a public-release profile, or under a grant already held | Available now | "Available to you now" |
| Indeterminate with satisfiable requirements; or Deny caused only by renewable lapses | Available after prerequisites | "Available after:" the named prerequisites or renewals |
| Deny for the stated purpose or setup | Not compatible | "Not compatible with your stated purpose or setup", with the reason |
| Indeterminate pending a named human authority | Needs review | "Needs review by:" the authority |

Signals are derived from decisions and never from tier labels. A renewable lapse remains a Deny in
the record; only its presentation differs. Where commercial intent is left undetermined, any
condition that depends on it evaluates to Indeterminate rather than being guessed.

### 5.3.3 Requirements and evidence

- Every approval requirement states its type, authoritative source, applicability, competent
  authority, scope, accepted outcomes, evidence criteria, validity and renewal rules.
- An ethics approval, an exemption, a not-human-subjects determination and a waiver of consent
  are different outcomes. A pathway accepts the ones it names.
- A co-signature, a local ethics determination and an access-committee decision answer three
  different requirements. None substitutes for another.
- Institution-scoped agreements are reused across that institution's researchers while valid.
- Identity-proofing records carry an assurance level. Assurance describes proofing strength and
  never authorizes use.
- Content of a source profile keeps its verification status. An imported, unverified assertion
  may be displayed. It cannot drive a binding decision.

### 5.3.4 Where decisions are enforced

| Operation | BDGO action | What must hold at the enforcement point |
|---|---|---|
| Search, dictionary, variable profiles | — | The artifact is published under a validated public-release profile |
| Open cohort count, breakdown, distribution | Query feasibility | The source permits feasibility access at the caller's identity assurance; its count-release rule and the platform disclosure policy are applied; the query is logged; overlap and budget controls pass |
| Exact count, distribution, preview | Analyze | A valid authorization names the caller and covers the consent groups counted |
| Create a snapshot | Analyze, materializing a data slice | The same; the slice is limited to the authorization's release, consent groups and pathway, with the pathway's obligations applied |
| Retrieve a snapshot | Provision to environment | A valid authorization names the caller; the caller's environment is one it lists and is attested; the grant is not suspended for this caller; the overlay is applied |
| Take data or results out of an environment | Export | The authorization permits export; the source's output rules are applied by output review |
| Resolve a file link | Provision to environment | Checked per link, at resolution |

Retrieval by UUID therefore depends on *where* it is called from. A source whose pathways allow
only a secure workspace is retrieved inside that workspace, by the same call. A source that allows
institution-managed systems is retrieved from them once the environment is named in the grant.
The platform does not operate analysis workspaces or perform output review itself; it attests the
environment, provisions into it and supplies the source's output rules to whatever performs the
review.

### 5.3.5 Staying current

```mermaid
flowchart LR
  subgraph sources["Evidence and decision sources"]
    P["Passport broker, e.g. NIH RAS"]
    D["Native authorities, via the router or their feeds"]
    M["Source policy stewards"]
    W["Withdrawal and opt-out feeds"]
    E["Training, agreements, identity proofing"]
  end
  P --> G["Governance service and decision point"]
  D --> G
  M --> G
  W --> G
  E --> G
  G --> S[("Authority ledger + overlay, epoch-versioned")]
  G -- "epoch change event" --> N["Query and delivery nodes"]
  N -- "bounded-staleness check" --> S
```

- Any change to an authorization, to evidence it depends on, or to the overlay commits to
  PostgreSQL and advances the **governance epoch** in the same transaction, then publishes an
  event.
- Query and delivery nodes react to the event within seconds. They do not rely on it: each node
  re-reads the epoch on a short timer and refuses to serve once its view is older than the maximum
  staleness (60 seconds by default). A lost event delays nothing beyond that bound, and a
  partition causes refusal, not stale access.
- **Lapses suspend.** When an item of evidence expires — a user's training, an institution's
  standing agreement — every authorization that depends on it is suspended for the principals
  affected, and only for them. Renewal lifts the suspension without a new request.
- **Changes trigger scoped re-evaluation.** A new person, a different environment, a new data
  release, a new linkage or a new version of a source profile is a change event. The affected
  authorizations are re-evaluated; where the change needs a native authority's decision, an
  amendment to each affected request is prepared. A grant pinned to one release does not extend to
  the next.
- **Withdrawal has a declared effect.** Each consent group states what a participant's withdrawal
  does. The default, and the platform's capability, is immediate: the participant is excluded from
  every count, new cohort and retrieval once the withdrawal is recorded. A source whose consent
  terms say otherwise — for example removal at the next data release — declares that effect and
  the platform applies it. Nothing promises the deletion of copies already lawfully released;
  holders are notified and their obligations state what they must do.

```
effective_rows(snapshot, caller, environment, now)
    = { row | consent_group(row) ∈ scope(authorization valid now, naming caller, listing environment, not suspended)
              and  withdrawal effect not in force for row.pord }
```

### 5.3.6 Implementation

- The decision point is a Rust component that implements the BDGO evaluation profile directly:
  four-valued decisions, requirement expressions, reasons, and pinned versions. BDGO's rule
  structure follows an ODRL application profile, and the evaluator consumes it.
- Cedar, proposed earlier as the policy engine, cannot express Indeterminate, requirement
  expressions or evidence verification. It is kept only for *platform administration* — who may
  edit a source profile, record a withdrawal, read an audit report.
- Decisions are precomputed, not recomputed per page. A binding evaluation runs when a grant is
  minted and whenever a change event touches it. Each enforcement point checks the ledger for a
  valid, unsuspended authorization at the current epoch, which is a cached lookup.
- **Conformance.** BDGO's competency questions (CQ01–CQ34) become executable conformance tests of
  the decision point. BDGO's own pre-check prototype serves as an independent reference: for the
  shared fixtures, the two must agree.
- Governance objects are stored relationally for the hot path and exported as RDF. Source
  profiles and decision records are validated against BDGO's SHACL shapes when written.

## 5.4 Source profiles and governance cards

A **source profile** is the versioned, steward-confirmed governance description of one source.
The feasibility index, the request router and the decision point all read it. None keeps its own
copy. It states, for each access pathway and consent group:

- the consent groups, their DUO-coded use conditions and parameters, and each group's withdrawal
  effect;
- the competent authority, its mandate, and a typical review duration (a service estimate, never
  a validity period);
- the prerequisites: identity assurance, training, agreements, co-signature, accepted ethics
  outcomes, and any pathway that must be held first;
- the allowed execution environments;
- whether feasibility counts may be given anonymously or need a signed-in identity, and the
  count-release rule: threshold, denominator, complementary suppression, related-release
  assumptions, query budget;
- linkage rules and authorized linkage operators;
- output rules, obligations and acknowledgment text;
- variables and groupings that may not be used in open aggregates, including those protected by
  community or Tribal governance.

Every assertion in a profile has a **verification status**: imported and unverified, confirmed by
the source policy steward, or operationally verified. Only confirmed content drives binding
decisions.

A **governance card** is generated from one profile version for one pathway and consent group. It
shows the researcher the conditions, the authority, the prerequisites, the allowed environments,
the count-release rule, the acknowledgment text, the review-duration estimate, and the profile
version and verification status. With a project stated, it also shows the project's compatibility
with each consent group. A card informs and never decides.

**Templates.** The two regimes in the original brief survive as starting points for authoring a
profile. They are conveniences. What binds is the profile's explicit content.

| | **Consented research** | **De-identified real-world data** | **Limited data set / enclave** |
|---|---|---|---|
| Typical source | Cohort studies, trials, registries | EHR extracts in OMOP | EHR extracts with real dates and finer geography |
| Row-level partition | Consent groups from the study's consent forms | One consent group, or groups by opt-in status and protected category | Same |
| Basis for access | Access-committee decision matched to each group's use conditions | Data use agreement, training, the source's own tier | Data use agreement, ethics determination |
| Individual control | Consent withdrawal; change of consent group | Opt-out lists; legally protected categories | Same |
| Obligations at extraction | Usually none | Per-person date shift, ages over 89 grouped, geography generalized, free text excluded, pseudonymous identifiers | Pseudonymous identifiers; date and geography rules per agreement |
| Aggregates in the authorized plane | Exact | Small cells suppressed where the profile requires | Small cells suppressed |
| Allowed environments | Often institution-managed systems as well as workspaces | Per source | A named enclave only; export through output review |
| Refresh | Versioned study releases | Periodic refresh; records merge, split and disappear | Same |
| Cohort logic | Variable filters | Concept sets with descendants, index events, time windows | Same |
| Output | Wide, long, relational tables | FHIR R4 by preference; OMOP CDM tables and flattened views on request | Same |

Additional rules commonly found in real-world-data profiles:

- **Protected categories.** Concepts flagged as belonging to a legally protected category (for
  example substance-use treatment records) form their own consent group within a source, so they
  require a specific grant and are otherwise invisible. Whether a legal regime applies is a
  recorded assessment of the actual source and record context, not an inference from a code.
- **Rare-concept suppression.** Concepts held by fewer than *k* patients can be hidden from
  dictionary counts.
- **Date shifting** is deterministic per (person, project), preserves intervals within a person,
  and is recorded in the manifest as applied without disclosing the offset.
- **Re-identification guard.** Before a row-level snapshot is created under a restricted pathway,
  the requested quasi-identifiers are tested for minimum group size. Below the threshold, creation
  is refused or generalized according to the profile.
- **Environment binding** rests on workload identity and network origin attested by the
  environment, not on anything the caller asserts.
- **Imaging.** Images are reached only through access-checked links. The steward registers an
  image as de-identified — headers and burned-in annotations — before it may be linked from a
  de-identified pathway; the platform enforces the flag and does not de-identify pixels itself.
- **FHIR output** applies the same obligations as tables, because both are rendered from the same
  stored, already-transformed snapshot. Resources carry security labels naming the
  de-identification applied.
- **Collective governance.** Where a community's own authority governs data about it, that
  authority's decision is a requirement in the profile. Individual consent and an ethics
  determination do not settle it, and an aggregate can cause group harm even when no person is
  identifiable.

## 5.5 Disclosure policy for aggregates

The open plane publishes a statistical profile of every variable and lets anyone build a cohort.
In BDGO's terms it is a feasibility service, and each figure it returns is a governed output.

**Where the rules come from.** Two layers compose, and the more protective applies to every
figure. The *platform disclosure policy* is a policy instrument of this platform, decided by the
owner: a floor of 10, zero hidden, and mandatory perturbation of interactive counts. Each source's
profile carries its own *count-release rule* — threshold, denominator, complementary suppression,
related-release assumptions, query budget — which may be stricter and never looser. BDGO sets no
universal minimum in the ontology, and none is set there. The floor is this platform's policy, not
a property of the vocabulary.

**The floor (platform-wide, cannot be lowered)**

- A count of 10 or fewer is never revealed. It is shown as **"≤10"**. That includes zero: a
  cohort that matches nobody is indistinguishable from one that matches ten.
- No mean, median or other statistic is released over 10 or fewer participants.
- No individual value is released: no exact minimum or maximum, no listing of rare values. Ranges
  are shown as bands; ages over 89 are grouped.
- The floor applies to every number on the open tier — variable profiles, cohort counts,
  breakdowns by dataset and consent group, distributions and statistics within a cohort — and to
  authorized-plane aggregates wherever a source profile requires it.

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
| Per-source release | Each profile belongs to one source | Each count is released per source, under that source's rule. A total across sources is the sum of the figures shown, labelled as records and not as distinct people. A count that would require matching people across two sources is a linkage, and is not offered without authorization from every source |
| Query log and overlap control | — | Every feasibility query is logged. A count is withheld when it differs from an earlier answer by a group of 10 or fewer, so nested queries cannot isolate a small group. The comparison is per identity for signed-in callers, and across all anonymous callers of a source. A query budget bounds volume |
| Identity for counts | Anonymous, under a public-release profile | Anonymous unless the source's profile requires a signed-in identity at a stated assurance level |
| Rate and pattern limits | — | Per client and global; sequences of near-identical queries are flagged |

**What a steward may and may not change.** The floor and the perturbation of interactive counts
are both platform-wide minimums. A steward may tighten either in their source's count-release
rule — a higher
floor, wider perturbation, rounding, or formal differential privacy with a budget. A steward
cannot lower the floor below 10, narrow the perturbation below ±3, or switch perturbation off.
There is no setting, role or API that does so; the minimums are constants in the disclosure
component, not configuration.

**Residual risk.** Perturbation raises the cost of differencing, and the overlap control refuses
the direct form of it: a second query that differs from a logged one by a small group is withheld
however the two are padded. Neither is a proof. An attacker who spreads related queries beyond the
comparison window, or who finds an indirect route through several larger differences, can still
try. Comparing across all anonymous callers removes the advantage of many identities, at the cost
of occasionally withholding an honest query. Rate limiting, the exclusion of sensitive variables
and of community-protected groupings are the remaining practical defenses, and differential
privacy is the formal one. This should be put to a privacy review before the open cohort builder
is exposed to the public (gate G2 in the [implementation plan](08-implementation-plan.md)).

**Profiles supplied by stewards.** A steward may supply profiles for a dataset whose rows are not
hosted. The platform accepts them only if every figure satisfies the floor and no hidden cell is
recoverable; it cannot verify their accuracy, and labels them as steward-supplied.

## 5.6 Tier isolation

- The open plane is a separate deployment with its own identity and network segment. "Tier" here
  names a plane of the platform, not a source's data tier.
- It can read public catalog metadata, including variable profiles, which contain no
  participant-level data. For cohort queries it can call a small set of internal *protected
  aggregate* operations on the protected plane: count, breakdown, distribution, statistics. It
  holds no credentials for fact tables, index segments, snapshots or the identity map.
- The disclosure policy is applied inside the protected plane, before a number crosses to the
  open tier. A compromised open tier can only ask for numbers it could already display.
- Anonymous cohort definitions are stored as documents. They contain criteria, never results.

## 5.7 Identity, assurance and evidence

- OpenID Connect throughout. The platform is a relying party to a broker that federates
  institutional and federal identity providers.
- An **identity-proofing record** holds the assurance level reached (NIST SP 800-63). A pathway
  may require a level, including for feasibility counts.
- **Evidence is collected once and reused.** Training certificates, institution-scoped agreements,
  ethics determinations and visas are stored with issuer and validity dates. A researcher sees
  what the platform already holds and when each item expires, because a lapse later suspends
  every grant that depended on it.
- Interactive use: authorization code with PKCE. Scripts: device authorization, or personal access
  tokens that are scoped (read-only, optionally to named snapshots), expiring and revocable.
  Analysis platforms: token exchange (RFC 8693) on behalf of the signed-in user.
- A token says who is asking. It carries no grant. Grants are read from the ledger on every call.
- Service-to-service: mutual TLS with workload identity. Execution environments attest
  themselves; an environment is never taken on the caller's word.

## 5.8 Audit and the authority ledger

**The ledger** records every authorization with two times: the period it is valid for, and when
it was recorded. Suspensions, revocations and amendments are new entries, never edits. The ledger
therefore answers both "was this use authorized on that date?" and "what did the platform believe
on that date?". Prerequisite checks read valid time.

**Decision records.** Every policy evaluation is stored with its mode, decision, reasons, unmet
requirements, incompatible consent groups and the pinned versions of the policy set and source
profile it used.

**Access events.** Every feasibility query, count, preview, creation, retrieval, export, link
resolution and governance change produces an event: who, on behalf of which project, what
(canonical query or snapshot and table), under which authorization, from which environment, rows
returned and withheld, governance epoch, client, outcome.

- Events are appended to a hash-chained log and anchored periodically to write-once storage, so
  removal or alteration is detectable.
- Source policy stewards query events for their own sources. Users see their own. Events export
  to a SIEM.
- Audit records hold identifiers and counts, never data values.

## 5.9 Data protection

- TLS 1.3 in transit; a FIPS 140-3 validated cryptographic module for federal deployments.
- Envelope encryption at rest with keys in a managed key service. One key per dataset and one per
  snapshot, so purge is key destruction.
- The identity map (ordinal ↔ source identifier) has its own key and its own narrow access path.
- Secrets come from a secret store, never from images or configuration files.
- Signed images, software bills of materials, dependency and licence policy checks in CI.

## 5.10 Retention, purge and obligations

| Object | Rule |
|---|---|
| Snapshot | Expires with the project or data use agreement, or earlier by quota; owners are warned in advance |
| Withdrawn participant in stored snapshots | Per the consent group's declared withdrawal effect. Where the effect is immediate (the default): excluded at once, physically purged by rewrite within the steward's deadline (30 days by default), purge audited |
| Superseded data release | Retained while any live snapshot is pinned to it; then removed |
| Audit log | Retained per the applicable records schedule |

**Obligations.** Each obligation records the responsible person, the triggering event, the
action, the recipient, the deadline, the evidence that fulfils it and what happens if it is
missed. Incident discovery and notification by an authority can start different clocks. The
platform reminds, records fulfilment and escalates; its own monitoring never discharges a
researcher's independent duty to report. Acknowledgment and citation duties accumulate from every
source in a snapshot into one block in the provenance manifest, and each is fulfilled separately.

**Closeout.** At expiry a grant ends, snapshots under it stop being served, retention rules apply,
and continued use needs a renewal.

Data that has already been downloaded cannot be recalled. The platform reduces the exposure:
SDKs fetch on each run by default, caches are opt-in and revalidated, and users holding an
affected snapshot are notified so that they can meet their agreement's destruction terms.

## 5.11 Threats and controls

| Threat | Control |
|---|---|
| Singling out through open aggregates | Disclosure floor, complementary suppression, set-seeded perturbation, sensitive-variable exclusion, rate and pattern limits |
| Anonymous load starving approved users | Separate worker pools and admission limits; caching by canonical query |
| Probing snapshot UUIDs | 122-bit random identifiers; uniform not-found; every request authenticated and audited |
| Stolen personal access token | Scoped, expiring, revocable; the ledger is still consulted on every call and the environment must still be attested; anomalous-use alerts |
| Stale approval used after revocation | Epoch-versioned ledger with bounded staleness; lapses suspend dependent grants; fail closed |
| Forged, expired or out-of-scope evidence | Issuer trust, signature, scope and validity verified for every item; a document never satisfies its own requirement |
| Pre-check and grant disagree | One procedure in two modes; equality on identical input is a conformance test |
| Unverified profile content drives a decision | Verification status on every assertion; binding evaluation refuses unverified content |
| Retrieval from an unapproved environment | Environment attested, never asserted; the grant lists its environments |
| A label mistaken for a rule | Tier labels are stored as local names and are never inputs to a decision |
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
data set agreements through source profiles. Confirm the applicable baseline with the
authorizing official before Phase 2; the authorization package is a planned deliverable, not a
by-product.
