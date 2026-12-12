# Shuttle Skyfaller Deploy Overlay

## Purpose / Big Picture

Validate and maintain full-canvas deployment overlays on modular shuttle skyfallers. The original phase proved the older `CAT_pelican_landingGear_full.png` / `CAT_pelican_barrel_full.png` overlay pair; the current visual pass supersedes that pair with the new `KunPengLandingGearLayer_*` landing-gear textures and removes the obsolete static barrel overlay.

## Scope

- Draw landing gear overlay below the `CT_ModularShuttleIncoming` and leaving skyfaller bodies.
- Load direction-specific `KunPengLandingGearLayer_north/east/south/west` textures so skyfaller deployment matches the landed map-side underlay.
- Do not draw the old static barrel overlay.
- Add only small rendering helper classes for asset loading, draw parameter extraction, and one-layer overlay drawing.
- Update the explicit C# project compile includes.

## Non-Goals

- Do not change glow, paint shader, UI preview, map landed shuttle rendering, holder transfer, cargo, launch, or arrival logic.
- Do not patch global `Skyfaller.DrawAt`.
- Do not create a broad manager or superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User request for incoming skyfaller static overlay alignment validation.

## Architecture Constraints

- Keep launch, holder transfer, cargo restore, and arrival ownership unchanged.
- `ModularShuttleIncoming` may coordinate rendering order, but resource loading and draw mechanics stay in small helper classes.
- New code must be compatible with the existing .NET Framework 4.7.2 project and explicit compile includes.

## Touched Files

