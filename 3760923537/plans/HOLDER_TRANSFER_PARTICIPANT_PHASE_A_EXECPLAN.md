# Holder Transfer Participant Phase A ExecPlan

## Scope

Introduce a behavior-preserving holder launch transfer participant abstraction
around the existing DevTest, Habitat, Medical Bay, and MechCharger launch
transfer paths.

## Non-Goals

- Do not enable new Habitat / Medical Bay / MechCharger concurrency.
- Do not remove current fail-closed blockers.
- Do not rewrite holder comp export, rollback, or restore internals.
- Do not change refrigerated cargo, ordinary cargo, power, launch energy, or
  world travel semantics.
- Do not add Harmony.

## Plan

1. Add a narrow `IShuttleHolderLaunchTransferParticipant` adapter interface.
2. Add participant adapters that delegate to existing transfer service methods.
3. Add a transaction object that validates, exports in current order, and rolls
   back exported participants in reverse order.
4. Use the transaction in `ElectricShuttleLaunchService` for holder export and
   leaving-skyfaller rollback.
5. Keep `ShuttleLaunchValidator` and incoming restore dispatch unchanged in
   Phase A unless a behavior-preserving adapter becomes clearly safe.
6. Build and verify that current blockers remain intact.

## Progress

- 2026-05-05: Added participant interface, adapter collection, and transaction
  coordinator.
- 2026-05-05: Wired `ElectricShuttleLaunchService` to validate, export, and
  rollback holder participants through the transaction while preserving current
  order: DevTest, Habitat, Medical Bay, MechCharger.
- 2026-05-05: Left `ShuttleLaunchValidator` and incoming restore dispatch
  unchanged to avoid behavior changes in Phase A.
- 2026-05-05: Fixed transaction safety follow-up: MedicalBay dev rollback spike
  now lets the transaction perform the single rollback, and prior participant
  rollback now aggregates `HandoffsClear`.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Safety follow-up build passed with 0 warnings and 0 errors.

## Decision Log

- Habitat remains one participant with a fixed mode chosen at collection time:
  mixed, else joy, else living. Mixed is not split into living and joy
  participants.
- Medical Bay and MechCharger adapters preserve their existing recovery wrappers
  so blocked committed handoffs still stop ordinary cargo rollback.
- Incoming restore is intentionally left on the existing manifest-kind dispatch
  path for Phase A. Routing restore through participants can wait until the
  generalized concurrent transaction phase.

## Outcome

- Phase A participant abstraction is implemented and build-clean. Current
  concurrency policy remains fail-closed.
