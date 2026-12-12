# Phase 43A DefensePage Stale Helper Cleanup ExecPlan

## Goal

Confirm and clean stale helper methods from `ShuttleControlDefensePage` without changing gameplay, controller/read-model/action router APIs, UI layout/drawing behavior, XML, Defs, or save keys.

## Scope

- Re-scan `ShuttleControlDefensePage` and `Source/UI/V2/DefensePage/*`.
- Confirm the listed stale helper candidates have no active `ShuttleControlDefensePage` call sites.
- Do not alter active page orchestration, drawer calls, tutorial target registration, message drawing, selection behavior, or action routing.

## Progress

- [x] Scanned stale helper candidates.
- [x] Confirmed `ShuttleControlDefensePage` no longer contains the metric wrapper candidates.
- [x] Confirmed `GetNotWiredTooltip` references remain only in `ShuttleDefensePageHeaderDrawer`, where they are active and not part of this cleanup.
- [x] Confirmed `DrawPlaceholderActionButton` is absent from `ShuttleControlDefensePage`.
- [x] Run `git diff --check`.
- [x] Run Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- No additional source cleanup was needed in Phase 43A because the stale Defense page helpers were removed during the immediately preceding Defense shield panel extraction before this standalone tracking plan was added.
- `ShuttleDefensePageHeaderDrawer.GetNotWiredTooltip` is retained because it has active header command tooltip call sites.

## Outcome

- `ShuttleControlDefensePage` contains none of the stale metric helpers and no `DrawPlaceholderActionButton` / `GetNotWiredTooltip` candidate.
- Active Defense page orchestration was not changed in this phase.
- Release build and whitespace check pass.
