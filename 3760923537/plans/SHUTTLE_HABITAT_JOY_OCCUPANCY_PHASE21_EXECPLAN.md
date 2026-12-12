# Shuttle Habitat Joy Occupancy Phase 21 ExecPlan

## Goal

Split Habitat joy runtime occupancy logic into a focused service while preserving
gameplay behavior, joy admission validation, joy gain behavior, record order,
joy abort/completion behavior, joy pawn drop behavior, and save data.

## Scope

This plan does:

- Add `HabitatJoyOccupancyService`.
- Move joy entry, joy ticking, joy completion/abort, and joy drop helper logic
  into that service.
- Keep existing `CompShuttleHabitatOccupancy` joy methods as thin wrappers.

This plan does not:

- Move Sleep or Dining activity flows.
- Move non-joy ejection methods.
- Move launch transfer export/restore/rollback flows.
- Move Scribe fields, `ThingOwner` fields, XML, defs, translation keys, or save
  keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of joy occupancy methods, ejection call sites, read
  models, launch transfer references, and project includes.
- 2026-05-20: Added `HabitatJoyOccupancyService` as a nested static helper in a
  separate partial file.
- 2026-05-20: Moved `TryEnterForJoy`, joy tick orchestration,
  `TryCompleteJoy`, `TryAbortJoy`, and `TryDropJoyPawn` into the service.
- 2026-05-20: Kept `TryEnterForJoy`, `TickJoyOccupants`, `TryCompleteJoy`,
  `TryAbortJoy`, and `TryDropJoyPawn` on `CompShuttleHabitatOccupancy` as thin
  wrappers.
- 2026-05-20: Added the new joy service file to the explicit project compile
  includes.
- 2026-05-20: Confirmed Sleep/Dining activity flows and launch transfer
  export/restore/rollback flows were not migrated.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed the joy service contains no Sleep/Dining activity entry/tick/complete
  methods and no launch transfer restore/export/rollback entry points.
- Final verification passed after this plan update with the same build command
  and 0 warnings / 0 errors.

## Smoke Checklist

- Joy entry unavailable failure unchanged.
- Joy entry `CanUseHabitatForJoy` validation unchanged.
- Joy slot full failure unchanged.
- Already contained pawn behavior unchanged.
- Pawn holder transfer path unchanged.
- Emergency recovery holder argument unchanged.
- Failed holder transfer handling unchanged.
- `joyOccupants` record construction unchanged.
- Selector restore behavior unchanged.
- Joy tick reconciliation call order unchanged.
- Joy habitat availability checks unchanged.
- JoyKind support checks unchanged.
- Joy gain formula unchanged.
- Joy tick increment unchanged.
- Max joy ticks completion unchanged.
- Full joy completion unchanged.
- TryCompleteJoy behavior unchanged.
- TryAbortJoy behavior unchanged.
- TryDropJoyPawn behavior unchanged.
- Sleep flow untouched.
- Dining flow untouched.
- Launch transfer/restore untouched.

## Decision Log

- Keep `TryAbortJoy` on the owner because ejection command flows still call it;
  Phase 21 migrates implementation only.
- Keep `TryDropJoyPawn` on the owner as a wrapper because reconciliation uses the
  owner method.
- Implement the service as a nested static class in a separate partial file so
  private owner state remains private and no durable state moves.

## Outcome

- Habitat joy runtime occupancy now lives behind `HabitatJoyOccupancyService`,
  with the existing owner methods preserved as thin wrappers. Durable
  `ThingOwner`/Scribe state, Sleep/Dining flows, and launch transfer flows were
  left untouched.
