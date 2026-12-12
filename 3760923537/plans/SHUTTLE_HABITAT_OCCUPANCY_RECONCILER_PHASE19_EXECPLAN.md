# Shuttle Habitat Occupancy Reconciler Phase 19 ExecPlan

## Goal

Split Habitat occupant record and held thing reconciliation into a focused
reconciler while preserving gameplay behavior, record cleanup rules, held thing
recovery/drop behavior, tick/load call timing, and save data.

## Scope

This plan does:

- Add `HabitatOccupancyReconciler`.
- Move sleep/dining/joy record reconciliation helpers into that reconciler.
- Move orphan dining food cleanup and unknown held pawn reconciliation into that
  reconciler.
- Keep existing `CompShuttleHabitatOccupancy` reconciliation entry points as thin
  wrappers.

This plan does not:

- Move Sleep/Dining/Joy activity enter, tick, completion, or abort flows.
- Move ejection service methods.
- Move launch transfer export/restore/rollback flows.
- Move Scribe fields, `ThingOwner` fields, XML, defs, translation keys, or save
  keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of Habitat reconcile methods, shared record helpers,
  activity call sites, launch transfer call sites, and project includes.
- 2026-05-20: Added `HabitatOccupancyReconciler` as a nested static helper in a
  separate partial file.
- 2026-05-20: Moved sleep/dining/joy record cleanup, orphan dining food cleanup,
  unknown held pawn reconciliation, and destroyed held pawn cleanup into the
  reconciler.
- 2026-05-20: Kept `ReconcileRecordsToContainedPawns`,
  `ReconcileDiningRecordsToContainedThings`, and
  `ReconcileJoyRecordsToContainedPawns` on `CompShuttleHabitatOccupancy` as thin
  wrappers.
- 2026-05-20: Added the new reconciler file to the explicit project compile
  includes.
- 2026-05-20: Confirmed launch transfer restore/export/rollback and
  Sleep/Dining/Joy activity flows were not migrated.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed the reconciler contains no launch transfer restore/export/rollback
  entry points and no Sleep/Dining/Joy activity entry/tick/complete/abort flows.
- Final verification passed after this plan update with the same build command
  and 0 warnings / 0 errors.

## Smoke Checklist

- Post-load reconciliation call order unchanged.
- Sleep record cleanup removes the same invalid records.
- Dining record cleanup preserves invalid records without a map.
- Dining record cleanup uses the same dining stop resolution path.
- Dining invalid record error text unchanged.
- Joy record cleanup handles missing/dead/destroyed/missing JoyKind the same way.
- Destroyed held pawn cleanup unchanged.
- Orphan dining food cleanup preserves without map and drops with map unchanged.
- Unknown held pawn cleanup preserves without map and drops with map unchanged.
- Reconcile operation order unchanged for sleep, dining, joy paths.
- Dining auto-pairing for unrecorded held pawn/food unchanged.
- `ThingOwner` mutation behavior unchanged.
- Launch transfer restore/export/rollback untouched.
- Sleep/Dining/Joy activity enter/tick/complete/abort flows untouched.

## Decision Log

- Keep shared record query helpers (`HasRecordFor`, `IsHeldThing`, count helpers,
  etc.) on the owner because they are used by activity, launch transfer, and
  restore services.
- Implement the reconciler as a nested static class in a separate partial file so
  private owner state remains private and no durable state moves.

## Outcome

- Habitat occupancy reconciliation now lives behind
  `HabitatOccupancyReconciler`, with existing owner methods preserved as thin
  wrappers. Shared record query helpers remain on the owner, durable
  `ThingOwner`/Scribe state did not move, and activity/launch transfer flows were
  left untouched.
