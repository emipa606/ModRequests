# Surface Shield Mask Visual Fix

## Purpose / Big Picture

The Surface Shield overlay currently uses the shuttle hull texture alpha as
its coverage mask. Transparent interior cutouts in the hull art become shield
holes, so bright fires or other map lighting under the shuttle show through the
otherwise active shield overlay. This task adds a dedicated visual-only surface
mask and routes it to the shader so the shield can cover authored hull interior
holes while keeping the outer silhouette.

## Scope

- Add a dedicated Surface Shield mask texture for the Kun Peng shuttle.
- Wire Surface Shield module defs to the mask texture path already carried by
  `ShuttleSurfaceShieldModuleDef`.
- Load the configured mask texture in the presentation comp and pass it through
  a `MaterialPropertyBlock`.
- Update `CT_SurfaceShieldHullOverlay.shader` to use `_SurfaceMaskTex` for
  coverage, edge detection, debug coverage, and pulse masking.
- Slightly reduce stable idle membrane/fill visibility so fires and strong
  map lighting do not read as shield opacity changes.
- Update Surface Shield visual and AssetBundle docs.

## Non-Goals

- Do not change Surface Shield HP, recharge, damage absorption, runtime state,
  save/load data, module selection, or combat balance.
- Do not change shuttle paint overlay behavior.
- Do not touch holder transfer, cargo transfer, launch, arrival, rollback, or
  recovery logic.
