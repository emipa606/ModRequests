# AUTO_WORKTABLE_EXECPLAN

## Purpose / Big Picture

Implement AutoWorkTable as a selected-recipe-repeat shuttle runtime module.
It borrows vanilla or modded worktable recipe ownership through
`sourceBenchDef.AllRecipes`, but its production lifecycle is entirely driven by
module-owned runtime state and cargo broker APIs.

## Scope

This plan does:

- Add an AutoWorkTable shuttle module def and runtime system.
- Treat recipe catalog identity as `(sourceBenchDefName, recipeDefName)`.
- Discover recipes primarily by iterating configured source bench `AllRecipes`.
- Add atomic cargo batch ingredient consumption.
- Add atomic product deposit from module-owned `pendingProducts` into cargo.
- Store production progress only in module runtime state.
- Block production, module removal, and launch while products are pending or work is active.

This plan does not:

- Use `BillStack`, `WorkGiver_DoBill`, jobs, pawn work, or map scans.
- Attach or run vanilla `Bill` objects; the ingredient resolver may create an
  unattached temporary `Bill_Production` only for `IngredientCount` calculation.
- Spawn source bench buildings.
- Directly access `CompTransporter`, `IShuttleCargoBackend`, cargo containers,
  `AssemblyState`, or map storage from the AutoWorkTable runtime system.
- Implement quality, stuff, surgery, mechanitor, unfinished-thing, special-product,
  pawn-product, building-product, or custom `RecipeWorker` recipes.
- Implement the full vanilla `Dialog_BillConfig` surface, multiple bill queues,
  copy/paste bills, repeat-count modes, ingredient search radius, or pawn-work
  assignment controls.

## Architecture constraints

- AssemblyState remains install topology and static configuration only.
- ShuttleProfile remains derived and non-persistent.
- RuntimeState owns selected recipe, active recipe, work progress, timing, and pending products.
- All cargo operations go through `IShuttleCargoResourceBroker`.
- Ingredient consumption must be atomic through `TryConsumeBatch`.
- Product deposit must transfer ownership atomically from `pendingProducts`.
- `pendingProducts` must be a `ThingOwner<Thing>` owned by runtime state.
- If runtime state owns a `ThingOwner`, it must implement `IThingHolder`.
- Prelaunch validation must inspect only a read-only state view.

## Files and components

Expected files:

- `Source/Defs/ShuttleAutoWorkTableModuleDef.cs`
- `Source/Defs/ShuttleModuleType.cs`
- `Source/Defs/ShuttleModuleTypeCatalog.cs`
- `Source/Cargo/IShuttleCargoResourceBroker.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/Profile/Sections/CargoLogisticsProfile.cs`
- `Source/Profile/Contributors/CargoLogisticsProfileContributor.cs`
- `Source/Profile/Extensions/IShuttleProfileContributionSink.cs`
- `Source/Profile/ShuttleProfileAccumulator.cs`
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`
- `Source/Profile/ShuttleProfileFinalizer.cs`
- `Source/Profile/Contributors/BuiltInShuttleProfileContributorResolver.cs`
- `Source/Runtime/Modules/IShuttleModuleRuntimeStateReadOnly.cs`
- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`
- `Source/Runtime/Modules/AutoWorkTable/*`
- `Source/CMC_Shuttle_Extension.csproj`
- `Defs/Production/Shuttle_AutoWorkTableModuleDefs.xml`
- `plans/AUTO_WORKTABLE_EXECPLAN.md`

## Milestones

### Milestone 1: Cargo broker capability

Goal:
- Add explicit deposit capability and atomic cargo operations.

Actions:
- Add `SupportsItemDeposit` to cargo logistics def/profile contribution.
- Add `CargoIngredientRequirement`.
- Add `TryConsumeBatch`, counted `GetAvailableThingDefs`, and `TryDepositFrom` to the broker.
- Keep direct transporter/backend/container access inside broker implementation only.

Verification:
- Build succeeds.
- Existing `TryConsume` and `TryTransferTo` callers keep working.

### Milestone 2: AutoWorkTable defs and catalog helpers

Goal:
- Represent source benches and recipe entries without global recipe scans as the primary path.

Actions:
- Add `ShuttleAutoWorkTableModuleDef`.
- Add source bench, source WorkGiver expansion, allow/block list, timing, power, and virtual skill config fields.
- Add catalog entry and ingredient resolver helpers.
- Reject unsupported recipe categories by default.

