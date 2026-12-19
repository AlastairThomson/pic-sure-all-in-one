# Tessera — design specification

A design for a new system that reproduces the **shape** of PIC-SURE — open discovery, steward-run
access, row-level cohort building, cohort-by-UUID retrieval from scripts — without PIC-SURE's
code, tools or HPDS storage engine, and with three additions: **cohort building moves in front of
authorization**; **governance is computable**, on the Biomedical Data Governance Ontology (BDGO);
and **every retrieval is checked against current grants and participants' consent at that
moment.**

"Tessera" is a placeholder name. This folder is a specification; it contains no implementation.

## Contents

| # | Document | What it answers |
|---|---|---|
| 1 | [The shape and the requirements](01-shape-and-requirements.md) | What is being built, for whom, at what scale |
| 2 | [User stories](02-user-stories.md) | 162 stories in 14 epics, each with a target release |
| 3 | [Domain model and API](03-domain-model-and-api.md) | Entities, the cohort definition language, the snapshot contract, GetCohortData as FHIR or tables |
| 4 | [Query engine](04-query-engine.md) | How 250 million lives stay interactive without HPDS; three engine options |
| 5 | [Governance and security](05-governance-and-security.md) | The governance model, from request to grant, the decision point, source profiles, disclosure policy, audit |
| 6 | [Architecture options](06-architecture-options.md) | A: open source · B: cloud-agnostic shims · C: federated — and how they relate |
| 7 | [SDKs and clients](07-sdks-and-clients.md) | Python, R, Rust, Kotlin, C#, Swift; plain HTTPS; embedded UI |
| 8 | [Implementation plan](08-implementation-plan.md) | Phases, gates, repository layout, tests, team, risks |
| 9 | [Traceability](09-traceability.md) | Which scenarios verify which story (generated) |
| 10 | [Alignment with BDGO and the access journey](10-bdgo-alignment.md) | How each BDGO concept, dimension and journey stage is realized; reconciliations; what is left to others |
| — | [`features/`](features/) | 30 Gherkin feature files, 369 scenarios, written from the user's perspective |

## The design in fourteen decisions

1. **Two planes.** An open plane that can only ever obtain protected aggregates, and a protected
   plane that holds all participant-level data.
2. **The open plane is a full cohort builder.** Anyone can state a project, search, read a
   de-identified profile of every variable, build a cohort with the complete criteria language,
   and see per-source counts and distributions. Authorization is needed only for exact small
   counts and for rows.
3. **One disclosure floor, and mandatory perturbation.** No count of 10 or fewer, and no
   statistic over 10 or fewer participants, is revealed — directly, or by arithmetic on other
   published figures. Interactive counts above the floor are always perturbed. A source's own
   count-release rule can tighten both and weaken neither.
4. **Govern the use, not the dataset.** What is evaluated is a use context — who, for which
   project and purpose, which data, which actions, where, when — in BDGO's vocabulary. Tier labels
   are local names and decide nothing.
5. **Purpose first, and honest signals.** A project states its purpose, disease focus and
   commercial intent before searching. Every result shows whether that project could use it: now,
   after named prerequisites, on review by a named authority, or not at all, and why.
6. **Authorities decide; the platform routes and enforces.** One pre-checked request goes to each
   native authority. The platform issues the grant only after a binding evaluation permits it, for
   named people, consent groups, actions and environments. The pre-check and the binding
   evaluation are the same procedure and agree.
7. **Consent groups partition people; pathways are routes.** Each source's rules live in its own
   versioned, steward-confirmed profile.
8. **Bitmaps for counting, columnar files for extraction.** Participants get dense 32-bit
   ordinals; criteria become set algebra on compressed bitmaps; variables are read from Parquet.
   No bespoke database.
9. **Immutable data, mutable overlay.** Withdrawals, opt-outs, lapses and suspensions live in a
   small versioned overlay and ledger applied to every answer, so they take effect in seconds
   without rebuilding anything.
10. **A snapshot is frozen; its view is live.** Creating a cohort stores a result pinned to a data
    release and returns a UUID. Each retrieval returns the stored rows a current grant covers, in
    an environment the grant lists, and says how many were withheld and why.
