# Caravan-Held Shuttle Relaunch Gizmo Cache Fix

## Purpose / Big Picture

After a modular shuttle completes a vanilla form-caravan arrival or a supported
The Tale of Milira caravan-world-object arrival, RimWorld correctly places the
shuttle in the new caravan's inventory. The caravan then correctly follows
vanilla shuttle behavior and cannot path-move, but the modular shuttle relaunch
gizmo may be missing.

The likely root cause is the same-tick negative lookup cache in
`ModularShuttleCaravanUtility`. `CaravanMaker.MakeCaravan` creates the caravan
before the shuttle is transferred into its inventory. If a caravan query caches
"no modular shuttle" during that interval, the later inventory transfer does
not invalidate the cache. When arrival leaves the game paused, `TicksGame` does
not advance, so the stale negative result can continue suppressing the relaunch
gizmo even though the shuttle is visibly present in inventory.

The intended outcome is that both vanilla and Milira arrival paths immediately
recognize the inventory-held modular shuttle and show the existing relaunch
gizmo without requiring the player to unpause or wait for another game tick.

## Scope

- Invalidate the modular-shuttle caravan lookup cache after vanilla
  `TransportersArrivalAction_FormCaravan` finishes moving its shuttle and
  contents into a caravan.
- Invalidate the same cache immediately after the Milira compatibility arrival
  action transfers the modular shuttle into the caravan, before the third-party
  arrival callback is invoked.
- Clear the caravan-held shuttle cache during new-game/load-game static cache
  cleanup.
- Preserve the existing caravan-held launch gizmo, launch validation, launch
  execution, and original-style movement block.
- Build the Release DLL and run repository content and diff validation.

## Non-Goals

- Do not remove the modular shuttle from caravan inventory.
- Do not allow a caravan carrying a shuttle to path-move.
- Do not exclude the shuttle from ordinary caravan mass calculations for the
  purpose of enabling walking.
- Do not change the Milira supported world-object list, reflected callback,
  quest signals, or world-object destruction behavior.
- Do not redesign the caravan-held launch service, cargo handoff, holder
  transfer, rollback, restore, quarantine, or recovery.
