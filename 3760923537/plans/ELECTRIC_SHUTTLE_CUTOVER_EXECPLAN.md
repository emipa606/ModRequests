# ELECTRIC_SHUTTLE_CUTOVER

## Purpose / Big Picture

This plan cuts the modular shuttle from the temporary vanilla fuel/launch facade into an electric-drive architecture owned by shuttle runtime state.

After completion, the player-facing shuttle will no longer treat `CompRefuelable` as the energy source. Installed reactor modules will feed an internal shuttle power bus, charge the shuttle flight battery, and export only surplus watts to the RimWorld grid through a dedicated power-plant comp. Launch will spend stored shuttle energy from `ShuttleRuntimeState.Power.StoredEnergyWd`.

## Scope

This current M0 task does:
- Create this ExecPlan as the current source of truth for the electric shuttle cutover.
- Record the reactor power addendum before gameplay code changes begin.
- Redirect `AGENTS.md` from the stale phase-2 loop plan to this plan.
- Record the verified current-state discoveries that define the starting point.

This current M0 task does not:
- Change C# gameplay code.
- Change Defs gameplay data.
- Delete or rewrite `Source/Backup`.
- Implement `ShuttleRuntimeState`, `PowerSystem`, launch commands, cargo UI replacement, or the reactor grid comp yet.
- Continue `PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`; that file is treated as stale for this work.

Post-M0 planning refinement may clarify milestone boundaries before M1 starts, but it must not change the completed M0 facts or touch gameplay code/data.

## Current Stage Goals

- Electric-drive energy truth migrates to `ShuttleRuntimeState.Power.StoredEnergyWd`.
- `CompRefuelable` is no longer the durable, player-facing, or launch-authoritative energy truth.
- `CompTransporter` may remain a temporary cargo backend, but it must not remain the UI entry point.
- Launch must not continue through `CompLaunchable.CompGetGizmosExtra`.
- After a reactor module is installed, the shuttle building can connect to the vanilla RimWorld power grid like a normal power generator.
- Internal shuttle modules consume power through the internal `PowerSystem`, not through RimWorld grid connection checks.
- Launch consumes `ShuttleRuntimeState.Power.StoredEnergyWd`; it must not draw launch energy directly from RimWorld `PowerNet` or `CompPowerPlant.PowerOutput`.

## Architecture Constraints

- Preserve the three-state boundary:
  - `AssemblyState` stores installed segments/modules and static configuration.
  - `ShuttleProfile` is a derived, non-persisted capability snapshot.
  - `ShuttleRuntimeState` stores durable live values, including electric energy.
- The controller remains orchestration only. It may coordinate commands and systems, but it must not become a power, cargo, or launch state bucket.
- Module contributions go into profile/runtime systems through the existing architecture, not by modules directly mutating core state.
- Bridge/building glue is the only place that should touch external RimWorld systems such as `PowerNet`, `CompTransporter`, `CompLaunchable`, and legacy compatibility comps.
- UI reads through read models/ports and writes through commands. Vanilla cargo or launch gizmos must not become the authoritative shuttle UI.
- Runtime energy is saved/loaded through `ShuttleRuntimeState`; profile data remains rebuildable and non-persistent.
- `CompRefuelable` may exist temporarily only as a compatibility artifact while being removed from authoritative energy and launch decisions. Any remaining use must be documented in this plan before implementation.

## UI Entry Quarantine

- Vanilla Load, Launch, Fuel, Shuttle autoload, Enter Shuttle, and `ITab_ContentsTransporter` entries are not final player-facing shuttle entries.
- Before the corresponding replacement milestone is complete, any remaining vanilla gizmo or ITab must be labelled as a temporary compatibility artifact in the plan or implementation notes.
- Once a shuttle-owned UI/command path exists for the same action, the matching vanilla entry must be hidden or removed from the player-facing shuttle surface.
- Temporary vanilla entries must not become sources of truth for energy, cargo, launch validation, or shuttle command routing.

## Reactor Power Addendum

- External grid integration is provided by `CompModularShuttlePowerPlant`, which inherits `CompPowerPlant`.
- `CompModularShuttlePowerPlant.PowerOutput` comes from `ShuttleRuntimeState.Power.LastGridExportWatts`.
- `CompModularShuttlePowerPlant` only connects the shuttle to RimWorld `PowerNet`; it does not calculate reactor/module contributions.
- The internal shuttle bus is calculated by `PowerSystem.Tick`.
- The internal bus uses `PowerProfile.ReactorGenerationWatts`, `PowerProfile.InternalIdleDemandWatts`, and `PowerProfile.EnergyStorageCapacityWd`.
- The internal bus does not check `PowerNet`.
- The internal bus does not check wire connection.
- The internal bus does not use `CompPowerBattery`.
- Reactor runtime availability may check breakdown, flickable, autoPowered, and toxifier state.
- Do not use `base.PowerOn` as an internal-bus condition.
- Energy allocation order is: reactor generation first covers internal module idle demand, then charges the flight battery, then exports surplus to the RimWorld grid.
- Launch consumes only `StoredEnergyWd`; launch does not consume `CompPowerPlant.PowerOutput`.

## Files and Components

- `AGENTS.md`: current task routing. It must point Codex sessions at this plan and remove phase-2/fuel-truth guidance that conflicts with the electric cutover.
- `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`: this living plan and handoff record.
- `Source/Core/ShuttleRuntimeState.cs`: durable runtime source of truth for `Power.StoredEnergyWd` and `Power.LastGridExportWatts`.
- `Source/Runtime/PowerSystem.cs`: internal bus tick logic, energy allocation, and runtime reconciliation from `PowerProfile`.
- `Source/Runtime/ShuttlePowerHostStatus.cs`: host-derived reactor availability data passed into `PowerSystem`.
- `Source/Profile/Sections/PowerProfile.cs`: derived reactor generation, export capacity, internal demand, and storage capacity values.
- Reactor/module def classes: static module contribution data only; they must not store live energy.
- `CompModularShuttlePowerPlant`: RimWorld grid adapter inheriting `CompPowerPlant`, exposing runtime-calculated export watts.
- Future launch command/adapter path: shuttle-owned launch UI and command flow that validates and spends stored energy.
- Existing `CompTransporter`: allowed temporarily as cargo backend only; vanilla contents ITab must not be the shuttle cargo UI entry.
- Deleted `LaunchBridge`: removed in M6 after electric launch became the only launch execution path.

## Milestones

### M0 - Planning Cutover Entry

Goal: establish the electric shuttle cutover as the active plan and capture reactor-grid rules before code changes.

Actions:
- Read `AGENTS.md`, `PLANS.md`, and the core `Docs/00` through `Docs/04` architecture/task documents.
- Create this plan.
- Update `AGENTS.md` to point at this plan.
- Record the current codebase discoveries and decisions below.

Verification:
- `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md` exists.
- `AGENTS.md` names this plan as the current task entry point.
- No C# gameplay code, Defs gameplay data, or `Source/Backup` files are modified in M0.

### M1 - Runtime Energy State Skeleton

Goal: introduce durable runtime energy truth.

Expected actions:
- Add `ShuttleRuntimeState` with a power bucket containing at least `StoredEnergyWd` and `LastGridExportWatts`.
- Persist runtime state beside `AssemblyState`, without persisting `ShuttleProfile`.
- Rebind/reconcile runtime state after load.

Implementation notes:
- Add `Source/Core/ShuttleRuntimeState.cs` with `ShuttleRuntimeState`, `PowerRuntimeState`, and `LaunchRuntimeState`; expose detached power reads through `Source/Snapshots/ShuttlePowerRuntimeSnapshot.cs`.
- `ShuttleRuntimeState` owns `Power`, `Launch`, and `TickCounter`.
- `PowerRuntimeState` owns `StoredEnergyWd`, `HasInitializedCharge`, `LastGridExportWatts`, `InternalBusPowered`, `LastReactorGenerationWatts`, `LastInternalDemandWatts`, `LastBatteryChargeWatts`, `LastBatteryDischargeWatts`, `LastUnmetDemandWatts`, and `LastAppliedEnergyCapacityWd`.
- `LaunchRuntimeState` owns `LastLaunchTick`, `CooldownEndTick`, and `LastArrivalTick`.
- `ShuttleController` persists `runtimeState` with `Scribe_Deep.Look(ref this.runtimeState, "runtimeState")` and ensures it after load.
- `ShuttleController.BuildPowerRuntimeSnapshot()` returns a detached read projection for future UI/bridge use.
- M1 does not implement `PowerSystem.Tick`, reactor grid export, launch behavior changes, or cargo behavior changes.

Verification:
- Save/load preserves `StoredEnergyWd`.
- Profile rebuild still comes from assembly truth, not saved profile.
- No energy value is stored in UI or controller-only transient fields.

### M2 - Power Profile and Internal PowerSystem

Goal: calculate the internal shuttle bus independently from RimWorld `PowerNet`.

Expected actions:
- Extend `PowerProfile` to expose `ReactorGenerationWatts`, `InternalIdleDemandWatts`, and `EnergyStorageCapacityWd`.
- Implement `PowerSystem.Tick` allocation order: internal idle demand, flight battery charging, surplus export.
- Write `LastGridExportWatts` from runtime tick output.

Implementation notes:
- `PowerProfile` now exposes `EnergyStorageCapacityWd`, `ReactorGenerationWatts`, `GridExportCapacityWatts`, `InternalIdleDemandWatts`, `MaxBatteryChargeWatts`, and `MaxBatteryDischargeWatts`.
- `ShuttleModuleBaseDef.idlePowerDrawWatts` contributes to internal idle demand for every installed module.
- `ShuttleReactorModuleDef` uses `reactorGenerationWatts`, `gridExportCapacityWatts`, `EffectiveReactorGenerationWatts`, and `EffectiveGridExportCapacityWatts`; the old reactor power field name has been removed from active defs.
- `ShuttleBatteryModuleDef` uses `energyStorageCapacityWd`, `maxChargeWatts`, `maxDischargeWatts`, and effective accessors for each; the old battery capacity field name has been removed from active defs.
- `ShuttleProfileBuilder` aggregates static module contributions into `PowerProfile`; it does not write current charge or reactor runtime output into profile.
- `PowerSystem.ApplyProfile()` initializes and clamps stored energy from static capacity.
- `PowerSystem.Tick()` uses `ShuttlePowerHostStatus.ReactorOperational` and profile values to update runtime power state.
- Post-M7 conservative functional pass makes `profile.Flight.ReserveEnergyWd` a discharge floor for internal idle demand. If reactor output cannot cover demand and only reserved charge remains, the internal bus powers down instead of draining the launch/return reserve.
- `ShuttleController.Tick()` orchestrates profile read, temporary host status creation, `PowerSystem.ApplyProfile()`, `PowerSystem.Tick()`, and `runtimeState.NotifyTick()`.
- `CompModularShuttleCore.CompTick()` calls `controller.Tick()`, and `CompProperties_ModularShuttleCore.initialStoredEnergyPercent` defaults to `1f`.
- M2 does not add `CompModularShuttlePowerPlant`, access RimWorld `PowerNet`, use `CompPowerBattery`, use `CompRefuelable`, change launch behavior, or change cargo behavior.

Verification:
- Internal power calculation runs without wire or `PowerNet` checks.
- `base.PowerOn` is not a condition for the internal bus.
- Stored energy clamps to `EnergyStorageCapacityWd`.
- Installed reactor modules contribute `ReactorGenerationWatts` through `PowerProfile` into `PowerSystem`.
- Installed modules contribute `idlePowerDrawWatts` into `InternalIdleDemandWatts`, reducing surplus before charging/export.
- `StoredEnergyWd` changes with surplus/deficit and remains clamped to `0..EnergyStorageCapacityWd`.
- `InternalBusPowered` and `LastUnmetDemandWatts` are written by `PowerSystem.Tick()`.

### M3 - Reactor Grid Export Bridge

Goal: make installed reactor modules export surplus power like a vanilla generator.

Expected actions:
- Add `CompModularShuttlePowerPlant : CompPowerPlant`.
- Set `PowerOutput` from `ShuttleRuntimeState.Power.LastGridExportWatts`.
- Ensure the comp only adapts runtime output to RimWorld `PowerNet`; it does not calculate module contribution.

Implementation notes:
- `CompModularShuttlePowerPlant` inherits `CompPowerPlant`; `DesiredPowerOutput` returns a cached runtime export value.
- `SetShuttleGridOutput()` clamps negative values to zero and calls `UpdateDesiredPowerOutput()`.
- `UpdateDesiredPowerOutput()` writes zero when the host is not operational, otherwise writes the cached desired output to `PowerOutput`.
- `IsOperationalForShuttleReactor` checks breakdownable, flickable, auto-powered, and toxifier state only. It does not check `PowerNet` or `base.PowerOn`.
- `PowerPlantBridge.BuildHostStatus()` is the only M3 path that turns host comp state into `ShuttlePowerHostStatus`.
- `PowerPlantBridge.ApplyRuntimeOutput()` is the only M3 path that pushes `runtimeState.Power.LastGridExportWatts` into the power-plant comp.
- `ShuttleController.Tick()` now orchestrates profile read, host status read, `PowerSystem.ApplyProfile()`, `PowerSystem.Tick()`, grid-output application, and runtime tick notification.
- `CT_ModularShuttleHost` now attaches `CompProperties_ModularShuttlePowerPlant` with `basePowerConsumption` set to `0` and `transmitsPower` set to `true`.
- Post-M7 reactor export hotfix also defaults `CompProperties_ModularShuttlePowerPlant.transmitsPower` to `true` in code so future shuttle host defs do not silently lose vanilla PowerNet connection behavior.
- M3 does not implement power UI, launch behavior changes, cargo behavior changes, `CompPowerBattery`, or `CompRefuelable` energy truth.

Verification:
- With a reactor installed and surplus energy available, the shuttle building can connect to the RimWorld grid.
- Removing/turning off reactor availability reduces export through runtime state.
- Internal shuttle consumers still do not require grid connection.
- Post-M7 reactor export hotfix verified the active host def now explicitly marks the shuttle power-plant comp as a vanilla power transmitter.

### M3.5 - Reactor Power UI ReadModel

Goal: expose electric-drive power state to the shuttle UI without letting UI calculate or query external power systems directly.

Expected actions:
- Add or extend a shuttle-owned read model with `StoredEnergyWd`, `EnergyCapacityWd`, `ReactorGenerationWatts`, `InternalIdleDemandWatts`, `LastGridExportWatts`, and `InternalBusPowered`.
- Source those fields from `ShuttleRuntimeState` and `PowerProfile` through controller/read-port boundaries.
- Keep UI display passive; it must not calculate the power formula or decide reactor availability.

Implementation notes:
- `ShuttleControlReadModel` now exposes `StoredEnergyWd`, `EnergyCapacityWd`, `ReactorGenerationWatts`, `InternalIdleDemandWatts`, `GridExportWatts`, `BatteryChargeWatts`, `BatteryDischargeWatts`, `UnmetInternalDemandWatts`, and `InternalBusPowered`.
- `ShuttleControlReadModelBuilder` reads capacity, reactor generation, and internal idle demand from `profile.Power`.
- `ShuttleControlReadModelBuilder` reads current stored energy, runtime export, charge/discharge telemetry, unmet demand, and bus state from `controller.BuildPowerRuntimeSnapshot()`.
- `Dialog_ShuttleControl` header displays drive charge, reactor generation, internal draw, battery charge/discharge, export watts, and bus state from the read model.
- When `InternalBusPowered` is false, the header displays either `Internal demand unmet: X W` or `Internal power bus offline`.
- M3.5 does not change launch logic, cargo logic, `PowerSystem` formulas, `CompModularShuttlePowerPlant`, or Defs gameplay data.

Verification:
- UI can display stored energy, capacity, reactor generation, idle demand, export watts, and internal bus powered state.
- UI does not directly access `PowerNet`.
- UI does not directly access `CompPowerPlant`.
- UI does not calculate energy allocation formulas.

### M4 - Electric Launch Command Path

Goal: replace launch initiation and energy spending with shuttle-owned command flow.

Expected actions:
- Add or use a shuttle-owned launch targeting/confirmation flow.
- Use a flight energy calculator for range/energy validation and launch cost.
- Stop using `CompLaunchable.CompGetGizmosExtra` as the launch UI trigger.
- Do not call `CompLaunchable.CompGetGizmosExtra`.
- Do not call `CompLaunchable.TryLaunch` as the main launch flow.
- Do not call `CompRefuelable.ConsumeFuel`.
- Validate and consume `ShuttleRuntimeState.Power.StoredEnergyWd` for launch.
- Remove the hidden-refuelable fill behavior from authoritative launch decisions.

Implementation notes:
- M4 patch touched:
  - `Source/Flight/IShuttleFlightEnergyCalculator.cs`
  - `Source/Flight/DefaultShuttleFlightEnergyCalculator.cs`
  - `Source/Flight/ShuttleFlightEnergyQuote.cs`
  - `Source/Launch/ShuttleLaunchRequest.cs`
  - `Source/Launch/ShuttleLaunchResult.cs`
  - `Source/Launch/ShuttleLaunchValidator.cs`
  - `Source/Launch/ShuttleWorldTargetingService.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `Source/Launch/ShuttleLaunchCargoAdapter.cs`
  - `Source/Commands/ShuttleLaunchCommands.cs`
  - `Source/Commands/ShuttleHostCommandAdapter.cs`
  - `Source/Bridges/LaunchBridge.cs`
  - `Source/Core/ShuttleController.cs`
  - `Source/Profile/Sections/FlightProfile.cs`
  - `Source/Profile/Sections/CargoProfile.cs`
  - `Source/Profile/ShuttleProfileBuilder.cs`
  - `Source/UI/Dialog_ShuttleControl.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
- `ShuttleFlightEnergyQuote` reports launch eligibility, failure reason, available/required energy, structural/cargo/total launch mass, distance, and current-load max range.
- `DefaultShuttleFlightEnergyCalculator` implements the M4 formula:
  `BaseLaunchEnergyWd + DistanceTiles * RangeDistanceFactor * EnergyPerTileWd + DistanceTiles * RangeDistanceFactor * TotalLaunchMassKg * EnergyPerKgTileWd`.
- `FlightProfile` now exposes launch energy tuning values: base energy, per-tile energy, per-kg-tile energy, reserve energy, and hard range cap.
- `CargoProfile` now exposes `CargoMassCapacityKg` so launch validation can check cargo load against profile capacity.
- `BeginLaunchTargetingCommand` opens `ShuttleWorldTargetingService`, which calls `Find.WorldTargeter.BeginTargeting` directly and builds shuttle-owned target labels/options.
- `ConfirmLaunchCommand` now carries `PlanetTile DestinationTile` and `TransportersArrivalAction ArrivalAction`.
- `ElectricShuttleLaunchService` rebuilds profile/runtime/cargo snapshot at confirmation, recalculates the quote, validates, consumes `StoredEnergyWd`, writes launch cooldown runtime fields, and creates the leaving skyfaller.
- `ShuttleLaunchCargoAdapter` centralizes M4's temporary `CompTransporter` usage for transporter group lookup, queued-load checks, mass reads, and launch transfer. M5 still owns the formal cargo backend seam.
- `LaunchBridge` no longer fills hidden `CompRefuelable` fuel.
- `Dialog_ShuttleControl` Launch still executes `BeginLaunchTargetingCommand`, but no longer describes launch as vanilla.
- Post-M7 conservative functional pass derives gross `MassProfile.MassCapacity` from the same launch load/range formula at the default hard range, rather than directly treating battery Wd as kg capacity.
- Code comments now mark the M4 formula ownership, reserve-energy behavior, current-load max-distance inversion, confirmation-time revalidation, and temporary transporter backend handoff.
- M4 does not call `CompLaunchable.CompGetGizmosExtra`, `CompLaunchable.TryLaunch`, or `CompRefuelable.ConsumeFuel`.
- M4 does not use `PowerNet`, `CompPowerPlant.PowerOutput`, or `CompPowerBattery` as launch energy.
- M4 still uses the existing skyfaller handoff shape; M7 will wrap skyfaller creation/arrival notification behind a shuttle-owned seam.

Verification:
- Launch can be started from shuttle UI/command, not vanilla launch gizmos.
- Launch fails when `StoredEnergyWd` is insufficient.
- Launch spending decreases `StoredEnergyWd`.
- Launch energy only comes from `ShuttleRuntimeState.Power.StoredEnergyWd`.
- Launch does not consume `CompPowerPlant.PowerOutput` or direct grid power.
- Launch does not consume `CompRefuelable` fuel.

### M5 - Cargo UI Entry Cutover

Goal: keep `CompTransporter` only as a cargo backend while removing vanilla transporter UI as the player-facing entry.

Expected actions:
- Remove or hide `ITab_ContentsTransporter` as the shuttle cargo UI entry.
- Keep cargo read/write through shuttle read models and commands.
- Continue to use `CompTransporter.innerContainer` and `CompTransporter.leftToLoad` temporarily as backend storage/queue where it is still the smallest safe integration path.
- Wrap `CompTransporter` behind a shuttle cargo backend boundary so UI and controller command handlers do not treat vanilla transporter internals as the player-facing API.
- Ensure UI enters through shuttle-owned cargo windows/read models/commands, not through vanilla `ITab_ContentsTransporter`.
- Use deterministic cargo-row display assignment within the regions that allow each thing, so broad default filters no longer collapse every row into the first cargo bay. This remains display-only until a native cargo backend can persist explicit per-region assignment intent.
- Preserve gross mass visualization as structure plus cargo over total mass capacity, while keeping transporter capacity as cargo-only backend validation.

Implementation notes:
- M5 patch touched:
  - `Source/Cargo/IShuttleCargoBackend.cs`
  - `Source/Cargo/VanillaTransporterCargoBackend.cs`
  - `Source/Snapshots/ShuttleCargoSnapshot.cs`
  - `Source/Core/ShuttleController.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `Source/Launch/ShuttleLaunchValidator.cs`
  - `Source/Launch/ShuttleWorldTargetingService.cs`
  - `Source/Flight/DefaultShuttleFlightEnergyCalculator.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`
- M5 removed obsolete active-source adapters:
  - `Source/Bridges/TransporterBridge.cs`
  - `Source/Commands/ShuttleHostCommandAdapter.cs`
  - `Source/Launch/ShuttleLaunchCargoAdapter.cs`
- `IShuttleCargoBackend` is now the formal cargo boundary for profile application, snapshots, loading, queue clearing, queued-entry cancellation, loaded-entry unloading, launch transporter resolution, pending-load checks, loaded/queued mass reads, roof checks, lord cleanup, and the current launch cargo handoff.
- `VanillaTransporterCargoBackend` keeps `CompTransporter.innerContainer`, `CompTransporter.leftToLoad`, and `TransporterUtility` as temporary backend details. It does not create a second persisted cargo list and does not store cargo in `ShuttleRuntimeState` or `ShuttleProfile`.
- `ShuttleController` owns a `private readonly IShuttleCargoBackend cargoBackend = new VanillaTransporterCargoBackend()` and routes cargo commands/snapshots/profile cargo sync through it.
- M4 launch services now depend on `IShuttleCargoBackend`; launch validation reads loaded/queued mass from `ShuttleCargoSnapshot` through the backend and still rejects pending queued cargo before launch.
- `ShuttleCargoSnapshot` now reports `LoadedMassKg`, `QueuedMassKg`, and `TotalPlannedMassKg`.
- `CT_ModularShuttleHost` no longer declares `ITab_ContentsTransporter`, but still keeps a `CompTransporter`-derived comp as the temporary cargo backend.
- Temporary UI debt: `Dialog_ShuttleLoadCargo` still receives a `List<CompTransporter>` to build vanilla `TransferableOneWay` lists and display current loaded/queued summaries. It does not write `leftToLoad` or `innerContainer`; writes continue through shuttle commands and `IShuttleCargoBackend`.
- Cargo-region visualization now uses `ShuttleCargoRegionConfigState.FindStableAllowedRegion()` to pick a stable allowed bay for each row. This is still a read-model/display heuristic over one real transporter container, not persisted cargo assignment truth.

Verification:
- Cargo UI opens through shuttle-owned UI.
- Backend cargo still loads/unloads consistently.
- `CompTransporter.innerContainer` and `CompTransporter.leftToLoad` may remain backend implementation details.
- UI does not directly enter vanilla `ITab_ContentsTransporter`.
- UI operates cargo through read models and commands.
- UI does not directly mutate transporter internals.
- Loaded/queued cargo rows distribute across allowed visual cargo regions without storing cargo-region truth in UI state, profile, or runtime state.

### M6 - Def Cleanup and Compatibility Removal

Goal: remove stale vanilla fuel/launch assumptions once replacement systems are verified.

Expected actions:
- Remove or neutralize obsolete `CompRefuelable` gameplay dependency.
- Revisit `CompLaunchable`/`CompShuttle` def dependencies after electric launch works.
- Keep any remaining vanilla comp only if the plan records why it is still a backend boundary rather than truth.

Implementation notes:
- M6 patch touched:
  - `Source/Core/ShuttleController.cs`
  - `Source/Bridges/ShuttleHostComps.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- M6 removed obsolete active-source file:
  - `Source/Bridges/LaunchBridge.cs`
- `ShuttleController` no longer owns `LaunchBridge`, and `ApplyProfileToHostComps()` no longer calls any launch/fuel bridge during profile reconciliation.
- `CT_ModularShuttleHost` no longer attaches `CompProperties_Refuelable`, and the stale vanilla `fuelPerTile`/`minFuelCost` launchable XML fields were removed.
- No active `CompModularRefuelable` implementation exists in this project. There is no refuelable comp left in active HostThingDefs or `.csproj`.
- `CompModularShuttlePowerPlant` remains attached as the reactor grid-export adapter.
- A `CompTransporter`-derived comp remains attached only as the M5 temporary cargo backend.
- M6 originally kept vanilla shuttle/launchable compatibility artifacts for the existing vanilla/Odyssey transporter/skyfaller handoff. Later M7 and post-M7 cutover work removed active launchable attachment and replaced the active shuttle/transporter props with modular wrappers.
- `ModularShuttleIncoming` still has a `CompLaunchable.Notify_Arrived()` compatibility fallback for downstream defs, but the active host no longer attaches vanilla launchable.

