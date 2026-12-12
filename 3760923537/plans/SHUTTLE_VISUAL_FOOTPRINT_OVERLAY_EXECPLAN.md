# Shuttle Visual Footprint Overlay

## Purpose / Big Picture

Resize the Kun Peng shuttle to a 7x7 occupied footprint while keeping the artist-provided hull texture undistorted, visually centered, and layered with the new light strip and exact shadow art. Takeoff and landing should draw a ground shadow that fades with the skyfaller animation.

## Scope

- Change `CT_ModularShuttleHost`, incoming skyfaller, and leaving skyfaller footprint size to 7x7.
- Preserve the in-game visual proportions by scaling the existing `(9,12)` RimWorld draw ratio into the 7x7 footprint.
- Center the drawn hull inside the 7x7 footprint.
- Draw `Things/Building/ModularShuttle/KunPeng/Light.png` over the grounded shuttle and skyfaller hull.
- Draw `Things/Building/ModularShuttle/KunPeng/Shadow.png` under the grounded shuttle and as a fading ground shadow for takeoff and landing.

## Non-Goals

- No changes to assembly/profile/runtime state.
- No changes to cargo, holder transfer, launch transaction, rollback, or arrival restore logic.
- No changes to paint or surface shield shader behavior beyond relying on the updated `Graphic.drawSize` and `drawOffset`.
- No changes to shuttle gameplay stats or module behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- Reference only: `_ModDevReference/.../Solution/TOT_DLL_test/Skyfaller_TS.cs` and `Thing_Drone.cs`

## Architecture Constraints

- This is rendering/Def presentation work only.
- Do not persist any visual-only derived state.
- Do not move launch handoff, cargo, holder, rollback, or arrival responsibilities.
- Keep overlays narrow and local to map/skyfaller drawing.

## Touched Files

- `Defs/Buildings/Buildings_ShuttleCore.xml`: host size, draw size, draw offset, interaction cell, shadow tuning.
- `Defs/WorldObjects/SkyfallerDefs_Shuttle.xml`: skyfaller size, draw size, draw offset, vanilla shadow sizing.
- `Source/Core/Building_ModularShuttle.cs`: draw grounded exact shadow and light overlay.
- `Source/World/ModularShuttleIncoming.cs`: draw fading landing ground shadow and light overlay.
- `Source/World/ModularShuttleLeaving.cs`: draw fading launch ground shadow and light overlay.
- `Source/Rendering/ShuttleVisualOverlayDrawer.cs`: shared material/mesh overlay helper.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new helper.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, runtime buckets, holder records, or world object payload data are changed. Existing placed shuttles will resolve the updated ThingDef size/drawing data when loaded; manual in-game visual verification is still recommended for already placed objects.

## Implementation Plan / Milestones

- Def footprint: update host and skyfaller size/draw data to 7x7 footprint while preserving the established in-game visual draw ratio.
- Overlay helper: add a small renderer that draws shared-canvas light and shadow textures with material property block alpha.
- Building wiring: draw custom shadow before base hull and light overlay after the hull.
- Skyfaller wiring: draw ground shadow using the unraised draw location and fade alpha from incoming/leaving animation time; draw light overlay with the moving hull.
- Validation: run whitespace diff check and Release build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation is not required for this visual code pass unless build or Def loading indicates asset path issues.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed. Recommended visual smoke test: place a shuttle in each rotation, open paint UI, toggle surface shield visuals, launch, and land while watching the light strip and ground shadow alignment.

## Progress

- [x] Reviewed current Def size/draw data and new art dimensions.
- [x] Reviewed reference skyfaller shadow and overlay patterns.
- [x] Implement Def and rendering changes.
- [x] Run validation.

## Surprises & Discoveries

- `Shadow.png` and `Light.png` use the same `1994x1403` canvas as the existing hull art, so they can be drawn with the same mesh, draw size, and draw offset.
- A raw PNG-canvas fit of `(5,3.52)` looked vertically compressed in game. The existing `(9,12)` draw ratio is the correct RimWorld presentation ratio for this asset, so the 7x7-safe scaled size is `(5.25,7)`.
- The earlier 5x5 footprint made the shuttle feel too small in-game; 7x7 keeps the same aspect ratio while restoring more visual presence.

## Decision Log

- Use one shared overlay helper instead of embedding separate material loading code in the building and both skyfaller classes.
- Draw the exact shadow with `ShaderDatabase.Transparent` and a property block alpha so the shared material is not mutated.
- Draw the light strip with `ShaderDatabase.MoteGlow` so the cyan light reads as an emitted overlay above paint.

## Outcome / Handoff

Implemented the 7x7 footprint and visual overlays. The shuttle hull now uses a 7x7-safe `(5.25,7)` draw size with a proportional center offset, `Light.png` is drawn over the hull on grounded and skyfaller visuals, and `Shadow.png` is drawn under grounded shuttles plus as a fading skyfaller ground shadow.

Verification:

- `git diff --check`: passed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed.

Remaining risk: visual alignment should still be smoke-tested in game in all rotations because the current directional hull textures are all the same source image and `Graphic_Multi` rotation semantics can make perceived orientation differ from raw PNG inspection.
