# Shuttle Paint Map Tricolor Overlay ExecPlan

## Purpose / Big Picture

Implement the first landed-map shuttle tricolor paint overlay using the Pelican paint source and RGB paint mask. The player-facing outcome is that custom paint on a spawned shuttle can map primary, secondary, and accent colors to mask R/G/B channels, while UI preview, skyfaller, glow, landing gear, and patterns remain untouched.

## Scope

- Landed map shuttle `PostDraw` paint overlay only.
- Use `Textures/Things/Building/ModularShuttle/KunPeng/CAT_pelican.png` as paint source texture.
- Use `Textures/Things/Building/ModularShuttle/KunPeng/CAT_pelican_paintmask.png` as RGB mask.
- Split rendering responsibilities into the requested `Source/Rendering/Paint/*` classes.
- Keep `CompModularShuttleCore` limited to obtaining a paint snapshot and invoking the drawer.
- Avoid `MaterialPool` for colored paint materials.
- Fail quietly with one-time developer diagnostics when shader, material, texture, mesh, or graphic dependencies are unavailable.

## Non-Goals

- No UI preview work.
- No skyfaller paint work.
- No glow work.
- No landing gear work.
- No pattern work.
- No save/load schema change.
- No XML change beyond existing resource routing work.
- No new broad rendering framework or large multipurpose class.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/SHUTTLE_PAINT_SETTINGS_PHASE1_EXECPLAN.md`

## Architecture Constraints

- Paint remains durable static appearance configuration under `AssemblyState`.
- `ShuttleProfile` and `RuntimeState` are not touched.
- UI and command boundaries are not changed.
- The landed visual bridge remains a render-only helper called from `CompModularShuttleCore.PostDraw`.
- Material color parameters must not be stored in a shared `MaterialPool` material.

## Touched Files

- `Source/Core/CompModularShuttleCore.cs`: pass paint snapshot to the map drawer.
- `Source/Rendering/ShuttlePaintMapOverlayDrawer.cs`: remove old temporary primary-only drawer.
- `Source/Rendering/Paint/ShuttlePaintVisualAssetSet.cs`: small immutable visual asset bundle for the resolved source/mask/shader.
- `Source/Rendering/Paint/ShuttlePaintTextureResolver.cs`: load and cache only paint `Texture2D` assets.
- `Source/Rendering/Paint/ShuttlePaintShaderLoader.cs`: load the independent paint AssetBundle and `CT_ShuttlePaintOverlay` template material.
- `Source/Rendering/Paint/ShuttlePaintMaterialBuilder.cs`: set material/property-block parameters and validate the template material property contract.
- `Source/Rendering/Paint/ShuttlePaintMaterialCache.cs`: cache the non-colored map overlay material.
- `Source/Rendering/Paint/ShuttlePaintMapOverlayDrawer.cs`: coordinate landed map drawing.
- `Source/CMC_Shuttle_Extension.csproj`: update explicit compile includes.
- `Assets/AssetBundles/README.md`: document the independent `shuttlepaint` bundle path and material/shader contract.
- `ShuttlePaintBundleProject/Assets/ShuttlePaint/Shaders/CMC_ShuttlePaint_RGBMask.shader`: Unity shader for RGB paint mask overlay.
- `ShuttlePaintBundleProject/Assets/ShuttlePaint/Materials/CT_ShuttlePaintOverlay.mat`: Unity material template assigned to the `shuttlepaint` bundle.
- `ShuttlePaintBundleProject/Assets/ShuttlePaint/Editor/BuildShuttlePaintBundle.cs`: Unity Editor build script for `BuildOutput/shuttlepaint` and copy-back to the RimWorld mod.
- `Source/UI/V2/Dialog_ShuttlePaintSettings.cs`: own the preview baker lifecycle and request immediate/throttled preview rebuilds.
- `Source/UI/V2/PaintPreview/ShuttlePaintPreviewTextureResolver.cs`: resolve preview paint source and mask textures.
- `Source/UI/V2/PaintPreview/ShuttlePaintPreviewMaterialProvider.cs`: create and configure the runtime preview material from the paint template material.
- `Source/UI/V2/PaintPreview/ShuttlePaintPreviewRenderTextureCache.cs`: own the fixed 768x540 RenderTexture.
- `Source/UI/V2/PaintPreview/ShuttlePaintPreviewBaker.cs`: rebuild the preview with RenderTexture and `Graphics.Blit` only when requested.
- `Source/UI/V2/PaintPreview/ShuttlePaintPreviewSourceKind.cs`: select Body or LandedBrowser preview source textures.
- `Source/UI/V2/PaintPreview/ShuttlePaintBrowserPreviewProvider.cs`: own the shared Shuttle Control browser preview baker and scheme-key invalidation.
- `Source/UI/V2/PaintPreview/ShuttlePaintPreviewDrawer.cs`: draw the baked texture with `GUI.DrawTexture`.
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`: own and dispose the shared browser preview provider at window scope.
- `Source/UI/V2/ShuttleControlV2PageRenderer.cs`: pass the shared browser preview provider to pages.
- `Source/UI/V2/ShuttleControlMainPage.cs`: thread the browser provider into main page drawing.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Layout.cs`: pass the browser provider to the visualization panel.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Segments.cs`: draw the painted browser preview in the main overview panel.
- `Source/UI/V2/ShuttleControlDefensePage.cs`: pass the browser provider to the defense overview panel.
- `Source/UI/V2/DefensePage/ShuttleDefenseWeaponSectionDrawer.cs`: draw the painted browser preview in the defense overview panel.
- `Source/UI/V2/ShuttleControlSettingsPage.cs`: draw the painted browser preview in the settings preview panel.
- `.gitignore`: ignore Unity generated local project folders and intermediate bundle output.

