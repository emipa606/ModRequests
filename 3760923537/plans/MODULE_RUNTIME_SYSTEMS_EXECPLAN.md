# MODULE_RUNTIME_SYSTEMS_EXECPLAN

## Purpose / Big Picture

Build the minimum runtime-system attachment skeleton for built-in shuttle modules.

The goal is to let future built-in modules own durable live state, tick safely, participate
in read-only launch prevalidation, and survive install/remove/save/load without turning
`ShuttleController`, `ShuttleProfile`, or `AssemblyState` into runtime state containers.

This plan is for built-in modules only. It does not publish a third-party module runtime API.

## Scope

This plan does:

- Add a durable module runtime state bucket structure under `ShuttleRuntimeState`.
- Add an internal built-in runtime registry with explicit hardcoded registrations.
- Add a coordinator that reconciles installed built-in modules with their runtime systems.
- Wire controller tick, command mutation follow-up, and launch prevalidation through narrow
  internal seams.
- Add one no-op scanner runtime smoke module to prove lifecycle wiring without gameplay.
- Preserve save/load compatibility and fail-closed missing/orphaned runtime state behavior.

This plan may touch:

- runtime state persistence
- controller orchestration
- command context seams
- launch request/validator input
- internal built-in module runtime classes
- review documentation and checklist entries if needed

## Non-goals

- Do not implement scanner gameplay.
- Do not implement shield gameplay.
- Do not implement weapon gameplay.
- Do not implement workbench or production modules.
- Do not implement third-party runtime module API.
- Do not add reflection-based module loading.
- Do not add XML class-name activation for runtime systems.
- Do not make module contributors or validators auto-install modules.
- Do not move cargo truth into AssemblyState, ShuttleProfile, or module runtime buckets.
- Do not rewrite cargo backend or launch cargo transaction logic.
- Do not persist ShuttleProfile.
- Do not silently delete orphan runtime buckets.

## Architecture constraints

- `AssemblyState` stores installation topology and static configuration only.
- `ShuttleProfile` remains a derived cache and is not persisted.
- `ShuttleRuntimeState` stores durable live runtime truth.
- New module runtime state must be stored in `ModuleRuntimeStateBucket`.
- `ShuttleRuntimeState` may own the module runtime bucket collection, but module-specific
  live fields must live inside `ModuleRuntimeStateBucket`, not as new top-level runtime fields.
- Runtime systems may modify only their own module runtime state.
- Runtime systems must not directly mutate `AssemblyState`.
- Runtime systems must not mutate `AssemblyState` topology.
- Runtime systems may inspect their own `ShuttleModule` and `ParentSegment`.
- Runtime systems may mutate only their own `IShuttleModuleRuntimeState`.
- Power consumption must go through `IShuttleStoredEnergySink`.
- Assembly install/remove must still go through command handlers and
  `ShuttleAssemblyMutationController`.
- Runtime systems must not directly access UI, `ShuttleAssemblyMutationController`, or the
  cargo backend.
- Runtime systems must not become bridge/business-controller hybrids.
- Launch PreValidate is read-only and must not mutate runtime state, assembly state, cargo
  backend, UI, or host comps.
- Runtime state orphans must not be silently deleted. They may be marked, reported, or left
  inert until an explicit cleanup/migration task decides what to do.
- This plan is built-in only. Do not expose public third-party APIs, stable extension points,
  or external-mod runtime contracts.
- Do not use `Activator.CreateInstance`, `Assembly.Load`, `Type.GetType`, reflection scanning,
  XML class-name activation, or similar dynamic loading.
- Built-in runtime registrations must be explicit code registrations.
- Missing module defs must fail closed: keep instance IDs and saved defName fallbacks available
  for diagnostics.
- Cargo remains a first-class core/backend object. Module runtime buckets must not own cargo
  inventory truth.

## Files and components

Expected files and responsibilities:

- `Source/Core/ShuttleRuntimeState.cs`
  - Add persisted module runtime bucket collection.
  - Keep power and launch buckets unchanged except for initialization order if needed.
  - Ensure post-load repair creates missing containers but does not delete orphan buckets.

