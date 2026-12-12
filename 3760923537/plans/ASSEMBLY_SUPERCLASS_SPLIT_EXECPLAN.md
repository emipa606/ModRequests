# Assembly Superclass Split

## Purpose / Big Picture

`ShuttleAssemblyMutationController` and `ShuttleAssemblyConstructionSystem` have grown into broad classes that mix public orchestration, validation rules, mutation execution, order starting, order completion, debug helpers, refund handling, and notification details. This refactor splits those responsibilities into smaller internal collaborators while preserving the existing command/UI/runtime entry points.

The user-visible behavior should remain unchanged: 100% removal/replacement refunds, segment replacement gating, construction orders, and disabled-module text should continue to work exactly as before.

## Scope

- Keep `ShuttleAssemblyMutationController` as the existing facade used by guards and command handlers.
- Extract segment mutation responsibilities into a dedicated collaborator.
- Extract module mutation responsibilities into a dedicated collaborator.
- Keep `ShuttleAssemblyConstructionSystem` as the existing facade used by the construction command handler and work utilities.
- Extract construction order start/completion/refund support into smaller collaborators where the dependency boundary stays clear.
- Update explicit `.csproj` compile includes for new files.

## Non-Goals

- Do not change command IDs, def names, localization keys, Scribe labels, or saved field names.
- Do not change cargo, holder transfer, launch, rollback, arrival, destruction, or emergency recovery behavior.
- Do not change the assembly mutation behavior introduced by the segment replacement/refund work.
- Do not introduce new public third-party APIs.
- Do not use partial classes as the main fix; the aim is responsibility extraction, not only file splitting.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/SEGMENT_REPLACEMENT_AND_REFUND_EXECPLAN.md`

## Architecture Constraints

- `AssemblyState` remains the installed topology source of truth.
- `RuntimeState` remains the construction/removal runtime owner.
- `ShuttleProfile` remains derived and non-persisted.
- UI continues to write only through commands.
- Command handlers and guards should not gain business logic from the extracted classes.
- Extracted collaborators must not bypass existing mutation guards, cargo-sensitive checks, or construction order lifecycle checks.

## Touched Files

- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`: reduce to facade/delegator for mutation operations.
- `Source/AssemblyState/ShuttleSegmentMutationService.cs`: segment install/remove/replace validation and execution.
- `Source/AssemblyState/ShuttleModuleMutationService.cs`: module install/remove/replace/enable validation and execution.
- `Source/AssemblyState/ShuttleAssemblyMutationRules.cs`: shared mutation safety/allocation/load-budget helpers.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionSystem.cs`: reduce by delegating start/completion details.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionOrderStarter.cs`: construction order creation/start flow.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionCompletionService.cs`: completion, final command execution, replacement refund return, completion notification.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionUtility.cs`: shared construction state/order helpers if needed.
- `Source/CMC_Shuttle_Extension.csproj`: add new compile includes.

## Migration / Save-Load Risk

No save/load schema changes are intended. No new persisted fields, Scribe labels, enum values, Def names, or XML keys should be added by this refactor.

## Implementation Plan / Milestones

### Milestone 1

- Action: Extract mutation rules/helpers and segment/module services from `ShuttleAssemblyMutationController`.
- Verification: Build compiles and public controller methods still expose the same signatures.

### Milestone 2

- Action: Extract construction order start/completion/refund helpers from `ShuttleAssemblyConstructionSystem`.
- Verification: Build compiles and construction command handler entry points remain unchanged.

### Milestone 3

- Action: Run diff hygiene, build, and content validation; update this ExecPlan.
- Verification: Commands listed below pass or failures are recorded.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

Not required for this refactor; no holder/cargo/launch behavior changed.

Recommended smoke checks remain the same as the segment replacement/refund plan:

- Remove a module/segment and confirm full refund.
- Replace a module/empty optional segment and confirm old part refund.
- Attempt segment replacement while child modules remain installed and confirm rejection.

## Progress

- [x] Identified the two oversized classes.
- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3

## Surprises & Discoveries

- `ShuttleAssemblyMutationController` currently mixes segment operations, module operations, install compatibility, allocation safety, load-budget checks, and hull stuff selection.
- `ShuttleAssemblyConstructionSystem` currently mixes order start, debug helpers, pawn work advancement, final command dispatch, replacement refund recovery, completion messages, and state lookup.
- `ShuttleRuntimeState` lives in `CeleTech.ShuttleExtension.ModularShuttle.Core`, so the shared construction utility needs the core namespace rather than profile/runtime namespaces.
- The old construction debug messages contained mojibake in source display; the refactor keeps them as developer-only messages but rewrites the two material-missing debug strings in plain ASCII English.

## Decision Log

- Preserve the existing facade classes so callers do not need broad rewiring.
- Prefer real collaborator classes over partial-class splitting.
- Split assembly mutation into `ShuttleSegmentMutationService`, `ShuttleModuleMutationService`, and `ShuttleAssemblyMutationRules`; keep `ShuttleAssemblyMutationController` as the stable facade.
- Split construction into `ShuttleAssemblyConstructionOrderStarter`, `ShuttleAssemblyConstructionCompletionService`, and `ShuttleAssemblyConstructionUtility`; keep `ShuttleAssemblyConstructionSystem` as the stable facade/coordinator.
- Keep completion refund recovery behavior in the completion service, because it belongs to the final construction transaction rather than order starting or debug/work ticking.

## Outcome / Handoff

- Current state: implemented.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after both superclass splits.
  - `git diff --check` passed; only existing LF/CRLF warnings were reported.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Behavior preserved:
  - Existing controller/system public/internal entry points remain in place.
  - No save/load fields, Scribe labels, command IDs, Def names, or localization keys were changed by this refactor.
  - No holder/cargo/launch paths were changed.
- Remaining risk: in-game smoke testing should still cover module removal, module replacement, empty optional segment replacement, and blocked segment replacement with installed child modules.
