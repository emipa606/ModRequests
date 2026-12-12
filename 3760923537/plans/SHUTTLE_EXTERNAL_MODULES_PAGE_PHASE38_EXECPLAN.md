# Phase 38 External Modules Page Column Drawers ExecPlan

## Goal

Extract selected/current, declared runtime, and installed host column drawing from `ShuttleControlExternalModulesPage` without changing gameplay, controller/read-model/action router APIs, provider panel hosting, command execution, cache/declaration builder behavior, layout, text, or click behavior.

## Scope

- Move selected/current runtime column drawing.
- Move declared runtime column and row drawing.
- Move installed host list and row drawing.
- Preserve callbacks into the page for command execution, panel opening, selection, and segment label lookup.
- Keep main page geometry, provider panel host, command execution, cache wrapper, and selected fallback orchestration in the page.

## Progress

- [x] Scanned current page column methods and helper dependencies.
- [x] Add selected/declaration/installed column drawer files.
- [x] Wire page orchestration to column drawers.
- [x] Verify project includes.
- [x] Run Release build.

## Verification

- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Column drawers call delegates for toggles, panel opening, and selection so command execution and action routing stay in `ShuttleControlExternalModulesPage`.
- Provider panel host stays in the page because it owns third-party provider callback orchestration.
- Column drawers live in `Source/UI/V2/ExternalModulesPage` and remain internal UI helpers; no controller, action router, or gameplay state moved.

## Outcome

- Extracted selected/current runtime column drawing into `ShuttleExternalModulesSelectedColumnDrawer`.
- Extracted declared runtime column and row drawing, including declaration tooltip/status formatting, into `ShuttleExternalModulesDeclarationColumnDrawer`.
- Extracted installed host list and row drawing into `ShuttleExternalModulesInstalledColumnDrawer`.
- Kept main three-column layout, provider panel host, selection fallback, command execution, panel command routing, and cache builder behavior in `ShuttleControlExternalModulesPage`.
- Release build passed with 0 warnings and 0 errors.
