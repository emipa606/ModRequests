# Global Cargo Loading And Unloading Polish

## Purpose / Big Picture

Replace the ambiguous split between `Load Cargo` and `Task Queue` with two direct global workflows:

- `Load Cargo` becomes a loading manager that contains both new load planning and the active vanilla loading queue.
- The former `Task Queue` header position becomes `Unload Cargo`, opening one global manifest for ordinary and refrigerated cargo so players do not need to open every bay.

Global unloading must remain safe for real holder contents, preserve exact stack identity, avoid treating living pawns or module-owned operational supplies as cargo, and spread large unload batches across ticks instead of dropping hundreds of stacks in one UI event.

## Scope

- Replace the temporary `Plan Load` / `Loading Queue` tab split with one persistent
  two-column loading workspace:
  - preserve the existing left `Loadable Objects` panel without visual, filtering,
    selection, row, or performance-path changes;
  - use the right column for an upper `Load Queue` section and a lower `Load Plan`
    section;
  - keep queue cancel/clear and plan quantity/remove actions inside their own section;
  - when a queue exists, reserve about 60% of the right-column body for `Load Queue`
    and about 40% for `Load Plan`, with explicit minimum heights;
  - when no queue exists, collapse the queue section to a compact header/empty state
    and give the remaining height to `Load Plan`.
- Reuse the existing queued-load read model and cancel/clear command paths inside the
  right-column queue section.
- Move the compact load/capacity meter to the bottom-left footer, aligned vertically
  with the bottom-right primary and close actions.
- Rename and rewire the second global header command from queued load to global cargo unload.
- Add a V3 global unload dialog with:
  - exact ordinary/refrigerated cargo rows;
  - source, category, and text filters;
  - partial-count selection;
  - category batch selection;
  - selected manifest and unload-all confirmation;
  - visible-row-only interaction drawing.
- Add a durable, paced global cargo unload plan in `ShuttleRuntimeState`.
- Re-resolve every normal or cold cargo entry by source and Thing identity immediately before each drop.
- Prevent global unloading from racing active vanilla loading, manual cargo transfer/unload commands, refrigerated auto-transfer, or launch.
- Add one completion summary message and expose progress/cancel state to the unload dialog.
- Update English and Simplified Chinese UI/tutorial text and main/loading tutorial targets.
- Rewire the existing cargo-shortcut Gizmo to open Quick Unload while preserving its icon, and replace the unload header's compact text-only status with a live horizontal cargo-load meter.
- Add separate first-use guided tours to the global loading and unloading dialogs, with their own completion keys and tutorial targets.
- Pause simulation ticks only while either dialog tour is active; tutorial timing and animation continue on real time and UI repaint events.

## Non-Goals

- Do not unload living pawns, Habitat occupants, Medical Bay patients, Prison Cell prisoners, Mech Charger occupants, or other crew through the cargo workflow.
- Do not include module-owned operational holders such as habitat food, medical reserves, weapon ammunition, or production inputs.
- Do not change launch holder export, rollback, arrival restore, quarantine, or emergency recovery behavior.
- Do not add destination-zone selection, direct stockpile delivery, hauling-job assignment, unload priorities, or saved player manifests.
- Do not change cargo capacity, loading admission, cargo-region filters, cold-storage filters, or item classification gameplay rules.
- Do not replace the existing per-bay and per-stack detail actions.
- Do not add a shared UI superclass or combine ordinary and refrigerated holder mutation into UI code.
- Do not force completed tutorials to replay in existing saves.
- Do not change the existing left-side loadable-object panel, including its header,
  toolbar, passenger/cargo tabs, search, semantic filters, batch menu, table columns,
  row density, quantity controls, icons, scroll behavior, or selection semantics.
- Do not regress the load-dialog performance safeguards: cached filtered indices,
  cached transferable metrics/search text, cached selected rows/count/mass, visible-row
  virtualization, hover-only row widgets/tooltips, the 300-transferable compact-icon
  threshold, explicit command-driven read-model refresh, and selection restoration
  across refresh.
- Do not introduce a god class, shared base window/panel superclass, or a new
  all-purpose cargo UI abstraction. New layout code must be composition-only and
  delegate list drawing and command execution to focused existing/new collaborators.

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
- `plans/CARGO_BAY_UNLOAD_ALL_EXECPLAN.md`
- `plans/LOAD_CARGO_V2_PERFORMANCE_EXECPLAN.md`
- `plans/LOAD_CARGO_CATEGORY_FILTER_EXECPLAN.md`
- local RimWorld `CompTransporter` and `ShipJob_Unload` source as behavior reference only

## Architecture Constraints

