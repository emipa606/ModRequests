# Native Point Defense And Powered Surface-Shield Regeneration

This ExecPlan is a living document. Keep `Progress`, `Decision Log`, `Verification`, and `Outcome` current while the work proceeds.

This plan follows `PLANS.md`, the repository architecture documents, and Milestone 8 of `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`.

## Purpose / Big Picture

Add real projectile interception to the shuttle's 6 mm and 40 mm weapon modules while keeping ordinary hostile-Thing targeting separate. The useful parts of CeleTech Arsenal's implementation are the incoming-projectile time-to-impact ordering and bounded duplicate assignment. Its map-global Harmony registry, radar/building coupling, DefName loops, and area-wide random projectile destruction are deliberately not copied.

Change the custom surface shield so any enabled module with a powered internal bus begins regenerating immediately, including after a hit or shield break. Recharge still consumes the shuttle's stored energy through the existing runtime context. The shield remains offline at zero HP until regeneration supplies HP; no separate post-hit or broken downtime gate remains.

The result must preserve the repository's AssemblyState/Profile/RuntimeState boundaries, keep Combat Extended types in the CE assembly, avoid holder/cargo/launch changes, and add only narrow collaborators rather than a manager or superclass.

## Scope

In scope:

- A typed projectile-threat adapter seam in the main assembly.
- A vanilla `Verse.Projectile` threat adapter and a CE `ProjectileCE` adapter registered by the CE bootstrap.
- Per-shuttle, transient assignment leases limiting duplicate point-defense targeting.
- Projectile ETA/range/line-of-sight evaluation kept separate from ordinary hostile target validation.
- Homing, target-specific interception projectiles for the native 6 mm and 40 mm ammunition.
- CE-compatible target-specific interception projectiles in the CE assembly.
- Def-authored interception eligibility, incoming-speed/filter, assignment-cap, and interception probability tuning.
- Immediate powered surface-shield regeneration using existing stored-energy costs and runtime HP state.
- Build, content validation, static hardcoding review, and a manual test matrix.

Out of scope:

- Copying CeleTech Arsenal's `MapComponent`, Harmony projectile-launch patch, radar/SAM building registry, or map-wide target ownership.
- Area scans that destroy arbitrary projectiles around an interceptor impact.
- Main-assembly references to Combat Extended or CeleTech Arsenal types.
- A shared weapon/shield backend, a new central manager, or expansion of `ShuttleController`.
- UI layout changes, cargo/holder/launch changes, save-format changes, or new persisted point-defense state.
- Rebalancing ordinary anti-pawn/anti-building targeting outside point-defense mode.

## Architecture Boundaries

- Static interception tuning belongs to `ShuttleWeaponModuleDef` and projectile `DefModExtension` data.
- Incoming-projectile snapshots and assignment leases are transient runtime observations; they are not added to `ShuttleProfile` and are not serialized.
- Each threat adapter only translates one projectile family into the main assembly's neutral threat snapshot.
- The adapter registry stores adapter definitions only. It owns no map, shuttle, target, or assignment state.
- The per-shuttle assignment component owns only short-lived assignment leases. It does not enumerate threats, choose targets, fire weapons, or mutate weapon runtime state.
- The point-defense selector enumerates and ranks projectile threats; the point-defense evaluator validates one already-selected projectile threat.
- Ordinary target selection and hostility validation remain unchanged for non-point-defense modes.
- The surface-shield runtime system remains the sole recharge owner and continues to use `TryConsumeStoredEnergyWd`.

## Progress

- [x] (2026-08-09) Re-read repository architecture, validation rules, readiness gate, weapon rebuild Milestone 8, current native/CE firing composition, and current surface-shield runtime flow.
- [x] (2026-08-09) Audited CeleTech Arsenal point defense: retained ETA ordering, homing, and bounded assignment concepts; rejected its global launch registration, map/building coupling, hardcoded speed/radius/probability, and area-wide Def loops.
- [x] (2026-08-09) Confirmed the current surface shield is blocked by `RechargeBlockedUntilTick` and `BrokenUntilTick`; these are the two runtime gates to retire without changing saved HP ownership.
- [x] (2026-08-09) Implemented neutral projectile threats, vanilla adapter, transient per-shuttle assignment leases, evaluator, and selector. Projectile enumeration runs only on the existing scheduled target scan.
- [x] (2026-08-09) Added native and typed CE target-specific interception projectiles. Interception chance, radius, homing acceleration, incoming speed, protected radius, assignment cap, and lease duration are XML/Def-authored.
- [x] (2026-08-09) Switched surface-shield recharge/status/absorption to immediate powered regeneration semantics. Legacy saved timer fields remain readable and reconcile to zero.
- [x] (2026-08-09) Updated project files and content definitions. The read model and command layer expose point-defense mode only for modules declaring projectile interception support.
- [x] (2026-08-09) Ran diff hygiene, main/CE Release builds, content validation, focused hardcoding/type-leak searches, and a new-class size review. Manual in-game verification remains pending.

