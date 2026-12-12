# Refrigerated Cargo Trade Bridge

## Purpose / Big Picture

Refrigerated cargo is stored in shuttle-owned custom `ThingOwner` records rather than
directly in pawn inventories or as spawned map items. Vanilla trade source enumeration
therefore omits it even though the cargo remains saved and visible to shuttle cargo
services. This task adds a narrow RimWorld trade bridge so eligible refrigerated cargo
appears in trade dialogs and a completed sale invalidates shuttle cargo caches.

## Scope

- Expose actual refrigerated cargo `Thing` references to vanilla trade enumeration.
- Support settlement and caravan trade while the shuttle is held by a player caravan.
- Support visiting pawn traders for reachable player shuttles on the current map.
- Support orbital traders only when the shuttle overlaps a powered trade beacon's
  tradeable cells.
- Preserve vanilla `TradeUtility.PlayerSellableNow` filtering and vanilla sale transfer.
- Invalidate shuttle cargo read/cache projections after a refrigerated stack is sold.

## Non-Goals

- Do not patch `CaravanInventoryUtility.AllInventoryItems`.
- Do not make refrigerated cargo part of ordinary caravan food, mass, split, inventory,
  unload, or launch enumeration.
- Do not move refrigerated cargo into pawn inventories merely to open a trade dialog.
- Do not create proxy or copied trade stacks.
- Do not change refrigerated holder persistence, launch transfer, rollback, arrival,
  destruction, cooling, capacity, or filter behavior.
- Do not change normal cargo or passenger handling.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/P0_COCKPIT_SEMANTICS_AND_COLD_TRANSFER_RECOVERY_EXECPLAN.md` for
  concurrently present, unrelated working-tree changes that must be preserved.

## Architecture Constraints

- Cargo truth remains in `CompShuttleRefrigeratedCargoRegistry` and its records.
- The trade bridge adapts vanilla trade enumeration only; it does not own cargo business
  policy or mutate holders.
- Vanilla receives the real held `Thing`, so its existing `SplitOff` transaction removes
  full or partial quantities from the true source holder.
- Post-sale cache invalidation routes through `CompModularShuttleCore` and
  `ShuttleController`, not by directly rewriting cached fields.
- Cooling availability affects preservation, not ownership or sellability.
- No `AssemblyState`, `ShuttleProfile`, or `RuntimeState` schema changes are allowed.

## Touched Files

- `Source/Trade/ShuttleRefrigeratedCargoTradeBridge.cs`: focused enumeration,
  eligibility, origin resolution, and post-sale invalidation adapter.
- `Source/Patches/RefrigeratedCargoTradePatches.cs`: narrow Harmony entry points for
  vanilla trade sources and completed-sale notification.
- `Source/Core/CompModularShuttleCore.CargoTrade.cs`: thin controller-routed cargo cache
  invalidation seam.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `plans/REFRIGERATED_CARGO_TRADE_BRIDGE_EXECPLAN.md`: living implementation record.

## Migration / Save-Load Risk

No Scribe label, persisted field, Def name, runtime bucket, world object payload, holder
layout, or migration behavior changes. Existing refrigerated cargo remains in its current
holder. The bridge only exposes existing `Thing` references during a trade session.

## Implementation Plan / Milestones

### Milestone 1: Read-only trade source bridge

- Add distinct enumeration for refrigerated records on caravan-held and map-spawned
  modular shuttles.
- Reproduce vanilla reachability for visiting pawn traders.
- Reproduce powered orbital trade beacon scope for orbital traders.
- Do not require cooling power and do not alter any holder.
- Verification: compile and inspect that only trade-source enumerators call the bridge.

### Milestone 2: Sale completion cache invalidation

- Capture the refrigerated shuttle host before vanilla moves or splits the sold stack.
- After the vanilla trader method returns, invalidate cargo projections through the core
  comp/controller seam.
- Do not replace, prefix-cancel, or reimplement vanilla sale transfer.
- Verification: inspect full-stack and partial-stack paths against vanilla `SplitOff`.

### Milestone 3: Validation and handoff

- Run diff hygiene, Release build, and content validation.
- Update this plan's progress, discoveries, decisions, and outcome.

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

- Player caravan at a settlement: refrigerated goods appear and can be fully sold.
- Player caravan at a settlement: part of a refrigerated stack can be sold; the
  remainder stays in the same refrigerated record.
- Player caravan trading with another caravan: full and partial refrigerated sales work.
- Visiting trader on a map: cargo in a reachable player shuttle appears.
- Visiting trader on a map: cargo in an unreachable player shuttle does not appear.
- Orbital trader: cargo appears only when the shuttle overlaps a powered trade beacon
  tradeable area.
- Trade cancel: no refrigerated holder contents change.
- Same ThingDef in ordinary and refrigerated cargo: counts aggregate without duplicate
  references and the selected quantity is removed exactly once.
- Cooling inactive: existing refrigerated contents remain sellable.
- After sale: cargo mass, capacity, cargo page, food/resource queries, and launch checks
  reflect the remaining amount.
- Save/load after a full or partial sale preserves the exact remaining stack.
- Launch, arrival, rollback, recovery, and destruction behavior remain unchanged.
- No item duplication or loss across all cases.

## Progress

- [x] Confirmed vanilla trade omits custom refrigerated holders.
- [x] Milestone 1 implemented.
- [x] Milestone 2 implemented.
- [x] Milestone 3 verified.

## Surprises & Discoveries

- The existing trade patch only prevents selling the shuttle itself.
- Vanilla caravan trade enumerates only direct pawn inventory contents and does not
  recurse into a shuttle held as an inventory item.
- Vanilla completed sales call `SplitOff` on the actual listed `Thing`; this already
  removes a full stack from its current `ThingOwner` and safely handles partial stacks.
- Map trade has a second private `TradeDeal.InSellablePosition` gate that rejects
  unspawned held things even after their source enumerator includes them. Refrigerated
  cargo therefore needs a narrow position exception after the same reachability or
  orbital-beacon eligibility has been revalidated.

## Decision Log

- Do not patch `CaravanInventoryUtility.AllInventoryItems`; it is shared by unrelated
  caravan systems and would broaden behavior beyond trading.
- Expose real cargo references rather than proxies so vanilla remains transaction owner.
- Enumerate inactive refrigerated records because loss of cooling does not remove
  ownership or make an otherwise tradeable item unsellable.
- Revalidate map eligibility in the `TradeDeal` position patch rather than granting a
  blanket exception to every refrigerated item.
- Leave vanilla `GiveSoldThingToTrader` as transaction owner and only capture the source
  shuttle before sale so the controller can invalidate projections afterward.

## Outcome / Handoff

- Current state: implemented for settlement, caravan, visiting pawn, and orbital trade.
  No launch, rollback, save schema, cooling, capacity, or global caravan inventory code
  was changed.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
    passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
    passed with 0 failures.
  - `git diff --check` passed; only repository line-ending conversion notices were
    reported.
- Manual verification: requires RimWorld testing with the matrix above; it was not run
  in this environment.
- Next step: test full and partial refrigerated sales in-game, beginning with the
  reported settlement/caravan scenario.
