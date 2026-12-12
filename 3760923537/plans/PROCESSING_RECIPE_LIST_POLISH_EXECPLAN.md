# Processing Recipe List Polish

## Purpose / Big Picture

The Processing page selectable recipe list needs to scale better and read more clearly. Recipe cards should show the produced item's icon, large recipe lists should not draw every off-screen card/button, and players need a search box to find recipes quickly.

## Scope

- Use the primary recipe product icon on selectable recipe cards when a stable product exists.
- Add a Processing-scoped recipe search filter and search UI.
- Virtualize selectable recipe card drawing so only visible rows create card/button draw work.
- Add localized search labels for English and Simplified Chinese.

## Non-Goals

- Do not change auto-worktable runtime behavior, recipe execution, cargo transfer, launch, holder transfer, save/load fields, or Def names.
- Do not add a shared generic search framework or superclass.
- Do not alter current recipe/bill execution policy.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Current Processing V3 source under `Source/UI/ShuttleControl/Pages/Processing/`

## Architecture Constraints

- UI continues to issue recipe changes through `IShuttleProcessingUIActions`.
- Product icon metadata is derived in the UI model from `RecipeDef` and is not persisted.
- Search filtering is Processing-page local state only.
- Draw loop must avoid DefDatabase lookups and avoid drawing buttons for off-screen recipe rows.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingReadModel.cs`: add recipe icon/search model fields and search state.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingRecipeModelBuilder.cs`: populate primary product icon and search text.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingRecipeSearchFilter.cs`: new small page-local filter helper.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingPanelDrawer.cs`: draw product icons and compute visible row range.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingActionPanel.cs`: add recipe search UI and visible-row recipe drawing.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add Processing search keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add Processing search keys.
- `Source/CMC_Shuttle_Extension.csproj`: add explicit compile include for the new filter file.

## Migration / Save-Load Risk

No save/load risk. This task adds transient UI model/state fields and language keys only.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add product icon/search fields and populate them during recipe model building.
- Verification: Build compiles and card fallback remains available for recipes without stable products.

### Milestone 2

- Action: Add search filter/state and recipe panel search box.
- Verification: Search filters by recipe, product, source bench, defName, ingredients, and availability.

### Milestone 3

- Action: Virtualize recipe list drawing and only draw visible recipe cards/buttons.
- Verification: Draw loop uses visible range and existing scroll height remains correct.

### Milestone 4

- Action: Add language keys and validate.
- Verification: `git diff --check`, Release build, and content validation.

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

- [x] Add recipe icon/search model data.
- [x] Add search UI and filter.
- [x] Add visible-row drawing.
- [x] Add language keys.
- [x] Run validation.

## Surprises & Discoveries

- The selectable recipe list previously drew every recipe row inside the scroll view, including off-screen cards and buttons.
- Recipe icons can use the primary `RecipeDef.products` ThingDef icon for normal product recipes; dynamic corpse-processing recipes fall back to the existing workbench icon.

## Decision Log

- Keep recipe filtering Processing-local. Cargo has a similar filter, but sharing it would add abstraction without enough common behavior.
- Store product icon texture and search text in the transient UI model at build time. The draw loop should not perform DefDatabase lookups for every visible row.
- Virtualize only the selectable recipe list for this task. Current-recipe bill cards are low-count and do not need the extra machinery yet.

## Outcome / Handoff

- Current state: Selectable recipe cards now show primary product icons when available, include a search box, and draw only visible recipe rows/buttons.
- Verification: `git diff --check`, Release build, and `tools\Test-ShuttleModContent.ps1` passed.
- Next step: Manual in-game smoke test with many recipes and Chinese UI enabled.

## Follow-up: Duplicate Multi-Bench Recipes

### Scope

- In the default all-source view, collapse entries that share the same `RecipeDef` but are exposed
  by more than one configured source bench.
- Preserve the currently selected source entry when one duplicate is selected.
- Keep explicit source-bench facets unchanged so selecting a bench still shows its own entry.
- Do not alter RecipeDefs, recipe users, CE AmmoDefs, production orders, execution, or save data.

### Progress

- [x] 2026-08-09: Confirmed CE changes the shuttle ammo ThingDefs and projectile/ammo-set wiring
  but does not author a second shuttle-ammo RecipeDef.
- [x] 2026-08-09: Confirmed both shuttle ammo RecipeDefs name `TableMachining` and
  `FabricationBench`, while the auto-worktable catalog intentionally projects source/recipe pairs.
- [x] 2026-08-09: Added all-source display de-duplication by RecipeDef identity while preserving
  selected-source and explicit source-facet behavior.
- [x] 2026-08-09: Release build, content validation, and diff hygiene passed.
- [ ] Manual RimWorld verification.

### Decision Log

- 2026-08-09: Fix the duplicate at the Processing filter projection instead of removing a valid
  recipe user or adding a CE-specific exception. This keeps both vanilla benches usable and avoids
  changing durable production intent.

### Verification

- `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU -v:minimal`
  passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\\Test-ShuttleModContent.ps1` passed; 177 XML
  files parsed and all content/source contracts passed.
- `git diff --check` passed; existing line-ending conversion warnings remain informational.
- Manual RimWorld verification remains: confirm one row per ammo recipe in the all-source view,
  both source-bench facets remain usable, and the active selection remains highlighted.

### Outcome

- The default all-source Processing list now shows a single row per RecipeDef while retaining the
  selected source entry. Explicit source-bench views, recipes, CE wiring, orders, and saves are
  unchanged. Automated verification is complete; the in-game smoke test remains.