- `Source/Runtime/Modules/IShuttleModuleRuntimeState.cs`
  - Durable state payload interface for built-in module runtime state.
  - Internal project seam only, not documented as a third-party API.

- `Source/Runtime/Modules/ShuttleModuleRuntimeStateRecord.cs`
  - Durable pairing of `moduleInstanceID`, `runtimeSystemKey`, and the owned runtime state
    payload.
  - Preserves identity when a payload is missing or cannot be loaded.

- `Source/Runtime/Modules/ShuttleModuleRuntimeStateBucket.cs`
  - Durable per-installed-module runtime record collection.
  - Provides lookup/create helpers and explicit removal by module instance.
  - Prevents duplicate records without deleting orphan runtime identities.

- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`
  - Internal coordinator owned by controller.
  - Reconciles installed modules to built-in runtime systems.
  - Owns tick ordering and read-only launch prevalidation dispatch.
  - Does not mutate `AssemblyState`.
  - Does not call UI, mutation controller, or cargo backend.

- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`
  - Internal hardcoded registry for built-in runtime systems only.
  - Uses explicit registrations keyed by built-in module type/def/runtime key.
  - Must not use reflection or XML class names.

- `Source/Runtime/Modules/IShuttleModuleRuntimeSystem.cs`
  - Internal-only interface used by coordinator.
  - Not documented or exposed as third-party API.
  - Expected methods are limited to reconcile, tick, and read-only launch prevalidation.

- `Source/Runtime/Modules/ModuleRuntimeContext.cs`
  - Narrow context for built-in runtime systems.
  - Contains read-only module identity/profile/runtime timing data and the owning bucket.
  - Must not expose AssemblyState mutation, UI, cargo backend, or mutation controller.

- `Source/Runtime/Modules/LaunchPreValidation/ModuleLaunchPreValidationIssue.cs`
  - Optional small issue/result type for read-only module launch prevalidation.
  - Can also reuse `ProfileBuildIssue` only if that does not blur profile vs runtime ownership.

- `Source/Runtime/Modules/Scanner/ScannerRuntimeState.cs`
  - No-op scanner diagnostic runtime payload.
  - Persists only schema version, last reconcile tick, and last tick.

- `Source/Runtime/Modules/Scanner/ScannerRuntimeSystem.cs`
  - No-op built-in scanner runtime smoke system.
  - Proves install/reconcile/tick wiring without scanner gameplay.

- `Source/Core/ShuttleController.cs`
  - Own coordinator instance.
  - Reconcile module runtime state after profile/assembly changes.
  - Tick coordinator after current runtime state/profile are ready.
  - Pass read-only module prevalidation results into launch input.

- `Source/Commands/ShuttleCommandContext.cs`
  - Add narrow post-assembly-mutation runtime reconcile seam if needed.

- `Source/Commands/ShuttleAssemblyCommandHandler.cs`
  - After successful install/remove, call the controller-owned runtime reconcile seam.
  - Do not mutate runtime buckets directly in command handlers.

- `Source/Launch/ShuttleLaunchRequest.cs`
  - Carry module runtime prevalidation issues or a read-only result object.
  - Do not carry mutable coordinator or runtime systems.

- `Source/Launch/ShuttleLaunchValidator.cs`
  - Treat module runtime prevalidation issues as read-only launch blockers.
  - Do not call runtime systems directly.

- `Source/Launch/ElectricShuttleLaunchService.cs`
  - Preserve transaction ordering.
  - Do not move module runtime mutation into launch service except through already-approved
    durable launch runtime changes.

- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`
  - Remains pure assembly mutation.
  - Does not create, remove, or tick module runtime buckets.

- `Source/CMC_Shuttle_Extension.csproj`
  - Include new runtime files.

- `plans/MODULE_RUNTIME_SYSTEMS_EXECPLAN.md`
  - This plan.

## Milestones

### M1: ModuleRuntimeStateBucket

Goal:
- Add durable per-installed-module runtime bucket storage without adding module-specific top-level
  fields to `ShuttleRuntimeState`.

Actions:
- Add `ModuleRuntimeStateBucket`.
- Add a persisted collection such as `moduleRuntimeBuckets` under `ShuttleRuntimeState`.
- Add lookup helpers keyed by `moduleInstanceID` + `runtimeSystemKey`.
- Store module identity fields needed for diagnostics:
  - module instance ID
  - module defName fallback
  - runtime system key
  - save version
- Add no-op migration hooks.
- Ensure post-load initialization repairs the collection only.
- Do not delete buckets whose installed module is missing.

Verification:
- `rg "ModuleRuntimeState|RuntimeSystemKey" Source/Core Source/Runtime/Modules`
- `rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source`
- Save/load smoke test keeps runtime buckets intact.
- Missing installed module or missing def reports/inerts instead of deleting runtime buckets.

### M2: Built-in runtime registry and coordinator scaffold

Goal:
- Add an internal built-in runtime system dispatch path with no dynamic loading and no public API.

Actions:
- Add `IShuttleModuleRuntimeSystem` as internal.
- Add `BuiltInShuttleModuleRuntimeRegistry` with explicit code registrations only.
- Add `ShuttleModuleRuntimeCoordinator`.
- Coordinator responsibilities:
  - reconcile installed modules to owned runtime systems
  - obtain/create buckets through `ShuttleRuntimeState`
  - tick installed active built-in runtime systems
  - collect read-only launch prevalidation issues
  - keep orphan buckets inert and reportable
- Add a narrow context object that does not expose UI, mutation controller, cargo backend, or
  direct AssemblyState mutation.

Verification:
- `rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source`
- `rg "BuiltInShuttleModuleRuntimeRegistry|ShuttleModuleRuntimeCoordinator|IShuttleModuleRuntimeSystem" Source`
- Review coordinator dependencies for no UI, no cargo backend, no mutation controller.

### M3: Controller / command / launch wiring

Goal:
- Connect runtime coordinator lifecycle to the existing controller, command, and launch seams.

Actions:
- Controller owns the coordinator.
- Controller calls coordinator reconcile after load/bind/profile reconciliation where assembly
  topology may have changed.
- Controller ticks the coordinator after runtime state and profile are ready.
- Command handlers request runtime reconcile through a narrow controller-owned seam after successful
  install/remove.
- Launch input includes read-only module prevalidation issues collected by the controller/coordinator.
- Launch validator consumes those issues without mutating runtime state.
- Launch service remains transaction executor and does not become module runtime owner.

Verification:
- Install/remove still changes only AssemblyState through mutation controller.
- Runtime reconcile follows successful assembly mutation, not failed mutation.
- Launch PreValidate path is read-only.
- Release build passes.

### M4: No-op scanner runtime smoke module

Goal:
- Prove runtime system lifecycle with an inert built-in module runtime.

Actions:
- Register a no-op scanner runtime system for the built-in scanner module type or def.
- The scanner runtime may record only minimal diagnostic/tick data inside its own bucket if needed.
- It must not reveal hidden things, scan maps, affect UI, block launch, mutate assembly, or alter cargo.
- It must safely no-op when scanner module def is missing or the module is removed.

Verification:
- Installing scanner-compatible module materializes/reconciles a bucket.
- Removing scanner-compatible module leaves any orphan bucket inert rather than silently deleting it.
- Save/load keeps the bucket.
- Tick path executes without gameplay effect.
- Launch still behaves the same.

Manual smoke test for this milestone:
- Install scanner module.
- Save/load.
- Confirm runtime bucket contains a scanner record.
- Wait at least 250 ticks.
- Save/load and confirm `lastTick` is preserved.
- Remove scanner module and confirm that module instance's scanner runtime state is cleaned up.
- Confirm no scanner state is created when no scanner module is installed.
- Confirm launch still passes the existing shuttle smoke test.
- Scanner smoke lifecycle logs are disabled in active source to avoid recurring runtime log spam.
  Use state fields or temporary local instrumentation for future smoke verification.

### M5: Review and manual smoke test

Goal:
- Confirm the runtime skeleton is safe before any real runtime module gameplay is added.

Review checklist:
- No `ShuttleProfile` persistence.
- No module runtime truth in AssemblyState.
- No module-specific top-level fields added to `ShuttleRuntimeState`.
- No reflection/dynamic loading.
- No public third-party API.
- No runtime system access to UI, mutation controller, or cargo backend.
- Launch PreValidate is read-only.
- Orphan runtime buckets are preserved and visible for diagnostics.

Manual smoke checklist:
- Spawn shuttle.
- Install a built-in module with no-op runtime registration.
- Save/load.
- Tick for several in-game seconds.
- Remove the module.
- Save/load again.
- Confirm no runtime bucket crash or silent destructive cleanup.
- Launch with no-op runtime present.
- Launch with orphan runtime bucket present.

## Verification

Automated:
- `rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source`
- `rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source`
- `rg "ModuleRuntimeState|RuntimeSystemKey|ShuttleModuleRuntimeCoordinator" Source`
- `rg "IShuttleCargoBackend|ShuttleAssemblyMutationController|Dialog_|IShuttleCommandExecutor" Source/Runtime/Modules`
- `rg "Scribe_.*ModuleRuntimeState|moduleRuntimeBuckets|RuntimeSystemKey" Source/Core Source/Runtime/Modules`
- Build with local RimWorld/Unity/Harmony references if available:
  - `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Manual:
