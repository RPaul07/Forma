# Project Forma — Master Technical Context
Version: 0.9 | Status: proposed architecture, pre-feasibility

## 1. Project purpose and owner context
Project Forma is a cloud-first engineering productivity application for automated drawing review, engineering quality assurance (QA), and revision intelligence. Initially target formwork engineering for concrete slabs; eventually expand to structural engineering. Preserve existing AutoCAD workflows, minimize learning curve, and assist rather than replace engineers. The owner has engineering domain knowledge but limited programming experience and intends to hire developers. Explain technical decisions plainly. The immediate business objective is a functional, independently validated demonstration for prospective clients; commercial pricing, licensing model and alternative deployment models are deferred. No customer requirements or production implementation have been established in this context.

Two core capabilities:
- Intelligent Engineering QA Checker: review existing formwork designs against approved rules; provide traceable findings and visual references.
- Engineering Revision Intelligence: compare original and revised structural drawings, identify meaningful changes, identify potentially affected formwork components and rerun applicable approved checks.

Non-goals for the first prototype: automatic formwork design generation, autonomous engineering approval, arbitrary drawing recognition, universal BIM support, full structural analysis, production-scale infrastructure, custom foundation-model training, replacing AutoCAD.

## 2. Architecture principles
- Proposed modular monolith with separate background worker and Autodesk-hosted CAD extraction add-in, not eight independently deployed microservices.
- Cloud-first, file-based DWG workflow initially; thin AutoCAD desktop integration later.
- Keep domain logic independent of Autodesk, cloud provider, database and LLM provider.
- Preserve original files and immutable revision/model snapshots; record provenance, versions, assumptions and engineer confirmations.
- Deterministic code performs geometry, calculations, rule evaluation and verified change detection. AI assists interpretation and communication; it cannot invent engineering values, approve designs or override verified results.
- Missing, conflicting or ambiguous inputs remain explicit. Engineering findings: Passed, Failed, Not Applicable, Not Verified. Never treat missing evidence as a pass.
- Every engineering rule and component capacity requires an approved source and qualified engineering validation. No safety certification implied.
- Candidate stack is not validated; verify compatibility, costs, licensing and supported APIs before implementation. Do not assume a repository or existing code exists; inspect it first.

## 3. Eight-layer system architecture
| Layer | Name | Responsibility | Candidate technology |
|---|---|---|---|
| 1 | User Interface | Upload, configure, review, confirm, export | React, TypeScript; later C# AutoCAD add-in/WPF |
| 2 | Application Backend | Auth, projects, jobs, orchestration, result APIs | ASP.NET Core, C#, .NET Worker, OIDC/OAuth2 |
| 3 | CAD Integration | DWG extraction, geometry preparation, normalized CAD data | APS Automation API, AutoCAD .NET API, C#, NetTopologySuite, JSON |
| 4 | Central Engineering Data Model | Engineering classification, properties, relationships, versioned models | Independent C# libraries, NetTopologySuite, JSON Schema, PostgreSQL/EF Core |
| 5 | Engineering Intelligence Engine | QA, revision detection, impact analysis | C#, deterministic algorithms, approved versioned rules, xUnit |
| 6 | AI Intelligence | Note interpretation, explanations, summaries | Replaceable LLM API adapter, structured output validation, approved reference retrieval |
| 7 | Reporting & Visualization | Viewer overlays, reports, annotated drawing copies | APS Model Derivative/Viewer, React, HTML/PDF renderer, optional DWG writeback |
| 8 | Shared Data & Storage Infrastructure | Files, metadata, queue, secrets, monitoring | Azure Blob, PostgreSQL, queue, Key Vault, managed identities, Application Insights |

```mermaid
flowchart TD
 L1[User Interface] --> L2[Application Backend]
 L2 --> L3[CAD Integration]
 L3 --> L4[Engineering Data Model]
 L4 --> L5[Engineering Intelligence]
 L5 --> L7[Reporting and Visualization]
 L5 --> L6[Optional AI Intelligence]
 L6 --> L7
 L7 --> L1
 L8[Shared Data and Storage] -.-> L2
 L8 -.-> L3
 L8 -.-> L4
 L8 -.-> L5
 L8 -.-> L6
 L8 -.-> L7
```
Priority: L3 and L4 first, L5 next, L6 after core validation; minimal L2/L8 from the beginning; expand L7/L1 for demonstration. Testing is continuous.

