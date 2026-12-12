# PHASE1_PROFILE_MODULES_EXECPLAN

## Purpose / Big Picture

This plan defines the first batch of low-risk built-in profile-only shuttle modules:

- Standard Cargo Module V1
- Navigation Computer V1
- Propulsion Control Module V1
- Power Regulator V1
- Rapid Evacuation Module V1

The goal is to add static module capabilities that flow through `ShuttleProfile`,
profile readiness diagnostics, and shuttle UI/read models without adding runtime tick
logic, durable runtime payloads, cargo truth, or a third-party module API.

This phase is intentionally modest. It should prove that simple installed modules can
shape cargo display capacity, flight quote inputs, power charge/discharge limits, and
launch cooldown values while preserving the current electric-drive and cargo-backend
boundaries.

## Scope

- Add or extend built-in Def classes only where a module needs typed static fields.
- Add stable XML module defs for the five profile-only modules.
- Route static module contributions through the existing profile builder and built-in
  contributor path.
- Add typed profile fields only when an existing section cannot represent the new value.
- Surface useful derived values in `ShuttleControlReadModel` and `Dialog_ShuttleControl`.
- Add profile/readiness diagnostics for invalid static contribution data where useful.
- Keep launch validation on the existing flow: profile/readiness issues, flight quote,
  cargo backend checks, cooldown, stored drive charge, and module-runtime prelaunch gate.
- Update `Source/CMC_Shuttle_Extension.csproj` only for any new C# files created during
  implementation.

## Non-goals

- Do not implement runtime tick behavior for these modules.
- Do not add durable `ShuttleRuntimeState` payloads for these modules.
- Do not add module runtime systems for these modules.
- Do not move cargo truth into `AssemblyState`, `ShuttleProfile`, or `ShuttleRuntimeState`.
- Do not change cargo loading, cargo transfer, cargo job, or cargo container ownership.
- Do not implement shield, weapon, workbench, drone, autopilot, pawn job, seating, or crew
  assignment gameplay.
- Do not add external integrations or RimWorld bridge behavior.
- Do not open a third-party API.
- Do not use reflection, `Activator`, `Assembly.Load`, `Type.GetType`, or XML class-name
  activation for module behavior.
- Do not auto-install modules after construction.
- Do not use `Source/Backup` as an implementation source.

## Architecture Constraints

- `AssemblyState` only saves installation topology and static installed def references.
- `ShuttleProfile` is a derived cache and must not be persisted.
- `RuntimeState` does not participate in this batch of modules.
- Cargo truth remains in the cargo backend / transporter boundary and does not move into
  `AssemblyState`, `ShuttleProfile`, or `RuntimeState`.
- This batch adds no tick behavior and no runtime state bucket payload.
- UI reads only through read models / snapshots and must not directly write
  `AssemblyState` or `RuntimeState`.
- The command write path must not be bypassed.
- No third-party API is opened by this phase.
- No reflection, `Activator`, `Assembly.Load`, `Type.GetType`, or XML class-name activation
  may be used for module behavior.
- Shield, weapon, workbench, drone, and external integrations remain out of scope.
- Modules are not auto-installed. Required slots remain launch-readiness concerns, not
  construction autofill rules.
- Missing installed module defs contribute no capability and remain visible as existing
  profile/readiness errors.
- Any static profile contribution must be side-effect-free and must not mutate
  `AssemblyState`, `RuntimeState`, cargo backend state, host comps, or UI state.

## Files and Components

- `plans/PHASE1_PROFILE_MODULES_EXECPLAN.md`: this plan and handoff record.
- `Source/Defs/ShuttleModuleBaseDef.cs`: shared static module fields such as mass and idle
  power draw.
- `Source/Defs/ShuttleCargoModuleDef.cs`: existing cargo-region contribution def.
- `Source/Defs/ShuttleNavigationModuleDef.cs`: expected home for Navigation Computer V1
  static flight/navigation fields.
