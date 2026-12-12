# MODULE_READINESS_HARDENING_EXECPLAN

## Purpose / Big Picture

Before large module development begins, harden the shuttle architecture so future shield,
weapon, life-support, workbench, and third-party module work cannot accidentally break
state boundaries, save/load compatibility, UI command boundaries, or release packaging.

When complete, developers can safely start the first wave of built-in shuttle modules
without turning ShuttleController, CargoBackend, or Profile into god objects.

## Scope

This plan does:

- Clean Codex task routing and stale plan references.
- Add release/package hygiene so generated build artifacts and backups are not shipped.
- Close remaining UI/controller transitional surfaces.
- Add save schema version scaffolding for AssemblyState and RuntimeState.
- Remove read-path mutations from UI read ports.
- Add a minimal install-time budget gate or documented budget scaffold.
- Fix FlightProfile capacity type mismatch.
- Split the largest cargo backend into smaller private components only after behavior is pinned.
- Define the final module-development readiness gate.

This plan does not:

- Implement shield gameplay.
- Implement weapon gameplay.
- Implement workbench / production modules.
- Publish third-party API.
- Rewrite vanilla transporter integration from scratch.
- Delete historical backup code unless a release-packaging task explicitly confirms it is safe.

## Architecture constraints

- AssemblyState stores installation topology and static config only.
- ShuttleProfile remains derived and non-persistent.
- RuntimeState owns durable live values.
- UI reads through ReadModels / ReadPorts and writes through Commands.
- Modules must not directly mutate core state.
- Bridges remain integration boundaries, not business controllers.
- Cargo remains a core first-class object.
- No runtime energy truth may move into CompRefuelable, CompLaunchable, UI state, or Profile.

## Files and components

Expected files:

- `AGENTS.md`: task routing and stale-doc quarantine.
- `.gitignore`: local build, IDE, debug-symbol, and generated release-output hygiene.
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`: current Codex prompt templates.
- `Docs/06_ACCEPTANCE_CHECKLIST.md`: module readiness gate checklist.
- `Docs/MODULAR_SHUTTLE_MODULE_GAMEPLAY.md`: planned gameplay design for future built-in modules.
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`: this plan.
- `tools/New-ReleasePackage.ps1`: release dry-run manifest and optional package creation.
- `Source/Core/CompModularShuttleCore.cs`: UI entry boundary and tick cleanup.
- `Source/Core/ShuttleAssemblyReadSnapshotBuilder.cs`: core-owned builder from live assembly state to detached UI read projection.
- `Source/Snapshots/ShuttleAssemblyReadSnapshot.cs`: detached assembly read projection for UI read models.
- `Source/Snapshots/ShuttleCargoSnapshot.cs`: detached cargo read projection for UI/launch/cargo diagnostics.
- `Source/Snapshots/ShuttlePowerRuntimeSnapshot.cs`: detached power runtime read projection for UI/bridges.
- `Source/Commands/ShuttleCommandContext.cs`: remove concrete controller compatibility surface.
- `Source/Commands/ShuttleCargoCommandHandler.cs`: stop constructing UI with concrete controller.
- `Source/Launch/ShuttleWorldTargetingService.cs`: replace controller parameter with narrow launch context.
- `Source/Launch/ElectricShuttleLaunchService.cs`: replace controller dependency with launch input/request seams.
- `Source/UI/ShuttleUIPorts.cs`: remove read-path mutation.
- `Source/UI/ShuttleControlReadModel.cs`: consume detached assembly snapshot instead of live assembly state.
- `Source/AssemblyState/ShuttleAssemblyState.cs`: save version scaffold.
- `Source/Core/ShuttleRuntimeState.cs`: save version scaffold.
- `Source/AssemblyState/ShuttleCargoRegionConfigState.cs`: optional save version / legacy migration cleanup.
- `Source/Profile/Sections/FlightProfile.cs`: use float capacity.
- `Source/Profile/ShuttleProfileBuilder.cs`: stop casting energy capacity to uint.
- `Source/Cargo/VanillaTransporterCargoBackend.cs`: split only after behavior is protected.

## Milestones

### Milestone 0: Codex routing and stale-doc quarantine

Goal:
- Make the project instructions unambiguous.

Actions:
- Update `AGENTS.md`.
- Update `Docs/05_CODEX_PROMPT_TEMPLATES.md`.
- Mark stale plans as historical if needed.

