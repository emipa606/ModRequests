# HC1.3A V2 UI Localization Cleanup ExecPlan

## Goal

Remove visible question-mark placeholder text from the Shuttle Control V2 UI without changing gameplay, runtime state, save keys, defNames, or layout structure.

## Progress

- Identified literal question-mark placeholders in Crew, Habitat action rows, Medical detail status, Settings header fallback, and a dev construction tooltip.
- Replaced Crew status card labels/tooltips with Keyed translations.
- Replaced Crew group headings and common empty-state labels with Keyed translations.
- Replaced Habitat action row labels with Keyed translations.
- Replaced Medical pending/logged status with Keyed translations.
- Replaced Settings fallback shuttle label and generic unavailable fallbacks with existing Keyed translations.

## Verification

- PASS: grep for question-mark placeholders in `Source/**/*.cs` and `Languages/**/*.xml` returned no matches.
- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`.

## Decision Log

- Use Keyed translations for player-facing labels and status text touched by this pass.
- Leave broader `T("中文", "English")` migration for later HC1.3 passes.
- Dev-only construction tooltips may remain hardcoded English as they are not player-facing production UI.

## Outcome

- HC1.3A cleanup completed for the targeted V2 visible placeholder issues.