- RimWorld 1.6 + Odyssey + Harmony smoke test:
  - save/load
  - install/remove
  - tick
  - launch
  - launch after orphan bucket scenario

## Progress

- [x] M1: ModuleRuntimeStateBucket
- [x] M2: Built-in runtime registry and coordinator scaffold
- [x] M3: Controller / command / launch wiring
- [x] M4: No-op scanner runtime smoke module
- [ ] M5: Review and manual smoke test

## Surprises & Discoveries

- 2026-04-27: M1 runtime module state files now live under `Source/Runtime/Modules`. No controller tick,
  registry, scanner, shield, weapon, workbench, cargo, or launch behavior was wired in.
- 2026-04-27: M2 adds the internal registry, contexts, base system class, and coordinator scaffold
  under `Source/Runtime/Modules`. It remains unbound from controller tick, command handlers, and
  launch services.
- 2026-04-27: M3 wires the coordinator through controller tick/profile reconcile, assembly command
  install/remove lifecycle, launch validation, launch success notification, and arrival notification.
  No concrete module gameplay was added.
- 2026-04-27: M3 follow-up found that segment removal needs to route installed child modules
  through the same runtime removal guard/cleanup path as direct module removal.
- 2026-04-27: M4 scanner smoke runtime files live under `Source/Runtime/Modules/Scanner`,
  following the current runtime directory layout instead of the older `Source/RuntimeSystems`
  wording in older prompts.
- 2026-04-27: M4 adds only diagnostic scanner runtime state. It does not scan maps, consume
  power, alter launch, touch cargo, or add UI.
- 2026-04-27: Scanner smoke runtime lifecycle logs were disabled after smoke verification because
  repeated scanner tick logging is noisy and can affect normal play performance. The scanner
  runtime still updates its diagnostic state fields.

## Decision Log

- 2026-04-27: This plan targets built-in modules only. It intentionally does not publish a
  third-party runtime module API.
- 2026-04-27: Runtime system registration must be explicit code registration. Reflection,
  assembly loading, XML class-name activation, and `Activator.CreateInstance` are disallowed.
- 2026-04-27: Module runtime state must be bucketed by module/runtime identity. Orphan buckets
  are preserved for diagnostics instead of silently deleted during reconcile.
- 2026-04-27: M1 bumps `ShuttleRuntimeState` schema to version 2. Version 0/1 saves repair the
  new `modules` bucket to an empty collection without modifying existing `power` or `launch`
  save labels.
- 2026-04-27: M1 preserves unknown or orphan module runtime records by keeping
  `moduleInstanceID` and `runtimeSystemKey` even when the payload state cannot be created or
  loaded.
- 2026-04-27: M1 uses `Scribe_Deep` for built-in concrete runtime state payloads. This is
  acceptable while runtime systems remain built-in only, but concrete runtime state class names
  and namespaces are save-affecting and must not be renamed without migration.
- 2026-04-27: M1 keeps runtime bucket/record/state types internal so they do not become a
  promised third-party runtime API by accident.
