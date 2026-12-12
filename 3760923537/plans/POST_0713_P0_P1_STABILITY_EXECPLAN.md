# Post-0713 P0/P1 Shuttle Stability ExecPlan

## Purpose / Big Picture

Fix the highest-priority loss and launch defects reported after the 7.13
update without expanding existing coordinator classes into superclasses. The
player-visible outcome is that destroying an occupied shuttle cannot orphan its
contents, third-party arrival actions cannot silently leave a modular shuttle
inside a discarded travelling transporter, signal-gated Odyssey destinations
have an explicit typed capability, and the shuttle loading dialog can select
expected prisoners and corpses without unrelated pawns autonomously entering
the shuttle during manifest loading.

## Scope

- P0: recover all directly or indirectly held shuttle things before on-map
  deconstruction or kill-finalize destruction.
- P0: wrap newly launched and already in-flight modular shuttle arrival actions
  with a postcondition guard that recovers any unconsumed transporter payload.
- P1: derive secure-signal access from the advanced navigation computer and use
  one policy in map launch targeting, final launch validation, and caravan
  relaunch validation.
- P1: augment vanilla shuttle load candidates with eligible colony prisoners
  and reachable corpses.
- P1: reject autonomous Habitat/Recreation/Mech Charger admission while the
  vanilla transporter is loading or staged for launch.
- Preserve the existing queue-cancellation and manual-unload cleanup paths.

## Non-Goals

- Reimplement SRTS Expanded, SOS2, or any third-party arrival action.
- Make every unknown third-party world object directly visitable.
- Add a global setting for permanently disabling autonomous Habitat or Mech
  Charger use.
- Redesign the cargo backend, holder launch manifest, skyfaller transaction, or
  arrival-map generation architecture.
- Address UI performance, optimizer-mod compatibility, or unrelated reports.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- RimWorld reference implementations of `ThingWithComps.Destroy`,
  `CompTransporter.PostDeSpawn`, `TravellingTransporters.DoArrivalAction`,
  `TransportersArrivalAction_FormCaravan`, and
  `TransportersArrivalActionUtility.DropShuttle` under the user-provided
  `_ModDevReference` tree.

## Architecture Constraints

- `AssemblyState` remains installed/configuration truth; no live values are
  added there for this work.
- secure-signal access is derived in `ShuttleProfile.Command` and is never
  persisted.
- cargo remains owned by `CompTransporter` behind the cargo backend.
- destruction recovery may drain holder contents only immediately before the
  host is irreversibly destroyed, and must abort destruction if any directly or
  indirectly held thing remains.
- launch `DestroyMode.Vanish` is excluded from destruction recovery so the
  existing launch handoff remains the transaction owner.
- arrival recovery runs only after an arrival action returns or throws and only
  consumes payload still present in `ActiveTransporterInfo`.
- UI continues to submit intent through commands/backends; no UI writes holder
  or cargo state directly.

## Class Plan / Responsibilities

- `ShuttleDestructionRecoveryService`: enumerate shuttle holder roots,
  drop their contents to the current map, verify the postcondition, and return a
  failure reason. It does not decide when destruction is allowed.
- `Building_ModularShuttle.Destroy`: a thin mode gate which invokes the
  destruction recovery service for deconstruct/kill-finalize and delegates to
  vanilla destruction only after successful recovery.
- `ModularShuttleSafeArrivalAction`: serializable decorator that delegates
  validity/long-event behavior to the selected arrival action and enforces the
  payload-consumed postcondition.
- `ModularShuttleArrivalRecoveryService`: recover unresolved payload into a
  player caravan created by the inner action, otherwise land it on a destination
  map or use vanilla caravan formation where legal.
- `ShuttleLoadCandidateProvider`: merge vanilla candidates with explicitly
  eligible prisoners and reachable corpses, with stable de-duplication.
- `ShuttleTransporterLordLifecycle`: remove the Lord associated with the old
  transporter group before vanilla assigns a new manifest group ID.
- `ShuttleAutonomousOccupancyPolicy`: read-only check for an active/staged
  transporter manifest; Habitat and Mech Charger candidate searches call it.
- `ShuttleSignalJammerAccessPolicy`: one read-only policy over destination and
  typed command profile capability.

No new class owns more than one of recovery coordination, arrival decoration,
load-candidate discovery, autonomous admission policy, or signal access policy.

## Touched Files