- Potential new Def classes:
  - `Source/Defs/ShuttlePropulsionControlModuleDef.cs`
  - `Source/Defs/ShuttlePowerRegulatorModuleDef.cs`
  - `Source/Defs/ShuttleRapidEvacuationModuleDef.cs`
- `Source/Defs/ShuttleModuleType.cs` and `Source/Defs/ShuttleModuleTypeCatalog.cs`: only
  touched if a milestone explicitly chooses new install slot/module type IDs instead of
  using existing cargo/navigation/support compatibility.
- `Source/Profile/ShuttleProfileBuilder.cs`: derives profile sections from installed modules.
- `Source/Profile/Contributors/*.cs`: built-in side-effect-free profile contributors.
- `Source/Profile/Extensions/IShuttleProfileContributionSink.cs`: narrow profile contribution
  write surface. It may need new methods for flight and power-regulator deltas.
- `Source/Profile/Sections/CargoProfile.cs`: cargo-region display capability.
- `Source/Profile/Sections/FlightProfile.cs`: launch quote and cooldown tuning values.
- `Source/Profile/Sections/PowerProfile.cs`: static power capacity and charge/discharge limits.
- `Source/Core/ShuttleProfile.cs`: profile section container, still non-persistent.
- `Source/UI/ShuttleControlReadModel.cs`: UI-facing read model for new derived values.
- `Source/UI/Dialog_ShuttleControl.cs`: passive display only.
- `Source/Flight/DefaultShuttleFlightEnergyCalculator.cs`: owns launch energy formula.
- `Source/Launch/ShuttleLaunchValidator.cs`: consumes existing profile/readiness/quote flow.
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml`: existing low-level module defs.
- Potential new XML file: `Defs/ProfileModules/Shuttle_ProfileModuleDefs.xml` for this batch,
  unless implementation decides to keep all basic module defs in the current modular-shuttle
  XML file.
- `Source/CMC_Shuttle_Extension.csproj`: include any new C# files.

## Milestones

### M1: Standard Cargo Module V1

Goal: provide a stable standard cargo module that increases profile cargo-region display
capacity without creating containers or moving cargo truth.

- Profile section: `CargoProfile.CargoRegionCount`; possibly no new section field.
- Def class: preferably reuse `ShuttleCargoModuleDef`; no new class unless V1 needs fields
  beyond `additionalCargoRegionCount`.
- XML def: add stable `CT_Shuttle_StandardCargoModule`. During implementation, remove or
  replace the old development cargo-latch def if it is no longer wanted.
- Launch quote / energy formula impact: no direct formula change. The module still affects
  launch quote indirectly through its structural mass and idle demand.
- UI display impact: existing cargo-region and cargo-capacity display should show the
  increased region count. Do not imply extra cargo containers.
- Readiness issues: no new mandatory launch gate. Invalid or no-op static contribution may
  produce a warning-level profile issue if useful.

Verification commands:

```powershell
rg "CT_Shuttle_StandardCargoModule|StandardCargo|additionalCargoRegionCount|CargoProfile" Source Defs
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
```

Manual test:

- Install a cargo segment and the standard cargo module.
- Confirm the module appears in the install/replace UI for compatible cargo/support slots.
- Confirm `Cargo regions` increases in the shuttle control UI.
- Confirm cargo loading still uses the cargo backend and not a profile/runtime container.
- Save/load and confirm the region count is rebuilt from installed module defs.
- Remove/replace the module and confirm the region count returns to the expected value.

### M2: Navigation Computer V1

Goal: add a navigation module that contributes static flight/navigation capability for range
or cooldown tuning without runtime navigation behavior.

- Profile section: `FlightProfile`, likely hard range cap and/or cooldown contribution.
- Def class: extend `ShuttleNavigationModuleDef` with explicit static fields such as range
  cap bonus and optional cooldown reduction. Do not store live destination state.
- XML def: add stable `CT_Shuttle_NavigationComputerModule` or update the current
  `CT_Shuttle_NavigationModule` if this becomes its final identity.
- Launch quote / energy formula impact: may affect max range by changing profile hard range
  cap. It should not duplicate the energy formula outside
  `DefaultShuttleFlightEnergyCalculator`.
- UI display impact: expose range cap and launch cooldown values in the read model/header or
  a compact profile section display.
- Readiness issues: no new mandatory launch gate unless a future product decision says
  navigation is required. Invalid static tuning may produce a warning-level profile issue.

Verification commands:

```powershell
rg "NavigationComputer|CT_Shuttle_NavigationComputerModule|NavigationModule|HardRangeCap|LaunchCooldown" Source Defs
rg "DefaultShuttleFlightEnergyCalculator|HardRangeCapTiles|LaunchCooldownTicks" Source/Flight Source/Profile Source/Launch
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
```

Manual test:

- Install the navigation computer in a compatible cockpit/navigation slot.
- Confirm the profile UI shows the navigation-derived range/cooldown value.
- Open launch targeting and confirm quote/range behavior reflects the profile value.
- Remove/replace the module and confirm the value is rebuilt from installed modules.
- Save/load and confirm no runtime state is required for the navigation contribution.

Implementation result:

- Added `ShuttleNavigationComputerModuleDef` with `rangeBonusTiles` and
  `launchCooldownFactor`.
- Added `NavigationComputerProfileContributor` and routed built-in navigation modules
  through it.
- `FlightProfile.HardRangeCapTiles` now receives the static range bonus, and
  `FlightProfile.LaunchCooldownTicks` now receives the static cooldown factor.
- The shuttle control issues/status footer displays effective range and cooldown.
- Active XML uses stable `CT_Shuttle_NavigationComputerModule` in the cockpit navigation
  slot. The older development `CT_Shuttle_NavigationModule` identity was removed because
  this branch is still in development and no migration burden is being carried.
- Verification on 2026-04-27: navigation grep found the new def/contributor/XML/csproj
  entries; profile-persistence grep had no matches; reflection grep had no matches; Release
  build passed with 0 warnings and 0 errors.

### M3: Propulsion Control Module V1

Goal: add a profile-only propulsion-control module that improves launch energy efficiency
through typed `FlightProfile` inputs.

- Profile section: `FlightProfile`, likely energy-per-tile and/or energy-per-kg-tile
  modifiers.
- Def class: `ShuttleDriveControlModuleDef` with explicit static efficiency fields.
  Implementation uses existing support install compatibility for V1 to avoid unnecessary
  module-type catalog churn.
- XML def: stable `CT_Shuttle_DriveControlModule`.
- Launch quote / energy formula impact: yes. It should reduce required energy or increase
  current-load max range by changing profile inputs consumed by
  `DefaultShuttleFlightEnergyCalculator`.
- UI display impact: expose effective energy-per-tile and energy-per-kg-tile values or a
  concise propulsion efficiency summary.
- Readiness issues: no new mandatory launch gate. Clamp invalid negative or unsafe tuning and
  surface warning-level profile diagnostics if needed.

Verification commands:

```powershell
rg "DriveControl|DriveEfficiency|energyCostFactor|loadedMassEfficiency|CT_Shuttle_DriveControlModule" Source Defs
rg "RequiredEnergyWd|MaxDistanceTilesAtCurrentLoad|DefaultShuttleFlightEnergyCalculator" Source/Flight
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
```

Manual test:

- Install the propulsion control module in a compatible support/optional slot.
- Compare launch quote required energy before and after installation at the same destination
  and cargo load.
- Confirm max distance at current load changes only through the flight calculator.
- Remove/replace the module and confirm quote values return to baseline.
- Save/load and confirm the effect is rebuilt from installed module defs.

Implementation result on 2026-04-28:

- Added `ShuttleDriveControlModuleDef` with `energyCostFactor` and
  `loadedMassEfficiencyFactor`.
- Added `DriveControlProfileContributor` and routed built-in support modules through it; the
  contributor no-ops unless the installed def is `ShuttleDriveControlModuleDef`.
- `ShuttleProfileBuilder` applies these factors to `FlightProfile.EnergyPerTileWd` and
  `FlightProfile.EnergyPerKgTileWd`. Cargo mass capacity and actual cargo mass truth are not
  changed by the drive-control contribution.
- The control UI profile/issues footer displays effective flight energy costs so smoke tests
  can compare before/after installation.
- Active XML adds stable `CT_Shuttle_DriveControlModule` in support install compatibility.
- Verification on 2026-04-28: drive-control grep found the new def/contributor/XML/csproj
  entries; required-energy grep confirmed the existing calculator path; profile-persistence
  grep had no matches; Release build passed with 0 warnings and 0 errors.

### M4: Power Regulator V1

Goal: add a profile-only power regulator that improves static internal bus charge/discharge
limits without adding live electrical runtime state.

- Profile section: `PowerProfile`, likely `MaxBatteryChargeWatts` and/or
  `MaxBatteryDischargeWatts`. Existing stored charge remains
  `ShuttleRuntimeState.Power.StoredEnergyWd`.
- Def class: `ShuttlePowerRegulatorModuleDef` with static charge/discharge bonus fields.
- XML def: stable `CT_Shuttle_PowerRegulatorModule` in `Defs/Power`.
- Launch quote / energy formula impact: no direct launch formula change. It may indirectly
  change future charge rate through `PowerSystem`, but it does not change stored charge truth.
- UI display impact: expose effective max charge/discharge limits or a compact regulator
  summary beside current power display.
- Readiness issues: no mandatory launch gate. Invalid zero/negative regulator values may
  produce a warning-level profile issue.

Verification commands:

```powershell
rg "PowerRegulator|CT_Shuttle_PowerRegulatorModule|MaxBatteryCharge|MaxBatteryDischarge|PowerProfile" Source Defs
rg "StoredEnergyWd|PowerRuntimeState|ShuttleRuntimeState" Source/Core Source/Runtime Source/Profile
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
```

Manual test:

- Install reactor, battery, and power regulator modules.
- Confirm the control UI shows effective charge/discharge limits or regulator summary.
- Confirm stored energy remains runtime truth and no new durable regulator state is saved.
- Confirm launch quote does not read regulator state directly.
- Save/load and confirm the profile contribution is rebuilt from installed module defs.

Implementation result on 2026-04-28:

- Added `ShuttlePowerRegulatorModuleDef` with `chargeRateBonusWatts`,
  `chargeEfficiencyFactor`, and optional `dischargeRateBonusWatts`.
- Added `PowerRegulatorProfileContributor`; it contributes only to existing
  `PowerProfile.MaxBatteryChargeWatts` / `MaxBatteryDischargeWatts`.
- Added explicit `power-regulator` module type and allowed it in the power segment, so the
  regulator installs through the power segment optional slot without pretending to be a
  battery or reactor.
- Active XML adds stable `CT_Shuttle_PowerRegulatorModule` under `Defs/Power`.
- `ShuttleControlReadModel` now exposes max charge/discharge limits, and the control header
  displays runtime charge/discharge telemetry against those profile limits.
- No runtime state, tick behavior, cargo behavior, launch payment, or PowerNet mutation was
  added.
- Verification on 2026-04-28: power-regulator grep found the new def/contributor/XML/type
  entries; power-profile grep confirmed the profile/UI/runtime path; profile-persistence grep
  had no matches; Release build passed with 0 warnings and 0 errors.

### M5: Rapid Evacuation Module V1

Goal: add a profile-only rapid evacuation module that reduces launch cooldown without
implementing crew jobs, seating, or evacuation actions.

- Profile section: `FlightProfile.LaunchCooldownTicks` or a small command/flight capability
  projection if display semantics need to be clearer.
- Def class: likely new `ShuttleRapidEvacuationModuleDef` with static cooldown reduction.
  Implementation may use existing support/living install compatibility for V1.
- XML def: add stable `CT_Shuttle_RapidEvacuationModule`.
- Launch quote / energy formula impact: no energy formula change. It affects launch cooldown
  timing applied after successful launch through existing launch runtime fields.
- UI display impact: show effective launch cooldown and optionally mark rapid evacuation
  capability as present.
- Readiness issues: no mandatory launch gate. Invalid cooldown tuning may produce a
  warning-level profile issue.

Verification commands:

```powershell
rg "RapidEvacuation|CT_Shuttle_RapidEvacuationModule|LaunchCooldownTicks|CooldownEndTick" Source Defs
rg "NotifyLaunchSucceeded|CooldownEndTick|LaunchCooldownTicks" Source/Launch Source/Core Source/Runtime
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
```

Manual test:

- Install the rapid evacuation module in a compatible support/living slot.
- Confirm effective launch cooldown is lower in the UI/read model.
- Launch successfully and confirm the cooldown runtime value uses the profile-derived
  cooldown.
- Remove/replace the module after arrival and confirm cooldown display returns to baseline.
- Save/load and confirm no evacuation runtime payload exists.

### M6: Phase 1 Review + Smoke Test

Goal: verify the whole profile-only batch as one static module slice.

- Profile sections: `CargoProfile`, `FlightProfile`, and `PowerProfile`; optionally
  `CommandProfile` only for capability display if needed.
- Def classes: all new Def classes must be explicit built-ins and listed in the csproj.
- XML defs: all five final module defNames must be stable and installable through existing
  UI compatibility rules.
- Launch quote / energy formula impact: only navigation and propulsion should affect quote
  inputs. The calculator remains the only owner of quote math.
- UI display impact: shuttle control read model should show enough static derived values to
  make smoke testing visible without adding logs.

Verification commands:

```powershell
rg "CT_Shuttle_StandardCargoModule|CT_Shuttle_NavigationComputerModule|CT_Shuttle_DriveControlModule|CT_Shuttle_PowerRegulatorModule|CT_Shuttle_RapidEvacuationModule" Source Defs
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "ShuttleModuleRuntimeStateBucket|IShuttleModuleRuntimeState|TickInterval" Source/Profile Source/Defs Defs
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
rg "Compile Include=.*Shuttle.*ModuleDef" Source/CMC_Shuttle_Extension.csproj
dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Manual smoke test:

