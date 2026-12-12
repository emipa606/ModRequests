# Shared Targeting And UI Ordering Polish

## Purpose / Big Picture

Reduce repeated ordinary hostile-target enumeration when several shuttle weapons scan on the
same map, while keeping every weapon's range, line-of-sight, fire-control, backend, and final
target validation independent. Also make the default-visible performance dashboard easier to understand,
place its visibility control under Gameplay settings, expose the existing vanilla-like production
recipe-choice ordering for both Auto Kitchen and Auto WorkTable, and make cargo display ordering
resemble RimWorld's default transporter list.

All new work is demand-driven. Target candidate caching runs only when an authored weapon scan is
already due; performance sampling still runs only while its page is open; cargo and production
presentation work runs only while its page/read model is built, and the recipe catalog remains
on-demand and cached.

## Scope

- Add one transient weak per-shuttle cache of RimWorld attack-target candidates, shared by
  Native, Combat Extended, and Particle Lance ordinary auto-target selectors.
- Preserve per-weapon engagement evaluation, scoring, target revalidation, point defense, scan
  cadence, firing, and reload behavior.
- Polish bilingual performance dashboard labels and move the page-visibility toggle from
  Performance/Advanced to Gameplay settings. Default the navigation entry on without selecting
  the page or starting capture automatically.
- Make Add order choices preserve each source worktable's vanilla `AllRecipes` order; Auto Kitchen
  and Auto WorkTable receive the same behavior through their shared recipe catalog.
- Sort cargo stack cards with lightweight keys modeled on RimWorld 1.6's default transporter
  ordering.
- Update source contracts and performance documentation.

## Non-Goals

- Do not share final target legality, muzzle/LOS/range/CE validation, scores, warmup, cooldown,
  ammunition, or forced targets between unlike weapons.
- Do not add a background Tick, map-wide manager, persisted target cache, global target scan, or
  broad weapon superclass.
- Do not instantiate or persist vanilla `Bill`, `BillStack`, pawn jobs, or worktables.
- Do not change AutoWorkTable durable queue shape, scheduler behavior, production transactions,
  staged ingredients, or pending products.
- Do not change the order or priority of production orders after the player adds them to a queue.
- Do not change cargo backend contents, loading/unloading transactions, holder ownership,
  capacity, rollback, launch, or recovery behavior.
- Do not add user-selectable cargo sorter state in this milestone.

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
- `plans/SHUTTLE_400_MOD_PERFORMANCE_EXECPLAN.md`
- `plans/AUTO_WORKTABLE_PRODUCTION_QUEUE_FILTERS_EXECPLAN.md`

The local RimWorld 1.6 `Assembly-CSharp.dll` is the behavioral reference. Reflection/IL review
confirmed that `ITab_Bills` builds Add bill choices by directly iterating
`SelTable.def.AllRecipes` by index, without a label or defName sort. `ThingDef.AllRecipes` first
copies the worktable's authored `recipes` list, then appends matching `recipeUsers` in
`DefDatabase<RecipeDef>.AllDefsListForReading` order. `TransferableOneWayWidget` defaults to
Category then MarketValue sorters, with category comparison using
`TransferableUIUtility.DefaultListOrderPriority`.

## Architecture Constraints

- The shared target cache is transient, weakly owned by the shuttle host, bounded to one candidate
  list per live host, and populated only from an already-due selector call.
- `ShuttleWeaponTargetSelector` continues to own per-weapon iteration/scoring and delegates
  candidate acquisition to a focused source.
- Point defense remains on its projectile-specific selector and assignment service.
- Settings UI owns a working copy and commits through the existing settings boundary.
- Page visibility defaults on, but capture ownership remains strictly bound to page enter/exit.
- The shared production catalog preserves module-authored source-bench order and each source
  bench's `AllRecipes` order; it does not sort or mutate Def-owned lists.
- Cargo sorting changes presentation order only and never touches cargo truth.

## Touched Files

- `Source/Runtime/Modules/Weapon/ShuttleWeaponAttackTargetCandidateSource.cs`: weak per-host,
  demand-driven candidate snapshot built from RimWorld's `AttackTargetsCache`.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTargetSelector.cs`: iterate the shared candidate
  snapshot while retaining per-weapon evaluation and scoring.
- Native, CE, and Particle Lance composition roots: explicitly inject the shared source.
- `Source/Settings/CeleTechShuttleModSettings.cs`: move reset ownership of dashboard visibility
  out of performance presets.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttlePerformanceSettingsV3.cs`:
  remove the dashboard visibility toggle from Performance/Advanced.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttleOtherSettingsV3.cs`: add the
  dashboard visibility working copy under Gameplay.