- Cargo truth remains in vanilla transporter and refrigerated cargo holders behind their backend/service boundaries.
- UI reads snapshots/read models and submits command intent only; it never touches `ThingOwner`, `CompTransporter`, refrigerated records, or durable runtime fields.
- `ShuttleProfile` remains rebuildable and non-persisted. Cargo contents and unload progress do not dirty the profile.
- The pending unload plan is durable live state in `ShuttleRuntimeState`; it stores source/identity/count intent, not owned `Thing` references.
- The unload runtime system owns plan progression and calls the normal cargo backend or refrigerated cargo service for actual drops.
- Every entry is validated against a fresh holder lookup before mutation. Display indices are hints; Thing ID and expected Def name remain identity guards.
- Ordinary and refrigerated implementations stay typed and separate below the runtime coordinator.
- UI performance work remains transient: cached row/filter data, visible-row drawing, hover-only widgets, and bounded progress polling are not persisted.
- No broad bridge or provider responsibilities are added.

## Touched Files

- `plans/GLOBAL_CARGO_LOADING_UNLOADING_POLISH_EXECPLAN.md`: active execution record.
- `Source/Core/ShuttleRuntimeState.cs`: durable cargo unload state bucket and save-version migration.
- `Source/Runtime/CargoUnloading/*.cs`: unload records, plan state, validation, execution, and progress snapshots.
- `Source/Core/ShuttleController.cs`: own the focused unload runtime system and command handler registration.
- `Source/Core/ShuttleControllerTickPipeline.cs`: tick the bounded unload system after cargo services are available.
- `Source/Core/ShuttleControllerCargoFacade.cs`: build unload read projections without owning durable truth.
- `Source/Core/ShuttleControllerUIPort.cs`: implement the narrow unload read port.
- `Source/Presentation/ShuttleUIPorts.cs`: declare the unload read port.
- `Source/Commands/ShuttleCargoUnloadCommands.cs`: begin/cancel unload intent.
- `Source/Commands/ShuttleCargoUnloadCommandHandler.cs`: validate and write unload-plan state.
- `Source/Commands/ShuttleCargoCommandHandler.cs`: prevent loading and direct normal unload races.
- `Source/Commands/ShuttleRefrigeratedCargoCommandHandler.cs`: prevent cold transfer/unload races.
- `Source/Cargo/Refrigerated/IShuttleCargoColdTransferService.cs`: exact single cold-entry unload seam.
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: exact cold-entry drop and auto-transfer suspension.
- `Source/Launch/ShuttleLaunchValidator.cs`: block launch while a global unload plan is active.
- `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`: show matching launch-readiness issue.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoUnloadUIActions.cs`: command-backed begin/cancel actions.
- `Source/UI/ShuttleControl/Shared/V3CargoUnload*.cs`: focused unload model, filters, selection, rows, panels, and batch menu.
- `Source/UI/ShuttleControl/Shared/V3CargoUnloadBatchMenu.cs`: transient by-bay/by-category batch manifest selection.
- `Source/UI/ShuttleControl/Shared/V3CargoUnloadQuantityEditor.cs`: load-page-style visible-row quantity editing.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoUnloadV3.cs`: unload dialog composition root.
- `Source/UI/ShuttleControl/Shared/V3CargoUnloadModel.cs`: project effective cargo capacity and refreshable unloadable cargo mass for the header meter.
- `Source/UI/ShuttleQuickActionGizmoProvider.cs`: preserve the cargo shortcut icon while exposing Quick Unload semantics.
- `Source/Core/Building_ModularShuttle.cs`, `Source/Core/CompModularShuttleCore.cs`, `Source/UI/ShuttleControlUIOpener.cs`: route the building Gizmo through the existing command-backed unload modal.
- `Source/UI/ShuttleControl/Shared/V3QueuedLoadPanel.cs`: reusable cached queue panel.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`: remove the temporary
  page-tab composition, preserve the left panel call unchanged, host the focused
  right-column composition, and align the left meter/right actions in one footer.
- `Source/UI/ShuttleControl/Shared/V3QueuedLoadRowDrawer.cs`: retain the legacy wide
  queued-row renderer for the compiled compatibility dialog; the new narrow section
  does not widen this legacy drawer's responsibilities.
- `Source/UI/ShuttleControl/Shared/ShuttleCargoLoadManifestPanel.cs`: new composition-only
  right-column host that allocates `Load Queue` / `Load Plan` space and delegates
  drawing; it owns no cargo truth, selection truth, command logic, or read-model
  rebuilding.
- `Source/UI/ShuttleControl/Shared/ShuttleQueuedLoadCompactRowDrawer.cs`: new compact
  two-line queued-row renderer for the narrow right column; it draws only visible
  rows and creates action/tooltip interaction only while hovered.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectedPanel.cs`: retain selected-row
  virtualization and hover-only actions while presenting the section as `Load Plan`.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSummaryPanel.cs`: replace the current
  full-width summary-card strip with the compact bottom-left capacity/load meter and
  inline summary text.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadDialogStyle.cs`: add only focused
  queue/plan split, compact-row, and footer metrics; do not change left-panel metrics.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadCategoryResolver.cs`: share semantic Thing classification with unload rows.
- `Source/UI/ShuttleControl/Shell/ModalLaunchers/*.cs`: load-manager and global-unload modal wiring.
- `Source/UI/ShuttleControl/Shell/ShuttleGlobalChromeActions.cs`: expose the global unload callback.
- `Source/UI/ShuttleControl/Shell/ShuttleUIModalService.cs`: bind the unload modal.
- `Source/UI/ShuttleControl/Shell/Composition/*.cs`: pass read/action seams to modal composition.
- `Source/UI/ShuttleControl/Shell/Chrome/ShuttleGlobalCommandSpecBuilder.cs`: replace Task Queue header command.
- `Source/UI/ShuttleControl/Pages/Main/V3MainHeaderPanel.cs`: register the unload tutorial target.
- `Source/UI/ShuttleControl/Shell/ShuttleTutorialTargetIds.cs`: unload target identity.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleMainTutorialDefinitionBuilder.cs`: replace queue tutorial step with unload.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleLoadingTutorialDefinitionBuilder.cs`: explain global vs per-bay unloading.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleDialogTutorialController.cs`: focused modal tutorial lifecycle, target registry, and overlay composition.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleCargoLoadDialogTutorialDefinitionBuilder.cs`: loading-dialog steps.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleCargoUnloadDialogTutorialDefinitionBuilder.cs`: unloading-dialog steps.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleTutorialSession.cs`, `ShuttleTutorialProgress.cs`: support independent string completion keys without coupling modal tours to the Cargo page tutorial.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: UI and command text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: matching Chinese text.
- `Languages/English/Keyed/ShuttleControlTutorial.xml`: tutorial text.
- `Languages/ChineseSimplified/Keyed/ShuttleControlTutorial.xml`: matching Chinese tutorial text.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build validation.

## Migration / Save-Load Risk

This task adds a new deep-scribed `cargoUnload` runtime bucket and increments `ShuttleRuntimeState` save version. Existing saves load an empty unload state. New saves persist only unload intent records and aggregate progress; real cargo remains in the existing normal/refrigerated holders.

Save/load during active unloading must resume from pending identities. Missing, stale, already-unloaded, or moved records are skipped safely and reported in the final summary. Cancellation clears pending intent only and never rolls already-unloaded items back into holders.

No Scribe labels for existing fields, Def names, holder records, launch payloads, or world objects change.

Milestone 1B is presentation-only and adds no further save/load risk. It does not
change persisted fields, Scribe labels, runtime buckets, transporter queue semantics,
holder ownership, command payloads, Def names, launch payloads, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1: Load manager and shell remap

- Extract a reusable queued-load panel with cached/virtualized rows and hover-only controls.
- Add `Plan Load` / `Loading Queue` tabs to `Dialog_ShuttleCargoLoadV3`.
- Replace the second global header command and tutorial target with `Unload Cargo`.
- Prohibited: cargo holder mutations or queue semantic changes.
- Verification: build plus static UI command-boundary review.

### Milestone 1B: Persistent load queue / load plan workspace follow-up

- Preserve the left `V3CargoLoadAvailablePanel` call, column width, state, row drawer,
  table layout, filters, batch actions, metrics resolver, and selection model without
  behavior or internal visual changes. The dialog may give the unchanged panel more
  vertical room reclaimed from the removed global tab/summary strips, but it must not
  redesign or restyle that panel.
- Remove the full-window `Plan Load` / `Loading Queue` tab state and tab bar from
  `Dialog_ShuttleCargoLoadV3`.
- Add a small composition-only right-column manifest host:
  - upper section title: `Load Queue` / `装载队列`;
  - lower section title: `Load Plan` / `装载计划`;
  - queue-present allocation: approximately 60% queue / 40% plan, bounded by minimum
    section heights;
  - queue-empty allocation: compact queue header/empty state, plan receives the
    remaining height;
  - queue and plan keep independent transient scroll positions and visible-row ranges.
- Keep queue-level `Clear Queue` and plan-level `Clear Plan` as small section-header
  actions. Keep partial cancel/cancel-all and decrement/remove as compact hover-only
  row actions in a reserved right-side action rail; actions must never cover labels,
  count/mass text, or destination text.
- Render queued entries as compact two-line rows with no geometry outside their row
  bounds. Do not reuse the wide queue summary sidebar or its three-line full-width row
  layout inside the narrow column.
- Move the compact load/capacity meter and inline mass/status text to the bottom-left
  footer. Align it with the bottom-right `Start/Replace Load` and `Close` actions.
  Do not add a hint card or status card around the footer text.
- When an existing queue and a non-empty plan coexist, use explicit replacement copy
  and a replacement-specific primary button label while retaining the existing
  confirmation command flow.
- Update the load-dialog tutorial targets and bilingual text from tab navigation to
  the persistent `Load Queue` / `Load Plan` sections. Existing completed tutorial
  progress keys remain unchanged.
- Prohibited:
  - changes to `V3CargoLoadAvailablePanel.cs`,
    `V3CargoLoadAvailableRowDrawer.cs`,
    `V3CargoLoadAvailableTableLayout.cs`, `V3CargoLoadRowFilter.cs`,
    `V3CargoLoadPanelState.cs`, `V3CargoLoadSelectionModel.cs`, or
    `V3CargoLoadTransferableMetrics.cs`;
  - per-frame `RefreshLoadCargoReadModel()` or cargo snapshot rebuilds;
  - per-frame queue model rebuilds, full-list drawing, eager tooltip construction,
    LINQ/list allocation in row draw loops, or icon work for off-screen rows;
  - cargo backend, transporter queue, holder, runtime, command semantic, save/load, or
    launch changes;
  - a base class/superclass shared by queue and plan panels.
- Verification:
  - static no-diff check for the frozen left-panel files;
  - static scan confirming queue refresh remains 60-tick/Repaint-gated;
  - static scan confirming queue and plan both use visible-row range calculation and
    hover-only actions/tooltips;
  - Release build, content validation, and bilingual localization parity;
  - focused in-game smoke with queue and plan lists containing 1, 20, and 300
    entries at common UI scales.

### Milestone 2: Durable paced unload backend

- Add unload request commands, validator, runtime records/state/system, exact cold-entry service, and bounded tick progression.
- Suspend conflicting loading, manual cargo moves, cold auto-transfer, and launch while active.
- Keep existing per-bay actions unchanged when no global plan is active.
- Prohibited: shadow holders, direct UI holder access, launch handoff edits, or rollback rewrites.
- Verification: build, static holder-write review, and save-version review.

### Milestone 3: Global unload dialog

- Build an exact-stack projection for ordinary and refrigerated cargo only.
- Add source/category/search filters, partial selection, category batch actions, selected manifest, confirmation, progress, cancel, and refresh.
- Draw only visible rows; create buttons/text fields only for hovered or active rows.
- Prohibited: merged interactive rows that span distinct Things or bays.
- Verification: build, localization validation, and large-list static performance review.

### Milestone 4: Tutorials, polish, and closeout

- Update main/loading tutorial steps, bilingual labels, tooltips, completion messages, and launch diagnostics.
- Add independent load/unload modal tours using the existing overlay style and tutorial settings/reset flow.
- Keep both tours static and observational so `Window.forcePause` can suspend simulation only for their active lifetime without changing the player's selected time speed.
- Update this plan's Progress, Verification, Decision Log, and Outcome.
- Verification: diff hygiene, Release build, content validation, and focused static scans.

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

Static UI boundary scan:

```powershell
rg -n "ThingOwner|innerContainer|CompTransporter|RefrigeratedCargoRecord|Scribe" Source\UI\ShuttleControl\Shared\V3CargoUnload*.cs Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoUnloadV3.cs
```

Static runtime ownership scan:

```powershell
rg -n "TryDrop|TryTake|ThingOwner" Source\Runtime\CargoUnloading Source\Commands\ShuttleCargoUnloadCommandHandler.cs
```

Milestone 1B frozen-left-panel diff check:

```powershell
git diff --exit-code -- Source\UI\ShuttleControl\Shared\V3CargoLoadAvailablePanel.cs Source\UI\ShuttleControl\Shared\V3CargoLoadAvailableRowDrawer.cs Source\UI\ShuttleControl\Shared\V3CargoLoadAvailableTableLayout.cs Source\UI\ShuttleControl\Shared\V3CargoLoadRowFilter.cs Source\UI\ShuttleControl\Shared\V3CargoLoadPanelState.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSelectionModel.cs Source\UI\ShuttleControl\Shared\V3CargoLoadTransferableMetrics.cs
```

Milestone 1B load-dialog boundary scan:

```powershell
rg -n "ThingOwner|innerContainer|leftToLoad|CompTransporter|Scribe" Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoLoadV3.cs Source\UI\ShuttleControl\Shared\ShuttleCargoLoadManifestPanel.cs Source\UI\ShuttleControl\Shared\V3QueuedLoadPanel.cs Source\UI\ShuttleControl\Shared\ShuttleQueuedLoadCompactRowDrawer.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSelectedPanel.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSummaryPanel.cs
```

Milestone 1B performance-invariant scan:

```powershell
rg -n "RefreshIntervalTicks|EventType.Repaint|GetVisibleRowRange|Mouse.IsOver|CompactIconTransferableThreshold|selectedTransferablesCache|FilteredRowIndices" Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoLoadV3.cs Source\UI\ShuttleControl\Shared\ShuttleCargoLoadManifestPanel.cs Source\UI\ShuttleControl\Shared\V3QueuedLoadPanel.cs Source\UI\ShuttleControl\Shared\ShuttleQueuedLoadCompactRowDrawer.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSelectedPanel.cs Source\UI\ShuttleControl\Shared\V3CargoLoadAvailablePanel.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSelectionModel.cs
```

## Manual Test Matrix

### Load manager

- Open Load Cargo with no queue; confirm the original left panel is visually and
  behaviorally unchanged, `Load Queue` is compact, and `Load Plan` receives the
  remaining right-column height.
- Create a mixed passenger/item queue; reopen and confirm `Load Queue` is visible
  above `Load Plan` without any page switch.
- With both sections populated, confirm the right-column allocation gives roughly
  60% of its body to `Load Queue` and 40% to `Load Plan`, without violating either
  section's minimum usable height.
- Confirm the exact bilingual section names are `Load Queue` / `装载队列` and
  `Load Plan` / `装载计划`.
- Confirm the compact load/capacity meter sits at bottom left and is vertically
  aligned with the bottom-right primary and close actions.
- Confirm queue/plan header actions and hover row actions never cover item labels,
  destination, count, mass, or status text at 100%, 125%, and 150% UI scale.
- Cancel part of a stack, cancel a whole entry, and clear the queue.
- Cancel/clear queue entries while a non-empty plan exists; confirm the plan selection,
  mass, and scroll position survive the explicit read-model refresh where the
  underlying loadable objects still exist.
- Clear or adjust the plan while a queue exists; confirm the queue snapshot and queue
  scroll position remain intact.
- Confirm off-screen queue and plan rows do not draw icons, action buttons, or
  tooltips.
- Populate the queue list with 1, 20, and 300 entries, and separately populate the
  plan list with 1, 20, and 300 entries. These are small-list, normal-scroll, and
  stress-test datasets, not multiple independent queues. Confirm independent scrolling,
  no row overlap, responsive hover actions, and no per-frame full-list
  filtering/model rebuild.
- Repeat search, passenger/cargo tab switching, semantic filters, batch selection,
  exact quantity changes, and 300+ candidate rows on the frozen left panel; confirm
  visual and behavioral parity.
- Confirm starting a new load still follows the existing replace-queue confirmation.
- With an existing queue and non-empty plan, confirm the primary action explicitly
  communicates replacement before the existing confirmation dialog.
- On first open, complete the Load Cargo guide; reopen and confirm it does not replay.
- Reset tutorials, open at normal and fast speed, and confirm ticks pause during the guide then resume at the previously selected speed after Finish or Skip.

### Global unload

- Select partial and full ordinary stacks across multiple normal cargo regions.
- Select partial and full cold stacks across multiple refrigerated modules.
- Mix ordinary and cold rows in one manifest.
- Use source, category, dynamic mod category, and search filters without losing hidden selections.
- Use category batch actions and unload-all confirmation.
- Confirm living pawns and module-owned operational supplies never appear.
- Confirm corpses remain ordinary unloadable cargo.
- Confirm same-def items with different quality, durability, stuff, genes, or source bays remain independently selectable.
- Confirm split stacks display and mutate only their real controllable counts.
- Confirm the Unload Cargo guide has independent completion from the load guide and highlights load bar, filters, manifest, and action buttons.
- Open the guide while an unload task is already active; confirm progress freezes safely during the guide and resumes after it closes.
- Open either guide while the game is already paused; confirm it remains paused afterward.
- Disable automatic interface tutorials and confirm neither dialog guide starts automatically.

### Execution and conflicts

- Run a 1-stack, 20-stack, 300-stack, and 1000-stack unload plan; verify bounded per-tick progression and responsive UI.
- Cancel mid-plan; already dropped items stay on-map and pending items remain in their original holders.
- Attempt to start unloading while a vanilla load queue is active; receive a clear rejection.
- Attempt to load, manually unload/transfer, auto-transfer to cold, launch, or remove a cargo-sensitive module while global unloading is active; receive safe blocking behavior.
- Move/delete a selected thing before its tick; record is skipped without unloading another thing.
- Remove or disable a cold module only where existing guards allow; stale records skip without item loss.
- Test no valid drop cell / unspawned host behavior; the plan waits or fails explicitly without deleting holder contents.

### Save/load and recovery

- Save/load before the first unload tick, mid-plan, and after completion.
- Confirm pending records resume and completed records do not run twice.
- Destroy the shuttle mid-plan; existing destruction/recovery ejects holder contents and no shadow-holder items exist.
- Confirm no cargo duplication or loss after normal completion, cancellation, stale-entry skips, and save/load.
- Launch normally after unloading completes or is canceled.

## Progress

- [x] 2026-07-20: Read controlling architecture documents and relevant completed cargo/load plans.
- [x] 2026-07-20: Audited current header/modal composition, queued-load UI, cargo snapshots, normal/cold unload commands, runtime state, tick pipeline, launch validation, and tutorial targets.
- [x] 2026-07-20: Created this dedicated ExecPlan and froze the occupant/internal-holder exclusions.
- [x] 2026-07-20: Milestone 1 complete. Load Cargo now contains Plan Load and Loading Queue tabs; the second header action is global Unload Cargo.
- [x] 2026-07-20: Milestone 2 complete. Added save-version 7 unload intent, exact normal/cold backend seams, bounded tick execution, and load/transfer/removal/launch mutual exclusion.
- [x] 2026-07-20: Milestone 3 complete. Added the virtualized global unload table, partial quantities, source/category/search filters, batch selection, manifest, progress, cancel, and unload-all confirmation.
- [x] 2026-07-20: Milestone 4 complete. Updated bilingual UI/tutorial text, responsive layouts, completion feedback, and validation records.
- [x] 2026-07-21: Corrected unload-row visual regressions: quantity controls now use the shared V3 shuttle style, and visible rows resolve real Thing icons instead of forcing compact def icons that rendered corpses as BadTex.
- [x] 2026-07-22: Mirrored the loading workflow in global unloading: exact cargo-bay and semantic-category filters, by-bay/by-category batch selection, and load-style static/hover/exact quantity controls.
- [x] 2026-07-22: Rewired the cargo-shortcut Gizmo to open Quick Unload without changing `cargo_shortcut`, and replaced the unload header's small text-only badge with a readable live cargo-load bar.
- [x] 2026-07-22: Reordered shuttle Gizmos so Quick Load precedes Quick Unload and the infrequent Rename command appears last.
- [x] 2026-07-22: Added independent loading/unloading dialog tutorials and paused simulation only while their overlays are active.
- [x] 2026-07-23: Reopened the load-manager presentation scope from player review:
  remove the temporary full-window tabs, freeze the existing left panel, name the
  persistent right sections `Load Queue` / `装载队列` and `Load Plan` / `装载计划`,
  give the submitted queue the larger share, and align the bottom-left meter with the
  bottom-right actions.
- [x] 2026-07-23: Audited the current load-dialog performance safeguards and recorded
  them as Milestone 1B no-regression gates: filtered-index reuse, transferable metric
  and search-text caches, selection row/count/mass caches, visible-row drawing,
  hover-only widgets/tooltips, 300-row compact icons, Repaint-gated 60-tick queue
  refresh, explicit command refresh, and stable-key selection restoration.
- [x] 2026-07-23: Milestone 1B implementation complete. Removed the full-window
  tabs, added persistent right-side `Load Queue` / `Load Plan` sections, collapsed
  the empty queue section, moved the load meter to the left footer, and kept the
  primary/close actions aligned in the right footer.
- [x] 2026-07-23: Milestone 1B automated verification complete. Release build and
  content validation passed, the UI boundary scan found no holder/transporter/Scribe
  access, performance scans retained 60-tick Repaint-gated queue refresh and
  visible-row/hover-only drawing, and all seven frozen left-panel file hashes matched
  their pre-implementation baselines.
- [ ] Milestone 1B in-game acceptance remains player-run: exercise queue and plan
  lists containing 1, 20, and 300 entries at the supported UI scales.
- [x] 2026-07-24: Optimized Quick Unload model construction so each distinct
  ordinary cargo region resolves its display label once per model build instead
  of rebuilding cargo-region settings for every cargo row. Release build and
  content validation passed; player-run timing comparison remains required.

## Surprises & Discoveries

- The current Load Cargo dialog can clear an existing queue but cannot inspect individual queue rows; the separate queue dialog already has the required read model and cancel commands.
- Existing bay-level unload commands pre-resolve a whole bay and then drop every resolved stack synchronously, which is safe for identity but unsuitable as the global large-batch execution loop.
- Refrigerated cargo exposes bay unload but no exact partial single-entry unload service, so paced mixed-source unloading needs one narrow new service method.
- The icon catalog already contains `cargo_shortcut` mapped to the existing cargo-unloading texture.
- Cold-holder display indices shift after each successful drop. The existing cold query originally treated the index as permanent, so paced unloading now falls back only to the same guarded Thing ID and Def identity, matching the normal transporter adapter's safety model.
- The global unload dialog initially accumulated too many layout/filter responsibilities. It was split into focused model, selection, filter-controller, panel-drawer, row-drawer, quantity-dialog, and responsive table-layout classes before closeout.
- The tutorial session advances from real-time input/repaint state rather than `TicksGame`. Unload progress polling reads game ticks, but the planned tutorial only explains static selection controls and does not wait for an unload task to advance.
- Compact `def.uiIcon` drawing is not safe for corpses and some dynamic/minified Things; those rows may legitimately have `BadTex` as their Def icon even though `Widgets.GetIconFor(Thing)` can resolve the correct live icon.
- Ordinary cargo snapshots already expose a cargo-region index while refrigerated snapshots expose a module instance ID. Those existing read-model identities are sufficient for exact per-bay UI grouping without exposing or persisting holder references.
- The temporary queued-load page cannot simply be placed inside the narrow right
  column: it reserves a fixed summary sidebar and uses a wide three-line row/action
  geometry. The follow-up needs a narrow two-line queue row while reusing the existing
  cached model and command paths.
- The current queued row's declared height is smaller than its icon/detail geometry,
  so reducing the height constant alone would worsen overlap. Milestone 1B replaces
  that presentation in the active manager with a bounded compact renderer.
- The empty queue section cannot reuse the normal row-list empty-state geometry
  without drawing into the following section. Its 64-pixel compact form therefore
  carries the empty state inline below the section title and omits the unused list
  viewport.
- `GetCargoRegionSettings` builds a detached editing projection and copies its
  `ThingFilter`; `ShuttleCargoRegionReadModel.FromSnapshot` copies that filter a
  second time. The unload manifest only needs the region label, so calling this
  path once per ordinary cargo row was an avoidable open-time cost.

## Decision Log

- 2026-07-20: Reuse the second header position but rename it to `Unload Cargo`; do not retain the abstract `Task Queue` label.
- 2026-07-20: Keep the old queued-load dialog compiled for compatibility, but remove it from global navigation. The Load Cargo manager owns the reusable queued-load panel used by the current workflow.
- 2026-07-20: Persist unload intent in `RuntimeState` and never move cargo into a staging/shadow holder for UI batching.
- 2026-07-20: Process a bounded number of exact entries per interval, similar to vanilla staged unloading but faster than one stack per second.
- 2026-07-20: Exclude all Pawn rows and all non-cargo module holders from the global manifest. Crew remains on the Crew page.
- 2026-07-20: Keep per-bay actions as advanced detail tools; the new header modal is the primary batch workflow.
- 2026-07-20: Do not force existing users to replay completed page tutorials. New saves and manual tutorial reset receive the updated steps.
- 2026-07-20: Treat source indices as transient hints during paced execution; an entry may be recovered only by the same Thing ID plus expected Def inside the originally selected holder/bay.
- 2026-07-20: Process at most two stacks every 15 ticks. This remains visibly faster than vanilla-style one-stack pacing while preventing a single UI click from dropping hundreds of stacks synchronously.
- 2026-07-20: Pop pending unload records from the end of the durable list so large manifests do not repeatedly shift every remaining record.
- 2026-07-21: Reuse the existing V3 quantity-control button style in unloading, but draw full resolved Thing icons only for virtualized visible rows. This preserves visual correctness without rebuilding icons for off-screen cargo.
- 2026-07-22: Treat each ordinary cargo region and each refrigerated module as one UI cargo-bay source. Source keys remain transient display/filter identities; command intents continue to use the existing guarded transporter/module plus Thing identities.
- 2026-07-22: Keep one fixed batch button. Its menu is built only when opened and offers complete cargo-bay groups followed by the same semantic item categories used by loading. This avoids permanent per-category controls and preserves large-list frame rate.
- 2026-07-22: Mirror loading row interaction: display a static selected amount normally, draw themed quantity controls only for hovered or actively edited visible rows, and allow direct exact numeric input.
- 2026-07-22: Keep the existing `cargo_shortcut` texture for the building Gizmo but change its label/action to Quick Unload; the adjacent Quick Load Gizmo remains unchanged.
- 2026-07-22: The unload header meter shows unloadable ordinary plus refrigerated cargo against the snapshot's effective cargo capacity. During active unloading it refreshes only when unload progress revision changes, not every UI frame.
- 2026-07-22: Keep player workflow actions together in use frequency order; place Quick Load immediately before Quick Unload and move Rename behind all shuttle quick actions.
- 2026-07-22: Give the load and unload dialogs distinct persistent tutorial completion keys. Reuse the current target registry and overlay drawers, but keep modal lifecycle coordination in a small dedicated controller instead of adding tutorial responsibilities to cargo panels.
- 2026-07-22: Use the live `Window.forcePause` flag while a modal tour is active. RimWorld evaluates that flag from the current window stack, so ending/skipping the tour resumes the player's prior time state without writing `TickManager.CurTimeSpeed`.
- 2026-07-23: Supersede the temporary full-window `Plan Load` / `Loading Queue` tabs
  with persistent `Load Queue` and `Load Plan` sections in the right column. This
  keeps selection context visible and removes page switching without merging draft
  selection truth with the submitted transporter queue.
- 2026-07-23: Freeze the entire existing left loadable-object presentation and
  interaction path. Milestone 1B may change only the dialog composition around it,
  the right-side queue/plan presentation, the footer, and matching tutorial/text.
- 2026-07-23: Use approximately 60% of the populated right-column body for submitted
  `Load Queue` and 40% for `Load Plan`, with a compact queue section when no queue
  exists. The queue receives the larger share because it is durable active work and
  can contain many independently cancellable entries.
- 2026-07-23: Place the capacity/load meter at bottom left and align it with the
  bottom-right primary and close actions. Keep summary/warning copy inline without
  large hint/status cards.
- 2026-07-23: Implement the right side through focused composition, a cached queue
  section, a compact queue row drawer, the existing selected-plan panel, and the
  existing summary component. Do not add a shared superclass or fold read-model
  refresh, list drawing, selection, and command execution into one class.
- 2026-07-23: Preserve all existing load-dialog performance boundaries and apply the
  same visible-row, cached-model, hover-only, and off-screen-no-icon rules to new
  queue cards.
- 2026-07-23: Do not put the historical `V3` generation label into newly introduced
  type names. Use neutral new names such as `ShuttleCargoLoadManifestPanel` and
  `ShuttleQueuedLoadCompactRowDrawer`; leave existing `V3*` types in place rather than
  expanding this focused follow-up into a broad rename.
- 2026-07-23: Keep the legacy wide queue row/summary drawers compiled for the
  standalone compatibility dialog. The active loading manager uses a focused
  46-pixel two-line queue row and no fixed-width queue-summary sidebar.
- 2026-07-23: Treat the requested 1, 20, and 300 figures as entry counts within one
  queue or one plan list for manual smoke, scrolling, and stress coverage; they are
  neither multiple queue objects nor gameplay limits.
- 2026-07-24: Cache ordinary cargo-region display labels only for the lifetime of
  one unload-model build. Do not add a cross-window cargo snapshot cache or defer
  the synchronous work to a later frame in this pass; the focused cache removes
  the repeated filter-copy amplification without introducing stale-data or cache
  invalidation semantics.

## Outcome / Handoff

- Current state: Milestone 1B code and automated validation are complete. The load
  manager now keeps the unchanged left loadable-object panel visible while the right
  column persistently hosts a larger submitted queue above the draft load plan. The
  empty queue collapses to a compact section, and the capacity meter/actions share
  one footer row.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj
  -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  `tools\Test-ShuttleModContent.ps1` passed all XML, Def, texture, bilingual-key,
  asset-bundle, and runtime-asset checks with 3,292 matching English/Chinese keys.
  `git diff --check` passed with line-ending notices only. The Milestone 1B UI
  boundary scan returned no `ThingOwner`, `innerContainer`, `leftToLoad`,
  `CompTransporter`, or `Scribe` access. Static performance scans confirmed the
  queue remains 60-tick/Repaint-gated and both right-side lists retain visible-row
  ranges and hover-only interaction. SHA-256 hashes for all seven frozen left-panel
  files exactly matched the pre-implementation baseline.
- Manual verification was intentionally not simulated with injected test code.
  Player-run in-game validation remains required for the Milestone 1B 1/20/300-entry
  queue/plan matrix and common UI scales, in addition to the existing global-unload
  save/load and recovery matrix.
- Outcome: cargo holder truth remains in the existing normal/cold backends; the durable plan contains identity/count intent only. Living pawns and module-owned operational holders are excluded, and existing per-bay tools remain available outside an active global unload task.
- Milestone 1B outcome: the temporary page switch is gone; `Load Queue` and `Load
  Plan` coexist without merging submitted-queue truth and draft-selection truth.
  New layout/row responsibilities remain in two focused neutral-named collaborators,
  and no shared superclass or all-purpose cargo UI class was introduced.
- Quick Unload open-path follow-up: `V3CargoUnloadModelBuilder` now reuses each
  ordinary cargo-region label within a single rebuild, reducing the expensive
  settings/filter projection count from cargo-row scale to distinct-region scale.
  Cargo snapshots, selection identity, filtering, sorting, virtualized drawing,
  commands, holders, runtime state, and save/load behavior are unchanged. Release
  build passed with 0 warnings/errors and content validation passed with 0 failures;
  in-game perceived-latency verification remains player-run.
