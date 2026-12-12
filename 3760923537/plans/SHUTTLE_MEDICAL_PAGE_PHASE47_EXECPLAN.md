# Phase 47 ShuttleControlMedicalPage Treatment Action Panel Split ExecPlan

## Goal

Extract the Medical page treatment/admission action panel UI glue from `ShuttleControlMedicalPage` without changing medical runtime behavior, action router APIs, controller APIs, XML, Defs, save keys, Scribe fields, or ThingOwner persistence.

## Scope

- Move treatment action panel drawing into `ShuttleMedicalTreatmentActionPanel`.
- Move local treatment action button model into the new panel helper.
- Keep action execution routed through existing Medical page action router objects.
- Keep the page responsible for main draw/body orchestration, status panel, message panel, selected patient resolution, and read-model/drawer fields.

## Progress

- [x] Scanned `ShuttleControlMedicalPage` action panel methods and router boundaries.
- [x] Add treatment action panel helper.
- [x] Wire `ShuttleControlMedicalPage` to the helper.
- [x] Verify project include.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- `DrawMedicalBayStatusPanel`, status action buttons, message panel, selected patient resolution, and page orchestration remain in `ShuttleControlMedicalPage`.
- Existing action router objects are passed through; no router API or command behavior is changed.
- Admission dialog opening moved with the treatment action panel because it is part of the same right-side action panel UI glue.
- `GetAdmissionButtonColor` was not migrated because it had no call sites after earlier cleanup.

## Outcome

- `ShuttleControlMedicalPage` now delegates treatment/admission action panel drawing to `ShuttleMedicalTreatmentActionPanel`.
- Button order, labels, tooltip keys, click behavior, and action router calls were kept unchanged.
- Medical runtime, MedicalBayTreatmentService, action router APIs, XML, Defs, and save keys were not changed.
