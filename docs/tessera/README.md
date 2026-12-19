# Tessera — design specification

A design for a new system that reproduces the **shape** of PIC-SURE — open discovery, steward-run
access, row-level cohort building, cohort-by-UUID retrieval from scripts — without PIC-SURE's
code, tools or HPDS storage engine, and with two additions: **cohort building moves in front of
authorization**, and **every retrieval is filtered by the caller's approvals and participants'
consent at that moment.**

"Tessera" is a placeholder name. This folder is a specification; it contains no implementation.

## Contents

| # | Document | What it answers |
|---|---|---|
| 1 | [The shape and the requirements](01-shape-and-requirements.md) | What is being built, for whom, at what scale |
| 2 | [User stories](02-user-stories.md) | 131 stories in 13 epics, each with a target release |
| 3 | [Domain model and API](03-domain-model-and-api.md) | Entities, the cohort definition language, the snapshot contract, GetCohortData as FHIR or tables |
| 4 | [Query engine](04-query-engine.md) | How 250 million lives stay interactive without HPDS; three engine options |
| 5 | [Governance and security](05-governance-and-security.md) | Entitlements, live enforcement, consented versus real-world data, disclosure policy, audit |
| 6 | [Architecture options](06-architecture-options.md) | A: open source · B: cloud-agnostic shims · C: federated — and how they relate |
| 7 | [SDKs and clients](07-sdks-and-clients.md) | Python, R, Rust, Kotlin, C#, Swift; plain HTTPS; embedded UI |
| 8 | [Implementation plan](08-implementation-plan.md) | Phases, gates, repository layout, tests, team, risks |
| 9 | [Traceability](09-traceability.md) | Which scenarios verify which story (generated) |
| — | [`features/`](features/) | 23 Gherkin feature files, 267 scenarios, written from the user's perspective |

## The design in twelve decisions

1. **Two planes.** An open tier that can only ever obtain protected aggregates, and a protected
   plane that holds all participant-level data.
2. **The open tier is a full cohort builder.** Anyone can search, read a de-identified profile of
   every variable, build a cohort with the complete criteria language, and see counts and
   distributions. Authorization is needed only for exact small counts and for rows.
3. **One disclosure floor.** No count of 10 or fewer, and no statistic over 10 or fewer
   participants, is revealed — directly, or by arithmetic on other published figures.
4. **Stewards decide, the platform enforces.** Approvals arrive as GA4GH Passport visas,
   access-committee feeds or steward-entered grants. Nothing is approved locally.
5. **Access units.** The atom of authorization is a (dataset, consent group) or a
   (dataset, access tier). Every participant record belongs to exactly one.
6. **Bitmaps for counting, columnar files for extraction.** Participants get dense 32-bit
   ordinals; criteria become set algebra on compressed bitmaps; variables are read from Parquet.
   No bespoke database.
7. **Immutable data, mutable overlay.** Withdrawals, opt-outs, consent-group changes and
   suspensions live in a small versioned overlay applied to every answer, so they take effect in
   seconds without rebuilding anything.
8. **A snapshot is frozen; its view is live.** Creating a cohort stores a result pinned to a data
   release and returns a UUID. Each retrieval returns the stored rows the caller may see now, and
   says how many were withheld and why.
9. **EHR data is stored in OMOP and delivered as FHIR.** FHIR R4 is the default form for EHR
   cohorts; GA4GH Data Connect tables are available for everything. FHIR is rendered from the
   OMOP columns at retrieval, so the two forms always agree and both pass the live filter.
10. **Governance profiles.** Consented research data and real-world EHR data differ in who may
    refuse, what must be transformed and what withdrawal means. A profile carries those
    differences; the engine does not change.
11. **Ports and shims.** Every infrastructure dependency is a Rust trait with a conformance suite.
    The open-source shim is Option A; provider shims make Option B; federated nodes are Option C.
    One codebase.
12. **One Rust client core.** Six SDKs bind to it, so paging, retries and governance behavior are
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

## Questions for the owner

1. **Open cohort counts: exact or perturbed above the floor?** Hiding counts of 10 or fewer
   protects a fixed table. It does not protect an interactive cohort builder, because two revealed
   counts can be subtracted to expose a small one. The specification therefore keeps variable
   profiles exact and adds a small, stable perturbation (±3) to interactive cohort counts, which a
   steward can switch off. Confirm, or choose exact counts and accept the risk
   ([§5.5](05-governance-and-security.md#55-disclosure-policy-for-aggregates)).
2. **The suppressed label.** The rule given reveals only counts above 10, so exactly 10 is hidden
   and the label is written "≤10". If the label must read "<10", either 10 becomes visible or the
   label misstates it.
3. **Zero.** Read literally, "10 or less" hides zero too, and that is what is specified. Showing
   zero would tell a visitor that nobody matches. Confirm.
4. **Per-life volumes.** About 2,000 events and 10 imaging studies per life are assumed. Real
   figures would replace the largest uncertainty in the sizing.
5. **FHIR version.** R4, with US Core profiles where de-identification leaves the required
   elements. Confirm.
6. **Third architecture.** Two options were specified; a federated hub-and-node topology is
   proposed as the third. Is that the intended third option?
7. **"Immediately."** Changes take effect within 60 seconds of the platform learning of them
   (about 5 seconds typically), and access is refused if state cannot be refreshed. Acceptable?
8. **Withheld-row reporting.** Distinguish rows withheld for consent withdrawal from rows withheld
   for lapsed approval, or merge them?
9. **Identity across datasets.** A person in two datasets is two participant records unless a
   steward supplies linkage. Acceptable for v1?
10. **Genomics** out of scope for v1 with an extension seam; **TypeScript** for the web UI.
    Confirm both.
11. **First cloud and first stewards.** Which provider gets the first shim, and which two or three
    programs can validate the access-unit model early?
