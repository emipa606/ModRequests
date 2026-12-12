# Shuttle Mech Charger Launch Transfer Phase 25 ExecPlan

## Goal

Split MechCharger launch transfer export, restore, and rollback transaction
logic out of `CompShuttleMechChargerOccupancy` while preserving gameplay
behavior, manifest semantics, holder persistence, and the existing
public/internal comp and holder-transfer APIs.

## Scope

This plan does:

- Add `MechChargerLaunchTransferAdapter`.
- Move MechCharger launch export, restore, return-plan, safe-eject, and
  rollback helper implementations behind the adapter.
- Keep `CompShuttleMechChargerOccupancy` public/internal launch transfer methods
  as thin wrappers.
- Keep Scribe fields, `ThingOwner` fields, charging records, and charging
  reservations owned by `CompShuttleMechChargerOccupancy`.

This plan does not:

- Move admission, charging tick, or ejection runtime service logic.
- Change `ShuttleHolderLaunchTransferService` or
  `MechChargerHolderTransferHandler` APIs.
- Touch Habitat, PrisonCell, MedicalBay, UI, Weapon, Controller, XML, defs,
  translation keys, or save keys.

## Progress

- 2026-05-20: Started Phase 25 scan of MechCharger comp launch transfer
  methods, Phase 24 runtime services, handler call sites, and explicit project
  compile includes.
- 2026-05-20: Added `MechChargerLaunchTransferAdapter` and moved launch
  export/restore/rollback transaction helpers behind comp wrappers.
- 2026-05-20: Added the adapter to explicit project compile includes.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.

## Smoke Checklist

- CanTransferChargingMechsForLaunch result unchanged.
- Export plan order unchanged.
- Duplicate/invalid record failure unchanged.
- Module resolve failure unchanged.
- Manifest entry fields unchanged.
- exportTick behavior unchanged.
- Export TryAddOrTransfer failure rollback unchanged.
- Export postcondition failure rollback unchanged.
- Export postcondition check unchanged.
- `MarkManifestFailed` equivalent entry failure phase/debug notes unchanged.
- Moved-pawn rollback order unchanged.
- `RemoveMechChargerEntries` timing unchanged.
- `RemoveChargingRecord` timing unchanged.
- `ReleaseChargingReservation` timing unchanged.
- Rollback launch export behavior unchanged.
- Restore return plan order unchanged.
- Already-in-MechCharger behavior unchanged.
- No module safe eject behavior unchanged.
- Emergency recovery quarantine behavior unchanged.
- `quarantinedAny` behavior unchanged.
- Restore `manifest.RemoveMechChargerEntries` timing unchanged.
- Failure reason / notice text unchanged.
- Log text unchanged.
- Admission runtime service unchanged.
- Tick runtime service unchanged.
- Ejection runtime service unchanged.
- Scribe keys unchanged.
- `ThingOwner` persistence unchanged.

## Decision Log

- Keep the adapter as a nested static class in a separate partial file so it can
  access owner-private state without widening durable fields.
- Leave plan carrier types in the comp source file because they are transient
  helper models and moving them is not needed for the adapter boundary.

## Outcome

- MechCharger launch transfer export, restore, safe-eject, and rollback helper
  implementations now live in `MechChargerLaunchTransferAdapter`. The comp
  keeps its public/internal facade methods, durable state, Scribe fields, and
  `ThingOwner` persistence.
