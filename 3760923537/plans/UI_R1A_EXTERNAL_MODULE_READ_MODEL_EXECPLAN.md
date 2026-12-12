# UI R1a External Module Read Model ExecPlan

## Goal

Prepare internal UI read models and host boundaries for external runtime modules without
opening third-party drawing, panel hosting, buttons, or command UI.

## Scope

This plan does:

- Add internal external-module UI read models and a read-model builder.
- Expose those models through the existing controller UI port.
- Document the future UI routing boundaries for external module icons, enable/disable, and
  panel hosting.

This plan does not:

- Allow third-party mods to draw UI.
- Add third-party panel/window hosting.
- Add enable/disable buttons or open-panel buttons.
- Let UI mutate `ExternalModuleRuntimeState`.
- Expose `ShuttleController`, `ShuttleRuntimeState`, `ShuttleAssemblyState`, or live modules.

## Progress

- 2026-05-14: Started UI R1a after R5a command API and external runtime enabled-state support.
- 2026-05-14: Added internal external module UI read model, category enum, runtime summary, and read-model builder.
- 2026-05-14: Exposed external module read models and summary through `ShuttleControllerUIPort` without exposing controller/runtime/assembly state to UI.
- 2026-05-14: Added `Docs/ThirdPartyModuleUIBoundary.md` describing future icon, right-side host, enable/disable command, and panel-router boundaries.
- 2026-05-14: Added an internal Shuttle Control V2 `External Modules` page skeleton that renders only core-owned read models with summary, grouped cards, and a full-height right-side host placeholder.
- 2026-05-14: Completed UI-R1a closeout by letting `ShuttleController` implement the internal external-module UI read port, adding invalid external-state-envelope display, and synchronizing fallback selection to view state.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after read-model, UI-port, and V2 placeholder page wiring.
- 2026-05-14: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after UI-R1a closeout fixes; passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: The concrete V2 page added in UI-R1a is intentionally a host skeleton only. It does not execute commands, host third-party providers, or allow third-party drawing.
- 2026-05-14: External UI category mapping is a simple `moduleTypeID` switch for UI R1a. Third-party-declared categories remain future work.
- 2026-05-14: `HasExternalPanel` remains false until UI R1b adds a provider registry.
- 2026-05-14: MainPage module icons already render from installed module slot read models with main-mod metadata fallback and do not filter to built-in modules only; no MainPage behavior change was needed in UI-R1a.

## Outcome

- UI R1a read-model, UI-port plumbing, and internal V2 host skeleton are implemented and validated.
- `ShuttleController` and `ShuttleControllerUIPort` both provide the internal external-module UI read port while preserving read-only state boundaries.
- No third-party DrawPanel, panel/window host, button execution, or UI state writes were added.
