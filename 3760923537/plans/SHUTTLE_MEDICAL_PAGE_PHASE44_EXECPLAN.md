# Phase 44 ShuttleControlMedicalPage UI Drawer Split ExecPlan

## Goal

Extract read-only Medical page UI drawing helpers from `ShuttleControlMedicalPage` without changing gameplay, controller/action router APIs, medical treatment runtime, cargo/runtime systems, XML, Defs, or save keys.

## Scope

- Move header/status summary drawing into a header drawer.
- Move patient list/card drawing into a patient list drawer.
- Move selected patient overview/detail drawing into a patient detail drawer.
- Add a UI-only formatter for patient labels, colors, fallback appearance text, severity colors, and text fitting used by the extracted drawers.
- Keep treatment/admission/eject action execution in `ShuttleControlMedicalPage`.

## Progress

- [x] Scanned `ShuttleControlMedicalPage` structure and action/router boundaries.
- [x] Add medical page formatter/drawers.
- [x] Wire `ShuttleControlMedicalPage` to drawers.
- [x] Verify project includes.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Treatment action buttons, admission dialog opening, eject actions, cancel procedure, and status panel action buttons remain in `ShuttleControlMedicalPage` because they route commands through existing action routers.
- The drawer extraction is limited to read-only layout and display logic.
- Header/status summary drawing moved to `ShuttleMedicalPageHeaderDrawer`.
- Patient list/card drawing moved to `ShuttleMedicalPatientListDrawer`.
- Selected patient overview/detail drawing moved to `ShuttleMedicalPatientDetailDrawer`.
- Patient labels, severity colors, fallback text, and text fitting used by the drawers moved to `ShuttleMedicalStatusFormatter`.

## Outcome

- `ShuttleControlMedicalPage` now delegates header, patient list, and patient overview drawing to focused UI drawers while retaining main page orchestration and all command/action routing.
- XML/Def/save keys, controller/action router APIs, medical runtime behavior, Scribe fields, and ThingOwner persistence were not changed.
