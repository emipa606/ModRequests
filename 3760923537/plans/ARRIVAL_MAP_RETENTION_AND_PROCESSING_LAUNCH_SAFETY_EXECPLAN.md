# Arrival Map Retention and Processing Launch Safety ExecPlan

## Purpose

Fix four connected player-facing failures without widening the shuttle architecture:

- modular shuttles visiting small orbital maps must select a legal landing cell before launch instead of relying on vanilla random placement;
- a landed modular shuttle must keep an otherwise unoccupied generated map available until the shuttle leaves;
- an Auto Kitchen animal corpse that becomes invalid while staged must not leave an unremovable order or a permanently launch-blocked shuttle;
- confirming launch must pause processing orders and carry their staged ingredients, pending products, and progress with the shuttle instead of rejecting launch merely because work exists.

This plan is intentionally separate from the active weapon recreation work. It does not alter weapon runtime, weapon UI, or weapon assets.

## Scope

- Route modular-shuttle `SpaceMapParent` visits through the existing exact-cell landing targeter.
- Generate/open the orbital map using its own map parent definition and validate the full shuttle footprint before creating the launch action.
- Keep `Site`, `Settlement`, temporary landing, and `SpaceMapParent` maps alive while a spawned modular shuttle is present.
- Detect invalid staged animal corpses through the existing AutoWorkTable runtime cycle.
- Make removal of an active processing order end its active identity immediately while leaving staged Things for the existing runtime cargo recovery path.
- Pause installed AutoWorkTable runtime states during confirmed launch preparation.
- Permit paused processing state, including its owned staged/pending holders, through pre-launch validation while retaining hard blockers for corrupt completion state.
- Preserve save/load compatibility without adding a new cancellation field or changing the AutoWorkTable save schema.

## Non-Goals

- Do not fix the separate caravan-forming bug that equips stored weapons onto pawns.
- Do not redesign generic cargo, launch handoff, rollback, or recovery ownership.
- Do not add a generic landing manager, generic module lifecycle hook, or new superclass.
- Do not make UI mutate runtime state or holders directly.
- Do not auto-resume paused orders after arrival; the player retains control over resume timing.
- Do not modify the weapon-system reconstruction currently present in the worktree.

## Source and Architecture Boundaries

- `AssemblyState` remains installation truth only.
- AutoWorkTable progress, pause/cancellation state, and its child `ThingOwner`s remain durable module runtime truth.
- `ShuttleModuleRuntimeCoordinator` remains the command-side entry point; launch UI and command handlers do not touch AutoWorkTable fields or holders directly.
- Existing exact-cell arrival action remains the owner of the chosen destination cell and rotation.
- The map-hold service owns only map-lifecycle protection; it does not choose landing policy or move payloads.
- Cargo recovery continues through the AutoWorkTable cargo broker and existing transaction paths.
- Failed or corrupt completion commits remain hard launch blockers.

## Expected Touched Files

- `plans/ARRIVAL_MAP_RETENTION_AND_PROCESSING_LAUNCH_SAFETY_EXECPLAN.md`
- `Source/Patches/MapParent_ModularShuttleLandingPatches.cs`
- `Source/Patches/MapParent_ModularShuttleLandingMapHoldPatches.cs`
- `Source/World/ModularShuttleExistingMapLandingTargeter.cs`
- `Source/World/ModularShuttleLandInSpecificCellArrivalAction.cs`
- `Source/World/ModularShuttleLandingMapHoldService.cs`
- `Source/World/ModularShuttleSafeArrivalAction.cs`
- `Source/World/ModularShuttleArrivalRecoveryService.cs`
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeState.cs`
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs`
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeCommandService.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`
- `Source/Commands/ShuttleLaunchCommandHandler.cs`
- `Source/UI/ShuttleControl/Actions/Processing/ShuttleProcessingOrderUIActionService.cs`
- relevant English and Simplified Chinese keyed language files if new player-facing messages are needed

No new C# file is planned. If implementation proves one is necessary, update the old-style explicit compile includes in `Source/CMC_Shuttle_Extension.csproj` in the same change.

## Save and Migration Strategy

- No new AutoWorkTable field is required: active cancellation immediately clears the active identity and leaves staged Things in the already-persisted recovery owner.
- Keep the AutoWorkTable save version unchanged because no persisted schema changed.
- Preserve all existing order IDs, active progress, staged ingredients, pending products, and pause flags.
- Do not rewrite existing in-flight payload holders. Existing exact-cell arrival actions continue to load through their current Scribe fields.

## Milestones

### Milestone 1: Exact orbital landing and map retention

- Patch the `SpaceMapParent` shuttle option override for modular shuttles.
- Reuse the exact-cell targeter and footprint validator.
- Generate Space maps with the correct map parent definition.
- Extend explicit map-removal protection to `SpaceMapParent` and to any held map containing a spawned modular shuttle.

### Milestone 2: Recoverable processing cancellation

- Permit active order removal without deleting staged things from UI or command code.
- Let the existing orphan-staged recovery branch settle retained Things through the cargo broker.
- Treat a non-fresh or otherwise invalid animal corpse as a cancelled current cycle, suspend its order, and clear stale active ownership once recovery is complete.

### Milestone 3: Launch-time processing pause

- Pause relevant AutoWorkTable states only after the player confirms a launch destination.
- Preserve active recipe, progress, orders, and child holders.
- Allow paused owned processing state to travel; keep completion-commit corruption blocked.
- Ensure failure before launch handoff does not silently destroy or duplicate processing state.

### Milestone 4: Validation and handoff

- Run diff hygiene, Release build, and content validation.
- Update this plan's progress, verification, decisions, and outcome.
- Provide a focused manual test matrix for the user.

## Verification

Planned automated checks:

```powershell
git diff --check
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Targeted static checks will confirm:

