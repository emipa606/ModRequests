# Shuttle Critical Damage

## Purpose / Big Picture

Make the modular shuttle harder to lose to ordinary map damage: the host building has 3000 HP, hull plating contributes four times its previous HP bonus, and lethal damage converts the shuttle into a repairable critical-damage state instead of destroying it.

## Scope

- Raise the live shuttle host building `MaxHitPoints` to 3000.
- Raise the baseline modular hull HP to 3000 for consistency with the live host.
- Raise the hull plating module HP bonus from 2500 to 10000.
- Add a small policy class for critical damage thresholding and interaction gating.
- Prevent normal non-dev/god gizmos from opening while the shuttle is at or below the critical HP threshold.
- Keep repair handled by vanilla building repair and existing hull repair systems.

## Non-Goals

- Do not change cargo, holder transfer, launch handoff, rollback, arrival, or world object payload logic.
- Do not add new persisted runtime state or Scribe labels.
- Do not move command ownership or UI write paths out of existing controller/command boundaries.
- Do not turn `Building_ModularShuttle` or `CompModularShuttleCore` into broad damage policy owners.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- RimWorld source reference under `_ModDevReference/.../Assembly.CSharp/Assembly-CSharp`

## Architecture Constraints

- `ShuttleProfile` remains rebuildable derived data; only Def tuning changes affect profile output.
- No runtime truth is added to profile.
- UI opening still routes through building/core comp seams; UI commands are not bypassed.
- Launch/cargo/holder transfer paths are not changed.

## Touched Files

- `Defs/Buildings/Buildings_ShuttleCore.xml`: host building HP.
- `Defs/ModularShuttle/Assembly/Assembly_ProfileTuning.xml`: base profile hull HP.
- `Defs/ModularShuttle/Modules/Modules_HullArmor.xml`: hull plating HP bonus.
- `Source/Core/ShuttleCriticalDamagePolicy.cs`: threshold and interaction policy.
- `Source/Core/Building_ModularShuttle.cs`: damage floor, kill conversion, gizmo gate, inspect text.
- `Source/Core/CompModularShuttleCore.cs`: control UI opening guard and close existing control dialog on critical damage.
- `Source/Comps/CompModularShuttle.cs`: suppress shuttle-owned medical float menu interactions while critically damaged.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: critical damage strings.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: critical damage strings.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, holder records, cargo records, launch payloads, world object data, or runtime buckets are changed. This is test-stage work, so no old-save HP migration is maintained.

## Implementation Plan / Milestones

### Milestone 1

- Action: Update Def HP values.
- Verification: XML content validation and build.

### Milestone 2

- Action: Add critical damage policy and wire it into building damage/gizmo behavior.
- Verification: build and review diff.

### Milestone 3

- Action: Guard control UI opening and close open control dialog when the host becomes critically damaged.
- Verification: build.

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

No holder/cargo/launch transfer behavior is changed. Destruction behavior is touched, so manual smoke test should cover: damage shuttle below 20% HP, verify it remains spawned, verify ordinary gizmos are hidden, verify vanilla repair can raise HP above the threshold, verify launch/cargo behavior remains unchanged after repair.

## Progress

- [x] Plan created.
- [x] Def HP values updated.
- [x] Critical damage policy wired.
- [x] Old-save host HP scaling removed per test-stage scope.
- [x] Shuttle-owned non-repair float menu interactions suppressed while critically damaged.
- [x] Validation run.

## Surprises & Discoveries

- RimWorld `DamageWorker.Apply` sets `HitPoints` to zero and then calls virtual `Kill`; converting `Kill` is the narrowest damage-destruction interception point.
- Test-stage scope means old 600/600 saved shuttles do not need proportional HP reconciliation.

## Decision Log

- Use a critical HP floor at 20% of `MaxHitPoints` and treat `<= 20%` as critically damaged. This avoids destruction loops while keeping the object repairable by vanilla repair.
- Do not override all `Destroy` modes, because launch/deconstruction/vanish paths may legitimately remove the host and are outside this task.
- Do not store host HP migration metadata during test-stage iteration.
- Suppress shuttle-owned float menu interactions during critical damage, but leave vanilla repair work untouched.
- Clear existing deconstruct/uninstall designations when the shuttle enters critical damage, so a previously queued player removal job cannot destroy it while the console is offline.

## Outcome / Handoff

- Current state: implemented.
- Verification: `git diff --check`, `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`, and `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` all passed.
- Next step: in-game smoke test damage below 20%, confirm ordinary gizmos disappear, confirm vanilla repair restores interaction above 20%.
