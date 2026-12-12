# Weapon Reload Map Supply And Unified Combat Settings ExecPlan

## Purpose / Big Picture

Fix the remaining shuttle weapon reload gap by allowing a colonist to haul compatible ammunition from the map to a landed shuttle, and add an automatic-loader-only top-off threshold with a default of 20 loaded ammo units. Keep combat balance settings centralized without collapsing global tuning into per-shuttle runtime state.

## Scope

- Add a read-only manual reload plan containing the selected weapon module, compatible ammo `ThingDef`, requested count, and work ticks.
- Let the reload WorkGiver find, reserve, carry, and consume compatible map ammunition through a Pawn Job.
- Keep carried-ammo consumption separate from shuttle cargo broker consumption.
- Add a global configurable automatic top-off threshold, default 20 ammo units.
- Trigger top-off only when an enabled ammo-loader module exists and per-weapon automatic reload is enabled.
- Verify the existing global shield recharge and radius multipliers remain in the unified combat tuning settings and continue to feed authoritative shield calculations.
- Preserve per-shuttle selected shield radius and Surface Shield recharge-speed runtime values as instance-specific operator settings.

## Non-Goals

- Do not change weapon Def names, magazine capacities, ammunition Defs, visuals, sounds, or projectile design.
- Do not make Pawn hauling an automatic-loader requirement or let a Pawn execute automatic top-off requests.
- Do not scan the map from the weapon tick pipeline.
- Do not directly mutate shuttle cargo holders, transporter contents, or cargo backend internals.
- Do not change cargo load/unload transactions, holder transfer, launch, arrival, rollback, or recovery.
- Do not replace per-shuttle shield runtime settings with global persisted values.
- Do not add a general-purpose job, combat, settings, or resource manager.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/Weapon/ReloadStateMachine.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`
- `plans/COMBAT_TUNING_SETTINGS_PHASE2_EXECPLAN.md`

## Architecture Constraints

- The manual reload plan is a detached read result; it is not saved into `ShuttleProfile` or `RuntimeState`.
- The Pawn Job owns map search, reservation, hauling, and the carried stack lifecycle.
- `ShuttleWeaponReloadService` remains reload-state authority and consumes ammunition through a narrow `IShuttleAmmoSource` implementation.
- Cargo-backed reloads continue through `IShuttleCargoResourceBroker`; the map-haul path must not reach into cargo owners.
- UI settings write `ModSettings`; runtime weapon and shield code reads sanitized effective settings.
- Loaded ammo and active reload ownership remain in `ShuttleWeaponAmmoState`; shield HP/cooldown and per-instance radius/recharge selections remain in their existing runtime buckets.

## Touched Files

- `Source/Runtime/Modules/Weapon/ShuttleWeaponManualReloadPlan.cs`: detached manual reload query result.
- `Source/Runtime/Modules/Weapon/ShuttlePawnCarriedAmmoSource.cs`: exact carried-stack ammo source.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponAutomaticTopOffPolicy.cs`: pure threshold policy.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponBurstExecutor.cs`: immediate post-shot threshold request.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs`: plan quoting, carried-source completion, top-off request gate, and throttled manual fallback.
- `Source/Runtime/Modules/Weapon/ShuttleRuntimeWeaponCommandService.cs`: candidate selection and claim validation against the carried ammo Def.
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`: narrow plan/claim/completion forwarding.
- `Source/Core/ShuttleController.WeaponReloadJobs.cs`: controller-facing plan and carried-ammo Job endpoints.
- `Source/AI/Weapon/ShuttleWeaponReloadWorkUtility.cs`: map ammo lookup at WorkGiver cadence.
- `Source/AI/Weapon/WorkGiver_ReloadShuttleWeapon.cs`: create two-target hauling Jobs.
- `Source/AI/Weapon/JobDriver_ReloadShuttleWeapon.cs`: reserve, carry, claim, work, consume, and safely drop leftovers.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTickPipeline.cs`: request automatic top-off only after a burst is no longer active.
- `Source/Settings/ShuttleCombatTuningSettings.cs`: persist the top-off threshold.
- `Source/Settings/ShuttleCombatTuningSanitizer.cs`: clamp the threshold.
- `Source/Settings/ShuttleEffectiveCombatTuning.cs`: expose the effective threshold while preserving neutral default balance.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttleCombatTuningSettingsV3.cs`: render the integer threshold row.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English setting labels and tooltips.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Simplified Chinese setting labels and tooltips.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Docs/Weapon/ReloadStateMachine.md`: map-haul and automatic top-off behavior.
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`: cross-reference Milestone 4B completion.
- `plans/COMBAT_TUNING_SETTINGS_PHASE2_EXECPLAN.md`: record settings extension and shield-setting audit.

## Migration / Save-Load Risk

- No game-save Scribe label or runtime bucket changes are planned.
- Existing `ShuttleWeaponAmmoState`, shield radius, and Surface Shield recharge-speed values retain their labels and meanings.
- One new ModSettings value is added with a Scribe default of 20; older settings files load safely through the default.
- No Def names, XML Def keys, holder records, world objects, or launch payloads change.

## Implementation Plan / Milestones

### Milestone 1: Manual reload planning and map source

- Action: quote the selected compatible ammo Def/count, find a reachable stack only from the WorkGiver, and create a shuttle-plus-ammo Job.
- Prohibited: no map scans from weapon ticks and no cargo-holder access.
- Verification: static call-path audit and Release build.

### Milestone 2: Pawn hauling transaction

- Action: reserve both targets, claim the exact module/ammo pair after Job cleanup registration, carry the requested count, consume only the carried compatible stack, and drop leftovers on interruption or completion.
- Prohibited: no item destruction before the reload commit and no silent ammo substitution.
- Verification: partial-stack/manual interruption matrix plus Release build.

### Milestone 3: Automatic-loader top-off threshold

- Action: add a pure threshold policy and queue `AutoTopOff` only after bursting ends, only with auto reload enabled and an enabled ammo-loader module.
- Prohibited: Pawn Jobs must not claim `AutoTopOff` and top-off must not block firing while usable ammo remains.
- Verification: static gate audit and Release build.

### Milestone 4: Unified settings and shield audit

- Action: add the integer top-off setting to combat tuning; verify global shield recharge/radius settings already feed shield calculations; preserve instance-specific controls.
- Prohibited: no global overwrite of per-shuttle shield runtime values.
- Verification: localization XML parse/content validation and source audit of effective shield setting consumers.

### Milestone 5: Documentation and validation

- Action: update reload docs and both controlling ExecPlans, then run repository validation.
- Verification: all commands below.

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

No holder/cargo/launch behavior changes. Cargo-backed automatic reload remains on its existing broker path; the new source is a Pawn-carried map stack.

- Manual request with one sufficient map stack: Pawn reserves, hauls, reloads, and consumes exactly the needed count.
- Manual request with a partial stack: only carried ammo is consumed; a later Job may finish the magazine.
- Ammo stack forbidden, unreachable, destroyed, or reserved: no invalid Job or duplication.
- Job interrupted before claim/work/commit: carried ammo is dropped and no magazine ammo is granted.
- Competing shuttle state change after hauling: claim/commit fails safely and carried ammo is dropped.
- Automatic loader present, auto reload enabled, loaded ammo reaches 20: top-off request starts through the existing cargo/logistics source path.
- Automatic loader absent or disabled: threshold does not create `AutoTopOff`; Pawn manual/required-for-fire behavior remains separate.
- Advanced combat tuning disabled: threshold remains default 20; existing shield multipliers remain neutral.
- Settings changed: threshold and global shield multipliers apply without rewriting per-shuttle selected shield values.

## Progress

- [x] Audited current reload, WorkGiver, settings, and shield calculation paths.
- [x] Recorded plan and state/source boundaries.
- [x] Implement manual reload plan and map hauling.
- [x] Implement automatic-loader-only top-off threshold.
- [x] Complete settings/shield integration audit.
- [x] Build, content-validate, diff-check, and document results.

## Surprises & Discoveries

- Global shield recharge and radius multipliers already exist in `ShuttleCombatTuningSettings` and are applied at shield calculation/read boundaries.
- The Defense page controls are different data: selected per-shuttle radius and Surface Shield recharge-speed setpoint. Removing them would change instance behavior and save semantics rather than merely moving global tuning.

## Decision Log

- Interpret the requested value 20 as 20 loaded ammo units, not 20 percent, because the user described a remaining-ammo count and did not specify a percentage.
- Keep map search in the WorkGiver/Job path. Weapon ticks perform only constant-time threshold checks.
- Keep automatic top-off exclusive to enabled ammo-loader modules; Pawn Jobs may handle manual and required-for-fire requests but never `AutoTopOff`.
- Preserve local shield setpoints and keep global shield recharge/radius balance values in the existing unified combat tuning settings.
- Queue threshold top-off immediately after a successful fire cycle, but defer automatic reload start until the active Verb burst ends. Keep a 60-tick idle fallback for settings changes and already-low magazines.

## Outcome / Handoff

- Current state: implementation and automated validation complete. Pawn Jobs can haul compatible map ammo; automatic-loader top-off uses a configurable default-20 count threshold; shield global tuning ownership was verified without overwriting per-shuttle settings.
- Verification: Release build passed with 0 warnings and 0 errors. Content validation passed 168 XML files, 19 required runtime assets, and 3399 matching English/Chinese keyed entries with 0 failures. `git diff --check` passed with line-ending conversion warnings only.
- Remaining risk: the manual RimWorld matrix above still requires in-game execution, especially interruption after pickup and threshold timing around a live Verb burst.
- Next step: run the manual matrix in RimWorld before considering Milestone 4B fully release-qualified.
