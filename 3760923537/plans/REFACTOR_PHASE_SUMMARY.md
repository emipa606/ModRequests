# Refactor Phase Summary

## Completed Phases

- Phase 1: UI common helpers and surface shield visual helper split.
- Phase 2: Weapon runtime system split.
- Phase 3: Shuttle controller tick pipeline split.
- Phase 4: Shuttle controller cargo/cache/read-model facade split.
- Phase 5: Shuttle controller readiness issue builder split.
- Phase 6: Shuttle holder launch transfer handler seam.
- Phase 7: MedicalBay, MechCharger, and PrisonCell export/rollback/preflight cores migrated to handlers.
- Phase 8: MedicalBay, MechCharger, and PrisonCell incoming restore migrated to handlers.
- Phase 9: Habitat preflight/export/rollback migrated to handler.
- Phase 10: Habitat incoming restore outer flow migrated to handler.
- Phase 11: Habitat holder transfer handler split by focused helpers.
- Phase 12: Habitat restore plan builder extracted.
- Phase 13: Habitat dining food allocator extracted.
- Phase 14: Habitat restore transaction runner extracted.
- Phase 15: Habitat restore committer extracted.
- Phase 16: Habitat restore rollback service extracted.
- Phase 17: Habitat joy-only restore service extracted.
- Phase 18A: Dev Habitat living local staging restore service extracted.
- Phase 18B: Dev Habitat mixed local staging restore service extracted.
- Phase 19: Habitat occupancy reconciler extracted.
- Phase 20: Habitat sleep occupancy service extracted.
- Phase 21: Habitat joy occupancy service extracted.
- Phase 22: Habitat dining occupancy service extracted.
- Phase 23: Habitat ejection service extracted.
- Phase 24: MechCharger admission, tick, and ejection services extracted.
- Phase 25: MechCharger launch transfer adapter extracted.
- Phase 26: PrisonCell admission, ejection, and reconciler services extracted.
- Phase 27: PrisonCell launch transfer adapter extracted.
- Phase 28: MedicalBay admission, ejection, and reconciler services extracted.
- Phase 29: MedicalBay launch transfer adapter extracted.
- Phase 30: Holder occupancy launch transfer carrier types moved into adapters.
- Phase 31: Cargo stack list and status formatter helpers extracted.
- Phase 32: Cargo logistics read-model builder extracted.
- Phase 33: Cargo category classifier and diagnostics extracted.
- Phase 34: Cargo bay/card builder extracted.
- Phase 35: Final compile-cleanup and docs consolidation.

## Extracted Services And Helpers

- Habitat holder transfer:
  - `HabitatHolderPreflightHandler`
  - `HabitatHolderExportHandler`
  - `HabitatHolderRollbackHandler`
  - `HabitatIncomingRestoreOuterHandler`
- Habitat launch restore:
  - `HabitatRestorePlanBuilder`
  - `HabitatDiningFoodAllocator`
  - `HabitatRestoreTransactionRunner`
  - `HabitatRestoreCommitter`
  - `HabitatRestoreRollbackService`
  - `HabitatJoyRestoreService`
  - `HabitatDevLivingLocalRestoreService`
  - `HabitatDevMixedLocalRestoreService`
- Habitat runtime occupancy:
  - `HabitatOccupancyReconciler`
  - `HabitatSleepOccupancyService`
  - `HabitatJoyOccupancyService`
  - `HabitatDiningOccupancyService`
  - `HabitatEjectionService`
- MechCharger:
  - `MechChargerOccupancyAdmissionService`
  - `MechChargerOccupancyTickService`
  - `MechChargerOccupancyEjectionService`
  - `MechChargerLaunchTransferAdapter`
- PrisonCell:
  - `PrisonCellOccupancyAdmissionService`
  - `PrisonCellOccupancyEjectionService`
  - `PrisonCellOccupancyReconciler`
  - `PrisonCellLaunchTransferAdapter`
- MedicalBay:
  - `MedicalBayOccupancyAdmissionService`
  - `MedicalBayOccupancyEjectionService`
  - `MedicalBayOccupancyReconciler`
  - `MedicalBayLaunchTransferAdapter`
- Cargo page read model:
  - `ShuttleCargoStackListBuilder`
  - `ShuttleCargoStatusFormatter`
  - `ShuttleCargoLogisticsReadModelBuilder`
  - `ShuttleCargoCategoryClassifier`
  - `ShuttleCargoCategoryDiagnostics`
  - `ShuttleCargoBayCardBuilder`

## Behavior Preservation Notes

- No XML, Def, or save key changes were made during these extraction phases.
- Scribe fields and ThingOwner persistence remain owned by their original comps.
- Shuttle holder transfer service and handler public/internal APIs remain stable.
- Cargo snapshot, cargo cache, controller, and gameplay state ownership remain unchanged.
- Launch transfer manifest mutation, rollback, recovery, debug notes, and notice/log text were preserved during extraction.
- Cargo page read-model helpers remain display-only and do not mutate cargo runtime state.

## Known Next Candidates

- Medical procedure runtime, auto-feed, and tending flows.
- Remaining UI pages and read-model builders.
- Shield fallback visual renderer.
- Weapon profiler formatting and counters.

## Final Verification Checklist

- [x] Release build passes.
- [x] `git diff --check` passes.
- [x] No generated duplicate compile include.
- [x] No unintended XML, Def, or save key changes.
- [x] `Assemblies/CeleTech_Shuttle.dll` is updated by Release build.
