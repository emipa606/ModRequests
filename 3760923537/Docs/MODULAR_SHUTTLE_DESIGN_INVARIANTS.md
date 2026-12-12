# Modular Shuttle Design Invariants

This document records intentional Modular Shuttle design decisions that should not be
treated as bugs during implementation or review.

## Modules Are Not Auto-Installed After Construction

A newly built modular shuttle is not expected to come with functional modules pre-installed.

Construction creates the shuttle assembly structure. Segment slots and module slots may be
created or materialized as empty runtime slots so the UI can display valid installation
targets. Installing cockpit, reactor, battery, cargo, navigation, support, or other modules
is a later player-driven action.

Required module slots are launch-readiness requirements, not construction-time auto-install
rules. A required module slot may remain empty after construction, but launch validation must
block launch until the player installs a compatible module.

Validators must not install modules. Bootstrap/initialization code may create empty slots,
but it must not create installed module instances unless a future explicit blueprint/autofill
feature is added.

Auto-installing modules is not baseline behavior. An explicit player-selected complete-build
preset may combine its included systems' research, materials, hauling, and work into the host
building project, then install the paid topology through controller commands when the host
finishes. The ordinary bootstrap must still create empty topology, and From Scratch mode must
retain the empty-airframe result.

The selected preset is a per-save construction policy for future shuttle projects. Each host
captures a one-shot installation decision when it is first created; changing the save's policy
must not retrofit a completed host, including an empty host that later respawns after flight.

## Assembly Construction Does Not Require Internal Shuttle Power

Internal shuttle power gates installed module runtime behavior, not player assembly work.

An unpowered shuttle may still build segment construction orders, build module construction
orders, replace modules, and complete assembly construction progress. Lack of stored shuttle
energy, an offline internal bus, an offline reactor, or zero grid export must not be used as a
hard failure condition for starting or ticking assembly construction.

The hard gates for assembly construction orders are limited to assembly and resource concerns:
target def resolution, `playerInstallable`, research unlocks, slot/segment/module compatibility,
cargo-sensitive guards, active or recovery transfer guards, required-slot and removal guards,
available materials, and the absence of another active assembly construction order.

Construction order progress belongs in `ShuttleRuntimeState`, not `ShuttleAssemblyState`.
Starting an order may reserve or consume materials, and completion should reuse the existing
`InstallSegmentCommand`, `InstallModuleCommand`, or `ReplaceModuleCommand` path so final
validation remains centralized.

Authored shuttle, segment, and module work values are balance units. Effective new work uses
the centralized `0.1 × authored work × player construction-work multiplier` policy. Assembly
orders snapshot that effective total when created and must not be rewritten when the setting
changes. The complete starter preset aggregates the host and included-part authored work first,
then applies the policy once; it must not multiply included parts twice.

Do not add a required `constructionEnergyCostWd` field for the first construction-order pass.
If an experimental field exists during development, its default must be zero and it must not
block `BeginConstruction`, display as a first-version UI cost, or consume
`ShuttleRuntimeState.Power.StoredEnergyWd`.

If construction ever becomes power-sensitive later, it should be an optional speed modifier
instead of a hard gate. The baseline construction tick advances by work ticks only; unpowered
construction must not pause or fail.

## Optional Means Default/Fallback Compatibility

In the current modular shuttle design, `Optional` often represents the
default/fallback/permissive slot type. It should not automatically be interpreted as missing
data or an authoring error.

Omitted, empty, or default slot-type fields may intentionally normalize to Optional/Default
when the intended behavior is broad compatibility. Reviewers and Codex should not flag this
behavior as a bug unless the product design explicitly changes.

Required behavior should be expressed through explicit readiness constraints such as
`isRequired=true`. Optional/default compatibility and launch-readiness requirements are
separate concepts.

If future strict Def validation is added, it must preserve intentional Optional/Default
fallback behavior and distinguish between product-designed defaults and genuinely malformed
authoring data.

## Turret Visual Angles Are World Angles, Not Texture Angles

Kun Peng weapon-station visual mounts are authored against the east-facing shuttle texture.
For that east-authored configuration, `idleAngleEast` uses RimWorld world direction angles:
`0` points north, `90` points east toward the nose, `180` points south, and `270` points west
toward the tail. The raw turret PNG's barrel direction is corrected separately by
`artworkRotationOffset`; do not use the PNG's visible barrel direction as the Def idle angle.

