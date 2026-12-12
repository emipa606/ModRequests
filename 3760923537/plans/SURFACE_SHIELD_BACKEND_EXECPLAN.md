# Surface Shield Backend ExecPlan

## Purpose

Add a future advanced Surface Shield backend for the modular shuttle.

The Surface Shield is a custom shuttle-owned shield backend. It is not an
upgrade of RimWorld's `CompProjectileInterceptor` path. It owns its own live
shield hit points, break cooldown, hit recharge delay, and recharge progress,
and it will absorb `DamageInfo` that reaches the `Building_ModularShuttle`
host. Later visual work may render surface ripples or splash pulses through a
Unity shader, but visuals must never decide gameplay damage.

The existing vanilla projectile-interceptor shield remains the early-game/basic
shield path and must keep working.

## Current Vanilla Interceptor Boundary

Current shield code is deliberately split between common shuttle settings and a
vanilla backend adapter:

- `ShuttleShieldModuleDef` stores common static shield tuning such as radius
  support and radius bounds.
- `ShuttleVanillaInterceptorShieldModuleDef` stores static tuning for the
  RimWorld `CompProjectileInterceptor` backend: max hit points, recharge
  interval values, energy-per-hit-point cost, projectile filters, cooldowns,
  colors, sounds, and effect defs.
- `ShuttleShieldRuntimeState` stores only the selected shield radius. It does
  not store vanilla shield HP, cooldowns, charge state, or absorbed damage.
- `ShuttleShieldRuntimeSystem` is a reconcile-only system for shield settings.
  It currently has no tick loop and no shield HP lifecycle.
- `CompModularShuttleProjectileInterceptor` is the host-side adapter for the
  vanilla backend. It clones its comp props per shuttle instance, refreshes the
  active vanilla shield snapshot through `IShuttleProjectileInterceptorShieldPort`,
  consumes shuttle stored energy for vanilla recharge, and exposes read-only
  telemetry for the weapon bay read model.
- `ShuttleController.TryGetActiveProjectileInterceptorShield` and
  `ShuttleWeaponBayReadModelBuilder` keep the vanilla backend read-only from
  UI. The V2 Defense page changes shield radius only through
  `SetShuttleShieldRadiusCommand`.

Boundary decision: the Surface Shield must not move vanilla
`CompProjectileInterceptor.currentHitPoints` or cooldown state into
`ShuttleRuntimeState`. Vanilla interceptor live state stays with the vanilla
comp. Surface Shield live state will be its own shuttle runtime state.

## Goals

- Add a custom Surface Shield module/backend that can coexist with the existing
  vanilla interceptor shield path.
- Store Surface Shield live HP, break cooldown, hit recharge delay, and recharge
  progress in module runtime state.
- Absorb damage that reaches the shuttle host through a narrow damage hook or
  host service.
- Keep all UI display read-only through read models and ports.
- Keep shield control writes behind command/service boundaries.
- Make the visual pulse pipeline transient and best-effort.
- Leave room for a later shader/material implementation without letting the
  shader influence gameplay damage.

## Non-Goals

- Do not remove or rewrite `CompModularShuttleProjectileInterceptor`.
- Do not make Surface Shield a subclass or mutation of
  `CompProjectileInterceptor`.
- Do not globally patch all RimWorld `Thing` damage without a strict shuttle
  host filter.
- Do not implement shader assets in the first backend milestone.
- Do not let UI mutate runtime HP/cooldown/recharge fields directly.
- Do not add a general damage framework for every module type.
- Do not rebalance all existing defense modules during the backend foundation
  work.

## State Ownership

### Def

Def classes hold static tuning only. A future
`ShuttleSurfaceShieldModuleDef : ShuttleShieldModuleDef` may define:

- max shield hit points,
- recharge hit points per tick or interval,
- recharge energy cost,
- break cooldown ticks,
- hit recharge delay ticks,
- damage-type filters or coefficients if needed,
- visual tuning IDs that do not affect gameplay by themselves.

Defs must not store current HP, current cooldown, last hit time, or current
visual pulses.

### Profile

Profile remains a derived, non-persisted capability snapshot. It may expose
static shield capacity or support flags for summary/readiness display, but it
must not store live HP, live cooldown, recharge delay, or pulse state.

If Surface Shield needs profile data, add a narrow shield contribution path
instead of overloading unrelated weapon or power profile fields.

### RuntimeState

Surface Shield live gameplay state belongs in runtime state, preferably in a
separate `ShuttleSurfaceShieldRuntimeState` owned by a dedicated surface shield
runtime system. Candidate persisted fields:

- `currentHitPoints`,
- `breakCooldownTicksLeft`,
- `hitRechargeDelayTicksLeft`,
- `rechargeProgress`,
- last gameplay hit tick if needed for recovery rules.

Old saves must default newly installed Surface Shield state to full or a
documented safe value during reconcile. Disabled or removed modules must not
keep contributing absorb/recharge behavior.

### Transient Visual Pulse

Surface hit ripples, shader pulses, hit positions, and effect intensities are
transient presentation events. They are not persisted and must be safe to drop
on save/load, map transition, despawn, or shader failure.

## Damage Hook Research Tasks

Before implementation, inspect RimWorld/Verse APIs and the local source
reference for the safest pre-damage interception point:

1. Check whether `Building_ModularShuttle`, `ThingWithComps`, `Thing`, or
   `Building` exposes a virtual pre-damage method such as `PreApplyDamage`,
   `TakeDamage`, or another hook that can absorb or reduce damage before the
   shuttle host takes it.
2. Confirm whether `DamageInfo` can be safely reduced, cancelled, or marked as
   absorbed from that hook.
3. Confirm ordering with vanilla projectile interception. Surface Shield should
   handle damage that reaches the shuttle host; it should not break the basic
   projectile-interceptor path.
4. If a safe override exists on `Building_ModularShuttle`, use that first.
5. If no safe override exists, consider a Harmony patch only on the specific
   `Building_ModularShuttle` damage method. The patch must filter to shuttle
   hosts and must not patch every `Thing` without a shuttle-only guard.
6. Define partial absorption semantics after the hook is known:
   full absorb, partial damage reduction, armor interaction, and how to report
   absorbed damage to visuals/logs.

## Implementation Phases

### Phase 0 - Damage Hook Evidence

Research the exact RimWorld damage API and write down the chosen hook before
touching gameplay code.

Acceptance:

- The selected hook is documented with method name, call timing, and failure
  mode.
- If Harmony is required, the patch target is limited to the shuttle host path.
- Vanilla projectile interception behavior is proven not to be replaced.

### Phase 0.5 - Damage Hook Evidence

Evidence collected on 2026-05-06 from the local RimWorld reference source and
the referenced `Assembly-CSharp.dll` (`Version=1.6.9438.37837`).

Current host inheritance:

```text
Building_ModularShuttle
  -> Verse.Building
  -> Verse.ThingWithComps
  -> Verse.Thing
```

Relevant current API signatures:

```csharp
// Verse.Thing
public DamageWorker.DamageResult TakeDamage(DamageInfo dinfo)
public virtual void PreApplyDamage(ref DamageInfo dinfo, out bool absorbed)
public virtual void PostApplyDamage(DamageInfo dinfo, float totalDamageDealt)

// Verse.ThingWithComps
public override void PreApplyDamage(ref DamageInfo dinfo, out bool absorbed)
public override void PostApplyDamage(DamageInfo dinfo, float totalDamageDealt)

// Verse.Building
public override void PreApplyDamage(ref DamageInfo dinfo, out bool absorbed)
public override void PostApplyDamage(DamageInfo dinfo, float totalDamageDealt)

// Verse.ThingComp
public virtual void PostPreApplyDamage(ref DamageInfo dinfo, out bool absorbed)

// Verse.DamageInfo
public void SetAmount(float newAmount)
```

Important signature finding: `Verse.Thing.TakeDamage(DamageInfo dinfo)` is
public but not virtual in the current referenced assembly. It cannot be
overridden by `Building_ModularShuttle`. The safe override point is
`PreApplyDamage(ref DamageInfo dinfo, out bool absorbed)`.

Current `Thing.TakeDamage` flow:

1. return an empty `DamageWorker.DamageResult` if the thing is destroyed or
   `dinfo.Amount == 0`;
2. apply `def.damageMultipliers` by mutating `dinfo.SetAmount(...)`;
3. call `PreApplyDamage(ref dinfo, out absorbed)`;
4. if `absorbed == true`, return a new empty `DamageWorker.DamageResult`;
5. call `dinfo.Def.Worker.Apply(dinfo, this)`;
6. notify damage watchers, records, filth, fire chance, and
   `PostApplyDamage(...)`;
7. return the `DamageWorker.DamageResult` from the damage worker.

Absorption and mutation capabilities:

- Full absorption is available from `PreApplyDamage` by setting
  `absorbed = true`. `Thing.TakeDamage` then returns an empty
  `DamageWorker.DamageResult` and hull damage is not applied.
- Partial absorption is available from `PreApplyDamage` because `DamageInfo` is
  passed by `ref` and exposes `SetAmount(float)`. The shuttle can reduce the
  incoming amount and then allow normal `base.PreApplyDamage(...)` and damage
  worker application to continue.
- `PreApplyDamage` itself cannot directly return a custom
  `DamageWorker.DamageResult`; only `TakeDamage` returns that type, and
  `TakeDamage` is not virtual. A custom return would require a Harmony patch,
  which is not needed for the planned absorb/reduce behavior.

Damage source classification:

- `DamageInfo.Def` and `DamageDef` provide the stable classification surface.
  `DamageDef` exposes flags such as `isRanged`, `isExplosive`, and
  `ignoreShields`.
- EMP can be identified by `dinfo.Def == DamageDefOf.EMP`.
- Fire-like damage can be identified by specific defs such as
  `DamageDefOf.Flame`, `DamageDefOf.Burn`, and related burn defs.
- Melee damage reaches `Thing.TakeDamage` through
  `Verb_MeleeAttackDamage.ApplyMeleeDamageToTarget(...)`.
- Direct bullet/projectile damage reaches `Thing.TakeDamage` from projectile
  impact implementations such as `RimWorld.Bullet.Impact(...)`.
- Explosive projectiles call `GenExplosion.DoExplosion(...)`; explosion cell
  damage is applied through `DamageWorker.ExplosionDamageThing(...)`, which
  constructs a `DamageInfo` and calls `t.TakeDamage(damageInfo)`.

Explosion conclusion: normal explosion damage to things does enter the same
`Thing.TakeDamage -> PreApplyDamage -> DamageWorker.Apply` path. Terrain damage
has its own terrain branch and is not part of the shuttle host hull damage
path.

Recommended hook:

- Use方案 A, but specifically override
  `Building_ModularShuttle.PreApplyDamage(ref DamageInfo dinfo, out bool absorbed)`.
- Do not attempt to override `TakeDamage`; it is not virtual.
- In the future implementation, call the Surface Shield port/service from this
  override before hull damage is applied.
- For full absorption, set `absorbed = true` and return.
- For partial absorption, call `dinfo.SetAmount(remainingDamage)` and then
  continue into `base.PreApplyDamage(ref dinfo, out absorbed)`.
- If no active Surface Shield can handle the hit, call
  `base.PreApplyDamage(ref dinfo, out absorbed)` exactly as today.

Ordering note: calling the Surface Shield service before `base.PreApplyDamage`
keeps building faction notifications, stunnable comps, and `ThingComp`
`PostPreApplyDamage` observers aligned with the reduced damage amount. It also
means a fully absorbed Surface Shield hit will not continue into host comp
`PostPreApplyDamage`. That is acceptable only if the later Surface Shield phase
defines explicit arbitration with existing host comps, especially the vanilla
projectile-interceptor comp's EMP reaction. The existing in-flight projectile
interception path remains separate and is not replaced by this host damage hook.

Harmony fallback:

- Not recommended for the current API. The override is sufficient for full and
  partial absorption.
- If a future RimWorld version removes or seals this hook, a Harmony fallback
  may patch only `Building_ModularShuttle` damage handling or patch
  `Thing.TakeDamage` with an immediate `__instance is Building_ModularShuttle`
  filter. A broad unfiltered `Thing` damage patch remains prohibited.

### Phase 1 - Def/Profile Foundation

Add the Surface Shield static def type and any shield profile contribution
needed for static capacity display.

Likely files:

- `Source/Defs/ShuttleShieldModuleDef.cs`
- `Source/Profile/Sections/ShieldProfile.cs`
- `Source/Profile/ShuttleProfileAccumulator.cs`
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`
- `Source/Profile/ShuttleProfileFinalizer.cs`
- `Source/Profile/Contributors/BuiltInShuttleProfileContributorResolver.cs`
- `Source/CMC_Shuttle_Extension.csproj`

Acceptance:

- Surface Shield tuning lives in Def only.
- Profile contains only rebuildable static capability.
- Existing vanilla interceptor module defs still load unchanged.
- Build passes.

Implementation status:

- Added `ShuttleSurfaceShieldModuleDef` for static Surface Shield tuning and
  future visual asset identifiers. It validates only Def-authored tuning; live
  HP, break cooldown, recharge progress, and last-hit data remain out of Defs.
- Expanded `ShieldProfile` into a static shield summary: vanilla interceptor
  presence/count/static max HP, Surface Shield presence/count/static max HP,
  and best Surface Shield recharge energy cost.
- Kept the legacy `ShieldCapacity` property as a compatibility alias for static
  total shield max HP capacity across Surface Shield and vanilla interceptor
  modules. It is not live HP.
- Added `IShuttleShieldProfileContributionSink` and
  `ShieldProfileContributor`.
- Wired built-in `ShuttleModuleType.Shield` modules to
  `ShieldProfileContributor` instead of `NoProfileContributor`.
- Vanilla interceptor shields still use `ShuttleVanillaInterceptorShieldModuleDef`
  and `CompModularShuttleProjectileInterceptor`; no vanilla shield gameplay
  behavior was changed.
- Still not implemented in this phase: Surface Shield runtime HP, damage
  absorption, `PreApplyDamage` hook, UI/read model display, shader, or visual
  pulses.

### Phase 2 - RuntimeState/RuntimeSystem

Add a Surface Shield runtime state and runtime system for HP, cooldown, delay,
and recharge.

Implemented files:

- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeState.cs`
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeSystem.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeContext.cs`
- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`
- `Source/CMC_Shuttle_Extension.csproj`

Implementation status:

- Added `ShuttleSurfaceShieldRuntimeState`, persisted through the existing
  module runtime bucket under stable runtime key `celetech.surface_shield`.
  It saves `currentHitPoints`, `hasInitializedHitPoints`, `lastHitTick`,
  `rechargeBlockedUntilTick`, `brokenUntilTick`, `lastRechargeTick`, and
  `lastRechargeStalledForNoEnergy`.
- Visual pulse data is not saved.
- Added `ShuttleSurfaceShieldRuntimeSystem` for initialization, max-HP clamps,
  broken/recharge-delay gating, interval recharge, and stored-energy spending.
- Hardened recharge telemetry so recharge requires the internal bus to be
  powered, and `lastRechargeStalledForNoEnergy` means only that the shield was
  otherwise eligible to recharge but stored shuttle energy could not pay the
  recharge cost. Disabled modules, broken downtime, hit recharge delay, max HP,
  missing recharge tuning, interval waiting, and offline internal bus all clear
  that flag instead of leaving stale no-energy state behind.
- Added `ShuttleModuleRuntimeContext.TryConsumeStoredEnergyWd(...)` so module
  systems can spend shuttle-owned stored energy without touching PowerNet or
  mutable runtime state directly.
- Registered the surface shield system alongside the existing
  `celetech.shield` settings system. Surface Shield modules can therefore have
  both the generic selected-radius state and the dedicated live HP backend
  state.
- This phase still does not connect `Building_ModularShuttle.PreApplyDamage`,
  UI/read models, shader assets, or visual pulses.
- Vanilla interceptor shield runtime remains owned by
  `CompModularShuttleProjectileInterceptor` / vanilla `CompProjectileInterceptor`.

Acceptance:

- Runtime state saves and loads live Surface Shield values.
- Old saves without Surface Shield fields remain safe.
- Disabled modules do not recharge or absorb.
- Removed modules do not leave orphan active shield behavior.
- No vanilla interceptor HP/cooldown is copied into this state.

### Phase 3 - Surface Shield Port/Service

Expose a narrow controller/service boundary for damage absorption and read-only
status.

