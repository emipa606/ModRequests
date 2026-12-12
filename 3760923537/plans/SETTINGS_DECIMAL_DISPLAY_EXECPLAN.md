# Settings Decimal Display ExecPlan

## Purpose / Big Picture

Display ratio-valued settings as decimal ratios instead of percentages while preserving the stored values and gameplay calculations. The immediate affected setting is independent refrigerated cargo capacity: `0.20` remains the stored value and will now be entered/displayed as `0.20` rather than `20%`.

## Scope

- Convert the independent refrigerated cargo capacity editor from percentage input to decimal-ratio input.
- Convert the settings-page summary, validation text, step tooltip, and related settings help text to decimal notation.
- Preserve the existing ratio bounds `0.05` through `1.00` and adjustment step `0.05`.

## Non-Goals

- Do not change `ShuttleOtherSettings` persisted fields, defaults, clamping, or calculations.
- Do not convert runtime health/progress/status percentages outside the settings UI.
- Do not change cargo capacity policy or save migration behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `plans/COMBAT_TUNING_SETTINGS_PHASE2_EXECPLAN.md`

## Architecture Constraints

- UI buffers may change representation, but `IndependentRefrigeratedCargoCapacityRatio` remains a ratio in ModSettings.
- Settings UI continues to write only through its existing apply/save path.
- No runtime state, profile, cargo backend, or holder ownership changes.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/ShuttleOtherSettingsControlDrawer.cs`: decimal-ratio editor.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttleOtherSettingsV3.cs`: decimal buffer initialization/reset/apply.
- `Source/Presentation/ShuttleSettingsReadModelBuilder.cs`: decimal settings summary.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: decimal ratio wording.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: decimal ratio wording.

## Migration / Save-Load Risk

No Scribe label, stored value, Def, runtime bucket, or game-save change. The same stored `0.20` ratio is displayed directly instead of multiplying it by 100 for UI input.

## Implementation Plan / Milestones

### Milestone 1: Decimal editor

- Action: parse and display the stored ratio directly with two decimal places.
- Verification: source audit confirms no `* 100` or `/ 100` conversion remains in the settings editor.

### Milestone 2: Summary and localization

- Action: display `0.20` in settings summaries and replace percentage-specific validation/help wording.
- Verification: XML/content validation.

### Milestone 3: Build validation

- Action: build and diff-check.
- Verification: commands below.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

- Existing stored ratio `0.20` opens as `0.20`.
- Minus/plus changes it by `0.05`.
- Values below `0.05` or above `1.00` disable Apply with decimal validation text.
- Apply and reopen preserves the same ratio without a 100x conversion.

## Progress

- [x] Located percentage conversion points in the settings editor and summary.
- [x] Convert editor and buffers to decimal ratios.
- [x] Update summary and localization.
- [x] Run validation.

## Surprises & Discoveries

- Combat tuning rows already display decimal multipliers. The percentage conversion in the settings UI is localized to the independent refrigerated-capacity ratio editor and summary.
- Runtime status telemetry still contains percentages by design and was left unchanged.

## Decision Log

- Keep runtime health/progress percentages unchanged; the request concerns settings values, not status telemetry.
- Display ratios with two decimals so the existing `0.05` step remains visible.
- Preserve the persisted ratio and its bounds; this is a presentation-only conversion with no save migration.

## Outcome / Handoff

- Current state: complete. The independent refrigerated-capacity setting now displays and accepts decimal ratios (`0.20`) instead of percentages (`20%`), including its summary and localized guidance.
- Verification: Release build passed with 0 warnings and 0 errors; content validation passed for 168 XML files, 19 required runtime assets, and 3399 keyed entries in each supported language; `git diff --check` passed.
- Next step: manual in-game UI inspection is optional; no save/load or gameplay calculation changed.
