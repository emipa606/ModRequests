# PR-UI-CANON-08: Crew Unload Launcher Canonical Rename

## Scope

Rename only the crew unload launcher type that is used by the shuttle control UI opener and dialog composition:

- `V3CrewUnloadDialogLauncher` -> `ShuttleCrewUnloadDialogLauncher`

This is a narrow mechanical rename. It does not rename the crew unload dialog, page-local crew models, page inputs, page state, drawers, localization keys, XML defs, serialized fields, or user-visible text.

## Non-Goals

- Do not rename `Dialog_ShuttleCrewUnloadV3`.
- Do not rename `V3CrewUnload*` page-local unload models/drawers/builders.
- Do not rename `V3CrewPage` or other page-local classes.
- Do not change runtime, save/load, command handler, cargo backend, holder transfer, launch transfer, cache policy, layout, style, localization, or user-visible behavior.
- Do not reintroduce V2, LegacyBridge, Compatibility, Adapter, Bridge, or fallback paths.

## Progress

- [x] Audited `V3CrewUnloadDialogLauncher` references.
- [x] Confirmed it is a small launcher around existing crew unload dialog creation.
- [x] Renamed the file and class to `ShuttleCrewUnloadDialogLauncher`.
- [x] Updated construction sites in root UI opener and shuttle control dialog composition.
- [x] Updated the project compile include.

## Verification

- `rg -n "V3CrewUnloadDialogLauncher" Source Source/CMC_Shuttle_Extension.csproj`: 0 hits.
- `.UI.V3` namespace/using grep: 0 hits.
- V2/LegacyBridge grep: 0 hits.
- `ProfileDirtyReason|MarkProfileDirty` in `Source/UI`: 0 hits.
- Release build: passed, 0 warnings / 0 errors.
- `git diff --check`: passed; Git reported only LF/CRLF working-copy normalization warnings.

## Decision Log

- `Dialog_ShuttleCrewUnloadV3` remains deferred because it is a dialog class name, not the launcher boundary addressed by this PR.
- Other `V3CrewUnload*` names remain deferred because they are page-local unload models/drawers/builders.

## Outcome

The crew unload launcher boundary has been canonicalized as
`ShuttleCrewUnloadDialogLauncher`. Root UI opener and shuttle control dialog
composition now construct the canonical launcher name.

Remaining `V3CrewUnload*` names are intentionally deferred as page-local unload
dialog/model/drawer/builder names. `Dialog_ShuttleCrewUnloadV3` is also
deferred for a later dialog-class rename batch.

Manual RimWorld smoke: not run / deferred.
