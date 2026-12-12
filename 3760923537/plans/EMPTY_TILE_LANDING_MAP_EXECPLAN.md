# Empty Tile Landing Map

## Purpose / Big Picture

Let a modular shuttle land on an otherwise empty world tile by opening a temporary landing map, choosing a specific landing cell, and then using the existing modular specific-cell launch and arrival path. This avoids RimWorld's caravan/settle path that can place the shuttle into a pawn inventory instead of leaving it as a map entity.

## Scope

- Add a small temporary `MapParent` world object for empty-tile shuttle landing maps.
- Add an empty-tile float-menu option in shuttle world targeting.
- Reuse the existing map-opening and specific-cell targeter wherever practical.
- Keep generated empty-tile landing maps alive while targeting or while the shuttle is travelling to them.
- Clean up unused temporary landing maps/world objects when targeting is canceled or launch validation fails.
- Add Defs, localization, and explicit compile includes.

## Non-Goals

- Do not patch or rewrite caravan inventory, settlement inventory, or FormCaravan internals.
- Do not make the empty-tile landing object a quest site or settlement.
- Do not change cargo transaction, holder transfer, launch rollback, or recovery ownership.
- Do not add a broad landing manager/superclass.
- Do not change existing task-site or existing-map landing behavior except for narrowly shared helper reuse.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/GENERATED_MAP_LANDING_TARGET_EXECPLAN.md`

## Architecture Constraints

- World targeting may construct a `TransportersArrivalAction`, but launch execution remains in launch services.
- Empty-tile landing map lifecycle belongs to small world/targeter helpers, not cargo or holder services.
- Holder/cargo transfer boundaries are unchanged.
- No `ShuttleProfile` or runtime state bucket changes.
- New `.cs` files must be added to `Source/CMC_Shuttle_Extension.csproj`.

## Touched Files

- `Source/Launch/ShuttleWorldTargetingService.cs`: add empty-tile landing option only when the tile has no settlement/site/map parent.
- `Source/World/ModularShuttleEmptyTileLandingTargeter.cs`: create temporary landing map object and hand off to existing map landing targeter.
- `Source/World/ModularShuttleTemporaryLandingSite.cs`: small `MapParent` for generated empty-tile landing maps.
- `Source/World/ModularShuttleExistingMapLandingTargeter.cs`: expose a narrow helper for opening a map and selecting a landing cell.
- `Source/World/ModularShuttleLandingMapHoldService.cs`: extend cleanup decisions for temporary landing sites.
- `Source/Patches/MapParent_ModularShuttleLandingMapHoldPatches.cs`: continue to use the shared map-removal hook.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes.
- `Defs/WorldObjects/WorldObjectDefs_Shuttle.xml`: temporary landing-site world object def.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English menu/failure text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Simplified Chinese menu/failure text.
- `Languages/English/DefInjected/WorldObjectDef/CeleTech_Shuttle.xml`: English world-object text.
- `Languages/ChineseSimplified/DefInjected/WorldObjectDef/CeleTech_Shuttle.xml`: Simplified Chinese world-object text.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build.

## Migration / Save-Load Risk

This adds one new `WorldObjectDef` and new world object class. It should not add new Scribe fields to shuttle runtime/cargo/holder state. Existing saves without the new world object are unaffected. If a save contains a temporary landing site, it should be loadable through the new Def/class and should clean itself up through normal map lifecycle if unused.

## Implementation Plan / Milestones

1. Add empty-tile landing targeter and temporary landing-site MapParent.
   - Behavior: create a temporary map parent only for valid empty tiles.
   - Prohibited: no caravan inventory changes.
   - Verification: build.
2. Hook empty-tile options into shuttle world targeting.
   - Behavior: keep FormCaravan available, add exact-cell map landing as a separate option.
   - Prohibited: do not affect task-site `MapParent.GetShuttleFloatMenuOptions`.
   - Verification: hover/click validation still has options.
3. Add cleanup and localization.
   - Behavior: canceled/failed empty-tile map selection removes the temporary world object after its short hold; successful arrival leaves a usable map for optional settlement.
   - Prohibited: no `\u` escaped Chinese text.
   - Verification: content validation.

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

- Empty tile: choose "open landing map", cancel targeting, wait for cleanup; verify temporary map/world object disappears without affecting anything else.
- Empty tile: choose landing cell and launch; verify the shuttle lands at the chosen cell as a map entity, not in pawn inventory.
- Empty tile: launch with cargo and holder occupants; verify cargo/holder restore behavior matches task-site exact-cell landing.
- Empty tile: after arrival, use settle command if available; verify the shuttle remains on the map.
- Task site and existing map: verify previous landing behavior still works.
- Launch validation failure after opening an empty-tile map: verify cleanup happens without item/occupant loss.

## Progress

- [x] Started implementation planning after user approved empty-tile landing path.
- [x] Added `ModularShuttleEmptyTileLandingTargeter` to create a temporary landing map only for valid empty tiles.
- [x] Added `ModularShuttleTemporaryLandingSite` as a small `MapParent` with settle command and map-removal behavior.
- [x] Hooked the empty-tile landing option into shuttle world targeting while leaving the existing FormCaravan option available.
- [x] Reused the existing exact-cell landing targeter by exposing `BeginTargeting` internally.
- [x] Extended generated-map cleanup so unused temporary landing maps remove their world object, while task-site generated maps still only close the generated map.
- [x] Added Def, compile includes, and English/Simplified Chinese keyed plus DefInjected text.
- [x] Ran validation.
- [x] Fixed empty-tile return/camera instability by keeping temporary maps while a modular shuttle is spawned there and stopping the world targeter before entering map-cell targeting.

## Surprises & Discoveries

- The existing generated-map hold service was already the right narrow place to protect opened maps during targeting/flight.
- Temporary empty-tile maps need to remove the temporary world object on unused cleanup; generated task-site maps must not remove their task world object.
- `canHaveFaction` is set explicitly on the temporary landing-site Def so assigning `Faction.OfPlayer` does not depend on parent defaults.
- RimWorld's `Map.AnyBuildingBlockingMapRemoval` does not mean "any building"; in the inspected source it only protects Odyssey grav anchor/engine objects. A spawned modular shuttle must be checked explicitly for temporary landing maps.
- Leaving the world targeter active while handing off to a map-cell targeter creates overlapping targeting state for empty-tile float-menu flows. Stop the world targeter before starting local landing-cell targeting.

## Decision Log

- Use a dedicated temporary `MapParent` rather than fixing or depending on the caravan inventory/settlement path.
- Reuse existing specific-cell arrival and holder-transfer compatibility instead of adding a separate empty-tile arrival action.
- Keep the original `FormCaravanHere` empty-tile option; add exact-cell map landing as a separate float-menu option.
- Do not create a broad landing manager. The implementation is split between a small targeter, a small temporary `MapParent`, and the existing hold service.
- Keep the temporary landing site's map alive while a modular shuttle is spawned on it; let it clean up only after the shuttle and blocking pawns/incoming transporters are gone.

## Outcome / Handoff

Implemented. Follow-up fix added for camera instability after empty-tile travel by tightening targeter handoff and temporary-map removal conditions. Manual in-game testing is still needed for cancel cleanup, exact-cell empty-tile arrival, launch back to a base map, post-arrival settle command, and cargo/holder regression.

## Verification

- `git diff --check`: passed; only CRLF normalization warnings from Git.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed with 0 failures.
