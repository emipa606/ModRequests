# PR-UI-BOUNDARY-02 Remove ProfileDirtyReason From UI Boundary

## Goal

Remove `ProfileDirtyReason` from the UI-facing settings invalidation boundary.
`ProfileDirtyReason` remains Core/controller diagnostic metadata, and V3 UI
surfaces notify only the neutral Presentation port that combat tuning settings
changed.

## Scope

- Add `Presentation/IShuttleProfileInvalidationPort.cs`.
- Remove the old Core-local `IShuttleProfileInvalidationPort` definition from
  `ShuttleControllerUIPort.cs`.
- Make `ShuttleControllerUIPort` implement the Presentation port by mapping
  `MarkCombatTuningSettingsChanged()` to
  `ProfileDirtyReason.CombatTuningChanged` inside Core.
- Update V3 shell host/composition to use the neutral Presentation interface.
- Do not change profile dirty semantics, settings UI, runtime, cargo, launch,
  save/load, cache, or command behavior.

## Progress

- [x] Audited UI/Core references to `ProfileDirtyReason`,
  `IShuttleProfileInvalidationPort`, and `MarkProfileDirty`.
- [x] Added the neutral Presentation invalidation port.
- [x] Updated Core adapter implementation.
- [x] Removed direct `ProfileDirtyReason` use from V3 shell host.
- [x] Removed Core using from V3 shell composition for this boundary.
- [x] Updated explicit `.csproj` compile include.

## Decision Log

- The Presentation port intentionally exposes a settings-domain event rather
  than a generic dirty-reason API. This keeps Core diagnostic metadata out of
  UI while preserving the existing controller invalidation path.
- `Source/UI/ShuttleControlUIOpener.cs` still imports Core for the separate
  window-opening adapter path introduced by PR-UI-BOUNDARY-01; this is not a
  profile dirty boundary dependency.

## Verification

- `rg -n "ProfileDirtyReason" Source/UI`: zero hits.
- `rg -n "MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI`:
  zero hits.
- `rg -n "MarkCombatTuningSettingsChanged" Source`: expected hits only in
  `Source/Presentation/IShuttleProfileInvalidationPort.cs`,
  `Source/Core/ShuttleControllerUIPort.cs`, and
  `Source/UI/V3/Shell/ShuttleControlV3Host.cs`.
- Focused Core-using grep over `ShuttleControlV3Host.cs` and
  `ShuttleControlV3DialogComposition.cs`: zero hits.
- `rg -n "using CeleTech\.ShuttleExtension\.ModularShuttle\.Core|ModularShuttle\.Core" Source/UI`
  still reports `Source/UI/ShuttleControlUIOpener.cs`, which is the independent
  PR-UI-BOUNDARY-01 window-opening adapter dependency, not profile
  invalidation.
- `git diff --check` passed; it reported existing LF-to-CRLF working-copy
  warnings only.
- Release build passed with 0 warnings and 0 errors.
- Manual RimWorld smoke: not run / deferred.

## Outcome

PR-UI-BOUNDARY-02 is complete when `Source/UI` has zero
`ProfileDirtyReason` and `MarkProfileDirty` hits, and V3 shell host/composition
no longer import Core for profile invalidation.
