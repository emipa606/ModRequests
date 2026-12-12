# Shuttle Mech Charging Bay Phase 3 ExecPlan

## Scope

Implement standalone launch / flight / arrival transfer for mechs held by
`CompShuttleMechChargerOccupancy`.

## Non-Goals

- Do not add Harmony.
- Do not use vanilla `Building_MechCharger` or `JobDefOf.MechCharge`.
- Do not implement generalized concurrent holder transfer.
- Do not remove the existing Medical + Habitat concurrency blocker.
- Do not bake MechCharger behavior into Habitat or Medical Bay code.

## Plan

1. Add explicit MechCharger manifest holder / record constants and persisted payload.
2. Add narrow export / rollback / restore methods to `CompShuttleMechChargerOccupancy`.
3. Wire MechCharger transfer through `ShuttleHolderLaunchTransferService`.
4. Validate fail-closed launch policy when MechCharger occupants coexist with Habitat or Medical Bay occupants.
5. Export MechCharger occupants before leaving skyfaller spawn and rollback on failure.
6. Restore MechCharger occupants before `ModularShuttleIncoming.base.Impact()`.
7. Add translated failure/readiness messages.

## Progress

- 2026-05-05: Started Phase 3 implementation. Current policy is standalone
  MechCharger transfer only; concurrent Habitat / Medical Bay / MechCharger
  transfer remains fail-closed until a future generalized participant
  transaction exists.
- 2026-05-05: Added MechCharger manifest entries, comp export / rollback /
  restore, transfer-service dispatch, launch-service export and rollback, incoming
  restore-before-impact handling, launch readiness checks, and English / Chinese
  failure messages.
- 2026-05-05: Added a LaunchService preflight guard before energy is consumed or
  holder exports begin, so the fail-closed concurrency rule cannot be bypassed by
  export ordering.
- 2026-05-05: Final safety audit moved the MechCharger preflight guard before
  `TryPrepareLaunchTransfer`, avoiding even a prepared-transfer planning state on
  fail-closed MechCharger launches.

## Verification

- XML parse check passed for `About`, `Defs`, `Languages`, and `Patches` using
  UTF-8 XML parsing.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Final safety audit repeated the UTF-8 XML parse check and Release build; both
  passed.

## Decision Log

- Keep MechCharger transfer self-contained and manifest-driven so it can later
  become an `IShuttleHolderLaunchTransferParticipant` without changing payload
  identity.
- Preserve current Medical + Habitat concurrency blocker.
- Block launch if charging mechs coexist with Habitat occupants or Medical Bay
  patients. This avoids partial cross-holder rollback until a generalized
  participant transaction is implemented.

## Outcome

- Phase 3 standalone MechCharger launch transfer is implemented and build-clean.
  Charging mechs now export to the launch handoff, roll back to the charging
  holder on failed preparation / skyfaller failure, and restore before incoming
  impact when MechCharger occupants are the only active holder occupants.
