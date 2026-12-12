# Shuttle Habitat Restore Rollback Phase 16 ExecPlan

## Goal

Split Habitat restore rollback helpers into a focused rollback service while
preserving gameplay behavior, rollback order, recovery text, failure text,
map/fallbackCell arguments, and manifest/debug-note mutation.

## Scope

This plan does:

- Add `HabitatRestoreRollbackService`.
- Move restore transaction rollback helpers and dining allocation rollback
  helpers into that service.
- Keep existing `CompShuttleHabitatOccupancy` private helper signatures as thin
  wrappers.

This plan does not:

- Move joy-only restore or dev local staging restore.
- Move successful restore transaction apply logic.
- Move restore plan building, dining food allocation, or commit logic.
- Move Scribe fields, XML, defs, translation keys, or save keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of Habitat restore rollback helpers, current
  rollback partial, transaction carrier calls, and dining allocation rollback
  call sites.
- 2026-05-20: Added nested `HabitatRestoreRollbackService` for restore
  transaction rollback, moved joy restore rollback, emergency recovery fallback,
  and dining food allocation rollback helpers.
- 2026-05-20: Replaced the original rollback helper implementations in
  `CompShuttleHabitatOccupancy.LaunchTransfer.Rollback.cs` with thin wrappers
  that preserve existing private method signatures and call sites.
- 2026-05-20: Added the new rollback service file to explicit project compile
  includes.
- 2026-05-20: Widened only transient rollback parameter models
  `DiningFoodRestoreAllocation` and `HabitatJoyRestorePlanEntry` to `internal`
  with comments, so service wrapper methods can compile without exposing durable
  state.

## Verification

- Completed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors.
- Completed: `git diff --check` reported no whitespace errors.
- Completed: Confirmed restore plan builder, dining allocator, transaction
  runner, committer, joy-only restore, and dev local staging restore methods
  remain in their existing files and call paths.
- Completed: Confirmed `HabitatRestoreRollbackService` does not contain commit,
  plan build, allocator, successful apply, or manifest remove calls.

## Smoke Checklist

- Living restore transaction rollback order unchanged.
- MovedThings rollback order unchanged.
- MovedThings rollback order remains reverse insertion order.
- PreparedSplitFoods rollback order unchanged.
- PreparedSplitFoods rollback order remains reverse insertion order.
- PreparedMixedSplitFoods rollback order unchanged.
- PreparedMixedSplitFoods rollback order remains reverse insertion order.
- DiningFoodRestoreAllocation rollback order remains unchanged.
- OriginalOwner restore attempts are unchanged.
- `TryRollbackThingToOwnerOrRecovery` behavior is unchanged.
- `TryRollbackThingToOwnerOrRecovery` preferred owner path unchanged.
- Safe eject fallback unchanged.
- Safe eject map/fallbackCell arguments are unchanged.
- Emergency recovery fallback unchanged.
- Recovery reason text is unchanged.
- `failureReason` append behavior is unchanged.
- `failureReason` append behavior unchanged.
- TransferPhase / DebugNotes values unchanged.
- TransferPhase and DebugNotes mutation are unchanged.
- Null transaction behavior is unchanged.
- Destroyed thing behavior is unchanged.
- Rollback helper wrappers preserve original private method signatures.
- Dining split rollback warning text is unchanged.
- DiningFoodRestoreAllocation rollback unchanged.
- Unrestored dining food rollback unchanged.
- Emergency recovery fallback context strings are unchanged.
- No successful restore commit logic moved into rollback service.
- No manifest removal moved into rollback service.
- Export rollback main flows unchanged.
- Joy-only restore remains unchanged.
- Joy-only restore unchanged.
- Dev local staging restore remains unchanged.
- Dev local restore unchanged.
- Production restore success path remains unchanged.
- Production restore success path unchanged.

## Decision Log

- Keep owner helper signatures as wrappers so existing restore transaction,
  restore, and rollback call sites do not change.
- Prefer a nested rollback service to avoid moving ThingOwner or Scribe fields.
- The only access-level adjustment is for transient model types required by
  internal service method signatures; no durable state was widened.

## Outcome

- Phase 16 complete. Habitat restore rollback helpers are isolated in a focused
  rollback service, while public/internal occupancy entry points, successful
  restore flow, joy/dev restore flow, plan building, dining allocation,
  transaction apply, commit logic, and manifest removal timing remain unchanged.
