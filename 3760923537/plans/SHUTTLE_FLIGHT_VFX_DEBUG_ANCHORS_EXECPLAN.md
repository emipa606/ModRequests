# Shuttle Flight VFX Debug Anchors

## Purpose / Big Picture

Add a DevMode-only visual calibration layer for modular shuttle skyfaller thruster anchors, prototype flame layers, launch vapor / pressure cloud overlays, and a shader-driven flame path. The outcome is a set of calibrated markers, fallback blue procedural plume placeholders, and a shader-first flame rendering path for TailMain, RearVtol, and BellyVtol drawn over incoming and leaving skyfallers without changing gameplay.

## Scope

- Add small rendering support classes under `Source/Rendering/FlightVfx/`.
- Define static KunPeng thruster anchor UVs for first-pass calibration.
- Draw colored debug markers on `ModularShuttleIncoming` and `ModularShuttleLeaving` skyfallers in DevMode.
- Draw shader-first flame layers from the calibrated anchor exits, with procedural placeholder quads as runtime fallback.
- Draw DevMode-only VTOL ground feedback under RearVtol and BellyVtol groups.
- Draw DevMode-only airflow streaks, wake bands, and sonic cloud pulses during high-speed skyfaller phases.
- Add new `.cs` files to `Source/CMC_Shuttle_Extension.csproj`.
- Add an independent `ShuttleFlameBundleProject` with a Built-in Render Pipeline shader and bundle build script for the `shuttleflame` AssetBundle.
- Prefer shader flame materials when the bundle is available and fall back to procedural placeholder flame when it is missing.

## Non-Goals

- No final authored flame art, audio, fleck, dust, mote, or gameplay-facing VFX release work.
- No XML def extension or ModSettings UI.
- No gameplay, cargo, launch transfer, arrival, controller, assembly, save/load, or runtime state changes.
- No broad Harmony patch or global skyfaller rendering hook.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Existing `Source/Rendering/SkyfallerDeploy/` small-class rendering pattern.

## Architecture Constraints

- Keep `ModularShuttleIncoming` and `ModularShuttleLeaving` thin.
- Rendering-only helpers must not read/write shuttle state or command systems.
- No save/load fields, Scribe labels, def names, cargo transfer, or launch behavior changes.
- Avoid per-frame material, texture, or collection allocation.

## Touched Files