- `SpaceMapParent.GetShuttleFloatMenuOptions` is explicitly intercepted for modular shuttles;
- `SpaceMapParent.ShouldRemoveMapNow` is explicitly included in map-hold patches;
- launch commands call a coordinator/service seam, not AutoWorkTable state setters directly;
- no new superclass, direct UI state write, or direct cargo-holder mutation is introduced.

## Manual Test Matrix

1. Launch a modular shuttle to a small orbital quest map, rotate the footprint, choose a valid cell, save in flight, reload, and verify exact-cell arrival with occupants/cargo intact.
2. On the same map, verify invalid cells are rejected before launch and cancelling cell targeting leaves the shuttle at origin unchanged.
3. Land an empty modular shuttle on an orbital map and on a generated non-colony Site; change maps and wait. Verify the map/world object and shuttle remain accessible.
4. Launch the last modular shuttle away from an otherwise empty generated map and verify normal cleanup becomes possible.
5. Start a normal Auto Kitchen order, confirm launch mid-cycle, and verify the order becomes paused while recipe, progress, staged ingredients, and pending products survive flight/save/load/arrival.
6. Resume after arrival and verify exactly one completion with no loss or duplication.
7. Start animal butchery, let the staged corpse become non-fresh or otherwise invalid, and verify the current cycle is cancelled/suspended, the order can be removed, and launch is available.
8. Remove a currently active order with valid staged ingredients; verify cancellation settles through cargo recovery and item counts/mass are conserved.
9. Save/load while cancelled-order ingredients await recovery and while processing is paused for launch; verify recovery is idempotent.
10. Force a true completion-commit/recovery-corruption blocker and verify launch remains blocked with a useful reason.
11. Regression: refrigerated cargo, occupants, medical patients, ordinary cargo, launch failure rollback, and shuttle destruction preserve their existing holder semantics.

## Progress

- [x] Reproduced the code-path mismatch: vanilla `TransportersArrivalAction_VisitSpace` chooses a random raid drop center and `SpaceMapParent` overrides the base shuttle option patched by this mod.
- [x] Identified map removal cause: transient landing hold ends after arrival and vanilla `SpaceMapParent` does not treat the modular shuttle as a removal blocker.
- [x] Identified processing cause: active-order removal is rejected in both UI/runtime state, while pre-launch validation rejects any staged/active/pending work even when paused.
- [x] Implement exact orbital landing and persistent landed-shuttle map protection.
- [x] Teach map hold to recognize exact-cell actions inside the existing safe-arrival wrapper across save/load.
- [x] Implement safe active cancellation and invalid-corpse cleanup.
- [x] Implement confirmed-launch processing pause.
- [x] Complete automated verification and prepare the manual verification handoff.

## Surprises and Discoveries

- `SpaceMapParent` bypasses the existing base `MapParent.GetShuttleFloatMenuOptions` Harmony patch because it has its own override.
- Map hold was intentionally transient; the durable condition needed here is the physical presence of a spawned modular shuttle, not a permanent flag.
- Pausing currently changes display/runtime scheduling state but pre-launch validation still rejects the retained holders, so both launch preparation and validation semantics must change together.
- Exact-cell actions are wrapped by `ModularShuttleSafeArrivalAction` before world travel; map retention must inspect that focused wrapper rather than assuming the action is always top-level.
- Active cancellation needs no new Scribe field: clearing only active identity turns staged ingredients into an existing, save-safe recovery state.

## Decision Log

- 2026-08-08: Reuse the existing exact-cell action and footprint validator for orbital maps. Reason: it validates before launch and avoids introducing a parallel landing framework.
- 2026-08-08: Protect map lifetime from the presence of a spawned modular shuttle. Reason: it is deterministic, save-safe, and naturally releases when the shuttle leaves or is destroyed.
- 2026-08-08: Keep processing holders inside module runtime state during flight. Reason: these holders are already durable shuttle-owned state; moving them into cargo at launch would create a second transfer transaction and duplicate rollback responsibilities.
- 2026-08-08: Keep completion-commit corruption as a hard blocker. Reason: automatic pause is intended for legitimate work, not for hiding an unresolved conservation failure.
- 2026-08-08: Active order removal clears active identity immediately and retains staged Things for broker recovery. Reason: this makes cancellation visible at once while preserving item conservation and existing rollback ownership.
- 2026-08-08: Do not auto-resume launch-paused orders after arrival. Reason: resuming work is player intent and the durable pause flag already travels safely with module state.

## Outcome

Implemented without adding a superclass, generic lifecycle callback, or new save field. Orbital visits now pre-open the target map and require a legal exact footprint; generated maps remain alive while a spawned modular shuttle is present; invalid staged animal corpses leave a suspended recoverable order instead of a stuck active transaction; active order cancellation preserves staged Things for cargo recovery; and confirmed launch pauses legitimate processing state while true completion-commit corruption remains blocked.

Automated verification completed on 2026-08-08:

- Release build: passed with 0 warnings and 0 errors.
- Content validation: passed; 177 XML files parsed, 201 texture references scanned, 3,474 keyed entries per supported language, 0 failures.
- `git diff --check`: passed; the repository reports only existing line-ending conversion notices.

The in-game manual matrix above remains for player verification, particularly small orbital quest maps, unmanned map retention, mid-cycle flight/save/load/resume, and corpse-rot conservation.
