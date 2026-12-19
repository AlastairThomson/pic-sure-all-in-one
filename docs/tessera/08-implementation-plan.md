# 8. Implementation plan

Durations and team size are planning assumptions for a first pass, not commitments. Each phase
ends at a gate defined by tests that already exist as Gherkin features.

## 8.1 Approach

- **Specification first.** OpenAPI, the CDL schema and the Gherkin features are written before
  code and are the acceptance criteria.
- **Walking skeleton, then depth.** A thin end-to-end path through every component by the end of
  Phase 1; later phases deepen it.
- **Modular monolith.** One binary with roles; crate boundaries enforce the architecture. Split
  roles into separate deployments when load requires, not before.
- **Synthetic data from day one.** No real participant data is needed until a steward onboards.
- **Measure before deciding.** The engine choice is made on benchmark evidence in Phase 0.

## 8.2 Workstreams

| # | Workstream | Owns |
|---|---|---|
| W1 | Contracts and product | OpenAPI, CDL schema, features, steward engagement |
| W2 | Engine | Index, query planning, extraction, delivery filter |
| W3 | Ingest and catalog | Model profiles, validation, releases, dictionary, search |
| W4 | Governance | Entitlement sources, policy, overlay, epoch, audit |
| W5 | Services | API roles, jobs, notifications, admin |
| W6 | Web UI and UI kit | Open and authorized applications, components |
| W7 | SDKs | Core client, bindings, conformance suite |
| W8 | Platform | Shims, deployment, CI/CD, observability, security engineering |
| W9 | Quality | BDD harness, differential and property tests, performance, privacy tests |
| W10 | Compliance | Control mapping, authorization package, privacy review |

## 8.3 Phases

```mermaid
gantt
  title Indicative schedule, assuming a January 2027 start
  dateFormat YYYY-MM-DD
  axisFormat %b %y
  section Foundations
  Phase 0 Foundations and engine bake-off :p0, 2027-01-01, 45d
  section MVP
  Phase 1 Walking skeleton               :p1, after p0, 75d
  Phase 2 Governance and live filter     :p2, after p1, 75d
  section Release 2
  Phase 3 Scale and operability          :p3, after p2, 70d
  Phase 4 Real-world data                :p4, after p3, 75d
  section Release 3
  Phase 5 Provider shims                 :p5, after p4, 70d
  Phase 6 SDK breadth, UI kit, federation :p6, after p5, 80d
```

Phases 4 and 5 can run in parallel with a larger team, shortening the schedule by about two
months.

### Phase 0 — Foundations and engine bake-off (about 6 weeks)

- Cargo workspace, CI, coding standards, architecture decision records.
- OpenAPI 0.1, CDL schema 0.1, port traits, the BDD harness running one scenario.
- **Synthetic data generator** at three tiers: S (100 thousand participants), M (5 million),
  L (50 million × 5,000 variables; 50 billion OMOP events), with consent groups and repeat measures.
- **Bake-off:** E1 prototype and ClickHouse on tiers M and L against the count, breakdown and
  extraction targets.

**Gate G0:** benchmark report; engine decision recorded; count p95 ≤ 1 s shown at tier L by at
least one engine, or the envelope renegotiated.

### Phase 1 — Walking skeleton (about 10 weeks)

- Ingest one tabular dataset with dictionary; publish a release.
- Dictionary search; open counts with the disclosure policy.
- Sign-in; a static entitlement source; exact counts.
- Create a wide snapshot; retrieve as Data Connect JSON and CSV.
- Python SDK: connect, retrieve to a DataFrame.
- Minimal web UI for both tiers. Docker Compose deployment.

**Gate G1:** every `@mvp` scenario in `discovery/`, `cohort/` and `retrieval/` passes on Compose
at tier S.

### Phase 2 — Governance and the live filter (about 10 weeks)

- Access units, projects, grants; passport and steward-grant sources; Cedar policies.
- Overlay, governance epoch, bounded staleness, fail-closed behavior.
- Live filter in delivery; manifest and governance headers; withheld-row reporting.
- Withdrawal API and steward console; tamper-evident audit; tier isolation.
- Personal access tokens. R SDK. Cohort-builder UI complete.

**Gate G2 — MVP:** every `@mvp` scenario passes; an external security review of the authorization
path finds no high-severity issue; a withdrawal is effective within 60 seconds under load.

### Phase 3 — Scale and operability (about 10 weeks)

- Sharded fan-out, segment caching and pre-warming, incremental index builds.
- Extraction at scale; Arrow Flight; Parquet export; conditional requests.
- Long and relational shapes; observation picking; snapshot retention, quotas, re-materialization.
- Helm chart, autoscaling, dashboards, backup and restore, zero-downtime release switch.
- Purge rewrites; notifications; rate limiting and anomaly detection.

