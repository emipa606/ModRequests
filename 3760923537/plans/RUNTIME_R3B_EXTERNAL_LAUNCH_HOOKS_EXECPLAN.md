# Runtime R3b External Launch Hooks ExecPlan

## Goal

Connect registered external runtime systems to launch-side runtime hooks for
`PreLaunchValidate` and `OnLaunchSucceeded`.

## Scope

This plan does:

- Convert detached `ShuttleLaunchModuleRecord` data into public external launch DTOs.
- Reuse XML `runtimeSystemKey` / `runtimeSystemKeys` binding for launch records.
- Dispatch external launch validation as fail-closed.
- Dispatch external launch-success notification as log-and-continue.
- Keep launch external state read-only through `IShuttleExternalRuntimeStateReader`.

This plan does not:

- Add command or UI extension APIs.
- Add launch-side writable state.
- Call external `Initialize` or `Migrate` from launch hooks.
- Expose `ShuttleController`, `ShuttleRuntimeState`, `AssemblyState`, live modules, or internal runtime interfaces.

## Progress

- 2026-05-14: Started R3b from the completed R3a external map-side adapter and composite registry.
- 2026-05-14: Added launch-record DTO conversion for `ShuttleExternalLaunchModuleInfo`.
- 2026-05-14: Added launch-record runtime key binding lookup through `ShuttleRuntimeSystemDefExtension`.
- 2026-05-14: Added read-only external launch context factory overloads.
- 2026-05-14: Connected external adapter `AppliesTo`, `PreLaunchValidate`, and `OnLaunchSucceeded` for launch records.
- 2026-05-14: Preserved built-in missing-state behavior while making missing external launch state fail closed for validation and warning-only for launch success.
- 2026-05-14: Updated the runtime skeleton sample for R3a/R3b behavior.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-14: Static scan confirmed launch contexts still expose `IShuttleExternalRuntimeStateReader` and R3b launch factory paths use `ExternalRuntimeStateReader`, not `ExternalRuntimeStateStore`.

## Decision Log

- 2026-05-14: Launch hooks use `ExternalRuntimeStateReader`, not `ExternalRuntimeStateStore`, so third-party runtime state remains read-only during launch validation and launch-success notification.
- 2026-05-14: Launch hooks do not call external `Initialize` or `Migrate`; state preparation remains a map-side R3a responsibility.
- 2026-05-14: `ShuttleLaunchModuleRecord` currently lacks an instance config snapshot, so external launch DTOs expose an empty read-only `InstanceConfig` until the internal launch snapshot grows that field.
- 2026-05-14: Missing external launch state is routed through the adapter so it can fail closed with the runtime key and module identity; built-in missing-state behavior remains unchanged.

## Outcome

- R3b launch hooks are connected for external runtime systems through the existing launch dispatcher and external adapter.
- Launch validation is fail-closed, launch-success notification is log-and-continue, and launch external state remains read-only.
