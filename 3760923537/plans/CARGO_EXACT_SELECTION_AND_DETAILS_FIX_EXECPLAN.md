# Cargo Exact Selection And Details Fix

## Purpose / Big Picture

Fix player-visible cargo selection and detail problems without changing cargo ownership or
launch behavior. The load candidate builder must use RimWorld's strict transferable
equivalence: incompatible same-def items remain separate, while strictly equivalent items
share one quantity row even when their `ThingDef.stackLimit` is one. The loaded-cargo detail
window continues to expose the representative Thing information already present in its read
model, and full-stack and partial-stack unload actions retain distinct localized
explanations.

## Scope

- Replace desperate same-def load grouping with strict RimWorld transferable equivalence.
- Do not treat `ThingDef.stackLimit == 1` as an identity boundary. Strictly equivalent
  chunks, wrecks, equipment, and other one-per-stack Things aggregate like vanilla.
- Keep bulk stackable commodities aggregated.
- Preserve draft quantities across explicit dialog refreshes without collapsing different
  strict groups back into one semantic key.
- Add an information-card entry to visible loaded-cargo detail rows.
- Give full-stack unload and quantity unload separate English and Simplified Chinese tooltips.

## Non-Goals

- Do not change `ThingOwner`, `CompTransporter.innerContainer`, `leftToLoad` mutation
  ownership, cargo delivery, unloading commands, holder transfer, launch, rollback,
  arrival, recovery, or destruction behavior.
- Do not change cargo admission, capacity, refrigerated routing, filters, batch-selection
  semantics, or queue replacement behavior.
- Do not change the existing left load-panel layout, virtualized visible-row drawing,
  metrics/search caches, hover-only control policy, or compact-icon threshold.
- Do not add a shared UI superclass, a cargo god object, per-Def item allowlists, or
  hard-coded item/mod names.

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
- `plans/CARGO_PAGE_PERFORMANCE_HOTFIX_EXECPLAN.md`
- `plans/LOAD_CARGO_CATEGORY_FILTER_EXECPLAN.md`
- `plans/GLOBAL_CARGO_LOADING_UNLOADING_POLISH_EXECPLAN.md`

## Architecture Constraints

- Cargo truth remains behind the existing cargo backend/controller boundary.
- Candidate grouping remains a read-only preparation concern; confirmed loading continues
  through the existing UI action and cargo backend paths.
- UI reads the existing copied `DisplayThing` reference and does not write holder or
  transporter state.
- Full and partial unload continue through the existing command executor.
- No `AssemblyState`, `ShuttleProfile`, `RuntimeState`, bridge, save/load, or public API
  changes are permitted.
- Performance-sensitive load rows remain virtualized, cached, and hover-gated.

## Touched Files

