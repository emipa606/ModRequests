# HC1.3D V2 Defense Crew Settings Localization ExecPlan

## Goal

Move high-frequency player-visible Shuttle Control V2 text in Defense, Crew, and Settings pages to Keyed translations and verify no visible question-mark placeholders remain.

## Scope

- `ShuttleControlDefensePage`
- `ShuttleControlCrewPage`
- `ShuttleControlSettingsPage`
- `ShuttleControlV2SystemUpdateUtility`
- `Dialog_ShuttleControlV2`
- English and ChineseSimplified Keyed translations

## Non-Goals

- No Main, Cargo, Medical, Processing, or PrisonCell migration.
- No gameplay/runtime/save/defName/layout changes.
- No system update trigger logic changes.

## Progress

- Scanned target files for `T("...")`, system update keys, and residual `???`.
- Confirmed system update prepared and animation keys exist in English and ChineseSimplified.
- Migrated high-frequency Defense, Crew, and Settings header/action/status text to Keyed translations.
- Added English and ChineseSimplified Keyed entries for Defense and Crew page labels.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Passed: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`.
- Checked: target-file `T("...")` report. Remaining entries are Crew low-frequency fallback/tooltips left for later cleanup.
- Checked: global `???` report. No matches remain in `Source/**/*.cs` or `Languages/**/*.xml`.

## Decision Log

- Reuse common header keys from prior V2 localization cleanup.
- Reuse existing Settings and system-update keys.
- Add page-specific Defense and Crew keys for high-frequency labels.
- Keep low-frequency tooltips, debug/dev text, and detailed internal fallback text for later passes.

## Outcome

- Completed scoped HC1.3D localization cleanup without gameplay, runtime, save-key, defName, system-update-trigger, or layout changes.