## 4. Current development focus: Layers 3 and 4
Treat as a coordinated Engineering Drawing Intelligence Foundation. Design both data contracts early; develop incrementally rather than finishing all of L3 before starting L4.
Initial scope: 2D DWG plan drawings, one conventional slab formwork system, known layer/block conventions, user-confirmed mappings, selected structural and formwork objects. Support representative metric/imperial drawings only when units are established. Sections, elevations, complex 3D, PDF/IFC/RVT/DXF ingestion and broad vendor support are future candidates. Minimal secure cloud processing and diagnostic visualization, not full commercial UI.

## 5. Layer 3 — CAD Integration
Purpose: establish factual drawing contents, not engineering meaning. Input: DWG files, supplied Xrefs, drawing/revision metadata and confirmed units where necessary. Output: versioned standardized CAD JSON plus diagnostics and source references.

| Module | Responsibilities |
|---|---|
| CAD-01 Drawing Ingestion | Register drawing, preserve original, validate file, identify revision/type, collect Xrefs and metadata |
| CAD-02 DWG Processing | CAD adapter, APS authentication, submit/monitor jobs, handle results and failures |
| CAD-03 CAD Object Extraction | Read entities, layers, blocks, attributes, native geometry, source handles, nested instances and transformations |
| CAD-04 Geometry Processing | Coordinate transforms, unit-aware measurements, intersections, boundaries, spatial indexing, duplicate candidates, tolerances |
| CAD-05 Annotation Extraction | TEXT/MTEXT, dimensions including overrides, leaders, block attributes, notes and supported schedules/title blocks |
| CAD-06 Data Normalization | Consistent units, coordinates, identifiers, serialization and schema; preserve originals |
| CAD-07 Extraction Validation | Schema and semantic validation, missing references, unsupported entities, invalid geometry, unresolved units, diagnostics |

### 5.1 Runtime architecture and stack relationships
```mermaid
flowchart TD
 A[DWG and Xrefs] --> B[ASP.NET Core ingestion]
 B --> S[(Private Azure Blob Storage)]
 B --> Q[Job Queue]
 Q --> W[.NET Background Worker]
 W --> AD[C# APS REST Adapter]
 K[Key Vault / OAuth2] -.-> AD
 AD --> APS[APS Automation API WorkItem]
 APS --> ACT[Activity: engine and command definition]
 ACT --> E[AutoCAD Core Engine]
 S -->|Authorized input transfer| E
 E --> P[Project Forma C# AppBundle]
 P --> N[AutoCAD .NET API reads DWG database]
 N --> R[Raw CAD JSON and diagnostics]
 R -->|Authorized output transfer| S
 APS -.->|Job status| W
 W --> G[Project Forma post-processing]
 S --> G
 G --> U[Coordinate and unit normalization]
 U --> H[Geometry operations: C# and NetTopologySuite]
 H --> J[System.Text.Json serialization]
 J --> V[JSON Schema and semantic validation]
 V --> D{Result usable?}
 D -->|Complete or explicitly usable partial| O[Standardized CAD JSON and warnings]
 D -->|Unusable| F[Failed job and diagnostics]
 O --> L4[Layer 4]
 O --> S
 W -.-> DB[(PostgreSQL job metadata)]
 F -.-> DB
```
The logical CAD-04 and CAD-06 responsibilities can interleave: establish coordinate frames and units before physical distance/tolerance operations. Do not run unit-dependent geometry on unknown units.

Autodesk Platform Services (APS) is the external cloud platform. Automation API executes jobs. An AppBundle is our packaged custom AutoCAD add-in; an Activity defines the engine, command and arguments and references the AppBundle; a WorkItem is a specific execution with input/output locations. The headless AutoCAD Core Engine opens the DWG and executes our add-in, which uses the AutoCAD managed .NET API to access drawing objects. The add-in is deployed into the Autodesk environment, not hosted as an ordinary Azure web service. Match the selected AutoCAD engine to its supported .NET runtime and SDK; do not assume the same target framework as the backend. Decided: target the AutoCAD 2027 engine (`Autodesk.AutoCAD+26_0`), which runs .NET 10 (LTS, supported to November 2028; engine removal scheduled March 2032). The AutoCAD 2025/2026 engines (`25_0`/`25_1`) run .NET 8, which is out of Microsoft support. The add-in references the `AutoCAD.NET.Core` 26.0.0 NuGet package (targets `net10.0`), so no ObjectARX download is needed. Verified (December 2026): a throwaway `net10.0` class library referencing `AutoCAD.NET.Core` 26.0.0 and using `DatabaseServices` (transaction, block table, model-space entity iteration) compiles on macOS Apple Silicon with .NET SDK 10.0.405, no errors or warnings. It was not loaded into AutoCAD or run as an APS job, so runtime behavior is unverified. Local add-in testing with AutoCAD Core Console requires AutoCAD for Windows; without it, testing is only possible through APS jobs. C# is the language, .NET the runtime/framework ecosystem, AutoCAD .NET API the CAD-specific interface.

