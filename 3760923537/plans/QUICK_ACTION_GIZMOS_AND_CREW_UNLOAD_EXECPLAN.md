# Quick Action Gizmos And Crew Unload Selector

## Purpose / Big Picture

Add lightweight shuttle quick-access gizmos for loading colonists and opening launch, plus a Crew page dialog that lets the player select ordinary colonists to unload from loaded cargo or Habitat. The work stays at the UI/action-router layer and reuses existing callbacks and command/service paths rather than creating new passenger truth or directly mutating holders.

## Scope

- Add quick gizmos that open existing load-cargo and launch UI flows only.
- Add a Crew page "Unload colonists..." operation that opens a selection dialog.
- Build unload candidates from existing `CrewPageData` / `CrewCardModel`.
- Execute selected unloads through existing `ShuttleControlV2CrewMedicalActionRouter` methods.
- Add English and Chinese keyed translations.
- Add explicit compile includes for new source files.

## Non-Goals

- Do not add persistent passenger state, registries, managers, save fields, or migration behavior.
- Do not directly mutate `ThingOwner`, cargo backend internals, Habitat/Medical occupancy, `RuntimeState`, `AssemblyState`, pawn jobs, or launch state.
- Do not touch assembly mutation guard, P0 removal safety, VFX, balance, third-party public API, or cargo/launch transaction internals.
- Do not include Medical Bay patients, mechs, animals, entities, prisoners, or unsupported entries in the first unload selector version.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User request for quick action gizmos and Crew unload selector.

## Architecture Constraints

- `AssemblyState` remains durable topology truth.
- `RuntimeState` remains durable runtime truth.
- `ShuttleProfile` remains derived and non-persistent.
- UI reads from read models and invokes callbacks/action routers/commands only.
- Cargo and holder transfer truth remains behind existing cargo, Habitat, Medical, and launch services.
- The new dialog owns only local UI selection state.

## Touched Files

- `Source/UI/V2/QuickActions/ShuttleQuickActionGizmoProvider.cs`: quick access `Command_Action` provider.
- `Source/UI/V2/Crew/Unload/*.cs`: unload option, candidate builder, dialog, card drawer, and batch executor.
- `Source/Core/Building_ModularShuttle.cs` or existing gizmo aggregation point: append quick action gizmos.
- `Source/UI/V2/ShuttleControlCrewPage.cs`: open unload selector from Crew operations panel.
- `Source/UI/V2/CrewPage/ShuttleCrewActionPanelDrawer.cs`: replace Habitat eject-all operation button with unload selector callback.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: new UI strings.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: new UI strings.
- `Source/CMC_Shuttle_Extension.csproj`: compile includes for new `.cs` files.

## Migration / Save-Load Risk

No save/load risk is intended. This task adds UI-only classes and translations and does not add persisted fields, Scribe labels, Def names, runtime buckets, holder records, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Wire quick action gizmos to existing modal launcher/opening callbacks.
- Verification: Search confirms the provider does not execute commands or mutate state.

### Milestone 2

- Action: Add unload option, candidate builder, card drawer, selector dialog, and batch executor.
- Verification: Search confirms only existing crew action router methods are called for unload/eject.

### Milestone 3

- Action: Connect Crew page operation button to the selector dialog and translations.
- Verification: Crew operations drawer does not build passenger lists or execute commands directly.

### Milestone 4

- Action: Update project compile includes and run validation.
- Verification: Build passes and content validation parses translation XML.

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

- Select a shuttle and click quick load; verify the existing load cargo window opens and no pawn is loaded automatically.
- Select a shuttle and click quick launch; verify the existing launch flow opens and launch is not executed automatically.
- Open Crew page, click "Unload colonists...", verify only CargoLoaded/Habitat colonist pawns appear.
- Include Medical Bay, mech charger, animal, prisoner, or entity entries and verify they do not appear in the first-version selector.
- Select CargoLoaded and Habitat colonists, confirm unload, and verify existing unload/eject action router paths run.
- Reopen after state changes and verify stale selections fail safely rather than partially unloading.

## Progress

- [x] Located existing gizmo, modal launcher, Crew page data, and action-router entry points.
- [x] Add quick action gizmo provider.
- [x] Add Crew unload selector classes.
- [x] Connect Crew operations panel.
- [x] Add translations and compile includes.
- [x] Run verification.
- [x] Polish batch-unload failure feedback, Crew operations naming, and Quick Load label clarity.
- [x] Add explicit Cockpit crew-card source support for the unload selector and add a translated open-console gizmo label.
- [x] Add a quick unload colonists gizmo that opens the existing passenger unload selector.

## Surprises & Discoveries

- Existing V2 modal launching is centralized in `ShuttleControlV2ModalLauncher`.
- Existing per-card Crew unload/eject operations already route through `ShuttleControlV2CrewMedicalActionRouter`.
- `Dialog_ShuttleLoadCargoV2` already opens on the passenger tab by default, so the quick load gizmo can reuse the existing load-cargo window directly.

## Decision Log

- Keep the unload feature as local UI state plus existing action-router calls, not a new command or persistent passenger service.
- Use descending transporter/loaded indexes for cargo-loaded unload execution to reduce index-shift risk.
- Replace the Crew page Habitat eject-all operation with an unload selector opener; single-card remove actions remain unchanged.
- Return a small batch-unload result to the dialog. Validation failures leave the selector open, while execution failures close it after showing feedback so stale passenger cards are not reused.
- Rename the right-side operation panel to Crew operations because it now covers both CargoLoaded and Habitat unload candidates.
- Represent cockpit-loaded pawns with `CrewCardSourceKind.Cockpit` in the Crew read model, while keeping unload execution on the existing loaded-cargo action-router path.
- Use `CT_Shuttle_GizmoOpenLabel` for the open-control gizmo label instead of an empty visible label.
- Extract `ShuttlePassengerUnloadDialogLauncher` so the Crew page and quick unload gizmo share the same selector-opening path.
- Keep the quick unload gizmo as a UI opener only; unloading remains in `Dialog_ShuttlePassengerUnloadSelector` -> `ShuttlePassengerUnloadBatchExecutor` -> `ShuttleControlV2CrewMedicalActionRouter`.

## Outcome / Handoff

- Current state: Implemented and polished. Quick load, quick unload, and quick launch gizmos are exposed from the shuttle building. Quick unload opens the existing selector dialog for ordinary Cockpit/CargoLoaded/Habitat colonists only.
- Boundary check: New quick action and unload selector classes do not reference `ThingOwner`, cargo backend internals, `AssemblyState`, `RuntimeState`, holder containers, pawn jobs, or direct unload/eject commands. Batch execution calls only `ShuttleControlV2CrewMedicalActionRouter.UnloadLoadedCrew` and `EjectHabitatOccupant`.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed with LF/CRLF warnings only. `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed. A focused search of the quick-action/unload code found no direct references to `ThingOwner`, cargo/backend internals, durable shuttle state, pawn jobs, or direct mutation commands.
- Remaining risk: Needs in-game smoke testing for quick gizmo visibility, launch targeting handoff, and mixed CargoLoaded/Habitat unload ordering.
