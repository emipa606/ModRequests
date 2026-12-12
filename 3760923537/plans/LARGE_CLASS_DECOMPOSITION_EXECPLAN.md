# Large-Class Decomposition ExecPlan

## Purpose / Big Picture

This ExecPlan defines a staged, risk-ranked path for continuing large-class decomposition after the completed UI, cargo, cold cargo, and medical treatment helper extraction phases.

The goal is maintainability through small, behavior-preserving extractions. This is not a feature plan and not a rewrite plan. Each future code milestone must keep the existing runtime behavior stable, respect the shuttle architecture boundaries, and update the old-style project file for every new `.cs` file.

Current execution status: LC-01 Surface Shield fallback visual helper extraction, LC-02-stage1 Dialog page menu/availability extraction, LC-02A Assembly Action Router read-only helper extraction, LC-03A Assembly Removal read-only target/blocker extraction, LC-04A/LC-04B MedicalBay treatment extraction, LC-05A/LC-05B AutoWorkTable extraction, LC-06A/LC-06B/LC-06C/LC-06D/LC-06E-1/LC-06F-1/LC-06F-2A/LC-06F-2B/LC-06G/LC-06G-R/LC-06H/LC-06I/LC-06I-R/LC-06I-R2/LC-06J-1/LC-06J-1-R/LC-06J-3A/LC-06K/LC-06L/LC-06L-R/LC-06M/LC-06M-R/LC-06N/LC-06O-1/LC-06O-2/LC-06P-1/LC-06Q-1/LC-06Q-1-R/LC-06R-1/LC-06R-1-R/M7A/M7B/M7C/M7D/M7D-G/M7H/M8A/M8A-cleanup/M8B/M8B-cleanup/M8C/M8D/M8E/M8F-cleanup-1/M8F-cleanup-2/M8D-real/M9A Habitat low-risk and medium/high-risk boundary extractions, audits, mechanical feature-folder moves, LaunchTransfer export-group extraction/cleanup, restore-group extraction/cleanup, rollback-group extraction, dev restore folder organization, LaunchTransfer facade consolidation, access slimming cleanups, top-level Dev restore service extraction, and nested compatibility adapter removal are implemented. Remaining LC-02 dialog cache/page dispatch extraction is a future milestone.

Surface Shield M10A through M10H helper extraction is implemented through fallback rendering, diagnostics, dev gizmos, mesh/material caches, config, hull alpha mask cache, geometry helper extraction, and transient visual type migration.

## Scope

This plan covers:

- identifying current large-class hotspots from the source tree
- classifying candidates into low, medium, and high-risk queues
- defining safe sequencing for future decomposition work
- defining validation and manual-test requirements for each risk lane
- choosing the first future code milestone only

## Non-Goals

This plan does not authorize:

- source code changes during plan creation
- XML, Def, localization, or save key changes
- Scribe label changes
- `ShuttleProfile` persistence
- UI direct writes to assembly, runtime, cargo, holder, or backend internals
- Bridge business orchestration
- movement of core `ThingOwner` transfer logic without a dedicated holder-transfer matrix
- launch/load/unload/refrigerated launch transaction rewrites in low-risk phases
- cargo, holder, launch, rollback, or recovery behavior changes without a high-risk phase plan

## Source Of Truth / Context

Read and follow:

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/TECH_DEBT.md`
- `plans/REFACTOR_PHASE_SUMMARY.md`
- `plans/UI_REFACTOR_PHASE_SUMMARY.md`

Relevant completed work:

- UI/read-model/page splits through Phase 54.
- Cargo broker query/matcher/planner/preflight/take primitive extraction.
- Cold cargo query/matcher/preflight/auto-transfer planner extraction.
- Medical treatment query/preflight/diagnostics extraction.
- Holder transfer helpers and adapters extracted in earlier refactor phases.

## Architecture Constraints

- `AssemblyState` remains installed topology and static per-instance configuration.
- `ShuttleProfile` remains a rebuildable, non-persisted capability snapshot.
- `RuntimeState` remains durable live runtime truth.
- UI reads only through read models/read ports and writes only through commands.
- Bridge classes remain adapter-only and must not own business policy, transactions, rollback, or orchestration.
- Cargo truth stays behind cargo backend/controller/service boundaries.
- Holder transfer transaction, restore, rollback, quarantine, and emergency recovery remain high-risk and require full manual coverage before movement.
- Public command/API surfaces must remain stable unless a dedicated API plan says otherwise.
- Use older C# syntax compatible with .NET Framework 4.7.2; avoid records, file-scoped namespaces, target-typed `new`, switch expressions, nullable annotations, top-level statements, `init`, global usings, and modern collection expressions.
- For every new `.cs` file, update `Source/CMC_Shuttle_Extension.csproj` with exactly one explicit `<Compile Include="..." />`.

## Current Source Hotspot Snapshot

Largest current `.cs` files observed from the source tree:

- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`: 1598
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`: 1573
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`: 1430
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`: 1408
- `Source/Launch/ElectricShuttleLaunchService.cs`: 1382
- `Source/Cargo/ShuttleCargoResourceBroker.cs`: 1368
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs`: 1305
- `Source/Comps/CompShuttleHolderLaunchTransferState.cs`: 1290
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`: 1244
- `Source/UI/V2/Tutorial/ShuttleControlTutorialLibrary.cs`: 1206
- `Source/Medical/MedicalBayTreatmentService.cs`: 1165
- `Source/UI/V2/ShuttleControlSettingsPage.cs`: 1159
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`: 1145
- `Source/Comps/CompShuttleMechChargerOccupancy.cs`: 1141
- `Source/Comps/ShuttleHolderLaunchManifest.cs`: 1135
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`: 1122
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs`: 1118
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.DevTests.cs`: 1101
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`: 1100
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`: 1061
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`: 1060
- `Source/Comps/MedicalBay/MedicalBayLaunchTransferAdapter.cs`: 1047
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.Recovery.cs`: 1043
- `Source/Core/ShuttleMedicalBayReadModelBuilder.cs`: 1021
- `Source/Medical/MedicalBayProcedureService.cs`: 1020

## Target Classification

### 1. Low-Risk Pure / Helper / UI Extraction

These are candidates for early extraction if each milestone preserves behavior and only moves pure helpers, drawing helpers, formatting, local UI cache helpers, or read-only builders.

- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`
  - Candidate seams: install candidate grouping, translated menu text helpers, action availability labels, read-only guard formatting, dialog/menu construction helpers.
  - Keep command execution and command result handling in the router until a later phase.
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`
  - Candidate seams: UI cache timing helper, page-body dispatch helper, page availability helper, safe read-model fallback helper, animation draw routing.
  - Keep window lifecycle and page composition ownership in the dialog.
- `Source/UI/V2/ShuttleControlSettingsPage.cs`
  - Candidate seams: section drawers, setting row renderers, local display formatters.
  - Keep command invocation paths unchanged.
- `Source/UI/V2/Tutorial/ShuttleControlTutorialLibrary.cs`
  - Candidate seams: static step data groups, target lookup tables, tutorial text grouping.
  - No tutorial state or page command changes.
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs`
  - Candidate seams: pure fallback draw geometry, material/alpha helpers, debug text formatting.
  - Avoid changing rendering order, asset fallback warnings, or visual cache ownership.
- `Source/UI/V2/ProcessingPage/ShuttleProcessingReadModelFormatter.cs`
  - Candidate seams: pure text/number/status formatting.
  - No read-model shape or localization key changes.
- `Source/UI/V2/ShuttleControlCargoPage.cs`
  - Candidate seams: `ShuttleCargoUIProfiler` extraction, profiling text formatting.
  - No cargo action, cache lifecycle, or read-model timing changes.
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
  - Candidate seams: read-only projection helpers, ammo display projection helper, shield read-model projection helper.
  - No runtime state mutation, no command behavior changes.
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
  - Candidate seams: read-only status builders and formatting helpers.
  - No weapon command routing changes.

### 2. Medium-Risk Service Boundary Extraction

These candidates touch command boundaries, runtime service ownership, profile aggregation, or cross-service validation. They should start with query/preflight/planner helpers only and preserve public APIs.

- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`
  - Candidate seams: read-only removal preflight, refund preview planning, status formatting, worker eligibility helpers.
  - Defer refund `ThingOwner`, drop, destroy, and completion mutation to a later reviewed phase.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`
  - Candidate seams: recipe selection preflight, production status planning, read-only interval checks.
  - Defer ingredient consume, product deposit, staged ingredient destruction, and state mutation.
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`
  - Candidate seams: numeric contribution sanitizer helpers and issue formatting helpers.
  - Coordinate with `Docs/TECH_DEBT.md` before changing segment/profile issue scope behavior.
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`
  - Candidate seams: read-only research/compatibility guard helpers and message builders.
  - Keep assembly mutation, profile dirty timing, cargo-sensitive removal gates, and command result semantics in the handler until reviewed.
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`
  - Candidate seams: external runtime context creation, diagnostics formatting, runtime state type guards.
  - Preserve public third-party API behavior and failure isolation.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs`
  - Candidate seams: read-only ammo source lookup, reload eligibility, projected reload state.
  - Defer cargo resource take, job/reload state mutation, and irreversible ammo consumption.
- `Source/Medical/MedicalBayTreatmentService.cs`
  - Candidate seams: only additional pure status/planning helpers if any remain after Phase 62.
  - Keep `TendUtility.DoTend`, `SplitOff`, loaded cargo medicine take/rollback/commit, and recovery in place.
- `Source/Medical/MedicalBayProcedureService.cs`
  - Candidate seams: procedure read-only eligibility, display status, non-mutating plan preview.
  - Defer surgery, runtime state mutation, cancellation, and recovery.

### 3. High-Risk Launch / Cargo / Holder Transaction Extraction

These targets contain `ThingOwner` mutation, launch handoff, rollback, recovery, Scribe-sensitive state, or irreversible destruction. They must not be moved by low/medium phases.

- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`
  - Contains refrigerated launch transfer `Take`, `TryAdd`, staging, rollback, and fallback recovery.
  - Requires a dedicated refrigerated cargo launch transfer matrix before any executor extraction.
- `Source/Launch/ElectricShuttleLaunchService.cs`
  - Contains launch orchestration, skyfaller preparation, cleanup, `DestroyMode.Vanish`, held thing recovery, and map drop fallback.
  - Critical launch transaction surface; plan-only before code movement.
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
  - Remaining high-risk areas include immediate destroy consume, destination `TryAdd`, deposit, transfer, rollback, and recovery.
  - Previous low-risk helpers are done; further movement requires manual review.
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`
  - Remaining executor/rollback paths contain `Take`, `TryAdd`, notify, and recovery.
  - Do not continue until cold transfer executor/rollback has its own phase matrix.
- `Source/Cargo/LaunchCargoTransaction.cs`
  - Cargo launch rollback/commit and source transporter destruction are critical.
- `Source/Comps/CompShuttleHolderLaunchTransferState.cs`
  - Scribe labels, holder roots, emergency recovery holders, and dev staging containers are persistence-sensitive.
- `Source/Comps/ShuttleHolderLaunchManifest.cs`
  - Dense Scribe label carrier; no label movement or renaming without migration plan.
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.Recovery.cs`
  - Emergency holder recovery with multiple `ThingOwner` paths.
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.DevTests.cs`
  - Dev transfer tools mutate test holders and staging holders; only split after full DevMode coverage.
- `Source/Comps/MedicalBay/MedicalBayLaunchTransferAdapter.cs`
- `Source/Comps/PrisonCell/PrisonCellLaunchTransferAdapter.cs`
- `Source/Comps/MechCharger/MechChargerLaunchTransferAdapter.cs`
- Habitat launch restore services under `Source/Comps/Habitat/LaunchTransfer/*`
  - All are holder-transfer surfaces and need holder matrix coverage before meaningful executor movement.
  - Future Habitat LaunchTransfer work: extract `HabitatLaunchTransferTransaction` only after partial boundaries stabilize and after a dedicated holder/cargo/launch transfer matrix is approved.

## Planned Milestones

### LC-00: Docs-Only Plan Creation

Status: complete when this file is created.

Touched files:

- `plans/LARGE_CLASS_DECOMPOSITION_EXECPLAN.md`

Verification:

- `git diff --check`

No source build is required for LC-00 because no source code changes are made.

### LC-01: Surface Shield Fallback Visual Helper Extraction

First implemented code milestone.

Target:

- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs`

Allowed:

- extract pure fallback math, easing, deterministic random, low-shield flicker, tuning clamp, tier/count, and color helper logic
- keep `CompModularShuttleSurfaceShieldVisual` as the RimWorld `ThingComp` lifecycle owner
- keep PostDraw, CompTick, pulse lifecycle, material/shader/asset bundle behavior, fallback material use, DevMode restore behavior, and visual tuning constants unchanged
- keep thin wrappers in the comp when moving a method would otherwise require broad private field exposure
- update `Source/CMC_Shuttle_Extension.csproj` for every new helper file

Forbidden:

- no XML, Def, localization, save key, or Scribe label changes
- no runtime state changes
- no launch, cargo, holder transfer, UI, command, or bridge changes
- no shader name, material property name, asset bundle, or visual tuning constant changes
- no new public API
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- Not required for LC-01 because it remains visual-helper extraction and does not touch holder, cargo, launch, save/load, rollback, recovery, or destruction behavior.

### LC-02: Dialog Control UI Cache/Page Dispatch Extraction

Candidate target:

- `Source/UI/V2/Dialog_ShuttleControlV2.cs`

Extract only cache timing helpers, page dispatch helpers, and safe read-model fallback helpers. Keep window lifecycle and page composition in the dialog.

### LC-02A: Assembly Action Router Read-Only Helper Extraction

Selected code milestone.

Target:

- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`

Allowed:

- extract read-only assembly action policy guards
- extract tooltip, label, translated fallback, and Def resolution helpers
- extract install candidate construction/filtering/sorting helpers
- keep all public/internal router method names and behavior stable
- keep command execution in the existing router command path
- keep UI writes through `IShuttleCommandExecutor`
- keep UI reads through existing read models/read ports
- update `Source/CMC_Shuttle_Extension.csproj` for every new helper file

Forbidden:

- no changes to `AssemblyState`, `RuntimeState`, `ShuttleProfile`, commands, Defs, XML, localization, cargo, launch, holder transfer, or save data
- no dialog redesign
- no replacement of existing commands
- no generic third-party UI injection
- no new public API
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- Not required for LC-02A because it remains read-only UI/helper extraction and does not touch holder, cargo, launch, save/load, rollback, recovery, or destruction behavior.

### LC-03: Remaining Low-Risk UI Formatter/Profiler Splits

Candidate targets:

- `Source/UI/V2/ShuttleControlSettingsPage.cs`
- `Source/UI/V2/Tutorial/ShuttleControlTutorialLibrary.cs`
- `Source/UI/V2/ProcessingPage/ShuttleProcessingReadModelFormatter.cs`
- `Source/UI/V2/ShuttleControlCargoPage.cs`
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs`

Keep all behavior and UI text output stable.

### LC-03A: Assembly Removal Target Resolution And Blocker Extraction

Selected code milestone.

Target:

- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`

Allowed:

- extract installed module/segment target resolution into an internal read-only helper
- extract read-only module/segment removal blocker checks into an internal helper
- keep `ShuttleModuleRemovalService` as the facade for start, segment start, worker assignment, work application, cancellation, tick, completion, refund, and recovery
- keep command result and failure text stable
- keep `.csproj` explicit compile includes updated

Forbidden:

- no changes to `ShuttleModuleRemovalState`, `ShuttleModuleRemovalRecord`, Scribe labels, worker job behavior, refund fraction, one-active-removal rule, progress math, sounds, flecks, or command result text
- no cargo mutation, cargo broker mutation, holder transfer, launch, XML, Def, localization, save data, completion, refund, or recovery changes
- no new public API
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- Not required for LC-03A because the extracted helpers only resolve targets and report read-only blockers. Completion, refund, recovery, cargo mutation, holder transfer, launch, save/load, and jobs remain in the existing service.

### LC-04: Read-Only Projection Builder Splits

Candidate targets:

- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
- `Source/Core/ShuttleMedicalBayReadModelBuilder.cs`
- `Source/Core/ShuttlePrisonCellReadModelBuilder.cs`

Extract read-only projection helpers only. Do not add UI writes or runtime mutation.

### LC-03R: Architecture Boundary Audit After LC-01/LC-02A/LC-03A

Review-only milestone.

Target:

- Audit the M1-M3 decomposition commit and touched source tree for architecture-boundary regressions.

Allowed:

- read source, docs, active plan, and project file
- run `git diff --check`
- run Release build
- update this ExecPlan with review outcome

Forbidden:

- no source code changes
- no XML, Def, localization, save key, Scribe label, profile persistence, cargo, holder transfer, launch, rollback, recovery, or public API changes

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- Not required for LC-03R because it is a review-only audit. No source behavior was changed during the audit.

### LC-04A: MedicalBay Treatment Preparation Helper Extraction

Selected code milestone.

Target:

- `Source/Medical/MedicalBayTreatmentService.cs`

Allowed:

- extract read-only treatment context construction into an internal helper
- extract read-only medicine source resolution into an internal helper
- extract read-only treatment eligibility checks into an internal helper
- keep `MedicalBayTreatmentService` as the facade and execution owner
- keep `.csproj` explicit compile includes updated

Forbidden:

- no changes to actual treatment execution, `TendUtility.DoTend`, medicine `SplitOff`, doctor inventory mutation, loaded cargo medicine take/rollback/commit, cargo backend mutation, patient records, admission/ejection, launch transfer, recovery, XML, Defs, localization, Scribe labels, or save/load schema
- no helper may mutate pawn health, inventory, cargo backend, `ThingOwner`, patient records, `RuntimeState`, `AssemblyState`, jobs, or comps
- no new public API
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- Not required for LC-04A because treatment execution, medicine consumption, cargo mutation, holder transfer, launch, save/load, rollback, recovery, and jobs remain in existing services. In-game treatment smoke testing remains useful before a release.

### LC-04B: MedicalBay Treatment Execution Service Extraction

Selected code milestone.

Target:

- `Source/Medical/MedicalBayTreatmentService.cs`

Allowed:

- extract actual treatment execution into an internal `MedicalBayTreatmentExecutor`
- keep `MedicalBayTreatmentService` as the facade and existing caller-facing method surface
- keep medicine selection order and treatment result semantics unchanged
- keep `.csproj` explicit compile includes updated

Forbidden:

- no launch transfer, holder transfer, patient restore, emergency recovery, XML, Defs, localization, Scribe label, save/load schema, or public API changes
- no additional mutation path outside the existing treatment service flow
- no medicine selection order, medicine consumption, doctor inventory, cargo medicine, no-medicine, or patient record lifecycle behavior changes
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- test treatment with no medicine
- test treatment with doctor-carried medicine
- test treatment with cargo medicine
- test unavailable medicine fail reason
- test patient remains tracked correctly after treatment
- test save/load with patient in bay


### LC-05: Medium-Risk Query/Preflight/Planner Extraction

Candidate targets:

- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs`
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`

Only extract read-only query, preflight, planner, diagnostics, or sanitizer helpers. Do not move mutation in the same phase.

### LC-05A: AutoWorkTable Cycle Runner and Production Policy Extraction

Selected code milestone.

Target:

- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`

Allowed:

- extract production cycle orchestration into an internal `AutoWorkTableCycleRunner`
- extract read-only do-until-stock production policy checks into an internal `AutoWorkTableProductionPolicyEvaluator`
- keep `AutoWorkTableRuntimeSystem` as the registered runtime system, lifecycle owner, command-facing runtime boundary, and `RuntimeSystemKey` owner
- keep `.csproj` explicit compile includes updated

Forbidden:

- no `RuntimeSystemKey`, runtime state shape, save/load label, profile contribution, UI read model, XML, Def, localization, or public API changes
- no tick cadence, production progress math, pause/block/fail behavior, command result behavior, or cargo transaction semantic changes
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- start AutoWorkTable production with available ingredients and confirm progress/completion
- pause and unpause active production
- block production on missing cargo/logistics/power and confirm status text behavior
- deposit pending products after completion
- test do-until-stock below target and at/above target
- save/load with active production, staged ingredients, and pending products

### LC-05B: AutoWorkTable Ingredient Staging and Product Deposit Extraction

Selected code milestone.

Target:

- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs`

Allowed:

- extract ingredient availability scan and cargo withdrawal/staging into an internal `AutoWorkTableIngredientStager`
- extract pending product deposit/retry/block handling into an internal `AutoWorkTableProductDepositor`
- keep `AutoWorkTableRuntimeSystem` as the runtime system facade and state owner
- keep `.csproj` explicit compile includes updated

Forbidden:

- no cargo broker public contract, cargo mutation semantic, runtime state save/load label, `RuntimeSystemKey`, XML, Def, localization, UI, or public API changes
- no ingredient selection order, cargo withdrawal behavior, product deposit behavior, failure recovery behavior, stack count, thing destruction, or dev diagnostic behavior changes
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- test production with all ingredients available
- test missing ingredient fail path
- test partial stack ingredient use
- test product deposited to cargo
- test product deposit failure/rollback
- test save/load during active production cycle

### LC-06A: Habitat Transient Carrier Top-Level Extraction

Selected code milestone.

Target:

- `Source/Comps/Habitat/CompShuttleHabitatOccupancy.Types.cs`
- transient carrier types used by Habitat launch/local restore helpers

Allowed:

- move only transient, non-Scribed plan/allocation/transaction carrier types into focused top-level internal files under `Source/Comps/Habitat/LaunchTransfer`
- keep `CompShuttleHabitatOccupancy` as the holder owner, save/load owner, and public facade
- keep `.csproj` explicit compile includes updated

Forbidden:

