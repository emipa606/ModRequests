# Player Configurable Settings Phase 1 ExecPlan

## Progress

- 2026-05-15: Started phase 1 player configurable settings implementation.
- 2026-05-15: Confirmed existing `ShuttleControlSettingsPage`, `Dialog_ShuttleControlV2`, read models, perf toggles, meter drawer, language files, and old-style csproj compile list.
- 2026-05-15: Added RimWorld `ModSettings` infrastructure, setting enums, sanitizer, effective settings, and csproj compile entries.
- 2026-05-15: Replaced the settings page placeholder rows with category navigation, interactive appearance/responsiveness/advanced controls, current preview, and effective settings summaries.
- 2026-05-15: Routed Shuttle Control V2 cache refresh intervals and perf toggles through effective settings.
- 2026-05-15: Added English and Simplified Chinese keyed text for the new player-facing controls.
- 2026-05-15: Corrected follow-up issues: removed duplicate settings save, added DevMode-only `WarningOnce` on save failure, completed native Mod settings controls, made UI profiler DevMode-gated dynamically, labelled Circular as fallback, and verified requested localization keys.
- 2026-05-15: Final polish pass: `ShuttleControlSettingsPage.DrawSettingsButton` now restores IMGUI state with `try/finally`; Circular fallback language now explicitly says it uses an available meter style rather than a real circular renderer.
- 2026-05-15: Refactored Shuttle Control Settings into an entry/preview/summary page and moved detailed presentation/performance controls into `Dialog_ShuttlePerformanceSettings`.
- 2026-05-16: Removed the action buttons from the main Settings preview area, enlarged the shuttle preview, added current performance/color-reservation display, and made the performance dialog's Custom preset restore the last manual configuration.

## Scope

- Add RimWorld `ModSettings` infrastructure for Shuttle Control V2 presentation settings.
- Activate the existing Shuttle Control settings page with real controls while preserving its header, three-column body, and bottom message panel.
- Wire UI refresh intervals and visual quality toggles through effective settings.
- Keep gameplay, topology, segment count, module slot count, weapon, shield, armor, and fire-control gameplay values untouched.

## Verification

- Passed: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed: English and Simplified Chinese keyed XML load with `XmlDocument.Load`.
- Passed: all requested phase 1 settings localization keys present in English and Simplified Chinese.
- Passed: each new `Source/Settings/*.cs` file appears exactly once in `Source/CMC_Shuttle_Extension.csproj`.
- Passed: focused key verification for `CT_Shuttle_Settings_Meter_CircularFallback`, `CT_Shuttle_Settings_CurrentEffectiveRefresh`, `CT_Shuttle_Settings_AdvancedOverrides`, `CT_Shuttle_Settings_WindowAnimations`, `CT_Shuttle_Settings_SystemUpdateAnimations`, `CT_Shuttle_Common_Yes`, and `CT_Shuttle_Common_No` in English and Simplified Chinese.
- Passed: `Dialog_ShuttlePerformanceSettings.cs` appears exactly once in the old-style csproj.
- Passed: new performance-settings and color-customization entry localization keys are present in English and Simplified Chinese.
- Passed: main Settings preview area no longer contains the performance/color action buttons; only the left settings-entry panel keeps those actions.
- Passed: new Custom preset and preview-summary localization keys are present once in English and Simplified Chinese.

## Decision Log

- Use `CeleTechShuttleMod.EffectiveSettings` as the read-only UI-facing settings surface so UI draw code does not hold or mutate raw settings directly except inside settings controls.
- Keep `ShuttleControlV2PerfToggles` as the compatibility facade for existing call sites.
- Keep Circular header meter style as a lightweight fallback to HUD frame for this phase.
- Keep default presentation close to the current release by using `Standard`, `HudFrame`, and `Balanced` as defaults, with Standard still taking the low-cost meter path.
- Keep `ShuttleControlSettingsPage.ApplySettingsChanged` as the single save point for console-page edits; the dialog callback only dirties UI caches.
- Keep `ShuttleEffectiveSettings.EnableUIProfiler` dynamic so toggling RimWorld Dev Mode changes profiler availability without reconstructing settings.
- Do not implement a true circular meter in phase 1; the setting remains a labelled fallback to the best available header meter path.
- Keep the main Settings page reserved for shuttle preview, color customization entry, and concise summaries; place detailed performance settings in a dedicated popup window.
- Persist the last manual performance configuration separately from the four named presets so players can return to Custom after trying a preset.

## Outcome

- Phase 1 player configurable settings are implemented for presentation quality, header meter style, UI refresh cadence, advanced refresh overrides, compact cargo display, cargo icons, and DevMode-gated UI profiling. The main Settings page now remains a settings entry, shuttle preview, color-reservation, and effective summary surface, while detailed controls live in a dedicated performance settings popup with a returnable Custom preset. No segment/module slot counts, DefDatabase runtime rewrites, topology migration, or gameplay stat multipliers were added.