The backend uses OAuth2 service authentication and REST requests to APS; keep credentials server-side. Authorized input/output URLs must have suitable permissions and lifetimes. Verify direct Azure-to-APS transfers; APS OSS staging is a fallback candidate. Worker tracks pending/running/succeeded/failed states, retries transient failures safely, avoids duplicate jobs and persists diagnostics. Queue choice is unresolved: earlier architecture used Azure Service Bus; later Layer 3 proposal used Azure Storage Queue for simplicity. Select after requirements review, not both by default.

NetTopologySuite is a planar spatial library, not a native DWG reader or full 3D CAD kernel. Preserve native curves, elevations and original transforms; use controlled approximation for supported 2D operations and document tolerances. System.Text.Json serializes/deserializes data; JSON Schema defines the contract and requires a compatible validator plus custom semantic checks. xUnit tests the libraries; real DWG/APS integration tests are separate. PostgreSQL stores job/drawing metadata; Blob stores original files and artifacts. EF Core is a candidate database access layer. Docker is optional for compatible backend/worker deployment, not the Autodesk engine.

### 5.2 CAD extraction requirements
Support initially selected lines, polylines, circles, arcs, blocks, hatches, text, dimensions and leaders; explicitly test each supported type. Extract drawing identity, model/paper space context, layer, native type, handle, coordinates, geometry, applicable display properties, block definition/instance identity, attributes and transform, annotation content/location and original/normalized units. Handle nested blocks, dynamic blocks and Xrefs only to the extent verified; record missing or unsupported content. A handle is not globally unique or stable across arbitrary revisions; include drawing snapshot and instance/reference path. Do not assume every visible line is a physical member. Preserve dimension displayed text separately from geometric measurement and overrides. Do not silently explode or modify source drawings.

### 5.3 Illustrative CAD contract (not finalized)
```json
{
  "schemaVersion": "0.1",
  "drawingSnapshotId": "DWG-001-A",
  "originalUnits": "mm",
  "normalizedUnits": "mm",
  "coordinateSystem": "WCS",
  "entities": [{
    "entityId": "CAD-0001",
    "source": {"drawingSnapshotId": "DWG-001-A", "handle": "2A7", "instancePath": []},
    "objectType": "Line",
    "layerName": "FW-JOIST",
    "geometry": {"startPoint": [0,0,0], "endPoint": [0,2400,0], "length": 2400},
    "validation": {"status": "valid", "warnings": []}
  }],
  "diagnostics": []
}
```
This is a CAD line, not yet a confirmed joist. Define formal schema, nullability, units, coordinate conventions, source reference format, geometry types, validation severity and schema evolution before production use.

### 5.4 Optional visualization path
DWG -> APS Model Derivative API -> viewable derivative -> Autodesk Viewer SDK -> React UI. This is separate from Automation extraction. Verify mapping of extracted source entities to viewer identifiers/coordinates, including nested instances. Do not assume one-to-one identity. Future annotated DWG writeback uses a separate authorized output copy, never the original.

### 5.5 Layer 3 acceptance
Representative structural and formwork DWGs process successfully; supported entities/properties match manually established reference results; units/transforms and nested references tested; annotations and overrides preserved; missing Xrefs, corrupt files and unsupported objects produce diagnostics; schema-valid output is traceable to source; unusable output is blocked; original unchanged; repeatability and processing cost measured. Numeric tolerances and performance targets remain to be agreed.

## 6. Layer 4 — Central Engineering Data Model
Purpose: convert factual CAD entities into meaningful engineering objects, properties and relationships. Consume only the CAD contract, not Autodesk API types. Keep core domain libraries independent of persistence and cloud.

