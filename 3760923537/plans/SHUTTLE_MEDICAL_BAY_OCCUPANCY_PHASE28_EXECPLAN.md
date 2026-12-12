# Phase 28 MedicalBay Occupancy Runtime Split ExecPlan

## Goal

Split CompShuttleMedicalBayOccupancy runtime admission, ejection, and reconciliation responsibilities into focused services while preserving the existing public/internal facade and gameplay behavior.

## Scope

- Extract runtime patient admission into MedicalBayOccupancyAdmissionService.
- Extract runtime patient ejection/drop handling into MedicalBayOccupancyEjectionService.
- Extract patient record reconciliation wrappers into MedicalBayOccupancyReconciler.
- Keep Scribe fields, ThingOwner persistence, read facade, holder transfer service APIs, and launch transfer transactions unchanged.

## Out Of Scope

- MedicalBay launch export/restore/rollback transaction migration.
- Holder transfer handler changes.
- XML, Def, save key, UI, Controller, Weapon, Shield, Habitat, MechCharger, or PrisonCell changes.

## Progress

- Added focused MedicalBay admission, ejection, and reconciler services.
- Reduced CompShuttleMedicalBayOccupancy admission/ejection/reconcile partials to thin wrappers.
- Added explicit project includes for the new service files.

## Smoke Checklist

- Spawned/test patient admission behavior unchanged.
- Self admission validation and failure reason unchanged.
- Carried admission validation, holder add failure recovery, and failure reason unchanged.
- Admission patient record construction unchanged.
- Admission reservation release timing unchanged.
- Single patient ejection behavior unchanged.
- Eject-all patient iteration and failure aggregation unchanged.
- Safe eject DevMode throttled warning unchanged.
- Destroyed holder content preservation behavior unchanged.
- Patient record reconciliation behavior unchanged.
- Invalid patient record removal behavior unchanged.
- MedicalBay launch export/restore/rollback transaction untouched.
- Scribe fields and ThingOwner persistence untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Kept CompShuttleMedicalBayOccupancy as the facade so existing callers and holder transfer handlers do not change.
- Kept GetEjectCell on the owner because both admission and ejection paths use it as shared placement context.
- Kept launch transfer methods in CompShuttleMedicalBayOccupancy.LaunchTransfer.cs for a future adapter phase.

## Outcome

- Phase 28 runtime admission, ejection, and reconciliation seams are extracted with CompShuttleMedicalBayOccupancy facade wrappers. Release build passes with 0 warnings and 0 errors.