Likely files:

- `Source/Core/ShuttleController.cs`
- `Source/Core/CompModularShuttleCore.cs`
- new `Source/Runtime/Modules/Shield/ShuttleSurfaceShieldService.cs` or similar
- new snapshot/result types under `Source/Runtime/Modules/Shield/`

Acceptance:

- The host damage hook can ask one narrow service to absorb damage.
- UI/read models receive snapshots, not mutable runtime objects.
- Commands remain the only write path for player-controlled shield settings.

Implementation status:

- Added detached `ShuttleSurfaceShieldStatusSnapshot` for active surface shield
  read state. It reports module identity, enabled/online/bus/broken/recharge
  status, live HP, static max HP, recharge tuning, selected radius from the
  generic `celetech.shield` state, and status key.
- Added `ShuttleSurfaceShieldAbsorbResult` and
  `ShuttleSurfaceShieldDamageRequest` DTOs for future hook/service call sites.
  These do not hold mutable controller or runtime-state references.
- Added `ShuttleSurfaceShieldRuntimeService` with:
  - `TryGetActiveSurfaceShieldStatus(...)`
  - `TryAbsorbIncomingDamage(...)`
- Active Surface Shield selection is MVP single-shield arbitration: choose the
  enabled `ShuttleSurfaceShieldModuleDef` with highest static `maxHitPoints`,
  using assembly traversal order as the stable tie-break. Disabled modules are
  considered only for read-status fallback. Vanilla interceptor shields are not
  part of this selection.
- Damage categorization is best-effort and local to the service: EMP, Fire,
  Explosion, Projectile, Melee, or Generic. The service checks the matching
  Def absorption flags, uses `empShieldDamageMultiplier` for EMP and
  `damageToShieldMultiplier` for other categories, and computes shield damage
  with ceiling.
- Full absorption returns a result for Phase 4 to set `absorbed = true`.
  Partial absorption calls `DamageInfo.SetAmount(remainingDamage)` so the
  later damage flow can preserve hull spillover.
- A zero shield-damage multiplier is an intentional XML balance affordance:
  an online Surface Shield can fully absorb that damage category without losing
  HP. Phase 4 must still set `absorbed = true` for the resulting
  `FullyAbsorbed` result.
- Added `IShuttleSurfaceShieldPort` and implemented it on
  `CompModularShuttleCore`, forwarding through `ShuttleController`.
- `ShuttleSurfaceShieldDamageRequest` is retained as a future host-hook/visual
  seam. The current service directly accepts `ref DamageInfo` so partial
  absorption can safely reduce the caller's damage amount.
- This phase still does not modify `Building_ModularShuttle.PreApplyDamage`,
  UI/read models, shader assets, or visual pulses.

### Phase 4 - Damage Absorption Hook

Connect the chosen hook to the Surface Shield service.

Likely files:

- `Source/Core/Building_ModularShuttle.cs`
- optionally a shuttle-only Harmony patch file if Phase 0 proves an override is
  not available.

Acceptance:

- Damage to non-shuttle things is unaffected.
- Damage to shuttles without an enabled Surface Shield is unaffected.
- Enabled Surface Shield absorbs according to documented semantics.
- Break cooldown and hit recharge delay update consistently.
- Visual pulse output is intentionally deferred to Phase 6.

Implementation status:

- `Building_ModularShuttle` now overrides
  `PreApplyDamage(ref DamageInfo dinfo, out bool absorbed)`.
- The hook calls `base.PreApplyDamage(...)` first. If base or vanilla comps set
  `absorbed = true`, Surface Shield does not spend HP or alter the hit.
- If base leaves the hit unabsorbed, the hook uses only
  `IShuttleSurfaceShieldPort.TryAbsorbIncomingDamage(...)` from the core comp.
  It does not read assembly/runtime state directly and does not instantiate the
  runtime service.
- `FullyAbsorbed` sets `absorbed = true`, including zero shield-damage
  multiplier cases.
- `PartiallyAbsorbed` leaves `absorbed = false`; the service has already
  reduced `DamageInfo` through `DamageInfo.SetAmount(remainingDamage)`, so hull
  damage continues with the spillover amount.
- Unhandled hits preserve the existing base damage flow.
- No Harmony patch, UI, shader, visual pulse, XML balance, or vanilla
  interceptor behavior change was added in this phase.

### Phase 4.1 - Hook Verification and DevMode Helpers

Add DevMode-only diagnostic controls for verifying Surface Shield runtime state
and service absorption before formal UI and visual work.

Implementation status:

- Added a DevMode-only gizmo on `CompModularShuttleCore`:
  `[DEV] Log surface shield status`.
  It calls `IShuttleSurfaceShieldPort.TryGetActiveSurfaceShieldStatus(...)` and
  logs module ID, status key, HP, broken/recharge-blocked ticks, no-energy
  telemetry, selected radius, and internal bus power. This is read-only and
  does not create module runtime state.
- Added a DevMode-only gizmo:
  `[DEV] Test surface shield damage 50`.
  It creates a 50-damage `DamageDefOf.Bullet` `DamageInfo` and calls
  `IShuttleSurfaceShieldPort.TryAbsorbIncomingDamage(...)` directly. This tests
  the service path and can spend Surface Shield HP, but it does not call
  `Thing.TakeDamage` and therefore does not damage the shuttle hull.
- A destructive real `TakeDamage` gizmo was intentionally not added. Manual
  full-hook testing can still be done through normal dev damage tools or a
  temporary local test after confirming the service helper output.
- Still no formal UI, shader, visual pulse, XML balance, or vanilla
  interceptor behavior change.

Manual checklist:

- No Surface Shield installed: direct service test logs `not handled`.
- Surface Shield installed with HP greater than 50: direct test logs
  `fully=true`, HP decreases, hull is untouched.
- Surface Shield installed with HP below the computed shield damage: direct
  test logs `partial=true`, `remaining > 0`, and broken state when HP reaches
  zero.
- Disabled Surface Shield module: direct test is not handled.
- Internal bus offline: direct test is not handled.
- Broken Surface Shield: direct test is not handled until downtime expires.
- Zero damage multiplier for the tested category: direct test logs
  `fully=true` and HP does not decrease.

### Phase 5 - UI/Read Model

Expose Surface Shield status in the existing defense read model path.

Likely files:

- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
- `Source/Presentation/ShuttleWeaponBayReadModel.cs`
- `Source/UI/V2/ShuttleDefensePageReadModel.cs`
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
- `Source/UI/V2/ShuttleControlDefensePage.cs`

Acceptance:

- V2 Defense can show Basic Interceptor and Surface Shield status clearly.
- Current HP, max HP, cooldown, recharge delay, and backend type are read-only.
- Radius changes still go through `SetShuttleShieldRadiusCommand` if supported.
- UI never writes Surface Shield runtime state directly.

Implementation status:

- Extended `ShuttleShieldStatusReadModel` with backend-neutral shield telemetry:
  backend kind, status key, Surface/Vanilla flags, online/broken/recharge
  states, HP percent, recharge tuning, and broken/recharge-blocked tick counts.
- `ShuttleWeaponBayReadModelBuilder` now maps Surface Shield status through the
  read-only `ShuttleSurfaceShieldRuntimeService.TryGetActiveSurfaceShieldStatus`
  path. It does not call `TryAbsorbIncomingDamage`, does not create runtime
  state, and does not expose mutable runtime payloads to UI.
- V2 Defense main shield selection now prefers `SurfaceShield` over
  `VanillaInterceptor`. The primary shield bar shows one backend's live HP and
  does not add Surface Shield HP and vanilla interceptor HP together.
- Surface Shield radius display still uses the generic `celetech.shield`
  selected-radius state and the existing `SetShuttleShieldRadiusCommand` path.
- Added localized Surface Shield backend/status/tooltip keys for English and
  Chinese.
- Still not implemented: multi-shield merge/stack display, shader, visual
  pulse pipeline, and formal XML balance modules.

### Phase 6 - Visual Pulse Pipeline

Add a transient pipeline from absorbed damage to visual presentation.

Likely files:

- `Source/Core/Building_ModularShuttle.cs`
- a new visual pulse queue/type near the shield runtime or presentation layer
- later host visual adapter/comp files if needed.

Acceptance:

- Absorbed hits can enqueue hit position/intensity/time data.
- Pulse data is not saved.
- Losing pulse data on save/load or despawn is safe.
- Gameplay damage absorption does not depend on visual availability.

Implementation status:

- Added `CompModularShuttleSurfaceShieldVisual`, a host visual comp with a
  fixed-size transient ring buffer for Surface Shield hit pulses.
- `Building_ModularShuttle.PreApplyDamage` now notifies the visual comp after a
  Surface Shield result is handled, before the full/partial damage-flow branch.
  The comp only receives the detached absorb result and never decides damage.
- `CT_ModularShuttleHost` now includes
  `CompProperties_ModularShuttleSurfaceShieldVisual`.
- DevMode gizmos can inject normal and break visual pulses without calling the
  damage service, reducing shield HP, or damaging the hull.
- This phase is log-only / buffer-only: no shader, AssetBundle,
  `MaterialPropertyBlock`, texture, mesh, or formal ripple rendering is added.

### Phase 7 - Shader/Asset Integration

Integrate the surface ripple shader/material once the gameplay backend is
stable.

Acceptance:

- Missing shader/material falls back without gameplay errors.
- The shader consumes pulse data only for display.
- No shader state becomes save-game truth.

Implementation status:

- Added `ShuttleSurfaceShieldVisualConfigSnapshot` and a read-only
  `IShuttleSurfaceShieldPort.TryGetActiveSurfaceShieldVisualConfig` path so the
  visual comp can read asset paths and detached status without touching
  assembly/runtime internals.
- Added `ShuttleSurfaceShieldVisualAssetLoader`, which resolves mod-relative
  bundle paths, caches successful materials, caches failed keys, and logs
  missing material reasons only through the fallback path.
- The loader uses reflection for `AssetBundle` so missing
  `UnityEngine.AssetBundleModule` references degrade to no-render fallback
  instead of breaking the build.
- `CompModularShuttleSurfaceShieldVisual.PostDraw` now uses a cached
  `MaterialPropertyBlock` and cached quad mesh to draw an optional shield plane
  when a material is available. It passes up to four latest pulses through
  `_Hit0`..`_Hit3` and normalized `_HitRadiusN` values.
- Added `Shaders/CT_SurfaceShieldRipple.shader` as source/reference for the
  future AssetBundle material. The mod still needs a Unity AssetBundle build
  step before XML can point modules at a real material.
- Phase 7.1 hardened fallback/config semantics. `HasConfig` now means both
  bundle path and material asset name are present; unconfigured visuals do not
  touch disk or invoke the loader. Configured-but-missing assets log once per
  module/resource key in DevMode and then use no-render fallback.
- Mask/noise paths are intentionally not loaded in Phase 7. They are expected
  to be referenced by the material inside the AssetBundle, or handled by a
  later explicit texture-loading phase.

### Phase 9 - First-Pass Basic Ripple Shader

Implement the first visible shader source for the existing Surface Shield pulse
pipeline.

Implementation status:

- Updated `Shaders/CT_SurfaceShieldRipple.shader` into a first-pass transparent
  shield-plane shader. It renders a faint base membrane from `_ShieldStrength`
  and supports up to four hit pulses.
- Shader pulse convention is `_HitN = (localU, localV, startTick, strength)`,
  where `localU/localV` are normalized 0..1 coordinates produced by
  `CompModularShuttleSurfaceShieldVisual` from world hit position projected
  onto the simple horizontal plane. `_HitRadiusN` is a normalized UV radius.
- Each pulse produces a short center flash plus an expanding ring ripple whose
  alpha fades with age. The first-pass shader does not require mask or noise
  textures.
- The visual comp already sets `_ShieldColor`, `_ShieldStrength`, `_GameTick`,
  `_SelectedRadius`, `_PulseLifetimeTicks`, `_HitCount`, `_Hit0`..`_Hit3`, and
  `_HitRadius0`..`_HitRadius3` through a cached `MaterialPropertyBlock`.
- AssetBundle/material loading remains optional. Without configured resources,
  the no-asset fallback visual path remains active and gameplay absorption is
  unaffected.
- This is an MVP plane projection. Hull masks, noise distortion, cracks,
  collapse effects, prettier splash art, and formal Unity AssetBundle build
  tooling remain future work.

### Phase 9.0b - No-Asset Fallback Pulse Draw

Fix the visual fallback so it is visible without an AssetBundle/material.

Implementation status:

- `CompModularShuttleSurfaceShieldVisual.PostDraw` no longer returns
  immediately when visual config is missing or material loading fails. If there
  are active pulses, it draws fallback pulses instead.
- The fallback path uses a cached built-in transparent material and the cached
  shield quad mesh; it does not allocate a new material, mesh, or property block
  each frame.
- Fallback pulses render as blue-white horizontal quads centered near the hit
  position. They expand over `pulseLifetimeTicks` and fade out; break pulses are
  larger and brighter.
- Shader/material assets still take priority when configured and loaded
  successfully. The fallback is visual-only and does not affect Surface Shield
  damage absorption, HP, recharge, or UI state.
- DevMode diagnostics now say "drawing fallback pulses when active" instead of
  implying a no-render fallback.

### Phase 9.1 - Procedural Circular Fallback Ripple

Replace the square no-asset fallback pulse with a procedural circular ripple.

Implementation status:

- The no-asset fallback no longer draws a scaled square quad. It now uses
  cached procedural XZ-plane meshes: a disc, a thick annulus ring, and a thin
  annulus ring.
- Fallback meshes are lazy-created once and shared. They use 64 segments, outer
  radius 0.5, and world scale equal to diameter, so the caller can reason in
  world radius.
- Normal pulses render a quick white-blue center flash, a cyan expanding ring,
  and a weaker delayed secondary ring.
- Break pulses render brighter and larger rings, plus an additional thin outer
  ring to read as a shield-collapse event.
- The fallback still uses the cached built-in transparent material and cached
  `MaterialPropertyBlock`; it does not allocate new material, mesh, or property
  block instances per frame.
- The fallback remains presentation-only. It does not change Surface Shield HP,
  recharge, damage absorption, `DamageInfo`, UI, or vanilla interceptor
  behavior.

### Phase 9.2 - Water-Splash Fallback Ripple Polish

Polish the no-asset fallback into a first-pass water-splash shield impact.

Implementation status:

- `ShieldHitPulse` now carries transient-only visual seed, splash rotation, and
  splash count data. These fields are not Scribed and do not affect gameplay.
- Fallback tuning is exposed on
  `CompProperties_ModularShuttleSurfaceShieldVisual`: base alpha, flash alpha,
  ring alpha, second-ring alpha, splash alpha/count/radius factor, and break
  alpha/radius multipliers.
- Normal fallback hits now draw a short white-blue center flash, a primary cyan
  expanding ring, a delayed weaker secondary ring, and deterministic small
  splash dots around the impact point.
- Break fallback hits use larger radius, stronger alpha, extra splash dots, and
  an additional outer ring so they read as shield-collapse impacts.
- Added a DevMode ripple burst gizmo that spawns three visual-only pulses for
  testing overlap without damaging the hull or modifying Surface Shield HP.
- The fallback still uses cached materials/meshes/property blocks and does not
  allocate lists or dictionaries per frame.

### Phase 9.2b - Fallback Impact Readability and Sci-Fi Feel

Strengthen hit readability and add a clearer sci-fi shield impact profile.

Implementation status:

- Recalibrated `ShuttleSurfaceShieldAbsorbResult` visual strength mapping:
  ordinary hits now start around 0.85, stronger hits reach about 1.4, and break
  events are boosted into the 1.5..2.0 range.
- Added a cached procedural shard mesh for short radial energy spikes. The mesh
  is lazy-created once and reused by all fallback pulses.
- Fallback hit composition is now explicitly layered as impact core, sharp
  primary ring, delayed secondary ring, radial energy shards, and optional
  water-splash dots.
- Break fallback pulses boost core/ring/shard intensity and keep an extra outer
  ring so shield collapse reads more strongly.
- Added a DevMode focused-hit gizmo for checking whether the local impact point
  is readable without changing shield HP or hull damage.
- The fallback remains resource-free and presentation-only. It does not affect
  Surface Shield runtime state, damage absorption, `PreApplyDamage`, UI, or
  vanilla interceptor behavior.

### Phase 9.2c - Fallback Brightness Tuning

