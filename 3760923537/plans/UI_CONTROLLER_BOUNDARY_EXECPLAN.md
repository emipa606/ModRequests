# UI_CONTROLLER_BOUNDARY_EXECPLAN

## Purpose / Big Picture

The current UI layer still passes concrete `ShuttleController` instances into several windows.
That gives UI code access to broad and mutable capabilities such as `AssemblyState`,
`CargoRegionConfig`, `EnsureProfile`, `BuildCargoSnapshot`, and `MarkProfileDirty`.

This task narrows that boundary so UI windows can only:

- read through explicit read ports and read models
- mutate through `IShuttleCommandExecutor`

When complete, UI code should no longer be able to accidentally bypass command validation,
mutate durable assembly configuration directly, or trigger host-comp reconciliation from a
read-only draw path.

This plan supports the Phase 2 real shuttle loop by keeping cargo/fuel truth in the real
RimWorld runtime comps while preventing UI from reaching the controller's internal orchestration
surface.

## Scope

This plan will:

- introduce narrow UI read ports such as `IShuttleControlReadPort` and `IShuttleCargoReadPort`
- migrate UI windows away from storing concrete `ShuttleController`
- move UI reads to read models/snapshots returned by read ports
- keep UI writes routed through `IShuttleCommandExecutor`
- split profile reads from host-comp reconciliation so UI reads do not apply bridge side effects
- stop handing live `ShuttleCargoRegionSettings` objects to UI
- hide mutable controller internals after read ports and commands cover existing call sites
- add conservative runtime guards for segment/module removal while cargo is loaded or queued

This plan will not:

- redesign cargo loading
- change the save data schema
- rewrite vanilla transporter or launch integration
- touch anything under `Source/Backup`
- move cargo item truth into `AssemblyState`, `ShuttleProfile`, or a controller-owned list
- introduce a generic third-party command bus or registry

## Architecture Constraints

- UI writes must go through `IShuttleCommandExecutor.Execute(IShuttleCommand command)`.
- UI reads must go through read ports and read models, not concrete controller state.
- UI windows must not store `ShuttleController`.
- Durable `AssemblyState` and `CargoRegionConfig` must not be directly exposed to UI windows.
- `ShuttleProfile` remains derived and non-persistent.
- Runtime cargo truth remains `CompTransporter.innerContainer`; queued load truth remains
  `CompTransporter.leftToLoad`.
- Host-comp reconciliation belongs to controller lifecycle or command execution paths, not
  ordinary UI draw/read paths.
- Bridges remain external adapters. They must not absorb cargo rules, launch rules, or UI logic.
- Keep changes small and reviewable; do not rewrite large UI windows in one pass.
- Use older C# syntax compatible with this .NET Framework 4.7.2 project.

## Current Risky Files

- `Source/UI/Dialog_ShuttleControl.cs`
  - Main control window currently holds `ShuttleController` and uses it for command execution,
    read model construction, and child-window creation.
- `Source/UI/Dialog_ShuttleCargoView.cs`
  - Reads cargo snapshots and live cargo-region settings through the controller.
  - Currently passes controller-derived data into the cargo-region filter window.
- `Source/UI/Dialog_ShuttleCrewBay.cs`
  - Holds `ShuttleController` to build cargo snapshots for crew display.
- `Source/UI/Dialog_ShuttleQueuedLoad.cs`
  - Holds `ShuttleController` for snapshot reads and queued-load commands.
- `Source/UI/Dialog_ShuttleLoadCargo.cs`
  - Holds `ShuttleController` for begin-load and clear-queue commands.
  - Still receives low-level transporter/map/config inputs from the command adapter.
- `Source/UI/ShuttleControlReadModel.cs`
  - Its builder currently accepts `ShuttleController` and reaches through it to profile and
    assembly state.
- `Source/Core/ShuttleController.cs`
  - Exposes broad properties/methods such as `AssemblyState`, `CargoRegionConfig`,
    `EnsureProfile`, `BuildCargoSnapshot`, and `MarkProfileDirty`.
  - `EnsureProfile` currently also applies profile data to host comps.
- `Source/Commands/ShuttleHostCommandAdapter.cs`
  - Opens UI and invokes vanilla transporter/launch backends.
  - Must remain the place for external host side effects, not become a controller replacement.

## Target Architecture

### Write Side

UI windows hold only `IShuttleCommandExecutor` when they need to mutate state or start a host
action.

Example shape:

```csharp
public interface IShuttleCommandExecutor
{
    ShuttleCommandResult Execute(IShuttleCommand command);
}
```