## Migration / Save-Load Risk

No save/load risk. This task does not add Scribe labels, persisted fields, Def names, runtime buckets, holders, launch payloads, or migration behavior.

## Implementation Plan / Milestones

- Milestone 1: Add the paint rendering helper files with narrow responsibilities. Verify compile includes are updated.
- Milestone 2: Refactor `CompModularShuttleCore` to pass `ShuttlePaintSchemeSnapshot` to the drawer.
- Milestone 3: Remove the old primary-only `Source/Rendering/ShuttlePaintMapOverlayDrawer.cs` include/file.
- Milestone 4: Run whitespace and build validation.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation is not required for this scoped C# rendering refactor unless build or file routing exposes a content issue.

## Verification

- Passed: `git diff --check -- Source\Core\CompModularShuttleCore.cs Source\Rendering Source\CMC_Shuttle_Extension.csproj plans\SHUTTLE_PAINT_MAP_TRICOLOR_OVERLAY_EXECPLAN.md`
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after UI preview refactor: `git diff --check -- Source\UI\V2\PaintPreview Source\UI\V2\Dialog_ShuttlePaintSettings.cs Source\UI\V2\ShuttleControlSettingsPage.cs Source\CMC_Shuttle_Extension.csproj plans\SHUTTLE_PAINT_MAP_TRICOLOR_OVERLAY_EXECPLAN.md`
- Passed after UI preview refactor: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after shared paint loader tightening: `git diff --check -- Source\Rendering\Paint\ShuttlePaintShaderLoader.cs Source\Rendering\Paint\ShuttlePaintMapOverlayDrawer.cs Source\UI\V2\PaintPreview\ShuttlePaintPreviewMaterialProvider.cs Source\UI\V2\Dialog_ShuttlePaintSettings.cs Languages\English\Keyed\CeleTech_Shuttle.xml Languages\ChineseSimplified\Keyed\CeleTech_Shuttle.xml`
- Passed after shared paint loader tightening: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after preview opaque fix: `git diff --check -- Source\Rendering\Paint\ShuttlePaintMaterialBuilder.cs Source\UI\V2\PaintPreview\ShuttlePaintPreviewMaterialProvider.cs Source\UI\V2\PaintPreview\ShuttlePaintPreviewBaker.cs Source\UI\V2\PaintPreview\ShuttlePaintPreviewDrawer.cs ShuttlePaintBundleProject\Assets\ShuttlePaint\Shaders\CMC_ShuttlePaint_RGBMask.shader ShuttlePaintBundleProject\Assets\ShuttlePaint\Materials\CT_ShuttlePaintOverlay.mat Assets\AssetBundles\README.md`
- Passed after preview opaque fix: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after preview opaque fix: Unity batchmode build with `D:\Software\Unity 2022.3.35f1\Editor\Unity.exe -batchmode -nographics -quit -projectPath ShuttlePaintBundleProject -executeMethod BuildShuttlePaintBundle.Build`; copied `BuildOutput/shuttlepaint` to `Assets/AssetBundles/shuttlepaint`.
- Passed after Repaint-gated preview rebuild fix: `git diff --check -- Source\UI\V2\PaintPreview\ShuttlePaintPreviewBaker.cs Source\UI\V2\Dialog_ShuttlePaintSettings.cs`
- Passed after Repaint-gated preview rebuild fix: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after cover-gray default paint update: `git diff --check -- Source\AssemblyState\ShuttlePaintSchemeSanitizer.cs`
- Passed after cover-gray default paint update: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after default-enabled cover-gray paint update: `git diff --check -- Source\AssemblyState\ShuttlePaintSchemeSanitizer.cs Source\AssemblyState\ShuttlePaintScheme.cs Source\Snapshots\ShuttlePaintSchemeSnapshot.cs`
- Passed after default-enabled cover-gray paint update: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after empty paint state fallback fix: `git diff --check -- Source\AssemblyState\ShuttlePaintSchemeSanitizer.cs Source\AssemblyState\ShuttlePaintScheme.cs Source\Snapshots\ShuttlePaintSchemeSnapshot.cs`
- Passed after empty paint state fallback fix: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after artist-gray default paint update: `git diff --check -- Source\AssemblyState\ShuttlePaintSchemeSanitizer.cs`
- Passed after artist-gray default paint update: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after browser preview provider integration: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Passed after browser preview provider integration: `git diff --check` with only line-ending warnings.
- Passed after browser preview provider integration: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` with 0 failures.
- Passed after UI preview material background/property guard update: `git diff --check -- Source\UI\V2\PaintPreview\ShuttlePaintPreviewDrawer.cs Source\UI\V2\PaintPreview\ShuttlePaintPreviewMaterialProvider.cs plans\SHUTTLE_PAINT_MAP_TRICOLOR_OVERLAY_EXECPLAN.md`.
- Passed after UI preview material background/property guard update: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Earlier scoped paint C# passes did not require content validation; browser preview integration was also checked with the content validation script.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] 2026-05-23: Confirmed the current temporary map overlay is primary-only and uses `MaterialPool`.
- [x] 2026-05-23: Confirmed `CAT_pelican_paintmask.png` is present in the KunPeng texture folder.
- [x] 2026-05-23: Added requested rendering helper classes under `Source/Rendering/Paint`.
- [x] 2026-05-23: Refactored `CompModularShuttleCore` to pass `ShuttlePaintSchemeSnapshot` to the drawer.
- [x] 2026-05-23: Updated compile includes and removed the old primary-only drawer include/file.
- [x] 2026-05-23: Ran whitespace and Release build validation.
- [x] 2026-05-23: Restricted shader lookup to `Map/CMC_ShuttlePaint_RGBMask`, added texture failure retry, and made the shader contract require `_MainTex`, `_PaintMaskTex`, `_PrimaryColor`, `_SecondaryColor`, `_AccentColor`, and `_OverlayAlpha`.
- [x] 2026-05-23: Replaced the `Shader.Find` path with an independent `Assets/AssetBundles/shuttlepaint` loader that loads the `CT_ShuttlePaintOverlay` material template.
- [x] 2026-05-23: Updated material caching to create runtime materials with `new Material(templateMaterial)` and never write parameters onto the shared template material.
- [x] 2026-05-23: Added a `UnityEngine.AssetBundleModule` reference and documented the required paint bundle contents.
- [x] 2026-05-23: Added candidate bundle path resolution, low-frequency load retry, asset-name diagnostics, and fallback template material loading by bundled `.mat` path.
- [x] 2026-05-23: Added an independent `ShuttlePaintBundleProject` with the paint shader, material template, and Unity Editor build script.
- [x] 2026-05-23: Replaced paint dialog preview with a RenderTexture/Graphics.Blit preview baker using the same paint template material contract; slider changes are throttled at 125ms and the window releases preview resources on close.
- [x] 2026-05-23: Changed `ShuttlePaintShaderLoader` to a shared static paint AssetBundle/template material cache so map overlay and UI preview do not attempt duplicate bundle loads.
- [x] 2026-05-23: Kept the main settings page shuttle image as a static icon for this phase; only the paint dialog owns a dynamic preview baker lifecycle.
- [x] 2026-05-23: Replaced the obsolete primary-only paint notice with RGB mask channel wording.
- [x] 2026-05-23: Added shader preview opaque mode with `_PreviewOpaque` and `_PreviewBackgroundColor`.
- [x] 2026-05-23: Updated UI preview material setup, RT clearing, and drawer alpha behavior to prevent transparent RT content leakage.
- [x] 2026-05-23: Rebuilt the independent `shuttlepaint` AssetBundle and copied it to `Assets/AssetBundles/shuttlepaint`.
- [x] 2026-05-23: Gated UI preview RenderTexture rebuilds to IMGUI Repaint events and restored `RenderTexture.active` around the full clear/blit rebuild path.
- [x] 2026-05-23: Updated the shared paint default colors to the artist-specified gray scheme through `ShuttlePaintSchemeSanitizer`.
- [x] 2026-05-23: Updated default paint state to enabled by default through the shared paint defaults.
- [x] 2026-05-23: Updated paint sanitization so empty or invalid color state falls back to enabled artist-gray defaults.
- [x] 2026-05-23: Added a shared Shuttle Control browser preview provider using the landed browser source texture and a 512x360 RenderTexture.
- [x] 2026-05-23: Routed main overview, defense overview, and settings preview shuttle browser images through the shared provider with static icon fallback.
- [x] 2026-05-23: Confirmed preview drawer uses `alphaBlend=false` and guarded UI preview material property writes with `HasProperty`.

## Surprises & Discoveries

- The first shader hookup must tolerate missing shader availability because this mod currently does not contain a dedicated paint shader bundle.
- `CAT_pelican_paintmask.png` is present in the texture folder but is currently untracked in Git.
- A built `Assets/AssetBundles/shuttlepaint` file is present in the working tree; the C# side searches `1.6/AssetBundles/shuttlepaint`, `AssetBundles/shuttlepaint`, and `Assets/AssetBundles/shuttlepaint`, and expects that bundle to contain a `CT_ShuttlePaintOverlay` material using `Map/CMC_ShuttlePaint_RGBMask`.
- No local Unity Editor executable was found in the default Unity Hub install path, so bundle construction was not run in this session.
- UI paint preview now uses a 768x540 RenderTexture instead of the original 1994x1403 source size.
- Shuttle Control browser previews use a separate 512x360 RenderTexture and `KungPengV2` as `_MainTex`; the paint dialog continues to use `CAT_pelican` as the Body preview source.

## Decision Log

- Use a cached non-colored material plus per-draw `MaterialPropertyBlock` values for colors and textures. This avoids `MaterialPool` color sharing and avoids mutating a shared material with per-shuttle colors.
- Keep missing shader behavior as a no-op fallback with one-time DevMode diagnostics. This prevents log spam and keeps the landed building visible through its normal base texture.
- Require only the dedicated `Map/CMC_ShuttlePaint_RGBMask` shader name and require it to expose `_MainTex`, `_PaintMaskTex`, `_PrimaryColor`, `_SecondaryColor`, `_AccentColor`, and `_OverlayAlpha` before drawing. This prevents stale CeleTech/camo shaders from being accepted accidentally.
- Load paint visuals through an independent paint AssetBundle instead of reusing or modifying the surface shield bundle/loader.
- Retry missing or incomplete paint bundle loads every 2500 ticks so copying a bundle into place during a dev session does not require restarting the game.
- Print bundle asset names when the template material cannot be found, and fallback to Unity's common lower-case path form ending in `ct_shuttlepaintoverlay.mat`.
- Share the paint AssetBundle/template material through `ShuttlePaintShaderLoader` static state. Runtime drawing still creates separate materials where needed and never writes per-shuttle colors to the shared template material.
- Keep the main settings page preview static in this phase to avoid adding a long-lived RenderTexture owner without a clear close/dispose lifecycle. The paint dialog remains the dynamic RGB mask preview surface.
- Keep map overlay output transparent by explicitly setting `_PreviewOpaque = 0` in the map material/property block path.
- Render UI preview as a full opaque composite by setting `_PreviewOpaque = 1`, clearing the RenderTexture before rebuild, and doing a single material blit for the painted preview.
- Do not rebuild the preview RenderTexture from the `PreviewTexture` getter. Rebuild only from the paint dialog's draw path when a rebuild is requested, its throttle has elapsed, and the current IMGUI event is `Repaint`.
- Keep paint default colors centralized in `ShuttlePaintSchemeSanitizer`. `ShuttlePaintSchemeSnapshot.Default`, `ShuttlePaintScheme.ResetToDefault`, Scribe fallback values, and per-channel reset should continue to consume those shared defaults.
- Keep default paint enablement centralized with the paint defaults. New `ShuttlePaintScheme` instances, `ShuttlePaintSchemeSnapshot.Default`, Scribe fallback values, and reset-to-default should all use `ShuttlePaintSchemeSanitizer.DefaultEnabled`.
- Treat `Color(0,0,0,0)` as empty paint state rather than a valid black color. If any paint channel is empty or invalid, restore the whole scheme to enabled artist-gray defaults. Do not add old-default migration logic during the development phase.
- Keep browser preview ownership at `Dialog_ShuttleControlV2` scope. Pages receive the provider and never create their own preview baker/material/RenderTexture.
- Use `ShuttlePaintPreviewSourceKind.Body` for the paint dialog and `ShuttlePaintPreviewSourceKind.LandedBrowser` for main/defense/settings shuttle browser images.
- Rebuild browser previews only when enabled/color/source key changes or the provider has no preview; ordinary page redraws reuse the cached RenderTexture.
- Keep UI preview material in opaque preview mode when supported by the shader, with preview background color `0.04, 0.06, 0.08, 1`.

## Outcome / Handoff

- Implemented landed-map tricolor paint overlay plumbing for spawned shuttle hosts.
- `CompModularShuttleCore` now retrieves a paint snapshot and calls the drawer; shader parameter names stay inside `ShuttlePaintMaterialBuilder`.
- UI preview, skyfaller, glow, landing gear, and patterns were not changed.
- Passed `git diff --check` for the touched source/plan paths.
- Passed `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Follow-up tightening applied: old shader names were removed from lookup, texture resolution retries after failure, the required shader properties now match the dedicated paint shader contract, and the runtime material is copied from a paint template material loaded from `Assets/AssetBundles/shuttlepaint`.
- Remaining risk: in-game overlay visibility depends on the Unity-built `shuttlepaint` AssetBundle being present in one of the supported paths and containing `CT_ShuttlePaintOverlay`. If it is missing, the overlay intentionally no-ops with one-time diagnostics and retries at low frequency.
- A `Assets/AssetBundles/shuttlepaint` file is present, but its Unity bundle contents still need in-game verification against the `CT_ShuttlePaintOverlay` material and `Map/CMC_ShuttlePaint_RGBMask` shader contract.
- Paint dialog preview now depends on the same `shuttlepaint` template material as map paint. If the bundle is missing, the preview falls back to the paint source texture without the shader overlay.
- Map overlay and UI paint preview now share the same paint AssetBundle/template material loader, avoiding duplicate `AssetBundle.LoadFromFile()` attempts for `shuttlepaint`.
- Paint settings copy now describes RGB mask channels instead of the previous primary-only phase.
- Preview opaque mode is implemented in the Unity shader and the bundle has been rebuilt. In-game verification should confirm the paint dialog preview no longer shows stale/extra GUI content in transparent regions.
- Preview RT rebuilds are now Repaint-gated and restore `RenderTexture.active` after both clear and blit, reducing the chance that IMGUI draw state leaks into the preview texture.
- Default paint colors now use the artist-gray scheme: primary 165/176/176, secondary 146/147/147, accent 71/81/81.
- Default paint is now enabled. New shuttles and reset-to-default paint schemes use enabled artist-gray paint by default.
- Empty or invalid paint schemes now sanitize to enabled artist-gray defaults; already-saved valid custom RGB values remain untouched.
- Main overview, defense overview, and settings preview browser images now use the shared landed-browser paint preview provider. They fall back to the original static shuttle icon if preview generation is unavailable.