Increase fallback pulse visibility after in-game testing showed the animation
was readable but too faint.

Implementation status:

- Raised default fallback brightness multipliers on
  `CompProperties_ModularShuttleSurfaceShieldVisual`: base alpha, flash alpha,
  ring alpha, second-ring alpha, splash alpha, and break alpha multiplier.
- Added the same fallback visual tuning fields explicitly to
  `CT_ModularShuttleHost`, so future visual iteration can tune XML values
  without changing gameplay code.
- This phase changes only visual fallback intensity. It does not change Surface
  Shield runtime state, damage absorption, `PreApplyDamage`, UI, or vanilla
  interceptor behavior.

### Phase 9.2c.1 - Hit Position Fix

Fix Surface Shield hit pulses appearing at the attacker position instead of the
shuttle impact point.

Implementation status:

- `ShuttleSurfaceShieldRuntimeService.ResolveHitWorldPosition` no longer returns
  `dinfo.Instigator.Position` as the visual hit point.
- The instigator position is now only used as an incoming direction source.
  The resolved impact point is projected back to the shuttle host's top-down
  footprint and padded slightly outward from the hull edge.
- Missing or unusable source direction falls back to `host.DrawPos`.
- The current referenced `DamageInfo` API exposes `Angle`, `IntendedTarget`,
  `HitPart`, and `Weapon`, but no exact world-space impact position property.
  The fix therefore avoids guessing a projectile collision point from API data
  that is not present.
- This remains a first-pass 2D sprite approximation. It does not use an exact
  projectile collision point and does not change Surface Shield damage
  absorption, runtime HP, UI, `PreApplyDamage` order, or vanilla interceptor
  behavior.

### Phase 9.2d - Hex-Energy Shield Impact

Upgrade the no-asset fallback hit effect from a simple blue ripple toward a
high-energy sci-fi shield impact style.

Implementation status:

- Added a cached procedural hex mesh and reused the existing cached disc, ring,
  thin-ring, and shard meshes. The fallback still does not create mesh/material
  assets per frame.
- Fallback hit pulses are now layered as bright impact core, sharp primary
  energy ring, delayed secondary ring, local hex shield patch, radial arc
  shards, and break-only shock ring.
- The local hex patch is short-lived and clustered around the hit point rather
  than drawn across the whole shield. It is presentation-only and transient.
- Break pulses boost the core/ring/hex/shard intensity and add the outer shock
  ring for shield-overload readability.
- Added DevMode hex impact and break impact burst gizmos for isolated visual
  checks without changing shield HP or hull damage.
- This phase changes only no-asset fallback presentation. It does not change
  Surface Shield runtime state, damage absorption, `PreApplyDamage`, UI/read
  models, shader path arbitration, or vanilla interceptor behavior.

### Phase 9.2e - Premium Directional Shield Response

Refine the hex-energy fallback into a more organized directional shield
response rather than a stack of simultaneous impact elements.

Implementation status:

- Added transient `ImpactDirectionXZ` to each hit pulse. It is derived from the
  hit position relative to `parent.DrawPos`, with a deterministic fallback when
  the hit is centered. The direction is visual-only and is not saved.
- Reorganized fallback pulse timing into a cleaner three-stage response:
  instant impact flash, local shield response, and residual dissipation.
- Added a directional compression front and directional shock crescent so the
  strongest local reaction leans toward the side that was hit.
- Replaced the static hex flash with an animated local hex patch. The center
  cell lights first, nearby cells follow with tiny deterministic delays, and
  the patch then decays.
- Added a residual glow patch that briefly leaves a soft local shield-surface
  afterimage near the hit point.
- Added arc crawl alongside radial shards. Some energy now travels along
  nearby surface directions instead of all shards bursting straight outward.
- Added internal light/medium/heavy/break visual tiers based on pulse strength
  and break state. Heavy and break hits boost rings, directional response,
  residual glow, hex count, and arc count without changing gameplay.
- Added DevMode heavy and directional shield impact gizmos for isolated visual
  checks without touching shield HP or hull damage.
- This phase changes only no-asset fallback presentation. It does not change
  Surface Shield runtime state, damage absorption, `PreApplyDamage`, UI/read
  models, shader path arbitration, or vanilla interceptor behavior.

### Phase 9.2f - Shield Overload and Break-State Visual Polish

Polish low-shield and break-state readability without changing ordinary hit
gameplay or the Surface Shield absorb algorithm.

Implementation status:

- Fallback drawing now reads `ShuttleSurfaceShieldVisualConfigSnapshot`
  `HitPointsPercent`, `StatusKey`, and `Online` as detached visual inputs.
  Broken/offline shields do not contribute idle-style strength, but active
  transient pulses still render.
- Each hit pulse now stores transient `ShieldStrengthAtHit` and
  `WasLowShieldAtHit`. The data is captured from the read-only visual config
  when available and is never saved or used for gameplay.
- Low-shield hits (`ShieldStrengthAtHit < 0.35`) use deterministic flicker,
  reduced/shorter core, dimmer residual glow, fewer unstable hex cells, and
  shorter but more urgent arcs.
- Break pulses now get a short white-cyan overload flash, a larger overload
  shock ring, faster white-cyan arc discharge, and hex cells that brighten,
  offset outward, and decay unevenly to suggest collapse.
- Added DevMode low-shield and overload-break impact gizmos for visual testing
  without changing shield HP or hull damage.
- This phase changes only no-asset fallback presentation. It does not change
  Surface Shield runtime state, damage absorption, `PreApplyDamage`, UI/read
  models, shader path arbitration, or vanilla interceptor behavior.

### Phase 9.2g - Hull Alpha Hit Snapping and Cold Palette

Snap visual hit positions to the current shuttle hull texture alpha so fallback
and shader pulse positions better read as impacts on the hull surface rather
than on the rectangular projection bounds.

Implementation status:

- Added visual-only comp properties for hull alpha snapping:
  `snapHitToHullTextureAlpha`, `hullAlphaMaskResolution`,
  `hullAlphaThreshold`, `hullAlphaLocalSearchRadius`, and
  `hullAlphaMaxSearchRadius`.
- `CompModularShuttleSurfaceShieldVisual` now builds a cached low-resolution
  alpha mask from the current rotation material's `Texture2D` main texture.
  The cache is keyed by texture reference, mask resolution, and alpha threshold.
- Pulse creation now resolves raw world hit position to hull UV, checks the
  cached alpha mask, searches nearby solid alpha cells when needed, and stores
  the corrected world position in the transient pulse.
- Unreadable textures or missing hull textures fall back to the original visual
  position and log once in DevMode/debug mode. No exception is allowed to affect
  gameplay damage flow.
- A DevMode hull-snapped impact test gizmo was used during implementation and
  later removed with the rest of the Surface Shield test gizmos.
- Shifted the fallback visual palette toward a colder grey-blue / steel-blue
  scheme to better match Tian Gong Forge-style grey-blue construction: cold
  white-blue cores, steel-blue rings, muted ice-cyan hex cells, and deeper
  blue residual glow.
- This phase changes only visual hit placement and fallback color tuning. It
  does not change Surface Shield runtime state, damage absorption,
  `PreApplyDamage`, UI/read models, shader path arbitration, or vanilla
  interceptor behavior.

### Phase 9.2g.1 - Remove Shield Test Gizmos

Remove the DevMode gizmos that existed only to test the Surface Shield backend
and visual effects.

Implementation status:

- Removed `CompModularShuttleCore` Surface Shield status logging and direct
  damage-service test gizmos.
- Removed `CompModularShuttleSurfaceShieldVisual` visual pulse, break pulse,
  burst, focused hit, hex impact, heavy impact, directional impact,
  low-shield, overload-break, and hull-snap test gizmos.
- Kept the actual `IShuttleSurfaceShieldPort`, damage absorption, pulse
  notification, fallback renderer, and shader-path code intact.
- Kept the general `[DEV] Fill shuttle batteries` gizmo because it is a
  shuttle energy utility rather than a Surface Shield-specific test entry.
- This phase changes only debug/test surface area. It does not change Surface
  Shield runtime state, damage absorption, `PreApplyDamage`, UI/read models,
  visual gameplay notifications, shader path arbitration, or vanilla
  interceptor behavior.

### Phase 9.2h - Directional Hull-Surface Intersection

Replace nearest-alpha-only visual hit snapping with a directional hull surface
intersection pass so impacts read as striking the attack-facing shield surface.

Implementation status:

- `CompModularShuttleSurfaceShieldVisual` now derives a transient outward
  impact direction before storing each pulse. The direction is visual-only and
  is not saved or fed back into damage absorption.
- Pulse creation first uses the cached current-rotation hull alpha mask to
  march from the attack-facing UV edge toward hull center and takes the first
  opaque alpha cell as the surface contact.
- The resolved hull surface point is pushed outward by
  `hullSurfaceShieldOffset` so the pulse appears on a thin shield layer outside
  the sprite instead of buried in the hull texture.
- The older nearest-solid alpha snap remains as fallback if directional
  intersection fails, and the raw position remains the final fallback if the
  texture/mask is unavailable or unreadable.
- The alpha mask cache remains keyed by texture, resolution, and threshold.
  No per-frame texture scans were added; each pulse performs only a small
  fixed-step ray march plus fallback local search when needed.
- Added a narrow DevMode-only `[DEV] Test directional hull surface hits` visual
  diagnostic for this snapping pass. The broader Surface Shield backend/service
  test gizmos remain removed.
- Slightly increased fallback hex cell size so the hit-local shield patch reads
  more clearly at the corrected surface point.
- This phase changes only transient visual pulse placement and debug
  diagnostics. It does not change Surface Shield runtime state, damage
  absorption, `PreApplyDamage`, UI/read models, shader path arbitration, or
  vanilla interceptor behavior.

### Phase 9.3 - Hull-Hugging Surface Shield Visual

Formalize the Surface Shield visual as a hull-attached effect instead of a
world-radius disc.

Implementation status:

- Surface Shield presentation now has two visual concepts:
  hull-attached idle surface layer and hull-attached impact response layer.
- The idle layer is driven by the active Surface Shield visual snapshot and is
  visible while the shield is online and not broken. It is deliberately faint:
  a membrane over the current shuttle texture, edge glow, and a subtle sweep in
  the shader path.
- Impact pulses now carry a transient hull UV in addition to the existing
  world position. Directional hull-surface intersection stores the surface UV
  before the outward shield offset, so shader impacts light the hit area on
  the hull texture instead of deriving UV from the offset world pulse point.
- `Shaders/CT_SurfaceShieldHullOverlay.shader` now supports idle membrane,
  edge glow, slow sweep, low-shield instability, per-hit radius, local core,
  ripple, glow, and a simple local energy/hex patch. The original phase used
  `_HullTex` alpha as the mask; `plans/SURFACE_SHIELD_MASK_VISUAL_FIX_EXECPLAN.md`
  updates the current baseline to use `_SurfaceMaskTex`.
- `CompModularShuttleSurfaceShieldVisual` passes the current hull texture,
  optional surface mask texture, current hull draw size, shield HP percent,
  game tick, pulse lifetime, hit vectors, hit radii, alpha threshold, base
  alpha, edge alpha, sweep alpha, low-shield flicker, impact alpha, and ripple
  width to the material through a reused `MaterialPropertyBlock`.
- Overlay draw scale now uses `GetCurrentHullDrawSize()` only. It does not use
  `selectedRadius * 2` for the hull-attached layer.
- If the configured shader/material is unavailable, the comp still draws the
  procedural fallback hit pulses. It also attempts a very faint hull-texture
  fallback idle layer with a cached transparent material so an online Surface
  Shield is still visible without AssetBundle resources.
- The Surface Shield runtime state, absorption service, host
  `PreApplyDamage`, UI/read model, and vanilla interceptor path remain
  unchanged.
- Dedicated surface mask texture loading is implemented by
  `plans/SURFACE_SHIELD_MASK_VISUAL_FIX_EXECPLAN.md`; dedicated noise textures
  remain a future visual-only improvement.

### Phase 9.4 - Minimal AssetBundle/Material Pipeline

Add the minimal resource wiring so configured shader materials can draw Surface
Shield effects over the current shuttle sprite.

Implementation status:

- Added `Shaders/CT_SurfaceShieldHullOverlay.shader` as source for a transparent
  hull-masked overlay material. The original Phase 9.4 source sampled
  `_HullTex` as the mask; the current shader uses `_SurfaceMaskTex` for mask
  coverage and keeps `_HullTex` as the hull texture input.
- `CompModularShuttleSurfaceShieldVisual` now tries to read the current hull
  material through `parent.Graphic.MatAt(parent.Rotation, parent)` and uses
  `material.mainTexture` as the `_HullTex` mask input.
- Configured shader materials now draw with the current hull draw size instead
  of `selectedRadius * 2`. The overlay is centered on `parent.DrawPos` and
  intended to align with the shuttle sprite rather than the map radius.
- Hit positions are projected into hull UVs with a first-pass top-down mapping:
  `u = 0.5 + worldOffset.x / drawSize.x`,
  `v = 0.5 + worldOffset.z / drawSize.y`, then clamped to 0..1.
- If the configured overlay material or hull texture is unavailable, active
  pulses still use the existing procedural world fallback ripple. Missing
  resources remain presentation-only and do not affect gameplay absorption.
- `ShuttleSurfaceShieldVisualAssetLoader` resolves relative bundle paths from
  the mod root selected by `About/About.xml` packageId
  `TOT.CeleTech.ShuttleExtension`; no local absolute path is stored in XML.
- Added `plans/SURFACE_SHIELD_ASSETBUNDLE_BUILD.md` with the manual Unity build
  steps. The expected bundle path is
  `Assets/AssetBundles/surface_shield`, the material asset name is
  `CT_SurfaceShieldHullOverlay_Mat`, and the shader name is
  `CeleTech/SurfaceShieldHullOverlay`.
- `CT_Shuttle_SurfaceShield_Mk1` now wires
  `surfaceShaderBundlePath` to `Assets/AssetBundles/surface_shield` and
  `surfaceMaterialAssetName` to `CT_SurfaceShieldHullOverlay_Mat`.
- The loader logs one DevMode success message when the material loads:
  `Surface shield material loaded: bundle=..., material=...`. Failures remain
  cached/logged once through the visual comp; unconfigured resources are still
  treated as optional visual fallback, not gameplay failure.
- TODO: the actual `surface_shield` AssetBundle has not been generated by this
  repository. `dotnet build` only compiles the mod assembly.
- Dedicated surface mask texture loading was added later by
  `plans/SURFACE_SHIELD_MASK_VISUAL_FIX_EXECPLAN.md`. Dedicated noise texture
  loading and a committed Unity asset project remain future work.

### Phase 9.5 - Surface Shield Visibility Tuning and Diagnostics

Make the hull-hugging Surface Shield easier to see in game while keeping all
changes presentation-only.

Implementation status:

- Added visible-default tuning fields on the Surface Shield visual comp:
  `idleSurfaceBaseAlpha`, `idleSurfaceEdgeGlowAlpha`,
  `idleSurfaceSweepAlpha`, `idleSurfaceLowShieldFlickerAlpha`,
  `impactCoreAlphaMultiplier`, `impactRingAlphaMultiplier`,
  `shieldOverlayHeightOffset`, `devHighVisibilityMode`, and
  `devHighVisibilityMultiplier`.
- `CT_ModularShuttleHost` now declares these visibility fields explicitly.
  Defaults are brighter than the Phase 9.3 values but still transparent.
- Added DevMode visual diagnostics:
  `[DEV] Toggle surface shield high visibility`,
  `[DEV] Log surface shield visual state`, and
  `[DEV] Test visible idle shield 10s`.
- High visibility is transient unless enabled through XML. It is not Scribed
  and does not affect Surface Shield HP, damage absorption, cooldowns,
  recharge, UI/read models, or vanilla interceptor behavior.
- The visual state log reports active pulse count, shader rendering enabled,
  config availability, `HasConfig`, online state, HP percent, current hull
  texture, current hull draw size, material-loaded status, fallback usage, and
  high-visibility/forced-idle state.
- Shader/material path logging was clarified:
  successful active materials log once in DevMode, configured-but-unavailable
  materials log once per module/material key, and missing bundle/material config
  logs as optional fallback rather than gameplay failure.
- The hull overlay draw path now uses a brighter white-cyan shield color,
  higher overlay y offset, explicit render queue lift, and the new visibility
  tuning fields.
