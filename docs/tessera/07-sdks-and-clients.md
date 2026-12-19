# 7. SDKs and clients

Target languages: **Python, R, Rust, Kotlin, C#, Swift** (macOS and iOS). Tools without an SDK —
MATLAB, SAS, Stata, Julia, shell — use the HTTPS API directly.

## 7.1 Strategy: one core, thin bindings

```mermaid
flowchart TB
  spec["OpenAPI 3.1 + CDL JSON Schema: the contract"]
  spec --> core["tessera-client: Rust core. Auth, retries, paging, CDL, Arrow decoding, governance notices"]
  core --> rust["Rust crate"]
  core --> py["Python: PyO3 + maturin"]
  core --> r["R: extendr"]
  core --> ffi["UniFFI interface"]
  ffi --> kt["Kotlin: JVM + Android"]
  ffi --> sw["Swift: macOS + iOS"]
  ffi --> cs["C# / .NET"]
  core --> wasm["WebAssembly: CDL validation in the web UI"]
  spec --> http["Plain HTTPS: MATLAB, SAS, curl"]
```

Six hand-written clients would diverge in exactly the places that matter here: paging, retries,
and how withheld rows and mid-download changes are reported. One Rust core carries that logic
once. Each binding is a thin, idiomatic surface.

| Language | Binding | Tabular return type | Package |
|---|---|---|---|
| Rust | The core itself, async | Arrow `RecordBatch` stream | crates.io |
| Python | PyO3, built with maturin, stable-ABI wheels | pyarrow Table; pandas or polars on request | PyPI, conda-forge |
| R | extendr | data frame or tibble through nanoarrow | CRAN (vendored crates) and r-universe binaries |
| Kotlin | UniFFI | Kotlin `Flow` of typed rows; Arrow Java optional | Maven Central (JAR and AAR) |
| Swift | UniFFI | `AsyncSequence` of rows; Arrow optional | Swift Package Manager, XCFramework |
| C# | UniFFI through a C# generator | `IAsyncEnumerable` of rows; Apache.Arrow optional | NuGet with per-runtime native assets |

Tables cross the language boundary through the Arrow C Data Interface, so there is no per-row
conversion cost in Python or R.

**Fallback.** UniFFI's C# generator is maintained outside the core UniFFI project. If it proves
unsuitable, the C# SDK is generated from the OpenAPI document as a pure .NET client that must pass
the same conformance suite. The same fallback applies to R if CRAN's rules for compiled Rust
become an obstacle: a pure-R client using `httr2` and `arrow`.

## 7.2 One surface in every language

Nouns and verbs are the same everywhere: `Client`, `Catalog`, `Query`, `Cohort`, `Snapshot`,
`Table`.

**Python**

```python
import tessera

tx = tessera.connect("https://tessera.example.org")   # device sign-in on first use
labs = tx.snapshot("3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b").table("lab_result").to_pandas()

print(labs.attrs["tessera"].withheld)   # {'access_not_current': 0, 'participant_revoked': 1}
```

**R**

```r
library(tessera)

tx   <- tessera_connect("https://tessera.example.org")
labs <- tx |> snapshot("3f2b6c1e-9d47-4e0a-8a55-0c1d2e3f4a5b") |> table("lab_result") |> collect()

withheld(labs)
```

**Rust**

```rust
let tx = tessera::Client::connect("https://tessera.example.org").await?;
let mut batches = tx.snapshot(uuid).table("lab_result").stream().await?;
while let Some(batch) = batches.try_next().await? { /* Arrow RecordBatch */ }
```

**Kotlin**

```kotlin
val tx = Tessera.connect("https://tessera.example.org")
tx.snapshot(uuid).table("lab_result").rows().collect { row -> /* ... */ }
```

**Swift**

```swift
let tx = try await Tessera.connect("https://tessera.example.org")
for try await row in tx.snapshot(uuid).table("lab_result").rows() { /* ... */ }
```

**C#**

```csharp
var tx = await Tessera.ConnectAsync("https://tessera.example.org");
await foreach (var row in tx.Snapshot(uuid).Table("lab_result").RowsAsync()) { /* ... */ }
```

**No SDK**

```matlab
opts = weboptions('HeaderFields', {'Authorization', ['Bearer ' getenv('TESSERA_TOKEN')]});
labs = webread([base '/v1/snapshots/' uuid '/export?table=lab_result&format=csv'], opts);
```