- no movement of `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, Scribed occupant records, Scribe labels, holder transfer logic, admission/ejection logic, launch export/rollback/restore logic, records that are Scribed, XML, Defs, localization, activity IDs, manifest ordering, transfer phases, or public API
- no broad widening of `CompShuttleHabitatOccupancy` fields
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- smoke test Habitat launch export/restore with sleeping occupants
- smoke test Habitat launch export/restore with dining occupants and food allocations
- smoke test Habitat launch export/restore with joy occupants
- smoke test mixed Habitat restore path
- save/load with sleeping, dining, and joy occupants present

### LC-06B: Habitat Read-Only Query And Diagnostics Extraction

Selected code milestone.

Target:

- `Source/Comps/Habitat/CompShuttleHabitatOccupancy*.cs`

Allowed:

- extract read-only held thing, held pawn, occupant record, count, read-model list, food lookup, joy lookup, and idle-state query helpers
- extract pure diagnostic/failure-reason formatting helpers
- keep `CompShuttleHabitatOccupancy` as the holder owner, save/load owner, and public facade
- keep `.csproj` explicit compile includes updated

Forbidden:

- no movement of admission, ejection, dining enter/exit, sleep enter/exit, joy enter/exit, launch transfer export/rollback/restore, `ThingOwner` mutation, jobs, pawn mutation, cargo mutation, runtime state mutation, assembly state mutation, Scribe labels, XML, Defs, localization, or public API
- no broad widening of `CompShuttleHabitatOccupancy` fields
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- confirm Habitat sleep/dining/joy counts and read-model occupant lists display correctly
- confirm dining food lookup still finds the paired held food
- confirm joy kind lookup still reports the stored joy kind
- save/load with sleeping, dining, and joy occupants present

### LC-06C-1: Habitat Sleep Occupancy Access Boundary

Selected code milestone.

Target:

- `Source/Comps/Habitat/CompShuttleHabitatOccupancy.Access.cs`
- `Source/Comps/Habitat/HabitatSleepOccupancyService.cs`
- `Source/Comps/Habitat/CompShuttleHabitatOccupancy.Sleep.cs`

Allowed:

- introduce an internal sleep-needed access object for Habitat occupancy operations
- route sleep occupancy logic through that access object while keeping the service in its current file/shape
- keep `CompShuttleHabitatOccupancy` as the `ThingOwner` owner, Scribe owner, and public/internal facade
- keep `.csproj` explicit compile includes updated

Forbidden:

- no raw `ThingOwner` or occupant-list exposure from the access object
- no movement of dining or joy logic
- no movement of launch transfer, restore, rollback, emergency recovery, Scribe, records ownership, `ThingOwner` ownership, XML, Defs, localization, save/load schema, or public API
- no changes to duplicate-enter, full-slot failure, unavailable-habitat failure, rest tick math, wake/eject thresholds, pawn ownership semantics, or launch export/restore/rollback behavior
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- sleep enter succeeds with a valid powered Habitat
- duplicate sleep enter preserves existing success/no-duplicate behavior
- full sleep slots report the same failure behavior
- unavailable Habitat reports the same failure behavior
- sleeping pawn ticks rest and ejects at the existing wake/full-rest thresholds
- save/load with a sleeping occupant present
- Habitat launch export/restore/rollback with a sleeping occupant

### LC-06C-2: Habitat Sleep Occupancy Service Top-Level Move

Selected code milestone.

Target:

- `Source/Comps/Habitat/HabitatSleepOccupancyService.cs`

Allowed:

- convert `HabitatSleepOccupancyService` from a nested static class inside `CompShuttleHabitatOccupancy` into a top-level internal static class
- keep all sleep service state access routed through `HabitatOccupancyAccess`
- keep `CompShuttleHabitatOccupancy` as the `ThingComp` facade, `ThingOwner` owner, and Scribe owner

Forbidden:

- no changes to `HabitatOccupancyAccess` surface unless a narrow sleep-only method is required
- no movement of dining, joy, launch transfer, restore, rollback, emergency recovery, Scribe/save-load ownership, XML, Defs, localization, save/load schema, or public API
- no raw `ThingOwner`, raw holder field, or raw occupant-list exposure
- no changes to sleep enter success, duplicate-enter, full-slot failure, unavailable-habitat failure, rest tick math, wake/eject threshold, record cleanup, failed holder transfer handling, pawn ownership, or debug/dev behavior
- no C# syntax newer than the project supports

Verification:

- `git diff --check`
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual test matrix:

- sleep enter succeeds with valid powered habitat
- duplicate sleep enter keeps existing behavior and creates no duplicate record
- sleep slot full fail reason unchanged
- unavailable habitat fail reason unchanged
- sleeping pawn ticks rest and wakes/ejects at the same threshold
- sleep record removed if pawn is no longer contained
- failed pawn holder transfer path behaves unchanged
- save/load with sleeping pawn in habitat
- launch export/restore/rollback with sleeping pawn

### LC-06: High-Risk Planning-Only Transaction Maps

Candidate targets:

- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`
- `Source/Cargo/LaunchCargoTransaction.cs`
- `Source/Comps/CompShuttleHolderLaunchTransferState.cs`
- `Source/Comps/ShuttleHolderLaunchManifest.cs`
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.Recovery.cs`

This milestone is planning-only. It should map exact transaction boundaries, rollback surfaces, Scribe labels, and manual tests before any code movement.

### LC-07: High-Risk Executor/Rollback Extraction

Only begin after LC-06 produces a dedicated holder/cargo/launch transfer matrix and the user explicitly authorizes implementation.

## Migration / Save-Load Risk

LC-00 has no migration or save-load risk because it is docs-only.

For all future milestones:

- no XML/Def/save key changes
- no Scribe label changes
- no profile persistence
- no persisted field rename, removal, or shape change without a dedicated migration plan
- no holder record, manifest, runtime bucket, skyfaller payload, or world object persistence change in low/medium phases

High-risk phases that touch Scribe or transfer holders must explicitly list every Scribe label and every holder container before implementation.

## Verification Commands

Baseline documentation hygiene:

```powershell
git diff --check
```

Future source milestones:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation when XML/Defs/localization are intentionally in scope:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Release validation before handoff:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

LC-01 verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-02A verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-02-stage1 verification results:

- Passed: `Dialog_ShuttleControlV2.cs` no longer declares the page-menu methods, page availability methods, `PageMenuEntry`, or `lastUnavailablePageNotified`.
- Passed: `Dialog_ShuttleControlV2` remains non-partial and now delegates page fallback/menu opening through `ShuttleControlV2PageMenuController`.
- Passed: `ShuttleControlV2PageAvailabilityService` owns the moved page availability and page-label decisions.
- Passed: `ShuttleControlV2PageMenuController` owns page menu construction/opening and unavailable-current-page notification state.
- Passed: no translation key, enum, Def, read model, command, public API, page type, XML, Def, localization, save/load, `RuntimeSystemKey`, or non-visual system behavior was intentionally changed.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `UI\V2\ShuttleControlV2PageAvailabilityService.cs` and `UI\V2\ShuttleControlV2PageMenuController.cs`.
- Passed: `git diff --check`; Git reported line-ending normalization warnings only.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-03A verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-03R verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build did not leave a new DLL diff after the audit run.

LC-04A verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-04B verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-05A verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-05B verification results:

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-06A verification results:

- Passed: transient carrier search found no remaining `CompShuttleHabitatOccupancy.*` nested carrier references.
- Passed: Scribe search found no direct `Scribe_` usage for moved transient carrier types.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-06B verification results:

- Passed: extracted helper mutation scan found no `TryAdd`, `TryAddOrTransfer`, `TryDrop`, `SplitOff`, `Take`, `Remove`, `RemoveAt`, `Clear`, `Destroy`, `Scribe_`, `Notify_`, or job references.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-06C-1 verification results:

- Passed: `HabitatSleepOccupancyService` no longer directly references `owner`, `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, or raw `ThingOwner`.
- Passed: `HabitatOccupancyAccess` exposes no raw `ThingOwner` or raw occupant-list API.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-06C-2 verification results:

- Passed: `HabitatSleepOccupancyService` is a top-level internal static class.
- Passed: `HabitatSleepOccupancyService` state access goes through `HabitatOccupancyAccess`; direct `owner`, private holder/list, and raw `ThingOwner` references are absent.
- Passed: `HabitatOccupancyAccess` surface did not change during LC-06C-2.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-06C-R verification results:

- Passed: `HabitatSleepOccupancyService` remains a top-level internal static class and is not nested in `CompShuttleHabitatOccupancy`.
- Passed: sleep service state access goes through `HabitatOccupancyAccess`; direct private holder/list access and raw `ThingOwner` references are absent.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatOccupancyAccess` exposes no raw `ThingOwner`, no raw occupant list, and no dining or joy methods.
- Passed: `CompShuttleHabitatOccupancy` sleep facade signatures remain in place.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes the M6C `.cs` files exactly once.
- Passed: no M6C-scope XML, Def, localization, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, or save schema change was found.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: the working tree still contains unrelated dirty files outside M6C, including docs, language XML, a deleted scratch texture, and generated/scratch artifacts. They should remain excluded from any M6C-only commit unless intentionally reviewed separately.
- Note: Release build updated `Assemblies/CeleTech_Shuttle.dll`, as expected for this project.

LC-06D-1 verification results:

- Passed: `HabitatJoyOccupancyService` now receives `HabitatOccupancyAccess` instead of direct owner access for joy entry, ticking, completion, and abort paths.
- Passed: direct `owner`, private holder/list, and raw `ThingOwner` references are absent from `HabitatJoyOccupancyService`.
- Passed: `HabitatOccupancyAccess` adds only joy-needed methods and still exposes no raw `ThingOwner`, no raw occupant list, and no dining methods.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: no dining, save/load, launch-transfer, restore, rollback, emergency recovery, XML, Def, or localization logic moved.
- Passed: `Source\CMC_Shuttle_Extension.csproj` did not need changes because no new `.cs` file was added.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06D-2 verification results:

- Passed: `HabitatJoyOccupancyService` is a top-level internal static class and is not nested in `CompShuttleHabitatOccupancy`.
- Passed: all joy service state access goes through `HabitatOccupancyAccess`.
- Passed: direct `owner`, private holder/list, and raw `ThingOwner` references are absent from `HabitatJoyOccupancyService`.
- Passed: `HabitatOccupancyAccess` surface did not change during LC-06D-2.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: no dining, holder-transfer implementation, save/load, launch-transfer, restore, rollback, emergency recovery, XML, Def, or localization logic moved.
- Passed: `Source\CMC_Shuttle_Extension.csproj` still includes `Comps\Habitat\HabitatJoyOccupancyService.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06D-R verification results:

- Passed: `HabitatSleepOccupancyService` remains a top-level internal static class.
- Passed: `HabitatJoyOccupancyService` remains a top-level internal static class.
- Passed: sleep and joy services no longer directly access `CompShuttleHabitatOccupancy` private holder/list fields.
- Passed: sleep and joy services use `HabitatOccupancyAccess` for state access and authorized mutation.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatOccupancyAccess` exposes no raw `ThingOwner`, no raw occupant list, and no dining methods.
- Passed: existing sleep and joy facade signatures remain in place.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes all M6D-required `.cs` files exactly once.
- Passed: no M6D-scope launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, or save schema change was found.
- Passed: no M6D-scope XML, Def, or localization change was found. Unrelated language XML changes remain in the working tree and must be excluded from an M6D checkpoint.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: M6D-related dirty files are `Assemblies\CeleTech_Shuttle.dll`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Access.cs`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Joy.cs`, `Source\Comps\Habitat\HabitatJoyOccupancyService.cs`, and this ExecPlan.
- Note: unrelated dirty files remain outside M6D and should not be included in an M6D checkpoint: `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06E-1 verification results:

- Passed: `HabitatDiningOccupancyService` remains in its current nested file/shape and now receives `HabitatOccupancyAccess` for dining entry, cargo dining entry, tick, completion, abort, stop-pair resolution, inventory food take, and food restore/drop paths.
- Passed: direct `CompShuttleHabitatOccupancy` owner parameters, private holder/list access, and raw `ThingOwner` references are absent from `HabitatDiningOccupancyService`.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` remained unchanged and cargo food withdrawal destination handling was not redesigned.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatOccupancyAccess` exposes semantic dining operations only; it exposes no raw `ThingOwner`, no raw holder, and no raw occupant list.
- Passed: no launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema logic moved.
- Passed: no `.csproj` update was required because no `.cs` file was added, removed, renamed, or moved.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06E-R verification results:

- Passed: `HabitatDiningOccupancyService` was not moved top-level in LC-06E-1; it remains nested in the `CompShuttleHabitatOccupancy` partial wrapper.
- Passed: dining entry, cargo dining entry, tick, completion, abort, stop-pair resolution, inventory food take, and food restore/drop paths route through `HabitatOccupancyAccess`.
- Passed: direct `CompShuttleHabitatOccupancy` owner parameters, private holder/list access, and raw `ThingOwner` references are absent from `HabitatDiningOccupancyService`.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatOccupancyAccess` exposes no raw `ThingOwner`, no raw `habitatHeldThings`, and no raw occupant list.
- Follow-up: `HabitatOccupancyAccess.IsHeldPawn(Pawn pawn)` is a generic internal access method and currently looks broader than the dining service needs. Prefer removing it or making the equivalent check private in the next cleanup phase.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` remained unchanged and cargo-food withdrawal destination handling was not redesigned.
- Passed: cargo-food withdrawal commit/rollback/recovery order and inventory food split/take/restore/drop semantics were preserved by inspection.
- Passed: ingest finalization still checks `!record.IsFinalized`, calls `FinalizeHabitatIngest`, then marks finalized exactly once before stop-pair resolution.
- Passed: no M6E-scope launch transfer, restore, rollback, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema file changed.
- Passed: existing dining facade signatures remain in place.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes all required `.cs` files exactly once.
- Passed: C# syntax remains compatible with .NET Framework 4.7.2.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06F-1 verification results:

- Passed: `HabitatDiningOccupancyAccess` is a top-level internal sealed class in `Source\Comps\Habitat\Dining\HabitatDiningOccupancyAccess.cs`, not nested inside `CompShuttleHabitatOccupancy`.
- Passed: current dining entry, cargo dining entry, tick, completion, abort, stop-pair resolution, inventory food take, and food restore/drop paths route through `HabitatDiningOccupancyAccess`.
- Passed: `HabitatDiningOccupancyService` remains in its current nested file/shape and was not moved top-level.
- Passed: `HabitatOccupancyAccess` no longer contains dining-specific methods or `IsHeldPawn(Pawn pawn)`.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatDiningOccupancyAccess` holds private constructor-supplied references only and exposes no raw `ThingOwner`, no raw holder, and no raw occupant list.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` remained unchanged and cargo-food withdrawal destination handling was not redesigned.
- Passed: no launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema logic moved.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Dining\HabitatDiningOccupancyAccess.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06F-R verification results:

- Passed: `HabitatDiningOccupancyAccess` is top-level internal sealed and is not nested inside `CompShuttleHabitatOccupancy`.
- Passed: no dining methods were added back to `HabitatOccupancyAccess`; it no longer contains dining-specific methods or `IsHeldPawn(Pawn pawn)`.
- Passed: `HabitatDiningOccupancyService` was not moved top-level; it remains nested in the current `CompShuttleHabitatOccupancy` partial wrapper.
- Passed: dining entry, cargo dining entry, tick, completion, abort, stop-pair resolution, inventory food take, and food restore/drop paths route through `HabitatDiningOccupancyAccess`.
- Passed: `habitatHeldThings`, `diningOccupants`, `sleepingOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatDiningOccupancyAccess` exposes no raw `ThingOwner`, no raw occupant list, and no raw `habitatHeldThings`; it only holds private constructor-supplied references.
- Passed: dining access methods remain semantic and narrow for the current service path.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` remained unchanged and cargo-food withdrawal destination handling was not redesigned.
- Passed: cargo-food withdrawal commit/rollback/recovery order and inventory food split/take/restore/drop semantics were preserved by inspection.
- Passed: ingest finalization remains exactly-once: it checks `!record.IsFinalized`, calls `FinalizeHabitatIngest`, then calls `record.MarkFinalized()` before stop-pair resolution.
- Passed: no M6F-scope launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema file changed.
- Passed: existing dining facade signatures remain in place.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Dining\HabitatDiningOccupancyAccess.cs` exactly once.
- Passed: C# syntax remains compatible with .NET Framework 4.7.2.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: unrelated dirty files remain outside M6F and should be excluded from an M6F checkpoint unless intentionally reviewed separately: `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06F-2A verification results:

- Passed: `HabitatSleepOccupancyAccess` is a top-level internal sealed class in `Source\Comps\Habitat\Sleep\HabitatSleepOccupancyAccess.cs`.
- Passed: current sleep entry, sleep tick, resting tick, record cleanup, sleep ejection, and sleep holder-transfer failure paths route through `HabitatSleepOccupancyAccess`.
- Passed: `HabitatSleepOccupancyService` remains top-level internal and now receives `HabitatSleepOccupancyAccess`.
- Passed: `HabitatOccupancyAccess` no longer contains sleep-specific methods.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatSleepOccupancyAccess` holds private constructor-supplied references only and exposes no raw `ThingOwner`, no raw holder, and no raw occupant list.
- Passed: no dining, joy, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema logic moved.
- Passed: existing sleep facade signatures remain in place.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Sleep\HabitatSleepOccupancyAccess.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06F-2B verification results:

- Passed: `HabitatJoyOccupancyAccess` is a top-level internal sealed class in `Source\Comps\Habitat\Joy\HabitatJoyOccupancyAccess.cs`.
- Passed: current joy entry, joy tick, joy gain, max-tick completion, joy record cleanup, joy ejection, joy-kind lookup, and joy holder-transfer failure paths route through `HabitatJoyOccupancyAccess`.
- Passed: `HabitatJoyOccupancyService` remains top-level internal and now receives `HabitatJoyOccupancyAccess`.
- Passed: transitional `HabitatOccupancyAccess` was removed; it no longer contains joy methods or any other domain access methods.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: `HabitatJoyOccupancyAccess` holds private constructor-supplied references only and exposes no raw `ThingOwner`, no raw holder, and no raw occupant list.
- Passed: no dining, sleep, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema logic moved.
- Passed: existing joy facade signatures remain in place.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Joy\HabitatJoyOccupancyAccess.cs` exactly once and no longer includes the retired `CompShuttleHabitatOccupancy.Access.cs`.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06G verification results:

- Passed: `HabitatDiningOccupancyService` is now a top-level internal static class in `Source\Comps\Habitat\HabitatDiningOccupancyService.cs`.
- Passed: `HabitatDiningOccupancyService` still uses `HabitatDiningOccupancyAccess` for dining state access and authorized dining mutation.
- Passed: `HabitatDiningOccupancyAccess` surface did not change during LC-06G.
- Passed: no raw `ThingOwner`, raw `habitatHeldThings`, raw `diningOccupants`, or raw occupant-list exposure was added.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` was not redesigned and remains on the Comp facade.
- Passed: no cargo-food withdrawal, commit, rollback, or recovery semantics changed.
- Passed: no launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema changed in LC-06G scope.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06G-R verification results:

- Passed: `HabitatDiningOccupancyService` is top-level internal and is no longer nested inside `CompShuttleHabitatOccupancy`.
- Passed: sleep, joy, and dining services use their per-activity access classes.
- Passed: old `HabitatOccupancyAccess` has no remaining source or csproj references.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: per-activity access classes expose no raw `ThingOwner`, raw holder, or raw occupant-list API. They retain private constructor-injected holder/list references only.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` remains unchanged on the Comp facade.
- Passed: M6G source diff is mechanical: the nested class wrapper was removed and the existing `MinimumDiningChewTicks = 60` value stayed private in the service.
- Passed: no M6G-scope launch transfer, restore, rollback, emergency recovery, Scribe/save-load, `RuntimeSystemKey`, XML, Def, localization, or save schema file changed.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `HabitatDiningOccupancyService`, `HabitatDiningOccupancyAccess`, `HabitatSleepOccupancyAccess`, and `HabitatJoyOccupancyAccess` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: unrelated dirty files remain outside M6G and should be excluded from an M6G checkpoint unless intentionally reviewed separately: `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

LC-06H verification results:

- Passed: `HabitatOccupancyReadModelAccess` and `HabitatOccupancyReadModelBuilder` are top-level internal helpers.
- Passed: `CompShuttleHabitatOccupancy.ReadModel.cs` remains the facade and creates a read-model access after calling `EnsureInitialized`.
- Passed: read-model helper methods return freshly built pawn reading lists through `HabitatOccupancyQueryService`; no holder mutation, record mutation, job mutation, cargo mutation, profile mutation, or runtime/assembly mutation path was added.
- Passed: no raw `ThingOwner`, raw `habitatHeldThings`, raw occupant record list, or generic collection accessor was exposed. The read-model access stores private constructor-supplied references only.
- Passed: existing read-model ordering and null/fallback behavior remain routed through the existing `HabitatOccupancyQueryService` methods.
- Passed: sleep, joy, dining, ejection, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, and save schema logic were not changed in LC-06H scope.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\HabitatOccupancyReadModelAccess.cs` and `Comps\Habitat\HabitatOccupancyReadModelBuilder.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06I verification results:

- Passed: `HabitatOccupancyDiagnosticsAccess` and `HabitatOccupancyDebugFormatter` are top-level internal helpers.
- Passed: `HabitatOccupancyDiagnostics` now owns dining diagnostic description helpers and DevMode warning helper entry points.
- Passed: `CompShuttleHabitatOccupancy.Diagnostics.cs` remains the existing private facade and keeps `HandleFailedPawnHolderTransfer` because it still contains selector behavior.
- Passed: extracted helpers do not mutate pawns, things, records, jobs, holders, cargo, assembly/runtime/profile state, or save state.
- Passed: diagnostic/debug text and ordering were preserved exactly; the moved methods call formatter helpers with the same string concatenation content.
- Passed: DevMode gating remains in the diagnostic helper before the same `Log.Warning` calls.
- Passed: no raw `ThingOwner`, raw `habitatHeldThings`, raw occupant record list, or generic collection accessor was exposed. The diagnostics access stores private constructor-supplied references only.
- Passed: sleep, joy, dining service behavior, Reconcile, Ejection, LaunchTransfer, Restore, Rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, and save schema logic were not changed in LC-06I scope.
- First Release build attempt failed with missing `PawnHolderTransferResult` namespace after trimming usings from the facade; fixed by restoring the existing Utilities using only.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06I-R verification results:

- Passed: diagnostics helpers are top-level internal: `HabitatOccupancyDiagnostics`, `HabitatOccupancyDiagnosticsAccess`, and `HabitatOccupancyDebugFormatter`.
- Passed: `CompShuttleHabitatOccupancy.Diagnostics.cs` is significantly smaller and acts as a private facade for diagnostic calls, while retaining selector-affecting holder-transfer failure handling.
- Passed: diagnostics helpers are read-only with respect to game/mod state. They perform the existing DevMode logging side effect only.
- Passed: no pawn, thing, record, job, holder, cargo, assembly/runtime/profile, or save-state mutation path was added.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private on `CompShuttleHabitatOccupancy`.
- Passed: no raw `ThingOwner`, raw holder, raw occupant list, or generic collection accessor is exposed by diagnostics helpers.
- Passed: diagnostic/debug text and ordering are preserved. No unavoidable text changes were made.
- Passed: DevMode gating remains before each moved warning log call.
- Passed: no M6I-scope Reconcile, Ejection, LaunchTransfer, Restore, Rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema file changed.
- Passed: existing private diagnostic facade signatures remain unchanged.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes the new diagnostics files exactly once.
- Passed: C# syntax remains compatible with .NET Framework 4.7.2.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.

LC-06I-R2 verification results:

- Passed: repeated audit confirmed diagnostics helpers remain top-level internal and `CompShuttleHabitatOccupancy.Diagnostics.cs` remains the private facade.
- Passed: diagnostics helpers expose no raw `ThingOwner`, raw holder, raw occupant list, or generic collection accessor.
- Passed: diagnostic/debug text, ordering, and DevMode gating remain preserved.
- Passed: no M6I-scope Reconcile, Ejection, LaunchTransfer, Restore, Rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema file changed.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes the diagnostics helper files exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.

LC-06J-1 verification results:

- Passed: `HabitatSleepReconcileAccess` and `HabitatSleepReconcileService` are top-level internal helpers in `Source\Comps\Habitat\Reconcile`.
- Passed: only the sleep invalid-record cleanup path moved from the nested reconciler: `RemoveInvalidRecords`.
- Passed: `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler.ReconcileRecordsToContainedPawns` remains the facade and preserves the existing sleep/dining/joy call order in `PostExposeData`.
- Passed: sleep cleanup still sanitizes each sleep record, removes null records, and removes records whose pawn is null or no longer held.
- Passed: dining reconcile, joy reconcile, orphan dining food repair, unknown held pawn repair, destroyed pawn holder removal, and `TryDropUnclassifiedPawn` stayed in the existing reconciler/ejection boundaries.
- Passed: no holder drop, pawn recovery, food recovery, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema path moved in LC-06J-1.
- Passed: no raw `ThingOwner`, raw holder, raw sleeping occupant list, or generic collection accessor was exposed. The sleep reconcile access stores private constructor-supplied references only.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Reconcile\HabitatSleepReconcileAccess.cs` and `Comps\Habitat\Reconcile\HabitatSleepReconcileService.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06J-1-R review results:

- Passed: `HabitatSleepReconcileService` and `HabitatSleepReconcileAccess` remain top-level internal helpers.
- Passed: repeated audit confirmed only sleep invalid-record cleanup moved out of `HabitatOccupancyReconciler`.
- Passed: dining reconcile, joy reconcile, orphan dining food repair, unknown held pawn repair, destroyed pawn holder removal, and `TryDropUnclassifiedPawn` remain in existing boundaries.
- Passed: no holder drop/recovery path moved; the sleep reconcile helpers expose no drop/recovery API.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private.
- Passed: no raw `ThingOwner`, raw holder, raw sleeping occupant list, or generic collection accessor is exposed.
- Passed: `PostExposeData` reconcile order remains sleep, dining, joy.
- Passed: no M6J-1-scope ejection, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema file changed.
- Passed: existing reconcile facade signatures remain unchanged.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes the sleep reconcile helper files exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.

LC-06J-3A verification results:

- Passed: added top-level internal `HabitatJoyReconcileAccess` and `HabitatJoyReconcileService`.
- Passed: moved only joy record-local classification and cleanup helpers: null record removal, `record.Sanitize()`, invalid-state flag calculation, `record.StopJoying()`, and `RemoveJoyRecordAt(index)`.
- Passed: full `RemoveInvalidJoyRecords` was not moved; the existing reconciler still owns map resolution and branch ordering.
- Passed: destroyed pawn handling, `RemoveDestroyedHeldPawn`, `TryDropJoyPawn`, `ReconcileUnknownHeldPawns`, `TryDropUnclassifiedPawn`, and holder drop/removal/recovery/ejection paths stayed in the existing reconciler/ejection boundaries.
- Passed: dining reconcile, orphan dining food repair, and dining pawn-food recovery/drop behavior stayed in the existing reconciler.
- Passed: no raw `ThingOwner`, raw holder, raw `joyOccupants`, or generic collection accessor was exposed. The joy reconcile access stores private constructor-supplied references only.
- Passed: `PostExposeData` reconcile order remains sleep, dining, joy.
- Passed: no sleep reconcile, dining reconcile, ejection, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06J-3A scope.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Reconcile\HabitatJoyReconcileAccess.cs` and `Comps\Habitat\Reconcile\HabitatJoyReconcileService.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06K verification results:

- Passed: moved the remaining `HandleFailedPawnHolderTransfer` implementation from `CompShuttleHabitatOccupancy.Diagnostics.cs` into top-level internal `HabitatOccupancyDiagnostics`.
- Passed: `CompShuttleHabitatOccupancy.Diagnostics.cs` now keeps thin wrappers for dining descriptions, holder transfer failure handling, failure reason lookup, and DevMode warning entry points.
- Passed: `HabitatOccupancyDiagnosticsAccess` gained only host selection support for the existing transfer-recovery selection restore behavior; it still exposes no raw holder or raw occupant list.
- Passed: diagnostic text, warning/error text, ordering, DevMode gating, and selector restore behavior were preserved.
- Passed: no ejection, reconcile, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06K scope.
- Passed: no new `.cs` files were added for LC-06K; existing diagnostics helper/access files were already included in `Source\CMC_Shuttle_Extension.csproj`, so no new csproj include was required.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06L verification results:

- Passed: moved the complete current `HabitatOccupancyReconciler` implementation to a top-level internal static class.
- Passed: left only thin nested adapter methods under `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler` for existing sleep, joy, dining, and ejection call sites that still reference the old nested name.
- Passed: added top-level internal sealed `HabitatOccupancyReconcileAccess` with semantic methods for the moved reconciler; it does not expose raw `ThingOwner`, raw holder, or raw occupant lists.
- Passed: `CompShuttleHabitatOccupancy` remains the Scribe owner, IThingHolder owner, ThingOwner owner, and private field owner.
- Passed: record cleanup, dining pair recovery, orphan food drop, unknown pawn drop, destroyed pawn holder removal, joy pawn drop, and diagnostic paths were preserved behind the moved reconciler/access boundary.
- Passed: `PostExposeData` reconcile order remains sleep, dining, joy.
- Passed: no launch transfer, restore, rollback, emergency recovery, Scribe/save-load labels, XML, Defs, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06L scope.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Reconcile\HabitatOccupancyReconcileAccess.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06L-R review results:

- Passed: `HabitatOccupancyReconciler` is top-level internal static.
- Passed: `CompShuttleHabitatOccupancy` keeps only thin reconcile wrappers and a nested compatibility adapter for older call sites.
- Passed: `HabitatOccupancyReconcileAccess` is top-level internal sealed.
- Passed: `CompShuttleHabitatOccupancy` remains the `ThingComp` facade, IThingHolder owner, ThingOwner owner, Scribe owner, and private field owner.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private.
- Passed: no raw `ThingOwner`, raw holder, or raw occupant list is exposed by the reconcile access.
- Passed: `PostExposeData` reconcile order remains sleep, dining, joy.
- Passed: sleep, dining, joy, orphan dining food, unknown held pawn, destroyed pawn, and `TryDropUnclassifiedPawn` behavior remains routed through the same logic now delegated through `HabitatOccupancyReconcileAccess`.
- Passed: DevMode log/debug text and ordering are unchanged.
- Passed: no launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06L scope.
- Passed: existing facade signatures remain unchanged.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\HabitatOccupancyReconciler.cs` and `Comps\Habitat\Reconcile\HabitatOccupancyReconcileAccess.cs` exactly once; no stale compile include was found.
- Passed: C# syntax remains compatible with .NET Framework 4.7.2.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: unrelated dirty files outside the Habitat checkpoint remain: `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

