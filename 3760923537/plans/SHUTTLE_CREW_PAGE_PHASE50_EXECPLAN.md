# Phase 50 ShuttleControlCrewPage UI Drawer Split ExecPlan

## Goal

Split `ShuttleControlCrewPage` UI layout/drawing/helper logic into focused CrewPage drawers while preserving gameplay behavior, crew/cargo/medical/prison/habitat runtime behavior, controller/read-model/action router APIs, click/action routing, XML, Defs, and save keys.

## Scope

- Extract crew page header, status cards, and cabin summary row drawing.
- Extract crew roster/group/card drawing.
- Extract Habitat operation action panel drawing.
- Extract page-local UI status formatting helpers where needed.
- Keep crew page data assembly and action routing callbacks in `ShuttleControlCrewPage`.

## Progress

- [x] Scanned `ShuttleControlCrewPage` and UI/common dependencies.
- [x] Identified drawing-only groups and runtime/action boundaries.
- [x] Add CrewPage drawer/helper files.
- [x] Wire `ShuttleControlCrewPage` orchestration to drawers.
- [x] Add project includes.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Crew card/read data assembly remains in `ShuttleControlCrewPage`; this avoids changing read-model semantics and source ordering.
- Action routing methods for removing/ejecting crew remain in `ShuttleControlCrewPage`; drawers invoke them only through existing callbacks/delegates.
- No crew/runtime/backend/service behavior is in scope.
- No selected crew detail panel was extracted because the current Crew page implementation has no separate selected-detail active path.
- `CrewPageData`, `CrewCardModel`, and page-local enums are internal for the CrewPage drawer split; no durable state was moved.

## Outcome

- Added Crew page header, roster list, action panel, and status formatter helpers.
- `ShuttleControlCrewPage` now orchestrates read-model assembly, layout, message drawing, and action routing while delegating pure drawing to helpers.
- XML/Def/save keys, crew/runtime/controller/action router behavior, cargo/medical/prison/habitat runtimes, and click routing were left unchanged.
- Release build and `git diff --check` passed.
