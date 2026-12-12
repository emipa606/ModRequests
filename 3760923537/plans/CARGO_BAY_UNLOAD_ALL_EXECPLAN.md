# Cargo Bay Unload All

## Purpose / Big Picture

Add a per-cargo-bay action that unloads all contents from that bay to cells near the shuttle. The feature must preserve the existing UI command boundary: cargo UI sends intent, command handlers and cargo services perform holder mutations.

## Scope

- Add a bay-level unload action to cargo bay contents UI.
- Unload ordinary loaded cargo from normal cargo bays.
- Unload refrigerated cargo from refrigerated cargo bays.
- Keep per-stack unload and transfer behavior unchanged.
- Add localization for the new button, confirmation, success, and unavailable messages.

## Non-Goals

- Do not change launch cargo handoff, rollback, arrival, or recovery policy.
- Do not change save/load schema or persisted holder record shape.
- Do not add profile rebuild triggers for cargo contents.
- Do not merge ordinary cargo and refrigerated cargo business logic into UI classes.
- Do not unload passengers through the cargo bay button; passenger unloading remains under crew unload flows.
- Do not refactor unrelated cargo load, transfer, or filter configuration behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/CARGO_BAY_UNLOAD_ALL_EXECPLAN.md`

## Architecture Constraints

- UI reads cargo bay contents through read models/action targets and writes only by commands/actions.
- Cargo truth remains behind cargo backend and refrigerated cargo services.
- `ShuttleProfile` stays rebuildable and non-persisted; cargo content changes do not dirty profile.
- Holder mutations must re-resolve actual cargo by stable identity before moving anything.
- Bridge classes remain adapters and do not gain business orchestration.

## Touched Files

- `plans/CARGO_BAY_UNLOAD_ALL_EXECPLAN.md`: active execution record.
- `Source/UI/Common/Actions/Cargo/*.cs`: bay unload UI action contract and target policy.
- `Source/UI/ShuttleControl/Actions/Cargo/*.cs`: bay unload UI action implementation.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBayContentsV3.cs`: add bay-level button.
- `Source/UI/ShuttleControl/Shell/Composition/*.cs`: wire action dependencies.
- `Source/UI/ShuttleControl/Shell/ShuttlePageActions.cs`: expose new cargo action.
- `Source/Commands/ShuttleCargoCommands.cs`: add normal cargo bay unload command.
- `Source/Commands/ShuttleCargoCommandHandler.cs`: execute normal cargo bay unload command.
- `Source/Cargo/IShuttleCargoBackend.cs`: add backend bulk-unload entry point.
- `Source/Cargo/VanillaTransporterCargoBackend.cs`: forward bulk unload to adapter.
- `Source/Cargo/VanillaTransporterAdapter.cs`: execute ordinary cargo bulk unload.
- `Source/Commands/ShuttleRefrigeratedCargoCommands.cs`: add refrigerated bay unload command.
- `Source/Commands/ShuttleRefrigeratedCargoCommandHandler.cs`: execute refrigerated unload command.
- `Source/Cargo/Refrigerated/IShuttleCargoColdTransferService.cs`: expose refrigerated direct unload.
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: execute refrigerated direct unload.
- `Source/CMC_Shuttle_Extension.csproj`: include new `.cs` files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English UI strings.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Chinese UI strings.

## Migration / Save-Load Risk

No save/load schema change is intended. Existing refrigerated cargo holder records and normal transporter contents are mutated at command time only. No Scribe labels, Def names, runtime state buckets, or world object payload fields should change.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add command/backend/service paths for normal and refrigerated bay unload.
- Verification: Build compiler catches interface wiring; manual review verifies holder mutation remains in backend/service.

### Milestone 2

- Action: Add UI action/policy and dialog button with confirmation.
- Verification: Button is disabled for empty/unloadable bays and does not depend on selected row.

### Milestone 3

- Action: Add localization, compile includes, and final polish.
- Verification: Run whitespace check and build.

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

## Verification

- `git diff --check`: passed; only existing CRLF conversion warnings were printed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors. Release build updated `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed; failures 0.

## Manual Test Matrix

- Open a normal cargo bay with multiple loaded item stacks and use the bay-level unload action.
- Confirm items drop near the shuttle and no stack remains in the bay.
- Use normal bay unload with a partial stale UI snapshot if possible; command should fail safely rather than unload the wrong item.
- Open a refrigerated bay with multiple cold stacks and unload all.
- Confirm cold contents drop near the shuttle and no duplication occurs.
- Confirm empty bay button is disabled.
- Confirm per-stack unload and count unload still work.
- Confirm passenger unloading remains handled by crew unload dialogs.
- Save/load after using the action; cargo state remains consistent.

## Progress

- [x] Initial plan created.
- [x] Command/backend/service unload paths implemented.
- [x] UI actions and button wiring implemented.
- [x] Localization and compile includes updated.
- [x] Validation run and outcome recorded.

## Surprises & Discoveries

- Ordinary loaded cargo already supports per-stack unloading through `UnloadLoadedCargoEntryCommand`.
- Refrigerated cargo supports transfer to normal cargo but does not yet expose direct unload to map.
- The working tree contained many unrelated pre-existing edits; this task avoided reverting or reshaping them.

## Decision Log

- Add a bay-level command/action rather than letting the dialog loop over `ThingOwner` directly, preserving UI write boundaries.
- Implement refrigerated direct unload rather than cold-to-normal-then-unload, so the action is not blocked by normal cargo capacity and avoids extra holder churn.
- Keep the quick action inside the cargo bay contents dialog header instead of adding another hover button to each bay card, preserving the existing card layout density.
- Block bay-level passenger unloading in the normal cargo backend; crew/passenger unload remains in the crew unload tools.

## Outcome / Handoff

- Current state: Implemented. Cargo bay contents dialogs now expose a bay-level unload action, routed through UI actions and commands.
- What changed: ordinary cargo bays unload through `IShuttleCargoBackend.UnloadLoadedCargoBay`; refrigerated bays unload through `IShuttleCargoColdTransferService.TryUnloadColdCargoBay`.
- What did not change: per-stack unload, count unload, cargo filters, cargo transfer, launch cargo handoff, rollback, arrival, and save/load schema.
- Verification: `git diff --check`, Release build, and content validation passed.
- Remaining risk: manual in-game testing is still needed for normal bay unload, refrigerated bay unload, stale UI snapshots, and save/load after unload.
