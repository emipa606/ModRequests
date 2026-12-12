# PR-UI-CANON-06 ExecPlan: Boot And Paint Shell Utility Rename

## Purpose

Plan the next narrow canonical rename batch after `PR-UI-CANON-05`.
The remaining root shell plumbing names have been cleaned up. The safest next
batch is shell-adjacent boot utility/mode plus paint preview service naming.

This plan began as audit/planning and now records the completed implementation.

## Audit Summary

Targeted audit commands run:

```powershell
rg -n "ShuttleControlV3[A-Za-z0-9_]*" Source/UI/ShuttleControl Source/UI -g "*.cs"
rg -n "\bV3[A-Za-z0-9_]*|[A-Za-z0-9_]*V3[A-Za-z0-9_]*" Source/UI/ShuttleControl/Shell Source/UI/ShuttleControl/State Source/UI/ShuttleControl/Shared/Dialogs -g "*.cs"
rg -n "ShuttleControlV3(AnimationUtility|BootAnimationMode|PaintPreviewService)" Source/CMC_Shuttle_Extension.csproj Source/UI/ShuttleControl/Shell -g "*.csproj" -g "*.cs"
rg -n "Shuttle.*V3ModalLauncher|Open[A-Za-z0-9_]*V3|ShuttleV3Dialog|V3SharedMessage|IShuttleControlPageV3|IShuttleIntegratedHeaderPageV3" Source/UI/ShuttleControl/Shell Source/UI/ShuttleControl/Shared -g "*.cs"
```

Findings:

- The remaining `ShuttleControlV3*` shell-adjacent concrete classes are:
  `ShuttleControlV3BootAnimationMode`,
  `ShuttleControlV3AnimationUtility`, and
  `ShuttleControlV3PaintPreviewService`.
- Their project file includes are:
  `UI\ShuttleControl\Shell\Boot\ShuttleControlV3AnimationUtility.cs`,
  `UI\ShuttleControl\Shell\Boot\ShuttleControlV3BootAnimationMode.cs`, and
  `UI\ShuttleControl\Shell\Paint\ShuttleControlV3PaintPreviewService.cs`.
- The boot names are referenced only from shell boot controller/open animation
  state and boot utility.
- The paint preview service is referenced from shell dialog composition and
  its own implementation.
- Page-level `V3*Page`, page input/provider/model/cache/drawer names remain
  intentionally present and should not be touched in this batch.
- Shared dialog primitives, shared message rows/cache/panel, modal launchers,
  page contracts, and external module provider still contain `V3` names but
  should be handled in later focused batches.

## Proposed Scope

Rename only these approved targets:

- `ShuttleControlV3BootAnimationMode` -> `ShuttleControlBootAnimationMode`
- `ShuttleControlV3AnimationUtility` -> `ShuttleControlAnimationUtility`
- `ShuttleControlV3PaintPreviewService` -> `ShuttleControlPaintPreviewService`

Update:

- file names under `Source/UI/ShuttleControl/Shell/Boot/`
- file name under `Source/UI/ShuttleControl/Shell/Paint/`
- constructor/type references in shell boot and composition files
- `Source/CMC_Shuttle_Extension.csproj` compile includes

## Non-Goals

Do not rename in `PR-UI-CANON-06`:

- localization keys such as `CT_ShuttleControlV3_*`
- `Shuttle*V3ModalLauncher` classes or `Open*V3` methods
- `Dialog_*V3` classes
- `V3MainPage`, `V3CargoPage`, `V3CrewPage`, `V3DefensePage`,
  `V3MedicalPage`, `V3PrisonCellPage`, `V3ProcessingPage`,
  `V3SettingsPage`, or `V3ExternalModulesPage`
- `V3*PageInputs`, `V3*InputProvider`, `V3*Drawer`, `V3*Model`,
  `V3*Cache`, `V3*ReadModel`, or page-local helpers
- shared message classes such as `V3SharedMessageRow`,
  `V3SharedMessagePanel`, and `V3SharedMessageRowCache`
- shared dialog primitives such as `ShuttleV3DialogLayout`,
  `ShuttleV3DialogMetrics`, and `ShuttleV3DialogStyle`
- page contracts such as `IShuttleControlPageV3` and
  `IShuttleIntegratedHeaderPageV3`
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

## Proposed Validation

Run after implementation:

```powershell
rg -n "ShuttleControlV3(AnimationUtility|BootAnimationMode|PaintPreviewService)" Source
rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V3|namespace .*UI\.V3|using .*UI\.V3" Source
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
rg -n "ProfileDirtyReason|MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
git diff --check
```

Expected:

- Targeted old names: 0 hits, except localization keys are not part of the
  targeted source-class grep.
- `.UI.V3` namespace/using: 0 hits.
- V2/LegacyBridge: 0 hits.
- `ProfileDirtyReason` / `MarkProfileDirty` in UI: 0 hits.
- Release build: 0 warnings / 0 errors.
- `git diff --check`: pass, ignoring existing LF/CRLF working-copy warnings.

Manual RimWorld smoke: not required for this mechanical rename PR; record as
not run / deferred unless actually performed.

## Follow-Up Batches

Recommended later batches:

- `PR-UI-CANON-07`: modal launcher and `Open*V3` method naming, if judged safe.
- `PR-UI-CANON-08`: shared dialog primitive names
  (`ShuttleV3DialogLayout/Metrics/Style`).
- `PR-UI-CANON-09`: shared message names (`V3SharedMessage*`).
- Later page batches: page contracts, page classes, page inputs/providers,
  drawers/models/caches/read models, and page-local helpers.

## Progress

- [x] Audited remaining `ShuttleControlV3*` names.
- [x] Classified next safe rename batch.
- [x] Recorded deferred modal, shared dialog, shared message, page contract,
  and page-local naming debt.
- [x] Implement source rename.
- [x] Run validation.

## Outcome

Implementation complete.

Renamed:

- `ShuttleControlV3BootAnimationMode` -> `ShuttleControlBootAnimationMode`
- `ShuttleControlV3AnimationUtility` -> `ShuttleControlAnimationUtility`
- `ShuttleControlV3PaintPreviewService` -> `ShuttleControlPaintPreviewService`

Updated:

- `Source/CMC_Shuttle_Extension.csproj`
- shell boot controller/open animation state references
- shell dialog composition paint preview references

Validation results:

- `rg -n "ShuttleControlV3(AnimationUtility|BootAnimationMode|PaintPreviewService)" Source`:
  0 hits.
- `.UI.V3` namespace/using grep in `Source`: 0 hits.
- `UI.V2|Source/UI/V2|Dialog_*V2|ShuttleControlV2|LegacyBridge` grep in
  `Source`: 0 hits.
- `ProfileDirtyReason|MarkProfileDirty(...)` grep in `Source/UI`: 0 hits.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed,
  0 warnings / 0 errors.
- `git diff --check`: passed, with LF/CRLF working-copy warnings only.

Localization keys such as `CT_ShuttleControlV3_*` were intentionally not
renamed. Manual RimWorld smoke was not run.
