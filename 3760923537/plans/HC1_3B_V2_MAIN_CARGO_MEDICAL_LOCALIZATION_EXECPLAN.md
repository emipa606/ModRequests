# HC1.3B V2 Main Cargo Medical Localization ExecPlan

## Goal

Move high-frequency player-visible Shuttle Control V2 text in Main, Cargo, and Medical pages from inline `T("zh", "en")` literals to Keyed translations.

## Scope

- `ShuttleControlMainPage`
- `ShuttleControlCargoPage`
- `ShuttleControlMedicalPage`
- English and ChineseSimplified Keyed translations

## Non-Goals

- No Processing, PrisonCell, Settings, Crew, or Defense migration.
- No gameplay/runtime/save/defName/layout changes.
- No debug/dev-only text migration unless it is already in a touched fallback path.

## Progress

- Scanned target files for `T("...")` and existing Keyed translations.
- Added page-specific Keyed translations for high-frequency Main, Cargo, and Medical labels.
- Migrated Main header commands, flight status row, segment/module panels, construction card labels, and common assembly status/action labels.
- Migrated Cargo header commands, cargo overview, logistics module panel, and refrigerated auto-transfer summary rows.
- Migrated Medical header commands, patient/status/action panels, common action buttons, notice text, and admission labels/tooltips.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`.
- PASS: target-file grep for `???` returned no matches.
- Remaining `T("...")` calls are low-frequency tooltips, category labels, internal fallback strings, or detailed read-model text reserved for later HC1.3 passes.

## Decision Log

- Prefer existing keys such as `CT_Shuttle_UI_LoadCargo`, `CT_Shuttle_UI_Launch`, and `CT_Shuttle_UI_DefaultShuttleLabel`.
- Add page-specific keys for recurring Main/Cargo/Medical labels and statuses.
- Leave low-frequency tooltips, category labels, and internal fallback strings for later HC1.3 passes.

## Outcome

- HC1.3B high-frequency Main/Cargo/Medical localization cleanup completed.