UI submits commands such as:

- `InstallSegmentCommand`
- `RemoveSegmentCommand`
- `InstallModuleCommand`
- `RemoveModuleCommand`
- `OpenLoadCargoCommand`
- `BeginLoadCargoCommand`
- `ClearQueuedLoadCommand`
- `CancelQueuedLoadEntryCommand`
- `UpdateCargoRegionSettingsCommand`
- `BeginLaunchTargetingCommand`

### Read Side

UI windows hold narrow read ports, for example:

```csharp
public interface IShuttleControlReadPort
{
    ShuttleControlReadModel BuildControlReadModel();
}

public interface IShuttleCargoReadPort
{
    ShuttleCargoSnapshot BuildCargoSnapshot();
    IReadOnlyList<ShuttleCargoRegionSettingsReadModel> BuildCargoRegionSettings();
}
```

Read ports return read models or snapshots only. They do not expose live mutable
`AssemblyState`, `ShuttleCargoRegionConfigState`, or `ShuttleCargoRegionSettings`.

### Controller Role

`ShuttleController` remains the orchestrator:

- command dispatch
- validation
- assembly mutation
- profile rebuild
- host-comp reconciliation
- read-model construction through read ports

It should not be passed directly to UI windows.

### Profile and Host Reconciliation

Split profile access into:

- `GetOrBuildProfile`: builds or returns the cached profile without applying host-comp side effects
- `ReconcileProfileToHost`: applies the current profile to host bridges and runtime host comps

UI read ports use read-only profile access. Commands and lifecycle entry points reconcile host
comps when needed.

## Files and Components

Expected new or changed files during implementation:

- `Source/Commands/IShuttleCommandExecutor.cs`
  - Existing write-only command executor boundary.
- `Source/ReadModel/IShuttleControlReadPort.cs` or equivalent location
  - Read port for main control-window projection.
- `Source/ReadModel/IShuttleCargoReadPort.cs` or equivalent location
  - Read port for cargo snapshots and cargo-region read models.
- `Source/UI/ShuttleUIPorts.cs`
  - Transitional location for the first read-port interfaces and the controller-backed adapter.
  - This adapter may still call `ShuttleController` internally until dialog migration and
    side-effect cleanup are complete.
- `Source/ReadModel/ShuttleCargoRegionSettingsReadModel.cs` or equivalent location
  - Immutable UI projection for cargo-region label, pawn filters, item filter summary, and any
    copyable filter data needed by the edit dialog.
- `Source/Core/ShuttleController.cs`
  - Implements read ports.
  - Splits profile read from host-comp reconciliation.
  - Hides broad mutable state once call sites are migrated.
  - Adds conservative removal guards.
- `Source/UI/Dialog_ShuttleControl.cs`
  - Stores command executor and control read port instead of concrete controller.
- `Source/UI/Dialog_ShuttleCargoView.cs`
  - Stores command executor and cargo read port.
  - Stops calling `CargoRegionConfig` directly.
- `Source/UI/Dialog_ShuttleCrewBay.cs`
  - Stores cargo read port only.
- `Source/UI/Dialog_ShuttleQueuedLoad.cs`
  - Stores command executor and cargo read port.
- `Source/UI/Dialog_ShuttleLoadCargo.cs`
  - Stores command executor and a load-cargo read model or read port once candidate loading is
    separated from low-level host inputs.
- `Source/UI/ShuttleControlReadModel.cs`
  - Builder should accept profile/assembly projections or be owned by controller read port; it
    should not require full `ShuttleController`.
- `Source/Commands/ShuttleHostCommandAdapter.cs`
  - May continue opening transitional UI, but should stop handing low-level mutable objects to UI
    once load-cargo read ports exist.

## Milestones

### Milestone 1: Add Read Ports and Small Adapters

Status: in progress / partially complete.

Goal:

- Define the minimal read-port interfaces needed by existing windows.
- Add a small transitional adapter without changing gameplay behavior.
- Do not make `ShuttleController` implement read ports directly in this first patch.

Actions:

- Add `IShuttleControlReadPort`.
- Add `IShuttleCargoReadPort`.
- Add `ShuttleControllerUIPort` as a controller-backed adapter.
- Defer `ShuttleCargoRegionSettingsReadModel` until Milestone 4.
- Defer controller read-port implementation until existing dialog call sites are ready to
  migrate.

Verification:

- Project builds.
- No save data schema changes.
- No change to cargo truth or launch truth.
- Existing dialog constructors and fields are unchanged.

