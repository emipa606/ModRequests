# UI R2a External Runtime Enable Toggle ExecPlan

## Goal

Wire core-owned Enable/Disable controls into the External Modules page. The controls execute
`SetExternalRuntimeEnabledCommand` through the existing command boundary and refresh the UI
after success.

## Scope

This plan does:

- Pass the core command executor into the internal External Modules page only.
- Add Enable/Disable buttons to external runtime cards and the right-side details area.
- Execute `SetExternalRuntimeEnabledCommand` on click.
- Refresh UI caches after successful command execution.

This plan does not:

- Change third-party panel provider API.
- Add command executor or writable state to `ShuttleExternalModulePanelContext`.
- Execute `ShuttleExternalCommand` from panel UI.
- Add provider-owned buttons or an Open Panel button.
- Expose controller/runtime/assembly live state.

## Progress

- 2026-05-14: Started UI R2a after UI R1b read-only panel provider validation.
- 2026-05-14: Passed the core command executor and UI-cache refresh callback into the internal External Modules page.
- 2026-05-14: Added Enable/Disable buttons to external runtime cards and the right-side details area.
- 2026-05-14: Wired button clicks to `SetExternalRuntimeEnabledCommand` with success/reject messages and UI cache refresh on success.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Enable/Disable buttons live only in core-owned External Modules UI surfaces. Third-party providers remain read-only.
- 2026-05-14: Missing runtime, missing state, and invalid state disable the toggle; the UI does not create runtime state for toggle attempts.
- 2026-05-14: The command executor is not passed into `ShuttleExternalModulePanelContext` or provider `DrawPanel`; provider panels remain read-only in UI-R2a.

## Outcome

- UI-R2a external runtime Enable/Disable controls are implemented and validated.
- No third-party provider command executor, writable state, Open Panel button, `ShuttleExternalCommand` execution, or independent window API was added.