- Do not introduce a new AssetBundle build pipeline in this task.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/SURFACE_SHIELD_ASSETBUNDLE_BUILD.md`
- `plans/SURFACE_SHIELD_VISUAL_TUNING_NOTES.md`

## Architecture Constraints

- Surface Shield visuals remain presentation-only. Gameplay shield ownership
  stays in the Surface Shield runtime service and its runtime state bucket.
- The visual config snapshot may carry static asset paths, but it must not
  expose mutable runtime state to presentation code.
- XML module defs remain static content. They may point to visual assets but
  must not encode runtime truth.
- Missing mask resources must fall back to the hull texture and preserve the
  existing graceful fallback behavior.

## Touched Files

- `plans/SURFACE_SHIELD_MASK_VISUAL_FIX_EXECPLAN.md`: execution record.
- `Textures/Things/Building/ModularShuttle/KunPeng/KunPengSurfaceShieldMask.png`:
  dedicated shield coverage mask.
- `Defs/ModularShuttle/Modules/Modules_ShuttleCoreMixed.xml`: Surface Shield
  module mask path wiring.
- `Defs/Buildings/Buildings_ShuttleCore.xml`: idle visual tuning only.
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.cs`: shader
  property id and one-time missing-mask log state.
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.Draw.cs`:
  load configured mask texture and pass it to the shader.
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldVisualConfigSnapshot.cs`:
  update stale visual asset path comments.
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeService.cs`:
  update stale visual config comments without changing runtime behavior.
- `Shaders/CT_SurfaceShieldHullOverlay.shader`: `_SurfaceMaskTex` coverage and
  edge masking.
- `Assets/AssetBundles/README.md`: required shader/material properties.
- `plans/SURFACE_SHIELD_ASSETBUNDLE_BUILD.md`: AssetBundle rebuild notes.
- `plans/SURFACE_SHIELD_VISUAL_TUNING_NOTES.md`: current mask and tuning notes.
- `plans/SURFACE_SHIELD_BACKEND_EXECPLAN.md`: mark old hull-alpha mask notes as
  superseded by this visual fix.

## Migration / Save-Load Risk

No save/load risk. This task does not add Scribe labels, persisted fields, Def
names, runtime state buckets, holder records, world object data, or migration
behavior. The existing XML key `surfaceMaskTexturePath` is already defined.

## Implementation Plan / Milestones

### Milestone 1: Mask Asset And XML

- Action: derive a dedicated shuttle surface mask from the current Kun Peng
  hull art and wire all Surface Shield module defs to that mask path.
- Verification: content validation can parse the XML and resolve the texture
  path during game loading; static review confirms no balance values changed.

### Milestone 2: C# Visual Loader

- Action: add `_SurfaceMaskTex` property binding and load
  `SurfaceMaskTexturePath` with a hull-texture fallback.
- Verification: Release build passes and missing masks only affect visuals.

### Milestone 3: Shader Coverage

- Action: use `_SurfaceMaskTex` for discard, edge detection, pulse mask, debug
  coverage, and shield alpha multipliers.
- Verification: shader source review confirms `_HullTex` is no longer the only
  coverage source.

### Milestone 4: Docs And Validation

- Action: update visual tuning and AssetBundle notes, then run focused
  validation.
- Verification: `git diff --check`, Release build, and content validation.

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

## Verification Results

- 2026-06-17: `git diff --check` passed after final C# cache changes. Git
  reported CRLF normalization warnings only.
- 2026-06-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after final C# cache changes with 0 warnings and 0 errors. The
  Release build updated `Assemblies/CeleTech_Shuttle.dll`.
- 2026-06-17: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed after final C# cache changes with 0 failures. XML parse, texture
  references, keyed duplicates, and required runtime asset checks passed.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended visual smoke test:

- Spawn a Kun Peng shuttle with an online Surface Shield.
- Place or ignite fire under the shuttle footprint.
- Confirm the shield membrane no longer opens transparent holes over interior
  art cutouts.
- Use `[DEV] Toggle edge-only debug` and `[DEV] Log hull edge shader state`
  after rebuilding the `surface_shield` AssetBundle.

## Progress

- [x] 2026-06-17: Created this ExecPlan before implementation.
- [x] 2026-06-17: Added mask asset and XML wiring.
- [x] 2026-06-17: Added C# mask texture loading and shader property binding.
- [x] 2026-06-17: Updated shader coverage logic and visual tuning.
- [x] 2026-06-17: Updated related docs and stale comments.
- [x] 2026-06-17: Ran validation.
- [x] 2026-06-18: Regenerated `KunPengSurfaceShieldMask.png` from the current
  `KunPengShuttleSkyfaller_east.png` body art after landing gear and turret
  visuals were split into separate layers.

## Surprises & Discoveries

- The four `KunPengShuttle_*` directional textures have identical SHA-256
  hashes, so one dedicated mask texture is sufficient for the current Graphic
  Multi art set.
- Shader source changes still require rebuilding the Unity `surface_shield`
  AssetBundle before the in-game material can use `_SurfaceMaskTex`.
- The shield mask must follow the current host body graphic, not older landed
  composite art. Landing gear and turret visuals are separate layers and should
  not expand the shield silhouette.

## Decision Log

- Use a dedicated mask texture instead of redrawing the shuttle as an opaque
  occlusion pass. This keeps the fix visual-only, smaller, and less likely to
  disrupt paint overlays or draw ordering.
- Keep the stable membrane transparent and reduce its idle strength instead of
  trying to make the overlay fully opaque. The mask solves the apparent holes;
  edge glow and hex lines remain the primary readability layers.
- Do not generate the Unity AssetBundle in this task. The source shader and
  runtime property contract are ready, but the actual `surface_shield` bundle
  must be rebuilt through the existing external Unity process.
- Cache the resolved mask texture per comp/path because the mask path is static
  visual configuration and does not need per-frame `ContentFinder` lookups.
- Regenerate the Kun Peng mask from `KunPengShuttleSkyfaller_east.png` while
  the host body texture path points at `KunPengShuttleSkyfaller`; separate
  landing gear and turret layers stay outside the shield coverage mask.

## Outcome / Handoff

- Current state: implementation complete. Surface Shield modules point to a
  dedicated Kun Peng mask texture, the visual comp loads it into
  `_SurfaceMaskTex`, and the shader uses that mask for coverage, edge
  detection, debug coverage, pulse masking, and alpha multipliers.
- Verification: `git diff --check`, Release build, and content validation
  passed on 2026-06-17.
- 2026-06-18 mask refresh verification: `git diff --check` passed with only
  existing CRLF warnings, and
  `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 0 failures.
- Remaining risk: in-game shader behavior requires rebuilding and replacing the
  `Assets/AssetBundles/surface_shield` Unity AssetBundle from the updated
  shader source. Until then, the shipped bundle may still contain the old
  hull-alpha masking shader.
- Next step: rebuild `surface_shield`, then run the visual smoke test with fire
  under an online Surface Shield.
