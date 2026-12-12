# Other Settings, DBH Occupants, and Medical Guest Access ExecPlan

## Purpose / Big Picture

Add a V3-styled Other Settings dialog for payload lift energy and base-use permissions, make DBH sanitation support for prison-cell prisoners and Medical Bay patients explicit, and allow friendly visitors/allies to use the Medical Bay without permitting the shuttle to depart with them.

The implementation preserves the existing settings action/dialog path, external-module read ports, Medical Bay command/read-model boundary, and formal Medical Bay holder launch transaction.

## Scope

- Add persisted Other Settings for payload lift energy per kilogram, player-colonist onboard facility use at a player home map, and player-mech onboard facility use at a player home map.
- Apply payload lift energy through the flight-energy calculator without rewriting derived shuttle profiles.
- Apply the home-map permissions through focused admission/use policies for Habitat, Medical Bay, Mech Charger, and DBH occupant service.
- Make DBH servicing explicitly include Habitat occupants, prison-cell prisoners, and Medical Bay patients when DBH has supplied their needs.
- Admit friendly visitors and allies to the Medical Bay through the existing admission commands.
- Block launch while a friendly non-player Medical Bay patient is still aboard.
- Add English and Simplified Chinese UI/failure text.

## Non-Goals

- No changes to cargo, holder export/restore, launch rollback, arrival recovery, or save/load transfer formats.
- No automatic ejection of visitors/allies before launch.
- No hard compile-time dependency on DBH and no override of DBH's own prisoner-need settings.
- No broad rewrite of the Settings page, Medical Bay UI, or external-module runtime.
- No support for hostile pawns, colony prisoners, animals, or mechs as Medical Bay patients.

## Source Context

- `Docs/00_PROJECT_CONTEXT.md` through `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/MEDICAL_BAY_MVP_EXECPLAN.md`
- `plans/PLAYER_CONFIG_SETTINGS_PHASE1_EXECPLAN.md`
- `Docs/Integrations/AdditionalModuleDocs/DBHIntegrationPlan.md`
- Current DBH 1.6 source under the user-provided reference directory, especially `NeedsUtil`, `Need_Bladder`, and `Need_Hygiene`.

## Architecture Constraints

- Persist the new values in a dedicated `IExposable` settings object; keep the root ModSettings class as composition/migration only.
- Use the existing Settings UI actions and dialog launcher; the dialog may mutate ModSettings only through that established settings-control boundary.
- Keep base-use, Medical Bay patient access, and DBH occupant eligibility in separate focused policy classes.
- Keep DBH as a reflection-backed external runtime and consume occupants through the external occupant read port.
- Reuse the existing Medical Bay transfer preflight to reject non-departing patients before any holder mutation.
- Do not change `ThingOwner` ownership, export, rollback, restore, quarantine, or arrival logic.

## Touched Files

- Settings persistence, sanitizer, read-model, action/dialog composition, and a new V3 Other Settings dialog.
- Flight energy calculator and focused onboard-use admission sites.
- Medical Bay admission/candidate/launch-preflight policy sites.
- DBH runtime occupant filtering and integration documentation.
- English/Simplified Chinese keyed language files.
- Old-style `.csproj` compile includes.

## Migration Risk

- Settings schema version advances to 4. Existing saves receive 0.05 Wd/kg payload lift energy with both player-home use permissions disabled by default.
- No game-save schema or holder-transfer schema changes.
- Launch becomes intentionally stricter only when a non-player friendly patient is held in the Medical Bay.

## Milestones

1. Add and persist Other Settings, then expose them through a V3-styled dialog.
2. Route payload energy and home-map onboard-use permissions through focused policies.
3. Make DBH prisoner/Medical Bay roles explicit without bypassing DBH need creation.
4. Extend Medical Bay admission to friendly visitors/allies and add pre-transfer launch rejection.
5. Localize, update documentation, and validate.

## Manual Test Matrix