LC-06M verification results:

- Passed: moved the complete current Habitat ejection implementation to top-level internal `HabitatEjectionService`.
- Passed: added top-level internal sealed `HabitatEjectionAccess` for the moved ejection service.
- Passed: retained `CompShuttleHabitatOccupancy.HabitatEjectionService` as a thin compatibility adapter with the existing method signatures.
- Passed: original branch/order behavior was preserved for `TryEjectAllToMap`, `TryEjectOccupantByThingID`, `TryEject`, `TryDropDiningPawn`, `TryDropJoyPawn`, and `TryDropUnclassifiedPawn`.
- Passed: `CompShuttleHabitatOccupancy` remains the `ThingComp` facade, IThingHolder owner, ThingOwner owner, Scribe owner, and private field owner.
- Passed: no raw `ThingOwner`, raw holder, or raw occupant list was exposed by `HabitatEjectionAccess`.
- Passed: no save/load, Scribe label, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, or emergency recovery behavior changed in LC-06M scope.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Ejection\HabitatEjectionAccess.cs` exactly once.
- First Release build attempt found a missing `ShuttleProfile` namespace in `HabitatEjectionAccess`; fixed by adding the existing Core namespace dependency.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06M-R review results:

- Passed: `HabitatEjectionService` is a top-level internal static class, with the old nested `CompShuttleHabitatOccupancy.HabitatEjectionService` retained only as a compatibility adapter.
- Passed: `HabitatEjectionAccess` is a top-level internal sealed class.
- Passed: the Comp ejection boundary now contains thin wrappers and `CreateEjectionAccess`; the ejection implementation lives in the top-level service.
- Passed: `TryEject`, sleeping-pawn ejection, `TryDropJoyPawn`, `TryDropDiningPawn`, and `TryDropUnclassifiedPawn` preserve the original branch/order behavior.
- Passed: eject cell selection still goes through `ShuttleHabitatEjectDropUtility.GetEjectCell(this.host, map)`.
- Passed: map/null fallback behavior, holder drop/remove behavior, pawn/food ownership semantics, and DevMode log/text ordering were not changed in LC-06M scope.
- Passed: `CompShuttleHabitatOccupancy` remains the `ThingComp` facade, IThingHolder owner, ThingOwner owner, Scribe owner, and private field owner.
- Passed: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private.
- Passed: no raw `ThingOwner`, raw holder, or raw occupant list is exposed by `HabitatEjectionAccess`.
- Passed: no launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06M scope.
- Passed: existing facade signatures remain unchanged.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\Habitat\Ejection\HabitatEjectionAccess.cs` and `Comps\Habitat\HabitatEjectionService.cs` exactly once.
- Passed: C# syntax remains compatible with .NET Framework 4.7.2.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: unrelated dirty files outside the M6M checkpoint remain: `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06N verification results:

- Passed: the Habitat diagnostics partial is already reduced to thin wrappers that create diagnostics access and delegate to top-level helpers.
- Passed: `HabitatOccupancyDiagnostics` is top-level internal static.
- Passed: `HabitatOccupancyDiagnosticsAccess` is top-level internal sealed.
- Passed: no additional source or csproj movement was required in LC-06N because the full diagnostics implementation had already been moved behind these helpers.
- Passed: diagnostic text, diagnostic ordering, DevMode gating, null/fallback behavior, and existing selector behavior were preserved.
- Passed: diagnostics helpers expose no raw `ThingOwner`, raw holder, or raw occupant list.
- Passed: no pawn, thing, record, job, holder, cargo, reconcile, ejection, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06N scope.
- Passed: `Source\CMC_Shuttle_Extension.csproj` already includes `Comps\Habitat\HabitatOccupancyDiagnostics.cs` and `Comps\Habitat\HabitatOccupancyDiagnosticsAccess.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: LC-06N changed only this ExecPlan record; Release build completed and did not leave `Assemblies\CeleTech_Shuttle.dll` dirty.

LC-06O-1 verification results:

- Passed: deleted empty `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Types.cs`; it contained only an empty partial class shell.
- Passed: removed `Comps\Habitat\CompShuttleHabitatOccupancy.Types.cs` from `Source\CMC_Shuttle_Extension.csproj`.
- Passed: no other Source files were changed in LC-06O-1.
- Passed: no XML, Defs, localization, save/load, Scribe labels, launch transfer, restore, rollback, ejection, reconcile, diagnostics, read model, or service behavior changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build updated `Assemblies\CeleTech_Shuttle.dll`, as expected for this project.

LC-06O-2 verification results:

- Passed: preserved the `HabitatLaunchTransferTransaction` TODO in this ExecPlan under the high-risk Habitat LaunchTransfer future-work section.
- Passed: deleted comment-only `Source\Comps\Habitat\CompShuttleHabitatOccupancy.LaunchTransfer.cs`; it contained no implementation logic.
- Passed: removed `Comps\Habitat\CompShuttleHabitatOccupancy.LaunchTransfer.cs` from `Source\CMC_Shuttle_Extension.csproj`.
- Passed: no launch transfer implementation partials under `Source\Comps\Habitat\LaunchTransfer\*` were changed.
- Passed: no launch transfer behavior, restore, rollback, manifest, export, transaction, Scribe/save-load, XML, Defs, localization, or `RuntimeSystemKey` changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` remains dirty from the current cleanup checkpoint.

LC-06P-1 verification results:

- Passed: removed only the unused private Comp reconcile wrappers `IsHeldPawn(Pawn)`, `FindHeldPawnByThingID(int)`, `TryDropUnclassifiedPawn(Pawn, Map)`, and `IsValidSleepingRecord(ShuttleHabitatOccupantRecord)`.
- Passed: full-repo search confirmed these specific private wrappers in `CompShuttleHabitatOccupancy.Reconcile.cs` had no callers; same-name access/service/query methods remain in place.
- Passed: `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler` nested adapter and `CreateReconcileAccess()` were unchanged.
- Passed: no launch, restore, rollback, ejection, reconcile service/access, sleep, joy, dining, read-model, diagnostics, XML, Defs, localization, Scribe/save-load, or csproj behavior was changed in LC-06P-1 scope.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` remains dirty from the current cleanup checkpoint.

LC-06Q-1 verification results:

- Passed: added `internal bool TryBeginDiningCargoFoodWithdrawal(Pawn pawn, HabitatProfile habitat, IShuttleHabitatFoodSource foodSource, out HabitatFoodWithdrawal withdrawal, out string failReason)` as the Habitat dining facade for beginning cargo-food withdrawal.
- Passed: `JobDriver_HabitatIngest` no longer receives `ThingOwner<Thing>` or calls `TryGetDiningFoodDestinationForCargoWithdrawal` directly.
- Passed: `IShuttleHabitatFoodSource` API was unchanged.
- Passed: `HabitatFoodWithdrawal` fields, constructor, `TryCommit`, `TryRollback`, and fallback behavior were unchanged.
- Passed: cargo-food selection order, loaded cargo `Take`, `Notify_ThingRemoved`, destination `TryAdd`, rollback transfer, fallback destination drop, pawn holder transfer, dining record creation order, exact pawn-food pairing, and ingest finalization behavior were preserved by delegating the same calls through the new facade.
- Passed: no save/load, launch transfer, restore, rollback, Scribe label, XML, Def, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06Q-1 scope.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` remains dirty from the current cleanup checkpoint.

LC-06Q-1-R review results:

- Passed: `JobDriver_HabitatIngest` no longer receives, stores, or passes a raw Habitat dining `ThingOwner<Thing>` destination.
- Passed: the new `CompShuttleHabitatOccupancy.TryBeginDiningCargoFoodWithdrawal(...)` facade begins the cargo-food withdrawal internally.
- Passed: `IShuttleHabitatFoodSource` public API remains unchanged.
- Passed: `HabitatFoodWithdrawal` remains unchanged.
- Passed: `TryGetDiningFoodDestinationForCargoWithdrawal` is not used by `JobDriver_HabitatIngest`.
- Passed: no raw `habitatHeldThings` escapes to the AI/job layer in the cargo-food dining path. The remaining raw destination is limited to the Habitat Comp facade and current cargo transaction bridge.
- Passed: cargo-food selection order, loaded cargo `Take`, `Notify_ThingRemoved`, destination `TryAdd`, rollback sourceContents transfer, fallback destination drop, dining record creation order, exact pawn-food pairing, and pawn holder transfer behavior are unchanged.
- Passed: no Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, or rollback behavior changed in LC-06Q-1 scope.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` remains dirty from the current cleanup checkpoint.

LC-06R-1 verification results:

- Passed: moved Habitat launch transfer validation/gate logic from `CompShuttleHabitatOccupancy.LaunchTransfer.Validation.cs` into `HabitatLaunchTransferValidationService`.
- Passed: added top-level internal sealed `HabitatLaunchTransferValidationAccess` for read-only validation state access.
- Passed: kept Comp facade signatures unchanged: `CanTransferLivingForLaunch`, `CanTransferJoyOnlyForLaunch`, `CanTransferMixedForLaunch`, `TryValidateMixedExportState`, `TryValidateLivingExportState`, `TryValidateHabitatMixedRestoreHolderConflicts`, and `TryValidateHabitatMixedLocalStagingRestorePlan`.
- Passed: no raw `ThingOwner`, `habitatHeldThings`, or raw occupant lists are exposed by the validation access.
- Passed: no ThingOwner mutation, record removal, manifest phase mutation, export, restore, rollback, transaction, or dev restore code moved in LC-06R-1.
- Passed: validation ordering, fail reason strings, null/fallback behavior, and launch readiness semantics were preserved by moving the existing branch bodies unchanged behind the service.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

LC-06R-1-R review results:

- Passed: `HabitatLaunchTransferValidationService` is top-level internal static.
- Passed: `HabitatLaunchTransferValidationAccess` is top-level internal sealed.
- Passed: `CompShuttleHabitatOccupancy.LaunchTransfer.Validation.cs` only contains facade/wrapper methods and the validation access factory.
- Passed: `CanTransferLivingForLaunch`, `CanTransferJoyOnlyForLaunch`, and `CanTransferMixedForLaunch` signatures are unchanged.
- Passed: validation access is read-only. It has no record removal, holder mutation, manifest mutation, export, restore, rollback, transaction, dev restore, logging, or DevMode behavior.
- Passed: no raw `ThingOwner`, `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, or generic collection accessor is exposed.
- Passed: validation ordering and fail reason strings are preserved by moving the existing branch bodies behind the validation service.
- Passed: null/fallback behavior is preserved. The new access returns zero/null for null holder/list state in the same wrapper-initialized path, and no map fallback logic was introduced.
- Passed: export living/joy/mixed files, transaction, restore, rollback, and dev restore source files are unchanged in LC-06R-1.
- Passed: ActivityID generation/pairing, pawn/food ownership, cargo-food withdrawal/rollback/recovery, Scribe/save-load, XML, Defs, localization, and `RuntimeSystemKey` behavior are unchanged.
- Passed: `Source/CMC_Shuttle_Extension.csproj` includes `HabitatLaunchTransferValidationAccess.cs` and `HabitatLaunchTransferValidationService.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` remains the expected runnable artifact.
- Dirty tree classification: M6R-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.Validation.cs`, `Source\Comps\Habitat\LaunchTransfer\HabitatLaunchTransferValidationAccess.cs`, `Source\Comps\Habitat\LaunchTransfer\HabitatLaunchTransferValidationService.cs`, and this ExecPlan. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M7A verification results:

- Passed: mechanically moved `Source\Comps\Habitat\HabitatSleepOccupancyService.cs` to `Source\Comps\Habitat\Sleep\HabitatSleepOccupancyService.cs`.
- Passed: `HabitatSleepOccupancyAccess.cs` was already in `Source\Comps\Habitat\Sleep\` and did not need to move.
- Passed: `CompShuttleHabitatOccupancy.Sleep.cs` stayed in place as the Comp facade partial.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes `Comps\Habitat\Sleep\HabitatSleepOccupancyService.cs`.
- Passed: no method body, namespace, public/internal facade signature, Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, dining, joy, cargo, or holder behavior changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M7A-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, renamed `Source\Comps\Habitat\Sleep\HabitatSleepOccupancyService.cs`, and this ExecPlan. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M7B verification results:

- Passed: mechanically moved `Source\Comps\Habitat\HabitatJoyOccupancyService.cs` to `Source\Comps\Habitat\Joy\HabitatJoyOccupancyService.cs`.
- Passed: `HabitatJoyOccupancyAccess.cs` was already in `Source\Comps\Habitat\Joy\` and did not need to move.
- Passed: `CompShuttleHabitatOccupancy.Joy.cs` stayed in place as the Comp facade partial.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes `Comps\Habitat\Joy\HabitatJoyOccupancyService.cs`.
- Passed: no method body, namespace, public/internal facade signature, Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, dining, sleep, cargo, or holder behavior changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M7B-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, renamed `Source\Comps\Habitat\Joy\HabitatJoyOccupancyService.cs`, and this ExecPlan. M7A-related rename for `Source\Comps\Habitat\Sleep\HabitatSleepOccupancyService.cs` remains in the same working checkpoint. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M7C verification results:

- Passed: mechanically moved `Source\Comps\Habitat\HabitatDiningOccupancyService.cs` to `Source\Comps\Habitat\Dining\HabitatDiningOccupancyService.cs`.
- Passed: `HabitatDiningOccupancyAccess.cs` was already in `Source\Comps\Habitat\Dining\` and did not need to move.
- Passed: `CompShuttleHabitatOccupancy.Dining.cs` stayed in place as the Comp facade partial.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes `Comps\Habitat\Dining\HabitatDiningOccupancyService.cs`.
- Passed: no method body, namespace, public/internal facade signature, Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, joy, sleep, cargo, or holder behavior changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M7C-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, renamed `Source\Comps\Habitat\Dining\HabitatDiningOccupancyService.cs`, and this ExecPlan. M7A/M7B-related renames for Sleep/Joy remain in the same working checkpoint. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M7D verification results:

- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyReadModelAccess.cs` to `Source\Comps\Habitat\ReadModel\HabitatOccupancyReadModelAccess.cs`.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyReadModelBuilder.cs` to `Source\Comps\Habitat\ReadModel\HabitatOccupancyReadModelBuilder.cs`.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyQueryService.cs` to `Source\Comps\Habitat\ReadModel\HabitatOccupancyQueryService.cs`.
- Passed: `CompShuttleHabitatOccupancy.ReadModel.cs` stayed in place as the Comp facade partial.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes the three moved ReadModel files under `Comps\Habitat\ReadModel\`.
- Passed: no method body, namespace, public/internal facade signature, Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, sleep, joy, dining, cargo, or holder behavior changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M7D-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, renamed `Source\Comps\Habitat\ReadModel\HabitatOccupancyReadModelAccess.cs`, renamed `Source\Comps\Habitat\ReadModel\HabitatOccupancyReadModelBuilder.cs`, renamed `Source\Comps\Habitat\ReadModel\HabitatOccupancyQueryService.cs`, and this ExecPlan. M7A/M7B/M7C-related renames for Sleep/Joy/Dining remain in the same working checkpoint. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M7D-G verification results:

- Passed: ReadModel files were already moved under `Source\Comps\Habitat\ReadModel\` by M7D and were left unchanged.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyDiagnosticsAccess.cs` to `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDiagnosticsAccess.cs`.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyDiagnostics.cs` to `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDiagnostics.cs`.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyDebugFormatter.cs` to `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDebugFormatter.cs`.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatOccupancyReconciler.cs` to `Source\Comps\Habitat\Reconcile\HabitatOccupancyReconciler.cs`.
- Passed: Reconcile access/service files were already under `Source\Comps\Habitat\Reconcile\` and were left unchanged.
- Passed: mechanically moved `Source\Comps\Habitat\HabitatEjectionService.cs` to `Source\Comps\Habitat\Ejection\HabitatEjectionService.cs`.
- Passed: `HabitatEjectionAccess.cs` was already under `Source\Comps\Habitat\Ejection\` and was left unchanged.
- Passed: Comp facade partials for ReadModel, Diagnostics, Reconcile, and Ejection stayed in place.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes all moved files under their feature folders exactly once.
- Passed: no method body, namespace, using, public/internal facade signature, class name, algorithm, branch order, raw holder/list exposure, Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, LaunchTransfer, restore, rollback, dev restore, cargo transaction, holder transaction, or manifest behavior changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M7D-G-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, renamed `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDiagnosticsAccess.cs`, renamed `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDiagnostics.cs`, renamed `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDebugFormatter.cs`, renamed `Source\Comps\Habitat\Reconcile\HabitatOccupancyReconciler.cs`, renamed `Source\Comps\Habitat\Ejection\HabitatEjectionService.cs`, and this ExecPlan. M7A-M7D renames remain in the same working checkpoint. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M7H verification results:

- Passed: created `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs`.
- Passed: mechanically merged contents from `CompShuttleHabitatOccupancy.Sleep.cs`, `CompShuttleHabitatOccupancy.Joy.cs`, `CompShuttleHabitatOccupancy.Dining.cs`, `CompShuttleHabitatOccupancy.ReadModel.cs`, `CompShuttleHabitatOccupancy.Diagnostics.cs`, and `CompShuttleHabitatOccupancy.Reconcile.cs` into the facade partial.
- Passed: `CompShuttleHabitatOccupancy.Ejection.cs` was not present in the current source tree or csproj before M7H, so no Ejection facade partial could be merged or deleted.
- Passed: deleted the six merged facade partial files listed above.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes `Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs` and no longer includes the six deleted facade partials.
- Passed: `CompShuttleHabitatOccupancy.cs` and `Source\Comps\Habitat\LaunchTransfer\*` were not touched.
- Passed: Sleep/Joy/Dining/ReadModel/Diagnostics/Reconcile/Ejection implementation files were not touched.
- Passed: method bodies, method signatures, method names, algorithms, branch order, namespaces, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, LaunchTransfer behavior, restore, rollback, cargo, and holder transaction behavior are unchanged.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M7H-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs`, deleted `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Sleep.cs`, deleted `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Joy.cs`, deleted `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Dining.cs`, deleted `Source\Comps\Habitat\CompShuttleHabitatOccupancy.ReadModel.cs`, deleted `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Diagnostics.cs`, deleted `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Reconcile.cs`, and this ExecPlan. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M8A verification results:

