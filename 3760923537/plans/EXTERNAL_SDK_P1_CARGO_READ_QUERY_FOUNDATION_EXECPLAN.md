# External SDK P1 Cargo Read Query Foundation

## Purpose / Big Picture

Add a safe read-only cargo inspection and query foundation for third-party mods. Cargo read/query comes before cargo transaction APIs so external integrations can observe current cargo facts without receiving any mutation handle, live container, launch participant, or backend/controller reference.

The expected outcome is a host-owned SDK cargo read provider that returns copied DTO snapshots and answers bounded queries over those snapshots.

## Scope

- Add public SDK cargo DTOs, query model, query result, and enums.
- Add a public read-only cargo provider interface.
- Add an optional host interface for cargo read provider access without expanding required `IShuttleExternalSDKHost` members.
- Add internal provider, snapshot builder, row builder, summary builder, and query evaluator.
- Expose cargo read access through `CompModularShuttleCore`.
- Update SDK feature keys, SDK info, and SDK API version.
- Update explicit compile includes.

## Non-Goals

- No cargo transaction API.
- No item consume, deposit, transfer, reserve, or queue mutation API.
- No transporter queue mutation.
- No launch manifest participant or launch rule provider.
- No pawn, medical, prisoner, mech, job, work, or reservation service.
- No declarative UI system.
- No combat, shield, weapon, power, or load-shedding provider expansion.
- No assembly slot/module placement tag system.
- No direct command executor, controller, cargo backend, `CompTransporter`, `ThingOwner`, `Thing`, `Pawn`, or `Map` exposure in public SDK DTOs.
- No gameplay balance changes, UI polish, AutoWorkTable changes, unrelated cargo/UI edits, or broad cargo backend refactor.
- No cargo mega-service or super-class. New responsibilities stay split across small DTO/provider/builder/evaluator classes.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_PROFILE_EXPRESSION_FOUNDATION_EXECPLAN.md`
- User PR request: `SDK-P1-03: External Cargo Read / Query API Foundation`

## Architecture Constraints

- Cargo truth remains behind the existing cargo backend/controller boundary.
- SDK cargo provider may build copied snapshots from existing cargo snapshots but must not mutate cargo state or expose live containers.
- Query operates over a safe copied snapshot, not directly over live transporters or holders.
- General SDK read snapshot remains summary-oriented; detailed cargo rows are provided through a separate cargo read provider.
- Snapshot building may internally inspect transient display objects from existing cargo snapshots to derive safe strings, but public DTOs must not contain those references.

## Touched Files

- `Source/API/SDK/ShuttleExternalCargoModels.cs`: cargo read/query DTOs and enums.
- `Source/API/SDK/ShuttleExternalSDKProviders.cs`: cargo provider and optional host interfaces.
- `Source/API/SDK/ShuttleExternalSDK.cs`: cargo provider/query facade methods and API version.
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`: cargo read/query feature keys.
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`: cargo read/query availability flags.
- `Source/Runtime/Modules/External/ExternalSDKCargoReadProvider.cs`: read-only provider.
- `Source/Runtime/Modules/External/ExternalSDKCargoReadSnapshotBuilder.cs`: builds safe cargo snapshots.
- `Source/Runtime/Modules/External/ExternalSDKCargoRowBuilder.cs`: maps existing cargo row snapshots to SDK rows.
- `Source/Runtime/Modules/External/ExternalSDKCargoSummaryBuilder.cs`: builds summary-by-def rows.
- `Source/Runtime/Modules/External/ExternalSDKCargoQueryEvaluator.cs`: evaluates bounded queries over snapshots.
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`: reports cargo read/query feature keys.
- `Source/Core/CompModularShuttleCore.cs`: implements optional cargo read host interface.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes.

## Migration / Save-Load Risk

No save/load risk. The new cargo DTOs are transient read snapshots and query results only. No Scribe labels, persisted fields, Def names, runtime state buckets, holder transfer records, world payloads, or migration behavior are changed.

## Implementation Plan / Milestones

### Milestone 1: Public Cargo Models

- Action: Add DTOs, enums, and provider/host interfaces.
- Verification: Public models use strings, numbers, booleans, SDK enums, and read-only copied lists only.

### Milestone 2: Internal Snapshot Builders

- Action: Adapt existing `ShuttleCargoSnapshot` regular/refrigerated rows into safe SDK cargo rows and summaries.
- Verification: Builder does not expose `DisplayThing`, backend, transporter, controller, or holder references.

