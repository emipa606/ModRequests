# Shuttle Habitat Restore Committer Phase 15 ExecPlan

## Goal

Split Habitat living/mixed restore commit logic into a focused committer while
preserving gameplay behavior, occupant record construction, manifest restored
marking, debug note text, and save data.

## Scope

This plan does:

- Add `HabitatRestoreCommitter`.
- Move living and mixed restore plan commit methods into the committer.
- Keep owner wrappers with existing private signatures.

This plan does not:

- Move manifest removal call sites.
- Move joy-only restore.
- Move dev local staging restore.
- Move transaction apply, food allocation, plan building, or rollback helpers.
- Move Scribe fields, XML, defs, translation keys, or save keys.
- Touch controller, UI, weapon, shield, or holder-transfer handlers.

## Progress

- 2026-05-20: Started scan of Habitat restore commit methods, occupant record
  constructors, manifest removal call sites, and current restore wrappers.
- 2026-05-20: Added nested `HabitatRestoreCommitter` for Habitat
  living/mixed restore commit logic.
- 2026-05-20: Moved `CommitHabitatLivingRestorePlan` and
  `CommitHabitatMixedRestorePlan` implementations into the committer while
  keeping owner methods as thin private wrappers.
- 2026-05-20: Added the new committer file to explicit project compile
  includes.

## Verification

- Completed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors.
- Completed: `git diff --check` reported no whitespace errors.
- Completed: Confirmed `manifest.RemoveHabitatLivingEntries` and
  `manifest.RemoveHabitatJoyEntries` remain in the original restore
  orchestration call sites.
- Completed: Confirmed joy-only restore and dev local staging restore entry
  points remain in the original restore file.

## Smoke Checklist

- Living commit order remains sleep entries, then dining entries.
- Living sleep commit adds the same sleep record.
- Living dining commit adds the same dining record.
- Living dining food split `DebugNotes` text is unchanged.
- Living dining food non-split `DebugNotes` text is unchanged.
- Mixed commit order remains sleep entries, dining entries, then joy entries.
- Mixed sleep commit adds the same sleep record.
- Mixed dining commit adds the same dining record.
- Mixed joy commit adds the same joy record.
- `HasRecordFor`, `HasDiningRecordFor`, and `HasJoyRecordFor` duplicate
  checks remain in place.
- Duplicate record guards are unchanged.
- Sleeping, dining, and joy occupant record constructor arguments are
  unchanged.
- Living sleep, living dining pawn, and living dining food `DebugNotes` text is
  unchanged.
- Mixed sleep, mixed dining pawn, mixed dining food, and mixed joy `DebugNotes`
  text is unchanged.
- `TransferPhase = PhaseRestored` assignments remain in commit logic.
- `PhaseRestored` assignments are unchanged.
- Mixed dining food selection still uses `FoodForRestore` first and falls back
  to `FoodAllocation.SourceThing`.
- Mixed dining food fallback is unchanged.
- Manifest removal timing is unchanged.
- Manifest remove call sites are not inside `HabitatRestoreCommitter`.
- No Thing movement occurs in `HabitatRestoreCommitter`.
- No `SplitOff` call occurs in `HabitatRestoreCommitter`.
- No rollback occurs in `HabitatRestoreCommitter`.
- Joy-only restore remains unchanged.
- Dev local staging restore remains unchanged.

## Decision Log

- Keep `manifest.RemoveHabitatLivingEntries` and
  `manifest.RemoveHabitatJoyEntries` at their existing call sites to avoid
  changing restore orchestration timing.
- Use a nested committer inside the existing partial class so private habitat
  occupancy fields remain accessible without widening durable state.

## Outcome

- Phase 15 complete. Habitat living/mixed restore commit logic is isolated in a
  focused committer, while transaction apply, manifest removal, joy-only restore,
  dev local staging restore, and rollback helpers remain in their existing
  locations.
