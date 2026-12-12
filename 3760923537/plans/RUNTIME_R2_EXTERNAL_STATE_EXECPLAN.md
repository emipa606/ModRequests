# Runtime R2 External State ExecPlan

## Goal

Add the external runtime state envelope, public key-value state reader/store API,
runtime key binding utility, and detached module info/context factories.

## Scope

This plan does:

- Add public state reader/store interfaces for external runtime systems.
- Add a main-mod-owned `ExternalModuleRuntimeState` envelope.
- Add an internal state-store adapter that serializes primitive values as invariant strings.
- Extend public runtime contexts with writable or read-only state access.
- Add binding/info/context factories for the next adapter phase.

This plan does not:

- Add `ExternalShuttleModuleRuntimeSystemAdapter`.
- Connect external runtime systems to `ShuttleModuleRuntimeCoordinator`.
- Execute external `Tick`, `Reconcile`, `CollectPowerDemand`, launch validation, or lifecycle hooks.
- Expose `IShuttleModuleRuntimeSystem`, `IShuttleModuleRuntimeState`, `ShuttleController`, `ShuttleRuntimeState`, or mutable assembly state.

## Progress

- 2026-05-13: Added public `IShuttleExternalRuntimeStateReader` and `IShuttleExternalRuntimeStateStore`.
- 2026-05-13: Added `NullShuttleExternalRuntimeStateStore`.
- 2026-05-13: Added internal `ExternalModuleRuntimeState` envelope implementing the internal runtime-state interface.
- 2026-05-13: Added `ExternalRuntimeStateStore` for string/int/float/bool key-value access.
- 2026-05-13: Extended public runtime, power-demand, launch-validation, and launch contexts with state access while preserving R1 constructors.
- 2026-05-13: Added `ExternalRuntimeBindingUtility`, `ExternalRuntimeInfoFactory`, and `ExternalRuntimeContextFactory`.
- 2026-05-13: Added R2 source files to the old-style csproj.
- 2026-05-13: Added `ExternalRuntimeStateReader` as a read-only wrapper for power-demand and launch contexts.
- 2026-05-13: Updated `ExternalRuntimeContextFactory` so runtime context receives writable state, while power-demand, launch-validation, and launch contexts receive read-only state.

## Verification

- 2026-05-13: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-13: Static scan found R2 factories and state types only under public API and `Runtime/Modules/External`; no coordinator/tick/command/UI execution path calls external runtime systems.
- 2026-05-13: Follow-up build passed with 0 warnings and 0 errors after adding the read-only state reader.
- 2026-05-13: Static scan confirms `CreateRuntimeContext` uses `ExternalRuntimeStateStore`, while power-demand, launch-validation, and launch contexts use `ExternalRuntimeStateReader`.

## Decision Log

- 2026-05-13: Persist external runtime data only through the main-mod-owned `ExternalModuleRuntimeState` envelope. Third-party runtime classes are not saved.
- 2026-05-13: Store external values as strings with invariant serialization for int/float/bool. The store does not expose its backing dictionary.
- 2026-05-13: Runtime context gets writable state; power-demand, launch-validation, and launch contexts get read-only state.
- 2026-05-13: Use a distinct internal reader wrapper for read-only contexts instead of passing the writable store typed as its reader interface, preventing casts back to `IShuttleExternalRuntimeStateStore`.
- 2026-05-13: Launch DTO creation supports `ShuttleModule` only in R2. Detached launch record mapping is deferred to the adapter/coordinator phase.

## Outcome

- Runtime R2 state and factory scaffolding is complete.
- External runtime systems still only register and bind; they are not executed yet.
- R3 remains: build the internal adapter, map state envelopes to external systems, and connect the composite registry/coordinator dispatch path.