- `Shaders/CT_SurfaceShieldHullOverlay.shader` now has stronger idle membrane,
  stronger edge glow, slower/more visible sweep, clearer low-shield flicker, and
  brighter local hit core/ripple/hex response. It also consumes
  `_ImpactCoreAlphaMultiplier` in addition to the existing Phase 9.3
  properties.
- The no-material fallback idle hull overlay now uses the same base alpha,
  height offset, low-shield flicker depth, and high-visibility multiplier.
- This phase changes only transient visual presentation and diagnostics.

### Phase 9.5a - Hull Overlay Alignment, Aspect, and Attachment Fix

Fix the hull overlay geometry so the Surface Shield layer follows the shuttle's
current sprite geometry instead of a separately estimated rectangular plane.

Implementation status:

- The configured hull overlay draw path no longer draws with the visual comp's
  custom quad mesh. It now uses `parent.Graphic.MeshAt(parent.Rotation)` for
  the current hull mesh and `parent.Graphic.MatAt(parent.Rotation, parent)` for
  the current hull texture/material.
- Overlay draw location now starts from `parent.DrawPos` and applies
  `Graphic.DrawOffset(parent.Rotation)` before adding only a small y offset for
  render ordering. This keeps x/z alignment tied to the shuttle graphic rather
  than to a hand-estimated center.
- Overlay draw scale now comes from the same current hull draw size helper used
  by the shuttle graphic path: `parent.Graphic.drawSize`, then
  `def.graphicData.drawSize`, then `def.size` fallback. Texture dimensions are
  not used to rescale world geometry.
- Overlay matrix construction is now centralized as:
  `Matrix4x4.TRS(drawLoc, GetCurrentHullRotation(), GetCurrentHullDrawScale())`.
  The current implementation uses identity rotation because Verse graphic
  rotation/UV orientation is carried by `MeshAt(rot)` for the shuttle's
  cardinal drawing.
- World-to-hull UV mapping, UV-to-world reconstruction, and directional
  hull-surface intersection now use the same draw loc, rotation, and draw scale
  as the overlay draw path. This avoids calculating hit UVs against one
  rectangle while rendering a different one.
- The no-material fallback idle hull overlay uses the same current graphic mesh,
  draw loc, rotation, and scale, so it can also diagnose alignment without the
  shader AssetBundle.
- Added DevMode alignment diagnostics:
  `[DEV] Log hull overlay alignment info` and
  `[DEV] Toggle hull overlay debug tint`.
- This phase changes only transient visual placement and diagnostics. Surface
  Shield runtime state, damage absorption, host `PreApplyDamage`, UI/read
  models, and vanilla interceptor behavior remain unchanged.

### Phase 9.5b - Match RimWorld Graphic Draw Scale Semantics

Fix the oversized hull overlay caused by applying draw size twice.

Implementation status:

- Reviewed the local RimWorld source reference for `Verse.Thing.DrawAt`,
  `Verse.Graphic.Draw`, `Verse.Graphic.DrawWorker`, `Verse.Graphic.MeshAt`,
  `Verse.Graphic_Multi`, `Verse.Graphic_Single`, and `Verse.MeshPool`.
- Source conclusion: `Thing.DrawAt` passes `DrawPos` into
  `Graphic.Draw(...)`; `Graphic.DrawWorker` resolves `mesh = MeshAt(rot)`,
  `quat = QuatFromRot(rot)`, applies `DrawOffset(rot)` to `loc`, and calls
  `Graphics.DrawMesh(mesh, loc, quat, mat, 0)`. It does not apply a matrix
  scale.
- Source conclusion: `Graphic.MeshAt(rot)` returns
  `MeshPool.GridPlane(drawSize)` or a rotated/flipped equivalent. That mesh
  already contains the graphic world size. Therefore any hull overlay using
  `Graphic.MeshAt(rot)` must use identity matrix scale.
- The hull overlay matrix now uses `Matrix4x4.TRS(drawLoc, rotation,
  Vector3.one)` when drawing the `Graphic.MeshAt(rot)` mesh. `selectedRadius`
  is passed only as shader telemetry and is not used for hull overlay size.
- `GetCurrentHullRotation()` now mirrors `Graphic.DrawWorker` by using
  `graphic.QuatFromRot(parent.Rotation)` and honoring `addTopAltitudeBias`.
- World-to-hull UV mapping and UV-to-world reconstruction now use a separate
  `GetCurrentHullMeshWorldSize()` helper. It mirrors `MeshAt(rot)` size
  semantics, including horizontal draw-size rotation when the graphic does not
  draw rotated.
- The unused selected-radius-based `GetShieldPlaneSize(...)` helper was
  removed so hull-attached overlay sizing has no stale radius path.
- DevMode alignment logs now report `meshSource=Graphic.MeshAt`,
  `matrixScale=(1,1,1)`, `meshWorldSize`, and
  `selectedRadiusUsedForHullOverlaySize=false`.
- This phase changes only visual hull overlay geometry. Gameplay absorption,
  Surface Shield runtime state, host damage hook, UI/read models, and vanilla
  interceptor behavior remain unchanged.

### Phase 9.6 - Hull-Attached Shield Visual Polish

Polish the aligned hull-attached shield effect without changing the Graphic
mesh/draw location/draw scale path.

Implementation status:

- Retuned the host visual defaults to a restrained online surface layer:
  idle base alpha `0.14`, edge glow alpha `0.30`, sweep alpha `0.09`, low HP
  flicker alpha `0.14`, impact core multiplier `1.45`, impact ring multiplier
  `1.35`, and overlay height offset `0.16`.
- Added explicit `drawIdleSurfaceEffect` tuning, defaulting to `true`. When it
  is disabled, online idle drawing is suppressed, but active hit pulses can
  still render.
- Polished `CT_SurfaceShieldHullOverlay.shader` so idle membrane visibility is
  driven by `_ShieldStrength`, low-shield flicker is only visible below about
  35% strength, sweep is slower and subtler, edge glow is narrower, and expired
  hit pulses return zero contribution.
- Kept hit response local to `_Hit0` through `_Hit3` hull UVs. Core/ring/hex
  response is brighter than idle, while old pulses fully fade by lifetime end.
- Added visual-only DevMode previews:
  `[DEV] Test hull shield hit pulse`,
  `[DEV] Test hull shield low HP visual`, and
  `[DEV] Test hull shield break visual`.
- Enhanced `[DEV] Log surface shield visual state` with effective visual shield
  strength, mesh source, matrix scale, high-visibility state, low-HP preview,
  break preview, overlay visibility, and visibility reason.
- The preview buttons only write transient visual fields or queue transient
  pulses. They do not mutate `SurfaceShieldRuntimeState`, do not call the
  damage service, and do not affect UI/read-model data.
- This phase changes visual tuning and diagnostics only. Gameplay absorption,
  Surface Shield runtime state, host damage hook, UI/read models, and vanilla
  interceptor behavior remain unchanged.

### Phase 9.7 - Hard-Sci-Fi Surface Shield Style and Pixel-Bound Impacts

Move the aligned hull overlay from a soft translucent membrane toward a harder
high-tech surface shield language, and tighten impact anchoring to actual hull
alpha pixels.

Implementation status:

- Retuned the host visual defaults toward a thinner, harder look: idle base
  alpha `0.11`, edge glow alpha `0.38`, sweep alpha `0.12`, impact core
  multiplier `1.60`, impact ring multiplier `1.55`, break alpha multiplier
  `1.85`, hull surface offset `0.08`, and max impact surface offset `0.10`.
- Updated the shader color language to use darker cold cyan-blue idle tint,
  brighter cyan edge/flow, and near-white cyan impact cores/overload pulses.
- Added shader-side sparse panel activation and secondary energy flow so online
  idle state reads as a thin hard-sci-fi surface system instead of a uniform
  blue wash.
- Reworked shader hit response into hull-UV-local impact core, directional
  shock crescent, local surface plate glow, short hex/panel activation, and
  short arc-crawl highlights. All of it is masked by the current hull texture
  alpha and rejects hit centers whose `_HitN.xy` no longer lands near opaque
  hull alpha.
- Tightened the C# impact clamp path. Even when raw hit UV lands on an opaque
  hull texel, the world fallback center is now reconstructed from hull UV
  instead of reusing the potentially off-hull raw world position.
- `hullSurfaceShieldOffset` is now clamped by `maxImpactSurfaceVisualOffset`
  so the visual can sit just above the hull surface without drifting away from
  the shuttle sprite.
- Fallback hit pulse radii are capped from the hull graphic size when a hull UV
  anchor is available. This preserves no-asset fallback readability without
  reverting to a large independent world-space shield circle.
- Added visual-only DevMode test:
  `[DEV] Test surface-bound impacts (4 directions)`.
- Enhanced visual state logging with active pulse hull UVs, clamp success,
  directional/nearest-solid clamp source, hull mask availability, and impact
  surface offset.
- This phase changes only visual rendering, transient pulse placement, XML
  visual tuning, and diagnostics. Gameplay absorption, Surface Shield runtime
  state, host damage hook, UI/read models, and vanilla interceptor behavior
  remain unchanged.

### Phase 9.8 - Screenshot Calibration and Parameter Convergence

Converge the hard-sci-fi hull-attached Surface Shield defaults into a
publishable baseline using in-game screenshots and DevMode diagnostics.

Implementation status:

- Grouped `CompProperties_ModularShuttleSurfaceShieldVisual` tuning fields by
  purpose: idle surface, edge glow, sweep/flow, impact response, panel/hex
  activation, arc crawl, break overload, debug/high visibility, and hit
  position clamp.
- Retuned the default baseline to keep idle visible but restrained:
  `idleSurfaceBaseAlpha=0.10`, `idleSurfaceEdgeGlowAlpha=0.34`,
  `idleSurfaceSweepAlpha=0.10`, `idleSurfaceLowShieldFlickerAlpha=0.13`,
  `impactCoreAlphaMultiplier=1.48`, `impactRingAlphaMultiplier=1.38`,
  `hullOverlayRippleWidth=0.034`, `fallbackBreakAlphaMultiplier=1.72`,
  `fallbackBreakRadiusMultiplier=1.12`, `hullSurfaceShieldOffset=0.06`, and
  `maxImpactSurfaceVisualOffset=0.08`.
- Added light-weight tunables for the new hard-sci-fi layers:
  `idlePanelAlpha=0.035`, `idlePanelDensity=0.11`,
  `impactPanelAlphaMultiplier=0.52`, `impactArcAlphaMultiplier=0.68`, and
  `maxHitUvRadius=0.18`.
- The shader now consumes the panel/arc tuning values through material property
  block parameters instead of hard-coding them.
- Shader hit UV radius is capped by `maxHitUvRadius` so hit response remains
  local instead of growing across the whole shuttle.
- Enhanced `[DEV] Log surface shield visual state` to print the effective
  visual parameter snapshot, high-visibility state, hit clamp offsets, current
  shield strength, and active pulse hull-UV clamp details.
- Added `[DEV] Print surface shield screenshot checklist`, which logs the
  recommended screenshot matrix for normal idle, high visibility, four
  direction impacts, low HP, break, real attacks, and four shuttle rotations.
- Four-direction impact test logs now include readable direction labels, raw
  and corrected world positions, hull UV, clamp method, whether solid hull alpha
  was found, and surface offset distance through the standard pulse debug log.
- Added `plans/SURFACE_SHIELD_VISUAL_TUNING_NOTES.md` with the current default
  parameter table, screenshot matrix, and common symptom-to-parameter guidance.
- This phase remains visual-only. It does not change gameplay absorption,
  Surface Shield runtime state, host damage hook, UI/read models, vanilla
  interceptor behavior, or hull overlay mesh/drawLoc/drawScale semantics.

### Phase 9.7b - Edge-Driven Idle Shield and Structured Surface Impact

Fix the remaining visual read where idle still looked like a soft blue membrane
and hits still read as a generic radial pulse with a few hex cells.

Implementation status:

- Rebalanced the idle shield into three explicit shader layers:
  a very faint base membrane, a dominant edge-driven hull glow, and a subdued
  sweep/flow layer.
- Rewrote the shader edge detection branch. It now samples current hull alpha
  plus left/right/up/down and diagonal neighbors at `_EdgeWidth`, then builds an
  inside-edge mask from alpha drop/gradient rather than tinting the whole hull
  alpha area.
- Added `_EdgeWidth` and a DevMode `[DEV] Toggle edge-only debug` path. In this
  mode the shader renders the edge mask without base membrane or hit response,
  making it easy to prove the shield outline is driven by hull alpha edges.
- Lowered the effective base membrane weight in shader so the edge glow is the
  primary online signal and the interior no longer reads as a broad blue wash.
- Reworked shader hit response from a generic expanding circle into a
  hull-UV-local structured response:
  short white-cyan impact core, small anisotropic local surface plate glow,
  directional shock crescent, local panel/hex activation, and short directional
  arc crawl.
- Reduced hit UV radius and ring weight so the impact is localized:
  `maxHitUvRadius=0.13`, `hullOverlayRippleWidth=0.026`,
  `impactCoreAlphaMultiplier=1.80`, and `impactRingAlphaMultiplier=1.15`.
- Further tightened surface attachment by lowering
  `hullSurfaceShieldOffset=0.045` and `maxImpactSurfaceVisualOffset=0.06`.
- Enhanced visual state logs with hit visual mode, edge detection active flag,
  edge-only debug state, edge width, and effective impact radius parameters.
- This phase is visual-only. It does not alter Surface Shield runtime state,
  damage absorption, host `PreApplyDamage`, UI/read models, vanilla interceptor
  behavior, selected-radius semantics, or hull overlay mesh/drawLoc/drawScale.

### Phase 9.7c - Visual QA, Parameter Pruning, and Screenshot-Driven Fixes

Stop adding new visual layers and converge the existing hard-sci-fi Surface
Shield stack into a clearer QA workflow and a smaller set of primary tuning
knobs.

Implementation status:

- Clarified `CompProperties_ModularShuttleSurfaceShieldVisual` comments so
  future tuning starts with the intended primary knobs:
  `idleSurfaceBaseAlpha`, `idleSurfaceEdgeGlowAlpha`, `edgeGlowWidth`,
  `idleSurfaceSweepAlpha`, `idlePanelAlpha`, `idlePanelDensity`,
  `impactCoreAlphaMultiplier`, `impactRingAlphaMultiplier`,
  `impactPanelAlphaMultiplier`, `impactArcAlphaMultiplier`, `maxHitUvRadius`,
  `hullSurfaceShieldOffset`, `maxImpactSurfaceVisualOffset`, and
  `devHighVisibilityMultiplier`.
- Reordered DevMode gizmos into diagnostics first, visual tests second, and
  lower-priority helpers last. Labels/descriptions now make the intended QA use
  clearer.
- Added `[DEV] Run surface shield visual QA sequence`, which queues forced idle,
  one normal hull-local hit, four-direction surface-bound impacts, low-HP
  preview, and break preview without touching gameplay/runtime HP.
- Kept `[DEV] Toggle edge-only debug` as the focused edge verification tool.
  The expected result is a hull-outline edge mask rather than a filled membrane.
- Shader self-check summary: idle edge glow is based on hull texture alpha
  neighborhood sampling, including cardinal and diagonal samples scaled by
  `_EdgeWidth`; base membrane remains lower weight than edge glow.
- Shader self-check summary: hit effects remain centered on `_Hit0`..`_Hit3`
  hull UVs, reject transparent hit anchors, are clipped by the hull alpha mask,
  and use smaller anisotropic local plate/crescent/arc components instead of a
  dominant full radial ring.
- Updated `plans/SURFACE_SHIELD_VISUAL_TUNING_NOTES.md` with QA sequence notes
  and additional low-shield/break tuning guidance.
- This phase changes QA tooling, comments, documentation, and parameter
  organization only. It does not change gameplay absorption, Surface Shield
  runtime state, host damage hook, UI/read models, vanilla interceptor behavior,
  selected-radius semantics, or hull overlay mesh/drawLoc/drawScale.

### Phase 9.7d - Tighten Top/Bottom Surface Attachment

Fix the remaining visual-placement issue where top/bottom impact responses
could read as farther away from the shuttle hull than left/right impacts.

Implementation status:

- Kept the existing hull overlay mesh, draw location, rotation, and scale path
  unchanged.
- Kept the existing direction-to-alpha clamp as the primary hull UV anchor. It
  marches from the attack-facing UV edge toward the hull center and returns the
  first opaque hull texel, so the hit remains bound to the actual hull alpha
  silhouette rather than the selected radius or only the draw-size rectangle.
