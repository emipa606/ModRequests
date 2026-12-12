# P2-C5 MedicalBayPatientRecordService ExecPlan

## Goal

Extract Medical Bay patient record management from `CompShuttleMedicalBayOccupancy.Records.cs` into a small stateless service while preserving holder ownership, Scribe fields, CompTick order, admission/ejection/launch transfer behavior, and existing comp method names.

## Scope

- Add `MedicalBayPatientRecordService`.
- Keep `CompShuttleMedicalBayOccupancy.Records.cs` as wrappers.
- Do not move admission, ejection, reservations, launch transfer, UI, or controller behavior.
- Do not change persisted field names.

## Progress

- [x] Inspected current record methods and partial call sites.
- [x] Added stateless service.
- [x] Converted Records partial to wrappers.
- [x] Release build verification.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Result: 0 warnings, 0 errors.

## Decision Log

- Keep the service stateless and pass `ThingOwner<Thing>`, `List<ShuttleMedicalPatientRecord>`, callbacks, and tick values explicitly.
- Preserve comp private method signatures so other partial files do not change.

## Outcome

Completed. `CompShuttleMedicalBayOccupancy.Records.cs` now keeps the existing comp method surface as wrappers, while `MedicalBayPatientRecordService` owns record reconciliation, invalid cleanup, lookups, counting, and snapshot construction. Scribe fields, ThingOwner ownership, CompTick order, and admission/ejection/launch transfer call names were left unchanged.
