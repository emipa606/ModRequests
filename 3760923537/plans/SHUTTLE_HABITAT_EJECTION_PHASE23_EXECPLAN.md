# Shuttle Habitat Ejection Phase 23 ExecPlan

## Goal

Split Habitat occupant and held thing ejection/drop helpers into a focused
service while preserving gameplay behavior, thought application, record removal
timing, map/fallback-cell behavior, and save data.

## Scope

This plan does:

- Add `HabitatEjectionService`.
- Move Habitat all-occupant ejection, command-targeted occupant ejection, sleep
  ejection, dining pawn drop, joy pawn drop, and unclassified pawn drop helpers
  into that service.
- Keep existing `CompShuttleHabitatOccupancy` methods as thin wrappers.

This plan does not:

- Move Sleep/Dining/Joy activity entry, ticking, completion, or abort semantics.
- Move reconciliation entry points.
- Move launch transfer export/restore/rollback flows.
- Move `GetEjectCell`, because restore/rollback/recovery helpers still use it as
  a shared placement helper.
- Move Scribe fields, `ThingOwner` fields, XML, defs, translation keys, or save
  keys.

## Progress

- 2026-05-20: Started scan of Habitat ejection/drop methods, activity service
  drop helpers, reconciliation call sites, launch restore/rollback references,
  and project includes.
- 2026-05-20: Added `HabitatEjectionService` as a nested static helper in a
  separate partial file.
- 2026-05-20: Moved `TryEjectAllToMap`, `TryEjectOccupantByThingID`,
  sleep `TryEject`, dining pawn drop, joy pawn drop, and unclassified pawn drop
  implementations into the service.
- 2026-05-20: Kept owner methods as thin wrappers so the external
  `CompShuttleHabitatOccupancy` API and activity-service call sites remain
  stable.
- 2026-05-20: Added the new ejection service file to the explicit project
  compile includes.
- 2026-05-20: Confirmed `GetEjectCell` remains on the owner because launch
  restore/rollback/recovery helpers still call it.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed the ejection service contains no activity entry/tick/progression
  methods and no launch transfer restore/export/rollback entry points.

## Smoke Checklist

- Sleep completed-rest thought behavior unchanged.
- Negative sleep thought suppression/removal behavior unchanged.
- Sleep ejection record removal timing unchanged.
- Dining pair stop/drop behavior unchanged.
- Joy completion thought behavior unchanged.
- Joy abort drop behavior unchanged.
- Unclassified pawn drop behavior unchanged.
- `ThingOwner.TryDrop` arguments unchanged.
- `ThingPlaceMode.Near` unchanged.
- Map-null behavior unchanged.
- Pawn null/destroyed handling unchanged.
- Record stop/removal timing unchanged.
- `TryEjectAllToMap` sleep, dining, joy iteration order unchanged.
- `TryEjectOccupantByThingID` search order unchanged.
- Reconciler interaction unchanged.
- Sleep/Dining/Joy progression untouched.
- Launch transfer/restore untouched.

## Decision Log

- Keep `GetEjectCell` on the owner because launch restore/rollback services call
  it broadly; Phase 23 only moves ejection/drop orchestration.
- Implement the service as a nested static class in a separate partial file so
  private owner state remains private and no durable state moves.

## Outcome

- Habitat ejection/drop helpers now live behind `HabitatEjectionService`, with
  existing owner methods preserved as thin wrappers. Durable `ThingOwner`/Scribe
  state, Sleep/Dining/Joy progression, and launch transfer flows were left
  untouched.
