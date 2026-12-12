# AutoWorkTable Production Queue, Filters, And Profiling

## Purpose / Big Picture

Upgrade the shuttle AutoWorkTable from one selected repeated recipe to a durable,
priority-ordered production queue. Each order may retain the existing production policy and
optionally restrict ingredients with a vanilla-compatible `ThingFilter`. The runtime should
react to queue or cargo changes without scanning every order and every cargo stack every tick.

The player-visible result is a Bills-like shuttle production list: recipes are added to a
queue, runnable orders are chosen from top to bottom, blocked orders do not freeze lower
orders, and individual orders can be reordered, suspended, configured, or removed. A
DevMode-gated time profiler records the cost of scheduling, catalog resolution, policy checks,
ingredient planning, staging, product completion, cargo deposit, read-model projection, and
Processing-page drawing so later optimization is evidence-driven.

## Scope

- Add a maximum-15 durable AutoWorkTable production-order list per installed module.
- Preserve existing one-shot, repeat-count, repeat-forever, and maintain-stock policies per
  order.
- Migrate the current single selected recipe and active transaction into one queue order.
- Schedule from top to bottom and skip suspended, completed, invalid, or ingredient-blocked
  orders while preserving the current staged-ingredient and pending-product transaction.
- Add an optional, lazily-created bill-level ingredient filter per order.
- Continue resolving effective ingredients as recipe line filter, recipe fixed filter, and
  order filter intersection.
- Add command/read-model/UI paths for add, reorder, suspend, configure/filter, and remove.
- Add recipe-list facets for availability, product category, and source workbench without
  replacing the existing text search.
- Add low-overhead DevMode runtime/UI profiling and cache hit/miss counters.
- Add English and Simplified Chinese localization and Processing tutorial adjustments.

## Non-Goals

- Do not instantiate or persist vanilla `Bill`, `BillStack`, `IBillGiver`, pawn jobs, map
  ingredient scans, worker restrictions, skill restrictions, ingredient search radii, or
  output stockpile rules.
- Do not change cargo holder ownership, launch handoff, rollback/recovery ownership, cargo
  mass rules, or refrigerated-cargo transfer policy.
- Do not create one ingredient filter per recipe ingredient line.
- Do not add broad shared UI or runtime superclasses.
- Do not expose mutable runtime state or mutable cargo internals to UI.
- Do not silently delete queue entries whose recipe, source bench, or modded ingredients no
  longer resolve.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
- `plans/AUTO_WORKTABLE_EXECPLAN.md`
- `plans/AUTO_WORKTABLE_TICK_PERFORMANCE_HOTFIX_EXECPLAN.md`
- `plans/SHUTTLE_PROCESSING_PAGE_PHASE52_EXECPLAN.md`
- `plans/SHUTTLE_PROCESSING_READ_MODEL_PHASE53_EXECPLAN.md`
- `plans/PROCESSING_RECIPE_LIST_POLISH_EXECPLAN.md`

## Architecture Constraints

- Production orders, active order identity, work progress, and transaction ownership belong
  to AutoWorkTable runtime state; none belong in `ShuttleProfile` or `AssemblyState`.
- `stagedIngredients` and `pendingProducts` remain the only module-owned transaction holders.
  Queue entries do not own `ThingOwner` instances.
- Cargo reads and mutations continue through `IShuttleCargoResourceBroker`.
- The real staging transaction must revalidate inventory even when an availability cache says
  an order is runnable.
- UI reads detached read models and writes through `IShuttleProcessingUIActions` and commands.
- Filter dialogs edit a working copy; Apply submits a copied filter through a command.
- Profiling is disabled unless the existing developer performance switch and DevMode allow it.
  Disabled profiling must avoid `Stopwatch.GetTimestamp()` and per-tick allocations.
- Profile rebuilds remain unrelated to ordinary queue, cargo, progress, or filter changes.

## Touched Files

Expected files; update this list as implementation settles:

- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableProductionOrderState.cs`: durable order
  truth and lazy custom ingredient filter.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableProductionQueueState.cs`: queue topology,
  stable IDs, revision, mutation guards, and flat-label Scribe support.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeState.cs`: queue ownership, active
  order identity, migration, and queue revision.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableOrderScheduler.cs`: vanilla-like
  top-to-bottom runnable-order selection.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableIngredientResolver.cs`: enforce the
  optional order filter without bypassing recipe filters.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableIngredientStager.cs`: stage the scheduler's
  filtered exact requirements through the existing broker transaction.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs`: execute the selected
  queue order while retaining current transaction ordering.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeCommandService.cs`: validated queue
  mutations.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs` and
  `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`: narrow validated command entry
  points and scheduler composition.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeProfiler.cs`: section timing and
  counters.
- `Source/Commands/ShuttleAutoWorkTableCommands.cs`: queue command carriers.
- `Source/Commands/ShuttleAutoWorkTableCommandHandler.cs`: command routing and validation.
- `Source/Cargo/IShuttleCargoResourceBroker.cs` and
  `Source/Cargo/ShuttleCargoResourceBroker.cs`: expose the already-owned inventory revision as
  a read-only wakeup stamp without exposing backend contents.
- `Source/Presentation/ShuttleAutoWorkTableReadModel*.cs`: detached order projections.
- `Source/UI/Common/Actions/Processing/*`: queue/filter action targets and interfaces.
- `Source/UI/ShuttleControl/Actions/Processing/ShuttleProcessingUIActions.cs`: UI command
  dispatch.
- `Source/UI/ShuttleControl/Actions/Processing/ShuttleProcessingOrderUIActionService.cs`:
  focused per-order command/dialog adapter.
- `Source/UI/ShuttleControl/Pages/Processing/*`: queue projection, drawing, recipe facets,
  caches, and order settings dialog.
- `Source/UI/ShuttleControl/Pages/Processing/Dialogs/ShuttleProcessingIngredientFilterSource.cs`:
  derive the actual configurable ingredient set from recipe ingredient lines while excluding
  mandatory fixed ingredients.
- `Source/UI/ShuttleControl/Pages/Processing/Dialogs/ShuttleProcessingIngredientFilterDrawer.cs`:
  keep the vanilla mod-compatible filter tree while replacing its bulk-action chrome with V3
  controls.
