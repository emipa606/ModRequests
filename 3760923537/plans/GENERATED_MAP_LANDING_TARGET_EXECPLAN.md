# Generated Map Landing Target Selection

## Purpose / Big Picture

Let a modular shuttle target a world object whose map has not been opened yet, open that map, let the player choose a landing cell, and then continue through the existing launch and arrival path. The work should reuse the current specific-cell targeter and arrival action instead of creating a new shuttle launch flow.

## Scope

- Add a world-object float-menu option for unopened `MapParent` targets that can generate a playable map.
- Generate or open the target map before cell targeting begins.
- Reuse `ModularShuttleLandInSpecificCellArrivalAction` for the selected landing cell.
- Make holder-transfer preflight recognize the modular shuttle specific-cell arrival action.
- Add localization for the new menu and map-generation failure messages.

## Non-Goals

- Do not create a new travelling shuttle world object flow.
- Do not move launch transaction, cargo transaction, rollback, or holder-transfer ownership out of their existing services.
- Do not add global observed-map state like the radar reference implementation.
- Do not change shuttle save/load schema, holder manifest schema, cargo schema, or runtime state buckets.
- Do not unload or close the generated map automatically in this task.
- Do not add a broad "landing manager" or superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`

## Architecture Constraints

- UI/world targeting may construct an arrival action, but launch execution remains in the launch services.
- Holder-transfer compatibility stays in holder-transfer preflight helpers.
- The specific-cell arrival action remains responsible only for arrival-time dropping and arrival validation.
- Cargo backend/controller ownership is unchanged.
- No new persisted profile/runtime truth is introduced.

## Touched Files

- `Source/World/ModularShuttleExistingMapLandingTargeter.cs`: add unopened-map option and map-generation before targeting.
- `Source/World/ModularShuttleLandInSpecificCellArrivalAction.cs`: keep arrival path robust when applying a stored landing cell.
- `Source/World/ModularShuttleLandingMapHoldService.cs`: temporarily prevent pre-opened landing maps from being removed while the shuttle is targeting or travelling to them.
- `Source/Patches/MapParent_ModularShuttleLandingMapHoldPatches.cs`: patch map-removal checks for eligible landing targets.
- `Source/CMC_Shuttle_Extension.csproj`: add explicit compile includes for new `.cs` files.
- `Source/Launch/ShuttleLaunchArrivalReflectionUtility.cs`: add a narrow arrival-action compatibility helper.
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.Preflight.cs`: allow modular specific-cell arrival for holder restore preflight.
- `Source/Launch/HolderTransfer/Handlers/Habitat/HabitatHolderPreflightHandler.cs`: allow modular specific-cell arrival for Habitat living transfer preflight.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add English text for the new option/failures.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add Simplified Chinese text for the new option/failures.

## Migration / Save-Load Risk

No new Scribe labels, persisted fields, Def names, saved holder records, runtime state buckets, world object payloads, or skyfaller payloads are planned. The existing modular specific-cell arrival action keeps the same serialized fields.

## Implementation Plan / Milestones

1. Add an unopened-map float-menu path in `ModularShuttleExistingMapLandingTargeter.cs`.
   - Behavior: existing maps keep the existing "land in existing map" option; unopened map parents get an option to open the map and begin the same landing-cell targeter.
   - Prohibited: no global observed-map state and no new launch service.
   - Verification: build.
2. Add narrow holder-transfer compatibility.
   - Behavior: holder-transfer preflight treats `ModularShuttleLandInSpecificCellArrivalAction` as a confirmed shuttle landing arrival.
   - Prohibited: no holder manifest structure changes.
   - Verification: build.
3. Add localization and robust arrival-cell handling.
   - Behavior: new messages are localized directly, and arrival uses the existing landing-cell safety utility.
   - Prohibited: no `\u`-escaped Chinese text.
   - Verification: XML parse/content validation if practical.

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

- From a spawned modular shuttle, choose an unopened site/settlement map target and confirm the new "open map and choose landing zone" menu option.
- Confirm the map opens, the shuttle ghost appears, rotation keys work, and invalid landing cells reject input.
- Confirm a selected landing cell returns to the existing launch confirmation/launch path.
- Launch with normal cargo and verify arrival at the selected cell.
- Launch with Medical Bay, Habitat, Mech Charger, and Prison Cell occupants where available; verify preflight allows supported specific-cell arrival and restores occupants on arrival.
- Save/load while the shuttle is in flight with this arrival action, then verify arrival still restores contents without duplication or loss.
- Cancel targeting after map generation and verify no launch occurs.
- Trigger launch validation failure after choosing the cell and verify cargo/holder rollback remains owned by the existing launch services.

## Progress

- [x] Read current world targeter, custom specific-cell arrival action, holder-transfer preflight, and plan requirements.
- [x] Add ExecPlan-guided implementation.
- [x] Run validation commands.
- [x] Fix pre-opened task maps being removed before the shuttle arrives.

## Surprises & Discoveries

- Existing-map landing already uses a custom `ModularShuttleLandInSpecificCellArrivalAction`.
- Holder-transfer preflight currently recognizes vanilla specific-cell and visit-site arrivals but not the modular specific-cell arrival action.
- `TravellingTransporters` rechecks `StillValid` at arrival, so the modular specific-cell arrival action needs to remain valid if the opened target map is no longer loaded before arrival.
- `Site.ShouldRemoveMapNow` removes an opened site map when there are no blocking pawns/buildings/incoming transporters; for some site parts it also removes the world object. Pre-opening a landing map creates this empty-map window before the shuttle arrives.

## Decision Log

- Use `GetOrGenerateMapUtility.GetOrGenerateMap` only as a pre-targeting step, then reuse the current cell targeter and arrival action.
- Do not mirror the radar's global observed-map state; this feature belongs to shuttle targeting rather than a shared game component.
- Keep compatibility recognition as a small helper instead of broadening reflection utility into launch orchestration.
- Keep generated target maps open through landing selection and launch arrival; automatic map closing is intentionally out of scope for this pass.
- Let `ModularShuttleLandInSpecificCellArrivalAction` regenerate the target map if it disappeared before arrival, while preserving the same serialized fields.
- Prevent map removal only while the modular shuttle landing flow owns the short targeting window or while a travelling modular specific-cell arrival targets the same `MapParent`.

## Outcome / Handoff

Implemented.

- Modular shuttles now get an unopened-map float-menu option for eligible non-space `MapParent` targets: open the target map, choose a landing zone, then continue through the existing launch action.
- Pre-opened target maps are held during landing selection and while the matching modular shuttle specific-cell arrival is in flight, preventing task sites from disappearing as empty maps.
- If the player cancels landing selection or launch validation fails after a generated map was opened for selection, the generated map is allowed to close without removing the task world object.
- Existing-map exact-cell landing remains on the existing path.
- `ModularShuttleLandInSpecificCellArrivalAction` can survive a missing target map at arrival by regenerating the map and clamping/finding an in-bounds landing cell through the existing landing utility.
- Holder-transfer preflight now recognizes `ModularShuttleLandInSpecificCellArrivalAction` for Medical Bay, Habitat, Mech Charger, and Prison Cell restore checks.
- Added English and Simplified Chinese localization directly as readable text.

Verification:

- `git diff --check`: passed.
- Localization XML parse: passed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed, failures 0.

Remaining manual risk:

- Needs in-game validation on unopened site/settlement targets with normal cargo and holder occupants.
- Canceling targeting leaves only a short transient hold; after it expires, the generated selection map can close while the world object stays.
- This pass does not add custom auto-close behavior after arrival.
