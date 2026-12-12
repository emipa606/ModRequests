# Shuttle Runtime Profiling Architecture

This note records the current runtime/tick architecture behind the DevMode runtime
system profiling added in task 0. It describes the current behavior only and does
not propose broad refactors.

## Controller Tick Call Chain

The map tick entry point is `CompModularShuttleCore.CompTick`, which ensures the
controller exists and calls `ShuttleController.Tick`.

`ShuttleController.Tick` performs the high-level runtime work in this order:

1. Ensure durable runtime state exists.
2. Read the current `ShuttleProfile`.
3. Tick prisoner runtime behavior.
4. Synchronize runtime/profile and external host state when needed.
5. Build power host status and collect module power demand through
   `ShuttleModuleRuntimeCoordinator.CollectPowerDemand`.
6. Tick the internal shuttle `PowerSystem`.
7. Tick module removal, assembly construction, and shared medical procedure
   runtime systems.
8. Reconcile refrigerated cargo registry state.
9. Build the cargo resource broker and refrigerated cargo transfer service.
10. Tick module runtime systems through `ShuttleModuleRuntimeCoordinator.Tick`.
11. Invalidate load cargo read model and external runtime mass contribution
    caches.
12. Apply runtime power plant output.
13. Notify the runtime state that a tick completed.

The existing controller tick profiler records sections such as total controller
tick, module runtime tick, power demand collection, profile/runtime sync, power
tick, refrigerated cargo registry reconcile, and cargo broker/cold transfer
service.

## Runtime System Tick Call Chain

`ShuttleModuleRuntimeCoordinator.Tick` delegates to
`ShuttleRuntimeTickDispatcher.Tick`.

Runtime systems are discovered through `BuiltInShuttleModuleRuntimeRegistry`.
Built-in systems are registered explicitly by code. External systems are
registered through the runtime API, stored in `ExternalShuttleRuntimeRegistry`,
and exposed through adapter objects that implement the internal
`IShuttleModuleRuntimeSystem` contract.

The dispatcher uses `ShuttleRuntimeTickDispatchPlan` to cache module/system
bindings. Plan construction iterates systems first and modules second. A binding
is included only when:

- the system exists,
- `TickInterval` is positive,
- the module exists and is enabled,
- the system applies to the module,
- existing module runtime state is present.

At tick time, `ShuttleRuntimeDispatchSupport.ShouldTick` applies
`ticksGame % system.TickInterval == 0`. Each binding that actually ticks creates
a fresh `ShuttleModuleRuntimeContext`, then invokes `system.Tick(context)` through
`ShuttleRuntimeDispatchSupport.TryRunRuntimeAction`.

## Cargo Broker Query Paths

`ShuttleCargoResourceBroker.CountAvailable(thingDef)` calls
`GetAvailabilitySnapshot().CountAvailable(thingDef)`.

`GetAvailabilitySnapshot` may rebuild its availability snapshot when the cache is
dirty, missing, stale, or when the availability guard changes. Rebuilding the
availability snapshot calls `GetInventorySnapshot`, then copies ThingDef counts
from the inventory snapshot.

`GetInventorySnapshot` may rebuild by scanning launch transporters and
refrigerated cargo records. During inventory construction, each observed cargo
stack contributes ThingDef counts, defName counts, and a `CargoStackRef` entry.

`ResolveTransporters` is used by availability checks, inventory rebuilds, and
cargo mutation paths. Even a lightweight availability check may resolve
transporters when validating the availability guard.

## Weapon Auto Reload Cargo Query Path

`ShuttleWeaponRuntimeSystem` has a `TickInterval` of 1.

When a weapon cannot fire because it lacks ammo and auto reload is enabled, its
tick can request reload processing. The path is:

`ShuttleWeaponRuntimeSystem.Tick`
-> `ShuttleWeaponReloadService.TryPrepareToFireOrStartReload`
-> `RequestReload`
-> `TryProcessReloadRequest`
-> `CanAutomaticReloadHandle`
-> `CreateAmmoSource`
-> ammo source availability/count checks.

For cargo-backed ammo, those checks route to:

`ShuttleCargoAmmoSource.IsAvailable`
-> `ShuttleCargoResourceBroker.IsAvailable`
-> `ResolveTransporters`

and:

`ShuttleCargoAmmoSource.CountAvailable`
-> `ShuttleCargoResourceBroker.CountAvailable`
-> `GetAvailabilitySnapshot`
-> possibly `GetInventorySnapshot`
-> possibly full cargo stack scanning and `CargoStackRef` creation.

## Auto Worktable Cargo Query Path

`AutoWorkTableRuntimeSystem` has a `TickInterval` of 60.

When it tries to start a production cycle, it first obtains a cargo availability
snapshot from `context.CargoResourceBroker.GetAvailabilitySnapshot`. It then may
obtain the inventory snapshot with `GetInventorySnapshot` so the ingredient
resolver can match recipe requirements against actual cargo stacks.

Production policies such as stock targets can also count target products through
the inventory snapshot. Pending product deposit and cargo access checks may route
through cargo broker availability checks.

## Cargo UI Stack And Button Paths

The V2 control dialog requests cargo UI data through `GetCargoSnapshotForUI`.
The controller builds a `ShuttleCargoSnapshot`, and
`ShuttleCargoPageReadModelBuilder` converts that snapshot into display models.

The main cargo page draws overview bay cards in `ShuttleControlCargoPage`.
Details/Config controls are hover-only on each bay card, and category/stat cards
only register `Widgets.ButtonInvisible` and tooltips while hovered. Main-page
stack rows are a debug/inline path, not the normal overview mode.

The cargo bay detail window `Dialog_ShuttleCargoBayContentsV2` virtualizes visible
stack rows. Rows display cargo and select the clicked stack; they do not draw
per-row transfer/unload buttons. Stack actions live in the fixed bottom action
bar for the selected row. Disabled action buttons draw disabled visual state and
hover tooltip but do not register `Widgets.ButtonInvisible`.

See `Docs/Performance/CargoUI.md` for the current UI performance contract.

## Task 0 Profiling Insertion Point

Task 0 profiles actual module runtime tick work at the closest stable call site:

`ShuttleRuntimeTickDispatcher.Tick`
-> create `ShuttleModuleRuntimeContext`
-> `ShuttleRuntimeDispatchSupport.TryRunRuntimeAction`
-> `system.Tick(context)`.

The profiler records one sample for each actual `system.Tick(context)` dispatch.
Skipped systems, skipped intervals, non-applicable modules, and missing-state
bindings are not counted as samples.

Profiling is gated by `ShuttleDiagnosticGate`. Basic diagnostics do not enable
profilers. Performance summary logs enable throttled summary collection/output;
detailed breakdown logs enable the temporary deep-dive counters. When
performance sampling is disabled, the dispatcher receives no profiling sink and
does not take timestamps, build runtime system keys, or update metric
dictionaries.

See `Docs/Performance/ProfilingAndLogging.md` for the current gate semantics.
