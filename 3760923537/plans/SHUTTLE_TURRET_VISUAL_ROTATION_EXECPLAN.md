# Shuttle Turret Visual Rotation

## Purpose / Big Picture

Add a first map-side visual layer for the Kun Peng shuttle's external weapon stations. The visible turret sprites should sit on the numbered weapon-station positions identified from `DefaultTurrent.png`, appear only when the corresponding weapon slot is installed, and rotate toward the weapon runtime target, using the Celestial Arsenal turret pattern as a reference for separating mount placement from turret aim rotation.

## Scope

- Add a lightweight shuttle host comp that draws installed weapon turret sprites during `PostDraw`.
- Add a controller-side read helper that exposes weapon visual snapshots without letting the visual comp mutate runtime state.
- Configure three Kun Peng mount positions by parent weapon slot index rather than by module def name.
- Keep rotation smoothing transient and visual-only.
- Gate confirmed launch through a transient prelaunch visual return when drawn turrets are not at their idle launch angle.
- Surface numbered weapon slots in the Defense page weapon cards, overview hotspots, and tooltips.
- Build and content-validate the change.

## Non-Goals

- No weapon targeting, firing, projectile, ammo, CE, or balance behavior changes.
- No save/load schema changes and no new Scribe labels.
- No `ShuttleProfile` changes.
- No gameplay targeting, firing, ammo, or weapon command changes from the slot-numbering UI adaptation.
- No holder, cargo, launch transfer, rollback, or arrival transaction changes; the launch change is limited to a visual preflight wait before `ElectricShuttleLaunchService.ExecuteLaunch`.
- No new public third-party API surface.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- Celestial Arsenal reference implementation under `_ModDevReference/.../[DPC]Celestial_Arsenal/.../Solution`

## Architecture Constraints

- `AssemblyState` remains the installed topology source.
- `ShuttleProfile` remains derived and non-persisted.
- `RuntimeState` remains the durable weapon target/cooldown/ammo truth.
- The new visual comp must read through a narrow controller helper and must not write weapon runtime fields.
- Turret visual angles are transient presentation state only.
- Host rotation moves mount anchors; turret aim rotation is independent and follows target angle.
- The prelaunch return stores only transient command context and must not persist `TransportersArrivalAction` or derived launch input.

## Touched Files

