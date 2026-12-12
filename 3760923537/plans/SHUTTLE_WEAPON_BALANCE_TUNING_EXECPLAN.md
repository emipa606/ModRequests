# Shuttle Weapon Balance Tuning

## Purpose / Big Picture

Tune the shuttle 6mm point-defense and 40mm CIWS weapon values so they fit as a Celestial Arsenal extension. The 6mm weapon should closely match the high-end Celestial Arsenal 6x36mm electromagnetic weapon family, while the 40mm weapon should remain a compact shuttle-mounted CIWS rather than a full-size shipborne turret.

## Scope

- Increase 6mm vanilla and CE projectile performance toward Celestial Arsenal 6x36mm references.
- Increase 40mm performance moderately, keeping it below the full-size Celestial Arsenal shipborne CIWS and 30x390mm APDS reference.
- Adjust module mass, power draw, ammo mass, magazine size, and ammo production costs to pay for the higher weapon tier.
- Keep all changes in XML Def data.

## Non-Goals

- Do not change Def names, Scribe labels, runtime state buckets, or save/load behavior.
- Do not add CE `CompAmmoUser` or rewrite the weapon runtime.
- Do not change shuttle cargo, holder transfer, launch, rollback, arrival, or recovery behavior.
- Do not rename textures, sounds, modules, or localization keys as part of this balance pass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Local Celestial Arsenal reference data under `D:\Document\Rimworld\Mods\[DPC]Celestial_Arsenal\[DPC]Celestial_Arsenal`

## Architecture Constraints

- Preserve the AssemblyState, ShuttleProfile, and RuntimeState boundary; this task only changes static Def tuning.
- UI continues to read existing read models and command surfaces.
- Weapon runtime behavior, ammo reload flow, and cargo ownership remain unchanged.
- CE compatibility remains a Def-level projectile substitution, not a runtime integration rewrite.

## Touched Files

- `Defs/ModularShuttle/Runtime/Projectiles_ShuttleWeapons.xml`: vanilla projectile damage, AP, stopping, and speed.
- `Defs/ModularShuttle/Runtime/Weapons_ShuttleTurrets.xml`: hidden gun mass and timing stats.
- `Defs/ModularShuttle/Modules/Modules_Weapons.xml`: module mass, power, ammo capacity, and construction cost.
- `Defs/ModularShuttle/Runtime/Ammo_ShuttleWeapons.xml`: ammo mass, market value, recipe cost, and recipe output.
- `1.6/CombatExtended/Defs/ShuttleWeaponProjectiles_CE.xml`: CE projectile damage and penetration.

## Migration / Save-Load Risk

No save/load schema risk. This task changes existing Def values only. Saved weapon module instances may use the new authored magazine capacity when runtime state is reconfigured, but no Scribe labels or durable state fields are added, removed, or renamed.

## Implementation Plan / Milestones

### Milestone 1

- Action: Record the balance targets and source references in this ExecPlan.
- Verification: Confirm expected touched files before editing.

### Milestone 2

- Action: Apply XML Def tuning for vanilla projectiles, hidden guns, modules, ammo, recipes, and CE projectiles.
- Verification: Review diff for intended value-only changes.

### Milestone 3

- Action: Run whitespace, build, and content validation.
- Verification: `git diff --check`, Release build, and shuttle content validation pass or any failures are documented.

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

## Progress

- [x] Milestone 1: Balance targets and touched files recorded.
- [x] Milestone 2: XML Def tuning applied.
- [x] Milestone 3: Validation run and documented.

## Surprises & Discoveries

- The repository already had many dirty files from earlier work. This pass only made scoped value edits in the listed weapon Def files and added this ExecPlan.
- `git diff --check` completed successfully but emitted existing LF-to-CRLF conversion warnings for many dirty files.

## Decision Log

- 6mm will follow Celestial Arsenal 6x36mm strength closely because it is a small electromagnetic weapon class that plausibly fits a shuttle module.
- 40mm will be stronger than the current shuttle CIWS but remain below Celestial Arsenal's full-size shipborne CIWS and 30x390mm APDS benchmark because the shuttle cannot house the original large turret.
- Electromagnetic ammunition mass will be reduced for 6mm, while 40mm APHE remains near current mass because the projectile still carries a heavy shell body and explosive payload.
- Final 6mm targets: vanilla projectile `18` damage, `0.95` AP, `0.02kg` ammo mass; CE projectile `19` damage, `59` sharp AP, `290.8` blunt AP.
- Final 40mm targets: vanilla projectile `54` damage, `1.35` AP, `0.90kg` ammo mass; CE projectile `112` damage, `300` sharp AP, `16000` blunt AP, `28` Bomb_Secondary.
- 40mm magazine capacity was reduced to `280`, preserving 35 complete 8-shot fire cycles while reflecting a compact shuttle mount.

## Outcome / Handoff

- Current state: 6mm and 40mm weapon, module, ammo, recipe, and CE projectile tuning is complete.
- Verification: `git diff --check` passed with LF/CRLF warnings only; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors; `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Next step: In-game smoke test 6mm point-defense fire, 40mm CIWS fire, ammo crafting, reloading, and CE projectile substitution.