- Do not replace the low-overhead lookup cache with global caravan scanning.
- Do not add a broad Harmony framework, superclass, persistent registry, or
  user-facing hardcoded text.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/SHUTTLE_BUGFIX_ROUND_EXECPLAN.md`
- `plans/MILIRA_STORY_EXPANDED_ARRIVAL_VALIDATION_FIX_EXECPLAN.md`
- `plans/ARRIVAL_RECOVERY_MEDICAL_PRIORITY_TARGET_OPTION_GATE_FIX_EXECPLAN.md`
- RimWorld source reference:
  `RimWorld/Planet/TransportersArrivalAction_FormCaravan.cs`
- RimWorld source reference: `RimWorld/Planet/Caravan.cs`

## Architecture Constraints

- Inventory transfer remains owned by the existing vanilla or compatibility
  arrival action. Cache invalidation must not transfer, duplicate, destroy, or
  recreate any `Thing`.
- Caravan-held launch remains owned by
  `ModularShuttleCaravanLaunchService`.
- The Harmony addition adapts a vanilla lifecycle boundary only; it must not
  become business orchestration.
- The Milira compatibility action must invalidate its read cache immediately
  after its own existing shuttle transfer and before calling
  `Notify_CaravanArrived`.
- Static cache cleanup remains session hygiene and does not become persistent
  game state.
- No UI directly reads transporter internals or writes caravan/shuttle state.

## Touched Files

- `Source/Patches/Caravan_ModularShuttlePatches.cs`: add a narrow postfix for
  vanilla `TransportersArrivalAction_FormCaravan.Arrived` that invalidates the
  modular caravan-shuttle lookup cache.
- `Source/World/ModularShuttleVisitCaravanWorldObjectArrivalAction.cs`:
  invalidate the lookup cache immediately after the existing shuttle-to-caravan
  inventory transfer and before registry/callback use.
- `Source/World/ModularShuttleArrivalActionMigrationComponent.cs`: include the
  caravan-held shuttle lookup cache in existing new/load game cache cleanup.
- `plans/CARAVAN_SHUTTLE_RELAUNCH_GIZMO_CACHE_FIX_EXECPLAN.md`: progress,
  verification, decisions, and handoff.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.

No new C# file is planned, so no project compile include change should be
required.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, XML keys, holder records,
runtime buckets, world objects, or arrival-action data change.

The cache is static and non-persisted. Clearing it during load makes existing
caravans containing a modular shuttle discoverable again without modifying
their inventory or save representation.

## Implementation Plan / Milestones

### Milestone 1: Vanilla form-caravan invalidation

- Target: `Source/Patches/Caravan_ModularShuttlePatches.cs`.
- Add a focused Harmony postfix on
  `TransportersArrivalAction_FormCaravan.Arrived`.
- The postfix only calls
  `ModularShuttleCaravanUtility.ClearCachedHeldModularShuttle()`.
- It may run for non-modular form-caravan arrivals because clearing the single
  transient cache is harmless and avoids inspecting already-consumed
  transporter contents.
- This covers normal empty-tile form-caravan arrival, settlement trade arrival,
  and recovery paths that delegate to vanilla FormCaravan.
- Verification: focused diff and Release build.

### Milestone 2: Milira compatibility invalidation

- Target:
  `Source/World/ModularShuttleVisitCaravanWorldObjectArrivalAction.cs`.
- After `CaravanInventoryUtility.GiveThing(caravan, shuttle)` succeeds, clear
  the modular caravan-shuttle lookup cache.
- Perform the invalidation before the caravan is registered and before
  `TryNotifyCaravanArrived`, so a third-party callback or immediate UI query
  sees the shuttle in the same game tick.
- Do not change pawn collection, remaining-content transfer, registry, message,
  or callback behavior.
- Verification: focused diff and Release build.

### Milestone 3: Session lifecycle hygiene

- Target:
  `Source/World/ModularShuttleArrivalActionMigrationComponent.cs`.
- Add the existing caravan utility cache clear to
  `ClearStaticRuntimeCaches()`.
- Do not add saved state or a new GameComponent.
- Verification: save/load smoke test plus Release build.

### Milestone 4: Validation and handoff

- Run whitespace, Release build, and content validation.
- Review the complete diff for accidental inventory, movement, launch, or
  callback changes.
- Record automated results and the manual original/Milira matrix.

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

Release packaging is not required for this focused internal fix unless a
package or upload is requested.

## Verification

- `git diff --check`: passed. Git reported only the repository's normal
  LF-to-CRLF working-copy warnings; no whitespace errors were found.
- `dotnet build Source\CMC_Shuttle_Extension.csproj
  -p:Configuration=Release -p:Platform=AnyCPU`: passed with 0 warnings and
  0 errors. The build updated `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File
  tools\Test-ShuttleModContent.ps1`: passed with 0 failures. XML parsing, Def
  identities, texture references, English/Chinese localization keys, required
  runtime assets, and Windows/macOS shader bundle metadata passed.
- Release dry-run manifest, package creation, and release-zip validation passed after the user
  requested a packaged build. The manifest contains 372 files; archive contamination
  validation scanned 399 entries, all 19 required runtime entries were present, and the
  release validation completed with 0 failures.
- RimWorld in-game testing remains pending.

## Manual Test Matrix

### Vanilla form-caravan behavior

- Launch a modular shuttle to an empty passable tile using Form Caravan.
- Keep the game paused at arrival.
- Confirm the shuttle appears in caravan inventory.
- Confirm the relaunch gizmo appears immediately without advancing one tick.
- Confirm the caravan still cannot path-move while carrying the shuttle.
- Confirm a normal caravan without a shuttle has no extra relaunch gizmo and
  remains movable subject to ordinary RimWorld rules.

### Vanilla settlement/trade behavior

- Launch to a settlement and complete/close the vanilla trade interaction.
- Keep the game paused when the carrying caravan is selected.
- Confirm the shuttle is not sellable and the relaunch gizmo appears
  immediately.
- Relaunch to a valid map or site and confirm the caravan is consumed only by
  the existing launch path.

### The Tale of Milira behavior

- Launch to a supported Milira caravan-world-object event.
- Confirm the event callback completes the task and applies its expected
  outcome.
- Keep the game paused after arrival.
- Confirm the modular shuttle is in inventory and the relaunch gizmo appears
  immediately.
- Confirm relaunch remains possible when normal energy, controller, cargo, and
  holder readiness conditions pass.

### Save/load and transfer safety

- Save and load while a caravan holds the modular shuttle.
- Confirm the relaunch gizmo is present after load.
- Relaunch with ordinary cargo and passengers.
- If the shuttle contains Habitat, Medical Bay, Mech Charger, or refrigerated
  cargo state, confirm existing validation either safely allows the launch or
  presents the existing blocker.
- After a permitted launch and arrival, confirm no shuttle, pawn, or item is
  duplicated or lost.

## Progress

- [x] Vanilla and modular form-caravan inventory behavior audited.
- [x] Missing-gizmo path traced to the same-tick negative lookup cache.
- [x] Original, settlement/trade, recovery, and Milira insertion paths mapped.
- [x] Milestone 1: vanilla form-caravan cache invalidation implemented.
- [x] Milestone 2: Milira compatibility cache invalidation implemented.
- [x] Milestone 3: new/load game cache cleanup implemented.
- [x] Milestone 4: automated validation completed.
- [ ] In-game manual matrix completed by the user.

## Surprises & Discoveries

- The shuttle being in caravan inventory is correct vanilla behavior.
- Vanilla also deliberately blocks path movement while
  `Caravan.Shuttle != null`; the modular `CantMove` postfix exists because
  vanilla's property only recognizes `Building_PassengerShuttle`.
- The current modular lookup cache is keyed by game tick and caravan hash, but
  not by caravan inventory mutation. A negative lookup performed between
  caravan creation and shuttle insertion can therefore remain stale for the
  rest of a paused tick.
- The existing settlement/trade relaunch design already expects the relaunch
  gizmo and non-moving caravan combination. The missing gizmo violates that
  design; the movement block does not.

## Decision Log

- Preserve vanilla inventory and movement semantics. The fix targets discovery
  invalidation, not caravan mobility.
- Keep the existing same-tick cache for the low-overhead read path and
  invalidate it at the two authoritative insertion boundaries instead of
  removing caching or adding global scans.
- Use a vanilla FormCaravan postfix because original, trade, and recovery
  arrivals can insert the modular shuttle without passing through mod-owned
  code.
- Invalidate directly inside the Milira action because its third-party callback
  can run before a generic post-arrival UI query.
- Include new/load cleanup because the cache is static, non-persisted session
  state and must not retain references or negative results across games.

## Outcome / Handoff

- Current state: implemented. Vanilla FormCaravan completion, Milira
  compatibility shuttle insertion, and new/load game lifecycle cleanup now
  invalidate the caravan-held modular-shuttle lookup cache.
- Expected result: a newly formed, paused caravan immediately discovers the
  modular shuttle already visible in inventory and exposes the existing
  relaunch gizmo without waiting for another game tick.
- Unchanged by design: shuttle inventory representation, caravan movement
  block, mass rules, launch service, Milira callback, save schema, and
  holder/cargo transfer ownership.
- Verification: diff hygiene, Release build, repository content validation, package creation,
  and release-zip validation passed.
- Remaining risk: the original, trade, Milira, and save/load scenarios require
  in-game confirmation. If the gizmo appears but is disabled, its readiness
  reason belongs to the existing energy/controller/cargo/holder validation
  path, not this discovery-cache fix.
- Next step: test a paused Milira arrival first, then the vanilla Form Caravan
  and save/load cases.
