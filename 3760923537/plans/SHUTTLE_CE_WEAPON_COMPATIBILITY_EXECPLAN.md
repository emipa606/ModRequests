# Shuttle CE Weapon Compatibility

## Purpose / Big Picture

Convert the current shuttle CIWS content from 30mm to 40mm, remove the 70mm rocket launcher from active development content, and add Combat Extended compatibility for the 6mm point-defense weapon and the new 40mm CIWS weapon.

The user explicitly confirmed that old save compatibility is not required because the mod is still in development testing. The implementation can therefore rename internal Def names and remove obsolete 70mm Defs instead of keeping aliases.

## Scope

- Rename current 30mm CIWS weapon, projectile, ammo, ammo set, recipe, module, UI icon keys, and localization to 40mm.
- Remove active 70mm rocket launcher weapon/module/projectile/ammo/ammo set/recipe/UI/localization content.
- Add CE-only XML content loaded only when `CETeam.CombatExtended` is active.
- Add CE projectile defs and default-projectile patches for 6mm and 40mm shuttle hidden gun ThingDefs.
- Keep the main `CeleTech_Shuttle.dll` free of `CombatExtended.dll` references.
- Keep shuttle runtime ammo ownership as the active shuttle magazine/cargo truth in this pass.

## Non-Goals

- No old save compatibility aliases for 30mm or 70mm Def names.
- No CE hard reference in the main C# project.
- No new CE compatibility DLL in this pass.
- No CE `CompAmmoUser`, `Verb_ShootCE`, or CE reload bridge in this pass.
- No broad redesign of shuttle weapon runtime, cargo broker, launch, holder transfer, or UI command boundaries.
- No third-party public API expansion.
- No deletion of inert audio/texture files unless required for validation.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/P2C_RELOAD_AND_CE_COMPAT_DESIGN.md`
- Reference CE implementation:
  - `D:\Document\Rimworld\Mods\CeleTechXCE_DLL\CeleTechXCE_DLL`
  - `D:\Document\Rimworld\Mods\[DPC]Celestial_Arsenal\[DPC]Celestial_Arsenal`

## Architecture Constraints

- `AssemblyState` remains installed topology only.
- `ShuttleProfile` remains rebuildable and not persisted.
- `RuntimeState` remains durable live state, including shuttle weapon magazine state.
- UI reads through read models and writes through commands only.
- Cargo truth remains behind the cargo backend/broker.
- Main assembly must not import or reference Combat Extended types.
- CE XML must be folder-gated or conditionally loaded so non-CE games do not load CE classes.
- Avoid per-tick CE detection, Def scans, reflection, or cargo enumeration.

## Touched Files

- `plans/SHUTTLE_CE_WEAPON_COMPATIBILITY_EXECPLAN.md`: task record.
- `LoadFolders.xml`: conditional CE folder loading.
- `About/About.xml`: optional CE load ordering.
- `Defs/ModularShuttle/Runtime/Weapons_ShuttleTurrets.xml`: 40mm rename and 70mm removal.
- `Defs/ModularShuttle/Runtime/Projectiles_ShuttleWeapons.xml`: 40mm rename/tuning and 70mm removal.
- `Defs/ModularShuttle/Runtime/Ammo_ShuttleWeapons.xml`: 40mm ammo rename/tuning and 70mm removal.
- `Defs/ModularShuttle/Modules/Modules_Weapons.xml`: 40mm module rename/tuning and 70mm removal.
- `Defs/ModularShuttle/UI/UI_ShuttleControl.xml`: 40mm icon mappings and 70mm removal.
- `Defs/SoundDefs/Sounds_CelestialArsenal_Weapons.xml`: 40mm sound Def rename and 70mm sound removal.
- `Languages/English/...`: 40mm localization and 70mm removal.
- `Languages/ChineseSimplified/...`: 40mm localization and 70mm removal.
- `Source/Defs/ShuttleWeaponRole.cs`: comment update only.
- `Source/UI/Common/ShuttleAssemblyDisplayTextResolver.cs`: module display key rename and 70mm removal.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponDescriptorBuilder.cs`: icon key rename and 70mm removal.
- `Source/UI/ShuttleControl/Pages/Main/V3MainIconKeyResolver.cs`: icon key rename and 70mm removal.
- `1.6/CombatExtended/Defs/ShuttleWeaponProjectiles_CE.xml`: new CE projectile defs.
- `1.6/CombatExtended/Patches/ShuttleWeapons_CE.xml`: new CE default-projectile patches.
- `Textures/Icon/Module/Weapon/40mmCloseIn.png`: renamed icon asset.
- `Textures/Things/Weapon/40mm shuttle HE shell/*`: renamed ammo texture folder.
- `Sounds/CelestialArsenal/Weapons/cannon_40mmshot.ogg`: renamed 40mm sound asset.
- `Sounds/CelestialArsenal/Weapons/cannon_40mmShotLow.ogg`: renamed 40mm low-pass sound asset.

