# 10. Alignment with BDGO and the researcher access journey

Two documents supplied by the owner define the governance this platform must implement:

- the **Biomedical Data Governance Ontology (BDGO), draft 0.2** — a discussion draft with a
  provisional namespace, not a standard;
- a **researcher data access journey** — a design draft that follows one researcher from first
  search to a provisioned workspace and shows where each BDGO dimension is captured, checked and
  enforced.

Neither is reproduced in this repository. This section records how the platform realizes them,
where they pulled against earlier decisions, and what the platform leaves to others.

The mapping covers the concepts named in BDGO's specification text. BDGO's dictionary of 63
classes, 194 properties and 32 value sets was not available when this was written, and should be
used to complete and correct it.

## 10.1 BDGO concepts in the platform

| BDGO concept | Realized as | Held in | Used or enforced at |
|---|---|---|---|
| Dataset, dataset version | Source; an immutable release of it within a platform data release | Catalog | Every query is pinned to a release |
| Distribution | A form in which a source is offered: row-level with stated transformations, or aggregate profiles | Source profile | Snapshot creation applies the transformations |
| Data slice, selection expression | Cohort definition (CDL); a snapshot is a materialized slice | Cohort store; result store | Counts, creation, retrieval |
| Data service, feasibility service | The open cohort API | — | Open plane |
| Access pathway, local tier label, allowed environment, typical review duration | Pathway entries of the source profile | Source profile | Governance card; router; decision point; retrieval |
| Policy instrument | Referenced by every rule; the platform disclosure policy is one | Source profile; platform policy | Decision point; disclosure component |
| Authority mandate | Who may decide what, over which scope and dates | Source profile | Evaluation step 3; basis of every authorization |
| Consent group, consent use condition | The row-level partition of participants, with DUO-coded conditions and a withdrawal effect | Source profile; consent-group bitmaps | Evaluation step 2; row filter on every answer |
| Legal applicability assessment | A recorded assessment per source and context | Source profile | Evaluation step 2 |
| Rule: permission, prohibition, obligation | The rule set the decision point consumes | Source profile | Evaluation; obligations tracking |
| Requirement, credential requirement, authorization prerequisite | Requirement expressions with `ALL` and `ANY` | Source profile | Evaluation step 3; prerequisite check against ledger valid time |
| Evidence artifact, co-signature, identity-proofing record | Evidence with issuer, scope and validity | Evidence store | Evaluation step 3; lapse suspends dependents |
| Research project, purpose term, commercial intent | Project, required before signals | Project store | Evaluation step 2; consent-group filtering |
| Use context | The input to every evaluation | Decision record | Decision point |
| Policy evaluation, evaluation mode, unmet requirement, incompatible consent group, user signal | Decision record; advisory pre-check response | Decision store | Search results, governance cards, request builder, grant minting |
| Review decision | A native authority's determination, arriving by router, visa, feed or steward entry | Decision store | Precondition of a binding Permit |
| Authorization, delegated authorization | The operational grant | Authority ledger | Every row-level operation |
| Feasibility query, query criteria, overlap, query budget, count-release rule | Feasibility log and overlap control | Feasibility log; source profile | Open plane |
| Source profile, governance card, verification status | Profile versions; cards generated per pathway and consent group | Profile store | Feasibility index, router and decision point all read the one copy |
| Access request, native system and identifier, workflow state, amendment, request portfolio | Requests, one per native authority, grouped per project | Request store | Router and tracker |
| Consortium, sub-environment | An agent kind; environments linked by containment, which implies no data flow | Agent and environment registries | Evaluation; provisioning |
| Execution environment | Registered environments with attestation | Environment registry | Retrieval |
| Linkage plan, linkage operator | Recorded in the request; derived data accepted from the authorized operator | Request store; authorization-scoped derived tables | Snapshot creation |
| Risk assessment, risk scenario | Recorded from the authority's review; not computed by the platform | Decision store | Conditions and obligations |
| Obligation, obligation kind, acknowledgment text, fulfilment record | Standing duties with clocks | Obligations store | Reminders; provenance manifest |
| Derivation activity, output artifact, pinned version | Snapshot provenance; outputs of workspaces recorded by reference | Manifest | Reproducibility; re-access is always a fresh evaluation |
| Change event | A trigger for scoped re-evaluation and, where needed, an amendment | Event log | Governance epoch |
| Retention rule | Snapshot and grant lifetimes | Source profile | Expiry and closeout |
| Material resource, model artifact | Not implemented | — | — |

## 10.2 The fourteen dimensions

