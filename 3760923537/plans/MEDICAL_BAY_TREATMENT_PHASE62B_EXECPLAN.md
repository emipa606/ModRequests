# Phase 62B - MedicalBayTreatmentService Query/Preflight Extraction

## Scope

- Extract read-only Medical Bay treatment lookup and tend-state helpers.
- Extract non-mutating treatment preflight helpers.
- Preserve `MedicalBayTreatmentService` public/internal call surface.
- Leave job assignment, `TendUtility.DoTend`, medicine mutation, loaded cargo medicine withdrawal, recovery/drop, procedure runtime, surgery, cancellation, XML/Def/save keys, and Languages credits untouched.

## Files Changed

- `Source/Medical/MedicalBayTreatmentQueryService.cs`
- `Source/Medical/MedicalBayTreatmentPreflightService.cs`
- `Source/Medical/MedicalBayTreatmentService.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Assemblies/CeleTech_Shuttle.dll` (Release build output)
- `plans/MEDICAL_BAY_TREATMENT_PHASE62B_EXECPLAN.md`

## Methods Moved

- Query service:
  - occupancy/patient/doctor lookup
  - tend-state read helpers
  - doctor inventory medicine search and medicine matching
  - `CountUntendedTendableHediffs`
  - `PatientNeedsTend`
- Preflight service:
  - shuttle/patient/doctor treatment validation
  - spike doctor validation
  - non-mutating any-allowed-medicine availability check

## Verification

- Passed: `git diff --check`
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- `TryBuildTreatmentContext` remains in `MedicalBayTreatmentService` because it owns treatment reservation release behavior when no tendable hediff remains.
- `TryAssignTendJobByThingID` and `TryAssignTendJob` remain in the main service because they create and enqueue jobs.
- All `TendUtility.DoTend` paths remain in the main service.
- Doctor inventory `SplitOff`, loaded cargo medicine withdrawal, rollback/commit, and recovery/drop remain in their original mutation paths.
- `MedicalBayProcedureService`, surgery services, procedure runtime state/record, and launch/admission/ejection services were not edited.

## Residual Risk

- Low-to-medium: extracted helpers preserve existing branch order and failure text, but treatment behavior should still be verified with Release build and targeted in-game tending paths because the main service now delegates read-only checks.

## Outcome

- Read-only query and non-mutating preflight helpers extracted.
- Release build passed with 0 warnings and 0 errors.
- Mutation/job/executor/recovery/procedure behavior remains in the original services.
