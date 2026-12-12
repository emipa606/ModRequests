# Shuttle Prison Cell Launch Transfer Phase 27 ExecPlan

## Goal

Split PrisonCell launch transfer export, restore, and rollback transaction logic
out of `CompShuttlePrisonCellOccupancy` while preserving gameplay behavior,
manifest semantics, holder persistence, and existing comp and holder-transfer
APIs.

## Scope

This plan does:

- Add `PrisonCellLaunchTransferAdapter`.
- Move PrisonCell prisoner launch export, return-plan, restore, and rollback
  helper implementations behind the adapter.
- Keep `CompShuttlePrisonCellOccupancy` public/internal launch transfer methods
  as thin wrappers.
- Keep Scribe fields, `ThingOwner` fields, prisoner records, and holder state
  owned by `CompShuttlePrisonCellOccupancy`.

This plan does not:

- Move runtime admission, ejection, or reconciliation services.
- Change `ShuttleHolderLaunchTransferService` or
  `PrisonCellHolderTransferHandler` APIs.
- Touch Habitat, MechCharger, MedicalBay, UI, Weapon, Controller, XML, defs,
  translation keys, or save keys.

## Progress

- 2026-05-20: Started Phase 27 scan of PrisonCell comp launch transfer methods,
  Phase 26 runtime services, holder-transfer handler calls, and explicit
  project compile includes.
- 2026-05-20: Added `PrisonCellLaunchTransferAdapter` and moved prisoner launch
  export/restore/rollback transaction helpers behind comp wrappers.
- 2026-05-20: Added the adapter to explicit project compile includes.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.

## Smoke Checklist

- CanTransferPrisonersForLaunch result unchanged.
- Export plan order unchanged.
- Duplicate/invalid record failure behavior unchanged.
- Destination empty requirement behavior unchanged.
- Manifest entry fields unchanged.
- exportTick behavior unchanged.
- Destination TryAddOrTransfer order unchanged.
- Export postcondition check unchanged.
- entry.TransferPhase / DebugNotes values unchanged.
- movedPawns rollback order unchanged.
- RemovePrisonCellPrisonerEntries timing unchanged.
- RemovePrisonerRecordByThingID timing unchanged.
- Restore return plan order unchanged.
- Already-in-PrisonCell behavior unchanged.
- Source owner consistency validation unchanged.
- Slot capacity validation unchanged.
- Prisoner return record reconstruction unchanged.
- manifest.RemovePrisonCellPrisonerEntries timing unchanged.
- Failure reason / notice text unchanged.
- Log text unchanged.
- Admission runtime service untouched.
- Ejection runtime service untouched.
- Reconciler runtime service untouched.
- Scribe keys unchanged.
- `ThingOwner` persistence unchanged.

## Decision Log

- Keep the adapter as a nested static class in a separate partial file so it can
  access owner-private state without widening durable fields.
- Leave the transient launch/return plan carrier types in the comp source file
  because moving them is not required for the adapter boundary.

## Outcome

- PrisonCell launch transfer export, restore, return-plan, and rollback helper
  implementations now live in `PrisonCellLaunchTransferAdapter`. The comp keeps
  its public/internal facade methods, runtime services, durable state, Scribe
  fields, and `ThingOwner` persistence.
