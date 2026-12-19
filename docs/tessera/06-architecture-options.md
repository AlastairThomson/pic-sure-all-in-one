# 6. Architecture options

Three options were requested. Two were specified in the brief. The third is a proposal:

| | Option | One-line description |
|---|---|---|
| **A** | Portable open-source stack | Standard open-source components, on premises or on any cloud's virtual machines or Kubernetes |
| **B** | Cloud-agnostic core with provider shims | The same core, with each infrastructure dependency behind a port and a shim per cloud that uses the provider's managed services |
| **C** | Federated hub and nodes *(proposed)* | Each steward runs a node (itself A or B); a hub holding no participant-level data provides one catalog, one count and one cohort request across nodes |

The options are not rivals. A is B with the open-source shim. C is a topology whose nodes are A or
B deployments. The recommendation in [§6.6](#66-recommendation) follows from that.

## 6.1 Common to all options

**Logical components** — all Rust, one Cargo workspace, one binary (`tessera-server`) that runs
any subset of roles. A single host runs every role in one process; a large deployment runs each
role as its own autoscaled set.

| Role | Responsibility | State |
|---|---|---|
| `open-api` | Public catalog, search, variable profiles, open cohort building (protected aggregates only) | None |
| `api` | Authorized catalog, counts, cohorts, projects, tokens | Metadata store |
| `query` | Count, breakdown, distribution and statistics over index segments; separate pools for open and authorized callers | Local segment cache |
| `worker` | Snapshot extraction, ingest, index build, variable profiles, purge rewrites | None; tasks from the queue |
| `delivery` | FHIR rendering and bulk export, Data Connect, exports, Arrow Flight, live filter | Local row-group cache |
| `governance` | Policy decision point (advisory and binding), source profiles, evidence, authority ledger, overlay, epoch, obligations, notifications | Metadata store |
| `router` | Access requests: builder back end, co-signature, one submission per native authority, portfolio, decisions and amendments | Metadata store |
| `admin` | Steward and operator console API | Metadata store |

**Ports.** Every infrastructure dependency is a Rust trait with a conformance test suite:

| Port | Contract |
|---|---|
| `BlobStore` | Immutable objects, conditional writes, ranged reads, server-side encryption |
| `MetadataStore` | PostgreSQL wire protocol and semantics |
| `TableCatalog` | Apache Iceberg REST catalog |
| `QueryEngine` | Count, breakdown, distribution, member resolution, extraction ([§4.8](04-query-engine.md#48-engine-options)) |
| `JobQueue` | At-least-once delivery, visibility timeout, dead-letter |
| `EventBus` | Ordered publish and subscribe for epoch and lifecycle events |
| `KeyManager` | Envelope encryption, key rotation, key destruction |
| `SecretStore` | Read secrets, rotation notification |
| `IdentityProvider` | OpenID Connect discovery, token validation, token exchange |
| `EvidenceSource` | Pull or push verifiable evidence and revocations: passport visas, training, agreements, withdrawal feeds |
| `NativeAuthority` | Submit a structured access request to an authority's system; receive its decision and conditions |
| `CredentialVerifier` | Trust roots: issuer, signature, scope and validity of each evidence item |
| `EnvironmentAttestation` | Verify an execution environment's attested identity and controls |
| `OutputReview` | Hand a source's output rules to whatever reviews exports from an environment; receive the outcome |
| `SearchIndex` | Full-text and faceted search over the dictionary |
| `AuditSink` | Append-only write with write-once anchoring |
| `Telemetry` | OpenTelemetry traces, metrics, logs |
| `Notifier` | Email and webhook delivery |

A port is defined by semantics and tests, not by the lowest common API. Optional capabilities are
declared by the shim and used when present.

## 6.2 Option A — Portable open-source stack

```mermaid
flowchart TB
  subgraph clients["Clients"]
    web["Web UI"]
    sdk["SDKs"]
    raw["Plain HTTPS: MATLAB, SAS, curl"]
  end
  subgraph edge["Edge"]
    gw["Gateway + web application firewall"]
    idp["OpenID Connect broker"]
  end
  subgraph openplane["Open plane: no row-level access"]
    oapi["open-api"]
  end
  subgraph prot["Protected plane"]
    api["api"]
    query["query"]
    del["delivery"]
    gov["governance"]
    wrk["worker"]
  end
  subgraph state["State"]
    pg[("PostgreSQL")]
    obj[("S3-compatible object store")]
    mq[["NATS JetStream"]]
    kms["OpenBao"]
  end
  ext["Steward systems: passport broker, access-committee and withdrawal feeds"]
  web --> gw
  sdk --> gw
  raw --> gw
  gw -. "tokens" .- idp
  gw --> oapi
  gw --> api
  gw --> del
  oapi -- "protected aggregates only" --> query
  api --> query
  api --> gov
  api --> mq
  mq --> wrk
  query --> obj
  wrk --> obj
  del --> obj
  del --> gov
  api --> pg
  gov --> pg
  ext --> gov
  wrk -.- kms
  del -.- kms
```

| Concern | Component | Licence family |
|---|---|---|
| Orchestration | Kubernetes with Helm and Argo CD; Docker Compose for a single host | Apache-2.0 |
| Metadata store | PostgreSQL, operated by CloudNativePG | PostgreSQL, Apache-2.0 |
| Object store | Ceph Object Gateway or SeaweedFS | LGPL, Apache-2.0 |
| Table format and catalog | Apache Iceberg with Lakekeeper or Apache Polaris | Apache-2.0 |
| Engine | E1 embedded (DataFusion, Arrow, Parquet, Roaring); ClickHouse optional as E2 | Apache-2.0, MIT |
| Queue and events | NATS JetStream | Apache-2.0 |
| Identity broker | Keycloak | Apache-2.0 |
| Policy | Cedar | Apache-2.0 |
| Search | Tantivy, embedded | MIT |
| Keys and secrets | OpenBao | MPL-2.0 |
| Gateway | Envoy Gateway with Coraza rules | Apache-2.0 |
| Observability | OpenTelemetry Collector, Prometheus, Loki, Tempo, Grafana | Apache-2.0, AGPL-3.0 |
| Certificates | cert-manager | Apache-2.0 |

Licences and project health should be re-checked at selection time; object-store projects in
particular have changed terms in recent years.

**Deployment sizes**

| Size | Shape | Suits |
|---|---|---|
| Single host | Compose; all roles in one process; PostgreSQL; local-disk object store | Development, demonstrations, a small site |
| Standard | Kubernetes; three or more nodes; roles separated; replicated PostgreSQL and object store | A program with millions of participants |
| Large | Query and delivery pools on NVMe nodes, query workers assigned shard ranges; worker pool autoscaled on queue depth; about 10 TB of object storage plus the image store | The design scale: 250 million lives |

**Strengths.** No licence cost or vendor dependency. Runs air-gapped. One stack to learn, the same
on a laptop and in a data center. Meets "all open source" literally.

**Weaknesses.** The operator runs every stateful service, including object storage and PostgreSQL
at scale, and owns patching, backup and capacity. Elasticity is bounded by owned hardware.

## 6.3 Option B — Cloud-agnostic core with provider shims

```mermaid
flowchart LR
  subgraph core["Tessera core: identical on every platform"]
    dom["Domain roles: api, query, delivery, governance, worker"]
    ports["Ports: Rust traits + conformance suite"]
    dom --> ports
  end
  ports --> oss["Open-source shim"]
  ports --> aws["AWS shim"]
  ports --> az["Azure shim"]
  ports --> gcp["Google Cloud shim"]
  oss --> o1["Ceph or SeaweedFS, PostgreSQL, NATS, OpenBao, Keycloak"]
  aws --> a1["S3, Aurora PostgreSQL, SQS and SNS, KMS, EKS or ECS, Batch"]
  az --> z1["Blob Storage, PostgreSQL Flexible Server, Service Bus, Key Vault, AKS"]
  gcp --> g1["Cloud Storage, AlloyDB or Cloud SQL, Pub/Sub, Cloud KMS, GKE or Cloud Run"]
```

| Port | Open source | AWS | Azure | Google Cloud |
|---|---|---|---|---|
| `BlobStore` | Ceph, SeaweedFS | S3 | Blob Storage | Cloud Storage |
| `MetadataStore` | PostgreSQL | Aurora or RDS for PostgreSQL | Database for PostgreSQL Flexible Server | AlloyDB or Cloud SQL |
| `TableCatalog` | Lakekeeper, Polaris | Glue Iceberg REST, S3 Tables | Lakekeeper on AKS, or OneLake | BigLake metastore |
| `JobQueue` / `EventBus` | NATS JetStream | SQS / SNS or EventBridge | Service Bus / Event Grid | Pub/Sub |
| `KeyManager` | OpenBao transit | KMS | Key Vault or Managed HSM | Cloud KMS |
| `SecretStore` | OpenBao | Secrets Manager | Key Vault | Secret Manager |
| `IdentityProvider` | Keycloak | Cognito, or Keycloak | Entra ID | Identity Platform |
| Workload identity | Kubernetes service accounts, SPIFFE | IAM roles for pods | Managed identities | Workload Identity Federation |
| `SearchIndex` | Tantivy | Tantivy, or OpenSearch Service | Tantivy, or AI Search | Tantivy, or managed Elastic |
| `AuditSink` | Object-lock bucket | S3 Object Lock | Immutable blob storage | Bucket Lock |
| `Telemetry` | Prometheus, Loki, Tempo | CloudWatch, X-Ray | Azure Monitor | Cloud Monitoring, Cloud Trace |
| API compute | Kubernetes | EKS or ECS on Fargate | AKS or Container Apps | GKE or Cloud Run |
| Extraction compute | Kubernetes Jobs | Batch, on spot capacity | Container Apps Jobs or Batch | Batch or Cloud Run Jobs |
| Edge | Envoy, Coraza | Load balancer, WAF, Shield | Front Door, WAF | Cloud Load Balancing, Cloud Armor |
| `QueryEngine` pushdown (optional) | ClickHouse, Trino | Athena, Redshift | Fabric, Databricks SQL | BigQuery |
| Federal regions | On premises | GovCloud | Azure Government | Assured Workloads |
| Infrastructure as code | Helm | OpenTofu module | OpenTofu module | OpenTofu module |

Service names are as of writing and should be confirmed when each shim is built.

**How "core functionality does not change" is guaranteed**

1. **Dependency rule.** No provider SDK type appears outside a shim crate. A layering check in CI
   fails the build if a core crate depends on one.
2. **Port conformance suites.** Each port has tests that any shim must pass: ordering, at-least-once
   delivery, conditional writes, key destruction and so on.
3. **One behavioral suite.** The Gherkin features in [`features/`](features/) run unchanged against
   every profile. A release ships only if every supported profile is green
   ([`deployment_portability.feature`](features/platform/deployment_portability.feature)).
4. **Semantics, not features.** Where providers differ — queue ordering, storage consistency,
   conditional-write support — the core assumes the weaker guarantee or the shim compensates.
5. **Embedded engine by default.** E1 runs identically everywhere because it only needs
   `BlobStore`. Pushdown engines are opt-in and must pass the same differential tests.

**What each provider's capabilities add:** managed PostgreSQL, storage, keys and queues with
provider-backed durability; scale-to-zero for the open tier; spot capacity for extraction;
provider edge protection; inherited compliance controls; native confidential computing for
enclave-bound retrieval.

**Strengths.** Least operational burden per deployment. Elastic. Inherits provider authorizations.
A steward can deploy in the cloud their institute already uses.

**Weaknesses.** Three or four shims to build and keep green; a conformance environment per
provider; provider behavior drifts and must be tracked. Cost is usage-based and needs guardrails.

## 6.4 Option C — Federated hub and nodes

```mermaid
flowchart TB
  user["Investigator: web UI or SDK"]
  subgraph hub["Federation hub: no participant-level data"]
    hcat["Federated catalog and search"]
    broker["Count and cohort broker"]
    reg["Federated snapshot registry"]
  end
  subgraph n1["Node: Institute A, on premises (Option A)"]
    a["Tessera node, local governance"]
  end
  subgraph n2["Node: Program B, on AWS (Option B)"]
    b["Tessera node, local governance"]
  end
  subgraph n3["Node: Health system C, on Azure (Option B)"]
    c["Tessera node, local governance"]
  end
  user --> hcat
  user --> broker
  hcat -. "harvest metadata" .-> a
  hcat -.-> b
  hcat -.-> c
  broker -- "CDL out, protected aggregates back" --> a
  broker --> b
  broker --> c
  user -- "row-level retrieval, direct to each node" --> a
  user --> b
  user --> c
```

**How it works**

- **Nodes** are complete deployments inside each steward's boundary, with their own data, policies,
  source profiles, decision point, ledger and audit. A node works alone.
- The **hub** harvests public dictionary metadata, de-identified variable profiles and governance
  cards from nodes and serves one search. It can run the advisory pre-check against the nodes'
  published source profiles and route one access request to each node's native authority. Profiles already satisfy each node's disclosure floor before they leave
  it. The hub maintains the mapping from harmonized concepts to each node's local concepts.
- **Federated open cohorts.** The hub sends CDL to each node. Each node applies its own disclosure
  policy and returns protected aggregates. The hub sums them and shows an approximate total with a
  range that reflects suppressed cells.
- **Federated cohorts.** The hub forwards the request with the user's identity assertion. Each
  node evaluates the use context under its own source profiles and creates a local snapshot, or
  declines. The hub records a
  federated identifier mapping to the per-node UUIDs.
- **Retrieval.** The SDK reads the federated manifest and retrieves from each node directly,
  concatenating union-compatible tables. Row-level data never passes through the hub. Each node
  applies its own live filter.
- **Trust.** GA4GH Passports carry verifiable evidence between organizations. Hub and nodes authenticate
  each other with mutual TLS. A node may refuse any request and may leave at any time.

**Strengths.** Data stays with its steward, which matches how NIH Institutes and Centers and
health systems actually hold data. No single authorization boundary contains everyone's row-level
data. Adoption is incremental. Total scale is unbounded because each node carries only its own.

**Weaknesses.** Cross-node queries need harmonized concepts, which is curation work. Latency is
that of the slowest node. People present at two nodes cannot be de-duplicated without
privacy-preserving linkage. Operations and upgrades multiply. Summed noisy counts are less
precise than one count.

## 6.5 Comparison

| Criterion | A — Open source | B — Provider shims | C — Federated |
|---|---|---|---|
| Meets the scale envelope (250 million lives) | Yes, with owned hardware | Yes, elastically | Yes, per node |
| On premises / air-gapped | Yes | Through the open-source shim | Per node |
| Uses provider strengths | No | Yes | Per node |
| Operational burden | Highest per deployment | Lowest per deployment | Multiplied by nodes |
| Engineering to build | Baseline | Baseline + shims + conformance environments | Baseline + federation protocol + harmonization |
| Data sovereignty | Single custodian | Single custodian | Each steward keeps custody |
| Authorization boundary | One, operator-owned | One, largely inherited | One per node; hub is low-impact |
| Cross-dataset cohorts | Native | Native | Needs harmonized concepts |
| Cost profile | Capital and staff | Usage-based | Distributed among stewards |
| Main risk | Operating storage and databases at scale | Shim drift between providers | Harmonization and coordination |

## 6.6 Recommendation

Build **one codebase with the port architecture of Option B**, and deliver it in this order:

1. **Open-source shim first.** That is Option A, and it is the MVP. It is also the development
   and continuous-integration environment for everything else.
2. **Provider shims next**, starting with whichever cloud the first production steward uses. Each
   shim is accepted when the conformance and behavioral suites are green.
3. **Federation last**, as a protocol layered on working nodes. Design for it from the start:
   stable public identifiers, harmonized-concept mappings in the catalog, passport-based evidence
   and one governance vocabulary (BDGO) across nodes cost little early and are expensive to
   retrofit.

This yields all three options from one investment, and no option is a rewrite of another.
