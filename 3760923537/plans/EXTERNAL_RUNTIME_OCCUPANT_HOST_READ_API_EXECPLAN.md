# External Runtime Occupant/Host Read API ExecPlan

## Goal

Expose a clean, read-only External Runtime API for shuttle occupant and host
inspection during development-stage third-party integrations.

## Scope

- Add public occupant/host DTOs, queries, and read-port interfaces.
- Change `ShuttleExternalRuntimeContext` to receive occupant and host read ports
  directly, with null-safe `Supports...` gates.
- Add internal adapters that copy shuttle-held occupant and host data into DTOs.
- Wire the adapters through `ExternalRuntimeContextFactory`.
- Update samples to compile against and demonstrate the new API.

This does not expose holder/controller/runtime internals, add write APIs, or
preserve old runtime context constructor overloads.

## Progress

- 2026-05-17: Started clean development-stage API pass for external runtime
  occupant and host reads.
- 2026-05-17: Added public occupant/host DTOs, query, and read-port interfaces.
- 2026-05-17: Replaced legacy `ShuttleExternalRuntimeContext` constructor
  overloads with one direct constructor that accepts runtime state, bus/energy
  services, occupant read port, and host read port.
- 2026-05-17: Added internal occupant and host read-port adapters and wired
  them through `ExternalRuntimeContextFactory` for map-side runtime contexts.
- 2026-05-17: Updated the runtime skeleton sample to read
  `SupportsOccupantRead`, `SupportsHostRead`, host info, and serviceable
  humanlike occupant count.
- 2026-05-17: Expanded occupant DTOs with read-only `Pawn` references,
  merged-role flags, source merging, serviceability fields, and
  `CanReceiveExternalService` filtering.
- 2026-05-17: Expanded host DTOs with read-only shuttle `Thing`, `Map`,
  occupied cells, and external adjacent cells.
- 2026-05-17: Changed occupant adapter from first-source wins to a per-pawn
  builder dictionary so loaded cargo, Habitat, Medical, Prison, and Mech roles
  can merge on the same pawn.
- 2026-05-17: Added one-shot warning diagnostics for occupant/host read
  exceptions in the public runtime context.

## Verification

- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-17: Compiled `Samples/ThirdPartyRuntimeSkeleton/*.cs` with `csc`
  against `Assemblies/CeleTech_Shuttle.dll`, RimWorld, Unity, and netstandard
  references; temporary validation DLL was removed afterward.
- 2026-05-17: Compiled `Samples/ThirdPartyProfileOnly/*.cs` with `csc` against
  the same public reference set; temporary validation DLL was removed afterward.
- 2026-05-17: Static scan found only one public
  `ShuttleExternalRuntimeContext` constructor and two factory call sites.
- 2026-05-17: Static scan found no `HygieneSupport`, DBH, Dubs, or
  "Waiting for public shuttle occupant API" code in the current workspace.
- 2026-05-17: No Additional Module / DBH project was present in this workspace
  to update or compile.
- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after adding Pawn/Thing/Map/cell read DTOs with 0 warnings and 0
  errors.
- 2026-05-17: Recompiled `Samples/ThirdPartyRuntimeSkeleton/*.cs` and
  `Samples/ThirdPartyProfileOnly/*.cs` with `csc`; temporary validation DLLs
  were removed.
- 2026-05-17: Static scan found no DBH / Dubs / Additional Module source in
  this workspace; only plan text mentions unrelated "hygiene".

## Decision Log

- 2026-05-17: Because the External Runtime API has not had a stable public
  release, this pass may break constructor signatures instead of adding legacy
  shims.
- 2026-05-17: Occupant reads return DTO copies only. No `Pawn`, holder,
  controller, assembly, or runtime state references are exposed.
- 2026-05-17: Null read ports are represented as unsupported features on the
  public context rather than as no-op shim implementations, so third-party code
  can branch on `SupportsOccupantRead` and `SupportsHostRead`.
- 2026-05-17: Host info uses primitive/string fields instead of returning
  `Thing`, `Map`, or `IntVec3`, keeping the public API detached.
- 2026-05-17: Development-stage DBH-style service integrations need real Pawn
  and map references. The public API may expose `Pawn`, shuttle `Thing`, `Map`,
  and cells as read-only integration references while still withholding holders,
  controller, assembly state, runtime state, and any occupant mutation command.
- 2026-05-17: Exact internal/launch-transfer serviceability is deferred.
  `CanReceiveExternalService` currently follows `IsServiceable` until a stable
  transfer-state read contract is worth exposing.

## Outcome

- External runtime systems can now inspect detached shuttle host and occupant
  DTOs from map-side runtime contexts without write access to main-mod occupant
  state.
- DBH-style add-ons can now query serviceable humanlike occupants and receive
  real `Pawn` references plus host `Map` and adjacent exterior cells for their
  own service logic.
