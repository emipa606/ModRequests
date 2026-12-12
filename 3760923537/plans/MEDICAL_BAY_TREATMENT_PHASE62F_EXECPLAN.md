# Phase 62F - Loaded Cargo Medicine Withdrawal Planning

## Scope

- Planning-only seam map for loaded cargo medicine withdrawal, rollback, and commit.
- No code extraction in this phase.
- Do not move cargo `ThingOwner.Take`, transporter notify, rollback/drop, `CommitConsumed`, or treatment execution.

## Files Changed

- `plans/MEDICAL_BAY_TREATMENT_PHASE62F_EXECPLAN.md`

## Methods Reviewed

- `ShuttleLoadedCargoMedicineSupplySource.TryTakeOneLoadedMedicineForPatient`
- `ShuttleLoadedCargoMedicineSupplySource.TryFindBestLoadedMedicineForPatient`
- `LoadedCargoMedicineWithdrawal.CommitConsumed`
- `LoadedCargoMedicineWithdrawal.RollbackOrDrop`
- `LoadedCargoMedicineWithdrawal.TryReturnToCargo`
- `LoadedCargoMedicineWithdrawal.TryReturnToDoctorInventory`
- `LoadedCargoMedicineWithdrawal.TryDropNear`
- loaded cargo medicine paths in `MedicalBayTreatmentService`

## Seam Map

- `MedicalBayLoadedCargoMedicineQueryService` could own read-only loaded medicine enumeration and candidate ranking if this path is revisited.
- `MedicalBayLoadedCargoMedicineWithdrawalService` could own `ThingOwner.Take` and transporter removal notify, but this must be treated as high/critical risk.
- `MedicalBayLoadedCargoMedicineRollbackService` could own `RollbackOrDrop` and return/drop fallbacks, but this should be a separate manual phase.
- The existing `IShuttleMedicalSupplyWithdrawal` handle is a useful boundary and should not be destabilized without tests or manual in-game review.

## Do Not Auto-Move

- `TryTakeOneLoadedMedicineForPatient`
- `LoadedCargoMedicineWithdrawal`
- `CommitConsumed`
- `RollbackOrDrop`
- `TryReturnToCargo`
- `TryReturnToDoctorInventory`
- `TryDropNear`
- all `Notify_ThingRemoved` / `Notify_ThingAdded`

## Verification

- Planning-only. No build required for this plan by itself.

## Decision Log

- Loaded cargo medicine withdrawal is persistence-sensitive because it removes a real `Medicine` from transporter cargo, not an abstract resource count.
- Rollback can return to cargo, return to doctor inventory, or drop near shuttle/doctor; changing this order would change runtime behavior.

## Residual Risk

- Critical if implemented later: medicine loss/duplication, stale transporter cargo notifications, and altered fallback order are the main risks.

## Outcome

- Planning-only seam map recorded.