- `Source/UI/ShuttleControl/Pages/Performance/V3PerformanceMetricsDrawer.cs`: localize and
  clarify metric units and explain the controller's per-Tick task breakdown.
- `Source/UI/ShuttleControl/Pages/Performance/V3PerformanceOverviewDrawer.cs`: show blue
  page-only sampling guidance and yellow Gameplay-setting disable guidance.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRecipeCatalog.cs`: preserve authored source
  worktable grouping and vanilla `AllRecipes` order in Add order choices.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoVanillaDefaultSorter.cs`: focused presentation
  sorter using precomputed vanilla-like keys.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackModelBuilder.cs`,
  `V3CargoReadModel.cs`, and `V3CargoBayModelBuilder.cs`: build sort keys and sort displayed rows.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new focused classes.
- `Languages/English/Keyed/CeleTech_Shuttle.xml` and
  `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: polished text and new labels.
- `Docs/Performance/ProfilingAndLogging.md`: shared-candidate and page-only sampling notes.
- `tools/Test-ShuttleModContent.ps1`: source-contract checks for demand-driven sharing and UI-only
  ordering.

## Migration / Save-Load Risk

No game-save schema, Scribe label, module Def name, runtime bucket, holder record, world object, or
launch payload changes. The existing mod setting key `ShowPerformanceDashboard` remains unchanged;
only its default, UI location, and reset ownership change. A missing setting key now resolves to
visible; an explicitly saved player choice remains authoritative. AutoWorkTable queue persistence
is unchanged.

## Implementation Plan / Milestones

### Milestone 1 - Shared ordinary target candidates

- Add a small weak per-host candidate source using `Map.attackTargetsCache` and a short vanilla-like
  freshness epoch.
- Populate it only when an existing weapon selector runs and reuse the list across backends.
- Keep final selection and validation per weapon.
- Verification: no old three-list target enumeration in the selector; no Scribe or Tick owner.

### Milestone 2 - Settings and performance copy

- Move dashboard visibility into the explicit Gameplay working copy.
- Default the navigation entry on while keeping sampling page-scoped and inactive until entry.
- Clarify total/other-process costs, per-Tick tasks, averages, peaks, shares, units, cache
  behavior, and the Gameplay disable path in both languages.
- Verification: Performance preset reset no longer changes the Gameplay-owned visibility toggle.

### Milestone 3 - Vanilla Add order recipe ordering

- Retain each configured source worktable in module-authored order.
- Within a source worktable, copy `AllRecipes` in place and remove the old defName sort.
- Let the existing read-model/search pipeline retain that catalog order for both module types.
- Verification: no queue scheduler, durable runtime state, or save files change.

### Milestone 4 - Cargo default presentation sort

- Precompute category, RimWorld default list priority, category index, and market-value keys once
  per displayed stack.
- Sort ordinary and refrigerated card rows after collection.
- Verification: only page models change; stack action identity remains its existing source indices.

### Milestone 5 - Contracts and validation

- Update docs/source contracts, run diff hygiene, Release build, and content validation.
- Review all changes against no-background-work and UI/command/cargo boundaries.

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

- Equip unlike Native/CE/Particle Lance weapons, enable ordinary auto fire, and verify each keeps
  its own range, LOS, priority, forced-target, warmup, and hit behavior.
- Spawn/despawn or change hostility of targets and verify new candidates appear within the bounded
  refresh epoch; destroyed cached candidates are rejected by normal evaluation.
- Confirm point defense still selects projectiles independently.
- Toggle the Performance page under Gameplay, Apply, and verify navigation appears/disappears;
  opening/closing the page starts/stops sampling.
- With no saved visibility setting, confirm the page entry appears but opening the shuttle still
  selects the ordinary default page and does not acquire a performance capture lease.
- Confirm the performance overview shows blue sampling guidance and yellow disable guidance without
  overlap at supported UI scales.
- Open Add order for Auto Kitchen and Auto WorkTable and compare each source-table group with that
  vanilla table's Add bill menu; explicit XML recipes must remain first and `recipeUsers` recipes
  must follow in Def database order.
- Search/filter Add order choices and verify filtering preserves the relative catalog order.
- Add, move, and save/load several orders as a regression check; existing queue order and priority
  behavior must remain unchanged.
- Open normal, refrigerated, and unassigned cargo bays containing resources, apparel, weapons,
  minified things, silver/gold, and varied market values; verify stable vanilla-like display order.
- Withdraw/deposit/load/unload a sorted row and verify the action still addresses the original
  stack with no duplication, loss, or capacity change.

No holder, cargo transfer, launch, rollback, or recovery implementation is changed. The cargo
manual cases above are presentation-identity regressions required because the Cargo page is touched.