**Gate G3:** `performance_and_scale.feature` passes at tier L on Kubernetes; restore drill meets
recovery objectives. **Option A is production-ready.**

### Phase 4 — Real-world data (about 10 weeks)

- OMOP CDM 5.4 profile: ingest, vocabulary hierarchy, concept sets, roll-up bitmaps.
- Temporal and index-event criteria; two-phase execution.
- Governance profiles and obligations: date shift, age and geography rules, protected categories,
  aggregate suppression, re-identification guard.
- OMOP relational output. FHIR ingest and bulk-data output. ATLAS import.
- Enclave-bound retrieval.

**Gate G4 — Release 2:** every `@r2` scenario passes; a privacy review signs off the
de-identification obligations.

### Phase 5 — Provider shims (about 10 weeks)

- Port conformance suites finalized.
- First provider shim and OpenTofu module, chosen by the first production steward; then the others.
- Conformance environment per provider in CI. Optional pushdown engine adapter.
- Cost guardrails and budgets.

**Gate G5:** the full behavioral suite is green on the open-source profile and on each provider
profile. **Option B is production-ready.**

### Phase 6 — SDK breadth, UI kit and federation (about 11 weeks)

- Rust SDK published; Kotlin, Swift and C# bindings; conformance suite across all six.
- UI kit as web components; notebook, Shiny and native host views; SQL search over snapshots;
  file links.
- Federation protocol: metadata harvest, federated counts, federated cohorts, federated manifest.
- Authorization package completed.

**Gate G6 — Release 3:** every scenario passes; a two-node federation demonstration across two
different profiles. **Option C is available.**

## 8.4 Repository layout

```
tessera/
├─ Cargo.toml                      workspace
├─ specs/
│  ├─ openapi/                     tessera.yaml: source of truth for the API
│  ├─ cdl/                         JSON Schema and examples
│  └─ features/                    Gherkin, moved here from this folder
├─ crates/
│  ├─ tessera-types                identifiers, errors, shared data types
│  ├─ tessera-cdl                  parse, validate, canonicalize, plan; no I/O; builds to WebAssembly
│  ├─ tessera-ports                traits and conformance suites
│  ├─ tessera-engine               E1: index segments, bitmap algebra, DataFusion execution
│  ├─ tessera-engine-clickhouse    E2 adapter
│  ├─ tessera-engine-pushdown      E3 adapters
│  ├─ tessera-governance           grants, policy, overlay, epoch, obligations
│  ├─ tessera-catalog              datasets, concepts, releases, search
│  ├─ tessera-ingest               model profiles, validation, index build
│  ├─ tessera-cohort               cohorts, snapshots, extraction orchestration
│  ├─ tessera-delivery             Data Connect, exports, Flight, live filter
│  ├─ tessera-audit                hash-chained log, anchoring
│  ├─ tessera-api                  HTTP routers, OpenAPI binding, problem details
│  ├─ tessera-shim-oss             open-source adapters
│  ├─ tessera-shim-aws | -azure | -gcp
│  ├─ tessera-client               SDK core
│  └─ tessera-ffi                  UniFFI interface
├─ bins/
│  ├─ tessera-server               roles selected at start-up
│  └─ tessera-cli
├─ sdks/                           python, r, kotlin, swift, dotnet, typescript
├─ ui/                             kit and web application
├─ deploy/                         compose, helm, tofu/{aws,azure,gcp}
├─ bench/                          data generator, load profiles
└─ docs/adr/
```

**Principal crates:** tokio, axum, tonic, arrow, parquet, datafusion, iceberg, object_store,
roaring, sqlx, cedar-policy, tantivy, openidconnect, utoipa, opentelemetry, async-nats, rustls
with aws-lc-rs, uniffi, pyo3, extendr; cucumber, proptest and criterion for tests.

## 8.5 Test strategy

| Layer | What | How |
|---|---|---|
| Behavior | Every user story | Gherkin features executed by cucumber-rs against an in-process harness, the Compose stack, and each deployment profile |
| Engine correctness | Bitmap and event plans | Differential tests against an independent SQL engine on generated data and generated CDL; property tests on set algebra and canonicalization |
| Governance | Authorization matrix | Tests generated from policies: every (role, action, access-unit state) combination; overlay timing tests; fail-closed fault injection |
| Privacy | Disclosure policy | Automated differencing and averaging attacks must not recover suppressed counts |
| Contract | API | Requests and responses validated against OpenAPI; backward-compatibility diff on every change |
| Ports | Shims | Conformance suite per port per shim |
| SDK | Six languages | Shared vectors and the SDK features |
| Performance | Targets in §1.6 | Load profiles at tiers M and L on every release candidate; regression budgets |
| Resilience | Failure modes | Fault injection: lost events, storage errors, node loss, partition from the metadata store |
| Security | Application and supply chain | Static analysis, dependency audit, fuzzing of parsers, dynamic scanning, external penetration test before G2 and G6 |
| Accessibility | Web UI | Automated and manual WCAG 2.1 AA checks |