11. **EHR data is stored in OMOP and delivered as FHIR.** FHIR R4 is the default form for EHR
    cohorts; GA4GH Data Connect tables are available for everything. FHIR is rendered from the
    OMOP columns at retrieval, so the two forms always agree and both pass the live filter.
12. **Standards at the edges.** BDGO, DUO, GA4GH Passports and DRS for governance; OMOP, FHIR and
    Data Connect for data; Arrow and Parquet for speed.
13. **Ports and shims.** Every infrastructure dependency is a Rust trait with a conformance suite.
    The open-source shim is Option A; provider shims make Option B; federated nodes are Option C.
    One codebase.
14. **One Rust client core.** Six SDKs bind to it, so paging, retries and governance behavior are
    identical in every language.

## Scale

250 million EHR lives in OMOP with laboratory and imaging records, plus consented study data for
tens of millions of participants. Sizing assumes about 2,000 clinical events and about 10 imaging
studies per life, giving roughly 500 billion events and 10 TB of curated storage; images stay in
the steward's image store. See [§1.6](01-shape-and-requirements.md#16-scale-envelope-and-service-level-targets)
and [§4.7](04-query-engine.md#47-sizing-estimates).

## Verification of this specification

- Every feature file parses with the reference Gherkin parser; every scenario has a When, a Then,
  a story tag and a release tag; every outline placeholder is defined.
- Every user story is covered by at least one scenario, and no scenario cites a story that does
  not exist. Re-check with:

  ```sh
  python3 docs/tessera/tools/build_traceability.py --check
  ```

- Every diagram renders.
- Performance and sizing figures are targets and estimates. Nothing has been measured; Phase 0
  exists to measure them.

## Decided

- Counts of 10 or fewer are shown as **"≤10"**; a count of exactly 10 is hidden.
- **Zero is hidden** like any other small count.
- Interactive cohort counts on the open tier **keep a small, stable perturbation** in addition to
  the floor; variable profiles are exact above the floor
  ([§5.5](05-governance-and-security.md#55-disclosure-policy-for-aggregates)).
- **Perturbation is mandatory.** Like the floor, it is a platform-wide minimum. A steward may
  widen it for their dataset but cannot narrow it or switch it off.

## Questions for the owner

1. **Sign-in for discovery.** The access journey has the researcher sign in and be
   identity-proofed before searching; the brief asks for cohort building without authorization.
   The specification needs no *authorization* for counts and leaves *sign-in* to each source,
   anonymous by default. Is that the intended reading?
2. **Withdrawal.** The brief says a withdrawal is respected immediately; the journey's example
   applies it at the next data refresh. The specification lets each consent group declare its
   effect, with immediate as the default. Confirm the default.
3. **Where data may go.** Retrieval by UUID now depends on the caller's environment being one the
   grant lists. A source that allows only a secure workspace is retrieved inside it, by the same
   call. Is a workspace-only source acceptable under "call it from my script"?
4. **Request layer.** Building, pre-checking, routing and tracking requests is now in scope;
   deciding them, and review tooling for authorities, is not. Confirm the boundary.
5. **BDGO materials.** The mapping was made from BDGO's specification text. The dictionary,
   shapes, fixtures and pre-check prototype are needed to complete it and to port the competency
   questions.
6. **Per-life volumes.** About 2,000 events and 10 imaging studies per life are assumed. Real
   figures would replace the largest uncertainty in the sizing.
7. **FHIR version.** R4, with US Core profiles where de-identification leaves the required
   elements. Confirm.
8. **Third architecture.** Two options were specified; a federated hub-and-node topology is
   proposed as the third. Is that the intended third option?
9. **"Immediately."** Changes take effect within 60 seconds of the platform learning of them
   (about 5 seconds typically), and access is refused if state cannot be refreshed. Acceptable?
10. **Withheld-row reporting.** Distinguish rows withheld for consent withdrawal from rows
    withheld for lapsed access, or merge them?
11. **Genomics** out of scope for v1 with an extension seam; **TypeScript** for the web UI.
    Confirm both.
12. **First cloud and first sources.** Which provider gets the first shim, and which two or three
    sources' policy stewards can draft the first source profiles?
