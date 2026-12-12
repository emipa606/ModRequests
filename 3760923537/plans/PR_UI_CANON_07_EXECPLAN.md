# PR-UI-CANON-07 ExecPlan: Shell Modal Launcher Rename

## Purpose

Continue canonical naming after `PR-UI-CANON-06` by renaming only shell-owned
modal launcher classes and their `Open*V3` methods. This is a mechanical
rename PR and does not change modal behavior.

## Audit Summary

Targeted audit command:

```powershell
rg -n "Shuttle(CargoLoad|Launch|QueuedLoad)V3ModalLauncher|Open(LoadCargoWindow|LaunchTargeting|QueuedLoadWindow)V3" Source/UI/ShuttleControl Source/UI Source/CMC_Shuttle_Extension.csproj -g "*.cs" -g "*.csproj"
```

Findings:

- Shell-owned modal launcher files:
  - `Source/UI/ShuttleControl/Shell/ModalLaunchers/ShuttleCargoLoadV3ModalLauncher.cs`
  - `Source/UI/ShuttleControl/Shell/ModalLaunchers/ShuttleLaunchV3ModalLauncher.cs`
  - `Source/UI/ShuttleControl/Shell/ModalLaunchers/ShuttleQueuedLoadV3ModalLauncher.cs`
- Callers are limited to:
  - `Source/UI/ShuttleControlUIOpener.cs`
  - `Source/UI/ShuttleControl/Shell/ModalLaunchers/ShuttleControlModalComposition.cs`
- Related but deferred names:
  - `V3CrewUnloadDialogLauncher` is a Crew page/unload launcher, not shell
    modal composition, so it remains deferred.
  - `Dialog_ShuttleCargoLoadV3` and `Dialog_ShuttleQueuedLoadV3` are dialog
    class names and remain deferred.

## Scope

Rename only these files/classes:

- `ShuttleCargoLoadV3ModalLauncher` -> `ShuttleCargoLoadModalLauncher`
- `ShuttleLaunchV3ModalLauncher` -> `ShuttleLaunchModalLauncher`
- `ShuttleQueuedLoadV3ModalLauncher` -> `ShuttleQueuedLoadModalLauncher`

Rename only these methods:

- `OpenLoadCargoWindowV3` -> `OpenLoadCargoWindow`
- `OpenLaunchTargetingV3` -> `OpenLaunchTargeting`
- `OpenQueuedLoadWindowV3` -> `OpenQueuedLoadWindow`

Update:

- `Source/CMC_Shuttle_Extension.csproj`
- `Source/UI/ShuttleControlUIOpener.cs`
- `Source/UI/ShuttleControl/Shell/ModalLaunchers/ShuttleControlModalComposition.cs`
- diagnostic `ShuttleReadModelFailureLogger.LogOnce(...)` operation strings for
  the renamed methods

## Non-Goals

Do not rename in this PR:

- `V3CrewUnloadDialogLauncher`
- `Dialog_*V3` classes
- `V3*Page`, `V3*PageInputs`, `V3*InputProvider`, `V3*Drawer`,
  `V3*Model`, `V3*Cache`, `V3*ReadModel`, or page-local helpers
- `V3SharedMessage*`
- `ShuttleV3Dialog*`
- `IShuttleControlPageV3` or `IShuttleIntegratedHeaderPageV3`
- `UseV3ControlUI`
- XML def names, localization keys, serialized/Scribe field names, or
  user-visible text

## Hard Constraints

- Do not change behavior.
- Do not change runtime, save/load, command handlers, cargo backend, holder
  transfer, launch transfer, medical runtime, external module runtime, cache
  policy, page layout, style, localization keys, or user-visible text.
- Do not reintroduce V2, LegacyBridge, Compatibility, Adapter, or fallback
  architecture.
- Do not create a mega service, broad registry, or service locator.

## Validation

Run after implementation:

```powershell
rg -n "Shuttle(CargoLoad|Launch|QueuedLoad)V3ModalLauncher|Open(LoadCargoWindow|LaunchTargeting|QueuedLoadWindow)V3" Source
rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V3|namespace .*UI\.V3|using .*UI\.V3" Source
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
rg -n "ProfileDirtyReason|MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
git diff --check
```

Expected:

- Targeted old launcher and method names: 0 hits.
- `.UI.V3` namespace/using: 0 hits.
- V2/LegacyBridge: 0 hits.
- `ProfileDirtyReason` / `MarkProfileDirty` in UI: 0 hits.
- Release build: 0 warnings / 0 errors.
- `git diff --check`: pass, ignoring existing LF/CRLF working-copy warnings.

Manual RimWorld smoke: not required for this mechanical rename PR; record as
not run / deferred unless actually performed.

## Progress

- [x] Audited modal launcher rename surface.
- [x] Classified crew unload/dialog names as deferred.
- [x] Rename approved files/classes/methods.
- [x] Run validation.

## Outcome

Implementation complete.

Renamed:

- `ShuttleCargoLoadV3ModalLauncher` -> `ShuttleCargoLoadModalLauncher`
- `ShuttleLaunchV3ModalLauncher` -> `ShuttleLaunchModalLauncher`
- `ShuttleQueuedLoadV3ModalLauncher` -> `ShuttleQueuedLoadModalLauncher`
- `OpenLoadCargoWindowV3` -> `OpenLoadCargoWindow`
- `OpenLaunchTargetingV3` -> `OpenLaunchTargeting`
- `OpenQueuedLoadWindowV3` -> `OpenQueuedLoadWindow`

Validation results:

- `rg -n "Shuttle(CargoLoad|Launch|QueuedLoad)V3ModalLauncher|Open(LoadCargoWindow|LaunchTargeting|QueuedLoadWindow)V3" Source`:
  0 hits.
- `.UI.V3` namespace/using grep in `Source`: 0 hits.
- `UI.V2|Source/UI/V2|Dialog_*V2|ShuttleControlV2|LegacyBridge` grep in
  `Source`: 0 hits.
- `ProfileDirtyReason|MarkProfileDirty(...)` grep in `Source/UI`: 0 hits.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed,
  0 warnings / 0 errors.
- `git diff --check`: passed, with LF/CRLF working-copy warnings only.

Deferred names remain intentional: `V3CrewUnloadDialogLauncher`,
`Dialog_ShuttleCargoLoadV3`, `Dialog_ShuttleQueuedLoadV3`, page-local `V3*`
classes, shared message `V3*` classes, and shared dialog `ShuttleV3Dialog*`
primitives. Manual RimWorld smoke was not run.
