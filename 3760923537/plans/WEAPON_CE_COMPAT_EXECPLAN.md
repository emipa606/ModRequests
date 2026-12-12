# Weapon CE Compatibility ExecPlan

This ExecPlan follows `PLANS.md`. It is scoped to shuttle weapon verb behavior, hostile turret targeting, and soft Combat Extended projectile compatibility. It does not change save/load data, cargo/holder transfer, launch handoff, or module installation topology.

## Purpose

Fix two weapon behavior gaps:

- Shuttle weapon auto-targeting should be able to acquire and continue firing at hostile turrets or hostile attack buildings, not only hostile pawns.
- Shuttle muzzle firing should launch CE projectile things safely through a soft reflection path instead of spawning an uninitialized non-`Verse.Projectile` thing and failing with draw-time null references.

## Source Of Truth

- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
- External reference inspected read-only: `D:\Document\Rimworld\Mods\CeleTechXCE_DLL\CeleTechXCE_DLL\CeleTechXCE_DLL`

## Plan

1. Inspect current shuttle weapon target validation, target scanning, scoring, and muzzle verb launch flow.
2. Inspect the CE projectile launch surface from the installed Combat Extended assembly and the provided CeleTechXCE reference code.
3. Extend auto-target acquisition and target continuation to support hostile turrets or attack-capable hostile buildings while preserving existing pawn targeting priorities.
4. Add a soft CE projectile launch path inside the shuttle muzzle verb using reflection. Keep the vanilla projectile path unchanged.
5. Validate with `dotnet build`, `git diff --check`, and shuttle content validation.

## Progress

- [x] Read architecture and review documents required by `AGENTS.md`.
- [x] Confirmed `MODULE_READINESS_HARDENING_EXECPLAN.md` is already complete, so weapon work is allowed.
- [x] Identified that current auto-target acquisition scans only `map.mapPawns.AllPawnsSpawned`.
- [x] Identified that current target continuation rejects non-pawn current targets.
- [x] Identified the CE draw exception root cause: the shuttle muzzle verb spawned a CE projectile thing that was not a `Verse.Projectile`.
- [x] Inspected CE projectile launch members by reflection. `CombatExtended.ProjectileCE` exposes `Launch(Thing, Vector2, Thing)` and stores target fields such as `intendedTarget`, `Destination`, and `OriginIV3`.
- [x] Confirmed CE turret inheritance chain: `CombatExtended.Building_TurretGunCE -> RimWorld.Building_Turret`.
- [x] Implemented hostile turret auto-target acquisition and non-pawn current-target continuation.
- [x] Implemented soft CE projectile launch path through reflection while preserving the vanilla `Verse.Projectile` path.
- [x] Ran validation.

## Verification

Completed:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `git diff --check` passed with only line-ending warnings from existing working-copy files.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Manual RimWorld checks recommended after code validation:

- Hostile pawn target still acquires and fires.
- Hostile turret target is acquired when in weapon range and line of sight.
- Forced target on hostile turret works.
- With CE loaded, CE shuttle projectile fires without draw-time null reference.
- Without CE loaded, vanilla projectile firing still works.

## Decision Log

- Keep CE compatibility soft and reflection-based so the main shuttle extension does not gain a hard Combat Extended assembly reference.
- Treat target acquisition as runtime weapon behavior only. No profile, runtime save state, cargo, holder, or launch handoff changes are part of this plan.
- Limit automatic building acquisition to `RimWorld.Building_Turret` for now. This covers CE turret guns and avoids broad auto-fire against all hostile structures.
- Use CE's own `Launch(Thing, Vector2, Thing)` overload after pre-seeding `intendedTarget`, `Destination`, and `OriginIV3`, matching the provided CeleTechXCE projectile reference classes that read those fields.

## Outcome

Implemented and validated.

Shuttle auto-fire can now keep and acquire hostile turret targets, including CE turret guns that inherit from `RimWorld.Building_Turret`. The shuttle muzzle verb now creates projectile things first, launches vanilla `Verse.Projectile` instances through the existing vanilla launch path, and launches `CombatExtended.ProjectileCE` instances through a soft reflection path without hard-linking Combat Extended.
