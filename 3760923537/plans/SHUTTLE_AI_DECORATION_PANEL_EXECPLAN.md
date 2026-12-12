# Shuttle AI Decoration Panel

## Purpose / Big Picture

Replace the main control UI's upper-right function-module list with a decorative shipboard AI panel using the existing `Icon/Console/BGPlanet` texture. The panel must occupy the exact same rectangle as the old function-module panel and must not change main-page layout or add interactions.

## Scope

- Replace the contents of the upper-right `DrawFunctionModulePanel` surface only.
- Add a dedicated AI decoration drawer that clips all drawing to the supplied `Rect`.
- Draw the existing BGPlanet portrait, local-mode notice text, and lightweight animated HUD decoration.
- Add localization keys for the notice and `LOCAL MODE`.

## Non-Goals

- Do not change main-page layout calculations.
- Do not move top status buttons, upper-right large buttons, the selected-segment module panel, or the center overview.
- Do not add buttons, hover feedback, click handling, tooltips, or functional behavior to the AI panel.
- Do not generate new images or change the `Icon/Console/BGPlanet` resource path.
- Do not change module data, commands, read models, or assembly state behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`

## Architecture Constraints

- UI remains read-only decoration in this panel.
- Main page layout and Rect ownership remain in `ShuttleControlMainPage.Layout.cs`.
- The decoration drawer owns only visual rendering and static asset loading.

## Touched Files

- `Source/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs`: replace function-module panel contents.
- `Source/UI/V2/ShuttleAiDecorationPanelDrawer.cs`: new clipped decorative drawer.
- `Source/UI/V2/ShuttleHudFrameDrawer.cs`: straight-line sci-fi frame rendering helper.
- `Textures/UI/Shuttle/Console/CELETECH_frame_only_straight_top.png`: PNG frame overlay used by the right-top decoration panel.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include.
- `Languages/ChineseSimplified/Keyed/ShuttleAI.xml`: Chinese local-mode text.
- `Languages/English/Keyed/ShuttleAI.xml`: English local-mode text.

## Migration / Save-Load Risk

No save/load risk. No Scribe labels, Def names, runtime buckets, holder records, cargo records, launch payloads, or world data are changed.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add localization and drawer.
- Verification: build.

### Milestone 2

- Action: Replace `DrawFunctionModulePanel` internals with the drawer call without touching layout.
- Verification: diff review and build.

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

## Verification

- 2026-05-27: `git diff --check` passed; it reported only existing LF-to-CRLF warnings for unrelated tracked modified files.
- 2026-05-27: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-27: `git diff --check` and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed after adding stronger diagonal frame accents.
- 2026-05-27: `git diff --check` and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed after restoring non-axis line rendering to `GUIUtility.RotateAroundPivot`.
- 2026-05-27: `git diff --check`, `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`, and `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed after switching the right-top panel frame to the PNG overlay.
- 2026-05-27: `git diff --check` and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed after lowering the right-top decoration panel's visual weight.
- 2026-05-27: `git diff --check` and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed after reducing and capping the right-top panel height and expanding the right-bottom module panel.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed. Recommended visual smoke test: open main control UI, confirm right-top function module list is gone, AI portrait/text render within the same panel, surrounding panel positions are unchanged, and mouse hover/click has no panel feedback.

## Progress