- Change payload cost, quote a flight with 100 kg payload, set cost to zero, reset defaults, and reload the game.
- At a player home map, toggle colonist use and verify Habitat/Medical Bay/DBH colonist service; verify visitors/prisoners are not reclassified as colonists.
- At a player home map, toggle mech use and verify Mech Charger admission; verify non-home-map behavior remains available.
- With DBH prisoner needs enabled, verify a prison-cell prisoner receives bladder/hygiene servicing; with those DBH options disabled, verify this mod does not invent the needs.
- Verify a held Medical Bay patient receives DBH bladder/hygiene servicing while unspawned.
- Verify a friendly visitor can self-admit and an allied downed pawn can be carried into the Medical Bay.
- Verify hostile pawns and colony prisoners are rejected as Medical Bay patients.
- Verify treatment still works for a friendly non-player patient.
- Verify launch/readiness is blocked while a visitor/ally is held, with no holder mutation or launch manifest creation.
- Discharge the visitor/ally and verify launch succeeds.
- Verify player-owned Medical Bay patients still export, roll back, restore, save/load, launch, and arrive through the existing transfer path.

## Progress

- 2026-07-19: Read the governing architecture documents and relevant settings, Medical Bay, launch, external occupant, and DBH source paths.
- 2026-07-19: Confirmed DBH currently discovers prison-cell and Medical Bay occupants but lacks an explicit supported-role policy; DBH itself controls whether prisoners receive bladder/hygiene needs.
- 2026-07-19: Confirmed carried Medical Bay admission and the admission-candidate read model currently exclude friendly visitors/allies.
- 2026-07-19: Confirmed formal Medical Bay launch transfer already has a preflight seam suitable for rejecting non-departing patients before holder mutation.
- 2026-07-19: Added versioned Other Settings persistence and a V3-styled dialog reached through the existing settings actions/launcher path.
- 2026-07-19: Routed payload lift cost through the flight-energy calculator and player-home facility permissions through focused Habitat, Medical Bay, Mech Charger, and external-host read policies.
- 2026-07-19: Made DBH service roles explicit for Habitat occupants, prison-cell prisoners, and Medical Bay patients; the runtime still services only DBH needs that exist.
- 2026-07-19: Added friendly visitor/ally Medical Bay admission and a pre-transfer launch rejection for all non-authorized Medical Bay patients.
- 2026-07-19: Added English/Simplified Chinese text and updated the DBH integration documentation.
- 2026-07-19: Polished the Other Settings dialog after visual review: removed the explanatory side column, expanded the settings panel, reserved non-overlapping space around the payload controls, inset those controls from the card border, and changed both home-map permission defaults to disabled with a version-4 migration.

## Surprises & Discoveries

- DBH service code does not require pawns to be spawned and its need mutation path is compatible with holder-contained pawns; the reported gap is primarily an eligibility/intent and configuration visibility issue rather than a need for a new DBH holder.
- The Medical Bay self-admission validator is permissive, but its UI candidate builder and carried-admission validator are not, creating inconsistent access behavior.

## Decision Log

- Default both new home-map permissions to disabled. Version-4 migration applies these defaults to earlier settings data; players explicitly opt into using shuttle facilities while parked at a player base.
- Treat the payload setting as the one-time lift energy in Wd/kg already represented by the flight calculator; do not convert it into a profile rebuild trigger.
- Allow only living, humanlike, non-hostile visitors/allies as external Medical Bay patients. Colony prisoners remain assigned to the Prison Cell.
- Never automatically eject an external patient. Block launch before the existing Medical Bay transfer transaction and require player discharge.
- Keep DBH prisoner need creation under DBH's own settings; this integration services needs that exist.
- Carry the effective colonist base-use permission to the separately compiled integration assembly through a backwards-compatible, read-only `ShuttleExternalHostInfo` property. Preserve the existing public constructor and default its new overload value to allowed.
- Treat slaves as player-owned departing patients, while quest lodgers and hosted/non-player patients remain non-departing.
- Keep the historical performance-default migration gated to settings versions below 2. Advancing Other Settings to version 4 must not reapply that unrelated migration to players who intentionally use the legacy-looking performance combination.

## Verification

- Passed: `git diff --check` (line-ending notices only; no whitespace errors).
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with both main and integration assemblies built, 0 warnings, and 0 errors.
- Passed: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; 167 XML files parsed, 3017 keys per language scanned, and 0 failures.
- Passed: every new C# file is included exactly once in its old-style project file.
- Not run: in-game manual test matrix. It requires RimWorld runtime maps, factions, holder contents, and DBH settings.

## Outcome

Implemented the V3 Other Settings page, persisted gameplay settings, explicit DBH prisoner/Medical Bay occupant support, friendly external Medical Bay access, and pre-transfer prevention of taking visitors/allies away. Existing holder export, rollback, restore, and arrival code was not changed. Automated build and content validation pass; the documented in-game matrix remains for runtime verification.
