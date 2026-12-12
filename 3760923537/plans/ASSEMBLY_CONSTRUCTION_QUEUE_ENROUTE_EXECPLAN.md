# Assembly Construction Queue and Vanilla Work Semantics ExecPlan

## Purpose / Big Picture

Upgrade shuttle assembly construction from one blocked order to a visible serial queue. Only the head order may receive materials or construction work. Material delivery must use RimWorld's native `IHaulEnroute` / `EnrouteManager` accounting so several haulers can deliver concurrently without over-ordering. Construction work must use the vanilla frame work-rate formula so Construction skill, `WorkSpeedGlobal`, pawn capacities, and material construction-speed factors participate exactly through the established stats.

## Scope

- Persist an ordered list of queued segment/module install or replacement orders behind the active construction order.
- Allow eligible install/replace requests while another construction order is active; append them to the serial queue.
- Promote the next order only after active completion or successful cancellation.
- Keep staged ingredients exclusive to the active order.
- Expose the queued orders through the construction read model and main-page construction card, including cancellation of an individual queued order.
- Make the shuttle host an `IHaulEnroute` destination for active-order material demand.
- Register and release native map enroute counts from the custom hauling job while retaining the construction-owned staging holder.
- Replace the custom skill curve and clamps with the vanilla frame construction work formula: `ConstructionSpeed * 1.7 * ConstructionSpeedFactor`.
- Align construction XP cadence with vanilla frame construction work.

## Non-Goals

- No parallel construction work; one pawn constructs the active order at a time.
- No simultaneous material staging for queued orders.
- No cargo, refrigerated cargo, or onboard-holder material source.
- No automatic reordering, dependency graph, or queue drag-and-drop.
- No construction failure chance/resource loss; final mutation validation remains authoritative.
- No change to launch, arrival, holder-transfer, recovery, or shuttle power rules.
- No direct UI mutation of runtime construction state.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/ASSEMBLY_CONSTRUCTION_ORDER_EXECPLAN.md`
- `plans/ASSEMBLY_SUPERCLASS_SPLIT_EXECPLAN.md`
- RimWorld 1.6 reference source: `IHaulEnroute`, `EnrouteManager`, `EnrouteUtility`, `WorkGiver_ConstructDeliverResources`, `JobDriver_HaulToContainer`, and `JobDriver_ConstructFinishFrame`.

## Architecture Constraints

- Queue and progress remain durable `RuntimeState`; installed topology remains `AssemblyState`.
- The active order alone owns the shared staged-ingredient holder semantics.
- Final completion continues through `InstallSegmentCommand`, `ReplaceSegmentCommand`, `InstallModuleCommand`, or `ReplaceModuleCommand`.
- UI reads queue snapshots and cancels through `CancelAssemblyConstructionCommand` only.
- `Building_ModularShuttle` implements only the native enroute adapter surface; demand calculation stays in a focused construction utility.
- `ShuttleAssemblyConstructionSystem` remains a facade/coordinator and does not absorb queue, enroute, or stat-formula implementation details.
- Construction remains independent of shuttle stored power.

## Touched Files

- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionState.cs`: persisted queue and promotion lifecycle.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionQueuePolicy.cs`: queue capacity and target-conflict policy.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionOrderStarter.cs`: append valid orders instead of rejecting an active order.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionSystem.cs`: active/queued cancellation and promotion refresh.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionCompletionService.cs`: promote next order after successful completion.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionEnrouteUtility.cs`: native `IHaulEnroute` demand adapter.
- `Source/Core/Building_ModularShuttle.cs`: implement the native destination interface by delegation.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionHaulUtility.cs`: enroute-aware demand and reservation registration.
- `Source/Runtime/AssemblyConstruction/WorkGiver_FillShuttleAssemblyConstructionMaterial.cs`: allow native multi-hauler reachability semantics.
- `Source/Runtime/AssemblyConstruction/JobDriver_FillShuttleAssemblyConstructionMaterial.cs`: native enroute registration lifecycle.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionSkillUtility.cs`: vanilla construction work/XP formula.
- `Source/Runtime/AssemblyConstruction/JobDriver_ConstructShuttleAssemblyOrder.cs`: apply vanilla per-tick work and XP.
- `Source/AI/JobDriver_DeconstructShuttleModule.cs`: keep module removal on the same vanilla construction-speed/XP cadence after removing the old helper.
- `Source/Presentation/ShuttleControlReadModel.Status.cs`: queued-order read models.
- `Source/Presentation/ShuttleControlAssemblyConstructionReadModelBuilder.cs`: queue snapshot projection.
- `Source/UI/Common/Actions/Main/IShuttleMainAssemblyConstructionUIActions.cs`: queued cancellation action boundary.
- `Source/UI/ShuttleControl/Actions/Main/ShuttleMainAssemblyConstructionUIActions.cs`: queued cancellation command routing.
- `Source/UI/Common/Actions/Main/ShuttleMainInstallPolicy.cs`: active construction no longer globally blocks enqueue requests.
- `Source/UI/Common/Actions/Main/ShuttleMainInstallText.cs`: queue-aware tooltips.
- `Source/UI/ShuttleControl/Pages/Main/V3MainSegmentInstallCandidateBuilder.cs`: keep eligible segment candidates while the queue is active.
- `Source/UI/ShuttleControl/Pages/Main/V3MainConstructionPanel.cs`: visible queue and queued cancellation controls.
- `Languages/English/Keyed/CeleTech_Shuttle.xml` and `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: queue text.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new utilities.