| Dimension | Captured in | Checked by the platform | Enforced at |
|---|---|---|---|
| Data content and representation | Cohort definition and variable selection; source and release | Concepts exist in the pinned release; the distribution is offered by the pathway | The snapshot holds only the selected variables of the pinned release |
| Identifiability and inference | The pathway's distribution; the request's stated needs | Re-identification guard on requested quasi-identifiers | Transformations at extraction; protected identity map |
| Spatial, temporal and longitudinal detail | The request's geographic and date precision | Against the pathway's obligations | Date shift and geographic generalization at extraction |
| Consent and permitted purposes | Project purpose, disease focus, commercial intent | Each consent group's coded conditions; compatible groups kept, incompatible excluded with the reason | The authorization's consent-group scope; the row filter |
| Authority and legal context | The source profile's instruments, mandates and applicability assessments | The decision was made under a mandate that covers it | The authorization's recorded basis |
| Actor eligibility | Identity proofing, training, affiliation, location | Issuer, scope and validity of each item | Named principals; suspension on lapse |
| Project and operation | Project; requested actions | Actions the pathway's rules permit | An action check at every operation |
| Approval and collaboration | Ethics determination, co-signature, authority decision | The requirement expression and accepted outcomes | No binding Permit without them |
| Environment and controls | The environment chosen from the pathway's list | The environment is listed and attested | Retrieval only into listed environments |
| Linkage and composition | The linkage plan | Linkage is through an authorized operator; counts that need person matching across sources are refused | Derived data accepted only from the operator, under the grant |
| Individual and collective harm | The researcher's risk statement; the authority's assessment | Small-count rule on feasibility outputs; community-governed exclusions | Disclosure policy; conditions and obligations |
| Discovery and feasibility | Feasibility queries; the profile version read | Count-release rule, overlap and budget control, identity required for counts | The open plane |
| Requests and teams | Requests, portfolio, amendments, prerequisites, delegation | Prerequisite validity in the ledger; the delegation ceiling | Router; ledger |
| Output and lifecycle | Planned outputs, retention, duration | An output rule exists for every planned output | Validity, retention, closeout, withdrawal effects; output rules supplied to output review |

## 10.3 The journey, stage by stage

| Stage | Platform capability | Stories | Scenarios in |
|---|---|---|---|
| 1. Sign in and verify identity | Federated sign-in; identity assurance; evidence held once with expiry dates | US-AUTH-01, US-AUTH-08 | `access/sign_in_and_evidence` |
| 2. State the project | Purpose, disease focus, commercial intent before search | US-REQ-06 | `access/project_and_signals` |
| 3. Search and filter | Search with an availability signal per result | US-DISC-01, US-DISC-02, US-REQ-07, US-PDP-05 | `discovery/dictionary_search`, `access/project_and_signals` |
| 4. Check feasibility | Open cohort builder; per-source and compatible counts | US-DISC-05, US-DISC-18, US-DISC-19, US-DISC-21 | `discovery/open_cohort_builder` |
| 5. Read the governance card | Card generated from one profile version | US-REQ-01 | `access/access_request` |
| 6. Build the request | Request by dimension, pre-filled; live pre-check | US-REQ-02, US-REQ-08, US-PDP-03 | `access/access_request` |
| 7. Co-sign and submit | Co-signature; one request per authority; portfolio | US-REQ-09, US-REQ-03, US-REQ-10, US-REQ-11 | `access/access_request` |
| 8. Authority review | Structured request and decision exchange | US-REQ-14, US-REQ-15 | `access/decision_and_grant` |
| 9. Accept the conditions | Conditions in plain language; pre-access duties | US-REQ-12 | `access/decision_and_grant` |
| 10. Grant and provisioning | Binding evaluation; authorization; ledger; snapshot; retrieval into the environment | US-AUTH-09, US-AUTH-12, US-COH-01, US-GET-01 | `access/decision_and_grant`, `retrieval/environments` |
| 11. Use, publish, renew or change | Obligations, amendments, lapses, withdrawal, closeout | US-PDP-07, US-REQ-13, US-AUTH-10, US-LIVE-01 | `governance/policy_decisions`, `governance/live_enforcement` |

## 10.4 Reconciliations

Where the two documents pulled against decisions already made, this is how each was resolved.
None reopens a decision the owner has confirmed.