### Milestone 3: Query Provider

- Action: Add provider and evaluator for bounded read-only queries.
- Verification: Query strings and row limits are clamped/soft-failed and query runs over copied rows.

### Milestone 4: Host and SDK Discovery

- Action: Expose optional host provider access and update SDK feature discovery to `1.3.0`.
- Verification: Existing `IShuttleExternalSDKHost` implementers are not forced to add members.

### Milestone 5: Validation and Closeout

- Action: Run build, diff hygiene, and forbidden-scope searches. Update this ExecPlan.
- Verification: Release build passes and searches show no forbidden cargo write API or live public DTO exposure.

## SDK-P1-03A: Cargo Read Truncation / Semantics Closeout

### Purpose

Clarify whether External Cargo Read and Query results are complete or row-limited. The cargo SDK keeps its current bounded row lists for performance, but third-party callers should be able to tell when detailed rows, summary rows, and query result rows are capped.

### Scope

- Add public completeness/truncation fields to `ShuttleExternalCargoReadSnapshot`.
- Add public completeness/truncation fields to `ShuttleExternalCargoQueryResult`.
- Compute source/returned row counts from the safe existing `ShuttleCargoSnapshot` projection.
- Preserve summary-by-def as a summary over returned rows, and explicitly expose when that summary is not complete relative to known cargo rows.
- Propagate source snapshot row truncation and result-row truncation through query results.
- Bump the SDK API patch version if the public SDK surface changes.

### Non-Goals

- No cargo transaction, consume, deposit, transfer, reserve, queue mutation, transporter mutation, or cargo logistics write API.
- No launch manifest participant or launch rule provider API.
- No pawn, medical, prisoner, mech, job, work, reservation, declarative UI, combat, shield, weapon, power, load-shedding, or placement tag expansion.
- No public live cargo, controller, backend, command executor, `ThingOwner`, `Thing`, `Pawn`, `Map`, or `CompTransporter` exposure.
- No UI polish, AutoWorkTable changes, gameplay balance changes, or broad cargo backend refactor.
- No cargo mega-service or super-class; keep responsibilities split across DTOs, snapshot builder, row builder, summary builder, and query evaluator.

### Semantics

- Row caps exist so external cargo reads remain bounded and suitable for occasional SDK polling instead of unbounded per-frame traversal.
- `RowsTruncated` means the existing safe cargo snapshot had more known item rows than the returned SDK row list includes.
- Query `SourceRowsTruncated` copies `RowsTruncated`; when it is true, query match counts are complete only for the evaluated snapshot rows, not necessarily for every live cargo item.
- Query matched counts cover all matched evaluated rows, while `Rows` is capped by the query row limit. `ResultRowsTruncated` indicates that matched rows exceeded returned rows.
- Summary-by-def continues to be built from returned rows. `SummaryByDefComplete` is false when source rows were capped or summary rows were capped.
- No write APIs are added; cargo remains read-only through copied DTOs.
- Deferred work: cargo transaction API, item reservation, consume/deposit/transfer, launch manifest participation, cargo logistics write services, pawn services, declarative UI, combat/shield/power expansion, and job/work providers.

### Milestones

- Add DTO fields and XML comments for read/query completeness.
- Update snapshot row counting and summary build result reporting.
- Update query result semantics and unavailable defaults.
- Run build, diff hygiene, and forbidden-scope searches.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

Search checks:

