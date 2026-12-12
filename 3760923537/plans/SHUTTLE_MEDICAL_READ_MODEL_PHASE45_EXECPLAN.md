# Phase 45 ShuttleMedicalBayReadModelBuilder Helper Split ExecPlan

## Goal

Extract read-only Medical Bay read-model helper logic from `ShuttleMedicalBayReadModelBuilder` without changing gameplay runtime, controller/action router APIs, Scribe fields, ThingOwner persistence, XML, Defs, or save keys.

## Scope

- Move active procedure status projection into a treatment status formatter.
- Move patient snapshot/read DTO construction into a patient snapshot builder.
- Move loaded cargo medicine/resource summary projection into a resource read-model builder.
- Keep top-level Medical Bay read-model orchestration and admission candidate discovery in `ShuttleMedicalBayReadModelBuilder`.

## Progress

- [x] Scanned `ShuttleMedicalBayReadModelBuilder` and Medical Bay DTO/runtime boundaries.
- [x] Add read-model helper classes.
- [x] Wire `ShuttleMedicalBayReadModelBuilder` to helpers.
- [x] Verify project includes.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Admission candidate discovery remains in `ShuttleMedicalBayReadModelBuilder` because it touches map pawns, carried pawns, current held patients, and admission display validation as one cohesive read-model flow.
- Helper extraction is limited to read-only DTO projection and label/status/resource formatting.
- Patient DTO construction, hediff summary projection, mech vitals, and surgery option display models moved to `MedicalBayPatientSnapshotBuilder`.
- Loaded cargo medicine summary and per-patient allowed medicine projection moved to `MedicalBayResourceReadModelBuilder`.
- Active procedure status projection and tooltip construction moved to `MedicalBayTreatmentStatusFormatter`.

## Outcome

- `ShuttleMedicalBayReadModelBuilder` now retains top-level Medical Bay read-model orchestration and admission candidate discovery while delegating patient snapshot, medicine resource, and active procedure read-model projection to focused helpers.
- Gameplay runtime, treatment execution, Scribe fields, ThingOwner persistence, UI drawing, controller/action router APIs, XML, Defs, and save keys were not changed.
