# External SDK P1 Launch Read Quote Boundary Plan

## Purpose / Big Picture

Create a docs-only safety plan for a future External SDK Launch Read / Quote API.
External SDK P1 now has a useful cargo baseline: discovery, read snapshots, profile
expression reads, cargo read/query, quote/consume, quote/deposit, and transaction
diagnostics. Launch is the next useful surface, but it crosses the most dangerous
state boundaries in the mod: target selection, energy consumption, cooldown, normal
cargo handoff, refrigerated cargo export, holder transfer, pawns, world objects,
arrival actions, rollback, and restore.

The outcome of this PR is a precise implementation boundary for a future source PR
named `SDK-P1-05B: Launch Read / Quote API Foundation`. This plan does not implement
launch APIs, does not add feature keys, and does not change launch behavior.

## Summary

- Current launch readiness is split between UI/readiness issue builders, launch
  validators, world targeter hover validation, and caravan launch validation.
- Current launch quote math lives in `DefaultShuttleFlightEnergyCalculator`, but
  destination validation and arrival option selection use live world/map/object state.
- Current launch execution mutates runtime energy/cooldown, cargo handoffs, refrigerated
  launch staging, holder transfer manifests, active transporters, skyfallers, world
  objects, and arrival restore state.
- Existing External SDK read snapshots already contain a coarse
  `ShuttleExternalLaunchSummarySnapshot`, but it is not a full Launch Read / Quote API.
- The first future Launch SDK implementation should be read-only and copied-DTO only.
  It should start with destination-independent readiness/current capability/current
  cost profile data.
- Destination-specific quote should be deferred unless the implementation can prove it
  uses only primitive request fields and does not expose or retain live world targeter,
  world object, map, arrival action, or controller references.

## Scope

- Inspect existing launch, flight, world targeting, holder transfer, cargo transfer,
  arrival/restore, profile, runtime, SDK, and read-model code.
- Record the current dirty worktree isolation note.
- Audit current launch source-of-truth locations.
- Audit existing launch mutation operations and classify safe read facts versus
  forbidden SDK exposures.
- Define a future read-only Launch Read / Quote provider and copied DTO shape.
- Define destination quote policy and first implementation semantics.
- Define future issue/blocker row semantics.
- Define staged implementation sequence and exact recommended P1-05B source scope.
- Add only this focused plan document.

## Non-Goals

- No C# source changes.
- No new public API types.
- No feature key changes.
- No SDK version bump.
- No Release DLL refresh.
- No launch quote implementation.
- No launch rule provider.
- No launch participant.
- No launch transfer hook.
- No world targeter changes.
- No cargo manifest mutation.
- No holder transfer mutation.
- No pawn, cargo, medical, prisoner, mech, refrigerated, or restore mutation.
- No launch command executor exposure.
- No controller exposure.
- No command executor exposure.
- No public live `Thing`, `Pawn`, `Map`, `WorldObject`, `ThingOwner`,
  `CompTransporter`, `ActiveTransporter`, `ShuttleController`, or
  `IShuttleCommandExecutor` exposure.
- No cargo behavior changes.
- No pawn/medical/prisoner/mech service.
- No declarative UI.
- No combat/shield/weapon provider.
- No power/load-shedding provider.
- No job/work/reservation provider.
- No gameplay balance changes.
- No UI polish.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_FOUNDATION_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_DIAGNOSTICS_EXECPLAN.md`
- This ExecPlan.

## Architecture Constraints

- `AssemblyState` owns installed topology and static per-instance configuration.
- `ShuttleProfile` owns rebuildable derived capability snapshots and must not be
  persisted.
- `RuntimeState` owns durable live values, cooldowns, progress, and runtime buckets.
- Launch read/quote must copy from profile/runtime/cargo/readiness facts and must not
  become launch execution.
- Cargo truth stays behind the cargo backend/controller boundary.
- Holder transfer transaction, rollback, recovery, quarantine, and incoming restore
  remain internal owned systems.
- World targeting remains an internal RimWorld UI flow. The SDK must not receive
  targeters, world objects, maps, arrival actions, or callbacks.
- External SDK surfaces must use copied DTOs and fail softly.
- Known launch execution paths must remain typed and internal. Do not flatten them into
  broad tag-driven third-party callbacks.
- Future implementation must avoid a super class. Split DTOs, provider, snapshot builder,
  readiness mapper, quote builder, issue mapper, and host seam into small focused files.

## Current Worktree Isolation Note

This docs-only PR starts from an already dirty worktree. The existing dirty SDK,
Cargo UI, AutoWorkTable, runtime, plan, tool, binary, and source changes must not be
reverted and must not be edited for this PR. The intended change is only:

- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md`

`git status --short` captured at the start of this P1-05A audit:

