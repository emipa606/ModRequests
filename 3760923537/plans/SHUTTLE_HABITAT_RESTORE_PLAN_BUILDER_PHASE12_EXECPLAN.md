# Shuttle Habitat Restore Plan Builder Phase 12 ExecPlan

## Goal

Split Habitat launch restore plan construction out of
`CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs` while preserving
gameplay behavior, manifest semantics, failure text, save data, and restore
transaction boundaries.

## Scope

This plan does:

- Add `HabitatRestorePlanBuilder` as a focused plan-builder helper.
- Move Habitat living and mixed restore plan orchestration and entry
  construction into the helper.
- Keep CompShuttleHabitatOccupancy wrappers for existing plan-builder entry
  points.
- Keep dining food source allocation/reservation helpers, apply/commit,
  rollback, recovery, and restore transactions in their existing partials.

This plan does not:

- Move pawns or Things.
- Mutate ThingOwners.
- Execute restore transactions.
- Consume or split dining food.
- Change manifest phase/debug note text.
- Change Scribe fields, XML, defs, translation keys, or save keys.
- Touch controller, UI, weapon, shield, or holder-transfer handlers.

## Progress

- 2026-05-19: Started scan of Habitat restore plan construction, current plan
  models, manifest lookup helpers, and explicit compile includes.
- 2026-05-19: Added nested `HabitatRestorePlanBuilder` and moved living/mixed
  restore plan orchestration plus sleep/dining/joy plan entry construction.
- 2026-05-19: Kept `TryAssignDiningFoodPlanSources`,
  `TryAllocateHabitatMixedDiningFood`, dining food candidate lookup, apply,
  commit, rollback, and transaction code in the original restore partial.
- 2026-05-19: Added explicit compile include for `HabitatRestorePlanBuilder`.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- `git diff --check` completed without whitespace errors.
- Confirmed the new builder does not call `TryAddOrTransfer`, `SplitOff`,
  `Remove`, `Clear`, or other ThingOwner mutation paths.
- Confirmed plan construction wrappers still live on
  `CompShuttleHabitatOccupancy`.
- Phase 12 smoke checklist:
  - Living restore plan builds same sleep entries.
  - Living restore plan builds same dining entries.
  - Living restore plan duplicate `ActivityID` failure unchanged.
  - Living restore plan missing sleep pawn failure unchanged.
  - Living restore plan missing dining pawn failure unchanged.
  - Living restore plan missing dining food failure unchanged.
  - Mixed restore plan builds sleep entries in same order.
  - Mixed restore plan builds dining entries in same order.
  - Mixed restore plan builds joy entries in same order.
  - Mixed restore duplicate `ActivityID` failure unchanged.
  - Mixed restore conflicting live record failure unchanged.
  - Mixed restore food allocation still delegated to original owner methods.
  - No Thing moved during plan build.
  - No ThingOwner contents changed during plan build.
  - Transaction runner still in original restore file.
  - Dining allocator still in original restore file.

## Decision Log

- Keep dining food allocation/source reservation helpers in
  `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs` for this phase
  because Phase 12 explicitly excludes those helpers.
- Implement `HabitatRestorePlanBuilder` as a nested internal static helper so
  private plan models and private owner read helpers do not need access-level
  expansion.
- Widen only the living restore plan DTOs to internal so the owner wrapper can
  call the nested builder without moving plan model ownership.

## Outcome

- Phase 12 completed as a restore plan-builder split. The new builder owns
  living/mixed plan orchestration and entry construction only; restore apply,
  commit, dining food allocation, rollback, recovery, Thing movement, and
  ThingOwner mutation remain in their existing partials.