## Migration / Save-Load Risk

This task adds one deep-scribed queued-order list to `ShuttleAssemblyConstructionState`. Existing saves retain the existing `activeOrder`, `stagedIngredients`, failure, and order-index labels unchanged. A missing queue label loads as an empty list. Post-load sanitization removes null/non-active queued records and promotes the first queued record only when no active order exists. No Def names, holder labels, world payloads, or assembly topology fields change.

## Implementation Plan / Milestones

### Milestone 1: Durable serial queue

- Add queue storage, conflict/capacity policy, enqueue/promotion/removal operations, and save migration.
- Route start, completion, and cancellation through the queue lifecycle.
- Verify the active order is the only order that changes material/work status.

### Milestone 2: Native Enroute multi-hauling

- Implement the shuttle host's `IHaulEnroute` adapter.
- Query missing demand through `GetSpaceRemainingWithEnroute` and register the custom job with `Map.enrouteManager`.
- Remove the one-hauler destination reservation while retaining source-stack reservations.

### Milestone 3: Vanilla construction work formula

- Replace the duplicate skill curve and arbitrary clamps with the vanilla frame formula and material factor.
- Use vanilla construction XP per valid work tick.

### Milestone 4: Queue UI/read model

- Expose ordered queue entries.
- Keep install/replace candidates available while a queue exists.
- Show and allow command-backed cancellation of queued entries.

### Milestone 5: Validation and handoff

- Run static route checks, whitespace validation, Release build, and content validation.
- Update this plan with decisions, discoveries, verification, and outcome.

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

- Start three eligible module/segment orders; only the first requests materials and construction work.
- Complete the active order; the next order becomes active and begins requesting only its own materials.
- Cancel the active order with staged materials; materials return before the next order is promoted.
- Cancel a later queued order; active materials/progress remain unchanged.
- Save/load with one active and two queued orders; order IDs/order order/progress/staged materials remain intact.
- Assign several haulers to one material-heavy order; enroute plus staged count never exceeds required count.
- Interrupt, draft, down, or reassign an enroute hauler; native enroute count is released and replacement hauling can be assigned.
- Complete material delivery while another hauler is enroute; redundant carried material is safely dropped, not destroyed or duplicated.
- Compare low/high Construction skill, global work-speed modifiers, manipulation/sight penalties, and relevant stuff factors against vanilla frame construction-speed behavior.
- Confirm only one constructor can work at once.
- Confirm construction continues without shuttle internal power.
- In God Mode, use `[DEV] Complete` and confirm exactly one completion message
  and one `Building_Complete` sound are emitted.
- No cargo, launch, arrival, or occupant-holder path is changed by this task.

## Progress

- [x] Audited the existing single-order runtime state, one-hauler custom job, custom skill curve, UI install gates, and construction card.
- [x] Read the RimWorld 1.6 reference implementations for native enroute accounting and frame construction work.
- [x] Milestone 1: durable serial queue.
- [x] Milestone 2: native Enroute multi-hauling.
- [x] Milestone 3: vanilla construction work formula.
- [x] Milestone 4: queue UI/read model.
- [x] Milestone 5: validation and handoff.
- [x] Follow-up polish: keep normal cancellation available while gating only the two `[DEV]` construction buttons behind active God Mode; verify all four successful completion kinds emit the shared positive notification and completion sound.
- [x] 2026-07-19 follow-up: suppress the duplicate UI success message after
  `[DEV] Complete`; the completion service remains the single success
  notification/sound owner while command failures still use normal UI feedback.

