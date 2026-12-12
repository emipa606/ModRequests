# Caravan Relaunch Landing Acceptance Fix

## Purpose / Big Picture

Fix modular-shuttle map-cell targeting after the shuttle has arrived as a caravan-held
inventory item and is launched again. The launch gizmo is present, but visually clear landing
areas can be rejected because the shared "allow crushable plants" landing validator currently
requires at least one crushable plant to be present before it reports that the footprint is
usable.

The intended player-visible outcome is that a clear, unobstructed cell is selectable, while
cells containing only crushable plants remain selectable and genuinely blocked cells remain
rejected.

The separate caravan "cannot move" state is not a landing failure. RimWorld deliberately
prevents a caravan carrying a shuttle from walking and expects it to leave through the
shuttle launch command. The modular shuttle continues to mirror that vanilla rule.

## Scope

- Correct the shared modular-shuttle landing-footprint validator so a fully clear footprint is
  usable even when it contains no plant.
- Preserve the existing allowance for crushable plants.
- Preserve full visual-footprint clearance for the 5x9 logical / 7x9 visual shuttle.
- Audit every direct and indirect consumer of the shared landing validator: existing-map
  targeting, unopened-map targeting, empty-tile targeting, VisitSite automatic landing,
  caravan-world-object map entry, and unresolved-arrival recovery.
- Rebuild the Release DLL and run focused repository validation.
- Record a manual test matrix for caravan-held relaunch and ordinary map-side launch.

## Non-Goals

- Do not let a caravan carrying a modular shuttle travel on foot.
- Do not change caravan mass, movement speed, pathing, or `CantMove` policy.
- Do not change the caravan launch gizmo, world-target selection, map-target handoff, or
  arrival-option composition.
- Do not change holder transfer, cargo transfer, launch execution, rollback, recovery, or
  caravan inventory ownership.
