# Phase 62D - MedicalBayTreatment Diagnostics Extraction

## Scope

- Extract diagnostics-only formatting from `MedicalBayTreatmentService`.
- Keep all job assignment, `TendUtility.DoTend`, medicine split, loaded cargo medicine withdrawal, rollback/commit, and recovery/drop in their original locations.
- Do not edit XML/Def/save keys or Languages credits.

## Files Changed

- `Source/Medical/MedicalBayTreatmentDiagnostics.cs`
- `Source/Medical/MedicalBayTreatmentService.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Assemblies/CeleTech_Shuttle.dll` (Release build output)
- `plans/MEDICAL_BAY_TREATMENT_PHASE62D_EXECPLAN.md`

## Methods Moved

- `AppendNotice`
- `GetMedicineLabel`
- `BuildLoadedCargoMedicineSpikeTrace`
- `MedicineSpikeTrace` diagnostics carrier

## Verification

- Passed: `git diff --check`
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Diagnostics were extracted into `MedicalBayTreatmentDiagnostics` because they are formatting/trace helpers with no cargo, medicine, job, or pawn-health mutation.
- `MedicineSpikeTrace` was moved as an internal top-level diagnostics carrier with unchanged fields and string output.
- `BuildAnyAllowedMedicineUnavailableReason` stayed in `MedicalBayTreatmentService` because it is tied to the medicine source selection branch and is not just diagnostics.

## Residual Risk

- Low: the change is call indirection and a top-level carrier move only. Text and ordering are intended to remain byte-for-byte equivalent in call behavior.

## Outcome

- Diagnostics-only helper extracted.
- Release build passed with 0 warnings and 0 errors.
- Job assignment, `TendUtility.DoTend`, medicine split, loaded cargo withdrawal, rollback/commit, and recovery/drop remained in original mutation paths.
