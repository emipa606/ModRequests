# Phase 53 - ShuttleProcessingPageReadModelBuilder Split

## Goal

Split Processing page read-model assembly helpers out of `ShuttleProcessingPageReadModelBuilder` without changing gameplay, runtime, controller/action router APIs, XML/Def/save keys, UI drawing behavior, or read-model field semantics.

## Scope

- Extract workbench read-model construction.
- Extract selected/current recipe bill placeholder construction.
- Extract selectable recipe and ingredient display construction.
- Extract summary metric construction.
- Extract shared read-model status/text/tooltip helpers.
- Keep `ShuttleProcessingPageReadModelBuilder.Build(...)` as the stable entry point and orchestration layer.

## Progress

- Added `ShuttleProcessingWorkbenchReadModelBuilder`.
- Added `ShuttleProcessingBillReadModelBuilder`.
- Added `ShuttleProcessingRecipeReadModelBuilder`.
- Added `ShuttleProcessingMetricReadModelBuilder`.
- Added `ShuttleProcessingReadModelFormatter`.
- Updated `ShuttleProcessingPageReadModelBuilder` to orchestrate the helpers.

## Behavior Preservation Checklist

- Workbench ordering unchanged.
- Selected workbench resolution unchanged.
- Current recipe/bill placeholder fields unchanged.
- Recipe ordering unchanged.
- Recipe availability and ingredient summaries unchanged.
- Metric ordering unchanged.
- Status keys unchanged.
- Severity keys unchanged.
- Labels and tooltips unchanged.
- Null/fallback behavior unchanged.
- UI drawers untouched.
- AutoWorkTable runtime untouched.
- Processing backend untouched.
- Cargo backend/runtime untouched.
- Controller/action router APIs untouched.
- XML/Def/save keys untouched.

## Verification

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.

## Decision Log

- Kept carrier DTOs in `ShuttleProcessingPageReadModel.cs`.
- New helpers are `internal sealed`; no gameplay state moved.
- Formatter methods are internal only for Processing read-model helper collaboration.

## Outcome

Phase 53 Processing page read-model builder split completed. Processing runtime/backend, cargo runtime, controller/action router APIs, UI drawing behavior, XML/Def/save keys, and read-model DTO semantics were not changed by this phase.
