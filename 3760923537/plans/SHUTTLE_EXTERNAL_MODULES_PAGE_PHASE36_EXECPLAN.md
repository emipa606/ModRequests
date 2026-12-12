# Phase 36 External Modules Page Split ExecPlan

## Goal

Split `ShuttleControlExternalModulesPage` UI layout/drawing helper logic into focused helper classes without changing gameplay, controller APIs, read-model APIs, action routing, translation text, XML, Defs, or save keys.

## Scope

- Extract pure header/summary drawing.
- Extract reusable external module card primitives.
- Extract external module status/icon/action availability formatting.
- Extract header and provider command button drawing.
- Keep page entry, cache, read-model declaration assembly, provider panel host, command execution, and high-level orchestration in `ShuttleControlExternalModulesPage`.

## Progress

- [x] Scanned `ShuttleControlExternalModulesPage` and supporting V2 common helpers.
- [x] Identified extraction boundary that avoids controller/action router changes.
- [x] Add focused helper/drawer files.
- [x] Wire page to helpers without changing behavior.
- [x] Verify project includes.
- [x] Run Release build.

## Verification

- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Keep provider panel host and command execution in the page because they touch external plugin/provider callbacks and command routing.
- Keep declaration cache/build logic in the page because it is read-model/cache orchestration, not drawing.
- Move only UI helper logic and status formatting to minimize behavior risk.

## Outcome

- Extracted external modules page header/summary drawing to `ShuttleExternalModulesSectionDrawer`.
- Extracted shared card primitives to `ShuttleExternalModuleCardDrawer`.
- Extracted runtime status/icon/action availability formatting to `ShuttleExternalModuleStatusFormatter`.
- Extracted header action button and provider command strip drawing to `ShuttleExternalModuleActionButtonDrawer`.
- Kept command execution, provider panel host, cache/declaration assembly, and high-level page layout orchestration in `ShuttleControlExternalModulesPage`.
- Release build passed with 0 warnings and 0 errors.
