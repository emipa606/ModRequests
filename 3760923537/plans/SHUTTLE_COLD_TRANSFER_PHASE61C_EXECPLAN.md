# Shuttle Cold Transfer Phase 61C ExecPlan

## Scope

Phase 61C extracts only auto-transfer candidate planning from
`ShuttleCargoColdTransferService`:

- top-level candidate and candidate snapshot carrier types;
- auto-transfer candidate snapshot construction;
- auto-transfer candidate still-available checks;
- auto-transfer candidate selection and move-count planning.

This phase must not move public cold-transfer orchestration, `ThingOwner`
mutation, destination add logic, rollback/recovery, registry reconcile timing,
launch/load/unload transaction code, refrigerated launch transfer code, public
`IShuttleCargoColdTransferService` API, XML/Def/save keys, or language credit
XML.

## Files Changed

- `Source/Cargo/Refrigerated/ColdAutoTransferCandidate.cs`
- `Source/Cargo/Refrigerated/ColdAutoTransferCandidateSnapshot.cs`
- `Source/Cargo/Refrigerated/ShuttleColdAutoTransferPlanner.cs`
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/SHUTTLE_COLD_TRANSFER_PHASE61C_EXECPLAN.md`

## Methods Moved

Moved to `ShuttleColdAutoTransferPlanner`:

- `BuildAutoTransferCandidateSnapshot`
- `TryFindAutoTransferCandidate`
- `IsAutoTransferCandidateStillAvailable`
- `TryGetAutoTransferMoveCount`

Moved to top-level carrier files:

- `ColdAutoTransferCandidate`
- `ColdAutoTransferCandidateSnapshot`

`GetAutoTransferCandidateSnapshot` and the
`cachedAutoTransferCandidateSnapshot` field remain in
`ShuttleCargoColdTransferService` so cache ownership and same-tick behavior are
unchanged.

## Verification

- Passed: `git diff --check`
  - Git reported existing line-ending warnings for modified working-copy files,
    but no whitespace errors.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings, 0 errors.

## Decision Log

- Planner receives explicit dependencies only: query service, preflight service,
  and host.
- Planner does not receive a full cold transfer service reference.
- Planner does not call `ThingOwner.Take`, `TryAdd`, notify methods, rollback,
  recovery, or launch-transfer code.
- Candidate `Consumed` mutation remains exactly where stale candidates were
  marked before, now inside the planner's availability check.
- Main service retains public auto-transfer orchestration and the actual
  movement primitive `TryMoveAutoTransferCandidateToCold`.

## Residual Risk

- Low-medium risk: extracted planner is non-mutating with respect to
  `ThingOwner`, but it still mutates candidate `Consumed` state and gates
  high-risk auto-transfer execution.
- High-risk executor, rollback/recovery, load-routing, and launch-transfer code
  remains untouched for later manual phases.

## Outcome

- Extracted top-level auto-transfer candidate and candidate snapshot carriers.
- Extracted non-`ThingOwner` auto-transfer candidate planning into
  `ShuttleColdAutoTransferPlanner`.
- Main service retains candidate cache ownership, public auto-transfer
  orchestration, movement execution, rollback/recovery, registry reconcile
  timing, launch transfer code, XML/Def/save keys, and language credit XML.