## Surprises & Discoveries

- `ConstructionSpeed` already contains Construction skill, `WorkSpeedGlobal`, Manipulation, and Sight. The current shuttle formula multiplies a second skill curve and clamps the stat, so it is not vanilla-equivalent.
- Native multi-hauler correctness depends on `EnrouteManager` quantity accounting, not merely allowing more reservations on the destination.
- `Thing.DeSpawn` already notifies `EnrouteManager` for `IHaulEnroute` things, so the shuttle host does not need a custom despawn hook.
- An active order can be canceled or debug-completed while pawns are still registered enroute. Promotion therefore needs an explicit native enroute interruption so old quantities cannot be inherited by the next order.
- Module construction orders need to retain their owning segment-slot ID in addition to the segment-instance ID; this permits early rejection of a queued segment replacement that would invalidate queued module work on the same segment.
- Debug completion previously emitted the targeted completion notification in
  `ShuttleAssemblyConstructionCompletionService` and then displayed the same
  successful command result again in the UI action.

## Decision Log

- Keep one staged-ingredient holder for the active order; queued orders hold only cloned cost metadata until promotion.
- Implement `IHaulEnroute` on the shuttle building because RimWorld enroute tracking keys destinations by the destination `Thing`; delegate demand calculation to a focused utility.
- Retain the custom staging JobDriver instead of using vanilla `HaulToContainer`, because the shuttle's ordinary interactable holder is not the construction staging holder.
- Use the native map enroute manager explicitly from the custom JobDriver; normal pawn job cleanup releases those counts through `ClearReservationsForJob`.
- Limit each enroute claim to `MaxStackSpaceEver`, matching the vanilla construction-delivery work giver's carry-capacity accounting.
- Interrupt remaining enroute haulers before active-order promotion on cancellation or completion.
- Reject duplicate target orders and cross-kind segment/module orders that affect the same segment slot; independent slots remain queueable.
- Do not add construction failure chance in this upgrade; requested scope is queue, hauling concurrency, and efficiency parity.
- Treat `[DEV] Complete` and `[DEV] Fill` as God Mode controls (`Prefs.DevMode && DebugSettings.godMode`); the ordinary cancel command remains a normal gameplay control.
- Use the existing shared completion notification after final mutation succeeds. Segment install, segment replacement, module install, and module replacement each build a distinct localized message, target the spawned shuttle when available, and play `Building_Complete`.
- Keep the successful completion message in the command result for non-UI
  callers, but make the God Mode UI completion action return success without
  redisplaying it. Null and failed results still pass through the standard UI
  feedback path.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: PASS, 0 warnings and 0 errors. Updated both runtime assemblies.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: PASS, 167 XML files parsed, 3030 keyed entries per supported language, 0 failures.
- `git diff --check`: PASS; only repository line-ending conversion notices were emitted.
- Static route audit: PASS. Only the active order is exposed to material/work utilities; queued cancellation routes through `CancelAssemblyConstructionCommand`; start/install UI no longer globally rejects an active order.
- 2026-07-19 duplicate-notification follow-up: Release build passed with 0
  warnings/errors; content validation passed with 167 XML files, 3050 keyed
  entries per supported language, and 0 failures. Static route audit confirms
  successful DEV completion returns without `ShowResult`, while null/failed
  results still use the standard feedback path.
- Manual in-game matrix: not run in this environment. Multi-pawn interruption, save/load, queue promotion, and visual layout remain the required gameplay checks.

## Outcome / Handoff

- Current state: implementation complete for the requested serial queue, native Enroute quantity tracking, and vanilla construction-speed semantics.
- The runtime state now persists one active order plus up to 16 waiting orders. Staged materials and construction work remain exclusive to the active head.
- The shuttle host adapts to `IHaulEnroute`; the custom staging job retains construction-holder ownership while using native map enroute counts and cleanup.
- Work now uses `ConstructionSpeed * 1.7 * selected-stuff ConstructionSpeedFactor`, so skill, `WorkSpeedGlobal`, Manipulation, Sight, and material factors flow through vanilla stats without duplicate curves or clamps.
- The main construction card displays the ordered waiting list and offers command-backed cancellation for each waiting entry.
- God Mode debug completion now emits the same single completion notification
  and sound as ordinary construction instead of duplicating the message through
  UI command feedback.
- Next step: run the manual in-game matrix, especially 3+ simultaneous haulers, cancel-with-haulers-enroute, save/load with queued work, and the expanded construction-card layout.
