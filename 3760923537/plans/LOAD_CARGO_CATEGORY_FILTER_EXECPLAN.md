# Load Cargo Category Filter ExecPlan

## Purpose / Big Picture

Add fast, context-sensitive category filtering to the V3 Load Cargo dialog. Players can narrow passengers to humanlike pawns, animals, mechanoids, or unusual races, and narrow cargo to familiar large categories before using the existing search and batch actions. Classification must favor RimWorld semantic fields and `ThingCategoryDef` ancestry so modded races and items follow the same workflow without a maintained item allowlist.

## Scope

- Add a filter control beside the existing batch control in the Available panel toolbar.
- Remember separate transient filters for the Passenger and Cargo tabs while the dialog is open.
- Combine active tab, category filter, and search into the existing cached visible-row pipeline.
- Make existing batch actions continue to target only the combined visible result.
- Classify passengers as humanlike, animal, mechanoid, or other from `RaceProps`.
- Classify cargo into food, medicine/drugs, raw materials, weapons, apparel, buildings, manufactured goods, corpses, or other.
- Expose a dynamic residual category for otherwise-unmapped DLC/mod `ThingCategoryDef` branches.
- Add matching English and Simplified Chinese UI text.
- Replace abstract current-result batch actions with direct broad-category actions such as Load all raw materials.
- When a whole category does not fit, offer an explicit capacity-limited fallback instead of silently partially selecting or only rejecting the action.
- Remove the duplicated available quantity from the small card detail line.
- Ensure the card title uses the transferable's aggregate quantity rather than the representative physical stack count.
- Keep Selected Load card titles quantity-free; show only the selected quantity in their detail line.
- Keep the Selected Load clear-all action inside the header band without overlapping its separator.
- Replace the left-side cards with a compact vanilla-inspired table that separates name, available count, unit mass, destination, and quantity controls.
- Support direct exact-count entry, clear/decrement/increment/max-fit controls, and a checkbox for single-pawn entries while preserving shuttle capacity admission.
- Render row interaction widgets lazily: off-screen rows render nothing, passive visible rows render static values, and full controls appear only for hovered or actively edited rows.
- Mark fully non-interactive available cards with a red Locked status and stop their row-click handler from issuing a rejected selection command.

## Non-Goals

