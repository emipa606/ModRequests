# Shuttle Habitat Dining Occupancy Phase 22 ExecPlan

## Goal

Split Habitat dining runtime occupancy logic into a focused service while
preserving gameplay behavior, dining admission validation, food stack/inventory
handling, record order, dining completion/abort behavior, and save data.

## Scope

This plan does:

- Add `HabitatDiningOccupancyService`.
- Move dining entry, cargo-withdrawal dining entry, dining ticking,
  completion/abort, dining pawn drop, dining stop resolution, inventory food
  withdrawal/restore, and chew tick calculation into that service.
- Keep existing `CompShuttleHabitatOccupancy` dining methods as thin wrappers.

This plan does not:

- Move Sleep or Joy activity flows.
- Move non-dining ejection methods.
- Move launch transfer export/restore/rollback flows.
- Move Scribe fields, `ThingOwner` fields, XML, defs, translation keys, or save
  keys.
- Touch holder-transfer handlers, launch restore services, controller, UI,
  weapon, or shield code.

## Progress

- 2026-05-20: Started scan of dining occupancy methods, cargo withdrawal entry,
  ejection call sites, reconciliation call sites, launch transfer references,
  and project includes.
- 2026-05-20: Added `HabitatDiningOccupancyService` as a nested static helper in
  a separate partial file.
- 2026-05-20: Moved inventory dining entry, cargo-withdrawal dining entry,
  dining tick orchestration, completion/abort, dining pawn drop, stop-pair
  resolution, food inventory withdrawal/restore, and chew tick calculation into
  the service.
- 2026-05-20: Kept `TryEnterForDining`,
  `TryEnterForDiningFromCargoWithdrawal`, `TickDiningOccupants`,
  `TryCompleteDining`, `TryAbortDining`, `TryDropDiningPawn`,
  `TryResolveDiningStopPair`, `TryTakeDiningFoodFromInventory`,
  `RestoreDiningFoodToInventoryOrDrop`, and `ComputeDiningChewTicks` on
  `CompShuttleHabitatOccupancy` as thin wrappers.
- 2026-05-20: Added the new dining service file to the explicit project compile
  includes.
- 2026-05-20: Confirmed Sleep/Joy activity flows and launch transfer
  export/restore/rollback flows were not migrated.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed the dining service contains no Sleep/Joy activity entry/tick/complete
  methods and no launch transfer restore/export/rollback entry points.

## Smoke Checklist

- Dining entry unavailable failure unchanged.
- Dining entry `CanUseHabitatForDining` validation unchanged.
- Dining slot full failure unchanged.
- Null/destroyed/downed pawn handling unchanged.
- Null/destroyed food handling unchanged.
- Food stack count behavior unchanged.
- Inventory withdrawal behavior unchanged.
- Cargo withdrawal behavior unchanged.
- Pawn/food movement into `habitatHeldThings` unchanged.
- `ThingOwner` mutation behavior unchanged.
- `diningOccupants` record construction unchanged.
- Chew tick calculation unchanged.
- Chew tick decrement behavior unchanged.
- Completion condition unchanged.
- Abort condition unchanged.
- Food consumption/destruction behavior unchanged.
- Restore-to-inventory/drop behavior unchanged.
- Dining record removal behavior unchanged.
- `TryDropDiningPawn` behavior unchanged.
- Reconciler interaction with `TryResolveDiningStopPair` unchanged.
- Sleep/Joy flow untouched.
- Launch transfer/restore untouched.

## Decision Log

- Keep shared dining record query helpers on the owner because reconciliation,
  read models, and launch transfer code still read owner state directly.
- Implement the service as a nested static class in a separate partial file so
  private owner state remains private and no durable state moves.

## Outcome

- Habitat dining runtime occupancy now lives behind
  `HabitatDiningOccupancyService`, with existing owner methods preserved as thin
  wrappers. Durable `ThingOwner`/Scribe state, Sleep/Joy flows, and launch
  transfer flows were left untouched.
