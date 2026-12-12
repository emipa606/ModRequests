# Shuttle Bugfix Round ExecPlan

## Purpose / Big Picture

Fix the current gameplay/UI regressions reported after stopping the V3 de-V2 refactor:
mech eject dialog coverage, mech charger save/load display, world-map shuttle icon, tree
crushing on landing, relaunch from trade/visit sites, flight smoke removal, pawn/corpse icon
display, and mech charging eligibility.

The goal is a bugfix pass, not another architecture refactor.

## Scope

- Add a dedicated mech charger eject/unload dialog path for held charging mechs.
- Preserve and display held charging mechs correctly after loading a save.
- Fix the modular shuttle world object texture path used by close/expanded world-map zoom.
- Clear crushable plants in the modular shuttle landing footprint before visit-site shuttle drop.
- Keep visit-site/trade-site arrivals compatible with relaunch after landing.
- Disable flight vapor/smoke visuals.
- Improve UI icon drawing for pawns/corpses where existing `Widgets.ThingIcon` fallback is insufficient.
- Relax only clearly over-strict mech charger eligibility checks that block valid colony mechs.

## Non-Goals

- Do not resume V3 de-V2 refactoring.
- Do not delete V2 fallback or V3 compatibility paths.
- Do not redesign cargo backend, holder transfer, launch transfer, save/load schema, or runtime systems.
- Do not change Scribe labels or Def names.
- Do not add new cargo/holder transfer semantics beyond the listed bug fixes.
- Do not rewrite world targeting or launch validation wholesale.
- Do not change gameplay balance except where needed to make valid mechs charge and valid shuttles land/relaunch.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- This ExecPlan

## Architecture Constraints

- UI reads through read models and writes through command/action interfaces.
- Holder contents remain owned by their holder comps and transfer services.
- Cargo backend internals are not mutated directly by UI.
- Launch/arrival changes must not bypass holder transfer rollback/recovery ownership.
- Bridges/adapters must not become gameplay orchestration owners.

## Touched Files

Expected:

- `Source/Comps/CompShuttleMechChargerOccupancy.cs`: save/load reconciliation and read access for held mechs.
- `Source/Comps/MechCharger/MechChargerOccupancyEjectionService.cs`: safe ejection behavior if needed.
- `Source/MechCharging/MechChargerAdmissionValidator.cs`: narrow charging eligibility fixes.
- `Source/MechCharging/ShuttleMechChargerUtility.cs`: vanilla charger fallback check if needed.
- `Source/UI/V2/Crew/Unload/*`: dedicated mech unload/eject dialog reuse or sibling dialog.
- `Source/UI/V3/Pages/Crew/*`: V3 crew operations entry if needed.
- `Source/UI/Common/*`: shared neutral icon drawing helper if needed.
- `Source/World/ModularShuttleVisitSiteArrivalAction.cs`: landing preparation before shuttle drop.
- `Source/World/ModularShuttleVisitSiteArrivalUtility.cs`: landing footprint helper.
- `Source/Launch/ShuttleWorldTargetingService.cs`: keep spawned away-map controller eligibility without settlement-map interception.
- `Source/Launch/Caravan/*`: low-overhead adapter for modular shuttles held by vanilla caravans.
- `Source/Patches/TradeUtility_ModularShuttleCaravanPatches.cs`: hide modular shuttles from player sellables.
- `Source/Patches/Caravan_ModularShuttlePatches.cs`: add modular shuttle launch gizmo and movement block to carrying caravans.
- `Source/World/ModularShuttleIncoming.cs`: arrival notification if needed.
- `Source/Rendering/FlightVfx/Vapor/ShuttleFlightVfxVaporDebugSettings.cs`: disable vapor drawing.
- `Defs/WorldObjects/WorldObjectDefs_Shuttle.xml`: world object texture path.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: localization keys if a new dialog entry is added.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: localization keys if a new dialog entry is added.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for any new `.cs` files.

## Migration / Save-Load Risk

No planned Scribe label, Def name, or persisted schema changes.

Save/load risk exists because mech holder post-load reconciliation is in scope. Compatibility
policy: existing saves must keep held charging mechs; missing or stale charging records should
be rebuilt from the holder contents rather than losing visibility or eject capability.

## Implementation Plan / Milestones

### Milestone 1: Planning and audit

