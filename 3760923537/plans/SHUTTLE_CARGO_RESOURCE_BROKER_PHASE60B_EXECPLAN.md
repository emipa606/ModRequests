# Shuttle Cargo Resource Broker Phase 60B ExecPlan

## Scope

Phase 60B extracts only the lowest-risk read-only seams from
`ShuttleCargoResourceBroker`:

- pure cargo resource matcher/filter helpers;
- read-only cargo source enumeration and inventory snapshot construction;
- explicit project include entries for the new helper files.

This phase must not move cargo mutation, launch/load/unload transactions,
refrigerated launch transfer transactions, medical/prison/habitat direct cargo
consumers, public `IShuttleCargoResourceBroker` API, XML/Def/save keys, or
language credit XML.

## Files Changed

- `Source/Cargo/ShuttleCargoResourceMatcher.cs`
- `Source/Cargo/ShuttleCargoResourceQueryService.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/SHUTTLE_CARGO_RESOURCE_BROKER_PHASE60B_EXECPLAN.md`

## Methods Moved

Moved to `ShuttleCargoResourceMatcher`:

- `Matches`
- `MatchesAvailableThing`
- `AllowedByFilters`
- `CompareThingDefNames`
- `CompareThingDefCountNames`
- local pure `GetThingDefName` fallback for matcher/query use; the broker
  diagnostic helper with the same behavior remains in the broker.

Moved to `ShuttleCargoResourceQueryService`:

- inventory snapshot construction from regular transporter cargo;
- active refrigerated cargo record enumeration;
- inventory stack aggregation;
- transporter resolution;
- transporter content lookup.

`ShuttleCargoResourceBroker` keeps cache fields, cache invalidation, snapshot
TTL/revision timing, all public interface methods, all mutation/executor paths,
and all rollback/recovery paths.

## Verification

- Passed: `git diff --check`
  - Git reported existing line-ending warnings for modified working-copy files,
    but no whitespace errors.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings, 0 errors.

## Decision Log

- Kept `GetInventorySnapshot`, `InvalidateInventorySnapshot`,
  `ShouldRebuildInventorySnapshot`, `ShouldRebuildAvailabilitySnapshot`, and
  `ComputeAvailabilityGuard` in the broker so cache lifecycle semantics remain
  broker-owned.
- Kept thin broker wrappers for `ResolveTransporters` and `GetContents` so
  existing mutation methods retain their local call shape while their read-only
  implementation lives in the query service.
- Did not move `TryTakeMatchingThings`, `TryTakeFirstMatchingThing`,
  `TryTakeBatchToOwner`, `TryTakeFirstMatchingToOwner`, `TryTransferTo`,
  `TryDepositFrom`, immediate consume/destroy methods, rollback methods, or
  recovery methods.

## Residual Risk

- Low risk for query/matcher extraction: the moved logic is read-only except
  for local snapshot dictionary/list construction.
- High-risk executor and rollback code remains in the broker for later manual
  phases.
- Launch/load/unload and refrigerated launch transaction code remains
  untouched.

## Outcome

- Extracted read-only cargo resource matcher/filter helpers.
- Extracted read-only inventory snapshot construction over regular cargo and
  active refrigerated cargo records.
- Mutation/executor/rollback methods remain in `ShuttleCargoResourceBroker`.
- Public broker API, cache TTL/revision behavior, XML/Def/save keys, language
  credit XML, launch/load/unload transaction code, refrigerated launch transfer
  code, and medical/prison/habitat direct cargo consumers were not changed.