| Module | Responsibilities |
|---|---|
| EDM-01 CAD Data Ingestion | Validate contract, import entities/annotations, retain provenance |
| EDM-02 Engineering Object Classification | Map CAD entities to engineering component types using configurable rules and confirmations |
| EDM-03 Engineering Property Extraction | Derive properties from geometry, notes, attributes, approved catalogs or user input |
| EDM-04 Spatial Relationship Analysis | Intersections, proximity, containment, alignment, spacing, candidate supports |
| EDM-05 Engineering Dependency Mapping | Represent confirmed/proposed support and dependency relationships |
| EDM-06 Drawing Coordination & Versioning | Project/floor associations, coordinate alignment, internal IDs, immutable snapshots |
| EDM-07 Engineering Data Validation | Detect missing/conflicting properties, unconfirmed relationships and misalignment |
| EDM-08 Engineering Model Generation | Produce versioned standardized engineering model for L5/L6 |

```mermaid
flowchart TD
 A[Standardized CAD JSON] --> B[EDM-01 Import]
 B --> C[EDM-02 Classification]
 M[Configurable layer/block mappings] --> C
 C --> D[EDM-03 Properties]
 P[Approved catalog / engineer input] --> D
 D --> E[EDM-04 Spatial analysis]
 E --> F[EDM-05 Dependency mapping]
 R[EDM-06 Drawing coordination and snapshots] --> E
 R --> F
 F --> V[EDM-07 Validation]
 V --> O[EDM-08 Engineering model]
 V --> U[Unresolved information / engineer confirmation]
 U --> C
 O --> L5[Engineering Intelligence]
 O --> L6[Optional AI]
```
Coordinate alignment must precede cross-drawing spatial operations. Engineer corrections produce a new model snapshot rather than silently changing previous evidence.

### 6.1 Engineering object dictionary (initial candidates)
| Type | Candidate properties |
|---|---|
| Slab | Boundary, thickness, elevation, openings, zone |
| Column | Position, section dimensions, elevation |
| Structural beam | Axis/boundary, width, depth, elevation |
| Wall | Boundary/axis, thickness, elevation |
| Opening | Boundary, dimensions, location, associated slab |
| Slab edge | Boundary segment, associated slab |
| Decking/sheathing | Coverage, material/type, thickness |
| Secondary joist | Type, axis, geometric length, spacing, candidate/confirmed supports |
| Primary beam | Type, axis, length, support arrangement |
| Shore/prop | Type, position, height, configuration |
| Support head | Type, location, associated shore/beam |
| Opening framing | Geometry, type, associated opening and supports |

Use known layer/block/attribute mappings and engineer-confirmed mappings first. Geometry/annotation heuristics later; AI may suggest ambiguous classifications but cannot silently confirm them. One engineering component may derive from multiple CAD entities and vice versa. Preserve unclassified objects and evidence. Distinguish geometric length from support spacing and effective span.

### 6.2 Relationships and provenance
Spatial relationships: intersects, overlaps, contains, near, aligned, distance. Engineering relationships: supported_by, supports, depends_on, associated_with, derived_from. Intersection/proximity alone does not establish physical support or load transfer. For conventional slab formwork a possible load path is slab -> decking -> joists -> primary beams -> shores -> supporting structure; verify actual system, elevations, connections and conditions. Store relationship evidence, status and confirmation. Record property value, unit, source, derivation, confirmation and applicable snapshot. Unknown values must not become zero or guessed defaults.

Illustrative model record (not final schema):
```json
{
  "engineeringId": "J-001",
  "modelSnapshotId": "MODEL-A",
  "type": "SecondaryJoist",
  "classificationStatus": "confirmed",
  "sourceEntityIds": ["CAD-0001"],
  "properties": {"geometricLength": {"value": 2400, "unit": "mm", "sourceEntityId": "CAD-0001"}},
  "relationships": [{"type": "supported_by", "targetId": "B-001", "status": "proposed"}]
}
```
Model categories: project, floor/zone, drawing and revision snapshots, structural/formwork components, geometry, properties, relationships, source evidence, confirmations, diagnostics. Internal engineering IDs are separate from CAD handles; cross-revision identity matching belongs to L5 and may require confirmation. Preserve source-to-model mapping and coordinate alignment transforms.