Verification:
- Config errors catch invalid timing, speed, source bench, and selection settings.

### Milestone 3: Runtime state and runtime system

Goal:
- Run selected-recipe-repeat production from durable module state.

Actions:
- Add runtime state with selected source/recipe, active source/recipe, `float workLeft`, timing, status, and `pendingProducts`.
- Implement `IThingHolder` for pending products.
- Revalidate selected source/recipe before every cycle.
- Consume ingredients atomically on start.
- Advance work with throttled elapsed ticks and `maxCatchUpTicks`.
- Create products into pending products and deposit through broker.
- Block production while output is blocked.

Verification:
- `CanRemove` and `PreLaunchValidate` block active/pending states.
- Runtime system does not reference forbidden APIs.

### Milestone 4: XML and registration

Goal:
- Make the module loadable and runtime-registered.

Actions:
- Register AutoWorkTable runtime system explicitly.
- Add module type catalog support.
- Add a default AutoWorkTable module XML def.
- Add compile items.

Verification:
- Release build succeeds.

## Progress

- 2026-05-02: Created the AutoWorkTable implementation plan from the selected-recipe-repeat invariants.
- 2026-05-02: Added explicit cargo deposit capability to cargo logistics profile/def contribution.
- 2026-05-02: Added atomic `TryConsumeBatch`, deterministic available ThingDef query, and atomic `TryDepositFrom` broker APIs.
- 2026-05-02: Added AutoWorkTable module def, catalog, ingredient resolver, runtime state, runtime system, command service, and explicit runtime registration.
- 2026-05-02: Added default AutoWorkTable module XML and production module type wiring.
- 2026-05-02: Fixed pre-merge AutoWorkTable hardening issues: pending product state no longer recurses, selected benches must be configured by the module, disabled installed modules still run launch validation, product creation/deposit failure paths are atomic, deposit checks cargo mass before transfer, runtime tick interval is 60, and dynamic catalog display filters locked recipes via `RecipeDef.AvailableNow`.
- 2026-05-02: Confirmed launch validation still runs disabled installed AutoWorkTable records when runtime state exists; only disabled records with missing state are skipped for old-save tolerance.
- 2026-05-02: Changed broker ingredient availability queries to return `ThingDef + Count`, and added resolver `reservedCounts` plus fixed-ingredient-first resolution so one recipe resolution cannot reuse or steal cargo capacity needed by another ingredient.
- 2026-05-02: Product creation failure now suspends recipe checks instead of scheduling an automatic retry, preventing repeated ingredient consumption after products fail to materialize.
- 2026-05-02: Added `allowStuffProducts` to the module def and XML so stuff filtering remains configured through XML, defaulting to conservative rejection.
- 2026-05-02: Added a shuttle control `Production` page modeled after the vanilla Bills tab shape: add a bill/recipe from the configured catalog, show the selected repeat recipe, active work, pending output, and last runtime message.
- 2026-05-03: P0 ingredient transaction hardening completed: AutoWorkTable now stages ingredients in durable runtime-owned `stagedIngredients` instead of destroying cargo at cycle start, re-resolves completion through the `(sourceBenchDefName, recipeDefName)` catalog key, preserves staged ingredients on completion failures, and blocks launch/removal while staged ingredients or pending products exist.
- 2026-05-03: P0 completion-commit hardening completed: if pending products exist while staged ingredients and active production remain, AutoWorkTable enters `CompletionCommitBlocked`, refuses product deposit and work continuation, and keeps launch/removal/recipe changes blocked until the staged ingredient commit is resolved.
- 2026-05-03: Added a cargo availability snapshot for AutoWorkTable recipe checks so one auto-pick/start pass scans shuttle cargo once and reuses ThingDef counts without holding Thing references.

## Verification

