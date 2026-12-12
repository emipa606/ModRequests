# Phase 52 - ShuttleControlProcessingPage UI Drawer Split

## Goal

Split UI-only layout and drawing helpers out of `ShuttleControlProcessingPage` while preserving processing runtime, cargo runtime, controller APIs, action router APIs, XML/Def/save keys, and click/action behavior.

## Scope

- Extracted Processing page header/status summary drawing.
- Extracted current recipe and selectable recipe panel drawing.
- Extracted workbench list/card drawing.
- Extracted processing action button drawing glue.
- Extracted Processing page UI status/tooltip/color formatting helpers.
- Kept `ShuttleProcessingPageReadModelBuilder` unchanged.
- Kept AutoWorkTable runtime, processing backend, cargo backend, and action router implementation unchanged.

## Progress

- Added `ShuttleProcessingPageHeaderDrawer`.
- Added `ShuttleProcessingRecipeQueueDrawer`.
- Added `ShuttleProcessingWorkbenchListDrawer`.
- Added `ShuttleProcessingActionPanelDrawer`.
- Added `ShuttleProcessingStatusFormatter`.
- Reduced `ShuttleControlProcessingPage` to read-model build, selection synchronization, layout orchestration, tutorial target registration, and message panel drawing.

## Behavior Preservation Checklist

- Processing page visual ordering unchanged.
- Processing panel/card dimensions unchanged.
- Processing scroll fields unchanged.
- Workbench selection behavior unchanged.
- Processing action button labels, order, tooltips, and enabled checks unchanged.
- Processing action router calls unchanged.
- Workbench ordering unchanged.
- Recipe/current bill ordering unchanged.
- Processing message panel behavior unchanged.
- Cargo snapshot/cache/runtime untouched.
- Processing runtime/backend untouched.
- Controller/action router APIs untouched.
- XML/Def/save keys untouched.

## Verification

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.

## Decision Log

- `ShuttleProcessingPageReadModelBuilder` remains in place for a later read-model phase.
- `ShuttleControlProcessingPage` keeps high-level layout and routing only.
- New helpers are `internal sealed`; no gameplay state moved.

## Outcome

Phase 52 Processing page UI drawer split completed. Processing runtime, controller/action router APIs, cargo runtime/cache, XML/Def/save keys, and read-model builder behavior were not changed by this phase.