Verification:
- No player-facing fuel bar or refuel behavior represents shuttle energy.
- Save/load and launch still work through shuttle runtime energy.
- Defs match the active architecture.

### M7 - Skyfaller Seam

Goal: wrap skyfaller creation and arrival notification behind a shuttle-owned seam after energy, launch, cargo UI, and compatibility cleanup have clear ownership.

Expected actions:
- Add a shuttle-owned seam for creating outgoing/incoming skyfallers.
- Add a shuttle-owned arrival notification handoff so landing restoration does not depend on scattered vanilla callbacks.
- Keep skyfaller behavior focused on visual/world-map transfer effects.

Implementation notes:
- M7 patch touched:
  - `Source/World/ShuttleLaunchPayload.cs`
  - `Source/World/IShuttleSkyfallerFactory.cs`
  - `Source/World/DefaultShuttleSkyfallerFactory.cs`
  - `Source/World/ModularShuttleLeaving.cs`
  - `Source/World/ModularShuttleIncoming.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `Source/Cargo/IShuttleCargoBackend.cs`
  - `Source/Cargo/VanillaTransporterCargoBackend.cs`
  - `Source/Core/ShuttleController.cs`
  - `Source/Core/CompModularShuttleCore.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ShuttleLaunchPayload` now carries host, origin/destination, arrival action, world object def, leaving/incoming skyfaller defs, spent energy, loaded cargo mass, profile revision, and the temporary vanilla transporter group id.
- `DefaultShuttleSkyfallerFactory` creates `CT_ModularShuttleLeaving` through `SkyfallerMaker.MakeSkyfaller()` and writes destination tile, arrival action, world object def, and group id. It does not validate energy/mass/target and does not access power systems.
- `VanillaTransporterCargoBackend` no longer creates or spawns skyfallers. It only prepares `ActiveTransporter` cargo handoffs and spawn cells for launch.
- `ElectricShuttleLaunchService` remains responsible for validation, `StoredEnergyWd` spending, payload construction, and `GenSpawn.Spawn()` orchestration.
- `ModularShuttleIncoming.Impact()` now tries `CompModularShuttleCore.NotifyArrived()` first. `CompLaunchable.Notify_Arrived()` remains only as a temporary compatibility fallback while vanilla launchable remains attached for backend handoff.
- `ShuttleController.NotifyArrived()` updates `runtimeState.Launch.LastArrivalTick` only.
- M7 does not change power formulas, cargo truth, launch validation, world targeting, UI, or Def graphics/animation numbers.

Verification:
- Skyfaller creation is called through the shuttle-owned seam.
- Arrival notification is routed through the shuttle-owned seam.
- Skyfaller code does not perform energy, mass, or target validation.
- Skyfaller code does not deduct electric energy.
- Skyfaller code does not access `PowerNet`.

## Verification

2026-05-05 V2 Medical self-enter admission verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed `JobMaker` / `TryTakeOrderedJob` only appear in `ShuttleMedicalBayOccupancyService` for the new self-enter command path; `Source\UI\V2` only calls the Medical admission router and does not directly assign jobs or mutate Medical Bay holders.
- V2 admission candidates now carry `PawnThingID` from the core read model, and the SelfEnter button routes through `AdmitPatientSelfCommand`; NeedsCarry/Pending/NotReceivable remain placeholder or disabled-like.

2026-05-05 V2 Medical carried admission verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed `JobMaker` / `TryTakeOrderedJob` remain only in `ShuttleMedicalBayOccupancyService` for the V2 admission command paths; `Source\UI\V2` opens the carrier FloatMenu and executes the Medical admission router only.
- The core MedicalBay read model now provides per-candidate carrier options, V2 copies them without scanning maps, and NeedsCarry candidates execute the carried-admission command only after the player selects a carrier.

2026-05-05 V2 Medical treatment command verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed `JobMaker` / `TryTakeOrderedJob` / `TendUtility.DoTend` are not present in `Source\UI\V2`; the new V2 treatment router only opens a doctor FloatMenu and executes `TreatMedicalBayPatientCommand`.
- Treatment job assignment is contained in `MedicalBayTreatmentService`, which reuses existing contained-patient/doctor/medicine validation before ordering the existing Medical Bay tend job.

2026-05-05 V2 all-page consistency polish verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Header scan confirmed Main/Crew/Cargo/Medical/Defense/Processing all route the four shared header buttons through the centralized V2 callbacks for load cargo, queued load, page switch, and launch.
- Tooltip scan confirmed the stale generic "Switch between V2 pages" tooltip is gone from non-page-switch header buttons; each header action now states its actual V2 flow and command-boundary expectations.
- Boundary scan over `Source\UI\V2` found only transient working copies, read-model reads, comments/tooltips, window/targeter opens, and existing command executions; no direct UI writes to holders, cargo backend, jobs, runtime state, `AssemblyState`, or `Profile` were added.

2026-05-05 V2 Habitat recreation config migration verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed the V2 Habitat recreation dialog edits only local JoyKindDef-name working copies and writes through `SetHabitatJoyKindsCommand`; it does not directly mutate Habitat runtime, module config, holders, `ThingOwner`, pawn jobs, cargo, medical, launch, assembly, or profile state.
- CrewPage now opens the V2 recreation-config window from the Habitat actions panel when the existing Habitat read model exposes configurable joy modules; missing/unsupported/pending read-model states remain disabled-like with tooltips.

2026-05-05 V2 Processing selected-recipe production-boundary verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Text scan confirmed Processing V2 no longer uses misleading one-shot, add-Bill, do-X-times, do-until-stock, automatic-stock-target, or auto-stop wording for the current V1 auto-worktable selected recipe.
- Processing Page, Processing action router, and Processing read-model comments/tooltips now explicitly state that setting the current recipe may continue production and that production policy/target-count/auto-clear strategies are not wired.
- Follow-up label check kept the central recipe button as "set current" and the current-recipe card action as "clear current"; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` still passed with 0 warnings and 0 errors.

2026-05-04 V2 Processing selected-recipe migration verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed the new V2 Processing action router only executes `SetAutoWorkTableRecipeCommand` and `ClearAutoWorkTableRecipeCommand`; it does not directly write AutoWorkTable runtime, RimWorld `BillStack`, `Bill_Production`, `RecipeDef`, `ThingFilter`, holders, jobs, cargo, launch, assembly, profile, or runtime state.
- Processing Page wording now distinguishes V1 auto-worktable selected-recipe control from future RimWorld BillStack editing. Add/suspend/delete/reorder/configure Bill affordances remain explicit placeholders.

2026-05-04 V2 Crew/Medical removal verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed the new V2 Crew/Medical action router only executes `UnloadLoadedCargoEntryCommand`, `EjectHabitatOccupantsCommand`, or `EjectMedicalBayPatientsCommand`; it does not call holder, job, health, medicine, launch, assembly, or profile mutation APIs directly.
- V2 Crew source handling distinguishes cargo-loaded entries from Habitat and Medical Bay occupants before enabling card-level unload, preventing holder occupants from being sent through the cargo unload command.

2026-05-04 V2 Defense/Cargo close-save verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Boundary scan confirmed V2 Defense UI/action router only copy read-model weapon/shield state or execute `SetShuttleShieldRadiusCommand`, `SetWeaponHoldFireCommand`, `SetWeaponForcedTargetCommand`, and `ClearWeaponForcedTargetCommand`; no direct weapon/shield runtime writes were added.
- Boundary scan confirmed Cargo config edits remain in `ThingFilter` working copies and are saved through the cargo action router; no cargo backend, holder, `ThingOwner`, or assembly writes were added to the UI.

M0 verification performed:
- Checked that `Source/Core/ShuttleRuntimeState.cs` does not exist.
- Checked that `Source/Bridges/LaunchBridge.cs` still fills hidden `CompRefuelable`.
- Checked that `Source/Commands/ShuttleHostCommandAdapter.cs` still opens launch through `CompLaunchable.CompGetGizmosExtra`.
- Checked that `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` still includes `CompProperties_Shuttle`, `CompProperties_Launchable`, `CompProperties_Transporter`, `CompProperties_Refuelable`, and `ITab_ContentsTransporter`.
- Checked that reactor contribution currently reaches profile values only; no active shuttle power-plant comp exports to RimWorld grid.

M0 non-code safety:
- No C# gameplay code changed.
- No Defs gameplay data changed.
- `Source/Backup` not deleted or edited.
- No save/load behavior changed in this milestone.

Post-M0 planning refinement verification:
- Only `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md` is updated.
- No C# gameplay code is changed.
- No XML Defs gameplay data is changed.
- `Source/Backup` is not deleted or edited.
- Completed M0 facts remain unchanged.

M1 verification:
- `ShuttleRuntimeState`, `PowerRuntimeState`, and `LaunchRuntimeState` implement `IExposable`.
- `ShuttleController.ExposeData()` persists `runtimeState` beside `assemblyState`; `ShuttleProfile` is still not persisted.
- `NotifyLoadedFromSave()` and `PostLoadInit` ensure `runtimeState.EnsureInitialized()`.
- `BuildPowerRuntimeSnapshot()` copies runtime power values into a detached read snapshot instead of exposing UI-owned mutable state.
- M1 code does not add `PowerSystem.Tick`, reactor grid export, launch behavior changes, cargo behavior changes, `CompPowerBattery`, or `PowerNet` access.
- Project compile verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

M2 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `PowerSystem` is a pure internal system and does not take `ThingWithComps`, `CompPowerPlant`, `PowerNet`, `CompPowerBattery`, or `CompRefuelable` dependencies.
- `PowerProfile.TotalPowerGeneration` is no longer used by active source; reactor output is represented by `ReactorGenerationWatts`.
- `ShuttleProfileBuilder` aggregates reactor generation, export capacity, battery storage/charge/discharge limits, and installed module idle demand from static defs.
- `ShuttleController.Tick()` calls `PowerSystem.ApplyProfile()`, `PowerSystem.Tick()`, and `runtimeState.NotifyTick()` without changing launch or cargo command paths.
- Save/load safety remains anchored in M1: `StoredEnergyWd` is still persisted in `PowerRuntimeState`, and M2 only mutates that durable runtime bucket during ticks.

Post-M2 correction verification:
- Old reactor/battery power field names were reviewed and removed from active code/data. XML defs now author `reactorGenerationWatts` and `energyStorageCapacityWd`.
- Cargo View gross mass display was corrected at the read snapshot layer to show structure plus cargo over total mass capacity. `CompTransporter.massCapacityOverride` remains cargo-only for backend loading validation.
- At the time, recorded code TODOs for the future flight-energy reserve threshold and cargo-region display assignment; those two TODOs were later resolved by the post-M7 conservative functional pass.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors after the correction.

M3 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `CompModularShuttlePowerPlant` compiles against vanilla `CompPowerPlant` and exposes only `LastGridExportWatts` as `PowerOutput`.
- Static source checks found no M3 use of `CompRefuelable`, `CompPowerBattery`, `PowerNet`, `base.PowerOn`, or `Props.PowerConsumption` in the new grid-export comp/bridge path.
- `PowerSystem` still has no host thing, power plant, or `PowerNet` dependency; M3 host probing is isolated in `PowerPlantBridge`.
- In-game grid behavior and flickable/breakdown toggles have not yet been manually tested in a running RimWorld map during this milestone.

M3.5 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static source checks found no `CompPowerPlant`, `PowerNet`, `PowerOutput`, `TryLaunch`, `ConsumeFuel`, or `CompRefuelable` references in `ShuttleControlReadModel.cs` or `Dialog_ShuttleControl.cs`.
- The control read model now sources static power values from `PowerProfile` and live values from the detached runtime power snapshot.
- Manual in-game UI checks for reactor install/removal, idle draw changes, battery charge/discharge, export changes, and bus-off warnings are still pending.

M4 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Active-source grep excluding `Source/Backup` found no `CompLaunchable.CompGetGizmosExtra`, `CompGetGizmosExtra`, `StartChoosingDestination`, `ChoseWorldTarget`, `CompLaunchable.TargetingLabelGetter`, `CompLaunchable.TryLaunch`, `.TryLaunch(`, `CompRefuelable.ConsumeFuel`, or `ConsumeFuel(` calls.
- `Source/Launch` grep found no `TryLaunch`, `ConsumeFuel`, `CompRefuelable`, `PowerNet`, `CompPowerPlant`, `PowerOutput`, `CompPowerBattery`, `CompLaunchable`, `TargetingLabelGetter`, or `ChoseWorldTarget` references.
- `LaunchBridge` no longer calls `Refuel`, sets `TargetFuelLevel`, or toggles `allowAutoRefuel`.
- `ElectricShuttleLaunchService` consumes launch energy only through `PowerSystem.TryConsumeEnergy(runtimeState, quote.RequiredEnergyWd)`.
- `ElectricShuttleLaunchService` writes `runtimeState.Launch.LastLaunchTick` and `runtimeState.Launch.CooldownEndTick`; save/load safety relies on the M1 durable runtime state.
- Manual in-game verification is still pending for world targeter opening, over-range rejection, insufficient-energy rejection, queued-cargo rejection, successful skyfaller handoff, cooldown persistence, and actual runtime charge decrease.

Post-M4 comment/planning refinement verification:
- Added comments around the M4 flight quote formula, max-distance inversion, launch confirmation revalidation, energy spending source, and temporary transporter backend.
- Recorded that flight range depends on launch mass, so battery-derived max payload needed a load/range model instead of a static capacity mapping; the post-M7 conservative functional pass now implements the first version.
- No gameplay behavior or Defs gameplay data were intentionally changed by this refinement.

M5 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Active-source grep excluding `Source/Backup` found no `TransporterBridge`, `ShuttleHostCommandAdapter`, or `ShuttleLaunchCargoAdapter` references.
- Active-source/Defs grep excluding `Source/Backup` found no `ITab_ContentsTransporter` reference.
- Active-source grep excluding `Source/Backup` still found no `CompLaunchable.CompGetGizmosExtra`, `CompGetGizmosExtra`, `CompLaunchable.TryLaunch`, `.TryLaunch(`, `CompRefuelable.ConsumeFuel`, or `ConsumeFuel(` calls.
- `Source/Cargo` and `Source/Launch` grep found no `PowerNet`, `CompPowerBattery`, `CompRefuelable`, or `PowerOutput` references.
- Direct active-source CompTransporter `leftToLoad`, `innerContainer`, and `TransporterUtility` usage is concentrated in `VanillaTransporterCargoBackend`, with known read-only temporary usage remaining in `Dialog_ShuttleLoadCargo` for vanilla transferable list construction and preview summaries. The separate incoming-world-object `innerContainer` is not the cargo backend.
- Manual in-game checks are still pending for selecting the shuttle without the vanilla transporter ITab, opening Load Cargo from shuttle UI, starting Load Selected jobs, Cargo View loaded display, Queue clear/cancel behavior, unloading loaded cargo, and queued-cargo launch rejection after the backend cutover.

M6 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Active-source/Defs grep excluding `Source/Backup` found no `LaunchBridge`, `CompRefuelable`, `CompProperties_Refuelable`, `Refuelable`, `Refuel(`, `ConsumeFuel(`, `fuel`, or `refuel` references.
- Active-source grep excluding `Source/Backup` found no `CompLaunchable.CompGetGizmosExtra`, `CompGetGizmosExtra`, `CompLaunchable.TryLaunch`, `.TryLaunch(`, `TargetingLabelGetter`, `ChoseWorldTarget`, or `StartChoosingDestination` references.
- `Source/Launch`, `Source/Flight`, and `Source/Commands` grep found no `TryLaunch`, `ConsumeFuel`, `CompRefuelable`, `PowerNet`, `CompPowerPlant`, `PowerOutput`, `CompPowerBattery`, `TargetingLabelGetter`, `ChoseWorldTarget`, or `StartChoosingDestination` references.
- At M6 verification, `CT_ModularShuttleHost` still attached `CompModularShuttlePowerPlant`, vanilla shuttle/launchable/transporter compatibility props, and no longer attached `CompProperties_Refuelable` or `ITab_ContentsTransporter`. Later post-M7 work removed active launchable and replaced active shuttle/transporter props with modular wrappers.
- UI text grep found `Drive charge`, `StoredEnergyWd`, `Reactor`, and grid-export wording, and no fuel/refuel display text in active UI/source/Defs.
- Manual in-game checks are still pending for cargo loading, electric launch spending `StoredEnergyWd`, save/load of `StoredEnergyWd` and launch cooldown, and reactor grid export after the refuelable def cleanup.

M7 verification:
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `Source/World` grep found no `TryConsumeEnergy`, `PowerSystem`, `FlightEnergyCalculator`, `Dialog_ShuttleControl`, `ShuttleLaunchValidator`, `PowerNet`, `CompPowerPlant`, `PowerOutput`, `CompRefuelable`, `CompPowerBattery`, `CanLaunch`, or validation calls.
- Active source shows `SkyfallerMaker.MakeSkyfaller()` only in `DefaultShuttleSkyfallerFactory`, and `GenSpawn.Spawn()` for launch remains in `ElectricShuttleLaunchService`.
- `ElectricShuttleLaunchService` still spends launch energy only through `PowerSystem.TryConsumeEnergy(runtimeState, quote.RequiredEnergyWd)` before building/spawning leaving skyfallers.
- `ModularShuttleIncoming` now routes arrival to `CompModularShuttleCore.NotifyArrived()` first; `CompLaunchable.Notify_Arrived()` remains as a fallback only.
- Def checks confirmed `CT_ModularShuttleLeaving` and `CT_ModularShuttleIncoming` still point to `ModularShuttleLeaving` and `ModularShuttleIncoming`.
- Manual in-game checks are still pending for successful leaving skyfaller creation, map departure, incoming impact, and `runtimeState.Launch.LastArrivalTick` update.

Post-M7 conservative functional verification prep:
- Touched files:
  - `Source/Runtime/PowerSystem.cs`
  - `Source/Profile/ShuttleProfileBuilder.cs`
  - `Source/AssemblyState/ShuttleCargoRegionConfigState.cs`
  - `Source/Cargo/VanillaTransporterCargoBackend.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Internal idle-demand discharge now respects `profile.Flight.ReserveEnergyWd`; below that floor the internal bus reports unmet demand instead of draining reserved drive charge.
- Gross `MassProfile.MassCapacity` is now derived from the launch load/range equation at the default hard range, so battery-provided capacity is tied to flight range and total launch mass rather than raw Wd.
- Cargo row visualization now uses stable allowed-region display assignment, so broad filters can populate multiple visual cargo bays without persisting cargo ownership in runtime/profile/UI state.
- No C# changes were made for the deferred conservative items: vanilla gizmo quarantine, `CompLaunchable.Notify_Arrived()` fallback removal, `Dialog_ShuttleLoadCargo` transporter read-side cleanup, or assembly mutation validation.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

Post-M7 assembly UI slot-selection filter:
- Touched files:
  - `Source/UI/Dialog_ShuttleControl.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Segment install menus now list only segment defs compatible with the selected segment slot type, and locked/occupied slots do not offer an active install action.
- Module install menus now list only module defs compatible with the installed segment type, the segment's allowed module types, and the selected module slot type.
- Backend install validation in `ShuttleAssemblyMutationController` remains the authoritative safety check; the UI filter only prevents predictable failed attempts.
- No save/load data, Defs gameplay data, cargo behavior, launch behavior, or power behavior changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

Post-M7 Def XML runtime tuning:
- Touched files:
  - `Defs/ModularShuttle/Shuttle_ModuleDefs.xml`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Filled module XML values for current runtime-supported fields: `idlePowerDrawWatts`, `gridExportCapacityWatts`, `maxChargeWatts`, and `maxDischargeWatts`.
- Increased reactor and battery test values so installed modules have useful power behavior during functional verification.
- No bootstrap, controller, profile-builder, auto-install, cargo, launch, or save/load gameplay logic changed. Modules and segments remain player-installed.
- All `Defs/ModularShuttle/*.xml` files were checked as well-formed XML.
- Local shuttle def references for layout, segments, host thing, skyfallers, transport ship, and world object resolve inside the current `Defs/ModularShuttle` set.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

Post-M7 vanilla gizmo quarantine hotfix:
- Touched files:
  - `Source/Core/Building_ModularShuttle.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `Building_ModularShuttle.GetGizmos()` no longer enumerates `base.GetGizmos()` because the temporary vanilla Shuttle/Launchable/Transporter comps are backend compatibility artifacts, not player-facing command entries.
- This prevents vanilla `CompTransporter.CompGetGizmosExtra()` from breaking the gizmo grid before `Open Shuttle` can render.
- The building still exposes shuttle-owned `Rename Shuttle` and `Open Shuttle` commands.
- No cargo truth, launch energy, runtime state, profile, Defs gameplay data, or save/load shape changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

Post-M7 launchable inspect quarantine hotfix:
- Touched files:
  - `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`
  - `Source/Core/Building_ModularShuttle.cs`
  - `Source/World/ModularShuttleIncoming.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `CT_ModularShuttleHost` no longer attaches `CompProperties_Launchable`. After M4/M7, launch targeting/execution, energy spending, skyfaller creation, and controller arrival notification are shuttle-owned.
- This prevents vanilla `CompLaunchable.CompInspectStringExtra()` from trying to read missing refuelable fuel after M6 removed `CompRefuelable`.
- `ModularShuttleIncoming` still has an optional fallback if a downstream compatibility def reattaches vanilla launchable, but active defs no longer provide that comp.
- At this hotfix, vanilla shuttle/transporter props still remained for backend handoff. The later UI entry quarantine comp cutover replaces them with modular prop subclasses while preserving vanilla-type backend compatibility.
- No cargo truth, launch energy, runtime state, profile, or save/load shape changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

Post-M7 range and charging tuning hotfix:
- Touched files:
  - `Defs/ModularShuttle/Shuttle_ModuleDefs.xml`
  - `Source/Core/ShuttleRuntimeState.cs`
  - `Source/Runtime/PowerSystem.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Reactor tuning now lives in `Defs/Power/Shuttle_ReactorModuleDefs.xml` with compact fission
  at `10000 W`, fusion pulse at `40000 W`, and zero-point vacuum at `80000 W`.
- Battery tuning now lives in `Defs/Power/Shuttle_BatteryModuleDefs.xml` with composite battery
  bank at `10000 Wd`, high-density battery bank at `20000 Wd`, and modular energy storage
  cabinet at `40000 Wd`.
- `PowerSystem.ApplyProfile()` no longer consumes initial charge initialization while storage capacity is zero. This avoids the player-built/no-battery first tick marking `HasInitializedCharge` before a battery module is installed.
- `PowerRuntimeState.LastAppliedEnergyCapacityWd` records whether positive storage capacity has ever been applied, allowing first real battery capacity or migrated old runtime state to initialize stored charge while preventing ordinary later ticks from refilling spent charge.
- Range inspection found Odyssey's `Orbit` `PlanetLayerDef` has `rangeDistanceFactor` set to `20`; orbit targets are therefore intentionally much more expensive than surface targets under the current M4 formula.
- No cargo truth, launch source, profile persistence, bootstrap, auto-install, or vanilla fuel behavior changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

Post-M7 cargo filter persistence hotfix:
- Touched files:
  - `Source/Commands/ShuttleCargoCommands.cs`
  - `Source/UI/Dialog_ShuttleCargoRegionFilter.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `UpdateCargoRegionSettingsCommand` now copies the submitted `ThingFilter` into a detached command payload before controller handling.
- `Dialog_ShuttleCargoRegionFilter` now auto-submits settings on close, so player changes made in the filter tree are remembered even when the player closes the window instead of pressing Apply.
- Pressing `Apply` still submits immediately and now closes the dialog on success.
- Durable filter truth remains in `ShuttleAssemblyState.CargoRegionConfig`; no cargo item truth is duplicated into runtime state or profile.
- No launch, power, cargo backend truth, Defs gameplay data, or save schema shape changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