- `plans/SHUTTLE_TURRET_VISUAL_ROTATION_EXECPLAN.md`: this execution record.
- `Source/Core/ShuttleController.WeaponVisual.cs`: read-only weapon visual snapshot builder, including parent slot index.
- `Source/Core/ShuttleAssemblyReadSnapshotBuilder.cs`: numbered weapon slot labels for assembly browsing, including old generic-label saves.
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`: numbered weapon slot labels and parent slot data for weapon controls.
- `Source/Presentation/ShuttleWeaponBayReadModel.cs`: weapon slot/read-control parent slot fields.
- `Source/Comps/WeaponVisual/CompModularShuttleLandingGearVisual.cs`: map-side landing-gear underlay drawing.
- `Source/Comps/WeaponVisual/CompModularShuttleWeaponTurretVisual.cs`: map-side turret sprite drawing and smoothing.
- `Source/Commands/ShuttleLaunchCommandHandler.cs`: prelaunch visual return gate before executing the existing electric launch service.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployVisualAssets.cs`: skyfaller landing-gear deploy asset loading.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerDeployVisualDrawer.cs`: skyfaller landing-gear deploy drawing.
- `Source/Rendering/SkyfallerDeploy/ShuttleSkyfallerTurretVisualDrawer.cs`: skyfaller weapon-station turret drawing from installed weapon snapshots.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponMuzzleResolver.cs`: slot-indexed turret muzzle origin resolution.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTargetValidator.cs`: target validation uses the same target-specific muzzle source as firing.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponFireControlPolicy.cs`: fire-control readiness uses the updated resolver path.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponBurstExecutor.cs`: committed shots inject the turret muzzle draw position into the shuttle muzzle verb.
- `Source/Defs/ShuttleWeaponModuleDef.cs`: documents static muzzle cell offsets as fallback data.
- `Source/World/ModularShuttleIncoming.cs`: incoming skyfaller deploy layer ordering.
- `Source/World/ModularShuttleLeaving.cs`: leaving skyfaller deploy layer ordering.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Source/UI/Common/Actions/Defense/ShuttleDefenseActionTargets.cs`: defense action target slot metadata.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseActionPanel.cs`: selected weapon subtitle slot display.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseActionTargetFactory.cs`: defense action target slot metadata copy.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseReadModel.cs`: defense weapon entry slot metadata.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseSystemPanel.cs`: weapon card and hotspot slot display.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseTooltipBuilder.cs`: weapon slot tooltip line.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponDescriptorBuilder.cs`: slot-index-aware overview anchors.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponModelBuilder.cs`: weapon slot metadata projection.
- `Defs/Buildings/Buildings_ShuttleCore.xml`: host comp configuration for three Kun Peng slot-indexed turret mounts.
- `Defs/ModularShuttle/Assembly/Assembly_ShuttleSegments.xml`: numbered weapon slot label keys.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: prelaunch return message and weapon slot labels.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: prelaunch return message and weapon slot labels.
- `Textures/Things/Building/ModularShuttle/KunPeng/DefaultTurrent.png`: user-supplied sprite consumed by the new visual comp.
- `Textures/Things/Building/ModularShuttle/KunPeng/KunPengShuttleLanded_*.png`: generated landed shuttle body textures using the skyfaller body plus the two `pelican_AT1.png` landing-gear components.
- `Textures/Things/Building/ModularShuttle/KunPeng/KunPengLandingGearLayer_*.png`: generated transparent landing-gear underlay textures used by the landing-gear visual comp.

## Migration / Save-Load Risk

No Scribe labels, persisted C# fields, Def names, holder records, launch payloads, or runtime state bucket schemas are changed. The new XML comp properties are static Def data only. Existing saves that load the host ThingDef will receive the new visual comp from Def loading without migrating saved data. Pending prelaunch turret return is intentionally transient and is lost if the game is saved/reloaded during that short visual wait.

## Implementation Plan / Milestones

### Milestone 1: Visual Read Snapshot

- Action: Add a partial controller helper that enumerates installed enabled `ShuttleWeaponModuleDef` modules and returns module def name, runtime target, hold-fire state, warmup/cooldown/active flags, and module instance ID.
- Verification: Code review for read-only access and no state mutation.

### Milestone 2: Turret Drawing Comp

- Action: Add a host comp with XML-authored mount specs, transient angle cache, target angle calculation, idle angle fallback, and `Graphics.DrawMesh` sprite drawing.
- Verification: Build compile check and visual math review.

### Milestone 3: Kun Peng Config

- Action: Wire the comp onto `CT_ModularShuttleHost` with slot-indexed mounts and the `DefaultTurrent` texture.
- Verification: Content validation resolves comp class and texture path.

### Milestone 4: Validation

- Action: Run whitespace, Release build, and content validation.
- Verification: Commands below.

### Milestone 5: Landed Body Texture Separation

- Action: Generate landed host textures from `KunPengShuttleSkyfaller_*.png` and the two landing-gear components in `pelican_AT1.png`, then point the host graphic to `KunPengShuttleLanded`.
- Verification: Content validation resolves the new graphic path.

### Milestone 6: Layered Landing Gear / Turret Ordering

- Action: Split landing gear out of the host body texture into a dedicated underlay comp, point the host body back to `KunPengShuttleSkyfaller`, and place turret draw altitude between landing gear and hull body.
- Verification: Release build and content validation resolve the new comp and texture path.

### Milestone 7: Skyfaller Gear / Prelaunch Turret Return

- Action: Update incoming/leaving skyfaller deploy overlays to use the new `KunPengLandingGearLayer_*` textures, remove the obsolete barrel overlay, and queue confirmed launches behind a transient turret idle return when needed.
- Verification: Release build and content validation succeed; manual launch smoke test should confirm the turret returns before the leaving skyfaller spawns.

### Milestone 8: Weapon Station Numbering / Defense UI Adaptation

- Action: Number the three weapon module slots, carry parent slot metadata through weapon bay read models, match turret visuals by parent slot index, and show weapon station labels in Defense page cards, overview hotspots, selected weapon info, and tooltips.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 9: Launch Return / Station 2 Placement Tuning

- Action: Make launch idle-return animate from the current target angle even when no prior draw cache exists, drive the pending return by tick-only movement, and move weapon station 2 out of the belly center to pair with station 1 across the hull.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 10: East-Authored Idle Angle Correction

- Action: Correct Kun Peng default turret idle angles from north-facing `0` to west/tail-facing `270` for the east-authored shuttle view, and document that idle angles are RimWorld world angles rather than raw PNG barrel angles.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 11: Hold Last Aim / Launch-Only Return

- Action: Stop normal no-target drawing from returning turrets to their idle angle; hold the last visual angle after combat and reserve idle return for the confirmed-launch preflight path.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 12: Observable Shortest-Path Launch Return

- Action: Split launch-return detection from movement, add configurable launch return speed and minimum queued return ticks, and rely on `Mathf.MoveTowardsAngle` / `Mathf.DeltaAngle` for shortest-path rotation before liftoff.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 13: Skyfaller Installed Turret Layer

- Action: Add an incoming/leaving skyfaller turret visual layer that reads the inner shuttle controller weapon snapshots and draws only mounted weapon stations with installed enabled weapon modules.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 14: Turret Visual Allocation Reduction

- Action: Reuse controller weapon visual snapshot objects, remove per-frame angle-state string key creation, and parse parent slot indices without substring allocation.
- Verification: Release build, whitespace check, and content validation succeed.

### Milestone 15: Slot-Indexed Projectile Muzzle Origin

- Action: Resolve projectile launch origins from the installed weapon station's visible turret mount plus a target-rotated muzzle forward offset, keeping module `muzzleCellOffsets` as fallback only.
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

Not required for this task; no holder/cargo/launch behavior changed.

Recommended in-game visual smoke tests:

- Install a weapon module in weapon station 1 and verify only the station 1 turret appears on the Kun Peng body.
- Install a weapon module in weapon station 2 and verify only the station 2 turret appears on the Kun Peng body.
- Install a weapon module in weapon station 3 and verify only the station 3 turret appears on the Kun Peng body.
- Swap the same weapon def between stations and verify the visual follows the installed station, not the weapon def.
- Set a forced target from the Defense page and verify each installed turret rotates toward the selected target.
- Clear targets and verify turrets hold their last aim angle.
- Confirm launch with off-default turret angles and verify turrets return to their idle tail-facing angles before flame/liftoff starts.
- Confirm launch with a turret near the 0/360 angle boundary and verify the return uses the short path.
- Launch and arrive with weapons installed in stations 1/2/3 and verify only those installed station turrets appear on the skyfaller.
- Launch and arrive with an empty weapon station and verify its authored mount does not appear on the skyfaller.
- Rotate/place a shuttle in each map rotation and verify mount anchors remain attached to the hull.
- Open the Defense page and verify weapon cards, overview hotspots, selected weapon details, and tooltips show the matching weapon station number.

## Progress

- [x] Read current shuttle host draw path, weapon runtime state, weapon targeting, muzzle resolver, and Celestial Arsenal turret reference behavior.
- [x] Add visual read snapshot helper.
- [x] Add turret visual comp.
- [x] Configure Kun Peng host comp and csproj includes.
- [x] Run validation.
- [x] Apply first in-game visual calibration pass after screenshot feedback: larger draw size, higher/closer mount offsets, and lower draw altitude relative to the shuttle hull.
- [x] Generate no-barrel landed body textures with the two landing gear components under the skyfaller hull and switch the host graphic path to them.
- [x] Reposition the front landing-gear component upward under the nose and raise the dynamic turret draw altitude so landing-gear art sits below turret visuals.
- [x] Split landing gear into its own low-altitude underlay texture, move the inner gear farther left/under the hull, and set turret altitude below the hull but above the gear.
- [x] Tighten the inner landing-gear placement so only a very short underside segment remains visible.
- [x] Change landing-gear drawing to use `Graphic_Multi` so it follows the host body's rotation and draw-size handling instead of being manually squashed by a raw matrix.
- [x] Move the two turret mount anchors slightly farther outward horizontally after screenshot review.
- [x] Move the right turret anchor farther right and set all turret idle angles through the east-authored angle convention.
- [x] Update incoming/leaving skyfaller deployment animation to use `KunPengLandingGearLayer_*` and stop drawing `CAT_pelican_barrel_full`.
- [x] Add transient launch preflight so off-idle turret visuals rotate to idle before the original electric launch transaction starts.
- [x] Number the three weapon slots and expose parent slot metadata through weapon bay read models.
- [x] Bind turret visual mounts to parent weapon slot indices 1, 2, and 3 instead of module def names.
- [x] Adapt Defense page weapon cards, overview hotspots, selected weapon details, and tooltips to show weapon station labels.
- [x] Recheck skyfaller deploy animation against the layered landing gear and change leaving gear retract progress to use normalized animation time instead of `ticksToImpact`.
- [x] Restore visible launch idle-return behavior and move station 2 to the paired rear-side mount position.
- [x] Correct east-authored default turret angle so the east-facing shuttle's turrets point west toward the tail, and record the angle convention in design docs.
- [x] Change no-target turret drawing to hold the last visual angle and keep default return launch-only.
- [x] Make launch preflight return visibly dynamic by separating need detection from tick-based movement, with configurable speed/minimum queued ticks and shortest-path angle math.
- [x] Add installed-only turret drawing to incoming and leaving skyfaller flight animation.
- [x] Reduce per-frame turret visual allocations by reusing snapshots, storing angle-state identity fields, and parsing parent slot IDs without substring creation.
- [x] Move shuttle weapon projectile origins to the matching visible turret muzzle for target validation and committed shots.
- [x] Adapt Shuttle Control browser previews to the layered Kun Peng landed visual without adding page-specific preview composition.

## Surprises & Discoveries

- Celestial Arsenal does not own turret targeting; it reuses `top.CurRotation` / `AimAngleOverride` and only adds rotated overlay/barrel drawing.
- Current shuttle weapons already keep `currentTarget`, `forcedTarget`, and last muzzle source in private weapon runtime state.
- Current Kun Peng directional textures are identical, but the new mount math is authored against the east-facing art and rotates anchors by host rotation for future directional correctness.
- The content validator resolves the new `DefaultTurrent` texture reference successfully.
- The initial `1.60` draw size was too small because the source texture has large transparent padding. The visible alpha region needs a larger mesh draw size than the apparent turret body size.
- Drawing at `BuildingOnTop` made the turrets look like they were floating above the hull. The visual now draws relative to the parent draw altitude with a small negative offset so the hull can visually sit over the mount.
- `pelican_AT1.png` contains two separate landing-gear components on a full 1994x1403 canvas, but the front component needed to be repositioned forward under the nose for the landed preview.
- `CAT_pelican_barrel_full.png` was intentionally excluded from the landed host texture so it does not duplicate or fight the runtime rotating turret visual.
- After in-game screenshot review, the front landing gear exposed too much of the full skid. Moving it upward makes the hull mask most of the support, leaving only the outer foot/strut visible.
- A single combined landed body texture cannot place the turret between hull and landing gear. The landing gear must be drawn as a separate lower layer for the intended ordering.
- The inner landing gear should be almost completely hidden by the hull. The final visible alpha target is a short underside strip rather than the full skid.
- Manual mesh drawing used the authored draw size without RimWorld's `Graphic_Multi` east/west handling, making the landing gear look horizontally compressed in-game. Drawing it through `Graphic_Multi` keeps it at the same visual scale as the hull.
- The skyfaller deploy path still used the older full-canvas `CAT_pelican_landingGear_full` / barrel pair after the map-side visual moved to `KunPengLandingGearLayer`. It needed the same split-layer source to avoid mismatched takeoff/landing visuals.
- Confirmed launch is synchronous, so visible turret return needs a transient comp-owned pending command. The pending command re-enters the existing controller command boundary after the visual angle reaches idle instead of changing holder/cargo launch internals.
- Existing saves can retain the old generic weapon slot label key in `AssemblyState`; Def changes alone are not enough to rename those slots in every UI. The read-model builders now number generic weapon slots at presentation time.
- Matching turret mounts by module def name is unstable once the same weapon module can be installed in more than one weapon station. Parent slot index is the stable placement key.
- Leaving skyfallers do not share the same reliable tick semantics as incoming skyfallers. Gear retraction is now driven by normalized launch animation time so the layer cannot stay deployed because of reversed `ticksToImpact` behavior.
- The post-fix game log showed skyfaller creation succeeded, then drawing failed because `ShuttleSkyfallerDeployVisualAssets.Shared` initialized before its `RotationSuffixes` dependency.
- Launch idle-return could be skipped when an angle state did not already exist, because the return path created the state at the idle angle. Seeding missing state from the current target angle preserves the visible return.
- Moving launch return in both `CompTick` and `PostDraw` made the visual return faster than the pending-launch wait implied. During pending return, tick movement now owns the angle change and draw only displays it.
- Weapon station 2's previous `(0.52, 0, -1.42)` mount was a belly-center placement rather than the paired rear-side placement the art expects.
- `DefaultTurrent.png` visually points west, but the runtime draw path applies `artworkRotationOffset`; `idleAngleEast` must be read as a world angle for the east-authored shuttle, not as the PNG's local barrel direction.
- In RimWorld angle terms for the east-authored Kun Peng view, `0` points north, `90` points east/nose, `180` points south, and `270` points west/tail.
- The intended combat presentation is "hold last aim" after the target disappears. Returning to default during ordinary no-target drawing made the launch preflight return visually meaningless.
- Launch preflight should avoid expensive state inference: if a mounted turret has no cached visual angle and no current target angle, treat it as already default so unknown presentation state cannot block launch.
- The first queue check must not move turret angles. Moving during detection can consume a small offset and immediately start launch, making the preflight return invisible.
- `Mathf.MoveTowardsAngle` and `Mathf.DeltaAngle` provide shortest-path circular angle behavior and avoid long spins across the 0/360 boundary.
- Leaving skyfallers can wrap the shuttle inside `FlyShipLeaving.Contents` / `ActiveTransporterInfo` instead of placing the shuttle directly in `innerContainer`; skyfaller visual helpers that need controller state must check `Contents.GetShuttle()` first.
- Skyfaller turret drawing should not enumerate XML mounts directly as visible turrets. The controller weapon visual snapshots remain the installed/enabled source, so empty authored stations stay invisible during flight.
- The remaining turret visual lookup loops are bounded by authored weapon mounts and installed weapon modules. For Kun Peng this is only three mounts, so replacing them with dictionaries would likely add more overhead and complexity than it removes.
- The main avoidable cost in the turret visual path was GC churn, not draw-call count: snapshot construction, string key concatenation, and slot-ID substring parsing could all happen during rendered frames.
- The old weapon-module `muzzleCellOffsets` are too coarse for the new visuals: they know weapon def shape but not which numbered station the module is installed in, nor the current turret aim angle.
- Celestial Arsenal's muzzle effect pattern rotates a muzzle offset by the current turret angle. The shuttle implementation now follows the same principle with the visible station mount as center and the target angle as rotation.
- Static landed browser textures drifted from the current map-side layered visual. Browser previews need to compose from the runtime body, landing-gear comp texture, and turret comp mounts rather than relying on `KunPengShuttleLanded_east`.
- The browser preview RenderTexture was drawn with `alphaBlend=false`, so transparent pixels appeared as a black rectangle in IMGUI. The paint overlay must also be drawn onto the active RenderTexture with transparent blending; `Graphics.Blit` replaces the whole target and can wipe out lower layers.

## Decision Log

- Keep turret angle smoothing non-persisted because it has no gameplay meaning and should not churn saves.
- Put mount definitions on the shuttle host comp rather than in `ShuttleProfile`; these are visual placement details, not derived capability.
- Draw only installed matching weapon modules so empty weapon slots remain visually empty.
- Use the user-supplied `DefaultTurrent.png` directly through `ContentFinder` with a configurable artwork rotation offset.
- After screenshot feedback, keep calibration in XML where possible: `turretDrawSize`, `drawAltitudeOffset`, and each mount `localOffset` can be tuned without changing weapon runtime behavior.
- Keep cannon/barrel art out of the static landed hull texture; the rotating turret comp remains responsible for weapon visuals.
- Draw the runtime turret layer below the host body but above the separate landing-gear underlay.
- Supersede the combined `KunPengShuttleLanded` host graphic path with a layered setup: host body uses `KunPengShuttleSkyfaller`, landing gear uses `KunPengLandingGearLayer`, and turret draws between them.
- For skyfallers, draw only the landing-gear deploy layer and remove the old static barrel overlay because turret art is no longer authored as part of the deployment overlay set.
- Keep prelaunch turret return visual-only: force the turret draw angle toward idle while pending, then call the original `ConfirmLaunchCommand` path after the angles settle.
- Treat weapon station number as presentation/Def metadata, not runtime truth. The durable source remains the module's parent slot ID, and visual snapshots parse the slot index from that ID.
- Slot-indexed turret mounts take precedence over module instance/def fallback so a weapon installed in station 3 cannot draw on station 1 just because it shares the same weapon def.
- Keep incoming deployment keyed to ticks-to-impact, but drive leaving retraction from `TimeInAnimation` because takeoff is a reversed skyfaller path.
- Launch idle-return uses a separate `launchIdleReturnSpeedDegreesPerSecond` so target tracking can stay responsive while the prelaunch return remains visible.
- Station 2 is now authored as `(-2.05, 0, 1.30)`, pairing with station 1's `(-2.17, 0, -1.68)` while leaving a small perspective offset.
- Use `idleAngleEast=270` for the Kun Peng default tail-facing orientation when the east-facing texture has its tail to the west. Other host rotations should be produced through `RotateEastAuthoredAngle`, not by per-rotation reinterpretation of the PNG.
- No-target map-side drawing holds `TurretAngleState.CurrentAngle`; only `TryQueueLaunchAfterIdle` / `AdvancePendingLaunchIdleReturn` may drive a turret back to `ResolveIdleAngle`.
- Launch preflight uses `launchIdleReturnSpeedDegreesPerSecond=120` and `minLaunchIdleReturnTicks=18` for Kun Peng so return is visible before the electric launch service begins flame/liftoff.
- Skyfaller launch/arrival draws turret visuals in default/stowed angle only. Combat last-aim state remains map-side presentation, while preflight return guarantees leaving animation starts from the default pose.
- Keep turret visual lookup as small-list scans and focus optimization on allocation avoidance. Snapshot lists/objects are caller-owned and reused, angle states store module/mount identity fields directly, and parent slot indices are parsed without allocating substrings.
- Use the host turret visual mount authoring as the normal Kun Peng projectile origin source. The resolver runs only during target validation and firing, not every draw frame, and keeps `muzzleCellOffsets` as fallback for weapons without a matching visual mount.
- Target validation and committed projectile launch must both pass the candidate/current target to the muzzle resolver so line of sight/range checks and the visible projectile origin agree.
- Keep Shuttle Control browser-image adaptation inside the existing paint preview source/baker path. Main, settings, and defense UI should share the cached `LandedBrowser` RenderTexture keyed by paint scheme and installed weapon-station mask instead of adding page-specific shuttle preview composition or a broad shared superclass.
- Browser preview layer order mirrors the map-side landed visual: landing gear first, installed/stowed turret mounts next, base body above them, and paint overlay last.
- Browser preview output stays transparent; page drawers should use `ShuttlePaintPreviewDrawer` rather than raw `GUI.DrawTexture` defaults so alpha blending is consistent.

## Outcome / Handoff

- Current state: implemented and first visual calibration pass applied. Installed weapon modules now get map-side turret sprites on the matching numbered Kun Peng weapon stations. The sprites rotate toward forced/current weapon targets, hold their last aim when combat ends, and return to their configured idle angles only during launch preflight. Shuttle Control browser previews now compose the runtime body, landing gear, installed/stowed turrets, and paint overlay through the shared paint preview baker.
- Verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Landed texture update verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures and resolved the new `KunPengShuttleLanded` texture path.
- Front landing-gear/turret layer adjustment verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Layered landing-gear/turret ordering verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Inner landing-gear fine-tune verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Landing-gear scale fix verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Turret horizontal fine-tune verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Turret idle-angle fine-tune verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Skyfaller gear / prelaunch turret return verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Weapon station numbering / Defense UI adaptation verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Animation / assembly adaptation recheck verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Leaving skyfaller creation failure hardening verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Skyfaller deploy visual static-initializer fix verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Launch return / station 2 placement tuning verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- East-authored idle angle correction verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Hold last aim / launch-only return verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Observable shortest-path launch return verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Skyfaller installed turret layer verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Turret visual allocation reduction verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Slot-indexed projectile muzzle origin verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Shuttle browser preview layered-source verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Remaining risk: browser preview layer ordering and exact turret/gear occlusion still need one in-game screenshot check because Codex cannot render RimWorld IMGUI/RenderTexture output directly.
- Remaining risk: in-game visual alignment still needs another smoke test because Codex cannot inspect the live RimWorld render. If the sprite's default left-facing artwork correction is off, tune `artworkRotationOffset` from `90` to `-90` or adjust the idle angles.
- Remaining risk: manual launch smoke testing is still needed to confirm the pending turret return is visually noticeable before the leaving skyfaller appears, especially when the game is paused or the camera is on the world map.
- Remaining risk: station 2 turret mount uses an inferred center-lower offset and needs one in-game screenshot pass against the final art.
- Next step: in-game station-swap, force-target, Defense page card, and launch tests.
