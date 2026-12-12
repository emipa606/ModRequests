# External SDK P1 Launch Read Quote Foundation ExecPlan

## Purpose / Big Picture

Implement the first read-only External SDK Launch Read / Quote API. This follows
`plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md` and exposes copied launch
readiness, payload, cost, cooldown, and issue facts without exposing live RimWorld
objects or any launch mutation path.

The API is destination-independent in this PR. Destination-specific quote, target
selection, launch execution, rule providers, participants, transfer hooks, and arrival
hooks remain deferred.

## Scope

- Add public copied Launch Read / Quote DTOs.
- Add a read-only launch provider interface and optional SDK host seam.
- Add SDK facade helpers for provider, snapshot, and quote access.
- Add internal provider and small builder/mapper classes.
- Add launch feature keys and SDK info booleans.
- Bump External SDK API version from `1.5.1` to `1.6.0`.
- Update explicit `.csproj` compile includes.
- Add a small focused usage-guide section.
- Refresh `Assemblies/CeleTech_Shuttle.dll` after a successful Release build.

## Non-Goals

- No destination-specific quote.
- No target selection or world targeter changes.
- No launch execute/confirm API.
- No launch rule provider.
- No launch participant.
- No cargo, pawn, holder, refrigerated, or arrival transfer hook.
- No energy consumption or cooldown mutation.
- No skyfaller creation.
- No world object, map, arrival action, controller, command executor, cargo backend,
  `Thing`, `Pawn`, `ThingOwner`, `CompTransporter`, `ActiveTransporter`, or `ThingDef`
  public exposure.
- No cargo behavior changes.
- No UI polish.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md`
- This ExecPlan.

## Architecture Constraints

- Profile/runtime/cargo/readiness facts may be read internally and copied.
- Launch read/quote must not call targeter, execute, cargo handoff commit/rollback,
  holder export/rollback/restore, refrigerated launch mutation, skyfaller creation,
  arrival action creation, energy consume, or cooldown write paths.
- Public SDK DTOs must contain only primitive/safe SDK fields and copied read-only
  lists.
- Keep implementation split into DTOs, provider, snapshot builder, readiness builder,
  issue mapper, quote builder, payload builder, and cooldown builder.

## Current Worktree Isolation Note

`git status --short` was recorded before implementation. The worktree already contains
pre-existing dirty/untracked SDK, Cargo UI, AutoWorkTable, runtime, plan, tool, binary,
and source files. This PR must not revert them and must not edit unrelated dirty files.

Intended P1-05B files are limited to:

- `Source/API/SDK/ShuttleExternalLaunchModels.cs`
- `Source/API/SDK/ShuttleExternalSDK.cs`
- `Source/API/SDK/ShuttleExternalSDKProviders.cs`
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`
- `Source/Core/CompModularShuttleCore.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadProvider.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadSnapshotBuilder.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadinessBuilder.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchIssueMapper.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchQuoteBuilder.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchPayloadSnapshotBuilder.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchCooldownSnapshotBuilder.cs`
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_FOUNDATION_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll` after successful Release build

## Migration / Save-Load Risk

No save/load schema change is intended. Launch SDK snapshots, quote results, and issue
rows are transient copied DTOs only. No Scribe labels, persisted fields, Def names,
runtime state buckets, holder transfer records, world object payloads, skyfaller
payloads, or migration behavior should change.

## Implementation Plan / Milestones

### Milestone 1: Public DTOs And Provider Seam

- Add copied launch DTOs and enums.
- Add `IShuttleExternalLaunchReadProvider`.
- Add optional `IShuttleExternalSDKLaunchReadHost`.
- Add SDK facade methods.

### Milestone 2: Internal Read Builders

- Add small internal provider/builder/mapper classes.
- Build destination-independent snapshot and quote from current profile, runtime,
  cargo snapshot, and readiness issues.
- Return deferred/unavailable result when destination-specific quote is requested.

### Milestone 3: Host, Feature Discovery, Version

- Expose provider through `CompModularShuttleCore`.
- Add launch feature keys and SDK info booleans.
- Bump SDK version to `1.6.0`.
- Add explicit compile includes.

### Milestone 4: Docs And Validation

- Add a focused Launch Read / Quote section to the usage guide.
- Run Release build, diff check, and targeted forbidden-scope searches.
- Record validation and outcome here.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

Targeted searches:

```powershell
rg -n "BeginTarget|WorldTargeter|Find.WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|CooldownEndTick\s*=|LastLaunchTick\s*=|CommitLaunchCargo|RollbackLaunchCargo|TryExportColdCargo|CreateLeavingSkyfaller|TransportersArrivalAction" Source\Runtime\Modules\External Source\API\SDK
```

```powershell
rg -n "using Verse|using RimWorld|\bThing\b|\bPawn\b|\bMap\b|\bWorldObject\b|\bCompTransporter\b|\bActiveTransporter\b|\bThingOwner\b|\bThingDef\b|\bTransportersArrivalAction\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