- Passed: extracted the Habitat LaunchTransfer export group into `Source\Comps\Habitat\LaunchTransfer\Export\`.
- Passed: created top-level internal `HabitatLaunchExportAccess`, `HabitatLaunchExportService`, `HabitatLaunchTransferTransaction`, and `HabitatLaunchTransferManifestHelper`.
- Passed: `CompShuttleHabitatOccupancy.LaunchTransfer.ExportLiving.cs`, `ExportJoy.cs`, `ExportMixed.cs`, `Manifest.cs`, and `Transaction.cs` now contain only Comp facade wrappers or an empty compatibility partial.
- Passed: Manifest helper logic moved with the export group, not as a standalone milestone.
- Passed: ActivityID format remains exactly `M6.2A-` + prefix + `-` + export tick + `-` + record index + `-` + primary ID + `-` + secondary ID.
- Passed: dining pawn-food ActivityID pairing, manifest entry creation order, manifest phase semantics, record removal timing, destination add/transfer behavior, incomplete transaction rollback behavior, and rollback hook semantics were preserved by moving the existing branch bodies as a group.
- Passed: `HabitatLaunchExportAccess` holds private constructor-supplied holder/list/destination references and exposes semantic operations only; it does not expose raw `habitatHeldThings`, raw occupant lists, or generic collection accessors. Existing private Comp wrappers still return raw owners to restore/rollback callers exactly as before.
- Passed: `Restore.cs`, `RestoreTransaction.cs`, `Rollback.cs`, restore planners/runners/committers/rollback services, dev restore services, `HabitatDiningFoodAllocator.cs`, `HabitatJoyRestoreService.cs`, incoming restore, quarantine, emergency recovery handlers, cargo-food withdrawal, and cargo-food rollback APIs were not touched.
- Passed: no Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, public/internal facade signature, manifest constant, restore behavior, rollback behavior, dev restore behavior, cargo transaction behavior, or holder transaction behavior changed.
- Passed: `Source/CMC_Shuttle_Extension.csproj` includes the four new Export files exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.
- Dirty tree classification: M8A-related files are `Assemblies\CeleTech_Shuttle.dll`, `Source\CMC_Shuttle_Extension.csproj`, `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.Manifest.cs`, `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.ExportLiving.cs`, `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.ExportJoy.cs`, `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.ExportMixed.cs`, `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.Transaction.cs`, the four new files under `Source\Comps\Habitat\LaunchTransfer\Export\`, and this ExecPlan. Unrelated dirty files to exclude are `AGENTS.md`, `PLANS.md`, `Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`, `Languages\English\Keyed\CeleTech_Shuttle.xml`, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.

M8A-cleanup verification results:

- Passed: deleted empty stale `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.Transaction.cs`.
- Passed: removed the deleted empty transaction partial from `Source\CMC_Shuttle_Extension.csproj`.
- Passed: removed unused private Comp manifest wrappers `BuildHabitatActivityID`, `GetThingDefName`, `GetThingLabel`, and `GetDiningFoodDefName` after repository searches confirmed their Comp wrapper definitions had no callers.
- Passed: `FindThingInOwner` was removed from the Comp manifest partial after repository search confirmed that specific Comp helper had no direct callers.
- Passed: restore/rollback/dev restore compatibility methods `FindThingForHabitatRollback`, `FindThingForHabitatTransfer`, `FindThingOwnerForHabitatTransfer`, `FindOwnerForHabitatTransferThing`, `OwnerContainsThing`, `GetDiningFoodStackCount`, `FindDiningFoodEntryForActivity`, and `GetHolderTransferState` were retained in the Comp manifest partial for existing callers.
- Passed: `HabitatLaunchExportAccess` surface was reduced by removing restore/rollback-only helpers: `FindThingForHabitatRollback`, `FindThingForHabitatTransfer`, owner-match methods, `OwnerContainsThing`, `FindThingInOwner`, and `GetHolderTransferState`; it now keeps export service/transaction access only.
- Passed: `HabitatLaunchTransferManifestHelper` was kept because it is still shared by export access and retained Comp compatibility wrappers; folding it would create extra churn without reducing behavior risk in this cleanup.
- Passed: no export algorithm, branch ordering, ActivityID format, dining pawn-food pairing, manifest entry behavior, record removal timing, destination add/transfer behavior, or rollback hook semantics changed.
- Passed: no restore/rollback/dev restore implementation files were changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8B verification results:

- Passed: extracted the Habitat LaunchTransfer restore group into `Source\Comps\Habitat\LaunchTransfer\Restore\`.
- Passed: moved restore plan, allocation, transaction carrier, plan builder, transaction runner, committer, dining food allocator, and joy restore implementation files into the Restore feature folder.
- Passed: created top-level internal `HabitatRestoreAccess`, `HabitatRestoreService`, and `HabitatRestoreTransaction`.
- Passed: converted `HabitatRestorePlanBuilder`, `HabitatRestoreTransactionRunner`, `HabitatRestoreCommitter`, `HabitatDiningFoodAllocator`, and `HabitatJoyRestoreService` from nested Comp helper classes into top-level internal classes.
- Passed: `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs` now contains facade/compatibility wrappers plus the narrow restore access factory; `RestoreTransaction.cs` is an empty compatibility partial.
- Passed: restore plan selection, dining food allocation, joy restore, restore transaction ordering, record restore timing, manifest phase/debug note behavior, and restore rollback hook behavior were preserved by moving the existing group as a unit.
- Passed: `Rollback.cs`, `HabitatRestoreRollbackService.cs`, `HabitatDevLivingLocalRestoreService.cs`, and `HabitatDevMixedLocalRestoreService.cs` were not changed.
- Passed: `HabitatRestoreAccess` holds private constructor-supplied holder/list references and exposes semantic operations; no raw `habitatHeldThings` or raw occupant list exposure was added.
- Passed: no Scribe label, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, incoming restore, quarantine, emergency recovery, cargo-food withdrawal, or cargo-food rollback API changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8B-cleanup verification results:

- Passed: deleted empty stale `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.RestoreTransaction.cs`.
- Passed: removed the deleted empty restore transaction partial from `Source\CMC_Shuttle_Extension.csproj`.
- Passed: repository searches confirmed `TryReturnThingToHabitatHolder` and `LogHabitatRestoreFailure` are still used by untouched rollback/dev restore paths through Comp wrappers and by moved restore group classes through `HabitatRestoreAccess`.
- Passed: repository search confirmed `FindThingForHabitatRollback` is still used by untouched rollback paths through the Comp manifest wrapper and by moved `HabitatJoyRestoreService` through `HabitatRestoreAccess`.
- Passed: `TryReturnThingToHabitatHolder`, `LogHabitatRestoreFailure`, and `FindThingForHabitatRollback` were retained where needed; no compatibility wrapper used by rollback/dev restore callers was deleted.
- Passed: `TryReturnThingToHabitatHolder` and `LogHabitatRestoreFailure` Comp wrappers now keep their direct compatibility implementations instead of routing untouched rollback/dev restore callers through `HabitatRestoreAccess`.
- Passed: `HabitatRestoreAccess.OwnerContainsThing` was reduced from an internal access method to a private helper because only `HabitatRestoreAccess` uses it internally.
- Passed: no restore algorithm, branch ordering, restore plan selection, dining food allocation, joy restore behavior, restore transaction ordering, record restore timing, manifest phase/debug note, rollback hook semantic, Rollback.cs, Dev restore implementation, Scribe label, save/load schema, XML, Defs, localization, or `RuntimeSystemKey` changed.
- Passed: no raw holder/list exposure was added.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8C verification results:

- Passed: extracted Habitat LaunchTransfer rollback/recovery logic into `Source\Comps\Habitat\LaunchTransfer\Rollback\`.
- Passed: added top-level internal sealed `HabitatLaunchRollbackAccess`.
- Passed: added top-level internal static `HabitatLaunchRollbackService`.
- Passed: moved `HabitatRestoreRollbackService` to `Source\Comps\Habitat\LaunchTransfer\Rollback\HabitatRestoreRollbackService.cs` and made it top-level internal static.
- Passed: `CompShuttleHabitatOccupancy.LaunchTransfer.Rollback.cs` now contains rollback facade wrappers and the rollback access factory only.
- Passed: export rollback, restore rollback, dining food allocation rollback, safe eject/recovery, manifest phase/debug note, and log/fail text branch bodies were moved as a group without algorithmic redesign.
- Passed: `Export`, `Restore`, and Dev restore implementation files were not changed except for existing compile-required references through unchanged Comp wrapper names.
- Passed: no raw `habitatHeldThings`, raw `ThingOwner`, or raw occupant list exposure was added; `HabitatLaunchRollbackAccess` stores private constructor-supplied references and exposes semantic rollback operations.
- Passed: `Source/CMC_Shuttle_Extension.csproj` includes the new Rollback files exactly once and no stale `HabitatRestoreRollbackService.cs` old path remains.
- Passed: no Scribe label, save/load schema, XML, Defs, localization, or `RuntimeSystemKey` changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8D verification results:

- Passed: mechanically moved `Source\Comps\Habitat\LaunchTransfer\HabitatDevLivingLocalRestoreService.cs` to `Source\Comps\Habitat\LaunchTransfer\Dev\HabitatDevLivingLocalRestoreService.cs`.
- Passed: mechanically moved `Source\Comps\Habitat\LaunchTransfer\HabitatDevMixedLocalRestoreService.cs` to `Source\Comps\Habitat\LaunchTransfer\Dev\HabitatDevMixedLocalRestoreService.cs`.
- Passed: `HabitatJoyRestoreService` was not moved and remains under `Source\Comps\Habitat\LaunchTransfer\Restore\`.
- Passed: namespaces, class names, method bodies, method signatures, branch ordering, ActivityID behavior, manifest phase/debug note/log text behavior, holder/staging mutation behavior, restore/rollback/emergency recovery semantics, production export/restore/rollback behavior, Scribe labels, save/load schema, XML, Defs, localization, and `RuntimeSystemKey` were not changed.
- Passed: `Source/CMC_Shuttle_Extension.csproj` was updated to include the two Dev restore files under `LaunchTransfer\Dev\`.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8E verification results:

- Passed: created `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.Facade.cs`.
- Passed: merged LaunchTransfer facade contents from EntryPoints, Validation, Manifest, ExportLiving, ExportJoy, ExportMixed, Restore, and Rollback partials.
- Passed: deleted the original eight LaunchTransfer facade partial files after moving their wrapper contents.
- Passed: `Source/CMC_Shuttle_Extension.csproj` now includes `CompShuttleHabitatOccupancy.LaunchTransfer.Facade.cs` and no longer includes the deleted LaunchTransfer facade partials.
- Passed: method bodies, method signatures, method names, algorithms, branch ordering inside methods, namespaces, Scribe labels, save/load schema, XML, Defs, localization, and `RuntimeSystemKey` were not changed.
- Passed: Export, Restore, Rollback, and Dev restore implementation files were not touched.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8F-cleanup-1 verification results:

- Passed: moved the ejection Comp adapter/factory from `Source\Comps\Habitat\Ejection\HabitatEjectionService.cs` into `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs`.
- Passed: `HabitatEjectionService.cs` no longer contains a `CompShuttleHabitatOccupancy` partial declaration.
- Passed: method bodies and method signatures were not changed.
- Passed: no LaunchTransfer, Restore, Rollback, Dev restore, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or csproj file was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8F-cleanup-2 verification results:

- Passed: removed pure manifest helper passthroughs from `HabitatLaunchExportAccess`.
- Passed: `HabitatLaunchExportService` now calls `HabitatLaunchTransferManifestHelper` directly for ActivityID, def-name, and label helper calls.
- Passed: search confirmed no remaining export access calls to `BuildHabitatActivityID`, `GetThingDefName`, or `GetThingLabel`.
- Passed: no ActivityID format, label/debug text, manifest behavior, export algorithm, branch ordering, record removal timing, rollback hook, raw holder/list exposure, or public API behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M8D-real verification results:

- Passed: converted `Source\Comps\Habitat\LaunchTransfer\Dev\HabitatDevLivingLocalRestoreService.cs` to top-level internal static `HabitatDevLivingLocalRestoreService`.
- Passed: converted `Source\Comps\Habitat\LaunchTransfer\Dev\HabitatDevMixedLocalRestoreService.cs` to top-level internal static `HabitatDevMixedLocalRestoreService`.
- Passed: added top-level internal sealed `HabitatDevRestoreAccess` for the private Habitat state and existing restore/rollback delegate bridge needed by the moved Dev restore services.
- Passed: the two Dev service files no longer declare `CompShuttleHabitatOccupancy` partial.
- Passed: `CompShuttleHabitatOccupancy.LaunchTransfer.Facade.cs` remains the Comp wrapper owner and now creates `HabitatDevRestoreAccess` for Dev living/mixed restore calls.
- Passed: no production export, production restore, production rollback, Scribe label, save/load schema, XML, Defs, localization, or `RuntimeSystemKey` behavior was intentionally changed.
- Passed: `Source/CMC_Shuttle_Extension.csproj` includes the new `Comps\Habitat\LaunchTransfer\Dev\HabitatDevRestoreAccess.cs` file exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M9A verification results:

- Passed: removed nested compatibility adapter `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler`.
- Passed: removed nested compatibility adapter `CompShuttleHabitatOccupancy.HabitatEjectionService`.
- Passed: updated Comp ejection wrappers to call top-level `HabitatEjectionService` through `CreateEjectionAccess()`.
- Passed: updated Comp reconcile wrappers to call top-level `HabitatOccupancyReconciler` through `CreateReconcileAccess()`.
- Passed: updated Sleep/Joy/Dining occupancy access call sites so they no longer reference nested Comp-qualified adapters.
- Passed: updated Reconcile access to call top-level ejection service through a local ejection access.
- Passed: search confirmed no remaining references to `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler` or `CompShuttleHabitatOccupancy.HabitatEjectionService`.
- Passed: no method signatures of public/internal Comp facade methods changed.
- Passed: no ejection, reconcile, holder/drop/recovery, Scribe label, save/load schema, XML, Defs, localization, or `RuntimeSystemKey` behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10A verification results:

- Passed: `CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs` was moved/deleted and no `FallbackDraw` partial remains.
- Passed: new top-level internal `SurfaceShieldFallbackRenderer` owns the fallback draw implementation under `Source\Comps\ShieldVisual\Rendering\`.
- Passed: no new `CompModularShuttleSurfaceShieldVisual.*.cs` partial file was created.
- Passed: existing draw entry calls now call `SurfaceShieldFallbackRenderer` directly.
- Passed: fallback draw order, pulse timing, alpha/easing formulas, radius formulas, material/mesh selection, shader property names, fallback material behavior, visual tuning constants, and DevMode/log behavior were not intentionally changed.
- Passed: no broad access class, interface, save/load, XML, Defs, localization, `RuntimeSystemKey`, or non-visual system change was introduced.
- Passed: `Source/CMC_Shuttle_Extension.csproj` removed the old fallback partial include and includes `Comps\ShieldVisual\Rendering\SurfaceShieldFallbackRenderer.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10A-cleanup verification results:

- Passed: removed unused `SurfaceShieldFallbackRenderer.NormalizePulseRadius`.
- Passed: removed unused `SurfaceShieldFallbackRenderer.DrawFallbackRing`.
- Passed: removed unused `SurfaceShieldFallbackRenderer.ResolveHexCount(bool brokeShield)`.
- Passed: source search confirms `NormalizePulseRadius` calls now only use `SurfaceShieldFallbackTuning.NormalizePulseRadius` from the shader hit-vector path; no renderer helper remains.
- Passed: source search confirms `DrawFallbackRing` has no remaining source call sites.
- Passed: source search confirms only the used `ResolveHexCount(PulseStrengthTier)` renderer overload remains.
- Passed: no fallback draw algorithm, draw order, pulse timing, alpha/easing/radius formula, material/mesh/shader property behavior, render context structure, Comp partial, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual system behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10B verification results:

