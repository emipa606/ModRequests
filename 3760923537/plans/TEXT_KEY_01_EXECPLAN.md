# TEXT-KEY-01: UI Dialog Text Key Tightening

## Scope

Replace direct UI fallback text helpers in the first UI batches with localization-key calls. This pass is limited to V3 shuttle-control UI display text and does not change layout, runtime, actions, read models, cargo, holder transfer, launch transfer, save/load, or command behavior.

## Progress

- [x] Audited `ShuttleUIText.T(...)`, local `T(...)`, and `this.T(...)` usage in `Source/UI/ShuttleControl`.
- [x] Replaced Habitat joy configuration dialog player-facing text with `ShuttleUIText.Tr(...)` keys.
- [x] Replaced Medical admission dialog player-facing text with `ShuttleUIText.Tr(...)` keys.
- [x] Replaced Processing page builder fallback text with `ShuttleUIText.Tr(...)` keys.
- [x] Replaced Medical page model/formatter fallback text with `ShuttleUIText.Tr(...)` keys.
- [x] Added missing English and Simplified Chinese localization keys used by these batches.
- [x] Routed Defense module/shield display labels through the Common assembly display text resolver instead of page-local English read-model labels.
- [x] Added explicit keyed display-name mappings for Defense weapon, ammo-loader, and shield modules.

## Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed, 0 warnings / 0 errors.
- `git diff --check`: passed; Git reported LF/CRLF working-copy warnings only.
- Targeted dialog fallback grep for `ShuttleUIText.T(...)`, local `T(...)`, and `this.T(...)`: passed, zero hits in the two migrated dialogs.
- Full `Source/UI/ShuttleControl` fallback grep after Processing and Medical cleanup: passed, zero hits.
- V2/LegacyBridge/ProfileDirtyReason regression greps: passed, zero hits in the checked UI/Core paths.
- Targeted Chinese hardcoded-text grep for the two migrated dialogs: passed, zero hits.
- Full `Source/UI/ShuttleControl Source/UI/Common` fallback grep for `ShuttleUIText.T(...)`, local `T(...)`, `this.T(...)`, `Existing(...)`, and `ExistingText(...)`: passed, zero hits.
- Full `Source/UI/ShuttleControl Source/UI/Common` Chinese-character source grep: passed, zero hits.
- Processing/Medical page key coverage check: passed, no missing English or Simplified Chinese keys.
- Defense display-name resolver verification: passed; weapon cards, shield panel labels, and Defense issue evidence now route module names through the Common resolver.
- Defense V2/LegacyBridge/ProfileDirtyReason regression greps: passed, zero hits in checked UI/Core paths.
- Defense module keyed-name coverage grep: passed for the new English and Simplified Chinese keys.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed after the Defense resolver batch, 0 warnings / 0 errors.
- `git diff --check`: passed after the Defense resolver batch; Git reported LF/CRLF working-copy warnings only.

## Decision Log

- Kept this PR limited to UI-owned dialog files so Core read-model fallback text can be handled separately.
- Processing and Medical were handled as separate page batches to avoid mixing display text cleanup with page style or behavior changes.
- Did not add a second resolver; this pass uses the existing `ShuttleUIText.Tr(...)` keyed entry point.
- Defense page localization now reuses `ShuttleAssemblyDisplayTextResolver`; no Main-page resolver dependency or second Defense resolver was introduced.

## Outcome

First UI text-key tightening pass completed. Habitat joy configuration, Medical admission, Processing page builders, Medical page model/formatter builders, and Defense module display labels now use keyed/Common resolver text for the migrated player-facing strings. Core-side medical read-model fallback text remains explicit follow-up work outside this UI-only pass.