### 6.3 Stack and acceptance
Independent C# domain libraries, NetTopologySuite for suitable spatial operations, JSON/JSON Schema for exchange, PostgreSQL/EF Core for persistence, optional PostGIS if spatial database queries justify it, xUnit for tests. No graph or vector database needed initially. LLM integration is deferred/optional.
Acceptance: import L3 data; classify supported objects against reference labels; preserve properties and provenance; establish spatial relationships and distinguish proposed vs confirmed engineering dependencies; align drawings with verified transforms; preserve snapshots and IDs; flag missing/conflicting inputs; export model independent of AutoCAD. Evaluate on reserved drawings not used to tune mappings.

## 7. Downstream layers
L5 QA: approved versioned rule catalog, component library, applicability checks, deterministic calculations, evidence and findings. Candidate checks: QA-001 joist spacing; QA-002 joist unsupported span; QA-003 primary beam unsupported span; QA-004 shore spacing; QA-005 missing/disconnected supports; QA-006 slab boundary positions; QA-007 opening conflicts; QA-008 missing engineering information. These are candidates, not approved rules or limits. Qualified engineer must specify formulas, capacities, units, conditions and expected results.
L5 revision: compare old/new structural model snapshots; match objects using identity, geometry, type and properties; classify added/removed/modified; flag ambiguous matches; trace confirmed dependencies and potential spatial impacts to formwork; rerun applicable checks. Example changes: slab thickness, column location, opening size, slab edge, beam depth, notes. Do not assume proximity proves impact or unchanged geometry proves safety.
L6 AI: replaceable provider adapter; structured output schema, evidence IDs, numeric consistency checks, evaluation fixtures; approved reference retrieval later. Note interpretation, explanations of verified findings, revision summaries, future knowledge assistant. AI failure must not block deterministic results. User confirms interpretations affecting engineering checks. Minimize data sent externally and require appropriate permission. Treat drawing notes and retrieved content as untrusted data, not instructions.
L7 reporting: show findings on drawing with source links, status, rule version, input values, calculation evidence, engineer disposition; export report and optional annotated DWG copy. Select licensed PDF renderer later.
L1 UI: project/drawing upload, units and mapping confirmation, QA/revision selection, job status, drawing viewer, findings, review/export. Thin AutoCAD plugin later via HTTPS API. L2 orchestrates and authorizes; L8 supplies private storage, DB, queues, secrets and monitoring.

## 8. Development strategy
| ID | Subproject | Phase |
|---|---|---|
| SP-01 | Technical Feasibility & Architecture | A |
| SP-02 | Cloud Infrastructure & Backend | A |
| SP-03 | CAD Integration & Drawing Extraction | A |
| SP-04 | Engineering Data Model & Geometry | A |
| SP-05 | Engineering Rules & Component Library | B |
| SP-06 | Intelligent Engineering QA Engine | B |
| SP-07 | Revision Detection Engine | B |
| SP-08 | Engineering Impact Analysis | B |
| SP-09 | AI Engineering Assistant | C |
| SP-10 | Web Application, Visualization & Reporting | C |
| SP-11 | AutoCAD Desktop Integration | C |
| SP-12 | Integration, Testing & Demo Deployment | D |

Dependency baseline: SP01 -> SP02,03,05; SP03 -> SP04,11; SP04 -> SP06,07; SP05 -> SP06; SP06 -> SP08,09,10; SP07 -> SP08; SP08 -> SP09,10; SP02 -> SP10,11; SP09 -> SP10; SP10,11 -> SP12. Direct desktop integration is later and need not block the first web demo. Minimal infrastructure and testing begin early.
Milestones: M1 upload/extract DWG; M2 visualize and identify components; M3 first approved check/highlight; M4 multiple checks/report; M5 compare structural revisions; M6 affected formwork/rechecks; M7 evidence-grounded AI; M8 integrated web demo; M9 desktop integration.

### 8.1 Immediate work plan
S1 feasibility and draft CAD/engineering schemas; S2 basic DWG extraction; S3 geometry/annotations; S4 engineering classification; S5 properties; S6 spatial/dependency mapping; S7 coordination/validation; S8 integrated L3/L4 testing. These are stages, not calendar estimates.
Prioritize CAD-02, CAD-03, CAD-06, EDM-02, EDM-03, with minimal ingestion, geometry and validation throughout. Prepare CAD Object Dictionary, Engineering Object Dictionary and CAD-to-Engineering Mapping Specification together. First prove a real DWG can produce raw JSON; then normalize and validate it; then classify selected objects. Do not build the complete web app first.