- `plans/POST_0713_P0_P1_STABILITY_EXECPLAN.md`
- `Source/Core/Building_ModularShuttle.cs`
- `Source/Utilities/ShuttleDestructionRecoveryService.cs`
- `Source/World/ModularShuttleSafeArrivalAction.cs`
- `Source/World/ModularShuttleArrivalRecoveryService.cs`
- `Source/World/DefaultShuttleSkyfallerFactory.cs`
- `Source/World/ModularShuttleLeaving.cs`
- `Source/World/ModularShuttleArrivalActionMigrationComponent.cs`
- `Source/Launch/Caravan/ModularShuttleCaravanLaunchService.cs`
- `Source/Cargo/ShuttleLoadCandidateProvider.cs`
- `Source/Cargo/ShuttleTransporterLordLifecycle.cs`
- `Source/Cargo/CargoTransferFilter.cs`
- `Source/AI/ShuttleAutonomousOccupancyPolicy.cs`
- Habitat and Mech Charger read-only candidate utilities.
- navigation module/profile accumulator/profile finalizer and launch validators.
- module XML and English/Chinese descriptions.
- `Source/CMC_Shuttle_Extension.csproj`

## Migration / Save-Load Risk

- No persisted assembly or runtime schema changes are planned.
- `CommandProfile.ProvidesSecureSignalLink` is derived and not saved.
- `providesSecureSignalLink` is a def field and requires no save migration.
- `ModularShuttleSafeArrivalAction` is deep-scribed. The migration component
  wraps existing modular shuttle flights after load, so old in-flight saves gain
  the guard without rewriting their payload.
- Destruction recovery runs before vanilla destruction and does not alter saves
  that are not being destroyed.

## Implementation Plan / Milestones

### Milestone 1: Planning and reference audit

- Confirm vanilla destruction and travelling-transporter discard behavior.
- Record class boundaries and failure postconditions.

### Milestone 2: P0 destruction recovery

- Add the holder enumerator/drop service.
- Add the thin destruction mode gate.
- Fail closed if any held thing remains.

### Milestone 3: P0 arrival recovery

- Add the serializable safe arrival decorator and recovery service.
- Apply it after holder-transfer preflight at the final skyfaller/world-object
  handoff.
- Migrate already in-flight modular shuttle actions on load.

### Milestone 4: P1 secure-signal capability

- Add a typed derived command capability supplied by the advanced navigation
  computer.
- Route all three signal-gated destination checks through one policy.

### Milestone 5: P1 loading behavior

- Add explicit prisoner/corpse candidate augmentation.
- Gate autonomous Habitat/Recreation/Mech Charger use while loading is active.
- Preserve selected-pawn-only vanilla lord creation and existing unload cleanup.

### Milestone 6: Verification and handoff

- Build Release, run content validation, and run diff hygiene checks.
- Review state/holder/launch boundaries and update this plan.

## Verification Commands

```powershell
git diff --check
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
rg "ProvidesSecureSignalLink|ShuttleSignalJammerAccessPolicy" Source Defs
rg "ModularShuttleSafeArrivalAction|ShuttleDestructionRecoveryService" Source
rg "ShuttleLoadCandidateProvider|ShuttleAutonomousOccupancyPolicy" Source
```

## Manual Test Matrix

- Deconstruct an empty shuttle: normal deconstruction and refunds.
- Deconstruct with ordinary transporter pawns/items: all appear near the shuttle.
- Deconstruct with Habitat sleep/dining/joy occupants, Medical Bay patients,
  procedure doctors, Prison Cell prisoners, Mech Charger occupants, and an
  emergency-recovery entry: all become accessible; no held thing remains.
- Attempt destruction when no placement cell is available: destruction aborts
  and the shuttle retains unresolved contents.
- Normal map-to-map landing: shuttle and occupants arrive once.
- Vanilla form-caravan arrival: shuttle, pawns, and cargo are in the caravan.
- Third-party arrival that consumes pawns but leaves the shuttle: the guard adds
  remaining payload to the resulting player caravan.
- Arrival action throws or returns without consuming payload at a mapped site:
  the shuttle is landed on the target map.
- Save/load while travelling: arrival wrapper remains valid.
- Without advanced navigation, a signal-gated destination remains rejected.
- With advanced navigation, the same destination passes only the signal gate;
  ordinary range, energy, crew, cargo, roof, and path gates still apply.
- A secure colony prisoner appears in passenger loading; a spawned colony
  prisoner whose secure flag is unavailable through compatibility still appears
  if otherwise eligible.