- `Source/Cargo/CargoTransferFilter.cs`: use strict, data-driven candidate grouping.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectionModel.cs`: restore draft counts by
  exact group identity instead of a lossy def/stuff/quality summary.
- `Source/UI/ShuttleControl/Shared/V3CargoBayContentsRowDrawer.cs`: expose the existing
  `DisplayThing` through a visible-row information-card action.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadDialogStyle.cs`: keep Pawn portraits on the
  normal drawer when the large-catalog compact cargo-icon mode is active, and reject
  missing-texture placeholders from the compact path.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoStackUnloadUIActions.cs`: route
  full-stack unload to its own localized tooltip.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: full-stack unload tooltip.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: matching Chinese tooltip.
- `plans/CARGO_EXACT_SELECTION_AND_DETAILS_FIX_EXECPLAN.md`: living execution record.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build verification.

## Migration / Save-Load Risk

No save/load risk. This task changes no Scribe labels, persisted fields, Def names, runtime
state buckets, holder records, transporter serialization, world objects, skyfaller payloads,
or migration rules. Load-dialog selection keys are transient and exist only while the dialog
refreshes.

## Implementation Plan / Milestones

### Milestone 1: Strict vanilla-aligned load grouping

- Replace `TransferableMatchingDesperate` with strict `TransferableMatching`.
- Use `TransferAsOneMode.PodsOrCaravanPacking` as the grouping boundary for both stackable
  and one-per-stack Things; do not add a separate `ThingDef.stackLimit` split.
- Keep passenger matching on RimWorld's existing strict rules.
- Verification: static scan confirms no desperate grouping in `CargoTransferFilter`;
  Release build.

### Milestone 2: Exact transient selection restoration

- Key each candidate group by the exact representative Thing identity used to rebuild it.
- Avoid concatenating all group members or walking component state during per-frame draw.
- Keep all existing visual, cache, filter, batch, and quantity paths unchanged.
- Verification: review the capture/restore path and performance-invariant scan.

### Milestone 3: Loaded details and localized action clarity

- Add a hover-activated information-card button for visible detail rows and a passive icon
  marker otherwise.
- Reuse RimWorld's `TexButton.Info`; do not hard-code an asset path or a player-facing label.
- Add separate full-stack unload tooltip keys in both supported languages.
- Verification: bilingual key/content validation and Release build.

### Milestone 4: Closeout

- Run diff hygiene, boundary scans, Release build, and content validation.
- Record automated results and remaining player-run tests.

### Milestone 5: Vanilla one-per-stack correction

- Remove the later `RequiresExactInstanceSelection` exception that forced every non-pawn
  `stackLimit <= 1` Thing into its own row.
- Preserve strict `TransferableMatching`, admission checks, candidate discovery, virtualized
  row drawing, selection caches, queue submission, and cargo backend mutation paths.
- Verification: focused source scan, Release build, content validation, and player-run checks
  for large chunk/wreck catalogs plus strict separation of genuinely incompatible equipment.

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

Focused grouping and boundary scans:

```powershell
rg -n "TransferableMatchingDesperate|TransferableMatching|stackLimit|ThingOwner|innerContainer|leftToLoad|Scribe" Source\Cargo\CargoTransferFilter.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSelectionModel.cs Source\UI\ShuttleControl\Shared\V3CargoBayContentsRowDrawer.cs Source\UI\ShuttleControl\Actions\Cargo\ShuttleCargoStackUnloadUIActions.cs
```

Performance-invariant scan:

```powershell
rg -n "GetVisibleRowRange|Mouse.IsOver|InfoCardButtonCentered|metricsResolver|FilteredRowIndices|CompactIconTransferableThreshold" Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoLoadV3.cs Source\UI\ShuttleControl\Shared\V3CargoLoadAvailablePanel.cs Source\UI\ShuttleControl\Shared\V3CargoLoadAvailableRowDrawer.cs Source\UI\ShuttleControl\Shared\V3CargoLoadSelectionModel.cs Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoBayContentsV3.cs Source\UI\ShuttleControl\Shared\V3CargoBayContentsRowDrawer.cs
```

## Manual Test Matrix

This task changes cargo selection intent and requires player-run in-game verification:

- Place two same-def weapons with different quality; confirm they remain independent rows.
- Place several strictly equivalent same-quality, same-def non-stackable weapons; confirm
  they aggregate into one row and quantity selection works.
- Place same-def non-stackable weapons whose durability difference or third-party component
  state makes vanilla `TransferAsOne` reject grouping; confirm they remain independent rows.
- Place hundreds or thousands of same-def stone chunks; confirm they aggregate by strict
  transferable equivalence and no longer consume one row per map instance.
- If corpse/wreck candidates are enabled, place several equivalent unnamed non-humanlike
  corpses or wrecks; confirm compatible entries aggregate and incompatible kinds stay split.
- Place genepacks or xenogerms with different genes; confirm strict independent grouping.
- Place multiple equivalent stacks of steel, food, or medicine; confirm they remain
  aggregated and the load page remains responsive.
- Select partial counts from a large equivalent commodity group; confirm mass/capacity
  feedback and actual loading agree.
- Change or clear a submitted queue while a draft selection remains; confirm explicit
  refresh restores the same exact instance rows rather than another same-def row.
- Open a loaded cargo bay, inspect an item's information card, and confirm it describes the
  selected row's exact item.
- Confirm `Unload all` explains whole-stack unloading and `Eject by Count` explains partial
  unloading in both English and Simplified Chinese.
- Open the load dialog with more than 300 combined candidate rows; confirm Pawn portraits
  remain visible in both the passenger table and load plan while cargo rows retain the
  compact icon path.
- Load, partially unload, fully unload, save/reload with loaded cargo, and launch normally;
  confirm no item duplication or loss. This is regression coverage only because holder,
  transporter, and launch mutation code are unchanged.

## Progress

- [x] 2026-07-24: Audited current grouping, selection refresh, loaded detail, and tooltip paths.
- [x] 2026-07-24: Created the dedicated ExecPlan before source changes.
- [x] 2026-07-24: Milestone 1 complete. Load candidates now use strict
  `TransferableMatching`. The initial one-per-stack exception was later removed by
  Milestone 5 after comparison with vanilla behavior.
- [x] 2026-07-24: Milestone 2 complete. Explicit dialog refresh restores a group by its
  representative Thing ID rather than a lossy def/stuff/quality/hit-points key.
- [x] 2026-07-24: Milestone 3 complete. Visible loaded-cargo rows expose the existing
  `DisplayThing` information card, and whole-stack unload uses its own bilingual tooltip.
- [x] 2026-07-24: Automated verification complete. Diff hygiene, focused boundary and
  performance scans, Release build, and content validation passed.
- [x] 2026-07-24: Player screenshot exposed a compact-icon regression at more than 300
  combined candidates. Pawn rows now retain the normal portrait drawer while bulk cargo
  keeps the optimized compact path.
- [x] 2026-07-24: Audited vanilla `Dialog_LoadTransporters`,
  `TransferableOneWayWidget`, and `LoadTransportersJobUtility`. Vanilla does not use
  `stackLimit == 1` as a row identity boundary; it selects a quantity from a strict group
  and resolves the physical Thing later through the hauling job.
- [x] 2026-07-24: Milestone 5 complete. Removed the non-vanilla one-per-stack split without
  changing candidate admission, cargo ownership, selection caches, queue submission, or
  holder/launch paths. Focused boundary scan, Release build, content validation, and diff
  hygiene passed.
- [ ] Player-run manual matrix complete.

## Surprises & Discoveries

- `TransferableMatchingDesperate` does not merely relax quality comparison. Its final
  non-pawn fallback merges any same inner Def after strict matching fails.
- The load dialog's explicit-refresh restoration key also collapses strict groups that share
  def/stuff/quality/hit-points, so grouping alone would not fully preserve exact selections.
- The loaded-cargo action target already carries `DisplayThing`; no new holder read or
  backend query is needed for the information card.
- The compact-icon switch is based on the combined passenger and cargo candidate count.
  A large cargo catalog therefore also routed the small passenger list through
  `Pawn.def.uiIcon`, which is RimWorld's missing-texture placeholder rather than a portrait.
- Vanilla's strict `TransferAsOne` rules are independent of physical stack capacity.
  `stackLimit == 1` Things can share one transfer row, while quality, stuff, relevant
  hit-point differences, genes, corpse identity rules, and component stack vetoes still
  split incompatible groups.
- Vanilla's transfer row exposes a quantity and uses its first Thing only as the icon/info
  representative. The hauling job chooses a concrete reachable Thing from the group's
  members, so exact instance choice is not part of vanilla's load-dialog contract.

## Decision Log

- 2026-07-24: Keep bulk aggregation, but isolate non-stackable item instances through the
  generic `ThingDef.stackLimit` field. This avoids a maintained item/mod allowlist and protects
  component-bearing equipment even when a third-party comp has incomplete stack semantics.
- 2026-07-24: Use a representative Thing identity for transient refresh restoration. This is
  allocation-light and prevents cross-restoration into another same-def strict group.
- 2026-07-24: Reuse the existing loaded-cargo row and action classes instead of introducing
  a shared superclass or expanding the dialog into an all-purpose cargo UI class.
- 2026-07-24: Preserve the 300-row optimization for non-Pawn cargo only. Pawn rows are few
  and continue through `ShuttleThingIconDrawer`; compact icons also reject
  `BaseContent.BadTex` instead of drawing a visible red cross.
- 2026-07-24: Supersede the earlier `ThingDef.stackLimit` identity decision. Align the
  default load list with vanilla strict transferable grouping because the exact-instance
  exception expands large chunk and wreck catalogs into thousands of rows and is not
  required by RimWorld's transporter contract. Do not reintroduce desperate same-def
  matching; strict `TransferableMatching` remains the compatibility boundary.

## Outcome / Handoff

- Current state: the earlier exact-instance exception has been removed. Strictly equivalent
  one-per-stack Things now aggregate like vanilla, while incompatible quality, stuff, gene,
  hit-point, corpse, and component states remain separated by strict `TransferableMatching`.
  Transient selection restoration, loaded information cards, and distinct whole/partial
  unload tooltips remain unchanged.
- What did not change: cargo ownership, command/backend mutation paths, holder transfer,
  launch, rollback, recovery, save/load schema, load-panel layout/performance caches, and
  the 300-row compact-mode threshold. Large non-Pawn cargo catalogs still use lightweight
  definition icons; only Pawn portrait rows bypass that downgrade.
- Verification: `git diff --check` passed with line-ending notices only. The focused boundary
  scan found no `ThingOwner`, `innerContainer`, `leftToLoad`, or `Scribe` access in the changed
  UI/grouping paths. The performance scan retained visible-row drawing, hover-gated information
  actions, cached metrics/filter indices, and the 300-row compact-icon threshold. Release build
  passed with 0 warnings and 0 errors. `tools\Test-ShuttleModContent.ps1` passed 168 XML files,
  193 texture references, required runtime assets, and 3,333 matching keys in each supported
  language with 0 failures.
- Remaining risk: the vanilla-aligned quantity semantics, large chunk/wreck aggregation,
  strict incompatible-item separation, refresh restoration, and load/unload identity must
  still be exercised in RimWorld using the manual matrix above.
- Next step: player-run the focused chunk/wreck catalog, equivalent and incompatible
  same-def weapon, gene item, bulk commodity, queue-refresh, information-card, and
  whole/partial unload checks.