```sas
filename resp temp;
proc http url="&base/v1/snapshots/&uuid/data?table=lab_result" method="GET" out=resp
          oauth_bearer="&token";
run;
libname labs json fileref=resp;
```

The whole workflow is available, not only retrieval: search the catalog, read variable profiles,
build a cohort and size it anonymously, sign in, create a snapshot, wait for it, share it.

**EHR cohorts: FHIR first, tables when wanted**

An EHR snapshot is FHIR by default. Every SDK offers the same three ways to consume it:

```python
snap = tx.snapshot(uuid)

for obs in snap.fhir("Observation", code="http://loinc.org|4548-4"):   # FHIR resources, paged
    ...

snap.fhir_export("exports/", types=["Patient", "Condition", "Observation"])   # FHIR Bulk Data, NDJSON

labs = snap.table("measurement").to_pandas()          # the same data as an OMOP table
flat = snap.view("observation_flat").to_pandas()      # a flattened FHIR view
```

Resources are returned as plain dictionaries or as typed models where the language has an
established FHIR library; the SDK does not invent its own FHIR types. The tabular forms travel as
Arrow, so they remain the fast path for analysis at scale.

## 7.3 Authentication from scripts

| Situation | Mechanism |
|---|---|
| Interactive notebook or console | Device authorization; refresh token stored in the operating system's credential store |
| Batch job, scheduler, SAS or MATLAB | Personal access token from an environment variable; scoped, expiring, revocable |
| Hosted analysis platform | Token exchange on behalf of the signed-in user |
| Mobile and desktop apps | Authorization code with PKCE through the system browser |

A token only says who is asking. Grants are read from the authority ledger on every call, and the
call must come from an environment the grant lists. Inside a secure workspace the SDK picks up
the environment's attestation automatically; on an institution-managed system the environment is
registered once.

## 7.4 Governance behavior built into every SDK

- **Withheld rows** are surfaced with every table and every FHIR result (counts by reason class)
  and emitted as a warning the first time.
- **Consistent frames.** If the governance epoch changes during a paged download, the SDK restarts
  the download by default so the returned table reflects one effective view. Streaming callers can
  opt to continue and receive a change signal instead.
- **Change detection.** `snapshot.changed_since(etag)` uses a conditional request; no data moves
  when nothing changed.
- **Caching** is off by default. When enabled it is encrypted, bounded, and revalidated against
  the server before every use; if the server cannot be reached, the cache is not used.
- **Errors** are typed: not ready, no current access, environment not allowed, governance state
  unverifiable, quota exceeded. A refusal that comes from a policy decision carries its reasons and
  the unmet requirements, so a script or a person can see what would change it.
- **Pre-check from code.** `project.precheck(sources)` returns the same signal, unmet
  requirements and incompatible consent groups that the web UI shows.

## 7.5 User interface from any environment

| Surface | What it is |
|---|---|
| **Web application** | Open and authorized tiers. A TypeScript single-page application; CDL validation shared with the backend through the Rust core compiled to WebAssembly |
| **UI kit** | Framework-neutral web components: dictionary search, feasibility counts, cohort builder, snapshot browser. The web application is built from the same kit |
| **Notebook and IDE** | The kit packaged as a Jupyter widget and as an R htmlwidget and Shiny module. Building a cohort in a notebook cell yields the UUID in the kernel |
| **Native apps** | Kotlin, Swift and .NET SDKs include a host view that embeds the kit in the platform web view and bridges authentication. Native screens can be built directly on the SDK where a web view is not wanted |
| **Command line** | `tessera` CLI on the Rust SDK, for automation and operators |

If an all-Rust stack is preferred for the browser too, the kit can be written in a Rust
WebAssembly framework such as Leptos; the component boundaries are the same.

## 7.6 Conformance and release

- A language-neutral **conformance suite** — recorded request and response vectors plus the SDK
  scenarios in [`features/sdk/`](features/sdk/) — runs against every SDK on every commit.
- Semantic versioning. SDK major versions track the API major version. Every SDK ships from the
  same tagged commit.
- Supported platforms: Linux (glibc and musl), macOS and Windows on x86-64 and ARM64; iOS and
  Android for Swift and Kotlin.
- Further connectivity at low cost: an Arrow Flight SQL endpoint over snapshots would give ODBC
  and JDBC access to BI tools and to SAS without a bespoke driver.