- Identified the remaining top/bottom drift as the final HullUv-to-world
  surface-shell offset: the same world offset looked acceptable on left/right
  impacts but too detached on vertical/top-bottom impacts.
- Added directional offset scaling. Horizontal impacts keep the full small
  shell offset, while vertical impacts use a lower multiplier so top/bottom
  responses sit closer to the hull pixels.
- Tightened the Mk1 host defaults to
  `hullSurfaceShieldOffset=0.04`, `maxImpactSurfaceVisualOffset=0.055`,
  `horizontalImpactSurfaceOffsetScale=1.0`, and
  `verticalImpactSurfaceOffsetScale=0.60`.
- Added `[DEV] Test top-bottom surface impacts` for focused
  screenshot checks.
- Enhanced DevMode pulse/visual-state logs with horizontal and vertical offset
  scale values plus a `verticalTightening` flag for active pulses.
- This phase only changes visual placement and diagnostics. It does not change
  gameplay absorption, Surface Shield runtime state, host damage hook, UI/read
  models, vanilla interceptor behavior, selected-radius semantics, or hull
  overlay mesh/drawLoc/drawScale.

### Phase 9.7e - Top/Bottom Inward Bias

Add a stronger visual-only correction for top/bottom hull-bound impact
placement after in-game review showed those impacts still reading roughly two
cells too far from the shuttle surface.

Implementation status:

- Added `verticalImpactInwardBiasWorld` and
  `verticalImpactInwardBiasThreshold` to
  `CompProperties_ModularShuttleSurfaceShieldVisual`.
- `NotifyShieldHit` now applies this inward bias after the existing hull alpha
  clamp and final surface offset, but before writing the transient pulse. The
  bias only runs when the final corrected point is dominated by top/bottom
  direction (`abs(z) >= threshold`), so left/right impacts are left alone.
- The default Mk1 host values are
  `verticalImpactInwardBiasWorld=2.0` and
  `verticalImpactInwardBiasThreshold=0.65`, matching the current visual review
  estimate that top/bottom needs about a two-cell inward correction.
- The final hit `HullUv` is recalculated from the biased world position. If a
  hull alpha mask is available and the biased UV lands outside a solid hull
  texel, it snaps to the nearest solid alpha texel before the pulse is stored.
  This keeps shader hit anchors and fallback world positions consistent.
- DevMode pulse logs now include `verticalInwardBiasApplied`, original
  corrected position before bias, final corrected position, final HullUv, and
  bias tuning values.
- This phase only changes transient visual placement. It does not change
  gameplay absorption, Surface Shield runtime state, host damage hook, UI/read
  models, vanilla interceptor behavior, selected-radius semantics, or hull
  overlay mesh/drawLoc/drawScale.

### Phase 9.8a - GPU Hull Alpha Edge Glow

Make the hull-attached idle Surface Shield edge-driven by computing the outline
directly in `CT_SurfaceShieldHullOverlay.shader` from the current-facing
`_HullTex` alpha.

Implementation status:

- Kept the current hull-attached overlay geometry path unchanged and continued
  using the current shuttle hull texture as the shader mask.
- Added explicit GPU edge glow shader controls:
  `_EnableGpuHullEdgeGlow`, `_EdgeDetectScale`, `_EdgeSampleOffset`, and
  `_EdgePulseStrength`.
- Reworked `HullEdge(...)` to use direct `_HullTex` alpha neighborhood sampling
  from the current pixel plus 4-neighbor left/right/up/down samples. The edge
  mask is based on alpha difference and is clipped by the hull alpha threshold,
  so the idle read is hull-edge driven rather than a uniform alpha tint.
- Kept CPU outline caches and cached edge textures out of scope. This phase is
  shader-side only.
- Lowered the default base membrane and added XML/C# outline controls:
  `enableGpuHullEdgeGlow=true`, `hullOutlineAlphaThreshold=0.1`,
  `hullOutlineGlowAlpha=0.32`, `hullOutlineEdgeDetectScale=8.0`,
  `hullOutlineLowShieldFlicker=0.15`,
  `hullOutlineSampleOffsetScale=1.0`, and `hullOutlineHitBoost=0.25`.
- Added `[DEV] Toggle outline-only debug` and
  `[DEV] Log hull edge shader state` so the GPU outline can be inspected
  separately from membrane/hit layers.
- If the shader/material path is unavailable, the existing fallback remains in
  place and DevMode logs once that GPU hull edge glow is unavailable.
- This phase is visual-only. It does not change gameplay absorption, Surface
  Shield runtime state, host damage hook, UI/read models, vanilla interceptor
  behavior, selected-radius semantics, or hull overlay mesh/drawLoc/drawScale.

Follow-up visibility tuning:

- In-game review showed the first GPU edge glow defaults were still too subtle
  to read as a visible hull outline.
- Increased the default outline visibility from
  `hullOutlineGlowAlpha=0.32`, `hullOutlineEdgeDetectScale=8.0`,
  `hullOutlineSampleOffsetScale=1.0`, and `hullOutlineHitBoost=0.25` to
  `hullOutlineGlowAlpha=0.72`, `hullOutlineEdgeDetectScale=14.0`,
  `hullOutlineSampleOffsetScale=2.0`, and `hullOutlineHitBoost=0.35`.
- Lowered `idleSurfaceBaseAlpha` to `0.06` so the surface shield remains
  edge-led instead of returning to a broad membrane.
- Relaxed the shader edge curve and made outline-only debug show the raw edge
  mask strongly enough to confirm whether `_HullTex` alpha has usable hull
  contour data.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after the
  edge visibility tuning follow-up.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the edge visibility tuning follow-up with 0 warnings and 0
  errors.
- Follow-up log review confirmed the shader path was active on
  `KunPengShuttle_east 1994x1403`, but outline-only debug still did not read
  because the edge sampling was too thin for that high-resolution hull texture.
  `HullEdge(...)` now samples two 4-neighbor rings and defaults to
  `hullOutlineEdgeDetectScale=16.0` and `hullOutlineSampleOffsetScale=8.0` so
  the GPU edge mask has enough width to be visible in game.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after the
  two-ring edge mask follow-up.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the two-ring edge mask follow-up with 0 warnings and 0 errors.
- Added a shader debug mode cycle after logs showed edge debug was enabled but
  still invisible in game. The DevMode control now cycles through `edge-mask`,
  `hull-alpha-fill`, `alpha-threshold-fill`, and `solid-overlay` so testing can
  distinguish a weak edge mask from missing/stale AssetBundle shader code or
  unusable hull alpha.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after the
  hull edge debug mode cycle.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the hull edge debug mode cycle with 0 warnings and 0 errors.
- Added a shader-independent hull overlay debug tint using the existing C#
  fallback transparent material. This lets DevMode verify the hull mesh/draw
  path even when the AssetBundle shader is stale or not honoring new debug
  properties.
- Enhanced `[DEV] Log hull edge shader state` with material shader name,
  bundle/material identifiers, load failure reason, and `HasProperty` checks
  for the new edge shader properties.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after the
  shader-independent debug tint diagnostic.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the shader-independent debug tint diagnostic with 0 warnings and
  0 errors.
- Added `[DEV] Reset shield material loader cache` and expanded edge shader
  logs with the resolved bundle path and file-exists status. This is needed
  because missing AssetBundle/material failures are cached to avoid per-frame
  disk work, and a newly copied `surface_shield` bundle needs an explicit retry
  during the same game session.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after the
  material loader retry diagnostic.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the material loader retry diagnostic with 0 warnings and 0
  errors.

### Phase 9.8b - AssetBundle Pipeline and Material Loading Verification

Close the gap identified by in-game logs: GPU hull edge glow cannot render while
`Assets/AssetBundles/surface_shield` is missing or while
`CT_SurfaceShieldHullOverlay_Mat` fails to load from that bundle.

Implementation status:

- Confirmed shader declaration remains
  `Shader "CeleTech/SurfaceShieldHullOverlay"`.
- Confirmed `CT_Shuttle_SurfaceShield_Mk1` XML uses relative resource wiring:
  `surfaceShaderBundlePath=Assets/AssetBundles/surface_shield` and
  `surfaceMaterialAssetName=CT_SurfaceShieldHullOverlay_Mat`.
- Updated `plans/SURFACE_SHIELD_ASSETBUNDLE_BUILD.md` with complete Unity
  project, material, AssetBundle naming, output path, XML wiring, and in-game
  validation steps.
- Added `Assets/AssetBundles/README.md` as a placeholder explaining the exact
  expected bundle file. The README is not the bundle and `dotnet build` does
  not generate Unity AssetBundles.
- Enhanced `[DEV] Log hull edge shader state` with required shader property
  checks for `_HullTex`, `_ShieldStrength`, `_EdgeDetectScale`,
  `_EdgeGlowAlpha`, and `_HitCount`, plus existing resolved path and
  `bundleExists` diagnostics.
- Kept `[DEV] Reset shield material loader cache` so a newly copied bundle can
  be retried without restarting the game.
- Removed the temporary multi-mode edge debug and yellow overlay debug buttons
  from the DevMode gizmo list. Those were troubleshooting tools for the missing
  bundle diagnosis; ongoing validation should use the resource log/reset flow.
- Missing bundles remain graceful fallback-only presentation failures and do
  not affect Surface Shield gameplay.
- Follow-up reset fix: `[DEV] Reset shield material loader cache` now unloads
  cached AssetBundle instances with `Unload(false)` before clearing
  `materialCache`, `bundleCache`, `failedKeys`, and loaded-material log state.
  Reset logs the material cache count, bundle cache count, failed key count,
  how many bundles were unloaded, and unload failures.
- Follow-up retry fix: `TryGetBundle` continues to reuse a cached bundle by
  resolved path, but after a reset it can safely reload from file. If
  `AssetBundle.LoadFromFile` returns null, the loader makes one fallback attempt
  through `AssetBundle.LoadFromMemory(byte[])` before caching the failure.
