# Shuttle Holder Transfer Habitat Handler Split Phase 11 ExecPlan

## Goal

Split the oversized `HabitatHolderTransferHandler` into focused Habitat holder
transfer helpers while preserving gameplay behavior, public/internal service
APIs, coordinator/preflight call chains, manifest semantics, failure/notice
text, logs, and save data.

## Scope

This plan does:

- Keep `HabitatHolderTransferHandler` as the existing facade.
- Move Habitat preflight/key/arrival-action logic into
  `HabitatHolderPreflightHandler`.
- Move Habitat export logic into `HabitatHolderExportHandler`.
- Move Habitat rollback logic into `HabitatHolderRollbackHandler`.
- Move Habitat incoming outer restore/fallback logic into
  `HabitatIncomingRestoreOuterHandler`.
- Add the new helper files to explicit compile includes.

This plan does not:

- Change `ShuttleHolderLaunchTransferService` public/internal static APIs.
- Change `HolderLaunchTransferCoordinator` or `HolderTransferPreflightService`
  behavior.
- Move `TryRestoreBeforeIncomingImpactCore`.
- Move or refactor `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs`.
- Move Habitat restore plan builders, dining food allocation, rollback moved
  restore pawns, DevTest restore logic, or non-Habitat handlers.
- Touch XML, defs, translation keys, save keys, or Scribe state.

## Progress

- 2026-05-19: Started scan of the Habitat handler, service wrappers, preflight
  service, and launch transfer coordinator.
- 2026-05-19: Added focused Habitat helper files for preflight, export,
  rollback, and incoming outer restore behavior.
- 2026-05-19: Reduced `HabitatHolderTransferHandler` to a facade preserving all
  existing method signatures used by service and coordinator call paths.
- 2026-05-19: Added new helper files to explicit compile includes.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  completed successfully.
- Confirmed service and coordinator call paths still target
  `HabitatHolderTransferHandler`.
- Confirmed no `using static` was introduced.
- Confirmed `CompShuttleHabitatOccupancy.LaunchTransfer.Restore.cs`,
  rollback, and restore transaction files were not modified.
- Smoke checklist:
  - `transferMode` strings remain `none`, `mixed`, `joy-only`, and
    `sleep-dining`.
  - Habitat failure/readiness key constants remain in preflight logic.
  - Active manifest refusal behavior unchanged.
  - Missing holder transfer state failure reasons unchanged.
  - Arrival action support remains in the preflight helper.
  - Export destination lookup still uses active transporter container lookup.
  - Living, joy, and mixed export still call the same Habitat occupancy export
    methods.
  - Export failure still marks manifest failed before rollback.
  - Rollback source lookup and notice text unchanged.
  - DevMode log text unchanged.
  - Habitat incoming restore path selection remains mixed > living > joy.
  - Habitat incoming fallback resolution order unchanged.
  - Dining pair validation and resolution validation remain in incoming outer
    restore logic.
  - `TransferPhase` and `DebugNotes` mutation text unchanged.
  - Restored/ejected/quarantined/fatal counts unchanged.
  - `HabitatIncomingRestoreResult.AllowsImpact` semantics unchanged.
  - `Log.Error` and `Log.Warning` text unchanged.
- Phase 11 closeout smoke checklist:
  - Habitat facade methods still expose same signatures.
  - Habitat preflight results unchanged.
  - Habitat failure key/readiness key mapping unchanged.
  - Habitat living/joy/mixed export results unchanged.
  - Habitat living/joy/mixed rollback results unchanged.
  - Habitat incoming outer restore results unchanged.
  - Habitat fallback resolution order unchanged.
  - Dining pair validation unchanged.
  - `TransferPhase` / `DebugNotes` values unchanged.
  - Habitat restore transaction untouched.
  - `HolderTransferPreflightService` and `HolderLaunchTransferCoordinator`
    call behavior unchanged.
  - `ShuttleHolderLaunchTransferService` public/internal static API unchanged.

## Decision Log

- Preserve `HabitatHolderTransferHandler` as the only class used by service and
  coordinator seams so external call paths do not change.
- Keep helper classes internal static; keep private implementation helpers
  inside their focused helper.
- Keep `HabitatIncomingRestoreResult` and `HabitatIncomingRestoreStatus` in the
  service type area; focused helpers consume them without moving result/status
  ownership.

## Outcome

- Phase 11 completed as a pure Habitat handler file-boundary split. The facade
  remains stable, focused helpers own the implementation, and no Habitat
  occupancy restore transaction code was moved.
