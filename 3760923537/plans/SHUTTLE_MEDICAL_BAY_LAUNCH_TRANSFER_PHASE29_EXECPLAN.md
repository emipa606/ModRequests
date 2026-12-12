# Phase 29 MedicalBay Launch Transfer Adapter ExecPlan

## Goal

Move CompShuttleMedicalBayOccupancy MedicalBay patient launch transfer export, restore, and rollback transaction logic into a focused adapter while preserving the existing comp facade and holder transfer APIs.

## Scope

- Extract MedicalBay patient launch export plan building and movement transaction logic.
- Extract MedicalBay patient return/restore plan building and movement transaction logic.
- Extract MedicalBay patient launch rollback helpers.
- Keep CompShuttleMedicalBayOccupancy public/internal method signatures unchanged.
- Keep Scribe fields, ThingOwner persistence, runtime admission/ejection/reconciliation services, and holder transfer handlers unchanged.

## Out Of Scope

- Runtime admission, ejection, reconciliation, ticking, and medical procedure logic.
- Habitat, MechCharger, PrisonCell, UI, Controller, Weapon, Shield, XML, Def, and save key changes.

## Progress

- Added MedicalBayLaunchTransferAdapter.
- Reduced CompShuttleMedicalBayOccupancy.LaunchTransfer.cs to facade wrappers for the existing launch transfer API.
- Added explicit project include for the new adapter file.

## Smoke Checklist

- CanTransferPatientsForLaunch result unchanged.
- Export plan order unchanged.
- Duplicate/invalid patient record failure unchanged.
- Destination empty requirement unchanged.
- Manifest entry fields unchanged.
- exportTick behavior unchanged.
- Destination TryAddOrTransfer order unchanged.
- Export postcondition rollback unchanged.
- entry.TransferPhase and DebugNotes values unchanged.
- movedPawns rollback order unchanged.
- RemoveMedicalBayPatientEntries timing unchanged.
- RemovePatientRecord timing unchanged.
- Restore return plan order unchanged.
- Already-in-MedicalBay behavior unchanged.
- Source owner consistency validation unchanged.
- Slot capacity validation unchanged.
- Patient return record reconstruction unchanged.
- manifest.RemoveMedicalBayPatientEntries timing unchanged.
- failureReason / notice / Log text unchanged.
- Admission/ejection/reconciler runtime services untouched.
- Scribe and ThingOwner persistence untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Kept CompShuttleMedicalBayOccupancy as the facade so holder transfer handlers and service wrappers keep the same call surface.
- Kept GetHolderTransferState on the owner because runtime admission recovery also uses it; no durable state moved.
- Kept launch transfer plan carrier types private inside the adapter because they are transient transaction helpers.

## Outcome

- Phase 29 MedicalBay launch transfer adapter is extracted with CompShuttleMedicalBayOccupancy facade wrappers. Release build passes with 0 warnings and 0 errors.