M4 launch transaction safety hotfix:
- Touched files:
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ElectricShuttleLaunchService.ExecuteLaunch()` now prepares predictable launch transfer inputs before changing durable runtime state.
- Pre-energy checks now include non-null leaving skyfaller def, active transporter def, world object def, cargo backend, skyfaller factory, successful side-effect-free cargo handoff planning, non-empty plans, valid source transporters, and valid spawn cells.
- Launch energy is still paid only through `PowerSystem.TryConsumeEnergy(runtimeState, quote.RequiredEnergyWd)` after preparation succeeds.
- `LastLaunchTick` and `CooldownEndTick` are written only after energy consumption succeeds.
- If factory creation or `GenSpawn.Spawn()` fails after energy spending, launch runtime rollback refunds `quote.RequiredEnergyWd` into `ShuttleRuntimeState.Power.StoredEnergyWd`, clamps it to `profile.Power.EnergyStorageCapacityWd`, restores the previous launch/cooldown ticks, and later M4/M5 cargo handoff transaction work rolls committed cargo back to its source transporter.
- No rollback state is written into `ShuttleProfile`, and no `CompRefuelable`, `PowerNet`, `CompPowerPlant.PowerOutput`, or vanilla `CompLaunchable.TryLaunch` launch-payment path was introduced.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `rg Source\Launch` found no `CompRefuelable`, `CompLaunchable.TryLaunch`, `.TryLaunch(`, `PowerNet`, `CompPowerPlant`, `PowerOutput`, or `ConsumeFuel(` references.

M4/M5 launch cargo handoff transaction safety hotfix:
- Touched files:
  - `Source/Cargo/IShuttleCargoBackend.cs`
  - `Source/Cargo/VanillaTransporterCargoBackend.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `IShuttleCargoBackend` now splits launch cargo handoff into `PlanLaunchCargoHandoffs()` and `CommitLaunchCargoHandoffs()`.
- `PlanLaunchCargoHandoffs()` checks host/map/transporter/spawn-cell/group/active-transporter-def data and returns side-effect-free `ShuttleLaunchCargoHandoffPlan` entries; it does not move cargo out of `CompTransporter.innerContainer`.
- `CommitLaunchCargoHandoffs()` runs only after `PowerSystem.TryConsumeEnergy()` succeeds and creates the `ActiveTransporter` payloads, transferring real cargo from the source transporter into the active transporter.
- `RollbackLaunchCargoHandoffs()` moves any committed active-transporter contents back to the original `CompTransporter` as far as possible if commit, factory, or spawn fails after energy spending; if a partial spawn already wiped the source transporter, it drops cargo near the launch cell instead of silently losing it.
- `FinalizeLaunchCargoHandoffs()` performs post-success source cleanup/destruction for non-shuttle transporter sources only after all leaving skyfallers spawn successfully.
- `ElectricShuttleLaunchService` now rolls back stored energy, launch cooldown, committed cargo, and any already-spawned leaving skyfallers when a post-spend cargo/factory/spawn failure occurs.
- TryConsumeEnergy failure happens before cargo commit, so cargo remains in the source transporter if the shuttle lacks stored drive charge.
- Cargo truth remains in the backend; no cargo list was added to `ShuttleRuntimeState` or `ShuttleProfile`.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static grep confirmed no active `TryBuildLaunchCargoHandoffs` callers remain.
- Static grep under `Source/Launch` found no `CompLaunchable.TryLaunch`, `CompRefuelable`, `PowerNet`, or `CompPowerPlant.PowerOutput` launch-payment path.

M4 world targeting quote pure-read hotfix:
- Touched files:
  - `Source/Launch/ShuttleWorldTargetingService.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ShuttleWorldTargetingService.BuildQuote()` now uses `controller.GetProfileForRead()` instead of `controller.BuildLaunchProfile()`.
- WorldTargeter hover/label quote generation can still rebuild the derived profile cache when dirty, but it does not call `ReconcileProfileToHost()` or `ApplyProfileToHostComps()`.
- Confirmation-time launch execution remains unchanged: `ElectricShuttleLaunchService.ExecuteLaunch()` still rebuilds/reconciles launch profile, runtime, cargo snapshot, validator checks, and energy payment at confirmation.
- Launch energy formula, `StoredEnergyWd` payment, and cargo backend truth did not change.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static grep confirmed `ShuttleWorldTargetingService` no longer calls `BuildLaunchProfile()` or `ReconcileProfileToHost()`, while `ElectricShuttleLaunchService` still calls `BuildLaunchProfile()` for confirmation.

M7 skyfaller null/despawn safety hotfix:
- Touched files:
  - `Source/World/ModularShuttleLeaving.cs`
  - `Source/World/ModularShuttleIncoming.cs`
  - `Source/Launch/ElectricShuttleLaunchService.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ModularShuttleLeaving.DrawColor` now returns `base.DrawColor` if `Contents` or `Contents.GetShuttle()` is unavailable, so missing/despawned shuttle contents do not produce a draw-time null reference.
- `ModularShuttleIncoming` now reads the first `innerContainer` entry with explicit null/count checks instead of LINQ `FirstOrDefault()`.
- Incoming arrival still calls `CompModularShuttleCore.NotifyArrived()` / controller arrival first, with `CompLaunchable.Notify_Arrived()` kept only as fallback compatibility.
- `ElectricShuttleLaunchService.SpawnPreparedLeavingSkyfallers()` now saves the previous `Current.Game.CurrentMap`, sets the launch map only around spawn, and restores the previous map in `finally` on both success and failure.
- No validation, energy spending, cargo truth, `PowerNet`, or `CompRefuelable` logic was moved into skyfallers.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static grep confirmed modified world/launch paths contain no `PowerNet` or `CompRefuelable`, and `ModularShuttleIncoming` no longer uses `System.Linq` or `FirstOrDefault`.

Post-M7 UI entry quarantine comp cutover:
- Touched files:
  - `Source/Comps/CompModularShuttle.cs`
  - `Source/Comps/CompModularTransporter.cs`
  - `Source/Core/Building_ModularShuttle.cs`
  - `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `CT_ModularShuttleHost` now uses `CompProperties_ModularShuttle` and `CompProperties_ModularTransporter`, which inherit the vanilla shuttle/transporter comp types for backend compatibility.
- `CompModularShuttle` suppresses vanilla shuttle gizmos and vanilla Enter Shuttle/autoload float-menu entries.
- `CompModularTransporter` suppresses vanilla transporter gizmos and vanilla transporter inspect text while preserving `innerContainer` and `leftToLoad` as the temporary cargo backend truth.
- `Building_ModularShuttle.GetGizmos()` now enumerates `base.GetGizmos()` again so normal building/debug/paint/deconstruct gizmos are not broadly suppressed; shuttle-specific vanilla UI is quarantined at the owning comp.
- Active host defs still do not attach `CompProperties_Launchable`, `CompProperties_Refuelable`, or `ITab_ContentsTransporter`.
- No cargo truth, launch energy, runtime state, profile persistence, or save/load shape changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static checks found no active `CompProperties_Launchable`, `CompProperties_Refuelable`, or `ITab_ContentsTransporter` entries under `Defs`/active `Source`.

M5 Load Cargo read-side debt cleanup:
- Touched files:
  - `Source/Cargo/ShuttleLoadCargoReadModel.cs`
  - `Source/Cargo/IShuttleCargoBackend.cs`
  - `Source/Cargo/VanillaTransporterCargoBackend.cs`
  - `Source/UI/ShuttleUIPorts.cs`
  - `Source/UI/Dialog_ShuttleLoadCargo.cs`
  - `Source/UI/Dialog_ShuttleCargoView.cs`
  - `Source/UI/Dialog_ShuttleQueuedLoad.cs`
  - `Source/Core/ShuttleController.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ShuttleLoadCargoReadModel` is a transient load-dialog projection for passenger transferables, cargo transferables, current loaded/queued summary, preview lines, and mass display values.
- `IShuttleCargoBackend` now owns load-dialog read construction through `BuildLoadCargoReadModel()`, `BuildPassengerTransferables()`, `BuildCargoTransferables()`, `HasQueuedLoads()`, `GetAvailableMass()`, and selected-count/mass helpers.
- `VanillaTransporterCargoBackend` remains the only active place where the load dialog path uses `TransporterUtility.AllSendablePawns`, `TransporterUtility.AllSendableItems`, `CompTransporter.innerContainer`, and `CompTransporter.leftToLoad`.
- `Dialog_ShuttleLoadCargo` now receives a `ShuttleLoadCargoReadModel` plus `IShuttleLoadCargoReadPort`; it no longer stores transporter handles or reads vanilla transporter internals directly.
- `BeginLoadCargoCommand` still carries selected `TransferableOneWay` entries, and loading side effects still execute through the cargo backend.
- No second persisted cargo list was created, and cargo contents were not moved into `ShuttleRuntimeState` or `ShuttleProfile`.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static grep confirmed `Dialog_ShuttleLoadCargo` no longer references `CompTransporter`, `innerContainer`, `leftToLoad`, `TransporterUtility`, `AllSendablePawns`, or `AllSendableItems`.

Cargo capacity profile semantics cleanup:
- Touched files:
  - `Source/Profile/ShuttleProfileBuilder.cs`
  - `Source/Profile/Sections/MassProfile.cs`
  - `Source/Cargo/VanillaTransporterCargoBackend.cs`
  - `Source/UI/ShuttleControlReadModel.cs`
  - `Source/UI/Dialog_ShuttleControl.cs`
  - `Source/UI/Dialog_ShuttleCargoView.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ShuttleProfileBuilder` still uses the current launch load/range envelope formula, but now explicitly computes a cargo-only capacity as `launchMassEnvelopeKg - structuralMassKg`.
- `CargoProfile.CargoMassCapacityKg` is now the profile field that carries final cargo capacity for backend validation and transporter capacity application.
- `MassProfile.MassCapacity` remains as the gross launch-mass envelope, and `MassProfile.RemainingMassCapacity` remains only a legacy/UI convenience. Comments now state that cargo backend truth is `CargoProfile.CargoMassCapacityKg`.
- `VanillaTransporterCargoBackend.ApplyProfile()` now uses `profile.Cargo.CargoMassCapacityKg` for `transporter.massCapacityOverride`; it no longer reads `profile.Mass.RemainingMassCapacity`.
- Shuttle UI wording now distinguishes `Launch envelope`/`Launch mass` from `Cargo cap`/`Cargo capacity`.
- No `StoredEnergyWd`, `PowerSystem`, launch energy formula, cargo truth, runtime state, or save/load shape changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static grep confirmed `Source/Cargo` no longer uses `profile.Mass.RemainingMassCapacity`.

Post-M7 command subsystem handler refactor:
- Touched files:
  - `Source/Commands/ShuttleCommandContext.cs`
  - `Source/Commands/IShuttleCommandHandler.cs`
  - `Source/Commands/ShuttleCommandDispatcher.cs`
  - `Source/Commands/ShuttleAssemblyCommandHandler.cs`
  - `Source/Commands/ShuttleCargoCommandHandler.cs`
  - `Source/Commands/ShuttleLaunchCommandHandler.cs`
  - `Source/Core/ShuttleController.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `ShuttleController.Execute()` now delegates to `ShuttleCommandDispatcher` instead of owning every concrete command branch.
- Assembly, cargo, and launch command details now live in subsystem handlers while the controller remains the authoritative UI command boundary and durable state owner.
- `ShuttleCommandContext` passes explicit seams to handlers: assembly mutation controller, cargo backend, launch services, profile read/reconcile delegates, cargo snapshot read, and profile dirty marking.
- Assembly command handling still mutates only `AssemblyState` through `ShuttleAssemblyMutationController`, marks profile dirty, and reconciles host comps after successful installation/removal.
- Cargo command handling still writes through `IShuttleCargoBackend`; the load dialog still receives a shuttle-owned read model and command/read ports.
- Launch command handling still delegates targeting to `ShuttleWorldTargetingService` and confirmation to `ElectricShuttleLaunchService`.
- No runtime state, profile persistence, cargo truth, launch energy source, Def XML, or save/load shape changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- Static grep confirmed command-specific execute helpers moved out of `Source/Core/ShuttleController.cs` and into `Source/Commands`.

Post-M7 build/source synchronization:
- Touched files:
  - `Source/CMC_Shuttle_Extension.csproj`
  - `Source/Bridges/LaunchBridge.cs`
  - `Source/Bridges/TransporterBridge.cs`
  - `Source/Commands/ShuttleHostCommandAdapter.cs`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `AssemblyName` and `RootNamespace` now match the intended `CeleTech_Shuttle` assembly identity, and Debug/Release outputs both target the mod `Assemblies` folder.
- The project file now compiles the active-source files added by the latest source sync: `ShuttleAssemblyReadinessValidator`, `ShuttleProfileTuningDef`, and `ShuttleProfileTuning`.
- Stale active-source vanilla bridge files were removed from the active tree because they reintroduced `LaunchBridge`, `TransporterBridge`, `ShuttleHostCommandAdapter`, hidden `CompRefuelable` fill, or `CompLaunchable.CompGetGizmosExtra()` references that conflict with the completed M4-M7 cutover. Backup/reference copies remain under `Source/Backup`.
- No runtime state, profile persistence, save/load structure, Def gameplay data, cargo truth, power formula, or launch energy flow changed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors and produced `Assemblies/CeleTech_Shuttle.dll`.
- Active-source file/project synchronization confirmed 101 active `.cs` files and 101 project compile entries, with no uncompiled active `.cs` files outside `Source/Backup`, `bin`, `obj`, or `.vs`.
- Active-source grep confirmed no active `CompRefuelable`, `ConsumeFuel`, `CompLaunchable.CompGetGizmosExtra`, `LaunchBridge`, `TransporterBridge`, `ShuttleHostCommandAdapter`, or `ITab_ContentsTransporter` references outside backup/reference material.

PR8A contributor interfaces and registry skeleton:
- Touched files:
  - `Source/Profile/Extensions/IShuttleProfileContributor.cs`
  - `Source/Profile/Extensions/IShuttleProfileContributionSink.cs`
  - `Source/Profile/Extensions/IShuttleProfileIssueSink.cs`
  - `Source/Profile/Extensions/ShuttleProfileContributionContext.cs`
  - `Source/Profile/Extensions/ShuttleProfileContributorRegistry.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Adds only the minimal profile contributor API skeleton for later extension work. It is not integrated into `ShuttleProfileBuilder` yet, so current gameplay profile derivation remains unchanged.
- Contributors receive read-only context references and can report only through `IShuttleProfileContributionSink` and `IShuttleProfileIssueSink`; they are documented as side-effect free and forbidden from mutating `AssemblyState`, runtime state, cargo backends, slot materialization, module install/remove, or Scribe.
- The MVP contribution sink exposes existing profile contribution categories only: crew capacity, energy storage Wd, reactor generation watts, grid export watts, max battery charge/discharge watts, and cargo region count.
- `ShuttleProfileContributorRegistry` uses explicit registration only and does not scan assemblies during profile builds. Duplicate keys are deterministic: first registration wins and later duplicate registration returns false without replacing the existing contributor.
- Null/empty keys and null contributors return false instead of throwing unpredictably. Resolve methods return false/null for invalid or unknown keys.
- `NullShuttleProfileContributor` and no-op sinks preserve optional/default/fallback compatibility semantics.
- No `ShuttleProfileBuilder`, `ShuttleProfile`, `AssemblyState`, command, cargo, runtime, UI, XML Def, save/load field, or `Source/Backup` changes were made.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors after rerunning outside the sandbox because the first sandboxed Release attempt hit dotnet first-time-use directory permissions.

PR8B built-in profile contributors:
- Touched files:
  - `Source/Profile/Contributors/ReactorProfileContributor.cs`
  - `Source/Profile/Contributors/BatteryProfileContributor.cs`
  - `Source/Profile/Contributors/CargoProfileContributor.cs`
  - `Source/Profile/Contributors/CockpitProfileContributor.cs`
  - `Source/Profile/Contributors/NoProfileContributor.cs`
  - `Source/Profile/Contributors/BuiltInShuttleProfileContributorResolver.cs`
  - `Source/Profile/ShuttleProfileBuilder.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Existing reactor, battery, cargo, and cockpit profile contribution behavior moved from `ShuttleProfileBuilder` handler methods into built-in contributor classes that write through `IShuttleProfileContributionSink`.
- `ShuttleProfileBuilder` no longer owns the central `Dictionary<ShuttleModuleType, ModuleContributionHandler>` handler map. It still traverses assembly truth, applies universal module mass once, applies universal `idlePowerDrawWatts` once, resolves the built-in contributor by `ShuttleModuleType`, and invokes `Contribute()` with a contribution context.
- Built-in resolution is enum-based through `BuiltInShuttleProfileContributorResolver`; it does not add DefModExtension binding, runtime extension, UI provider, install-validator registry, module type registry work, or assembly scanning.
- Navigation, support, scanner, and life-support resolve to `NoProfileContributor` and remain no-op. Unknown module types keep the existing unknown-type warning path and do not crash. Missing known contributors fall back to no-op after the existing missing-handler warning.
- `ShuttleProfileBuilder` keeps its accumulator private. A private sink adapter writes contributor output into the existing accumulator without exposing `ShuttleProfile` for mutation.
- No module auto-install, required-slot behavior, cargo truth, tuning formula, XML Def behavior, Scribe field, save/load shape, command, cargo, runtime, UI, or `Source/Backup` behavior changed.
- Static grep confirmed `ShuttleProfileBuilder` no longer contains `ModuleContributionHandlers`, `ModuleContributionHandler`, or the old per-type `Apply*ModuleContribution` handler methods.
- Static grep confirmed the PR8B contributor types are not referenced by Defs, `Source/Backup`, AssemblyState, commands, cargo, runtime, or UI code.
- Final PR8B verification found `ShuttleProfileContributionContext` still exposed `ShuttleAssemblyState`, whose public methods could mutate assembly bookkeeping. The context no longer exposes assembly state; contributors now receive only module/segment/def read references plus contribution/issue sinks.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

PR8C DefModExtension contributor binding:
- Touched files:
  - `Source/Extensions/ShuttleProfileContributorDefExtension.cs`
  - `Source/Extensions/ShuttleProfileContributorResolver.cs`
  - `Source/Profile/ShuttleProfileBuilder.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
  - `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- Adds `ShuttleProfileContributorDefExtension : DefModExtension` with optional `contributorKey` static XML data.
- Third-party mods register a side-effect-free contributor in code by calling `ShuttleProfileContributorResolver.RegisterContributor("your.mod.key", contributorInstance)`.
- Module XML can opt into a registered contributor with:
  `<modExtensions><li Class="CeleTech.ShuttleExtension.ModularShuttle.Extensions.ShuttleProfileContributorDefExtension"><contributorKey>your.mod.key</contributorKey></li></modExtensions>`.
- Resolver precedence is: non-empty DefModExtension `contributorKey` first, then built-in `ShuttleModuleType` contributor, then no-op fallback.
- If a non-empty `contributorKey` is not registered, profile build adds a `profile-contributor-key-missing` warning issue and falls back to the built-in module-type contributor. Missing keys are not install errors, launch-readiness errors, or save/load data.
- Existing module defs do not need the extension and continue using built-in module-type contributors exactly as before.
- No XML Defs were changed in PR8C; no proof-of-concept XML binding was added.
- No XML class-name contributor instantiation, reflection `Activator.CreateInstance`, runtime extension, UI provider, install-validator registry, module-type registry, Scribe field, save/load shape, command, cargo, runtime, UI, or `Source/Backup` behavior changed.
- PR8C patch removes the `ShuttleModuleType.Unknown` early return from `ShuttleProfileBuilder.ApplyModuleContribution()`, so an explicit registered `contributorKey` can still run for a module whose built-in module type is unavailable.
- Unknown module types without a valid explicit key still no-op after the existing `module-type-unknown` issue; they no longer add an extra missing-handler issue just because built-in resolution is unavailable.
- PR8C patch wraps `contributor.Contribute(context)` in a non-throwing guard. Contributor exceptions add a `profile-contributor-exception` module-scoped build issue with module instance, module def, contributor type, and exception context, then profile building continues.
- `ShuttleProfileContributionContext` still does not expose `ShuttleAssemblyState`; contributors receive module/segment/def read references plus contribution/issue sinks only.
- Static grep confirmed PR8C contributor binding symbols do not appear in active XML Defs or `Source/Backup`.
- Static grep confirmed no reflection/assembly scanning/`Activator.CreateInstance` contributor path was added.
- Current third-party profile module path:
  1. Define a module XML Def using existing supported module and slot categories.
  2. Add `ShuttleProfileContributorDefExtension` with a `contributorKey`.
  3. Register an `IShuttleProfileContributor` in C# using the same key.
  4. Add profile capabilities through `IShuttleProfileContributionSink`.
  5. Keep contributors side-effect free: they must not mutate `AssemblyState`, `RuntimeState`, cargo backends, host comps, or Scribe data.
- Current framework limitations for profile contributors:
  - New completely custom `moduleTypeID` / `slotTypeID` values are not fully supported yet.
  - Runtime tick behavior is not part of this contributor framework.
  - UI providers are not part of this contributor framework.
  - Install validator registry work is not part of this contributor framework.
  - Persistent third-party runtime state is not part of this contributor framework.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors after the PR8C patch.
- `dotnet build Source\CMC_Shuttle_Extension.csproj` succeeded with 0 warnings and 0 errors after rerunning outside the sandbox because the first sandboxed exact-command attempt hit dotnet first-time-use directory permissions.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` succeeded with 0 warnings and 0 errors.
- Launch cleanup P0 hardening verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after adding pre-Vanish recursive held-content checks for prepared leaving skyfallers and a non-empty `CompTransporter` guard before source-transporter Vanish cleanup.
- Launch cargo rollback/finalize P0 verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after making cargo rollback/finalize return structured fatal results and fail-closed in launch service.
- 2026-05-04: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after wiring V2 MainPage assembly actions to existing V1 assembly commands.
- 2026-05-04: rg over the V2 MainPage assembly router found no direct AssemblyState/Profile/ThingOwner/holder/cargo/job mutation calls; V2 assembly writes are limited to InstallSegmentCommand, RemoveSegmentCommand, InstallModuleCommand, ReplaceModuleCommand, and RemoveModuleCommand.
- 2026-05-04: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after wiring V2 CargoPage low-risk cargo actions to existing V1 cargo/refrigerated cargo commands.
- 2026-05-04: rg over the V2 CargoPage/config/router files found no direct cargo backend, ThingOwner, holder, job, assembly, profile, launch, Spawn/Destroy, or TryDrop mutations; cargo writes are limited to existing cargo command execution.

## Progress

- [x] Shuttle Control V2 Medical self-enter admission migration: SelfEnter admission candidates now execute a new command/service job-assignment path without UI-side job or holder mutation.
- [x] Shuttle Control V2 Medical carried admission migration: NeedsCarry admission candidates now open a carrier-selection FloatMenu from read-model carrier options and execute a new command/service carry-job path; surgery, repair, and automatic carrier selection remain out of scope.
- [x] Shuttle Control V2 Medical first-pass treatment migration: human patient Prioritize opens a doctor-selection FloatMenu and executes `TreatMedicalBayPatientCommand`; surgery, treatment policy toggles, animal treatment, and mech repair remain placeholders.
- [x] Shuttle Control V2 all-page consistency polish: shared header action tooltips now describe the actual V2 load cargo, queued load, page switch, and launch flows across Main/Crew/Cargo/Medical/Defense/Processing while preserving existing command boundaries.
- [x] Shuttle Control V2 Habitat recreation config migration: CrewPage now opens a V2 recreation config dialog and saves dirty joy-kind selections through the existing `SetHabitatJoyKindsCommand`.
- [x] Shuttle Control V2 Processing production-boundary wording: selected-recipe UI now states that V1 recipe selection may continue production and does not imply one-shot, target-stock, or auto-clear behavior.
- [x] Shuttle Control V2 Processing selected-recipe migration: current auto-worktable recipe selection and clearing now route through existing V1 command boundaries; RimWorld BillStack editing remains placeholder-only.
- [x] Shuttle Control V2 Crew/Medical low-risk removal migration: cargo-loaded crew unload, Habitat all-occupant eject, selected Medical Bay patient eject, and all-patient eject now route through existing V1 command boundaries.
- [x] Shuttle Control V2 Defense low-risk migration: shield range apply, weapon hold-fire toggle, forced-target targeting, and clear forced target now route through existing V1 command/targeting boundaries; dormant and fire-control remain placeholders.
- [x] Shuttle Control V2 cargo bay config close-save: dirty filter/auto-transfer working copies are applied on close through existing cargo commands, while unchanged closes skip command execution.
- [x] Shuttle Control V2 CargoPage low-risk cargo migration: whole-stack ordinary unload, ordinary-to-cold transfer, cold-to-ordinary transfer, cargo-region filter apply, and refrigerated auto-transfer toggle/filter/clear now route through existing cargo commands.
- [x] Shuttle Control V2 MainPage assembly action migration: segment install/default install/remove and selected-segment module install/replace/remove now route through existing command boundaries.
- [x] Launch cleanup P0 hardening: prepared leaving skyfaller cleanup now scans held contents before `DestroyMode.Vanish`, attempts source/emergency/map recovery for leftovers, and returns fatal when recovery cannot empty the skyfaller.
- [x] Launch cargo rollback/finalize P0 hardening: cargo rollback now returns `Success`, `RecoveredWithDrop`, or `FatalUnresolved`; cargo finalize now returns `Success` or `FatalBlocked`; launch service stops success/destructive cleanup on fatal cargo results.
- [x] M0 - Planning cutover entry.
- [x] M0 post-completion planning refinement: UI entry quarantine and milestone boundary clarification.
- [x] M1 - Runtime energy state skeleton.
- [x] M2 - Power profile and internal PowerSystem.
- [x] M3 - Reactor grid export bridge.
- [x] M3.5 - Reactor power UI read model.
- [x] M4 - Electric launch command path.
- [x] M5 - Cargo UI entry cutover.
- [x] M6 - Def cleanup and compatibility removal.
- [x] M7 - Skyfaller seam.
- [x] Post-M7 conservative functional verification prep: solved items 3-5 and documented deferred items 1, 2, 6, and 7.
- [x] Post-M7 assembly UI slot-selection filter.
- [x] Post-M7 Def XML runtime tuning.
- [x] Post-M7 vanilla gizmo quarantine hotfix.
- [x] Post-M7 launchable inspect quarantine hotfix.
- [x] Post-M7 range and charging tuning hotfix.
- [x] Post-M7 cargo filter persistence hotfix.
- [x] M4 launch transaction safety hotfix.
- [x] M4/M5 launch cargo handoff transaction safety hotfix.
- [x] M4 world targeting quote pure-read hotfix.
- [x] M7 skyfaller null/despawn safety hotfix.
- [x] Post-M7 UI entry quarantine comp cutover.
- [x] M5 Load Cargo read-side debt cleanup.
- [x] Cargo capacity profile semantics cleanup.
- [x] Reactor grid export wiring hotfix.
- [x] Post-M7 command subsystem handler refactor.
- [x] Post-M7 build/source synchronization.
- [x] PR8A - Contributor interfaces and registry skeleton.
- [x] PR8B - Adapt existing profile handlers into built-in contributors.
- [x] PR8C - DefModExtension contributor binding.
- [x] Shield Phase 4 - Weapon Bay shield status and radius-control UI.
- [x] Shield Phase 6 - Shield UX localization, tooltips, inspect text, and diagnostics.

## Surprises & Discoveries

- At M0, active source had no `Source/Core/ShuttleRuntimeState.cs`; M1 has now added it.
- At M0, `LaunchBridge` still filled hidden `CompRefuelable` to satisfy the then-current vanilla/Odyssey `CompLaunchable` chain; M6 deleted this path.
- At M0, `ShuttleHostCommandAdapter.TryOpenLaunchFlow` still called `CompLaunchable.CompGetGizmosExtra`; M4/M5 removed this command path.
- At M0, `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` still attached vanilla `CompProperties_Shuttle`, `CompProperties_Launchable`, `CompProperties_Transporter`, `CompProperties_Refuelable`, and `ITab_ContentsTransporter`; M5/M6/M7 and post-M7 hotfixes have removed or wrapped those player-facing artifacts.
- M5 removed `ITab_ContentsTransporter` from `CT_ModularShuttleHost`; the vanilla transporter comp remains only as the temporary backend.
- M6 removed `LaunchBridge` and `CompProperties_Refuelable` from active source/defs. Hidden vanilla refuelable fill is no longer present.
- M6 kept vanilla shuttle/launchable props as temporary compatibility artifacts because the skyfaller/arrival handoff still depended on vanilla/Odyssey shuttle plumbing until M7; post-M7 work removed active launchable and wrapped active shuttle/transporter props.
- M7 split skyfaller creation out of the cargo backend. The cargo backend now prepares active transporter payload handoffs; `DefaultShuttleSkyfallerFactory` creates the leaving skyfaller; `ElectricShuttleLaunchService` spawns it.
- M7 found the incoming skyfaller can update controller runtime state before falling back to vanilla `CompLaunchable.Notify_Arrived()`. The fallback remains only for downstream compatibility defs; the active host no longer attaches vanilla launchable.
- At M0/M1, reactor modules contributed only the old `PowerProfile.TotalPowerGeneration`; M2 replaced that active field with watt/Wd-specific `PowerProfile` values. M3 now adds the shuttle power-plant adapter that exports runtime surplus watts to the RimWorld grid.
- After M2, old reactor/battery power field names briefly remained as compatibility/fallback fields. The post-M2 cleanup migrated active code/data to `reactorGenerationWatts` and `energyStorageCapacityWd`.
- M4 needed to extend `FlightProfile` because the active profile had no launch-energy tuning fields for reserve, base cost, per-tile cost, mass cost, or hard range cap.
- M4 needed to extend `CargoProfile` because active cargo profile had only region count and no cargo mass capacity field for launch validation.
- M4 kept a minimal `ShuttleLaunchCargoAdapter` around `CompTransporter` rather than introducing the full cargo backend boundary early; M5 has now replaced it with `IShuttleCargoBackend`.
- M5 found the cargo path had three separate active transporter adapters: `TransporterBridge`, `ShuttleHostCommandAdapter`, and `ShuttleLaunchCargoAdapter`. These are now removed from active source and folded into `VanillaTransporterCargoBackend`.
- `Dialog_ShuttleLoadCargo` still needs transporter handles to build vanilla transferables and preview current load. This is temporary UI debt; write operations still route through commands and the cargo backend.
- Post-M7 conservative pass replaced the raw Wd-to-kg mass capacity shortcut with a derived load/range envelope using the existing launch energy formula.
- Post-M7 conservative pass replaced first-allowed cargo-row visualization with stable allowed-region display allocation. Explicit persisted per-region cargo intent remains future native-cargo-backend work.
- Deferred conservative items intentionally kept as documentation-only before manual functional verification: removing the `CompLaunchable.Notify_Arrived()` fallback, eliminating `Dialog_ShuttleLoadCargo` read-side transporter handles, and enforcing assembly mutation validation.
- In-game verification found `CompTransporter.CompGetGizmosExtra()` could throw while selected gizmos were being built, preventing `Open Shuttle` from rendering. The first hotfix bypassed base gizmo enumeration; the later comp-level cutover restores base gizmos and suppresses vanilla transporter entries at the transporter comp.
- In-game verification then found `CompLaunchable.CompInspectStringExtra()` could throw because `CompRefuelable` was removed in M6. Active host defs now remove `CompProperties_Launchable`; the source fallback remains optional only for downstream compatibility defs.
- Flight range review found reactor watts alone do not increase maximum range; range is governed by `StoredEnergyWd`, battery capacity, reserve, mass, per-tile costs, and the destination layer's `rangeDistanceFactor`.
- Flight range review also found `PowerSystem.ApplyProfile()` could mark charge initialized when storage capacity was zero, leaving player-installed batteries at zero charge until slow runtime charging filled them.
- Odyssey's `Orbit` layer defines `rangeDistanceFactor` as `20`, so orbit destinations are currently 20x distance cost under the M4 calculator.
- Cargo filter manual verification found the filter window behaved like an Apply-only dialog; closing it after changing the filter tree discarded edits. The window now auto-submits on close and command payloads copy filters defensively.
- M4 transaction review found electric launch could spend `StoredEnergyWd` and write cooldown before later cargo handoff/skyfaller work failed. Launch preparation and rollback now guard durable runtime state.
- Post-M7 assembly UI review found the install float menus were still listing every segment/module def, so players could choose defs the mutation controller would reject. The menus now filter to compatible candidates before showing options.
- Def XML review found the non-module XML files already provide the current required topology/bridge references. `Shuttle_ModuleDefs.xml` needed runtime power tuning values for the installed-module path, which are now filled.
- UI entry review found the first vanilla-gizmo quarantine was too broad because it skipped all `base.GetGizmos()` output. The quarantine is now owned by modular shuttle/transporter comp subclasses so general building/debug commands can flow through base gizmo enumeration.
- M5 debt review found `Dialog_ShuttleLoadCargo` still read vanilla transporter internals directly even though writes already went through commands/backend. Load-dialog reads now come from `ShuttleLoadCargoReadModel` built by the cargo backend.
- Capacity semantics review found `MassProfile.RemainingMassCapacity` was still used as cargo backend truth. Cargo-only capacity now flows through `CargoProfile.CargoMassCapacityKg`, while `MassProfile.MassCapacity` names the gross launch mass envelope.
- Controller command review found `ShuttleController.Execute()` had grown into a cross-subsystem switch over assembly, cargo, and launch commands. It is now split behind `ShuttleCommandDispatcher` plus subsystem handlers without moving durable state ownership out of the controller.
- The current working directory is not a git repository, so validation for M0 is file-based rather than `git diff` based.

## Decision Log

- 2026-05-05: V2 Medical SelfEnter admission passes candidate identity to a command/router and never creates jobs or moves holders in UI. `AdmitPatientSelfCommand` assigns the existing Medical Bay self-entry job from `ShuttleMedicalBayOccupancyService`, which revalidates Medical Bay state, slots, reachability, and patient mobility.
- 2026-05-05: V2 Medical NeedsCarry admission uses a separate `CarryPatientToMedicalBayCommand` with explicit carrier selection. Carrier discovery belongs in the MedicalBay read-model builder, and the V2 dialog may only display those options and execute the router; actual job assignment remains inside `ShuttleMedicalBayOccupancyService`, which revalidates patient, carrier, bay, slots, and reachability.
- 2026-05-05: V2 Medical treatment first pass is limited to selected human patients with pending tend work. The UI may open a doctor menu and expose the existing with-medicine/no-medicine tend modes, but durable action must go through `TreatMedicalBayPatientCommand`; actual job creation and medicine/hediff effects remain inside the MedicalBay treatment service and job driver.
- 2026-05-05: V2 page headers keep their behavior centralized through `Dialog_ShuttleControlV2` callbacks, but each page-local command button tooltip must be action-specific. The Load Cargo, Task Queue, Page Switch, and Launch buttons may describe their existing V2/command flows; no page may add local backend/runtime mutations for those header actions.
- 2026-05-05: V2 Habitat recreation config is limited to the existing V1 joy-kind selection feature. The dialog may edit local working copies and auto-save dirty selections on close, but all durable writes must go through `SetHabitatJoyKindsCommand`; pawn jobs, holder state, mood/joy AI, food/rest strategy, and non-Habitat comfort config remain out of scope.
- 2026-05-05: V1 `SetAutoWorkTableRecipeCommand` means "set current recipe", not "produce once" or any RimWorld BillStack policy. V2 Processing may call only set/clear selected-recipe commands for now; OneShot, RepeatForever, DoUntilStock, AutoClearRecipeOnCompletion, production-policy, and target-count behavior require future explicit commands/read-model fields.
- 2026-05-04: ProcessingPage V2 keeps V1 auto-worktable semantics as a selected recipe, not a RimWorld BillStack. Selecting and clearing the current recipe may use existing V1 commands, while Add/Suspend/Delete/Reorder/Configure Bill controls remain deferred until a real BillStack read/write boundary exists.
- 2026-05-04: CrewPage card-level removal is enabled only for ordinary cargo-loaded pawn rows that expose transporter/loaded-row identity. Habitat occupants use only the V1 all-occupants eject command, and Medical Bay patients are directed to MedicalPage eject controls.
- 2026-05-04: MedicalPage eject migration is limited to `EjectMedicalBayPatientsCommand` for selected patient/all-patient removal. Admission, self-enter, carried admission, treatment, surgery, repair, and charging controls remain placeholders.
- 2026-05-04: V2 Defense controls are limited to V1-backed low-risk commands: shield radius, hold fire, forced target, and clear target. Dormant/offline and fire-control remain explicit placeholders until dedicated command/service boundaries exist.
- 2026-05-04: Cargo bay config close-save uses the same Apply path as the button. The dialog tracks dirty working copies, skips commands when unchanged, and does not hold or mutate live cargo config objects.
- 2026-05-03: Prepared leaving skyfaller cleanup is destructive only after a recursive held-content scan proves no recoverable Thing/Pawn remains. If recovery cannot empty `ActiveTransporterInfo.innerContainer`, `CompTransporter` holders, or discovered `IThingHolder` owners, cleanup returns fatal and preserves the skyfaller for recovery instead of calling `DestroyMode.Vanish`.
- 2026-05-03: Launch cargo rollback/finalize results are now part of the launch transaction contract. `RollbackLaunchCargoHandoffs` must prove every `ActiveTransporterInfo.innerContainer` is empty or return `FatalUnresolved`; `FinalizeLaunchCargoHandoffs` must prove source transporter holders are empty before Vanish or return `FatalBlocked`.
- 2026-04-25: `ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md` becomes the active task entry point for this work because `PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md` is stale and conflicts with the electric-drive target.
- 2026-04-25: Energy truth will move to durable runtime state, specifically `ShuttleRuntimeState.Power.StoredEnergyWd`. `CompRefuelable` is not allowed to remain the energy truth.
- 2026-04-25: Reactor grid export is an adapter problem. `CompModularShuttlePowerPlant` will expose `LastGridExportWatts` to RimWorld `PowerNet`; it will not calculate reactor contribution or internal demand.
- 2026-04-25: The internal shuttle power bus is independent from RimWorld grid wiring and `CompPowerBattery`.
- 2026-04-25: Launch energy comes from `StoredEnergyWd` only. Grid export and `CompPowerPlant.PowerOutput` are not launch fuel.
- 2026-04-25: M0 intentionally makes no C# or Defs gameplay changes; it only establishes the plan and routing.
- 2026-04-26: Post-M0 planning refinement adds UI entry quarantine. Vanilla Load, Launch, Fuel, Shuttle autoload, Enter Shuttle, and `ITab_ContentsTransporter` entries are temporary compatibility artifacts until their shuttle-owned replacements are complete.
- 2026-04-26: M4 explicitly requires a shuttle-owned launch targeting/confirmation flow and flight energy calculator. `CompLaunchable.CompGetGizmosExtra`, `CompLaunchable.TryLaunch`, and `CompRefuelable.ConsumeFuel` are not allowed as the main electric launch path.
- 2026-04-26: M5 explicitly keeps `CompTransporter.innerContainer` and `leftToLoad` only as wrapped backend details. Cargo UI must use shuttle read models and commands.
- 2026-04-26: M3.5 is added so reactor power UI has a read-model boundary before launch/cargo cleanup work depends on displayed power state.
- 2026-04-26: M7 is added so skyfaller creation and arrival notification become a shuttle-owned seam after the electric cutover and compatibility cleanup milestones.
- 2026-04-26: M1 introduces durable runtime energy and launch buckets under `ShuttleRuntimeState` while keeping `ShuttleProfile` non-persistent and leaving launch/cargo behavior unchanged.
- 2026-04-26: M1 exposes power runtime data through `ShuttlePowerRuntimeSnapshot` rather than giving UI a mutable runtime bucket.
- 2026-04-26: M1 compile verification passed with `dotnet build`; no M2/M3/M4 behavior was implemented during this milestone.
- 2026-04-26: M2 makes watts/Wd fields the active power profile contract. Post-M2 cleanup removes the legacy reactor/battery def fields from active source and migrates XML to the new names.
- 2026-04-26: M2 adds `PowerSystem` as an internal bus runtime system that reads `PowerProfile` and mutates only `ShuttleRuntimeState.Power`; it does not touch RimWorld `PowerNet` or vanilla power comps.
- 2026-04-26: M2 controller ticking remains orchestration only. Reactor operational status is a temporary boolean based on profile reactor generation until later host-status checks are added.
- 2026-04-26: M2 compile verification passed with `dotnet build`; no M3 grid export comp, M4 launch change, or M5 cargo change was implemented.
- 2026-04-26: Post-M2 correction keeps `StoredEnergyWd` discharge behavior unchanged for now, but records a required flight-energy reserve threshold before internal bus demand may drain the flight battery.
- 2026-04-26: Post-M2 correction fixes Cargo View mass display to gross shuttle load while explicitly leaving backend load validation cargo-only.
- 2026-04-26: Post-M2 correction records that cargo region visualization must later stop relying on first-allowed filter mapping.
- 2026-04-26: M3 adds `CompModularShuttlePowerPlant` as a RimWorld grid adapter. It does not calculate module contribution, store shuttle charge, inspect `PowerNet`, or use `CompRefuelable`.
- 2026-04-26: M3 moves reactor operational host probing from the M2 temporary profile check into `PowerPlantBridge`, keeping `PowerSystem` free of host comp dependencies.
- 2026-04-26: M3.5 exposes reactor power values through `ShuttleControlReadModel`, with UI reading only profile/runtime projections and not querying `CompPowerPlant` or `PowerNet`.
- 2026-04-26: M3.5 keeps energy allocation formulas inside `PowerSystem`; the control dialog only formats read-model values and displays an offline/unmet-demand warning.
- 2026-04-26: M4 makes `ShuttleWorldTargetingService` the launch UI entry. It uses `Find.WorldTargeter.BeginTargeting` directly and does not call `CompLaunchable` targeting helpers.
- 2026-04-26: M4 makes `ElectricShuttleLaunchService` the launch executor. It validates against a fresh quote and spends only `ShuttleRuntimeState.Power.StoredEnergyWd` through `PowerSystem.TryConsumeEnergy`.
- 2026-04-26: M4 stops `LaunchBridge` from filling hidden `CompRefuelable` fuel. Any remaining vanilla launch/refuel comps are compatibility artifacts for later M6 cleanup, not launch truth.
- 2026-04-26: M4 centralizes temporary `CompTransporter` launch transfer and queued-load checks in `ShuttleLaunchCargoAdapter`; M5 will replace this with the formal cargo backend boundary.
- 2026-04-26: Post-M4 review records that battery-provided payload capacity must account for mass-sensitive range. The current direct use of battery energy storage as mass capacity is a temporary simplification and should be replaced by a derived load/range envelope.
- 2026-04-26: M5 replaces `TransporterBridge`, `ShuttleHostCommandAdapter`, and `ShuttleLaunchCargoAdapter` with `IShuttleCargoBackend` plus `VanillaTransporterCargoBackend`, keeping vanilla transporter state as backend truth without exposing the vanilla ITab as a player entry.
- 2026-04-26: M5 keeps `Dialog_ShuttleLoadCargo`'s direct transporter list as temporary read-only UI debt because vanilla `TransferableOneWay` construction still needs transporter handles; all cargo mutations continue through commands/backend.
- 2026-04-26: M5 records cargo-region assignment visualization as future backend/UI work instead of storing cargo assignment truth in UI state, `ShuttleProfile`, or `ShuttleRuntimeState`.
- 2026-04-26: M6 deletes `LaunchBridge` because it had no remaining authoritative responsibility after electric launch and cargo cutover. Profile reconciliation now syncs cargo backend only; launch is exclusively `ElectricShuttleLaunchService`.
- 2026-04-26: M6 removes `CompProperties_Refuelable` from `CT_ModularShuttleHost`. Shuttle energy remains `ShuttleRuntimeState.Power.StoredEnergyWd`; no refuelable comp is allowed to represent drive charge.
- 2026-04-26: M6 temporarily kept vanilla `CompProperties_Shuttle`/`CompProperties_Launchable` as backend compatibility for current skyfaller/arrival plumbing. M7 and post-M7 cleanup later made controller arrival primary, removed active launchable attachment, and wrapped active shuttle/transporter props.
- 2026-04-26: M7 makes `IShuttleSkyfallerFactory` the shuttle-owned skyfaller creation seam. Skyfaller creation is separate from launch validation, launch energy spending, and cargo backend internals.
- 2026-04-26: M7 keeps `GenSpawn.Spawn()` in `ElectricShuttleLaunchService` so the launch service still owns high-level launch orchestration after validation and `StoredEnergyWd` spending.
- 2026-04-26: M7 routes incoming arrival to `CompModularShuttleCore.NotifyArrived()` / `ShuttleController.NotifyArrived()` first, updating durable `runtimeState.Launch.LastArrivalTick`. Vanilla `CompLaunchable.Notify_Arrived()` remains fallback-only compatibility.
- 2026-04-26: Post-M7 conservative pass solves functional items 3-5 before manual verification: reserve-protected internal discharge, load/range-derived gross mass capacity, and stable allowed-region cargo row display.
- 2026-04-26: Items 1, 2, 6, and 7 are intentionally preserved as documented follow-ups until functional verification is complete: vanilla gizmo quarantine, removing the arrival fallback, `Dialog_ShuttleLoadCargo` read-side transporter cleanup, and assembly mutation validation.
- 2026-04-26: Post-M7 assembly UI slot-selection filter keeps the command/mutation layer authoritative, but prevents obvious failed install attempts by only showing compatible segment/module defs in the selected slot menu.
- 2026-04-26: Def XML tuning fills current runtime-supported module power fields without adding automatic segment/module installation. Default layout entries remain player-facing install hints/topology, not automatic gameplay mutations.
- 2026-04-27: Reactor and battery module defs were split into `Defs/Power` and expanded into
  three reactor tiers plus three battery tiers. The old single reactor/battery module identities
  were removed during development; profile aggregation still uses the same static def fields.
- 2026-04-26: The first vanilla gizmo quarantine was implemented after in-game logs showed `CompTransporter.CompGetGizmosExtra()` breaking the selected-object gizmo grid. It temporarily exposed only shuttle-owned Rename/Open commands until comp-level quarantine could restore base building gizmos.
- 2026-04-26: `CompProperties_Launchable` is removed from the active shuttle host after in-game logs showed vanilla launchable inspect text still expects refuelable fuel. The electric launch path and M7 skyfaller seam are now the active launch/arrival path; `CompLaunchable.Notify_Arrived()` is only an optional downstream compatibility fallback.
- 2026-04-26: Range tuning raises reactor generation/export and battery storage/charge/discharge to `80000` for functional verification. `PowerSystem.ApplyProfile()` now waits for positive storage capacity before consuming the initial charge hook.
- 2026-04-26: Cargo region filters are treated as durable assembly configuration. The cargo filter dialog now auto-submits on close, and update commands detach-copy the `ThingFilter` crossing the UI/command boundary.
- 2026-04-26: M4 launch execution now treats energy spend and cooldown writes as transactional runtime changes. Predictable transfer inputs are prepared first; post-spend factory/spawn failures refund stored energy and restore launch timing.
- 2026-04-26: UI entry quarantine moves from building-wide `base.GetGizmos()` suppression to comp-level wrappers. `CompModularShuttle` and `CompModularTransporter` remain vanilla-type backends while hiding vanilla shuttle/transporter player entries.
- 2026-04-26: M5 Load Cargo read-side debt is closed by making `VanillaTransporterCargoBackend` build the load-dialog read model and vanilla transferables. The UI keeps selection state and submits commands, but it no longer holds `CompTransporter` handles or reads `innerContainer`/`leftToLoad`.
- 2026-04-26: Cargo backend capacity reads move from `MassProfile.RemainingMassCapacity` to `CargoProfile.CargoMassCapacityKg`. `MassProfile` remains useful for gross launch-envelope display, not cargo backend truth.
- 2026-04-26: Reactor grid export requires the shuttle power-plant comp to participate in vanilla PowerNet transmission. `CompProperties_ModularShuttlePowerPlant` now defaults `transmitsPower` to true, and the active host def states it explicitly.
- 2026-04-26: Launch cargo transfer is transactional at the cargo backend boundary. Side-effect-free planning happens before energy spend; real `innerContainer` transfer happens only after stored-energy payment, and post-spend failures roll cargo back through the backend.
- 2026-04-26: M4 world targeting hover/label quote generation must use pure read profile data. Confirmation remains the only launch path that reconciles profile into host comps before validation/execution.
- 2026-04-26: M7 skyfaller classes stay animation/handoff-only and must tolerate missing or despawned shuttle contents. Launch-time temporary `CurrentMap` changes must be restored after spawn attempts.
- 2026-04-26: Command execution is now split by subsystem handlers. `ShuttleController` keeps the authoritative command boundary and state ownership, while assembly/cargo/launch handlers own command-specific orchestration.
- 2026-04-27: Save/load hardening fixes assembly def lookup by preserving installed module and segment def names under the existing `moduleDef` / `segmentDef` save labels, then resolving them through `DefDatabase<ShuttleModuleBaseDef>` / `DefDatabase<ShuttleSegmentBaseDef>`. This avoids the broad `Verse.Def` lookup path, keeps fallback def-name fields in place, and leaves `ShuttleProfile` non-persistent.
- 2026-04-28: Module enable-state hardening belongs to the completed M2 profile/internal-power semantics. Installed disabled modules still count structural mass, but no longer contribute idle demand, profile capabilities, profile contributors, or active module runtime actions.
- 2026-04-28: Cargo capacity estimation must use the same effective `FlightProfile` formula inputs as launch quotes: adjusted range cap, adjusted tile energy, and adjusted kg-tile energy. Invalid zero mass-cost denominators fail closed with a profile warning instead of converting Wd into kg.
- 2026-04-28: Runtime/profile sync on the shuttle tick path is gated by profile revision plus `RuntimeSync` / `ExternalSync` dirty flags. Continuous power simulation, module runtime tick dispatch, and grid-output application still run every tick, while profile-to-runtime reconciliation and vanilla cargo-host application skip already-current work.
- 2026-04-28: Module runtime tick dispatch now checks each registered runtime system's tick interval before walking installed modules. Due systems still visit the same enabled modules and use the same applicability, state lookup, context, and error-handling path.
- 2026-04-28: Assembly command cargo gating now blocks loaded/queued cargo only for segment changes and cargo-sensitive module changes. Non-cargo module install/replace/remove remains available while cargo is aboard, and cargo truth stays in the backend with launch validation still enforcing final capacity/energy rules.
- 2026-04-28: M2 power/profile numeric hardening rejects non-finite Def float inputs, sanitizes persisted power runtime floats after load, and clamps non-finite values inside `PowerSystem` helper math without changing normal finite gameplay formulas or save keys.
- 2026-04-28: Post-gate weapon-bay topology adds explicit `weapon` segment and `shield`/`weapon` module type IDs, one non-required weapon segment slot for newly created shuttles, a four-slot Weapon Bay segment, and placeholder shield/weapon modules for UI install testing only. No shield runtime, weapon firing, targeting, damage interception, projectile logic, Harmony patches, save fields, or Scribe key changes are added.
- 2026-04-28: Static weapon module Def support adds `ShuttleWeaponModuleDef` / `ShuttleWeaponRole` and XML-authored weapon-module tuning only. CIWS and rocket launcher sample modules are install-compatible with weapon slots, while shooting behavior, gun Thing persistence, launch behavior, UI commands, AssemblyState persistence, and ShuttleProfile persistence remain out of scope.
- 2026-04-28: Weapon module power tuning uses `firingPowerDrawWatts` as transient internal demand instead of one-shot stored-energy cost. Module runtime demand collection runs before `PowerSystem.Tick`, which combines idle profile demand with runtime transient demand and drains storage only through the normal watts-per-tick bus math. No weapon targeting, projectile firing, launch behavior, or ShuttleProfile persistence was added.
- 2026-04-28: Weapon warmup, active burst power state, cooldown, hold-fire state, and target/gun references remain weapon-runtime implementation details. Warmup and bursting may report transient firing demand inside `ShuttleWeaponRuntimeSystem`; cooldown, scanning, idle, hold fire, and no-target states do not report active firing demand by default and are not exposed through Profile, launch requests, UI read models, command ports, or inspect strings.
- 2026-04-28: WeaponProfile now derives static installed weapon capability from enabled weapon modules through `WeaponProfileContributor`. It reports module/mount counts, point-defense and rocket capacity, targeting flags, ammo capacity, standby draw, and theoretical max active firing draw without adding firing draw to `PowerProfile.InternalIdleDemandWatts`, touching runtime firing behavior, or persisting profile data.
- 2026-04-28: Static shuttle weapon Def content is split into dedicated weapon/projectile XML files. The 6mm point-defense, 30mm close-in weapon, and 70mm rocket launcher modules reference internal gun/projectile ThingDefs only; no turret building inheritance, firing runtime, ammo runtime, targeting UI, launch behavior, cargo behavior, one-shot firing-energy field, or `CompRefuelable` weapon power path was added. Existing `ShuttleWeaponRole` numeric values remain stable; `CloseInWeapon` was appended and rocket modules continue to use the existing `Rocket` role name.
- 2026-04-28: Cargo segment topology expands the default `CT_Shuttle_CargoSegment` from three optional module slots to five optional module slots. This is Def-only topology for newly materialized cargo segments; it does not change cargo truth, launch formulas, save keys, profile persistence, runtime cargo state, or module compatibility rules.
- 2026-04-28: Weapon runtime R1/R2 materializes per-module internal gun Things from `ShuttleWeaponModuleDef.weaponDef`, persists them in module-owned runtime state, binds vanilla verbs to the shuttle host after load/reconcile/tick, and reports transient active firing demand only from private warmup/active/bursting state. It still does not scan targets, call `TryStartCastOn`, consume one-shot stored energy, use `CompRefuelable`, expose weapon cycle state to UI/Profile/launch, or change launch/cargo behavior.
- 2026-04-28: Weapon runtime R3 adds the first private firing state machine. Enabled weapon modules tick their internal gun verbs, scan hostile spawned pawns at the module scan interval, enter private warmup, call the bound vanilla verb through `TryStartCastOn`, set private burst cooldown on completion, and keep transient firing demand tied to warmup/bursting/active-power ticks. It still does not add UI controls, forced-target commands, ammo/reload runtime, rocket muzzle offsets, one-shot energy consumption, `CompRefuelable`, public weapon active-state properties, launch behavior changes, or cargo behavior changes.
- 2026-04-28: Weapon runtime R4 adds runtime-only player controls for installed weapon modules. Forced target, clear target, and hold-fire commands route through the command boundary and mutate only `ShuttleWeaponRuntimeState`; the Weapon Bay UI reads detached control models and does not receive weapon runtime state, verbs, current targets, warmup/cooldown/firing state, or the concrete controller. Launch, cargo, ammo, rocket muzzle offsets, one-shot energy, and `CompRefuelable` remain unchanged.
- 2026-04-28: Weapon runtime R5 adds a shuttle-specific rocket verb for the 70mm launcher. The verb only offsets projectile launch origin and alternates left/right muzzle sources; targeting, power demand, hold fire, cooldown, ammo, UI, launch, cargo, and persisted state remain owned by the existing weapon runtime boundaries.
- 2026-04-29: Cargo Logistics groundwork adds a support/cargo-installable logistics module, a non-persistent `CargoLogisticsProfile`, and an internal cargo resource broker seam for future module runtime systems. Cargo item truth remains in the cargo backend, modules do not receive cargo containers or UI access, the broker is unavailable without an enabled logistics profile and powered internal bus, and no workbench/life-support behavior, launch behavior, save keys, cargo UI, or profile persistence changes are introduced.
- 2026-04-29: Refactor-only profile build cleanup extracts the build accumulator, contribution sink, and issue sink from `ShuttleProfileBuilder` into internal Profile helper classes. Profile traversal, formulas, contributor dispatch order, issue generation, non-persistence, Def tolerance, launch behavior, cargo behavior, UI command boundaries, and save keys are unchanged.
- 2026-04-29: Profile contribution sink hardening adds centralized defensive caps and finite/non-negative/positive guards around contributor-supplied profile values. Legal contributor inputs keep the same arithmetic and order; NaN, Infinity, negative, and extreme values are ignored or clamped with profile warning issues instead of contaminating derived profile snapshots.
- 2026-04-29: Follow-up profile numeric hardening routes universal installed-module structural mass and enabled-module idle power through the same guarded contribution sink. Legal module defs still contribute the same mass and idle demand; corrupted non-finite, negative, or extreme module def values now produce profile warning issues instead of poisoning mass/power sections.
- 2026-04-29: Launch module prevalidation is separated from launch-success mutation by adding a validation-only module launch context and read-only runtime-state adapter. `PreLaunchValidate` receives only detached launch identity and type-level state facts, while launch success callbacks still receive the existing mutable launch context for post-transaction runtime updates. Launch validator ordering, commit/rollback semantics, save keys, profile persistence rules, and built-in runtime behavior are unchanged.
- 2026-04-29: Refactor-only controller read-model cleanup extracts detached power and Weapon Bay read-model construction from `ShuttleController` into internal Core builders. Controller public/internal entry points remain stable, `ExposeData` still persists only assembly/runtime truth, profile cache invalidation is unchanged, and the new builders only read assembly/profile/runtime/host state to produce snapshots.
- 2026-04-29: Refactor-only controller facade cleanup extracts confirmation-time launch input assembly into `ShuttleLaunchInputFactory` and profile runtime/external sync gates into stateless `ShuttleProfileSyncService`. Launch request fields, quote formula inputs, cargo handoff boundaries, dirty flag clearing, revision guards, save keys, and profile non-persistence remain unchanged.
- 2026-04-29: Refactor-only assembly readiness cleanup splits `ShuttleAssemblyReadinessValidator` into topology index construction, issue factory, topology/cardinality rules, segment rules, module-slot/module rules, and a read-only rule context. Rule invocation order, issue codes/messages/severities/references, Def slot tolerance diagnostics, launch gating inputs, save keys, profile non-persistence, and assembly mutation boundaries remain unchanged.
- 2026-04-29: Refactor-only module runtime coordinator cleanup turns `ShuttleModuleRuntimeCoordinator` into a facade over lifecycle/tick dispatch, transient power-demand collection, launch validation/success callbacks, weapon command handling, and shared dispatch support. Module iteration order, system iteration order, missing-state creation rules, power-demand timing, launch fail-closed behavior, weapon control mutations, save keys, and runtime state ownership remain unchanged.
- 2026-04-29: Refactor-only profile builder cleanup turns `ShuttleProfileBuilder` into a thin pipeline over a build context, segment traversal runner, module contributor runner, profile issue factory, and finalizer. Readiness issue ordering, segment/module traversal order, contributor dispatch order, accumulator field writes, floating-point calculation order, cockpit-required insertion, profile non-persistence, and Def tolerance semantics remain unchanged.
- 2026-04-29: Refactor-only shuttle control UI cleanup extracts the power summary, profile issue footer, segment/module slot presenters, and Weapon Bay page from `Dialog_ShuttleControl` into internal UI components. Read models, command executor calls, shield command port calls, button labels, enabled-state checks, install filtering, cargo/launch commands, profile non-persistence, and assembly/runtime mutation boundaries remain unchanged.
- 2026-04-29: Habitat naming cleanup renames the module Def class, module enum value, canonical module type ID, XML Def names, installable slot/type lists, and localization keys to Habitat terminology only. No profile section, runtime system, pawn job logic, Harmony patch, save migration, legacy alias, or Backup reference-file change is added.
- 2026-04-28: Shield runtime setting phase adds a backend-agnostic common shield settings layer: `ShuttleShieldModuleDef` carries only shared radius-control tuning, `ShuttleShieldRuntimeState` stores only `selectedRadius`, and the radius command accepts any installed `ShuttleShieldModuleDef` with `supportsRadiusControl`. The command writes module-owned runtime state, clamps to common shield tuning, and does not mark profile/runtime/external sync dirty. Projectile interception, host comp sync, UI, Harmony patches, shield HP storage, cooldown storage, and controller dependencies remain out of scope.
- 2026-04-28: Shield Phase 3 adds the vanilla projectile-interceptor backend through a statically declared `CompModularShuttleProjectileInterceptor` on the shuttle host. The comp clones `CompProperties_ProjectileInterceptor` during `Initialize()` and mutates only the instance-local clone from a narrow `IShuttleProjectileInterceptorShieldPort`. The common radius command remains backend-agnostic, `ShuttleShieldRuntimeState` still stores only `selectedRadius`, current shield HP/cooldown/stun data remain owned by the vanilla interceptor comp, and recharge consumes `ShuttleRuntimeState.Power.StoredEnergyWd` through the internal stored-energy sink. No Harmony projectile patches, map-wide projectile scans, or `ShuttleProfile` shield runtime fields are added.
- 2026-04-28: Shield Phase 4 adds a Weapon Bay page to the shuttle-owned control UI. The page reads immutable shield/weapon-slot read models through narrow UI ports and changes radius only through `SetShuttleShieldRadiusCommand`; it does not mutate `ShuttleShieldRuntimeState`, the projectile interceptor comp, `ShuttleProfile`, or assembly state directly.
- 2026-04-28: Shield Phase 6 polishes presentation and diagnostics only. Weapon Bay shield UI strings and tooltips now use English keyed translations, the interceptor comp exposes a compact inspect line, dev-mode shield sync/recharge/interception diagnostics are rate-limited, and defensive warnings check for missing or shared projectile-interceptor props. No projectile interception behavior, balance tuning, save keys, Harmony patches, or state ownership rules change.

## Outcome / Handoff

Current state:
- Shuttle Control V2 Medical admission supports real SelfEnter for candidates exposed by the read model. The V2 dialog calls `AdmitPatientSelfCommand`, which revalidates through the Medical Bay service and orders the existing self-entry job; surgery, repair, and medicine policy controls remain deferred.
- Shuttle Control V2 Medical admission now also supports real NeedsCarry for candidates exposed by the read model. The V2 dialog opens a carrier menu, then routes through `CarryPatientToMedicalBayCommand`; the service revalidates and orders the existing carry-to-medical-bay job. Surgery, repair, and automatic carrier selection remain deferred.
- Shuttle Control V2 Medical treatment now supports a first-pass human patient "Prioritize" flow. The page opens a doctor menu, then routes the selected doctor and tend mode through `TreatMedicalBayPatientCommand`; surgery, treatment strategy toggles, animal treatment, mech repair, and automatic doctor selection remain deferred.
- Shuttle Control V2 all-page consistency polish keeps the six page headers on the same callback behavior while fixing misleading generic header tooltips. Load cargo, queued load, page switch, and launch now describe their actual flows and command-boundary limits on every V2 page.
- Shuttle Control V2 CrewPage now has a Habitat recreation config entry. The V2 dialog shows configurable Habitat joy kinds from the existing read model, supports local checkbox edits, Save/Reset/Close, and auto-saves dirty changes on close through `SetHabitatJoyKindsCommand`. The old `Dialog_ShuttleHabitatJoyConfig` remains untouched.
- Shuttle Control V2 Processing selected-recipe UI now clearly warns that setting the auto-worktable current recipe may keep production running. Production count, stock target, repeat policy, and auto-clear behavior remain future work and are not implied by the current buttons.
- Shuttle Control V2 Processing now reuses existing V1 auto-worktable commands to set or clear the current selected recipe from the Processing page. The page labels this as current-recipe control rather than BillStack editing, and future Bill controls remain not-wired placeholders.
- Shuttle Control V2 Crew/Medical now reuses existing V1 removal commands for cargo-loaded crew unload, Habitat all-occupant eject, selected Medical Bay patient eject, and all-patient eject; non-migrated treatment/admission/repair controls remain placeholders.
- Shuttle Control V2 Defense now reuses existing V1 shield/weapon command boundaries for the migrated low-risk controls, while non-migrated dormant/fire-control buttons remain placeholders.
- Cargo bay config V2 now saves dirty filter/auto-transfer changes when the dialog closes and skips command execution when the working copy is unchanged.
- M0 is complete.
- Post-M0 planning refinement is complete.
- `AGENTS.md` points future work at this plan.
- The reactor power addendum is captured before code implementation begins.
- UI entry quarantine rules now mark vanilla Load/Launch/Fuel/autoload/Enter Shuttle/transporter ITab entries as temporary compatibility artifacts until their replacement milestones finish.
- M3.5 and M7 clarify the UI read-model and skyfaller seams without changing the M0-M6 mainline.
- Starting discoveries are recorded so the next milestone can modify the right seams deliberately.
- This refinement made no gameplay code or Defs data changes.
- M1 runtime skeleton is implemented. `StoredEnergyWd` and related power diagnostics now have a durable runtime bucket, and launch timing has a durable launch bucket.
- M1 intentionally does not compute power, export to the grid, spend launch energy, or alter cargo.
- Build verification for M1 passed.
- M2 internal power calculation is implemented. Static reactor/battery/module demand values flow into `PowerProfile`, and `PowerSystem.Tick()` updates `StoredEnergyWd`, `InternalBusPowered`, battery charge/discharge telemetry, unmet demand, and pending grid-export watts.
- M2 intentionally does not implement `CompModularShuttlePowerPlant`, direct `PowerNet` access, launch energy spending, or cargo behavior changes.
- Build verification for M2 passed.
- Post-M2 correction fixed Cargo View mass visualization to use gross mass and documented two follow-ups: flight-energy reserve before internal discharge, and cargo-region visualization based on backend assignment/filter intent.
- M3 reactor grid export bridge is implemented. Runtime surplus power now flows from `PowerSystem` to `ShuttleRuntimeState.Power.LastGridExportWatts`, then through `PowerPlantBridge` into `CompModularShuttlePowerPlant.PowerOutput`.
- M3 keeps reactor/module math inside `PowerSystem` and profile building; the new power-plant comp only adapts runtime output to vanilla power-grid mechanics.
- Build verification for M3 passed. Manual in-game grid/flickable/breakdown verification is still pending.
- M3.5 reactor power UI read model is implemented. The shuttle control header now shows stored charge/capacity, reactor output, internal draw, battery charge/discharge, export watts, and bus online/offline state.
- M3.5 keeps UI passive: static values come from `PowerProfile`, live values come from `ShuttlePowerRuntimeSnapshot`, and no launch/cargo behavior changed.
- Build verification for M3.5 passed. Manual in-game UI verification is still pending.
- M4 electric launch command path is implemented. Launch button enters shuttle-owned world targeting, target confirmation recalculates a fresh flight-energy quote, validation blocks queued cargo/overrange/insufficient charge/cooldown/roof cases, and successful launch spends `StoredEnergyWd`.
- M4 no longer fills hidden refuelable fuel through `LaunchBridge` and no active-source launch path calls vanilla `CompLaunchable` gizmo/targeting/launch/fuel APIs.
- M4 successful launch writes durable runtime launch cooldown fields and creates the existing modular leaving skyfaller with `ActiveTransporterInfo.SetShuttle(host)`.
- Build and active-source grep verification for M4 passed. Manual in-game launch verification is still pending.
- Post-M4 comment/planning refinement added readability comments and recorded the load-sensitive range follow-up. The post-M7 conservative pass now implements a first functional load/range-derived mass capacity.
- M5 cargo UI entry cutover is implemented. Cargo snapshots, load queue writes, clear/cancel/unload commands, launch mass checks, queued-load checks, launch transporter resolution, and launch cargo transfer now route through `IShuttleCargoBackend`.
- `CT_ModularShuttleHost` no longer exposes `ITab_ContentsTransporter`; cargo entry remains through shuttle-owned Cargo View, Crew Bay, Queue, and Load Cargo windows.
- `CompTransporter.innerContainer` and `CompTransporter.leftToLoad` remain the temporary cargo backend truth, not a player-facing UI entry and not duplicated into profile/runtime state.
- M5 build and static grep verification passed. Manual in-game cargo UI/job/unload/launch-rejection checks are still pending.
- Remaining M5 handoff debt: load-dialog direct transporter reads are closed. Cargo-region visualization no longer uses first-allowed mapping; it now uses stable allowed-region display assignment until a native cargo backend can store explicit region intent.
- M6 def cleanup is implemented. `LaunchBridge` is gone, controller profile reconciliation no longer touches launch/fuel compatibility code, and `CT_ModularShuttleHost` no longer attaches `CompProperties_Refuelable`.
- M6 keeps `CompModularShuttlePowerPlant` for reactor grid export and keeps a `CompTransporter`-derived backend as the temporary cargo backend.
- M6 originally kept vanilla `CompProperties_Shuttle`/`CompProperties_Launchable` as compatibility for the current skyfaller/arrival handoff; the post-M7 inspect hotfix removes `CompProperties_Launchable` from active defs because M7 made controller arrival notification primary and vanilla launchable still expects refuelable fuel.
- M6 build and active-source/Defs grep verification passed. Manual in-game cargo, launch, save/load, and reactor-grid checks remain pending after removing the refuelable def.
- M7 skyfaller seam is implemented. `ShuttleLaunchPayload`, `IShuttleSkyfallerFactory`, and `DefaultShuttleSkyfallerFactory` now own leaving skyfaller creation metadata while staying free of energy, mass, target, grid, and UI logic.
- M7 moved skyfaller creation out of `VanillaTransporterCargoBackend`; the backend now only prepares `ActiveTransporter` handoffs and spawn cells.
- M7 arrival notification now reaches `ShuttleController.NotifyArrived()` through `CompModularShuttleCore.NotifyArrived()`, updating `runtimeState.Launch.LastArrivalTick`.
- M7 keeps `CompLaunchable.Notify_Arrived()` as optional fallback-only compatibility if a downstream def reattaches vanilla launchable; active defs no longer attach it.
- M7 build and static grep verification passed. Manual in-game checks for leaving/incoming skyfallers and runtime arrival tick are still pending.
- Post-M7 conservative functional prep solved items 3-5: internal idle demand no longer drains below flight reserve, gross mass capacity is derived from the flight load/range envelope, and cargo rows distribute across allowed visual regions.
- Deferred items 6 and 7 are preserved as documented follow-ups before code changes: `Dialog_ShuttleLoadCargo` read-side transporter cleanup and assembly mutation validation. The active host no longer attaches vanilla launchable, though the source fallback remains optional for downstream compatibility.
- Post-M7 assembly UI slot-selection filtering is implemented. Segment/module install menus now hide incompatible defs while backend mutation validation remains unchanged.
- Post-M7 Def XML tuning is implemented. Module defs now provide practical internal demand, reactor output/export, and battery charge/discharge/storage values; other shuttle XML files were checked for required current references.
- Post-M7 vanilla gizmo quarantine is implemented at the comp layer. Selecting the shuttle should no longer enter vanilla `CompTransporter` gizmo generation before the shuttle-owned `Open Shuttle` command is shown, while base building gizmos are visible again.
- Post-M7 launchable inspect quarantine is implemented. Selecting the shuttle should no longer enter vanilla launchable inspect text that reads missing refuelable fuel.
- Post-M7 range and charging tuning is implemented. Installed batteries now provide a much larger stored-energy envelope, high-output reactors can charge them quickly, and first real storage capacity is no longer skipped by zero-capacity pre-install ticks.
- Post-M7 cargo filter persistence hotfix is implemented. Cargo region filter choices are submitted through commands when the filter window closes and should be visible when reopening the same region.
- M4 launch transaction safety hotfix is implemented. Failed launch transfer preparation should not deduct energy, and post-spend factory/spawn failures roll back stored charge plus launch/cooldown runtime fields.
- Post-M7 UI entry quarantine comp cutover is implemented. Active defs now use modular shuttle/transporter comp properties, so vanilla Load/Autoload/Enter Shuttle/transporter inspect entries are hidden by the comp that owns them instead of by suppressing all base building gizmos.
- M5 Load Cargo read-side debt cleanup is implemented. The Load Cargo dialog now reads through a shuttle-owned load cargo read model/port, while `VanillaTransporterCargoBackend` remains the temporary owner of vanilla transporter internals and job-entry APIs.
- Cargo capacity profile semantics cleanup is implemented. Transporter `massCapacityOverride` now follows `CargoProfile.CargoMassCapacityKg`, and UI text distinguishes cargo capacity from the gross launch mass envelope.
- Reactor grid export wiring hotfix is implemented. The shuttle power-plant comp is now a vanilla power transmitter while still taking its output only from `ShuttleRuntimeState.Power.LastGridExportWatts`.
- M4/M5 launch cargo handoff transaction safety is implemented. Launch cargo handoff planning is side-effect-free before payment, cargo commit happens after `StoredEnergyWd` is consumed, and commit/factory/spawn failures restore stored charge, cooldown, committed cargo, and partial spawned leaving skyfallers where possible.
- M4 world targeting quote pure-read hotfix is implemented. Hover/label range and energy quotes no longer reconcile profile into host comps, while confirmation-time launch still performs the full rebuild/reconcile/validation path.
- M7 skyfaller null/despawn safety hotfix is implemented. Leaving/incoming skyfallers tolerate missing shuttle contents better, incoming arrival still prioritizes controller notification, and launch spawn restores `Current.Game.CurrentMap` after success or failure.
- Post-M7 command subsystem handler refactor is implemented. `ShuttleController.Execute()` is thin again, and new assembly/cargo/launch command handlers are the extension point for future module subsystem commands.
- Post-M7 build/source synchronization is implemented. The active project now outputs `CeleTech_Shuttle.dll`, compiles every active `.cs` file, and keeps stale vanilla bridge files only in backup/reference material.
- PR8A contributor interfaces and registry skeleton is implemented. It adds side-effect-free profile contribution contracts and an explicit registry, but does not hook contributors into profile building or change gameplay behavior.
- PR8B built-in profile contributors are implemented. Existing module profile contributions now route through built-in contributor classes and a private builder sink while preserving the current typed profile outputs.
- PR8C DefModExtension contributor binding is implemented. Module defs may now opt into registered profile contributors by key, while existing defs without the extension continue through built-in module-type contributors.
- Save/load def restoration hotfix is implemented. Existing saves keep the same assembly labels and should resolve installed shuttle segment/module defs again when the active mod XML is loaded.
- Module enable-state hardening is implemented. The existing persisted `ShuttleModule.isEnabled` field now affects derived profile output and active module runtime dispatch without adding new persisted data.
- Cargo capacity formula alignment is implemented. `CargoProfile.CargoMassCapacityKg`, transporter mass override, targeting quotes, and final launch validation now use a capacity derived from the same effective flight profile values.
- Power/profile finite-value hardening is implemented. Def ConfigErrors now flag NaN/Infinity shuttle numeric inputs, power runtime save floats are sanitized on post-load, and `PowerSystem` helper math collapses non-finite values to conservative finite outputs without adding or renaming save keys.
- Weapon Bay topology is implemented as a post-gate assembly/Def expansion. Existing saves are not migrated to add the new weapon slot; newly created shuttles get the extra empty slot through the default layout only.
- Launch cleanup P0 hardening is implemented. Prepared leaving skyfaller cleanup now checks recursively for recoverable held Things/Pawns before `DestroyMode.Vanish`, attempts recovery to source holders, the shuttle emergency recovery owner, or the launch map, and returns a fatal launch failure when the skyfaller cannot be emptied. Source-transporter final cleanup also refuses Vanish if its `CompTransporter` holder is unexpectedly non-empty.
- Launch cargo rollback/finalize P0 hardening is implemented. Commit-failure rollback now receives the launch map instead of `null`, shuttle-host rollback checks that a valid respawn path exists before removing the host from `ActiveTransporterInfo`, rollback/drop fallbacks verify containers are empty afterward, and launch success is blocked if cargo finalize finds a non-empty source transporter.

Next step:
- Run manual in-game verification for the completed electric cutover with the conservative functional fixes in place, including base building gizmos, shuttle-owned Open Shuttle, Load Cargo listing/starting jobs, Cargo View/Queue/Crew Bay, reactor export, and electric launch.

## Follow-up - Launch Cargo Rollback/Finalize P1 Closeout

Progress:
- 2026-05-03: Added ShuttleHeldThingScanner as the shared recursive held-thing scanner for prepared skyfaller cleanup and launch cargo finalize safety checks.
- 2026-05-03: LaunchCargoTransaction now routes every TryAddRangeOrTransfer through a postcondition wrapper and records failure/debug when the source owner is not emptied.
- 2026-05-03: Commit-time rollback now clears handoffs after non-fatal rollback so the launch service does not double-rollback the same committed cargo.
- 2026-05-03: Finalize now recursively scans source transporter parents before DestroyMode.Vanish instead of only checking CompTransporter.GetDirectlyHeldThings.
- 2026-05-03: Added DevMode one-shot SetShuttle failure injection from the holder transfer comp gizmo to verify commit catch and rollback.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.
- 2026-05-03: rg over LaunchCargoTransaction shows TryAddRangeOrTransfer only inside TryAddRangeOrTransferAndVerifyEmptied.

Decision Log:
- 2026-05-03: This RimWorld/Verse TryAddRangeOrTransfer overload returns void, so rollback/finalize use an explicit postcondition bool wrapper instead of a direct API return value.
- 2026-05-03: The recursive scanner intentionally reports only contents held by root holders/containers and does not treat the scanned root thing itself as recoverable cargo.

Outcome:
- Launch cargo commit/rollback/finalize now fail closed on unresolved range-transfer leftovers, recursive held contents before Vanish, and injected SetShuttle post-commit exceptions.

## Follow-up - Shuttle Control MainPage V2 Preview

Progress:
- 2026-05-03: Added a read-only Shuttle Control V2 preview window and MainPage skeleton beside the existing Dialog_ShuttleControl.
- 2026-05-03: Added a temporary building gizmo labelled [Preview] Shuttle MainPage V2 that opens the V2 window through CompModularShuttleCore.OpenControlUIV2().
- 2026-05-03: V2 uses existing control/cargo/weapon read ports only. Buttons are visual-only and show a not-wired message.
- 2026-05-03: Refined V2 status cards to show paired power, cargo mass, and battery values from read models instead of grid-export or stack-count placeholders.
- 2026-05-03: Split segment-card selection from visual-only action buttons, added adaptive slot-dot overflow labels, and added connector nodes around the shuttle visualization.
- 2026-05-03: Kept the right-top module overview global while preserving the right-bottom selected-segment-only module slot rule.
- 2026-05-03: Added friendlier segment/module labels, center-panel legend, selected-node emphasis, issue severity badges, and dynamic header/status-row density handling.
- 2026-05-03: Added launch cooldown/readiness fields and module type/enabled fields to the read model and assembly snapshot path for MainPage V2.
- 2026-05-03: Bound MainPage V2 launch progress and module installed/disabled labels to read-model data instead of hardcoded placeholders.
- 2026-05-03: Added V2 hover tooltips, centralized visual-only action button handling, and future command-wiring comments without enabling commands.
- 2026-05-03: Documented the selected-segment-only invariant above the V2 selected module panel.
- 2026-05-03: Polished the rectangular V2 visual hierarchy with stronger panel borders, section headers, three-row header layout, metric chips, larger segment icons, centered visualization legend, and message time chips.
- 2026-05-03: Increased the right-top global module overview height while keeping the right-bottom selected-segment module panel constrained to selectedSegment.ModuleSlots.
- 2026-05-03: Completed a small rectangular visual-fix pass: outer panel borders now render as 2px lines, the selected-segment module header matches section-header alignment while keeping the blue current-segment label, the center visualization title is subtler, and message time chips have separators.
- 2026-05-03: Polished MainPage V2 spacing and compactness: major panel content now starts lower under section headers, the left/center titles read Segment Brief/Shuttle Overview, top status tiles and header action buttons share the same width, status tile values moved to tooltips, launch readiness and flight metrics are combined into one row, and center segment nodes now include segment attributes.
- 2026-05-03: Applied a final read-only visual polish pass: the V2 palette now uses cooler steel/slate tones with distinct left/right card tints, header action buttons use a muted amber technical color, the status band now shows Cooling Progress only with details in tooltip, and system message time chips show a compact year/season/day/hour value.
- 2026-05-03: Refined MainPage V2 top-row sizing and compact status presentation: the first header row is taller, top status/action tiles are wider, header buttons use horizontal icon+label layout, the cooling/status strip is shorter, metric chips keep compact labels with full-name tooltips, center segment nodes are narrower to avoid overlap, and time chips use centered steel-blue styling.
- 2026-05-03: Adjusted only the MainPage V2 top area: compact status-card progress bars now use nearly full card width, header buttons returned to vertical icon-over-label layout with larger icons/text, the shuttle title is drawn slightly larger, and the cooling/status strip moved lower to give the first row more breathing room.
- 2026-05-03: Tuned only the MainPage V2 first header row: the shuttle title was stepped back one visual size, the top status/action boxes are taller, header button icons and labels are centered vertically in an icon-over-label layout, and status progress bars now use a 3px side inset for maximum visible width.
- 2026-05-04: Added focused comments documenting module runtime boundaries and V2 read-only UI invariants, including AutoWorkTable staged/pending transaction ownership, refrigerated auto-transfer handoff ownership, runtime dispatch/power/launch callback boundaries, weapon runtime-only verb binding, and V2 missing-icon/layout/selected-segment rules.
- 2026-05-04: Added the first read-only Shuttle Control V2 Crew Page display pass. The V2 page switch now navigates between Main and Crew pages only inside the preview window, while gameplay command buttons remain placeholders. The Crew Page reuses the V2 header/status-card style, adds a cabin status band, separates Humans/Mechs/Animals/Entities into dedicated panels, keeps Animals and Entities split in the right column, and draws placeholder remove-from-shuttle buttons without command wiring.
- 2026-05-04: Replaced the direct Main/Crew toggle with a V2 FloatMenu page selector for Main, Crew, Defense, Medical, and Loading. Defense/Medical/Loading now render styled placeholder pages with no gameplay commands, and Crew Page cabin placeholders now show explicit zero-count charging bay and brig chips.
- 2026-05-04: Polished Crew Page display/data boundaries: member totals now explain they are currently read-source totals, charging bay and brig remain explicit placeholder states, remove buttons share the not-wired remove tooltip, Habitat/MedicalBay cards avoid guessing colonist/slave/prisoner identity, and card need bars were tightened for narrow panels.
- 2026-05-04: Polished Crew Page layout parity with MainPage: the header title now keeps a stable minimum title rect instead of being squeezed by the status/action tile strip, the bottom message panel uses the shared V2 message height/content offset, and human need bars were moved left and lengthened without wiring any commands.
- 2026-05-04: Unified V2 system-message content through a shared UI-only message model/builder/drawer. Dialog_ShuttleControlV2 now builds one message list from ShuttleControlReadModel.Issues and passes it to Main, Crew, and placeholder pages; Crew holder occupants without DisplayThing now render a consistent fallback portrait with explicit tooltip/TODO boundaries instead of any UI-layer pawn lookup.
- 2026-05-04: Added DevMode-only pawn eject diagnostics to the real unload/eject service boundaries: ordinary transporter unload, Habitat sleep/dining/joy eject, and MedicalBay patient eject. The diagnostics log pawn spawn/job/lord/holder context before and after drops without changing jobs, reservations, holders, or command behavior.
- 2026-05-04: Reproduced the ordinary CrewBay unload bug with diagnostics: unloaded pawns returned to the map and left the transporter innerContainer, but some still retained LordJob_LoadAndEnterTransporters with AllowSatisfyLongNeeds=false after unload.
- 2026-05-04: Added the minimal service-side fix in VanillaTransporterAdapter.UnloadLoadedCargoEntry: after a pawn unload succeeds and the transporter group has no pending leftToLoad entries, the adapter releases the completed vanilla loading lord for the transporter group and logs the post-cleanup pawn state in DevMode.
- 2026-05-04: Removed the temporary high-volume pawn eject diagnostics after the root cause was confirmed. The ordinary transporter unload lord cleanup fix remains in place without DevMode spam.
- 2026-05-04: Unified Shuttle Control V2 MainPage and CrewPage header title/layout drawing through a shared header drawer. MainPage now uses the same stable title reserve and tile/action layout as CrewPage, and both pages use the short visible "Output" status-card label.
- 2026-05-04: Exposed display-only Thing references through Habitat and MedicalBay read models so CrewPage can render held pawn appearances without UI-layer pawn lookup or holder traversal.
- 2026-05-04: Added the first read-only Shuttle Control V2 Cargo/Loading Page. Loading now uses ShuttleControlCargoPage instead of the placeholder, with cargo category chips, a 3-column cargo bay overview, refrigerated cargo cards, cargo logistics status, category item stats, and placeholder eject/config controls only.
- 2026-05-04: Polished Cargo/Loading Page V2 display boundaries: category labels now fall back to short names with full tooltips, long cargo/filter/stat labels are clipped with tooltips, bay cards cap their height and scroll their own item lists, and logistics connectivity rows now display as explicit pending placeholders rather than fixed fake connection results.
- 2026-05-04: Added the first read-only V2 cargo bay configuration window. Cargo bay Configure now opens Dialog_ShuttleCargoBayConfigV2 with copied bay summary data, current filter/cold-storage summaries, future disabled controls, and visual-only Apply/Reset actions.
- 2026-05-04: Polished the V2 cargo bay configuration preview. Titles now distinguish standard cargo bays from refrigerated bays, long title/row/filter values are clipped with full tooltips, future controls show an explicit preview-only notice, Apply/Reset use warning-style non-saving buttons, and cargo-page placeholder filter summaries are tinted as pending read-model data.
- 2026-05-04: Added the Shuttle Control V2 display-configuration Def layer. Page menu labels/order/enabled state, Crew kind/activity display styling, Cargo category labels/short labels/colors/order, and placeholder Medical severity display defs now read from XML with code fallbacks.
- 2026-05-04: Added the first read-only Shuttle Control V2 Medical Page. Medical now opens ShuttleControlMedicalPage instead of the placeholder, with the shared V2 header, a six-chip medical summary row, patient list, selected-patient medical overview, placeholder treatment actions, medical bay status, and shared system messages.
- 2026-05-04: Polished the Medical Page V2 read-only surface. Pending treatment now counts UntendedHediffCount with a NeedsTend fallback and tooltip/TODO for future treatment-item sources, medicine status follows the no-demand/enough/none/low/tight/enough priority, mech vitals explicitly show pending read-model values, and the status panel now explains placeholder power/offline/module boundaries.
- 2026-05-04: Applied a Medical Page V2 visual polish pass. The summary row now supports short labels with full tooltips, patient cards can show up to four compact vital rows, the selected-patient overview is shorter to leave more room for hediff/status details, and status rows clip long labels safely.
- 2026-05-04: Enhanced Medical Page V2 read-only data. Bay status now derives installed/enabled state from detached module-slot snapshots and power from the internal-bus read model, mech durability/damage/energy values are copied through the medical read model when available, and pending-treatment display now includes bleeding/infection/emergency fallbacks without creating a treatment queue.
- 2026-05-04: Completed a Shuttle Control V2 UI Def/XML landing pass. The default XML now contains valid page, crew kind, crew activity, cargo category, and medical severity defs, including Repairing and TreatmentPending activity entries, and page/crew/cargo/medical label lookups now use registry-level fallbacks.
- 2026-05-04: Added the first read-only Shuttle Control V2 Defense Page. Defense now opens ShuttleControlDefensePage instead of the placeholder, with a six-chip defense summary row, scrollable weapon brief cards, KunPeng shuttle weapon hotspots, shield status/range preview, selected-weapon control placeholders, and shared system messages.
- 2026-05-04: Polished the Defense Page V2 read-only display boundaries. Shield strength summary coloring now distinguishes missing, low, medium, and healthy shields; auto-loader and weapon-bay status tooltips explicitly call out pending precise/ammo read models; weapon cards explain pending damage and Def-sourced cooldowns; repeated approximate hotspots get small offsets until real mount coordinates exist.
- 2026-05-04: Completed a cross-page Shuttle Control V2 consistency pass. Main, Crew, Defense, Medical, and Cargo were checked for shared header usage, identical second-row geometry, shared system-message drawing, "Output" status-card labels, Def fallback usage, and read-only placeholder wording; tooltips/comments now more consistently say that unwired controls do not modify state and future writes require command/service boundaries.
- 2026-05-04: Started the Processing Page V2 read-only implementation. The page will use existing auto-worktable read ports where available, show BillStack/Recipe command surfaces as placeholders, and avoid UI writes to bills, recipes, filters, holders, jobs, runtime state, assembly, cargo, or launch.
- 2026-05-04: Added the first read-only Shuttle Control V2 Processing Page. The page switch now includes Processing/加工 from UI Defs, the page reads existing AutoWorkTable read-model data, shows workbench selection, selected/active recipe previews, available recipe cards, six processing metrics, placeholder Bill/Recipe buttons, and shared system messages without wiring gameplay writes.
- 2026-05-04: Polished Processing Page V2 semantics and data-gap visibility. Bill cards now more explicitly identify selected/active recipe rows as BillStack preview data, future kitchen/machining/drug/research types are labelled pending/placeholder, recipe availability rows explain the current read-model limits, and placeholder buttons point at future Bill command/service boundaries.
- 2026-05-04: Added a read-only Medical Page V2 patient-admission entry. The medical bay status panel now exposes a global Admit Patient button gated by copied bay availability fields, and the new admission dialog shows the candidate-list surface with explicit self-enter, carry-to-bay, and not-receivable placeholder paths.
- 2026-05-04: Filled the Medical Page V2 admission candidate read model. The core MedicalBay read model now builds display-only candidates from held medical patients, eligible spawned map pawns, and Habitat occupants, classifying them as SelfEnter, NeedsCarry, NotReceivable, or Pending without exposing mutable holders to the V2 UI.
- 2026-05-04: Polished the Medical Page V2 admission candidate window. Candidate tooltips now consistently state the read-only boundary, button colors follow SelfEnter/NeedsCarry/NotReceivable/Pending semantics, and button tooltips name the future self-admit versus carry-to-bay command/service split without wiring those commands.
- 2026-05-04: Moved the Medical Page V2 Admit Patient entry to the top of the Treatment Actions panel so the global admission affordance is easier to find, reusing the existing read-only dialog and blocked-state logic.
- 2026-05-04: Added a V2-style queued-load window. All V2 header Task Queue buttons now open Dialog_ShuttleQueuedLoadV2, which reads the existing cargo snapshot and routes per-row cancel/clear-all through the existing queued-load cargo commands.
- 2026-05-04: Polished Dialog_ShuttleQueuedLoadV2 V1 parity. Empty queue, pending snapshot reads, per-row pending/cancelable state, and partial-exception summary states are now explicit without adding sorting, priority, quantity editing, or hauler assignment features.
- 2026-05-04: Wired Shuttle Control V2 Launch header buttons to the existing BeginLaunchTargetingCommand flow on every V2 page. On command success, Dialog_ShuttleControlV2 now closes itself so the world targeting UI is not obstructed.

Verification:
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after moving the Medical admission button.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the V2 queued-load window.
- 2026-05-04: rg over Dialog_ShuttleQueuedLoadV2/Dialog_ShuttleControlV2 found no direct ThingOwner, innerContainer, holder, pawn-job, cargo-backend, assembly, launch, spawn/drop/destroy, or runtime writes; queue mutations are limited to ClearQueuedLoadCommand and CancelQueuedLoadEntryCommand.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the queued-load V2 polish pass.
- 2026-05-04: rg confirmed Dialog_ShuttleQueuedLoadV2 still only routes queue mutation through ClearQueuedLoadCommand and CancelQueuedLoadEntryCommand; no direct cargo queue/backend, holder, innerContainer, pawn job, assembly, launch, spawn/drop/destroy, or V1-missing queue edit features were added.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after wiring V2 Launch buttons.
- 2026-05-04: rg over Source\UI\V2 found V2 launch wiring only executes BeginLaunchTargetingCommand and closes the V2 window on success; there are no direct ConfirmLaunchCommand, targeter, launch-service, backend, assembly, spawn, destroy, or SetShuttle calls in the V2 UI path.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the Medical admission window polish pass.
- 2026-05-04: Focused rg scans confirmed Dialog_ShuttleMedicalAdmitPatientV2 does not read map pawns, traverse holders, create jobs, execute commands, or mutate medical state. The only map-pawn reads remain in the core MedicalBay read-model builder, and mutation-sensitive hits there were read-only health/need inspections.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding Medical admission candidates.
- 2026-05-04: rg confirmed map pawn and Habitat occupant reads occur in Source\Core\ShuttleMedicalBayReadModelBuilder.cs, not the V2 UI drawing layer. A focused mutation scan found no job creation, TryTakeOrderedJob, reservation writes, holder mutation, ThingOwner/innerContainer access, cargo/medicine consumption, command execution, launch, or assembly writes in the admission UI/read-model path.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Medical Page V2 admission entry.
- 2026-05-04: rg over the Medical admission dialog/page/read-model files found no direct holder, ThingOwner, pawn-job, medicine, cargo, launch, assembly, or command mutations. Hits were comments, tooltips, read-model fields, placeholder text, existing hediff display reads, and the shared Launch button label.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Processing Page V2.
- 2026-05-04: rg over the Processing V2 page/read-model/Dialog files found only comments/tooltips/placeholder labels for BillStack, Bill_Production, ThingFilter, holders, jobs, launch, and command boundaries; no direct write or command execution calls were added.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the Processing Page V2 polish pass.
- 2026-05-04: rg over the Processing Page V2 files found no BillStack/Bill_Production/RecipeDef/ThingFilter/holder/job/runtime command writes. Hits were comments, tooltip text, read-model field names, placeholder labels, and the shared Launch top-button label.
- 2026-05-04: rg over the Processing Page V2 files found no misleading "production task", "currently processing", artisan-skill, automatic-crafter-level, or product-quality wording.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 preview window was added.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the MainPage V2 layout refinement.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the status-card/click-zone refinement.
- 2026-05-03: rg over Source\UI\V2 found no command executor, install/remove/replace, launch, consume/take, or deposit calls.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the friendly-label/header-density refinement.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the read-model status binding refinement.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the tooltip/read-only action polish.
- 2026-05-03: rg over V2/read-model files found no visible 64% placeholder, no V2 command executor/mutation calls, and no SelectMany aggregation in the selected module panel.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the rectangular visual polish pass.
- 2026-05-03: rg over V2/read-model files found no visible 64%/Preview/Read Only text, no V2 command executor/mutation calls, no rounded-corner styling, and no SelectMany aggregation.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 rectangular visual-fix pass.
- 2026-05-03: rg over V2/read-model files found no visible 64%/Preview/Read Only text, no V2 command executor/mutation calls, and no SelectMany aggregation in the selected module panel.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 spacing/header/status-row polish pass.
- 2026-05-03: rg over V2/read-model files found no legacy title labels, no visible 64%/Preview/Read Only text, no V2 command executor/mutation calls, and no SelectMany aggregation.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 palette/cooling-band/message-time polish pass.
- 2026-05-03: rg over V2/read-model files found no legacy title labels, no visible 64%/Preview/Read Only text, no old ready/cooldown metric labels, no V2 command executor/mutation calls, and no SelectMany aggregation.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 header sizing/node/time-chip polish pass.
- 2026-05-03: rg over V2/read-model files found no legacy title labels, no visible 64%/Preview/Read Only text, no old ready/cooldown metric labels, no V2 command executor/mutation calls, and no SelectMany aggregation.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 top-area-only polish pass.
- 2026-05-03: rg over V2/read-model files found no legacy title labels, no visible 64%/Preview/Read Only text, no old ready/cooldown labels, no V2 command executor/mutation calls, and no SelectMany aggregation.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 first-header-row polish pass.
- 2026-05-03: rg over V2/read-model files found no legacy title labels, no visible 64%/Preview/Read Only text, no old ready/cooldown labels, no V2 command executor/mutation calls, and no SelectMany aggregation.
- 2026-05-04: rg over Source\UI\V2 and Source\Runtime\Modules found no V2 command/mutation calls or selected-panel SelectMany aggregation; AutoWorkTable cargo-broker hits remain in its staged/pending transaction paths.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the comment-only documentation pass.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Crew Page display pass.
- 2026-05-04: rg over Source\UI\V2 found no gameplay command/mutation calls, and the selected module panel still has no SelectMany aggregation.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the FloatMenu page selector and placeholder V2 pages.
- 2026-05-04: rg over Source\UI\V2 found no gameplay command/mutation calls, no available/remaining seat text, and no selected-module SelectMany aggregation.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after Crew Page data-boundary polish.
- 2026-05-04: rg over Source\UI\V2 found no gameplay command/mutation calls and no seat-related text.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after Crew Page layout polish.
- 2026-05-04: rg over Source\UI\V2 found no seat-related text, no selected-module SelectMany aggregation, and no real V2 command executor/mutation calls.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after shared V2 messages and Crew fallback portrait polish.
- 2026-05-04: rg over Source\UI\V2 found no seat-related text, no gameplay command/mutation calls, and no UI-layer map/holder pawn search for Habitat/Medical portrait fallback.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding pawn eject diagnostics.
- 2026-05-04: rg confirmed the ordinary unload path still differs from queue cleanup/launch handoff cleanup: BeginLoading creates transporter lords, ClearQueuedLoad cleans loading vars, launch handoff removes lords and cleans loading vars, while UnloadLoadedCargoEntry currently only TryDrops and Notify_ThingRemoved.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the ordinary transporter unload loading-lord cleanup fix.
- 2026-05-04: rg over Source found no remaining ShuttlePawnEjectDiagnostics references after removing the temporary diagnostic logger.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after removing the temporary eject diagnostics.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 header/read-model appearance fix.
- 2026-05-04: rg over V2/read-model files found no remaining visible "Output Power" status-card label and confirmed Habitat/Medical read models now carry DisplayThing from their builders.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Cargo/Loading Page.
- 2026-05-04: rg over Source\UI\V2 found no command executor, Execute call, CompTransporter, ThingOwner, innerContainer, drop, destroy, or Notify_ThingRemoved usage in V2 cargo UI code, except boundary TODO comments.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Cargo/Loading Page.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after Cargo/Loading Page polish.
- 2026-05-04: rg over the Cargo Page V2 files found no command executor, Execute call, TryDrop/Drop, Spawn, Destroy, AssemblyState, or CargoBackend usage; innerContainer/ThingOwner/CompTransporter/holder hits are limited to boundary comments and placeholder naming.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the cargo bay config preview window.
- 2026-05-04: rg over Cargo Page/config V2 files found no command executor, Execute call, TryDrop/Drop, Spawn, Destroy, Scribe, AssemblyState, CargoRegionConfig, CargoBackend, or filter-setting calls. ThingFilter/AutoTransferFilter hits are read-only summary reads into copied strings.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the cargo bay config polish pass.
- 2026-05-04: rg over Cargo Page/config V2 files found no command executor, Execute call, TryDrop/Drop, Spawn, Destroy, Scribe, AssemblyState, CargoRegionConfig, CargoBackend, SetFilter/allowance writes, or Notify_ThingRemoved. ThingFilter/AutoTransferFilter/CargoRegionSettings hits remain read-only summary/read-port usage.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the V2 UI Def registry and XML display defaults.
- 2026-05-04: rg over Source\UI\V2 and the new UI Def class found no command executor, Execute call, TryDrop/TryAdd, Spawn, Destroy, Notify_ThingRemoved, CargoBackend, CommandHandler, or AssemblyState usage. Remaining ThingFilter/CargoRegionSettings hits are read-only summary/read-port usage in the existing Cargo page read-model builder.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Medical Page V2 display pass.
- 2026-05-04: rg over the Medical Page V2 files and Dialog_ShuttleControlV2 found no command executor, Execute call, TryDrop/TryAdd, Spawn, Destroy, Notify_ThingRemoved, CargoBackend, CommandHandler, AssemblyState, TendUtility, job start, or medicine Take calls.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the Medical Page V2 polish pass.
- 2026-05-04: rg over the Medical Page V2 files and Dialog_ShuttleControlV2 again found no medical/job/medicine/cargo mutation calls; the only Launch hit is the shared top-row Launch button label, which remains not-wired.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the Medical Page V2 visual short-label/layout pass.
- 2026-05-04: rg over the Medical Page V2 files found no surgery-queue wording and no direct ThingOwner/innerContainer/CompTransporter/TryDrop/Spawn/Destroy/Tend/job/medicine mutation calls. Remaining holder/job/medicine hits are read-only boundary comments/tooltips.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the Medical Page V2 read-model data enhancement.
- 2026-05-04: rg over the Medical Page V2/core medical read-model files found no ThingOwner/innerContainer/CompTransporter/TryDrop/TryAdd/Spawn/Destroy/Tend/job/medicine/command/backend mutation calls. The only action hits were placeholder button labels.
- 2026-05-04: Parsed Defs\ShuttleControlV2\ShuttleControlV2UIDefs.xml as XML and confirmed all expected default defNames are present.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 UI Def/XML fallback pass.
- 2026-05-04: rg over Source\UI\V2 and the V2 UI Def class found no gameplay command/mutation calls; the only CompTransporter/ThingOwner/holder hits were boundary TODO comments in the Cargo page.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the Defense Page V2 display pass.
- 2026-05-04: rg over the Defense Page V2 files found no gameplay mutation calls. Hits were limited to copied HoldFire reads, the shared top-row Launch button label, and boundary TODO comments for future shield/weapon commands.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the Defense Page V2 polish pass.
- 2026-05-04: rg over the Defense Page V2 files after polish found no weapon/shield/cargo/launch/assembly/holder/job mutation calls. Hits were limited to copied HoldFire/forced-target read fields and TODO/tooltips for future command boundaries.
- 2026-05-04: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the cross-page V2 consistency pass.
- 2026-05-04: rg confirmed all five V2 pages use ShuttleControlV2HeaderDrawer, the same second-row 58px strip geometry, and ShuttleControlV2MessagePanelDrawer; rg also found no "Output Power"/"输出功率" status-card label in V2.
- 2026-05-04: rg over Source\UI\V2 for mutation-sensitive terms found no new command execution or direct gameplay writes. Hits were read-model/list construction, copied HoldFire reads, menu/window creation, placeholder labels, and boundary comments for cargo/medical/defense.

Decision Log:
- 2026-05-04: V2 CargoPage low-risk migration uses a thin cargo action router over V1 commands. It may use copied snapshot row identifiers and copied ThingFilter working state, but it must not inspect or mutate cargo backend containers/holders directly. Precise quantity eject and cargo bay rename remain deferred because they are not V1-backed commands.
- 2026-05-04: V2 MainPage assembly migration should remain a thin adapter over V1 behavior: reuse V1-compatible FloatMenus and existing assembly commands, keep the global Function Modules panel display-only, and leave enable/disable controls as placeholders because V1 has no implemented command boundary for them.
- 2026-05-03: Keep V2 in Source/UI/V2 as a parallel preview path. Do not replace or mutate the existing command-capable control UI in this phase.
- 2026-05-04: Keep runtime comments focused on ownership/transaction boundaries and UI comments focused on read-only invariants; avoid broad narrative comments that could drift from implementation details.
- 2026-05-04: V2 page switching is treated as preview-window navigation, not a gameplay command. Load cargo, task queue, launch, module actions, and crew remove buttons remain visual-only until explicit command wiring work begins.
- 2026-05-04: Placeholder V2 pages are intentionally styled panels with TODO guidance, not empty surfaces. They should remain read-only until each page has its own read model and command boundary.
- 2026-05-04: Crew Page keeps its own header layout for now, but reserves a stable title area before distributing status/action tiles so the shuttle label cannot collapse under narrower V2 window widths.
- 2026-05-04: V2 system messages have one UI source of truth per frame: Dialog_ShuttleControlV2 builds from the control read model and pages only draw the supplied list. Habitat/Medical portraits remain fallback-only until a dedicated crew read model safely exposes display appearances.
- 2026-05-04: Treat pawn eject diagnostics as investigation only. A later fix should be service-side and should only clear shuttle-owned lord/job/reservation state after proving the pawn is spawned on map and no longer in any shuttle holder/loaded queue.
- 2026-05-04: Keep the pawn unload fix constrained to ordinary transporter unload. Habitat and MedicalBay eject logs showed pawns leaving their holders with lord=null, so they are not changed in this pass.
- 2026-05-04: Release transporter loading lords only when the group has no pending leftToLoad entries; do not globally stop pawn jobs or clear unrelated reservations.
- 2026-05-04: Do not keep the verbose pawn-state logger long term. The retained behavior is the service-side lord cleanup only.
- 2026-05-04: V2 holder portraits should be supplied by read-model builders when those builders already hold safe display pawns for needs/health reads. The UI still does not search maps by PawnThingID or traverse holders.
- 2026-05-04: Cargo/Loading Page V2 remains display-only. It may read ShuttleCargoSnapshot and copied cargo-region settings, but eject/config buttons only show not-wired messages until a cargo command/service boundary with rollback exists.
- 2026-05-04: Cargo logistics connectivity is shown as an explicit placeholder list when a logistics module can be inferred from the control read model; precise connection truth waits for a dedicated read model.
- 2026-05-04: Keep the cargo category/stat cache out of durable state for now. The page rebuilds stats from the snapshot each draw; later cache invalidation should be driven by load/unload/worktable cargo events.
- 2026-05-04: Cargo bay configuration V2 uses a lightweight copied view model instead of passing live cargo config or ThingFilter objects into the window. Future writes should be represented as commands such as rename/filter/auto-transfer requests, not direct UI mutation.
- 2026-05-04: Disabled-looking cargo config controls may remain clickable only when the click produces a not-wired message. They must not imply saving or mutate copied view-model state.
- 2026-05-04: Shuttle Control V2 display configuration belongs in Def/XML plus a static read-only registry. The registry may cache static Def lookups, but it must not own dynamic UI/gameplay state or move identity/activity/category classification logic into XML.
- 2026-05-04: Medical Page V2 should use a page-specific display read model built from the existing ShuttleMedicalBayReadModel. It may classify and triage for presentation, but real treatment, surgery, repair, charging, medicine use, and patient ejection remain future command/service work.
- 2026-05-04: Until MedicalBay exposes precise power/offline/disabled and mech repair/charge read models, V2 Medical must label those values as pending instead of inventing status percentages or module truth.
- 2026-05-04: Medical summary chips may use short display labels when the available width is tight, but full labels and explanations stay in tooltips so the XML/display registry direction remains compatible.
- 2026-05-04: Treat detached module-slot snapshots and ShuttleControlReadModel.InternalBusPowered as valid UI read sources for V2 Medical bay status. Offline sub-reasons still need a later read-model field; the page should only show disabled/unpowered when those copied fields say so.
- 2026-05-04: Mech durability/damage/energy can be copied by the core medical read-model builder from safe pawn read APIs. V2 should consume those copied values and keep pending placeholders when the source value is unavailable.
- 2026-05-04: Keep V2 UI display configuration Def-driven, but not behavior-driven. XML owns labels, short labels, colors, order, enabled flags, and icon keys; code still owns page routing, cargo classification, pawn activity, triage, layout, and all command boundaries.
- 2026-05-04: Store the default V2 UI XML labels using XML character entities so the Chinese labels survive editor/codepage drift while still loading as normal Unicode labels in RimWorld.
- 2026-05-04: Defense Page V2 should consume the existing weapon bay read model for weapon controls and shield telemetry. Shield range may be previewed in UI state, but applying a range must wait for a command/service boundary; weapon damage stays pending until the read model exposes it without gun/verb instantiation.
- 2026-05-04: Treat Defense Page weapon mount locations, auto-loader detection, missing-ammo state, real-time weapon draw, damage values, and all weapon/shield writes as explicit data/command gaps. The page may preview or summarize only what copied read models and static Defs expose.
- 2026-05-04: Keep V2 page-level consistency as a UI contract: shared header drawer, shared message drawer, fixed second-row strip geometry, "Output" as the compact power tile label, and explicit non-mutating not-wired tooltips for every placeholder command.
- 2026-05-04: Processing Page V2 may consume the existing AutoWorkTable read model, but real RimWorld BillStack and ingredient availability truth need a later safe read model. Until then the left bill surface is labelled as preview/pending and all Bill/Recipe controls remain non-mutating placeholders.
- 2026-05-04: Do not treat the Processing Page recipe list as a complete RimWorld bill-availability engine yet. The current list is a display library from AutoWorkTable read data plus RecipeDef best effort; unavailable-recipe coverage, ingredient checks, skills, author restrictions, and kitchen cold-chain rules need later read-model support.
- 2026-05-04: Medical admission is a bay-global UI entry rather than a selected-patient treatment action. Future write work should split mobile-patient self entry from downed/immobile carry-to-bay commands/services; this pass only opens a read-only candidate window and displays not-wired actions.
- 2026-05-04: It is acceptable for the core MedicalBay read-model builder to scan spawned map pawns and read Habitat occupants for admission-candidate display. V2 drawing code must only consume copied ShuttleMedicalAdmissionCandidateReadModel data, and real admission still needs separate self-enter and carry-to-bay command/service work.
- 2026-05-04: Keep non-executable candidates visible instead of hiding them. Already-held patients, blocked candidates, and Pending holder-transfer candidates communicate why admission is unavailable while preserving the read-only candidate-list structure.
- 2026-05-04: The Admit Patient control belongs with Treatment Actions for visibility even though it remains a bay-global action; its existing availability/read-only boundary remains unchanged.
- 2026-05-04: Queue viewing in V2 should remain a visual migration of V1 Dialog_ShuttleQueuedLoad: show snapshot rows, allow existing cancel/clear commands, and avoid new queue ordering, priority, quantity editing, or hauler assignment features.
- 2026-05-04: V2 launch migration should stay at the same command boundary as V1: BeginLaunchTargetingCommand starts existing target selection, ConfirmLaunchCommand remains owned by the existing launch targeting flow, and the V2 control window closes only after the command succeeds.

Outcome:
- 2026-05-04: Shuttle Control V2 CargoPage now migrates the low-risk V1 cargo controls. Ordinary loaded stacks can be unloaded as whole stacks, ordinary stacks can be moved to an active refrigerated module, refrigerated stacks can be moved back to ordinary cargo, and the cargo bay config dialog can apply standard cargo filters plus refrigerated auto-transfer toggle/filter/clear through existing commands. Quantity eject and rename remain not-wired/deferred.
- 2026-05-04: Shuttle Control V2 MainPage now exposes the V1-backed assembly functions from the appropriate surfaces: segment cards can install/default-install/remove segments, and the selected-segment module panel can install/replace/remove modules. All mutations still go through existing assembly commands, while enable/disable remains not-wired.
- 2026-05-04: Shuttle Control V2 Launch now works from Main, Crew, Cargo/Loading, Medical, Defense, and Processing headers by entering the existing launch targeting flow. Failed launch-targeting attempts report the command error and keep the V2 window open.
- 2026-05-04: Task Queue in every Shuttle Control V2 header now opens a V2-styled queued-load dialog. The dialog shows queued snapshot rows, empty state, summary counts/mass, per-row Cancel, Clear Queue, and Close while keeping the old Dialog_ShuttleQueuedLoad untouched.
- 2026-05-04: Medical Page V2 now shows Admit Patient at the top of the Treatment Actions panel. The old medical-bay status panel button placement was removed without adding new admission runtime logic.
- 2026-05-04: Medical admission candidates now read more clearly in the V2 dialog: movable candidates show self-enter, downed/unconscious/immobile candidates show carry, already-held patients show not receivable, and Pending candidates remain visible with reasons. All actions remain not-wired placeholders.
- 2026-05-04: The Medical Page V2 Admit Patient dialog now shows real candidate cards when the read model finds eligible map pawns or Habitat occupants, while already-held medical patients appear as NotReceivable. Buttons still only show not-wired feedback and do not modify pawn jobs, holders, medical state, medicine, cargo, launch, or assembly state.
- 2026-05-04: Medical Page V2 now has an Admit Patient entry in the medical bay status panel. Missing, disabled, unpowered, pending-power, no-bed, and full states explain why admission is blocked; usable states open a V2-style admission dialog that currently shows an honest candidate-read-model empty state.
- 2026-05-04: Processing Page V2 is now available from the page switch as a read-only display surface. It shows online/current workbench, bill count, ingredient state, draw, and workshop state metrics, lets the user select a workbench in ViewState, displays recipe cards from the AutoWorkTable read model, and leaves all Bill/Recipe write controls not-wired.
- 2026-05-04: Processing Page V2 now better communicates RimWorld Bill/Recipe boundaries: "当前清单" is not presented as a real BillStack, "可添加配方" is not a production queue, missing data is marked pending, and every visible write affordance remains a placeholder.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors for the V2 preview window.
- 2026-05-03: Adjusted OpenControlUIV2 to avoid forcing profile sync; the preview uses existing read ports and falls back to empty read models if data is unavailable.
- 2026-05-03: Refined the MainPage V2 preview layout: removed visible preview subtitle, added the launch-progress meter, expanded the right-bottom selected-segment module panel, and kept all V2 commands visual-only.
- 2026-05-03: Added bilingual label handling for the V2 preview while keeping source text encoding-safe through ASCII Unicode escapes.
- 2026-05-03: MainPage V2 remains read-only and now presents better status-card values, non-overlapping segment-card button behavior, and a clearer selected-segment module install/replace preview.
- 2026-05-03: MainPage V2 now uses cleaner fallback labels, a compact normal system status line, and selected-segment-only module rows while still leaving every visible action unwired.
- 2026-05-03: MainPage V2 no longer hardcodes 64% launch readiness and can distinguish installed, disabled, and empty module slots through copied read-model fields.
- 2026-05-03: MainPage V2 remains command-free after tooltip polish; action buttons still only show the not-wired message.
- 2026-05-03: MainPage V2 keeps square/rectangular RimWorld-style panels while improving header density, metric readability, center visualization spacing, and message row structure.
- 2026-05-03: MainPage V2 keeps the old UI untouched and remains read-only after the rectangular visual-fix pass; right-bottom module rows still come only from selectedSegment.ModuleSlots.
- 2026-05-03: MainPage V2 remains read-only after compact top-tile and combined flight-status polish; right-bottom module rows still come only from selectedSegment.ModuleSlots.
- 2026-05-03: MainPage V2 remains read-only after the coordinated color and cooling-band polish; the old UI is untouched and the right-bottom module surface still uses only selectedSegment.ModuleSlots.
- 2026-05-03: MainPage V2 remains read-only after the top-row/node/time-chip polish; the old UI is untouched and the right-bottom module surface still uses only selectedSegment.ModuleSlots.
- 2026-05-03: MainPage V2 remains read-only after the top-area-only polish; the old UI is untouched and the right-bottom module surface still uses only selectedSegment.ModuleSlots.
- 2026-05-03: MainPage V2 remains read-only after the first-header-row polish; the old UI is untouched and the right-bottom module surface still uses only selectedSegment.ModuleSlots.
- 2026-05-04: Comment-only documentation was added across module runtime systems and the V2 UI preview. No gameplay/domain logic, command wiring, cargo/launch flow, old Dialog_ShuttleControl behavior, or selected-segment module filtering was changed.
- 2026-05-04: Crew Page V2 is now available from the preview page switch as an information-first display page. It reads from existing control/cargo/weapon snapshots, uses placeholders/TODOs where precise cabin behavior, portraits, mech energy, charging bay, brig, or remove commands are not yet exposed, and does not change old Dialog_ShuttleControl or gameplay state.
- 2026-05-04: V2 page switching now opens a FloatMenu and can reach Main, Crew, Defense, Medical, and Loading. Only Main and Crew have display content; the other three are safe placeholders. Old UI and gameplay command paths remain untouched.
- 2026-05-04: Crew Page remains read-only after the data-boundary polish. It deduplicates by pawn thingID across currently exposed read sources, treats missing needs/icons as display placeholders, and keeps remove buttons visual-only.
- 2026-05-04: Crew Page now visually aligns better with MainPage for the top title and bottom message area, while preserving the right-side Entity panel extension and keeping all remove/action controls as placeholders.
- 2026-05-04: Main, Crew, and placeholder V2 pages now render the same system-message data; no-issue pages show the same normal status row, issue pages show the same issue list, and holder occupants without renderable DisplayThing use a styled fallback portrait with the read-model boundary documented.
- 2026-05-04: The pawn-state investigation now has targeted DevMode logs for reproducing unload/eject failures. No gameplay fix has been applied yet; the most suspicious gap is ordinary transporter unload not clearing the vanilla loading lord/loading vars that BeginLoading creates.
- 2026-05-04: Ordinary CrewBay/cargo pawn unload now releases stale completed vanilla loading lords after successful map drop when no load queue remains. This should address the observed multi-pawn unload case where only one pawn could later be selected/used for shuttle loading.
- 2026-05-04: Temporary pawn eject diagnostic logging has been removed; unload/eject paths no longer print the investigation dump during normal DevMode play.
- 2026-05-04: MainPage and CrewPage headers now share the same left title/logo and status/action tile layout. CrewPage holder members can render real pawn icons when the Habitat/Medical read models provide DisplayThing, while old/missing display data still falls back safely.
- 2026-05-04: Loading now opens a real V2 cargo view while the old Dialog_ShuttleControl remains unchanged. The page displays cargo/read-model data only and does not wire gameplay mutation.
- 2026-05-04: Cargo/Loading Page polish keeps the page read-only while making placeholder areas visually honest: eject/config controls still only show not-wired messages, logistics connectivity says pending, and long cargo/filter labels no longer imply hidden functionality.
- 2026-05-04: Cargo bay Configure now provides a V2-styled inspection window for bay name/type/mass/status/filter summaries and future settings, while Apply/Reset remain non-mutating placeholders.
- 2026-05-04: Cargo bay config preview now reads more like a finished inspection surface while staying explicitly read-only: pending summaries are marked, disabled controls declare that writes are unavailable, and Apply/Reset only show not-wired feedback.
- 2026-05-04: Shuttle Control V2 now has a read-only display configuration layer backed by XML Defs. Page switch labels/order, Crew card kind/activity labels/colors, Cargo category labels/short labels/colors/order, and future Medical severity colors can be adjusted through Defs while old UI and gameplay boundaries remain untouched.
- 2026-05-04: Medical Page V2 is now available from the page switch as a display-first surface. It reads patient/hediff/medicine/bed information from existing read models, clearly marks power/offline status as pending read-model work, keeps treatment buttons as not-wired placeholders, and leaves old Dialog_ShuttleControl unchanged.
- 2026-05-04: Medical Page V2 now has clearer RimWorld-medical terminology and safer status semantics: it avoids fixed surgery-queue language, limits Schedule Surgery to human patients as a placeholder, hides surgery for animals/mechs, shows mech repair/charge placeholders, and keeps every operation read-only.
- 2026-05-04: Medical Page V2 remains read-only after visual polish. The main remaining data gaps are precise power/offline/disabled module state, mech durability/damage/power values, medicine type breakdown, non-hediff treatment items, and real treatment/repair/eject command wiring.
- 2026-05-04: Medical Page V2 now distinguishes missing, disabled, unpowered, full, medicine-low, no-patient, pending, and normal bay states from read models where available. Remaining gaps are finer offline reasons, real medicine type breakdown, separate non-hediff treatment item rows, and all treatment/repair/eject command wiring.
- 2026-05-04: Shuttle Control V2's display configuration layer now has valid default XML and safer registry fallback helpers. Main/Crew/Cargo/Medical display surfaces continue to work without moving layout or gameplay decisions into XML, and old Dialog_ShuttleControl remains untouched.
- 2026-05-04: Defense Page V2 is now available from the page switch as a display-first surface. It reads weapon/shield/control snapshots, shows honest placeholders for auto-loader precision, damage, fire-control commands, hold-fire, forced attack, dormant state, and shield-range application, and leaves old Dialog_ShuttleControl unchanged.
- 2026-05-04: Defense Page V2 remains read-only after polish. The page now more clearly separates real values from pending read models and placeholders, while all control buttons and shield range application still only show not-wired feedback.
- 2026-05-04: All five current V2 pages remain display/read-model surfaces after the consistency pass. The old Dialog_ShuttleControl and gameplay/domain command paths were not changed.

## Follow-up - V2 Cargo Refrigerated Auto-Transfer Admission

Progress:
- 2026-05-05: Added a shared load-admission resolver that accepts candidates when either ordinary cargo-region filters or refrigerated auto-transfer filters provide a legal destination.
- 2026-05-05: Routed load-cargo read-model construction and BeginLoadCargo validation through the same admission resolver so V2/V1 listing and backend command validation no longer disagree on cold-auto-transfer-only items.
- 2026-05-05: Polished V2 Cargo refrigerated auto-transfer display/configuration: the cargo logistics panel now summarizes cold auto-transfer state, and the refrigerated config dialog tracks custom-filter dirty state for Apply/close-save.
- 2026-05-05: Removed the whole-shuttle total-cargo capacity gate from internal normal-to-cold/cold-to-normal refrigerated transfers; the existing destination capacity checks remain the enforcement points for manual cold transfers.
- 2026-05-05: Optimized the V2 load-cargo dialog hot paths after a severe UI slowdown: per-card capacity reads now use the dialog snapshot, selection count/mass is cached until selection changes, admission lookup is dictionary-backed, and refrigerated auto-transfer destination scans are cached inside the resolver.

Verification:
- 2026-05-05: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors.
- 2026-05-05: git diff --check passed; only existing LF-to-CRLF working-copy warnings were reported.
- 2026-05-05: rg over Source\UI\V2 for mutation-sensitive cargo/job/holder terms found only boundary comments/tooltips and command-router command calls, not direct holder/ThingOwner/innerContainer/job mutation.
- 2026-05-05: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after the V2 load-cargo performance hotfix.

Decision Log:
- 2026-05-05: Load-cargo admission is now a backend/read-model helper, not UI-specific logic. Ordinary cargo remains the preferred destination when it accepts and has capacity; refrigerated auto-transfer is considered when ordinary filters reject the item or ordinary capacity is unavailable and cold auto-transfer can accept it.
- 2026-05-05: Refrigerated auto-transfer filter clearing in V2 is a working-copy change saved through ClearRefrigeratedCargoAutoTransferFilterCommand on Apply/Close, matching the close-save behavior used by other V2 configuration dialogs.
- 2026-05-05: Internal transfers between ordinary and refrigerated cargo should not fail because the aggregate shuttle cargo mass already exceeds the ordinary cargo profile capacity; moving inside the shuttle has zero total-mass delta, while cold/normal destination holders still enforce their own capacity.
- 2026-05-05: Load-cargo dialog performance fixes are transient UI/read-helper caches only. They must not become cargo truth, must be invalidated on selection/read-model refresh, and must not replace BeginLoadCargo validation.

Outcome:
- 2026-05-05: V2 Cargo can configure refrigerated auto-transfer more explicitly, cold-auto-transfer-only load candidates can enter the load flow, BeginLoadCargo validates the same destination rules, and manual normal-to-cold transfer no longer fails on an unrelated total-cargo capacity check when the refrigerated module has room.
- 2026-05-05: V2 Load Cargo no longer rebuilds the full load read model or rescans the selected transferables for every rendered card. The dialog should remain responsive on large maps while preserving the same command/backend boundaries.

## Follow-up - Shuttle Control V2 Turnover Audit

Progress:
- 2026-05-05: Compared V1 control surfaces and V2 routes for load cargo, queued load, launch, assembly, cargo, crew, habitat, medical, defense, and processing command coverage.
- 2026-05-05: Checked remaining V2 not-wired surfaces and the current UI/UI naming drift.
- 2026-05-05: Added V2 standard cargo bay label editing to the cargo bay config dialog as a working-copy field saved through the existing cargo-region settings command.
- 2026-05-05: Added V2 refrigerated cargo bay label editing with a narrow refrigerated-cargo label command and snapshot fallback to the module Def label.

Verification:
- 2026-05-05: `rg` over `Source\UI`, `Source\UI\V2`, `Source\Commands`, `Source\Core`, `Defs`, `Docs`, and `plans` identified V1 command entry points, V2 command routers, remaining placeholder controls, and UI/UI identifier/file/XML names.
- 2026-05-05: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding the V2 cargo bay label edit.
- 2026-05-05: git diff --check over the touched V2 cargo files reported only existing LF-to-CRLF working-copy warnings.
- 2026-05-05: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU passed with 0 warnings and 0 errors after adding refrigerated cargo bay label editing.
- 2026-05-05: git diff --check over the refrigerated label command/config/UI files reported only existing LF-to-CRLF working-copy warnings.

Decision Log:
- 2026-05-05: Do not remove V1 yet. V2 covers most V1 command-backed functionality, but V1 cargo-region label editing is still not exposed as an editable V2 control even though `UpdateCargoRegionSettingsCommand` carries the label. V2 also remains exposed as a preview gizmo with legacy fallbacks, so it is not yet the sole canonical UI path.
- 2026-05-05: UI-to-UI cleanup should be a deliberate refactor covering C# identifiers, filenames, XML type names, and project includes together. Avoid partial casing changes because `ShuttleControlV2UIRegistry`, `ShuttleCargoCategoryUIDef`, and `ShuttleControlV2UIDefs.xml` are cross-referenced by source, XML, and the project file.
- 2026-05-05: Treat a cargo bay label as part of cargo-region configuration: V2 may edit it in local UI state, but persistence must still go through `UpdateCargoRegionSettingsCommand` rather than direct `CargoRegionConfig` mutation.
- 2026-05-05: Treat a refrigerated cargo bay label as durable per-module display configuration, not runtime cargo truth. V2 may edit it in local UI state, but persistence must go through `SetRefrigeratedCargoLabelCommand` and the refrigerated cargo command handler.

Outcome:
- 2026-05-05: V2 is close to turnover but not feature-equivalent enough to delete V1 safely. Next safe steps are to add V2 cargo bay label editing through the existing cargo-region settings command, update stale "preview/read-only" V2 comments and gizmo labels, then run the UI/UI rename as a separate mechanical change.
- 2026-05-05: V2 standard cargo bay config now exposes cargo bay name editing alongside the migrated filter controls. Apply and close-save submit the label/filter working copy through `UpdateCargoRegionSettingsCommand`; refrigerated config and other V2 pages were left untouched.
- 2026-05-05: V2 refrigerated cargo bay config now exposes name editing alongside auto-transfer settings. Apply and close-save submit the label through `SetRefrigeratedCargoLabelCommand`; snapshots prefer the configured label and fall back to the module Def label.

## Follow-up - Shuttle Control V2 Opening Animation

Progress:
- 2026-05-05: Planned a visual-only opening animation scoped to `Dialog_ShuttleControlV2`, using IMGUI draw-time state and helpers. No cargo, medical, defense, processing, launch, assembly, command, runtime, or old UI behavior is in scope.
- 2026-05-05: Added `ShuttleControlV2OpenAnimationState` and `ShuttleControlV2AnimationUtility` for a 0.75s opening sequence: center line reveal, black panel expansion, CeleTech logo/text fade, and shifted V2 UI reveal.
- 2026-05-05: Wrapped only `Dialog_ShuttleControlV2.DoWindowContents` with the opening animation and extracted the existing page switch into `DrawCurrentPageContents`. Sub-dialogs and old `Dialog_ShuttleControl` remain untouched.
- 2026-05-05: Tuned the V2 opening sequence to 1.15s, enlarged the CeleTech logo, and delayed UI reveal so the logo can remain readable briefly before fading.
- 2026-05-05: Started the first-boot self-check animation follow-up. Scope is visual-only plus a per-shuttle saved UI animation flag on the core comp; no cargo, medical, defense, processing, launch, assembly, command, runtime, or old UI behavior should change.
- 2026-05-05: Added `FirstBootLong` / `NormalShort` boot modes, a narrow V2 boot-animation persistence port, per-shuttle first-boot persistence on `CompModularShuttleCore`, and a long BIOS-style self-check animation with timed progress, self-check step text, and ordered Tips.
- 2026-05-05: Added English and Simplified Chinese Keyed translations for the first-boot title, six self-check step labels, and three Tips.
- 2026-05-05: Tuned the first-boot self-check presentation: six self-check steps now occupy 12 seconds total at about 2 seconds each, Tips use a 3s/4s/3s schedule, and the Tips render as larger unframed text.
- 2026-05-05: Enlarged the first-boot self-check title and increased vertical spacing before the progress bar so Chinese and English title text have more room.

Verification:
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: Boundary scan over the touched V2 dialog/animation files found only the pre-existing load/launch command fallback calls in `Dialog_ShuttleControlV2`; no new cargo, medical, defense, processing, launch, assembly, runtime, profile, holder, job, or Scribe mutation path was added.
- 2026-05-05: `git diff --check` passed; it reported only existing LF-to-CRLF working-copy warnings for touched text files.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the logo timing/scale tuning.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the logo timing/scale tuning.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the first-boot animation and saved UI flag.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the first-boot animation and saved UI flag.
- 2026-05-05: English and Simplified Chinese Keyed files parsed as valid XML when read as UTF-8 after adding the first-boot translation keys.
- 2026-05-05: Boundary scan over the touched V2 dialog/animation/core files found only the new per-shuttle UI animation flag persistence, the pre-existing V2 load/launch command calls, and pre-existing core gizmo/profile references; no cargo, medical, defense, processing, launch, assembly, gameplay runtime, holder, job, or direct module state mutation path was added by the animation work.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the self-check timing and Tips presentation tuning.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the self-check timing and Tips presentation tuning.
- 2026-05-05: Boundary scan over `ShuttleControlV2AnimationUtility.cs` found no command, cargo, medical, launch, assembly, runtime, holder, job, Scribe, or external system mutation references after the timing-only tuning.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after enlarging the first-boot title.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after enlarging the first-boot title.

Decision Log:
- 2026-05-05: The animation should wrap the existing V2 page draw path instead of changing individual page layouts or command routers. Input is locked during animation by consuming the opening click before normal page widgets see it.
- 2026-05-05: UI fade uses a black IMGUI overlay fading out over the shifted page draw rather than relying on page-wide `GUI.color`, because individual V2 page drawers may set or reset GUI color internally.
- 2026-05-05: Each new `Dialog_ShuttleControlV2` open restarts the animation in `PreOpen`; page switching does not restart it.
- 2026-05-05: The logo readability pass keeps the animation helper-only: no page layout, command routing, sub-dialog, old UI, or gameplay behavior changes.
- 2026-05-05: The first-boot shown flag belongs to the specific shuttle host comp, not a global mod setting. The dialog reaches it through a narrow V2 boot-animation port so the flag remains UI animation state rather than gameplay/runtime truth.
- 2026-05-05: The long self-check is purely time-driven. Step labels and Tips are translation keys stored in the animation helper arrays, and they do not inspect or depend on installed propulsion, defense, cargo, medical, or processing modules.
- 2026-05-05: Finishing or skipping the long first-boot animation marks the per-shuttle flag immediately and enters the full V2 UI directly. It does not chain into the short animation afterward.
- 2026-05-05: Because there are six self-check lines, making each line visible for about 2 seconds makes the self-check stage 12 seconds. The three Tips still complete their requested 3s/4s/3s cycle in the first 10 seconds, then the final Tip remains visible until the UI reveal.

Outcome:
- 2026-05-05: Shuttle Control V2 now plays a scoped visual-only opening animation on the main control panel, supports click/Escape skip without passing the skip input through to underlying buttons, and preserves existing V2 page/button behavior after the animation finishes.
- 2026-05-05: The opening animation now gives the CeleTech logo a clearer showcase moment before the V2 UI floats in.
- 2026-05-05: The first V2 control-panel open for each individual shuttle now plays the longer first-boot self-check animation once, then future opens use the existing short startup animation.
- 2026-05-05: The first-boot animation now reads more slowly and cleanly: self-check text advances at a readable pace, and Tips appear as larger unboxed bottom text.

## Follow-up - Shuttle Control V2 Formal Cutover

Progress:
- 2026-05-05: Started the V2 formal cutover. Scope is limited to making `Dialog_ShuttleControlV2` the only control-panel entry, removing V2 fallback paths into V1 windows, and removing true V1 control-panel UI compile targets/files while preserving shared read models and ports.
- 2026-05-05: Routed the official shuttle control gizmo through `CompModularShuttleCore.OpenControlUI()` into `Dialog_ShuttleControlV2`, removed the separate preview V2 gizmo/path, and updated stale preview wording on the V2 host/icon helper.
- 2026-05-05: Removed V2 fallback paths into `Dialog_ShuttleLoadCargo` and `Dialog_ShuttleQueuedLoad`; missing V2 read/command ports now show reject messages instead of opening legacy windows.
- 2026-05-05: Deleted `OpenLoadCargoCommand` and its cargo-command-handler branch. `BeginLoadCargoCommand`, queued-load commands, and other migrated cargo command boundaries remain intact.
- 2026-05-05: Removed the listed V1 control-panel UI files from the project and filesystem while retaining `Dialog_RenameModularShuttle`, `ShuttleUIPorts`, and the shared read-model files used by V2/Core.

Verification:
- 2026-05-05: Exact `rg` scan over `Source` found no references to the removed V1 control-panel window/presenter/style types, `OpenLoadCargoCommand`, `OpenControlUIV2`, or `[Preview] Shuttle MainPage V2`.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `git diff --check` passed; it reported only existing LF-to-CRLF working-copy warnings.

Decision Log:
- 2026-05-05: The cutover should remove UI-entry duplication and old-window fallbacks without changing cargo, medical, defense, processing, launch, assembly, or command gameplay behavior. `BeginLoadCargoCommand` remains the V2 loading mutation boundary.
- 2026-05-05: The official V2 open path keeps the previous official-control profile reconciliation before constructing the UI port, then passes all required read/command ports plus the V2 boot-animation port into `Dialog_ShuttleControlV2`.

Outcome:
- 2026-05-05: Shuttle Control V2 is now the only compiled and reachable control-panel UI. The old `Dialog_ShuttleControl` family and its legacy load/queue/config panels are removed, V2 load/queue opens only V2 dialogs, and the shared read model/port layer remains available to V2/Core.

## Follow-up - Shared Presentation Read Model Namespace Cleanup

Progress:
- 2026-05-05: Started the second V2 cutover cleanup. Scope is limited to moving shared read models and port contracts out of the UI namespace into a neutral presentation namespace; no field semantics, V2 behavior, command/service behavior, or gameplay logic should change.
- 2026-05-05: Moved `ShuttleUIPorts`, control/cargo-region/autoworktable/habitat/medical/weapon read models, and the auto-worktable read-model builder from `Source/UI` to `Source/Presentation`.
- 2026-05-05: Changed the moved files to `CeleTech.ShuttleExtension.ModularShuttle.Presentation`, updated the project compile entries, and fixed Core/Commands/V2 using directives to consume the neutral namespace.

Verification:
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: Scan confirmed no `UI\Shuttle*ReadModel.cs` / `UI\ShuttleUIPorts.cs` compile entries remain, and the only remaining root `UI` namespace file is `Dialog_RenameModularShuttle`.
- 2026-05-05: `git diff --check` passed; it reported only existing LF-to-CRLF working-copy warnings.

Decision Log:
- 2026-05-05: The neutral namespace for shared UI-facing projections and port contracts is `CeleTech.ShuttleExtension.ModularShuttle.Presentation` under `Source/Presentation`. `UI/V2` remains the concrete V2 interface layer, while `UI` keeps only UI-specific artifacts such as rename dialog.

Outcome:
- 2026-05-05: Shared read projections and UI-facing port contracts now live in `ModularShuttle.Presentation`. `UI/V2` remains the concrete UI implementation layer, while V2 behavior and command/service/gameplay paths are unchanged.

## Follow-up - Shuttle Control V2 Release Stabilization

Progress:
- 2026-05-05: Started the post-cutover stabilization pass. Scope is regression scanning, stale V1 reference cleanup, translation/Def hygiene, and build/log-readiness checks only; no gameplay features, page rewrites, command/service semantic changes, or placeholder migrations are in scope.
- 2026-05-05: Removed stale load-cargo-opening translation keys left behind by `OpenLoadCargoCommand`, renamed the current load summary translation keys away from old preview wording, and added missing English shield/weapon/common keyed strings so English and Simplified Chinese key sets match.
- 2026-05-05: Cleaned user-facing V2 tooltip/status wording that still referred to V1 command boundaries, V1 snapshots, or preview-only surfaces. The routed commands and placeholder behavior were not changed.
- 2026-05-05: Adjusted first-boot Tips to rotate every 2 seconds in order during the 12-second self-check stage, matching the release checklist while keeping the visual-only animation boundary.

Verification:
- 2026-05-05: Active `Source`/`Languages`/`Defs` scan found no references to removed V1 control-panel UI types, `OpenControlUIV2`, `OpenLoadCargoCommand`, `OpenLegacy*`, `[Preview] Shuttle MainPage V2`, `V2 Preview`, or `Preview V2`. Historical references remain only in ExecPlan history.
- 2026-05-05: Static entry/header scan confirmed the official building gizmo calls `OpenControlUI()`, `CompModularShuttleCore.OpenControlUI()` constructs `Dialog_ShuttleControlV2`, all six V2 pages receive the same load/queue/page/launch callbacks, load opens `Dialog_ShuttleLoadCargoV2`, queue opens `Dialog_ShuttleQueuedLoadV2`, and launch executes `BeginLaunchTargetingCommand`.
- 2026-05-05: Static command scan confirmed V2 routes migrated actions through existing command boundaries for assembly, cargo, crew/medical removal, medical admission/treatment, defense controls, and processing current-recipe controls; known deferred controls remain not-wired placeholders.
- 2026-05-05: Parsed 59 XML files under `Languages` and `Defs` successfully.
- 2026-05-05: English and Simplified Chinese keyed files now have matching key counts, and all literal `CT_*`.Translate calls in `Source` have both English and Simplified Chinese keys.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `git diff --check` passed; it reported only existing LF-to-CRLF working-copy warnings.
- 2026-05-05: In-game Dev mode log checks, old-save open checks, and actual UI interaction checks were not run from the terminal environment and remain manual release verification items.

Decision Log:
- 2026-05-05: Terminal verification can prove source references, compile health, project entries, translation/Def text scans, and static command/entry wiring. In-game Dev mode log checks, old-save open checks, and actual UI interaction checks must remain manual unless a RimWorld runtime harness is available.

Outcome:
- 2026-05-05: V2 post-cutover static stabilization is complete: no active V1 control-panel UI fallback/reference remains, English/Chinese keyed coverage is balanced, V2 user-facing release wording no longer presents the control panel as a preview/V1 surface, XML parses cleanly, and Debug build is green. Manual RimWorld log and save/load interaction checks remain the only unverified release items.

## Follow-up - Shuttle Control V2 Module Enablement

Progress:
- 2026-05-05: Started the formal module/segment enablement feature. Scope is manual enable/disable through command/service boundaries, with persisted module enabled state affecting profile aggregation, runtime tick/automatic logic, and V2 read/UI state. No automatic energy-saving AI, damage state, repair system, priorities, forced content ejection, or direct UI mutation is in scope.
- 2026-05-05: Added formal assembly commands for single-module enablement and segment batch module enablement. Commands validate that targets still exist, protect required/locked/core/occupied/active modules, mutate persisted module state only through `ShuttleAssemblyMutationController`, and mark profile/runtime/read-model sync dirty.
- 2026-05-05: Wired the V2 Main page module rows and segment cards through `ShuttleControlV2AssemblyActionRouter`, replacing the previous visual-only enable/disable placeholder with command-backed actions and tooltips.
- 2026-05-05: Added disabled-module guards for current recipe commands, shield radius commands, weapon commands, refrigerated cargo admission/transfer, and refrigerated read snapshots so disabled modules are not presented as available runtime capacity or command targets.
- 2026-05-05: Completed the enablement audit and tightened the remaining disabled-module presentation/command seams: refrigerated auto-transfer toggle/filter commands now reject disabled modules, disabled shields/weapons no longer expose actionable defense controls, disabled auto-worktables no longer expose selected-recipe buttons, refrigerated cargo cards/configs display disabled state, and segment batch changes report protected/skipped modules.
- 2026-05-05: Closed the final Habitat command gap found during audit: Habitat joy-kind configuration now rejects disabled Habitat modules at the command handler boundary.

Verification:
- 2026-05-05: Confirmed the existing persisted module `isEnabled` field scribes with default `true`, preserving old-save compatibility for installed modules.
- 2026-05-05: Confirmed existing profile, runtime tick, launch callback, and power-demand paths already skip disabled modules; this change wires formal commands/UI into that existing state boundary and adds missing command/admission guards.
- 2026-05-05: Static scan confirmed UI calls the router/commands and the only direct `SetEnabled` mutation is inside `ShuttleAssemblyMutationController`.
- 2026-05-05: Parsed English and Simplified Chinese keyed XML successfully after adding the new command result keys.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: Re-ran Debug and Release builds after the audit fixes; both passed with 0 warnings and 0 errors. XML parsing and explicit keyed-string checks for the new disabled/partial-result messages passed.
- 2026-05-05: Re-ran Debug and Release builds after adding the Habitat disabled-module command guard; both passed with 0 warnings and 0 errors. English and Simplified Chinese keyed XML parsed successfully with UTF-8 decoding, and explicit disabled/partial-result key checks passed.

Decision Log:
- 2026-05-05: Segment disable will be implemented as a batch operation over installed modules in the selected segment for this first pass. No separate segment runtime enabled state is introduced.
- 2026-05-05: Ordinary cargo-module disable is conservative for this pass: because the current cargo backend is aggregate rather than per-module, modules that affect cargo capacity are blocked while loaded cargo or queued load jobs exist.
- 2026-05-05: Disabling reuses established removal safety checks where possible for refrigerated cargo, medical bays, habitat occupancy, active transfers, and auto worktables so enablement does not introduce a second, weaker safety model.
- 2026-05-05: Segment batch enable/disable remains partial-by-design, but it now reports when modules were protected or skipped so mixed outcomes are not silent.
- 2026-05-05: Disabled refrigerated modules may still be renamed, but auto-transfer toggle/filter commands are treated as functional controls and are rejected while disabled.
- 2026-05-05: Disabled Habitat modules may still be evacuated through occupant ejection flows, but joy-kind configuration is treated as a functional module command and is rejected while disabled.

Outcome:
- 2026-05-05: Shuttle Control V2 now has formal command-backed module enable/disable and segment batch enable/disable. Disabled modules use persisted assembly state, no longer contribute profile/runtime behavior through the existing disabled-module skips, are protected from unsafe disabling when required, core, occupied, loaded, queued, or actively running, and now have tighter command/UI read-model gates for refrigerated cargo, defense, processing, and Habitat joy configuration. Debug and Release builds are green; in-game interaction/log validation remains manual.

## Follow-up - AutoWorkTable Production Policy

Progress:
- 2026-05-05: Started follow-up stabilization for AutoWorkTable cargo inventory scanning, ingredient availability, and cache invalidation. Scope remains shuttle-owned cargo/runtime/read-model paths only: no RimWorld BillStack, no map stockpile or pawn inventory scans, and no UI holder/runtime mutation.
- 2026-05-05: Started the AutoWorkTable production policy retrofit. Scope is the existing shuttle-owned auto worktable runtime only: selected recipes should default to one-shot production, and players should be able to configure one-shot, repeat-count, repeat-forever, and do-until-stock policies from V2 Processing through command/service boundaries. No RimWorld BillStack, Bill_Production, pawn jobs, direct UI runtime mutation, or map stockpile scanning is in scope.
- 2026-05-05: Audited the current auto worktable path. The existing runtime repeats a selected recipe whenever possible; V2 currently exposes only set/clear current recipe; cargo ingredient and product movement already goes through `IShuttleCargoResourceBroker`.
- 2026-05-05: Reviewed local RimWorld Bill reference behavior for repeat count, forever, and target count. The shuttle implementation will mirror the semantics at a high level while keeping its own runtime state, command types, and cargo-only internal stock counter.
- 2026-05-05: Added `AutoWorkTableProductionMode`, persisted policy counters to `AutoWorkTableRuntimeState`, and runtime start gates for `OneShot`, `RepeatCount`, `RepeatForever`, and `DoUntilStock`. Completion now updates completed/remaining counts without clearing the selected recipe.
- 2026-05-05: Added `SetAutoWorkTableProductionPolicyCommand` through the command handler, runtime coordinator, and auto-worktable runtime command service. V2 still writes only through command/service boundaries.
- 2026-05-05: Extended the auto-worktable and Processing V2 read models with policy mode, remaining/target/completed counts, target stock, target product, policy status, and tooltips. Added the V2 production-policy dialog with dirty-close auto-save.
- 2026-05-05: Added English and Simplified Chinese keyed strings for the new production policy labels, status text, dialog actions, and command result messages.
- 2026-05-05: Stabilized the production policy follow-up after playtest feedback. `DoUntilStock` now counts stored shuttle inventory through the cargo broker separately from ingredient-consumption availability, stale waiting reasons are cleared when policy/selection changes can safely proceed, and runtime status now distinguishes unavailable cargo/ingredient systems from true missing ingredients.
- 2026-05-05: Added command-backed AutoWorkTable pause/resume with persisted runtime state. Paused worktables keep their selected recipe and policy, stop active work progress and new cycle starts, but still allow pending product deposits and staged ingredient recovery before the paused gate.
- 2026-05-05: Reworked the V2 Processing current recipe card and production-policy dialog layout to avoid text/button overlap. The current recipe card now exposes only real actions: clear current, pause/resume, and configure production.
- 2026-05-05: Added a shuttle cargo inventory snapshot/cache behind `IShuttleCargoResourceBroker`. The snapshot scans regular loaded cargo and enabled/active refrigerated cargo, aggregates stack counts by `ThingDef`/defName, and is reused by all AutoWorkTable checks sharing the same broker instance.
- 2026-05-05: Extended AutoWorkTable ingredient availability to resolve recipe ingredients against the cached shuttle inventory snapshot before starting a cycle, while still using the cargo broker for final staged ingredient transfer. Successful staged takes and product deposits invalidate the broker snapshot so later worktables in the same tick rebuild.
- 2026-05-05: `DoUntilStock` now reads target stock from the cached inventory snapshot and reports target shortfall in the Processing read model. Disabled/unpowered refrigerated cargo records are excluded because their records are not cooling-active.
- 2026-05-05: Extended the Processing recipe display path so recipe cards consume ingredient availability lines from the AutoWorkTable read model, including required/available/missing counts and regular/refrigerated cargo source summaries. The UI still does not scan holders or cargo directly.

Verification:
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: English and Simplified Chinese keyed XML parsed successfully after adding the production policy keys.
- 2026-05-05: Static text scan over V2 Processing/Presentation found no remaining old "production counts/automatic stop policy not wired" wording for auto-worktable selected recipes.
- 2026-05-05: `git diff --check` passed; it reported only existing LF-to-CRLF working-copy warnings.
- 2026-05-05: Follow-up Debug build passed with 0 warnings and 0 errors after the pause/layout/stored-count patch.
- 2026-05-05: Follow-up Release build passed with 0 warnings and 0 errors after the pause/layout/stored-count patch.
- 2026-05-05: English and Simplified Chinese keyed XML loaded successfully through `XmlDocument.Load`, which respects the XML encoding declaration.
- 2026-05-05: Static scan found no `new Bill_Production`, no stale "BillStack pending" policy note wording, no current-card placeholder mini-button calls, and no `CountAvailable(targetDef)` use for do-until-stock target stock.
- 2026-05-05: Follow-up Debug build passed with 0 warnings and 0 errors after adding the inventory snapshot/cache and ingredient availability path.
- 2026-05-05: Follow-up Release build passed with 0 warnings and 0 errors after adding the inventory snapshot/cache and ingredient availability path.
- 2026-05-05: English and Simplified Chinese keyed XML loaded successfully after adding target-shortfall and AutoWorkTable policy/cache labels.
- 2026-05-05: Static scan found no `new Bill_Production`, stale "BillStack pending" wording, `CountAvailable(targetDef)`, current-card placeholder mini-button calls, or "原料未接入"/"Ingredients pending" Processing text.
- 2026-05-05: `git diff --check` passed; it reported only LF-to-CRLF working-copy warnings.
- 2026-05-05: Processing ingredient display Debug build passed with 0 warnings and 0 errors.
- 2026-05-05: Processing ingredient display Release build passed with 0 warnings and 0 errors.
- 2026-05-05: `XmlDocument.Load` parsed all 31 language XML files after the Processing recipe display changes.
- 2026-05-05: Static scan found no UI-side `GetInventorySnapshot`, `GetStackRefs`, `ThingOwner`, `new Bill_Production`, visible `BuildRecipeCoveragePlaceholder` insertion, or stale "Ingredients pending" recipe-card wording.

Decision Log:
- 2026-05-05: New selected recipes will default to `OneShot` with one remaining production. Old save states loaded without policy fields will migrate selected recipes to `RepeatForever` to preserve the previous continuous-production behavior.
- 2026-05-05: `DoUntilStock` will count only the recipe's first product `ThingDef`, by stack count, inside shuttle internal storage: normal loaded cargo through the cargo broker plus refrigerated cargo records. It will not scan map stockpiles, pending load queues, BillStacks, quality, stuff, or filters in this first pass.
- 2026-05-05: Clearing the selected recipe will clear/reset the runtime policy state as part of the same command boundary. It will not directly destroy pending products or staged ingredients.
- 2026-05-05: The production policy dialog may open for a disabled auto-worktable so the player can inspect policy state, but saving is still rejected by the command/service boundary while the module is disabled.
- 2026-05-05: `DoUntilStock` evaluates policy satisfaction before requiring a new production cycle's cargo access, so an already-satisfied target does not need to stage ingredients or start cargo transactions.
- 2026-05-05: Do-until-stock target counts use cargo-broker `CountStored` plus refrigerated cargo records. This intentionally differs from `CountAvailable`, which still represents whether logistics/power make ingredients consumable for a new production cycle.
- 2026-05-05: Pause/resume is a shuttle runtime policy flag, not a RimWorld Bill suspension. It is saved on the AutoWorkTable runtime state and is changed only through `SetAutoWorkTablePausedCommand`.
- 2026-05-05: The first cargo inventory cache is broker-scoped/per-runtime-pass rather than globally persisted. This matches the current controller lifecycle where one broker is shared across module runtime ticks; broker mutations invalidate the local snapshot, and non-runtime cargo commands build fresh brokers on their next read/tick path.
- 2026-05-05: Processing recipe cards now hide the unavailable-recipe placeholder row until a real future read model for research-locked/unsupported coverage exists. The placeholder method remains as the future adapter.

Outcome:
- 2026-05-05: AutoWorkTable production policy is now implemented for Shuttle Control V2. Selecting a recipe defaults to one-shot production, repeat-count/forever/maintain-stock policies can be configured from the current recipe card, old selected-recipe saves keep repeat-forever compatibility, and the runtime preserves selected recipes while stopping new cycles when policy is satisfied. Debug and Release builds are green; in-game interaction/log validation remains manual.
- 2026-05-05: Playtest stability fixes are implemented for AutoWorkTable policy/runtime recovery and V2 Processing layout. Debug and Release builds are green, XML loads successfully, and static scans show the targeted stale BillStack/target-stock patterns are gone; in-game interaction/log validation remains manual.
- 2026-05-05: Processing recipe cards now show concrete ingredient availability from the cached shuttle inventory read path, current recipe progress is shown as a percentage, and the unavailable-recipe placeholder card is no longer surfaced. Debug and Release builds are green; in-game interaction/log validation remains manual.

## Follow-up - Shuttle Control V2 UI Polish

Progress:
- 2026-05-05: Started a focused V2 UI polish pass for cargo logistics link display, MainPage functional-module quick actions, player-readable system messages, and Cargo filter dialog simplification. Scope is UI/read-model/command-router wiring only; no new logistics gameplay, cargo backend mutation, holder access, or direct AssemblyState writes.
- 2026-05-05: Added CargoPage logistics link read models and rows for standard cargo, refrigerated cargo, Habitat, Medical bay, and Processing. Rows distinguish missing, disabled, needs-logistics-core, logistics-core-disabled, connected, auto-transfer-off, and pending states without adding new logistics behavior.
- 2026-05-05: Wired MainPage global module-list quick actions. Empty module slots now open the existing install menu, and installed modules open a command-backed quick action menu for replace, enable/disable, and remove while selecting the owning segment for context.
- 2026-05-05: Added a V2 message display-name resolver so system messages replace known segment/module slot and instance IDs with player-readable labels, with raw IDs retained only in DevMode tooltips.
- 2026-05-05: Simplified the Cargo bay filter dialog by hiding the humans/animals/mechs toggles, saving those compatibility flags as allowed by default, and giving the ThingFilter editor more room.

Verification:
- 2026-05-05: Static scan found no visible V2 UI strings for the removed humans/animals/mechs cargo-filter toggles.
- 2026-05-05: Static scan found no direct `Segment.Slot`/`Module.Slot` literals in V2 UI/Presentation/Commands after the message display-name resolver patch.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-05: Cargo logistics link rows are display/status only. Already implemented interactions such as refrigerated auto-transfer, medical cargo medicine access, and AutoWorkTable cargo ingredient access may show connected states; future or unimplemented cross-module behavior must show pending rather than pretending to be active.
- 2026-05-05: Cargo region pawn allow flags remain in the persisted settings model for compatibility, but V2 filter configuration will hide those toggles and save them as allowed by default.

Outcome:
- 2026-05-05: Shuttle Control V2 UI polish pass is implemented. Cargo logistics now explains cross-module link status without adding gameplay, MainPage global module shortcuts use existing command/router boundaries, message rows avoid player-facing raw slot IDs, and cargo filter configuration focuses on ThingFilter while defaulting pawn allow flags to allowed. Debug and Release builds are green; in-game interaction/log validation remains manual.

## Follow-up - Shuttle Control V2 Text Cleanup

Progress:
- 2026-05-05: Started a V2 user-facing text cleanup pass. Scope is C# UI/read-model-builder/action-router text presentation only: decode unreadable Unicode escapes, move long player-facing tooltip prose to Keyed translations where practical, and remove developer-only terms from visible tooltips. No gameplay logic, command semantics, cargo backend, runtime state, or page layout changes are in scope.
- 2026-05-05: Decoded `\uXXXX` C# string escapes under `Source/UI/V2` and `Source/Presentation` into source-readable UTF-8 text.
- 2026-05-05: Moved long V2 tooltips for AutoWorkTable current recipe/policy, cargo filter dialogs, load/queued-load dialogs, Habitat joy config, and medical admission into English/Simplified Chinese Keyed translations.
- 2026-05-05: Reworded player-facing V2 tooltips and selected command/result translations to avoid developer-only terms such as backend, holder, runtime state, command boundary, read model, BillStack, Bill_Production, ThingOwner, and ThingDef. Code comments and internal identifiers may still use those terms.

Verification:
- 2026-05-05: Static scan over `Source/UI/V2` and `Source/Presentation` found no remaining `\uXXXX` Unicode escapes.
- 2026-05-05: Static key coverage check found all `CT_Shuttle_*` keys referenced by V2/Presentation C# in both English and Simplified Chinese Keyed files.
- 2026-05-05: `XmlDocument.Load` parsed all language XML files after the text cleanup.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-05: Short labels may remain in `T("中文", "English")` for now, but they should be source-readable UTF-8 text rather than `\uXXXX` escapes.
- 2026-05-05: Long explanatory player-facing tooltips should prefer Keyed XML entries, especially for AutoWorkTable, Cargo filter, Medical admission, and queued/load cargo windows.
- 2026-05-05: Existing translation key names are not renamed even if they contain architectural terms; only displayed values are rewritten, avoiding churn in command and UI call sites.

Outcome:
- 2026-05-05: Shuttle Control V2 user-facing text is now source-readable and less developer-facing. Long tooltip prose lives in Keyed XML where practical, Chinese/English key coverage is static-checked, and Debug/Release builds are green. In-game untranslated-key/log validation remains manual.

## Follow-up - Module Def Cleanup And Medical Bay Tiers

Progress:
- 2026-05-05: Started a Def-focused cleanup pass to remove currently non-functional support/scanner modules from player installation lists, expand Medical Bay modules into I-IV tiers aligned with Habitat naming, and align recreation module names with Habitat tier naming. Scope is Def/translation/display data only unless build validation reveals unavoidable reference fixes.
- 2026-05-05: Added a `playerInstallable` module-def flag and applied it to the legacy support/scanner module defs. V2 install menus and assembly command handlers now reject those compatibility-only defs while keeping the defs/classes loadable for old saves and existing installed records.
- 2026-05-05: Expanded Medical Bay from a single module into Medical Bay Module I-IV defs using the existing medical bay module capability path. Higher tiers add patient slots and passive comfort tuning only; stabilization and automatic treatment remain disabled.
- 2026-05-05: Renamed recreation module labels, DefInjected translations, job reports, thought labels, and V2 crew status text to the Recreation Module I-IV / 娱乐模块 I-IV naming style while preserving existing `CT_Shuttle_RecreationRoom_*` defNames for save compatibility.

Verification:
- 2026-05-05: `XmlDocument.Load` parsed all Defs and language XML files after the module cleanup/tier naming changes.
- 2026-05-05: Static scan confirms `CT_Shuttle_SupportModule` and `CT_Shuttle_ScannerModule` remain only as hidden compatibility defs/classes/translations and are marked `playerInstallable=false`.
- 2026-05-05: Static scan found no remaining player-visible `recreation room`, `娱乐室`, or `Medical Monitoring Bay` strings in Defs/Languages/Source.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Debug -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-05: Supporter/scanner cleanup should remove player-facing module defs rather than adding placeholder gameplay. Existing save compatibility risks must be checked by searching all references before deleting or renaming defNames.
- 2026-05-05: Medical Bay tier expansion should reuse the existing Medical Bay module capability path instead of adding new medical gameplay.
- 2026-05-05: Support/scanner defs are not physically deleted in this pass because old saves or old installed assemblies may still reference their defNames. They are hidden from installation/replacement instead, and direct install/replace commands return a localized "not installable" failure.
- 2026-05-05: Recreation module defNames stay as `CT_Shuttle_RecreationRoom_*` for save compatibility, but all player-visible names use module-tier wording.

Outcome:
- 2026-05-05: Support/scanner modules are no longer player-installable, Medical Bay now has I-IV tiers, and recreation naming is aligned with Habitat-style module tiers. Debug/Release builds are green; in-game Def browser/install-menu validation remains manual.