- [x] Located `DrawFunctionModulePanel` as the right-top panel content.
- [x] Add decorative drawer and localization.
- [x] Replace panel contents.
- [x] Run validation.
- [x] Tighten panel clipping and switch the portrait to UV-cropped drawing.
- [x] Preserve portrait aspect ratio when fitting the UV-cropped BGPlanet portrait into the panel slot.
- [x] Correct BGPlanet portrait UV orientation so the head and ears are not cropped out.
- [x] Make the portrait projection slot square and widen the crop toward the left side of BGPlanet.
- [x] Move the local-mode separator line above the `LOCAL MODE` label so it no longer crosses the text.
- [x] Replace the external HUD frame with a single normalized closed polyline so cut corners and center notches align under UI scaling.
- [x] Remove detached four-corner L ticks and replace them with perimeter accent strokes that sit on the frame path.
- [x] Add same-color vertex caps and clamped decorative strokes so diagonal joins do not show gaps and decoration stays inside the supplied rect.
- [x] Add side notches, lower hatch diagonals, bottom joining slants, and brighter slash groups so the frame reads closer to the reference HUD.
- [x] Restore non-axis line rendering to `GUIUtility.RotateAroundPivot` and enlarge the normalized outer-frame cut corners.
- [x] Replace the right-top decoration panel's code-drawn outer frame with the `CELETECH_frame_only_straight_top` PNG overlay.
- [x] Remove right-top decoration panel calls to `ShuttleHudFrameDrawer.DrawSciFiFrame` and stop drawing code-generated grid/static line overlays in that panel.
- [x] Reduce right-top decoration panel visual weight: ordinary panel fill, smaller/dimmer CELETECH mark, faint watermark, only two status lines, and lower-alpha frame overlay.
- [x] Change right column split to a smaller capped top decoration panel and taller bottom module replacement panel.

## Surprises & Discoveries

- The function-module panel is already isolated behind `DrawFunctionModulePanel`, so the layout caller and surrounding panel rectangles did not need to change.
- The rotating ring and waveform effects were the highest-risk overflow sources, so they were removed in favor of clamped scanlines, data bars, and light points.

## Decision Log

- Keep the existing function-module method signature to avoid layout or caller churn.
- Use `GUI.BeginGroup(rect)`/`GUI.EndGroup()` inside the drawer so all animation, portrait, and HUD decoration are clipped to the original upper-right panel rectangle.
- Draw `Icon/Console/BGPlanet` with `GUI.DrawTextureWithTexCoords` and a left-side crop instead of scaling the whole source image.
- Clamp generated lightweight effect rectangles to the local panel rect before drawing.
- Treat the portrait rectangle as a placement slot, then compute a centered draw rectangle from the cropped source aspect ratio to avoid stretching.
- Define the portrait crop with top-origin source-image coordinates and convert it to Unity UV coordinates before drawing.
- Use a square portrait slot so the projection frame reads as a square while the cropped portrait remains aspect-preserved.
- Draw the outer frame from one normalized point list instead of hand-built absolute corner geometry, keeping bevel endpoints shared by adjacent segments.
- Use perimeter accents rather than separate corner-box ticks so the frame reads as one continuous sci-fi outline.
- Fill polyline vertices with tiny same-color caps to cover rasterized gaps between rotated diagonal lines and horizontal/vertical strokes.
- A local `GUI.matrix` TRS path was tried for diagonal strokes, but the in-game panel still rendered mostly horizontal/vertical lines; restore non-axis stroke rendering to `GUIUtility.RotateAroundPivot`.
- Supersede the code-drawn frame for the right-top decoration panel with a transparent PNG overlay loaded from `UI/Shuttle/Console/CELETECH_frame_only_straight_top`.
- Keep `ShuttleHudFrameDrawer` in the source tree, but do not call it from the right-top decoration panel.
- Draw the PNG frame overlay last inside the existing local `GUI.BeginGroup(rect)` scope.
- Treat the right-top panel as a background console plaque, not a separate poster: use `ShuttleControlV2Style.PanelColor` fill without adding another border, and keep only `SHUTTLE CONTROL INTERFACE` plus `LOCAL CONTROL READY`.
- Keep the right column width and top alignment unchanged, but reduce the right-top decoration panel to 28% of the body height capped at 238px so the module replacement panel owns the remaining height minus the normal gap.

## Outcome / Handoff

- Current state: implemented, clipped-hardened, the right-top decoration panel uses the transparent PNG frame overlay as its sole frame source, its content has been dimmed into a low-weight console plaque, and the right-bottom module panel now receives more vertical space.
- Verification: `git diff --check` and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed after the visual-weight and right-column layout reductions. Content validation passed after the PNG overlay switch.
- Next step: in-game visual smoke test to confirm the plaque reads as background instrumentation and surrounding layout positions remain unchanged.
