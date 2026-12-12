# Assembly Mutation Guard

## Purpose / Big Picture

Assembly topology changes currently use several independent validation paths in the command handler, construction system, and removal service. This plan consolidates those checks into one authoritative guard so installs, removals, replacements, and segment removals all make the same safety decision before mutating `AssemblyState`.

## Scope

- Add an authoritative assembly mutation guard for topology safety checks.
- Route install, replacement, removal, and construction-start validation through the guard.
- Make cargo validation fail closed for topology changes that require cargo clearance.
- Stop direct `RemoveModuleCommand` handling from bypassing the work-order removal system.
- Remove or reduce duplicated topology validation helpers.
- Update the project file for any new source file.

## Non-Goals

- Do not change UI polish, VFX, or public third-party extension APIs.
- Do not refactor holder transfer, cargo transfer, launch, rollback, recovery, or save/load structures.
- Do not change durable `AssemblyState`, `RuntimeState`, Scribe labels, Def names, or migration behavior.
- Do not preserve unsafe direct removal compatibility paths.
- Do not perform release-package cleanup.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`

## Architecture Constraints

- `AssemblyState` remains the durable topology truth.
- `RuntimeState` remains durable runtime truth and is not used as topology truth.
- `ShuttleProfile` remains derived and non-persisted.
- UI/actions must mutate topology only through command/service boundaries.
- Cargo truth remains behind the cargo backend/controller and holder transfer services.
- Holder transfer components remain transaction/recovery owners; the guard only blocks unsafe topology mutation around active or recovery transfers.

## Touched Files

- `Source/Runtime/AssemblyMutation/ShuttleAssemblyMutationGuard.cs`: new authoritative topology mutation guard.
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`: route topology commands through the guard and stop direct removal handling.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionSystem.cs`: route begin-construction checks through the guard.
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`: route removal checks through the guard.
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalBlockerChecker.cs`: delete or reduce to a non-authoritative wrapper.
- `Source/CMC_Shuttle_Extension.csproj`: add the new guard compile include and remove obsolete compile includes if needed.
- `Source/Commands/ShuttleAssemblyCommands.cs`: remove the unsafe direct module removal command type.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: translated guard failure messages for active transfer and Medical Bay removal blockers.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: translated guard failure messages for active transfer and Medical Bay removal blockers.
- `Source/Commands/ShuttleModuleRemovalCommandHandler.cs`: route renamed segment-removal start command to the removal service.
- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`: update the existing segment removal command call site to the renamed work-order command.
- `Assemblies/CeleTech_Shuttle.dll`: updated by the Release build validation.

## Migration / Save-Load Risk

No save/load schema risk is intended. This task does not add or remove persisted fields, Scribe labels, Def names, holder records, runtime state buckets, world object payloads, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add `ShuttleAssemblyMutationGuard` with install, replace, remove, segment removal, cargo-clearance, and transfer-clearance methods.
- Verification: Source search confirms runtime blockers and fail-closed cargo checks are centralized.

### Milestone 2

- Action: Update `ShuttleAssemblyCommandHandler` so install/replacement commands call the guard and direct `RemoveModuleCommand` is not handled.
- Verification: Search confirms direct topology removal no longer mutates `AssemblyState` from the command handler.

### Milestone 3

- Action: Update `ShuttleAssemblyConstructionSystem` so begin-construction checks use the guard while final apply revalidates through commands.
- Verification: Search confirms duplicated construction cargo/removal helpers are removed or unused.

### Milestone 4

- Action: Update `ShuttleModuleRemovalService` to use the guard for module and segment removal and remove the independent blocker checker.
- Verification: Search confirms no duplicated topology blocker helpers remain.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

This task does not change holder transfer, cargo transfer, launch, rollback, recovery, save/load, or destruction behavior. Because it touches topology blockers around cargo and holders, recommended in-game smoke checks are:

- Attempt direct module removal through any remaining developer command path and verify it is unsupported.
- Attempt work-order removal of cargo, refrigerated cargo, medical bay, mech charger, habitat, and prison modules while occupied or queued and verify removal is blocked.
- Attempt replacement of required modules and verify required-slot replacement is allowed only when all runtime blockers pass.
- Attempt segment removal with cargo queued or modules installed and verify removal is blocked.

## Progress

- [x] Read architecture docs and audited existing divergent validation paths.
- [x] Add authoritative guard.
- [x] Route commands through the guard.
- [x] Route construction and removal services through the guard.
- [x] Remove duplicate blocker implementation.
- [x] Run search cleanup and build validation.
- [x] Block construction start and final completion while a removal order is active.
- [x] Rename segment-removal start command to `StartSegmentRemovalCommand`.
- [x] Make Medical Bay, Mech Charger, Habitat, and Prison Cell occupancy comp checks fail closed when removing or replacing those module types.
- [x] Replace remaining user-facing removal-service hardcoded status messages with keyed translations.
- [x] Run final P0 grep, build, and content validation.

## Surprises & Discoveries

- The command handler, construction system, and removal blocker checker each had their own cargo or runtime removal checks.
- Some existing cargo checks already failed closed while the construction path still had fail-open behavior when the cargo backend was unavailable.
- The old removal blocker checker could be deleted outright after `ShuttleModuleRemovalService` moved to the guard.
- The guard needed two new translated Medical Bay blocker messages because the old code used hardcoded English for patient-transfer and patient-occupancy blockers.
- Segment removal was already routed through `ShuttleModuleRemovalService.StartSegmentRemoval`; only the command name was misleading.

## Decision Log

- Direct `RemoveModuleCommand` handling will be removed from the assembly command handler so module removal must go through the work-order removal service.
- `RemoveModuleCommand` itself was deleted because this is a development build and no compatibility path is required for unsafe direct removal.
- `ShuttleModuleRemovalBlockerChecker` was deleted instead of kept as a wrapper to avoid preserving a second validation surface.
- Final mutation helpers re-check the guard immediately before calling `AssemblyMutationController` so start checks and final apply checks use the same rule source.
- `StartSegmentRemovalCommand` replaces `RemoveSegmentCommand` so command naming matches the work-order path and cannot be mistaken for a direct topology mutation.
- Occupancy comp absence now blocks corresponding module removal/replacement because those comps are the authoritative holder/occupancy surface for those module types.
- Remaining removal-service user-facing construction-active and segment-removal-start messages use translation keys rather than inline English.

## Outcome / Handoff

- Current state: Implemented. Topology mutation validation is centralized in `ShuttleAssemblyMutationGuard`; direct module removal is no longer handled; construction, replacement, and removal use the same guard; construction/removal work orders are mutually exclusive.
- Verification: `rg` cleanup found no old topology helper names or direct `RemoveModuleCommand`/`RemoveSegmentCommand` references. `StartSegmentRemovalCommand` appears only at the command definition, removal handler, and existing action-router call site. `ModuleRuntimeCoordinator.CanRemoveModule` appears only in the guard. `AssemblyMutationController.RemoveModule` and `RemoveSegment` appear only in `ShuttleModuleRemovalService`, where they are guarded immediately before mutation. `ShuttleAssemblyConstructionSystem` blocks active removal in begin-segment construction, begin-module construction, `DebugComplete`, and final `TryComplete`. `git diff --check` passed with CRLF warnings only. `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed.
- Next step: In-game smoke test the blocker matrix for cargo, refrigerated cargo, medical bay patients, charging mechs, habitat occupants, prison cell prisoners, and required-slot replacement.