Scenario tags drive the gates: `@mvp`, `@r2`, `@r3`, plus `@perf`, `@security`, `@portability`
and `@federation` for suites that need special environments.

## 8.6 Delivery pipeline

- Trunk-based development; every merge builds, lints, audits dependencies and licences, runs unit,
  differential and in-process behavior tests.
- Nightly: Compose and Kubernetes behavior suites, tier-M performance.
- Release candidates: every profile, tier-L performance, restore drill.
- Artifacts: signed minimal container images with software bills of materials and provenance;
  SDK packages for all registries from one tag.

## 8.7 Team

| Role | Count |
|---|---|
| Rust backend engineers (engine, services, governance) | 4–5 |
| Data engineer (ingest, OMOP and FHIR, synthetic data) | 1–2 |
| Front-end engineers | 2 |
| SDK engineer | 1–2 |
| Platform and security engineer | 1–2 |
| Test engineer | 1 |
| Product owner / analyst with data-governance background | 1 |
| UX designer; security and compliance lead | part-time each |

With roughly 11–13 people the indicative schedule is about 16 months to Release 3, with an MVP at
about 6 months and a production-ready Option A at about 9.

## 8.8 Risks

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Embedded engine misses latency targets at tier L | Medium | High | Phase 0 bake-off; ClickHouse adapter as fallback behind the same trait |
| Iceberg write support in Rust is insufficient | Medium | Medium | Keep index segments and snapshots on plain Parquet with our own manifest; use Iceberg only for the curated fact store, written if necessary by an external engine |
| Entitlement sources cannot notify changes promptly | High | Medium | Per-source staleness bounds, visible to stewards; direct steward API for withdrawals |
| Stewards' rules do not fit the access-unit model | Medium | High | Validate the model against three real stewards during Phase 0 and 1 |
| Open-count privacy judged insufficient | Medium | High | Configurable policy; sensitive-variable exclusion; differential-privacy option; privacy review at G2 |
| Temporal queries too slow at scale | Medium | Medium | Two-phase plan; precomputed first-occurrence indexes; asynchronous execution with progress |
| C# or R binding toolchain problems | Medium | Low | Generated pure-language fallback passing the same conformance suite |
| Shim drift between providers | Medium | Medium | Conformance environments in CI; narrow ports; embedded engine everywhere |
| Authorization process delays production | High | High | Start control mapping in Phase 1; inherit provider controls; involve the authorizing official early |
| Federation harmonization underestimated | High | Medium | Federation last; begin with a small shared set of harmonized concepts |
| Scope growth toward genomics | Medium | Medium | Extension seam defined; explicitly out of scope for v1 |

## 8.9 Decisions to record

| # | Decision | Proposed |
|---|---|---|
| ADR-001 | Query engine | E1 embedded, subject to gate G0 |
| ADR-002 | Participant identity | Stable 32-bit ordinals per participant record; shards of 2²⁰ |
| ADR-003 | Snapshot semantics | Frozen content with a live filter; never grows |
| ADR-004 | Access model | Access units; immutable data with an epoch-versioned overlay |
| ADR-005 | Policy engine | Cedar, behind a trait |
| ADR-006 | Retrieval contract | GA4GH Data Connect per snapshot, plus Arrow and Parquet |
| ADR-007 | Service structure | Modular monolith with roles |
| ADR-008 | Portability | Ports with conformance suites; open-source shim first |
| ADR-009 | SDKs | One Rust core with bindings; generated fallback |
| ADR-010 | Table format | Parquet everywhere; Iceberg for the curated fact store |
| ADR-011 | Tier isolation | Open tier calls one obfuscated-count operation; no storage access |
| ADR-012 | Third architecture | Federated hub and nodes |

## 8.10 First ten working days

1. Confirm the assumptions in [§1.8](01-shape-and-requirements.md#18-assumptions-to-confirm) and
   the third architecture option.
2. Name two or three stewards to validate the access-unit model against.
3. Stand up the workspace, CI and the BDD harness with one passing scenario.
4. Draft OpenAPI and CDL 0.1 from sections 3.2–3.5.
5. Build the tier-S and tier-M synthetic data.
6. Start the two engine prototypes for the bake-off.
