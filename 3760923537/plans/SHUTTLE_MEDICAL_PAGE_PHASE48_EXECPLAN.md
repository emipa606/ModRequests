# Phase 48 ShuttleControlMedicalPage Status Panel Split ExecPlan

## Goal

Extract the Medical Bay status panel UI/status formatter glue from `ShuttleControlMedicalPage` without changing gameplay, MedicalBayTreatmentService, medical runtime behavior, controller/action router APIs, XML, Defs, save keys, Scribe fields, or ThingOwner persistence.

## Scope

- Move Medical Bay status panel drawing into `ShuttleMedicalBayStatusPanel`.
- Move module, power, bed, medicine, procedure, and notice status text/color/tooltip helpers with the panel.
- Keep action execution routed through existing medical/treatment action routers.
- Keep treatment action panel, page draw orchestration, message panel, selected patient resolution, and read-model/drawer fields unchanged.

## Progress

- [x] Scanned `ShuttleControlMedicalPage` status panel methods and router boundaries.
- [x] Add Medical Bay status panel helper.
- [x] Wire `ShuttleControlMedicalPage` to the helper.
- [x] Verify project include.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- `DrawMessagePanel`, `GetSelectedPatient`, and main page geometry remain in `ShuttleControlMedicalPage`.
- Existing action router objects are passed through; no router API or command behavior is changed.
- Status panel text, color, tooltip, cancel/recover, and eject-all UI glue moved together to `ShuttleMedicalBayStatusPanel`.
- Local page helper methods made unused by the status panel migration were removed from `ShuttleControlMedicalPage`.

## Outcome

- `ShuttleControlMedicalPage` now delegates Medical Bay status panel drawing and status formatting to `ShuttleMedicalBayStatusPanel`.
- Medical runtime, MedicalBayTreatmentService, controller/action router APIs, treatment action panel behavior, XML, Defs, and save keys were not changed.
