# Phase 42 Defense Shield Control Panel ExecPlan

## Goal

Extract shield control panel UI and preview/apply glue from `ShuttleControlDefensePage` without changing gameplay, controller/read-model/action router APIs, shield runtime/visual behavior, selected weapon controls, XML, Defs, or save keys.

## Scope

- Move shield status card drawing.
- Move shield range slider/apply/reset preview behavior.
- Move surface shield recharge speed slider/apply/reset preview behavior.
- Keep all apply actions routed through `ShuttleControlV2DefenseActionRouter`.
- Keep `ShuttleControlDefensePage` as main page orchestration.

## Progress

- [x] Scanned shield panel methods and action router dependencies.
- [x] Add shield control panel helper.
- [x] Wire `ShuttleControlDefensePage` to helper.
- [x] Verify project include.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- The helper may call the existing `ShuttleControlV2DefenseActionRouter` shield callbacks exactly as the page did; no new command path or controller API is introduced.
- Selected weapon command panel behavior remains in `ShuttleDefenseSelectedWeaponCommandPanel` and is not modified in this phase.

## Outcome

- Added `ShuttleDefenseShieldControlPanel` for the shield status card, range preview/apply/reset controls, and surface shield recharge speed preview/apply/reset controls.
- `ShuttleControlDefensePage` now delegates shield control drawing to the helper while retaining main page layout, selected weapon command panel delegation, and message/header orchestration.
- Release build and whitespace check pass.