When adding or tuning north/south/west shuttle views, keep the authored east-facing mount
angle as the source and let `CompModularShuttleWeaponTurretVisual.RotateEastAuthoredAngle`
rotate it with the host. If the east-facing shuttle tail is west, a tail-facing default uses
`idleAngleEast=270`.

## Turret Visuals Hold Last Aim Until Launch Preflight

Map-side shuttle turret visuals should not automatically return to their default angle when
combat ends or a forced target is cleared. With no valid target, the visual angle remains at
the last drawn angle. This keeps the landed shuttle looking like it just finished engaging
rather than snapping back to a parked pose.

The default-angle return belongs only to launch preflight. After the player confirms launch,
before flame/liftoff starts, installed visible turret mounts are compared against their
configured default angle. Only mounts that are known to be off-default should delay launch
for the visual return. If a mount has no cached visual angle and no current target angle, it
is treated as already default so launch is not blocked by unknown presentation state.

Launch preflight return must be visibly animated, not snapped. Use the configured
`launchIdleReturnSpeedDegreesPerSecond` to rotate each turret toward its default angle and
then start the actual launch transaction only after the mounted turrets are within tolerance.
The rotation should use shortest-path angle math such as `Mathf.MoveTowardsAngle` /
`Mathf.DeltaAngle`, so a turret near the 0/360 boundary does not take the long way around.
`minLaunchIdleReturnTicks` may enforce a short observable preflight window when a return is
actually queued; it should not delay launches for turrets already known to be default.

Skyfaller flight visuals should use the same weapon-station installation snapshot as the
landed map-side turret visual. Do not draw all authored turret mounts unconditionally during
launch or arrival; draw only mounts that match an installed and enabled weapon module. During
skyfaller launch/arrival animation, turrets are shown in their configured default/stowed
angle because launch preflight is responsible for returning off-angle turrets before flame
and liftoff begin.

## Turret Visual Read Paths Stay Allocation-Light

Map-side and skyfaller turret visuals may run every rendered frame, so their read paths should
reuse caller-owned snapshot lists and snapshot objects rather than allocating a new snapshot
set each draw. Transient angle cache entries should be matched by stored module instance ID
and mount index fields, not by newly concatenated string keys.

Parent slot index parsing is part of the per-frame visual snapshot path. Keep it allocation-free
and parse the numeric suffix directly from the slot ID. The number of authored Kun Peng weapon
mounts is intentionally tiny, so simple linear scans across mounted weapons and visual mounts
are preferred over per-frame dictionaries or other lookup structures unless profiling shows a
real problem.

## Shuttle Browser Previews Mirror The Layered Landed Visual

Shuttle Control browser images in main, settings, defense, and paint-edit UI should use the
shared `ShuttlePaintPreviewSourceKind.LandedBrowser` preview path. For Kun Peng this path
should not use the obsolete static landed composite. It should use the current runtime body
texture, draw the landing-gear underlay from the host landing-gear comp texture, draw only
installed/enabled weapon-station turret mounts from the host turret comp configuration, then
draw the body and paint overlay above those lower layers.

Do not add page-specific shuttle preview composition or a broad shared superclass for these UI
pages. The preview provider should bake the result once per paint scheme/source/weapon-station
mask key and pages should only draw the cached texture. Defense-specific weapon cards,
connectors, and hotspots should remain in the Defense read model and overlay drawing path
instead of being folded into the generic paint preview baker.

The landed browser RenderTexture is transparent. It must be drawn by UI with alpha blending
enabled, and paint should be drawn as a transparent overlay over the already-composed body
instead of using a full-target `Graphics.Blit` that replaces the lower layers with black or
transparent pixels.

## Shuttle Weapon Projectiles Launch From The Visible Muzzle

Kun Peng shuttle weapon projectiles should originate from the same numbered turret mount that
is drawn for the installed weapon module. The projectile origin is resolved from the module's
parent weapon-slot index, the host's east-authored turret mount offset, and the current target
angle. A configurable forward muzzle distance then moves the origin from turret center to the
barrel tip.

This muzzle resolution is target-specific, so target validation and committed shots must use
the same resolver input. Static `muzzleCellOffsets` on weapon module defs are fallback data for
weapons or hosts without a matching visual turret mount; they should not be the normal Kun Peng
projectile origin once slot-indexed turret mounts are available.