```powershell
rg -n "LegacyBridge" Source
rg -n "UI/V2|UI\.V2" Source
rg -n "cargo transaction|item consume|item deposit|item transfer|item reserve|launch participant|launch rule provider|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system|slot tag|placement tag" Source\API Source\Runtime\Modules\External
rg -n "ThingOwner|Pawn|Thing|Map|CompTransporter|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Created ExecPlan.
- [x] Added public cargo read/query models and interfaces.
- [x] Added internal provider/builders/evaluator.
- [x] Wired host access and SDK discovery.
- [x] Ran validation.
- [x] SDK-P1-03A: add cargo read/query truncation and completeness semantics.

## Surprises & Discoveries

- Existing `ShuttleCargoSnapshot` already contains regular loaded/assigned rows and refrigerated module rows. It also contains transient display references for internal UI rendering; the SDK row builder uses those internally only to derive safe strings/numbers and never exposes them.
- The general SDK read snapshot should stay lightweight. Detailed cargo rows are exposed through the separate cargo read provider rather than being appended to `ShuttleExternalReadSnapshot`.
- Medical bay patient payload mass is already included in cargo mass summary through existing cargo snapshot recalculation, but this PR does not expose patient rows because pawn services and pawn-like live details are out of scope.
- No suitable local unit-test harness was found for this public SDK surface. Validation is build plus static boundary searches.
- SDK-P1-03A found that the SDK cargo files are still untracked in git because the earlier P1 SDK work has not been committed yet. `git diff --check` still exits cleanly, but it does not inspect untracked file contents, so a targeted trailing-whitespace `rg` check was run on the P1-03A files.
- Summary-by-def still uses returned detailed rows as its source. Therefore `SummaryByDefComplete` is false when detailed cargo rows are capped, even if the summary row cap itself was not reached.

## Decision Log

- Use an optional SDK cargo host interface instead of adding required members to `IShuttleExternalSDKHost`.
- Public SDK cargo DTOs use `ItemDefName`/`ItemLabel` rather than `ThingDefName`/`ThingLabel` so the stable public SDK surface avoids live Verse terminology and passes stricter boundary searches.
- Query evaluation runs over a copied `ShuttleExternalCargoReadSnapshot`, not directly over cargo backend, transporters, holders, or controller internals.
- Keep the new implementation split into DTOs, provider, snapshot builder, row builder, summary builder, and query evaluator. No cargo mega-service was added.
- Regular assigned/queued cargo is represented as `AssignedToLoad` rows from the existing transporter queue snapshot. Blocked rows are rows not accepted by an active cargo region in the existing snapshot.
- SDK-P1-03A keeps row caps in place and exposes completeness metadata instead of traversing live cargo containers or building an unbounded complete result.
- SDK-P1-03A bumps `ShuttleExternalSDK.APIVersion` from `1.3.0` to `1.3.1` because public DTOs gained new truncation/completeness properties and constructor overloads.
- SDK-P1-03A keeps summary building in `ExternalSDKCargoSummaryBuilder` and adds a narrow `ExternalSDKCargoSummaryBuildResult`; no cargo super-class or write service was introduced.

## Outcome / Handoff

- Current state: implemented.
- Public SDK cargo types added:
  - `IShuttleExternalCargoReadProvider`
  - `IShuttleExternalSDKCargoHost`
  - `ShuttleExternalCargoLocationKind`
  - `ShuttleExternalCargoQueryScope`
  - `ShuttleExternalCargoReadSnapshot`
  - `ShuttleExternalCargoItemRowSnapshot`
  - `ShuttleExternalCargoSummaryByDefSnapshot`
  - `ShuttleExternalCargoQuery`
  - `ShuttleExternalCargoQueryResult`
- Public SDK facade additions:
  - `ShuttleExternalSDK.TryGetCargoReadProvider(...)`
  - `ShuttleExternalSDK.TryGetCargoReadSnapshot(...)`
  - `ShuttleExternalSDK.TryQueryCargo(...)`
- Internal implementation types added:
  - `ExternalSDKCargoReadProvider`
  - `ExternalSDKCargoReadSnapshotBuilder`
  - `ExternalSDKCargoRowBuilder`
  - `ExternalSDKCargoSummaryBuilder`
  - `ExternalSDKCargoQueryEvaluator`
- Host access:
  - `CompModularShuttleCore` implements `IShuttleExternalSDKCargoHost`.
  - The cargo provider is constructed internally from the existing controller, but the controller is not exposed through public SDK APIs.
  - `IShuttleExternalSDKHost` was not expanded with new required members, preserving source compatibility for other host implementers.
- Populated cargo facts:
  - Mass capacity, used/free mass, loaded/assigned/blocked/refrigerated stack and unit counts.
  - Regular loaded cargo rows.
  - Assigned/queued load rows.
  - Blocked rows from existing cargo-region snapshot assignment.
  - Refrigerated cargo rows from existing refrigerated module snapshots.
  - Per-row safe facts: row ID, location kind, item defName/label, stuff defName/label, category defName, quality string, count, mass, unit mass, nutrition, market value, corpse/perishable/refrigerated/assigned/blocked flags, blocked reason, and source label.
  - Summary-by-def rows with total/loaded/assigned/blocked/refrigerated unit counts and mass.
- Query support:
  - Scope filters: all known cargo, loaded only, assigned only, blocked only, refrigerated only.
  - Optional filters: item defName, category defName, stuff defName, quality, require refrigerated.
  - Include flags for loaded/assigned/blocked rows.
  - `MaxRows` is clamped to a safe upper bound; match counts still reflect all matched rows.
  - Oversized query strings soft-fail with unavailable query result instead of throwing.
- New SDK feature keys:
  - `external.cargo.read`
  - `external.cargo.query`
- SDK version:
  - `ShuttleExternalSDK.APIVersion` moved from `1.2.0` to `1.3.0` for SDK-P1-03.
  - `ShuttleExternalSDK.APIVersion` moved from `1.3.0` to `1.3.1` for SDK-P1-03A.
- SDK-P1-03A public read snapshot fields added:
  - `SourceRowCount`
  - `ReturnedRowCount`
  - `MaxReturnedRows`
  - `RowsTruncated`
  - `SummaryByDefSourceCount`
  - `SummaryByDefReturnedCount`
  - `MaxSummaryByDefRows`
  - `SummaryByDefTruncated`
  - `SummaryByDefComplete`
- SDK-P1-03A public query result fields added:
  - `EvaluatedRowCount`
  - `SourceRowsTruncated`
  - `ReturnedRowCount`
  - `MaxReturnedRows`
  - `ResultRowsTruncated`
- SDK-P1-03A snapshot truncation semantics:
  - `SourceRowCount` is computed from non-null rows in `ShuttleCargoSnapshot.Items` plus non-null rows in safe refrigerated module item snapshots.
  - `RowsTruncated` is true when `SourceRowCount > ReturnedRowCount`.
  - No deep cargo backend traversal or live cargo container traversal was added.
- SDK-P1-03A summary truncation semantics:
  - Summary rows are still built from returned detailed rows.
  - `SummaryByDefSourceCount` is the distinct item summary count before the summary cap over that returned-row source.
  - `SummaryByDefTruncated` is true when distinct summary rows exceed the summary cap.
  - `SummaryByDefComplete` is false when detailed rows were capped or summary rows were capped.
- SDK-P1-03A query truncation semantics:
  - `EvaluatedRowCount` is the number of snapshot rows inspected.
  - `SourceRowsTruncated` copies the source snapshot `RowsTruncated` value.
  - `MatchedStackCount`, `MatchedUnitCount`, and `MatchedMassKg` count all matched evaluated rows, not just returned rows.
  - `ResultRowsTruncated` is true when matched evaluated rows exceed returned rows.
- Intentionally unavailable/deferred:
  - Cargo transaction, consume, deposit, transfer, reserve, queue mutation, and cargo logistics write services.
  - Launch manifest participant and launch rule provider APIs.
  - Live cargo holders, transporters, backend, controller, command executor, or mutable rows.
  - Patient/pawn service rows and medical/prisoner/mech services.
  - Declarative UI, combat/shield/power expansion, and job/work providers.
- Performance/staleness note:
  - Cargo read snapshots are copied point-in-time projections over the existing cargo snapshot path.
  - Third-party mods should cache query results where possible and avoid heavy repeated calls from per-frame UI draw loops.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - SDK-P1-03A reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; it passed with 0 warnings and 0 errors.
  - `git diff --check -- ...` on this PR's relevant paths passed with exit code 0. Git reported line-ending normalization warnings only.
  - SDK-P1-03A reran `git diff --check`; it passed with exit code 0. Git reported line-ending normalization warnings only.
  - SDK-P1-03A ran `rg -n "[ \t]+$"` on the touched SDK cargo files and this plan; it returned no matches.
  - `rg -n "LegacyBridge" Source` returned no matches.
  - `rg -n "UI/V2|UI\.V2" Source` returned no matches.
  - `rg -n "cargo transaction|item consume|item deposit|item transfer|item reserve|launch participant|launch rule provider|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system|slot tag|placement tag" Source\API Source\Runtime\Modules\External` returned no matches.
  - `rg -n "ThingOwner|Pawn|Thing|Map|CompTransporter|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK` returned no matches.
  - SDK-P1-03A reran `rg -n "ThingOwner|Pawn|Thing|Map|CompTransporter|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK`; it returned no matches.
  - SDK-P1-03A narrow forbidden-scope searches on `Source\API\SDK` plus the ExternalSDK cargo implementation returned no cargo write API matches. The only narrow hit was internal `ShuttleController` usage inside internal provider/builder classes, not public SDK DTO/API exposure.
  - No existing `Source/Cargo`, UI, or AutoWorkTable files were edited for this PR.
  - No cargo write APIs were added.
