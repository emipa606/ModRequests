# Phase 40 Defense Page UI Split ExecPlan

## Goal

Split pure layout/drawing/helper logic out of `ShuttleControlDefensePage` without changing gameplay, controller/read-model/action router APIs, click behavior, translation keys, XML, Defs, or save keys.

## Scope

- Extract header/status summary drawing.
- Extract weapon list and weapon overview drawing.
- Extract defense status/color/text helpers used by the page and drawers.
- Keep page orchestration, body geometry, action router calls, shield command handling, selected weapon command handling, and message panel drawing in `ShuttleControlDefensePage`.

## Progress

- [x] Scanned `ShuttleControlDefensePage` method groups and read-model dependencies.
- [x] Add header/weapon/status helper files.
- [x] Wire page orchestration to helpers.
- [x] Verify project includes.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Shield range/recharge controls and selected weapon command/menu logic stay in the page for this phase because they directly invoke `ShuttleControlV2DefenseActionRouter`.
- Weapon list and overview drawing are pure UI/read-model rendering and can move safely.

## Outcome

- Extracted defense page header/status-card/summary-row drawing to `ShuttleDefensePageHeaderDrawer`.
- Extracted weapon brief list, weapon overview, hull strip, weapon hotspot, connector, and legend drawing to `ShuttleDefenseWeaponSectionDrawer`.
- Extracted status colors and label/range formatting to `ShuttleDefenseStatusFormatter`.
- Kept body geometry, shield controls, selected weapon command/menu logic, message panel drawing, and action router calls in `ShuttleControlDefensePage`.
- `git diff --check` passed with only LF/CRLF warnings.
- Release build passed with 0 warnings and 0 errors.
