# Shuttle Paint Settings Phase 1 ExecPlan

## Progress

- 2026-05-16: Started Phase 1 shuttle paint implementation.
- 2026-05-16: Searched existing color/paint/customization interfaces. No reusable shuttle paint command, snapshot, sanitizer, or durable paint scheme was found; only the Settings page color-customization entry and pending localization exist.
- 2026-05-16: Added per-shuttle `ShuttlePaintScheme`, sanitizer, snapshot, set/reset paint commands, command handler, controller dispatcher registration, and old-style csproj entries.
- 2026-05-16: Added `Dialog_ShuttlePaintSettings`, a lightweight UI preview drawer, Settings page paint entry wiring, Settings preview color display, and keyed English/Simplified Chinese paint text.
- 2026-05-16: Confirmed no existing map-body paint renderer/material bridge is present; Phase 1 remains UI preview plus persistent paint scheme. Added reset/close tooltips clarifying working-copy behavior and unsaved-change discard.
- 2026-05-16: Confirmed the paint dialog disables the default window X close path and keeps the bottom Close button as the only exit, preserving the unsaved-change tooltip path.
- 2026-05-16: Simplified the Settings page shuttle preview by removing paint detail cards, RGB swatches, map-visual status text, and secondary/accent preview bands; the Settings preview now shows the base shuttle texture plus primary-color tint only.
- 2026-05-16: Added Phase 2 map-body paint overlay through `CompModularShuttleCore.PostDraw` and `ShuttlePaintMapOverlayDrawer`; the overlay reads the per-shuttle paint scheme and applies primary-color tint without XML comp migration.
- 2026-05-16: Fixed paint visibility by increasing UI primary-color tint alpha, adding a tinted fallback preview card, documenting primary-only behavior in the paint dialog, and switching map overlay rendering from a property-block material to `MaterialPool.MatFrom` with the hull texture and transparent shader.
- 2026-05-16: Fixed paint editor activation so RGB slider edits enable custom paint only when the slider value actually changes, and removed primary-color borders/fallback-card tinting from the UI preview.

## Scope

- Add per-shuttle paint persistence as static assembly configuration.
- Add a command/controller boundary for setting and resetting shuttle paint.
- Add a Shuttle Control V2 paint dialog with working-copy editing and live UI preview.
- Surface the current paint state in the existing Settings page preview and summary.

Out of scope:

- Complex mask, glow, secondary-color, or accent-color map rendering.
- DefDatabase mutation.
- Segment count, module slot count, combat tuning, or performance-setting behavior changes.
- Runtime dependency on Celestial Arsenal assets, shaders, assemblies, or code.

## Verification

- Passed: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed: new paint files appear in `Source/CMC_Shuttle_Extension.csproj`.
- Passed: paint localization keys are present in English and Simplified Chinese.
- Passed: `CT_Shuttle_Paint_ResetDefaultsTooltip` and `CT_Shuttle_Paint_CloseUnsavedTooltip` are present in English and Simplified Chinese with the requested wording.
- Passed: reran `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after the Settings preview simplification with 0 warnings and 0 errors.
- Passed: reran `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after the map overlay hook with 0 warnings and 0 errors.
- Passed: reran `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after the visibility fix with 0 warnings and 0 errors.
- Passed: reran `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after the RGB activation and preview-frame fix with 0 warnings and 0 errors.

## Decision Log

- Store `ShuttlePaintScheme` under `ShuttleAssemblyState` because paint is durable per-shuttle static configuration, not runtime state or global mod settings.
- Route UI writes through shuttle commands and the controller command dispatcher.
- Keep UI preview and map-body rendering in separate helpers; map rendering uses only the primary color in Phase 2.
- Do not mark profile dirty for paint changes; paint does not affect derived shuttle capabilities. Current paint apply only dirties UI/read-model state.
- Hook the map overlay through the existing core comp instead of adding a new XML comp so existing saved shuttle hosts get the visual bridge without relying on ThingComp list migration.
- Use Verse `MaterialPool` for map paint overlay visibility and caching. Material colors are keyed by applied primary color; no per-frame material, texture, or content loading is introduced.

## Outcome

- Paint is implemented as per-shuttle persistent appearance configuration with a working-copy paint dialog, live Shuttle Control preview, and a Phase 2 map-body primary tint overlay. Secondary/accent/glow rendering remains intentionally out of scope.