- `Source/World/ModularShuttleIncoming.cs`: override incoming draw order and insert overlay layers.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployVisualAssets.cs`: load and cache direction-specific landing-gear overlay textures/materials.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployDrawUtility.cs`: derive mesh, rotation, draw location, and matrix from skyfaller graphic state.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployLayerDrawer.cs`: draw one full-canvas overlay layer.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployProgress.cs`: calculate incoming deployment progress from `ticksToImpact` and leaving retraction progress from normalized animation time.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployVisualDrawer.cs`: share landing-gear deploy visual drawing between incoming and leaving.
- `Source/Rendering/Paint/ShuttleSkyfallerPaintOverlayDrawer.cs`: draw paint overlay on skyfallers without requiring a spawned map building.
- `Source/World/ModularShuttleLeaving.cs`: draw leaving deploy layers and skyfaller paint overlay.
- `Defs/WorldObjects/WorldObjectDefs_Shuttle.xml`: configure the modular shuttle world object texture.
- `Textures/World/WorldObjects/CT_ModularShuttle.png`: world map texture for the modular shuttle in flight.
- `Source/CMC_Shuttle_Extension.csproj`: include new C# files.

## Migration / Save-Load Risk

No save/load risk. This task does not add Scribe fields, Def names, XML keys, runtime state buckets, holder records, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add the three small rendering helper classes.
- Verification: Compile validates types and references.

### Milestone 2

- Action: Override `ModularShuttleIncoming.DrawAt` to draw shadow, landing gear, body, then barrel.
- Verification: Build succeeds; manual in-game check confirms visual layer order.

### Milestone 3

- Action: Update csproj and run validation.
- Verification: Run `git diff --check` and Release build.

### Milestone 4

- Action: Add incoming deployment progress gate: `ticksToImpact > 60` hides deploy layers, `60..10` transitions to visible, `<= 10` remains visible.
- Verification: Build succeeds; manual in-game check confirms overlays are hidden at first and appear near landing.

### Milestone 5

- Action: Add smoothstep-eased local offsets for incoming landing gear and barrel layers.
- Verification: Build succeeds; manual in-game check confirms the overlays slide from retracted offsets into full alignment by the final 10 ticks.

### Milestone 6

- Action: Centralize incoming deployment progress naming and draw threshold in `ShuttleSkyfallerDeployProgress`; use the `70 -> 18` tick window.
- Verification: Build succeeds and existing incoming draw behavior still routes through the same offset/draw helpers.

### Milestone 7

- Action: Add leaving deployment progress and share deploy visual drawing between incoming and leaving skyfallers.
- Verification: Build succeeds; manual in-game check confirms leaving starts fully deployed and retracts during the first part of the normalized launch animation.

### Milestone 8

- Action: Apply deploy layer Y offsets, add skyfaller paint overlay drawing for incoming/leaving, and configure the modular shuttle world object texture.
- Verification: Build and content validation succeed; manual in-game check confirms layer ordering, skyfaller paint color, and world map icon.

### Milestone 9

- Action: Replace the old CAT deploy overlay pair with `KunPengLandingGearLayer_*` and stop drawing the static barrel layer.
- Verification: Build and content validation succeed; manual in-game check confirms landing gear aligns with the new map-side underlay during both arrival and launch.

### Milestone 10

- Action: Recheck leaving animation timing after weapon-station assembly adaptation and make landing-gear retraction independent of reversed skyfaller `ticksToImpact` behavior.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 11

- Action: Make incoming/leaving skyfaller rendering helpers lazy at draw time so reflection-based skyfaller creation is not coupled to visual helper static initialization, and log unwrapped creation exceptions.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 12

- Action: Fix `ShuttleSkyfallerDeployVisualAssets` static initialization order so `RotationSuffixes` is assigned before `Shared` constructs instance arrays that depend on `RotationSuffixes.Length`.
- Verification: Release build, whitespace check, and content validation succeed.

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

Not required for holder/cargo/launch behavior; this task only changes incoming skyfaller drawing. Manual visual checks are:

- Incoming skyfaller shows landing gear in air.
- Landing gear aligns with the body and appears below it.
- Landing gear slides from the body interior into final position during the final 60 ticks.
- Deployment progress uses `ticksToImpact 70 -> 18` and hides layers at `progress <= 0.001`.
- Leaving deploy progress starts at 1 when launch animation time is 0, retracts to 0 during the first 35% of launch animation, and hides deploy layers afterward.
- Landing gear uses a slight negative draw Y offset and remains below the hull.
- Incoming and leaving skyfallers draw paint overlay above the body.
- Traveling modular shuttle world object uses `World/WorldObjects/CT_ModularShuttle` instead of falling back to a missing/question-mark visual.
- Other skyfallers are unaffected.
- No red errors during draw.

## Progress

- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3
- [x] Milestone 4
- [x] Milestone 5
- [x] Milestone 6
- [x] Milestone 7
- [x] Milestone 8
- [x] Milestone 9
- [x] Milestone 10
- [x] Milestone 11
- [x] Milestone 12

## Surprises & Discoveries

- `Skyfaller.GetDrawPositionAndRotation` and `Skyfaller.DrawDropSpotShadow` are protected and callable from `ModularShuttleIncoming`, so no Harmony fallback was needed.
- The first static overlay pass uses `ShaderDatabase.Cutout` to preserve draw-order layering around the body; Transparent can be revisited if edge quality matters.
- `ShuttleSkyfallerDeployDrawUtility.TryBuildDrawParms` can apply local overlay offsets by rotating the offset through the same body draw quaternion.
- `ShuttleSkyfallerDeployProgress` already existed from earlier phases; this stage refined it as the single incoming progress API instead of adding a duplicate file.
- `ShuttleSkyfallerDeployVisualDrawer` now owns only the reusable overlay drawing mechanics and consumes progress supplied by the skyfaller classes.
- `CT_ModularShuttleWorldObject` is the `TransportShipDef.worldObject` target for modular shuttle travel; it had an expanding icon but no explicit base world texture.
- Incoming previously consumed raw progress and applied `Smooth01` in `ModularShuttleIncoming.DrawAt`, while leaving smoothing lived inside `ShuttleSkyfallerDeployProgress`.
- After landed visual work split landing gear into `KunPengLandingGearLayer_*`, skyfaller deployment still referenced the older CAT overlay pair and no longer matched the ground view.
- Leaving skyfaller `ticksToImpact` semantics are less reliable than incoming because the launch path is reversed. Using normalized animation time is the safer source for landing-gear retraction.
- `SkyfallerMaker.MakeSkyfaller` wraps constructor/type-initialization failures as `TargetInvocationException`, so the user-facing message can hide the useful inner exception unless we unwrap/log it.
- Keeping render helper `Shared` references as static fields on the skyfaller class makes creation depend on visual helper static initialization. Lazy draw-time access keeps launch creation thinner.
- The attached game log showed the real draw-time failure after skyfaller creation succeeded: `ShuttleSkyfallerDeployVisualAssets.Shared` was declared before `RotationSuffixes`, and the constructor initialized arrays with `RotationSuffixes.Length` while that static field was still null.

## Decision Log

- Use the existing `ModularShuttleIncoming` ThingClass instead of Harmony so only this shuttle skyfaller is affected.
- Keep deployment layers static for this phase; no `ticksToImpact` progress or offset animation was added.
- Phase 2 uses progress only as a draw/no-draw gate; alpha fade and positional animation remain deferred.
- Phase 3 uses only positional offsets. Alpha fade remains deferred to avoid extra material/property-block handling until needed.
- Incoming deploy visibility is now gated by `ShouldDrawDeployLayers(progress)` with a small threshold to avoid near-zero overlay flashes.
- Leaving reuses the same deploy assets, visual drawer, layer drawer, mesh/drawLoc/rotation path, and local offsets as incoming.
- Layer sorting first uses small Y offsets: landing gear `-0.03`, barrel `+0.03`. Explicit render queues are deferred until in-game evidence says they are needed.
- Skyfaller paint overlay uses a dedicated drawer instead of `ShuttlePaintMapOverlayDrawer`, because skyfallers are not spawned map buildings.
- The skyfaller paint scheme is read from the inner shuttle's `CompModularShuttleCore.TryGetPaintSchemeForVisual`.
- `IncomingDeployProgress` and `LeavingDeployProgress` now both return final smoothed progress; skyfaller draw callers do not apply a second smoothing pass.
- `CAT_pelican_barrel_full` is no longer drawn by skyfallers. The current visual authoring keeps deployment overlays to landing gear only.
- Direction-specific `KunPengLandingGearLayer_*` textures are loaded explicitly because the deploy helper draws raw materials rather than a `Graphic_Multi`.
- Keep incoming deploy timing on ticks-to-impact so gear extends near landing, but use `TimeInAnimation` for leaving so gear retraction follows launch animation rather than reversed skyfaller tick bookkeeping.
- Do not initialize deploy/VFX drawer singletons as static fields on `ModularShuttleIncoming` or `ModularShuttleLeaving`; fetch them inside `DrawAt`.
- On leaving skyfaller creation failure, log the full exception/inner-exception chain and show the deepest exception type/message in the command failure.
- Keep static dependency fields before any static singleton construction that can touch them; `RotationSuffixes` must be initialized before `ShuttleSkyfallerDeployVisualAssets.Shared`.

## Outcome / Handoff

- Current state: Incoming and leaving skyfallers draw shadow, conditional landing gear overlay, original body, paint overlay, light overlay, and flight VFX. Incoming progress is smoothed over `ticksToImpact 70 -> 18`; leaving progress retracts over the first 35% of normalized launch animation. Skyfaller creation no longer initializes the deploy/VFX helper singletons on the skyfaller type itself, and the deploy visual asset singleton now initializes after its rotation suffix dependency.
- Verification: previous phases passed `git diff --check`, Release build, and content validation. Current static-initializer fix passed `git diff --check` with only existing CRLF conversion warnings, Release build with 0 warnings and 0 errors, and `tools\Test-ShuttleModContent.ps1` with 0 failures.
- Next step: In-game visual check for layer ordering, skyfaller paint color continuity, and landing-gear alignment during launch and arrival.
