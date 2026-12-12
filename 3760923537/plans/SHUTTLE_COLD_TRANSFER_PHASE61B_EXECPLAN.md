# Shuttle Cold Transfer Phase 61B ExecPlan

## Scope

Phase 61B extracts only low-risk helper seams from
`ShuttleCargoColdTransferService`:

- read-only loaded/cold cargo source lookup;
- pure matcher and auto-transfer filter checks;
- non-mutating preflight and capacity validation.

This phase must not move public cold-transfer orchestration, `ThingOwner`
mutation, destination add logic, rollback/recovery, registry reconcile timing,
launch/load/unload transaction code, refrigerated launch transfer code, public
`IShuttleCargoColdTransferService` API, XML/Def/save keys, or language credit
XML.

## Files Changed

- `Source/Cargo/Refrigerated/ShuttleColdTransferQueryService.cs`
- `Source/Cargo/Refrigerated/ShuttleColdTransferMatcher.cs`
- `Source/Cargo/Refrigerated/ShuttleColdTransferPreflightService.cs`
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/SHUTTLE_COLD_TRANSFER_PHASE61B_EXECPLAN.md`

## Methods Moved

Moved to `ShuttleColdTransferQueryService`:

- `ResolveTransporters`
- `GetContents`
- `FindThing`
- `FindMatchingLoadedThing`
- `TryResolveLoadedCargo`
- `TryResolveDeliveredLoadedCargo`
- `TryResolveColdThing`
- `GetNormalCargoMassKg`
- `GetTotalColdCargoMassKg`

Moved to `ShuttleColdTransferMatcher`:

- `MatchesThing`
- `PassesAutoTransferSelection`
- pure basic auto-transfer candidate check

Moved to `ShuttleColdTransferPreflightService`:

- `TryValidateCommonCargoTransferAccess`
- `TryValidateTransferIntoCold`
- `TryValidateLoadRoutingIntoCold`
- `TryValidateTransferOutOfCold`
- `TryValidateMoveIntoCold`
- `TryValidateMoveOutOfCold`
- `TryValidateMoveCount`
- `HasColdCapacity`
- `GetMaxPartialCountForColdCapacity`

## Verification

- Passed: `git diff --check`
  - Git reported existing line-ending warnings for modified working-copy files,
    but no whitespace errors.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings, 0 errors.

## Decision Log

- `TryResolveColdRecord` remains in the main service because it performs
  registry reconciliation.
- `ReconcileRegistry` remains in the main service, preserving public method
  try/finally reconcile timing.
- `TryResolveDepositDestination` remains in the main service because it returns
  a live destination owner directly used by mutation.
- `TryMoveAutoTransferCandidateToCold`, public transfer methods, rollback, and
  recovery remain in the main service.
- Candidate `Consumed` behavior remains in the main service.
- Mutation, notify, and recovery calls remain in the main service.

## Residual Risk

- Low-medium risk: extracted methods are non-mutating, but they still gate
  high-risk transfer paths.
- High-risk executor, rollback/recovery, load-routing, and launch-transfer
  code remains untouched for later manual phases.

## Outcome

- Extracted read-only cold transfer query helpers.
- Extracted pure cold transfer matcher/filter helpers.
- Extracted non-mutating cold transfer preflight/capacity helpers.
- Public cold-transfer orchestration, mutation, notify, rollback/recovery,
  registry reconcile timing, launch transfer code, XML/Def/save keys, and
  language credit XML were not changed.