## Implementation Plan

### Milestone 1: Threat Translation And Per-Shuttle Assignment

Add a small neutral threat snapshot and adapter interface in the main weapon runtime. Register a vanilla adapter by default. The registry tries adapters in registration order and has no live state. Add a focused comp to the shuttle host Def; it tracks module-to-projectile leases with a short expiry and lazily removes destroyed/expired entries. Assignment count is checked before target selection and never exceeds the Def-authored cap.

Acceptance: there is no `MapComponent`, Harmony launch patch, global target dictionary, CE type in main source, or serialized assignment state.

### Milestone 2: Projectile-Domain Evaluation And Selection

Add a point-defense evaluator that checks authored interception support, automatic fire-control availability, neutral threat validity, point-defense radius, weapon ballistic reach/LOS, incoming ETA, and estimated outgoing warmup plus flight time. Add a selector that enumerates the map projectile group only on the existing scheduled target scan, ranks eligible threats by current assignments then ETA, and claims one lease. Route point-defense mode through these collaborators; leave ordinary hostile-Thing selection untouched.

Acceptance: point-defense mode acquires incoming projectiles rather than pawns/buildings, prefers unassigned/earlier threats, and rejects threats the weapon cannot reach before impact.

### Milestone 3: Target-Specific Interception Projectiles

Add one narrow native projectile class that homes toward an assigned projectile and, on impact, rolls probability from a projectile Def extension against only that target. Ordinary targets continue through the base bullet impact path. Add the equivalent CE projectile class in the CE assembly and a CE threat adapter using typed CE APIs. Configure the 6 mm and 40 mm native/CE projectile Defs to use these classes and explicit probabilities/effects.

Acceptance: successful interception destroys only the assigned incoming projectile; a miss does not destroy nearby unrelated projectiles; both native and CE builds compile without cross-assembly type leakage.

### Milestone 4: Powered Surface-Shield Regeneration

Remove recharge checks against the legacy post-hit and broken-until timestamps. Damage recording may retain the old saved fields for compatibility, but runtime reconciliation clears obsolete gates and new hits no longer extend them. Shield status derives `Broken` from zero HP rather than a timer. An enabled, internally powered shield with available stored energy recharges on its existing authored interval immediately after damage or break. At zero HP it remains unable to absorb until the first successful recharge restores HP.

Acceptance: continuous incoming damage does not reset recharge; powered zero-HP shields begin recovering; disabled/unpowered/no-energy shields do not recover; recharge still pays the authored Wd cost.

### Milestone 5: Verification And Handoff

Run whitespace validation, both main and CE Release builds as applicable, content validation, and searches for new DefName branching, hardcoded interception constants, CE type leakage, or oversized new classes. Update the parent weapon plan's Milestone 8 record and this plan's living sections.

## Concrete Steps

From the repository root:

1. Inspect all touched source and XML files immediately before patching so unrelated dirty-worktree changes are preserved.
2. Add focused main-assembly threat, assignment, selector/evaluator, and projectile files; add explicit `.csproj` compile entries.
3. Add focused CE adapter/projectile files and explicit CE project compile entries.
4. Author point-defense fields on the 6 mm/40 mm weapon and projectile Defs; add the assignment comp to the shuttle host Def.
5. Patch the surface-shield runtime system/state/service to retire timer gates while preserving save compatibility.
6. Run:

       git diff --check
       dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
       dotnet build Source\Compatibility\CombatExtended\Production\CT_Shuttle_WeaponCE.csproj -p:Configuration=Release -p:Platform=AnyCPU
       powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1

7. Review the final diff and search for `DefName`, `CombatExtended`, `MapComponent`, broad static ownership, and numeric interception constants in the new main runtime code.

## Validation Matrix

Automated:

- Main Release build succeeds and updates the runtime DLL.
- CE production Release build succeeds against the configured CE references.
- Content validation succeeds with no duplicate defs or missing runtime files.
- `git diff --check` succeeds.

Manual native:

- With fire-control point-defense mode, 6 mm and 40 mm acquire explosive/overhead incoming vanilla projectiles and do not automatically shoot pawns/buildings.
- Threats outside point-defense radius, outside ballistic range/LOS, too fast to intercept, or flying away are rejected.
- Multiple mounts prefer different threats; no threat receives more than the authored assignment cap.
- Interceptor rounds visually home; a successful hit removes only the assigned threat; a miss leaves it alive.
- Forced ordinary targets and non-point-defense modes retain their previous behavior.
- Save/load while tracking or firing does not corrupt weapon runtime state; transient assignments rebuild naturally.