```text
 M About/About.xml
 M Assemblies/CeleTech_Shuttle.dll
 M Source/API/Runtime/IShuttleExternalRuntimeStateStore.cs
 M Source/API/Runtime/NullShuttleExternalRuntimeStateStore.cs
 M Source/API/Runtime/ShuttleExternalHostReadModels.cs
 M Source/API/Runtime/ShuttleExternalOccupantReadModels.cs
 M Source/CMC_Shuttle_Extension.csproj
 M Source/Core/CompModularShuttleCore.cs
 M Source/Core/ShuttleController.Cargo.cs
 M Source/Core/ShuttleProfile.cs
 M Source/Extensions/ShuttleProfileContributorResolver.cs
 M Source/Profile/Extensions/ShuttleProfileContributionContext.cs
 M Source/Profile/Extensions/ShuttleProfileContributorRegistry.cs
 M Source/Profile/ShuttleModuleProfileContributorRunner.cs
 M Source/Profile/ShuttleProfileBuildContext.cs
 M Source/Profile/ShuttleProfileFinalizer.cs
 M Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs
 M Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs
 M Source/Runtime/Modules/External/ExternalRuntimeDiagnostics.cs
 M Source/Runtime/Modules/External/ExternalRuntimeStateKeys.cs
 M Source/Runtime/Modules/External/ExternalRuntimeStateStore.cs
 M Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs
 M Source/UI/Common/Diagnostics/ShuttleUIProfileSection.cs
 M Source/UI/Common/Diagnostics/ShuttleUIProfiler.cs
 M Source/UI/Common/ShuttleUILayout.cs
 M Source/UI/Common/ShuttleUITooltip.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoHeader.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsConnectionBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsModelBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsPanel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoPage.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionKeyBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoReadModel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackDetailPanel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackListPanel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoText.cs
 M Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBayContentsV3.cs
 M Source/UI/ShuttleControl/Shell/ShuttleUIReadModelHub.cs
?? Docs/ExternalSDK_P1_Usage_Guide.md
?? Docs/HANDOFF_CURRENT_VERSION.md
?? Source/API/SDK/
?? Source/Profile/Extensions/IShuttleExternalProfileExpressionSink.cs
?? Source/Profile/ExternalExpressions/
?? Source/Runtime/Modules/External/ExternalSDKCargoConsumeExecutor.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoConsumePlan.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoConsumePlanner.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoDepositDiagnostics.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoDepositExecutor.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoDepositPlan.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoDepositPlanner.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoDepositRequestValidator.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoDepositThingFactory.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoQueryEvaluator.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoReadProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoReadSnapshotBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoRowBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoSummaryBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnosticEntry.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnostics.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnosticsProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnosticsRecorder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionRequestValidator.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionStateGate.cs
?? Source/Runtime/Modules/External/ExternalSDKHealthProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKHealthReportBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKReadSnapshotBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKReadSnapshotProvider.cs
?? Source/Snapshots.zip
?? plans/AUTO_WORKTABLE_TICK_PERFORMANCE_HOTFIX_EXECPLAN.md
?? plans/CARGO_PAGE_PERFORMANCE_HOTFIX_EXECPLAN.md
?? plans/EXTERNAL_RUNTIME_API_P0_SAFETY_HARDENING_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_BOUNDARY_PLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_READ_QUERY_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_DIAGNOSTICS_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_PROFILE_EXPRESSION_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md
?? tools/New-HandoffPackage.ps1
```

## Touched Files

- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md`: new docs-only
  boundary plan for future SDK Launch Read / Quote work.

No source files should be changed for this PR.

## Migration / Save-Load Risk

This PR is docs-only and changes no save/load behavior.

The future first Launch Read / Quote implementation should not add persisted state.
Launch read snapshots, issue rows, and quote results should be transient copied DTOs.
No Scribe labels, persisted fields, Def names, runtime state buckets, holder transfer
records, world object payloads, skyfaller payloads, or migration behavior should change
in P1-05B.

## Source-Of-Truth Audit

| Area | Class/file | State owned | Mutable? | Save-loaded? | Read-only SDK candidate? | Mutation risk | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Derived flight capability | `Source/Profile/Sections/FlightProfile.cs`, `Source/Profile/ShuttleProfileFinalizer.cs`, `Source/Defs/ShuttleProfileTuningDef.cs` | Base launch energy, energy per tile, energy per kg tile, payload lift cost, reserve energy, hard range cap, cooldown ticks. | No, profile is derived. | No | Yes, copied scalar fields. | Low if copied from `GetProfileForRead`. | Profile is rebuildable and must not store current charge or cooldown truth. |
| Durable launch runtime | `Source/Core/ShuttleRuntimeState.cs` (`LaunchRuntimeState`) | `LastLaunchTick`, `CooldownEndTick`, `LastArrivalTick`. | Yes | Yes | Yes, copied cooldown fields only. | Medium if live runtime object exposed. | Runtime bucket owns durable cooldown/arrival timing. |
| Durable stored energy | `Source/Core/ShuttleRuntimeState.cs` (`PowerRuntimeState`) | `StoredEnergyWd` and recent power diagnostics. | Yes | Yes | Yes, copied stored/available energy fields only. | High if any sink or setter exposed. | Actual launch spending goes through `PowerSystem.TryConsumeStoredEnergyWd` or caravan launch logic. |
| Energy/range quote math | `Source/Flight/DefaultShuttleFlightEnergyCalculator.cs`, `Source/Flight/ShuttleFlightEnergyQuote.cs` | Detached calculation result for current profile/runtime/cargo/distance. | No by itself | No | Yes through a copied result wrapper. | Medium because callers may pass live profile/runtime/cargo and destination tile. | Formula is suitable, but SDK should wrap it without exposing inputs. |
| Assembly/profile readiness issues | `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`, profile issue lists | Derived blockers and warnings from profile, assembly, cargo, holder transfer, cooldown, power, and runtime preflight checks. | No intended gameplay mutation; can log diagnostics. | No | Yes after mapping to copied issue rows. | Medium because it reads several live services and module runtime preflight. | Good source for destination-independent readiness. |
| Actual map launch validation | `Source/Launch/ShuttleLaunchValidator.cs` | No state owned; validates live launch request and quote. | No intended mutation, but reads live host, cargo backend, holder transfer, world objects, runtime modules. | No | Partly, as a semantics reference only. | High if called with live request from SDK. | It depends on `ThingWithComps`, `PlanetTile`, `TransportersArrivalAction`, `WorldObject`, `Map`, and cargo backend. |
| Caravan-held launch validation | `Source/Launch/Caravan/ModularShuttleCaravanLaunchService.cs` | No state owned; validates and executes caravan-held launch. | Yes in execute path | Caravan and shuttle contents are live world state. | Semantics reference only. | High | Future read model should identify whether host is spawned map shuttle, caravan-held, or unavailable. |
| Launch UI/read model | `Source/Presentation/ShuttleControlReadModel.cs`, `Source/Presentation/ShuttleControlLaunchStatusReadModelBuilder.cs`, `Source/UI/Common/Issues/*Launch*` | Transient UI fields and issue rows. | No | No | Yes as a reference for copied DTO fields. | Low if only copied. | Contains cooldown, stored energy, hard range, and launch checklist data. |
| Existing coarse SDK launch summary | `Source/API/SDK/ShuttleExternalSDKSnapshotModels.cs`, `Source/Runtime/Modules/External/ExternalSDKReadSnapshotBuilder.cs` | Copied summary fields: available, ready, issue counts, cooldown, stored energy, base launch energy, hard range. | No | No | Existing safe read surface, but too coarse for P1-05B. | Low | It is not a full Launch Read / Quote API and should not be confused with the future provider. |
| Launch command boundary | `Source/Commands/ShuttleLaunchCommands.cs`, `Source/Commands/ShuttleLaunchCommandHandler.cs` | Copied launch commands and routing to targeter/execution services. | Yes through handlers | No command persistence | No direct SDK exposure. | High | `BeginLaunchTargetingCommand` starts targeter. `ConfirmLaunchCommand` executes launch. |
| World target selection | `Source/Launch/ShuttleWorldTargetingService.cs`, `Source/World/ModularShuttleExistingMapLandingTargeter.cs`, caravan launch service | Targeter state, hover labels, arrival menu options, local landing targeter. | Yes, starts UI targeters and can confirm launch through command executor. | No | No for targeter; primitive tile quote may be future only. | High | Depends on `Find.WorldTargeter`, `Find.Targeter`, `WorldObject`, `MapParent`, `FloatMenuOption`, and arrival actions. |
| Launch input assembly | `Source/Launch/ShuttleLaunchInputFactory.cs`, `Source/Core/ShuttleController.Launch.cs` | Confirmation-time request and quote from current profile/runtime/cargo/destination. | No by itself | No | Semantics reference only. | Medium | Builds a live `ShuttleLaunchRequest` containing host, defs, destination, and arrival action. |
| Map launch execution | `Source/Launch/ElectricShuttleLaunchService.cs` | Orchestrates validation, energy/cooldown, cargo handoffs, holder export, refrigerated export, skyfaller spawn, callbacks, rollback. | Yes | Mutates saved runtime and live holder/cargo state. | No | Very high | Must remain internal. This is the main forbidden execution path. |
| Caravan-held launch execution | `Source/Launch/Caravan/ModularShuttleCaravanLaunchService.cs` | Consumes energy, removes shuttle from caravan inventory, builds active transporter info, creates travelling transporters, destroys caravan. | Yes | Mutates saved world/caravan/shuttle state. | No | Very high | Separate launch path that P1-05B should not accidentally ignore in readiness labeling. |
| Normal cargo launch handoff | `Source/Cargo/LaunchCargoTransaction.cs`, `Source/Cargo/IShuttleCargoBackend.cs` | Plans, commits, rolls back, and finalizes active transporter cargo handoffs. | Yes on commit/rollback/finalize | Live container state and active transporter contents. | No | Very high | `PlanLaunchCargoHandoffs` is side-effect-free but returns live transporters and must not cross SDK. |
| Holder transfer transaction | `Source/Launch/ShuttleHolderLaunchTransferTransaction.cs`, `Source/Launch/ShuttleHolderLaunchTransferParticipants.cs`, `Source/Comps/CompShuttleHolderLaunchTransferState.cs` | Holder transfer manifests, staging holders, emergency recovery, participant export/rollback/restore state. | Yes | Yes | Only copied active/blocker flags in future. | Very high | Handles Habitat, MedicalBay, MechCharger, PrisonCell, refrigerated, and recovery paths. |
| Refrigerated launch transfer | `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`, refrigerated manifest files | Cold cargo export, rollback, incoming restore, staging holders. | Yes | Yes through holder transfer state/registry | Only copied readiness/blocker facts in future. | Very high | Fatal restore can hold incoming impact. Never expose records or holders. |
| Skyfaller/world payload | `Source/World/ShuttleLaunchPayload.cs`, `Source/World/DefaultShuttleSkyfallerFactory.cs`, `Source/World/ModularShuttleLeaving.cs` | Launch-time metadata, leaving skyfaller creation, destination/arrival/world object assignment. | Yes when spawned/assigned | Skyfallers and world objects can be save-loaded by RimWorld. | No | Very high | Payload contains live host, `PlanetTile`, arrival action, world object def, active transporter. |
| Arrival and restore | `Source/World/ModularShuttleIncoming.cs`, `Source/World/ModularShuttleVisitSiteArrivalAction.cs`, `Source/World/ModularShuttleLandInSpecificCellArrivalAction.cs` | Incoming impact, refrigerated restore, holder restore, arrival map generation/drop. | Yes | Arrival actions and transporters can be save-loaded. | No | Very high | Restore failures can quarantine or block impact. Quote must not simulate this. |
| External runtime prelaunch callbacks | `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`, `Source/API/Runtime/ShuttleExternalLaunchValidationContext.cs`, `Source/API/Runtime/ShuttleExternalLaunchContext.cs` | External module prelaunch validation and launch success callbacks. | Validation should be read-like; success callback may mutate owned module runtime state. | Module runtime state is saved. | Existing internal runtime SDK callback only, not Launch Read / Quote. | High if confused with public launch API. | These classes are not the future `IShuttleExternalLaunchReadProvider`. |

Answers to source-of-truth questions:

1. Launch readiness is computed in `ShuttleControllerReadinessIssueBuilder`, actual
   validators (`ShuttleLaunchValidator` and caravan validation), targeter hover checks,
   and module runtime prelaunch validation.
2. Blockers/warnings are currently produced from profile issues, assembly readiness,
   cargo readiness, holder transfer readiness, refrigerated cargo readiness, cooldown,
   stored energy, environment policy, and module runtime preflight.
3. Launch energy cost is computed by `DefaultShuttleFlightEnergyCalculator.Quote`.
4. Hard range is derived into `FlightProfile.HardRangeCapTiles`; current load max range
   is solved by `DefaultShuttleFlightEnergyCalculator.GetMaxDistanceTilesAtCurrentLoad`.
5. Cooldown state is stored in `ShuttleRuntimeState.Launch.CooldownEndTick` and
   `LastLaunchTick`.
6. Current stored energy is read from `ShuttleRuntimeState.Power.StoredEnergyWd`.
7. Target selection is owned by `ShuttleWorldTargetingService`,
   `ModularShuttleExistingMapLandingTargeter`, and caravan launch targeter code.
8. Destination tile/world object/map state is represented through `PlanetTile`,
   `GlobalTargetInfo`, `WorldObject`, `MapParent`, `Map`, and `TransportersArrivalAction`.
9. Payload mass is copied into `ShuttleFlightEnergyQuote` from profile mass plus loaded,
   refrigerated, medical bay, external runtime, and queued cargo masses.
10. Cargo launch handoff plans are built by `IShuttleCargoBackend.PlanLaunchCargoHandoffs`
    and `LaunchCargoTransaction`.
11. Pawns/cargo/holders are moved by launch cargo handoff, refrigerated launch transfer,
    holder transfer participants, and arrival restore paths.
12. Rollback lives in `ElectricShuttleLaunchService`, `LaunchCargoTransaction`,
    `ShuttleHolderLaunchTransferTransaction`, refrigerated launch transfer services,
    and skyfaller cleanup/recovery logic.
13. Arrival/restore lives in `ModularShuttleIncoming.Impact`, visit-site/specific-cell
    arrival actions, and holder/refrigerated restore services.
14. Save-loaded structures include `ShuttleRuntimeState`, vanilla transporter contents,
    holder transfer comp state/manifests/staging holders, refrigerated cargo records,
    skyfallers/world objects/arrival actions, and caravan/world state.
15. Transient structures include `ShuttleProfile`, `ShuttleCargoSnapshot`,
    `ShuttleFlightEnergyQuote`, UI read models, SDK read snapshots, targeting labels,
    and launch execution input/request objects.
16. Existing safe read models include `ShuttleControlReadModel`,
    `ShuttleExternalReadSnapshot`, `ShuttleExternalLaunchSummarySnapshot`, and cargo
    read/query DTOs.
17. State-mutating paths that must stay internal include targeter begin/confirm,
    energy consumption, cooldown update, cargo handoff commit/rollback/finalize,
    holder transfer export/rollback/restore, refrigerated export/restore, skyfaller
    spawn/cleanup, caravan launch, arrival actions, map generation, and controller
    launch callbacks.

## Existing Launch Mutation Audit

| Operation | Entry point | Command handler | Validation path | Mutation path | Failure path | Rollback path | Live objects touched | Safe copied data | Must remain forbidden |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Open launch flow / UI launch entry | UI launch gizmo/action, caravan gizmo | Usually routes to `BeginLaunchTargetingCommand`; caravan uses static service directly | Readiness issue builder, `ValidateLaunchReadiness` for caravan | Opens targeter or disables UI command | Disabled command/message | None | UI command context, caravan, shuttle host | Availability flag, current blockers | UI action objects, command executor |
| Begin target selection | `ShuttleWorldTargetingService.BeginTargeting`, caravan `BeginTargeting` | `ShuttleLaunchCommandHandler.ExecuteBeginLaunchTargeting` for map shuttle | Host spawned, origin tile, hover target validation | Calls `Find.WorldTargeter.BeginTargeting` | Reject input messages | Stop targeting on success only | `ThingWithComps`, `Find.WorldTargeter`, `GlobalTargetInfo`, `WorldObject` | Origin availability, destination-independent readiness | Targeter, callback delegates, live world selection |
| Validate launch | `ShuttleLaunchValidator.Validate`, caravan `ValidateStateForLaunch` and `ValidateDestination` | Confirmation path for map shuttle | Host/map/profile/runtime/cargo/holder/environment/destination/module runtime checks | Intended no gameplay mutation, but reads many live systems and may log diagnostics | `ShuttleLaunchResult.Failed` | None | Host, map, world object, cargo backend, holder comps, runtime modules | Copied issue rows, readiness booleans | Live request, arrival action, world object, module runtime handles |
| Confirm launch | `ConfirmLaunchCommand` | `ShuttleLaunchCommandHandler.ExecuteConfirmLaunch` | Rebuilds confirmation-time input and validates in execute service | Calls `ElectricShuttleLaunchService.ExecuteLaunch` | Command failure result/message | Execution service rollback | Destination `PlanetTile`, `TransportersArrivalAction`, controller context | None beyond copied command status | Public confirm/execute facade |
| Consume launch energy | `ElectricShuttleLaunchService.ExecuteLaunch`, caravan `TryConsumeLaunchEnergy` | Confirm handler or caravan service | Quote and stored energy checks | Subtracts `StoredEnergyWd` via sink or direct runtime write | Insufficient energy failure | Refund in `RollbackLaunchRuntime` or caravan `RollbackRuntime` | `ShuttleRuntimeState.Power`, `IShuttleStoredEnergySink` | Stored, reserve, available, required energy scalars | Energy sink, runtime setter, consume method |
| Cooldown update | `ElectricShuttleLaunchService.ExecuteLaunch`, caravan `TryConsumeLaunchEnergy` | Confirm handler or caravan service | Successful validation and energy consumption | Writes `LastLaunchTick` and `CooldownEndTick` | Later failures trigger rollback | Restores previous ticks | `ShuttleRuntimeState.Launch` | Cooldown active/end/remaining/total scalars | Runtime launch bucket mutation |
| Build cargo manifest / handoff plan | `TryPrepareLaunchTransfer`, `LaunchCargoTransaction.PlanLaunchCargoHandoffs` | None | Active transporter defs, map, transporter group id, spawn cells | Plan phase is intended side-effect-free but returns live transporter references | Failure result | None | `CompTransporter`, `Map`, `ThingDef`, spawn cells | Transporter count, loaded mass, readiness flags | Handoff plans, source transporters, group id handles |
| Export cargo to active transporters | `TryCommitLaunchTransfer`, `LaunchCargoTransaction.CommitLaunchCargoHandoffs` | None | Prepared plan validity | Creates/loads `ActiveTransporter`, moves cargo/shuttle contents | Commit failure | `RollbackCommittedHandoffsAfterFailedCommit`, `RollbackLaunchCargoHandoffs` | `ActiveTransporter`, `ThingOwner`, `CompTransporter`, shuttle host | Count/mass only | Active transporters, contents, commit/finalize APIs |
| Transfer pawns/holders | `ShuttleHolderLaunchTransferTransaction.TryExportAll`, participant classes | None | `CanUseAll` plus per-participant preflight and arrival action support | Exports Habitat/MedicalBay/MechCharger/PrisonCell contents to handoffs/staging | Participant failure | Self rollback plus aggregate rollback | Pawns, things, holder comps, manifests, active handoffs | Blocker flags, counts by safe category if copied | Participant interfaces, holder objects, manifests, pawn references |
| Refrigerated launch export | `ShuttleRefrigeratedCargoLaunchTransferService.TryExportColdCargoForLaunch` | None | Cooling/readiness blocker checks | Moves cold cargo into launch staging/handoff path | Failure reason | `TryRollbackExport` | Refrigerated registry, records, staging holders | Refrigerated blocker flag and copied mass/counts | Records, contents, staging holders |
| Start launch / skyfaller spawn | `SpawnPreparedLeavingSkyfallers`, `DefaultShuttleSkyfallerFactory.CreateLeavingSkyfaller` | None | Prepared handoffs, skyfaller def, group id | Creates leaving skyfallers, assigns destination, arrival action, world object def, spawns on map | Spawn/create failure | Holder rollback, cargo rollback, refrigerated rollback, prepared skyfaller cleanup | `FlyShipLeaving`, `ActiveTransporter`, `Map`, `ShuttleLaunchPayload`, `TransportersArrivalAction` | None for SDK P1-05B | Skyfaller factory, launch payload, arrival action |
| Launch success callback | `NotifyModuleRuntimeLaunchSucceeded`, `CameraJumper.TryHideWorld` | None | After skyfaller spawn/finalize | Calls module runtime success callbacks and camera change | Callback exceptions logged after launch success | No rollback after success callback | Module runtime buckets, external runtime systems | Launch succeeded timestamp/count maybe later read-only | Callback dispatchers and module runtime mutation |
| Arrival/restore | `ModularShuttleIncoming.Impact`, arrival action `Arrived` methods | RimWorld arrival system | Refrigerated restore and holder restore checks before impact | Restores cold cargo/holders, drops shuttle, map generation, goodwill effects | Fatal restore can hold impact; quarantine/log warnings | Restore-specific recovery/quarantine | Incoming skyfaller, active transporter info, map, pawns/things, world objects | Arrival last tick and coarse in-transit status only if safely copied later | Arrival hooks, restore services, map generation |
| Abort/cancel/rollback | Many internal failure branches in `ElectricShuttleLaunchService`, cargo/holder/refrigerated services | None public beyond failed command result | Failure-specific checks | Restores energy/cooldown/cargo/holders or quarantines | Fatal unresolved logs and blocked cleanup | Domain-specific rollback methods | Runtime state, cargo owners, holder manifests, skyfallers, maps | Diagnostics strings only if copied and bounded | Rollback methods, emergency recovery owners |
| World object / map target handling | `ShuttleWorldTargetingService.GetArrivalOptions`, `ModularShuttleVisitSiteArrivalUtility`, specific-cell targeter | Targeter callbacks | World object valid target, impassable, signal jammer, arrival options | Opens menus/targeters, wraps visit-site arrival, generates/drops on maps during arrival | Reject messages/log warnings | None for target selection; arrival handles own errors | `WorldObject`, `Site`, `MapParent`, `Map`, `Find.WorldObjects`, reflection fields | Deferred primitive destination quote fields only | `WorldObject`, `Map`, arrival actions, targeter state |

## Safe Read / Quote Boundary

Future P1-05B should introduce a read-only launch provider, likely:

```csharp
public interface IShuttleExternalLaunchReadProvider
{
    bool TryGetLaunchReadSnapshot(out ShuttleExternalLaunchReadSnapshot snapshot);

    ShuttleExternalLaunchReadSnapshot GetLaunchReadSnapshotOrUnavailable();

    bool TryQuoteLaunch(
        ShuttleExternalLaunchQuoteRequest request,
        out ShuttleExternalLaunchQuoteResult result);
}
```

This plan is design-only. Do not add this interface in P1-05A.

Potential future DTOs:

- `ShuttleExternalLaunchReadSnapshot`
- `ShuttleExternalLaunchReadinessSnapshot`
- `ShuttleExternalLaunchIssueSnapshot`
- `ShuttleExternalLaunchQuoteRequest`
- `ShuttleExternalLaunchQuoteResult`
- `ShuttleExternalLaunchCostSnapshot`
- `ShuttleExternalLaunchCooldownSnapshot`
- `ShuttleExternalLaunchPayloadSnapshot`

Provider and DTO principles:

- Public DTOs contain only strings, numbers, booleans, SDK enums, and copied read-only
  lists.
- Provider returns unavailable snapshots instead of throwing.
- Provider internally copies from fresh profile/runtime/cargo/readiness data.
- Provider does not expose or store controller, cargo backend, command executor, host,
  world targeter, map, world object, transporter, thing owner, thing, or pawn references.
- Provider does not use SDK cargo read rows as launch truth. It may use the same internal
  controller/cargo snapshot source used by launch readiness.
- Provider may internally use `DefaultShuttleFlightEnergyCalculator` for copied quote
  scalars, but it must wrap live inputs and return copied DTOs.
- Provider should be split into small classes, for example:
  - `ExternalSDKLaunchReadProvider`
  - `ExternalSDKLaunchReadSnapshotBuilder`
  - `ExternalSDKLaunchReadinessBuilder`
  - `ExternalSDKLaunchIssueMapper`
  - `ExternalSDKLaunchQuoteBuilder`
  - `ExternalSDKLaunchPayloadSnapshotBuilder`

## Forbidden Exposures

Future public Launch Read / Quote APIs must not expose:

- `ShuttleController`
- `IShuttleCommandExecutor`
- `Thing`
- `ThingWithComps`
- `Pawn`
- `Map`
- `WorldObject`
- `MapParent`
- `Site`
- `PlanetLayer`
- `GlobalTargetInfo`
- `LocalTargetInfo`
- `TransportersArrivalAction`
- `FloatMenuOption`
- `CompTransporter`
- `ActiveTransporter`
- `ActiveTransporterInfo`
- `ThingOwner`
- `ThingDef`
- `WorldObjectDef`
- `ShuttleLaunchRequest`
- `ShuttleLaunchExecutionInput`
- `ShuttleLaunchTargetingContext`
- `ShuttleLaunchCargoHandoffPlan`
- `ShuttleLaunchCargoHandoff`
- `ShuttleHolderLaunchTransferTransaction`
- holder transfer manifest live records
- refrigerated launch manifest live records
- targeter delegates or launch callbacks

Future public Launch Read / Quote APIs must not:

- start targeting
- stop targeting
- start launch
- confirm launch
- consume energy
- mutate cooldown
- move pawns
- move cargo
- create active transporters
- create or spawn skyfallers
- create world objects
- generate maps
- mutate cargo/holder/refrigerated launch transfer state
- call launch confirm or execute paths
- expose command routing
- rely on UI read-model rows as mutation handles

## Proposed Public API Shape

`ShuttleExternalLaunchReadSnapshot` should likely contain:

- `Available`
- `UnavailableReason`
- `ProfileRevision`
- `TicksGame`
- `HostStateKind` as SDK enum/string, for example `Unavailable`, `SpawnedMap`,
  `CaravanHeld`, `InTransit`, `Unknown`
- `Readiness`
- `Cooldown`
- `Payload`
- `Cost`
- `Issues`
- `DestinationQuoteSupported`
- `DestinationQuotePolicy`

`ShuttleExternalLaunchReadinessSnapshot` should likely contain:

- `CanLaunchNow`
- `CanOpenLaunchFlow`
- `BlockerCount`
- `WarningCount`
- `IssueCount`
- `HasLaunchController`
- `HasTransporterBackend`
- `CargoLoadingComplete`
- `StoredEnergyReadyForBaseCost`
- `CooldownActive`
- `EnvironmentBlocked`
- `HolderTransferBlocked`
- `RefrigeratedCargoBlocked`
- `ModuleRuntimeBlocked`

`ShuttleExternalLaunchPayloadSnapshot` should likely contain:

- `StructuralMassKg`
- `LoadedNormalCargoMassKg`
- `QueuedCargoMassKg`
- `RefrigeratedCargoMassKg`
- `MedicalBayPatientMassKg`
- `ExternalRuntimeMassKg`
- `PayloadMassKg`
- `TotalLaunchMassKg`
- `CargoCapacityKg`
- `CargoCapacityExceeded`
- `LoadedStackCount` if safely available from cargo snapshot
- `QueuedStackCount` if safely available from cargo snapshot
- no live cargo rows

`ShuttleExternalLaunchCostSnapshot` should likely contain:

- `BaseLaunchEnergyWd`
- `EnergyPerTileWd`
- `EnergyPerKgTileWd`
- `PayloadLiftEnergyPerKgWd`
- `PayloadLiftEnergyWd`
- `ReserveEnergyWd`
- `StoredEnergyWd`
- `AvailableEnergyWd`
- `RequiredEnergyWd`
- `MaxDistanceTilesAtCurrentLoad`
- `HardRangeCapTiles`
- `RangeDistanceFactorUsed`
- `DestinationSpecific`
- `CanPayRequiredEnergy`

`ShuttleExternalLaunchCooldownSnapshot` should likely contain:

- `CooldownActive`
- `LastLaunchTick`
- `CooldownEndTick`
- `CooldownRemainingTicks`
- `CooldownTotalTicks`
- `LastArrivalTick`

`ShuttleExternalLaunchQuoteRequest` should be minimal in the first implementation.
Recommended first P1-05B behavior is to accept `null` or an empty request and return a
destination-independent current capability quote. If a request type is added anyway,
it should contain only primitive fields:

- `IncludeDestinationQuote`
- `OriginTileId` only if needed and safe
- `DestinationTileId` only if destination quote is implemented
- `RangeDistanceFactorOverride` only if explicitly clamped and documented

Do not include world object references, map references, arrival action references,
targeter state, or callback fields.

## Destination Quote Decision

Recommended decision for P1-05B: start with destination-independent launch readiness,
current capability, and current cost profile. Defer destination-specific quote.

Reasoning:

1. The energy formula can quote from distance and range factor, but safe destination
   validation currently needs live world state: `PlanetTile`, layer connectivity,
   `Find.World.Impassable`, `WorldObject.def.validLaunchTarget`, Odyssey signal
   jammer rules, arrival options, and sometimes existing map targeters.
2. Arrival option support can depend on `TransportersArrivalAction`,
   `WorldObject.GetShuttleFloatMenuOptions`, `TransportersArrivalAction_VisitSite`,
   `TransportersArrivalAction_LandInSpecificCell`, holder transfer support, and map
   generation or local-cell target state.
3. A safe primitive tile quote may be possible later, but the first implementation does
   not need it to be useful. Third-party modules can read whether the shuttle is ready,
   how much energy it has, current max range under current load, cooldown, and blockers.
4. Destination-independent quote can use the same math with current profile/runtime/cargo
   and a neutral range factor of `1f` to report current max reachable tiles and cost
   components without selecting or mutating any target.

If destination-specific quote is added later:

- Use primitive request fields only.
- Never expose `WorldObject`, `Map`, `MapParent`, `Site`, `GlobalTargetInfo`,
  `TransportersArrivalAction`, or targeter delegates.
- Treat destination validation as informational and incomplete unless it can fully map
  current launch validation without mutation.
- Return explicit fields such as `DestinationSpecific=true`,
  `DestinationValidationComplete`, `DestinationValidationUnavailableReason`, and
  `ArrivalActionValidationDeferred`.
- Do not start target selection or mutate any current target.

## Issue / Blocker Model

Future copied issue rows should likely contain:

- `IssueKey`
- `Severity`
- `MessageKey`
- `Message`
- `BlocksLaunch`
- `SourceKind`
- `SourceId`
- `ReferenceId`
- `SuggestedActionKey` only when already safe and copied

Rules:

- SDK launch issues are read-only.
- No live action delegates.
- No UI navigation targets.
- No `Thing`, `Pawn`, `Map`, holder, cargo row, or module runtime object references.
- Existing `ProfileBuildIssue` rows can be copied, but the SDK row must normalize
  severity and source fields.
- Current external profile requirements may appear as warnings/read facts only unless
  current launch validation already consumes them.
- No third-party launch rule provider in P1-05B.
- No third-party blockers injected into actual launch validation until a later
  `SDK-P1-06` boundary and implementation sequence.

Potential severity values:

- `Info`
- `Warning`
- `Blocker`
- `Unavailable`

Potential source kinds:

- `Profile`
- `Assembly`
- `Runtime`
- `Power`
- `Cargo`
- `Crew`
- `Environment`
- `HolderTransfer`
- `RefrigeratedCargo`
- `ModuleRuntime`
- `World`
- `Unknown`

## Quote Semantics

Future P1-05B read snapshot quote should:

- compute current launch capability from current profile/runtime/cargo state
- report current payload mass
- report current loaded, queued, refrigerated, medical bay, and external runtime mass
  if safely available from existing cargo snapshot
- report current stored energy
- report current reserve and available launch energy
- report base launch cost
- report payload lift cost
- report distance and mass-distance coefficients
- report current hard range cap
- report max reachable tiles under current mass and energy
- report cooldown active/end/remaining
- report blockers and warnings
- report whether launch is currently possible from destination-independent checks
- fail softly if profile/runtime/cargo/readiness cannot be read
- not mutate state

Destination-specific validation/targeting is out of scope for P1-05B. The first quote
is a capability/readiness quote, not permission to launch to a particular tile.

`Possible` or `CanLaunchNow` should mean:

- no copied readiness blockers from current destination-independent checks
- cooldown is not active
- current cargo load is complete
- current required base/current capability cost can be paid according to the quote
- no known holder/refrigerated/runtime/environment blocker was copied

It should not mean:

- a particular destination is valid
- a particular arrival action exists
- the world targeter can be opened
- the launch will succeed after state changes
- holder/cargo/arrival transfer simulation has run

## State And Readiness Fields

Recommended fields for future P1-05B:

| Field group | Fields | Source | Notes |
| --- | --- | --- | --- |
| Host status | `Available`, `UnavailableReason`, `HostStateKind`, `ProfileRevision`, `TicksGame` | Controller/profile/runtime access | Copied only. Host state should not expose host reference. |
| Readiness | `CanLaunchNow`, `BlockerCount`, `WarningCount`, `IssueCount`, named boolean gates | Readiness issue builder plus internal checks | Destination-independent. |
| Issues | copied issue rows | `ProfileBuildIssue` and readiness additions | Normalize severity/source. |
| Power | `StoredEnergyWd`, `ReserveEnergyWd`, `AvailableEnergyWd`, `EnergyCapacityWd` | Runtime power and profile power/flight | No sink or setter. |
| Cooldown | last launch, cooldown end, remaining, total, active | Runtime launch and flight profile | Include invalid tick defaults as copied ints. |
| Cost coefficients | base, per tile, per kg tile, payload lift per kg | Flight profile | Pure profile facts. |
| Payload | structural, loaded, queued, refrigerated, medical, external, total mass | Cargo snapshot and profile mass | No cargo rows or live things. |
| Range | hard range cap, max distance at current load | Quote calculator | Range factor `1f` for destination-independent first pass. |
| Diagnostics | destination quote supported/deferred reason | Provider policy | Make limitations explicit. |

## Proposed Future Feature Keys

Design only. Do not add these keys in P1-05A.

Potential future keys:

- `external.launch.read`
- `external.launch.quote`
- `external.launch.readiness`
- `external.launch.issues`

Do not add these in P1-05A:

- `external.launch.rule_provider`
- `external.launch.participant`
- `external.launch.execute`
- `external.launch.targeting`

## Relationship To Future Launch Rule / Provider APIs

Explicitly deferred:

- launch rule provider
- third-party blockers injected into actual launch validation
- launch participant
- transfer hooks
- cargo/pawn manifest mutation
- arrival hooks
- destination provider
- world targeter extension
- launch command API

Intended future sequence:

1. `SDK-P1-05A`: boundary plan.
2. `SDK-P1-05B`: read/quote foundation.
3. `SDK-P1-05C`: read/quote correctness closeout.
4. `SDK-P1-06A`: launch rule provider boundary plan.
5. `SDK-P1-06B`: launch rule provider minimal implementation.
6. `SDK-P1-07A`: launch participant/transfer boundary plan.
7. `SDK-P1-07B`: participant implementation only after holder/cargo/pawn transfer
   rules are explicit.

## Exact Recommended Next Source PR Scope

Next implementation PR:

`SDK-P1-05B: Launch Read / Quote API Foundation`

Expected narrow implementation:

- Add read-only launch provider.
- Add copied launch read snapshot DTOs.
- Add destination-independent quote/readiness only unless a follow-up audit proves
  primitive destination quote is safe.
- Expose through an optional SDK host seam.
- Add feature keys only for implemented read/quote surfaces.
- Bump SDK version appropriately.
- Update usage guide with launch read/quote examples and limitations.
- Keep implementation split across small provider/builder/mapper classes.

Forbidden in P1-05B:

- no launch mutation
- no rule provider
- no participant
- no targeter mutation
- no transfer hooks
- no command executor/controller exposure
- no world object/map/arrival action exposure
- no cargo/pawn/holder transfer mutation
- no launch execution facade

## Implementation Plan / Milestones

### Milestone 1: Boundary Plan

- Action: Create this docs-only audit and future boundary plan.
- Verification: `git diff --check` and targeted searches confirm no source API was
  added.

### Milestone 2: Future Public DTO Design

- Action: In P1-05B, add copied DTOs and optional provider/host seam.
- Verification: Public SDK models contain no live Verse/RimWorld/core controller types.

### Milestone 3: Future Internal Snapshot Builders

- Action: In P1-05B, build destination-independent readiness/cost/payload/cooldown
  snapshots from existing controller/profile/runtime/cargo/readiness sources.
- Verification: Builders do not call launch execute, targeter begin, cargo handoff
  commit, holder export, refrigerated export, or arrival restore.

### Milestone 4: Future Feature Discovery

- Action: In P1-05B, add only implemented launch read/quote feature keys and SDK
  version bump.
- Verification: SDK info reports only available surfaces.

### Milestone 5: Future Closeout

- Action: In P1-05C, run correctness audit against launch readiness/quote semantics,
  edge cases, and manual in-game observations.
- Verification: No mutation regressions and no misleading destination-specific claims.

## Verification Commands

Docs-only validation for P1-05A:

```powershell
git diff --check
```

Targeted search checks:

```powershell
rg -n "IShuttleExternalLaunchReadProvider|ShuttleExternalLaunch(Read|Quote|Issue|Cost|Cooldown|Payload)" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "external\.launch\.(read|quote|readiness|issues|rule|participant|execute|targeting)" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "LaunchRuleProvider|LaunchParticipant|IShuttleExternal.*Launch.*Provider|TryQuoteLaunch|TryGetLaunchRead|LaunchQuote" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "BeginTarget|Targeter|StartChoosing|WorldTargeter|TryLaunch|ExecuteLaunch|ConsumeStoredEnergy|PlanLaunchCargoHandoffs|CommitLaunchCargoHandoffs|HolderLaunchTransfer|Notify_ThingAdded|Notify_ThingRemoved|TryAdd|Take\(" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "using Verse|using RimWorld|\bThing\b|\bPawn\b|\bMap\b|\bWorldObject\b|\bCompTransporter\b|\bActiveTransporter\b|\bThingOwner\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

Build:

- Skip build for P1-05A if only this docs file changed.
- If any source changes accidentally occur, revert or justify them and run:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for P1-05A; no holder/cargo/launch behavior changed.

Future P1-05B should use a manual read-only observation matrix:

- spawned map shuttle, ready to launch
- spawned map shuttle, cooldown active
- spawned map shuttle, insufficient stored energy
- queued cargo still loading
- no cockpit launch controller
- cargo over capacity
- refrigerated cargo launch blocker
- active holder transfer/recovery blocker
- Habitat occupant supported and unsupported transfer cases
- MedicalBay patient supported and unsupported transfer cases
- MechCharger and PrisonCell transfer blockers
- caravan-held shuttle if P1-05B claims support
- no destination-specific claim unless primitive destination quote is implemented

If later destination quote is added, add manual cases for:

- valid same-layer tile
- impassable tile
- invalid world object launch target
- Odyssey signal jammer target
- visit-site arrival option
- existing-map specific-cell landing option
- no arrival option

## Progress

- [x] Recorded dirty worktree with `git status --short`.
- [x] Read current architecture and ExecPlan requirements.
- [x] Audited current SDK discovery/read/cargo provider shape.
- [x] Audited launch profile/runtime/flight quote sources.
- [x] Audited map launch command, targeter, validator, execution, cargo handoff,
  holder transfer, skyfaller, and arrival/restore paths.
- [x] Audited caravan-held launch path as a separate launch flow.
- [x] Added docs-only launch read/quote boundary plan.
- [x] Ran docs-only validation and targeted forbidden-scope searches.

## Verification Results

- `git diff --check`: passed. Git printed LF/CRLF normalization warnings for
  pre-existing dirty working-copy files, but no whitespace errors were reported.
- `rg -n "[ \t]+$" plans\EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md`:
  no matches.
- `rg -n "IShuttleExternalLaunchReadProvider|ShuttleExternalLaunch(Read|Quote|Issue|Cost|Cooldown|Payload)" Source\API\SDK Source\Runtime\Modules\External`:
  no matches.
- `rg -n "external\.launch\.(read|quote|readiness|issues|rule|participant|execute|targeting)" Source\API\SDK Source\Runtime\Modules\External`:
  no matches.
- `rg -n "LaunchRuleProvider|LaunchParticipant|IShuttleExternal.*Launch.*Provider|TryQuoteLaunch|TryGetLaunchRead|LaunchQuote" Source\API\SDK Source\Runtime\Modules\External`:
  no matches.
- `rg -n "BeginTarget|Targeter|StartChoosing|WorldTargeter|TryLaunch|ExecuteLaunch|ConsumeStoredEnergy|PlanLaunchCargoHandoffs|CommitLaunchCargoHandoffs|HolderLaunchTransfer|Notify_ThingAdded|Notify_ThingRemoved|TryAdd|Take\(" Source\API\SDK Source\Runtime\Modules\External`:
  matched only pre-existing non-launch SDK/runtime code:
  `ExternalRuntimeContextFactory.cs`, cargo consume/deposit executors, and cargo
  transaction state gate. No new launch targeter, launch handoff, holder transfer, or
  launch execute source was added by this PR.
- `rg -n "using Verse|using RimWorld|\bThing\b|\bPawn\b|\bMap\b|\bWorldObject\b|\bCompTransporter\b|\bActiveTransporter\b|\bThingOwner\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK`:
  no matches.
- Build intentionally skipped: P1-05A changed only this docs plan and no C# source,
  project file, XML, or DLL.

## Surprises & Discoveries

- The current External SDK already has `ShuttleExternalLaunchSummarySnapshot` as part
  of the general read snapshot. It is safe but intentionally coarse: it counts issues,
  cooldown, base energy readiness, stored energy, and hard range. It is not enough for
  a dedicated Launch Read / Quote API.
- Existing `ShuttleExternalLaunchContext` and
  `ShuttleExternalLaunchValidationContext` are external runtime module callback
  contexts. They are not a launch read provider and should not be expanded into one.
- The map-shuttle launch path and caravan-held launch path are separate. A future read
  provider should either support both explicitly or report unsupported host state.
- `PlanLaunchCargoHandoffs` is documented as side-effect-free, but it returns live
  `CompTransporter` and Def/map/spawn data. It is not safe as a public SDK DTO.
- Arrival/restore is not just a landing animation. It restores refrigerated cargo and
  holder transfer contents and can hold impact on fatal unresolved recovery.

## Decision Log

- Decision: P1-05A is docs/audit only. Reason: launch touches multiple high-risk
  mutation systems and needs a boundary before source changes.
- Decision: P1-05B should start destination-independent. Reason: destination validation
  currently depends on live world object, map, arrival action, targeter, and DLC state.
- Decision: Future Launch Read / Quote must return copied DTOs only. Reason: exposing
  live RimWorld/Verse objects would bypass controller/cargo/holder/world boundaries.
- Decision: Do not add launch feature keys now. Reason: feature keys must describe
  implemented surfaces, not design intent.
- Decision: Do not treat existing external runtime launch callback contexts as the
  Launch Read / Quote API. Reason: they serve module runtime validation/success
  callbacks and are not copied read models.

## Outcome / Handoff

P1-05A creates a docs-only boundary plan for Launch Read / Quote. No C# source,
feature keys, SDK version, DLL, launch behavior, cargo behavior, holder transfer,
world targeter, or UI behavior should change.

The recommended next source PR is:

`SDK-P1-05B: Launch Read / Quote API Foundation`

It should add a read-only provider, copied DTOs, destination-independent readiness and
current capability/cost quote, optional host seam, feature keys only for implemented
surfaces, and an SDK version bump. It must not expose controller/command executor/live
objects or mutate launch, cargo, holders, targeters, world objects, or arrival state.

Validation passed for this docs-only scope. Build was intentionally skipped because no
source files changed.
