# Shuttle Prison Cell Occupancy Phase 26 ExecPlan

## Goal

Split PrisonCell runtime admission, ejection, and record reconciliation helpers
out of `CompShuttlePrisonCellOccupancy` while preserving gameplay behavior,
save data, holder persistence, launch transfer transactions, and existing
public/internal APIs.

## Scope

This plan does:

- Make `CompShuttlePrisonCellOccupancy` partial.
- Add `PrisonCellOccupancyAdmissionService`.
- Add `PrisonCellOccupancyEjectionService`.
- Add `PrisonCellOccupancyReconciler`.
- Keep the comp's public/internal admission and ejection APIs as thin wrappers.
- Keep Scribe fields, record lists, and `ThingOwner` fields owned by the comp.

This plan does not:

- Move PrisonCell launch export, restore, rollback, or manifest transaction
  helpers.
- Change `ShuttleHolderLaunchTransferService`,
  `PrisonCellHolderTransferHandler`, UI, commands, read models, XML, defs,
  translation keys, or save keys.
- Touch Habitat, MechCharger, MedicalBay, Weapon, or Controller code.

## Progress

- 2026-05-20: Started Phase 26 scan of PrisonCell occupancy, holder transfer
  handler calls, launch transfer comp methods, read-model callers, and explicit
  project includes.
- 2026-05-20: Added `PrisonCellOccupancyAdmissionService` and moved spawned and
  carried prisoner admission implementations plus admission-only helper logic
  behind comp wrappers.
- 2026-05-20: Added `PrisonCellOccupancyEjectionService` and moved prisoner
  eject/drop and destroy recovery helpers behind comp wrappers.
- 2026-05-20: Added `PrisonCellOccupancyReconciler` and moved prisoner record
  reconciliation and unexpected non-pawn holder recovery behind a comp wrapper.
- 2026-05-20: Added the new service files to explicit project compile includes.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.

## Smoke Checklist

- Spawned prisoner admission eligibility unchanged.
- Carried prisoner admission eligibility unchanged.
- Prisoner slot/capacity checks unchanged.
- Prisoner/guest/colonist classification behavior unchanged.
- Spawned holder transfer into PrisonCell unchanged.
- Carried holder transfer into PrisonCell unchanged.
- Failed holder transfer recovery behavior unchanged.
- Prisoner record construction unchanged.
- Record reconciliation behavior unchanged.
- Unexpected non-pawn holder recovery behavior unchanged.
- Eject prisoner by thingID behavior unchanged.
- Eject single prisoner behavior unchanged.
- Eject all prisoners behavior unchanged.
- Destroy-time map eject behavior unchanged.
- Destroy-time emergency recovery behavior unchanged.
- Map/fallback cell behavior unchanged.
- Failure reason text unchanged.
- Log text unchanged.
- Launch export manifest shape unchanged.
- Launch restore behavior unchanged.
- Launch rollback behavior unchanged.
- Holder transfer handler API unchanged.
- Scribe keys unchanged.
- `ThingOwner` persistence unchanged.

## Decision Log

- Use nested static services in separate partial files so runtime helper logic can
  access owner-private state without making durable fields public or moving
  persisted data.
- Keep launch transfer transaction helpers in `CompShuttlePrisonCellOccupancy`
  because Phase 26 is scoped to runtime admission/ejection/reconciliation only.

## Outcome

- PrisonCell runtime admission, ejection, destroy recovery, and record
  reconciliation implementations now live in focused nested services. The comp
  remains the durable state owner and keeps its public/internal facade APIs,
  launch transfer transaction methods, Scribe fields, and `ThingOwner`
  persistence.
