# D2 Module Removal Worker Job ExecPlan

## Goal

Module removal keeps the D1 durable record, refund, blocker, save/load, and UI progress model, but progress is no longer advanced by shuttle tick. A colonist construction job must add removal work at the shuttle interaction cell.

## Progress

- [x] Stop automatic removal work gain in `ShuttleModuleRemovalService.Tick`.
- [x] Add a service/controller API for pawn-applied removal work.
- [x] Add `CT_Shuttle_DeconstructModule` job and job driver.
- [x] Add a minimal UI command to assign an available worker.
- [x] Validate build and content.
- [x] Extend the active removal record to support segment removals as work-driven orders.
- [x] Route segment removal through the worker/removal service instead of direct UI mutation.
- [x] Add low-frequency construction/removal/repair sparks and work sounds during pawn work.
- [x] 2026-05-30: Add a Construction WorkGiver so active module/segment removal orders are picked up automatically by eligible colonists.

## Decision Log

- One active removal record per shuttle remains the durable target truth. The worker job targets the shuttle host; the job driver resolves the active removal record at tick time instead of serializing a string module ID into `Job`.
- D1 refund and blocker logic remains owned by `ShuttleModuleRemovalService`.
- First version uses manual UI assignment and does not add a WorkGiver.
- 2026-05-12: Segment removal now reuses the same active removal bucket with a target kind rather than adding a second runtime root. The final segment mutation still calls `ShuttleAssemblyMutationController.RemoveSegment(...)` after pawn work completes.
- 2026-05-12: Work effects are emitted from pawn work paths, not from UI clicks or final mutation methods, and are gated by tick interval to avoid per-tick sound/fleck spam.
- 2026-05-30: Player testing showed that requiring the extra `Work` click after starting removal is not the desired gameplay. Keep the manual assign button as a force/backup command, but add a normal `WorkGiver_Scanner` under Construction so pawn AI can discover active removal records on its own.
- 2026-05-30: The WorkGiver reuses the existing `CT_Shuttle_DeconstructModule` job and `JobDriver_DeconstructShuttleModule`; it does not change removal validation, refund handling, one-active-removal state, progress math, or completion mutation.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after segment removal/work effect changes.
- 2026-05-30: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after adding the automatic removal WorkGiver.
- 2026-05-30: `git diff --check` passed with existing line-ending warnings only.
- 2026-05-30: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed after adding `WorkGiverDefs_ModuleRemoval.xml`.

## Outcome

D2 now requires a pawn job to advance module removal work. The removal service still owns completion, blockers, refund creation/deposit/drop, refund-pending recovery, and save/load state.

2026-05-12 update: The same worker-driven removal path now covers optional segment removals. Segment removal creates a pending removal record, shows progress/cancel/assign controls in the V2 main page, applies about 50% construction-material refund on completion, and only removes the segment through the assembly mutation controller after pawn work finishes.

2026-05-30 update: Starting a module or segment removal now creates a normal Construction work opportunity. Eligible colonists can automatically take `CT_Shuttle_DeconstructModule` jobs from the work system, while the existing UI `Work` button remains available for explicit assignment.