- Do not change landing footprint sizes, shuttle Defs, graphics, rotations, or animation.
- Do not add a landing manager, broad helper, superclass, or new persisted state.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/SHUTTLE_5X9_LOGICAL_FOOTPRINT_EXECPLAN.md`
- `plans/GENERATED_MAP_LANDING_TARGET_EXECPLAN.md`
- `plans/EMPTY_TILE_LANDING_MAP_EXECPLAN.md`
- `plans/CARAVAN_SHUTTLE_RELAUNCH_GIZMO_CACHE_FIX_EXECPLAN.md`

## Architecture Constraints

- Landing validation remains a read-only world/targeting concern and must not mutate assembly,
  profile, runtime, cargo, or holder state.
- The existing `ModularShuttleExistingMapLandingTargeter` and
  `ModularShuttleLandInSpecificCellArrivalAction` remain the target-selection and arrival
  owners.
- Full visual clearance remains derived from Def metadata; no hard-coded 7x9 footprint may be
  introduced.
- The caravan launch service and its holder/cargo transaction are unchanged.
- No new source class is required for this focused correction.

## Touched Files

- `Source/World/ModularShuttleVisitSiteArrivalUtility.cs`: correct the successful
  blocker-free-footprint result while preserving the `hasCrushablePlant` output.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `plans/CARAVAN_RELAUNCH_LANDING_ACCEPTANCE_FIX_EXECPLAN.md`: progress, decisions,
  verification, and handoff.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, XML keys, holder records, runtime state buckets,
world object payloads, arrival-action fields, or migration behavior change. Existing saves and
in-flight modular specific-cell arrival actions retain the same serialized structure.

## Implementation Plan / Milestones

### Milestone 1: Correct clear-footprint acceptance

- In `CanUseLandingFootprintAfterCrushingPlants`, return success after every footprint and
  interaction cell has passed the blocker checks.
- Continue to report separately through `hasCrushablePlant` whether vanilla rejection may be
  overridden specifically for a crushable plant.
- Do not change terrain, fog, roof, pawn, building, skyfaller, conduit, or bounds rules.
- Verification: review the focused diff and build.

### Milestone 2: Automated validation

- Run diff whitespace validation.
- Run the Release build so RimWorld receives the corrected DLL.
- Run repository content validation.
- Record that landing interaction still requires in-game confirmation.

### Milestone 3: Shared-access impact audit

- Trace all references to interactive landing reports, automatic safe-cell search, and
  modular-shuttle drop helpers.
- Confirm which access paths were affected by the old gate and which only compose world
  arrival options without evaluating a map cell.
- Confirm the corrected helper does not override a non-plant vanilla rejection.
- Avoid changing specific-cell arrival, holder transfer, recovery ownership, or option
  composition unless the audit identifies a separate reproducible defect.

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

Release packaging is not required for this focused local fix unless the user requests a
package or upload.

## Verification

- `git diff --check`: passed. Git reported only the repository's normal LF-to-CRLF
  working-copy warnings; no whitespace errors were found.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors. The build updated
  `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed with
  0 failures. XML parsing, Def identities, texture references, English/Chinese localization
  keys, required runtime assets, and Windows/macOS shader bundle metadata passed.
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1`: passed; the
  dry-run manifest contains 372 files, including both required runtime DLLs and no Source,
  debug-symbol, backup, or nested-zip entries.
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package`: passed;
  created `release/CeleTech Arsenal - Shuttle Extension.zip`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath
  "release\CeleTech Arsenal - Shuttle Extension.zip"`: passed with 0 failures. Release
  contamination validation scanned 399 archive entries and all 19 required runtime entries
  were present.
- RimWorld in-game landing selection remains pending.

## Manual Test Matrix

- Caravan-held relaunch to an already-open map: select a completely clear cell with no plant;
  confirm the ghost is valid and launch proceeds.
- Caravan-held relaunch to an already-open map: select an area containing only ordinary
  crushable plants; confirm it remains valid and the plants are cleared on arrival.
- Caravan-held relaunch: attempt cells overlapping a pawn, wall, non-conduit building,
  skyfaller, impassable terrain, thick/natural roof, or map edge; confirm they remain invalid.
- Ordinary map-side shuttle launch to an existing map: repeat clear-cell and plant-only
  selection to confirm the shared validator behaves consistently.
- Check all four shuttle rotations near map edges and obstacles; confirm the 7x9 visual
  clearance remains enforced.
- Confirm the caravan carrying the shuttle still cannot walk and that the launch gizmo remains
  usable.
- Launch with representative cargo and holder occupants, then confirm normal arrival restore
  behavior. The implementation does not alter those paths, but this guards the surrounding
  relaunch scenario.

## Progress

- [x] Caravan relaunch world targeting, map targeter, and movement lock audited.
- [x] Fault isolated to the blocker-free return value in the shared landing validator.
- [x] ExecPlan created before source modification.
- [x] Milestone 1: focused source correction implemented.
- [x] Milestone 2: automated validation completed.
- [x] Milestone 3: shared-access impact audit completed.
- [ ] In-game manual matrix completed by the user.

## Surprises & Discoveries

- The caravan relaunch path already reaches the modular map-parent Harmony patch and the
  existing modular targeter once the held-shuttle lookup cache is valid.
- Before the fix, `CanUseLandingFootprintAfterCrushingPlants` returned
  `hasCrushablePlant` after all cells passed blocker checks. This made a clean empty footprint
  fail and a plant-containing footprint pass, reversing the intended role of the output flag.
- RimWorld's vanilla `Caravan.CantMove` includes a held passenger shuttle. The modular
  `CantMove` patch intentionally supplies the same behavior because vanilla does not recognize
  the custom modular shuttle type through `Caravan.Shuttle`.
- Existing-map targeting, generated-map targeting, and empty-tile targeting all converge on
  `ModularShuttleExistingMapLandingTargeter.BeginTargeting`, so the one shared correction
  covers map-side launch and caravan-held relaunch without per-entry exceptions.
- VisitSite automatic landing, tracked caravan-world-object map entry, and unresolved-payload
  map recovery all converge on `DropModularShuttleAtSafeCell`. Under the old gate, clear cells
  were rejected throughout safe-cell search and those flows could degrade to the
  bounds-only fallback. The correction restores normal safe-cell selection for all three.
- World-level VisitSite/settlement/trade/Milira option availability does not call the landing
  cell validator. Those options were not hidden or rejected by this bug; the affected stage
  was manual cell selection or automatic map placement after choosing an option.
- `ModularShuttleLandInSpecificCellArrivalAction` intentionally relies on the cell targeter for
  obstacle acceptance and rechecks only map/footprint bounds at arrival. This audit does not
  broaden arrival-time behavior or alter its persisted action data.

## Decision Log

- Fix the boolean success result at its source instead of adding a caravan-only exception.
  The validator is shared by target feedback, safe landing search, and plant clearing, so the
  correction must be consistent across launch origins.
- Preserve `hasCrushablePlant` as an output flag. It is still needed to distinguish a vanilla
  landing rejection caused only by a plant from a genuinely invalid landing cell.
- Keep the caravan movement lock unchanged because it is vanilla shuttle behavior and prevents
  the caravan from carrying an entire shuttle overland.
- Do not refactor the already-established targeter or arrival action for a one-line logic
  correction.
- Add a focused comment at the corrected return so future changes do not collapse the
  footprint-success result and the plant-exception output back into one meaning.
- No additional access-specific source patch is needed: every affected manual or automatic
  path already uses the corrected shared utility.

## Outcome / Handoff

- Current state: implemented. A footprint now succeeds after every cell passes the blocker
  checks, regardless of whether a crushable plant is present. The separate plant flag still
  permits the intended plant-only exception to vanilla landing rejection.
- Shared-access audit: existing/opened/generated/empty-tile cell targeting and the three
  automatic safe-placement consumers are covered by the shared correction. World option
  availability, caravan movement, and arrival-action validity were not controlled by this
  boolean.
- Unchanged by design: caravan movement, launch transaction, holder/cargo transfer, arrival
  action schema, landing footprint size, graphics, and targeter ownership.
- Verification: diff hygiene, Release build, repository content validation, package creation,
  and release-zip validation passed.
- Remaining risk: landing-cell interaction and arrival need in-game confirmation, especially
  a completely empty cell, a plant-only cell, a genuine blocker, and all four rotations.
- Next step: test caravan-held relaunch to an already-open map. A clear empty cell should now
  show a valid ghost and accept the click; the caravan itself should remain unable to walk.