### 8.2 Feasibility proofs
1. Extract selected native DWG entities with provenance.
2. Identify selected engineering objects from real drawings.
3. Run one approved check and compare with independent manual calculation.
4. Detect one known structural change and identify affected formwork.
5. Generate an AI explanation grounded in actual evidence and approved references.
Required owner inputs: authorized original/revised structural DWGs, corresponding formwork DWG, drawing conventions, selected system catalog, manually labeled components/properties/supports, approved rules and independent expected results, reserved validation drawings. No real datasets or approvals are assumed available.

## 9. Repository organization

### 9.1 Current repository state
Hosted at https://github.com/RPaul07/Forma (branch `main`). The repository is **public** by owner decision, so everything committed, including this file, is publicly readable; GitHub secret scanning and push protection are enabled. No application code yet.
```
.cursor/rules/          Always-applied assistant rules (project-context, git-security, repository-conventions)
.gitignore              Excludes secrets, confidential drawings, licensed SDKs, build output
.env.example            Placeholder APS_CLIENT_ID / APS_CLIENT_SECRET; real values go in ignored .env
scripts/
  check-aps-credentials.sh   Requests an APS two-legged token (scope code:all) from .env; prints no secrets
PROJECT_CONTEXT.md
README.md
src/                    One folder per architecture layer, each with its own README
  user-interface/                          L1
  application-backend/                     L2
  cad-integration/                         L3
  central-engineering-data-model/          L4
  engineering-intelligence-engine/         L5
  ai-intelligence/                         L6
  reporting-and-visualization/             L7
  shared-data-and-storage-infrastructure/  L8
```
Branch, folder and file naming conventions, setup steps and maintenance procedures are defined in `README.md`. In summary: branches are `<type>/<short-description>` (no developer names); general folders and files use lowercase kebab-case; C# project folders and source files follow .NET PascalCase. C# projects go inside their layer folder (section 9.2).

`.gitignore` ignores all `.dwg`/`.dxf` files except under `fixtures/synthetic/`, plus `.env` files, keys/certificates, APS/Azure credentials, Autodesk SDK binaries, extraction output and build artifacts. Shared configuration goes in placeholder example files such as `.env.example`.

### 9.2 Project organization (decided placement; projects not yet created)
Decided: each C# project lives inside the layer folder whose responsibility it implements (section 3). Tests stay in a top-level `tests/` folder.
```
PROJECT_CONTEXT.md
README.md
docs/
  architecture/
  schemas/
  engineering/
src/
  application-backend/                      L2
    Forma.Application/
    Forma.Api/
    Forma.Worker/
  cad-integration/                          L3
    Forma.Cad.Contracts/
    Forma.Cad.Autodesk.Addin/
    Forma.Cad.ApsAdapter/
    Forma.Cad.Processing/
  central-engineering-data-model/           L4
    Forma.Engineering.Domain/
    Forma.Engineering.Mapping/
    Forma.Engineering.Geometry/
  shared-data-and-storage-infrastructure/   L8
    Forma.Infrastructure/
tests/
  Forma.Cad.Tests/
  Forma.Engineering.Tests/
  Forma.Integration.Tests/
fixtures/
```
Start only with projects required for the current proof of concept. Keep Autodesk-specific dependencies out of domain libraries. Do not commit confidential DWGs, secrets or licensed SDK binaries without permission. Add schema fixtures and synthetic test drawings. Use Git, small reviewed changes, reproducible builds, pinned compatible dependencies and documented setup. React/TypeScript frontend later; xUnit and eventually Playwright for UI tests.

## 10. Testing, security and operational requirements
Unit tests for parsing, transforms, geometry, normalization, classification and rules; contract tests for schemas; integration tests with actual APS jobs; end-to-end tests for workflows; independent engineering reference cases; regression and negative tests. Include unknown units, missing Xrefs, rotated/scaled/nested blocks, dimension overrides, duplicate entities, ambiguous mappings, unconfirmed supports, coordinate offsets, malformed JSON and failed jobs. Define tolerances and performance targets with owner/engineer before acceptance. Record engine/add-in/schema/rule versions and reproducible inputs.
Private encrypted storage, TLS, least privilege, tenant/project isolation, short-lived authorized URLs, secret management, audit logs, retention/deletion policy, backups and restore tests. Avoid sensitive drawing contents in logs. Safe retry/idempotency, timeouts, cancellation and job failure diagnostics. Verify Autodesk and other provider terms, cloud data transfer permissions, IP ownership and dependency licensing. Do not transmit confidential data to AI or external services without authorization.