- `Source/Rendering/FlightVfx/ShuttleThrusterKind.cs`: thruster kind enum.
- `Source/Rendering/FlightVfx/ShuttleThrusterAnchor.cs`: anchor data struct.
- `Source/Rendering/FlightVfx/ShuttleThrusterLayout.cs`: immutable-ish anchor collection wrapper.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxThrusterVisualMode.cs`: visual preset enum for flame tuning.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxThrusterVisualTuning.cs`: per-anchor flame visual offset/inset/yaw tuning data.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxThrusterVisualTuningProvider.cs`: static KunPeng visual tuning lookup.
- `Source/Rendering/FlightVfx/ShuttleKunPengThrusterLayoutProvider.cs`: static KunPeng layout.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxDrawSizeResolver.cs`: resolve skyfaller graphic draw size.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAnchorMapper.cs`: convert UV to local offset.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxDebugMaterialCache.cs`: cached colored marker materials.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxDebugDirectionDrawer.cs`: draw short local-direction debug bars.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxDebugAnchorDrawer.cs`: draw DevMode markers.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxDebugSettings.cs`: DevMode gate.
- `Source/World/ModularShuttleIncoming.cs`: thin debug draw call.
- `Source/World/ModularShuttleLeaving.cs`: thin debug draw call.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxMode.cs`: incoming/leaving VFX mode enum.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxState.cs`: per-frame flame intensities.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxProgress.cs`: evaluate placeholder flame intensity curves.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxPlaceholderMaterialCache.cs`: cached placeholder flame materials.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxFlameGeometry.cs`: base flame dimensions by anchor kind.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxPlaceholderFlameDrawer.cs`: draw DevMode placeholder flame quads.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxProceduralPlumeTextureCache.cs`: cached procedural plume alpha textures.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxFlameMeshCache.cs`: cached tapered flame meshes.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxFlameShaderPropertyIds.cs`: cached shader property IDs.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxFlameShaderParams.cs`: per-draw shader flame parameter struct.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxShaderParamResolver.cs`: translate kind/intensity/scale into flame shader parameters.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxShaderLoader.cs`: load `shuttleflame` AssetBundle and flame material templates.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxShaderMaterialCache.cs`: cache runtime shader flame materials.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxShaderAvailability.cs`: small readiness facade for shader flame rendering.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxIonParticleParams.cs`: per-particle-set deterministic draw parameters.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxIonParticleMeshCache.cs`: cached quad mesh for shader-driven pseudo particles.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxIonParticleMaterialCache.cs`: cached access to shader flame particle materials.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxIonParticleDrawer.cs`: deterministic pseudo-particle haze, filament, and tail-wisp renderer.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxGroundFeedbackTextureCache.cs`: cached procedural ground feedback textures.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxGroundFeedbackMaterialCache.cs`: cached ground feedback materials.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxGroundFeedbackProgress.cs`: ground-only near-surface coupling factors.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxGroundImpactGroup.cs`: grouped VTOL ground impact data.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxGroundImpactResolver.cs`: resolve RearVtol and BellyVtol ground impact groups.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxGroundFeedbackDrawer.cs`: draw DevMode VTOL ground glow, haze, and ring overlays.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowState.cs`: airflow layer intensities.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowProgress.cs`: evaluate high-speed airflow and sonic cloud timing.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowTextureCache.cs`: cached procedural airflow streak, wake, and sonic cloud textures.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowMaterialCache.cs`: cached airflow materials.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowBand.cs`: local airflow band data.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowBandProvider.cs`: static KunPeng airflow band layout.
- `Source/Rendering/FlightVfx/ShuttleFlightVfxAirflowDrawer.cs`: draw airflow streaks, wake bands, and sonic cloud overlays.
- `ShuttleFlameBundleProject/Assets/ShuttleFlame/Shaders/CMC_ShuttleFlame.shader`: Built-in pipeline flame shader.
- `ShuttleFlameBundleProject/Assets/ShuttleFlame/Editor/BuildShuttleFlameBundle.cs`: Unity editor build/copy script for `shuttleflame`.
- `ShuttleFlameBundleProject/Packages/manifest.json`: minimal Unity package manifest.
- `ShuttleFlameBundleProject/ProjectSettings/ProjectVersion.txt`: Unity editor version record.

## Migration / Save-Load Risk

No save/load risk. This task adds only transient DevMode rendering helpers and no persisted fields, Scribe labels, def names, runtime buckets, holder records, or world object payload data.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add FlightVfx anchor data, layout, UV mapper, draw-size resolver, material cache, and debug drawer.
- Verification: Code compiles and classes do not allocate materials/lists per frame.

### Milestone 2

- Action: Wire incoming/leaving `DrawAt` after existing body, paint, and deploy overlay drawing.
- Verification: Existing draw order remains unchanged except final DevMode marker overlay.

### Milestone 3

- Action: Add compile includes and run validation.
- Verification: `git diff --check` and Release build.

### Milestone 4

- Action: Add DevMode-only placeholder flame quads driven by incoming/leaving animation progress.
- Verification: Release build passes and debug markers still draw last.

### Milestone 5

- Action: Add DevMode-only VTOL ground feedback overlay for RearVtol and BellyVtol grouped impact points.
- Verification: Release build passes; overlay draws between drop spot shadow and under-hull flame without touching dust, fleck, mote, shader, or gameplay systems.

### Milestone 6

- Action: Add DevMode-only airflow / sonic cloud prototype layer for high-speed leaving and incoming phases.
- Verification: Release build passes; airflow draws after over-hull plume and before debug markers without touching ground feedback, plume curves, anchors, shader, asset bundle, fleck, mote, or gameplay systems.

### Milestone 7

- Action: Disable ground feedback drawing and strengthen the airflow / sonic cloud prototype for high-speed phases.
- Verification: Release build passes; incoming/leaving no longer call ground feedback drawing, while airflow still draws after over-hull plume and before debug markers.

### Milestone 8

- Action: Replace the unsuitable streak-style airflow draw call with a DevMode-only launch vapor / pressure cloud prototype.
- Verification: Release build passes; incoming/leaving no longer call ground feedback or airflow drawers, and now call launch vapor after over-hull plume and before debug markers.

### Milestone 9

- Action: Add shader-first flame rendering for TailMain, RearVtol, and BellyVtol while retaining placeholder procedural plume fallback.
- Verification: Release build passes; shader template loader is isolated to the `shuttleflame` bundle and existing anchor/geometry/progress draw pipeline remains intact.

### Milestone 10

- Action: Tune shader flame shape and colors toward an ion-engine cylinder-plus-cone plume with stronger axial motion.
- Verification: Release build passes; shader source requires rebuilding the `shuttleflame` AssetBundle before in-game visual validation.

### Milestone 11

- Action: Narrow the shader flame profile, reduce over-saturated cyan tint, and make axial flow pulses more visible after screenshot review.
- Verification: Release build passes; updated shader source still requires rebuilding the `shuttleflame` AssetBundle before in-game visual validation.

### Milestone 12

- Action: Add TailMain root halo, root-hotspot shader emphasis, and subtle per-VTOL nozzle phase/length/intensity variation.
- Verification: Release build passes; updated shader source still requires rebuilding the `shuttleflame` AssetBundle before in-game visual validation.

### Milestone 13

- Action: Replace wedge-like flame meshes with profiled cylinder-plus-cone plume meshes, upgrade the Built-in shader to additive ion plume dynamics, and add deterministic pseudo-particle haze/filament/wisp layers on the shader path.
- Verification: Release build passes; `git diff --check` passes; shader source still requires rebuilding the `shuttleflame` AssetBundle before in-game visual validation.

### Milestone 14

- Action: Add per-anchor flame visual tuning and separate TailMain/Belly VTOL visual presets to fix short main plumes, upper TailMain origin alignment, and belly plume perspective.
- Verification: Release build passes; `git diff --check` passes.

### Milestone 15

- Action: Polish TailMain root/tip subtly and further compact Belly VTOL with stronger inset, shorter layers, blunter profile, and faster alpha falloff.
- Verification: Release build passes; `git diff --check` passes; shader source still requires rebuilding the `shuttleflame` AssetBundle before in-game visual validation.

### Milestone 16

- Action: Verify all four bottom VTOL anchors are still defined and drawn, then make Belly VTOL even shorter/more inset while boosting its local readability so the two belly plumes are not lost.
- Verification: Release build passes; `git diff --check` passes; shader source still requires rebuilding the `shuttleflame` AssetBundle before in-game visual validation.

### Milestone 17

- Action: Replace incoming flame curves with staged landing behavior: approach TailMain, braking handoff to Rear/Belly VTOL, hover capture, vertical descent, and touchdown flare.
- Verification: Release build passes; `git diff --check` passes.

### Milestone 18

- Action: Fix incoming flame visibility by adding TailMain and Belly VTOL landing floors, decoupling draw visibility from length/width scaling, and boosting Belly width/glow through late landing.
- Verification: Release build passes; `git diff --check` passes.

### Milestone 19

- Action: Add DevMode diagnostic proof for missing bottom VTOL plumes: enable anchor markers, log layout counts once, log per-anchor draw/skip decisions once, and add a gated force-visible thruster mode.
- Verification: Release build passes; `git diff --check` passes.

### Milestone 20

- Action: Keep all four bottom VTOL anchors, route RearVtol and BellyVtol through a shared `BellyParallel` visual preset, add visible plume start offsets and minimum visible sizes so the forward belly nozzles are not hidden under the hull.
- Verification: Release build passes; `git diff --check` passes.

### Milestone 21

- Action: Make the four bottom VTOL plumes reliably readable in top-down landing view by lengthening the bottom plume geometry, adding stronger forward Belly visible-start compensation, and raising late-landing bottom intensity/width floors without changing TailMain anchors or gameplay.
- Verification: Release build passes; `git diff --check` passes.

### Milestone 22

- Action: Close the temporary thruster calibration diagnostics by default and revise incoming TailMain behavior so the main plume remains visible through landing, gradually shortens, and only cuts out at touchdown.
- Verification: Release build passes; `git diff --check` passes.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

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
- [x] Milestone 13
- [x] Milestone 14
- [x] Milestone 15
- [x] Milestone 16
- [x] Milestone 17
- [x] Milestone 18
- [x] Milestone 19
- [x] Milestone 20
- [x] Milestone 21
- [x] Milestone 22

## Surprises & Discoveries

- `git diff --stat` does not include untracked files; use `git status --short`
  to confirm the new `Source/Rendering/FlightVfx/` files until they are staged.
- `Skyfaller.TimeInAnimation` is protected, so standalone VFX helpers cannot read it directly. Placeholder VFX progress now derives a public approximation from `ticksToImpact`, `LeaveMapAfterTicks`, and `ticksToImpactRange.max`.

## Decision Log

- Use static layout data instead of XML/config for the first calibration pass to avoid gameplay and Def churn.
- Draw debug anchors only after deploy overlays and paint overlay so the markers are visible as a topmost calibration layer.
- Cache marker materials through `MaterialPool` in an instance cache instead of creating materials during `DrawAt`.
- Keep direction bars in a separate drawer so `ShuttleFlightVfxDebugAnchorDrawer` remains a small coordinator.
- Use `ShaderDatabase.MetaOverlay` for debug marker visibility when available, with `Transparent` as fallback.
- Keep second-stage flame quads DevMode-only because the prototype uses simple colored rectangles instead of final authored VFX.
- Place placeholder flame centers half a flame length away from the anchor exit so the quads extend outward instead of being centered on the nozzle.
- Keep third-stage ground feedback DevMode-only and independent from any vanilla or def-driven dust so it can be tuned without changing existing dust behavior.
- Group RearVtol and BellyVtol anchors into two averaged ground impact regions instead of drawing four large circles.
- Use cached procedural textures and cached materials for ground glow/haze/ring layers; strength is expressed through scale and draw gating rather than per-frame material mutation.
- Separate ground feedback coupling from VTOL plume intensity so glow/ring decay quickly after takeoff while the plume itself can remain visible.
- Use a cached `MaterialPropertyBlock` in the ground feedback drawer to modulate per-layer alpha without creating materials per frame.
- Keep airflow independent from TailMain and VTOL plume rendering: airflow bands are placed along hull-side UVs and sonic cloud uses the AirflowReference anchor.
- Draw airflow after over-hull plume and before debug markers so it reads as a high-speed overlay while preserving calibration marker visibility.
- Use cached procedural textures and cached materials for airflow streak, wake, and sonic cloud layers; alpha is modulated through a cached `MaterialPropertyBlock`.
- Leave ground feedback classes in source but remove the `Incoming`/`Leaving` draw calls for now because the ground ring is not the current core visual target.
- Strengthen airflow via timing, band layout, procedural texture alpha, material alpha, and larger sonic cloud scale instead of changing TailMain/VTOL plume anchors or flame curves.
- Leave old airflow and ground feedback helper classes in source but remove both draw calls from `Incoming`/`Leaving`; the active prototype is now launch vapor / pressure cloud.
- Model launch vapor as emitter-based soft procedural cloud layers near rear edges and belly edges instead of high-speed streak lines.
- Use deterministic sine/cosine turbulence in cached procedural textures so vapor has cloud variation without per-frame randomness or external assets.
- Use a separate `shuttleflame` AssetBundle and material templates instead of reusing paint or surface shield bundles.
- Keep `ShuttleFlightVfxPlaceholderFlameDrawer` as the public flame drawer, but make it shader-first internally so incoming/leaving draw calls remain thin.
- Use runtime `new Material(template)` copies and per-draw `MaterialPropertyBlock` values; never mutate shared template materials during skyfaller drawing.
- Require shader flame material templates to expose the expected flame property set, otherwise warn once and fall back to procedural placeholder plumes.
- Keep the flame shader in Unity Built-in Render Pipeline ShaderLab/CGPROGRAM form for RimWorld-compatible Unity 2021/2022-era projects.
- Move shader flame geometry away from wedge-shaped tapered meshes; use rectangular bounds and let the shader define the cylinder body and conical tip through alpha.
- Shift flame color parameters toward ion-engine cyan, electric blue, and subtle violet fringe rather than the previous softer blue plume.
- Keep shader runtime material tint neutral white so template material color does not multiply the shader into an over-saturated cyan.
- Use separate shader layer multipliers so shader flame can be narrower without degrading the procedural fallback shape.
- Draw a short, low-intensity TailMain halo layer before the main glow/core layers to add root volume without thickening the whole tail plume.
- Add tiny per-nozzle phase, intensity, and length offsets to VTOL anchors so the four bottom plumes do not move in lockstep.
- Keep violet fringe constrained to the thinnest outer edge while root hotspots lerp toward the white-blue core color.
- Use segmented profiled plume meshes so TailMain and VTOL read as a short cylindrical core transitioning into a conical fade instead of a flat tapered board.
- Reuse the existing flame shader material templates for pseudo particles in the first version; no extra particle shader or bundle asset is required.
- Generate pseudo particles deterministically from anchor id, UV, index, and tick instead of storing particle state, avoiding save/load and collection allocation risk.
- Draw shader-path pseudo particles only when shader materials are available; if the `shuttleflame` bundle is missing or unsupported, skip particles and keep the procedural plume fallback.
- Remove launch vapor draw calls from incoming/leaving for the current flame-only pass while leaving the helper classes in source for later reuse.
- Keep physical thruster anchor UVs unchanged and apply nozzle-specific visual offset/inset/yaw through a separate tuning provider so calibration data and visual art tweaks remain separate.
- Use `TailMainUpper` local visual offset instead of moving the anchor to correct the upper main plume centerline.
- Give Belly VTOL a shorter base length, shorter layer multipliers, tighter mesh profile, origin inset, and small yaw offset so it reads as a short underside ion leak rather than an edge-mounted spike.
- Keep TailMain length/position stable for polishing; use a slightly brighter root hotspot and earlier tip fade instead of shape changes.
- Further shorten Belly VTOL by reducing base length and layer multipliers, then soften the perceived tip by using a blunter mesh tip plus earlier shader alpha fade.
- Increase Belly VTOL origin inset to hide more of the root under the hull, reducing the edge-spike read.
- Keep the four bottom VTOL anchors as two `RearVtol` and two `BellyVtol` anchors; the missing-plume symptom appears to be visual occlusion/readability rather than an anchor or branch omission.
- Slightly raise Belly VTOL per-anchor intensity while shortening length further, so both belly plumes remain readable despite deeper inset and under-hull occlusion.
- Use a fatter Belly root and blunter tip mesh plus earlier shader tip fade to remove the blue-needle read without making the plume longer.
- Treat incoming landing as staged flight behavior rather than a simple TailMain fade and VTOL ramp: TailMain dominates approach, RearVtol starts braking first, BellyVtol takes over later, and touchdown adds a short flare.
- Add width, ground coupling, flicker, stabilizer, and touchdown fields to `ShuttleFlightVfxState` so drawers can consume richer stage data without moving phase logic into `ModularShuttleIncoming`.
- Use deterministic per-anchor stabilizer pulses in the flame drawer instead of random noise, preserving no-allocation/no-save-state rendering.
- Make near-ground incoming VTOL shorter and wider through state length/width scales so Belly plumes do not become long spikes during descent.
- Keep draw early-return threshold low and intensity-based so short/compact landing plumes do not disappear just because length or width scales are small.
- Use incoming-specific visibility floors: TailMain remains visible through early/mid landing, while Belly VTOL has late-landing minimum intensity floors without lengthening the plume.
- Make Belly landing visibility come from intensity and width/glow boosts rather than longer geometry, preserving the short underside-plume read.
- Diagnose missing VTOL plumes with explicit evidence before further art tuning: markers are temporarily enabled, layout counts are logged once, and draw/skip decisions are logged per anchor/mode/path once.
- Keep `ForceVisibleThrusters` as a gated DevMode constant defaulting to false; when enabled it forces under-hull Rear/Belly plumes to intensity 1, length 0.8, width 0.25, and visible y offset 0.20 for occlusion tests.
- Preserve the calibrated four-anchor bottom layout and fix the missing forward plumes in visual tuning: both RearVtol and BellyVtol now share a `BellyParallel` mode instead of using separate rear/belly perspective rules.
- Use per-anchor visible start offsets and minimum visible sizes for bottom plumes so the physical nozzle can remain under-hull while the readable ion plume starts just outside the occluding hull edge.
- Keep the first `BellyParallel` pass fully parallel with no yaw offset; if later screenshots need a fake perspective pass, it should be added uniformly to all four bottom plumes rather than only to the forward nozzles.
- Prefer top-down readability for the bottom VTOL pass: the forward Belly nozzles now get stronger visible start offset and minimum length/width, while all bottom nozzles receive longer geometry and late-landing intensity floors so four separate plumes remain visible.
- Keep the forward-Belly fix in visual tuning and draw floors rather than moving anchors or merging nozzles; debug markers continue to represent the physical calibrated nozzle positions.
- Disable calibration diagnostics by default after confirming the four bottom VTOL anchors exist: marker drawing, layout count logs, per-anchor draw logs, and force-visible plumes remain code-gated but opt-in only.
- Incoming TailMain should not be treated as replaced by VTOL. It now uses a separate monotonic shortening curve with intensity and length floors until the final touchdown cut.

## Outcome / Handoff

- Current state: FlightVfx debug anchor helpers, procedural plume fallback layers, inactive prototype helper classes, shader-first flame rendering helpers, deterministic pseudo particles, per-anchor visual tuning, staged incoming landing flame curves, landing visibility floors, and missing-VTOL diagnostics are implemented. Incoming/leaving skyfallers now draw only the focused flame path plus the optional debug anchor drawer; launch vapor draw calls were removed for this flame-only pass. Flame drawing still uses the calibrated anchors, under-hull VTOL before the body, and tail-main after paint/barrel, but now first attempts to load `Assets/AssetBundles/shuttleflame` material templates and draw shader-driven halo/glow/core plume layers plus deterministic pseudo-particle haze, filaments, and tail wisps. Calibration diagnostics are now default-off: marker drawing, layout count logs, draw decision logs, and force-visible plumes require explicit constants to be enabled again. RearVtol and BellyVtol share the `BellyParallel` visual preset, with visible plume start offsets and minimum visible sizes to keep all four bottom plumes readable without deleting anchors or merging nozzles. The forward Belly plumes are intentionally compensated more strongly than RearVtol through a larger visible start offset, min visible length/width, and incoming visibility floor. Incoming TailMain now remains present through the landing arc, shortening and dimming gradually until the final touchdown cut instead of disappearing when VTOL takes over.
- Verification: `git diff --check` passed with only line-ending warnings; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after adding the missing-VTOL diagnostic gates and logs.
- Next step: run RimWorld in DevMode and inspect marker count/logs. If markers/log counts show RearVtol=2 and BellyVtol=2 but only two flames are visible, temporarily set `ForceVisibleThrusters = true` in `ShuttleFlightVfxDebugSettings` to prove whether the missing plumes are occluded/too short rather than missing anchors.

## Update: Independent Vapor Envelope

Progress:
- [x] Add independent `ShuttleVaporBundleProject` for the `shuttlevapor` AssetBundle.
- [x] Add isolated `Source/Rendering/FlightVfx/Vapor/` C# module.
- [x] Wire vapor drawing after over-hull flame and before debug markers.
- [x] Keep `ShuttleFlameBundleProject`, `shuttleflame`, and flame loader/cache untouched.

Decision Log:
- Rebuild vapor as an isolated module instead of sharing or renaming the flame pipeline: `ShuttleVaporBundleProject` owns `shuttlevapor`, and `Source/Rendering/FlightVfx/Vapor/` owns vapor loader/cache/layout/drawer code.
- Keep flame and vapor failure modes independent: missing `shuttlevapor` disables vapor only, while flame continues through the existing `shuttleflame` shader path or procedural fallback.
- Use localized vapor anchors on rear pod shoulders, pod-root curls, side-edge ribbons, nose mist, and tail-nozzle outer wake regions rather than a full-hull outline.

Verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `git diff --check` passed with only line-ending warnings.

Outcome:
- Current state: `ShuttleVaporBundleProject` contains `CMC_ShuttleVapor.shader`, `CT_ShuttleVapor.mat`, and `BuildShuttleVaporBundle.cs`. Runtime vapor loads only `Assets/AssetBundles/shuttlevapor`; vapor material absence skips vapor without affecting flame. Incoming/leaving skyfallers call the vapor drawer as a thin optional visual layer after over-hull flame rendering.
- Next step: open `ShuttleVaporBundleProject` in Unity 2022.3.35f1, run `CeleTech/Build Shuttle Vapor Bundle`, and verify `Assets/AssetBundles/shuttlevapor` exists before in-game VFX tuning.

Visual Language Update:
- Reduced the active vapor layout to four strong hull-edge anchors: upper/lower rear pod shoulders and upper/lower pod-root curls.
- Shifted vapor colors to low-saturation gray-white / pale cyan-white and slowed the transform/noise pulse to avoid energy-shield or ion-glow readings.
- Reworked the vapor shader mask from a complete round bubble into overlapping broken lobes with stronger edge breakup, so it reads more like attached condensation cloud.
- Verification after this update: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with only line-ending warnings. `ShuttleFlameBundleProject` has no diff.

Quality Profile Update:
- Added `ShuttleVaporQuality` with `Off`, `Low`, `Medium`, and `High` values.
- Added `ShuttleVaporQualityProfile` to control max anchors, max detail anchors, detail layer use, alpha multiplier, motion multiplier, max patch scale, and shader quality mode.
- Current development default is `High` through `ShuttleVaporQualityProvider.CurrentProfile`; future settings UI only needs to change the quality enum source.
- Drawer now consumes a profile from incoming/leaving skyfallers. `Off` returns before material loading, Low draws 2 anchors, Medium draws 4 anchors, and High draws up to 8 base anchors plus up to 4 detail layers.
- Verification after this update: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with only line-ending warnings. `ShuttleFlameBundleProject` still has no diff.

Vapor Module Audit Fixes:
- Reused the existing `ShuttleVaporBundleProject`; no second vapor project was created and `ShuttleFlameBundleProject` remains untouched.
- Fixed the vapor motion scaling so `_TimePhase` uses real tick time while `MotionMultiplier` only scales flow, vortex, and warp parameters.
- Split the old max patch scale semantics into `SizeMultiplier` and `MaxAnimationScale`; Low/Medium/High now adjust size and animation limits independently.
- Added `QualityRank` to vapor anchors so Low/Medium/High selection no longer depends on array order.
- Moved vapor drawing before over-hull flame so condensation does not cover the bright plume path.
- Kept debug anchor drawing behind the default-off `ShouldDrawThrusterAnchors` gate.
- Added a `ShuttleVaporBundleProject/.gitignore` to keep Unity cache/output folders out of source control.
- Verification after this audit: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with only line-ending warnings. `ShuttleFlameBundleProject` still has no diff.

Vapor Visibility / Bundle Fixes:
- Corrected vapor dissolve defaults away from `1f`: ShoulderPuff now uses `0.48`, CurlPuff `0.44`, EdgeRibbon `0.54`, and NoseMist `0.62`, with low-intensity vapor becoming slightly more broken rather than disappearing.
- Kept `_MotionMultiplier` as a neutral shader property value of `1f`; C# pre-applies profile motion to flow, vortex, and warp parameters to avoid double application.
- Confirmed the current vapor shader does not use `_NoiseTex`; the bundle remains procedural-noise based, so no noise texture contract is required for this version.
- Added explicit `Prefs.DevMode` guards around optional debug-anchor calls in incoming/leaving draw paths.
- Rebuilt `Assets/AssetBundles/shuttlevapor` with Unity `2022.3.35f1`; the generated bundle header reports `UnityFS ... 2022.3.35f1`.
- Verification after this fix: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with only line-ending warnings. `ShuttleFlameBundleProject` still has no diff.

Vapor Visibility Diagnostics Update:
- Progress:
  - [x] Rechecked the runtime bundle file: `Assets/AssetBundles/shuttlevapor` exists, matches `ShuttleVaporBundleProject/BuildOutput/shuttlevapor` by SHA256, and the bundle manifest lists `Assets/ShuttleVapor/Shaders/CMC_ShuttleVapor.shader` plus `Assets/ShuttleVapor/Materials/CT_ShuttleVapor.mat`.
  - [x] Confirmed `ShuttleFlightVfxVaporBundleContract.BundleName` remains `shuttlevapor` and `MaterialName` remains `CT_ShuttleVapor`.
  - [x] Confirmed the shader source exposes all properties required by `SupportsRequiredProperties`; the current shader still does not use `_NoiseTex`.
  - [x] Added DevMode once-only vapor diagnostics for bundle path/load status, template material and shader names, material availability, missing reasons, envelope timing, quality profile, anchor filter/draw decisions, mesh diagnostics, and `Graphics.DrawMesh` execution.
  - [x] Added `ShuttleFlightVfxVaporDebugSettings.ForceVisibleVapor`, default false, to force envelope intensity 1, High quality, the first four anchors, visible y lift, strong debug alpha, and diagnostic pink-white color without touching flame code.
- Touched files:
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporDebugSettings.cs`: DevMode-only vapor diagnostic gates.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporBundleLoader.cs`: once-only bundle/material load diagnostics.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporMaterialCache.cs`: missing property listing and material-ready diagnostics.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporDrawer.cs`: draw/progress/anchor/mesh/draw-call diagnostics and force-visible path.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporProgress.cs`: expose normalized animation time for diagnostics.
  - `Source/World/ModularShuttleIncoming.cs` and `Source/World/ModularShuttleLeaving.cs`: pass protected `TimeInAnimation` into the vapor drawer for logging.
  - `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new debug settings file.
- Decision Log:
  - Do not modify `ShuttleFlameBundleProject`, flame shader/material/loader, or flame draw path for this vapor investigation.
  - Do not change vapor anchors, colors, ordinary alpha curves, or timing while the main question is whether vapor draw executes.
  - Keep `ForceVisibleVapor` opt-in and DevMode-gated; the default runtime path remains ordinary High-quality vapor.
  - Do not add a `_NoiseTex` contract because the current shader is procedural-noise based and neither shader nor material references a texture input.
  - Do not run the solid-white fragment shader test until runtime logs show material/mesh/draw calls are executing but the rendered result remains invisible.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing line-ending warnings.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Outcome:
  - Current state: DevMode RimWorld logs should now answer whether `VaporDrawer.Draw` is called, whether `profile.ShouldDraw` and `CanDraw` pass, what material availability is, what normalized vapor progress/envelope evaluates to, which anchors enter `DrawAnchor`, whether meshes are valid, and whether `Graphics.DrawMesh` executes.
  - Next step: run RimWorld in DevMode, perform a leaving/incoming shuttle animation, inspect the `[CeleTech.Shuttle] ShuttleFlightVfxVapor` log lines, and only then choose between progress/alpha/dissolve/shader-mask fixes or a lower-level bundle/material/mesh/draw-call fix.

Vapor Strength / Visibility Fix:
- Progress:
  - [x] Switched the active vapor envelope to use `TimeInAnimation` passed by incoming/leaving skyfallers instead of deriving the primary normalized time from `ticksToImpact` / `LeaveMapAfterTicks`.
  - [x] Expanded the Leaving envelope to appear from `0.06..0.18`, sustain through the high-speed span, and fade from `0.86..0.98`, with a peak near `1.0`.
  - [x] Expanded the Incoming envelope to appear from `0.08..0.20`, fade from `0.58..0.78`, and peak around `0.85`.
  - [x] Added a visual envelope floor of `0.22` after the raw envelope passes the normal `MinIntensity` gate, so early valid vapor no longer draws with alpha effectively pinned to zero.
  - [x] Raised base alpha while keeping the low-saturation gray-white / pale cyan-white color language: ShoulderPuff `0.34`, CurlPuff `0.30`, EdgeRibbon `0.16`.
- Decision Log:
  - Do not continue bundle/material investigation because runtime logs already proved `draw:mesh`.
  - Keep early returns based on the raw envelope, but use a separate `visualEnvelope` for shader alpha so the valid phase starts visibly.
  - Keep colors unchanged to avoid turning condensation vapor into a blue energy-field read.
  - Leave anchor layout unchanged for this pass; the core four rank 0/1 anchors should now dominate naturally through higher Shoulder/Curl alpha, while rank 2 anchors remain secondary.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: vapor progress and alpha now target a sustained visible Leaving high-speed band and a stronger Incoming arrival band. Logs now include both raw `envelopeIntensity` and `visualEnvelope`, so the next DevMode pass can verify that `finalIntensity` no longer sits around `0.01`.

Vapor Core Shape / Leaving Duration Update:
- Progress:
  - [x] Widened the Leaving vapor envelope while keeping `TimeInAnimation` as the primary progress source: appear `0.05..0.16`, sustain through the middle of the animation, fade `0.88..0.98`, with the active floor lerping from `0.45` to `1.0`.
  - [x] Raised the post-gate visual envelope floor from `0.22` to `0.28` so valid vapor remains readable as it enters the active high-speed phase.
  - [x] Enlarged the four core rear-shoulder/root-curl anchors and moved their centers slightly toward the hull edge so the vapor overlaps the side-pod outline instead of floating outside it.
  - [x] Reduced `QualityRank=2` EdgeRibbon and TailNozzleOuterWake strengths to background levels for the current tuning pass.
  - [x] Raised core alpha without shifting color language: ShoulderPuff `0.40`, CurlPuff `0.34`, EdgeRibbon remains a subdued `0.16`.
- Decision Log:
  - Keep Incoming behavior unchanged for this pass; the user-visible issue is the Leaving vapor only flashing briefly.
  - Do not add nose mist, new anchors, stronger blue tint, or more complex shader motion until the four core rear vapor patches read correctly.
  - Keep High quality capable of selecting all anchors, but make the four rank 0/1 anchors the dominant visual source by size, alpha, and strength.
  - Move core UVs only slightly inward/forward so they remain tied to the existing rear-pod shoulder/root concept rather than becoming a new layout pass.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
  - Outcome:
  - Current state: Leaving vapor should persist through a longer high-speed span, read primarily from the two rear shoulder puffs and two pod-root curl puffs, and overlap hull edges more visibly while staying gray-white / pale cyan-white.

Vapor Calibration Overlay Update:
- Progress:
  - [x] Added a DevMode-only `CalibrationMode` gate in `ShuttleFlightVfxVaporDebugSettings`; it is temporarily enabled for this calibration pass and should be set false when final shader vapor is restored.
  - [x] Added a vapor calibration material cache with white center, green tangent, blue normal, yellow outline, and red root-edge materials.
  - [x] Added `ShuttleFlightVfxVaporCalibrationDrawer` to draw only the four core anchors as simple overlay geometry: center cross, tangent arrow, outward normal arrow, ellipse outline, and hull-side root edge.
  - [x] Routed `VaporDrawer` so CalibrationMode bypasses the final dynamic vapor shader and returns after drawing the overlay.
  - [x] Added per-anchor `LocalOffset` support and centralized the four core anchor tuning values in `ShuttleFlightVfxVaporLayoutProvider` as `UvX/UvY`, `LocalOffsetX/LocalOffsetY`, `LocalRotationDeg`, `BaseSizeX/BaseSizeY`, and `Strength` constants.
  - [x] Kept EdgeRibbon, TailNozzleOuterWake, and NoseMist out of calibration overlay for this first pass.
- Decision Log:
  - Use overlay line geometry and cached debug materials instead of vapor material/shader so calibration is about position, tangent, normal, root edge, and patch size only.
  - Keep CalibrationMode behind `Prefs.DevMode`; it is intentionally temporary and must be turned off after the four core anchors are calibrated.
  - Derive outward normal from the anchor's tangent and upper/lower UV side for now; this keeps first-pass controls small while still making normal direction visible.
  - Add `LocalOffset` as a real anchor parameter consumed by both calibration and final drawing, so calibration edits carry directly into the shader vapor path after the overlay is disabled.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
  - Outcome:
  - Current state: with DevMode enabled, `CalibrationMode = true` in `ShuttleFlightVfxVaporDebugSettings` replaces the vapor shader effect with four clear calibration overlays for the rear shoulder/root anchors. Use the centralized constants in `ShuttleFlightVfxVaporLayoutProvider` to tune center position, long-axis angle, and patch size before returning to final vapor alpha/duration/dynamic work.

Vapor Calibration Geometry Semantics Fix:
- Progress:
  - [x] Replaced the old patch-center anchor interpretation with explicit `RootTextureUv`, `CenterOffsetLocal`, `LengthAxisDeg`, and `OutwardNormalDeg` fields on `ShuttleFlightVfxVaporAnchor`.
  - [x] Updated final vapor drawing to compute `patch center = root point + outward normal * center offset`, so calibration edits now drive the actual vapor shader path after CalibrationMode is disabled.
  - [x] Updated calibration overlay so red marks are true root point/root edge, white marks the patch center, green shows the real final mesh length axis, and blue shows the explicit outward normal.
  - [x] Rotated ShoulderPuff length axes near the shuttle's left/right longitudinal direction instead of the previous near-vertical orientation.
  - [x] Moved RootCurl roots to the side-pod/main-hull connection grooves instead of the top body plane or belly/VTOL region.
- Decision Log:
  - Keep calibration focused on four core anchors only; EdgeRibbon, TailNozzleOuterWake, and NoseMist remain hidden from calibration overlay.
  - Do not alter alpha, shader noise, colors, duration, or dynamic motion in this pass.
  - Treat `LengthAxisDeg` as the final mesh long-axis orientation because vapor quads are scaled as `new Vector3(width, 1f, length)`, making local Z the long axis.
  - Treat `OutwardNormalDeg` as the root-to-center expansion direction, visible in calibration and consumed by final draw placement.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
  - Outcome:
  - Current state: CalibrationMode now distinguishes hull root from vapor center and should make it clear whether each core patch is attached to the intended hull edge/groove, whether its long axis follows the shuttle's left/right airflow direction, and whether its outward normal expands away from the hull.

Vapor Calibration Position Micro-Tune:
- Progress:
  - [x] Moved `UpperRearPodOuterShoulder` slightly right/inward and downward, and reduced its root-to-center outward offset so the red root edge should sit closer to the upper rear pod hull outline.
  - [x] Moved `LowerRearPodOuterShoulder` right/inward and upward more strongly, and reduced its outward offset to better mirror the upper shoulder instead of floating below the hull.
  - [x] Moved both `UpperPodRootCurl` and `LowerPodRootCurl` left toward the rear pod/main-hull seam.
  - [x] Reduced RootCurl patch size and center offset so the curls read as seam-local calibration patches instead of mid-body EdgeRibbon-style strips.
- Decision Log:
  - Preserve current length-axis rotations because the previous calibration showed the long axes are now broadly aligned with the shuttle's left/right direction.
  - Do not change vapor alpha, shader, dynamic motion, color, duration, or secondary anchors in this pass.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: Calibration overlay should now show shoulder root edges closer to the rear pod outer hull and root-curl roots closer to the rear pod seam, with the lower patches less likely to read as belly/VTOL vapor.

Vapor Lower Anchor Calibration Micro-Tune:
- Progress:
  - [x] Kept current core patch length-axis rotations frozen.
  - [x] Moved `LowerRearPodOuterShoulder` upward, slightly right/inward, and reduced root-to-center offset so its root edge should attach more tightly to the lower rear pod hull outline.
  - [x] Moved `LowerPodRootCurl` slightly left/rear and upward, and reduced root-to-center offset so it should read closer to the lower rear pod/main-hull seam instead of the belly VTOL area.
  - [x] Left upper anchors, alpha, duration, shader noise, color, and dynamic motion unchanged.
- Decision Log:
  - Treat this as a position-only calibration pass; preserve the already-correct long-axis orientation and avoid any final vapor art tuning.
  - Adjust lower root UVs and center offsets rather than adding anchors or changing calibration overlay semantics.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: the next DevMode calibration overlay pass should show the lower shoulder/root-curl pair closer to the upper pair's mirror relationship, with less visual overlap into the lower belly/VTOL region.

Vapor Core Shader Restore:
- Progress:
  - [x] Froze the four calibrated core anchor positions, rotations, outward normals, center offsets, and base sizes.
  - [x] Set `CalibrationMode` default to false while keeping the overlay code available behind the DevMode switch.
  - [x] Restored the normal vapor shader draw path by default.
  - [x] Filtered normal vapor drawing to the four calibrated core anchors only: upper/lower rear pod shoulders and upper/lower pod-root curls.
  - [x] Disabled temporary detail-layer drawing for this core tuning pass so visibility can be judged from the main four patches only.
  - [x] Tuned only core strengths and the High size multiplier into the requested initial visibility range; alpha, dissolve, color, progress timing, shader noise, and anchor geometry remain unchanged.
- Decision Log:
  - Keep EdgeRibbon, TailNozzleOuterWake, and NoseMist present in the layout data but hidden from the draw path until the rear shoulder/root-curl vapor reads correctly.
  - Do not continue calibration overlay rendering during normal testing; re-enable it only when position review is needed.
  - Keep `TimeInAnimation` as the vapor progress source and preserve the existing Leaving envelope/visual floor.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: the next in-game DevMode pass should show final shader vapor from only four core rear patches, with shoulder puffs as the main visual and root curls as supporting attached condensation.

Vapor Four-Core Formal V1:
- Progress:
  - [x] Kept the four calibrated core anchor spatial layout values frozen: root UVs, center offsets, length axes, outward normals, and base sizes are unchanged.
  - [x] Added per-anchor `SizeMultiplier` so visible vapor volume can be tuned without moving calibrated roots or changing stored base sizes.
  - [x] Set ShoulderPuff anchors to `Strength=1.00` and `SizeMultiplier=1.10`; set PodRootCurl anchors to `Strength=0.86` and `SizeMultiplier=0.92`.
  - [x] Updated ShoulderPuff shader parameters to `Alpha=0.40`, `Dissolve=0.46`, lower noise scale, slower flow, and restrained vortex/warp values.
  - [x] Updated CurlPuff shader parameters to `Alpha=0.32`, `Dissolve=0.43`, smaller/tighter noise, and slightly more active but controlled curl motion.
  - [x] Changed High vapor quality to four anchors, no detail layer, no global size/alpha boost, and max quality rank 1 for this focused tuning pass.
  - [x] Kept `CalibrationMode=false` by default and kept secondary anchors hidden from the normal draw path.
- Decision Log:
  - Treat this as the first formal vapor shader pass after calibration, not another anchor placement pass.
  - Use kind-level shader parameters for ShoulderPuff and CurlPuff, with per-anchor strength and size multipliers for the four calibrated anchors.
  - Keep EdgeRibbon, TailNozzleOuterWake, and NoseMist disabled until the four core patches read as visible attached condensation.
  - Keep Leaving driven by `TimeInAnimation` and preserve the wide Leaving envelope plus `visualEnvelope` floor of `0.28`.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: final vapor shader mode should draw only the two shoulder puffs and two root curls, with larger shoulder clouds, smaller root curls, low-saturation gray/cyan-white color, and reduced dissolve/noise masking.

Vapor V2 Readability Pass:
- Progress:
  - [x] Kept all four core anchor placement values frozen: root UVs, center offsets, length axes, outward normals, and base sizes were not changed.
  - [x] Increased ShoulderPuff readability: `Alpha=0.62`, `Strength=1.10`, `SizeMultiplier=1.24`, `Dissolve=0.36`, brighter low-saturation gray/cyan-white color, lower softness, and lower edge feather.
  - [x] Weakened RootCurl as support: `Alpha=0.26`, `Strength=0.72`, `SizeMultiplier=0.88`, `Dissolve=0.42`, and softer low-saturation gray/cyan-white color.
  - [x] Raised the visual envelope floor from `0.28` to `0.45` while keeping early returns based on raw `envelopeIntensity`.
  - [x] Raised the Leaving mid-band floor from `0.45` to `0.65` with the same `TimeInAnimation` timing window.
  - [x] Checked the vapor shader alpha chain and fixed `_Dissolve` so it controls noise breakup threshold instead of directly multiplying total alpha.
  - [x] Kept CalibrationMode default-off and kept secondary anchors disabled from the normal draw path.
- Decision Log:
  - Treat ShoulderPuff as the primary readability target; RootCurl remains present but deliberately weaker.
  - Do not restore EdgeRibbon, TailNozzleOuterWake, or NoseMist until the two shoulder puffs are clearly readable.
  - Fixing the vapor shader source requires rebuilding `shuttlevapor` before that shader-side alpha-chain fix is visible in game; the C# parameter/progress changes are covered by the normal Release build.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: the next build should make the two rear ShoulderPuffs much more visible through higher alpha, higher visual floor, larger scale, lower dissolve masking, and a stronger Leaving mid-band.

Vapor V3 Duration Pass:
- Progress:
  - [x] Kept all four core anchor spatial layout values frozen: root UVs, center offsets, length axes, outward normals, and base sizes were not changed.
  - [x] Changed Leaving progress to a wider platform curve driven by `TimeInAnimation`: appear `0.03..0.14`, fade `0.90..0.995`, and mid-band floor `0.75`.
  - [x] Raised the visual envelope floor from `0.45` to `0.52` while keeping early return decisions based on raw `envelopeIntensity`.
  - [x] Slightly strengthened ShoulderPuff readability without moving it: `Alpha=0.66`, `Dissolve=0.34`, `Softness=0.50`, `EdgeFeather=0.28`.
  - [x] Kept ShoulderPuff strength and size multiplier at `1.10` and `1.24`; no further size/layout increase this pass.
  - [x] Further weakened RootCurl support: `Alpha=0.24`, `Strength=0.68`; RootCurl remains auxiliary.
  - [x] Kept CalibrationMode default-off and kept secondary anchors disabled from the normal draw path.
- Decision Log:
  - Treat this as a duration/stability pass rather than another placement or secondary-anchor pass.
  - Use a wider Leaving envelope so ShoulderPuff persists through the high-speed band instead of reading as a short flash.
  - Keep `TimeInAnimation` as the primary progress source and do not return to ticks-derived timing.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: the next in-game pass should show the two rear ShoulderPuffs for a longer portion of the launch, with RootCurl remaining a weaker support layer.

Vapor V5 Length / Motion Pass:
- Progress:
  - [x] Kept the four core anchor root UVs, center offsets, length axes, outward normals, and base sizes frozen.
  - [x] Added per-anchor `LengthMultiplier`, `WidthMultiplier`, and `StreamwiseOffsetLocal` so vapor can lengthen aft without becoming a rounder uniform scale-up.
  - [x] Set ShoulderPuff runtime shape to `LengthMultiplier=1.72`, `WidthMultiplier=1.02`, `StreamwiseOffsetLocal=0.24`, with uniform `SizeMultiplier=1.00`.
  - [x] Set RootCurl runtime shape to `LengthMultiplier=1.22`, `WidthMultiplier=0.94`, `StreamwiseOffsetLocal=0.08`, with uniform `SizeMultiplier=1.00`.
  - [x] Added low-frequency C# breathing: restrained length/width/alpha breathing and max `0.03` cell normal drift.
  - [x] Increased motion parameters without increasing alpha: ShoulderPuff `FlowSpeed=0.40`, `VortexSpeed=1.80`, `VortexAmp=0.065`, `WarpAmp=0.055`; RootCurl `FlowSpeed=0.50`, `VortexSpeed=2.25`, `VortexAmp=0.085`, `WarpAmp=0.075`.
  - [x] Updated the vapor shader source so the soft mask uses lightly warped `maskUv`, while noise/dissolve uses more visibly flowing `noiseUv`; root-side motion remains pinned by `rootPin`.
  - [x] Kept CalibrationMode default-off, kept secondary anchors disabled, and did not touch flame assets or flame code.
- Decision Log:
  - Split runtime length and width because uniform scaling made vapor bigger but not streamwise enough.
  - Apply aft trail offset to patch center rather than moving root points, preserving calibration while letting clouds trail left/aft.
  - Keep the shader procedural-noise based instead of introducing `_NoiseTex`, avoiding a new material binding requirement during this pass.
  - Shader source changes require rebuilding `shuttlevapor` before the mask/noise motion changes appear in game; C# runtime length and offset changes are covered by the Release build.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: the next in-game pass should show longer shoulder vapor trailing aft along the shuttle, with slow mask/edge motion and slightly livelier root curls while still using only the four core anchors.

Vapor V6 Silhouette Motion / Trail Pass:
- Progress:
  - [x] Kept the four core anchor root UVs, center offsets, length axes, outward normals, and base sizes frozen.
  - [x] Kept normal rendering restricted to the four core anchors; EdgeRibbon, TailNozzleOuterWake, and NoseMist remain disabled.
  - [x] Increased ShoulderPuff runtime trail envelope without uniform round scaling: `LengthMultiplier=2.10`, `WidthMultiplier=1.02`, `StreamwiseOffsetLocal=0.34`.
  - [x] Kept RootCurl compact support: `LengthMultiplier=1.30`, `WidthMultiplier=0.94`, `StreamwiseOffsetLocal=0.08`.
  - [x] Increased C# low-frequency motion to v6 targets: Shoulder length breath `0.10`, width breath `0.05`, alpha breath `0.92..1.08`, and trailing shift up to `0.055` cells; RootCurl length breath `0.06`, width breath `0.04`.
  - [x] Added shader properties for core/trail separation: `_CoreLength`, `_TrailLength`, `_TrailAlpha`, `_TrailDissolve`, and `_TrailOffset`.
  - [x] Tuned Shoulder shader params to `Alpha=0.72`, `CoreDissolve=0.24`, `TrailDissolve=0.32`, `CoreLength=1.18`, `TrailLength=2.20`, `TrailAlpha=0.58`, `FlowSpeed=0.52`, `VortexSpeed=2.30`, `VortexAmp=0.100`, `WarpAmp=0.085`.
  - [x] Tuned RootCurl params to `Alpha=0.24`, `Dissolve=0.38`, `TrailDissolve=0.42`, `TrailLength=1.28`, `FlowSpeed=0.68`, `VortexSpeed=2.90`, `VortexAmp=0.120`, `WarpAmp=0.100`.
  - [x] Reworked vapor shader source into stable core plus animated trail masks: core uses stable UVs and lower breakup; trail uses warped `maskUv`, flowing `noiseUv`, aft bias, lower alpha, and stronger silhouette motion in aft/outer regions.
  - [x] Kept shader procedural-noise based; no `_NoiseTex` or new texture binding was introduced.
- Decision Log:
  - Put core/trail separation in shader params rather than adding new anchors, preserving the four-anchor calibration.
  - Keep new shader properties out of the required-property gate so old bundles do not immediately disable vapor before `shuttlevapor` is rebuilt.
  - Treat `StreamwiseOffsetLocal` and trailing shift as center offsets only; root points remain the calibration truth.
  - Shader source changes require rebuilding `shuttlevapor` before core/trail silhouette motion appears in game; C# trail length/offset/breathing changes are covered by the Release build.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: ShoulderPuff should read as a stable hull-side core with a longer aft trail and visible slow silhouette movement, while RootCurl remains a smaller, livelier support layer.

Vapor Shoulder Trail Length Follow-Up:
- Progress:
  - [x] Kept all four core anchor root UVs, center offsets, length axes, outward normals, and base sizes frozen.
  - [x] Kept normal rendering restricted to the four core anchors and did not restore secondary anchors.
  - [x] Increased only ShoulderPuff runtime trail length: `LengthMultiplier 2.10 -> 2.35`, `WidthMultiplier 1.02 -> 0.98`, `StreamwiseOffsetLocal 0.34 -> 0.42`.
  - [x] Increased Shoulder shader trail mask length: `TrailLength 2.20 -> 2.85`.
  - [x] Reduced Shoulder trail alpha slightly: `TrailAlpha 0.58 -> 0.52` so the longer trail stays wispy instead of becoming a broad white block.
  - [x] Increased Shoulder trail offset: `TrailOffset 0.22 -> 0.34` so the added length biases aft instead of expanding symmetrically.
- Decision Log:
  - Leave core length and root placement unchanged; the desired change is a longer aft trail, not a larger core.
  - Leave RootCurl unchanged so it remains secondary and does not compete with the shoulder vapor read.
  - Shader source changes still require rebuilding `shuttlevapor`; the C# runtime length and offset changes are covered by the Release build.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: ShoulderPuff should extend farther aft while staying narrow enough to avoid reading as a round expanded fog blob.

Vapor V7 Shape Breakup / Readable Motion Pass:
- Progress:
  - [x] Kept all four core anchor placement and length baseline values frozen; no root UV, center offset, rotation, base size, or ShoulderPuff length multiplier changes were made.
  - [x] Kept normal rendering restricted to the four core anchors and did not restore secondary anchors.
  - [x] Added shader params for shape readability: `_SilhouetteAmp`, `_TailBreakupStrength`, and `_WispyStrength`.
  - [x] Added per-kind C# values for those params: ShoulderPuff `SilhouetteAmp=0.044`, `TailBreakupStrength=0.46`, `WispyStrength=0.065`; RootCurl `SilhouetteAmp=0.060`, `TailBreakupStrength=0.48`, `WispyStrength=0.050`.
  - [x] Added length-axis trail alpha fading in the shader so the aft end fades out instead of forming a hard uniform brush stroke.
  - [x] Changed tail breakup so noise affects mostly trail/end and edge regions while core keeps lower breakup and stays readable.
  - [x] Added low-alpha wispy tail protrusions limited to the tail/end edge region.
  - [x] Increased visible silhouette motion by adding a slow `silhouetteWarp` to `maskUv` in aft/outer regions while keeping root/core pinned.
- Decision Log:
  - Do not solve the brush-stroke read by increasing alpha or length again; use nonuniform alpha, breakup, and silhouette motion.
  - Keep core and trail separated: core remains stable and attached to hull, trail carries the fade, breakup, and wispy motion.
  - New shader params are intentionally not part of `SupportsRequiredProperties`, so old bundles keep drawing until `shuttlevapor` is rebuilt.
  - Shader source changes require rebuilding `shuttlevapor`; the C# property-block parameters are covered by the Release build.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: ShoulderPuff should retain its current length but read less like a uniform white brush stroke: core stays stable, trail fades along length, tail/end breaks up, and the outer silhouette moves slowly.

Vapor Shoulder Long-Trail Correction:
- Progress:
  - [x] Kept the four core anchor root UVs, center offsets, length axes, outward normals, and base sizes frozen.
  - [x] Kept RootCurl and all secondary anchors unchanged.
  - [x] Increased ShoulderPuff runtime trail envelope to make it visibly longer and narrower: `LengthMultiplier 2.35 -> 3.25`, `WidthMultiplier 0.98 -> 0.82`, `StreamwiseOffsetLocal 0.42 -> 0.86`.
  - [x] Increased Shoulder shader trail length and aft bias: `TrailLength 2.85 -> 4.35`, `TrailOffset 0.34 -> 0.62`.
  - [x] Reduced Shoulder trail opacity while extending it: `TrailAlpha 0.52 -> 0.40`, with stronger tail breakup/wisps to keep the long trail from becoming a solid white smear.
  - [x] Narrowed shader trail lobes so the added length reads as a thin dragged vapor band rather than a round fog blob.
- Decision Log:
  - The screenshot shows the trail is still too short relative to the shuttle and flame plume, so this pass intentionally exceeds the previous conservative 20-35% range.
  - Do not move root/core; all added length is aft-biased through streamwise offset and trail mask length.
  - Shader source changes require rebuilding `shuttlevapor`; C# runtime length and offset changes are covered by the Release build.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: Shoulder vapor should now read as a substantially longer, thinner aft-dragged condensation trail while preserving the calibrated root/core placement.

Vapor V9 Four-Core Recovery / Readable Motion Pass:
- Progress:
  - [x] Kept all four core anchor spatial calibration values frozen: root UVs, center offsets, length axes, outward normals, and base sizes were not changed.
  - [x] Kept normal vapor drawing restricted to the four core anchors; secondary anchors remain disabled by `IsCoreAnchor`.
  - [x] Added DevMode `VaporOnlyDebug=true`, which skips under/over hull flame draw calls in incoming/leaving skyfallers without touching flame assets or flame drawer code.
  - [x] Added DevMode four-core tinting: upper shoulder pale red-white, lower shoulder pale green-white, upper root curl pale blue-white, lower root curl pale yellow-white.
  - [x] Recovered RootCurl visibility as a support layer: `Alpha 0.24 -> 0.34`, `Strength 0.68 -> 0.82`, `Dissolve 0.38 -> 0.34`, `LengthMultiplier 1.30 -> 1.38`, `WidthMultiplier 0.94 -> 1.00`.
  - [x] Increased RootCurl readable motion while keeping it auxiliary: `VortexSpeed 2.90 -> 3.10`, `TrailAlpha 0.34 -> 0.46`, `SilhouetteAmp 0.060 -> 0.074`.
  - [x] Increased Shoulder silhouette motion without further lengthening: `SilhouetteAmp 0.044 -> 0.064`.
  - [x] Updated C# breathing so shoulder/root patches use different phase speeds and RootCurl alpha breath can reach `1.10`.
- Decision Log:
  - Use VaporOnlyDebug and tinting to prove all four core patches draw and are visually distinguishable before judging the combined flame/vapor composition.
  - Recover RootCurl through alpha/strength/mask readability rather than moving anchors or restoring extra anchors.
  - Keep vapor distinct from flame: no edits to `ShuttleFlameBundleProject`, flame shaders/materials/loaders, or flame drawer internals.
  - DevMode `VaporOnlyDebug` is intentionally true for this diagnostic pass and should be turned off when returning to final combined visuals.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: DevMode should show vapor only with four tinted core patches so missing/weak anchors are obvious; normal non-Dev rendering remains four-core vapor with stronger root-curl support and more readable silhouette motion.

Vapor Temporary Disable Pass:
- Progress:
  - [x] Kept the vapor implementation, anchor data, shader params, material/cache code, and bundle project in place.
  - [x] Added a single `DrawVapor=false` gate in `ShuttleFlightVfxVaporDebugSettings` so vapor can be restored later without deleting code.
  - [x] Wrapped incoming/leaving `VaporDrawer.Draw` calls behind `ShouldDrawVapor`.
  - [x] Turned off vapor-only debug, core tinting, and vapor diagnostic logs while the effect is disabled.
  - [x] Preserved flame drawing by making `ShouldUseVaporOnlyDebug` depend on `DrawVapor`.
- Decision Log:
  - Temporarily hide the vapor/airflow effect because the current visual direction is not ready, while retaining all code for later iteration.
  - Do not remove `ShuttleVaporBundleProject`, shader source, C# vapor modules, or four-core anchor calibration work.
  - Do not touch `ShuttleFlameBundleProject`, flame shader/material/loader, or flame drawer internals.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only line-ending warnings.
- Outcome:
  - Current state: incoming/leaving skyfallers draw the existing flame/deploy visuals, but skip vapor entirely until `DrawVapor` is changed back to `true`.

Vapor Ribbon Condensation Pass:
- Purpose / Big Picture:
  - Replace the current blob-like condensation read with a ribbon-style vapor stream aligned to the flight direction. The expected user-visible result is a soft blue-gray trail that starts near calibrated side anchors, expands through the middle, breaks up at the tail, and keeps shoulder/curl puffs as secondary support.
- Scope:
  - Update only `Source/Rendering/FlightVfx/Vapor/` C# vapor helpers, the `ShuttleVaporBundleProject` vapor shader/material defaults, and this ExecPlan.
  - Re-enable vapor drawing through the existing debug gate once the ribbon path is restored.
  - Keep incoming/leaving draw call ownership unchanged.
- Non-Goals:
  - No flame shader or flame drawer changes.
  - No launch, holder transfer, cargo, save/load, runtime state, command, UI, Def, or third-party API changes.
  - No broad VFX framework rewrite and no new external dependency.
- Source Of Truth / Context:
  - `AGENTS.md`
  - `PLANS.md`
  - `Docs/01_ARCHITECTURE.md`
  - `Docs/02_DECISIONS.md`
  - `Docs/06_ACCEPTANCE_CHECKLIST.md`
  - This `plans/SHUTTLE_FLIGHT_VFX_DEBUG_ANCHORS_EXECPLAN.md`
- Architecture Constraints:
  - Rendering helpers remain transient and do not read or write shuttle gameplay state.
  - Existing skyfaller draw wrappers stay thin; vapor remains isolated behind its drawer/cache/layout classes.
  - No per-frame material creation or shared template material mutation.
- Touched Files:
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporMeshCache.cs`: fix ribbon UV axis convention so `uv.x` is root-to-tail length.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporLayoutProvider.cs`: make EdgeRibbon anchors part of the default enabled set and tune primary ribbon dimensions.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporParams.cs`: define per-kind ribbon density parameters.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporShaderPropertyIds.cs`: add new shader property IDs.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporMaterialCache.cs`: validate the new vapor shader contract.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporDrawer.cs`: send per-kind parameters, anchor type debug filters, and outside-hull layering.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporDebugSettings.cs`: restore the vapor gate and provide simple kind-only debug filters.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleVaporQualityProfile.cs`: make Low/Medium/High select EdgeRibbon, EdgeRibbon+ShoulderPuff, and full Edge/Shoulder/Curl sets.
  - `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporCalibrationDrawer.cs`: make calibration outlines include streamwise root-to-tail offsets and tuned dimensions.
  - `ShuttleVaporBundleProject/Assets/ShuttleVapor/Shaders/CMC_ShuttleVapor.shader`: rewrite the core density field as a ribbon.
  - `ShuttleVaporBundleProject/Assets/ShuttleVapor/Materials/CT_ShuttleVapor.mat`: update saved material defaults.
  - `ShuttleVaporBundleProject/Assets/ShuttleVapor/Editor/BuildShuttleVaporBundle.cs`: keep generated material defaults in sync.
  - `Assets/AssetBundles/shuttlevapor`: rebuilt runtime AssetBundle with the new vapor shader/material.
- Migration / Save-Load Risk:
  - No save/load risk. The task changes only transient rendering code and Unity shader bundle source assets.
- Implementation Plan / Milestones:
  - [x] Fix mesh UVs and EdgeRibbon default enablement.
  - [x] Replace blob/core-trail parameters with per-kind ribbon density parameters.
  - [x] Rewrite the vapor shader around `uv.x` length and `uv.y` width.
  - [x] Validate with `git diff --check`, a Release build, and Unity AssetBundle rebuild.
- Verification Commands:
  - `git diff --check`
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - Unity batchmode `BuildShuttleVaporBundle.Build`
- Manual Test Matrix:
  - Not required for this task; no holder/cargo/launch behavior changed.
- Progress:
  - [x] ExecPlan section added before implementation.
  - [x] Vapor mesh UVs now use `uv.x` for root-to-tail length and `uv.y` for width.
  - [x] EdgeRibbon anchors are ordered first and enabled by default; puffs are secondary by quality rank.
  - [x] Per-kind EdgeRibbon / ShoulderPuff / CurlPuff parameters now drive width, alpha, dissolve, tail breakup, flow, and curl.
  - [x] `CMC_ShuttleVapor.shader` now renders a UV density ribbon with root fade, mid expansion, tail fade, tail breakup, soft width falloff, and slow flow.
  - [x] `DrawVapor` restored to `true`; local debug kind filter defaults to `All`.
  - [x] Runtime `shuttlevapor` AssetBundle rebuilt from Unity 2022.3.35f1.
  - [x] Verification run.
- Surprises & Discoveries:
  - `Source/Rendering/FlightVfx/Vapor/`, `ShuttleVaporBundleProject/`, and `Assets/AssetBundles/shuttlevapor` are still untracked in the current worktree, so `git diff --check` does not cover those files directly. A separate trailing-whitespace scan over the vapor paths found no matches after cleanup.
  - Unity batchmode via `Start-Process -ArgumentList @(...)` did not quote paths with spaces correctly; passing one quoted argument string produced a successful build.
- Decision Log:
  - Use the existing vapor AssetBundle/template material path and property block pipeline; do not merge vapor with flame rendering.
  - Treat `EdgeRibbon` as the primary default condensation layer and keep shoulder/curl anchors secondary.
  - Keep tail nozzle wake anchors present but outside the default High profile; this pass focuses on EdgeRibbon plus shoulder/root support.
  - Re-enable vapor drawing now that the primary ribbon path is restored, leaving debug filtering as a local compile-time switch.
- Outcome / Handoff:
  - Current state: vapor now draws as a ribbon-oriented condensation effect, with EdgeRibbon as the main layer and puffs as supporting layers.
  - Verification: Release build passed with 0 warnings and 0 errors; Unity batchmode rebuilt `Assets/AssetBundles/shuttlevapor`; `git diff --check` passed with only existing LF/CRLF warnings.
  - Remaining risk: in-game visual balance still needs screenshot/playtest tuning for exact anchor coverage and alpha against the live shuttle body/flame composition.

Vapor Taper Ribbon Visibility Pass:
- Purpose / Big Picture:
  - Correct the remaining too-pale, ellipse-like vapor read by making the shader's main contour a strict taper ribbon: `halfWidth(u)` defines the local cross-section width, and noise only modifies visibility/breakup after the contour is established.
- Scope:
  - Update vapor shader parameters and material property plumbing under `Source/Rendering/FlightVfx/Vapor/`.
  - Update `ShuttleVaporBundleProject` shader/material defaults and rebuild `Assets/AssetBundles/shuttlevapor`.
  - Keep EdgeRibbon as the primary effect and keep shoulder/curl puffs as secondary support.
- Non-Goals:
  - No flame, deploy, launch, cargo, holder transfer, save/load, UI, command, or gameplay behavior changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is shader/material/rendering parameter work only.
- Progress:
  - [x] Replaced `_WidthMid` with `_WidthPeak` and added `_PeakPos`, `_TailFadeStart`, `_CenterPower`, `_NoiseStrengthFront`, `_NoiseStrengthTail`, and `_TailNoiseStart`.
  - [x] Updated EdgeRibbon defaults to visible taper-ribbon values: `Alpha=0.28`, bright blue-white color, `WidthStart=0.05`, `WidthPeak=0.16`, `WidthEnd=0.03`, `PeakPos=0.30`, and `TailFadeStart=0.78`.
  - [x] Updated ShoulderPuff and CurlPuff defaults so they remain smaller support layers rather than broad blobs.
  - [x] Rewrote `CMC_ShuttleVapor.shader` fragment shape logic around `u = uv.x`, `cross = abs(uv.y * 2 - 1)`, and `halfWidth(u)`.
  - [x] Kept curl/noise decorative only; the main radial density is still governed by the local taper width.
  - [x] Rebuilt the `shuttlevapor` AssetBundle.
- Decision Log:
  - Do not use a two-dimensional ellipse/blob as the primary density model. Use an axial width envelope first, then evaluate cross-section density.
  - Strengthen visibility by increasing EdgeRibbon alpha and center density rather than expanding its physical anchor into a large fog patch.
  - Use separate front/tail noise strengths so the root and midsection stay stable while the tail breaks up.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - Unity batchmode `BuildShuttleVaporBundle.Build` passed and updated `Assets/AssetBundles/shuttlevapor` at `2026/5/24 20:09:11`.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, vapor bundle assets, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: vapor is now a brighter taper ribbon whose contour comes from `halfWidth(u)`, with tail narrowing and tail-only breakup. In-game screenshot tuning is still the next visual validation step.

Vapor Root-Anchored EdgeRibbon Debug Pass:
- Purpose / Big Picture:
  - Fix the remaining ellipse-like read at the spatial placement layer. The EdgeRibbon mesh must start at the anchor/root edge and extend aft along `LengthAxisDeg`, rather than being perceived as a centered patch around the anchor.
- Scope:
  - Update `ShuttleFlightVfxVaporDrawer.DrawAnchor` center placement and kind-level runtime scale adjustments.
  - Use the existing mesh convention: local z `-0.5 -> +0.5` maps to `uv.x 0 -> 1`, so C# must place the mesh center at `root + lengthAxis * length * 0.5`.
  - Temporarily force the local kind filter to `EdgeRibbonOnly` for visual diagnosis.
  - Tighten EdgeRibbon shader defaults to a deliberately line-like debug version and rebuild `shuttlevapor`.
- Non-Goals:
  - No new shader model, no flame/deploy/launch/cargo/holder/UI/gameplay work.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering placement and shader parameter tuning only.
- Progress:
  - [x] DrawAnchor computes `rootLocal` and `centerLocal` separately.
  - [x] EdgeRibbon mesh center is now placed at `root + drawLengthAxis * length * 0.5`, matching the centered mesh convention where local z `-0.5` is `uv.x=0`.
  - [x] EdgeRibbon streamwise offsets were reset to `0.00` so the root starts from the calibrated side-edge anchor instead of the old center-biased offset.
  - [x] EdgeRibbon gets aggressive runtime scale correction: `length *= 2.00`, `width *= 0.35`.
  - [x] ShoulderPuff and CurlPuff runtime scales were reduced for later support-layer use.
  - [x] EdgeRibbon-only debug filter enabled.
  - [x] EdgeRibbon line-debug shader params applied: `Alpha=0.42`, `WidthStart=0.025`, `WidthPeak=0.075`, `WidthEnd=0.012`, `EdgeFeather=0.025`.
  - [x] Release build, bundle rebuild, and diff hygiene run.
- Decision Log:
  - Diagnose EdgeRibbon in isolation because shoulder/curl puffs can visually reintroduce a blob even if the ribbon is correct.
  - Keep mesh geometry centered for compatibility, but compensate in C# by moving the matrix center half a ribbon length aft from the root.
  - Use the same draw length axis for mesh rotation and half-length center offset so the `uv.x=0` edge remains rooted even with tiny rotation breathing.
  - Keep this pass intentionally aggressive and diagnostic; restore `KindFilter=All` only after the EdgeRibbon shape is proven in-game.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - Unity batchmode `BuildShuttleVaporBundle.Build` passed and updated `Assets/AssetBundles/shuttlevapor` at `2026/5/24 20:24:46`.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, vapor bundle assets, and this ExecPlan found no matches after cleaning Unity's material trailing space.
- Outcome / Handoff:
  - Current state: EdgeRibbon is root-anchored and drawn alone for diagnosis. In-game validation should now show whether the root edge stays attached to the shuttle and the ribbon extends aft instead of appearing centered around the anchor.

Vapor Mesh UV Diagnostics Pass:
- Purpose / Big Picture:
  - Prove and harden the EdgeRibbon mesh convention after root anchoring: local x is width, local z is length, local z `-0.5 -> +0.5` maps to `uv.x 0 -> 1`, and DevMode-only diagnostics print each vertex/UV pair.
- Scope:
  - Update `ShuttleFlightVfxVaporMeshCache` to create the EdgeRibbon mesh explicitly.
  - Expand vapor mesh diagnostics in `ShuttleFlightVfxVaporDrawer`.
  - Make `KindFilter` apply only in DevMode and default it back to `All`.
  - Temporarily widen EdgeRibbon debug parameters for easier visual inspection.
  - Fix calibration root edge direction to use the normal axis.
- Non-Goals:
  - No gameplay, launch, holder/cargo, save/load, UI, flame, or deploy changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is rendering-only diagnostics and tuning.
- Progress:
  - [x] EdgeRibbon mesh created explicitly with root edge at local z `-0.5` and tail edge at local z `+0.5`.
  - [x] DevMode mesh diagnostic logs include every vertex local x/z and uv x/y.
  - [x] EdgeRibbon external width debug scale widened to `0.60`.
  - [x] EdgeRibbon shader params widened/brightened for diagnosis.
  - [x] `KindFilter` defaults to `All` and only filters in DevMode.
  - [x] Calibration root edge uses `worldNormal`.
  - [x] Release build, bundle rebuild, and diff hygiene run.
- Decision Log:
  - Treat this as a geometry/diagnostic pass. If the effect is still elliptical afterward, the vertex logs should make any axis mismatch explicit.
  - Keep `LogVaporMeshDiagnostics=true` but separate from broad draw-decision logging so DevMode can prove mesh axes without flooding the full anchor decision stream.
  - Restore non-Dev behavior by returning `true` from `ShouldDrawKind` outside DevMode and defaulting `KindFilter` to `All`.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - Unity batchmode `BuildShuttleVaporBundle.Build` passed and updated `Assets/AssetBundles/shuttlevapor` at `2026/5/24 20:33:08`.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, vapor bundle assets, and this ExecPlan found no matches after cleaning Unity's material trailing space.
- Outcome / Handoff:
  - Current state: EdgeRibbon mesh axes are explicit and diagnostically logged. Non-Dev rendering is no longer locked to EdgeRibbon-only, while DevMode can still switch the local filter for isolation.

Vapor EdgeRibbon Visibility Boost Pass:
- Purpose / Big Picture:
  - Make the now-correct EdgeRibbon contour more visible without changing mesh/UV structure or rewriting the shader. This is a small tuning pass for width, intensity, and reduced tail breakup.
- Scope:
  - Update only EdgeRibbon runtime scale/intensity in `ShuttleFlightVfxVaporDrawer`.
  - Update only `ShuttleFlightVfxVaporParams.ForKind(EdgeRibbon)`.
  - Do not change ShoulderPuff, CurlPuff, mesh, UVs, shader logic, or diagnostics.
- Non-Goals:
  - No mesh/UV restructuring.
  - No shader rewrite.
  - No ShoulderPuff/CurlPuff tuning.
  - No gameplay, UI, launch, cargo, holder, save/load, flame, or deploy changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering tuning only.
- Progress:
  - [x] EdgeRibbon external width raised from `0.60` to `0.75`.
  - [x] EdgeRibbon final intensity boost added at `1.35`.
  - [x] EdgeRibbon params brightened/widened and tail breakup reduced.
  - [x] Release build and diff hygiene run.
- Decision Log:
  - Prefer a small C# intensity boost over only raising shader alpha because it compensates envelope/profile attenuation before `ApplyShaderParams` clamps intensity.
  - Keep mesh/UV diagnostics intact as the known-good geometry baseline.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source and this ExecPlan found no matches.
  - Unity AssetBundle rebuild was not run for this pass because shader source, material property names, and material defaults were not changed; runtime values are supplied through C# property blocks.
- Outcome / Handoff:
  - Current state: EdgeRibbon should be brighter and a little wider while preserving the established mesh/UV and taper-ribbon shader baseline.

Vapor EdgeRibbon Mist Halo Pass:
- Purpose / Big Picture:
  - Move the correct EdgeRibbon shape away from a narrow engine-trail read and toward a soft condensation ribbon by shortening/widening the main layer and adding a low-alpha halo ribbon around it.
- Scope:
  - Update only EdgeRibbon tuning and drawing in `Source/Rendering/FlightVfx/Vapor/`.
  - Keep mesh/UV structure, shader source, ShoulderPuff, and CurlPuff unchanged.
- Non-Goals:
  - No mesh/UV changes.
  - No shader rewrite.
  - No ShoulderPuff/CurlPuff tuning.
  - No gameplay, UI, launch, cargo, holder, save/load, flame, or deploy changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering tuning only.
- Progress:
  - [x] EdgeRibbon main layer shortened/widened to `length *= 1.45`, `width *= 0.95`.
  - [x] EdgeRibbon parameters changed to softer, less line-like mist values.
  - [x] EdgeRibbon halo layer added before the main layer.
  - [x] Release build and diff hygiene run.
- Decision Log:
  - Prefer a second, wider, lower-alpha ribbon over simply raising alpha so the effect reads as vapor volume instead of a bright line.
  - Keep mesh/UV and shader source intact because those were already established as the geometry baseline.
  - Keep the halo as a second draw using property-block overrides instead of adding new mesh assets, shader variants, or new material templates.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source and this ExecPlan found no matches.
  - Unity AssetBundle rebuild was not run for this pass because shader source, material property names, and material defaults were not changed; runtime values are supplied through C# property blocks.
- Outcome / Handoff:
  - Current state: EdgeRibbon now draws a softer, shorter/wider main vapor ribbon plus a wider low-alpha halo layer before the main pass.

Vapor EdgeRibbon Layering And Root Scope Pass:
- Purpose / Big Picture:
  - Make EdgeRibbon easier to inspect by drawing it slightly above the hull, limiting root-anchored half-length placement to EdgeRibbon only, and temporarily isolating EdgeRibbon in DevMode.
- Scope:
  - Add an explicit `EdgeRibbonYOffset`.
  - Keep EdgeRibbon root-anchored while letting ShoulderPuff/CurlPuff remain centered on their configured local area.
  - Temporarily set DevMode kind filter to `EdgeRibbonOnly`.
  - Push EdgeRibbon side anchors slightly outward for calibration.
- Non-Goals:
  - No mesh/UV changes.
  - No shader rewrite or parameter retune.
  - No gameplay, UI, launch, cargo, holder, save/load, flame, or deploy changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering placement and diagnostic filtering.
- Progress:
  - [x] EdgeRibbon y offset added and used instead of DrawOverHull/UnderHull offsets.
  - [x] Root-anchored half-length center offset limited to EdgeRibbon.
  - [x] DevMode kind filter set to EdgeRibbonOnly.
  - [x] EdgeRibbon center offset pushed from `0.22` to `0.30`.
  - [x] Release build and diff hygiene run.
- Decision Log:
  - Keep `ShouldDrawKind` DevMode-only, so the temporary EdgeRibbon-only filter will not affect non-Dev rendering.
  - Do not set `DrawOverHull=true` on anchors yet; use a dedicated `EdgeRibbonYOffset` so the vertical layering remains obvious and easy to tune.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source and this ExecPlan found no matches.
  - Unity AssetBundle rebuild was not run for this pass because shader source, material property names, and material defaults were not changed; runtime placement/filtering is in C#.
- Outcome / Handoff:
  - Current state: DevMode now isolates EdgeRibbon, draws it slightly higher than the hull, and pushes its root outward for inspection; non-Dev rendering still ignores the kind filter.

Vapor Hybrid Fleck Condensation Pass:
- Purpose / Big Picture:
  - Keep the correct EdgeRibbon shader ribbon as a continuous directional skeleton, but add throttled Fleck-based condensation puffs so the effect reads as soft vapor rather than an engine-trail line.
- Scope:
  - Add an EdgeRibbon-only Fleck emitter in `Source/Rendering/FlightVfx/Vapor/`.
  - Add a shared vapor anchor frame resolver so mesh drawing and Fleck emission use the same root/tangent/normal coordinate logic.
  - Add a dedicated condensation FleckDef and soft white-blue Fleck texture.
  - Lower EdgeRibbon shader alpha/edge parameters so the ribbon becomes support structure instead of the main visual.
- Non-Goals:
  - No mesh/UV changes.
  - No shader rewrite.
  - No flame VFX changes.
  - No ShoulderPuff/CurlPuff Fleck emission yet.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering/Fleck emission plus a new Def/texture.
- Progress:
  - [x] Added `ShuttleFlightVfxVaporAnchorFrameResolver` for shared root/tangent/normal resolution.
  - [x] Added `ShuttleFlightVfxVaporFleckEmitter` with per-skyfaller tick throttling and EdgeRibbon-only emission.
  - [x] Integrated emitter after vapor ribbon drawing, gated by profile, envelope intensity, map/fleck availability, and calibration mode.
  - [x] Added `CMC_ShuttleCondensationPuff` FleckDef, `CMCFleckDefOf`, and a soft condensation puff texture.
  - [x] Reduced EdgeRibbon shader params to a weaker, softer skeleton layer.
  - [x] Updated `Source/CMC_Shuttle_Extension.csproj` for the new C# files.
- Decision Log:
  - Use hybrid rendering instead of replacing the shader ribbon: ribbon preserves direction and continuity; Flecks provide vapor softness, edge fuzz, and natural breakup.
  - Throttle by `skyfaller.thingIDNumber` rather than draw call count so repeated draw invocations cannot create unbounded Fleck bursts.
  - Keep emission scoped to EdgeRibbon anchors only until the main condensation body is visually stable.
  - Use a short-lived custom FleckDef rather than long smoke-like lifetimes so Fleck count stays bounded during launch/landing.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
  - A direct trailing-whitespace scan over vapor source, the new FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: EdgeRibbon remains the directional vapor skeleton, and a throttled EdgeRibbon-only Fleck emitter now adds soft condensation puffs along the root-to-tail direction without touching mesh/UV, shader source, flame VFX, or auxiliary puff anchors.

Vapor Hybrid Debug Controls And Fleck Visibility Pass:
- Purpose / Big Picture:
  - Make the hybrid vapor system easier to test by allowing ribbon and Fleck layers to be toggled independently, and make the first Fleck visual pass more visible for tuning.
- Scope:
  - Add independent `DrawVaporRibbon` and `DrawVaporFlecks` switches.
  - Let Fleck-only testing bypass vapor material availability while preserving the normal ribbon path.
  - Scale Fleck trail length from EdgeRibbon anchor length inputs instead of fixed quality constants.
  - Increase temporary Fleck alpha/scale for visual diagnosis.
  - Warn once if the custom condensation FleckDef is missing and AirPuff fallback is used.
- Non-Goals:
  - No mesh/UV changes.
  - No shader rewrite.
  - No flame VFX changes.
  - No ShoulderPuff/CurlPuff Fleck emission.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering/debug tuning only.
- Progress:
  - [x] Added `ShouldDrawVaporRibbon` and `ShouldDrawVaporFlecks`.
  - [x] Gated mesh drawing and Fleck emission independently in `ShuttleFlightVfxVaporDrawer`.
  - [x] Fleck trail length now uses `BaseSize.x * SizeMultiplier * LengthMultiplier * profile.SizeMultiplier * 0.45`, clamped to `1.0..2.6`.
  - [x] Fleck scale raised to `0.20..0.44` and alpha raised to `0.28..0.07`, clamped to `0.035..0.32`.
  - [x] Added WarnOnce logging for custom FleckDef fallback.
- Decision Log:
  - Keep the switches as simple source constants in debug settings so testing can isolate ribbon-only, Fleck-only, or hybrid output without changing the render pipeline.
  - Preserve calibration behavior independent of the ribbon/Fleck switches.
  - Prefer visible temporary Fleck values for this diagnostic pass; later art tuning can reduce alpha/scale after the distribution is confirmed.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: the hybrid vapor path can be tested as ribbon-only, Fleck-only, or combined; Fleck visibility is stronger and length now tracks the EdgeRibbon anchor scale while mesh/UV and shader source remain unchanged.

Vapor Calibrated Anchor Direction Pass:
- Purpose / Big Picture:
  - Make vapor direction data come from calibrated root/tail/outward UV points so ribbon, halo, Flecks, and calibration overlay all consume the same source of truth instead of separately interpreting hand-entered angles.
- Scope:
  - Add calibrated `TailTextureUv` and `OutwardTextureUv` support to vapor anchors while preserving old angle fallback.
  - Convert core vapor anchors to calibrated UV direction points.
  - Update `ShuttleFlightVfxVaporAnchorFrameResolver` to compute tangent/normal from UV points and return local/world vectors plus mesh rotation.
  - Update drawer, Fleck emitter, and calibration overlay to consume the resolved frame.
  - Add a DevMode anchor id filter shared by drawer, Fleck emitter, and calibration overlay.
- Non-Goals:
  - No mesh/UV mesh layout changes.
  - No shader rewrite.
  - No flame VFX changes.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering calibration data and resolver behavior only.
- Progress:
  - [x] Added `TailTextureUv`, `OutwardTextureUv`, and `HasCalibratedDirections` to `ShuttleFlightVfxVaporAnchor`.
  - [x] Added calibrated UV points for Upper/Lower EdgeRibbon, RearPodOuterShoulder, and PodRootCurl anchors.
  - [x] Resolver now uses calibrated UV deltas for tangent and normal, with old `LengthAxisDeg` / `OutwardNormalDeg` only as fallback.
  - [x] Resolver now returns `TangentLocal`, `NormalLocal`, `TangentWorld`, `NormalWorld`, and `MeshRotation`.
  - [x] Drawer now uses frame tangent and `frame.MeshRotation` instead of building a draw angle itself.
  - [x] Fleck emitter now uses the same calibrated frame as the ribbon.
  - [x] Calibration overlay now draws arrows from the same frame used by ribbon/Flecks.
  - [x] Added shared DevMode `AnchorIdFilter` and restored `KindFilter` default to `All`.
- Decision Log:
  - Keep angle fields in anchor data for fallback and for non-migrated anchors, but make calibrated UV points the primary path.
  - Use `Quaternion.LookRotation(frame.TangentWorld, Vector3.up)` so the mesh local z axis follows the calibrated tail direction.
  - Default the new id filter to empty so normal DevMode does not accidentally hide anchors.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: EdgeRibbon, support vapor anchors, Fleck emission, and calibration arrows now share calibrated root/tail/outward direction data. Future direction fixes should edit anchor `TailTextureUv` / `OutwardTextureUv` values rather than drawer, emitter, or shader logic.

Vapor Four-Anchor Calibration Restore Pass:
- Purpose / Big Picture:
  - Restore the previously calibrated four support vapor anchors as the current calibration overlay target, prioritizing root points and direction over final art scale.
- Scope:
  - Draw only `UpperRearPodOuterShoulder`, `LowerRearPodOuterShoulder`, `UpperPodRootCurl`, and `LowerPodRootCurl` in calibration overlay.
  - Clear the temporary single-anchor `AnchorIdFilter`.
  - Reapply the old root UV and direction semantics found in the local backup zip, converting old angle directions into calibrated tail/outward UV points.
- Non-Goals:
  - No mesh/UV mesh changes.
  - No shader rewrite.
  - No flame VFX changes.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is DevMode calibration and transient vapor layout tuning only.
- Progress:
  - [x] Cleared `AnchorIdFilter` so the calibration pass can show all selected anchors.
  - [x] `IsCoreCalibrationAnchor` now selects only the four restored support anchors.
  - [x] Restored old root UVs and direction-derived tail/outward UVs for those four anchors.
  - [x] Restored old support-anchor size/streamwise/strength values as a readable first pass.
- Decision Log:
  - Preserve old angle fields as fallback, but use calibrated tail/outward UVs generated from those old directions so the current resolver path stays source-of-truth based.
  - Keep EdgeRibbon out of calibration overlay for this pass because the request is to inspect the four support anchors.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: DevMode calibration overlay should show the four restored support vapor anchors using the old root/direction data, with EdgeRibbon excluded from calibration for this pass.

Vapor Four-Anchor Main Effect Migration Pass:
- Purpose / Big Picture:
  - Move the main shuttle condensation vapor read back to the restored shoulder/curl anchors. EdgeRibbon returns to its old weak helper semantics instead of acting as the primary visual.
- Scope:
  - Split vapor anchor semantics into calibration anchors, ribbon draw anchors, and Fleck emitter anchors.
  - Use `UpperRearPodOuterShoulder`, `LowerRearPodOuterShoulder`, `UpperPodRootCurl`, and `LowerPodRootCurl` for ribbon drawing and Fleck emission.
  - Restore EdgeRibbon old weak size/strength/rank values and keep it out of default draw/emission.
  - Add kind-specific Fleck emission intervals, counts, trail lengths, cross widths, scale, alpha, and velocity for ShoulderPuff and CurlPuff.
  - Keep calibration overlay on the four restored anchors and keep `AnchorIdFilter` shared across calibration, ribbon draw, and Fleck emission.
- Non-Goals:
  - No mesh/UV changes.
  - No shader rewrite.
  - No flame VFX changes.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering and Fleck emission tuning only.
- Progress:
  - [x] Added `IsCalibrationAnchor`, `IsRibbonDrawAnchor`, and `IsFleckEmitterAnchor`.
  - [x] Drawer now selects ribbon mesh anchors via `IsRibbonDrawAnchor`.
  - [x] Fleck emitter now selects shoulder/curl anchors via `IsFleckEmitterAnchor` instead of EdgeRibbon.
  - [x] EdgeRibbon restored to old weak helper sizing and quality rank.
  - [x] Shoulder/curl visual mesh scale reduced separately from calibration size.
  - [x] Calibration mode default disabled so the main vapor effect can be tested directly.
- Decision Log:
  - Treat the four restored support anchors as the current source of the main condensation volume. EdgeRibbon can be reintroduced later as a faint connector, but it should not dominate the read.
  - Keep calibration size separate from runtime visual scale: calibration can show the larger old envelope, while draw/Fleck code applies kind-specific visual reductions.
  - Throttle Flecks per skyfaller-anchor key so shoulder and curl emitters can have different intervals without one anchor suppressing another.
- Verification:
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - A direct trailing-whitespace scan over vapor source and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: main vapor should now come from the upper/lower rear pod shoulder anchors plus upper/lower pod root curl anchors, with EdgeRibbon excluded from default ribbon/Fleck output.

Vapor Four-Anchor Visibility Boost Pass:
- Purpose / Big Picture:
  - Make the restored shoulder/curl vapor anchors visible in normal game view after screenshot review showed only a faint upper-engine effect.
- Scope:
  - Keep mesh/UV, shader structure, and calibrated anchor directions unchanged.
  - Let Low vapor quality draw all four core shoulder/curl anchors.
  - Increase ShoulderPuff and CurlPuff shader visibility, softness, and reduced breakup.
  - Raise over-hull vapor and Fleck y offsets slightly so the effect is not swallowed by the shuttle body.
  - Increase shoulder/curl Fleck count, size, alpha, trail spread, and cross spread.
- Non-Goals:
  - No anchor direction or root retuning.
  - No EdgeRibbon restoration as a main effect.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering quality and visibility tuning only.
- Progress:
  - [x] Low quality now allows four vapor anchors through quality rank 1.
  - [x] ShoulderPuff and CurlPuff shader defaults are brighter, wider, softer, and less aggressively dissolved.
  - [x] Runtime mesh intensity boost added for ShoulderPuff and CurlPuff.
  - [x] Fleck emitter uses a visibility envelope floor and larger/brighter shoulder/curl Flecks.
  - [x] Fleck trail/cross spread widened for shoulder/curl anchors.
- Decision Log:
  - The screenshot symptom looked like visibility and quality gating rather than a calibrated direction failure, so this pass avoids changing root/tail/outward UVs.
  - Keep the boost on the four old anchors only; EdgeRibbon stays out of default draw/emission.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: all four shoulder/curl vapor anchors should be substantially easier to see in-game, including lower and root-curl regions, while still preserving the old-anchor hybrid vapor structure.

Vapor Development High Visibility Fleck Pass:
- Purpose / Big Picture:
  - During visual development, ignore Low/Medium/High quality differences and force the vapor system to run at a single maximum-quality diagnostic level. Make Flecks unmistakably visible so their presence can be judged independently from ribbon mesh visibility.
- Scope:
  - Treat every non-Off vapor quality request as High.
  - Keep mesh/UV, shader structure, and calibrated anchor directions unchanged.
  - Increase shoulder/curl Fleck emission rate, count, scale, alpha, spread, y offset, and lifetime.
  - Keep EdgeRibbon out of the default main vapor effect.
- Non-Goals:
  - No final performance tuning.
  - No anchor retuning.
  - No shader rewrite.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering and XML FleckDef tuning only.
- Progress:
  - [x] `ShuttleVaporQualityProfile.ForQuality` now returns the same High profile for every non-Off quality.
  - [x] Fleck emission interval reduced to every tick for active shoulder/curl anchors.
  - [x] Shoulder/Curl Fleck counts, scale, alpha, y offset, trail spread, and cross spread increased for diagnosis.
  - [x] Condensation FleckDef lifetime extended with faster fade-in and stronger growth.
- Decision Log:
  - Keep Off as Off so a hard disable remains available, but collapse all visible quality levels into a single development-high profile.
  - Prefer obviously visible Flecks for this pass, accepting that this is not final performance/art tuning.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: every enabled vapor quality level runs maximum diagnostic output, and Flecks should be visibly present around the four shoulder/curl vapor anchors.

Vapor Local Condensation Fleck Pass:
- Purpose / Big Picture:
  - Correct the over-visible development Flecks after screenshot review showed them reading as engine smoke trails. Keep Flecks visible, but make them behave like local condensation around shoulder/curl anchors instead of long exhaust smoke.
- Scope:
  - Keep quality collapsed to development-high.
  - Keep mesh/UV, shader structure, and calibrated anchor directions unchanged.
  - Reduce Fleck tangent trail length, count, alpha, velocity, and lifetime.
  - Bias Fleck placement toward the anchor root and increase lateral/outward scatter.
  - Use a reduced streamwise offset for Fleck emission only, without changing ribbon placement.
- Non-Goals:
  - No final art/performance tuning.
  - No anchor root/tail/outward retuning.
  - No shader rewrite.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering and XML FleckDef tuning only.
- Progress:
  - [x] Shoulder/Curl Fleck emission no longer extends several cells along tangent.
  - [x] Flecks are biased near the root and spread more crosswise/outward.
  - [x] Fleck drift is now very slow and mostly lateral instead of tail-aligned.
  - [x] Fleck lifetime/growth reduced from the smoke-test values.
  - [x] Fleck-only streamwise offset reduced so particles originate closer to the calibrated condensation anchors.
- Decision Log:
  - The screenshot confirmed the Fleck layer was present; the next correction is spatial behavior, not more visibility.
  - Keep the ribbon placement unchanged so only the particle read changes in this pass.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: Flecks should now form short-lived local condensation puffs around the four shoulder/curl anchors instead of long smoke trails pulled behind the engines.

Vapor Dense Narrow Fleck Band Pass:
- Purpose / Big Picture:
  - After screenshot review showed the local Fleck pass became too sparse, tune Flecks into a denser narrow condensation band: a persistent root patch at the anchor plus a short, concentrated extension along the ribbon direction.
- Scope:
  - Keep development-high quality collapse active.
  - Keep mesh/UV, shader structure, calibrated anchor directions, and ribbon placement unchanged.
  - Split Fleck emission into root-band particles and trail-band particles.
  - Increase Fleck counts while narrowing cross spread.
  - Slightly lengthen Fleck lifetime from the overly sparse local pass without returning to long smoke.
- Non-Goals:
  - No final performance tuning.
  - No anchor retuning.
  - No shader rewrite.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering and XML FleckDef tuning only.
- Progress:
  - [x] Added root-band Fleck allocation so each emission keeps a dense patch near the anchor.
  - [x] Trail-band Flecks now extend along tangent in a short, dense, narrow band.
  - [x] Shoulder/Curl Fleck counts increased from the sparse local pass.
  - [x] Cross spread narrowed to avoid broad smoke-cloud reads.
  - [x] Fleck lifetime increased modestly for continuity at the anchor.
- Decision Log:
  - Use distribution shape instead of simply raising alpha: density near the root and a narrow tangent band better matches condensation than broad random smoke.
  - Keep tangent length well below the earlier smoke-trail test values.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: Flecks should read as a continuous root condensation patch that sheds into a compact narrow band along the ribbon direction, with more particles than the previous sparse local pass.

Vapor Root Core Fleck Boost Pass:
- Purpose / Big Picture:
  - Strengthen the persistent core condensation patch at each anchor after screenshot review showed the narrow-band particles were visible but the root fog still lacked thickness.
- Scope:
  - Keep calibrated anchors, mesh/UV, shader structure, and ribbon/trail behavior unchanged.
  - Increase only the root-band Fleck density, concentration, alpha, size, and vertical visibility.
  - Preserve the compact trail-band shape instead of returning to broad smoke.
- Non-Goals:
  - No anchor retuning.
  - No shader rewrite.
  - No final performance tuning.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient Fleck distribution tuning only.
- Progress:
  - [x] Root-band Fleck allocation increased to 5 for ShoulderPuff and 3 for CurlPuff.
  - [x] Root-band Flecks are more tightly concentrated near the anchor.
  - [x] Root-band alpha/scale multipliers increased, with a separate higher alpha clamp.
  - [x] Root-band Flecks are slightly raised above the normal Fleck layer for visibility.
- Decision Log:
  - Boost the root band independently so the anchor gains a persistent fog core without making the whole trail smoky.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: the root condensation core should be much more readable while the emitted particles still form a narrow band along the ribbon direction.

Vapor Fleck Altitude Layer Pass:
- Purpose / Big Picture:
  - Test and fix suspected layering loss where root condensation Flecks are visible away from the shuttle but disappear near the hull, likely because the Fleck altitude is below the skyfaller body draw layer.
- Scope:
  - Keep calibrated anchors, mesh/UV, shader structure, and Fleck distribution unchanged.
  - Move the dedicated condensation FleckDef from `MoteOverhead` to `Skyfaller` altitude with a small altitude layer increment.
- Non-Goals:
  - No particle count/alpha retuning.
  - No anchor retuning.
  - No shader rewrite.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is an XML rendering-layer change only.
- Progress:
  - [x] `CMC_ShuttleCondensationPuff` now uses `altitudeLayer=Skyfaller`.
  - [x] Added `altitudeLayerIncOffset=8` so Flecks draw slightly above the skyfaller body layer.
- Decision Log:
  - The screenshot suggested a layering issue because Flecks were visible outside the hull but the root fog disappeared near the shuttle. Raising the FleckDef altitude is a cleaner diagnostic than further increasing alpha.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: condensation Flecks should render above the shuttle body layer, making the root fog visible even where it overlaps the hull edge.

Vapor Mesh Root Core Pass:
- Purpose / Big Picture:
  - Stop relying on RimWorld Fleck draw ordering for the persistent root condensation core. Draw a dedicated short, soft vapor mesh core directly in the shuttle vapor draw path after the body render, while keeping Flecks for trailing particles.
- Scope:
  - Keep calibrated anchors, mesh/UV, shader source, and Fleck distribution unchanged.
  - Add a root-core mesh layer for ShoulderPuff and CurlPuff anchors only.
  - Use reduced streamwise offset for root-core placement, matching the intended condensation anchor area instead of the long shoulder ribbon center.
  - Draw the root-core layer above the hull with a separate y offset and root-core shader parameters.
- Non-Goals:
  - No anchor root/tail/outward retuning.
  - No shader rewrite.
  - No final art/performance tuning.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient draw-layer behavior only.
- Progress:
  - [x] Added a root-core mesh draw pass for non-EdgeRibbon vapor anchors.
  - [x] Added root-core placement with shortened streamwise offsets.
  - [x] Added root-core shader parameter overrides for a short, wide, soft, high-alpha condensation patch.
  - [x] Root-core draw uses a high y offset so it is not hidden by the skyfaller body.
- Decision Log:
  - The screenshot after altitude changes suggested Flecks alone are not reliable for the hull-overlapping core. Drawing the core mesh from `VaporDrawer` gives deterministic ordering relative to the shuttle body.
  - Keep Flecks as secondary moving particles so they can remain narrow/directional without carrying the whole core visual.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: each shoulder/curl vapor anchor now draws a persistent mesh-based condensation core above the hull, with Flecks continuing to shed into a narrow band along the ribbon direction.

Vapor Root Core Outward Offset Pass:
- Purpose / Big Picture:
  - Keep the top root-core condensation partially hidden as expected, but push the other three root-core patches outward so they are not swallowed by the hull.
- Scope:
  - Adjust only the mesh root-core layer placement.
  - Keep anchor calibration, ribbon placement, Fleck placement, mesh/UV, and shader source unchanged.
- Non-Goals:
  - No Fleck retuning.
  - No anchor root/tail/outward retuning.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient draw placement only.
- Progress:
  - [x] Added per-anchor root-core normal offset resolution.
  - [x] Kept `UpperRearPodOuterShoulder` root-core at its calibrated position.
  - [x] Pushed `LowerRearPodOuterShoulder`, `UpperPodRootCurl`, and `LowerPodRootCurl` root-core patches outward.
- Decision Log:
  - Move only the root-core mesh layer because the screenshot showed the new core exists, but three core patches need to sit outside the hull while the top one can remain partly occluded.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: three non-top root-core condensation patches should be shifted outward from the hull without changing ribbon or Fleck directions.

Vapor Root Core Layer Split Pass:
- Purpose / Big Picture:
  - Test the hypothesis that three root-core patches are still hidden by hull draw order while the top shoulder core can remain partially occluded.
- Scope:
  - Adjust only root-core mesh y offsets.
  - Keep top shoulder root-core at its existing layer.
  - Raise lower shoulder and both curl root-core patches above the hull.
  - Keep calibrated anchors, ribbon placement, Fleck placement, mesh/UV, shader source, and FleckDef unchanged.
- Non-Goals:
  - No Fleck retuning.
  - No anchor retuning.
  - No shader rewrite.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient draw placement only.
- Progress:
  - [x] Added per-anchor root-core y offset resolution.
  - [x] Kept `UpperRearPodOuterShoulder` at the existing root-core layer.
  - [x] Raised `LowerRearPodOuterShoulder`, `UpperPodRootCurl`, and `LowerPodRootCurl` root-core layers.
- Decision Log:
  - If the three non-top cores appear after this pass, the remaining issue was draw-order/altitude, not particle density or shader strength.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: only the top shoulder root-core remains at the partially occluded layer; the other three root-core patches should now render clearly above the hull.

Vapor Ribbon Removal And Motion Continuity Pass:
- Purpose / Big Picture:
  - Remove the visible ribbon mesh effect from the current vapor presentation, keep only mesh root-cores plus Fleck particles, raise the middle root-core layers further, and compensate Fleck density for fast skyfaller motion so particles remain visually continuous.
- Scope:
  - Disable main vapor ribbon mesh drawing by default while preserving root-core mesh drawing.
  - Raise the two middle root-core layers further.
  - Add per-anchor previous-root tracking in the Fleck emitter.
  - Add motion-distance based Fleck bonus particles and interpolate emission between previous and current root positions.
- Non-Goals:
  - No shader source rewrite.
  - No anchor root/tail/outward retuning.
  - No final performance tuning.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient draw and Fleck-emission behavior only.
- Progress:
  - [x] Main vapor ribbon mesh is disabled by default via `DrawMainVaporRibbonMesh=false`.
  - [x] Root-core mesh drawing remains active for shoulder/curl anchors.
  - [x] `LowerRearPodOuterShoulder` and `UpperPodRootCurl` root-core y offsets were raised further.
  - [x] Fleck emitter now stores previous root positions per skyfaller-anchor.
  - [x] Fleck emitter adds speed/motion-based bonus particles and backfills between previous/current root positions.
- Decision Log:
  - Remove the ribbon visual rather than continuing to tune it because the desired look is now root condensation plus a dense particle band.
  - Use actual root motion between emissions as the continuity signal; this adapts to animation speed without hardcoding mode-specific speeds.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
  - A direct trailing-whitespace scan over vapor source, the vapor FleckDef XML, and this ExecPlan found no matches.
- Outcome / Handoff:
  - Current state: the visible vapor should be root-core mesh plus Flecks only; middle cores should sit higher, and particles should stay denser/continuous during fast shuttle motion.

Vapor Stratified Fleck Continuity Pass:
- Purpose / Big Picture:
  - Improve the visible continuity of the root-to-trail condensation band after screenshot review showed the particles still reading as separated beads during fast shuttle motion.
- Scope:
  - Keep mesh/UV, shader source, calibrated anchors, and root-core mesh placement unchanged.
  - Retune only the Fleck emission distribution and dedicated condensation Fleck lifetime.
  - Replace random trail sampling with stratified samples across the root band, tangent band, and previous-root-to-current-root motion path.
  - Increase development-time motion compensation density while slightly reducing individual Fleck size so continuity comes from overlap, not larger dots.
- Non-Goals:
  - No anchor retuning.
  - No ribbon mesh restoration.
  - No shader rewrite.
  - No final performance tuning.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient Fleck emission and FleckDef rendering lifetime tuning only.
- Progress:
  - [x] Fleck trail placement now uses stratified samples instead of purely random `t` values.
  - [x] Motion backfill now uses stratified previous/current root interpolation so fast movement leaves fewer gaps.
  - [x] Shoulder/Curl base Fleck counts and motion bonus density increased for development visibility.
  - [x] Individual Fleck scale and jitter were reduced so the band should look more continuous and less like widely spaced round blobs.
  - [x] Dedicated condensation Fleck lifetime was lengthened modestly with slower growth for more overlap.
- Decision Log:
  - The latest screenshot suggested the remaining issue was sampling distribution, not anchor direction or layer visibility.
  - Prefer denser, smaller, stratified Flecks over simply increasing alpha or scale, because bigger particles made the effect read as dotted smoke.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
  - `git diff --check` passed with only existing LF/CRLF warnings.
- Outcome / Handoff:
  - Current state: Flecks should form a denser, more continuous narrow condensation band from each active root core, with motion-aware backfill reducing gaps during fast shuttle movement.

Vapor Leaving Startup Delay Pass:
- Purpose / Big Picture:
  - Delay condensation vapor during shuttle launch so it does not appear immediately at low speed before the vehicle has accelerated enough to plausibly form condensation effects.
- Scope:
  - Adjust only the Leaving vapor envelope timing.
  - Keep incoming vapor timing, calibrated anchors, Fleck distribution, mesh/UV, shader source, and draw layers unchanged.
- Non-Goals:
  - No anchor retuning.
  - No Fleck count/scale retuning.
  - No shader rewrite.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient rendering envelope timing only.
- Progress:
  - [x] Added a 1.0-second launch vapor delay using `LeaveMapAfterTicks` to convert seconds into normalized animation time.
  - [x] Added a short 0.28-second smooth fade-in after the delay so vapor does not pop on.
  - [x] The delay is applied through `ShuttleFlightVfxVaporProgress`, so mesh root cores and Flecks are gated together.
- Decision Log:
  - Use elapsed launch time rather than a hard normalized threshold so the delay remains roughly 0.6 seconds if the skyfaller launch duration changes.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
- Outcome / Handoff:
  - Current state: Leaving vapor should remain absent for roughly the first 1.0 seconds of takeoff, then fade in smoothly once the shuttle has visibly accelerated.

Vapor Speed Adaptive Bridge Fleck Pass:
- Purpose / Big Picture:
  - Reduce the dashed/beaded look of the condensation band during fast shuttle motion by making Fleck continuity adapt to actual root motion speed.
- Scope:
  - Keep anchors, root-core mesh, shader source, mesh/UV, and the 1-second launch startup delay unchanged.
  - Add a speed-based bridge Fleck pass between previous and current root positions.
  - Compute bridge count from motion distance and a speed-adjusted target spacing instead of using only a fixed random bonus count.
- Non-Goals:
  - No anchor retuning.
  - No ribbon mesh restoration.
  - No shader rewrite.
  - No final performance tuning.
  - No gameplay, UI, launch, cargo, holder, or save/load changes.
- Migration / Save-Load Risk:
  - No save/load risk. This is transient Fleck emission behavior only.
- Progress:
  - [x] Fleck emitter now tracks ticks since each anchor last emitted.
  - [x] Added bridge Flecks along the previous-root-to-current-root sweep path.
  - [x] Bridge Fleck count now uses `motionDistance / spacing`, with tighter spacing at higher speed.
  - [x] Bridge Flecks use smaller jitter and a short tangent offset so they fill gaps without becoming broad smoke.
- Decision Log:
  - The screenshot showed long, separated bead strings, which points to fixed-count sampling being too sparse for high screen-space speed.
  - Use speed-adaptive spacing so faster shuttle movement automatically creates more interpolated particles.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed with only existing LF/CRLF warnings.
- Outcome / Handoff:
  - Current state: fast launch movement should insert extra Flecks between old and new anchor positions, making the condensation band more continuous with fewer visible gaps.
