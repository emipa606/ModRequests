# Shuttle Holder Transfer Handler Seam Phase 6 ExecPlan

## Goal

Establish low-risk handler/coordinator seams around
`ShuttleHolderLaunchTransferService` while preserving existing holder transfer
gameplay behavior, static API signatures, manifest semantics, recovery behavior,
save data, XML, and defs.

## Scope

This plan does:

- Add holder transfer coordinators and thin holder-type handlers under
  `Source/Launch/HolderTransfer/`.
- Keep `ShuttleHolderLaunchTransferService` as the stable static facade.
- Route low-risk `Needs*`, `CanUse*`, supported arrival action, readiness-key,
  export, rollback, and incoming-restore facade calls through the new seam.
- Keep complex restore, rollback, quarantine, transaction, and manifest mutation
  implementation in the existing service partials.
- Update the explicit project file compile list for the new helper files.

This plan does not:

- Change XML, defs, translation keys, save keys, or Scribe data.
- Change public/internal static API signatures.
- Split `CompShuttleHabitatOccupancy.LaunchTransfer.Restore`.
- Rewrite restore transaction, rollback, quarantine, preflight, or manifest
  semantics.
- Refactor controller, UI, WeaponRuntime, ShieldVisual, or external module
  read ports.

## Progress

- 2026-05-19: Started Phase 6 scan of holder transfer service partials,
  holder transfer state, and holder occupancy launch-transfer entry points.
- 2026-05-19: Added `HolderTransferPreflightService`,
  `HolderLaunchTransferCoordinator`, `HolderIncomingRestoreCoordinator`, and
  holder-specific handler thin wrappers for Habitat, MedicalBay, MechCharger,
  and PrisonCell.
- 2026-05-19: Kept `ShuttleHolderLaunchTransferService` as the static facade and
  routed low-risk Needs/CanUse/arrival/readiness/export/rollback entry points
  through the new seam.
- 2026-05-19: Left complex transaction, restore, rollback, quarantine, recovery,
  and manifest mutation implementations in the existing service partials as
  internal core methods.
- 2026-05-19: Added the new coordinator/handler files to the explicit project
  compile list.
- 2026-05-19: Added seam boundary comments and the Phase 6 smoke test checklist.

## Smoke Test Checklist

- Habitat living transfer preflight result is unchanged.
- Habitat joy transfer preflight result is unchanged.
- Habitat mixed transfer preflight result is unchanged.
- MedicalBay transfer preflight result is unchanged.
- MedicalBay + Habitat concurrency result is unchanged.
- MedicalBay + Habitat + Mech unsupported/all-three branch result is unchanged.
- MechCharger default / habitat / medical / full concurrency results are
  unchanged.
- PrisonCell prisoner transfer preflight result is unchanged.
- Unsupported arrival action failure key is unchanged.
- Habitat joy occupied readiness key is unchanged.
- Holder active manifest failure reason is unchanged.
- Export Habitat living/joy/mixed still calls the original core transaction.
- Export MedicalBay/MechCharger/PrisonCell still calls the original core
  transaction.
- Rollback Habitat/MedicalBay/MechCharger/PrisonCell still calls the original
  core transaction.
- Incoming restore still goes through the original
  `TryRestoreBeforeIncomingImpactCore`.
- Quarantine/recovery behavior is unchanged.
- Manifest phases and `DebugNotes` are unchanged.

## Verification

- 2026-05-19: Confirmed the new files are present in
  `Source/CMC_Shuttle_Extension.csproj`.
- 2026-05-19: Confirmed facade wrappers route through the new coordinator or
  preflight seam while implementation core methods remain in the original
  service partials.
- 2026-05-19: Ran
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  successfully with 0 warnings and 0 errors.
- 2026-05-19: Re-ran the same Release build after Phase 6 seam comments and
  smoke checklist updates; build succeeded with 0 warnings and 0 errors.

## Decision Log

- Use thin wrapper coordinators/handlers first. Complex implementation bodies
  stay in their existing partial files as internal core methods where a seam
  needs to call them.
- `HolderIncomingRestoreCoordinator` is deliberately a first-step seam over the
  existing incoming restore core. Full manifest-entry dispatch remains in the
  original partial because it includes manifest clearing, recovery/quarantine
  status selection, dev-test handling, and Habitat restore fallback behavior.

## Outcome

- Phase 6 now has holder transfer coordinator/handler seams without changing
  static API signatures or moving durable state. The service facade remains the
  public/internal entry point, while handlers provide holder-kind boundaries for
  future lower-risk splits.
