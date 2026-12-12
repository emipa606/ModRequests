# Shuttle Cargo Resource Broker Phase 60C ExecPlan

## Scope

Phase 60C extracts planner and preflight-only logic from
`ShuttleCargoResourceBroker`:

- requirement normalization, merge, validation, and sorting;
- non-mutating consume/transfer/deposit/query preflight checks;
- non-mutating pending deposit source validation;
- non-mutating pending deposit mass capacity validation.

This phase must not move cargo mutation, executor methods, rollback/recovery
methods, public `IShuttleCargoResourceBroker` API, cache lifecycle ownership,
launch/load/unload transaction code, refrigerated launch transfer code,
medical/prison/habitat direct cargo consumers, XML/Def/save keys, or language
credit XML.

## Files Changed

- `Source/Cargo/ShuttleCargoResourceRequirementPlanner.cs`
- `Source/Cargo/ShuttleCargoResourcePreflightService.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/SHUTTLE_CARGO_RESOURCE_BROKER_PHASE60C_EXECPLAN.md`

## Methods Moved

Moved to `ShuttleCargoResourceRequirementPlanner`:

- `NormalizeRequirements`
- `IndexOfRequirement`
- `CompareRequirementNames`

Moved to `ShuttleCargoResourcePreflightService`:

- `CanConsume`
- `CanConsumeBatch`
- `CanTransfer`
- `CanDeposit`
- `CanQueryAvailableThingDefs`
- `ValidateDepositSource`
- `HasMassCapacityForDeposit`
- `GetOwnerMassKg`

`FailDeposit` remains in the broker because it is part of the broker deposit
failure path and updates the local `depositedCount` out/ref flow.

## Verification

- Passed: `git diff --check`
  - Git reported existing line-ending warnings for modified working-copy files,
    but no whitespace errors.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings, 0 errors.

## Decision Log

- Broker calls helper methods with explicit parameters instead of passing the
  broker itself.
- Requirement sorting continues to use ordinal `ThingDef.defName` fallback
  semantics through `ShuttleCargoResourceMatcher.GetThingDefName`.
- Deposit mass capacity keeps the same `0.0001f` epsilon, same cargo backend
  available mass query, and same failure reason text.
- Cache fields, snapshot TTL/revision timing, source ordering, and
  `CoolingActive` filtering remain outside this phase.
- Mutation/executor/rollback methods remain in `ShuttleCargoResourceBroker`.

## Residual Risk

- Low-medium risk: extracted methods are non-mutating, but they still gate
  high-risk execution paths.
- High-risk executor and rollback code remains in the broker for later manual
  phases.
- Launch/load/unload and refrigerated launch transaction code remains
  untouched.

## Outcome

- Extracted requirement normalization, merge, validation, and sorting into
  `ShuttleCargoResourceRequirementPlanner`.
- Extracted non-mutating consume/transfer/deposit/query preflight checks and
  deposit mass validation into `ShuttleCargoResourcePreflightService`.
- Mutation/executor/rollback methods remain in `ShuttleCargoResourceBroker`.
- Public broker API, cache TTL/revision behavior, XML/Def/save keys, language
  credit XML, launch/load/unload transaction code, refrigerated launch transfer
  code, and medical/prison/habitat direct cargo consumers were not changed.