- Start with a shuttle that has cockpit, reactor, and battery modules sufficient to launch.
- Install each Phase 1 module one at a time and confirm profile/UI values update.
- Save/load and confirm all values rebuild from installed module defs.
- Replace each module with another compatible module and confirm profile values update.
- Remove optional Phase 1 modules and confirm values return to baseline.
- Confirm no new runtime module state records are created for these modules.
- Confirm cargo loading/unloading still uses the cargo backend.
- Confirm launch still validates through the existing electric launch flow and spends only
  stored shuttle energy.

## Verification

Plan-only verification:

```powershell
Test-Path plans\\PHASE1_PROFILE_MODULES_EXECPLAN.md
rg "PHASE1_PROFILE_MODULES_EXECPLAN|Standard Cargo Module V1|Navigation Computer V1|Propulsion Control Module V1|Power Regulator V1|Rapid Evacuation Module V1" plans\\PHASE1_PROFILE_MODULES_EXECPLAN.md
```

Implementation verification for the future phase:

```powershell
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
rg "RuntimeState|ShuttleModuleRuntimeStateBucket|IShuttleModuleRuntimeState" Source/Profile Source/Defs Defs
rg "CT_Shuttle_StandardCargoModule|CT_Shuttle_NavigationComputerModule|CT_Shuttle_DriveControlModule|CT_Shuttle_PowerRegulatorModule|CT_Shuttle_RapidEvacuationModule" Source Defs
dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Progress

- [x] Created this ExecPlan.
- [ ] M1: Standard Cargo Module V1.
- [x] M2: Navigation Computer V1.
- [x] M3: Propulsion Control Module V1.
- [x] M4: Power Regulator V1.
- [ ] M5: Rapid Evacuation Module V1.
- [ ] M6: Phase 1 review + smoke test.

## Surprises & Discoveries

- Existing cargo module support only contributes cargo-region count. It does not create
  cargo containers and does not own cargo mass truth.
- Existing navigation and support module defs currently have no profile contribution.
- `DefaultShuttleFlightEnergyCalculator` already centralizes launch energy math, so Phase 1
  modules should change profile inputs rather than recomputing quote logic elsewhere.
- `FlightProfile` already carries hard range cap and launch cooldown values, making
  navigation, propulsion, and rapid evacuation feasible without runtime state.
- `PowerProfile` already carries max battery charge/discharge values, making a static power
  regulator feasible without a new runtime bucket.
- The current module type catalog does not include dedicated propulsion-control,
  power-regulator, or rapid-evacuation types. Implementation should choose between existing
  support/optional install compatibility and explicit new type IDs deliberately, not by
  accident.
- The existing contributor registry is explicit and non-reflective. This phase should keep it
  internal and built-in only.
- Support-type modules can host profile-only specialized defs without adding new catalog
  values when the contributor type-checks the concrete def and no-ops for plain support modules.
- Power regulator uses an explicit `power-regulator` module type because it belongs in the
  power segment and should not be disguised as battery/reactor/support install compatibility.

## Decision Log

- 2026-04-27: Phase 1 is profile-only. No module in this batch may add runtime tick behavior
  or durable runtime payloads.
- 2026-04-27: Standard cargo V1 contributes cargo-region display capacity only. Cargo backend
  ownership and cargo mass truth remain outside profile.
- 2026-04-27: Navigation and propulsion affect launch quote only by changing `FlightProfile`
  inputs consumed by `DefaultShuttleFlightEnergyCalculator`.
- 2026-04-27: Rapid evacuation affects launch cooldown profile values only. It does not add
  crew jobs, seating, evacuation actions, or autopilot.
- 2026-04-27: Power regulator affects static `PowerProfile` charge/discharge limits only.
  Stored energy remains `ShuttleRuntimeState.Power.StoredEnergyWd`.
- 2026-04-27: XML defs must name stable built-in Def classes or existing Def classes. XML must
  not name behavior classes, contributor classes, or runtime system classes.
- 2026-04-27: Because this repository is still in active development, old temporary module
  identities can be replaced during implementation when the user confirms no save migration is
  needed. Do not add compatibility scaffolding by default.
- 2026-04-27: Navigation Computer V1 uses `FlightProfile` only. It changes range cap and
  launch cooldown profile inputs, then lets the existing flight calculator, launch validator,
  and launch service consume those values normally.
- 2026-04-28: Drive Control V1 uses `FlightProfile` only. It multiplies energy-per-tile and
  energy-per-kg-tile profile inputs, then lets `DefaultShuttleFlightEnergyCalculator` handle
  required energy and current-load range. It does not alter cargo mass, cargo capacity truth,
  stored energy truth, or launch transaction order.
- 2026-04-28: Power Regulator V1 uses existing `PowerProfile` charge/discharge limit fields.
  `PowerSystem` remains the only place that turns those profile values into runtime charge
  telemetry and stored-energy changes; the regulator does not write runtime state directly.

## Outcome / Handoff

M2 Navigation Computer V1, M3 Propulsion Control Module V1, and M4 Power Regulator V1 are
implemented as profile-only built-in modules.

The next implementation turn can proceed with another Phase 1 milestone. M1 is still pending
because the implementation turns so far explicitly targeted M2, M3, and M4.
