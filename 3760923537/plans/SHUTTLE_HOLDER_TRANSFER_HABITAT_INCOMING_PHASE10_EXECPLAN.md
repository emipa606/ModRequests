# Shuttle Holder Transfer Habitat Incoming Phase 10 ExecPlan

## Goal

Move the Habitat incoming restore outer implementation into
`HabitatHolderTransferHandler` while preserving gameplay behavior, high-level
incoming restore order, fallback eject/quarantine behavior, manifest mutation,
logging, XML, defs, and save data.

## Scope

This plan does:

- Move `TryRestoreHabitatBeforeIncomingImpact` implementation into the Habitat
  handler behind a service wrapper.
- Move the Habitat incoming fallback resolution helpers into the Habitat
  handler.
- Move the small fallback-only dining manifest lookup/validation helpers into
  the Habitat handler.
- Keep `HabitatIncomingRestoreResult` and `HabitatIncomingRestoreStatus` in the
  service type area.

This plan does not:

- Move `TryRestoreBeforeIncomingImpactCore`.
- Move `HolderIncomingRestoreCoordinator` orchestration.
- Move or refactor `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs`.
- Move Habitat restore plan builders, dining food allocation, mixed restore
  transaction, rollback moved restore pawns, or DevTest restore logic.
- Touch MedicalBay, MechCharger, PrisonCell handlers, Controller, UI,
  WeaponRuntime, ShieldVisual, XML, defs, translation keys, save keys, or
  Scribe state.

## Progress

- 2026-05-19: Started scan of Habitat incoming restore outer implementation,
  fallback helper locations, recovery partial, handler seam, and occupancy
  restore boundaries.
- 2026-05-19: Moved `TryRestoreHabitatBeforeIncomingImpact` implementation
  into `HabitatHolderTransferHandler` behind the existing service call point.
- 2026-05-19: Moved Habitat incoming fallback resolution, map eject/recovery,
  holder recheck, and dining manifest pair validation helpers into the Habitat
  handler.
- 2026-05-19: Removed the service-only fallback enum partial after moving it as
  a private handler implementation detail.
- 2026-05-19: Rechecked the service wrapper, handler fallback methods, access
  levels, and untouched occupancy restore transaction files during Phase 10
  closeout.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- Confirmed `TryRestoreBeforeIncomingImpactCore` remains in
  `ShuttleHolderLaunchTransferService.IncomingRestore.cs`.
- Confirmed `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs` was not
  modified.
- Confirmed `TryRestoreLivingFromLaunchStaging`,
  `TryRestoreJoyFromLaunchStaging`, and `TryRestoreMixedFromLaunchStaging`
  remain in the Habitat occupancy restore partial.
- Smoke checklist:
  - Habitat incoming restore with no manifest entries returns a `None` result.
  - Habitat incoming restore order in `TryRestoreBeforeIncomingImpactCore`
    unchanged.
  - Living/joy classification still uses the same manifest holder kinds.
  - Habitat incoming restore living-only path still calls
    `TryRestoreLivingFromLaunchStaging`.
  - Habitat incoming restore joy-only path still calls
    `TryRestoreJoyFromLaunchStaging`.
  - Habitat incoming restore mixed path still calls
    `TryRestoreMixedFromLaunchStaging`.
  - Restore path selection remains mixed > living > joy.
  - Direct `AllRestored` result behavior unchanged.
  - Direct restore success still returns `AllRestored`.
  - Fallback `AllRestored` still removes Habitat living and joy manifest
    entries at the same service-wrapper call point.
  - Fatal unresolved logging text unchanged.
  - Non-fatal warning logging text unchanged.
  - Fallback resolution order unchanged: holder recheck, source owners,
    Habitat living quarantine, emergency recovery, spawned map thing, final
    holder recheck, fatal unresolved.
  - Map safe-eject behavior still uses `GenPlace.TryPlaceThing` near
    `fallbackCell`.
  - Safe eject via `GenPlace` unchanged.
  - `TryRecoverTransferThing` call and recovery owner preference unchanged.
  - `TryRecoverTransferThing` fallback unchanged.
  - Dining pair validation unchanged.
  - Dining pair resolution validation unchanged.
  - `TransferPhase` and `DebugNotes` mutation text unchanged.
  - `TransferPhase` and `DebugNotes` values unchanged.
  - Restored/ejected/quarantined/fatal count aggregation unchanged.
  - Restored/ejected/quarantined/fatal counts unchanged.
  - `HabitatIncomingRestoreResult.AllowsImpact` semantics unchanged.
  - Failure reason/debug dump text unchanged.
  - Non-Habitat incoming restore unchanged.
  - `CompShuttleHabitatOccupancy` restore transaction untouched.

## Decision Log

- Keep high-level incoming restore order in
  `TryRestoreBeforeIncomingImpactCore`; service private wrapper continues to be
  the call point from that orchestration.
- Keep `HabitatIncomingRestoreResult` and `HabitatIncomingRestoreStatus` in the
  service type area because they are still consumed by high-level service
  orchestration.
- Keep the fallback resolution enum private to the Habitat handler because it is
  now only an implementation detail of migrated handler logic.

## Outcome

- Phase 10 completed as a low-risk Habitat incoming outer migration. The
  service retains the private incoming wrapper used by high-level orchestration,
  while the Habitat handler owns the direct restore selection and fallback
  eject/quarantine implementation. Occupancy restore transaction code was not
  moved or refactored.