- Reachable, non-forbidden corpses appear in cargo loading; unreachable or
  forbidden corpses do not.
- Start a cargo-only load with no pawn selected: unrelated colonists do not enter
  Habitat/Recreation and colony mechs do not start shuttle charging.
- Select one colonist, let them board, unload them before loading completes: the
  pending queue/job/lord does not send them back.

## Progress

- [x] Milestone 1: Planning and reference audit.
- [x] Milestone 2: P0 destruction recovery.
- [x] Milestone 3: P0 arrival recovery.
- [x] Milestone 4: P1 secure-signal capability.
- [x] Milestone 5: P1 loading behavior.
- [x] Milestone 6: Automated verification and handoff; manual game tests remain.

## Surprises & Discoveries

- Vanilla `CompTransporter.PostDeSpawn` already drops its ordinary inner
  container. The inaccessible-pawn risk is in the shuttle's additional holders
  and recovery/staging roots, whose current ejection happens after the parent is
  destroyed.
- Vanilla `TravellingTransporters.DoArrivalAction` clears its transporter list
  and destroys the world object even when an arrival action throws or returns
  with payload still in `ActiveTransporterInfo`; this directly explains silent
  disappearance under partial third-party arrival actions.
- Vanilla shuttle passenger discovery includes secure colony prisoners, but
  compatibility can leave the `PrisonerIsSecure` flag false. Corpse candidates
  are excluded earlier by vanilla colony-item discovery.
- The codebase already removes manually unloaded pawns from `leftToLoad`, stops
  transporter-entry jobs, and releases restrictive lords. The remaining
  unselected entry path is autonomous Habitat/Recreation/Mech Charger use.
- Starting a new manifest after an earlier transporter group completed could
  replace `groupID` before removing the old loading Lord. Vanilla then cannot
  find that Lord by the new group ID, allowing stale pawns to retain enter-shuttle
  duties. The new Lord lifecycle helper resets it before `InitiateLoading`.

## Decision Log

- 2026-07-19: use a pre-destruction postcondition and fail closed instead of
  relying only on per-holder `PostDestroy` callbacks.
- 2026-07-19: wrap arrival actions at the final world handoff, after holder
  transfer preflight, so existing arrival-type validators continue to inspect
  the original action.
- 2026-07-19: extend the existing advanced navigation computer with secure
  signal capability rather than introducing a second module during a stability
  round. This keeps the feature typed and matches the module's remote-flight role.
- 2026-07-19: augment vanilla load candidates instead of replacing vanilla
  sendability rules wholesale.
- 2026-07-19: block autonomous interior admission only while the manifest still
  has pending entries. A completed cargo load does not permanently disable
  Habitat/Recreation/Mech Charger use.
- 2026-07-19: describe the signal gate to players as a signal blockade defeated
  by the advanced navigation computer's electronic countermeasures. Keep the
  internal typed capability name unchanged; player-facing errors should state
  the remedy instead of asking for an unexplained "signal jammer."

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed with 0 warnings and 0 errors. The build refreshed
  `Assemblies/CeleTech_Shuttle.dll`.
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  parsed 167 XML files, validated 383 concrete def identities, checked 193
  texture references, found 0 failures, and confirmed English/Chinese keyed
  counts remain aligned at 2996 each.
- PASS: `git diff --check`; only the repository's existing LF-to-CRLF checkout
  notices were emitted.
- PASS: all seven newly added focused classes have explicit old-style compile
  includes in `Source/CMC_Shuttle_Extension.csproj`.
- PASS: after the player-facing wording pass, Release build and content
  validation were rerun successfully; the English/Chinese keyed counts remain
  aligned at 2996 each, and the superseded recovery/signal phrases are absent.
- NOT RUN: the manual in-game matrix above. This environment cannot launch and
  interact with a RimWorld save, so SRTS/space-site behavior and pawn AI timing
  still require an instrumented game session.

## Outcome / Handoff

P0 and P1 implementation is complete for handoff. The patch adds fail-closed
destruction recovery, a serializable partial-arrival recovery guard, a typed
advanced-navigation secure-signal capability, corpse/prisoner load candidate
augmentation, old transporter-Lord cleanup, and pending-manifest autonomous
occupancy suppression. Automated build/content/diff validation passes. The
remaining work is the documented manual RimWorld regression matrix; no release
package or commit was created in this task.