## Progress

- [x] 2026-08-24: Created checkpoint commit `2b58168` for the preceding idle Tick fast paths.
- [x] 2026-08-24: Audited current weapon, settings, Processing, and Cargo implementations.
- [x] 2026-08-24: Reflected local RimWorld 1.6 bill and transporter ordering behavior.
- [x] 2026-08-24: Milestone 1 - added the weak on-demand shared ordinary target candidate
  snapshot and injected it into Native, CE, and Particle Lance composition roots.
- [x] 2026-08-24: Milestone 2 - moved page visibility to the Gameplay working copy, separated
  it from Performance preset resets, localized the ms/Tick header, and polished bilingual copy.
- [x] 2026-08-24: Follow-up - defaulted the page entry on, renamed controller-facing metrics to
  player-facing total/process terms, added a process tooltip, and added blue/yellow page guidance.
- [x] 2026-08-24: Release-copy follow-up - renamed the remaining architectural process tab to
  `Per-Tick tasks` / `每 Tick 处理项` and localized its status/system display fragments.
- [x] 2026-08-24: Milestone 3 - removed the catalog's bench/recipe defName sorts and now preserves
  authored source-bench grouping plus each bench's vanilla `AllRecipes` choice order.
- [x] 2026-08-24: Milestone 4 - added precomputed vanilla-like category/priority/category-index/
  market-value keys and sorted only detached cargo card lists.
- [x] 2026-08-24: Milestone 5 - updated source contracts/docs; diff hygiene, all-project Release
  build, XML/content validation, and focused boundary review passed.

## Surprises & Discoveries

- Auto Kitchen and Auto WorkTable already use the same recipe catalog, so correcting catalog order
  applies to both without a second UI path or runtime service.
- RimWorld's Add bill menu performs no alphabetical sort: it directly indexes `AllRecipes`.
  The catalog's old final defName sort was the source of the ordering mismatch.
- The old selector enumerates all spawned pawns and then attack-target/building groups, so eligible
  pawns may pass through more than one broad source before per-weapon evaluation.
- RimWorld's `AttackTargetsCache.GetPotentialTargetsFor` returns a reusable temporary list; it must
  be copied immediately and never retained directly.
- Cargo stack commands retain transporter/cold indices plus Thing ID; sorting card objects does
  not derive command identity from the new visual row index.
- Sandboxed Release builds could compile the main DLL but could not overwrite an existing
  `Integrations/obj` output. The final build was rerun outside that filesystem restriction and
  completed all four projects with no warnings or errors.

## Decision Log

- 2026-08-24: Share only coarse hostile candidates. Do not share final selected targets between
  unlike weapons because range, muzzle, LOS, CE rules, and priorities are weapon-specific.
- 2026-08-24: Use one short weak host cache populated on demand instead of a map component or
  background scanner.
- 2026-08-24: Include the AttackTarget lister state hash as an immediate spawn/despawn invalidator
  in addition to the 15-Tick freshness bound, preserving quick visibility of newly spawned targets
  without adding a polling service.
- 2026-08-24: Preserve vanilla recipe choice order in the existing cached catalog. Do not add a
  second bill engine or any per-Tick ordering work.
- 2026-08-24: Keep production queue priority UI and scheduler unchanged; "order ordering" in this
  task means the Add order recipe-choice list, not already-queued bill priority.
- 2026-08-24: Default only the Performance navigation entry on. Do not make Performance the
  initially selected shuttle page, because that would start capture on every dialog open.
- 2026-08-24: Apply vanilla transporter ordering to transient card models, not cargo backend lists,
  so gameplay identity and transaction order remain untouched.

## Outcome / Handoff

- Current state: implementation complete and built into the runtime DLLs. The new source is left
  uncommitted after the requested pre-work checkpoint so it can be tested as one reviewable batch.
- Preserved behavior: per-weapon engagement and final validation, point defense, production queue
  persistence/execution, cargo backend order, transfers, holders, launch, and rollback are unchanged.
- Performance visibility: the navigation entry defaults on, opening the shuttle still selects its
  ordinary default page, and capture remains strictly page-enter/page-exit scoped. The overview
  shows blue sampling guidance and yellow Gameplay-setting disable guidance.
- Verification passed on 2026-08-24:
  - `git diff --check`
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU -p:UseSharedCompilation=false -m:1` with 0 warnings and 0 errors across main, Integrations, CE, and Particle Lance projects
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` with 0 failures
- Remaining risk: the manual in-game matrix above is still required, especially mixed-backend
  target acquisition after target spawn/hostility changes and cargo command identity after sorting.
