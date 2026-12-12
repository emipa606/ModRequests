# Phase 51 ShuttleControlPrisonCellPage UI Drawer Split ExecPlan

## Goal

Split `ShuttleControlPrisonCellPage` UI layout, drawing, and helper logic into focused PrisonCellPage helpers while preserving gameplay behavior, prison cell runtime/holder/launch transfer behavior, controller/action router APIs, click routing, XML, Defs, and save keys.

## Scope

- Extract header/status/summary drawing.
- Extract prisoner and admission candidate roster drawing.
- Extract operation/action panel drawing.
- Extract shared UI helper/status/tooltip/selection helpers needed by the drawers.
- Keep page-level Draw/DrawBody orchestration and selection fallback timing in `ShuttleControlPrisonCellPage`.

## Progress

- [x] Scanned `ShuttleControlPrisonCellPage`, common UI helpers, prison read models, and action router boundaries.
- [x] Added PrisonCellPage drawer/helper files.
- [x] Wired `ShuttleControlPrisonCellPage` orchestration to the drawers.
- [x] Added project includes.
- [x] Ran `git diff --check`.
- [x] Ran Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- No separate selected prisoner detail drawer was created because the active page has no standalone selected detail panel; selected-target status remains part of the operation action panel.
- The action panel drawer routes through the existing `ShuttleControlV2PrisonCellActionRouter`; no action router API or command implementation changed.
- Selection fallback remains in `ShuttleControlPrisonCellPage` to preserve timing before drawing.
- Runtime/backend, holder occupancy, launch transfer, XML/Def/save keys, and page public/internal API remain unchanged.

## Outcome

- Prison Cell page header, roster, action panel, and shared UI helper logic were extracted.
- `ShuttleControlPrisonCellPage` now retains high-level drawing orchestration, read-model selection fallback, and message panel placement only.
- Verification passed with Release build and `git diff --check`.
