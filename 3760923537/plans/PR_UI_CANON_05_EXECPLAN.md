# PR-UI-CANON-05 ExecPlan: Remaining Shell Plumbing Canonical Rename

## Purpose

Clean up the remaining approved shell-plumbing `V3` names after
`PR-UI-CANON-02`, `PR-UI-CANON-03`, and `PR-UI-CANON-04`. This PR is a
mechanical rename only and does not change behavior.

## Scope

Renamed approved targets:

- `IShuttleControlV3BootAnimation` -> `IShuttleControlBootAnimation`
- `ShuttleControlV3ContextComposition` -> `ShuttleControlContextComposition`
- `ShuttleControlV3PageContextComposition` -> `ShuttleControlPageContextComposition`
- `ShuttleControlV3InvalidatingCommandExecutor` -> `ShuttleControlInvalidatingCommandExecutor`
- `ShuttleControlV3OpenAnimationState` -> `ShuttleControlOpenAnimationState`

Updated:

- `Source/CMC_Shuttle_Extension.csproj`
- shell dialog, host, composition, boot animation, and action composition call sites

## Non-Goals

- Do not rename page-level `V3*Page` classes, `V3*PageInputs`,
  `V3*InputProvider`, `V3*Drawer`, `V3*Model`, `V3*Cache`, `V3*Dialog`,
  `Shuttle*V3ModalLauncher`, `Open*V3`, `UseV3ControlUI`, XML def names,
  localization keys, or serialized/Scribe field names.
- Do not change runtime behavior, save/load semantics, commands, command
  handlers, cargo backend, holder transfer, launch transfer, medical runtime,
  external module runtime, cache policy, page layout, style, localization keys,
  or user-visible text.
- Do not reintroduce V2, LegacyBridge, Compatibility, Adapter, fallback
  architecture, a mega service, service locator, or broad registry.

## Progress

- [x] Ran targeted audit.
- [x] Confirmed hits were shell plumbing / composition / boot support only.
- [x] Renamed the five approved files with `git mv`.
- [x] Replaced approved class/interface names and constructor references.
- [x] Updated `Source/CMC_Shuttle_Extension.csproj` compile includes.
- [x] Run Release build.
- [x] Run `git diff --check`.
- [x] Run regression greps.

## Deferred Remaining `V3` Names

Remaining `V3` names are intentionally deferred because they are outside this
PR's approved target list:

- boot animation mode and utility:
  `ShuttleControlV3BootAnimationMode`,
  `ShuttleControlV3AnimationUtility`
- paint preview service:
  `ShuttleControlV3PaintPreviewService`
- modal launchers and `Open*V3` methods:
  `ShuttleCargoLoadV3ModalLauncher`, `ShuttleLaunchV3ModalLauncher`,
  `ShuttleQueuedLoadV3ModalLauncher`
- page, page input, page context, page model, drawer, cache, shared message,
  external module provider, and dialog names such as `V3MainPage`,
  `V3CargoPage`, `V3SharedMessageRow`, and `Dialog_*V3`
- interface names that are page contract names, such as
  `IShuttleControlPageV3` and `IShuttleIntegratedHeaderPageV3`

## Verification

Final validation:

```powershell
rg -n "IShuttleControlV3BootAnimation|ShuttleControlV3ContextComposition|ShuttleControlV3PageContextComposition|ShuttleControlV3InvalidatingCommandExecutor|ShuttleControlV3OpenAnimationState" Source
rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V3|namespace .*UI\.V3|using .*UI\.V3" Source
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
rg -n "ProfileDirtyReason|MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
git diff --check
```

Manual RimWorld smoke: not run / deferred.

Results:

- `IShuttleControlV3BootAnimation|ShuttleControlV3ContextComposition|ShuttleControlV3PageContextComposition|ShuttleControlV3InvalidatingCommandExecutor|ShuttleControlV3OpenAnimationState`
  grep in `Source`: 0 hits.
- `.UI.V3` namespace/using grep in `Source`: 0 hits.
- `UI.V2|Source/UI/V2|Dialog_*V2|ShuttleControlV2|LegacyBridge` grep in
  `Source`: 0 hits.
- `ProfileDirtyReason|MarkProfileDirty(...)` grep in `Source/UI`: 0 hits.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed,
  0 warnings / 0 errors.
- `git diff --check`: passed, with LF/CRLF working-copy warnings only.

## Decision Log

- Kept the batch to exactly the five approved names.
- Did not rename boot mode/utility or paint preview service even though they
  are shell-adjacent, because they were not in this PR's allowed target list.
- Did not rename page contracts or shared message cache names; those belong to
  later page/shared-message naming batches.

## Outcome

The approved remaining shell-plumbing canonical rename batch is complete. The
root shell plumbing no longer contains the five targeted historical `V3` names.
Page-level and page-local `V3*` names, modal launchers, boot utility/mode, and
paint preview service names remain deferred.
