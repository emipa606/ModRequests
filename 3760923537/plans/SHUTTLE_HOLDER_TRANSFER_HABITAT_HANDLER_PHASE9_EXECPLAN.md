# Shuttle Holder Transfer Habitat Handler Phase 9 ExecPlan

## Goal

Move Habitat preflight, export, and rollback core implementations into
`HabitatHolderTransferHandler` while preserving gameplay behavior, manifest
semantics, failure/notice text, static service APIs, XML, defs, and save data.

## Scope

This plan does:

- Move Habitat preflight core methods into `HabitatHolderTransferHandler`.
- Move Habitat launch export core methods into `HabitatHolderTransferHandler`.
- Move Habitat launch rollback core methods into `HabitatHolderTransferHandler`.
- Keep `ShuttleHolderLaunchTransferService` Core methods as thin wrappers.
- Keep incoming restore and Habitat restore transaction implementation in the
  existing service/occupancy files.

This plan does not:

- Move `TryRestoreHabitatBeforeIncomingImpact`.
- Move `TryRestoreBeforeIncomingImpactCore`.
- Move `TryRestoreLivingFromLaunchStaging`,
  `TryRestoreJoyFromLaunchStaging`, or `TryRestoreMixedFromLaunchStaging`.
- Move Habitat restore plan builders, dining food allocation, rollback moved
  restore pawns, quarantine/recovery internals, or DevTest restore logic.
- Touch Controller, UI, WeaponRuntime, ShieldVisual, XML, defs, translation
  keys, save keys, or Scribe state.

## Progress

- 2026-05-19: Started scan of Habitat service preflight/export/rollback core,
  handler seam, preflight service, launch transfer coordinator, and Habitat
  restore boundaries.
- 2026-05-19: Moved Habitat preflight core, export core, and rollback core
  implementation into `HabitatHolderTransferHandler`.
- 2026-05-19: Left `ShuttleHolderLaunchTransferService` Habitat Core methods as
  thin wrappers to preserve the existing static API and call path.
- 2026-05-19: Kept `HolderTransferPreflightService` calling service Core
  wrappers and kept `HolderLaunchTransferCoordinator` dispatching to the
  handler.
- 2026-05-19: Rechecked service Core methods and confirmed they are thin
  wrappers after migration.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- Confirmed `TryRestoreHabitatBeforeIncomingImpact` remains in
  `ShuttleHolderLaunchTransferService.Habitat.cs`.
- Confirmed `TryRestoreBeforeIncomingImpactCore` remains in
  `ShuttleHolderLaunchTransferService.IncomingRestore.cs`.
- Confirmed Habitat restore staging methods and restore transaction helpers
  remain in the Habitat occupancy launch-transfer partials.
- Smoke checklist:
  - Habitat living preflight result unchanged.
  - Habitat joy preflight result unchanged.
  - Habitat mixed preflight result unchanged.
  - Any-supported Habitat `transferMode` classification unchanged.
  - Habitat unsupported arrival action failure key unchanged.
  - Habitat joy occupied readiness issue key unchanged.
  - Habitat living preflight active-manifest refusal unchanged.
  - Habitat joy preflight active-manifest refusal unchanged.
  - Habitat mixed preflight active-manifest refusal unchanged.
  - Habitat active manifest refusal behavior unchanged.
  - Missing `CompShuttleHolderLaunchTransferState` failure reasons unchanged.
  - Habitat missing holder transfer state failure reason unchanged.
  - Living / joy / mixed transfer mode selection unchanged.
  - Arrival action support and failure key mapping unchanged.
  - Readiness issue key mapping unchanged.
  - Export destination lookup still uses the active transporter container.
  - Living export still calls `TryExportLivingForLaunch`.
  - Joy export still calls `TryExportJoyForLaunch`.
  - Mixed export still calls `TryExportMixedForLaunch`.
  - Export failure still marks manifest failed before rollback.
  - Habitat export failure still `MarkManifestFailed` before rollback.
  - Habitat living rollback still calls `TryRollbackLivingExport`.
  - Habitat joy rollback still calls `TryRollbackJoyExport`.
  - Habitat mixed rollback still calls `TryRollbackMixedExport`.
  - Rollback source lookup and notice text unchanged.
  - Habitat rollback notice text unchanged.
  - DevMode export/rollback log text unchanged.
  - Habitat DevMode log text unchanged.
  - `TryRestoreHabitatBeforeIncomingImpact` unchanged.
  - Habitat incoming restore fallback eject/quarantine unchanged.
  - Dining food allocation / mixed restore transaction unchanged.
  - Habitat incoming restore and restore transaction unchanged.

## Decision Log

- Keep `HolderTransferPreflightService` calling service Core wrappers for this
  phase to minimize diff and preserve the existing public/internal call path.
- Keep incoming restore orchestration and Habitat restore transaction in place;
  this phase only changes where preflight/export/rollback core implementation
  lives.
- Keep `GetState` as the existing internal service seam and call it explicitly
  from the handler; no new access-level widening was needed.

## Outcome

- Phase 9 completed as a low-risk Habitat handler migration. Habitat preflight,
  export, and rollback Core implementations now live in
  `HabitatHolderTransferHandler`; service Core methods remain thin wrappers;
  incoming restore and Habitat restore transaction were not moved.
