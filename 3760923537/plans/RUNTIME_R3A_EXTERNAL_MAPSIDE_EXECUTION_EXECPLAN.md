# Runtime R3a External Map-Side Execution ExecPlan

## Goal

Connect registered external runtime systems to the real map-side runtime execution path for
Reconcile, CollectPowerDemand, Tick, CanRemove, OnInstalled, OnRemoved, and OnArrived.

## Scope

This plan does:

- Add an internal adapter from public external runtime systems to the internal runtime seam.
- Make the runtime registry composite: built-in systems first, external adapters second.
- Preserve external state through the main-mod-owned envelope and public key-value store.
- Trigger runtime sync when external registry dispatch fingerprint changes.

This plan does not:

- Expose internal runtime interfaces.
- Execute external PreLaunchValidate or OnLaunchSucceeded.
- Add launch snapshot conversion for external modules.
- Expose `ShuttleController`, `ShuttleRuntimeState`, or mutable `AssemblyState` to third parties.
- Add UI or command APIs.

## Progress

- 2026-05-13: Started R3a after R1/R2 runtime SDK scaffolding.
- 2026-05-13: Fixed external state schema semantics so identity defaults do not upgrade loaded schema before migration.
- 2026-05-13: Extended public runtime context with `InternalBusPowered` and `TryConsumeStoredEnergyWd`.
- 2026-05-13: Added module instance config snapshots to internal `ShuttleModuleRuntimeContext`.
- 2026-05-13: Added context-based external module DTO creation and runtime context factory overloads.
- 2026-05-13: Added `ExternalShuttleModuleRuntimeSystemAdapter` for map-side Reconcile, CollectPowerDemand, Tick, CanRemove, OnInstalled, OnRemoved, and OnArrived.
- 2026-05-13: Converted `BuiltInShuttleModuleRuntimeRegistry` to a built-in plus external composite registry while preserving the class name.
- 2026-05-13: Exposed runtime dispatch fingerprint through the coordinator and added controller runtime-sync invalidation when it changes.
- 2026-05-13: R3a closeout verified dispatcher isolation and tightened external `CanRemove` to fail closed when state/context/prepare is unavailable.

## Verification

- 2026-05-13: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-13: Static scan confirmed the external adapter is added through the composite registry, while the adapter keeps launch-record applicability disabled for R3a.
- 2026-05-13: Follow-up build passed with 0 warnings and 0 errors after the `CanRemove` fail-closed closeout.
- 2026-05-13: Static scan confirmed Reconcile, Tick, CollectPowerDemand, OnInstalled, OnRemoved, and OnArrived paths use per-system `TryRunRuntimeAction`; CanRemove remains explicitly fail-closed.

## Decision Log

- 2026-05-13: Use the existing dispatcher paths by making `BuiltInShuttleModuleRuntimeRegistry` a built-in plus external composite registry, leaving dispatchers largely unchanged.
- 2026-05-13: Launch validation and launch-success callbacks remain disabled for external systems until a launch-record DTO conversion is added.
- 2026-05-13: Let existing dispatcher support own guarded logging for Reconcile/Tick/PowerDemand/lifecycle failures. The adapter fail-closes CanRemove directly because the dispatcher expects a reason-bearing boolean result.
- 2026-05-13: External `CollectPowerDemand` receives read-only state and contributes only through the public power-demand context; the adapter copies the accumulated watts into the internal demand sink.
- 2026-05-13: Missing or mismatched external runtime state blocks removal rather than allowing it, because a module with unknown external runtime truth should fail closed.

## Outcome

- R3a map-side execution is connected through the external adapter and composite registry.
- External launch validation and launch-success hooks remain intentionally disconnected for R3b.
