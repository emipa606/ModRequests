# Shuttle Habitat Restore Transaction Runner Phase 14 ExecPlan

## Goal

Split Habitat living/mixed restore transaction apply logic into a focused
runner while preserving gameplay behavior, manifest semantics, failure text,
rollback order, food split semantics, and save data.

## Scope

This plan does:

- Add `HabitatRestoreTransactionRunner`.
- Move living/mixed restore plan apply methods into the runner.
- Move dining food preparation and restore Thing movement helpers into the
  runner.
- Keep owner wrappers with existing signatures.

This plan does not:

- Move commit methods.
- Move joy-only restore transaction logic.
- Move dev local staging restore entry points.
- Move rollback helpers.
- Move Scribe fields, XML, defs, translation keys, or save keys.
- Touch controller, UI, weapon, shield, or holder-transfer handlers.

## Progress

- 2026-05-20: Started scan of Habitat restore transaction apply helpers,
  transaction carrier models, `HabitatRestoreTransaction`, and current call
  points.
- 2026-05-20: Added nested `HabitatRestoreTransactionRunner` and moved
  living/mixed restore apply, dining food prepare, mixed dining food prepare,
  and restore Thing move helpers into it.
- 2026-05-20: Kept owner methods as thin wrappers preserving existing private
  signatures used by `HabitatRestoreTransaction`.
- 2026-05-20: Added explicit compile include for
  `HabitatRestoreTransactionRunner`.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- `git diff --check` completed without whitespace errors.
- Confirmed `CommitHabitatLivingRestorePlan` and
  `CommitHabitatMixedRestorePlan` remain in the original restore partial.
- Confirmed joy-only and dev local staging restore entry points remain in the
  original restore partial.
- Confirmed rollback helpers remain in the rollback partial.
- Smoke checklist:
  - Living apply order remains sleep entries first, dining entries second.
  - Living dining apply order remains pawn, prepare food, food.
  - Mixed apply order remains sleep, dining, joy.
  - Rollback invocation order on failure unchanged.
  - Rollback map/fallbackCell arguments unchanged.
  - Food split conditions unchanged.
  - `allowFoodSplits == false` behavior unchanged.
  - `PreparedSplitFoods` / `PreparedMixedSplitFoods` tracking unchanged.
  - `MovedThings` tracking unchanged.
  - `TransferPhase` failure marking unchanged.
  - `LogHabitatRestoreFailure` calls unchanged.
  - `HabitatRestoreTransaction.MarkCompleted` timing unchanged.
  - `failureReason` text unchanged.
  - `DebugNotes` text unchanged.
  - Living restore applies sleep entries before dining entries.
  - Living dining restore moves pawn before food.
  - Living dining restore prepares split food only during apply.
  - Living rollback uses `map`/`fallbackCell`.
  - Mixed restore applies sleep, then dining, then joy.
  - Mixed dining restore prepares split food only during apply.
  - Mixed local staging with `allowFoodSplits == false` still refuses split
    allocation.
  - Mixed rollback preserves legacy `null`/`IntVec3.Invalid` args.
  - `PreparedSplitFoods` tracking unchanged.
  - `PreparedMixedSplitFoods` tracking unchanged.
  - `CommitHabitatLivingRestorePlan` still in original file.
  - `CommitHabitatMixedRestorePlan` still in original file.
  - Joy-only restore unchanged.
  - Dev local restore paths unchanged.

## Decision Log

- Keep commit methods in the original restore partial for a later commit-service
  split.
- Keep `HabitatRestoreTransaction` as the existing transaction coordinator and
  reuse it from the runner.
- Widen only the transient `HabitatLivingRestoreTransaction` carrier and
  `HabitatLivingMovedThing` DTO to internal for the transaction runner; no
  durable state moved.

## Outcome

- Phase 14 completed as a transaction runner split. Living/mixed apply,
  food preparation, and restore Thing movement now live in the runner; commit,
  joy-only restore, dev local staging restore, and rollback remain in their
  original partials.