## Migration / Save-Load Risk

This task intentionally changes Def names and removes Defs. Existing development saves containing 30mm or 70mm shuttle weapon modules, ammo, projectiles, recipes, or hidden guns can lose references. This is accepted by user instruction for the current development/testing phase.

No C# Scribe labels, holder records, launch payload structures, or runtime state bucket schemas are changed.

## Implementation Plan / Milestones

### Milestone 1: Static Content Rename/Removal

- Action: Rename 30mm Defs and UI keys to 40mm, remove active 70mm Defs, update localization and icon mappings.
- Verification: `rg` for active 30mm/70mm Def references; XML validation.

### Milestone 2: CE Conditional Content

- Action: Add `LoadFolders.xml`, CE-only projectile defs, and CE default-projectile patches for 6mm and 40mm.
- Verification: non-CE XML content remains free of CE classes; CE classes are only in the CE folder.

### Milestone 3: Build and Content Validation

- Action: Run whitespace, build, and content validation.
- Verification: commands below.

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

Recommended in-game smoke tests after this pass:

- No CE: mod loads, only 6mm and 40mm weapon modules are available, 70mm is absent.
- No CE: 6mm and 40mm can reload/fire through shuttle runtime ammo.
- CE active: CE folder loads, CE ammo/projectile defs resolve, and 6mm/40mm hidden gun patches apply without XML errors.
- CE active: 6mm and 40mm fire at pawns and cells without CE projectile errors.
- CE active: verify whether CE `BaseBulletCE` projectiles initialize cleanly through `Verb_ShuttleMuzzleShoot`; if not, follow-up work should add a CE-specific shuttle muzzle verb/bridge instead of switching to CE `CompAmmoUser` blindly.

## Progress

- [x] Read current weapon, ammo, UI, runtime, and CE design context.
- [x] Rename current 30mm content to 40mm.
- [x] Remove active 70mm content.
- [x] Add CE-only conditional projectile defs and default-projectile patches.
- [x] Run validation.

## Surprises & Discoveries

- Current shuttle ammo `projectileDefName` is validated and exposed as configuration, but the actual projectile fired comes from the hidden gun verb's `defaultProjectile`.
- Existing `ShuttleWeaponReloadService.IsCEAmmoModeActive` is currently hard-coded to `false`.
- Celestial Arsenal gates CE folders through `LoadFolders.xml` and uses `CombatExtended.PatchOperationMakeGunCECompatible`.
- Celestial Arsenal's full CE implementation converts ordinary weapons to `Verb_ShootCE` plus `CompAmmoUser`; that is not a safe direct copy for shuttle hidden guns because shuttle runtime currently owns muzzle injection and ammo consumption.
- The original 70mm raw icon/rocket texture/audio assets remain on disk but are no longer referenced by active Def/UI content.

## Decision Log

- Use hard Def renames/removals because the user confirmed old save compatibility is not needed.
- Use CE-only XML and `LoadFolders.xml` instead of adding a CE DLL or a main assembly CE reference.
- Keep shuttle runtime ammo ownership in this pass to avoid double-consuming ammo through both shuttle runtime and CE `CompAmmoUser`.
- Treat this as CE projectile/armor-data compatibility, not full CE magazine/reload ownership. Full CE ownership should be implemented as a separate CE compat bridge or CE muzzle verb if in-game CE firing proves the projectile path needs CE-specific initialization.
- Leave inert raw audio/texture assets unless validation requires removing them.

## Outcome / Handoff

- Current state: implemented.
- Verification:
  - `rg` found no active old 30mm/70mm Def/icon/recipe references under `Defs`, `Languages`, `Source`, `About`, `LoadFolders.xml`, or `1.6`.
  - `git diff --check` passed; only Git CRLF conversion warnings were printed.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Next step: in-game smoke test with and without CE, especially CE projectile launch behavior through the existing shuttle muzzle verb.
