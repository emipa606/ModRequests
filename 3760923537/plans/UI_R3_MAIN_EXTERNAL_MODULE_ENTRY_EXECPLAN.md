# UI R3 Main External Module Entry ExecPlan

## Goal

Show external-runtime modules on the main Shuttle Control page with a core-owned status
badge and a jump path into the External Modules page.

## Scope

This plan does:

- Read external module UI models through `IShuttleExternalModuleUIReadPort`.
- Add a main-page lookup for module instance id to external runtime models.
- Draw a core-owned external status badge/entry on main-page module displays.
- Jump to the External Modules page with the selected module instance and runtime key.

This plan does not:

- Let third-party providers draw on the main page.
- Add main-page enable/disable controls.
- Execute `ShuttleExternalCommand` from the main page.
- Add runtime profiling, arbitrary Rect injection, or independent third-party windows.

## Progress

- 2026-05-14: Started UI R3 main-page external module entry work.
- 2026-05-14: Added a main-page external runtime lookup and passed external module read models from the dialog through the existing read port.
- 2026-05-14: Added core-owned EXT badges to main-page module icon displays and wired badge clicks to select the primary external runtime on the External Modules page.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Main page will show one core-owned external badge per module and default to the primary runtime when a module has multiple external runtimes.

## Outcome

- UI-R3 main-page external module entry is implemented.
- The main page shows only core-owned external status badges and does not draw provider panels or execute external commands.
