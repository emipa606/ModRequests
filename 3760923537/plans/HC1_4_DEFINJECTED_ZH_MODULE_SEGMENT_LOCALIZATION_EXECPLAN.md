# HC1.4 DefInjected Zh Module Segment Localization ExecPlan

## Goal

Fill ChineseSimplified DefInjected labels and descriptions for shuttle module and segment defs that appear in V2 module/segment selection dialogs.

## Scope

- `Defs/ModularShuttle/**/*.xml` as the source for module and segment defs.
- `Languages/ChineseSimplified/DefInjected/**` for Chinese labels and descriptions.
- Verification through release build and shuttle content test.

## Non-Goals

- No `defName`, `moduleTypeID`, `slotTypeID`, research, cost, stat, gameplay, runtime, or layout changes.
- No English source text changes.
- No Keyed UI text migration.

## Progress

- Scanned module and segment defs under `Defs/ModularShuttle/**/*.xml`.
- Compared ChineseSimplified DefInjected coverage for 43 player-installable module defs and 6 player-installable segment defs.
- Added or repaired ChineseSimplified labels and descriptions for all scoped module and segment defs.
- Added a missing `ShuttleHullPlatingModuleDef` ChineseSimplified DefInjected file.
- Added a V2 selection-dialog DefInjected text resolver so module/segment cards read the current language's DefInjected XML by actual Def type when cached Def fields still contain source English.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Passed: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`.
- Checked: all scoped exact DefInjected type files parse as UTF-8 XML.
- Checked: all scoped module and segment defs have ChineseSimplified `label` and `description` entries.
- Checked: no target selection-dialog files still contain obvious English fragments such as `point-defense`, `CIWS module`, `rocket launcher slot`, or `Medical Bay Module`.
- Checked: all 43 player-installable module defs and 6 player-installable segment defs have exact-type ChineseSimplified DefInjected coverage.

## Decision Log

- Use existing ChineseSimplified DefInjected type folders when present.
- Add only translation XML entries needed by module and segment selection dialogs.
- Keep empty duplicate legacy translation files for habitat recreation and medical bay module aliases so no duplicate scoped DefInjected entries remain.
- Mirror module and segment entries into `ShuttleModuleBaseDef` and `ShuttleSegmentBaseDef` as fallback coverage for base-type UI reads.
- Keep DefInjected as the text source for V2 selection cards; do not expand `GetModuleNameTranslateKey` / `GetModuleDescriptionTranslateKey` into an all-module switch.
- Use a cached XML resolver only as a UI fallback for the active language when RimWorld's injected Def fields still expose source English.

## Outcome

- Completed scoped ChineseSimplified DefInjected localization pass and V2 selection fallback fix without changing defNames, gameplay fields, runtime behavior, or English text.