- Follow-up diagnostics: failure reasons now distinguish cached failed-key
  rejections from fresh load failures and include the current failed-key count.
  Successful material load logs now include load method, material name, and
  shader name.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` and
  `Defs/ModularShuttle/Shuttle_ModuleDefs.xml` parsed successfully after the
  material loader reset/retry fix.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the material loader reset/retry fix with 0 warnings and 0
  errors.

### Phase 9.8e - Narrow Outline, Repeated Sweep Bands, Tiangong Palette

Retune the now-loading hull overlay shader toward a narrower, colder, more
hard-sci-fi Surface Shield read.

Implementation status:

- Narrowed hull outline defaults by reducing `edgeGlowWidth` from `2.2` to
  `1.1`, `hullOutlineSampleOffsetScale` from `8.0` to `3.6`, and
  `hullOutlineEdgeDetectScale` from `16.0` to `13.0`. The shader now uses a
  single narrower neighbor ring instead of the earlier wide two-ring diagnostic
  mask.
- Added `_EdgeSoftness` / `hullOutlineEdgeSoftness` to keep the outline crisp
  but not invisible after narrowing.
- Added repeated sweep-band controls:
  `_SweepSpeed`, `_SweepSpacing`, `_SweepWidth`, `_SweepSharpness`,
  `_SweepAngle`, `_SweepHexBoost`, and `_SweepEdgeBoost`.
- Implemented a periodic hull-UV sweep train using `dot(uv, direction)` and
  `frac(...)` so multiple evenly spaced narrow bands move across the shuttle
  surface.
- Linked sweep bands to the existing sparse panel/hex layer: base hex remains
  subtle, while sweep bands locally boost panel/hex visibility and lightly boost
  edge glow.
- Added shader color channels `_EdgeColor`, `_SweepColor`, `_ImpactColor`, and
  `_HexColor`, with C# defaults biased toward Tiangong-style white-cyan /
  electric-cyan shield colors.
- Lowered membrane weight in shader and kept `idleSurfaceBaseAlpha=0.06` so the
  visual does not return to a broad blue membrane.
- This phase is shader visual tuning and parameter wiring only. It does not
  change gameplay absorption, Surface Shield runtime state, host damage hook,
  UI/read models, vanilla interceptor behavior, AssetBundle loader behavior, or
  hull overlay mesh/drawLoc/drawScale.
- Because the shader source changed, the Unity `surface_shield` AssetBundle
  must be rebuilt with Unity 2022.3.35f1 and copied back to
  `Assets/AssetBundles/surface_shield` before the in-game material reflects the
  new look.

### Phase 9.8f - Visible and Debuggable Repeated Sweep Bands

Make the repeated sweep bands visible after in-game logs confirmed the
AssetBundle/material path is healthy.

Implementation status:

- Added `_SweepMinVisibility` / `sweepMinVisibility` so online shields with low
  HP percent do not multiply sweep bands down into invisibility. Broken/offline
  shields still go dark through the existing C# draw gating and
  `_ShieldStrength=0` path.
- Retuned sweep defaults toward a first visible baseline:
  `idleSurfaceSweepAlpha=0.28`, `sweepBandSpeed=0.0025`,
  `sweepBandSpacing=0.18`, `sweepBandWidth=0.045`,
  `sweepBandSharpness=2.4`, `sweepBandHexBoost=1.35`,
  `sweepBandEdgeBoost=0.35`, and `sweepMinVisibility=0.4`.
- Reworked `SweepTrain` from a single center line into a repeated double-line
  band: bright leading/trailing boundaries with a softer center fill. The fill
  drives stronger local hex/panel emphasis, matching the intended "two light
  rails enclosing hex cells" read.
- Extended shader debug modes to:
  `off`, `edge-mask`, `hull-alpha-fill`, `solid-mask`, `sweep-only`, and
  `sweep-hex`. DevMode now has a cycle button with these labels.
- Added `[DEV] Test sweep visibility 10s`, which forces visual-only idle,
  temporarily switches to sweep-only debug, and raises visual strength without
  changing runtime HP or gameplay state.
- This phase changes only shader visuals, XML/C# parameter wiring, and DevMode
  visual diagnostics. It does not alter gameplay absorption, runtime state,
  UI/read models, vanilla interceptor behavior, AssetBundle loader behavior, or
  hull overlay geometry.
- Because the shader source changed again, the Unity `surface_shield`
  AssetBundle must be rebuilt with Unity 2022.3.35f1 and copied back to
  `Assets/AssetBundles/surface_shield` before the in-game material reflects the
  new sweep behavior.

### Phase 9.8g - Reduce Sweep Density and Restore Hull-Attached Impact

Retune the now-visible sweep bands and restore a clearer hit response without
changing gameplay, loader behavior, UI/read models, vanilla interceptor
behavior, or hull overlay geometry.

Implementation status:

- Reduced repeated sweep density by increasing `sweepBandSpacing` to `0.26`,
  trimming `sweepBandWidth` to `0.04`, and lowering `idleSurfaceSweepAlpha` to
  `0.24`. This keeps visible motion while making individual bands easier to
  distinguish and reducing the "too busy" read.
- Kept the existing `_HitCount` / `_Hit0`..`_Hit3` / `_HitRadiusN` C# pipeline.
  Hit anchoring remains hull-UV based, and `selectedRadius` is still not used
  for hull-attached overlay size.
- Reworked shader hit contribution from one blended scalar into separated
  `core`, `ring`, `hex`, and `arc` parts. The normal render path now gives hit
  core/ring/hex higher alpha and color priority over idle sweep.
- Hit effects remain clipped by current hull alpha: core, expanding ring,
  ring-driven hex/panel activation, and arc crawl multiply by a hull alpha mask
  before contributing to the final overlay.
- Strengthened impact defaults:
  `impactCoreAlphaMultiplier=2.25`, `impactRingAlphaMultiplier=1.45`,
  `hullOverlayRippleWidth=0.032`, `impactPanelAlphaMultiplier=0.85`,
  `impactArcAlphaMultiplier=0.78`, and `maxHitUvRadius=0.14`.
- DevMode shader state logging now includes active pulse count, ripple alpha,
  ripple width, and impact core/panel/arc multipliers to diagnose hit visibility
  without adding gameplay behavior.
- Because the shader source changed, the Unity `surface_shield` AssetBundle
  must be rebuilt with Unity 2022.3.35f1 and copied back to
  `Assets/AssetBundles/surface_shield` before the in-game material reflects the
  restored hit response.

### Phase 9.8h - Post-Hit Residual and Dense Regular Sweep Hex

Restore the missing post-hit read and make sweep bands carry a regular dense
hex shield pattern.

Implementation status:

- Compared `CT_SurfaceShieldRipple.shader` with
  `CT_SurfaceShieldHullOverlay.shader`. The older ripple shader contributed a
  useful flash + expanding ring time language, but it has no hull texture alpha
  mask, no current hull UV clamp, no regular hex grid, and is not the stable
  loaded AssetBundle material path. Phase 9.8h therefore keeps the single
  `HullOverlay` material and migrates the useful flash/ring/residual ideas into
  the hull-attached shader instead of restoring a second render layer.
- Added regular procedural hex controls:
  `_HexScale`, `_HexLineAlpha`, `_HexLineWidth`, `_HexSweepBoost`, and
  `_HexHitBoost`. The shader now computes a dense tiled hex line mask from hull
  UVs and hull alpha clips it with the rest of the overlay.
- Sweep bands now have a clearer structure: bright double rails from
  `SweepTrain`, a softer fill between them, and a dense regular hex mask that
  becomes visible primarily inside the fill. Outside sweep and hit activation,
  regular hex remains very faint.
- Restored post-hit effect inside the hull-attached shader. Hit pulses now keep
  the hard impact core, expanding hull-UV ring, and local hex activation while
  adding a short residual afterglow window after the ring passes.
- Added `_ImpactAfterglowAlpha` / `impactAfterglowAlpha` so residual activation
  can be tuned without changing gameplay or pulse lifetime.
- Hit/post-hit and sweep hex are multiplied by hull alpha masks and remain
  shader-side hull UV presentation only. Damage absorption, runtime state, UI
  read models, vanilla interceptor behavior, material loading, and overlay
  mesh/drawLoc/drawScale remain unchanged.
- Follow-up diagnostic fix: non-readable hull textures prevent the C# alpha
  clamp from proving the hit anchor is solid. The shader therefore no longer
  discards an entire hit pulse because `tex2D(_HullTex, hit.xy).a` is below
  threshold; it still clips the rendered core/ring/afterglow by the current
  pixel hull alpha. Dev hit test buttons also reset shader debug mode to `off`
  so `sweep-only` / `sweep-hex` debug isolation cannot hide the normal
  post-hit ripple composite.
- Follow-up visibility fix: when the AssetBundle material successfully drew,
  `PostDraw` returned before the existing C# surface-bound fallback pulse layer
  could render. Normal shader mode now draws the hull overlay first and then
  overlays the existing cached-mesh hit pulse stack for active pulses. Debug
  isolation modes still suppress this extra pulse layer so edge/sweep/hex debug
  views remain clean.
- Because the shader source changed, the Unity `surface_shield` AssetBundle
  must be rebuilt with Unity 2022.3.35f1 and copied back to
  `Assets/AssetBundles/surface_shield` before the in-game material reflects the
  dense hex and post-hit residual pass.

### Phase 9.8j - Vertical Hit Tightening and Outward Spark Shards

Tighten the remaining top/bottom hit placement and add a short outward energy
shard burst to the restored hull-attached hit stack.

Implementation status:

- Added `verticalExtraInwardBiasWorld` as a visual-only additive correction on
  top/bottom-dominant hit placement. It is applied only after the vertical
  threshold passes, so left/right impact placement keeps the existing behavior.
- The final `WorldPosition` and `HullUv` still come from the same corrected
  placement path. The extra inward bias therefore moves the hit core, ripple,
  local hex activation, residual glow, and any C# hit overlay together.
- Added an outward spark/shard burst to the existing hit overlay. It uses the
  corrected hull-attached pulse center and the resolved outward hull surface
  direction, then scatters short white-cyan shards in a narrow fan away from the
  hull.
- Added XML-tunable spark controls: alpha, count, speed, length, spread angle,
  and lifetime factor. DevMode visual logs now include the spark settings and
  pulse logs include whether sparks are enabled and which direction they use.
- No gameplay state, damage absorption, UI/read model, material loader,
  vanilla interceptor behavior, or hull overlay geometry changed. This phase
  does not change shader source, so it does not by itself require a new
  AssetBundle build.

### Phase 10.1 - Surface Shield Recharge Speed Control

Replace the old radius slider under the Surface Shield status bar with a
runtime-persisted recharge speed control.

Implementation status:

- Added `RechargeSpeedMultiplier` to `ShuttleSurfaceShieldRuntimeState` as the
  player-owned persisted configuration. It sanitizes NaN/infinity and clamps to
  `0.25x` through `2.0x`; Def/Profile still hold only static tuning.
- `ShuttleSurfaceShieldRuntimeSystem` now computes effective recharge HP per
  interval as `ceil(baseRechargeHp * multiplier)`. Energy cost remains
  proportional to restored HP, so faster recharge is faster but not more
  efficient.
- `ShuttleSurfaceShieldStatusSnapshot` and the defense/read-model path now
  expose multiplier, min/max, effective HP per interval, and effective energy
  per interval.
- Added the narrow command path
  `SetShuttleSurfaceShieldRechargeSpeedCommand` ->
  `ShuttleShieldCommandHandler` -> `ShuttleCommandContext` ->
  `ShuttleController` -> `IShuttleSurfaceShieldPort` -> runtime service. The UI
  does not access mutable runtime state directly.
- The V2 defense page now shows recharge speed for Surface Shield and keeps the
  existing shield radius slider for vanilla/range shields.
- No damage absorption, visual shader, material loader, UI read/write boundary,
  or vanilla interceptor behavior changed.

### Surface Shield Tier Pass - I to IV

Add player-facing Surface Shield module tiers matching the Habitat module
numbering style.

Implementation status:

- Added `CT_Shuttle_SurfaceShield_I`, `_II`, `_III`, and `_IV` with labels that
  match the existing Habitat I-IV style.
- Tier differences are shield capacity and recharge energy cost per HP:
  `10000 / 1.0`, `20000 / 0.8`, `40000 / 0.6`, and `80000 / 0.4`.
- Kept `CT_Shuttle_SurfaceShield_Mk1` as a non-player-installable legacy
  compatibility def so old saves with the old defName do not immediately lose
  the module.
- Increased the Surface Shield recharge-speed control card height so the
  effective recharge text no longer overlaps the Apply/Reset buttons.
- No backend absorption, runtime recharge algorithm, visual shader, material
  loader, UI command boundary, or vanilla interceptor behavior changed.

### Phase 8 - XML, Dev Tests, and Balance

Add Surface Shield module XML, translations, dev test modules, and initial
balance.

Likely files:

- `Defs/` module XML files,
- `Languages/English/Keyed/CeleTech_Shuttle.xml`,
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`,
- optional dev-only test defs.

Acceptance:

- XML parse passes.
- Basic interceptor shield modules remain available.
- Surface Shield modules install through existing module slots.
- Manual damage tests verify absorb, break, cooldown, recharge, save/load, and
  disabled-module behavior.

Implementation status:

- Added test-balance module `CT_Shuttle_SurfaceShield_Mk1` as a
  `ShuttleSurfaceShieldModuleDef` in the existing shuttle module XML. It is a
  weapon-segment shield-slot module with 600 max Surface Shield HP, 50% initial
  HP, all damage categories enabled, and radius control enabled.
- The test module now points at the Phase 9.4 minimal AssetBundle contract:
  `Assets/AssetBundles/surface_shield` and
  `CT_SurfaceShieldHullOverlay_Mat`. If that bundle has not been generated,
  fallback visuals remain active and gameplay absorption remains available.
- `CT_ModularShuttleHost` keeps the existing Surface Shield visual comp and now
  declares its Phase 6/7 fallback/rendering properties explicitly.
- Added DefInjected English and Chinese labels/descriptions for
  `CT_Shuttle_SurfaceShield_Mk1`.
- Added manual validation matrix at
  `plans/SURFACE_SHIELD_BACKEND_TEST_MATRIX.md`.
- Final balance, AssetBundle build tooling, multi-shield stacking, surrounding
  pawn protection, and projectile pre-interception remain out of scope.

## Risk List

- Do not copy vanilla `CompProjectileInterceptor.currentHitPoints` into
  `ShuttleRuntimeState`; that would create two live truths.
- Do not let UI directly mutate Surface Shield runtime fields.
- Do not let shader/material state decide whether damage is absorbed.
- Do not patch all `Thing` damage without a strict `Building_ModularShuttle`
  filter.
- Do not let Surface Shield profile data become live HP/cooldown state.
- Do not make `CompModularShuttleProjectileInterceptor` responsible for Surface
  Shield gameplay.
- Do not silently allow both shield backends to consume the same hit unless the
  order and arbitration are explicitly documented.
- Do not forget disabled-module checks in absorb and recharge paths.

## Progress

- 2026-05-06: Created read-only architecture plan after reviewing the current
  shield, runtime, profile, controller, and V2 defense read-model paths.
- 2026-05-06: Completed Phase 0.5 damage-hook evidence. `Thing.TakeDamage` is
  not virtual in the referenced assembly; `Building_ModularShuttle` can use the
  virtual `PreApplyDamage(ref DamageInfo, out bool)` hook for full or partial
  Surface Shield absorption.
- 2026-05-06: Completed Phase 1 Def/Profile static scaffolding for Surface
  Shield modules and static shield profile summary.
- 2026-05-06: Reviewed Phase 1 static shield profile wiring. The legacy
  `ShieldProfile(uint)` constructor now treats non-zero capacity as one legacy
  capability instead of a module count, and vanilla interceptor static max HP is
  recorded separately from Surface Shield static max HP.
- 2026-05-06: Completed Phase 2 Surface Shield runtime state/system. Live
  Surface Shield HP, hit delay, break downtime, recharge timing, and no-energy
  stall telemetry now live in a dedicated module runtime payload.
- 2026-05-06: Completed Phase 2.1 recharge hardening. Surface Shield recharge
  now requires `InternalBusPowered`, and no-energy stall telemetry is cleared on
  non-energy-blocked early returns.
- 2026-05-06: Completed Phase 3 status snapshot, runtime service, absorb
  result, and narrow core port without connecting the host damage hook.
- 2026-05-06: Completed Phase 3.1 service/runtime hardening before the damage
  hook. Runtime recharge no-energy telemetry was re-audited, zero-multiplier
  full absorption was documented, and `DamageRequest` was kept as a future seam.
- 2026-05-06: Completed Phase 4 `Building_ModularShuttle.PreApplyDamage` hook.
  Surface Shield absorption now participates in host damage after base
  PreApplyDamage leaves the hit unabsorbed.
- 2026-05-06: Completed Phase 4.1 DevMode verification helpers for Surface
  Shield status logging and direct service damage testing.
- 2026-05-06: Completed Phase 5 read-model/UI support for Surface Shield
  status display in the V2 Defense shield panel.
- 2026-05-06: Completed Phase 5.1 UI hardening. Empty shield slots are no
  longer counted as installed shields in the Defense header, and Surface
  Shield `Missing`/`Disabled` status keys use the Surface Shield localization
  path.
- 2026-05-06: Completed Phase 6 transient visual pulse pipeline without shader
  integration.
- 2026-05-06: Completed Phase 7 optional shader/material rendering path with
  graceful missing-resource fallback.
- 2026-05-06: Completed Phase 7.1 shader visual fallback/config hardening.
- 2026-05-06: Completed Phase 8 XML test module, host visual comp property
  wiring, DefInjected labels, and manual end-to-end test matrix.
- 2026-05-06: Completed Phase 9 first-pass basic ripple shader source and
  documented the shader parameter contract.
- 2026-05-06: Completed Phase 9.0b visible no-asset fallback pulse draw.
- 2026-05-06: Completed Phase 9.1 procedural circular fallback ripple.
- 2026-05-06: Completed Phase 9.2 fallback ripple polish with center flash,
  secondary ring, splash dots, and stronger break impacts.
- 2026-05-06: Completed Phase 9.2b fallback impact readability polish with
  focused core, sharper primary ring, and radial energy shards.
- 2026-05-06: Completed Phase 9.2c fallback brightness tuning after in-game
  visual review.
- 2026-05-06: Completed Phase 9.2c.1 hit position fix so attacker/instigator
  position is used only for incoming direction and pulses resolve to the shuttle
  surface.
- 2026-05-06: Completed Phase 9.2d hex-energy shield impact fallback visual
  upgrade with local hex patch, sharper rings, and radial arc shards.
- 2026-05-06: Completed Phase 9.2e premium directional fallback shield
  response with impact direction, animated hex activation, residual glow,
  directional shock crescent, arc crawl, and strength tiers.
- 2026-05-06: Completed Phase 9.2f low-shield and break-state fallback visual
  polish with shield-strength-at-hit telemetry, low-HP flicker, overload flash,
  overload shock ring, and collapsing hex cells.
- 2026-05-06: Completed Phase 9.2g hull alpha hit snapping and cold
  grey-blue/steel-blue fallback palette tuning.
- 2026-05-06: Removed Surface Shield-specific DevMode test gizmos after visual
  and backend verification. The generic shuttle battery fill DevMode utility
  remains available.
- 2026-05-06: Completed Phase 9.3 hull-hugging Surface Shield visual. The
  effect is now modeled as a faint hull-attached idle layer plus local
  hull-attached impact response, using current-facing hull texture alpha as the
  default mask and retaining graceful fallback when shader assets are absent.
- 2026-05-06: Completed Phase 9.4 minimal AssetBundle/material pipeline
  wiring. `CT_Shuttle_SurfaceShield_Mk1` now points at
  `Assets/AssetBundles/surface_shield` and
  `CT_SurfaceShieldHullOverlay_Mat`; loader success logging and manual Unity
  bundle build documentation were added. The actual bundle file remains a TODO.
- 2026-05-06: Completed Phase 9.5 Surface Shield visibility tuning and
  diagnostics. Idle membrane, hull edge glow, sweep, impact brightness, fallback
  idle visibility, DevMode high visibility, visual state logging, and forced
  idle visual testing were added without changing gameplay.
- 2026-05-06: Completed Phase 9.5a hull overlay alignment fix. Hull overlay
  rendering now reuses the current shuttle graphic mesh, draw offset, draw
  scale, and shared UV basis instead of the old custom rectangular overlay
  plane.
- 2026-05-06: Completed Phase 9.5b hull overlay scale fix. RimWorld source
  review confirmed `Graphic.MeshAt(rot)` already contains draw size, so the
  hull overlay now draws that mesh with identity matrix scale and keeps
  selected radius out of hull-attached overlay sizing.
- 2026-05-06: Completed Phase 9.6 hull-attached Surface Shield visual polish.
  Default idle/edge/sweep/hit parameters were retuned, shader alpha curves were
  tightened, and visual-only DevMode hit/low-HP/break previews were added.
- 2026-05-06: Completed Phase 9.7 hard-sci-fi Surface Shield style pass and
  hull-pixel-constrained impact polish. Shader impacts now use sharper local
  core/crescent/panel/arc language, and fallback centers/radii are constrained
  from hull UV/alpha anchors.
- 2026-05-06: Completed Phase 9.8 screenshot calibration and parameter
  convergence. Visual tuning fields were grouped, defaults were softened into a
  release baseline, DevMode parameter/checklist logging was added, and tuning
  notes were documented.
- 2026-05-06: Completed Phase 9.7b edge-driven idle shield and structured
  surface-local impact fix. Idle is now edge-dominant, hit response is
  core/plate/crescent/panel/arc based instead of generic radial-ring based, and
  impact offsets/radii were tightened.
- 2026-05-06: Completed Phase 9.7c visual QA and parameter pruning. DevMode
  tools were reordered, a one-button visual QA sequence was added, primary
  tuning fields were documented, and tuning notes gained QA/low-shield/break
  guidance.
- 2026-05-06: Completed Phase 9.7d top/bottom hull-bound impact attachment
  tightening. Vertical impacts now apply a smaller final surface-shell offset,
  Mk1 defaults were tightened, and DevMode logs/tests expose the vertical
  tightening path.
- 2026-05-06: Completed Phase 9.7e top/bottom inward bias. Vertical-dominant
  impact visuals now move back toward the shuttle center by a configurable
  default of 2 world units, then recalculate final HullUv for shader/fallback
  consistency.
- 2026-05-06: Completed Phase 9.8a GPU hull alpha edge glow. The hull overlay
  shader now computes edge glow directly from `_HullTex` alpha with 4-neighbor
  sampling, outline controls are wired through XML/C#, and outline-only DevMode
  diagnostics were added.
