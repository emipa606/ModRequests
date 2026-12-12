# Celestial Arsenal Weapon Compatibility Inventory

Status: static source inventory complete on 2026-08-01. This document does not claim runtime
support. Each supported row still requires the milestone-specific RimWorld tests in
`plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`.

## Scope And Rule

This inventory covers Celestial Arsenal weapons only. Celestial shield integration is frozen and
is not part of the weapon backend rebuild.

The shuttle must select a backend from the final, resolved gun Def and its actual Verb/Comp set.
It must not decide compatibility from a DefName allow-list. A specialized backend that recognizes
an unsafe custom lifecycle rejects it and prevents a lower-priority Native fallback.

`Building_CMCTurretGun` is reference material, not a reuse boundary. It creates and deep-scribes a
gun, binds its Verbs, ticks the VerbTracker, and owns targeting, rotation, warmup and cooldown as a
building. Copying or inheriting that building would duplicate responsibilities already owned by the
shuttle runtime.

## Compatibility Decisions

| Resolved weapon shape | Representative Celestial content | Static evidence | Planned route | Generic Native fallback |
|---|---|---|---|---|
| Ordinary `Verb_Shoot` with an explicitly accepted Comp set | `Gun_CMCAntiInfantryCSG`, `Gun_CMCAntiInfantryCSG_C`, `Gun_CMCcannon` and other plain turret-gun Defs | The non-CE Defs use the ordinary Verse shooting lifecycle. No Celestial building class is required merely to invoke the Verb. | Native candidate. The Native factory must audit the resolved Verb and every stateful Comp, bind the hidden gun, and fail closed on an unknown lifecycle. | Yes, but only after the audit reports supported. |
| Switch-fire / mid-burst retarget Verb | `Gun_CMCcannon_BF`; `Verb_ShootSwitchFire` / `Verb_LaunchProjectileSwitchFire` | The custom Verb owns mutable retarget state, changes targets during a burst, scribes that state and resolves candidates from the caster's map, position and faction. | Typed Celestial channel/fire adapter. Preserve its state and define a shuttle muzzle contract before enabling it. | No. An unknown custom Verb must not be treated as ordinary `Verb_Shoot`. |
| Secondary-mode Comp that swaps the primary Verb properties | Weapons using `CompSecondaryVerb_Rework` | The Comp does not expose a second Verb. It replaces `PrimaryVerb.verbProps`, persists `CMC_useSecondaryVerb`, and clears private cached burst/timing fields through reflection. Its Gizmo path also assumes a Pawn effective Verb. | Typed Celestial channel adapter. It owns mode selection, property swap, cache invalidation and save restoration. Reuse neither the Pawn Gizmo nor a Verb-index convention. | No. |
| Sustained laser with heat and beam lifecycle | `Gun_CMCLasercannon_A`, `Gun_CMCLasercannon_B`; `Verb_Laser_Sustain`, `Comp_LaserHeat`, `Comp_LaserData_Sustain` | The Verb applies direct damage, maintains beam/sustainer effects, retargets, adds heat and can terminate a burst on overheat. `Comp_LaserHeat.CompTick` cools heat when the primary Verb is not bursting. | First typed Celestial special adapter after standard guns. Separate lifecycle/tick, fire and heat facets; preserve one heat authority. | No. Verb-only ticking would omit heat cooling; ticking the whole hidden gun would risk double-ticking the Verb. |
| Instant/direct-damage laser | `Verb_Laser_Instant` and related laser Defs | The Verb applies its own direct-damage/effect path and reads laser data Comps. One `Verb_LaserShoot` variant also hardcodes a gun Def and casts the caster to a building while coordinating nearby turrets. | Typed adapter only for explicitly audited variants. Reject building-coordination variants until they have a separate design. | No. |
| Rocket Verb with authored alternating launch origins | `Gun_CMCRocketswarmLauncher`; `Verb_RocketShoot` | The Verb alternates two draw-position offsets around the caster and performs ballistic checks from `Caster.Position`. A shuttle module has an authored muzzle resolver that must remain the source of launch geometry. | Dedicated typed rocket adapter, or a new shuttle-owned rocket Def for new content. Prove the exact origin before support. | No. |
| Multi-target Verb | `Gun_CMCAntiInfantryCSG_B`; `Verb_ShootMultiTarget` | It calls the base shot repeatedly, ignores individual failures, returns success, and consumes its extra resource only when the caster is one of two Celestial/vanilla turret-building types. A shuttle caster would otherwise get incorrect consumption. | Dedicated adapter only after per-projectile ammo, power, failure and target semantics are specified and tested. | No. |
| World-fire Verb | `Gun_EMPCannon_Huge`; `Verb_ShootWorld` | It hard-casts the caster to `Building_CMCTurretGun_MainBattery`, reads global Celestial world-target state and creates a world object. | Reject from the map weapon backend. Any future support requires a separate world-fire command and transaction plan. | No. |
| Missile-defense building/radar system | `Building_CMCTurretMissile` and `MissileDefenseManager` integration | Target discovery, fuel, graphics and radar registration are building/MapComponent responsibilities rather than a reusable gun contract. | Do not reuse the building. Projectile point defense belongs to the shuttle threat-source and assignment milestone. | No. |
| CE-patched standard or special gun | CE patches for `Gun_CMCcannon`, the anti-infantry CSG variants and the rocket launcher | `PatchOperationMakeGunCECompatible` resolves these guns to `CombatExtended.Verb_ShootCE` and CE ammo/fire-mode data. Some patches first replace Celestial custom Verb classes. The installed CE Verb owns shot preparation and magazine consumption. | Typed CE backend, with an additional Celestial adapter only where resolved special behavior still exists. CE owns the active magazine and modes. | No. Native must not bypass `Verb_ShootCE` or pre-reserve core ammunition. |
| CE secondary-ammo mode | Celestial CE `CompSecondaryAmmo` | It swaps `CompAmmoUser.props`, `CurMagCount`, `SelectedAmmo` and Verb properties, but its reload path calls `CompAmmoUser.TryMakeReloadJob()` through an equipped-Pawn model. | Typed CE + Celestial channel adapter. Shuttle cargo supplies ammunition through the shuttle transaction boundary; do not reuse the Pawn reload Job. | No. |