| Topic | BDGO and the journey | Earlier in this specification | Resolution |
|---|---|---|---|
| Small counts | Each source carries its own count-release rule; no universal minimum in the ontology; the journey's example source hides counts under 11 | A platform floor of 10, shown as "≤10", zero hidden — confirmed by the owner | Both. The floor is a platform policy instrument; each source's rule composes with it and can only be stricter. "Under 11" and "10 or fewer" are the same rule |
| Differencing | A query log with overlap and budget control | Mandatory perturbation of interactive counts — confirmed by the owner | Both. Perturbation stays mandatory; the overlap control is added |
| Who may query counts | The researcher signs in and is identity-proofed before searching; identity assurance for count access is a per-source parameter | Cohort building without any authorization | Authorization is never needed for counts. Whether a signed-in identity is needed is each source's choice, anonymous by default. A project can be stated without signing in |
| Counts across sources | Per-resource counts only; matching people across resources is linkage | A single total across datasets | Counts are released per source. A total is the sum of the figures shown, labelled as records |
| Who approves | A router sends one request per native authority; the platform mints the grant after a binding Permit | "Nothing is approved locally"; a hand-off link | The platform still never decides. It carries the request, and it issues the operational grant only on the authority's decision. Approvals made elsewhere arrive as verifiable evidence |
| Unit of authorization | Pathways and consent groups are different things | An "access unit" that partitioned participants | Consent groups partition participants; pathways are routes; an access unit is one of each |
| Withdrawal | Effect documented per consent condition; the journey's example applies it at the next data refresh | Immediate exclusion from every retrieval — the brief's requirement | Declared per consent group. Immediate is the default and the platform's capability |
| Where data may go | The example source allows a secure workspace or its own enclave, and no download | `GetCohortData` called from the researcher's own scripts | The environment is part of the grant. The same call works inside whichever environments the source allows |
| Policy engine | Four decisions, requirement expressions, evidence verification, human routing | Cedar | A native evaluator of BDGO's profile; Cedar only for platform administration |
| Tiers | Tier labels are local names, never risk measurements | "Access tiers" and "governance profiles" | Pathways carry the source's own label; regimes survive only as authoring templates. "Open tier" and "authorized tier" name the platform's planes |

## 10.5 What the platform does not do

- **Decide.** Review decisions belong to native authorities. The platform routes, records and
  enforces.
- **Host review tooling.** Authorities keep their own tools and exchange a structured request and
  decision. A hosted review view is optional and unbuilt until asked for.
- **Operate analysis workspaces or perform output review.** It attests environments, provisions
  into them and supplies each source's output rules to whatever reviews exports.
- **Link records.** It records the linkage plan and accepts derived data from an authorized
  linkage operator.
- **Score risk.** It applies the rules that follow from an authority's assessment and records the
  assessment. It does not compute a risk number.
- **Exercise legal judgment or certify a control.** A shape that validates and a rule that
  evaluates are not a legal opinion and not proof that a safeguard is implemented.
- **Handle biospecimens, or release and import trained models.**

## 10.6 BDGO's open decisions

BDGO lists six decisions to agree with the journeys team. This design's working position on each:

| # | Decision | Position taken here |
|---|---|---|
| D1 | Cross-resource counts | Per source only, unless every contributing source authorizes the linkage |
| D2 | Enclave data residency | Per pathway. The platform enforces whichever environments a source lists and assumes none |
| D3 | Adding collaborators | Always an amendment to each affected request. Delegation can narrow, never add |
| D4 | Competent authority per source | Named in each source profile; one router adapter per kind of authority system |
| D5 | Suppression thresholds | Each source's own rule, over a platform floor of 10 |
| D6 | Profile ownership | The source policy steward authors and confirms; the platform hosts, versions and serves the one copy |

These are positions, not settlements. Each real source must confirm its own.

## 10.7 Conformance

BDGO's competency questions become executable tests of the decision point, run on every commit.
Those named in the specification text, and where this design exercises them:

| Competency question | Subject | Exercised by |
|---|---|---|
| CQ04, CQ26 | A co-signature, an ethics determination and an authority decision answer different requirements | `governance/policy_decisions` |
| CQ25 | A grant pinned to one release does not extend to the next | `access/decision_and_grant` |
| CQ28 | A pathway that allows only the source's own compute makes other environments infeasible | `retrieval/environments` |
| CQ29 | An aggregate-only resource is used under its own terms; nothing is inferred | `discovery/variable_profiles` |
| CQ30 | Advisory and binding evaluation agree on identical input | `governance/policy_decisions` |
| CQ31 | Undetermined commercial intent yields Indeterminate where a commercial condition applies | `access/project_and_signals` |
| CQ24 | Moving a model is two decisions | Out of scope |

The remaining questions are mapped when BDGO's full list is available. BDGO's own pre-check
prototype is used as an independent reference: on shared fixtures, its answers and the decision
point's must agree.
