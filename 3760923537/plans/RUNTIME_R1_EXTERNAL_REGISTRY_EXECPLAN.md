# Runtime R1 External Registry ExecPlan

## Goal

Add the first public runtime-system SDK skeleton for third-party modules without executing
external runtime systems yet.

## Scope

This plan does:

- Add XML binding from module defs to registered external runtime system keys.
- Add public runtime API contracts and placeholder context/info DTOs.
- Add an internal external runtime registry with deterministic key registration.
- Add a runtime-only third-party skeleton sample.

This plan does not:

- Add external runtime state envelopes.
- Add an internal adapter for external runtime systems.
- Connect external systems to `ShuttleModuleRuntimeCoordinator`.
- Change built-in runtime registration, ticking, launch hooks, commands, UI, or controller flow.

## Progress

- 2026-05-13: Started Runtime R1 scope after profile-only SDK commit.
- 2026-05-13: Added `ShuttleRuntimeSystemDefExtension` for `runtimeSystemKey` / `runtimeSystemKeys` XML binding with trim, de-duplication, and stable order.
- 2026-05-13: Added public runtime SDK skeleton under `Source/API/Runtime`, including `ShuttleRuntimeAPI`, `IShuttleExternalModuleRuntimeSystem`, base class, info DTOs, and placeholder contexts.
- 2026-05-13: Added internal external runtime registry under `Source/Runtime/Modules/External` with duplicate first-wins behavior, registration snapshots, and revision tracking.
- 2026-05-13: Added `Samples/ThirdPartyRuntimeSkeleton` with C#, XML, and README sample files.
- 2026-05-13: Added main-source csproj includes for Runtime R1 files. Samples remain outside the main DLL compile.

## Verification

- 2026-05-13: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-13: Static scan found `ExternalShuttleRuntimeRegistry` referenced only by `ShuttleRuntimeAPI` and the external registry files; no coordinator/tick/command/UI execution path calls external runtime systems.
- 2026-05-13: csproj scan confirms `Source/API/Runtime`, `ShuttleRuntimeSystemDefExtension`, and `Runtime/Modules/External` are included, while `Samples/ThirdPartyRuntimeSkeleton` is not included.

## Decision Log

- 2026-05-13: Keep third-party runtime systems in a separate public contract instead of exposing the internal `IShuttleModuleRuntimeSystem`.
- 2026-05-13: Runtime R1 registry is registration-only. Execution, state envelope, internal adapter, and coordinator dispatch are deferred to the next runtime phase.
- 2026-05-13: Public runtime contexts intentionally carry only detached module info and simple placeholder fields. They do not expose `ShuttleController`, `ShuttleRuntimeState`, `AssemblyState`, command dispatch, or mutable live objects.
- 2026-05-13: Registration snapshots are sorted by full runtime key for deterministic inspection. Successful registrations increment `Revision`; duplicate registrations return false without changing `Revision`.

## Outcome

- Runtime R1 registration and XML key-binding skeleton is complete.
- Third-party mods can reference `ShuttleRuntimeAPI` and register `IShuttleExternalModuleRuntimeSystem` implementations.
- Module XML can declare `runtimeSystemKey` or ordered `runtimeSystemKeys`.
- Registered runtime systems are stored in the external registry but are not executed yet.
- Next phase remains: external runtime state envelope, internal adapter, and coordinator dispatch integration.
