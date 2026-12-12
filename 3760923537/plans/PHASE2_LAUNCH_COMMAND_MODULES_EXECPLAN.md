# PHASE2_LAUNCH_COMMAND_MODULES_EXECPLAN

## Purpose / Big Picture

Phase 2 adds the first launch-command-aware built-in modules after the low-risk
profile-only module work:

- Landing Stabilizer V1
- Advanced Navigation Module V1
- Communications Module V1

The player-facing outcome is a shuttle that can express clearer launch command
capabilities through installed modules: bad-weather launch handling, advanced
navigation capability, and secure communications capability. These modules may
affect profile, readiness issues, launch validation, UI/read-model display, and
controlled command flow, but they do not add runtime ticking behavior or durable
module runtime state.

This plan is intentionally narrow. It builds on the current electric shuttle
architecture, where launch starts from shuttle-owned UI/command flow, validation
runs through `ShuttleLaunchValidator`, energy truth lives in
`ShuttleRuntimeState.Power.StoredEnergyWd`, and cargo truth remains behind the
cargo backend.

## Scope

This phase includes:

- Add built-in def classes and XML defs for the three modules.
- Derive static command/launch capabilities from installed module defs.
- Surface those capabilities in `ShuttleProfile` and `ShuttleControlReadModel`.
- Add launch readiness or validation rules only through the existing launch
  validation path.
- Keep module installation, replacement, and removal behind the existing command
  and assembly mutation boundaries.
- Update `Source/CMC_Shuttle_Extension.csproj` for any new C# files.
- Update this ExecPlan after each milestone with implementation and verification
  results.

This phase does not include:

- Runtime tick behavior.
- New durable `ModuleRuntimeState` payload.
- Autopilot.
- Direct recall, teleport, or remote launch.
- Crew jobs, seating, pilot assignment, or pawn AI.
- Cargo backend rewrites.
- Third-party extension API.
- Shield, weapon, workbench, drone, hygiene, or external integration modules.
- Copying or restoring old Backup controller/UI/cargo/refuelable/vanilla launch
  architecture.

## Non-goals

- Do not make modules auto-install after shuttle construction.
- Do not persist `ShuttleProfile`.
- Do not move cargo truth into `AssemblyState`, `ShuttleProfile`, or
  `RuntimeState`.
- Do not make `CompRefuelable`, `CompLaunchable`, RimWorld grid power, or UI
  state a shuttle energy source of truth.
- Do not add a generic public module API for modders.
- Do not use reflection, `Activator.CreateInstance`, `Assembly.Load`, or
  `Type.GetType`.
- Do not implement low-level weather simulation, pathfinding replacement, or
  world targeting rewrites unless a validator hook needs to read an existing
  RimWorld flag.

## Architecture Constraints

- `AssemblyState` only saves installed topology and static per-instance
  configuration.
- `ShuttleProfile` is a derived cache and is not persisted.
- `RuntimeState` remains the durable place for live values such as stored drive
  charge and launch cooldown. This batch must not add runtime tick or new
  `ModuleRuntimeState` payload.
- Cargo truth stays in the cargo backend / transporter flow. It must not enter
  `AssemblyState`, `ShuttleProfile`, or `RuntimeState`.
- Launch validation must happen through `ShuttleLaunchValidator`, profile
  capability, and readiness/profile issues. Do not bypass this with launch
  service shortcuts.
- `ElectricShuttleLaunchService` should not hardcode module logic. It executes
  the validated launch transaction.
- UI reads through read model / read port / snapshots and writes only by command.
  UI must not directly write `AssemblyState` or `RuntimeState`.
- The command write path must not be bypassed. Installation/removal/replacement
  still goes through `ShuttleAssemblyCommandHandler` and
  `ShuttleAssemblyMutationController`.
- Communications Module V1 must not implement direct recall, teleport, or remote
  launch.
- Advanced Navigation Module V1 must not implement autopilot and must not bypass
  the cockpit requirement.