### Milestone 2: Migrate Dialogs Away From ShuttleController Fields

Goal:

- UI windows no longer store concrete `ShuttleController`.

Actions:

- Migrate `Dialog_ShuttleCrewBay` to `IShuttleCargoReadPort`.
- Migrate `Dialog_ShuttleQueuedLoad` to `IShuttleCargoReadPort` plus
  `IShuttleCommandExecutor`.
- Migrate `Dialog_ShuttleCargoView` to `IShuttleCargoReadPort` plus
  `IShuttleCommandExecutor`.
- Migrate `Dialog_ShuttleControl` to `IShuttleControlReadPort` plus
  `IShuttleCommandExecutor`.
- Leave `Dialog_ShuttleLoadCargo` for a later milestone if it still requires low-level
  transporter inputs.

Verification:

- `rg "private readonly ShuttleController controller" Source/UI` returns no matches.
- UI windows still open and submit existing commands.
- Project builds.

### Milestone 3: Split Profile Read From Host-Comp Reconciliation

Goal:

- UI read paths do not mutate host comps.

Actions:

- Split `EnsureProfile` into a read-only `GetOrBuildProfile` path and a reconciliation path.
- Route bridge application through command success paths and lifecycle paths.
- Ensure read ports use the read-only profile path.

Verification:

- Reading a UI model does not call `TransporterBridge.ApplyProfile`.
- Reading a UI model does not call `LaunchBridge.ApplyProfile`.
- Existing command paths reconcile host comps before opening vanilla load/launch flows where
  needed.
- Project builds.

### Milestone 4: Stop Handing Live ShuttleCargoRegionSettings to UI

Goal:

- UI sees cargo-region read models, not live durable settings.

Actions:

- Replace UI access to `ShuttleCargoRegionSettings` with
  `ShuttleCargoRegionSettingsReadModel`.
- Ensure `Dialog_ShuttleCargoRegionFilter` edits a local copy and writes back only through
  `UpdateCargoRegionSettingsCommand`.
- Remove or restrict controller accessors that expose `CargoRegionConfig` to UI.
- Ensure region expansion happens in controller/profile synchronization, not UI reads.

Verification:

- `rg "CargoRegionConfig" Source/UI` returns no matches.
- `rg "ShuttleCargoRegionSettings" Source/UI` only finds read-model construction inputs if any,
  not stored live settings in windows.
- Project builds.

### Milestone 5: Hide Mutable Controller Internals

Goal:

- External UI code cannot bypass command/read-port boundaries.

Actions:

- Reduce visibility of `ShuttleController.AssemblyState`, `CargoRegionConfig`,
  `EnsureProfile`, and `MarkProfileDirty` after call sites are migrated.
- Consider making `ShuttleAssemblyMutationController` and `ShuttleAssemblyBootstrapper`
  `internal` if no external public API currently requires them.
- Keep enough test/debug visibility only through read models or explicit diagnostic APIs.

Verification:

- UI code cannot directly access `AssemblyState`.
- UI code cannot directly call `EnsureProfile`.
- Project builds.

### Milestone 6: Add Conservative Runtime Guard for Segment/Module Removal

Goal:

- Prevent assembly removal from invalidating loaded or queued cargo.

Actions:

- In controller remove-command handlers, check real transporter state before removing
  cargo-affecting or mass-affecting segments/modules.
- First conservative rule: block segment/module removal while any cargo is loaded or queued.
- Keep this guard in controller command handling, not in pure assembly mutation logic, because
  the mutation controller should not read vanilla runtime comps.

Verification:

- Segment/module removal is rejected while `CompTransporter.innerContainer` has loaded cargo.
- Segment/module removal is rejected while `CompTransporter.leftToLoad` has queued entries.
- Removal still works when no cargo is loaded or queued and assembly rules allow it.
- Project builds.

## Non-Goals

- Do not redesign cargo loading.
- Do not change save data schema.
- Do not rewrite vanilla transporter integration.
- Do not rewrite vanilla launch integration.
- Do not touch `Source/Backup`.
- Do not create a general command bus or third-party command registry.
- Do not move cargo/fuel runtime truth into `AssemblyState`, `ShuttleProfile`, or controller
  fields.
- Do not change world travel, skyfaller restore, or launch backend behavior in this plan.

## Acceptance Criteria

The whole plan is complete only when:

- No UI `Window` class has `private readonly ShuttleController controller`.
- UI windows can execute commands but cannot access `AssemblyState` directly.
- UI windows read profile/cargo/control state through read ports and read models.
- Durable `CargoRegionConfig` is not directly exposed to UI windows.
- Read paths do not apply profile side effects to host comps.
- Segment/module removal is blocked while cargo is loaded or queued.
- `ShuttleProfile` remains derived and non-persistent.
- Runtime cargo/fuel truth remains in vanilla/RimWorld runtime comps.
- Project builds with `dotnet build Source/CeleTech_Shuttle.csproj`.

## Verification

Run after each implementation milestone:

- `dotnet build Source/CeleTech_Shuttle.csproj`
- `rg "private readonly ShuttleController controller" Source/UI`
- `rg "AssemblyState" Source/UI`
- `rg "CargoRegionConfig" Source/UI`
- `rg "EnsureProfile" Source/UI`
- `rg "ApplyProfileToHostComps" Source/UI`

Manual in-game smoke checks after milestones that affect runtime behavior:

- Open the shuttle control window.
- Open cargo view, crew bay, queued load, and cargo-region filter.
- Load cargo through the custom loading UI.
- Confirm queued load clear/cancel still works.
- Confirm removal is rejected while cargo is loaded or queued.
- Save/load with cargo loaded and verify UI still opens.

## Progress

- [ ] Milestone 1: Add read ports and small adapters.
  - In progress: transitional `Source/UI/ShuttleUIPorts.cs` adapter added; dialog migration,
    controller read-port implementation, and cargo-region read models are still deferred.
  - Milestone 1 added a transitional `ShuttleControllerUIPort`. It intentionally still reads
    through `ShuttleController` internally. `ShuttleCargoRegionSettingsReadModel` is deferred
    to Milestone 4.
- [x] Milestone 2: Migrate dialogs away from `ShuttleController` fields.
  - Completed: `Dialog_ShuttleControl`, `Dialog_ShuttleCargoView`,
    `Dialog_ShuttleCrewBay`, `Dialog_ShuttleQueuedLoad`, and `Dialog_ShuttleLoadCargo`
    no longer store concrete `ShuttleController`.
  - The only UI-side `ShuttleController` field should be the transitional
    `ShuttleControllerUIPort` adapter from Milestone 1.
- [x] Milestone 3: Split profile read from host-comp reconciliation.
  - Completed: `ShuttleController.GetProfileForRead()` now rebuilds/returns the cached profile
    without applying host comps.
  - Completed: `ShuttleController.ReconcileProfileToHost()` owns bridge/host-comp application,
    while `EnsureProfile()` remains a compatibility wrapper for lifecycle/external callers.
  - UI read-model and cargo snapshot paths now use the read-only profile path.
- [x] Milestone 4: Stop handing live `ShuttleCargoRegionSettings` to UI.
  - Completed: `ShuttleCargoRegionSettingsReadModel` carries copied labels, pawn toggles, and a
    copied `ThingFilter` for Cargo View / Cargo Region Filter UI.
  - Completed: `IShuttleCargoReadPort.GetCargoRegionSettings` returns the copied read model.
  - `Dialog_ShuttleLoadCargo` still uses `ShuttleCargoRegionConfigState` for load filtering as a
    separate transitional path; cargo loading was not redesigned in this milestone.
- [x] Milestone 5: Hide mutable controller internals.
  - Completed: `ShuttleController.AssemblyState` and `CargoRegionConfig` are internal
    transitional read surfaces, not public API.
  - Completed: `ShuttleController.MarkProfileDirty` is private because all legitimate callers are
    inside the controller.
  - Completed: durable `ShuttleAssemblyState.CargoRegionConfig` is internal, preserving save data
    while avoiding a public live mutable config accessor.
  - Completed: `ShuttleAssemblyMutationController` and `ShuttleAssemblyBootstrapper` are
    internal so outside callers cannot construct a mutation path that bypasses controller dirtying
    and host reconciliation.
  - Follow-up: `CompModularShuttleCore.Controller`, `ShuttleController.CurrentProfile`,
    profile reconciliation, tick/bind lifecycle hooks, cargo read helpers, and power read helpers
    are no longer public controller surfaces; they are internal/private and remain reachable only
    through the core comp or narrow UI/command ports.
- [x] Milestone 6: Add conservative runtime guard for segment/module removal.
  - Completed: `RemoveSegmentCommand` and `RemoveModuleCommand` now check the real cargo
    snapshot before mutating assembly state.
  - Completed: any loaded transporter stack or queued load assignment blocks segment/module
    removal with a clear failure reason.
  - This is intentionally conservative. A later pass may replace or refine it with
    projected-profile capacity checks once removal safety needs more precision.