- Action: inspect current dirty worktree, relevant mech charger, UI, world object, arrival, and VFX code.
- Verification: read-only `rg`, `git status`, and file inspection.

### Milestone 2: Low-risk visual fixes

- Action: fix world-object texture path and disable vapor/smoke drawing.
- Verification: build and content validation.

### Milestone 3: Landing footprint plant clearing

- Action: clear crushable plants in the shuttle footprint before visit-site shuttle drop.
- Verification: build; manual landing test later.

### Milestone 4: Mech charger save/load display and charging eligibility

- Action: rebuild read-visible mech records from held contents after load and avoid removing valid held mechs because module assignment is temporarily unresolved.
- Verification: build; manual save/load with held charging mechs.

### Milestone 5: Dedicated mech eject dialog

- Action: add a dedicated mech eject selector using existing command/action boundaries.
- Verification: build; manual dialog test later.

### Milestone 6: Pawn/corpse icon drawing

- Action: add or reuse a neutral icon helper for pawn/corpse display and wire the affected UI surfaces.
- Verification: build; manual UI icon check later.

### Milestone 7: Settlement trade relaunch adapter

- Action: let vanilla settlement trade form a caravan, then adapt player caravans holding a modular shuttle so the shuttle cannot be sold and can relaunch without generating a settlement map.
- Verification: build; manual settlement trade/relaunch smoke later.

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

- Mech charger:
  - Put multiple colony mechs into shuttle charging bay.
  - Save while mechs are held inside; load the save.
  - Confirm mechs appear in Crew/Mechanoids and can be ejected without launching again.
  - Confirm full-charge auto-eject still works.
  - Confirm no duplication or loss after save/load.
- Dedicated mech dialog:
  - Open mech eject dialog with no held mechs.
  - Open with one held mech and eject it.
  - Open with multiple held mechs, select all/none, and eject selected.
- Landing:
  - Land on a map tile with trees under the footprint; trees under the footprint should be crushed/removed before shuttle drop.
  - Confirm non-plant blockers are not silently destroyed by this bugfix.
- Trade/visit site:
  - Launch to a settlement and open trade.
  - Confirm the modular shuttle is not listed as sellable cargo.
  - Close trade and select the player caravan that holds the modular shuttle.
  - Confirm it has the launch gizmo and cannot path-move while carrying the shuttle.
  - Relaunch from that caravan to a colony map or valid site.
  - Confirm held occupants, holder-staged things, and refrigerated cargo restore on modular shuttle arrival.
  - Launch to a visit site and confirm map landing/relaunch still works.
- World-map texture:
  - Launch to world map and zoom in/out; modular shuttle world object should use a valid texture.
- Flight visuals:
  - Launch and land; vapor/smoke should not draw.
- Pawn/corpse icons:
  - Check held living pawns, held/dead pawns, corpses, and modded pawn-like things in cargo/crew/medical UI.

## Progress

- [x] Milestone 1 initial audit started.
- [x] Milestone 2 low-risk visual fixes.
- [x] Milestone 3 landing footprint plant clearing.
- [x] Milestone 4 mech charger save/load display and eligibility.
- [x] Milestone 5 dedicated mech eject dialog.
- [x] Milestone 6 pawn/corpse icon drawing.
- [x] Trade/visit relaunch controller requirement narrowed for spawned away-map shuttles.
- [x] Reversed the heavy settlement-map workaround after design review.
- [x] Added a low-overhead caravan-held modular shuttle adapter for settlement trade relaunch.
- [x] Fixed caravan-held relaunch readiness so a controller can come from either the shuttle cockpit snapshot or the player caravan after settlement trade.

## Surprises & Discoveries