- Landing Stabilizer V1 may only exempt explicit weather/environment launch
  restrictions. It must not bypass roof, cargo, energy, cooldown, destination,
  world-path, or transfer validation.
- Backup code is behavior reference only. Do not directly copy old architecture
  or reintroduce vanilla `CompLaunchable` / `CompRefuelable` launch ownership.
- Do not open third-party API surface in this phase.
- Do not use reflection, `Activator.CreateInstance`, `Assembly.Load`, or
  `Type.GetType`.
- Do not implement shield, weapon, workbench, drone, hygiene, or other external
  integration behavior.

## Backup Reference Policy

Backup is allowed only as historical behavior reference. Any idea taken from
Backup must be re-expressed in the current architecture:

- UI intent flows through command handlers.
- Profile remains a derived typed cache.
- Durable live state remains in `ShuttleRuntimeState`.
- Cargo truth remains behind the cargo backend.
- Launch checks live in `ShuttleLaunchValidator` or profile/readiness issue
  generation.
- The launch service remains a transaction executor.

Relevant Backup material reviewed for this plan:

- `Docs/Backup/ARCHITECTURE_NOTES_SHUTTLE.md`: confirms the original
  Assembly/Profile/Runtime layering and mentions launch range modifiers plus
  comms capability.
- `Docs/Backup/ARCHITECTURE_OVERVIEW_SHUTTLE.md`: confirms module-declared
  capabilities, UI command boundary, and historical launch bridge ideas.
- `Source/Backup/PassengerShuttle/CompShuttle.cs`: old shuttle weather and game
  condition launch blockers via `preventsShuttleLaunch` and
  `preventShuttleLaunch`.
- `Source/Backup/PassengerShuttle/CompLaunchable.cs`: old vanilla launch gates
  for roof, fuel, mass, cooldown, range, and destination targeting. These are
  reference only and must not be restored as launch ownership.
- `Source/Backup/Assembly.CSharp/Assembly-CSharp/RimWorld/CompPilotConsole.cs`:
  Odyssey gravship references for range display and
  `RequiresSignalJammerToReach`.
- `Source/Backup/PassengerShuttle/WorldObjects.xml`: examples of
  `requiresSignalJammerToReach` world objects.
- `Source/Backup/ModularShuttle/Bridges/LaunchBridge.cs` and
  `Source/Backup/ModularShuttle/Runtime/LaunchSystem.cs`: old separation ideas
  for launch shape/live state, but Phase 2 must not add a runtime tick system.

## Files and Components

- `Source/Defs/ShuttleLandingStabilizerModuleDef.cs`: proposed static def class
  for bad-weather launch stabilization.
- `Source/Defs/ShuttleAdvancedNavigationModuleDef.cs`: proposed static def class
  for advanced navigation capability. It should be a capability flag first, not
  an autopilot or crew-rule implementation.
- `Source/Defs/ShuttleCommunicationsModuleDef.cs`: proposed static def class for
  field communications / secure signal capability.
