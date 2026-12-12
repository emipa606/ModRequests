# Shuttle Cargo Resource Broker Phase 60E ExecPlan

## Scope

Phase 60E extracts only the bottom-level cargo take primitive executor from
`ShuttleCargoResourceBroker`:

- top-level carrier for taken cargo records;
- primitive take-by-ThingDef logic;
- primitive take-first-matching-Thing logic.

This phase must not move public broker orchestration methods, destination
transfer/deposit orchestration, immediate destroy orchestration,
rollback/recovery methods, public `IShuttleCargoResourceBroker` API, cache
lifecycle ownership, launch/load/unload transaction code, refrigerated launch
transfer code, XML/Def/save keys, or language credit XML.

## Files Changed

- `Source/Cargo/CargoTakeRecord.cs`
- `Source/Cargo/ShuttleCargoResourceTransferExecutor.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/SHUTTLE_CARGO_RESOURCE_BROKER_PHASE60E_EXECPLAN.md`

## Methods Moved

Moved to `ShuttleCargoResourceTransferExecutor`:

- `TryTakeMatchingThings`
- `TryTakeFirstMatchingThing`

Moved to top-level `CargoTakeRecord`:

- source transporter/content/thing carrier previously nested in the broker.

Broker now calls the executor through:

- `transferExecutor.TryTakeMatchingThings(...)`
- `transferExecutor.TryTakeFirstMatchingThing(...)`

## Verification

- Passed: `git diff --check`
  - Git reported existing line-ending warnings for modified working-copy files,
    but no whitespace errors.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings, 0 errors.

## Decision Log

- Executor receives explicit dependencies only: host, query service, and
  inventory invalidation callback.
- Executor does not receive a broker reference.
- Regular cargo remains scanned before refrigerated cargo.
- Owner stack iteration remains reverse-order.
- Regular cargo still calls `Notify_ThingRemoved` after successful take.
- Refrigerated cargo still does not call transporter removal notifications.
- Inventory invalidation is still called immediately after each successful take.
- `CoolingActive` filtering remains unchanged.

## Residual Risk

- Medium risk: the moved methods mutate `ThingOwner` through `Take`.
- Rollback/recovery and public orchestration remain in the broker to avoid
  widening this phase's blast radius.
- Launch/load/unload and refrigerated launch transaction code remains
  untouched.

## Outcome

- Extracted the bottom-level cargo take primitive executor into
  `ShuttleCargoResourceTransferExecutor`.
- Moved `CargoTakeRecord` to a top-level internal carrier.
- Public orchestration, rollback/recovery, deposit orchestration, transfer
  orchestration, and immediate destroy orchestration remain in
  `ShuttleCargoResourceBroker`.
- Public broker API, cache TTL/revision behavior, XML/Def/save keys, language
  credit XML, launch/load/unload transaction code, and refrigerated launch
  transfer code were not changed.