- 2026-05-06: Completed Phase 9.8b AssetBundle pipeline and material loading
  verification. Build documentation now describes how to create and place
  `surface_shield`, loader logs validate required shader properties, and
  temporary missing-bundle debug buttons were pruned from DevMode.
- 2026-05-06: Completed Phase 9.8e narrow-outline and repeated-sweep visual
  pass. Edge glow is narrower, multiple sweep bands cross the hull surface, and
  shader colors were retuned toward a cold white-cyan/electric-cyan palette.
- 2026-05-06: Completed Phase 9.8f visible-sweep pass. Repeated sweep bands now
  have a minimum online visibility floor, stronger defaults, sweep-only and
  sweep-hex shader debug modes, and a 10-second DevMode sweep visibility test.
- 2026-05-06: Completed Phase 9.8g sweep density and impact restoration pass.
  Sweep bands are spaced farther apart, and shader hit response now separates
  hull-local core, ring, hex activation, and arc channels so impacts read above
  idle sweep.
- 2026-05-06: Completed Phase 9.8h post-hit residual and dense regular sweep
  hex pass. The loaded hull overlay shader now owns the migrated flash/ring
  residual language and computes a dense regular hex line mask inside sweep and
  hit activation areas.
- 2026-05-06: Completed Phase 9.8j vertical hit tightening and outward spark
  shards. Top/bottom impacts now get an additional visual-only half-cell
  inward bias, and restored hit pulses emit short white-cyan shards outward
  from the corrected hull-attached impact point.
- 2026-05-06: Tuned `CT_Shuttle_SurfaceShield_Mk1` test module max HP from
  600 to 10000 for high-capacity in-game shield testing.
- 2026-05-06: Completed Phase 10.1 Surface Shield recharge speed control.
  Surface Shield now stores a persisted runtime recharge speed multiplier,
  applies it to recharge HP and proportional energy use, exposes effective
  values through read models, and changes the defense page Surface Shield
  control from radius to recharge speed while vanilla/range shields keep their
  radius slider.
- 2026-05-06: Added Surface Shield I-IV module tiers in the same naming style
  as Habitat I-IV. Capacities are 10000, 20000, 40000, and 80000 HP, with
  recharge energy cost ratios 1.0, 0.8, 0.6, and 0.4. Also expanded the
  Surface Shield recharge-speed card to prevent text/button overlap.
- 2026-05-06: Removed the old Surface Shield visual/test DevMode gizmos from
  the visual comp, added a single core-owned DevMode action to fill the active
  Surface Shield to max HP, and changed the shuttle control gizmo to use the
  `Icon/Console/UIWeaker` cover without a visible button label.
- 2026-05-16: Rebalanced the hull-masked Surface Shield shader away from
  sweep-band readability and toward a full surface membrane. The shader now
  treats legacy sweep values as a weak auxiliary flow trace while base membrane,
  whole-surface hex/panel lines, noise flow, edge glow, and local impact
  response carry the primary visual.
- 2026-05-16: Tuned the full-membrane Surface Shield hex layer for normal
  gameplay zoom readability. Hex tiling density was reduced, line/fill/pulse
  visibility increased, and noise interference reduced without changing
  gameplay, hit correction, fallback, or sweep architecture.
- 2026-05-16: Retuned Surface Shield hex readability by color and contrast
  rather than another major size change. The base membrane shifted toward a
  softer pale cyan-white, the hex tint shifted toward electric blue, hex
  line/fill weights increased, and noise interference was trimmed slightly.
- 2026-05-16: Retuned Surface Shield for the future gray-hull palette and
  clearer non-sweep motion. The base membrane moved to cold gray-cyan, hex
  structure moved to electric cyan-blue, and shader motion now combines slow
  noise drift, per-cell phase variation, weak directional surface flow, and
  edge activity.
- 2026-05-16: Fixed Surface Shield hit placement so hull-alpha-valid raw hit
  UVs are used directly before nearest-solid or directional edge fallback. Also
  added the gray-hull hex color experiment: smoky dark hex fill, restrained warm
  gold edge accents, and cyan dynamic/impact accents.
- 2026-05-16: Added Surface Shield hex-fill diagnostics and a shader isolation
  debug mode. Dev logs now report hex fill/accent shader property support and
  current fill/accent tuning, while debug mode `hex-fill-isolation` renders only
  a strong dark hex fill layer to verify material/shader/blend behavior.
- 2026-05-16: Reverted dark hex fill as the stable Surface Shield visual.
  Stable shields now use lower-alpha electric-cyan hex lines, much lower fill,
  thinner line width, and sparse warm accents; shader fill strength now rises
  mainly for low-shield instability and local hit pulses.

## Verification

- Not run. This task created planning documentation only and intentionally did
  not change C# behavior code.
- Reflected the referenced `Assembly-CSharp.dll` to confirm damage method
  signatures and virtual/non-virtual status.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 1 Def/Profile static scaffolding.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 1 static profile review fixes.
- Gate check for Phase 2 passed: `ShuttleSurfaceShieldModuleDef.cs` exists,
  the csproj includes it, and the pre-Phase-2 Release build passed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 2 runtime state/system implementation.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 2.1 recharge hardening.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 3 status/service/port implementation.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 3.1 service/runtime hardening.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 4 `PreApplyDamage` hook integration.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 4.1 DevMode status and direct service damage helpers.
- `System.Xml.XmlDocument.Load(...)` succeeded for both English and
  ChineseSimplified keyed translation files after adding Phase 5 Surface Shield
  keys.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 5 read-model/UI support.
- Confirmed all Phase 5 Surface Shield localization keys exist in both
  English and ChineseSimplified keyed XML files.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 5.1 UI hardening.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 6 transient visual pulse pipeline.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 7 remained attached to the existing host comp list.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 7 shader/material rendering support.
- Confirmed `ShuttleSurfaceShieldVisualAssetLoader.PackageId` matches
  `About/About.xml` packageId `TOT.CeleTech.ShuttleExtension`.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 7.1 fallback/config hardening.
- `System.Xml.XmlDocument.Load(...)` succeeded for Phase 8 module XML, host
  ThingDef XML, English/Chinese DefInjected module translations, and
  English/Chinese keyed Surface Shield translations.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 8 XML test module and host visual comp wiring.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9 first-pass ripple shader source and visual projection
  comment updates.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.0b no-asset fallback pulse draw.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.1 procedural circular fallback ripple.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2 fallback water-splash visual polish.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2b fallback impact readability polish.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.2c fallback brightness XML tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2c fallback brightness tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2c.1 hit position fix.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2d hex-energy fallback visual upgrade.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2e directional fallback shield response upgrade.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2f low-shield and break-state fallback visual polish.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2g hull alpha hit snapping and cold palette tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after removing Surface Shield-specific DevMode test gizmos.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.2h directional hull-surface intersection.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.4 hull-texture masked overlay wiring.
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml` parsed successfully after
  changing `CT_Shuttle_SurfaceShield_Mk1` max HP to 10000.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  adding Phase 9.3 hull overlay tuning fields.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.3 hull-hugging idle surface and impact response wiring.
- Confirmed `ShuttleSurfaceShieldVisualAssetLoader.PackageId` matches
  `About/About.xml` packageId `TOT.CeleTech.ShuttleExtension` during Phase 9.4
  resource pipeline wiring.
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml` parsed successfully after
  wiring `CT_Shuttle_SurfaceShield_Mk1` to the relative Surface Shield bundle
  path and material asset name.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.4 minimal AssetBundle/material pipeline wiring.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.5 visibility tuning fields.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.5 visibility tuning and diagnostics.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.5a alignment diagnostics and graphic-geometry overlay changes.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.5a hull overlay alignment fix.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.5b Graphic draw scale semantic fix.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.5b Graphic draw scale semantic fix.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.6 hull-attached visual polish with 0 warnings and 0
  errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.7 hard-sci-fi style and hull-pixel impact constraints
  with 0 warnings and 0 errors.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.8 visual parameter convergence.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8 screenshot calibration and parameter convergence with
  0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.7b edge-driven idle and structured local impact shader
  parameter wiring with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.7c visual QA and parameter pruning with 0 warnings and
  0 errors.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.7d top/bottom attachment tightening.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.7d top/bottom attachment tightening with 0 warnings and
  0 errors.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.7e top/bottom inward bias.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.7e top/bottom inward bias with 0 warnings and 0 errors.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.8a GPU hull alpha edge glow.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8a GPU hull alpha edge glow with 0 warnings and 0
  errors.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` and
  `Defs/ModularShuttle/Shuttle_ModuleDefs.xml` parsed successfully after Phase
  9.8b AssetBundle pipeline documentation and loader diagnostics.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8b AssetBundle pipeline and material loading
  verification with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8e narrow-outline, repeated-sweep, and palette retune
  shader parameter wiring with 0 warnings and 0 errors. Unity shader compilation
  still requires rebuilding the `surface_shield` AssetBundle.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8f sweep visibility/debug wiring with 0 warnings and 0
  errors. Unity shader compilation still requires rebuilding the
  `surface_shield` AssetBundle.
- XML parse passed for `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` after
  Phase 9.8g sweep and impact tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8g sweep density and impact restoration changes with 0
  warnings and 0 errors. Unity shader compilation still requires rebuilding the
  `surface_shield` AssetBundle.
- XML parse passed for `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` after
  Phase 9.8h regular hex and afterglow tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8h post-hit residual and dense regular hex parameter
  wiring with 0 warnings and 0 errors. Unity shader compilation still requires
  rebuilding the `surface_shield` AssetBundle.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 9.8h hit-anchor fallback/debug-mode fix with 0
  warnings and 0 errors. Unity shader compilation still requires rebuilding the
  `surface_shield` AssetBundle.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after restoring the normal-mode C# surface-bound pulse overlay on top
  of the successful hull overlay shader path with 0 warnings and 0 errors.
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` parsed successfully after
  Phase 9.8j vertical inward and spark burst tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 9.8j vertical inward and spark burst tuning with 0
  warnings and 0 errors.