- `Source/Defs/ShuttleModuleType.cs` and
  `Source/Defs/ShuttleModuleTypeCatalog.cs`: only update if a milestone chooses
  new module type IDs. Prefer existing `navigation` and `support` compatibility
  unless a dedicated slot type is needed for UI clarity.
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml` or a new focused XML file under a
  suitable `Defs` subfolder: stable module defs. Def names should not be
  temporary.
- `Source/Profile/Sections/CommandProfile.cs`: preferred home for static
  command/launch capabilities such as landing stabilizer, advanced navigation,
  and communications.
- `Source/Profile/ShuttleProfileBuilder.cs`: derives capabilities from installed
  module defs. It must not create runtime state or mutate assembly topology.
- `Source/Profile/Contributors/*.cs`: optional if the implementation follows the
  existing built-in contributor pattern for each module.
- `Source/Profile/Extensions/IShuttleProfileContributionSink.cs`: only update if
  the contributor pattern needs narrow capability methods.
- `Source/AssemblyState/ShuttleAssemblyReadinessValidator.cs`: only for
  assembly-topology readiness issues. Do not put live weather or destination
  checks here.
- `Source/Launch/ShuttleLaunchValidator.cs`: final launch gate for weather,
  destination, signal, roof, cargo, cooldown, energy, and runtime prelaunch
  validation.
- `Source/Launch/ShuttleWorldTargetingService.cs`: hover/click validation should
  mirror any destination capability gate that `ShuttleLaunchValidator` enforces.
- `Source/Launch/ElectricShuttleLaunchService.cs`: should not need module logic.
  Changes here are a design smell for this phase.
- `Source/UI/ShuttleControlReadModel.cs`: expose capability booleans and compact
  launch-command status fields.
- `Source/UI/Dialog_ShuttleControl.cs`: display capabilities and readiness issues
  through the read model only.
- `Source/Commands/*.cs`: only touched if a milestone adds a narrow controlled
  command. No direct UI state mutation.
- `Source/CMC_Shuttle_Extension.csproj`: include any new C# files.

## Milestones

### M1: Landing Stabilizer V1

Goal: add an installed-module capability that allows launch through explicit
bad-weather / launch-blocking environmental conditions, without bypassing any
other launch safety rule.

- Def class / XML def:
  - Add `ShuttleLandingStabilizerModuleDef`.
  - Add stable XML def `CT_Shuttle_LandingStabilizerModule`.
  - Recommended first install compatibility: support segment / support or
    optional slot. Do not auto-install.
- Profile section / capability:
  - Prefer `CommandProfile.HasLandingStabilizer` or an equivalent explicit
    command/launch capability.
  - The capability is derived only from installed module defs.
  - Missing module defs do not contribute capability.
- LaunchValidator impact:
  - Yes.
  - Add a centralized check for `WeatherDef.preventsShuttleLaunch` and active
    `GameConditionDef.preventShuttleLaunch`, using Backup only as behavior
    reference.
  - If the profile has landing stabilizer capability, exempt only those explicit
    weather/environment blockers.
  - Do not exempt roof, cargo loading, cargo mass, destination validity, world
    path, signal restrictions, cooldown, energy quote, stored energy, or module
    runtime prelaunch validation.
- UI/read model impact:
  - Show landing stabilizer capability in control read model / status summary.
  - Show the weather/environment launch issue through the normal launch failure
    path or profile/readiness diagnostics if the shuttle is blocked.
- Backup reference:
  - `Source/Backup/PassengerShuttle/CompShuttle.cs` for old weather/game
    condition blockers.
  - `Source/Backup/PassengerShuttle/CompLaunchable.cs` only to confirm which
    other launch gates must remain separate and non-exempt.
- Verification commands:

```powershell
rg "LandingStabilizer|landing-stabilizer|CT_Shuttle_LandingStabilizerModule|HasLandingStabilizer|preventShuttleLaunch|preventsShuttleLaunch" Source Defs
rg "ShuttleLaunchValidator|ShuttleWorldTargetingService|ElectricShuttleLaunchService" Source/Launch
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
rg "Compile Include=.*LandingStabilizer" Source/CMC_Shuttle_Extension.csproj
```

- Manual tests:
  - In normal weather without the module, confirm launch behavior remains
    unchanged.
  - In weather or game condition that prevents shuttle launch, confirm launch is
    blocked without the module.
  - Install landing stabilizer, confirm only that weather/environment blocker is
    exempted.
  - Put shuttle under a roof, exceed cargo capacity, drain energy, or trigger
    cooldown and confirm those failures still block launch.
  - Save/load and confirm capability is rebuilt from the installed module.

### M2: Advanced Navigation Module V1

Goal: add an advanced navigation capability flag for future low-crew or advanced
launch-rule work, without implementing autopilot and without bypassing cockpit
or existing launch safety.

- Def class / XML def:
  - Add `ShuttleAdvancedNavigationModuleDef`.
  - Add stable XML def `CT_Shuttle_AdvancedNavigationModule`.
  - Recommended first install compatibility: cockpit/navigation slot or other
    explicit navigation-compatible slot. Do not auto-install.
- Profile section / capability:
  - Prefer `CommandProfile.HasAdvancedNavigation`.
  - This V1 should not duplicate the Phase 1 Navigation Computer range/cooldown
    contribution. Routine range/cooldown remains in `FlightProfile` via
    `CT_Shuttle_NavigationComputerModule`.
  - If no active crew-rule gate exists when implemented, V1 should still wire
    the capability and UI/read model display, but must not invent a hidden crew
    requirement just to make the module matter.
- LaunchValidator impact:
  - Maybe, and only through explicit launch-rule checks.
  - It must not bypass `cockpit-required`, destination validity, path
    validation, roof, cargo, energy, cooldown, or signal restrictions.
  - If a crew or command readiness rule is introduced later, advanced navigation
    may participate only as a profile capability read by `ShuttleLaunchValidator`.
- UI/read model impact:
  - Show advanced navigation capability in shuttle control status.
  - If launch targeting uses an advanced diagnostics/status line, it should read
    profile/read-model data and remain informational.
- Backup reference:
  - `Docs/Backup/ARCHITECTURE_NOTES_SHUTTLE.md` for the historical idea that
    navigation is a profile capability.
  - `Source/Backup/Assembly.CSharp/Assembly-CSharp/RimWorld/CompPilotConsole.cs`
    for range/destination label behavior only. Do not copy targeter ownership.
- Verification commands:

```powershell
rg "AdvancedNavigation|advanced-navigation|CT_Shuttle_AdvancedNavigationModule|HasAdvancedNavigation|autopilot|Autopilot" Source Defs
rg "cockpit-required|HasCockpit|ShuttleLaunchValidator|ShuttleWorldTargetingService" Source/Launch Source/Profile Source/UI
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
rg "Compile Include=.*AdvancedNavigation" Source/CMC_Shuttle_Extension.csproj
```

- Manual tests:
  - Install advanced navigation and confirm the capability appears in the UI.
  - Remove/replace it and confirm the capability disappears after profile
    rebuild.
  - Confirm a shuttle without cockpit still fails `cockpit-required` even if
    advanced navigation is installed.
  - Confirm normal launch validation, energy quote, cargo checks, roof checks,
    cooldown, and path validation remain unchanged.
  - Save/load and confirm the capability is rebuilt from installed module defs.

### M3: Communications Module V1

Goal: add a field communications / secure signal capability that can support
launch validation and UI display without implementing recall, teleport, or
remote launch.

- Def class / XML def:
  - Add `ShuttleCommunicationsModuleDef`.
  - Add stable XML def `CT_Shuttle_CommunicationsModule`.
  - Recommended first install compatibility: support segment / support or
    optional slot. Do not auto-install.
- Profile section / capability:
  - Prefer `CommandProfile.HasCommunications` plus a clearly named secure-signal
    capability if the implementation needs to distinguish comms display from
    signal-gated destinations.
  - Capability is static and derived only from installed module defs.
- LaunchValidator impact:
  - Yes, if Communications V1 is used to satisfy RimWorld/Odyssey
    `RequiresSignalJammerToReach`.
  - The existing `ShuttleLaunchValidator` and `ShuttleWorldTargetingService`
    both check signal-jammer-gated destinations. Any communications capability
    change must update both paths consistently.
  - Do not treat communications as permission for remote launch, recall, direct
    teleport, or destination/path bypass.
- UI/read model impact:
  - Show communications capability in shuttle control status.
  - Targeting hover should make signal-gated destination failure/success
    understandable.
- Backup reference:
  - `Source/Backup/Assembly.CSharp/Assembly-CSharp/RimWorld/CompPilotConsole.cs`
    for `RequiresSignalJammerToReach` behavior.
  - `Source/Backup/PassengerShuttle/WorldObjects.xml` for signal-gated world
    object examples.
  - `Docs/Backup/ARCHITECTURE_OVERVIEW_SHUTTLE.md` for comms as a module
    capability, not host hardcoding.
- Verification commands:

```powershell
rg "Communications|Communication|Comms|Signal|CT_Shuttle_CommunicationsModule|HasCommunications|RequiresSignalJammerToReach" Source Defs
rg "Destination requires a signal jammer|RequiresSignalJammerToReach" Source/Launch
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
rg "Compile Include=.*Communications" Source/CMC_Shuttle_Extension.csproj
```

- Manual tests:
  - Without communications, target a signal-gated destination and confirm launch
    targeting and final validation both reject it.
  - Install communications and confirm only that signal-gated destination rule is
    satisfied.
  - Confirm ordinary destination validity, world path, roof, cargo, cooldown, and
    energy checks still block normally.
  - Confirm there is no recall, remote launch, or teleport UI command.
  - Save/load and confirm capability is rebuilt from the installed module.

### M4: Phase 2 Review + Launch Smoke Test

Goal: verify the three modules together and confirm the launch command path
remains architecture-compliant.

- Def class / XML def:
  - Confirm all three new def classes are included in the csproj.
  - Confirm XML def names are stable:
    - `CT_Shuttle_LandingStabilizerModule`
    - `CT_Shuttle_AdvancedNavigationModule`
    - `CT_Shuttle_CommunicationsModule`
- Profile section / capability:
  - Confirm capability fields are derived from installed modules and vanish after
    removal/replacement.
  - Confirm missing module defs do not contribute capability and are surfaced as
    missing installed module issues.
- LaunchValidator impact:
  - Confirm all module-sensitive gates flow through `ShuttleLaunchValidator`.
  - Confirm `ElectricShuttleLaunchService` has no module-specific branches.
- UI/read model impact:
  - Confirm shuttle control UI displays enough capability/status information to
    smoke test without adding frequent log spam.
- Backup reference:
  - Confirm any behavior borrowed from Backup has been rewritten against current
    profile/read model/command/validator boundaries.
- Verification commands:

```powershell
rg "CT_Shuttle_LandingStabilizerModule|CT_Shuttle_AdvancedNavigationModule|CT_Shuttle_CommunicationsModule" Source Defs
rg "HasLandingStabilizer|HasAdvancedNavigation|HasCommunications|RequiresSignalJammerToReach|preventShuttleLaunch|preventsShuttleLaunch" Source
rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile
rg "ShuttleModuleRuntimeStateBucket|IShuttleModuleRuntimeState|TickInterval" Source/Profile Source/Defs Defs
rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source
rg "CompLaunchable|CompRefuelable" Source/Launch Source/Profile Source/UI Source/Commands
dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

- Manual tests:
  - New shuttle with no Phase 2 modules: UI opens, installation works, and launch
    safety remains unchanged except for any intentional new weather/signal gate.
  - Install each module individually and confirm only its intended capability
    appears.
  - Remove/replace each module and confirm capability and launch behavior rebuild.
  - Exercise launch targeting and final confirm launch for normal destination,
    bad-weather/environment blocker, signal-gated destination, roofed shuttle,
    insufficient energy, pending cargo, over-capacity cargo, cooldown, and no
    world path.
  - Save/load after installation and confirm all capabilities rebuild from
    `AssemblyState`.

## Verification

Plan-only verification for this file:

```powershell
Test-Path plans\\PHASE2_LAUNCH_COMMAND_MODULES_EXECPLAN.md
rg "PHASE2_LAUNCH_COMMAND_MODULES_EXECPLAN|Landing Stabilizer V1|Advanced Navigation Module V1|Communications Module V1|Backup Reference Policy" plans\\PHASE2_LAUNCH_COMMAND_MODULES_EXECPLAN.md
```

Implementation verification for each milestone is listed under the milestone.
Run Release build when local RimWorld / Unity / Harmony references are present:

```powershell
dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Success means:

- No `ShuttleProfile` persistence was added.
- No module runtime payload or tick was added.
- No reflection or class-name activation was introduced.
- Launch module behavior remains in profile/readiness/validator/read-model or
  command boundaries.
- Cargo truth remains in the cargo backend.

## Progress

- [x] Created this ExecPlan.
- [x] M1: Landing Stabilizer V1.
- [ ] M2: Advanced Navigation Module V1.
- [ ] M3: Communications Module V1.
- [ ] M4: Phase 2 review + launch smoke test.

## Surprises & Discoveries

- Active `ShuttleLaunchValidator` already blocks
  `RequiresSignalJammerToReach`, and `ShuttleWorldTargetingService` mirrors that
  for hover/click targeting. Communications V1 must update both paths if it
  satisfies secure-signal destinations.
- Active launch validation does not yet appear to check weather/game-condition
  shuttle launch blockers. Backup `CompShuttle` shows the old
  `preventsShuttleLaunch` / `preventShuttleLaunch` behavior that Landing
  Stabilizer V1 can reintroduce through the current validator.
- `CommandProfile` currently only stores cockpit capability. It is the smallest
  natural home for Phase 2 command/launch capability flags. If the section grows
  beyond simple command capabilities, a later `LaunchProfile` or dedicated
  command capability section may be warranted.
- `ShuttleModuleTypeCatalog` currently has no dedicated communication or
  stabilizer module type. M1 and M3 should prefer support/optional compatibility
  unless dedicated slot types are explicitly needed.
- M1 confirmed the active RimWorld shuttle weather restriction path uses
  `WeatherDef.preventsShuttleLaunch` and active
  `GameConditionDef.preventShuttleLaunch`. The new policy mirrors only those
  explicit launch blockers.

## Decision Log

- 2026-04-28: Use Backup only as behavior reference. The active architecture has
  already moved away from vanilla `CompLaunchable`/`CompRefuelable` as launch
  and energy ownership.
- 2026-04-28: Prefer `CommandProfile` for Phase 2 capability booleans because
  these modules are command/launch capabilities rather than live runtime systems.
- 2026-04-28: Landing Stabilizer V1 may exempt only explicit weather and game
  condition launch blockers. All other launch gates remain mandatory.
- 2026-04-28: Implement Landing Stabilizer V1 as a `CommandProfile`
  capability (`StabilizesAdverseWeather`) derived from installed module defs.
  The module uses the existing support module type/slot compatibility instead
  of adding a new slot taxonomy for one Phase 2 capability.
- 2026-04-28: Add a narrow `ShuttleLaunchEnvironmentPolicy` used by
  `ShuttleLaunchValidator`. It checks only origin-map weather/game-condition
  launch blockers and is bypassed only by the landing stabilizer capability.
- 2026-04-28: Advanced Navigation Module V1 is a capability flag and UI/read
  model feature unless an explicit launch rule already exists to consume it. It
  does not implement autopilot and does not bypass cockpit.
- 2026-04-28: Communications Module V1 may satisfy secure-signal destination
  gating if implemented, but it does not add recall, teleport, remote launch, or
  direct world-object control commands.

## Outcome / Handoff

M1 is implemented. Landing Stabilizer V1 adds the stable def
`CT_Shuttle_LandingStabilizerModule`, derives
`CommandProfile.StabilizesAdverseWeather` from installed module defs, displays
the capability through the shuttle control read model/UI, and routes the
weather/game-condition launch gate through `ShuttleLaunchValidator`.

No runtime tick, module runtime payload, durable runtime state, cargo truth
change, command bypass, or `ElectricShuttleLaunchService` transaction change was
introduced. The next implementation turn may start with M2: Advanced Navigation
Module V1.
