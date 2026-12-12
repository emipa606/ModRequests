# Surface Shield Visual Tuning Notes

## Current Default Parameters

- Idle base alpha: `0.04`
- Edge glow alpha: `0.58`
- Edge glow width: `1.1`
- GPU hull edge glow enabled: `true`
- Hull outline alpha threshold: `0.1`
- Hull outline glow alpha: `0.58`
- Hull outline edge detect scale: `13.0`
- Hull outline low shield flicker: `0.18`
- Hull outline sample offset scale: `3.6`
- Hull outline hit boost: `0.35`
- Hull outline edge softness: `0.16`
- Sweep alpha: `0.24`
- Sweep speed: `0.0025`
- Sweep spacing: `0.26`
- Sweep width: `0.04`
- Sweep sharpness: `2.4`
- Sweep angle: `0.55`
- Sweep hex boost: `1.35`
- Sweep edge boost: `0.35`
- Sweep min visibility: `0.4`
- Hex scale: `48`
- Hex line alpha: `0.22`
- Hex fill alpha: `0.006`
- Hex line width: `0.018`
- Hex sweep boost: `1.45`
- Hex hit boost: `1.65`
- Sweep / flow alpha: `0.24`
- Noise alpha: `0.035`
- Low shield flicker alpha: `0.13`
- Impact core multiplier: `2.25`
- Impact afterglow alpha: `0.75`
- Impact ring multiplier: `1.45`
- Idle panel alpha: `0.025`
- Idle panel density: `0.09`
- Impact panel multiplier: `0.85`
- Impact arc multiplier: `0.78`
- Impact spark alpha: `0.85`
- Impact spark count: `8`
- Impact spark speed: `1.0`
- Impact spark length: `0.22`
- Impact spark spread angle: `34`
- Impact spark lifetime factor: `0.28`
- Break alpha multiplier: `1.72`
- Break radius multiplier: `1.12`
- Max hit UV radius: `0.14`
- Hull surface shield offset: `0.04`
- Max impact surface visual offset: `0.055`
- Horizontal impact surface offset scale: `1.0`
- Vertical impact surface offset scale: `0.60`
- Vertical impact inward bias world: `2.0`
- Vertical extra inward bias world: `0.5`
- Vertical impact inward bias threshold: `0.65`

## Recommended Screenshot Matrix

1. Normal idle, high visibility off.
2. Normal idle, high visibility on.
3. Four-direction impact test.
4. Low HP visual preview.
5. Break visual preview.
6. Real incoming attack, if available.
7. All four shuttle rotations, if possible.

## Common Issues And Tuning Direction

- Too blue or too foggy: lower `idleSurfaceBaseAlpha`; keep edge glow higher
  than base alpha.
- Hard to see online shield: raise `idleSurfaceEdgeGlowAlpha` first; use high
  visibility mode to confirm the material/shader path is active.
- Edge looks too thick: lower `edgeGlowWidth` first, then
  `idleSurfaceEdgeGlowAlpha` if the edge is still too strong.
- GPU outline looks weak or patchy: raise `hullOutlineGlowAlpha` first, then
  `hullOutlineEdgeDetectScale`; use `[DEV] Toggle outline-only debug` to
  isolate the shader edge mask from membrane and hit layers.
- Hit response too radial or too large: lower `maxHitUvRadius`,
  `impactRingAlphaMultiplier`, or the shader crescent radius scaling.
- Hit does not stick to the hull: use `[DEV] Log surface shield visual state`
  and inspect active pulse `HullUv`, `clamped`, `method`, and `offset`.
- Top/bottom hits still look too far from the hull: use
  `[DEV] Test top-bottom surface impacts` and check
  `verticalTightening` and `verticalInwardBiasApplied`; raise
  `verticalImpactInwardBiasWorld` in small steps if they still sit outside, or
  lower it if they are pushed too far into the hull.
- Panel layer is too busy: lower `idlePanelDensity` first, then
  `idlePanelAlpha`.
- Arc crawl looks noisy: lower `impactArcAlphaMultiplier`.
- Impact needs more bite: raise `impactSparkAlpha` or `impactSparkCount` in
  small steps. If shards travel too far, lower `impactSparkSpeed` first; if
  they look like long streaks, lower `impactSparkLength`.
- Low shield instability is too subtle: raise
  `idleSurfaceLowShieldFlickerAlpha` in small steps.
- Break overload is too subtle: raise `fallbackBreakAlphaMultiplier`,
  `impactCoreAlphaMultiplier`, or `fallbackBreakRadiusMultiplier` in small
  steps.
- Break overload is too strong: lower `fallbackBreakAlphaMultiplier` or
  `fallbackBreakRadiusMultiplier`.

## Current QA Notes

- Use `[DEV] Toggle edge-only debug` to verify the idle shield is edge-driven.
  The edge-only view should show a hull-outline mask, not a filled blue ship.
- Use `[DEV] Run surface shield visual QA sequence` for a quick all-in-one
  check: forced idle, normal hit, four-direction impacts, low HP preview, and
  break preview.
- If the QA sequence is visually chaotic, tune in this order:
  `maxHitUvRadius`, `impactRingAlphaMultiplier`,
  `impactPanelAlphaMultiplier`, then `impactArcAlphaMultiplier`.

## Current Masking Notes

The current baseline wires a dedicated Surface Shield mask texture through
`surfaceMaskTexturePath` and passes it to the shader as `_SurfaceMaskTex`.
For the Kun Peng host, `KunPengSurfaceShieldMask.png` is generated from the
current body graphic `KunPengShuttleSkyfaller_east.png`. Separate landing gear
and turret visual layers are intentionally excluded so they do not expand the
shield silhouette. The mask should preserve the current outer shuttle body
silhouette and prevent strong map effects such as fire from showing through the
shield as apparent holes.

The `surface_shield` AssetBundle must be rebuilt from the latest
`Shaders/CT_SurfaceShieldHullOverlay.shader` before this shader-side masking is
visible in game. Missing mask, AssetBundle, or material resources must continue
to fall back gracefully; a missing mask falls back to the hull texture alpha.