- 2026-04-27: Renamed `Source/RuntimeSystems` to `Source/Runtime/Modules` as a naming-only
  cleanup so module runtime state sits under the existing runtime layer.
- 2026-04-27: Future coordinator work should call `GetOrCreateState` during reconcile/install
  follow-up, not every tick, so broken factories cannot spam repeated creation warnings.
- 2026-04-27: The built-in runtime registry starts with no registrations. Future built-in systems
  must be registered explicitly in code, not via reflection, XML class names, or external discovery.
- 2026-04-27: The coordinator creates missing module runtime state only during reconcile/install
  notification paths. Tick and launch validation use existing state only; launch validation fails
  closed if an applicable runtime system has no state.
- 2026-04-27: If state creation fails, the coordinator skips reconcile/install/runtime lifecycle
  actions for that module/runtime pair instead of invoking systems with a null state.
- 2026-04-27: Missing runtime state during removal validation is recovery-friendly: removal is
  allowed and the missing state is logged, so corrupted runtime payloads do not trap modules in
  the assembly.
- 2026-04-27: Milestone 3 launch wiring must reconcile module runtime state before launch
  validation. `PreLaunchValidate` remains read-only and must not create missing state itself.
- 2026-04-27: Controller tick order is power profile apply, module runtime reconcile, power tick,
  module runtime tick, grid bridge output, then runtime tick counter advance. Reconcile must stay
  lightweight and idempotent.
- 2026-04-27: Command handlers can access module runtime lifecycle through `ShuttleCommandContext`
  seams, but UI still cannot access `ShuttleRuntimeState` and no concrete `ShuttleController` is
  exposed to command handlers.
- 2026-04-27: Segment removal must collect installed child modules before mutation, run
  `CanRemoveModule` for each, and notify `NotifyModuleRemoved` for each child module only after
  the segment removal succeeds.
- 2026-04-27: Removal notifications receive the post-removal profile. This is intentional for
  cleanup hooks; a future task should add a separate pre-removal hook only if a module genuinely
  needs old-profile data before mutation.
- 2026-04-27: Launch validation calls module runtime `PreLaunchValidate` as the final read-only
  validation gate after destination, cargo, cooldown, quote, and stored-energy checks, but still
  before launch transfer preparation, cargo commit, skyfaller spawn, or stored-energy consumption.
- 2026-04-27: Launch success notification runs after committed cargo is finalized. Notification
  exceptions are logged and cannot turn an already successful launch into a failure.
- 2026-04-27: `ShuttleModuleLaunchContext` still exposes the full launch request for built-in
  systems only. Runtime systems must treat request-held live state references as read-only; a
  future third-party API should replace this with a detached launch snapshot/capability context.
- 2026-04-27: M4 registers `ScannerRuntimeSystem.Instance` explicitly in
  `BuiltInShuttleModuleRuntimeRegistry`. The runtime key is `celetech.scanner`; changes to this
  key or to the concrete `ScannerRuntimeState` type name are save-affecting.
- 2026-04-27: Scanner smoke runtime state persists only `saveVersion`, `lastReconcileTick`, and
  `lastTick`. It is diagnostic scaffolding and not scanner gameplay.
- 2026-04-27: Scanner smoke runtime uses a 250-tick cadence and does not consume stored energy.
- 2026-04-27: Scanner smoke logs are no longer emitted during normal runtime. Future smoke-log
  verification should use a temporary local instrumentation patch instead of keeping recurring
  scanner tick logs in active source.
- 2026-04-27: Module runtime cleanup logs the number of removed runtime records after explicit
  module cleanup, which helps prove `RemoveSegment` child-module cleanup during smoke tests.

## Outcome / Handoff

Current state:
- M1, M2, M3, and M4 are complete. `ShuttleRuntimeState` owns a persisted module runtime bucket,
  the internal built-in registry/coordinator is wired through controller, command, launch, and
  arrival seams, and the scanner runtime smoke system is registered.
- No real scanner, shield, weapon, workbench, cargo, or other concrete module gameplay behavior
  has been added.

Next step:
- Start M5: review the runtime skeleton and run manual save/load/install/remove/tick/launch
  smoke tests.