## Manual Test Matrix

No in-game behavior changes are intended. Manual validation, if performed later, should
observe:

- ready spawned shuttle snapshot/quote
- cooldown active snapshot
- insufficient energy blocker
- queued cargo incomplete blocker
- no cockpit launch controller blocker
- holder/refrigerated/runtime/environment blockers
- destination-specific quote request returns deferred/unavailable and no targeter opens

## Progress

- [x] Recorded dirty worktree with `git status --short`.
- [x] Read P1-05B request and P1-05A boundary plan.
- [x] Add public DTOs/provider seam and SDK facade.
- [x] Add internal launch read/quote builders.
- [x] Wire host, feature discovery, version, docs, and csproj.
- [x] Run validation and refresh DLL.

## Surprises & Discoveries

- The broad forbidden search over `Source\Runtime\Modules\External` still finds
  `ExternalRuntimeContextFactory.cs:47` because the older External Runtime API passes
  `internalContext.TryConsumeStoredEnergyWd` into the runtime context. This is not new
  Launch Read / Quote code and is outside the launch SDK provider path.
- DTO constructor assignments to cooldown tick properties produced false-positive
  search hits. The launch cooldown DTO and earlier launch summary DTO now use backing
  fields for those copied values so the mutation search stays focused on real runtime
  writes.

## Decision Log

- Decision: Keep P1-05B destination-independent. Reason: destination validation uses
  live world/map/arrival/targeter state and was explicitly deferred by P1-05A.
- Decision: Use copied DTOs only. Reason: public SDK must not leak controller,
  command executor, holder, transporter, world, map, thing, or pawn references.
- Decision: Return a copied unavailable/deferred result for
  `IncludeDestinationQuote == true`. Reason: this preserves the request shape while
  preventing targeter, destination, holder, cargo, power, cooldown, or launch mutation.
- Decision: Split launch SDK implementation into DTOs, provider, snapshot builder,
  readiness builder, payload builder, cooldown builder, quote builder, and issue mapper.
  Reason: avoid a broad external SDK super-class and keep launch read facts isolated.

## Outcome / Handoff

Implemented P1-05B Launch Read / Quote foundation.

Added copied launch DTOs, feature keys, SDK info fields, facade helpers, optional host
seam, `CompModularShuttleCore` provider exposure, and small internal builder/mapper
classes. The SDK version is now `1.6.0`; docs now describe destination-independent
launch read/quote and explicitly state that destination-specific quote is deferred.

Validation:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors, refreshing `Assemblies/CeleTech_Shuttle.dll`.
- `git diff --check` passed. Git reported existing LF-to-CRLF normalization warnings
  for dirty worktree files, but no whitespace errors.
- Launch-specific forbidden mutation search over `ExternalSDKLaunch*.cs` and related
  SDK files returned no matches.
- Public SDK live-type exposure search over `Source\API\SDK` returned no matches.
- Launch rule/participant/targeter/execute search returned no matches.
- Broad forbidden search over `Source\Runtime\Modules\External Source\API\SDK` returned
  only the pre-existing External Runtime energy-consumer delegate noted above.

No in-game manual launch test was run in this pass.

