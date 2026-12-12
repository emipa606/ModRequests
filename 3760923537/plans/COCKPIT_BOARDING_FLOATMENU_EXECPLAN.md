# Cockpit Boarding Float Menu

## Purpose / Big Picture

Add a right-click float-menu action on the modular shuttle so a selected player-controlled colonist can be ordered to enter the shuttle cockpit. The user-visible behavior should feel like the existing Medical Bay admission entry, while the implementation reuses the current cargo/transporter loading boundary that launch validation already reads for cockpit crew presence.

## Scope

- Add a shuttle-owned float-menu option for selected colonists.
- Reuse existing cargo loading command/backend flow to enqueue the selected pawn for shuttle loading.
- Validate that cockpit capability and cargo loading read data are available before offering or executing the action.
- Add English and Simplified Chinese keyed text for the menu and failure messages.
- Add explicit compile include for any new `.cs` file.

## Non-Goals

- Do not create a new cockpit holder, occupancy comp, runtime bucket, launch handoff, or save/load state.
- Do not directly mutate `CompTransporter.leftToLoad`, `innerContainer`, `AssemblyState`, `RuntimeState`, cargo backend internals, or holder records from UI/float-menu code.
- Do not change launch validation, arrival restore, rollback, recovery, or existing cargo transfer semantics.
- Do not change crew capacity enforcement beyond the existing launch requirement behavior.
- Do not introduce a broad crew admission superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- Existing Medical Bay float-menu pattern in `Source/Medical/ShuttleMedicalBayFloatMenuUtility.cs`
- Existing cargo command/backend path in `Source/Commands/ShuttleCargoCommands.cs`, `Source/Commands/ShuttleCargoCommandHandler.cs`, and `Source/Cargo/VanillaTransporterCargoBackend.cs`
- Existing launch requirement in `Source/Launch/ShuttleLaunchCrewRequirementUtility.cs`

## Architecture Constraints

- UI/float-menu code may create command intent but must not write cargo, holder, assembly, or runtime truth directly.
- Cargo truth stays behind `IShuttleCargoBackend` and command handlers.
- `ShuttleProfile` remains derived and non-persisted.
- Cargo contents and launch readiness changes must not trigger profile rebuilds.
- Holder transfer, launch rollback, and arrival restore are untouched.

## Touched Files

- `plans/COCKPIT_BOARDING_FLOATMENU_EXECPLAN.md`: active execution record.
- `Source/Cargo/ShuttleCockpitBoardingFloatMenuUtility.cs`: small float-menu helper that reuses passenger eligibility checks and `BeginLoadCargoCommand`.
- `Source/Comps/CompModularShuttle.cs`: wires the new helper into shuttle float-menu options.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new helper.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English menu/failure keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Simplified Chinese menu/failure keys.

## Migration / Save-Load Risk

No save/load schema risk. This task adds no Scribe labels, persisted fields, Def names, holder records, runtime buckets, world-object payloads, or migration behavior. It does add keyed localization entries only.

## Implementation Plan / Milestones

### Milestone 1

- Action: Inspect existing Medical Bay float-menu, cargo loading, and launch crew requirement flows.
- Verification: Confirm the new entry can reuse `BeginLoadCargoCommand` instead of direct holder mutation or a new JobDef.

### Milestone 2

- Action: Add `ShuttleCockpitBoardingFloatMenuUtility` that checks selected pawn/host/profile/transporter/cargo-region eligibility and prepares a one-pawn passenger transferable.
- Verification: Ensure it only executes `BeginLoadCargoCommand` through `ShuttleController.Execute`.

### Milestone 3

- Action: Wire the utility into `CompModularShuttle`, add keyed text, and update the `.csproj`.
- Verification: Compile include present; language keys resolve in both English and Chinese.

### Milestone 4

- Action: Run focused validation.
- Verification: `git diff --check`, Release build, and content validation pass or failures are recorded.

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

Cargo/launch-adjacent behavior changed only by adding a new entry into the existing loading command path. Recommended manual tests:

- Select a healthy player-controlled colonist, right-click a shuttle with cockpit capability, choose the cockpit entry, verify the pawn is queued and walks into the shuttle.
- Try the entry when the shuttle has no cockpit capability and verify a disabled/failure option instead of a successful order.
- Try with insufficient cargo mass capacity and verify the existing loading failure message.
- After the pawn loads, verify launch diagnostics no longer reports the cockpit-colonist-required issue.
- Unload the pawn through the existing crew/cargo UI and verify no duplication or loss.
- Save/load after the pawn is loaded and verify the pawn remains in the existing transporter cargo path.

## Progress

- [x] Milestone 1 inspected existing Medical Bay float-menu, cargo loading command, and launch requirement.
- [x] Milestone 2 added float-menu utility.
- [x] Milestone 3 wired utility, project include, and localization.
- [x] Milestone 4 validation and handoff.

## Surprises & Discoveries

- Launch currently treats any loaded living colonist pawn in the cargo snapshot as satisfying cockpit control; there is no separate cockpit occupancy comp.
- The cockpit module contributes static crew capacity, but the existing launch requirement only checks for a loaded colonist, not a dedicated cockpit seat count.
- Building the full Loading page read model during float-menu generation would scan sendable items too; the final implementation uses a passenger-only check for lower right-click overhead.

## Decision Log

- Reuse `BeginLoadCargoCommand` and the cargo backend instead of introducing a new cockpit holder or job. This preserves the current launch/cargo ownership boundary and avoids new holder transfer risk.
- Use a lightweight passenger-only eligibility check rather than building the full Loading page read model. This follows the same cargo-region and vanilla sendable-pawn rules without scanning all sendable items during right-click menu generation.

## Outcome / Handoff

- Current state: implemented.
- Verification: `git diff --check` passed with LF/CRLF warnings only; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors; `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Next step: manual in-game smoke test for right-click boarding, launch diagnostic clearing, and existing unload path.