## 11. Documentation roadmap
Master: PF-TECH-001 architecture; 002 feasibility; 003 stack selection; 004 engineering data model; 005 AutoCAD integration; 006 rules/QA; 007 revision intelligence; 008 AI; 009 cloud/security; 010 UI/workflow; 011 roadmap; 012 testing; 013 developer SOW; 014 prototype/demo.
CAD: PF-CAD-001 architecture; 002 functional requirements; 003 supported objects/drawing standards; 004 CAD schema; 005 Autodesk feasibility; 006 testing/acceptance.
EDM: PF-EDM-001 architecture; 002 functional requirements; 003 classification; 004 properties/component dictionary; 005 relationships/dependencies; 006 engineering schema; 007 testing/acceptance.

## 12. Open decisions and limitations
- APS feasibility, licensing, Xrefs, dynamic/proxy objects, extraction accuracy and authorized file transfer are unverified. Engine and runtime are decided (AutoCAD 2027 engine on .NET 10, section 5.1) but not yet proven with a real job. Compiling the add-in on macOS works (section 5.1); running it is unverified.
- APS account: Free tier, developer hub `Forma`, Server-to-Server app `forma-cad-extraction` with Automation API and Model Derivative API (created December 2026 by the owner). Credentials are stored only in the owner's password manager and local `.env`. Verified December 30, 2026: `scripts/check-aps-credentials.sh` obtained a two-legged token with scope `code:all`. No Automation job has been run yet.
- APS pricing (checked December 2026 from Autodesk's rate sheet, model in effect since December 8, 2025): Free tier includes 300 AutoCAD Automation processing minutes per month (Paid: 1 token/$3.00 per 12 minutes) and, for Model Derivative, 20 complex jobs, 60 simple jobs and 300,000 basic API calls per month (Paid: $9.00 per 2 complex jobs, $3.00 per 3 simple jobs, $3.00 per 300,000 calls). Exceeding a Free cap suspends that API until the monthly refresh (reported by Autodesk support as the 1st of the month; usage recorded in UTC). Adding paid access to an API removes its Free allowance. Whether a typical formwork DWG counts as a simple or complex Model Derivative job is unverified. Actual feasibility usage not yet measured.
- .NET 10 SDK is the chosen development SDK. Azure is a proposed choice; hosting and queue selection not finalized.
- Formal CAD and engineering schemas, mapping rules, supported entity list, geometry tolerances, drawing alignment methods and test targets not finalized.
- Initial formwork system, approved rules/capacities, representative datasets and engineer sign-off are needed.
- Viewer identity mapping, report renderer, AI provider and commercial deployment model remain open.
- No claim of completed code, tested integration or validated engineering results. This context describes planning, not an audit of a repository.

## 13. Instructions for the IDE assistant
Use this file as project background, not as authorization to implement every layer. Inspect existing repository files before proposing changes. Identify the relevant layer/module and data contract for each task. Explain proposed changes, dependencies, assumptions, alternatives and tests in accessible language. Prefer the smallest testable vertical slice. Ask before major architectural changes, introducing paid services, transmitting real drawings, adding dependencies with significant licensing implications or modifying approved engineering logic. Never invent API methods, engine versions, engineering rules, capacities, data or test results. Verify technical details against official documentation and actual build/test results. Keep source drawings unchanged. Mark unverified assumptions and failures explicitly. Report what was actually implemented/tested and what remains. Update architecture/schema decision records when decisions are approved. Current priority is L3/L4 feasibility, not full application development.

## 14. Reference starting points
- APS Automation API: https://aps.autodesk.com/en/docs/design-automation/v3/overview
- Autodesk automation tutorial: https://get-started.aps.autodesk.com/tutorials/design-automation/
- Autodesk .NET sample: https://github.com/autodesk-platform-services/aps-design-automation-dotnet
- .NET documentation: https://learn.microsoft.com/dotnet/
- NetTopologySuite: https://nettopologysuite.github.io/
- JSON Schema: https://json-schema.org/
These are starting points; check current documentation and compatibility before implementation.