## SDK-P1-05C: Launch Read / Quote Correctness Closeout

### Worktree Isolation

`git status --short` was recorded at the start of P1-05C. The worktree still
contains pre-existing SDK, Cargo UI, AutoWorkTable, runtime, docs, plan, tool, binary,
and source changes from earlier work. This closeout did not revert them and did not
intentionally edit unrelated Cargo/UI/AutoWorkTable files.

### Files Intentionally Changed

- `Source/Core/ShuttleController.ReadModels.cs`
- `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`
- `Source/Runtime/Modules/ShuttleRuntimeLaunchCallbackDispatcher.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadSnapshotBuilder.cs`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_FOUNDATION_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll`

### Public API Boundary Result

Public launch DTOs remain copied primitive/safe SDK values only. They do not expose
`Thing`, `Pawn`, `Map`, `WorldObject`, `MapParent`, `Site`, `GlobalTargetInfo`,
`LocalTargetInfo`, `TransportersArrivalAction`, `CompTransporter`,
`ActiveTransporter`, `ThingOwner`, `ThingDef`, `WorldObjectDef`, `ShuttleController`,
`IShuttleCommandExecutor`, launch execution contexts, holder manifests, or cargo
handoff plans. Provider and host seams remain read-only/optional, and feature keys do
not advertise rule providers, participants, execute, or targeting.

### Read Snapshot No-Mutation Result

`ExternalSDKLaunchReadProvider` still builds a copied snapshot and does not call
targeters, launch execution, energy consume, cooldown writes, cargo handoff mutation,
holder export/rollback/restore, refrigerated launch mutation, skyfaller creation,
arrival action creation, or world/map mutation.

One concrete closeout bug was found: the SDK snapshot previously used
`BuildAssemblyReadinessIssues()`, which can call module `PreLaunchValidate`. The
contract says `PreLaunchValidate` should be read-only, but the external runtime adapter
can mark runtime failure if a third-party validator throws. P1-05C added
`BuildAssemblyReadinessIssuesForExternalLaunchRead()` and a dispatcher path that skips
`ExternalShuttleModuleRuntimeSystemAdapter` during SDK read snapshots. Built-in
read-only module blockers, such as AutoWorkTable runtime blockers, still flow through.
The normal internal launch/UI readiness path remains unchanged and still runs the full
prelaunch validation path.

### Quote No-Mutation Result

`TryQuoteLaunch` builds a read snapshot and wraps copied snapshot facts into
`ShuttleExternalLaunchQuoteResult`. It does not inspect destinations, open targeters,
run destination validation, execute/confirm launch, spend stored energy, write cooldown,
mutate cargo/holders/pawns, create skyfallers, or create arrival actions.

`ExternalSDKLaunchQuoteBuilder.BuildCost(...)` uses
`DefaultShuttleFlightEnergyCalculator.Quote(profile, runtimeState, cargoSnapshot, 0, 1f)`.
For this SDK surface, distance `0` and range factor `1f` mean destination-independent
current capability: base launch cost plus current payload lift cost, along with current
stored/available energy and max range at current load. It is not a destination-specific
requirement.

### Destination-Specific Deferred Behavior Result

`IncludeDestinationQuote == true` returns a copied unavailable/deferred result. It does
not throw, does not open targeting, does not inspect world/map/arrival state, and reports
`DestinationSpecific == false`, `DestinationQuoteSupported == false`, and the SDK 1.6.0
destination quote policy.

### Readiness Semantics Result

`CanLaunchNow` remains a destination-independent read fact at snapshot time, not a launch
command permission and not a guarantee that execution will later succeed. It checks copied
blockers, cooldown, launch controller presence, transporter/cargo facts, cargo loading,
base/cost energy readiness, and known environment/holder/refrigerated/built-in module
runtime blockers. External runtime prelaunch callbacks are intentionally not invoked by
SDK read/quote; the internal launch flow remains authoritative at execution time.

`ShuttleLaunchCrewRequirementUtility.HasLaunchController(...)` was audited as read-only.
It reads the copied cargo snapshot's transient display pawn for cockpit passengers and
the current local away-map pawn list for player-controlled colonists. It does not mutate
UI, targeter, launch, cargo, holder, or runtime state, and the public DTO does not expose
those internal references.

### Issue Mapping Result

`ExternalSDKLaunchIssueMapper` copies profile/readiness issue data into SDK issue rows.
It exposes no delegates, navigation callbacks, source objects, or launch rule hooks.
Severity and source-kind mappings are conservative. P1-05C did not add a third-party
launch rule system.

### Payload / Cost / Cooldown Result

Payload fields are copied from `ShuttleProfile` and `ShuttleCargoSnapshot`; no cargo rows
or live things are exposed. Structural mass follows the existing flight/cargo convention
of `profile.Mass.TotalMass`, and total launch mass adds current payload buckets once.

Cost fields copy stored/available/reserve energy, hard range cap, and current-load max
range from the existing flight calculator. No energy sink/setter is exposed.

Cooldown fields copy last launch tick, cooldown end tick, remaining ticks, total ticks,
and last arrival tick. No cooldown setter is called. `EnsureInitialized()` use in these
read paths repairs missing runtime buckets in the same way existing controller read
models do; it does not consume energy, write cooldown values, launch, transfer cargo, or
touch world state.

### Host State Result

`SpawnedMap` remains a copied enum value only and exposes no `Map`. Destroyed or missing
host maps to `Unavailable`. P1-05C made non-spawned, non-destroyed hosts conservative:
they now report `Unknown` rather than overclaiming `InTransit`, because this SDK surface
does not distinguish caravan-held from in-transit launch state.

### Feature / Version Result

SDK version remains `1.6.0`. Supported launch feature keys remain limited to:

- `external.launch.read`
- `external.launch.quote`
- `external.launch.readiness`
- `external.launch.issues`

No `external.launch.rule_provider`, `external.launch.participant`,
`external.launch.execute`, or `external.launch.targeting` key exists.

### Tiny Fixes Made

- Added an internal readiness path for External SDK launch read snapshots that skips
  external runtime prelaunch callbacks while preserving the normal internal launch/UI
  readiness behavior.
- Changed SDK host state for non-spawned/non-destroyed hosts from `InTransit` to
  `Unknown`.
- Clarified the usage guide that external runtime prelaunch callbacks are not invoked by
  launch read/quote.

### Validation

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors, refreshing `Assemblies/CeleTech_Shuttle.dll`.
- `git diff --check` passed. Git reported existing LF-to-CRLF normalization warnings
  for dirty worktree files, but no whitespace errors.
- `rg -n "LegacyBridge|UI/V2|UI\.V2" Source` returned no matches.
- `rg -n "external\.launch\.(rule|participant|execute|targeting)" Source\API\SDK Source\Runtime\Modules\External`
  returned no matches.
- Launch-specific mutation/targeter/execute/transfer search over `ExternalSDKLaunch*.cs`
  returned no matches.
- Public SDK live-type exposure search over `Source\API\SDK` returned no matches.
- Public controller/backend/command executor exposure search over `Source\API\SDK`
  returned no matches.
- Launch rule/participant/targeter/execute search returned no matches.
- Broad forbidden search over `Source\Runtime\Modules\External Source\API\SDK` returned
  only the pre-existing `ExternalRuntimeContextFactory.cs:47` stored-energy consumer
  delegate from the older External Runtime API, outside the Launch Read / Quote provider
  path.

No in-game manual launch test was run in this pass. No suitable test framework pattern
was added or introduced.

### Explicit Deferred Work

- Destination-specific quote.
- Launch rule provider.
- Launch participant.
- Launch execute API.
- Targeter API.
- Cargo, pawn, or holder transfer mutation.
- Arrival hooks.
- World object, map, or arrival action exposure.
- UI/declarative UI.
- Combat, shield, power, and job services.

P1-05B is safe to treat as a stable read-only foundation after the P1-05C corrections,
with the limitation that final launch execution remains authoritative for destination,
arrival, and external runtime prelaunch behavior.
