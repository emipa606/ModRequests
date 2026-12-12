# Shuttle Habitat Dev Living Local Restore Phase 18A ExecPlan

## Goal

Split Dev Habitat living local staging restore into a focused service while
preserving gameplay behavior, DevMode gating, failure text, rollback behavior,
local staging allocation behavior, debug note text, and save data.

## Scope

This plan does:

- Add `HabitatDevLivingLocalRestoreService`.
- Move `TryRestoreDevLivingFromLocalStaging` into that service.
- Move local-only sleep, dining pawn, and dining food allocation helpers used by
  the dev living local restore path.
- Keep the existing `CompShuttleHabitatOccupancy` internal method signature as a
  thin wrapper.

This plan does not:

- Move production living restore.
- Move production mixed or joy restore.
- Move dev mixed local staging restore.
- Move plan builder, dining allocator, transaction runner, committer, rollback
  service, or export rollback main flows.
- Move Scribe fields, XML, defs, translation keys, or save keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of dev living local restore, local allocation
  helpers, rollback wrappers, and remaining restore call sites.
- 2026-05-20: Added `HabitatDevLivingLocalRestoreService` and moved
  `TryRestoreDevLivingFromLocalStaging` into it.
- 2026-05-20: Moved the local-only sleep, dining pawn, and dining food
  allocation helpers used by dev living local restore into the new service.
- 2026-05-20: Kept `TryRestoreDevLivingFromLocalStaging` on
  `CompShuttleHabitatOccupancy` as a thin wrapper with the same signature.
- 2026-05-20: Added the new service file to the explicit project compile
  includes.
- 2026-05-20: Confirmed production living/mixed/joy restore, dev mixed local
  restore, and export rollback main flows remain in their existing files.
- 2026-05-20: Phase 18A follow-up added the explicit Habitat cargo using for
  dining food reservation utility references and expanded the smoke checklist.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed migrated helper names are only implemented in
  `HabitatDevLivingLocalRestoreService`; the owner file keeps only the dev
  living local restore wrapper.
- Final verification passed after this plan update with the same build command
  and 0 warnings / 0 errors.
- Final verification passed after the Phase 18A follow-up using/checklist
  update with the same build command and 0 warnings / 0 errors.

## Smoke Checklist

- Dev living local restore remains DevMode-only.
- Dev living local restore source-null failure unchanged.
- Manifest null check unchanged.
- Source null check unchanged.
- No living entries failure unchanged.
- Sleep allocation failure behavior unchanged.
- Sleep restore allocation behavior unchanged.
- Dining food allocation failure behavior unchanged.
- Dining food allocation behavior unchanged.
- Dining pawn allocation failure behavior unchanged.
- Dining pawn allocation behavior unchanged.
- Dining pair ActivityID matching unchanged.
- Exact food allocation behavior unchanged.
- Stack candidate behavior unchanged.
- Local staging food `SplitOff` behavior unchanged.
- `RollbackUnrestoredDiningFoodRestoreAllocations` behavior unchanged.
- `TryReturnThingToHabitatHolder` behavior unchanged.
- Pawn rollback after food restore failure unchanged.
- Pawn moved rollback behavior unchanged.
- `source.Count` check unchanged.
- `source.Count != 0` behavior unchanged.
- Sleeping occupant record constructor args unchanged.
- Dining occupant record constructor args unchanged.
- TransferPhase values unchanged.
- DebugNotes text unchanged.
- failureReason text unchanged.
- Log.Warning text unchanged.
- `manifest.RemoveHabitatLivingEntries` timing unchanged.
- Production living restore unchanged.
- Production mixed restore unchanged.
- Joy restore unchanged.
- Dev mixed local staging restore unchanged.

## Decision Log

- Keep owner entry point signature as a wrapper so public/internal occupancy API
  and holder transfer callers do not change.
- Keep `TryReturnThingToHabitatHolder` on the owner because it is still shared by
  transaction, rollback, and export flows.
- Move the local allocation helpers because they are only used by the dev living
  local restore path after earlier restore service splits.
- No access-level changes were needed; durable state and `ThingOwner` fields stay
  on `CompShuttleHabitatOccupancy`.

## Outcome

- Dev Habitat living local staging restore now lives behind
  `HabitatDevLivingLocalRestoreService`, with the original occupancy method
  preserved as a thin wrapper. Gameplay-sensitive text, local allocation,
  rollback calls, manifest removal timing, and DevMode gating were preserved.
