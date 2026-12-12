# Shuttle Mech Charger Occupancy Phase 24 ExecPlan

## Goal

Split `CompShuttleMechChargerOccupancy` runtime admission, ticking, and ejection
helpers into focused services while preserving gameplay behavior, charging
records, holder persistence, launch transfer behavior, and save data.

## Scope

This plan does:

- Make `CompShuttleMechChargerOccupancy` partial.
- Add `MechChargerOccupancyAdmissionService`.
- Add `MechChargerOccupancyTickService`.
- Add `MechChargerOccupancyEjectionService`.
- Keep existing `CompShuttleMechChargerOccupancy` public/internal APIs as thin
  wrappers.

This plan does not:

- Move Scribe fields, `ThingOwner` fields, XML, defs, translation keys, or save
  keys.
- Change holder transfer service/handler APIs.
- Move MechCharger launch transfer manifest/export/restore/rollback logic.
- Touch Habitat, PrisonCell, MedicalBay, UI, Weapon, or Controller code.

## Progress

- 2026-05-20: Started scan of actual MechCharger source location,
  holder-transfer handler calls, read-model calls, command/eject calls, and
  project includes.
- 2026-05-20: Confirmed the real file is
  `Source/Comps/CompShuttleMechChargerOccupancy.cs`; the requested
  `Source/Comps/MechCharger` folder did not previously exist.
- 2026-05-20: Added `MechChargerOccupancyAdmissionService` under the new
  `Source/Comps/MechCharger` folder and moved `TryReserveCharging` plus
  `TryEnterForCharging` implementations behind owner wrappers.
- 2026-05-20: Added `MechChargerOccupancyTickService` and moved
  `TickChargingMechs` charging-progress implementation behind an owner wrapper.
- 2026-05-20: Added `MechChargerOccupancyEjectionService` and moved
  `TryEjectChargingMech` and `TryEjectAllChargingMechs` implementations behind
  owner wrappers.
- 2026-05-20: Added the three new service files to the explicit project compile
  includes.
- 2026-05-20: Confirmed launch export/restore/rollback methods remain in
  `CompShuttleMechChargerOccupancy` for a later, separate transaction-focused
  split.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed no Habitat, PrisonCell, MedicalBay, UI, Weapon, or Controller source
  files were modified.

## Smoke Checklist

- Mech admission eligibility unchanged.
- Charging slot capacity check unchanged.
- Charging reservation reuse behavior unchanged.
- Holder transfer into charger holder unchanged.
- Failed holder transfer handling unchanged.
- Charging record construction unchanged.
- Charging tick power gate unchanged.
- Charge rate and max recharge limit behavior unchanged.
- Completion eject behavior unchanged.
- Invalid record cleanup behavior unchanged.
- Eject charging mech behavior unchanged.
- Eject all charging mechs behavior unchanged.
- Map/fallback cell behavior unchanged.
- Emergency recovery behavior unchanged.
- Launch export manifest shape unchanged.
- Launch restore order unchanged.
- Launch rollback behavior unchanged.
- Failure reason / notice text unchanged.
- Log text unchanged.
- Scribe key names unchanged.
- `ThingOwner` persistence unchanged.

## Decision Log

- Skip a launch transfer adapter in Phase 24 because the current comp launch
  transfer code owns manifest transactions, rollback, and restore semantics.
  Moving it separately is safer after the runtime admission/tick/ejection split.
- Implement services as nested static classes in separate partial files so
  private owner state remains private and no durable state moves.

## Outcome

- MechCharger admission, charging tick, and ejection/drop implementations now
  live behind focused nested services. The comp remains the durable state owner
  and keeps its public/internal façade API, Scribe fields, `ThingOwner`
  persistence, and launch transfer transaction methods.
