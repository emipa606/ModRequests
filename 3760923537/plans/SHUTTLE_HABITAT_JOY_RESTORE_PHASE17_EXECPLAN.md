# Shuttle Habitat Joy Restore Phase 17 ExecPlan

## Goal

Split Habitat joy-only restore logic into a focused service while preserving
gameplay behavior, failure text, rollback behavior, joy record construction,
manifest cleanup timing, and save data.

## Scope

This plan does:

- Add `HabitatJoyRestoreService`.
- Move `TryRestoreJoyFromLaunchStaging` and
  `TryRestoreDevJoyFromLocalStaging` into that service.
- Keep existing `CompShuttleHabitatOccupancy` internal method signatures as
  thin wrappers.

This plan does not:

- Move living restore.
- Move mixed restore.
- Move dev living or dev mixed local staging restore.
- Move plan builder, dining allocator, transaction runner, committer, rollback
  service, or export rollback main flows.
- Move Scribe fields, XML, defs, translation keys, or save keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of joy-only restore methods, restore transaction
  rollback hooks, rollback service boundaries, and transient joy plan entry
  types.
- 2026-05-20: Added nested `HabitatJoyRestoreService` and moved
  `TryRestoreJoyFromLaunchStaging` plus `TryRestoreDevJoyFromLocalStaging`
  implementations into it.
- 2026-05-20: Kept the original `CompShuttleHabitatOccupancy` internal methods
  as thin wrappers with unchanged signatures.
- 2026-05-20: Added the new service file to explicit project compile includes.
- 2026-05-20: Cleaned now-unused restore file usings after joy-only restore
  extraction.

## Verification

- Completed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors.
- Completed: Confirmed `HabitatJoyRestoreService` contains only joy-only
  restore paths and no living/mixed restore, apply, commit, or export rollback
  main flow.
- Completed: Confirmed owner wrappers preserve the existing internal API.
- Completed: Confirmed rollback still flows through `HabitatRestoreTransaction`
  and the existing Phase 16 rollback service hooks.

## Smoke Checklist

- DevMode check for local staging unchanged.
- Dev joy local restore remains DevMode-only.
- Manifest null/source null checks unchanged.
- Dev joy local restore source-null failure unchanged.
- No joy entries behavior unchanged.
- Duplicate ActivityID behavior unchanged.
- Dev joy local restore duplicate ActivityID failure unchanged.
- Missing pawn / missing JoyKind behavior unchanged.
- Dev joy local restore missing pawn/JoyKind failure unchanged.
- Duplicate pawn behavior unchanged.
- Dev joy local restore duplicate pawn failure unchanged.
- Conflicting record behavior unchanged.
- Dev joy local restore conflicting record failure unchanged.
- Production SourceOwner assignment unchanged.
- Transaction labels remain `JoyLaunch` and `DevJoyLocal`.
- Move loop behavior unchanged.
- `IsHeldThing` skip behavior unchanged.
- Launch restore rollback-to-original-owners unchanged.
- Dev local restore rollback-to-source unchanged.
- Dev joy local restore rollback-to-source behavior unchanged.
- Dev local `source.Count != 0` behavior unchanged.
- Dev joy local restore `source.Count` check unchanged.
- Production joy launch restore no-entry success behavior unchanged.
- Production joy launch restore duplicate ActivityID failure unchanged.
- Production joy launch restore missing pawn/JoyKind failure unchanged.
- Production joy launch restore duplicate pawn failure unchanged.
- Production joy launch restore conflicting record failure unchanged.
- Production joy launch restore rollback-to-original-owners behavior unchanged.
- `ShuttleHabitatJoyOccupantRecord` constructor args unchanged.
- Joy occupant record constructor args unchanged.
- TransferPhase values unchanged.
- DebugNotes text unchanged.
- Joy DebugNotes text unchanged.
- `manifest.RemoveHabitatJoyEntries` timing unchanged.
- `manifest.RemoveHabitatJoyEntries` timing unchanged.
- `transaction.MarkCompleted` timing unchanged.
- `transaction.MarkCompleted` timing unchanged.
- failureReason text unchanged.
- Living restore unchanged.
- Mixed restore unchanged.
- Living/mixed restore untouched.
- Dev living/mixed local staging restore unchanged.
- Dev living/mixed local restore untouched.
- Export rollback main flows unchanged.
- Production living/mixed success paths unchanged.

## Decision Log

- Keep owner entry point signatures as wrappers so public/internal occupancy API
  and holder transfer callers do not change.
- Keep rollback through `HabitatRestoreTransaction`, which already delegates to
  the Phase 16 rollback service.
- No new access-level changes were required; `HabitatJoyRestorePlanEntry` was
  already transient/internal from Phase 16.

## Outcome

- Phase 17 complete. Habitat joy-only restore logic is isolated in
  `HabitatJoyRestoreService`, while living/mixed restore, dev living/mixed
  staging restore, export rollback main flows, transaction runner, committer,
  plan builder, dining allocator, and save data remain unchanged.
