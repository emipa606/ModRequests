# PR-UI-CANON-04 ExecPlan: Shell Service Canonical Rename

## Purpose

Continue canonical naming cleanup after `PR-UI-CANON-02` and
`PR-UI-CANON-03` by renaming approved shell-level service, composition, state,
icon, research, tutorial, and boot classes. This PR is mechanical naming only.

## Scope

Renamed approved targets:

- `ShuttleControlV3ActionComposition` -> `ShuttleControlActionComposition`
- `ShuttleControlV3ModalComposition` -> `ShuttleControlModalComposition`
- `ShuttleControlV3PageNavigation` -> `ShuttleControlPageNavigation`
- `ShuttleControlV3State` -> `ShuttleControlState`
- `ShuttleControlV3IconService` -> `ShuttleControlIconService`
- `ShuttleControlV3IconRegistry` -> `ShuttleControlIconRegistry`
- `ShuttleControlV3ResearchFingerprintService` -> `ShuttleControlResearchFingerprintService`
- `ShuttleControlV3ResearchInvalidationService` -> `ShuttleControlResearchInvalidationService`
- `ShuttleControlV3TutorialTargetService` -> `ShuttleControlTutorialTargetService`
- `ShuttleControlV3TutorialOverlayService` -> `ShuttleControlTutorialOverlayService`
- `ShuttleControlV3BootAnimationService` -> `ShuttleControlBootAnimationService`
- `ShuttleControlV3BootAnimationController` -> `ShuttleControlBootAnimationController`

Approved targets not present:

- `ShuttleControlV3PageRegistry`: no live class/file. Current registry is
  already `ShuttlePageRegistry`.
- `ShuttleControlV3BootAnimationState`: no exact live class/file. The live
  state-like class is `ShuttleControlV3OpenAnimationState`, which was not in
  this PR's allowed target list and remains deferred.

Updated:

- `Source/CMC_Shuttle_Extension.csproj`
- shell composition, navigation, icon, research, tutorial, boot, state callers
- page/dialog call sites only where they referenced the renamed shell icon
  registry or state types

## Non-Goals

- Do not rename page-level `V3*Page` classes.
- Do not rename `V3*PageInputs`, `V3*InputProvider`, `V3*Drawer`,
  `V3*Model`, `V3*Cache`, `V3*Dialog`, `Shuttle*V3ModalLauncher`,
  `Open*V3`, `UseV3ControlUI`, XML def names, localization keys, or
  serialized/Scribe field names.
- Do not rename similar shell names outside the allowed target list, including
  `IShuttleControlV3BootAnimation`, `ShuttleControlV3ContextComposition`,
  `ShuttleControlV3PageContextComposition`,
  `ShuttleControlV3InvalidatingCommandExecutor`, and
  `ShuttleControlV3OpenAnimationState`.
- Do not change runtime behavior, save/load semantics, commands, command
  handlers, cargo backend, holder transfer, launch transfer, medical runtime,
  external module runtime, cache policy, page layout, style, localization keys,
  or user-visible text.
- Do not reintroduce V2, LegacyBridge, Compatibility, Adapter, fallback
  architecture, a mega service, a service locator, or a broad registry.

## Progress

- [x] Ran targeted audit.
- [x] Confirmed page-level hits were references to shell services, not
  page-level rename targets.
- [x] Renamed approved shell files with `git mv`.
- [x] Replaced approved class names and constructor references.
- [x] Updated `Source/CMC_Shuttle_Extension.csproj` compile includes.
- [x] Run Release build.
- [x] Run `git diff --check`.
- [x] Run regression greps.

## Verification

Final validation:

```powershell
rg -n "ShuttleControlV3(ActionComposition|ModalComposition|PageNavigation|State|PageRegistry|IconService|IconRegistry|ResearchFingerprintService|ResearchInvalidationService|TutorialTargetService|TutorialOverlayService|BootAnimationService|BootAnimationController|BootAnimationState)" Source
rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V3|namespace .*UI\.V3|using .*UI\.V3" Source
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
rg -n "ProfileDirtyReason|MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
git diff --check
```

Manual RimWorld smoke: not run / deferred.

Results:

- `rg -n "ShuttleControlV3(ActionComposition|ModalComposition|PageNavigation|State|PageRegistry|IconService|IconRegistry|ResearchFingerprintService|ResearchInvalidationService|TutorialTargetService|TutorialOverlayService|BootAnimationService|BootAnimationController|BootAnimationState)" Source`:
  0 hits.
- `.UI.V3` namespace/using grep in `Source`: 0 hits.
- `UI.V2|Source/UI/V2|Dialog_*V2|ShuttleControlV2|LegacyBridge` grep in
  `Source`: 0 hits.
- `ProfileDirtyReason|MarkProfileDirty(...)` grep in `Source/UI`: 0 hits.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed,
  0 warnings / 0 errors.
- `git diff --check`: passed, with LF/CRLF working-copy warnings only.

## Decision Log

- Page files that referenced `ShuttleControlV3IconRegistry` were updated only
  because the referenced shell service was renamed. Their page/dialog class
  names were not changed.
- Similar `V3` shell names outside the explicit allowed list were left alone
  for later small rename batches.

## Outcome

The approved shell service/composition/state/icon/research/tutorial/boot
canonical rename batch is complete. Page-level `V3*` names and similar shell
names outside the allowed target list remain for later reviewable batches.
