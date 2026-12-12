# Phase 62E - Doctor Inventory Medicine Mutation Planning

## Scope

- Planning-only seam map for doctor inventory medicine mutation and recovery.
- No code extraction in this phase.
- Do not move `TendUtility.DoTend`, `SplitOff`, recovery/drop, job assignment, loaded cargo withdrawal, or procedure runtime state.

## Files Changed

- `plans/MEDICAL_BAY_TREATMENT_PHASE62E_EXECPLAN.md`

## Methods Reviewed

- `TryTendWithDoctorInventoryMedicine`
- `TryTakeOneDoctorInventoryMedicine`
- `RecoverOrphanedSplitMedicineAfterSuccessfulTend`
- `TryRecoverUnconsumedMedicine`
- inventory medicine spike path in `TryTendContainedPatientWithDoctorInventoryMedicineForSpike`

## Seam Map

- `MedicalBayDoctorInventoryMedicineExecutor` could own the bottom-level `SplitOff(1)` primitive, but this is high risk because failure immediately invokes recovery.
- `MedicalBayMedicineRecoveryService` could own return-to-inventory and drop fallback behavior, but this is critical because it uses `TryAddOrTransfer` and `GenPlace.TryPlaceThing`.
- `MedicalBayTendExecutor` could own `TendUtility.DoTend` and postcondition checks, but it should not be extracted automatically because it mutates live pawn health.

## Do Not Auto-Move

- `TryTendWithDoctorInventoryMedicine`
- `TryTakeOneDoctorInventoryMedicine`
- `TryRecoverUnconsumedMedicine`
- `RecoverOrphanedSplitMedicineAfterSuccessfulTend`
- all `TendUtility.DoTend` calls

## Verification

- Planning-only. No build required for this plan by itself.

## Decision Log

- Doctor inventory medicine is not low risk after Phase 62D. It combines split-stack mutation, vanilla tending, postcondition checks, and rollback/drop recovery.
- Any implementation phase should isolate one primitive at a time and require manual review.

## Residual Risk

- Critical if implemented later: medicine duplication/loss, invalid holder state, and unintended pawn health mutation are the main risks.

## Outcome

- Planning-only seam map recorded.
