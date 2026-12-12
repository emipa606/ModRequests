# Shuttle Habitat Sleep Occupancy Phase 20 ExecPlan

## Goal

Split Habitat sleep occupancy logic into a focused service while preserving
gameplay behavior, sleep admission validation, rest tick behavior, record order,
ejection behavior, and save data.

## Scope

This plan does:

- Add `HabitatSleepOccupancyService`.
- Move sleep entry, sleep ticking, and sleep rest-gain logic into that service.
- Keep existing `CompShuttleHabitatOccupancy` sleep methods as thin wrappers.

This plan does not:

- Move Dining or Joy activity flows.
- Move ejection methods.
- Move launch transfer export/restore/rollback flows.
- Move Scribe fields, `ThingOwner` fields, XML, defs, translation keys, or save
  keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of sleep occupancy methods, ejection call sites,
  read models, launch transfer references, and project includes.
- 2026-05-20: Added `HabitatSleepOccupancyService` as a nested static helper in a
  separate partial file.
- 2026-05-20: Moved `TryEnterForSleep`, sleep tick orchestration, and
  `MarkContainedPawnsResting` into the service.
- 2026-05-20: Kept `TryEnterForSleep` and `TickSleepingOccupants` on
  `CompShuttleHabitatOccupancy` as thin wrappers.
- 2026-05-20: Kept `TryEject` on `CompShuttleHabitatOccupancy`; ejection behavior
  was not migrated.
- 2026-05-20: Added the new sleep service file to the explicit project compile
  includes.
- 2026-05-20: Confirmed Dining/Joy activity flows and launch transfer
  export/restore/rollback flows were not migrated.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed the sleep service contains no Dining/Joy activity entry/tick/complete
  methods and no launch transfer restore/export/rollback entry points.
- Final verification passed after this plan update with the same build command
  and 0 warnings / 0 errors.

## Smoke Checklist

- Sleep admission unavailable failure unchanged.
- Sleep entry unavailable failure unchanged.
- Sleep entry `CanUseHabitatForSleep` validation unchanged.
- Habitat sleep profile lookup unchanged.
- Sleep slot full failure unchanged.
- Already contained pawn behavior unchanged.
- Already-contained sleeping pawn path unchanged.
- Pawn holder transfer path unchanged.
- Spawned pawn holder transfer call unchanged.
- Emergency recovery holder argument unchanged.
- Failed holder transfer handling unchanged.
- `sleepingOccupants` record construction unchanged.
- Sleeping record constructor args unchanged.
- Selector restore behavior unchanged.
- Selection handoff behavior unchanged.
- Sleep tick reconciliation call order unchanged.
- RestUtility.ShouldWakeUp behavior unchanged.
- FullRestLevel eject behavior unchanged.
- TickResting rest effectiveness unchanged.
- Rest gain uses same `RestEffectiveness`.
- RestedTicks increment unchanged.
- Rested tick tracking unchanged.
- Thought cleanup interval unchanged.
- TryEject completedRest=false path unchanged.
- TryEject completedRest=true path unchanged.
- Wake-up and full-rest ejection conditions unchanged.
- Invalid sleeping record cleanup unchanged.
- `TryEject` behavior unchanged.
- Dining activity flow untouched.
- Joy activity flow untouched.
- Launch transfer restore/export/rollback untouched.

## Decision Log

- Keep `TryEject` on the owner because it is also called by ejection command
  flows; Phase 20 does not migrate ejection behavior.
- Implement the service as a nested static class in a separate partial file so
  private owner state remains private and no durable state moves.

## Outcome

- Habitat sleep occupancy now lives behind `HabitatSleepOccupancyService`, with
  the existing owner methods preserved as thin wrappers. `TryEject`, durable
  `ThingOwner`/Scribe state, Dining/Joy flows, and launch transfer flows were
  left untouched.