- Do not change load candidate admission, capacity, destinations, refrigerated routing, or queue behavior.
- Do not change cargo backend transactions, transporter contents, holder transfer, launch, rollback, recovery, or save/load.
- Do not persist filter state outside the open dialog.
- Do not add sorting, saved manifests, automatic selection, or a shared UI superclass.
- Do not add per-category removal, per-entry batch quantities, or search-scoped batch behavior.
- Do not refactor the existing Cargo page category summaries in this task.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/LOAD_CARGO_UI_DENSITY_BATCH_POLISH_EXECPLAN.md`

## Architecture Constraints

- Filtering owns only transient UI state and read-only classification caches.
- Selection writes remain limited to `TransferableOneWay.CountToTransfer` through the existing selection and batch services.
- Confirmed loading continues through `IShuttleCargoLoadUIActions`.
- Classification cannot remove candidates; every candidate must match All and a stable fallback category.
- Per-frame draw code must not repeatedly walk category ancestry or all candidate `Thing` instances.
- Keep category resolution, filter-menu construction, panel layout, and batch selection in focused classes.

## Touched Files

- `Source/UI/ShuttleControl/Shared/V3CargoLoadCategory.cs`: filter identifiers and small category result/option models.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadCategoryResolver.cs`: cached pawn/item classification and mod-category fallback.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadBatchCategoryBuilder.cs`: build broad category batch scopes and summaries.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadFilterMenu.cs`: contextual counted FloatMenu construction.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadRowFilter.cs`: category-and-search row predicate composition.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailablePanel.cs`: responsive filter button and visible-row integration.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailableRowDrawer.cs`: compact zebra-row rendering, item information access, table cells, and locked status.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailableTableLayout.cs`: responsive fixed/flexible column geometry shared by the header and rows.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadQuantityEditor.cs`: focused vanilla-style quantity input and button interaction.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadBatchMenu.cs`: direct category actions, fallback prompt, clear, and undo.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadText.cs`: card and category-batch presentation text helpers.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadPanelState.cs`: separate transient tab filters and cache key.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadDialogStyle.cs`: available-table row and header metrics.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectionModel.cs`: capacity-aware maximum-selectable calculation and transient cache.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`: resolver lifetime, exact-count callback, and refresh invalidation.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: filter labels and tooltips.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: matching Chinese text.
- `plans/LOAD_CARGO_CATEGORY_FILTER_EXECPLAN.md`: execution record.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build validation.

## Migration / Save-Load Risk

No save/load risk. No Scribe labels, persisted settings, Def names, runtime buckets, holders, payloads, or migration rules change. Filter state and classification caches exist only for the open dialog.

## Implementation Plan / Milestones

### Milestone 1: Focused classification model

- Add stable filter identifiers and a cached resolver for passenger and cargo transferables.
- Use race properties, semantic item fields, and category-parent traversal; retain Other as a total fallback.
- Verification: static classifier review and Release build.

### Milestone 2: Filter interaction and combined scope

- Add a counted filter menu and responsive toolbar button.
- Compose category and search predicates into the existing filtered row index cache.
- Keep selected rows visible and preserve current batch snapshot behavior.
- Verification: static scope review and Release build.

### Milestone 3: Localization and closeout

- Add bilingual labels/tooltips and update explicit compile includes.
- Run diff hygiene, Release build, and content validation.

### Milestone 4: Category batch and card clarity polish

- Build category scopes from the full active tab, independent of search and display filters.
- Replace current-result actions with direct category commands while reusing the transient batch selection service and one-level undo.
- Simplify available-card secondary text and add a red locked state only when no card interaction is available.
- Verification: Release build, static interaction-scope review, localization/content validation, and focused in-game smoke.

### Milestone 5: Vanilla-inspired load table

- Replace two-line available cards with dense zebra rows and a synchronized column header.
- Route all count changes through dialog callbacks and `V3CargoLoadSelectionModel`; direct numeric entry must respect the same regular/refrigerated capacity admission as buttons and batch actions.
- Keep filters and batch category actions intact, and use a compact responsive column set rather than allowing controls to collide at narrow widths.
- Verification: Release build, localization/content validation, static write-boundary review, and in-game row/input smoke.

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

Static boundary check:

```powershell
rg -n "CompTransporter|ThingOwner|leftToLoad|IShuttleCargoBackend|Scribe" Source\UI\ShuttleControl\Shared\V3CargoLoadCategory*.cs Source\UI\ShuttleControl\Shared\V3CargoLoadFilterMenu.cs Source\UI\ShuttleControl\Shared\V3CargoLoadRowFilter.cs
```

## Manual Test Matrix

This task does not change cargo transfer execution, but it changes selection scope presentation:

- Passenger filters: vanilla humanlike, modded humanlike, animal, mechanoid, and unusual fallback pawn.
- Cargo filters: each standard category, an item under a modded child of a vanilla category, a custom category, and an uncategorized item.
- Combine category filter with matching, non-matching, and cleared search text.
- Switch tabs and confirm each tab remembers its own filter.
- Select rows, hide them with another filter, and confirm the Selected panel retains them.
- Confirm category batch actions use the full active tab even when another display filter or search is active.
- Confirm whole-category selection succeeds atomically when capacity is sufficient and offers the explicit fit fallback when it is not.
- Confirm an unselected card that cannot add one unit shows red Locked text and does not react to row clicks; selected cards remain removable.
- Confirm cargo cards no longer repeat their available quantity in the secondary text.
- Refresh the read model and confirm selections restore while filter caches rebuild.
- Check 300+ and 1000+ candidates for responsive scrolling and no repeated per-frame classification.
- Check normal and compact toolbar layouts in English and Chinese.
- Check wide and narrow table layouts, long modded labels, info-card buttons, exact numeric entry, modifier steps, clear/max-fit controls, passive pawn checked/unchecked icons, and hover-only pawn checkbox interaction.
- Check that direct entry and max-fit cannot exceed the appropriate regular or refrigerated capacity and that clearing always remains possible.

No holder/launch/arrival/rollback/recovery/save-load matrix is required because those behaviors are unchanged.

## Progress

- [x] 2026-07-20: Created ExecPlan and froze the UI-only classification boundary.
- [x] 2026-07-20: Implemented focused category models and the cached passenger/cargo resolver.
- [x] 2026-07-20: Integrated the responsive filter control, counted menu, separate tab state, and combined category/search row cache.
- [x] 2026-07-20: Added English/Chinese localization and explicit compile includes.
- [x] 2026-07-20: `git diff --check` passed with line-ending warnings only.
- [x] 2026-07-20: Release build passed with 0 warnings and 0 errors.
- [x] 2026-07-20: Content validation passed; 168 XML files and 3097 keyed entries per language validated with no failures.
- [x] 2026-07-20: Replaced current-result batch actions with direct broad-category loading and an explicit capacity fallback prompt.
- [x] 2026-07-20: Removed the duplicate small-text quantity and added the red Locked state for fully non-interactive cards.
- [x] 2026-07-20: Re-ran Release build with 0 warnings/errors and content validation with 3114 keyed entries per language and no failures.
- [x] 2026-07-20: Corrected aggregate card titles so multi-stack transferables show the same total quantity controlled by the selector.
- [x] 2026-07-20: Split available and selected card title semantics, and corrected the Selected Load header action spacing.
- [x] 2026-07-20: Implemented the vanilla-inspired available table, exact quantity editor, capacity-aware max-fit controls, and single-pawn checkbox.
- [x] 2026-07-20: Release build passed with 0 warnings/errors; content validation passed with 3121 keyed entries per language and no failures.
- [x] 2026-07-20: Static boundary scan found no cargo backend, holder, Scribe, assembly, or runtime-state access in the table interaction path; `git diff --check` passed with line-ending warnings only.
- [x] 2026-07-20: Added lazy interaction rendering for available-row quantity controls, available-row info buttons, and selected-row remove controls.
- [x] 2026-07-20: Removed unnecessary full filter-index invalidation from individual and batch quantity changes.
- [x] 2026-07-20: Follow-up changed the always-enabled Filter control from the muted border accent to the normal active dialog accent so it no longer reads as disabled.
- [x] 2026-07-20: Replaced passive single-pawn `0/1` chips with persistent checkbox-state icons; only the hovered pawn row creates an interactive checkbox.

## Surprises & Discoveries

- The Available panel already caches visible row indices, but direct category loading must intentionally bypass those indices and build its scope from the full active tab.
- The current Cargo page has its own statistics classifier; it is intentionally not reused because this dialog needs passenger categories, medicine/drug separation, and dynamic residual filters without coupling Shared dialog code to one page.
- The normal Available column is wide enough for Search, Filter, and Batch on one row; a stacked action row is required only below 560 pixels to prevent translated labels from colliding.
- `Thing.LabelCap` includes the representative physical stack's count, while one `TransferableOneWay` can aggregate several stacks; using it directly produced titles such as `Silver x500` beside a selector controlling 800 silver.
- Reusing the aggregate title in Selected Load duplicated a different quantity from the actually selected count below it, so the same metric label cannot serve both panels.
- Vanilla `TransferableOneWayWidget` reserves a fixed adjustment region, shows aggregate quantity in a separate column, uses a numeric edit buffer plus directional controls, and renders single-pawn entries as checkboxes.
- Computing the capacity-aware maximum independently in every visible row would repeat a binary capacity search every frame; a selection-invalidated UI cache keeps the editor responsive without persisting derived state.
- Header and row column starts diverge if icon width is derived from their different heights, so horizontal icon allocation remains fixed while only the drawn icon height is centered.
- Visible-range virtualization already prevents off-screen row drawing, but each passive visible row still created four buttons, a numeric field, and an info-card button; static count/info markers avoid those IMGUI controls until interaction.
- Selection callbacks marked the entire visible-row filter dirty even though category classification, search text, and read-model admission do not depend on `CountToTransfer`, causing an avoidable full candidate scan after every edit.
- A single-pawn transferable is binary state, so presenting its passive value as numeric `0/1` incorrectly suggests quantity editing and adds an unnecessary framed chip.

## Decision Log

- 2026-07-20: Keep Filter and category loading beside each other, but make their contracts independent: Filter controls visibility, while Load by category names and selects its complete broad-category scope.
- 2026-07-20: Standard category matches are exclusive and priority ordered; otherwise-unmapped items remain in Other and may additionally expose one dynamic category branch.
- 2026-07-20: Compute classifications lazily once per transferable and clear the cache only when the read model is rebound.
- 2026-07-20: Do not auto-select when changing filters.
- 2026-07-20: Use `IsMedicine`, `IsDrug`, weapon/apparel/building fields, stuff eligibility, and category ancestry as semantic fallbacks; do not add a per-item defName allowlist.
- 2026-07-20: Keep otherwise-unmapped entries in Other while also exposing their highest specific category below Items/Root as a dynamic optional filter.
- 2026-07-20: Category batch commands ignore display search/filter state; their visible category name is the complete and stable scope contract.
- 2026-07-20: Treat a card as locked only when it is unselected and cannot add one unit. A selected card remains interactive because it can still remove selection.
- 2026-07-20: Build non-pawn card titles from `LabelCapNoCount` plus the transferable aggregate count, preserving custom/material/quality label details without leaking the first physical stack size. Pawn cards retain their identity label.
- 2026-07-20: Store the quantity-free label beside the aggregate label. Available cards use the aggregate label; Selected Load cards use the quantity-free label and keep selected count in the existing detail line.
- 2026-07-20: Fit the clear-all action fully above the shared header separator instead of increasing or bypassing the panel's common header geometry.
- 2026-07-20: Reproduce the vanilla interaction grammar in focused shuttle UI classes rather than embedding `TransferableOneWayWidget`, because shuttle selection must retain regular/refrigerated destination admission and category-filter integration.
- 2026-07-20: Interpret the far controls as clear and capacity-aware max-fit. The latter may select less than the aggregate available count and must say so in its tooltip.
- 2026-07-20: Remove whole-row selection from the table. Quantity changes are explicit through checkbox, exact field, or arrow controls, matching the vanilla transfer grammar and avoiding accidental loads while opening item information.
- 2026-07-20: Keep quantity controls fixed at 184 pixels; progressively hide destination, unit-mass, and information-button columns before allowing the flexible name column to collide.
- 2026-07-20: Cache maximum selectable counts only in the transient selection model and clear that cache on every selection invalidation or read-model rebind.
- 2026-07-20: Draw full quantity controls only while a row is hovered or remains the active edited row. Preserve one active row so a numeric field does not disappear immediately after a click.
- 2026-07-20: Draw the real info-card button and selected-row remove controls only on hover; passive rows retain stable geometry through static markers and reserved action space.
- 2026-07-20: Do not invalidate filtered row indices for quantity-only changes. Search/filter input and read-model rebind remain the only relevant invalidation sources.
- 2026-07-20: Use the active accent for the Filter button even while `All` is selected; `All` is a valid filter state, not a disabled state.
- 2026-07-20: Draw single-pawn selection persistently with vanilla checkbox textures. Use `CheckboxDraw` off-hover so no invisible button is created; switch to the interactive `Widgets.Checkbox` only while the row is hovered.
- 2026-07-20: Reuse the row's already-computed blocked state for the passive pawn icon instead of repeating a capacity-admission query during drawing.

## Outcome / Handoff

- Current state: implemented a context-sensitive Filter control beside Load by category. Passenger and Cargo tabs remember separate display filters, while category actions always use the complete active tab.
- Batch behavior: the menu shows only broad categories that currently have candidates. Whole-category loading is atomic; insufficient capacity opens an explicit Load/Board what fits confirmation. Clear All and one-level Undo remain available.
- Card polish: cargo secondary text no longer repeats the quantity already shown in the title. Unselected entries that cannot add one unit show a red Locked label and no longer accept row clicks; selected entries remain removable and are not mislabelled.
- Quantity correctness: aggregate item cards now display the total controllable quantity in their title, so split stacks such as 500 + 300 silver render as `Silver x800` beside `800/800`.
- Selected-card clarity: the same silver entry renders as `Silver` with the actual selected amount only in the secondary line; the clear-all button no longer crosses the header separator.
- Available-table polish: the left list now uses 36-pixel zebra rows with separate item, available, per-unit mass, destination, and selected columns. Names are quantity-free, and an info-card button is available when width permits.
- Quantity interaction: ordinary entries expose `<<`, `<`, an exact numeric field, `>`, and `>>`; single-pawn entries use a checkbox. `>>` and direct numeric input are capped by the same regular/refrigerated destination admission used by the selection model.
- Responsive behavior: destination, unit mass, and the info button are removed in that order at narrower widths; the core name, available count, and quantity controls remain aligned with their header.
- Frame-cost behavior: passive visible rows now draw only backgrounds, icons, text, and a static selected-count chip. Usually only the hovered row creates the four quantity buttons and numeric field; off-screen rows remain excluded by the existing visible-range loop.
- Passenger-state behavior: passive single-pawn rows show the current checked/unchecked state without a numeric chip or interaction widget; hovering the row activates the checkbox in place.
- Edit-cost behavior: changing quantities no longer rebuilds category/search row indices across all candidates; selection summaries and capacity caches still invalidate through `V3CargoLoadSelectionModel` as required.
- Compatibility: standard categories use semantic ThingDef/Pawn fields and category ancestry, while otherwise-unmapped DLC/mod branches appear under More categories and remain reachable through Other.
- Performance: category resolution is lazy and cached per transferable, menu counts are built only when the menu opens, and the existing visible-row cache/virtualized drawing path remains in use.
- Explicitly unchanged: cargo admission, queue execution, backend/holder state, launch, recovery, and save/load.
- Verification: `git diff --check` passed with line-ending warnings only; the post-pawn-state Release build passed with 0 warnings/errors; content validation completed with 3121 keyed entries per language and no failures; the new UI path passed the static core-state/backend boundary scan.
- Remaining risk: in-game visual and interaction smoke is still required for long modded names, direct numeric focus/edit behavior, checkbox alignment, translated headers, and the narrow responsive thresholds.
- Next step: inspect the first in-game screenshot and exercise exact entry plus all four quantity buttons before considering sort controls or saved load presets.