## Native Admission Audit

The standard-gun row is deliberately conditional. `NativeWeaponBackendFactory` may accept a
Celestial gun only when all of the following are true:

- The final resolved attack Verb is a Native-supported Verse Verb, not merely a subclass with an
  unknown override.
- Every stateful Comp is either passive data, explicitly ticked by a focused lifecycle adapter, or
  proven irrelevant while the hidden gun is unspawned.
- The same shuttle muzzle resolution is used for validation and committed launch.
- Burst callbacks, cooldown and save/load rebind work with the shuttle as the runtime host.
- There is one owner for loaded ammunition, active mode, heat and cycle state.

Failure of any item returns one stable adapter-required diagnostic. It does not silently fall back
to Legacy, emulate only the projectile, or run a partially compatible weapon.

## CE Patch Consequences

The Celestial CE patches confirm that compatibility must be determined after all XML patching:

- Standard cannon and anti-infantry gun Defs are converted to `CombatExtended.Verb_ShootCE` with
  CE magazine and fire-mode data.
- The burst-fire cannon and anti-infantry variants may have their Celestial custom Verb replaced
  before CE conversion, so non-CE behavior cannot be inferred for the resolved CE Def.
- The rocket launcher CE patch replaces its custom rocket Verb with `Verb_ShootCE`; CE firing and
  CE muzzle-offset behavior therefore require typed runtime validation rather than Native reuse.

These findings reinforce the backend priority rule: a matching typed CE probe either supports or
rejects the resolved CE gun. It may not return `NotApplicable` merely to let Native fire it.

## Required Runtime Proofs

- Native candidate: hidden-gun bind/tick/save-load, cadence, callback, Comp audit and exact authored
  muzzle for at least one plain Celestial gun.
- Switch fire: mode persistence, mid-burst retarget, invalid-target behavior and muzzle origin.
- Sustained laser: beam lifetime, heat accumulation/cooling, overheat abort, power and save/load.
- Rocket: alternating/selected muzzle behavior, LOS, burst accounting and reload consumption.
- Typed CE: non-Pawn hidden caster, one tick owner, `CompAmmoUser` authority, fire modes, selected
  ammo, exact muzzle, reload transaction and save/load.
- Multi-target and world-fire remain rejected until their dedicated semantics are planned.

