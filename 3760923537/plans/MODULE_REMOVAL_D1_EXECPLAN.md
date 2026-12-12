# Module Removal D1 ExecPlan

## Goal

Replace instant module removal from the V2 assembly UI with a durable deconstruction
workflow. Removal creates progress, blocks conflicting slot actions, completes only after
revalidating removal safety, then refunds about half of the module construction cost.

## Scope

- Add durable module removal records in runtime state.
- Add Start/Cancel module removal commands.
- Advance removal progress from `ShuttleController.Tick()`.
- On completion, reuse assembly mutation and runtime removal notification boundaries.
- Refund 50% of `constructionCostList` into shuttle cargo when possible, otherwise drop near
  the shuttle without losing materials.

## Out Of Scope

- Pawn jobs.
- Module-specific behavior changes.
- Cargo consumption behavior changes.
- Construction system semantic changes.
- Segment deconstruction.

## Progress

- [x] Add durable removal state/service and refund helpers.
- [x] Wire start/cancel commands and controller tick.
- [x] Expose removal progress in read model and UI.
- [x] Add translations/csproj entries.
- [x] Build validation.
- [x] Content validation.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- Removal is runtime state, not AssemblyState topology. The module remains installed while
  deconstruction is in progress.
- D1 uses shuttle-internal progress only. Pawn construction/deconstruction jobs are deferred.
- Refunds use module construction costs at 50%, rounded down.
- Only one module removal can be active per shuttle in D1. This keeps refund recovery and UI
  messaging simple; parallel deconstruction can be revisited later if needed.
- If cargo deposit cannot accept refund items, D1 drops them near the shuttle. If no map/drop
  target is available, the refund owner stays in runtime state and retries later.
- MechCharger occupancy is guarded directly in the removal service because MechCharger uses a
  holder comp rather than the built-in module runtime registry.

## Outcome

D1 implementation is complete at static validation level. Gameplay smoke has not been run in
RimWorld in this session.
