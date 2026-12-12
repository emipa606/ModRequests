# Shuttle Holder Transfer Incoming Restore Phase 8 ExecPlan

## Goal

Move non-Habitat incoming restore implementations for MedicalBay, MechCharger,
and PrisonCell into their holder handlers while preserving gameplay behavior,
static facade API signatures, incoming restore order, manifest semantics,
quarantine/recovery behavior, save data, XML, and defs.

## Scope

This plan does:

- Move `TryRestoreMedicalBayPatientsBeforeImpact` implementation into
  `MedicalBayHolderTransferHandler`.
- Move `TryRestoreMechChargerBeforeIncomingImpact` implementation into
  `MechChargerHolderTransferHandler`.
- Move `TryRestorePrisonCellPrisonersBeforeImpact` implementation into
  `PrisonCellHolderTransferHandler`.
- Keep the same static methods on `ShuttleHolderLaunchTransferService` as thin
  wrappers.
- Widen only the incoming quarantine/status helpers directly needed by these
  migrated handlers.

This plan does not:

- Move `TryRestoreBeforeIncomingImpactCore` or incoming restore orchestration.
- Move `TryRestoreHabitatBeforeIncomingImpact` or any Habitat restore
  transaction/detail.
- Move DevTest restore logic, Habitat dining food allocation, or Habitat mixed
  restore planning.
- Change XML, defs, translation keys, save keys, or Scribe data.
- Refactor controller, UI, WeaponRuntime, ShieldVisual, or external module read
  ports.

## Progress

- 2026-05-19: Started Phase 8 scan of non-Habitat incoming restore methods,
  handlers, incoming restore orchestration, and recovery/quarantine helpers.
- 2026-05-19: Moved MedicalBay, MechCharger, and PrisonCell incoming restore
  implementations into their holder handlers.
- 2026-05-19: Left the service incoming restore methods as thin wrappers and
  kept high-level incoming restore orchestration in
  `TryRestoreBeforeIncomingImpactCore`.
- 2026-05-19: Widened only the non-Habitat incoming quarantine/status helpers
  needed by the migrated handlers, with Phase 8 seam comments.
- 2026-05-19: Replaced handler-local `GetState` helpers with explicit
  `ShuttleHolderLaunchTransferService.GetState` calls so the handler dependency
  stays visible.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- Confirmed `TryRestoreBeforeIncomingImpactCore` still owns incoming restore
  order.
- Confirmed `TryRestoreHabitatBeforeIncomingImpact` and Habitat restore details
  remain in the service partial.
- Smoke checklist:
  - MedicalBay incoming restore still calls
    `TryRestorePatientsFromLaunchStaging`.
  - MedicalBay incoming restore success path unchanged.
  - MedicalBay missing comp quarantine path unchanged.
  - MedicalBay untyped source owner quarantine path unchanged.
  - MedicalBay restore failure quarantine path unchanged.
  - MedicalBay reservation release after quarantine unchanged.
  - MedicalBay failure paths still use incoming quarantine fallback and
    reservation release.
  - MechCharger incoming restore still calls
    `TryRestoreChargingMechsFromLaunchStaging`.
  - MechCharger incoming restore success path unchanged.
  - MechCharger missing comp emergency recovery path unchanged.
  - MechCharger untyped source owner emergency recovery path unchanged.
  - MechCharger restore failure emergency recovery path unchanged.
  - MechCharger failure paths still use emergency recovery quarantine.
  - PrisonCell incoming restore still calls
    `TryRestorePrisonersFromLaunchStaging`.
  - PrisonCell incoming restore success path unchanged.
  - PrisonCell missing comp emergency recovery path unchanged.
  - PrisonCell untyped source owner emergency recovery path unchanged.
  - PrisonCell restore failure emergency recovery path unchanged.
  - PrisonCell failure paths still use emergency recovery quarantine.
  - Missing comp/source-owner failure handling remains holder-specific.
  - Failure status/reason assignment remains unchanged.
  - `failureReason`, `Log.Error`, `Log.Warning`, and DevMode `Log.Message`
    text unchanged.
  - `TryRestoreBeforeIncomingImpactCore` order unchanged.
  - Manifest phase/debug note mutation remains in existing helper paths.
  - Habitat incoming restore unchanged.
  - Habitat restore transaction remains unchanged.

## Decision Log

- Keep high-level incoming restore order in
  `TryRestoreBeforeIncomingImpactCore`; handlers only own holder-specific restore
  implementation.
- Do not expose Habitat restore helpers. Any access-level widening is limited to
  MedicalBay/MechCharger/PrisonCell incoming quarantine/status helper seams.
- Keep `ShuttleHolderLaunchTransferService` static incoming restore methods as
  compatibility wrappers so existing callers and coordinator seams do not change.

## Outcome

- Phase 8 completed as a low-risk non-Habitat incoming restore handler
  migration. MedicalBay, MechCharger, and PrisonCell restore implementations now
  live in their handlers; service methods remain thin wrappers; Habitat restore
  and high-level incoming orchestration were not moved.