- Passed: `CompModularShuttleSurfaceShieldVisual.Diagnostics.cs` was deleted and no diagnostics Comp partial remains.
- Passed: `SurfaceShieldVisualDiagnostics` is now a top-level internal helper under `Source\Comps\ShieldVisual\Diagnostics\`.
- Passed: existing call sites now call `SurfaceShieldVisualDiagnostics` directly rather than routing through the deleted Comp diagnostics partial.
- Passed: no new `CompModularShuttleSurfaceShieldVisual.*.cs` partial file was created.
- Passed: diagnostic text, diagnostic ordering, DevMode gating, and logging behavior were not intentionally changed.
- Passed: draw behavior, shader/material/mesh/pulse behavior, save/load, XML, Defs, localization, `RuntimeSystemKey`, and non-visual systems were not intentionally changed.
- Passed: no broad Access/context class or interface was introduced; diagnostics methods receive only the exact state needed for once-only logging and debug formatting.
- Passed: `Source/CMC_Shuttle_Extension.csproj` removed the old diagnostics partial include and includes `Comps\ShieldVisual\Diagnostics\SurfaceShieldVisualDiagnostics.cs` exactly once.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10C verification results:

- Passed: `SurfaceShieldVisualDevGizmoProvider` is now a top-level internal helper under `Source\Comps\ShieldVisual\Diagnostics\`.
- Passed: the old `CompModularShuttleSurfaceShieldVisual` partial shell was removed from the dev gizmo provider file.
- Passed: existing Comp gizmo call sites call the top-level helper directly with the same method body and labels.
- Passed: no DevMode gating, gizmo ordering, command action, draw, mesh, material, pulse, save/load, XML, Defs, localization, `RuntimeSystemKey`, or non-visual behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10D verification results:

- Passed: `SurfaceShieldMaterialCache` is now a top-level internal cache/helper under `Source\Comps\ShieldVisual\Caching\`.
- Passed: `SurfaceShieldMeshCache` is now a top-level internal cache/helper under `Source\Comps\ShieldVisual\Caching\`.
- Passed: `CompModularShuttleSurfaceShieldVisual.MeshCache.cs` was deleted and its csproj include was removed.
- Passed: cache helper files no longer declare `CompModularShuttleSurfaceShieldVisual` partial shells.
- Passed: call sites now call the top-level cache helpers directly.
- Passed: no mesh generation, material creation/selection, cache key, fallback mesh/material, shader property, draw order, pulse timing, alpha/easing, geometry, mask sampling, tuning, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10E verification results:

- Passed: `SurfaceShieldVisualConfigResolver` is now a top-level internal helper under `Source\Comps\ShieldVisual\Config\`.
- Passed: `CompModularShuttleSurfaceShieldVisual.Config.cs` was deleted and its csproj include was removed.
- Passed: existing config/status call sites now call `SurfaceShieldVisualConfigResolver` directly.
- Passed: no shield status/config lookup, parent/core/port lookup, draw, mesh, material, pulse, tuning, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10F verification results:

- Passed: `SurfaceShieldHullAlphaMaskCache` is now a top-level internal cache/helper under `Source\Comps\ShieldVisual\Caching\`.
- Passed: `CompModularShuttleSurfaceShieldVisual.HullMask.cs` was deleted and its csproj include was removed.
- Passed: `SurfaceShieldHullAlphaMaskCache.cs` no longer declares a `CompModularShuttleSurfaceShieldVisual` partial shell.
- Passed: draw and geometry call sites now call the top-level hull alpha mask cache helper directly.
- Passed: no alpha-mask sampling behavior, texture lookup behavior, cache key behavior, cache lifetime/invalidations, hull visibility behavior, diagnostics text/order/gating, draw order, pulse timing, material/mesh behavior, shader property, geometry algorithm, fallback rendering, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual behavior was intentionally changed.
- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10G verification results:

- Passed: `SurfaceShieldHullGeometry` is now a top-level internal geometry helper under `Source\Comps\ShieldVisual\Geometry\`.
- Passed: `Source\Comps\ShieldVisual\CompModularShuttleSurfaceShieldVisual.Geometry.cs` was deleted and its csproj include was removed.
- Passed: `Source\Comps\ShieldVisual\Geometry\SurfaceShieldHullGeometry.cs` no longer declares a `CompModularShuttleSurfaceShieldVisual` partial shell.
- Passed: draw, pulse, fallback renderer, and hull alpha mask cache call sites now call the top-level geometry helper directly.
- Passed: no geometry algorithm, hit position resolution, hull bounds/rect calculation, UV or alpha mask coordinate behavior, edge/vertical clamp behavior, draw order, pulse timing, material/mesh/cache behavior, fallback rendering, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual behavior was intentionally changed.
- Passed: no broad Access/context/interface and no new `CompModularShuttleSurfaceShieldVisual.*.cs` partial file was introduced.
- Passed: `git diff --check`; Git reported line-ending normalization warnings only.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

M10H verification results:

- Passed: `HullAlphaMaskCache` is now a top-level internal sealed class in `Source\Comps\ShieldVisual\Types\SurfaceShieldVisualTypes.cs`.
- Passed: `ShieldHitPulse` is now a top-level internal struct in `Source\Comps\ShieldVisual\Types\SurfaceShieldVisualTypes.cs`.
- Passed: `Source\Comps\ShieldVisual\CompModularShuttleSurfaceShieldVisual.Types.cs` was deleted and its csproj include was removed.
- Passed: no new `CompModularShuttleSurfaceShieldVisual.*.cs` partial file was created; remaining ShieldVisual Comp partials are the main Comp, Draw, and Pulses partials.
- Passed: no nested `CompModularShuttleSurfaceShieldVisual.HullAlphaMaskCache` or `CompModularShuttleSurfaceShieldVisual.ShieldHitPulse` references remain.
- Passed: `Source\CMC_Shuttle_Extension.csproj` includes `Comps\ShieldVisual\Types\SurfaceShieldVisualTypes.cs` exactly once and has no stale ShieldVisual type include.
- Passed: no field names, constructors, class/struct mutability, pulse semantics, alpha-mask cache semantics, draw, pulse, geometry, fallback, material, mesh, shader, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual behavior was intentionally changed.
- Passed: `git diff --check`; Git reported line-ending normalization warnings only.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Build result: 0 warnings, 0 errors.
- Note: Release build completed; `Assemblies\CeleTech_Shuttle.dll` was regenerated as the expected runnable artifact.

## Manual Test Matrix

LC-01 through LC-04:

- Not required if the work remains pure UI/read-only/helper extraction and does not touch holder, cargo, launch, save/load, rollback, recovery, or destruction behavior.

LC-04B MedicalBay treatment executor extraction:

- test treatment with no medicine
- test treatment with doctor-carried medicine
- test treatment with cargo medicine
- test unavailable medicine fail reason
- test patient remains tracked correctly after treatment
- test save/load with patient in bay

LC-05:

- Add focused manual smoke tests only for the affected service if a command boundary or runtime preflight is touched.
- If mutation slips into scope, stop and split a new milestone.

LC-05A AutoWorkTable cycle runner:

- start AutoWorkTable production with available ingredients and confirm progress/completion
- pause and unpause active production
- block production on missing cargo/logistics/power and confirm status text behavior
- deposit pending products after completion
- test do-until-stock below target and at/above target
- save/load with active production, staged ingredients, and pending products

LC-05B AutoWorkTable staging/deposit helpers:

- test production with all ingredients available
- test missing ingredient fail path
- test partial stack ingredient use
- test product deposited to cargo
- test product deposit failure/rollback
- test save/load during active production cycle

LC-06Q-1 Habitat cargo-food dining facade:

- cargo-food dining withdrawal succeeds
- selected food stack count matches previous behavior
- food enters Habitat holder before dining record creation
- dining record pairs exact pawn and exact food Thing
- cargo withdrawal fails before destination add and food returns to loaded cargo
- destination add failure rolls back to cargo or emergency/drop as before
- pawn holder transfer failure rolls food back as before
- commit failure recovers pawn and rolls food back as before
- rollback failure preserves record/food safety as before
- dining completion finalizes ingest exactly once
- no food duplication
- no food loss
- no pawn duplication/loss
- save/load with active dining cargo food
- launch export/restore/rollback with dining pawn and dining food unchanged

LC-06A Habitat transient carrier extraction:

- smoke test Habitat launch export/restore with sleeping occupants
- smoke test Habitat launch export/restore with dining occupants and food allocations
- smoke test Habitat launch export/restore with joy occupants
- smoke test mixed Habitat restore path
- save/load with sleeping, dining, and joy occupants present

LC-06B Habitat read-only query/diagnostics extraction:

- confirm Habitat sleep/dining/joy counts and read-model occupant lists display correctly
- confirm dining food lookup still finds the paired held food
- confirm joy kind lookup still reports the stored joy kind
- save/load with sleeping, dining, and joy occupants present

LC-06C-1 Habitat sleep occupancy access boundary:

- sleep enter succeeds with a valid powered Habitat
- duplicate sleep enter preserves existing success/no-duplicate behavior
- full sleep slots report the same failure behavior
- unavailable Habitat reports the same failure behavior
- sleeping pawn ticks rest and ejects at the existing wake/full-rest thresholds
- save/load with a sleeping occupant present
- Habitat launch export/restore/rollback with a sleeping occupant

LC-06C-2 Habitat sleep occupancy service top-level move:

- sleep enter succeeds with valid powered habitat
- duplicate sleep enter keeps existing behavior and creates no duplicate record
- sleep slot full fail reason unchanged
- unavailable habitat fail reason unchanged
- sleeping pawn ticks rest and wakes/ejects at the same threshold
- sleep record removed if pawn is no longer contained
- failed pawn holder transfer path behaves unchanged
- save/load with sleeping pawn in habitat
- launch export/restore/rollback with sleeping pawn

LC-06D-1 Habitat joy occupancy access boundary:

- joy enter succeeds with a valid powered Habitat and supported joy kind
- duplicate joy enter preserves existing success/no-duplicate behavior
- full joy slots report the same failure behavior
- unavailable Habitat reports the same failure behavior
- unsupported joy kind aborts with the same behavior
- joy gain and max-tick completion behavior match the previous path
- joy record is removed if the pawn is no longer contained
- failed pawn holder transfer path behaves unchanged
- save/load with joy pawn in Habitat
- launch export/restore/rollback with joy pawn

LC-06D-2 Habitat joy occupancy service top-level move:

- joy enter succeeds with valid powered habitat
- duplicate joy enter keeps existing behavior and creates no duplicate record
- joy slot full fail reason unchanged
- unavailable joy habitat fail reason unchanged
- joy kind preserved
- unsupported joy kind abort behavior unchanged
- joy gain and max tick completion unchanged
- joy thought/dev behavior unchanged
- joy record removed if pawn is no longer contained
- failed pawn holder transfer path behaves unchanged
- save/load with joy occupant in habitat
- launch export/restore/rollback with joy occupant

LC-06E-1 Habitat dining occupancy access boundary:

- inventory food stack split/count preserved
- dining enter succeeds with valid food
- duplicate dining enter behavior unchanged
- dining slot full fail reason unchanged
- unavailable dining habitat fail reason unchanged
- dining record pairs exact pawn and food
- dining chew tick behavior unchanged
- dining completion finalizes ingest exactly once
- dining abort restores food to inventory when possible
- dining abort drops or recovers food exactly as before when inventory restore fails
- cargo-food dining withdrawal success path unchanged
- cargo-food commit failure rollback/recovery path unchanged
- pawn no longer contained cleanup unchanged
- failed pawn holder transfer path behaves unchanged
- save/load with dining pawn and dining food in habitat
- launch export/restore/rollback with dining occupant and food
- no pawn duplication
- no food duplication
- no food loss

LC-06F-1 Habitat dining top-level access split smoke tests:

- inventory food stack split/count preserved
- dining enter succeeds with valid inventory food
- duplicate dining enter behavior unchanged
- dining slot full fail reason unchanged
- unavailable dining habitat fail reason unchanged
- dining record pairs exact pawn and food
- dining chew tick behavior unchanged
- dining completion finalizes ingest exactly once
- dining abort restores food to inventory when possible
- dining abort drops or recovers food exactly as before when inventory restore fails
- cargo-food dining withdrawal success path unchanged
- cargo-food commit failure rollback/recovery path unchanged
- pawn no-longer-contained cleanup unchanged
- failed pawn holder transfer path unchanged
- save/load with dining pawn and dining food in habitat
- launch export/restore/rollback with dining occupant and food
- no pawn duplication
- no food duplication
- no food loss

LC-06J-1 Habitat sleep reconcile smoke tests:

- save/load with valid sleeping pawn
- save/load with stale sleeping record; record removed, pawn/holder unchanged
- tick sleep reconcile with missing pawn; no crash, no holder mutation
- save/load with valid dining pawn+food pair unchanged
- joy record behavior unchanged
- no pawn duplication
- no food duplication
- no pawn/food loss

LC-06J-3A Habitat joy reconcile smoke tests:

- save/load with valid joy occupant
- save/load with stale joy record; record removed as before
- tick joy reconcile with missing pawn; behavior unchanged
- destroyed/dead joy pawn behavior unchanged
- StopJoying path behavior unchanged
- held pawn removal/drop behavior unchanged
- joy kind preservation unchanged
- joy gain/max tick behavior unchanged
- launch export/restore/rollback with joy occupant unchanged
- no pawn duplication
- no pawn loss

LC-06R-1 Habitat LaunchTransfer validation smoke tests:

- living launch validation with valid sleeping pawn
- living launch validation with inventory-food dining pair
- living launch validation with cargo-food dining pair
- joy-only validation with valid joy occupant
- mixed validation with sleep + dining + joy
- validation failure for missing contained pawn
- validation failure for missing dining food
- validation failure for orphan/unassigned dining food
- validation failure for held pawn count mismatch
- validation fail reason text unchanged
- launch readiness UI unchanged
- no export/rollback behavior changed

LC-06 and LC-07 require the full holder/cargo/launch matrix:

- launch validation success and failure
- normal cargo launch and arrival
- refrigerated cargo launch and arrival
- refrigerated launch rollback/fallback recovery
- Habitat occupant export, rollback, restore, and save/load
- MedicalBay patient export, rollback, restore, and save/load
- MechCharger occupant export, rollback, restore, and save/load
- PrisonCell prisoner export, rollback, restore, and save/load
- combined holder transfer where supported
- launch failure injection where DevMode tools exist
- destruction/emergency recovery paths
- no occupant, item, cargo stack, medicine, mech, or prisoner duplication or loss

## Progress

- [x] LC-00 docs-only large-class decomposition plan created.
- [x] LC-01 Surface Shield fallback visual helper extraction.
- [x] LC-02-stage1 Dialog page menu and availability collaborator extraction.
- [x] LC-02A Assembly action router read-only helper extraction.
- [x] LC-03A Assembly removal read-only target/blocker extraction.
- [x] LC-03R Architecture boundary audit after LC-01/LC-02A/LC-03A.
- [x] LC-04A MedicalBay treatment preparation helper extraction.
- [x] LC-04B MedicalBay treatment execution service extraction.
- [x] LC-05A AutoWorkTable cycle runner and production policy extraction.
- [x] LC-05B AutoWorkTable ingredient staging and product deposit extraction.
- [x] LC-06A Habitat transient carrier top-level extraction.
- [x] LC-06B Habitat read-only query and diagnostics extraction.
- [x] LC-06C-1 Habitat sleep occupancy access boundary.
- [x] LC-06C-2 Habitat sleep occupancy service top-level move.
- [x] LC-06C-R Habitat sleep occupancy boundary audit.
- [x] LC-06D-1 Habitat joy occupancy access boundary.
- [x] LC-06D-2 Habitat joy occupancy service top-level move.
- [x] LC-06D-R Habitat joy occupancy boundary audit.
- [x] LC-06E-1 Habitat dining occupancy access boundary.
- [x] LC-06E-R Habitat dining occupancy boundary audit.
- [x] LC-06F-1 top-level Habitat dining occupancy access split.
- [x] LC-06F-2A top-level Habitat sleep occupancy access split.
- [x] LC-06F-2B top-level Habitat joy occupancy access split.
- [x] LC-06G top-level Habitat dining occupancy service move.
- [x] LC-06G-R Habitat dining service boundary audit.
- [x] LC-06H Habitat read-model helper extraction.
- [x] LC-06I Habitat diagnostics/debug helper extraction.
- [x] LC-06I-R Habitat diagnostics/debug helper audit.
- [x] LC-06J-1 Habitat sleep-only reconcile cleanup extraction.
- [x] LC-06J-1-R Habitat sleep-only reconcile cleanup audit.
- [x] LC-06J-3A Habitat joy record-local reconcile cleanup extraction.
- [x] LC-06K Habitat diagnostics partial helper extraction.
- [x] LC-06L Habitat occupancy reconciler top-level move.
- [x] LC-06L-R Habitat occupancy reconciler top-level audit.
- [x] LC-06M Habitat ejection service top-level move.
- [x] LC-06M-R Habitat ejection service top-level audit.
- [x] LC-06N Habitat diagnostics partial top-level helper consolidation.
- [x] LC-06O-1 Delete empty Habitat Types partial.
- [x] LC-06O-2 Remove comment-only Habitat LaunchTransfer anchor partial.
- [x] LC-06P-1 Remove unused private Habitat reconcile wrappers.
- [x] LC-06Q-1 Hide raw Habitat dining cargo-food destination from JobDriver.
- [x] LC-06Q-1-R Habitat dining cargo-food destination boundary audit.
- [x] LC-06R-1 Habitat LaunchTransfer validation service extraction.
- [x] LC-06R-1-R Habitat LaunchTransfer validation boundary audit.
- [x] M7A Habitat Sleep implementation feature-folder move.
- [x] M7B Habitat Joy implementation feature-folder move.
- [x] M7C Habitat Dining implementation feature-folder move.
- [x] M7D Habitat ReadModel implementation feature-folder move.
- [x] M7D-G Habitat extracted implementation feature-folder organization.
- [x] M7H Habitat non-launch facade partial consolidation.
- [x] M8A Habitat LaunchTransfer export group extraction.
- [x] M8A-cleanup Habitat LaunchTransfer export cleanup.
- [x] M8B Habitat LaunchTransfer restore group extraction.
- [x] M8B-cleanup Habitat LaunchTransfer restore cleanup.
- [x] M8C Habitat LaunchTransfer rollback/recovery group extraction.
- [x] M8D Habitat LaunchTransfer dev restore service folder move.
- [x] M8E Habitat LaunchTransfer Comp facade partial consolidation.
- [x] M8F-cleanup-1 Habitat ejection Comp adapter/factory cleanup.
- [x] M8F-cleanup-2 Habitat export access manifest helper passthrough cleanup.
- [x] M8D-real Habitat Dev restore service top-level extraction.
- [x] M9A Habitat nested compatibility adapter removal.
- [x] M10A ShieldVisual fallback draw renderer extraction.
- [x] M10A-cleanup ShieldVisual fallback renderer unused helper cleanup.
- [x] M10B ShieldVisual diagnostics partial extraction.
- [x] M10C ShieldVisual dev gizmo provider top-level helper extraction.
- [x] M10D ShieldVisual mesh/material cache group extraction.
- [x] M10E ShieldVisual config resolver extraction.
- [x] M10F ShieldVisual hull alpha mask cache extraction.
- [x] M10G ShieldVisual geometry helper top-level extraction.
- [x] M10H ShieldVisual transient visual type migration.
- [ ] LC-02 remaining dialog control UI cache/page dispatch extraction.
- [ ] LC-03 Remaining low-risk UI formatter/profiler splits.
- [ ] LC-04 Read-only projection builder splits.
- [ ] LC-05 Medium-risk query/preflight/planner extraction.
- [ ] LC-06 High-risk planning-only transaction maps.
- [ ] LC-07 High-risk executor/rollback extraction.

## Surprises & Discoveries

- The current source tree differs from the older Phase 54 hotspot snapshot: `ShuttleCargoResourceBroker`, `MedicalBayTreatmentService`, and `ShuttleCargoColdTransferService` are smaller after later extraction phases.
- Current top hotspot is `ShuttleControlV2AssemblyActionRouter.cs`, making it a better first code milestone than further cargo or medical executor movement.
- Several remaining large files are high-risk transaction or persistence surfaces and should not be chased only by line count.
- User selected Surface Shield fallback visual helper extraction as the first implementation milestone, so the plan was updated to make that LC-01 instead of starting with the assembly action router.
- After LC-02A, `ShuttleControlV2AssemblyActionRouter.cs` is reduced to 858 lines while retaining command execution and dialog orchestration ownership.
- LC-03A found that refrigerated cargo removal validation still includes `CompShuttleRefrigeratedCargoRegistry.Reconcile(...)`; that path stayed in `ShuttleModuleRemovalService` because it is not a pure read-only blocker.
- LC-03R found no architecture-boundary regression in the M1-M3 commit. The current worktree still contains unrelated uncommitted changes in `AGENTS.md`, `PLANS.md`, two language XML files, a deleted texture scratch file, `Docs.zip`, and `plans/PRESENTATION_REFACTOR_PHASE_SUMMARY.md`; these were not part of the M1-M3 audit target.
- LC-04A found one non-read-only behavior in treatment context preparation: no-tendable-hediff validation releases treatment reservations. That release stayed in `MedicalBayTreatmentService`; the helper only returns a flag telling the facade to preserve the existing release behavior.
- LC-04B confirmed treatment execution can move behind a dependency-injected executor while the facade still owns job assignment and the context-building entry that preserves treatment reservation release behavior.
- LC-05A kept `AutoWorkTableRuntimeSystem.RuntimeSystemKey`, `AutoWorkTableRuntimeState`, save/load labels, and profile/UI surfaces unchanged while moving the production loop behind a runner.
- LC-05B preserved the existing AutoWorkTable cargo broker mutation calls by moving them into focused helpers without changing call order, labels, retry timing, or state status transitions.
- LC-06A found the carrier types in `CompShuttleHabitatOccupancy.Types.cs` were transient and not directly Scribed. Durable Habitat save data remains in `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, and the top-level `ShuttleHabitat*OccupantRecord` classes.
- LC-06B found that the safest Habitat query extraction path is a static helper with narrow method parameters. The comp keeps thin wrappers so private holder/list fields do not need broader visibility.
- LC-06C-1 confirmed the safest first occupancy boundary is sleep-only. Dining and joy still need separate phases because dining carries food rollback semantics and joy carries joy-kind/progress behavior.
- LC-06C-2 found no additional access method was required to move sleep service top-level. The existing sleep access surface was sufficient.
- LC-06C-R found the M6C sleep boundary clean, while the wider working tree still contains unrelated dirty docs, localization XML, scratch/deleted files, and generated artifacts outside the M6C scope.
- LC-06D-1 confirmed joy can be routed through the same access gateway without moving the joy service top-level yet. Dining remains separate because food ownership and rollback are higher risk.
- LC-06D-2 required no new access methods after LC-06D-1. The existing joy access surface was sufficient for the top-level move.
- LC-06D-R found the M6D joy boundary clean. The wider working tree still contains unrelated docs, localization XML, scratch/deleted files, and generated/scratch artifacts outside the M6D scope.
- LC-06E-1 confirmed dining needs a wider access boundary than sleep or joy because it owns inventory food take/restore, cargo-food commit failure handling, ingest finalization, and pawn/food pair cleanup. The service was intentionally not moved top-level in this step.
- LC-06E-R found the dining boundary behaviorally clean, with one small access-surface follow-up: `HabitatOccupancyAccess.IsHeldPawn(Pawn pawn)` is generic and currently broader than needed.
- LC-06F-1 pivoted from a single generic occupancy access object to a per-domain access boundary. The dining access is now top-level internal and the generic `HabitatOccupancyAccess` no longer carries dining methods.
- LC-06F-R found the top-level dining access boundary clean. `HabitatDiningOccupancyAccess` still carries high-risk dining mutation operations, but they are the same semantic operations previously used by the dining service path and are not exposed as raw holder/list access.
- LC-06F-2A continued the per-domain access boundary by moving sleep-only access from `HabitatOccupancyAccess` into top-level `HabitatSleepOccupancyAccess`. The transitional generic access is now joy-only.
- LC-06F-2B completed the per-domain access boundary by moving joy-only access from `HabitatOccupancyAccess` into top-level `HabitatJoyOccupancyAccess`. The transitional generic access file is now retired.
- LC-06G found that dining service top-level movement was mechanical after LC-06F-1: the service already received `HabitatDiningOccupancyAccess`, so no access expansion was required.
- LC-06G-R found no source follow-up for the dining service boundary. The remaining working tree dirt outside M6G is unrelated and should stay out of an M6G checkpoint.
- LC-06H found the Habitat read-model partial had already become a thin facade over `HabitatOccupancyQueryService`, so the safe extraction was a small read-model access/builder split rather than another broad query rewrite.
- LC-06I found `HandleFailedPawnHolderTransfer` is not pure diagnostics because it restores selector state. It stayed in the Comp facade while pure formatting and DevMode warning helpers moved out.
- LC-06I-R found no source follow-up for the diagnostics boundary. Diagnostic text, ordering, and DevMode gating were preserved by moving the exact strings behind formatter/helper calls.
- LC-06I-R2 repeated the diagnostics boundary audit and found no new source follow-up. The only change in this pass is this ExecPlan audit record.
- LC-06J-1 confirmed the only low-risk reconcile extraction is sleep invalid-record cleanup. Dining/joy/holder repair remains too risky for automatic movement because those paths can drop/recover pawns or food.
- LC-06J-1-R found no source follow-up for the sleep reconcile boundary. The sleep access surface remained narrow and the higher-risk dining/joy/holder repair paths stayed in the existing reconciler.
- LC-06J-3A kept the high-risk joy reconcile branches in `HabitatOccupancyReconciler`; only record-local classification and cleanup moved behind a dedicated joy reconcile access/service.
- LC-06K moved the remaining diagnostics facade implementation into `HabitatOccupancyDiagnostics` without changing diagnostic text or selector restore behavior. This deliberately keeps the helper impure only for the existing log/selection side effects.
- LC-06L needed a tiny nested compatibility adapter because sleep, joy, dining, and ejection access classes still call `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler`. The real reconciler logic is top-level; the nested adapter only creates `HabitatOccupancyReconcileAccess` and delegates.
- LC-06L-R found no source follow-up for the top-level reconciler boundary. The broadest reconcile access methods are the holder mutation methods required to preserve the complete moved reconciler behavior.
- LC-06M used the same extraction style as LC-06L: the real ejection service is top-level, while the old nested `CompShuttleHabitatOccupancy.HabitatEjectionService` name remains a thin adapter for existing call sites.
- LC-06M-R found no source follow-up for the top-level ejection boundary. The broadest ejection access method is `TryDropPawn`, which is the semantic holder mutation required to preserve the moved ejection behavior.
- LC-06N found the requested diagnostics extraction already satisfied by the current source: `CompShuttleHabitatOccupancy.Diagnostics.cs` is thin, `HabitatOccupancyDiagnostics` owns the implementation, and `HabitatOccupancyDiagnosticsAccess` supplies the narrow read/selection surface. No Source or csproj edits were required.
- LC-06O-1 confirmed `CompShuttleHabitatOccupancy.Types.cs` was stale after earlier carrier extraction and contained no durable state, Scribe labels, API, TODO, or behavior.
- LC-06O-2 confirmed `CompShuttleHabitatOccupancy.LaunchTransfer.cs` was only a TODO anchor and empty partial shell. The TODO now lives in the high-risk Habitat LaunchTransfer future-work section.
- LC-06P-1 found four stale private Comp reconcile wrappers left behind after the top-level reconciler/ejection/query/access extractions. Full-repo search showed the specific Comp wrappers had no callers while same-name access/service/query methods remain active.
- LC-06Q-1 confirmed the lowest-risk cargo-food boundary improvement is a facade contraction: the raw Habitat holder still exists inside the current transaction bridge, but `JobDriver_HabitatIngest` no longer sees it.
- LC-06Q-1-R confirmed the remaining raw `ThingOwner` exposure is deliberate legacy transaction surface inside the Habitat Comp/cargo bridge, not an AI/job layer exposure.
- LC-06R-1 confirmed Habitat LaunchTransfer validation can be extracted before export/restore/rollback movement. The access still sees private holder/list references internally, but exposes only read-only semantic validation queries.
- LC-06R-1-R found no required source follow-up for the validation boundary. The broadest access method is `GetHeldThing(int)`, which returns a single `Thing` for mixed restore conflict validation and does not expose the raw holder or a mutable collection.
- M7A found `HabitatSleepOccupancyAccess.cs` was already in the Sleep feature folder, so only `HabitatSleepOccupancyService.cs` needed a mechanical move.
- M7B found `HabitatJoyOccupancyAccess.cs` was already in the Joy feature folder, so only `HabitatJoyOccupancyService.cs` needed a mechanical move.
- M7C found `HabitatDiningOccupancyAccess.cs` was already in the Dining feature folder, so only `HabitatDiningOccupancyService.cs` needed a mechanical move.
- M7D created the ReadModel feature folder because all Habitat read-model/query helpers were still in the Habitat root.
- M7D-G found the remaining extracted Habitat implementation files could be organized by existing feature boundaries without touching LaunchTransfer or changing behavior.
- M7H found `CompShuttleHabitatOccupancy.Ejection.cs` was already absent before facade consolidation. Ejection compatibility adapters remain with the existing ejection implementation file and were not touched.
- M8A confirmed the safest LaunchTransfer export extraction unit is the full export group: Manifest, ExportLiving, ExportJoy, ExportMixed, and Transaction move together behind one export access/service boundary.

## Decision Log

