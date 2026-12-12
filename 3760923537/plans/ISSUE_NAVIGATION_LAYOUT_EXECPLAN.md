# Issue Navigation And Row Layout Fix

## Purpose / Big Picture

Fix V3 issue actions so clicking an issue action reliably navigates to the intended page, segment, module, or cargo bay. Stabilize issue row layout so rows do not visually change width or card shape when only some issues have actions.

## Scope

- Resolve issue navigation targets against the current V3 read model.
- Keep assembly navigation focused on segment slot IDs and module slot IDs used by V3 page state.
- Stabilize V3 shared issue row layout.
- Preserve read-model driven UI boundaries.

## Non-Goals

- No changes to assembly/runtime/profile persistence.
- No cargo, holder transfer, launch transaction, rollback, or recovery changes.
- No redesign of the issue model or page layout beyond the broken navigation and row stability.
- No new public third-party API.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Historical V2 issue router from git history is reference only.

## Architecture Constraints

- UI may write only UI page state for navigation and focus.
- Issue read models remain read-only projections.
- Navigation handlers must not mutate `AssemblyState`, `RuntimeState`, cargo backends, or holder contents.

## Touched Files

- `Source/UI/Common/Issues/ShuttleIssueSlotReferenceResolver.cs`: expose model-aware slot resolution for navigation.
- `Source/UI/Common/Issues/ShuttleIssueNavigationTargetFactory.cs`: build V3-compatible navigation targets from references.
- `Source/UI/Common/Issues/ShuttleCurrentSourceIssuesBuilder.cs`: use model-aware navigation targets.
- `Source/UI/Common/Issues/ShuttleLaunchChecklistDiagnosticsBuilder.cs`: use model-aware navigation targets for launch diagnostics.
- `Source/UI/ShuttleControl/Shell/Messages/ShuttleIssueNavigationHandler.cs`: add final fallback resolution before writing UI focus state.
- `Source/UI/ShuttleControl/Shared/V3SharedMessageRowDrawer.cs`: reserve stable action area and fixed row sizing.

## Migration / Save-Load Risk

No save/load risk. This task changes only transient UI read-model navigation and drawing behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add model-aware segment/module reference resolution helpers.
- Verification: build.

### Milestone 2

- Action: Use resolved targets when building current and launch issue rows; harden handler fallback.
- Verification: build and content validation.

### Milestone 3

- Action: Keep issue row geometry stable regardless of action presence.
- Verification: diff check and visual reasoning.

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

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Investigated current V3 issue row and navigation flow.
- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3

## Surprises & Discoveries

- `ShuttleIssueChromeDrawer` still exists but is not used by the active V3 message panel path.
- The active V3 path builds `CurrentIssues` and `LaunchDiagnostics` every context fill, then adapts them into shared rows.
- Assembly issue references can be segment slot IDs, segment instance IDs, module slot IDs, module instance IDs, or composite references, while V3 page selection needs segment slot IDs plus module slot IDs.

## Decision Log

- Resolve navigation references in the issue/read-model layer and also in the handler as a fallback, so stale or instance-based targets do not silently fail.
- Reserve the shared message row action area at fixed widths for all rows on sufficiently wide panels, so rows with and without action buttons use the same text geometry.

## Outcome / Handoff

- Current state: implementation complete.
- Verification: `git diff --check`, Release `dotnet build`, and `tools\Test-ShuttleModContent.ps1` passed.
- Next step: manually click an assembly/module issue action in-game to confirm the focused segment or module is selected and highlighted.
