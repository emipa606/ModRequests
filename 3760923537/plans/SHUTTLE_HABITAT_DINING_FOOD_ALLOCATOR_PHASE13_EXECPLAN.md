# Shuttle Habitat Dining Food Allocator Phase 13 ExecPlan

## Goal

Split Habitat restore dining food source allocation, candidate lookup, and
transient reservation-count logic out of the Habitat restore transaction file
without changing gameplay behavior.

## Scope

This plan does:

- Add `HabitatDiningFoodAllocator`.
- Move living/mixed dining food source allocation methods and candidate lookup
  helpers into the allocator.
- Keep restore plan builder, transaction runner, food stack splitting, commits,
  rollback, and recovery in their existing files.
- Keep `CreateHabitatMixedSourceOwnerRef` on the owner because non-food plan
  builder paths also use it.

This plan does not:

- Move pawns or Things.
- Mutate `ThingOwner` contents.
- Split food stacks.
- Execute restore transactions.
- Commit records.
- Roll back moved Things or allocations.
- Change Scribe fields, XML, defs, translation keys, or save keys.

## Progress

- 2026-05-19: Started scan of Habitat restore food allocation helpers,
  candidate search order, reservation-count helpers, and current builder call
  points.
- 2026-05-19: Added nested `HabitatDiningFoodAllocator` and moved dining food
  source assignment, mixed food allocation, candidate lookup, manifest matching,
  and transient reservation-count helpers.
- 2026-05-19: Updated `HabitatRestorePlanBuilder` to call the allocator
  directly for living dining source assignment and mixed dining food allocation.
- 2026-05-19: Added explicit compile include for `HabitatDiningFoodAllocator`.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- `git diff --check` completed without whitespace errors.
- Confirmed `HabitatDiningFoodAllocator` does not call `SplitOff`,
  `TryAddOrTransfer`, commit, rollback, remove, clear, or restore move helpers.
- Confirmed transaction runner, food stack splitting, commits, and rollback
  remain in the original restore/rollback partials.
- Smoke checklist:
  - Candidate search order remains `habitatHeldThings`, `primarySource`,
    `secondarySource`.
  - Ambiguous candidate rejection unchanged.
  - Preferred exact source behavior unchanged.
  - Reserved count increments unchanged.
  - Over-allocation failure condition unchanged.
  - Food manifest matching unchanged.
  - `FoodStackCount` required count behavior unchanged.
  - `WouldRequireSplit` semantics unchanged.
  - `FoodSourceThing` / `FoodSourceOwner` assignment unchanged.
  - `HabitatMixedFoodAllocation` field values unchanged.
  - `failureReason` text unchanged.
  - `LogHabitatRestoreFailure` calls unchanged.
  - No food stack is split during allocation.
  - No Thing is moved during allocation.
  - No `ThingOwner` contents are changed during allocation.
  - Living dining exact food source allocation unchanged.
  - Living dining fallback candidate allocation unchanged.
  - Living dining ambiguous candidate rejection unchanged.
  - Living dining reserved count behavior unchanged.
  - Mixed dining exact food source allocation unchanged.
  - Mixed dining fallback candidate allocation unchanged.
  - Mixed dining over-allocation failure unchanged.
  - Mixed dining `WouldRequireSplit` value unchanged.
  - Mixed dining `SourceStackCountBefore` / `ReservedStackCountBefore`
    unchanged.
  - Candidate search order unchanged: `habitatHeldThings`, `primarySource`,
    `secondarySource`.
  - `preferredThingIDs` behavior unchanged.
  - No `SplitOff` during allocation.
  - No `TryAddOrTransfer` during allocation.
  - Transaction runner still in original restore file.

## Decision Log

- Keep source-owner-ref creation on `CompShuttleHabitatOccupancy` because
  sleep, dining-pawn, and joy restore plan entries still use it outside the
  food allocator.

## Outcome

- Phase 13 completed as a dining food allocator split. Allocation and
  candidate lookup live in the allocator; transaction runner, stack splitting,
  rollback, and record commit remain in their original files.
