# HABITAT_EATING_INVENTORY_MVP

## Purpose / Big Picture

Add a first Habitat dining loop that lets a pawn use a real inventory food Thing inside the shuttle Habitat instead of eating while rendered outside the shuttle.

The player-visible behavior after this phase is intentionally limited: the job and runtime path exist for manual/debug use, but the food ThinkTree is not wired yet.

## Scope

This phase does:
- Add `CT_Shuttle_HabitatIngest`.
- Add inventory-food Habitat food selection, JobGiver, and JobDriver.
- Extend `CompShuttleHabitatOccupancy` with separate dining pawn and food holders.
- Finalize eating through `Thing.Ingested(pawn, nutritionWanted)` while avoiding vanilla table/room thought logic.
- Count dining occupants in the existing Habitat occupied launch block.

This phase does not:
- Add ThinkTree wiring.
- Wire cargo food withdrawal into AI behavior.
- Use cargo food from AI-facing dining jobs.
- Generate food or abstract nutrition.
- Patch vanilla ingest behavior.

8B-1 adds a cargo-backed Habitat food source service for later integration, but it does not change JobGiver,
JobDriver, ThinkTree, or player-facing dining behavior.

## Architecture Constraints

- `ShuttleProfile` remains derived and non-persisted.
- Dining occupants are stored in the Habitat occupancy comp, not in profile or module runtime state.
- Food remains a real `Thing`; it is moved from pawn inventory into a dedicated dining food holder.
- UI and launch behavior stay on existing command/service paths.
- Launch must remain fail-closed when any Habitat occupant is held inside the shuttle.

## Files And Components

- `Defs/Habitat/Shuttle_HabitatJobDefs.xml`: adds the dining JobDef.
- `Source/AI/Habitat/*`: adds food selection, dining thought, JobGiver, and JobDriver.
- `Source/Comps/CompShuttleHabitatOccupancy.cs`: owns dining holders and ticks contained dining occupants.
- `Source/Comps/ShuttleHabitatDiningOccupantRecord.cs`: durable dining occupant record.
- `Source/Launch/ShuttleLaunchValidator.cs` and `Source/Core/ShuttleController.cs`: read the combined Habitat occupant count.

## Milestones

- [x] Add job data and translations.
- [x] Add inventory food utility and dining thought utility.
- [x] Add dining holder/record/tick/eject behavior.
- [x] Add JobGiver and JobDriver without ThinkTree wiring.
- [x] Build and static-check forbidden integrations.
- [x] Review holder/record/food consistency for 7D.
- [x] Wire inventory-food Habitat dining into `MainColonistBehaviorCore` before vanilla `JobGiver_GetFood` for 7E.
- [x] Add 8B-1 cargo-backed Habitat food source interface and rollback transaction without AI wiring.
- [x] Wire 8B-2 cargo food mode into Habitat JobGiver/JobDriver through the narrow food source.
- [x] Review and harden 8C cargo-food pre-release rollback and transaction edges.
- [x] Add 9A command boundary for safely ejecting Habitat occupants without adding UI.
- [x] Add 9B Habitat occupant read model without UI drawing.
- [x] Add 9C Habitat status panel and eject command button in shuttle control UI.

## Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- XML parse check for active `Defs`, `Languages`, and `Patches`.
- Static search for forbidden calls: Harmony patches, cargo withdrawal, vanilla ingest finalizer, and ThinkTree wiring for food.

## Progress

- Current phase: 9C displays Habitat occupant status in the shuttle control UI and routes ejection through the command boundary.

## Surprises & Discoveries

- XML parse checks must read active XML as UTF-8; PowerShell's default encoding produced false parse errors on Chinese translation files.
- RimWorld's `ThinkNode_PrioritySorter` randomizes same-priority nodes before choosing the first highest value. Habitat food must use a priority above vanilla `JobGiver_GetFood` while remaining gated by inventory food and powered Habitat dining availability.

## Decision Log

- Dining uses a separate `ThingOwner<Pawn>` and `ThingOwner<Thing>` so sleep, dining, and cargo remain distinct.
- 7E inserts `JobGiver_GetHabitatFood` before vanilla `JobGiver_GetFood` in `MainColonistBehaviorCore` only. Vanilla food remains in place as fallback.
- Habitat food priority is `9.6f` so a valid Habitat dining job wins over vanilla food priority `9.5f`; when inventory food, power, dining slots, or pawn eligibility fail, the JobGiver still returns `0`/`null`.
- 8B-1 keeps cargo food access behind `IShuttleHabitatFoodSource`; it transfers only loaded cargo Things into a caller-provided holder and returns a commit/rollback transaction for later AI integration.
- 8B-2 represents cargo mode as a `CT_Shuttle_HabitatIngest` job with `targetA` set to the shuttle and invalid `targetB`. The driver transfers real loaded cargo food only at dining-entry time, then occupancy commits or rolls back the withdrawal.
- 8C keeps Habitat food priority at `9.6f` because equal priority with vanilla `JobGiver_GetFood` is randomized by `ThinkNode_PrioritySorter`; the Habitat giver still falls back by returning `0`/`null` when unavailable.
- 9A exposes manual wake/eject as `EjectHabitatOccupantsCommand`; the command handler uses `ShuttleHabitatOccupancyService` and calls occupancy ejection with `completedRest: false`, so manual ejection does not grant completed-sleep positive thoughts.
- 9B attaches `ShuttleHabitatReadModel` to `ShuttleControlReadModel`; controller/core code builds it from profile capacity plus occupancy copy methods, while UI drawing remains deferred to 9C.
- 9C draws `ShuttleControlHabitatPanel` from `ShuttleControlReadModel.Habitat` only; the eject button dispatches `EjectHabitatOccupantsCommand` and does not access occupancy internals.

## Outcome / Handoff

- Current state: inventory-food Habitat dining MVP is implemented and wired into the free-colonist main needs ThinkTree.
- Next step after this phase: manual/debug testing should confirm save/load, launch block, inventory food consumption, and fallback to vanilla food when no suitable inventory food or powered Habitat dining is available.