Verification:
- `rg "PHASE1_EXECPLAN" AGENTS.md Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `rg "docs/" AGENTS.md Docs/05_CODEX_PROMPT_TEMPLATES.md`
- Confirm no Source changes.

### Milestone 1: Release/package hygiene

Goal:
- Prevent stale build outputs and backups from entering release zips.

Actions:
- Add or update `.gitignore`.
- Add a minimal release packaging script or manifest.
- Ensure `Source/.vs`, `Source/bin`, `Source/obj`, `Source/Backup`, backup zips, and stray pdbs are excluded from release packages.

Verification:
- Release dry-run shows only expected mod files.
- `Assemblies/CeleTech_Shuttle.dll` exists.
- No duplicate active DLLs exist.
- Generated package does not contain `Source/bin`, `Source/obj`, `Source/.vs`, or `Source/Backup`.

### Milestone 2: Close UI/controller boundary

Goal:
- UI and command handlers no longer require concrete `ShuttleController`.

Actions:
- Remove `ShuttleCommandContext.Controller`.
- Add narrow command/read/launch seams as needed.
- Ensure dialogs receive only `IShuttleCommandExecutor` and read ports.
- Replace `ShuttleWorldTargetingService.BeginTargeting(ShuttleController)` with a narrow context object.
- Replace `ElectricShuttleLaunchService.ExecuteLaunch(ShuttleController, ...)` with launch input/request seams.

Verification:
- `rg "ShuttleController" Source/UI Source/Commands Source/Launch`
- Remaining references must be either:
  - `ShuttleController` itself,
  - constructor adapter owned by the core,
  - comments explaining internal orchestration,
  - or intentionally internal launch context creation.
- No Dialog constructor accepts concrete `ShuttleController`.

### Milestone 3: Save schema version scaffold

Goal:
- Future modules can add durable state without unsafe save/load drift.

Actions:
- Add `CurrentSaveVersion` and persisted `saveVersion` to `ShuttleAssemblyState`.
- Add `CurrentSaveVersion` and persisted `saveVersion` to `ShuttleRuntimeState`.
- Add version/migration hooks to power and launch buckets if necessary.
- Keep old field names stable.
- Do not persist `ShuttleProfile`.

Verification:
- `rg "saveVersion|CurrentSaveVersion|Migrate" Source/AssemblyState Source/Core`
- Existing save fields remain unchanged.
- PostLoad still marks profile dirty.
- No profile fields are saved.

Result 2026-04-27:
- Added `CurrentSaveVersion = 1` and persisted `saveVersion` to `ShuttleAssemblyState`.
- Added `CurrentSaveVersion = 1` and persisted `saveVersion` to `ShuttleRuntimeState`.
- Added `MigratePostLoad(int loadedVersion)` hooks at both durable roots.
- Version 0 saves are treated as pre-schema metadata saves and receive no destructive migration.
- Assembly v0 keeps slots, segments, modules, cargo-region config, and defName strings intact for profile validation/reporting.
- Runtime v0 keeps tick counter, stored energy, launch cooldown/arrival ticks, and diagnostics intact; only missing runtime buckets are repaired by `EnsureInitialized`.
- Future save versions log a warning and keep loaded data intact rather than deleting or rewriting unknown state.
- `ShuttleProfile` remains derived and non-persistent.

### Milestone 4: Remove read-path mutations

Goal:
- Read ports and read-model builders must not silently mutate durable state.

Actions:
- Remove `EnsureRegionCount` from `ShuttleUIPorts.GetCargoRegionSettings`.
- Add non-mutating region read helper.
- Move cargo-region reconciliation to command/controller-owned mutation path.
- Audit `VanillaTransporterCargoBackend.BuildLoadCargoReadModel` for read-time mutation.

Verification:
- `rg "EnsureRegionCount" Source/UI`
- No UI read method mutates `AssemblyState`.
- Cargo settings updates still work through commands.

Result 2026-04-27:
- `ShuttleControllerUIPort.GetCargoRegionSettings` now reads through non-mutating region helpers.
- `VanillaTransporterCargoBackend` no longer calls `EnsureRegionCount` while building snapshots or load-cargo read models.
- Cargo region count reconciliation now occurs in command/controller paths.
- Release build passed with 0 warnings and 0 errors.

### Milestone 5: Minimal install-time budget gate

Goal:
- Avoid adding powerful modules without any hard install gate.

Actions:
- Decide whether budget is implemented now or explicitly scaffolded.
- If implemented:
  - Add conservative def fields such as `moduleComplexityCost`, `maxModuleComplexity`, or similar.
  - Validate in `ShuttleAssemblyMutationController`.
  - Keep defaults permissive for existing defs.
- If scaffolded:
  - Add explicit plan decision that first module wave remains profile-only and budget gate is required before shield/weapon/workbench.

Verification:
- Installation compatibility still works.
- Existing defs remain valid.
- New budget errors are explicit and player-readable if hard blocking is enabled.

Result 2026-04-27:
- Implemented a segment-local complexity budget gate with permissive defaults.
- `ShuttleModuleBaseDef.moduleComplexityCost` defaults to `0`; negative values are config errors.
- `ShuttleSegmentBaseDef.maxModuleComplexity` defaults to `-1` for unlimited; values below `-1` are config errors.
- Module installation still checks segment/slot compatibility first, then checks the target segment complexity budget.
- Release build passed with 0 warnings and 0 errors.

### Milestone 6: FlightProfile capacity type cleanup

Goal:
- Avoid truncating float energy capacity to uint.

Actions:
- Change `FlightProfile.BatteryCapacity` to `float` or rename to `BatteryCapacityWd`.
- Update `ShuttleProfileBuilder` to stop casting `EnergyStorageCapacityWd` to uint.
- Update UI/read-model text if affected.

Verification:
- `rg "\\(uint\\).*EnergyStorageCapacityWd|BatteryCapacity" Source`
- No truncating cast remains.

Result 2026-04-27:
- Renamed `FlightProfile.BatteryCapacity` to `BatteryCapacityWd` and changed it to `float`.
- `ShuttleProfileBuilder` now passes `EnergyStorageCapacityWd` directly without a `uint` cast.
- Runtime energy truth remains in `ShuttleRuntimeState.Power.StoredEnergyWd`; profile still only projects capacity.
- Release build passed with 0 warnings and 0 errors.

### Milestone 7: Cargo backend decomposition

Goal:
- Split `VanillaTransporterCargoBackend` after behavior is stable.

Actions:
- Extract small internal helpers without changing public behavior:
  - cargo snapshot builder
  - load cargo read model builder
  - transfer filter
  - launch cargo transaction
  - vanilla transporter adapter
- Keep `IShuttleCargoBackend` stable.

Verification:
- Public interface unchanged unless explicitly justified.
- Launch and load cargo flows still call through `IShuttleCargoBackend`.
- No helper becomes a new god object.

Result 2026-04-27:
- `IShuttleCargoBackend` public contract was kept unchanged.
- `VanillaTransporterCargoBackend` now acts as the cargo boundary facade and delegates to internal helpers.
- Extracted internal helpers for cargo snapshots, load-cargo read models, transfer filtering, launch cargo transaction, vanilla transporter integration, and shared display formatting.
- Launch plan/commit/rollback/finalize ordering remains owned by `ElectricShuttleLaunchService`; the cargo transaction helper only performs the same backend operations behind `IShuttleCargoBackend`.
- Release build passed with 0 warnings and 0 errors.

### Milestone 8: Manual smoke test gate

Goal:
- Decide whether module development can begin.

Manual test checklist:
- Spawn modular shuttle.
- Confirm default assembly.
- Open Shuttle UI.
- Install/remove allowed module.
- Attempt invalid install and confirm rejection.
- Save/load and confirm profile rebuild.
- Load cargo.
- Cancel queued cargo.
- Launch.
- Arrival.
- Cooldown persists through save/load.
- Reactor grid export still works.
- Internal energy remains `RuntimeState.Power.StoredEnergyWd`.

Result 2026-04-27:
- Manual smoke test gate passed, reported by the user.
- Smoke coverage included the checklist above.
- Module readiness hardening gate is now complete.

## Verification

Automated:
- `rg` checks listed per milestone.
- Build with local RimWorld references if available:
  - `msbuild Source/CMC_Shuttle_Extension.csproj /p:Configuration=Release`
  - or the local equivalent.

Milestone 0 verification performed:
- `rg "PHASE1_EXECPLAN" AGENTS.md Docs/05_CODEX_PROMPT_TEMPLATES.md` returns only historical-reference / not-current-entry-point mentions.
- `rg "docs/" AGENTS.md Docs/05_CODEX_PROMPT_TEMPLATES.md` returns no matches.
- `AGENTS.md` contains the module-development Gate and historical-reference quarantine.
- `Docs/05_CODEX_PROMPT_TEMPLATES.md` contains Gate, hardening milestone, review-only, and module-development templates.
- `git status --short` could not run because this workspace is not a git repository.
- No `Source/` edits were made for Milestone 0; this milestone only touched command documentation and this plan.

Milestone 1 verification performed:
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1` generated `release/release-manifest.txt` in dry-run mode.
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package` generated `release/CeleTech Arsenal - Shuttle Extension.zip`.
- `release/release-manifest.txt` lists 34 release files and includes `Assemblies/CeleTech_Shuttle.dll`.
- `Get-ChildItem -Path release -Recurse -File` lists only the generated zip and `release-manifest.txt` as release outputs.
- Zip inspection found no entries matching `Source/`, `Backup`, `.pdb`, `.mdb`, nested `.zip`, or unexpected `Assemblies/` DLLs.
- `Get-ChildItem -Path Assemblies -File -Filter *.dll` found only `CeleTech_Shuttle.dll`.
- `Test-Path Assemblies\CeleTech_Shuttle.dll` returned `True`.
- `rg -n "Source/(bin|obj|\\.vs|Backup)" tools release Docs\06_ACCEPTANCE_CHECKLIST.md plans\MODULE_READINESS_HARDENING_EXECPLAN.md .gitignore` confirms the release hygiene docs/scripts name the required exclusions.
- `rg -n "Source/(bin|obj|\\.vs|Backup)|\\.pdb$|\\.mdb$|\\.zip$|Source/Backup|backup" release\release-manifest.txt` returned no matches.
- No C# gameplay code or XML gameplay data was modified for Milestone 1.
- 2026-04-27 re-run verification confirmed the same dry-run manifest/package outputs and exclusion checks remain valid.

Milestone 2 verification performed:
- Touched files:
  - `Source/Commands/ShuttleCommandContext.cs`
  - `Source/Commands/ShuttleCargoCommandHandler.cs`
  - `Source/Commands/ShuttleLaunchCommandHandler.cs`
  - `Source/Core/CompModularShuttleCore.cs`
  - `Source/Core/ShuttleController.cs`
  - `Source/Core/ShuttleControllerUIPort.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `Source/Launch/ShuttleLaunchExecutionInput.cs`
  - `Source/Launch/ShuttleLaunchTargetingContext.cs`
  - `Source/Launch/ShuttleWorldTargetingService.cs`
  - `Source/UI/ShuttleControlReadModel.cs`
  - `Source/UI/ShuttleUIPorts.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
- `ShuttleCommandContext.Controller` was removed. Command handlers now receive explicit seams, including `IShuttleCommandExecutor`, `IShuttleLoadCargoReadPort`, launch targeting context construction, and launch execution input construction.
- `Dialog_ShuttleControl`, `Dialog_ShuttleLoadCargo`, `Dialog_ShuttleCargoView`, `Dialog_ShuttleCrewBay`, `Dialog_ShuttleQueuedLoad`, and `Dialog_ShuttleCargoRegionFilter` are constructed with command/read interfaces, read models, or primitive/context values. No dialog constructor accepts concrete `ShuttleController`.
- `ShuttleCargoCommandHandler.TryOpenLoadCargoFlow()` now constructs `Dialog_ShuttleLoadCargo` from `context.CommandExecutor`, a `ShuttleLoadCargoReadModel`, and `context.LoadCargoReadPort`; it no longer reads `context.Controller`.
- `ShuttleWorldTargetingService.BeginTargeting()` now takes `ShuttleLaunchTargetingContext`, which carries host, command executor, pure profile read delegate, runtime-state delegate, and cargo snapshot delegate.
- `ElectricShuttleLaunchService.ExecuteLaunch()` now takes `ShuttleLaunchExecutionInput`. The controller seam assembles confirmation-time profile/runtime/cargo/request/quote inputs; the service executes validation, energy spend, cargo handoff, skyfaller spawn, and rollback transaction.
- `ShuttleControllerUIPort` moved to `Source/Core` as the core-owned adapter from the orchestration root to UI command/read interfaces. UI code no longer has a concrete controller adapter class.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `rg -n "ShuttleController" Source\UI Source\Commands Source\Launch` returns only two command-layer comments:
  - `Source/Commands/IShuttleCommandExecutor.cs`: explains why dialogs use the command interface instead of the controller.
  - `Source/Commands/ShuttleCommandDispatcher.cs`: documents that the dispatcher is owned by `ShuttleController`; this is internal orchestration context, not a dependency surface.
- `rg -n "new Dialog_Shuttle" Source` shows only interface/read-model construction call sites.
- `rg -n "context\.Controller|ExecuteLaunch\(ShuttleController|BeginTargeting\(ShuttleController|Build\(ShuttleController" Source\UI Source\Commands Source\Launch Source\Core` returned no matches.

Milestone 3 verification performed:
- `rg "saveVersion|CurrentSaveVersion|Migrate" Source/AssemblyState Source/Core` shows the new root-level schema fields and migration hooks in `ShuttleAssemblyState` and `ShuttleRuntimeState`.
- `rg "ShuttleProfile" Source/Core/ShuttleController.cs Source/Core/ShuttleRuntimeState.cs Source/AssemblyState/ShuttleAssemblyState.cs` shows only existing controller/profile-cache references and comments; no new `ShuttleProfile` persistence was added.
- Existing save labels remain unchanged: `assemblyState`, `runtimeState`, `storedEnergyWd`, `cooldownEndTick`, and other durable field names were not renamed.
- Build was not re-run in this environment because local RimWorld/Unity/Harmony build references are not available here; the source changes are limited to root save metadata and migration hooks.

Boundary follow-up verification performed:
- `rg -n "ShuttleAssemblyState|ShuttleSegment|ShuttleModule|ShuttleSegmentSlot|ShuttleModuleSlot" Source\UI` now returns only static def/catalog references in `Dialog_ShuttleControl`; no live `ShuttleAssemblyState`, `ShuttleSegment`, `ShuttleModule`, `ShuttleSegmentSlot`, or `ShuttleModuleSlot` references remain in UI.
- `rg -n "\bShuttleAssemblyState\b|\bShuttleSegment\b|\bShuttleModule\b|\bShuttleSegmentSlot\b|\bShuttleModuleSlot\b" Source\UI` returned no matches.
- `rg -n "EnsureInitialized" Source\UI` returned no matches.
- `rg -n "ShuttleAssemblyReadSnapshot|AssemblyReadSnapshot" Source` shows the new core snapshot and the UI builder consuming it.
- `rg -n "Scribe_.*profile|Scribe_.*ShuttleProfile|ShuttleProfile.*Scribe" Source --glob "!Source/Backup/**"` returned no matches.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

Manual:
- In-game smoke test in RimWorld 1.6 + Odyssey + Harmony.

## Progress

- [x] Milestone 0
- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3
- [x] Milestone 4
- [x] Milestone 5
- [x] Milestone 6
- [x] Milestone 7
- [x] Milestone 8
- [x] Boundary follow-up: UI read model assembly snapshot boundary
- [x] Boundary follow-up: cargo region settings UI snapshot boundary

## Surprises & Discoveries

- The uploaded repository already had Milestones 4-7 marked complete, but Milestone 3 source changes were not present; this pass adds only the missing save-version scaffold.
- The workspace is not a git repository, so Source-change confirmation for Milestone 0 is based on patch scope rather than `git status`.
- `PHASE1_EXECPLAN` still appears in routing docs only as historical/reference-only material, which is intentional for stale-doc quarantine.
- `Assemblies/CeleTech_Shuttle.pdb` exists in the working mod folder for local debugging, but the release script excludes `.pdb` and `.mdb` files from both manifest and package.
- `Source/Backup` contains reference/history material and backup zips. Milestone 1 keeps those files in place and excludes them at packaging time.
- The remaining `ShuttleController` references under `Source/UI Source/Commands Source/Launch` after Milestone 2 are documentation comments only. Active UI/command-handler/launch service APIs no longer accept the concrete controller.
- `ShuttleControllerUIPort` still holds the controller internally, but it now lives under `Source/Core` as a core-owned adapter. This keeps the orchestration root internal while exposing only command/read interfaces to UI and command handlers.
- Milestone 4 found the stale plan wording still naming `ShuttleUIPorts.GetCargoRegionSettings`; after Milestone 2, the active implementation lives in the core-owned `ShuttleControllerUIPort`.
- `VanillaTransporterCargoBackend` was mutating cargo-region config from read-model construction. Missing regions now behave as default cargo bays for reads without being persisted until a command/controller reconcile path runs.
- Existing XML defs do not need immediate edits for Milestone 5 because `moduleComplexityCost = 0` and `maxModuleComplexity = -1` preserve current install behavior until specific module/segment defs opt in.
- `BatteryCapacity` had no external call sites beyond profile construction, so Milestone 6 could safely rename it to the unit-explicit `BatteryCapacityWd`.
- Milestone 7 did not need to copy from `Source/Backup`; the active backend already contained the behavior being preserved and split.
- `VanillaTransporterAdapter` is still the largest helper because vanilla transporter group lookup, mass calculations, load queue mutation, and unload operations all touch the same external RimWorld comp boundary.
- Milestone 8 was completed by manual in-game smoke testing reported by the user, not by an automated harness.
- After the smoke gate, `ShuttleControlReadModelBuilder` still consumed live `ShuttleAssemblyState` for slot display data. This was a boundary leak in the UI read-model path, not a gameplay behavior issue.
- Snapshot DTOs were scattered across `Core` and `Bridges`; centralizing them under `Source/Snapshots` makes their detached/non-persistent role easier to see.
- `ShuttleCargoRegionSettingsReadModel` still exposed an AssemblyState config type to UI even after read-path mutation was removed. The remaining risk was type-boundary coupling, not current mutation behavior.

## Decision Log

- 2026-04-27: Use parent-root save schema versions for `ShuttleAssemblyState` and `ShuttleRuntimeState` first. Power and launch sub-buckets remain unversioned until their internal schema diverges; root migration owns the v0 â†?v1 no-op compatibility path.
- 2026-04-27: Milestone 0 is documentation-only. It does not modify C# code, XML gameplay data, or release packaging.
- 2026-04-27: Keep stale plan names visible in routing docs only to warn future sessions not to use them as current implementation entry points.
- 2026-04-27: Release packaging uses an allow-list rooted at `About`, `Defs`, `Languages`, `Textures`, `README.md`, and `Assemblies/CeleTech_Shuttle.dll`. This avoids accidentally shipping source, backup/reference material, build output, debug symbols, or stale DLLs.
- 2026-04-27: `Source/Backup` remains historical reference material in the workspace. Packaging excludes it instead of deleting it.
- 2026-04-27: Re-running Milestone 1 requires no gameplay code or XML data changes; the existing allow-list packaging path remains the release hygiene mechanism.
- 2026-04-27: Close the remaining concrete-controller boundary by moving controller-backed UI reads behind a core-owned `ShuttleControllerUIPort`, removing `ShuttleCommandContext.Controller`, and passing launch operations through `ShuttleLaunchTargetingContext` / `ShuttleLaunchExecutionInput`.
- 2026-04-27: Keep launch transaction logic in `ElectricShuttleLaunchService`; only confirmation-time input assembly moved to the controller seam because it already owns profile reconciliation, runtime state, cargo snapshot, and tuning refs.
- 2026-04-27: Keep `EnsureRegionCount` as an explicit mutation/reconcile primitive only. UI and cargo read paths use `GetRegionForRead`, `FilterForRead`, and non-mutating allowance checks; commands and controller reconciliation own durable cargo-region materialization.
- 2026-04-27: Implement the first module install budget as segment-local complexity (`moduleComplexityCost` vs. `maxModuleComplexity`) instead of a whole-ship budget. This gives shield/weapon/workbench modules a conservative hard gate while keeping budget truth in static defs plus assembly mutation rules, not Profile or RuntimeState.
- 2026-04-27: Keep FlightProfile battery capacity as a float Wd projection named `BatteryCapacityWd`. Current charge remains runtime truth in `ShuttleRuntimeState.Power.StoredEnergyWd`; `PowerProfile.EnergyStorageCapacityWd` remains the UI/read-model capacity source.
- 2026-04-27: Keep `IShuttleCargoBackend` stable for Milestone 7. The backend is decomposed behind the existing interface into internal helpers so command, UI, launch validator, and launch service call sites remain unchanged.
- 2026-04-27: Keep launch cargo plan/commit/rollback/finalize semantics unchanged. `LaunchCargoTransaction` contains the vanilla cargo side effects, while `ElectricShuttleLaunchService` still controls when those steps run relative to energy payment, skyfaller spawn, rollback, and finalize.
- 2026-04-27: Accept the user-reported RimWorld smoke test as Milestone 8 verification. Automated tests do not replace the in-game flow for this gate.
- 2026-04-27: UI read model assembly data now crosses the UI boundary as detached `ShuttleAssemblyReadSnapshot` data. Core/controller-owned code may initialize and index live `ShuttleAssemblyState`; `Source/UI` builders consume only copied strings, booleans, and lists.
- 2026-04-27: Keep read snapshot DTOs in `Source/Snapshots`. Builders that touch live state remain in their owning subsystem, such as the core-owned `ShuttleAssemblyReadSnapshotBuilder`.
- 2026-04-27: Renamed `Source/ReadSnapshots` to `Source/Snapshots` as a naming-only cleanup.
  Snapshot DTOs remain detached read projections and are still not persisted.
- 2026-04-27: Future built-in module gameplay planning lives in `Docs/MODULAR_SHUTTLE_MODULE_GAMEPLAY.md`. It is design-only guidance, not implementation status, and does not override the module-readiness gate.
- 2026-04-27: Installed `ShuttleModule` and `ShuttleSegment` records now persist independent defName fallback strings next to their existing def references. Missing or renamed defs fail closed by preserving instance records and reporting readiness/profile issues instead of deleting topology.
- 2026-04-27: Cargo region settings now cross into UI through detached read snapshot data. The UI read model was renamed to avoid retaining the durable `ShuttleCargoRegionSettings` type name in `Source/UI`; command handlers still own durable cargo-region writes.

## Outcome / Handoff

Current state:
- Module readiness hardening gate is complete.
- Planned future module gameplay is documented in `Docs/MODULAR_SHUTTLE_MODULE_GAMEPLAY.md`; the document is not an implementation checklist and does not claim those modules exist.
- UI read model no longer consumes live `ShuttleAssemblyState`.
- Assembly read data is now passed to UI as a detached snapshot.
- UI read path no longer calls `EnsureInitialized`.
- Cargo region settings UI no longer consumes live `ShuttleCargoRegionSettings`; core builds a detached settings snapshot and UI copies from that projection.
- Detached read snapshot DTOs now live under `Source/Snapshots`; live-state snapshot builders remain outside that folder.
- Launch request no longer carries live `ShuttleAssemblyState`; core/controller builds assembly readiness issues before launch validation.
- Launch execution now depends on `IShuttleStoredEnergySink` for stored-energy spending instead of the concrete `PowerSystem`.
- Installed module/segment records keep fallback defName save labels so missing third-party defs can still be reported after load.
- Milestone 0 is complete. Codex routing and stale-doc quarantine are in place.
- Milestone 1 is complete. Release dry-run/package generation now has an allow-list manifest and excludes build outputs, backup/reference material, backup zips, debug symbols, and old DLLs while retaining `Assemblies/CeleTech_Shuttle.dll`.
- Milestone 1 was re-run and remains verified with the generated `release/release-manifest.txt` and package zip.
- Milestone 2 is complete. Dialogs, command handlers, launch targeting, and launch execution no longer receive concrete `ShuttleController`; the controller remains the internal orchestration root and builds narrow command/read/launch inputs.
- Milestone 3 is complete. AssemblyState and RuntimeState now persist save schema metadata and have fail-closed migration hooks.
- Milestone 4 is complete. UI/cargo read paths no longer call `EnsureRegionCount`; cargo region settings updates still materialize durable settings through commands, and controller reconciliation materializes active region defaults after profile reconciliation.
- Milestone 5 is complete. Segment-local module complexity gates exist at install time with permissive defaults for current defs.
- Milestone 6 is complete. Flight battery capacity no longer truncates from float Wd to uint.
- Milestone 7 is complete. `VanillaTransporterCargoBackend` is decomposed into focused internal helpers without changing `IShuttleCargoBackend`.
- Milestone 8 is complete. Manual smoke test gate passed per user report.

Next step:
- Begin the next scoped module task only under the AGENTS.md Gate rules and architecture constraints.

## Post-Gate Follow-up - Module Enable-State Hardening

- 2026-04-28: `ShuttleModule.IsEnabled` is assembly/config truth that gates module capability participation. Disabled modules keep installed structural mass, but skip profile capability contribution, idle demand, and active module runtime dispatch.
- Save/load safety: no save schema change was needed because the existing `isEnabled` field already persists on `ShuttleModule`.

## Post-Gate Follow-up - Holder Root / Recovery Blocker

Progress:
- 2026-05-03: Added ThingOwnerHolderRoot so multi-owner runtime/transfer state can expose each top-level ThingOwner as an IThingHolder child root.
- 2026-05-03: CompShuttleHolderLaunchTransferState now exposes MedicalBay patient staging, emergency recovery, dev Habitat living staging, and refrigerated staging holders through the holder tree.
- 2026-05-03: AutoWorkTableRuntimeState now exposes both pending products and staged ingredients as separate holder roots.
- 2026-05-03: Added HasAnyActiveOrRecoveryTransfer and wired it into launch validation/readiness, module replace/remove, assembly cargo-sensitive validation, and non-recovery manifest clear paths.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Keep recovery owners behind existing transfer services/helpers. UI/dev clear paths can refuse active recovery state, but they do not gain direct emergency-owner mutation APIs.
- 2026-05-03: Refrigerated launch staging holders already implement IThingHolder, so the transfer state adds those holders directly instead of wrapping their Contents owners again.

Outcome:
- Recovery/staging owners being non-empty now blocks launch and module mutation instead of relying on individual manifest-only checks.
- Scribe persistence for recovery owners is paired with holder-tree reachability for RimWorld recursive holder traversal.

## Post-Gate Follow-up - Pawn Holder Transfer Result Semantics

Progress:
- 2026-05-03: Added PawnHolderTransferStatus and PawnHolderTransferResult to ShuttlePawnHolderTransferUtility.
- 2026-05-03: Habitat sleep, joy, inventory dining, and cargo-withdrawal dining now create records only after MovedToDestination.
- 2026-05-03: MedicalBay spawned patient admission now creates a patient record only after MovedToDestination; carried admission also verifies carrier/map/emergency ownership after holder add failure.

Verification:
- 2026-05-03: rg -n "DeSpawnOrDeselect\(DestroyMode\.Vanish\)" Source returns only ShuttlePawnHolderTransferUtility.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Treat RecoveredToMap and RecoveredToEmergencyOwner as failed admission/entry attempts, not as successful Habitat/MedicalBay occupancy.
- 2026-05-03: Keep the carried-patient path outside PawnHolderTransferResult because it does not despawn from the map; instead, explicitly verify carrier/map/emergency ownership on failure.

Outcome:
- Spawned Pawn to holder transfer callers can now distinguish destination success, map recovery, emergency recovery, and fatal unresolved ownership before mutating records.

## Post-Gate Follow-up - Habitat Incoming Restore Fail-Closed

Progress:
- 2026-05-03: Added structured HabitatIncomingRestoreResult statuses for Habitat sleep, dining, and joy arrival restore.
- 2026-05-03: Habitat incoming restore now verifies failed manifest Things are restored, safely ejected, quarantined, or fatal before ordinary incoming impact can continue.
- 2026-05-03: Dining restore fallback validates pawn/food activity pairs and treats split restored/fallback pairs as FatalUnresolved.
- 2026-05-03: ModularShuttleIncoming now blocks base.Impact for HabitatRestoreFatalUnresolved and only warns for safe Habitat eject/quarantine fallback.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Clear Habitat manifest entries only on AllRestored; ejected/quarantined/mixed/fatal outcomes retain manifest/recovery truth for inspection and follow-up recovery.
- 2026-05-03: Treat missing or duplicate Habitat dining pair manifest entries as fatal instead of trying to infer a safe ordinary cargo outcome.

Outcome:
- Habitat arrival restore now fails closed when manifest Things remain unresolved or dining pairs cannot be kept together, preventing vanilla impact from treating Habitat occupants/food as ordinary cargo.

## Post-Gate Follow-up - Cargo Broker Immediate Consume API

Progress:
- 2026-05-03: Added explicit TryConsumeImmediatelyAndDestroy and TryConsumeBatchImmediatelyAndDestroy APIs to IShuttleCargoResourceBroker.
- 2026-05-03: Kept TryConsume and TryConsumeBatch as obsolete compatibility wrappers with stronger not-rollback-safe warnings.
- 2026-05-03: Audited module call sites; AutoWorkTable uses TryTakeBatchToOwner and TryDepositFrom, with no immediate-destroy broker calls.

Verification:
- 2026-05-03: rg found no module call sites for .TryConsume( or .TryConsumeBatch(.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Keep legacy immediate consume APIs available only as obsolete wrappers to avoid breaking interface compatibility while making rollback-unsafe semantics explicit.

Outcome:
- Future module code has explicit API names and compiler warnings steering staged or long-running transactions to TryTakeBatchToOwner instead of immediate DestroyMode.Vanish consumption.

## Post-Gate Follow-up - ThingOwner Transfer Failure Audit

Progress:
- 2026-05-03: Audited Take, TryAdd, TryAddOrTransfer, TryTransferToContainer, TryDrop/TryDropAll, GenPlace.TryPlaceThing, DeSpawn, and DestroyMode.Vanish call sites across cargo, launch, incoming, Habitat, MedicalBay, refrigerated cargo, Pawn transfer, and AutoWorkTable paths.
- 2026-05-03: Hardened M6.1 dev holder add/eject paths so failed holder add uses transfer recovery and failed TryDropAll reports remaining held Things instead of claiming success.
- 2026-05-03: Hardened Habitat local restore rollback for dining/joy so source rollback failure attempts safe eject/emergency transfer recovery before leaving manifest failure diagnostics.
- 2026-05-03: Added cargo broker error diagnostics when staged ingredient destination rejection leaves rollback unresolved.

Verification:
- 2026-05-03: rg audit covered .Take, .TryAdd, .TryAddOrTransfer, .TryTransferToContainer, .TryDrop, .TryDropAll, GenPlace.TryPlaceThing, DeSpawn, DeSpawnOrDeselect, DestroyMode.Vanish, and .Destroy.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Treat PostLoad legacy owner migration TryAddOrTransfer failures as safe residual owner state because the Things remain in the legacy saved owner and are not taken ownerless.
- 2026-05-03: Do not rewrite the existing AutoWorkTable, refrigerated, MedicalBay, Habitat incoming, launch cargo, or PawnHolderTransferResult transactions; only close small rollback/reporting gaps.

Outcome:
- The audited hot paths now either recover to source/staging/emergency/map, retain manifest or holder truth, or return/log fatal unresolved without proceeding to destructive cleanup.

## Post-Gate Follow-up - Habitat Dining Stop Pair Resolution

Progress:
- 2026-05-03: TryAbortDining, TryCompleteDining, and dining record reconcile now resolve dining pawn and food as a pair before removing the dining record.
- 2026-05-03: If dining food leaves the Habitat holder but pawn drop fails, Habitat now attempts pawn recovery to map/emergency and preserves the dining record with explicit diagnostics on failure.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Dining records are removed only after pawn and food are both outside the Habitat holder with safe ownership/destruction/spawn state; otherwise records stay as recovery truth.

Outcome:
- Habitat dining abort/stop no longer silently leaves records pointing at food that has already left the holder while the pawn remains unresolved.

## Post-Gate Follow-up - Log Throttle And Debug Dump Hot Paths

Progress:
- 2026-05-03: Added a shared runtime-only ShuttleLogThrottle utility for repeated non-fatal diagnostics.
- 2026-05-03: Throttled repeated DevMode MedicalBay safe-eject/preserved-without-map warnings, LaunchValidator DevMode blocker diagnostics, and refrigerated auto-transfer destination-rejected warnings.
- 2026-05-03: Moved holder-transfer restore success manifest dump behind DevMode and throttle so the dump is only built when it will be emitted.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: Fatal unresolved, launch/impact held, rollback fatal, cleanup prevention, and exception logs remain unthrottled. The throttle is only for repeated non-fatal or DevMode diagnostics.

Outcome:
- Hot retry/tick diagnostics avoid repeated log spam and avoid constructing manifest dumps on suppressed success/debug paths without changing transaction return values, manifest phases, or recovery behavior.
- 2026-05-03: Follow-up tightened ShuttleLogThrottle key growth by pruning/clearing after 1024 tracked keys and added throttle coverage for repeated Habitat living launch transfer rejected DevMode diagnostics.