- English and Simplified Chinese keyed localization XML parsed successfully
  with UTF-8 after adding Surface Shield recharge speed command/UI keys.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after Phase 10.1 recharge speed backend/UI command wiring with 0
  warnings and 0 errors.
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml` and the English/Simplified
  Chinese `ShuttleModuleBaseDef` DefInjected localization XML parsed
  successfully after adding Surface Shield I-IV.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after adding Surface Shield I-IV and fixing recharge-control overlap
  with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the DevMode gizmo cleanup, Surface Shield fill action, and
  shuttle control gizmo cover update with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3 full-membrane Surface Shield visual rebalance
  with 0 warnings and 0 errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3 visual tuning XML changes.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3a hex readability tuning with 0 warnings and 0
  errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3a hex readability XML tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3b hex color/contrast tuning with 0 warnings and 0
  errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3b hex color/contrast tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3c gray-hull palette and flow readability tuning
  with 0 warnings and 0 errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3c visual tuning.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3d hit-placement and gray/gold hex experiment with
  0 warnings and 0 errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3d tuning XML updates.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3e hex-fill diagnostics/isolation pass with 0
  warnings and 0 errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3e hex-fill tuning updates.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Phase 10.3f stable-fill rollback and local activation tuning
  with 0 warnings and 0 errors.
- Parsed all `Defs/**/*.xml` after the Phase 10.3f tuning XML updates.

## Decision Log

- Surface Shield should be a separate runtime-owned backend beside the vanilla
  interceptor backend.
- The existing vanilla interceptor path remains the basic shield path and keeps
  owning its own live HP/cooldown state.
- Damage hook implementation is gated on a dedicated RimWorld API research
  step. Prefer a `Building_ModularShuttle` override; use Harmony only if a
  shuttle-local override is not available.
- Visual pulses are transient presentation data and are not save-game truth.
- Phase 0.5 recommends overriding `Building_ModularShuttle.PreApplyDamage`,
  not `TakeDamage`. Full absorption uses `absorbed = true`; partial absorption
  uses `DamageInfo.SetAmount(...)` before normal base damage handling.
- `ShieldProfile.ShieldCapacity` remains a compatibility summary and now
  combines Surface Shield static max HP with vanilla interceptor static max HP.
  It still does not represent live shield HP.
- Surface Shield live state uses stable runtime key `celetech.surface_shield`.
  The existing `celetech.shield` runtime key remains the generic selected-radius
  state and keeps its old semantics.
- `LastRechargeStalledForNoEnergy` is narrow telemetry for stored-energy
  insufficiency only. It is not used for disabled modules, broken shields,
  recharge delay, interval waiting, or offline internal bus.
- Phase 3 keeps Surface Shield absorption behind `IShuttleSurfaceShieldPort`.
  The future `PreApplyDamage` hook should call the port and must not reach into
  `ShuttleSurfaceShieldRuntimeState` directly.
- Surface Shield damage multipliers of zero are valid tuning. They allow an
  online Surface Shield to absorb the matching damage category without HP loss;
  the Phase 4 host hook still treats that result as fully absorbed hull damage.
- Phase 4 intentionally runs base/vanilla `PreApplyDamage` first. Surface
  Shield is a host-damage backend for remaining hits, not a replacement for
  existing comp pre-damage handling.
- Phase 5 keeps the V2 Defense panel focused on one live shield backend. If a
  Surface Shield and vanilla interceptor are both installed, Surface Shield is
  the primary displayed backend; their HP pools are not summed.
- Phase 6 keeps pulse data transient and presentation-only. The visual comp may
  be missing without changing damage absorption, and the ring buffer is not
  saved.
- Phase 7 keeps shader/material loading optional. Missing bundle/material or
  unavailable `AssetBundle` APIs produce no-render fallback and must not affect
  Surface Shield damage absorption.
- Phase 8 ships `CT_Shuttle_SurfaceShield_Mk1` as a test-balance module rather
  than final balance. As of Phase 9.4, its shader/material fields point at the
  minimal relative AssetBundle contract; missing bundle/material remains a
  graceful visual fallback path.
- Phase 9 keeps shader rendering visual-only. The shader consumes pulse and HP
  percent telemetry but never decides damage, shield HP, or absorption.
- Phase 9.0b changes missing-resource behavior from log-only/no-render to a
  real visible fallback pulse. This fallback remains presentation-only and uses
  active transient pulses only.
- Phase 9.1 uses procedural mesh shape, not texture alpha, for the no-asset
  fallback. This keeps the fallback visible without custom assets while avoiding
  the square white-texture artifact.
- Phase 9.2 keeps splash seeds transient and presentation-only. Per-pulse
  visual variation is deterministic-ish from tick/index/position and never
  becomes save-game or gameplay truth.
- Phase 9.2b treats energy shards as fallback presentation geometry only. They
  communicate impact direction/energy but do not represent projectiles, damage
  traces, or gameplay interception.
- Phase 9.2c keeps brightness as XML-tunable comp properties on the shuttle host
  visual comp rather than coupling it to shield gameplay or module runtime
  state.
- Phase 9.2c.1 treats `DamageInfo.Instigator` as a direction hint only. Surface
  Shield visuals must resolve hit points near the shuttle host surface, not at
  the attacker/source location.
- Phase 9.2d moves the fallback art direction from water-splash readability to
  hex-energy shield readability. Hex cells and arc shards remain transient
  visual geometry and do not represent gameplay interception or damage traces.
- Phase 9.2e treats impact direction as presentation metadata only. It is
  derived from already-resolved hit position relative to the shuttle and is used
  to orient compression, local response, and arc crawl without changing damage
  absorption or hit resolution.
- Phase 9.2f treats shield strength at hit as presentation telemetry captured
  from the detached visual snapshot. Low-shield flicker and break overload
  visuals are feedback only and do not feed back into shield HP, cooldown,
  recharge, or damage absorption.
- Phase 9.2g treats hull alpha snapping as visual correction only. It corrects
  stored transient pulse positions for rendering, but does not write back to
  absorb results, runtime state, damage info, or gameplay hit resolution.
- Surface Shield-specific DevMode gizmos were removed after testing so the
  production gizmo surface does not expose backend/service/visual test hooks.
  The general shuttle battery fill helper remains because it is not specific to
  Surface Shield behavior.
- Phase 9.2h prioritizes directional hull-surface intersection over nearest
  alpha snapping. Nearest-solid remains fallback, but successful visual hits
  should resolve to the attack-facing hull silhouette and then offset outward
  onto a thin shield surface. This remains transient visual placement only.
- Phase 9.3 makes the hull-attached overlay the primary Surface Shield
  readability target. Idle visibility proves the Surface Shield is online, and
  impact visibility proves the response is happening on the shuttle surface.
  The shader path uses hull UVs captured at hit resolution time; the procedural
  world fallback remains best-effort presentation only.
- Phase 9.4 originally used the current hull texture alpha as the first mask
  source. The 2026-06-17 Surface Shield mask visual fix updates the current
  baseline to use a dedicated `_SurfaceMaskTex` with hull alpha fallback.
- Phase 9.4 also keeps AssetBundle production outside the mod C# build. XML may
  reference `Assets/AssetBundles/surface_shield`, but the actual bundle must be
  generated in Unity and missing files must remain a presentation-only fallback.
- Phase 9.5 treats high-visibility mode and forced idle drawing as DevMode
  diagnostics only. They are transient visual state, not saved, and not part of
  final shield balance.
- Phase 9.5a makes shuttle graphic geometry the single source for hull overlay
  placement. Custom overlay planes remain available only for non-hull fallback
  pulse shapes, not for the hull-attached idle shader layer.
- Phase 9.5b treats `Graphic.MeshAt(rot)` as an already-sized world mesh,
  matching RimWorld `Graphic.DrawWorker`. Hull overlays using that mesh must use
  `Vector3.one` matrix scale; `selectedRadius` must not influence
  hull-attached overlay size.
- Phase 9.6 keeps polish limited to visual alpha curves, XML/C# tuning values,
  and transient DevMode preview controls. Low-HP and break previews are
  deliberately visual-only and must not write Surface Shield runtime HP,
  cooldown, recharge, damage info, UI state, or read-model data.
- Phase 9.7 treats hull UV as the primary impact anchor for both shader and
  fallback visuals. Raw world hit positions are direction hints only after UV
  resolution; once an opaque hull texel is found, fallback centers must be
  reconstructed from that UV and kept within the small surface offset clamp.
- Phase 9.7 also keeps hard-sci-fi styling shader-only/presentation-only. Panel
  activation, shock crescents, arc crawl, and overload flashes never decide
  absorption, HP, cooldowns, recharge, or damage spillover.
- Phase 9.8 keeps screenshot calibration as visual parameter convergence only.
  New panel/arc/radius tuning fields are presentation controls and must not
  become gameplay state or UI/read-model data.
- The current baseline uses a dedicated Surface Shield mask texture when
  configured, with hull texture alpha as the fallback. Dedicated noise textures
  remain future optional visual-only work.
- Phase 9.7b makes edge detection the primary idle readability mechanism. Base
  membrane must stay subordinate to hull-edge glow, and hit response should
  remain structured/local instead of returning to complete radial rings.
- Phase 9.7c treats DevMode visual QA controls as diagnostics only. The QA
  sequence may queue transient pulses/previews, but must not write runtime HP,
  call the damage service, alter UI/read models, or change gameplay state.
- Phase 9.7d treats top/bottom detachment as a presentation offset issue after
  alpha-silhouette clamping. The hull UV anchor remains the attack-facing
  opaque texel; only the tiny outward shell offset is scaled by direction, with
  vertical impacts tighter than horizontal impacts.
- Phase 9.7e keeps inward correction visual-only. It is applied after the hull
  alpha clamp to the transient pulse position, recalculates the final HullUv,
  and must not alter damage resolution, shield HP, runtime state, UI/read
  models, or selected-radius semantics.
- Phase 9.8a chooses GPU alpha-edge detection over CPU outline cache work.
  The shader samples `_HullTex` neighbors each frame and the mod does not build
  or persist any derived edge texture; future cached masks remain optional
  visual-only optimization work.
- Phase 9.8b keeps AssetBundle generation outside the RimWorld C# build. The
  mod can document, load, reset cached failures, and verify `surface_shield`,
  but Unity must still build the actual bundle file containing
  `CT_SurfaceShieldHullOverlay_Mat`.
- Phase 9.8e keeps the overlay geometry and material loader stable and limits
  the pass to shader style controls: a narrower alpha-derived outline, repeated
  hull-UV sweep bands, sweep-driven hex emphasis, and colder white-cyan color
  channels. Because the shader source changed, the Unity AssetBundle must be
  rebuilt before the in-game material reflects this phase.
- Phase 9.8f treats low shield percent as a visual readability issue for sweep
  bands. Sweep bands get a visual-only minimum visibility floor while the
  existing draw gating still keeps broken/offline shields dark. This preserves
  gameplay HP semantics and avoids using shield visuals as damage truth.
- Phase 9.8g keeps the hit data contract stable. C# still sends transient hull
  UV hit anchors through `_Hit0`..`_Hit3`; the shader alone separates impact
  core/ring/hex/arc presentation and clips it to hull alpha.
- Phase 9.8h keeps one stable hull overlay material instead of restoring a
  second ripple layer. The older ripple shader is treated as visual reference
  for flash/ring timing, while hull alpha clipping, dense regular hex, and
  post-hit residual live in `CT_SurfaceShieldHullOverlay.shader`.
- Phase 9.8j treats sparks and extra top/bottom inward placement as C# visual
  overlay polish only. They consume the already-corrected transient pulse center
  and outward direction, do not change hull overlay geometry or shader source,
  and never write back to damage, HP, runtime state, UI, or loader behavior.
- Phase 10.1 treats Surface Shield recharge speed as player runtime
  configuration, not Def/Profile data. The setting affects only recharge amount
  and proportional stored-energy cost per interval; it does not alter maximum
  HP, damage absorption, hit recharge delay, break downtime, radius, visuals, or
  vanilla projectile-interceptor behavior.
- Surface Shield I-IV are separate static Def tiers. Their intended current
  differences are shield capacity and recharge energy cost only; the old Mk1
  def remains non-player-installable for compatibility rather than as a fifth
  progression tier.
- `CT_Shuttle_SurfaceShield_Mk1` now remains only as a hidden legacy
  compatibility module. `CT_Shuttle_SurfaceShield_I` is the player-facing
  10000 HP tier.
- Surface Shield visual debug/test gizmos should not remain on the player
  shuttle once the effect is no longer being actively calibrated. The retained
  DevMode operation is a core-owned state maintenance action that fills the
  active Surface Shield without invoking damage, shader, or UI read-model paths.
- Phase 10.3 keeps the existing hull-masked overlay, hit correction, pulse
  buffer, fallback path, and gameplay absorption untouched. Sweep parameters
  remain for XML/material compatibility and DevMode diagnosis, but they should
  no longer be tuned as the main shield read.
- Phase 10.3f rejects large stable dark hex fill as the default art direction.
  Fill remains useful as a diagnostic/low-shield/impact layer, while the stable
  shield should read as a thin membrane plus energized cyan lines rather than a
  physical honeycomb surface.

## Outcome

- Surface Shield visuals now resolve incoming hits onto the shuttle surface
  instead of the attacker/source position, and the primary shader contract is a
  hull-hugging visual made of an always-on faint surface layer plus localized
  impact response. When a material is configured, Surface Shield visuals use
  the current shuttle texture alpha as a mask and draw at sprite draw size; when
  assets are missing, a cached transparent hull-texture fallback can still show
  a faint online membrane and transient procedural fallback ripples still
  render for hits. Low-HP instability and break overload are visual feedback
  only. The Mk1 test module now points at the minimal Surface Shield
  AssetBundle contract, while the actual bundle generation remains a documented
  Unity TODO. Phase 9.5 increases practical in-game visibility and adds
  diagnostics to prove whether the shader/material or fallback path is active.
  Phase 9.5a then moves hull-attached overlay placement onto the shuttle's
  current graphic mesh/draw offset/draw scale so the surface layer is no longer
  a separately estimated stretched rectangle.
  Phase 9.5b fixes the remaining oversized-overlay bug by matching RimWorld's
  `Graphic.MeshAt`/`DrawWorker` scale semantics exactly: already-sized mesh,
  identity matrix scale.
  Phase 9.6 polishes the now-aligned effect: the default online layer is
  subtler, edge glow remains readable, hit response is brighter and local, low
  shield flicker is limited to low strength, and DevMode previews can exercise
  hit, low-HP, and break visuals without touching gameplay state.
  Phase 9.7 hardens the art direction with sparse panel activation, slow
  surface energy flow, white-cyan local impact cores, directional shock
  crescents, and short arc crawl. It also fixes the lingering off-hull fallback
  drift by reconstructing fallback centers from hull UVs and capping fallback
  radii against the shuttle graphic size.
  Phase 9.8 converges that style into a more restrained release baseline,
  documents screenshot-driven tuning notes, and exposes DevMode logs that make
  current alpha, panel, arc, break, and hit-clamp settings visible on demand.
  Phase 9.7b then corrects the lingering soft-membrane/radial-hit read by
  making hull edge detection the dominant idle layer and replacing the main hit
  language with localized core, plate glow, directional crescent, panel, and
  arc-crawl components.
  Phase 9.7c adds a one-button visual QA sequence and makes the DevMode control
  order clearer so screenshot-driven tuning can focus on whether edge-only
  idle, hull-local impacts, low-shield instability, and break overload are
  actually readable in game.
  Phase 9.7d then tightens the remaining top/bottom impact attachment by
  scaling the final surface-shell offset by direction, keeping vertical impacts
  closer to the hull alpha boundary while preserving the established overlay
  geometry and left/right behavior.
  Phase 9.7e adds an explicit top/bottom inward bias for the remaining visual
  gap seen in screenshots: vertical-dominant impacts are pushed back toward the
  shuttle center by a configurable amount, then final HullUv is recomputed so
  shader and fallback impact anchors stay aligned.
  Phase 9.8a starts the formal hull-outline pass by moving the main idle read
  toward a GPU-computed hull alpha edge glow, lowering uniform membrane weight,
  and adding outline-only DevMode diagnostics.
  Phase 9.8b confirms the missing-bundle root cause and turns the AssetBundle
  work into an explicit build/placement/verification pipeline. Until
  `Assets/AssetBundles/surface_shield` exists and loads
  `CT_SurfaceShieldHullOverlay_Mat`, GPU edge glow remains unavailable and
  fallback visuals continue to render.
  Phase 9.8e retunes the loaded shader toward the Tiangong-style target:
  thinner edge glow, multiple evenly spaced sweep bands moving over hull UVs,
  sweep-boosted hex/panel hints, and colder white-cyan/electric-cyan highlights
  instead of a broad milk-blue membrane.
  Phase 9.8f makes those sweep bands diagnosable and more readable in low-HP
  states by adding sweep-only / sweep-hex shader debug modes, a visual-only
  sweep test gizmo, stronger default sweep parameters, and a minimum sweep
  visibility floor.
  Phase 9.8g spaces the sweep bands out and restores impact readability by
  giving hits dedicated core, expanding-ring, hex activation, and arc channels
  that remain hull-alpha constrained and take priority over idle sweep.
  Phase 9.8h keeps that single hull-attached shader path and adds the missing
  post-hit residual activation plus dense regular procedural hex lines inside
  sweep bands and hit afterglow areas.
  Phase 9.8j tightens the remaining vertical impact placement by another
  half-cell and adds a short outward white-cyan shard burst from the corrected
  hull-attached impact center.
  Phase 10.1 moves Surface Shield's primary defense-page control from range to
  recharge speed. The selected multiplier is saved in Surface Shield runtime
  state, changed only through commands, and increases recharge HP per interval
  with matching stored-energy cost. Vanilla/range shields continue to use the
  radius slider.
  Surface Shield progression now follows the Habitat-style I-IV naming pattern:
  10000, 20000, 40000, and 80000 HP tiers with progressively lower recharge
  energy cost per HP. The old Mk1 def is retained only as a hidden legacy
  compatibility entry.
  The temporary Surface Shield visual/test DevMode buttons have been removed;
  the remaining core DevMode helper can fill the active Surface Shield to max
  HP. The shuttle control gizmo now uses the `UIWeaker` cover texture and no
  visible label.
  Phase 10.2 keeps the hull-masked shader overlay as the primary visual path
  and stops drawing the full fallback pulse stack over a successful shader draw
  by default. Shader-success impacts now add only a light spark/shard overlay,
  while `drawFallbackPulsesOverShader` remains available for DevMode/XML visual
  comparison. The hull overlay shader also receives explicit noise controls
  with procedural fallback noise.
  Phase 10.2a adds a cached 64x64 procedural grayscale noise texture for
  `_NoiseTex`, limits shader-over spark/shard overlays to the latest four
  pulses by default, and separates "material missing" diagnostics from
  "material loaded but masked draw failed" diagnostics.
  Phase 10.3 changes the intended loaded-shader look from visible sweep bands
  to an attached full-surface energy membrane: low-alpha base film, persistent
  hex/panel structure, low-frequency noise flow, edge glow, and localized hit
  core/ripple/hex boosts. Low-shield states now weaken and destabilize the
  membrane while boosting noise/flicker rather than making a sweep band more
  prominent.
  Phase 10.3a makes the hex structure a readable gameplay-zoom layer by
  lowering `_HexScale` from 48 to 22, increasing line/fill/pulse weights, and
  reducing noise alpha/distortion so membrane flow remains secondary to the
  shield panel structure.
  Phase 10.3b keeps the same full-membrane architecture and only nudges hex
  scale from 22 to 20 while separating the color layers: pale cyan-white for the
  base membrane, electric blue for the hex structure, with a very light
  per-cell line contrast pulse and subtle interior gradient.
  Phase 10.3c shifts the palette toward gray-hull compatibility: cold gray-cyan
  base membrane, electric cyan-blue hex lines, brighter cyan flow/impact
  accents. Motion remains non-sweep and layered through noise drift, per-cell
  phase offsets, a weak directional flow channel, and edge-flow activity.
  Phase 10.3d changes hit correction priority from direction-first edge
  intersection to raw-solid-first placement. Directional edge intersection is
  now a final visual fallback after direct solid UV and nearest-solid search.
  The current gray-hull color experiment favors smoky hex fill plus weak warm
  gold accents over a stronger full gold-edge treatment, because the latter
  reads closer to physical armor than an energy membrane.
  Phase 10.3e confirms the expected shader path for dark hex fill: it needs to
  participate as a normal alpha/tint darken layer rather than only as a glow
  tint. The DevMode shader debug cycle now includes `hex-fill-isolation`; if
  that mode is not visible in game, the active AssetBundle/material likely lacks
  the new fill properties or has not been rebuilt.
  Phase 10.3f rolls back dark hex fill as the stable shield's primary read.
  Stable shields now use a cleaner thin membrane with lighter electric-cyan hex
  lines, while hex fill is effectively reserved for low-shield instability and
  local impact activation. Warm gold is restricted through low defaults and a
  sparse node mask so it reads as occasional accent/fault/impact detail rather
  than full honeycomb armor.

## Files Read For This Plan

- `Docs/01_ARCHITECTURE.md`
- `Docs/RUNTIME_MODULE_AUTHORING_v2.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Source/Defs/ShuttleShieldModuleDef.cs`
- `Source/Runtime/Modules/Shield/ShuttleShieldRuntimeState.cs`
- `Source/Runtime/Modules/Shield/ShuttleShieldRuntimeSystem.cs`
- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`
- `Source/Comps/CompModularShuttleProjectileInterceptor.cs`
- `Source/Core/Building_ModularShuttle.cs`
- `Source/Core/CompModularShuttleCore.cs`
- `Source/Core/ShuttleController.cs`
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
- `Source/Presentation/ShuttleWeaponBayReadModel.cs`
- `Source/UI/V2/ShuttleDefensePageReadModel.cs`
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
- `Source/Profile/Sections/ShieldProfile.cs`
- `Source/Profile/Contributors/BuiltInShuttleProfileContributorResolver.cs`
- `Source/Profile/ShuttleProfileAccumulator.cs`
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`
- `Source/Profile/ShuttleProfileFinalizer.cs`
- `Source/CMC_Shuttle_Extension.csproj`

## Suggested Next-Stage Edit Targets

For the next implementation stage, start narrowly with:

- `Source/Defs/ShuttleShieldModuleDef.cs`
- `Source/Runtime/Modules/Shield/`
- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`
- `Source/Core/Building_ModularShuttle.cs`
- `Source/Core/ShuttleController.cs`
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
- `Source/Presentation/ShuttleWeaponBayReadModel.cs`
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
- `Source/CMC_Shuttle_Extension.csproj`

Only add XML and translations after the static/runtime backend shape is
accepted.
