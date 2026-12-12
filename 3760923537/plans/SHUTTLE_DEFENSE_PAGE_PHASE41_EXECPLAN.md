# Phase 41 Defense Selected Weapon Command Panel ExecPlan

## Goal

Extract selected weapon info/control panel and weapon menu UI glue from `ShuttleControlDefensePage` without changing gameplay, controller/read-model/action router APIs, weapon runtime/reload/fire-control behavior, shield controls, XML, Defs, or save keys.

## Scope

- Move selected weapon info panel drawing.
- Move selected weapon command area drawing and button carrier.
- Move weapon settings, ammo, fire-control mode, and target-priority menu construction.
- Keep all gameplay-affecting actions routed through the existing `ShuttleControlV2DefenseActionRouter`.
- Keep shield control panel behavior in `ShuttleControlDefensePage`.

## Progress

- [x] Scanned selected weapon panel methods and action router dependencies.
- [x] Add selected weapon command panel helper.
- [x] Wire `ShuttleControlDefensePage` to helper.
- [x] Verify project include.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- The helper may call the existing `ShuttleControlV2DefenseActionRouter` callbacks exactly as the page did; no new command path or controller API is introduced.
- Shield range/recharge controls remain in `ShuttleControlDefensePage` because they are a separate panel and state-preview flow.

## Outcome

- Added `ShuttleDefenseSelectedWeaponCommandPanel` for the selected weapon info card, command area, button carrier, and weapon settings/ammo/fire-control/priority menus.
- `ShuttleControlDefensePage` now delegates selected weapon control drawing to the helper while retaining shield controls, message panel, and high-level page orchestration.
- Release build and whitespace check pass.