- [x] Step 7: Enforce existing def-level compatibility flags.
  - Completed: `ShuttleSegmentBaseDef.isNonRemovable` now blocks segment removal in pure
    assembly mutation logic.
  - Completed: `ShuttleSegmentBaseDef.installableModuleTypes` is parsed into module-type enums
    and enforced during module installation.
  - Empty `installableModuleTypes` remains permissive; unknown entries now produce def config
    errors for this field without starting the broader unknown-type fallback audit.

## Surprises & Discoveries

- `Dialog_ShuttleCargoRegionFilter` already demonstrates the desired command-only write
  boundary by storing `IShuttleCommandExecutor`.
- Other UI windows still hold concrete `ShuttleController`, so the current command boundary is
  incomplete until read ports are added.
- `EnsureProfile` is still side-effecting by design for compatibility, but UI read ports now
  avoid it by using `GetProfileForRead()` through controller-backed read helpers.
- Milestone 1 was started with a transitional adapter instead of direct `ShuttleController`
  read-port implementation, keeping this patch behavior-neutral.
- Milestone 2 can migrate window fields before Milestone 3 because the adapter preserves the
  existing read behavior, including current `EnsureProfile` side effects, behind the read-port
  boundary.
- `ShuttleControlReadModelBuilder` still accepts `ShuttleController` internally as a transitional
  helper, but it now uses the read-only profile path. Removing that concrete dependency remains
  future cleanup after the side-effect split.
- Cargo View and Cargo Region Filter no longer receive live `ShuttleCargoRegionSettings`; the
  read port copies settings and filter allowances into a detached read model.
- No legitimate non-controller caller of `MarkProfileDirty` remains, so it can be private.
- The first removal guard should be coarse-grained: any loaded or queued cargo blocks any
  segment/module removal. This avoids invalidating real transporter state before projected
  profile checks exist.
- Existing segment def flags should be enforced where assembly legality already lives:
  `isNonRemovable` and `installableModuleTypes` belong in assembly mutation checks, not UI.

## Decision Log

- Use narrow interfaces instead of passing concrete `ShuttleController` into UI windows.
- Keep `IShuttleCommandExecutor` as the write boundary.
- Add read ports for read paths rather than expanding `IShuttleCommandExecutor`.
- Defer `ShuttleCargoRegionSettingsReadModel` to Milestone 4 so the first patch does not
  change cargo-region UI behavior or live settings exposure.
- `ShuttleCargoRegionSettingsReadModel` is a copied UI projection. Its `ThingFilter` must stay
  detached from durable `AssemblyState`; writes continue through `UpdateCargoRegionSettingsCommand`.
- Split cached profile reads from host-comp reconciliation so UI drawing cannot refresh
  transporter/launch/refuel bridge state by accident.
- Keep transitional read helpers internal until Milestone 6 and later cleanup can remove direct
  controller-state reads entirely.
- Keep the controller as the orchestrator; do not move orchestration into UI, bridges, or
  `ShuttleHostCommandAdapter`.
- Keep runtime cargo/fuel truth in vanilla runtime comps.
- Implement removal guards in controller command handlers because they need both assembly intent
  and live host/runtime state.
- Keep removal guards out of `ShuttleAssemblyMutationController`; it remains pure assembly
  legality logic and must not read vanilla runtime comps.
- Enforce segment-side module compatibility with `ShuttleModuleTypeCatalog` matching helpers so
  module-side and segment-side install rules compose instead of one silently overriding the other.

## Outcome / Handoff

Current state:

- Milestone 1 has a transitional adapter in place.
- Milestone 2 migrated existing dialog fields away from concrete `ShuttleController`.
- Milestone 3 split read-only profile access from host-comp reconciliation.
- Milestone 4 replaced live cargo-region settings handoff with copied read models for Cargo
  View / Cargo Region Filter.
- Milestone 5 hid mutable controller internals and assembly mutation helpers from public access.
- Milestone 5 follow-up narrowed the remaining public controller surface while preserving the
  Scribe-required controller constructor and `ExposeData()` entry point.
- Milestone 6 blocks segment/module removal while cargo is loaded or queued.
- Step 7 enforces the existing `isNonRemovable` and `installableModuleTypes` def fields.
- Existing cargo loading still receives map/transporter/config inputs during the transition; this
  plan has not redesigned cargo loading.

Next step:

- Follow-up can refine the conservative removal guard into projected-profile validation if the
  gameplay needs partial removal while unaffected cargo remains valid.