- 2026-05-02: `rg` over `Source/Runtime/Modules/AutoWorkTable` found no `CompTransporter`, `IShuttleCargoBackend`, `BillStack`, `WorkGiver_DoBill`, `Job`, map scans, `AllRecipeUsers`, or global `DefDatabase<RecipeDef>.AllDefs` references. The only Bill usage is an unattached temporary `Bill_Production` for ingredient count calculation.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- 2026-05-02: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after the pre-merge hardening fixes; succeeded with 0 warnings and 0 errors.
- 2026-05-02: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after counted cargo availability and no-auto-retry changes; succeeded with 0 warnings and 0 errors.
- 2026-05-02: `rg` over `Source/Runtime/Modules/AutoWorkTable` found no `CountRequiredOfFor(..., null)`, `BillStack`, `WorkGiver_DoBill`, `AllRecipeUsers`, global recipe scans, `CompTransporter`, or `IShuttleCargoBackend` references.
- 2026-05-02: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after fixed-ingredient-first resolver ordering; succeeded with 0 warnings and 0 errors.
- 2026-05-02: Referenced vanilla `ITab_Bills` and `BillStack.DoListing` for UI layout only; the AutoWorkTable page does not instantiate or persist vanilla `BillStack`/`Bill` queues.
- 2026-05-02: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after adding the Production page; succeeded with 0 warnings and 0 errors.
- 2026-05-02: `rg` over AutoWorkTable runtime and Production UI found no `BillStack`, `WorkGiver_DoBill`, `AllRecipeUsers`, global `DefDatabase<RecipeDef>.AllDefs`, or `AddBill(...)` usage.
- 2026-05-03: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after staging ingredient transactions.
- 2026-05-03: `rg` confirmed AutoWorkTable runtime no longer calls `TryConsumeBatch(...)`; start production now uses `TryTakeBatchToOwner(...)` to move real ingredient Things into runtime-owned staging.
- 2026-05-03: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after adding `CompletionCommitBlocked` and making staged ingredient destruction return an explicit result.
- 2026-05-03: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after adding cargo availability snapshots.

## Decision Log

- 2026-05-02: Recipe discovery primary path is configured source bench `AllRecipes`; `RecipeDef.AllRecipeUsers` is diagnostics/fallback only.
- 2026-05-02: Catalog identity is `(sourceBenchDefName, recipeDefName)`.
- 2026-05-02: Ingredient consumption is batch atomic and product deposit is owner-transfer atomic.
- 2026-05-02: Pending products live in runtime state and block production, removal, and launch.
- 2026-05-02: Stuff-based products are rejected by default; enabling `allowStuffProducts` is an explicit XML opt-in and should be paired with stuff selection, persistence, ingredient binding, and product creation support.
- 2026-05-02: Launch validation intentionally includes disabled installed modules so durable blockers cannot be bypassed by toggling a module off.
- 2026-05-02: `allowStuffProducts` exposes the stuff filter decision through XML; default remains `false`.
- 2026-05-02: Product creation errors are treated as manual-intervention errors. A selection change or clear/reselect resets recipe checking; the runtime does not auto-loop into another ingredient consume.
- 2026-05-02: The player entry point is the shuttle control `Production` page, not a vanilla worktable `ITab_Bills`, because AutoWorkTable is a runtime module and must not spawn or impersonate a real source bench.
- 2026-05-03: AutoWorkTable ingredient consumption is a two-phase runtime transaction. Start moves ingredients into `stagedIngredients` and persists active production; completion creates `pendingProducts` first, then destroys staged ingredients and clears active production only after product creation succeeds. Recipe/product failures leave staged ingredients intact under `RecoveryBlocked`.
- 2026-05-03: The pending-products + staged-ingredients + active-production state is a blocked completion commit, not ordinary output blocked. The runtime must not deposit products or retry completion from that state because doing either can duplicate products or separate products from their consumed ingredients.
- 2026-05-03: Cargo availability snapshots are read-only per-operation prechecks. They never consume cargo and never replace the real `TryTakeBatchToOwner` ingredient staging transaction.

## Outcome

- AutoWorkTable is implemented as a selected-recipe-repeat shuttle runtime module. It discovers recipes through configured source bench `AllRecipes`, revalidates the selected source/recipe before every cycle, uses cargo availability snapshots for recipe availability prechecks, stages ingredients through atomic broker owner transfer into durable runtime state, stores progress in module runtime state, creates products into `pendingProducts`, destroys staged ingredients only after product creation succeeds, and deposits products through atomic broker owner transfer after cargo mass capacity passes. Active production, staged ingredients, pending products, and blocked completion commits block both module removal and launch validation, even if the installed module is disabled. A Bills-like `Production` page is available from the shuttle control dialog for selecting and clearing the repeated recipe.
