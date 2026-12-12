# Shuttle Holder Transfer Handler Implementation Phase 7 ExecPlan

## Goal

Move non-Habitat holder transfer preflight/export/rollback core implementations
from `ShuttleHolderLaunchTransferService` into the MedicalBay, MechCharger, and
PrisonCell handlers while preserving gameplay behavior, static facade API
signatures, manifest semantics, rollback/recovery behavior, save data, XML, and
defs.

## Scope

This plan does:

- Move MedicalBay `CanUse`, export, rollback, and rollback-with-recovery core
  method bodies into `MedicalBayHolderTransferHandler`.
- Move MechCharger `CanUse`, export, rollback, and rollback-with-recovery core
  method bodies into `MechChargerHolderTransferHandler`.
- Move PrisonCell `CanUse`, export, rollback, and rollback-with-recovery core
  method bodies into `PrisonCellHolderTransferHandler`.
- Keep `ShuttleHolderLaunchTransferService` public/internal static API and Core
  methods as thin wrappers.
- Expose only the small handoff rollback quarantine helpers needed by migrated
  rollback-with-recovery paths as internal static transitional seams.

This plan does not:

- Move incoming restore methods or incoming restore orchestration.
- Move Habitat living/joy/mixed export, rollback, restore, or mixed restore plan
  implementation.
- Rewrite quarantine, recovery, manifest mutation, or rollback behavior.
- Change XML, defs, translation keys, save keys, or Scribe data.
- Refactor controller, UI, WeaponRuntime, ShieldVisual, or external module
  read ports.

## Progress

- 2026-05-19: Started Phase 7 scan of MedicalBay, MechCharger, PrisonCell
  service core methods, handlers, preflight seam, coordinator seam, and handoff
  quarantine helpers.
- 2026-05-19: Moved MedicalBay preflight, export, rollback, and
  rollback-with-recovery core implementations into
  `MedicalBayHolderTransferHandler`; service Core methods now forward to the
  handler.
- 2026-05-19: Moved MechCharger preflight, export, rollback, and
  rollback-with-recovery core implementations into
  `MechChargerHolderTransferHandler`; service Core methods now forward to the
  handler.
- 2026-05-19: Moved PrisonCell preflight, export, rollback, and
  rollback-with-recovery core implementations into
  `PrisonCellHolderTransferHandler`; service Core methods now forward to the
  handler.
- 2026-05-19: Exposed only the three handoff rollback quarantine helpers needed
  by migrated rollback-with-recovery handlers as internal static transitional
  seams.
- 2026-05-19: Confirmed Phase 7 handler project includes, Core thin wrappers,
  incoming restore ownership, and minimal quarantine helper access; added smoke
  test checklist.

## Smoke Test Checklist

- MedicalBay normal preflight result is unchanged.
- MedicalBay + Habitat concurrency result is unchanged.
- MedicalBay + full holder concurrency result is unchanged.
- MedicalBay export still uses `TryExportPatientsForLaunch`.
- MedicalBay rollback still uses `TryRollbackPatientLaunchExport`.
- MedicalBay rollback-with-recovery still quarantines remaining committed
  handoff pawns to MedicalBay staging.
- MechCharger default preflight result is unchanged.
- MechCharger habitat / medical / full concurrency results are unchanged.
- MechCharger export still uses `TryExportChargingMechsForLaunch`.
- MechCharger rollback still uses `TryRollbackChargingMechLaunchExport`.
- MechCharger rollback-with-recovery still quarantines remaining handoff mechs
  to emergency recovery.
- PrisonCell active known transaction manifest rule is unchanged.
- PrisonCell export still uses `TryExportPrisonersForLaunch`.
- PrisonCell rollback still uses `TryRollbackPrisonerLaunchExport`.
- PrisonCell rollback-with-recovery still quarantines remaining handoff prisoners
  to emergency recovery.
- `MarkManifestFailed` timing is unchanged.
- `failureReason` / `notice` text is unchanged.
- DevMode log text is unchanged.
- Incoming restore still routes through original service methods.
- Habitat export/rollback/restore is unchanged.

## Verification

- 2026-05-19: Confirmed service Core wrappers for MedicalBay, MechCharger, and
  PrisonCell now return through their corresponding handlers.
- 2026-05-19: Confirmed non-Habitat handlers no longer call back into migrated
  service Core methods; Habitat handler remains a Phase 6 thin wrapper by
  design.
- 2026-05-19: Confirmed the three non-Habitat handler files remain in the
  explicit `Source/CMC_Shuttle_Extension.csproj` compile list.
- 2026-05-19: Confirmed incoming restore methods remain in
  `ShuttleHolderLaunchTransferService` partials and were not migrated.
- 2026-05-19: Confirmed only the three handoff quarantine helpers are internal;
  incoming-source quarantine helpers remain private.
- 2026-05-19: Ran
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  successfully with 0 warnings and 0 errors.
- 2026-05-19: Re-ran the same Release build after Phase 7 cleanup/checklist
  updates; build succeeded with 0 warnings and 0 errors.

## Decision Log

- Keep service Core method names as thin wrappers so Phase 6 callers and
  preflight/coordinator seams remain stable.
- Do not migrate incoming restore methods because they depend on incoming source
  quarantine, recovery status selection, and manifest failure semantics that are
  outside this phase.
- Keep incoming restore quarantine/status helpers private; only handoff
  quarantine helpers used by export rollback recovery were widened to internal.

## Outcome

- Phase 7 moved non-Habitat holder transfer preflight/export/rollback core
  implementations into holder-specific handlers while preserving facade APIs and
  leaving incoming restore and Habitat transaction details untouched. Release
  build passes.