Manual CE:

- With CE enabled, the CE backend recognizes `ProjectileCE` threats without loading CE types into the main assembly.
- 6 mm and 40 mm CE projectiles can intercept their assigned CE threat, and normal CE weapon firing/reload remains functional.
- With CE absent, the main mod loads and native point defense still works.

Manual surface shield:

- Damage followed by continued incoming fire does not pause recharge while internal power and stored energy are available.
- Breaking to zero HP starts recharge at the next authored interval; absorption resumes only after HP becomes positive.
- Disabling the module or losing internal-bus power stops recharge.
- Empty stored energy reports the existing no-energy stall and does not grant free HP.
- Save/load at full, damaged, zero HP, unpowered, and no-energy states preserves HP and resumes the new policy safely.

## Idempotence And Recovery

New point-defense assignment data is transient, so interruption or load requires no migration or cleanup. Adapter registration must be idempotent. Existing surface-shield save fields remain readable; reconciliation clears their obsolete blocking effect without rewriting other state. If a build fails, patch the focused file or project include in place; do not reset the dirty worktree.

## Decision Log

- Decision: Implement point defense without requiring CE; CE contributes a typed adapter and projectile subclass only when its assembly is loaded.
  Rationale: vanilla projectile defense is a product capability, while CE is an optional backend.
  Date: 2026-08-09

- Decision: Preserve CeleTech Arsenal's ETA ordering, homing concept, and maximum-two assignment behavior, but express the cap and filters in Def data.
  Rationale: these are useful tactical policies; their original global state and hardcoded implementation are not architectural dependencies.
  Date: 2026-08-09

- Decision: Do not copy CeleTech Arsenal's radius-5 scan over every cached projectile Def or its 75% single-shot SAM probability.
  Rationale: that code can destroy unrelated projectiles, scales poorly, and the probability is not transferable to 8/12-round bursts. Each outbound round will evaluate only its assigned target using an authored probability.
  Date: 2026-08-09

- Decision: Point-defense assignment ownership is per shuttle and transient.
  Rationale: it prevents map-global coupling and duplicate overkill while matching the lifetime of the weapon-target relationship; persistence would create stale references after load.
  Date: 2026-08-09

- Decision: Powered surface-shield regeneration removes both post-hit and broken-timer gates but keeps stored-energy consumption and the existing recharge interval.
  Rationale: this matches the requested CeleTech Arsenal-style behavior without importing its fixed external power-comp implementation or abandoning the shuttle's internal power model.
  Date: 2026-08-09

- Decision: Author per-round interception chance as `0.12` for the 12-round 6 mm burst and `0.20` for the 8-round 40 mm burst rather than copying CeleTech Arsenal's `0.75` single-interceptor-shot value.
  Rationale: the resulting nominal per-burst success chances are approximately 78% and 83%; copying 75% per round would make either burst effectively certain and erase the requested probabilistic behavior.
  Date: 2026-08-09

- Decision: Keep the existing point-defense mode explicit rather than silently changing every weapon's default mode. Only modules with `canInterceptProjectiles` advertise and accept that mode.
  Rationale: the existing UI/command contract already separates Auto Defense and Point Defense; capability declaration prevents unsupported weapons such as the particle lance from entering a mode they cannot execute.
  Date: 2026-08-09

## Verification

- `git diff --check`: passed; only repository-wide line-ending conversion warnings were emitted.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors. It built the main, integrations, CE, and particle-lance assemblies.
- `dotnet build Source\Compatibility\CombatExtended\Production\CT_Shuttle_WeaponCE.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed with 0 failures; 177 XML files, 397 concrete Def identities, 205 texture references, 3475 English keys, 3475 Chinese Simplified keys, and 22 required runtime assets were validated.
- Focused source search found no DefName branching, CE reference in the main point-defense runtime, Harmony patch, map component, or numeric interception balance constant in the new main C# logic.
- New focused class sizes: evaluator 249 lines; assignment comp 160; CE projectile 119; selector 114; native projectile 95; all other new collaborators 76 lines or fewer. No new superclass/manager or multi-domain class was introduced.
- Manual native/CE interception, shield-under-fire, and save/load checks remain pending in RimWorld.

## Outcome

Implementation and automated validation are complete. The remaining acceptance work is the manual native/CE and powered-shield matrix listed above; no release package was requested by this task.