- The worktree already contains extensive unrelated UI refactor changes; this bugfix pass must avoid reverting them.
- `Defs/WorldObjects/WorldObjectDefs_Shuttle.xml` points `<texture>` at `World/WorldObjects/CT_ModularShuttle`, but the only current world texture file is `World/WorldObjects/Expanding/ModularShuttle/KunPengWorldObject.png`.
- Flight vapor drawing is gated by `ShuttleFlightVfxVaporDebugSettings.DrawVapor`, currently `true`.
- Vanilla source audit under `_ModDevReference/.../Assembly-CSharp` shows `CompLaunchable.GetTransportersFloatMenuOptionsAt` delegates settlement/site actions through world object shuttle float-menu options, and settlement trade uses `TransportersArrivalAction_Trade.CanTradeWith` on top of settlement visit checks.
- `TransportersArrivalAction_Trade.Arrived` calls `TransportersArrivalAction_VisitSettlement/FormCaravan.Arrived`; vanilla `FormCaravan.Arrived` explicitly gives `transporters[0].RemoveShuttle()` to caravan inventory. This is why the modular shuttle appeared as a sellable cargo row in the settlement trade dialog.
- Generating a settlement map just to trade and relaunch is too heavy for the desired fix. The current fix keeps vanilla's caravan trade environment and adapts that caravan only at interaction points.
- Vanilla `Caravan.Shuttle` only recognizes `Building_PassengerShuttle`, so modular shuttles need a small Harmony adapter instead of trying to make the vanilla property see them.
- Vanilla `Widgets.ThingIcon(Rect, Thing)` already has special handling for `Corpse` and pawn portraits. The mod bug was most likely from UI surfaces bypassing or failing before fallback, so the fix keeps vanilla drawing first and adds a neutral fallback helper.
- Existing holder-transfer preflight only has safe support for land-in-shuttle specific-cell arrivals and visit-site arrivals. Full settlement/trade caravan-holder transfer is broader than this bugfix and remains debt.

## Decision Log

- Keep this as a bugfix plan instead of resuming UI de-V2 work.
- Use existing command/action boundaries for mech ejection rather than mutating holder state from UI.
- Keep the world-map zoom texture fix as a Def texture-path correction, not a renderer rewrite.
- Disable flight smoke by turning off the existing vapor draw gate instead of deleting VFX code.
- Clear only plants in the shuttle landing footprint; do not silently destroy buildings, items, rocks, cargo, or holders.
- For unsupported mech charging, use a small charge-need utility that prefers vanilla mech energy and then fills recognized charge-like needs by rate.
- For trade/visit relaunch, allow a spawned away-map shuttle to use a local non-downed player colonist controller instead of requiring a cockpit passenger inside the cargo snapshot.
- Do not generate a settlement map for settlement trade relaunch. Keep the vanilla trade caravan, but prevent the shuttle from being sold and add a modular relaunch command to that caravan.
- Keep the adapter low overhead: no map generation, no global tick scanning, no persistent registry. It scans only when trade sellables are evaluated, caravan gizmos are requested, or the player chooses a launch target; same-tick caravan lookup is cached.
- For split holders, do not rebuild the whole holder environment at the trade site. Audit manifest Thing IDs across the caravan plus the shuttle transfer state before launch, then let existing modular arrival restore holder state from the transporter container.
- For caravan relaunch energy/mass quoting, use the controller's existing launch cargo snapshot as the base so refrigerated, medical, and external runtime mass remain represented, then add the vanilla caravan payload mass excluding the shuttle itself.
- For caravan relaunch controller checks, accept a loaded cockpit colonist from the shuttle cargo snapshot or a non-downed player colonist in the carrying caravan. This avoids requiring a manual re-load into the cockpit after vanilla settlement trade caravanizes the shuttle.
- Do not add full settlement/trade holder-transfer concurrency semantics in this round; that needs a dedicated ExecPlan and manual transfer matrix.
- Use `ShuttleThingIconDrawer` as a neutral UI helper so V2 and V3 can fall back for corpses/modded pawns without moving gameplay state.

## Outcome / Handoff

- Current state: code changes for the listed bugfix pass are implemented. The settlement/trade relaunch fix now uses a Harmony caravan-held modular shuttle adapter instead of the rejected heavy settlement-map workaround.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed after the caravan controller-readiness fix; Git reported LF/CRLF normalization warnings only.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Manual smoke status: not run in-game yet.
- Remaining debt:
  - Full settlement/trade holder-transfer concurrency for every specialized holder remains unexpanded; current fix blocks relaunch if an active holder manifest references things that are not reachable from the caravan or shuttle transfer state.
  - Caravan relaunch intentionally mirrors the vanilla shuttle relaunch flow and does not introduce a broad transaction rollback layer for partial vanilla inventory transfer failure.
  - Manual tests are still needed for save/load held charging mechs, dedicated mech eject dialog, trade/visit relaunch, world-map zoom texture, landing tree crushing, no-smoke launch/landing, and corpse/modded pawn icons.
- Next step: perform the manual smoke matrix in-game.