- Classified targets by behavioral risk, not just line count.
- Chose Surface Shield fallback visual helper extraction for LC-01 per user direction; limited extraction to pure math/easing/random/flicker and tuning/color helpers, leaving mesh draw primitives in the comp because they depend on private material/property-block state.
- Deferred refrigerated launch transfer, electric launch, cargo rollback, and holder recovery to planning-only maps before any executor movement.
- Required `.csproj` updates for every future new `.cs` file because the project uses explicit compile includes.
- Required .NET Framework 4.7.2 compatible C# syntax for all future code phases.
- Added `SurfaceShieldFallbackMath` and `SurfaceShieldFallbackTuning` as internal helper classes, with no new public API.
- Added `ShuttleAssemblyActionReadOnlyPolicy`, `ShuttleAssemblyActionTextHelper`, and `ShuttleAssemblyInstallCandidateBuilder` as internal helpers for LC-02A, with no new public API.
- Kept all assembly command execution in `ShuttleControlV2AssemblyActionRouter` through `IShuttleCommandExecutor`; the new helpers only evaluate read models, Defs, read ports, labels, tooltips, and candidate ordering.
- Kept `Dialog_ShuttleModuleSelectionV2` and `Dialog_ShuttleSegmentSelectionV2` unchanged; router still owns opening dialogs and handling selected candidates.
- Added `ShuttleControlV2PageAvailabilityService` as a real collaborator for existing page availability and label fallback decisions, with no public API or translation-key change.
- Added `ShuttleControlV2PageMenuController` as a stateful collaborator for existing page menu construction/opening and unavailable-current-page fallback notification state.
- Kept `Dialog_ShuttleControlV2` as the window lifecycle/page body host; page constructors now receive `pageMenuController.OpenPageMenu` instead of a dialog method group.
- Added `ShuttleModuleRemovalTargetResolver` for installed module/segment lookup and `ShuttleModuleRemovalBlockerChecker` for read-only failure-reason blockers, both internal with no new public API.
- Kept `ShuttleModuleRemovalService` as the facade for StartRemoval, StartSegmentRemoval, AssignRemovalWorker, AddRemovalWork, CancelRemoval, Tick, completion, refund, and recovery.
- Kept refrigerated cargo registry reconcile in `ShuttleModuleRemovalService`; only the read-only refrigerated active-transfer blocker was extracted.
- LC-03R audited the M1-M3 decomposition commit against architecture, save/load, UI command, blocker purity, public API, bridge, cargo/holder/launch, profile persistence, csproj include, and .NET Framework 4.7.2 syntax boundaries.
- LC-03R treated `ShuttleModuleRemovalBlockerChecker` calls to `ModuleRuntimeCoordinator.CanRemoveModule`, cargo snapshots, read ports, and occupancy counts as existing read-only validation paths; no new mutation path was introduced by the extraction.
- Added `MedicalBayTreatmentContextBuilder`, `MedicalBayMedicineSourceResolver`, and `MedicalBayTreatmentEligibilityService` as internal helpers for LC-04A, with no new public API.
- Kept `MedicalBayTreatmentService` as the facade and owner for `TendUtility.DoTend`, medicine `SplitOff`, loaded cargo medicine withdrawal, rollback/drop, commit consumed, reservation release, recovery, job assignment, and result notices.
- Kept no-medicine treatment behavior, doctor inventory preference, loaded cargo fallback lookup, and medicine unavailable failure-reason text routed through the existing service behavior.
- Added `MedicalBayTreatmentExecutor` as an internal execution helper for LC-04B, with no new public API.
- Moved existing treatment execution mutation into `MedicalBayTreatmentExecutor`: vanilla `TendUtility.DoTend`, doctor inventory medicine `SplitOff`, loaded cargo medicine withdrawal rollback/commit, unconsumed medicine restore/drop, and spike tend diagnostics.
- Kept `MedicalBayTreatmentService` as the facade for existing public/internal callers, job assignment, read-only eligibility, medicine availability checks, and treatment context building. The executor receives a context factory callback instead of a service reference.
- Added `AutoWorkTableCycleRunner` as an internal helper for the existing AutoWorkTable production tick loop, with no new public API.
- Added `AutoWorkTableProductionPolicyEvaluator` as an internal read-only helper for do-until-stock support checks, primary-product resolution, and stock counting.
- Kept `AutoWorkTableRuntimeSystem` as the registered runtime system and owner of `RuntimeSystemKey`, lifecycle hooks, remove/prelaunch validation, and command-facing selection/pause/policy methods.
- Preserved existing cargo broker call order, ingredient staging, product creation, product deposit, recovery, status text, tick cadence, and progress math by moving the same orchestration into the runner without changing runtime state or Scribe labels.
- Added `AutoWorkTableIngredientStager` as an internal helper for ingredient availability scan, animal corpse staging, batch ingredient staging, and staged ingredient recovery.
- Added `AutoWorkTableProductDepositor` as an internal helper for pending product deposit, retry scheduling, and output/recovery block status handling.
- Kept `AutoWorkTableCycleRunner` responsible for cycle orchestration and post-output policy transitions while delegating cargo mutation helper logic to focused helpers.
- Moved only transient Habitat restore carrier types to top-level internal files: `HabitatRestoreAllocationTypes.cs`, `HabitatRestorePlanTypes.cs`, and `HabitatRestoreTransactionTypes.cs`.
- Left durable Habitat save data and Scribed record carriers in place: `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, `ShuttleHabitatOccupantRecord`, `ShuttleHabitatDiningOccupantRecord`, and `ShuttleHabitatJoyOccupantRecord`.
- Kept all Habitat holder transfer, admission/ejection, launch export, rollback, restore, activity ID, manifest ordering, and transfer phase logic in the existing services/partials.
- Added `HabitatOccupancyQueryService` as an internal read-only helper for idle checks, held thing/pawn lookup, contained record checks, record counts, read-model occupant lists, dining food lookup, and joy kind lookup.
- Added `HabitatOccupancyDiagnostics` as an internal pure diagnostic helper for dining stop/rollback strings and pawn holder transfer failure-reason fallback.
- Kept all Habitat occupancy mutation, holder mutation, job interaction, launch transfer, rollback, restore, Scribe labels, and public facade methods in `CompShuttleHabitatOccupancy` and existing Habitat services.
- Added nested internal `HabitatOccupancyAccess` with only sleep-needed access: host/map/spawned state, sleep habitat lookup, sleeping record count/get/add/remove, sleep record reconcile, contained sleeping pawn checks, pawn holder transfer, failed transfer diagnostics, and sleep eject.
- Kept `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` private. The access object does not expose raw `ThingOwner` or raw occupant lists.
- Routed `HabitatSleepOccupancyService` through `HabitatOccupancyAccess` while keeping the service in its current nested shape. Dining and joy services were not changed.
- Moved `HabitatSleepOccupancyService` to a top-level internal static class without changing the `HabitatOccupancyAccess` surface.
- Kept sleep service constants local to the service after the move (`ThoughtCleanupIntervalTicks = 250`, `FullRestLevel = 0.99f`) to avoid widening comp private constants or adding unnecessary access methods.
- Kept all sleep service state access through `HabitatOccupancyAccess`; dining and joy services remain untouched.
- Audited LC-06C-1 and LC-06C-2 as review-only. No source changes were required; only this ExecPlan audit record was added.
- Treat `Assemblies\CeleTech_Shuttle.dll` as the expected Release build artifact for runnable checkpoints, and exclude it only when deliberately preparing a source-only commit.
- Added joy-only `HabitatOccupancyAccess` methods for powered joy habitat lookup, joy record count/get/add/remove, joy record reconcile, contained joy pawn checks, joy pawn drop, and joy-kind lookup.
- Routed `HabitatJoyOccupancyService` through `HabitatOccupancyAccess` while keeping the service in its current nested file/shape for LC-06D-1.
- Reused the existing access holder-transfer method for joy entry rather than adding a second raw holder-transfer path. No dining access methods were added.
- Moved `HabitatJoyOccupancyService` to a top-level internal static class without changing the `HabitatOccupancyAccess` surface.
- Kept all joy service state access through `HabitatOccupancyAccess`; dining service and launch transfer remain untouched.
- Audited LC-06D-1 and LC-06D-2 as review-only. No source changes were required; only this ExecPlan audit record was added.
- Classified dirty files for an M6D checkpoint. M6D-related files are limited to the Habitat access/joy service/facade files, this ExecPlan, and the Release DLL; unrelated docs, localization XML, deleted scratch texture, and scratch artifacts must be excluded unless intentionally reviewed separately.
- Added dining access methods: `DiningRecordCount`, `TryGetDiningHabitat`, `TryGetAnyDiningHabitat`, `TryGetCargoDiningHabitat`, `ContainsDiningPawn`, `IsContainedDiningPawn`, `IsContainedDiningFood`, `IsHeldPawn`, `GetDiningRecord`, `AddDiningRecord`, `RemoveDiningRecordAt`, `RemoveDiningRecord`, `ReconcileDiningRecordsToContainedThings`, `TryDropDiningPawn`, `TryGetDiningFoodForPawn`, `TryTakeDiningFoodFromInventory`, `RestoreDiningFoodToInventoryOrDrop`, `TryResolveDiningStopPair`, `TryRecoverDiningPawnAfterCargoCommitFailure`, `IsDiningFoodSafelyOutAfterCargoCommitFailure`, `DescribeDiningFoodRollbackState`, and `DescribeDiningStopState`.
- Kept dining mutation methods narrow: `AddDiningRecord` only creates and inserts one pawn/food dining record; remove methods only remove one record; `TryTakeDiningFoodFromInventory` only performs the existing inventory `Take` plus Habitat-holder `TryAdd` rollback path; `RestoreDiningFoodToInventoryOrDrop` only restores the exact food Thing to inventory/recovery/drop; `TryResolveDiningStopPair` only runs the existing paired pawn/food stop resolution; `TryRecoverDiningPawnAfterCargoCommitFailure` only runs the existing dining pawn recovery path; `TryDropDiningPawn` only delegates the existing dining pawn drop wrapper.
- Kept `TryGetDiningFoodDestinationForCargoWithdrawal` unchanged because redesigning the raw cargo withdrawal destination requires a separate cargo-food transaction phase.
- Confirmed no raw holder/list exposure was added. `HabitatOccupancyAccess` uses private fields internally but does not return `ThingOwner`, `habitatHeldThings`, `diningOccupants`, or any occupant list.
- Confirmed cargo-food transaction semantics did not change: `HabitatFoodWithdrawal.TryCommit`, `TryRollback`, withdrawal destination handling, loaded cargo notify behavior, and commit failure recovery order remain on the existing path.
- Routed `HabitatDiningOccupancyService` through `HabitatOccupancyAccess` while keeping the service nested/current-shape for LC-06E-1.
- Audited LC-06E-1 as review-only. No source changes were required during the audit; only this ExecPlan audit record was added.
- Recorded `HabitatOccupancyAccess.IsHeldPawn(Pawn pawn)` as a follow-up because it exposes a generic held-pawn query on the access object even though the dining service does not call it directly.
- Added top-level internal sealed `HabitatDiningOccupancyAccess`; it is not nested inside `CompShuttleHabitatOccupancy`.
- Added dining access members: `Host`, `HostMap`, `IsSpawnedHost`, `DiningRecordCount`, `EnsureInitialized`, `TryGetDiningHabitat`, `TryGetAnyDiningHabitat`, `TryGetCargoDiningHabitat`, `ContainsDiningPawn`, `IsContainedDiningPawn`, `IsContainedDiningFood`, `GetDiningRecord`, `AddDiningRecord`, `RemoveDiningRecordAt`, `RemoveDiningRecord`, `ReconcileDiningRecordsToContainedThings`, `TryDropDiningPawn`, `TryGetDiningFoodForPawn`, `TryTakeDiningFoodFromInventory`, `RestoreDiningFoodToInventoryOrDrop`, `TryResolveDiningStopPair`, `TryRecoverDiningPawnAfterCargoCommitFailure`, `IsDiningFoodSafelyOutAfterCargoCommitFailure`, `DescribeDiningFoodRollbackState`, `DescribeDiningStopState`, `TryMovePawnIntoHabitatHolder`, `HandleFailedPawnHolderTransfer`, and `GetPawnHolderTransferFailureReason`.
- Kept dining mutation methods narrow in `HabitatDiningOccupancyAccess`: record add/remove only affects one dining record, inventory food take only performs the existing split/take plus Habitat-holder add rollback path, food restore/drop only handles the exact food Thing, stop-pair resolution only preserves the existing pawn/food recovery path, and pawn holder movement only wraps the existing dining entry holder transfer.
- Kept `TryGetDiningFoodDestinationForCargoWithdrawal` unchanged; cargo withdrawal destination handling still returns through the existing Comp facade and was not redesigned.
- Confirmed no raw holder/list exposure was added. `HabitatDiningOccupancyAccess` stores private constructor-supplied references to the Habitat holder and dining record list, but does not expose `ThingOwner`, `habitatHeldThings`, `diningOccupants`, or generic collection accessors.
- Confirmed cargo-food transaction semantics did not change: `HabitatFoodWithdrawal.TryCommit`, `TryRollback`, withdrawal destination handling, loaded cargo notify behavior, and commit failure recovery order remain on the existing path.
- Confirmed no dining methods were added to `HabitatOccupancyAccess`; LC-06F-1 removed the existing dining-specific methods and the broad `IsHeldPawn(Pawn pawn)` method from that generic access object.
- Audited LC-06F-1 as review-only. No source changes were required during the audit; only this ExecPlan audit record was added.
- Classified `HabitatDiningOccupancyAccess` methods as semantic despite holding private raw references internally: no method returns `ThingOwner`, `habitatHeldThings`, `diningOccupants`, or generic collection accessors.
- Added top-level internal sealed `HabitatSleepOccupancyAccess`; it is not nested inside `CompShuttleHabitatOccupancy`.
- Moved sleep access methods from `HabitatOccupancyAccess` to `HabitatSleepOccupancyAccess`: `Host`, `HostMap`, `IsSpawnedHost`, `SleepingRecordCount`, `EnsureInitialized`, `TryGetSleepHabitat`, `ContainsSleepingPawn`, `IsContainedSleepingPawn`, `GetSleepingRecord`, `AddSleepingRecord`, `RemoveSleepingRecordAt`, `ReconcileSleepingRecordsToContainedPawns`, `TryEjectSleepingRecord`, `TryMovePawnIntoHabitatHolder`, `HandleFailedPawnHolderTransfer`, and `GetPawnHolderTransferFailureReason`.
- Confirmed `HabitatOccupancyAccess` no longer contains sleep-specific methods after LC-06F-2A; it remains as a transitional joy access only.
- Confirmed no dining or joy service methods were changed in LC-06F-2A.
- Confirmed no raw holder/list exposure was added. `HabitatSleepOccupancyAccess` stores private constructor-supplied references to the Habitat holder and sleeping record list, but does not expose `ThingOwner`, `habitatHeldThings`, `sleepingOccupants`, or generic collection accessors.
- Added top-level internal sealed `HabitatJoyOccupancyAccess`; it is not nested inside `CompShuttleHabitatOccupancy`.
- Moved joy access methods from `HabitatOccupancyAccess` to `HabitatJoyOccupancyAccess`: `Host`, `HostMap`, `IsSpawnedHost`, `JoyRecordCount`, `EnsureInitialized`, `TryGetJoyHabitat`, `ContainsJoyPawn`, `IsContainedJoyPawn`, `GetJoyRecord`, `AddJoyRecord`, `RemoveJoyRecordAt`, `RemoveJoyRecord`, `ReconcileJoyRecordsToContainedPawns`, `TryDropJoyPawn`, `TryGetJoyKindForPawn`, `TryMovePawnIntoHabitatHolder`, `HandleFailedPawnHolderTransfer`, and `GetPawnHolderTransferFailureReason`.
- Confirmed `HabitatOccupancyAccess` no longer contains joy methods after LC-06F-2B; the transitional access file was removed.
- Confirmed no dining or sleep behavior was changed in LC-06F-2B.
- Confirmed no raw holder/list exposure was added. `HabitatJoyOccupancyAccess` stores private constructor-supplied references to the Habitat holder and joy record list, but does not expose `ThingOwner`, `habitatHeldThings`, `joyOccupants`, or generic collection accessors.
- Moved `HabitatDiningOccupancyService` from a nested class inside `CompShuttleHabitatOccupancy` to a top-level internal static class.
- Confirmed `HabitatDiningOccupancyAccess` surface did not change in LC-06G; no access additions were required.
- Kept `MinimumDiningChewTicks = 60` as a private service constant after the top-level move instead of widening the Comp private constant.
- Confirmed no raw holder/list exposure was added. `HabitatDiningOccupancyAccess` still stores private constructor-supplied references only and does not expose `ThingOwner`, `habitatHeldThings`, `diningOccupants`, or generic collection accessors.
- Confirmed `TryGetDiningFoodDestinationForCargoWithdrawal` was not redesigned and still returns through the existing Comp facade.
- Confirmed no cargo-food transaction semantics changed: withdrawal destination handling, `HabitatFoodWithdrawal.TryCommit`, `TryRollback`, and commit-failure recovery order remain on the existing path.
- Confirmed no launch transfer, save/load, restore, or rollback logic changed in LC-06G.
- Audited LC-06G as review-only. No source changes were required during the audit; only this ExecPlan audit record was added.
- Confirmed the M6G source diff did not modify `HabitatDiningOccupancyAccess`, `CompShuttleHabitatOccupancy.Dining.cs`, launch transfer files, Scribe/save-load files, XML, Defs, or localization files.
- Confirmed unrelated dirty files must be excluded from an M6G checkpoint unless separately reviewed: `AGENTS.md`, `PLANS.md`, two language XML files, `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.
- Added top-level internal sealed `HabitatOccupancyReadModelAccess`; it keeps private constructor-supplied references to the Habitat holder and occupant record lists and exposes only semantic read-model list methods.
- Added top-level internal static `HabitatOccupancyReadModelBuilder`; it builds sleeping, dining, joy, and combined occupant reading lists through the read-model access.
- Kept `CompShuttleHabitatOccupancy.ReadModel.cs` as the existing facade surface. It still calls `EnsureInitialized` before constructing the read-model access, preserving the previous initialization timing.
- Confirmed no raw holder/list exposure was added. `HabitatOccupancyReadModelAccess` does not return `ThingOwner`, `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, or any occupant record list.
- Confirmed no occupancy mutation, holder transfer, service behavior, launch transfer, save/load, restore, rollback, ejection, XML, Def, localization, `RuntimeSystemKey`, or save schema logic changed in LC-06H.
- Added top-level internal sealed `HabitatOccupancyDiagnosticsAccess`; it stores private constructor-supplied Habitat holder/dining record references and exposes only read-only contained dining pawn/food checks.
- Added top-level internal static `HabitatOccupancyDebugFormatter`; it formats the existing DevMode warning strings without changing text.
- Extended `HabitatOccupancyDiagnostics` to own the moved dining stop/rollback description overloads and DevMode warning helper entry points.
- Kept `HandleFailedPawnHolderTransfer` in `CompShuttleHabitatOccupancy.Diagnostics.cs` because it includes selector restoration behavior and is not a pure read-only diagnostics helper.
- Confirmed diagnostics helpers are read-only with respect to pawns, things, records, jobs, holders, cargo, assembly/runtime/profile state, and save state. They only perform the existing diagnostic formatting and DevMode logging.
- Confirmed log/debug text was preserved exactly. No intentional diagnostic text changes were made.
- Confirmed no raw holder/list exposure was added. `HabitatOccupancyDiagnosticsAccess` does not return `ThingOwner`, `habitatHeldThings`, `diningOccupants`, or any occupant record list.
- Confirmed no save/load, launch, ejection, reconcile, restore, rollback, emergency recovery, XML, Def, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06I.
- Audited LC-06I as review-only. No source changes were required during the audit; only this ExecPlan audit record was added.
- Confirmed diagnostics helper logging is the existing diagnostic side effect, not a new game-state mutation path.
- Confirmed M6I did not change `Reconcile`, `Ejection`, `LaunchTransfer`, `Restore`, `Rollback`, emergency recovery, Scribe/save-load, XML, Def, localization, `RuntimeSystemKey`, or save/load schema files.
- Re-audited LC-06I as review-only for LC-06I-R2. No source changes were required during the repeated audit; only this ExecPlan audit record was added.
- Added top-level internal sealed `HabitatSleepReconcileAccess` with only `SleepingRecordCount`, `GetSleepingRecord(int index)`, `RemoveSleepingRecordAt(int index)`, and `IsHeldPawn(Pawn pawn)`.
- Added top-level internal static `HabitatSleepReconcileService` and moved the sleep-only `RemoveInvalidRecords` loop into it.
- Kept `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler.ReconcileRecordsToContainedPawns` as the facade that constructs the dedicated sleep reconcile access and delegates to the service.
- Confirmed only sleep invalid-record cleanup moved. The moved logic still removes null sleep records, calls `record.Sanitize()`, and removes sleep records whose pawn is null or no longer held.
- Confirmed dining reconcile, joy reconcile, orphan food repair, unknown held pawn repair, destroyed pawn holder removal, and all ejection/launch/restore/rollback/recovery paths stayed in the existing reconciler or existing services.
- Confirmed no holder drop/recovery path moved and no `habitatHeldThings` mutation was introduced by the sleep reconcile service.
- Confirmed no raw holder/list exposure was added. `HabitatSleepReconcileAccess` stores private constructor-supplied references but does not return `ThingOwner`, `habitatHeldThings`, `sleepingOccupants`, or generic collection accessors.
- Confirmed `PostExposeData` reconcile call order remains sleep, dining, joy.
- Audited LC-06J-1 as review-only for LC-06J-1-R. No source changes were required during the audit; only this ExecPlan audit record was added.
- LC-06J-1-R confirmed `HabitatSleepReconcileAccess` is intentionally narrow: `SleepingRecordCount`, `GetSleepingRecord`, `RemoveSleepingRecordAt`, and `IsHeldPawn`.
- LC-06J-1-R confirmed no method in the sleep reconcile access/service exposes raw holder/list state or can drop/recover pawns or food.
- Added top-level internal sealed `HabitatJoyReconcileAccess` with only `JoyRecordCount`, `GetJoyRecord(int index)`, `RemoveJoyRecordAt(int index)`, and `IsHeldPawn(Pawn pawn)`.
- Added top-level internal static `HabitatJoyReconcileService` for joy record-local cleanup and classification helpers.
- Moved exact joy reconcile logic only for null record removal, `record.Sanitize()`, invalid-state flag calculation, `record.StopJoying()`, and `RemoveJoyRecordAt(index)`.
- Confirmed full `RemoveInvalidJoyRecords` was not moved. The existing reconciler still owns map lookup, invalid branch ordering, destroyed pawn handling, drop/ejection calls, and the final unknown-held-pawn reconcile call.
- Confirmed destroyed/drop/holder mutation branches stayed in `HabitatOccupancyReconciler`: `RemoveDestroyedHeldPawn`, `TryDropJoyPawn`, `ReconcileUnknownHeldPawns`, and `TryDropUnclassifiedPawn`.
- Confirmed dining reconcile, orphan dining food repair, and dining pawn-food recovery/drop behavior stayed in `HabitatOccupancyReconciler`.
- Confirmed no holder drop/recovery path moved and no `habitatHeldThings` mutation was introduced by the joy reconcile service.
- Confirmed no raw holder/list exposure was added. `HabitatJoyReconcileAccess` stores private constructor-supplied references but does not return `ThingOwner`, `habitatHeldThings`, `joyOccupants`, or generic collection accessors.
- Confirmed `PostExposeData` reconcile call order remains sleep, dining, joy.
- Moved the remaining `HandleFailedPawnHolderTransfer` branch implementation from `CompShuttleHabitatOccupancy.Diagnostics.cs` into `HabitatOccupancyDiagnostics.HandleFailedPawnHolderTransfer`.
- Extended `HabitatOccupancyDiagnosticsAccess` with host selection support so the moved transfer-recovery logic can preserve the existing `Find.Selector.Select(this.parent, false, false)` behavior without exposing raw holder/list state.
- Kept `CompShuttleHabitatOccupancy.Diagnostics.cs` as thin wrappers only. It constructs diagnostics access and delegates to `HabitatOccupancyDiagnostics`.
- Confirmed diagnostic text, warning/error ordering, DevMode gating, failure-reason fallback, and selector restore behavior were preserved in LC-06K.
- Confirmed no ejection, reconcile, launch transfer, restore, rollback, emergency recovery, Scribe/save-load, XML, Def, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06K.
- Confirmed no new `.cs` files were added for LC-06K; the existing diagnostics helper/access files were already included in the old-style csproj.
- Moved the full current `HabitatOccupancyReconciler` implementation to a top-level internal static class without splitting or changing the reconcile algorithms.
- Added top-level internal sealed `HabitatOccupancyReconcileAccess` as the only access boundary required by the moved reconciler.
- Kept `CompShuttleHabitatOccupancy` as Scribe owner, IThingHolder owner, ThingOwner owner, and private field owner. `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, and `joyOccupants` remain private.
- Added only a thin nested compatibility adapter under `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler` so existing access/ejection call sites can keep their names while delegating to the top-level reconciler.
- Confirmed no raw holder/list exposure was added. `HabitatOccupancyReconcileAccess` exposes semantic operations such as single held-thing/record access, record add/remove, holder drop/remove operations, diagnostics, and dining/joy reconcile delegates, but does not return `ThingOwner` or occupant lists.
- Confirmed record cleanup, holder drop, ejection, orphan food, unknown pawn, and destroyed pawn handling behavior stayed in the moved reconciler/access path.
- Confirmed `PostExposeData` reconcile call order remains sleep, dining, joy.
- Confirmed no launch transfer, restore, rollback, emergency recovery, Scribe/save-load label, XML, Def, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06L.
- Audited LC-06L as review-only for LC-06L-R. No source changes were required during the audit; only this ExecPlan audit record was added.
- Confirmed `HabitatOccupancyReconcileAccess` does not return raw `ThingOwner`, `habitatHeldThings`, or raw occupant lists.
- Confirmed `TryDropHeldThing` and `RemoveHeldPawn` are the broadest access methods; they are the semantic holder mutation operations required by the complete moved reconciler and should not be reused outside reconcile without a separate review.
- Confirmed unrelated dirty files must be excluded from an M6L checkpoint unless separately reviewed: `AGENTS.md`, `PLANS.md`, two language XML files, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.
- Extracted ejection classes for LC-06M: top-level internal static `HabitatEjectionService` and top-level internal sealed `HabitatEjectionAccess`.
- Kept `CompShuttleHabitatOccupancy.HabitatEjectionService` as a thin compatibility adapter. It preserves the original method signatures used by Comp partials and access classes, then delegates to the top-level service.
- Confirmed original ejection branch/order behavior was preserved: null map checks, initialization/reconcile order, reverse record scans, unclassified fallback, containment checks, holder drop calls, sleep thought application, record stop/remove order, and dropped joy pawn result assignment.
- Confirmed no raw holder/list exposure was added. `HabitatEjectionAccess` exposes semantic record lookup/count, reconcile calls, abort/eject/drop operations, and sleep habitat lookup, but does not return `ThingOwner`, `habitatHeldThings`, or occupant lists.
- Confirmed no save/load, Scribe label, XML, Def, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, or emergency recovery behavior changed in LC-06M.
- Audited LC-06M as review-only for LC-06M-R. No source changes were required during the audit; only this ExecPlan audit record was added.
- Confirmed `TryDropPawn` is intentionally the broadest ejection access method and should stay confined to the ejection service/reviewed call sites.
- Confirmed unrelated dirty files must be excluded from an M6M checkpoint unless separately reviewed: `AGENTS.md`, `PLANS.md`, two language XML files, deleted `Textures\Icon\EliminateBackGround.asv`, `Docs.zip`, and `plans\PRESENTATION_REFACTOR_PHASE_SUMMARY.md`.
- Consolidated LC-06N diagnostics extraction status without further source movement because `HabitatOccupancyDiagnostics` and `HabitatOccupancyDiagnosticsAccess` already contain the moved implementation.
- Confirmed `CompShuttleHabitatOccupancy.Diagnostics.cs` contains only thin private wrappers plus the diagnostics access factory.
- Confirmed diagnostic text/order/gating was preserved. Existing `Log.Error`, `Log.Warning`, `Prefs.DevMode` checks, failure-reason fallback, and selector restoration behavior remain in the helper path.
- Confirmed diagnostics helpers are read-only with respect to Habitat occupancy state: they do not mutate pawns, things, records, jobs, holder contents, cargo, runtime state, or save state. The only side effects are the pre-existing logging and selector restoration behavior.
- Confirmed no raw holder/list exposure was added. `HabitatOccupancyDiagnosticsAccess` does not return `ThingOwner`, `habitatHeldThings`, `diningOccupants`, or any occupant list.
- Confirmed no save/load, launch, restore, rollback, reconcile, ejection, Scribe label, XML, Def, localization, `RuntimeSystemKey`, or save schema behavior changed in LC-06N.
- Deleted the empty Habitat Types partial and removed its old-style csproj include.
- Confirmed only the empty partial shell was removed; no record carrier, Scribed data, holder ownership, service, read-model, diagnostics, reconcile, ejection, launch transfer, restore, or rollback logic moved.
- Confirmed no XML, Def, localization, save/load label, Scribe label, or save schema change was made in LC-06O-1.
- Moved the `HabitatLaunchTransferTransaction` TODO from the comment-only partial into the ExecPlan high-risk Habitat LaunchTransfer future-work section.
- Deleted the comment-only Habitat LaunchTransfer anchor partial and removed its old-style csproj include.
- Confirmed no implementation file under `Source\Comps\Habitat\LaunchTransfer\*` changed in LC-06O-2.
- Confirmed no launch transfer behavior, restore, rollback, manifest, export, transaction, Scribe/save-load, XML, Def, localization, or `RuntimeSystemKey` changed in LC-06O-2.
- Removed exactly these unused private Comp reconcile wrappers from `CompShuttleHabitatOccupancy.Reconcile.cs`: `IsHeldPawn(Pawn)`, `FindHeldPawnByThingID(int)`, `TryDropUnclassifiedPawn(Pawn, Map)`, and `IsValidSleepingRecord(ShuttleHabitatOccupantRecord)`.
- Full repo search confirmed the specific Comp private wrappers had no callers. Same-name methods in `HabitatOccupancyQueryService`, `HabitatEjectionAccess`, `HabitatEjectionService`, `HabitatDiningOccupancyAccess`, and reconcile access/service classes were kept.
- Confirmed the nested reconciler adapter and `CreateReconcileAccess()` were unchanged in LC-06P-1.
- Confirmed no launch/restore/rollback/ejection behavior changed in LC-06P-1.
- Added new Habitat dining facade method signature: `internal bool TryBeginDiningCargoFoodWithdrawal(Pawn pawn, HabitatProfile habitat, IShuttleHabitatFoodSource foodSource, out HabitatFoodWithdrawal withdrawal, out string failReason)`.
- Confirmed `JobDriver_HabitatIngest` no longer receives raw `ThingOwner<Thing>` and no longer calls `TryGetDiningFoodDestinationForCargoWithdrawal`.
- Kept `TryGetDiningFoodDestinationForCargoWithdrawal` as a legacy Habitat-internal bridge for the current transaction shape.
- Confirmed `IShuttleHabitatFoodSource` API was unchanged in LC-06Q-1.
- Confirmed `HabitatFoodWithdrawal` was unchanged in LC-06Q-1.
- Confirmed rollback/drop/cargo transaction semantics were unchanged: the new facade still calls `TryBeginHabitatFoodWithdrawal` with the same reason text, destination path, and transaction object.
- Confirmed no save/load, launch transfer, restore, or rollback behavior changed in LC-06Q-1.
- Audited LC-06Q-1 as review-only for LC-06Q-1-R. No source changes were required during the audit; only this ExecPlan audit record was added.
- Confirmed `JobDriver_HabitatIngest` no longer has a `ThingOwner<Thing>` destination local and no longer calls `TryGetDiningFoodDestinationForCargoWithdrawal`.
- Confirmed `TryGetDiningFoodDestinationForCargoWithdrawal` remains only as the current Habitat-internal legacy bridge used by `TryBeginDiningCargoFoodWithdrawal`.
- Confirmed `IShuttleHabitatFoodSource` and `HabitatFoodWithdrawal` remained unchanged during the review.
- Added top-level internal sealed `HabitatLaunchTransferValidationAccess` and top-level internal static `HabitatLaunchTransferValidationService` for LC-06R-1.
- Moved validation logic for `CanTransferLivingForLaunch`, `CanTransferJoyOnlyForLaunch`, `CanTransferMixedForLaunch`, `TryValidateMixedExportState`, `TryValidateLivingExportState`, `TryValidateHabitatMixedRestoreHolderConflicts`, and `TryValidateHabitatMixedLocalStagingRestorePlan` behind the validation service.
- Kept the Comp validation facade signatures unchanged; `CompShuttleHabitatOccupancy.LaunchTransfer.Validation.cs` now delegates to the validation service and constructs the access.
- Confirmed the validation access is read-only. It exposes record counts, single-record lookup, contained pawn/food checks, held pawn count, unassigned dining food query, and single held-thing lookup for mixed restore conflict validation.
- Confirmed no raw holder/list exposure was added. `HabitatLaunchTransferValidationAccess` stores private constructor-supplied references but does not return `ThingOwner`, `habitatHeldThings`, `sleepingOccupants`, `diningOccupants`, `joyOccupants`, or generic collection accessors.
- Confirmed no ThingOwner mutation, record removal, manifest mutation, export, restore, rollback, transaction, or dev restore code moved in LC-06R-1.
- Confirmed validation text/order/fail reasons were preserved by moving the existing branch bodies as a unit and leaving export/restore callers on the same wrapper methods.
- Audited LC-06R-1 as review-only for LC-06R-1-R. No source code changes were made during the audit; only this ExecPlan audit record was added.
- Confirmed `HabitatLaunchTransferValidationAccess.GetHeldThing(int)` is the broadest validation access method. It returns one `Thing` for conflict scanning only, does not expose `ThingOwner` or a collection, and should remain confined to LaunchTransfer validation.
- Confirmed LC-06R-1-R source diff scope excludes export living/joy/mixed, transaction, restore, rollback, dev restore, cargo-food withdrawal, Scribe/save-load, XML, Defs, localization, and `RuntimeSystemKey` files.
- M7A was a mechanical file organization step only.
- M7A moved `Source\Comps\Habitat\HabitatSleepOccupancyService.cs` to `Source\Comps\Habitat\Sleep\HabitatSleepOccupancyService.cs`.
- M7A left `Source\Comps\Habitat\Sleep\HabitatSleepOccupancyAccess.cs` in place because it was already in the Sleep feature folder.
- M7A left `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Sleep.cs` in place as the Comp facade partial.
- M7A changed no method bodies, namespaces, algorithms, branch ordering, facade signatures, raw holder/list exposure, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, dining, joy, cargo, or holder behavior.
- M7A updated `Source/CMC_Shuttle_Extension.csproj` to reference `Comps\Habitat\Sleep\HabitatSleepOccupancyService.cs`.
- M7B was a mechanical file organization step only.
- M7B moved `Source\Comps\Habitat\HabitatJoyOccupancyService.cs` to `Source\Comps\Habitat\Joy\HabitatJoyOccupancyService.cs`.
- M7B left `Source\Comps\Habitat\Joy\HabitatJoyOccupancyAccess.cs` in place because it was already in the Joy feature folder.
- M7B left `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Joy.cs` in place as the Comp facade partial.
- M7B changed no method bodies, namespaces, algorithms, branch ordering, facade signatures, raw holder/list exposure, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, dining, sleep, cargo, or holder behavior.
- M7B updated `Source/CMC_Shuttle_Extension.csproj` to reference `Comps\Habitat\Joy\HabitatJoyOccupancyService.cs`.
- M7C was a mechanical file organization step only.
- M7C moved `Source\Comps\Habitat\HabitatDiningOccupancyService.cs` to `Source\Comps\Habitat\Dining\HabitatDiningOccupancyService.cs`.
- M7C left `Source\Comps\Habitat\Dining\HabitatDiningOccupancyAccess.cs` in place because it was already in the Dining feature folder.
- M7C left `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Dining.cs` in place as the Comp facade partial.
- M7C changed no method bodies, namespaces, algorithms, branch ordering, facade signatures, raw holder/list exposure, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, joy, sleep, cargo, or holder behavior.
- M7C updated `Source/CMC_Shuttle_Extension.csproj` to reference `Comps\Habitat\Dining\HabitatDiningOccupancyService.cs`.
- M7D was a mechanical file organization step only.
- M7D moved `Source\Comps\Habitat\HabitatOccupancyReadModelAccess.cs` to `Source\Comps\Habitat\ReadModel\HabitatOccupancyReadModelAccess.cs`.
- M7D moved `Source\Comps\Habitat\HabitatOccupancyReadModelBuilder.cs` to `Source\Comps\Habitat\ReadModel\HabitatOccupancyReadModelBuilder.cs`.
- M7D moved `Source\Comps\Habitat\HabitatOccupancyQueryService.cs` to `Source\Comps\Habitat\ReadModel\HabitatOccupancyQueryService.cs`.
- M7D left `Source\Comps\Habitat\CompShuttleHabitatOccupancy.ReadModel.cs` in place as the Comp facade partial.
- M7D changed no method bodies, namespaces, algorithms, branch ordering, facade signatures, raw holder/list exposure, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, launch transfer, restore, rollback, ejection, reconcile, sleep, joy, dining, cargo, or holder behavior.
- M7D updated `Source/CMC_Shuttle_Extension.csproj` to reference the three moved ReadModel files under `Comps\Habitat\ReadModel\`.
- M7D-G was a mechanical directory organization step only.
- M7D-G left M7D ReadModel files in `Source\Comps\Habitat\ReadModel\`.
- M7D-G moved `Source\Comps\Habitat\HabitatOccupancyDiagnosticsAccess.cs` to `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDiagnosticsAccess.cs`.
- M7D-G moved `Source\Comps\Habitat\HabitatOccupancyDiagnostics.cs` to `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDiagnostics.cs`.
- M7D-G moved `Source\Comps\Habitat\HabitatOccupancyDebugFormatter.cs` to `Source\Comps\Habitat\Diagnostics\HabitatOccupancyDebugFormatter.cs`.
- M7D-G moved `Source\Comps\Habitat\HabitatOccupancyReconciler.cs` to `Source\Comps\Habitat\Reconcile\HabitatOccupancyReconciler.cs`.
- M7D-G left existing Reconcile access/service files in `Source\Comps\Habitat\Reconcile\`.
- M7D-G moved `Source\Comps\Habitat\HabitatEjectionService.cs` to `Source\Comps\Habitat\Ejection\HabitatEjectionService.cs`.
- M7D-G left `Source\Comps\Habitat\Ejection\HabitatEjectionAccess.cs` in place.
- M7D-G changed no method bodies, namespaces, usings, algorithms, branch ordering, facade signatures, class names, raw holder/list exposure, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, cargo transaction, holder transaction, or manifest behavior.
- M7D-G did not touch LaunchTransfer, restore, rollback, or dev restore source files.
- M7D-G updated `Source/CMC_Shuttle_Extension.csproj` to reference the moved Diagnostics/Reconcile/Ejection files under their feature folders.
- M7H was a mechanical facade partial consolidation.
- M7H merged `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Sleep.cs`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Joy.cs`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Dining.cs`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.ReadModel.cs`, `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Diagnostics.cs`, and `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Reconcile.cs` into `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs`.
- M7H deleted the six merged facade partial files listed above.
- M7H did not merge or delete `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Ejection.cs` because that file was already absent from the current source tree and csproj before M7H.
- M7H changed no method bodies, method signatures, method names, algorithms, branch ordering, namespaces, raw holder/list exposure, Scribe labels, save/load schema, XML, Defs, localization, `RuntimeSystemKey`, cargo transaction, holder transaction, restore, rollback, or manifest behavior.
- M7H did not touch `Source\Comps\Habitat\CompShuttleHabitatOccupancy.cs`, `Source\Comps\Habitat\LaunchTransfer\*`, or Sleep/Joy/Dining/ReadModel/Diagnostics/Reconcile/Ejection implementation files.
- M7H updated `Source/CMC_Shuttle_Extension.csproj` to include `Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs` and remove the deleted facade partial include entries.
- M8A extracted the Habitat LaunchTransfer export group as one unit rather than micro-splitting individual branches.
- M8A moved implementation bodies from `CompShuttleHabitatOccupancy.LaunchTransfer.Manifest.cs`, `CompShuttleHabitatOccupancy.LaunchTransfer.ExportLiving.cs`, `CompShuttleHabitatOccupancy.LaunchTransfer.ExportJoy.cs`, `CompShuttleHabitatOccupancy.LaunchTransfer.ExportMixed.cs`, and `CompShuttleHabitatOccupancy.LaunchTransfer.Transaction.cs`.
- M8A created top-level internal `HabitatLaunchExportAccess`, `HabitatLaunchExportService`, `HabitatLaunchTransferTransaction`, and `HabitatLaunchTransferManifestHelper` under `Source\Comps\Habitat\LaunchTransfer\Export\`.
- M8A left the original Comp export partials as thin wrappers/facades; `Transaction.cs` is now an empty compatibility partial because the transaction implementation is top-level.
- M8A moved Manifest helper logic as part of the export group, not as a standalone extraction.
- M8A preserved ActivityID format and dining pawn-food pairing by moving the original string construction unchanged.
- M8A preserved manifest entry creation order, manifest phase semantics, record removal timing, destination add/transfer behavior, incomplete transaction rollback behavior, and rollback hook semantics by moving the existing branch bodies as a group.
- M8A did not touch `Restore.cs`, `RestoreTransaction.cs`, `Rollback.cs`, restore planners/runners/committers/rollback services, dev restore services, `HabitatDiningFoodAllocator.cs`, `HabitatJoyRestoreService.cs`, incoming restore, quarantine, emergency recovery handlers, cargo-food withdrawal, or cargo-food rollback APIs.
- M8A added no new public API and added no raw holder/list exposure. `HabitatLaunchExportAccess` holds private constructor-supplied references and exposes semantic operations; existing private Comp restore/rollback helper wrappers retain the same raw-owner return behavior they already had.
- M8A updated `Source/CMC_Shuttle_Extension.csproj` to include the four new Export files.
- M8A build passed with 0 warnings and 0 errors.
- M8A-cleanup deleted the empty stale `CompShuttleHabitatOccupancy.LaunchTransfer.Transaction.cs` partial and removed its csproj include.
- M8A-cleanup removed unused private Comp manifest wrappers `BuildHabitatActivityID`, `GetThingDefName`, `GetThingLabel`, `GetDiningFoodDefName`, and the unused Comp `FindThingInOwner` helper after full repository searches for each method name.
- M8A-cleanup kept restore/rollback/dev restore compatibility wrappers in the Comp manifest partial and stopped routing those compatibility lookups through `HabitatLaunchExportAccess`.
- M8A-cleanup reduced `HabitatLaunchExportAccess` by removing restore/rollback-only lookup helpers while preserving export service/transaction access.
- M8A-cleanup kept `HabitatLaunchTransferManifestHelper` because it still centralizes shared export label/activity helpers and retained Comp compatibility helpers; folding it would add churn without improving the export boundary.
- M8A-cleanup changed no export algorithms, branch ordering, ActivityID format, dining pawn-food pairing, manifest behavior, record removal timing, destination transfer behavior, rollback hook semantics, restore/rollback/dev restore implementation, Scribe labels, save/load schema, XML, Defs, localization, or `RuntimeSystemKey`.
- M8A-cleanup build passed with 0 warnings and 0 errors.
- M8B moved the restore group into `Source\Comps\Habitat\LaunchTransfer\Restore\` using the existing restore partial/group boundary rather than micro-splitting individual restore branches.
- M8B created top-level internal `HabitatRestoreAccess`, `HabitatRestoreService`, and `HabitatRestoreTransaction`.
- M8B converted `HabitatRestorePlanBuilder`, `HabitatRestoreTransactionRunner`, `HabitatRestoreCommitter`, `HabitatDiningFoodAllocator`, and `HabitatJoyRestoreService` from nested Comp helper classes into top-level internal classes.
- M8B kept `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs` as the facade/compatibility boundary and left `CompShuttleHabitatOccupancy.LaunchTransfer.RestoreTransaction.cs` as an empty compatibility partial after moving the transaction implementation top-level.
- M8B preserved restore plan selection, restore transaction ordering, commit behavior, dining food allocation, joy restore behavior, record restore timing, manifest phase/debug note behavior, and rollback hook semantics by moving the implementation bodies as a group.
- M8B did not change `Rollback.cs`, `HabitatRestoreRollbackService.cs`, `HabitatDevLivingLocalRestoreService.cs`, `HabitatDevMixedLocalRestoreService.cs`, incoming restore handlers, quarantine/emergency recovery handlers, cargo-food withdrawal APIs, or cargo-food rollback APIs.
- M8B added no public API and added no raw holder/list exposure. `HabitatRestoreAccess` holds private constructor-supplied holder/list references and exposes semantic restore operations.
- M8B updated `Source/CMC_Shuttle_Extension.csproj` to remove stale restore group paths and include the moved/new Restore files exactly once.
- M8B build passed with 0 warnings and 0 errors.
- M8B-cleanup deleted the empty stale `CompShuttleHabitatOccupancy.LaunchTransfer.RestoreTransaction.cs` partial and removed its csproj include.
- M8B-cleanup retained Comp compatibility wrappers required by untouched rollback/dev restore callers: `TryReturnThingToHabitatHolder`, `LogHabitatRestoreFailure`, `FindThingForHabitatRollback`, owner lookup helpers in the Manifest partial, and rollback delegate wrappers in `Rollback.cs`.
- M8B-cleanup search confirmation: `TryReturnThingToHabitatHolder` is used by moved `HabitatRestoreTransaction` through `HabitatRestoreAccess` and by untouched `Rollback.cs`/`HabitatDevLivingLocalRestoreService.cs` through the Comp wrapper.
- M8B-cleanup search confirmation: `LogHabitatRestoreFailure` is used by moved restore classes through `HabitatRestoreAccess` and by untouched `HabitatDevLivingLocalRestoreService.cs` through the Comp wrapper.
- M8B-cleanup search confirmation: `FindThingForHabitatRollback` is used by moved `HabitatJoyRestoreService` through `HabitatRestoreAccess` and by untouched `Rollback.cs` through the Comp manifest wrapper.
- M8B-cleanup kept `TryReturnThingToHabitatHolder`, `LogHabitatRestoreFailure`, and `FindThingForHabitatRollback` on `HabitatRestoreAccess` because the moved restore group still calls them.
- M8B-cleanup stopped routing the retained Comp wrappers `TryReturnThingToHabitatHolder` and `LogHabitatRestoreFailure` through `HabitatRestoreAccess`; they now remain direct compatibility implementations for untouched rollback/dev restore paths.
- M8B-cleanup reduced the `HabitatRestoreAccess` surface by making `OwnerContainsThing` private. No restore access method was fully removed because the reviewed rollback/dev-looking helpers are still required by the moved restore group for dev joy restore lookup, transaction return-to-holder, logging, or rollback hooks.
- M8B-cleanup changed no restore algorithms, branch ordering, restore plan selection, dining food allocation, joy restore behavior, restore transaction ordering, record restore timing, manifest phase/debug note behavior, rollback hook semantics, Rollback.cs implementation, Dev restore implementation, Scribe labels, save/load schema, XML, Defs, localization, or `RuntimeSystemKey`.
- M8B-cleanup build passed with 0 warnings and 0 errors.
- M8C extracted the Habitat LaunchTransfer rollback/recovery group by moving implementation from `CompShuttleHabitatOccupancy.LaunchTransfer.Rollback.cs` and `HabitatRestoreRollbackService.cs` into `Source\Comps\Habitat\LaunchTransfer\Rollback\`.
- M8C created top-level internal sealed `HabitatLaunchRollbackAccess` and top-level internal static `HabitatLaunchRollbackService`.
- M8C moved `HabitatRestoreRollbackService` to `Source\Comps\Habitat\LaunchTransfer\Rollback\HabitatRestoreRollbackService.cs` and converted it from a nested Comp helper to a top-level internal static class.
- M8C kept `CompShuttleHabitatOccupancy.LaunchTransfer.Rollback.cs` as the rollback facade/compatibility boundary: public/internal rollback entry points and private restore/dev rollback compatibility methods still have the same signatures and delegate to the top-level services.
- M8C preserved export transaction rollback, restore transaction rollback, dining food allocation rollback, `TryReturnThingToHabitatHolder`, `TryAddOrTransfer`, safe eject/drop fallback, emergency recovery, manifest phase/debug note, rollback hook, fail reason, and log text behavior by moving the branch bodies as a group.
- M8C did not intentionally change Export, Restore, or Dev restore implementation files; existing callers continue through the same Comp wrapper names.
- M8C added no public API and no raw holder/list exposure. `HabitatLaunchRollbackAccess` stores private constructor-supplied holder/list references and exposes semantic rollback operations such as `FindThingForHabitatRollback`, `TryReturnThingToHabitatHolder`, record add/check helpers, safe eject, and emergency recovery.
- M8C updated `Source/CMC_Shuttle_Extension.csproj` to include `HabitatLaunchRollbackAccess.cs`, `HabitatLaunchRollbackService.cs`, and moved `HabitatRestoreRollbackService.cs` exactly once under `LaunchTransfer\Rollback\`.
- M8C build passed with 0 warnings and 0 errors.
- M8D was a mechanical dev restore service folder organization step.
- M8D moved `Source\Comps\Habitat\LaunchTransfer\HabitatDevLivingLocalRestoreService.cs` to `Source\Comps\Habitat\LaunchTransfer\Dev\HabitatDevLivingLocalRestoreService.cs`.
- M8D moved `Source\Comps\Habitat\LaunchTransfer\HabitatDevMixedLocalRestoreService.cs` to `Source\Comps\Habitat\LaunchTransfer\Dev\HabitatDevMixedLocalRestoreService.cs`.
- M8D did not move `HabitatJoyRestoreService`; it remains in the Restore feature folder.
- M8D changed no method bodies, namespaces, class names, signatures, algorithms, branch ordering, dev restore behavior, dev rollback behavior, local restore behavior, holder/staging mutation behavior, restore/rollback/emergency recovery semantics, production export/restore/rollback behavior, ActivityID behavior, manifest phase/debug note/log text behavior, Scribe labels, save/load schema, XML, Defs, localization, or `RuntimeSystemKey`.
- M8D updated `Source/CMC_Shuttle_Extension.csproj` to reference the moved Dev restore files.
- M8D build passed with 0 warnings and 0 errors.
- M8E was a mechanical LaunchTransfer facade partial consolidation.
- M8E created `Source\Comps\Habitat\LaunchTransfer\CompShuttleHabitatOccupancy.LaunchTransfer.Facade.cs`.
- M8E merged wrapper/facade contents from `CompShuttleHabitatOccupancy.LaunchTransfer.EntryPoints.cs`, `Validation.cs`, `Manifest.cs`, `ExportLiving.cs`, `ExportJoy.cs`, `ExportMixed.cs`, `Restore.cs`, and `Rollback.cs`.
- M8E deleted the eight merged LaunchTransfer facade partial files and updated `Source/CMC_Shuttle_Extension.csproj` to include the new Facade file instead.
- M8E changed no method bodies, signatures, method names, algorithms, branch ordering inside methods, namespaces, Scribe labels, save/load schema, XML, Defs, localization, or `RuntimeSystemKey`.
- M8E did not touch Export, Restore, Rollback, or Dev restore implementation files.
- M8E build passed with 0 warnings and 0 errors.
- M8F-cleanup-1 was a mechanical ejection facade cleanup.
- M8F-cleanup-1 moved the nested `CompShuttleHabitatOccupancy.HabitatEjectionService` adapter and `CreateEjectionAccess()` factory from `Source\Comps\Habitat\Ejection\HabitatEjectionService.cs` into `Source\Comps\Habitat\CompShuttleHabitatOccupancy.Facade.cs`.
- M8F-cleanup-1 left `Source\Comps\Habitat\Ejection\HabitatEjectionService.cs` containing only the top-level internal ejection implementation class.
- M8F-cleanup-1 changed no method bodies, method signatures, method names, ejection behavior, LaunchTransfer, Restore, Rollback, Dev restore, Scribe/save-load, XML, Defs, localization, `RuntimeSystemKey`, or csproj entries.
- M8F-cleanup-1 build passed with 0 warnings and 0 errors.
- M8F-cleanup-2 removed pure `HabitatLaunchExportAccess` passthrough methods `BuildHabitatActivityID`, `GetThingDefName`, and `GetThingLabel`.
- M8F-cleanup-2 search confirmation: the removed export access methods were only used by `HabitatLaunchExportService`, and callers now use `HabitatLaunchTransferManifestHelper` directly. Same-name cargo helpers and the manifest helper methods were not removed.
- M8F-cleanup-2 changed no ActivityID format, label/debug text, manifest behavior, export algorithm, branch ordering, record removal timing, rollback hook, raw holder/list exposure, or public API behavior.
- M8D-real moved the remaining Dev living/mixed restore implementation out of the `CompShuttleHabitatOccupancy` partial shell by converting `HabitatDevLivingLocalRestoreService` and `HabitatDevMixedLocalRestoreService` to top-level internal static classes.
- M8D-real added top-level internal sealed `HabitatDevRestoreAccess` because the moved Dev restore services still need private Habitat holder/list state plus the existing restore/rollback delegate bridge owned by the Comp facade.
- M8D-real exact Dev restore methods moved: `TryRestoreDevLivingFromLocalStaging`, `TryRestoreDevMixedFromLocalStaging`, and the existing private Dev living helper methods for sleep/dining pawn/food allocation, dining food candidate lookup, dining food restore allocation creation, and restore allocation lookup.
- M8D-real kept `CompShuttleHabitatOccupancy.LaunchTransfer.Facade.cs` as the wrapper owner; it now passes `CreateDevRestoreAccess()` to the top-level Dev restore services.
- M8D-real preserved method signatures at the Comp facade boundary. The service entry points now receive `HabitatDevRestoreAccess` instead of the Comp owner so the service files no longer declare or depend on a `CompShuttleHabitatOccupancy` partial.
- M8D-real changed no production export/restore/rollback behavior, no DevMode fail/debug/log text, no holder/staging mutation order, no Scribe labels, no save/load schema, no XML, no Defs, no localization, and no `RuntimeSystemKey`.
- M8D-real build passed with 0 warnings and 0 errors.
- M9A removed the nested `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler` and `CompShuttleHabitatOccupancy.HabitatEjectionService` compatibility adapters.
- M9A updated direct Comp wrappers to call top-level `HabitatOccupancyReconciler` and `HabitatEjectionService` through the existing narrow access factories.
- M9A updated access-level call sites by passing narrow reconcile/ejection delegates from the Comp factories and by letting `HabitatOccupancyReconcileAccess` call top-level ejection through its own local `HabitatEjectionAccess`.
- M9A search confirmation: no `CompShuttleHabitatOccupancy.HabitatOccupancyReconciler` or `CompShuttleHabitatOccupancy.HabitatEjectionService` references remain in `Source\Comps\Habitat`.
- M9A top-level service calls are behavior-equivalent to the deleted adapters because the adapters only created the same access objects and forwarded to the same top-level methods.
- M9A changed no public/internal Comp facade method signatures, ejection algorithms, reconcile algorithms, holder/drop/recovery ordering, Scribe labels, save/load schema, XML, Defs, localization, or `RuntimeSystemKey`.
- M9A build passed with 0 warnings and 0 errors.
- M10A moved `CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs` to top-level internal `SurfaceShieldFallbackRenderer` under `Source\Comps\ShieldVisual\Rendering\` and deleted the old fallback draw partial path.
- M10A exact fallback draw methods moved: `DrawFallbackHullAttachedIdleSurface`, `DrawFallbackPulses`, `DrawImpactSparksOverShader`, `FindLatestValidPulseIndexExcluding`, `DrawImpactSparkShardOverlay`, `DrawFallbackPulse`, `DrawImpactCore`, `DrawPrimaryRing`, `DrawSecondaryRing`, `GetSurfaceBoundFallbackRadius`, `DrawAnimatedHexPatch`, `GetHexPatchOffset`, `DrawHexCell`, `DrawCompressionFront`, `DrawBreakOverloadFlash`, `DrawDirectionalShockCrescent`, `DrawEnergyShards`, `DrawOutwardSparkBurst`, `DrawArcCrawl`, `DrawResidualGlowPatch`, `DrawBreakOverloadShockRing`, `DrawEnergyShard`, `DrawFallbackSplashDots`, `DrawFallbackDisc`, `DrawFallbackRing`, `DrawFallbackThinRing`, both `DrawFallbackMesh` overloads, `NormalizePulseRadius`, both `ResolveHexCount` overloads, `ResolveShardCount`, `ResolvePulseStrengthTier`, `GetTierAlphaMultiplier`, `GetFallbackTierCode`, `EaseOutSqrt`, `FadeInFast`, `FadeOutQuadratic`, `FadeOutSmooth`, `PseudoRandom01`, `PseudoRandomSigned`, `GetLowShieldFlicker`, `GetFallbackBaseAlpha`, `GetFallbackFlashAlpha`, `GetFallbackRingAlpha`, `GetFallbackSecondRingAlpha`, `GetFallbackSplashAlpha`, `GetFallbackHexAlpha`, `GetFallbackShardAlpha`, `GetFallbackResidualAlpha`, `GetFallbackDirectionalAlpha`, `GetFallbackCrawlAlpha`, `GetFallbackSplashRadiusFactor`, `GetFallbackBreakAlphaMultiplier`, `GetFallbackBreakRadiusMultiplier`, and `GetVisibilityMultiplier`.
- M10A moved `PulseStrengthTier` into the renderer and widened `ShieldHitPulse` from private to internal nested implementation type only so the top-level renderer can receive the existing pulse buffer; the pulse buffer field itself remains private on the Comp.
- M10A kept a tiny private `GetVisibilityMultiplier` method in `CompModularShuttleSurfaceShieldVisual.cs` because the shader overlay draw path also used that helper outside fallback rendering.
- M10A updated existing call sites to call `SurfaceShieldFallbackRenderer` directly and did not create a new `CompModularShuttleSurfaceShieldVisual.*.cs` partial.
- M10A changed no fallback draw algorithm, draw order, pulse timing, alpha/easing formulas, radius formulas, material selection, mesh selection, shader property names, fallback material behavior, visual tuning constants, DevMode/log behavior, save/load, XML, Defs, localization, `RuntimeSystemKey`, or non-visual systems.
- M10A introduced no broad Access class and no interface; the renderer receives the owner Comp, current pulse buffer, active pulse count, and property block reference as render context.
- M10A updated `Source/CMC_Shuttle_Extension.csproj` to remove the old fallback draw partial include and add `Comps\ShieldVisual\Rendering\SurfaceShieldFallbackRenderer.cs`.
- M10A build passed with 0 warnings and 0 errors.
- M10A-cleanup removed unused renderer helper methods `NormalizePulseRadius`, `DrawFallbackRing`, and `ResolveHexCount(bool brokeShield)`.
- M10A-cleanup search confirmation: `NormalizePulseRadius` is now only used through `SurfaceShieldFallbackTuning.NormalizePulseRadius` in the shader hit-vector path; the removed renderer helper had no callers.
- M10A-cleanup search confirmation: `DrawFallbackRing` had no source call sites outside its own removed declaration.
- M10A-cleanup search confirmation: the removed `ResolveHexCount(bool brokeShield)` overload had no callers; the used `ResolveHexCount(PulseStrengthTier)` overload remains.
- M10A-cleanup changed no fallback draw algorithm, draw order, pulse timing, alpha/easing/radius formula, material/mesh/shader property behavior, render context shape, Comp partial, XML, Defs, localization, save/load, `RuntimeSystemKey`, or non-visual system behavior.
- M10A-cleanup build passed with 0 warnings and 0 errors.
- M10B moved ShieldVisual diagnostics/debug implementation to top-level internal `SurfaceShieldVisualDiagnostics` under `Source\Comps\ShieldVisual\Diagnostics\`.
- M10B deleted `Source\Comps\ShieldVisual\CompModularShuttleSurfaceShieldVisual.Diagnostics.cs` and removed its csproj include.
- M10B moved/kept diagnostics methods on the top-level helper: `BuildActivePulseHullUvDebugString`, `ResolveImpactClampMethod`, `LogVisualResourcesNotConfiguredOnce`, `LogMissingMaterialOnce`, `LogHullOverlayMaterialActiveOnce`, `LogHullOverlayDrawFailedOnce`, `LogHullOverlayGeometryModeOnce`, `LogMissingHullTextureOnce`, `LogHullOverlayUnavailableOnce`, and `LogHullAlphaMaskFailureOnce`.
- M10B updated existing call sites in the main Comp, draw partial, pulse partial, and hull alpha mask cache to call `SurfaceShieldVisualDiagnostics` directly with exact state parameters.
- M10B changed no diagnostic text, diagnostic ordering, DevMode gating, logging behavior, draw behavior, shader/material/mesh/pulse behavior, save/load, XML, Defs, localization, `RuntimeSystemKey`, or non-visual systems.
- M10B introduced no broad Access/context class and created no new Comp partial.
- M10B build passed with 0 warnings and 0 errors.
- M10C moved `SurfaceShieldVisualDevGizmoProvider` to `Source\Comps\ShieldVisual\Diagnostics\SurfaceShieldVisualDevGizmoProvider.cs` and converted it from a nested helper in a `CompModularShuttleSurfaceShieldVisual` partial shell to a top-level internal helper.
- M10C preserved the exact `GetGizmos(CompModularShuttleSurfaceShieldVisual comp)` method body, DevMode gate, labels, description text, yielded command action, and existing Comp call site shape.
- M10C deleted the old partial shell from the helper file, created no new Comp partial, introduced no Access/context/interface, and changed no draw, mesh, material, pulse, save/load, XML, Defs, localization, `RuntimeSystemKey`, or non-visual behavior.
- M10D moved `SurfaceShieldMaterialCache` and `SurfaceShieldMeshCache` to top-level internal cache helpers under `Source\Comps\ShieldVisual\Caching\`.
- M10D deleted wrapper-only `CompModularShuttleSurfaceShieldVisual.MeshCache.cs` and removed its csproj include.
- M10D moved the fallback material and fallback mesh static cache fields into the corresponding cache helper classes while preserving the same static cache names, construction branches, material names, mesh names, and segment constants.
- M10D updated call sites in the draw partial, fallback renderer, hull alpha mask cache, and hull geometry helper to call top-level cache helpers directly.
- M10D introduced no broad Access/context/interface, no new Comp partial, and no mesh/material/cache algorithm change.
- M10E moved the shield visual config/status read helpers from `CompModularShuttleSurfaceShieldVisual.Config.cs` to top-level internal `SurfaceShieldVisualConfigResolver` under `Source\Comps\ShieldVisual\Config\`.
- M10E deleted the old Config partial and updated the Comp call sites to pass the owner Comp only where the same parent/core/port lookup was required.
- M10E preserved config lookup, parent/core/port lookup, broken-status handling, shield-strength fallback behavior, draw behavior, mesh/material behavior, pulse behavior, tuning constants, XML, Defs, localization, save/load, and `RuntimeSystemKey`.
- M10F moved these hull alpha mask methods from the partial shell to top-level internal `SurfaceShieldHullAlphaMaskCache`: `TryIsSolidCurrentHullUv`, `GetHullOutlineAlphaThreshold`, `GetHullOutlineGlowAlpha`, `GetHullOutlineLowShieldFlicker`, `GetEffectiveHullOutlineSampleOffset`, `TryGetHullAlphaMask`, `TryBuildHullAlphaMask`, `IsSolidUv`, `TryGetSolidCellUv`, `IsSolidCell`, `TryFindNearestSolidUv`, and `TryFindNearestSolidCellInRange`.
- M10F converted `SurfaceShieldHullAlphaMaskCache` to top-level internal under `Source\Comps\ShieldVisual\Caching\` and deleted wrapper-only `CompModularShuttleSurfaceShieldVisual.HullMask.cs`.
- M10F added only a narrow Comp bridge for the owner-held alpha mask cache and once-only unreadable alpha texture diagnostic state; no broad Access/context/interface was introduced.
- M10F preserved alpha mask sampling/cache behavior, texture lookup behavior, cache key behavior, cache lifetime/invalidations, hull visibility behavior, diagnostics text/order/gating, draw order, pulse timing, material/mesh behavior, shader property behavior, geometry algorithms, fallback rendering, XML, Defs, localization, save/load, and `RuntimeSystemKey`.
- M10G moved `SurfaceShieldHullGeometry` to `Source\Comps\ShieldVisual\Geometry\SurfaceShieldHullGeometry.cs` and converted it from a nested helper in a `CompModularShuttleSurfaceShieldVisual` partial shell to a top-level internal geometry helper.
- M10G deleted wrapper-only `CompModularShuttleSurfaceShieldVisual.Geometry.cs` and updated draw, pulse, fallback renderer, and hull alpha mask cache call sites to use the top-level geometry helper directly.
- M10G added only a local `Props(comp)` cast helper inside `SurfaceShieldHullGeometry` to replace nested private `Props` access after the top-level move; no broad Access/context/interface was introduced.
- M10G preserved geometry algorithms, hit position resolution, hull bounds/rect calculations, UV and alpha mask coordinate behavior, edge and vertical clamp behavior, draw order, pulse timing, material/mesh/cache behavior, fallback rendering, XML, Defs, localization, save/load, non-visual systems, and `RuntimeSystemKey`.
- M10H moved transient visual-only types `HullAlphaMaskCache` and `ShieldHitPulse` from `CompModularShuttleSurfaceShieldVisual.Types.cs` into top-level internal types in `Source\Comps\ShieldVisual\Types\SurfaceShieldVisualTypes.cs`.
- M10H deleted the Types partial shell and removed nested type aliases in diagnostics, fallback rendering, hull alpha mask cache, and geometry helpers.
- M10H preserved the migrated type names, field names, absence of explicit constructors, `HullAlphaMaskCache` sealed-class shape, and `ShieldHitPulse` struct shape.
- M10H introduced no broad Access/context/interface and changed no pulse semantics, alpha-mask cache semantics, draw, geometry, fallback, material, mesh, shader, XML, Defs, localization, save/load, non-visual systems, or `RuntimeSystemKey`.

## Outcome / Handoff

Current state:

- LC-01 implementation extracted pure Surface Shield fallback helper logic.
- LC-02-stage1 implementation extracted Dialog page availability/menu/fallback responsibilities into real collaborators while leaving the dialog as the window and page-body host.
- LC-02A implementation extracted read-only assembly action helper logic.
- LC-03A implementation extracted read-only assembly removal target and blocker helper logic.
- LC-03R review found no required source follow-up for the M1-M3 decomposition changes.
- LC-04A implementation extracted read-only MedicalBay treatment preparation helper logic.
- LC-04B implementation extracted MedicalBay treatment execution into an internal executor.
- LC-05A implementation extracted AutoWorkTable production cycle orchestration and do-until-stock policy checks.
- LC-05B implementation extracted AutoWorkTable ingredient staging/recovery and product deposit helpers.
- LC-06A implementation moved Habitat transient restore carrier types to focused top-level internal files.
- LC-06B implementation extracted Habitat read-only query and diagnostic helpers.
- LC-06C-1 implementation introduced the sleep-only Habitat occupancy access boundary.
- LC-06C-2 implementation moved Habitat sleep occupancy service to a top-level internal static class.
- `CompModularShuttleSurfaceShieldVisual` remains the `ThingComp` lifecycle owner.
- `ShuttleControlV2AssemblyActionRouter` remains the assembly command and dialog orchestration owner.
- `ShuttleModuleRemovalService` remains the removal facade and owns completion, refund, recovery, job, and mutation paths.
- `MedicalBayTreatmentService` remains the treatment facade and owns job assignment, read-only treatment checks, and treatment context reservation release behavior.
- `MedicalBayTreatmentExecutor` now owns the moved treatment execution, medicine consumption, loaded cargo withdrawal rollback/commit, and unconsumed medicine recovery paths.
- `AutoWorkTableRuntimeSystem` remains the registered runtime system and lifecycle owner; `AutoWorkTableCycleRunner` owns the moved production loop and `AutoWorkTableProductionPolicyEvaluator` owns read-only policy checks.
- `AutoWorkTableIngredientStager` and `AutoWorkTableProductDepositor` now own the moved AutoWorkTable cargo mutation helper logic; runtime save shape, `RuntimeSystemKey`, XML, Defs, localization, and UI remain unchanged.
- `CompShuttleHabitatOccupancy` remains the Habitat holder owner, save/load owner, and public facade; no durable Habitat state or holder transfer logic moved in LC-06A.
- `CompShuttleHabitatOccupancy` keeps its public/internal facade and all occupancy/holder mutation paths; `HabitatOccupancyQueryService` and `HabitatOccupancyDiagnostics` are read-only internal helpers only.
- `HabitatSleepOccupancyService` now uses `HabitatOccupancyAccess` instead of direct owner field/list access, but no sleep entry/tick/eject semantics were intentionally changed.
- `HabitatSleepOccupancyService` is now top-level internal; `CompShuttleHabitatOccupancy` remains the sleep facade, `ThingOwner` owner, and Scribe owner.
- LC-06C-R review found no required source follow-up for the sleep occupancy access/service boundary. Manual in-game sleep/save-load/launch rollback checks remain the residual validation layer.
- LC-06D-1 implementation introduced the joy-only Habitat occupancy access boundary. `CompShuttleHabitatOccupancy` remains the joy facade, `ThingOwner` owner, and Scribe owner; dining and launch transfer paths remain untouched.
- LC-06D-2 implementation moved Habitat joy occupancy service to a top-level internal static class. `CompShuttleHabitatOccupancy` remains the joy facade, `ThingOwner` owner, and Scribe owner; no access surface change was needed.
- LC-06D-R review found no required source follow-up for the joy occupancy access/service boundary. Manual in-game joy/save-load/launch rollback checks remain the residual validation layer.
- LC-06E-1 implementation introduced the dining-only Habitat occupancy access boundary. `CompShuttleHabitatOccupancy` remains the dining facade, `ThingOwner` owner, Scribe owner, cargo-food destination owner, and launch transfer owner; dining service was not moved top-level yet.
- LC-06E-R review found no behavior-blocking source follow-up for M6E-1. Before moving dining service top-level, consider removing or narrowing the generic `IsHeldPawn` access method.
- LC-06F-1 implementation introduced top-level internal `HabitatDiningOccupancyAccess` and routed current dining logic through it. `HabitatDiningOccupancyService` remains in its current nested shape; `CompShuttleHabitatOccupancy` remains the dining facade, `ThingOwner` owner, Scribe owner, cargo-food destination owner, and launch transfer owner.
- `HabitatOccupancyAccess` is now sleep/joy-only again; dining-specific methods and broad `IsHeldPawn(Pawn pawn)` moved out of the generic access boundary.
- LC-06F-R review found no required source follow-up for the top-level dining access boundary. Manual in-game dining/save-load/launch rollback checks remain the residual validation layer.
- LC-06F-2A implementation introduced top-level internal `HabitatSleepOccupancyAccess` and routed current sleep logic through it. `HabitatSleepOccupancyService` remains top-level internal; `CompShuttleHabitatOccupancy` remains the sleep facade, `ThingOwner` owner, Scribe owner, and launch transfer owner.
- `HabitatOccupancyAccess` is now transitional joy-only access; sleep-specific methods moved out.
- LC-06F-2B implementation introduced top-level internal `HabitatJoyOccupancyAccess` and routed current joy logic through it. `HabitatJoyOccupancyService` remains top-level internal; `CompShuttleHabitatOccupancy` remains the joy facade, `ThingOwner` owner, Scribe owner, and launch transfer owner.
- The transitional generic `HabitatOccupancyAccess` was removed after sleep, dining, and joy all moved to per-domain access objects.
- LC-06G implementation moved `HabitatDiningOccupancyService` to a top-level internal static class. `CompShuttleHabitatOccupancy` remains the dining facade, `ThingOwner` owner, IThingHolder owner, Scribe owner, cargo-food destination owner, and launch transfer owner.
- LC-06G-R review found no required source follow-up for the dining top-level service boundary. Manual in-game dining/save-load/launch rollback checks remain the residual validation layer.
- LC-06H implementation extracted Habitat read-model list construction behind `HabitatOccupancyReadModelAccess` and `HabitatOccupancyReadModelBuilder`. `CompShuttleHabitatOccupancy` remains the read-model facade, holder owner, and save/load owner.
- LC-06I implementation extracted Habitat diagnostics access and debug formatting helpers. `CompShuttleHabitatOccupancy` remains the diagnostics facade for selector-affecting holder transfer failure handling.
- LC-06I-R review found no required source follow-up for the diagnostics/debug helper boundary. Manual DevMode diagnostics smoke checks remain optional residual validation.
- LC-06I-R2 repeated the diagnostics/debug helper audit and again found no required source follow-up.
- LC-06J-1 implementation extracted only sleep invalid-record reconcile cleanup behind `HabitatSleepReconcileAccess` and `HabitatSleepReconcileService`. `CompShuttleHabitatOccupancy` remains the holder owner, save/load owner, and reconcile facade; dining/joy/holder repair remains in the existing reconciler.
- LC-06J-1-R review found no required source follow-up for the sleep reconcile boundary.
- LC-06J-3A implementation extracted only joy record-local reconcile cleanup/classification behind `HabitatJoyReconcileAccess` and `HabitatJoyReconcileService`. The existing reconciler still owns joy map resolution, destroyed pawn holder removal, joy pawn drop/ejection, unknown held pawn repair, and dining reconcile.
- LC-06K implementation moved the remaining Habitat diagnostics facade implementation into `HabitatOccupancyDiagnostics` and kept `CompShuttleHabitatOccupancy.Diagnostics.cs` as thin wrappers.
- LC-06L implementation moved the full current Habitat occupancy reconciler to a top-level internal helper behind `HabitatOccupancyReconcileAccess`; Comp keeps only thin adapter/wrapper methods and remains the holder/save owner.
- LC-06L-R review found no required source follow-up for the top-level reconciler boundary.
- LC-06M implementation moved the full current Habitat ejection service to a top-level internal helper behind `HabitatEjectionAccess`; Comp keeps only thin adapter/wrapper methods and remains the holder/save owner.
- LC-06M-R review found no required source follow-up for the top-level ejection boundary.
- LC-06N confirmed the Habitat diagnostics partial is already fully represented by top-level diagnostics helpers; no additional source movement was needed.
- LC-06O-1 removed the empty Habitat Types partial and its csproj include; Comp still owns holder/save/runtime behavior in the remaining partials.
- LC-06O-2 removed the comment-only Habitat LaunchTransfer anchor partial after preserving its TODO in this ExecPlan; all launch implementation partials remain untouched.
- LC-06P-1 removed four unused private reconcile wrapper methods from `CompShuttleHabitatOccupancy.Reconcile.cs`; the nested adapter, reconcile access factory, and all behavior-owning services remain unchanged.
- LC-06Q-1 added a Habitat dining facade for cargo-food withdrawal and routed `JobDriver_HabitatIngest` through it so the AI/job path no longer receives the raw Habitat holder.
- LC-06Q-1-R review found no required source follow-up for the cargo-food destination facade boundary. Manual cargo-food dining transaction smoke tests remain the residual validation layer.
- LC-06R-1 extracted Habitat LaunchTransfer validation/gate logic behind `HabitatLaunchTransferValidationAccess` and `HabitatLaunchTransferValidationService`. `CompShuttleHabitatOccupancy` remains the validation facade and all export/restore/rollback/transaction/dev restore paths remain unchanged.
- LC-06R-1-R review found no required source follow-up for the LaunchTransfer validation boundary. Manual validation and launch readiness smoke tests remain the residual validation layer.
- M7A mechanically moved the Habitat sleep occupancy service into the Sleep feature folder. The Comp sleep facade stayed in place and no behavior code changed.
- M7B mechanically moved the Habitat joy occupancy service into the Joy feature folder. The Comp joy facade stayed in place and no behavior code changed.
- M7C mechanically moved the Habitat dining occupancy service into the Dining feature folder. The Comp dining facade stayed in place and no behavior code changed.
- M7D mechanically moved the Habitat read-model/query helpers into the ReadModel feature folder. The Comp read-model facade stayed in place and no behavior code changed.
- M7D-G mechanically moved the remaining extracted Habitat diagnostics, reconciler, and ejection implementation files into feature folders. The corresponding Comp facade partials stayed in place, and LaunchTransfer was not touched.
- M7H mechanically consolidated completed non-launch Habitat facade partials into `CompShuttleHabitatOccupancy.Facade.cs`. LaunchTransfer and implementation files were not touched.
- M8A extracted the Habitat LaunchTransfer export group into top-level export classes while keeping the Comp export partials as thin facades. Restore/Rollback/Dev restore and cargo-food transaction APIs were not touched.
- M8A-cleanup simplified the export extraction by deleting the empty transaction partial, removing unused Comp manifest wrappers, and shrinking `HabitatLaunchExportAccess` back to export-only responsibilities. Restore/Rollback/Dev restore implementation files remained untouched.
- M8B extracted the Habitat LaunchTransfer restore group into top-level restore classes under `LaunchTransfer\Restore`. Rollback and Dev restore implementation files were not touched except through existing compatibility calls.
- M8B-cleanup simplified the restore extraction by deleting the empty restore transaction partial, keeping rollback/dev restore compatibility wrappers directly on Comp, and narrowing `HabitatRestoreAccess.OwnerContainsThing` to a private helper. Restore, rollback, and dev restore behavior were not changed.
- M8C extracted the Habitat LaunchTransfer rollback/recovery group into top-level rollback classes under `LaunchTransfer\Rollback`. The Comp rollback partial remains as thin facade/compatibility wrappers, and Export/Restore/Dev restore callers continue through the same wrapper names.
- M8D mechanically moved the Habitat Dev restore services into `LaunchTransfer\Dev`. `HabitatJoyRestoreService` stayed in the Restore feature folder, and behavior code was not changed.
- M8E mechanically consolidated Habitat LaunchTransfer Comp facade partials into `CompShuttleHabitatOccupancy.LaunchTransfer.Facade.cs`. Export, Restore, Rollback, and Dev restore implementation files were not touched.
- M8F-cleanup-1 mechanically moved the ejection Comp adapter/factory into `CompShuttleHabitatOccupancy.Facade.cs`, leaving `HabitatEjectionService.cs` as top-level implementation only.
- M8F-cleanup-2 removed pure export access manifest helper passthroughs; export now calls `HabitatLaunchTransferManifestHelper` directly for ActivityID/def-name/label helpers.
- M8D-real converted the Dev living/mixed local restore service files from `CompShuttleHabitatOccupancy` partial shells into true top-level internal Dev restore services behind `HabitatDevRestoreAccess`.
- M9A removed the remaining nested Habitat reconciler/ejection compatibility adapters from `CompShuttleHabitatOccupancy.Facade.cs`; remaining callers now reach the top-level services through access factories/delegates.
- M10A moved Surface Shield fallback draw rendering into top-level internal `SurfaceShieldFallbackRenderer`; the old `CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs` partial path is gone and existing draw entry points call the renderer directly.
- M10A-cleanup removed three unused fallback renderer helper methods left by the move without changing rendering behavior.
- M10B moved Surface Shield diagnostics/debug logic into top-level internal `SurfaceShieldVisualDiagnostics`; the old diagnostics partial path is gone and call sites use the helper directly.
- M10C moved the Surface Shield DevMode gizmo provider into a top-level internal helper under `Diagnostics`; its file no longer declares a `CompModularShuttleSurfaceShieldVisual` partial shell.
- M10D moved Surface Shield material and mesh caches into top-level internal helpers under `Caching`; the old wrapper-only mesh cache partial path is gone.
- M10E moved Surface Shield config/status read helpers into top-level internal `SurfaceShieldVisualConfigResolver`; the old config partial path is gone.
- M10F moved Surface Shield hull alpha mask cache helpers into a top-level internal cache helper under `Caching`; the old wrapper-only hull mask partial path is gone.
- M10G moved Surface Shield hull geometry helpers into top-level internal `SurfaceShieldHullGeometry` under `Geometry`; the old wrapper-only geometry partial path is gone.
- M10H moved Surface Shield transient visual types into top-level internal types under `Types`; the old Types partial path is gone.
- Verification passed with `git diff --check` and Release build.
- LC-03R verification passed with `git diff --check` and Release build.

Next recommended step:

- Run the next explicitly selected low-risk milestone only. If continuing Habitat, prefer a review-only gate for LC-06G before touching dining cargo-food destination redesign or any launch/restore/rollback path. `LC-02` dialog cache/page dispatch extraction remains available, but was not touched in LC-02A.

Residual risk:

- Line-count pressure may tempt movement of high-risk transaction code. Do not do that without LC-06 planning and the full manual matrix.
