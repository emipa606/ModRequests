# Load Cargo UI Density And Batch Polish ExecPlan

## Purpose / Big Picture

Make the V3 Load Cargo dialog faster to operate without changing what may be
loaded or how a confirmed manifest reaches the vanilla transporter queue. The
player-visible result is a shuttle-control-sized dialog with two dense columns,
a compact always-visible mass summary, and one contextual batch menu that acts
only on the currently visible search/tab result.

## Scope

- Match the Load Cargo dialog's responsive opening size to the main shuttle
  control dialog.
- Replace the three-column body with Available and Selected columns.
- Move essential count/mass/readiness information into a compact horizontal
  summary/footer area.
- Reduce candidate and selected row height while preserving icon, identity,
  quantity, mass, destination/admission tooltip, and quantity adjustment.
- Add a single batch menu for the current filtered result:
  select all, fit to remaining capacity, set each entry to a requested count,
  clear the current result, clear all selections, and undo the last batch edit.
- Add English and Simplified Chinese text for the new controls and feedback.
- Preserve existing visible-row drawing, cached search results, hover-only
  tooltip construction, and compact-icon safeguards.

## Non-Goals

- Do not change load candidate admission, pawn/corpse eligibility, cargo-region
  filters, refrigerated auto-transfer filters, or destination policy.
- Do not change `CompTransporter.leftToLoad`, loading Lords, hauling jobs,
  queued-load replacement, or queue append behavior.
- Do not change cargo backend transactions, holder transfer, launch transfer,
  rollback, recovery, save/load, or third-party APIs.
- Do not add saved manifests, automatic travel-supply presets, or persisted UI
  state in this pass.
- Do not create a shared window superclass or a broad cargo UI superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `Docs/UI/V3MigrationBoundary.md`
- `Docs/Performance/CargoUI.md`
- `plans/HOTFIX_CARGO_LOAD_01_V3_DRAW_PATH_PERF_GUARD_EXECPLAN.md`
- `plans/LOAD_CARGO_V2_PERFORMANCE_EXECPLAN.md`
- User-approved Load Cargo layout and batch-operation proposal from 2026-07-19.

## Architecture Constraints

- Batch operations mutate only transient `TransferableOneWay.CountToTransfer`
  selection intent owned by the dialog/selection model.
- Confirmed loading continues through `IShuttleCargoLoadUIActions`; the UI must
  not access transporter contents or `leftToLoad`.
- The cargo backend remains the final admission/capacity/queue authority.
- Search/filter state, undo snapshots, scroll positions, and menu state are
  transient UI state and are not persisted.
- New responsibilities stay focused: the dialog owns layout/orchestration, the
  available panel owns visible scope, the selection model owns selection
  invariants, and a small batch helper owns multi-row UI selection edits.
- Existing V3 draw-path performance guards remain in place.

## Touched Files

- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`: responsive
  size, two-column layout, compact summary placement, and batch orchestration.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadDialogStyle.cs`: dense layout
  constants and shared compact control helpers.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailablePanel.cs`: compact
  toolbar/list geometry, filtered-scope snapshot, and batch-menu entry.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailableRowDrawer.cs`: dense
  vanilla-like candidate row.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectedPanel.cs`: dense selected
  manifest rows and clear-all entry.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSummaryPanel.cs`: horizontal
  count/mass/readiness summary instead of a dedicated right column.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadText.cs`: compact selected and
  draft-capacity summary formatting.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectionModel.cs`: narrow helpers
  required by capacity-aware multi-row selection.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadBatchSelectionService.cs`: new
  transient batch selection, result, and one-level undo owner.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadBatchMenu.cs`: new contextual
  FloatMenu owner and player feedback routing for batch edits.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBatchQuantityV3.cs`: new
  focused numeric entry dialog for per-entry batch quantities.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: new player-facing text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: matching Chinese text.
- `plans/LOAD_CARGO_UI_DENSITY_BATCH_POLISH_EXECPLAN.md`: execution record.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build validation.

## Migration / Save-Load Risk

No save/load risk. This task adds no Scribe fields, persisted settings, Def
names, XML gameplay data, holder records, runtime buckets, world objects,
skyfaller payload fields, or migration behavior. Batch snapshots live only for
the open dialog instance.

## Implementation Plan / Milestones

### Milestone 1: Responsive two-column shell

- Target: dialog, style, summary panel.
- Behavior: match main control size rules, remove the right summary column, and
  keep essential capacity/readiness information visible horizontally.
- Prohibited: no load command or queue behavior change.
- Verification: static review of layout bounds at target and minimum size.

### Milestone 2: Dense available and selected rows

- Target: available panel/row drawer, selected panel, style.
- Behavior: show materially more rows while keeping direct count controls,
  visible-row virtualization, cached metrics, and hover-only tooltips.
- Prohibited: no candidate/admission filtering changes.
- Verification: static row-height/count audit and Release build.

### Milestone 3: Contextual batch selection

- Target: available panel, selection model, batch service, numeric dialog,
  dialog orchestration.
- Behavior: batch actions operate on a frozen snapshot of the current tab and
  search results, provide one-level undo, and invalidate selection caches once
  per completed edit where practical.
- Prohibited: no queue append or direct cargo mutation.
- Verification: static operation-scope review, Release build, manual smoke list.

### Milestone 4: Localization and closeout

- Target: English/Chinese keyed text, project compile list, ExecPlan.
- Behavior: no raw keys, matching placeholders, clean compile includes.
- Verification: diff check, Release build, content validation.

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

Static checks:

```powershell
rg -n "CompTransporter|leftToLoad|IShuttleCargoBackend|ThingOwner|Scribe" Source\UI\ShuttleControl\Shared\V3CargoLoadBatchSelectionService.cs Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoBatchQuantityV3.cs
```

## Manual Test Matrix

This task does not change cargo transfer execution, but it changes Load Cargo
selection intent, so focused in-game smoke is required:

- Open at 1920x1080 and confirm the dialog matches the main shuttle UI size and
  remains fully on-screen.
- Check Passenger and Cargo tabs with empty search, matching search, and no-result search.
- Add/remove a single item with normal, Ctrl, Shift, and Ctrl+Shift steps.
- Run each batch action against an unfiltered list and a search-filtered list.
- Verify hidden/non-matching selections are not changed by current-result actions.
- Verify strict Select All rolls back when the entire result cannot fit.
- Verify Fit selects only what current capacity permits and remains start-load valid.
- Verify Set Each clamps to per-entry availability/capacity and reports skips.
- Verify Clear Current, Clear All, and one-level Undo.
- Verify passenger batch selection does not include living humans from the cargo tab.
- Verify normal and refrigerated candidates remain separated by the existing admission path.
- Start loading after a batch edit and verify the existing replace-queue confirmation remains unchanged.
- Reopen with a 300+ candidate list and check scrolling/search responsiveness.

No holder/launch/arrival/rollback/recovery/save-load matrix is required because
those behaviors are unchanged.

## Progress

- [x] 2026-07-19: Created ExecPlan and froze UI-only/cargo-command boundaries.
- [x] 2026-07-19: Implemented responsive two-column shell, horizontal summary,
  and dense available/selected rows.
- [x] 2026-07-19: Implemented current-result batch selection, capacity fit,
  per-entry quantity dialog, clear operations, and one-level undo.
- [x] 2026-07-19: Added English/Chinese localization and explicit compile includes.
- [x] 2026-07-19: `git diff --check` passed with line-ending warnings only.
- [x] 2026-07-19: Release build passed with 0 warnings and 0 errors.
- [x] 2026-07-19: Content validation passed; 167 XML files parsed and
  3050 English/Chinese keyed entries validated with no failures.
- [x] 2026-07-20: Reworked the new batch-control copy in both languages so
  buttons use short player-facing verbs and feedback describes the actual result.

## Surprises & Discoveries

- Existing V3 candidate and selected lists already virtualize visible rows and
  defer tooltip construction to hover; the polish must preserve these guards.
- Existing per-row `SelectAll` rejects the whole request when the full stack
  does not fit, so a separate capacity-fit operation is needed for batch use.
- The existing source diagnostic flag for skipping the Load Cargo summary was
  retained and now substitutes the horizontal summary strip.

## Decision Log

- 2026-07-19: Use one contextual batch menu instead of a row of batch buttons.
- 2026-07-19: Batch scope means the current tab plus current search result; it
  never silently includes hidden candidates from another tab.
- 2026-07-19: Keep queue replacement behavior unchanged; appending to an active
  queue requires separate backend reservation design and is out of scope.
- 2026-07-19: Use focused helper classes rather than a shared dialog superclass.
- 2026-07-19: Manual single-row edits clear the batch undo snapshot so Undo
  cannot unexpectedly revert later hand-tuned quantities.
- 2026-07-19: Keep category filters, sort controls, and saved manifests out of
  this first visual/interaction pass. Current tab plus search is the only batch
  scope until the initial layout is checked in game.
- 2026-07-20: Prefer familiar terms such as Max, visible entries, remaining
  capacity, and clear selection over implementation-oriented batch terminology.

## Outcome / Handoff

- Current state: implemented a responsive shuttle-control-sized Load Cargo
  dialog, replaced the three-column body with Available/Selected columns,
  compressed candidate and selected rows, and moved essential count/mass/state
  data into a horizontal summary strip.
- Batch behavior: one contextual menu operates only on the current tab and
  search result. It supports strict all, capacity fit, per-entry quantity,
  clear current, clear all, and one-level undo. Manual row edits invalidate the
  undo snapshot.
- Explicitly unchanged: load admission, cargo filters, refrigerated routing,
  transporter queue execution, queue replacement confirmation, cargo backend,
  holder transfer, launch, recovery, and save/load.
- Verification: `git diff --check` passed with line-ending warnings only;
  Release build passed with 0 warnings/errors; content validation passed with
  no failures.
- Remaining risk: manual RimWorld smoke is still required for final visual
  spacing, translated text fit, batch menu feel, and large-list responsiveness.
- Copy polish: English and Simplified Chinese batch actions, summaries, empty
  state, and feedback now use shorter in-game wording; content validation passed.
- Next step: inspect the first in-game screenshot/feedback before adding sort,
  category filters, or saved manifest presets.
