# COCKPIT_MODULE_LAUNCH_REQUIREMENT

## Purpose

Make the built-in cockpit module a launch-readiness requirement without auto-installing
modules, adding runtime tick state, moving cargo truth, or persisting `ShuttleProfile`.

## Scope

- Cockpit capability is a derived profile value.
- `AssemblyState` remains the durable install topology.
- `RuntimeState` is not changed.
- Launch validation continues to use existing profile/readiness issue flow.
- No crew assignment, autopilot, pawn jobs, seating, scanner/shield/weapon/workbench behavior,
  reflection loading, or third-party API is added.

## Implementation Notes

- `CommandProfile.HasCockpit` records the derived command capability.
- Installed `ShuttleCockpitModuleDef` modules with `providesCockpit=true` set the capability.
- Missing cockpit module defs do not contribute the capability.
- When the capability is absent, profile build emits `cockpit-required` as an error.
- `BuildAssemblyReadinessIssues()` returns current profile issues for launch validation, so the
  existing launch validator blocks launch without hardcoding cockpit logic in launch execution.
- `CT_Shuttle_CockpitModule` is the single cockpit module def. The duplicate development-only
  cockpit-core def was removed so cockpit is represented by one module identity.
- `CT_Shuttle_CockpitModule` has a 200 W idle draw through `idlePowerDrawWatts`; existing power
  profile aggregation treats that as internal shuttle demand.

## Verification

- `rg "Cockpit|cockpit|CT_Shuttle_CockpitModule|HasCockpit|cockpit-required" Source Defs`
- `rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source/Core Source/AssemblyState Source/Profile`
- `rg "Activator\\.CreateInstance|Assembly\\.Load|Type\\.GetType" Source`
- `rg "CT_Shuttle_CockpitModule" Defs Source`
- `rg "Compile Include=.*ShuttleCockpitModuleDef" Source/CMC_Shuttle_Extension.csproj`
- `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Progress

- [x] Profile-only cockpit capability implemented.
- [x] Launch-readiness issue implemented.
- [x] UI projection displays cockpit capability and missing installed module defs.
- [x] Stable cockpit XML def added.
- [x] Static grep verification and Release build passed.
- [ ] Manual in-game smoke test.