- `Source/UI/Common/Diagnostics/*`: Processing profiler sections/counters if the shared UI
  profiler is extended.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleProcessingTutorialDefinitionBuilder.cs`:
  updated tutorial copy/targets.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: player-facing text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: player-facing text.
- `Languages/*/Keyed/ShuttleControlTutorial.xml`: tutorial text when needed.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.

## Migration / Save-Load Risk

This task changes the persisted AutoWorkTable runtime bucket.

- Existing selected/active recipe Scribe labels remain readable during migration.
- A loaded single-selection state becomes the first production order.
- Existing production mode, requested count, completed count, target count, and paused state
  move to that order.
- An active transaction, staged ingredients, or pending products must bind to the migrated
  order without moving, destroying, duplicating, or recreating any `Thing`.
- New saves persist the queue, next order ID, active order ID, and optional custom filters.
- Queue availability caches, profiler samples, search/facet state, and derived status are not
  persisted.
- Missing recipe/source defs retain a disabled order row for player inspection/removal.

## Implementation Plan / Milestones

### Milestone 1 - State, migration, and queue commands

- Add the small production-order state object and queue mutation service.
- Migrate current single-selection fields without touching transaction holders.
- Add stable command carriers and read-only state accessors.
- Verification: build and save-shape review; no UI direct writes.

### Milestone 2 - Queue scheduling and ingredient policy

- Add top-to-bottom scheduling that skips non-runnable orders.
- Keep active-cycle completion and pending-product deposit ahead of new scheduling.
- Add lazy per-order `ThingFilter` and enforce it during preview and real staging.
- Reuse one cargo snapshot per scheduling pass.
- Verification: missing top order does not block a runnable lower order; staging rollback and
  blocked completion semantics remain unchanged.

### Milestone 3 - Runtime profiler and cache gates

- Add DevMode-gated section timing, counters, periodic log summary, and reset behavior.
- Record queue scans, orders considered, availability cache hits/misses, cargo snapshot builds,
  staging attempts, cycle completion, and deposit attempts.
- Coalesce queue/cargo changes through revisions; retain the authored 250-tick fallback check.
- Verification: profiler disabled path does not call the stopwatch or allocate scopes.

### Milestone 4 - Read models and Processing UI

- Replace the one placeholder bill with compact queue rows.
- Add/reorder/suspend/remove/configure through actions and commands.
- Use hover-only controls and visible-row drawing.
- Add an order settings dialog with production policy and lazy ingredient filter working copy.
- Verification: no runtime mutation from UI; active transaction cannot be unsafely removed or
  retargeted.

### Milestone 5 - Recipe facets, localization, tutorial, and polish

- Add recipe availability/product-category/source-bench facets combined with current search.
- Cache filtered indices and avoid DefDatabase work in the draw loop.
- Update English, Simplified Chinese, and Processing tutorial text/targets.
- Verification: modded products fall back to stable category/Other behavior.

### Milestone 6 - Validation and handoff

- Run diff hygiene, Release build, and content validation.
- Review state/profile/UI/cargo/holder boundaries and update this plan.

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

Save/load and cargo-sensitive manual coverage is required:

- Load an old single-recipe save while idle, active, staged, output-blocked, and paused.
- Add several orders, save/load, and verify order IDs, order, policies, suspension, and filters.
- Put an ingredient-blocked order above a runnable order and verify the lower order starts.
- Put repeat-forever at the top and verify its priority/suspension behavior is clear.
- Reorder during an active cycle; current work finishes and new priority applies next cycle.
- Add required cargo while waiting; scheduling wakes without waiting for repeated full scans.
- Remove cargo before staging; the transaction fails cleanly and later orders can run.
- Remove cargo after staging; current production remains intact.
- Filter steel-only, plasteel-only, no-allowed-material, fixed ingredients, multiple ingredient
  lines, modded material categories, corpse recipes, and removed-mod defs.
- Block product deposit with cargo capacity, save/load, restore capacity, and verify no item
  duplication or loss.
- Attempt module removal and launch during active, staged, pending, and blocked completion
  states; existing blockers remain effective.
- Open a 15-order queue and a large modded recipe catalog with profiler off/on; verify visible
  row rendering and inspect profiler section/counter output.

No launch handoff implementation is changed, but launch validation must be smoke-tested because
AutoWorkTable durable blockers change shape.

## Progress

- [x] 2026-07-22: Reviewed project architecture, readiness gate, existing AutoWorkTable plans,
  Processing UI plans, cargo revision cache, and current profiler infrastructure.
- [x] 2026-07-22: Milestone 1 - Added durable order/queue state, version-6 legacy
  migration, stable order IDs, and command-only queue mutations.
- [x] 2026-07-22: Milestone 2 - Added priority scheduling, blocked-order skipping,
  per-order production policy, vanilla-compatible ingredient-filter intersection, and active
  order suspension.
- [x] 2026-07-22: Milestone 3 - Added cargo-revision wakeups, cached snapshot reuse, granular
  runtime timing/counters, and Processing UI profiler sections.
- [x] 2026-07-22: Milestone 4 - Added detached queue read models, virtualized/hover-only queue
  controls, per-order policy/filter dialogs, and focused order action services.
- [x] 2026-07-22: Milestone 5 - Added recipe availability/category/source facets, bilingual
  localization, and Processing tutorial updates.
- [x] 2026-07-22: Milestone 6 - Release build, diff hygiene, and content validation passed.
- [x] 2026-07-22: Corrected the ingredient-filter dialog after in-game feedback: configurable
  entries are now derived from non-fixed recipe ingredient lines, fixed-only recipes show an
  explicit explanation instead of an empty tree, and dialog actions use V3 styling.
- [x] 2026-07-22: Replaced the remaining vanilla `ApplyButton`/`CancelButton`/bulk-filter text
  calls in Processing dialogs with project-owned bilingual keys through the shared Processing
  text resolver; fixed-ingredient list punctuation is localized as well.

## Surprises & Discoveries

- Existing `pendingProducts` is a transaction output holder, not a player production queue.
- The cargo broker already has revisioned inventory and availability snapshots plus unified
  invalidation for loading, unloading, refrigerated projection, and broker transactions.
- Existing recipe search and visible-row rendering can be extended instead of replaced.
- Vanilla `Bill.IsFixedOrAllowedIngredient` deliberately lets fixed recipe ingredients bypass
  the bill filter; the shuttle resolver now preserves that behavior.
- Vanilla hides its ingredient filter pane when every ingredient line is fixed. Opening our
  detached filter dialog unconditionally therefore needs a dedicated fixed-only empty state;
  passing the raw fixed filter alone can otherwise look like a broken, empty selector.
- Reusing the existing cargo inventory revision provides immediate queue wakeups without a
  per-order/per-ThingDef dependency index. The queue's 15-order cap keeps scan cost bounded.

## Decision Log

- 2026-07-22: Keep a shuttle-owned typed order list instead of adopting vanilla `BillStack`,
  because the runtime has no spawned `IBillGiver`, pawn job, or map ingredient search.
- 2026-07-22: Match vanilla priority semantics: scan top to bottom and skip a blocked order,
  rather than strict FIFO that lets one missing ingredient freeze the module.
- 2026-07-22: Use one optional bill-level filter per order and lazy copy-on-write creation;
  effective recipe intersections remain derived and unsaved.
- 2026-07-22: Reuse global inventory revision invalidation before considering a per-ThingDef
  dependency index; the queue is capped at 15 and must be profiled before adding complexity.
- 2026-07-22: Reuse the existing DevMode performance controls and add dedicated section timing,
  rather than introducing an always-on profiler setting.
- 2026-07-22: Keep flat `productionOrders` and `nextOrderId` Scribe labels while moving list
  ownership into `AutoWorkTableProductionQueueState`; this reduces RuntimeState responsibility
  without creating another save migration.
- 2026-07-22: Split scheduling, queue ownership, filter copying, runtime profiling, and order UI
  command dispatch into focused classes instead of expanding CycleRunner/UI actions into
  superclasses.
- 2026-07-22: Draw only visible queue rows and instantiate row controls only for the hovered row;
  use the existing UI profiler to compare projection, queue drawing, and recipe drawing costs.
- 2026-07-22: Build the dialog's parent filter from the intersection of each non-fixed
  ingredient line and the recipe fixed filter. This mirrors runtime eligibility, excludes
  mandatory ingredients that order filters cannot affect, and keeps modded ThingDefs visible
  through the vanilla category tree.
- 2026-07-22: Processing dialogs must resolve player text through
  `V3ProcessingDisplayTextResolver`/`ShuttleUIText` and project-owned `CT_Shuttle_*` keys rather
  than depending on inconsistent vanilla button keys.

## Outcome / Handoff

- Current state: implementation complete for the authored scope. AutoWorkTable now has a
  maximum-15 priority queue, independent production policy and ingredient filter per order,
  blocked-order skipping, recipe facets, bilingual UI/tutorial copy, and opt-in runtime/UI
  profiling.
- Preserved boundaries: staged ingredients and pending products remain in the existing
  module-owned transaction holders; all real cargo reads/transfers still use the broker; no
  `BillStack`, pawn job, map reservation, profile truth, or direct UI state mutation was added.
- Verification passed on 2026-07-22:
  - `git diff --check`
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
    with 0 warnings and 0 errors
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` with 0 failures
- Remaining risk: in-game manual coverage is still required for old-save migration in each
  active/staged/output-blocked state, filter serialization with removed mods, active suspension,
  refrigerated withdrawal, product-deposit retry, and launch/removal blockers. No automated
  RimWorld runtime harness exists in this repository for those holder/cargo scenarios.
