# Cargo Page Shortcut Gizmo

## Purpose / Big Picture

Add a stable Cargo gizmo on modular shuttle selection. The command opens Shuttle Control V2 on the Loading page without invoking load/unload behavior or building load-cargo read models.

## Scope

- Add a Cargo quick-action gizmo next to the existing shuttle quick actions.
- Reuse an already-open `Dialog_ShuttleControlV2` for the same host and switch it to Loading.
- Add constructor/page-switch support to `Dialog_ShuttleControlV2`.
- Add localized gizmo label/tooltip.

## Non-Goals

- Do not change load, unload, cargo backend, transfer, holder, or command behavior.
- Do not build `ShuttleLoadCargoReadModel` from the gizmo action.
- Do not hide the Cargo gizmo based on cargo bay/module presence.
- Do not replace the existing console, quick load, unload, or launch entries.

## Architecture Constraints

- UI opens through the host comp/controller UI port seam.
- Page identity uses `ShuttleControlV2Page.Loading`; no numeric page ids.
- The dialog stores only a host reference for reuse checks, not global UI state.

## Touched Files

- `Source/Core/CompModularShuttleCore.cs`: add open-on-page entry and existing-window reuse.
- `Source/Core/Building_ModularShuttle.cs`: pass the new Cargo action into quick-action gizmos.
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`: support host identity and page switching.
- `Source/UI/V2/QuickActions/ShuttleQuickActionGizmoProvider.cs`: add Cargo gizmo.
- `Source/UI/V2/ShuttleControlV2IconRegistry.cs`: add Cargo gizmo icon key.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: Cargo gizmo text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Cargo gizmo text.
- `Textures/Icon/Bottom/CargoUnloading.png`: runtime icon asset used by the Cargo gizmo.

## Migration / Save-Load Risk

No save/load risk. The change is transient UI state only.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Progress

- [x] Add Cargo gizmo and page-open entry
- [x] Add dialog page switching/reuse support
- [x] Add translations and icon mapping
- [x] Verify build

## Decision Log

- Cargo shortcut opens the Loading page of Shuttle Control V2, not the modal load-cargo window, so no load-cargo read model is built by the gizmo action.
- Existing Shuttle Control V2 windows are reused per host by storing the host reference on the dialog and scanning `Find.WindowStack.Windows` for a matching dialog.
- Page switching uses `ShuttleControlV2Page.Loading`; no numeric page ids were introduced.

## Outcome / Handoff

- Current state: implemented.
- Verification: `git diff --check` passed; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors; `tools\Test-ShuttleModContent.ps1` passed.
