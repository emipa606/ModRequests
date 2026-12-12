# P2-B5 Habitat Launch Transfer Partial Split ExecPlan

## Goal

Reduce `Source/Comps/Habitat/CompShuttleHabitatOccupancy.LaunchTransfer.cs` file complexity by moving launch-transfer responsibilities into partial files without changing `ThingOwner` transfer order, launch manifest entry ordering, rollback/restore behavior, debug export behavior, `TransferPhase` values, or public/internal method signatures.

## Scope

This plan does:

- Move existing Habitat launch-transfer methods into focused `Source/Comps/Habitat/LaunchTransfer/CompShuttleHabitatOccupancy.LaunchTransfer.*.cs` partial files.
- Keep the original launch-transfer partial file as a small seam file.
- Update the old-style csproj compile list.

This plan does not:

- Introduce a transaction service object.
- Change manifest entry type/kind/constants.
- Change failure/notice text.
- Change pawn, food, joy record mutation timing.
- Move or redesign existing plan helper types already housed in `CompShuttleHabitatOccupancy.Types.cs`.

## Progress

- 2026-05-14: Started P2-B5 Habitat launch transfer partial split.
- 2026-05-14: Moved Habitat launch-transfer methods into focused `LaunchTransfer` partial files.
- 2026-05-14: Updated old-style csproj compile list for the new partial files.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Use partial files first; defer `HabitatLaunchTransferTransaction` extraction to P2-C after partial boundaries stabilize.
- Kept the existing plan/transaction helper types in `CompShuttleHabitatOccupancy.Types.cs`; no new PlanTypes partial was needed for this file.
- Added a focused `ExportJoy` partial because the source file already had a distinct joy-only export path.
- Moved method bodies verbatim by responsibility; no service extraction or behavior changes in this pass.

## Outcome

- P2-B5 split is complete. The original launch-transfer file now acts as a small seam file, while entry points, living export, mixed export, joy export, rollback, restore, manifest helpers, and validation live in focused partial files.
