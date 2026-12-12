# Phase 49 ShuttleControlCargoPage UI Drawer Split ExecPlan

## Goal

Split `ShuttleControlCargoPage` UI layout/drawing/helper logic into focused CargoPage drawers while preserving gameplay behavior, cargo snapshot/cache/runtime behavior, controller/read-model/action router APIs, XML, Defs, save keys, holder occupancy, launch transfer, weapon, shield, and medical runtime behavior.

## Scope

- Extract cargo page header/category summary drawing.
- Extract cargo bay list/card/stack row drawing.
- Extract cargo selected category/stat detail drawing.
- Extract cargo logistics panel drawing.
- Extract cargo action button drawing glue.
- Extract page-local UI formatting helpers where needed.
- Keep `ShuttleControlCargoPage` responsible for read-model cache, draw orchestration, page state, and action/router references.

## Progress

- [x] Scanned `ShuttleControlCargoPage` and existing CargoPage helpers.
- [x] Identified UI-only method groups and cache/runtime boundaries.
- [x] Add focused CargoPage drawer/helper files.
- [x] Wire `ShuttleControlCargoPage` orchestration to drawers.
- [x] Add project includes.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Cargo read-model cache methods remain in `ShuttleControlCargoPage`.
- Cargo backend, snapshot/cache, read-model builder, runtime transfer services, and action router implementations are out of scope.
- UI action drawing may call existing callback/router objects exactly as before; no command implementation is moved.
- `ShuttleCargoPageHeaderDrawer` owns header/category summary drawing.
- `ShuttleCargoBayListDrawer` owns cargo bay card/list/inline stack drawing and keeps bay item scroll/count caches.
- `ShuttleCargoStackDetailDrawer` owns the selected category item-stat panel.
- `ShuttleCargoLogisticsPanelDrawer` owns the logistics status/connection panel.
- `ShuttleCargoActionPanelDrawer` owns header, stack, config, and details button rendering while preserving existing callback/router calls.
- `ShuttleCargoPageStatusFormatter` owns page-local category/status labels, fitted labels, tooltips, and fallback text.

## Outcome

- `ShuttleControlCargoPage` now keeps cargo read-model cache, main draw orchestration, message panel drawing, and cargo UI profiling.
- Header/category summary, bay cards/inline stack rows, logistics panel, selected category stats, action button drawing, and page-local formatting were moved to focused CargoPage helpers.
- Cargo snapshot/cache/runtime behavior, controller/action router APIs, cargo transfer services, refrigerated cargo backend, launch transfer, XML, Defs, and save keys were not changed.
- `git diff --check` passed with CRLF normalization warnings only.
- Release build passed with 0 warnings and 0 errors.
