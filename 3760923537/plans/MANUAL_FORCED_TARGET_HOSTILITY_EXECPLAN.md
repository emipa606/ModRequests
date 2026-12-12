# Manual Forced-Target Hostility Alignment

## Purpose / Big Picture

Align modular-shuttle manual forced targeting with RimWorld's original turret behavior. A player-
selected forced target may be non-hostile, while automatic target acquisition must continue to
select hostile threats only. The change must retain the existing ballistic and availability checks
and must not add work to ordinary automatic target scans.

## Scope

- Separate forced-target hostility policy from automatic-target hostility policy in the focused
  weapon target validator.
- Route the shared engagement evaluator through the matching validation entry point.
- Preserve the current-target recheck used by the Celestial sustained-laser backend.
- Build and run repository content/diff validation.

## Non-Goals

- Do not change automatic target candidate enumeration, scoring, scan cadence, or shared caches.
- Do not allow dead/downed/unspawned/off-map targets, items, or unsupported location targets.
- Do not bypass range, minimum range, line of sight, roof, or Verb hit validation.
- Do not change faction goodwill or hostile-response consequences caused by attacking a neutral.
- Do not add a superclass, runtime state field, Harmony patch, or third-party API.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`
- RimWorld 1.6 `Building_TurretGun.OrderAttack`, `TryFindNewTarget`, and `IsValidTarget`
  inspected from the installed `Assembly-CSharp.dll`.

## Architecture Constraints

- Durable forced-target state remains owned by `ShuttleWeaponRuntimeState`.
- UI continues to select a target and dispatch commands; it does not mutate runtime state.
- Forced and automatic decisions remain inside the weapon engagement/validation services.
- Backend-specific firing remains downstream of the shared validation result.

## Touched Files

- `Source/Runtime/Modules/Weapon/ShuttleWeaponTargetValidator.cs`: expose focused forced and
  automatic validation paths while sharing non-hostility checks.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponEngagementEvaluator.cs`: call the correct validator
  path for player-forced versus automatic engagement.
- `plans/MANUAL_FORCED_TARGET_HOSTILITY_EXECPLAN.md`: execution and verification record.

## Migration / Save-Load Risk

No save/load risk. No Scribe labels, persisted fields, runtime buckets, Def names, holder records,
or migration behavior change.

## Implementation Plan / Milestones

### Milestone 1: Characterize original and current behavior

- Action: Compare original turret manual ordering and automatic target acquisition with the shuttle
  targeter, command, engagement, and backend revalidation paths.
- Verification: Record the exact split in Surprises & Discoveries.

### Milestone 2: Separate hostility policy

- Action: Add focused forced/automatic validator entry points backed by one private validation
  implementation. Only the automatic entry requires hostility.
- Verification: Static call-site audit confirms `EvaluateForcedTarget` and
  `EvaluateAutomaticTarget` use different entry points, while current-target revalidation can infer
  whether the target is the stored forced target.

### Milestone 3: Validate

- Action: Run Release build, content validation, and diff hygiene.
- Verification: Commands below pass; live faction-consequence behavior remains a manual game test.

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

Not required for holder/cargo/launch safety; no holder, cargo, or launch behavior changed.

- Force one Native weapon to attack a live neutral pawn and a neutral building; both should be
  accepted when otherwise ballistically valid.
- Force one CE weapon to the same target types; acceptance and firing should match the Native path.
- Force the Celestial sustained laser to a live neutral target; warmup/burst-start revalidation must
  not clear the target merely because it is neutral.
- Confirm a dead, downed, despawned, fogged, out-of-range, minimum-range, line-of-sight-blocked, or
  thick-roof-blocked target remains rejected as applicable.
- Clear forced target and confirm automatic fire still selects hostile targets only.
- Attack a neutral faction target and confirm RimWorld applies its normal goodwill/hostility
  consequences.

## Progress

- [x] Milestone 1: Original/current behavior characterized.
- [x] Milestone 2: Hostility policy separated.
- [x] Milestone 3: Automated validation complete.

## Surprises & Discoveries

- RimWorld's `Building_TurretGun.OrderAttack` does not call its automatic `IsValidTarget` predicate.
  It checks target validity and min/max range, stores `forcedTarget`, and starts the firing cycle.
- RimWorld's hostility-sensitive `IsValidTarget` is passed to `AttackTargetFinder` only from
  `TryFindNewTarget`, so hostility is an automatic-acquisition rule rather than a manual-order rule.
- Both shuttle UI targeters already use `TargetingParameters.ForAttackAny`; the rejection occurs
  later because `ShuttleWeaponTargetValidator.EvaluateTargetNow` currently requires hostility for
  both engagement modes.
- The Celestial sustained-laser burst starter directly revalidates the current target. Its existing
  call includes `ShuttleWeaponRuntimeState`, so the validator can distinguish the stored forced
  target without adding a backend-specific exception or changing the backend composition.

## Decision Log

- 2026-08-25: Preserve all current non-hostility validation and relax only faction hostility for a
  stored player-forced target. Reason: this matches the requested original-game behavior without
  widening automatic fire or bypassing ballistic safety checks.
- 2026-08-25: Keep one focused validator class with explicit forced/automatic entry points rather
  than introducing a new hierarchy or backend-specific exception. Reason: every backend already
  uses the shared engagement evaluator, and current-target revalidation has the runtime state needed
  to identify a forced target.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed; all four assemblies built with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed; 177 XML
  files, 205 texture references, 3522 matching English/Chinese keys, 22 required runtime assets,
  and all source-contract checks completed with 0 failures.
- `git diff --check`: passed with the dirty worktree's existing LF-to-CRLF conversion warnings only.
- In-game manual forced-target and faction-consequence tests remain required because the command-line
  environment cannot run a live RimWorld map.

## Outcome / Handoff

- Current state: forced and automatic engagement now use explicit shared validator entry points.
  Forced targets skip only the hostility requirement; automatic targets retain it.
- Unchanged behavior: dead/downed/off-map/fogged/unsupported targets and all ballistic failures remain
  rejected. Candidate enumeration, scoring, caching, scan cadence, runtime state, UI command routing,
  and save data are unchanged.
- Verification: Release build, content validation, and diff hygiene passed. Live Native/CE/Celestial
  target selection and normal RimWorld faction consequences remain the manual handoff.
