# Tessera — design specification

A design for a new system that reproduces the **shape** of PIC-SURE — open discovery, steward-run
access, row-level cohort building, cohort-by-UUID retrieval from scripts — without PIC-SURE's
code, tools or HPDS storage engine, and with one addition at its center: **every retrieval is
filtered by the caller's approvals and participants' consent at that moment.**

"Tessera" is a placeholder name. This folder is a specification; it contains no implementation.

## Contents

| # | Document | What it answers |
|---|---|---|
| 1 | [The shape and the requirements](01-shape-and-requirements.md) | What is being built, for whom, at what scale |
| 2 | [User stories](02-user-stories.md) | 119 stories in 13 epics, each with a target release |
| 3 | [Domain model and API](03-domain-model-and-api.md) | Entities, the cohort definition language, the snapshot contract, GetCohortData |
| 4 | [Query engine](04-query-engine.md) | How tens of millions of participants stay interactive without HPDS; three engine options |
| 5 | [Governance and security](05-governance-and-security.md) | Entitlements, live enforcement, consented versus real-world data, privacy, audit |
| 6 | [Architecture options](06-architecture-options.md) | A: open source · B: cloud-agnostic shims · C: federated — and how they relate |
| 7 | [SDKs and clients](07-sdks-and-clients.md) | Python, R, Rust, Kotlin, C#, Swift; plain HTTPS; embedded UI |
| 8 | [Implementation plan](08-implementation-plan.md) | Phases, gates, repository layout, tests, team, risks |
| 9 | [Traceability](09-traceability.md) | Which scenarios verify which story (generated) |
| — | [`features/`](features/) | 20 Gherkin feature files, 212 scenarios, written from the user's perspective |

## The design in ten decisions

1. **Two planes.** An open tier that can only ever obtain obfuscated counts, and a protected
   plane that holds all participant-level data.
2. **Stewards decide, the platform enforces.** Approvals arrive as GA4GH Passport visas,
   access-committee feeds or steward-entered grants. Nothing is approved locally.
3. **Access units.** The atom of authorization is a (dataset, consent group) or a
   (dataset, access tier). Every participant record belongs to exactly one.
4. **Bitmaps for counting, columnar files for extraction.** Participants get dense 32-bit
   ordinals; criteria become set algebra on compressed bitmaps; variables are read from Parquet.
   No bespoke database.
5. **Immutable data, mutable overlay.** Withdrawals, opt-outs, consent-group changes and
   suspensions live in a small versioned overlay applied to every answer, so they take effect in
   seconds without rebuilding anything.
6. **A snapshot is frozen; its view is live.** Creating a cohort stores a result pinned to a data
   release and returns a UUID. Each retrieval returns the stored rows the caller may see now, and
   says how many were withheld and why.
7. **Standards at the edges.** GA4GH Data Connect for retrieval, Passports for entitlement, DUO
   for use limitations, DRS for file links; OMOP CDM and FHIR bulk data for real-world data;
   Arrow and Parquet for speed.
8. **Governance profiles.** Consented research data and real-world EHR data differ in who may
   refuse, what must be transformed and what withdrawal means. A profile carries those
   differences; the engine does not change.
9. **Ports and shims.** Every infrastructure dependency is a Rust trait with a conformance suite.
   The open-source shim is Option A; provider shims make Option B; federated nodes are Option C.
   One codebase.
10. **One Rust client core.** Six SDKs bind to it, so paging, retries and governance behavior are
    identical in every language.

## Verification of this specification

- Every feature file parses with the reference Gherkin parser; every scenario has a When, a Then,
  a story tag and a release tag; every outline placeholder is defined.
- Every user story is covered by at least one scenario, and no scenario cites a story that does
  not exist. Re-check with:

  ```sh
  python3 docs/tessera/tools/build_traceability.py --check
  ```

- Every diagram renders.
- Performance figures in [§1.6](01-shape-and-requirements.md#16-scale-envelope-and-service-level-targets)
  and [§4.7](04-query-engine.md#47-sizing-estimates) are targets and estimates. Nothing has been
  measured; Phase 0 exists to measure them.

## Questions for the owner

1. **Third architecture.** Two options were specified; a federated hub-and-node topology is
   proposed as the third. Is that the intended third option?
2. **"Immediately."** Changes take effect within 60 seconds of the platform learning of them
   (about 5 seconds typically), and access is refused if state cannot be refreshed. Is that bound
   acceptable to the stewards you have in mind?
3. **Withheld-row reporting.** Should a response distinguish rows withheld for consent withdrawal
   from rows withheld for lapsed approval, or merge them?
4. **Identity across datasets.** A person in two datasets is counted as two participant records
   unless a steward supplies linkage. Acceptable for v1?
5. **Genomics.** Out of scope for v1 with an extension seam. Confirm.
6. **Browser language.** TypeScript is assumed for the web UI, sharing validation logic with the
   backend through WebAssembly. Is an all-Rust UI required?
7. **First cloud.** Which provider should receive the first shim?
8. **First stewards.** Which two or three programs can validate the access-unit model early?
