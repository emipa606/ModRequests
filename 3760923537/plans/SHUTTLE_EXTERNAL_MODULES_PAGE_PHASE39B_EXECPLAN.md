# Phase 39B External Modules Page Provider Host ExecPlan

## Goal

Extract provider panel host drawing and panel registration resolution from `ShuttleControlExternalModulesPage` without changing gameplay, controller/read-model/action router APIs, command execution, current three-column layout, column drawers, or cache/declaration builder behavior.

## Scope

- Move provider panel host drawing into `ShuttleExternalModuleProviderPanelHost`.
- Move active panel registration resolution into the provider host helper.
- Keep command execution delegated to `ShuttleControlExternalModulesPage`.
- Do not reconnect inactive provider host drawing into the current three-column layout.

## Progress

- [x] Scanned provider panel host and registration dependencies.
- [x] Add provider panel host helper file.
- [x] Remove provider host implementation from page.
- [x] Verify project include.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- The provider host path is currently not called from the three-column layout; this phase moves code ownership only and does not reintroduce that host into the active page layout.
- Command execution remains in `ShuttleControlExternalModulesPage` and is passed as a delegate to preserve action routing behavior.

## Outcome

- Extracted provider panel host drawing into `ShuttleExternalModuleProviderPanelHost`.
- Moved active panel registration resolution into the provider host helper.
- Kept command execution in `ShuttleControlExternalModulesPage` and delegated command strip execution through the existing callback shape.
- Kept current three-column layout, selected/declaration/installed column drawers, and cache builder unchanged.
- `git diff --check` passed with only LF/CRLF warnings.
- Release build passed with 0 warnings and 0 errors.
