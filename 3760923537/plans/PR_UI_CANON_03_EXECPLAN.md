# PR-UI-CANON-03 ExecPlan: Shell Entry Class Rename

## Purpose

Canonicalize the smallest shell-entry class batch after `PR-UI-CANON-02`.
The `Source/UI/ShuttleControl` folder and `.UI.ShuttleControl` namespace are
already canonical. This step removes the historical `V3` suffix only from the
root control dialog, shell host, and dialog composition entry names.

## Scope

Rename these files and types:

- `Dialog_ShuttleControlV3` -> `Dialog_ShuttleControl`
- `ShuttleControlV3Host` -> `ShuttleControlHost`
- `ShuttleControlV3DialogComposition` -> `ShuttleControlDialogComposition`

Update:

- `Source/UI/ShuttleControlUIOpener.cs`
- `Source/UI/ShuttleControl/Dialog_ShuttleControl.cs`
- `Source/UI/ShuttleControl/Shell/ShuttleControlHost.cs`
- `Source/UI/ShuttleControl/Shell/Composition/ShuttleControlDialogComposition.cs`
- `Source/CMC_Shuttle_Extension.csproj`

## Non-Goals

- Do not rename page classes such as `V3MainPage` or `V3CargoPage`.
- Do not rename page-local drawers, models, caches, input providers, or helpers.
- Do not rename modal launchers, boot animation classes, icon services,
  tutorial classes, dialog classes outside this shell-entry batch, or `Open*V3`
  methods.
- Do not change commands, runtime behavior, save/load, cargo, holder transfer,
  launch transfer, medical runtime, external module runtime, cache policy,
  layout, style, localization keys, XML defs, serialized fields, or
  user-visible text.
- Do not restore V2, fallback, Compatibility, Adapter, or LegacyBridge paths.

## Progress

- [x] Confirmed starting worktree already contained staged `PR-UI-CANON-02`
  folder/namespace rename work.
- [x] Renamed the three shell-entry files with `git mv`.
- [x] Replaced the three class names and constructor references.
- [x] Updated `Source/CMC_Shuttle_Extension.csproj` compile includes.
- [x] Run Release build.
- [x] Run `git diff --check`.
- [x] Run regression greps.

## Verification

Final validation:

```powershell
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
git diff --check
rg -n "Dialog_ShuttleControlV3|ShuttleControlV3Host|ShuttleControlV3DialogComposition" Source -g "*.cs" -g "*.csproj"
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V3" Source -g "*.cs"
```

Manual RimWorld smoke: not run / deferred.

Results:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed,
  0 warnings / 0 errors.
- `git diff --check`: passed, with LF/CRLF working-copy warnings only.
- `Dialog_ShuttleControlV3|ShuttleControlV3Host|ShuttleControlV3DialogComposition`
  grep in `Source`: 0 hits.
- `UI.V2|Source/UI/V2|Dialog_*V2|ShuttleControlV2|LegacyBridge` grep in
  `Source`: 0 hits.
- `.UI.V3` namespace grep in `Source`: 0 hits.
- `ProfileDirtyReason` and `MarkProfileDirty` in `Source/UI`: 0 hits.

## Decision Log

- Kept this batch intentionally narrow. Boot/icon/tutorial/modal/page-local
  `V3` names remain for later reviewable batches.
- Retained `ShuttleControlV3State`, `ShuttleControlPageId`, and page-local
  `V3*` names because this PR is only shell-entry canonicalization.

## Outcome

The shell-entry canonicalization batch is complete. The root control window,
host, and dialog composition now use canonical non-`V3` type and file names.
Broader page-local, modal, boot, icon, tutorial, state, and service renames
remain deferred to later small batches.
