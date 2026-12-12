# P2C Reload And Combat Extended Compatibility Design

Status update 2026-05-15: Combat Extended compatibility is out of scope for this
version of CeleTech ShuttleExtension. The active implementation supports only the
main mod's shuttle weapon runtime, ordinary ThingDef ammunition, shuttle cargo
classification, and cargo/ammo cost consumption. CE-specific assembly, XML patch,
verb, ammo, and stat integration should not be implemented from this plan unless a
future plan explicitly reopens CE support.

Date: 2026-05-14

Status: Phase 0 design only. No implementation has been made.

## 1. Executive Summary

This plan designs a shuttle weapon reload system for CeleTech ShuttleExtension and a Combat Extended compatibility path. The recommendation is:

- Implement non-CE reload ownership inside ShuttleExtension weapon runtime state.
- Keep static ammo tuning in shuttle weapon ammo defs/extensions.
- Route all UI writes through shuttle commands.
- Consume ammo through the cargo resource broker, with staged ownership for long reloads.
- Use a separate CE compatibility assembly/folder for CE-specific code and XML.
- Do not hard-reference Combat Extended from the main `CeleTech_Shuttle` assembly.
- In CE mode, let CE own actual ammo magazine and shot consumption for CE verb/gun paths; ShuttleExtension should expose a bridge/read model and avoid double consume.

Path availability:

- `E:\SteamLibrary\steamapps\common\RimWorld\Mods\[DPC]Celestial_Arsenal`: accessible.
- `D:\Document\Rimworld\Mods\CeleTechXCE_DLL`: accessible.
- Current ShuttleExtension repo: accessible.

Important current boundaries to preserve:

- `AssemblyState` owns installed topology.
- `ShuttleRuntimeState.Modules` owns durable per-module runtime payloads.
- `ShuttleProfile` is derived and not saved.
- UI reads through read models and writes through commands.
- Cargo truth stays behind cargo backend/broker boundaries.
- The hidden gun Thing in weapon runtime is a verb host, not player cargo or topology.

## 2. Source Investigation: Celestial Arsenal

### Entry Files

Main non-CE reload/ammo entry points found in Celestial Arsenal:

- `Solution/TOT_DLL_test/CompWeaponAmmo.cs`
- `Solution/TOT_DLL_test/CompBackpackAmmo.cs`
- `Solution/TOT_DLL_test/Comp_ApparelWeaponHolder.cs`
- `Solution/TOT_DLL_test/Verb_ShootWithWeaponAmmo.cs`
- `Solution/TOT_DLL_test/Gizmo_WeaponHolderUI.cs`
- Related transfer variant:
  - `CompAppWeaTransferAppPart.cs`
  - `CompAppWeaTransferWeaponAmmo.cs`
  - `Verb_ShootWithAppWeaTransferAmmo.cs`
  - `Gizmo_AppWeaTransferUI.cs`
  - `Gizmo_AppWeaTransferWeaponUI.cs`

Relevant XML entry points:

- `1.6/Defs/Weapons/Heavy/PF120RocketLauncher.xml`
- `1.6/Defs/Weapons/Heavy/Launcher_ATGM.xml`
- `1.6/Defs/Weapons/Heavy/QLUXPulseProjector.xml`

CE loading entry:

- `LoadFolders.xml`
  - `1.6/CombatExtended` is loaded only when `CETeam.CombatExtended` is active.
- `1.6/CombatExtended/Assemblies/CeleTechXCE_DLL.dll`
- `1.6/CombatExtended/Defs/*.xml`
- `1.6/CombatExtended/Patches/*.xml`

### Key Classes

Non-CE reload/ammo:

- `CompProperties_WeaponAmmo`
  - `maxMagAmmo`
  - `reloadTicks`
  - `defaultAutoSwapBack`
- `CompWeaponAmmo`
  - Stores `currentMagAmmo`.
  - Finds a worn `CompBackpackAmmo`.
  - `TryReloadFromBackpack()` transfers charges from backpack into magazine.
  - Saves `currentMagAmmo`.
- `CompProperties_BackpackAmmo`
  - Extends `CompProperties_ApparelReloadable`.
  - Adds `UseAmmo`.
- `CompBackpackAmmo`
  - Extends `CompApparelReloadable`.
  - Exposes `Charges`.
  - `ExtractAmmo()` subtracts remaining charges if `UseAmmo`.
- `CompApparelWeaponHolder`
  - Holds a weapon in a `ThingOwner<ThingWithComps>`.
  - Stores `reloadTicksLeft`.
  - Ticks reload progress.
  - Calls `FinishReloading()` then `CompWeaponAmmo.TryReloadFromBackpack()`.
  - Saves `weaponContainer`, `reloadTicksLeft`, auto-swap state, and pending holster state.
- `Verb_ShootWithWeaponAmmo`
  - Overrides `Available()` to require `currentMagAmmo > 0`.
  - On successful `TryCastShot()`, decrements `currentMagAmmo`.
  - If magazine reaches zero, requests auto-holster.
- `Gizmo_WeaponHolderUI`
  - Displays weapon name, ammo count, backpack ammo, reload seconds, and progress bar.
  - Exposes auto-swap and manual take out/put in controls.

Turret/fire-control related but not a direct reload model:

- `Building_CMCTurretGun`
- `Comp_DrawTurretBarrel`
- Turret CE replacements under CE patches.

### Where Reload State Lives

Celestial Arsenal has two separate state owners:

- Magazine count lives on the weapon Thing comp:
  - `CompWeaponAmmo.currentMagAmmo`
  - Saved as `currentMagAmmo`.
- Reload progress lives on the holder/apparel comp:
  - `CompApparelWeaponHolder.reloadTicksLeft`
  - Saved as `reloadTicksLeft`.

Backpack reserve ammo/charges use vanilla-style apparel reloadable state:

- `CompBackpackAmmo` inherits `CompApparelReloadable`.
- It uses `remainingCharges` from the base comp.

### Ammo Data Source

Non-CE:

- Magazine capacity and reload time come from `CompProperties_WeaponAmmo` on the weapon ThingDef.
- Reserve ammo comes from an apparel reloadable comp (`CompBackpackAmmo`).
- Projectile/fire data comes from normal weapon VerbProperties.

CE:

- Ammo sets, ammo defs, projectiles, reload time, and magazine capacity are provided through CE XML defs/patches.
- CE-specific runtime behavior uses `CompAmmoUser`.

### Reload Triggers

Observed triggers:

- Fire-time gate:
  - `Verb_ShootWithWeaponAmmo.Available()` prevents firing at zero magazine.
- Fire-time consumption:
  - `Verb_ShootWithWeaponAmmo.TryCastShot()` decrements `currentMagAmmo` after successful base shot.
- Auto flow:
  - At zero magazine, the verb requests the holder to holster the weapon.
  - The holder starts reload ticks when a weapon with low ammo is put into the holder.
  - On reload completion, it draws charges from backpack.
- Gizmo:
  - `Gizmo_WeaponHolderUI` controls auto-swap and manual weapon holder actions.
- Job/WorkGiver:
  - No dedicated reload `JobDriver` or `WorkGiver` was found for this specific weapon-holder reload loop.
  - The system uses comp ticking instead.
- Vanilla reloadable:
  - Separate apparel reloadable systems exist, but the custom weapon magazine reload above is comp-driven.

### Ammo Consumption

Non-CE:

- Shot consumption occurs in `Verb_ShootWithWeaponAmmo.TryCastShot()` after `base.TryCastShot()` succeeds.
- Reserve ammo consumption occurs in `CompBackpackAmmo.ExtractAmmo()` during reload completion.

This pattern is worth borrowing conceptually:

- Consume one loaded round only after a shot actually starts/succeeds.
- Consume reserve ammo at a well-defined reload commit point.
- Keep reload progress durable if the reload is long.

### UI Display

`Gizmo_WeaponHolderUI` displays:

- Held weapon label.
- Current magazine count.
- Backpack ammo/charges.
- Reload seconds via `CMC_Reloading`.
- Fillable progress bar.
- Toggle/command icons.

### Save/Load Fields

Observed fields:

- `CompWeaponAmmo`
  - `currentMagAmmo`
- `CompApparelWeaponHolder`
  - `weaponContainer`
  - `reloadTicksLeft`
  - `initialWeaponGenerated`
  - `pendingWeaponToHolster`
  - `pendingAutoSwapBack`
  - `AutoSwapEnabled`
- CE compat:
  - `CE_useSecondaryAmmo`
  - `CE_mainAmmoData`
  - `CE_secondaryAmmoProps` (field name stores secondary ammo data)
  - `AmmoData.magCount`
  - `AmmoData.selectedAmmo`

### CE Separation

Celestial Arsenal separates CE through:

- `LoadFolders.xml` conditional loading:
  - `IfModActive="CETeam.CombatExtended"`
- CE-only DLL placed under `1.6/CombatExtended/Assemblies`.
- CE-only XML defs/patches placed under `1.6/CombatExtended`.
- CE assembly hard-references `CombatExtended.dll`, but that assembly is not loaded outside the CE folder.

This is a strong pattern for ShuttleExtension.

### Borrow / Avoid

Borrow:

- Def-driven capacity and reload time.
- Magazine state per weapon/module.
- Shot consumption only after a successful shot.
- Durable reload progress.
- Simple UI display of loaded/capacity/progress.
- CE folder/DLL isolation with `IfModActive`.
- CE XML patching through CE-native patch operations.

Avoid:

- Direct UI mutation of runtime state.
- Weapon holder/apparel coupling.
- Splitting authority between weapon Thing comp and shuttle runtime state.
- Hard-coded English/Chinese UI strings.
- Direct CE hard reference in the main ShuttleExtension assembly.
- Reload state on a hidden gun comp if the shuttle runtime should own it.

## 3. Source Investigation: CeleTechXCE_DLL

### Structure

`D:\Document\Rimworld\Mods\CeleTechXCE_DLL` is a Visual Studio C# solution/project, not a complete standalone RimWorld mod folder in the inspected path. The compiled DLL is deployed into Celestial Arsenal's CE folder:

- `E:\SteamLibrary\steamapps\common\RimWorld\Mods\[DPC]Celestial_Arsenal\1.6\CombatExtended\Assemblies\CeleTechXCE_DLL.dll`

Celestial Arsenal provides the XML side:

- CE ammo defs:
  - `1.6/CombatExtended/Defs/*.xml`
- CE patches:
  - `1.6/CombatExtended/Patches/*.xml`

Therefore the effective CE compatibility package is both DLL and XML, with conditional loading controlled by Celestial Arsenal `LoadFolders.xml`.

### Hard References

The CE compat project hard-references:

- `CombatExtended.dll`
- `TOT_DLL_test.dll`
- RimWorld/Verse/Unity/Harmony assemblies

Confirmed from `CeleTechXCE_DLL.csproj`:

- `<Reference Include="CombatExtended">`
- `<Reference Include="TOT_DLL_test">`

This DLL cannot be loaded safely in a non-CE environment.

### How Non-CE Crashes Are Avoided

Celestial Arsenal avoids non-CE type load failures by:

- Keeping `CeleTechXCE_DLL.dll` inside `1.6/CombatExtended/Assemblies`.
- Loading that folder only with `IfModActive="CETeam.CombatExtended"`.
- Keeping CE XML under the same conditional folder.

This is better than putting a CE-hard-referencing DLL in the base `Assemblies` folder.

### CE Compatibility Mechanisms

Observed mechanisms:

- XML patch:
  - `CombatExtended.PatchOperationMakeGunCECompatible`
  - `PatchOperationReplace`
  - `PatchOperationAdd`
  - `PatchOperationRemove`
  - `PatchOperationConditional`
  - `PatchOperationFindMod`
  - `PatchOperationAddModExtension`
- CE Def classes:
  - `CombatExtended.AmmoSetDef`
  - `CombatExtended.AmmoDef`
  - `CombatExtended.ProjectilePropertiesCE`
  - `CombatExtended.ToolCE`
  - `CombatExtended.NonSnapTurretExtension`
- CE Comp/Verb:
  - `CompAmmoUser`
  - `CompProperties_AmmoUser`
  - `VerbPropertiesCE`
  - `Verb_LaunchProjectileCE`
  - `CombatExtended.Verb_ShootCE`
  - `Building_TurretGunCE`
- Custom CE comp:
  - `CompProperties_SecondaryAmmo`
  - `CompSecondaryAmmo`
- Custom CE gizmo/stats:
  - `GizmoSecondaryAmmoStatus`
  - `StatPart_SecondaryMagazineCapacity`
  - `StatPart_SecondaryReloadTime`
  - `StatPart_LoadedSecondaryAmmo`
  - `StatWorker_SecondaryAmmoCaliber`
  - `StatWorker_SecondaryAmmoMagazine`
- Harmony patch:
  - `HarmonyPatch_CMCProjectileChecker`

### Actual CE Ammo / Magazine / Reload Entry Points

Primary gun CE conversion uses XML:

- `CombatExtended.PatchOperationMakeGunCECompatible`
- `<Properties>` with `verbClass`, `defaultProjectile`, warmup/range/burst settings.
- `<AmmoUser>` with:
  - `magazineSize`
  - `reloadTime`
  - `ammoSet`
  - optionally `reloadOneAtATime`
  - optionally `AmmoGenPerMagOverride`
- `<FireModes>`
- CE ammo/projectile defs under `CombatExtended/Defs`.

Secondary ammo mode uses C#:

- `CompSecondaryAmmo` reads and mutates `CompAmmoUser`.
- It stores two `AmmoData` objects:
  - main ammo data
  - secondary ammo data
- It switches:
  - `CompAmmo.props`
  - `CompAmmo.CurMagCount`
  - `CompAmmo.SelectedAmmo`
  - primary verb `verbProps`
- It can trigger CE reload:
  - `CompAmmoUser.TryMakeReloadJob()`
  - `Pawn_JobTracker.StartJob(...)`

### CE Ownership

In the inspected CE compat code, CE owns the active ammo state for the equipped weapon:

- Active magazine: `CompAmmoUser.CurMagCount`
- Selected ammo: `CompAmmoUser.SelectedAmmo`
- Active ammo properties: `CompAmmoUser.props`
- Reload job: `CompAmmoUser.TryMakeReloadJob()`

`CompSecondaryAmmo` temporarily saves/restores CE ammo state for two modes, but does not replace CE as the shot consumer.

### CE Ammo/Projectile XML Pattern

Ammo set example from `6x36mm_EM.xml`:

- `<CombatExtended.AmmoSetDef>`
  - `defName`
  - `label`
  - `<ammoTypes>`
    - maps ammo ThingDef to projectile ThingDef
  - `<similarTo>`
- `<ThingDef Class="CombatExtended.AmmoDef">`
  - ammo item, category, mass/bulk, trade/crafting tags
  - `<ammoClass>`
- projectile ThingDef:
  - parent `BaseBulletCE`
  - `<projectile Class="CombatExtended.ProjectilePropertiesCE">`
  - damage, speed, armor penetration, secondary damage, EMP shield break chance
- recipes:
  - produce ammo stacks.

### CE Pitfalls Observed

- Type load:
  - CE types in `CeleTechXCE_DLL` require folder-level CE gating.
- Def load order:
  - XML patches assume CE defs and target mod defs already exist.
- Ammo set mismatch:
  - `CompSecondaryAmmo.InitData()` checks whether ammo sets are shared by comparing ammo sets.
- Verb cache:
  - `CompSecondaryAmmo.SwitchLauncher()` clears private cached verb fields through reflection after changing `verbProps`.
- Save/load:
  - CE selected ammo is saved with `Scribe_Defs.Look<AmmoDef>`.
- UI/stats:
  - CE stat parts rely on `CompSecondaryAmmo` and `CompAmmoUser`.
- Projectile/verb mismatch:
  - CE patches replace or convert verbs to `Verb_ShootCE`; wrong verb/projectile class combinations are a risk.

### Suitable Patterns for ShuttleExtension

Suitable:

- Separate CE compat assembly/folder.
- CE XML ammo set/projectile definitions.
- Use `PatchOperationMakeGunCECompatible` for hidden gun ThingDefs if CE verbs are desired.
- Treat CE `CompAmmoUser` as ammo authority in CE mode.
- Use small bridge/adapters for reading CE ammo status.

Unsuitable without adaptation:

- CE reload job assumes a pawn holder/equipped gun; shuttle hidden guns are bound to a shuttle host, not a pawn.
- Mutating `CompAmmoUser.props` on a hidden gun from the main assembly would require hard CE references or reflection.
- CE's player reload UI may not naturally apply to an internal shuttle weapon with no pawn equipment holder.

NeedsVerification:

- Whether `CompAmmoUser.TryMakeReloadJob()` can function for a shuttle-bound hidden gun with no pawn holder. Inspected code uses `compAmmo.Holder.jobs`, which implies pawn equipment/inventory.
- Whether CE `Verb_ShootCE` works correctly with `Verb_ShuttleMuzzleShoot` behavior or whether a CE-specific shuttle muzzle verb is required.

## 4. Current ShuttleExtension Weapon Architecture

### Def Structure

Main class:

- `Source/Defs/ShuttleWeaponModuleDef.cs`

Important fields:

- `weaponRole`
- `weaponDef`
- `mountCount`
- `muzzleCellOffsets`
- `firingPowerDrawWatts`
- `scanIntervalTicks`
- `warmupTicks`
- `cooldownTicks`
- `canAutoFire`
- `canAutoFireWithoutFireControl`
- `fallbackAutoFireRange`
- `canSetForcedTarget`
- `requiresScanner`
- `requiresNavigationComputer`
- `maxAmmo`

Current weapon module XML:

- `Defs/ModularShuttle/Modules/Modules_Weapons.xml`
  - `CT_Shuttle_Module_6mmPointDefense`
  - `CT_Shuttle_Module_30mmCIWS`
  - `CT_Shuttle_Module_70mmRocketLauncherSlot`

Current hidden weapon ThingDefs:

- `Defs/ModularShuttle/Runtime/Weapons_ShuttleTurrets.xml`
  - `CT_Shuttle_Weapon_6mmPointDefenseGun`
  - `CT_Shuttle_Weapon_30mmCIWSCannon`
  - `CT_Shuttle_Weapon_70mmRocketLauncher`

The rocket description already states:

- The gun Def provides static projectile and verb data only.
- Ammo, reloads, and targeting remain owned by the shuttle weapon runtime.

### Runtime State

Main class:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeState.cs`

Durable fields currently include:

- hidden `gun`
- `burstWarmupTicksLeft`
- `burstCooldownTicksLeft`
- `activePowerTicksLeft`
- `holdFire`
- `fireControlLinked`
- `fireControlMode`
- `targetPriority`
- `autoFireEnabled`
- `currentTarget`
- `forcedTarget`

Runtime-only/not saved:

- verb binding host/gun references
- muzzle cursor
- last resolved muzzle data

Module runtime bucket:

- `ShuttleRuntimeState.Modules`
- keyed by module instance ID and runtime system key.
- weapon key is `ShuttleWeaponRuntimeSystem.WeaponRuntimeSystemKey` (`"weapon"`).

### Runtime System

Main class:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs`

Behavior:

- Ensures hidden gun Thing exists.
- Binds gun verbs to the shuttle host.
- Ticks verb tracker.
- Scans targets.
- Handles forced target and auto-defense/point-defense modes.
- Runs warmup/cooldown.
- Calls `attackVerb.TryStartCastOn(...)`.
- Updates cooldown in `HandleCastComplete`.
- Adds transient firing power demand while bursting/warmup/active.

### Verb Layer

Main classes:

- `Source/Weapons/Verb_ShuttleMuzzleShoot.cs`
- `Source/Weapons/Verb_ShuttleRocketShoot.cs`
- `Source/Weapons/IShuttleMuzzleVerb.cs`

`Verb_ShuttleMuzzleShoot`:

- Keeps shuttle host as caster.
- Receives injected muzzle cell/draw position.
- Spawns vanilla projectile manually.
- Uses vanilla `Projectile.Launch`.

### Commands

Main files:

- `Source/Commands/ShuttleWeaponCommands.cs`
- `Source/Commands/ShuttleWeaponCommandHandler.cs`
- `Source/Runtime/Modules/Weapon/ShuttleRuntimeWeaponCommandService.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`

Existing commands:

- Set forced target.
- Clear forced target.
- Set hold fire.
- Set fire-control linked.
- Set fire-control mode.
- Set target priority.
- Set auto-fire.

No reload/ammo commands currently exist.

### UI / Read Models

Main files:

- `Source/Presentation/ShuttleWeaponBayReadModel.cs`
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
- `Source/UI/V2/ShuttleControlDefensePage.cs`
- `Source/UI/V2/ShuttleControlV2DefenseActionRouter.cs`

Current read model exposes weapon controls, fire-control state, forced target, labels, and summaries.

No ammo/reload UI state is currently exposed except static `TotalAmmoCapacity` from profile.

### Existing Ammo/Reload Shape

Existing hints:

- `ShuttleWeaponModuleDef.maxAmmo`
- Weapon XML comments say ammo/reloads belong to runtime.
- No loaded ammo, selected ammo, reload progress, or ammo stock state exists yet.

### Safe Integration Points

Best integration points:

- Add durable ammo/reload fields to `ShuttleWeaponRuntimeState`.
- Add ammo/reload validation and ticking to `ShuttleWeaponRuntimeSystem`.
- Add weapon reload commands to `ShuttleWeaponCommands` and handler/service.
- Extend `ShuttleWeaponBayReadModel` and Defense page read model with ammo display data.
- Add Def extension or new Defs for ammo sets and module ammo configuration.
- Use `IShuttleCargoResourceBroker` for ammo inventory queries and staged ownership.
- Add CE bridge only in a CE compat assembly/folder.

Avoid:

- Do not store ammo truth in `ShuttleProfile`.
- Do not store installed ammo topology in `RuntimeState` outside module payloads.
- Do not mutate cargo/transporter containers directly from UI or weapon system.
- Do not expose hidden gun as cargo/player equipment.
- Do not hard-reference CE in the main assembly.
- Do not bypass commands from UI.

## 5. Proposed Reload System

### A. Core Model

Add non-CE ammo/reload ownership to the weapon module runtime payload.

Recommended durable state can be implemented either directly inside `ShuttleWeaponRuntimeState` or as a nested `ShuttleWeaponAmmoState`. Since each installed weapon module already has exactly one `ShuttleWeaponRuntimeState`, direct fields are simplest for Phase 1. A nested type becomes useful if state grows.

Recommended state fields:

- `selectedAmmoDefName`
- `loadedAmmoCount`
- `magazineCapacity`
- `reloadInProgress`
- `reloadWorkDoneTicks`
- `reloadWorkTotalTicks`
- `stagedReloadAmmo`
  - `ThingOwner<Thing>` for ammo already removed from cargo for an in-progress reload.
- `reservedAmmoThingID`
  - Optional diagnostic/continuity field; only meaningful while staging/reserving one stack.
- `lastReloadFailureReason`
- `autoReloadEnabled`

Optional fields:

- `lastKnownAvailableAmmoCount`
- `lastAmmoStockScanTick`
- `lastSelectedAmmoInvalid`

Persisted state:

- Selected ammo def name.
- Loaded magazine count.
- Magazine capacity if it may be overridden by runtime; otherwise derive from Def and do not persist.
- Reload in-progress flag.
- Reload work done/total.
- Staged ammo owner.
- Last failure reason.
- Auto reload setting.

Derived state:

- Magazine capacity from module ammo config, unless a CE bridge overrides display.
- Reload work total from module ammo config.
- Compatible ammo list from ammo set Def.
- Ammo stock from cargo broker snapshot.
- Can fire/can reload from runtime/module/cargo availability.
- UI progress percent.

UI cache only:

- Localized ammo labels.
- Tooltip strings.
- Available stock display rows.
- CE active badge.
- Computed issue list.

CE-only state:

- CE mode should not duplicate active shot count as authoritative shuttle state.
- CE active magazine and selected ammo belong to CE `CompAmmoUser` or CE bridge.
- Shuttle runtime may keep a lightweight selected mapping/fallback for UI, but it must not independently decrement CE ammo.

Authority rule:

- Non-CE: ShuttleExtension `ShuttleWeaponRuntimeState` owns magazine, reload progress, and loaded ammo count.
- CE: CE owns active magazine and shot consumption if the weapon path is converted to CE verbs/components.
- Never let both CE and ShuttleExtension decrement ammo for the same shot.

### B. Def Design

Recommended new Defs/extensions:

- `ShuttleWeaponAmmoDef`
  - Could be a `Def` that references a real `ThingDef` ammo item.
  - Fields:
    - `ammoThingDef`
    - `projectileDef`
    - `labelKey` or label from ThingDef
    - `description`
    - `damageRole`
    - optional non-CE modifiers
- `ShuttleWeaponAmmoSetDef`
  - Fields:
    - `acceptedAmmo`
    - `defaultAmmo`
    - `fallbackProjectile`
- `ShuttleWeaponModuleAmmoExtension`
  - Attached to `ShuttleWeaponModuleDef`, or folded into `ShuttleWeaponModuleDef` in development.
  - Fields:
    - `ammoSet`
    - `defaultAmmo`
    - `magazineCapacity`
    - `reloadWorkTicks`
    - `ammoPerShot`
    - `autoReloadByDefault`
    - `ammoMassCountsInCargo`
    - `allowUnload`
    - `ceAmmoSetDefName`
    - `ceDefaultAmmoDefName`
    - `ceProjectileMap`
    - `ceReloadTime`
    - `ceMagazineSize`

Non-CE XML:

- Define ammo item `ThingDef`s for shuttle rounds if they are tangible cargo.
- Define `ShuttleWeaponAmmoDef` mapping ammo item to projectile.
- Define `ShuttleWeaponAmmoSetDef`.
- Attach ammo extension/config to existing shuttle weapon modules.

CE XML:

- Place in CE-only folder.
- Define `CombatExtended.AmmoSetDef`.
- Define `ThingDef Class="CombatExtended.AmmoDef"`.
- Define CE projectile ThingDefs with `ProjectilePropertiesCE`.
- Patch hidden shuttle gun ThingDefs with CE properties if CE path uses CE verbs.
- Patch/add CE-specific bridge comps only from CE folder.

Conditional loading:

- Prefer a `LoadFolders.xml` pattern:
  - Base content loaded always.
  - `1.6/CombatExtended` loaded only with `IfModActive="CETeam.CombatExtended"`.
- If no folder split is chosen, use `MayRequire="CETeam.CombatExtended"` and conditional patch operations, but folder isolation is safer for CE-hard DLLs.

### C. Reload Flows

#### Manual Reload

1. UI selects ammo type on the Defense/Weapon page.
2. UI sends `SetWeaponSelectedAmmoCommand` if selection changes.
3. UI sends `StartWeaponReloadCommand`.
4. Command handler validates:
   - module exists
   - module is a weapon module
   - runtime state exists
   - module is enabled or reload while disabled is explicitly allowed
   - selected ammo is compatible
   - magazine is not full
   - no reload already active
   - cargo broker can supply ammo
5. Reload service stages ammo:
   - use `IShuttleCargoResourceBroker.TryTakeFirstMatchingToOwner` or `TryTakeBatchToOwner`
   - move the required ammo into a `ThingOwner<Thing>` owned by weapon runtime state
   - do not destroy the ammo at reload start unless reload is instant
6. Runtime tick advances `reloadWorkDoneTicks`.
7. On completion:
   - increment `loadedAmmoCount` by staged count up to capacity
   - destroy staged ammo if the loaded magazine is abstract count, or keep it in a loaded-mag owner if preserving actual ammo Thing identity is required
   - clear reload flags and failure reason
   - invalidate cargo broker snapshot
8. Read model shows loaded/capacity and progress.

Recommended Phase 1 simplification:

- Treat loaded magazine as counts only.
- Destroy staged ammo on successful reload commit.
- On cancel/failure, deposit staged ammo back to cargo if possible.

#### Automatic Reload

Trigger points:

- Before starting warmup if loaded ammo is insufficient.
- After cast complete if loaded ammo reaches zero.
- When auto fire wants to shoot and magazine is empty.

Flow:

- If `autoReloadEnabled` and compatible ammo exists, start reload through the same runtime service path.
- If no ammo exists, set `lastReloadFailureReason` and expose UI issue.
- Do not start warmup/burst while empty or reloading.

#### Cancel Reload

Command:

- `CancelWeaponReloadCommand`.

Flow:

- Stop reload.
- Keep or discard partial progress based on Def policy; recommended Phase 1 resets progress.
- Return staged ammo to cargo through `IShuttleCargoResourceBroker.TryDepositFrom`.
- If deposit fails, keep staged ammo in runtime owner and expose a recoverable issue.
- Do not destroy ammo on cancel.

#### Fire Consumption

Non-CE:

- Gate `CanOperate`/`BeginBurst` on loaded ammo.
- Decrement loaded ammo only after `attackVerb.TryStartCastOn(...)` succeeds.
- Consumption count should be `ammoPerShot` or burst-aware policy:
  - For one projectile per `TryStartCastOn`, decrement per successful cast.
  - If vanilla verb internally fires multiple burst shots after start, decide whether cost is per burst or per shot. For current `HandleCastComplete`, safest first pass is per burst start with Def field `ammoPerBurst`.
  - NeedsVerification: exact callback timing relative to each burst projectile for `Verb_LaunchProjectile`.

CE:

- If CE verbs/components are active, let CE `CompAmmoUser` consume loaded ammo.
- Shuttle runtime must not decrement its non-CE `loadedAmmoCount`.
- UI should display CE state via CE bridge.

#### Save/Load

Reload in progress:

- Persist `reloadInProgress`, work done/total, selected ammo, and staged ammo owner.
- On load:
  - sanitize invalid selected ammo.
  - if staged ammo exists and reload flag is true, resume.
  - if staged ammo exists but reload flag is false, attempt recovery/deposit or expose issue.

Invalid ammo def:

- Development phase:
  - clear selected ammo to module default if possible.
  - set `lastReloadFailureReason`.
  - DevMode `WarningOnce`.

### D. UI Design

Weapon/Defense page should show:

- Current ammo type.
- Loaded / capacity.
- Reload progress.
- Available stock in shuttle cargo.
- CE active badge if CE bridge says CE controls ammo.
- Reload button.
- Cancel reload button while active.
- Optional unload button later.
- Ammo selector.
- Auto reload toggle.

Main control page weapon card:

- Small ammo status only:
  - `loaded/capacity`
  - `Reloading`
  - `No ammo`
  - CE badge if active
- Do not build heavy ammo stock/tooltips unless the weapon page is open.

Errors/issues:

- No ammo in cargo.
- Selected ammo incompatible.
- Magazine full.
- Reload already active.
- CE ammo set missing.
- CE bridge unavailable.
- Reload staging/deposit failed.

Read/write boundary:

- Read:
  - Extend `ShuttleWeaponBayReadModel` and `ShuttleDefensePageReadModel`.
- Write:
  - New shuttle weapon commands only.
  - No UI direct mutation.

### E. Job / WorkGiver Design

Recommended Phase 1:

- Do not use RimWorld vanilla reload jobs.
- Do not add pawn WorkGiver initially.
- Use shuttle runtime reload process.

Reason:

- Current shuttle weapons are internal hidden gun Things bound to a shuttle host.
- Ammo source is shuttle cargo/backend, not pawn inventory.
- The existing architecture already handles module runtime ticking and cargo staging.
- Pawn jobs would add reservation, carrying, reachability, interruption, and cargo ownership complexity before the core runtime is proven.

Possible Phase 3/4:

- Add optional pawn job for "load ammo into shuttle cargo" rather than "reload hidden weapon."
- Add WorkGiver only if design requires pawns to service internal weapon modules physically.

If a reload job is later needed:

- `JobDriver_ReloadShuttleWeaponModule`
- `WorkGiver_ReloadShuttleWeaponModule`
- Reserve shuttle host or module interaction cell.
- Reserve ammo stack if using map stockpile ammo.
- Carry ammo to shuttle.
- Transfer to cargo or staged reload owner.
- Fail if:
  - module removed
  - shuttle despawned/destroyed
  - ammo unavailable
  - pawn cannot reserve/reach
  - cargo/backend unavailable
  - reload canceled
  - selected ammo changed incompatibly

CE job:

- Do not assume CE `TryMakeReloadJob()` works for shuttle hidden guns.
- NeedsVerification: CE reload jobs expect pawn-held guns and `CompAmmoUser.Holder`.
- If CE path needs CE reload jobs, implement a CE-specific adapter in the CE compat assembly.

## 6. Proposed CE Compatibility Architecture

### Scheme A: Separate CE Compatibility Assembly / Folder

Structure:

- Main mod:
  - `Assemblies/CeleTech_Shuttle.dll`
  - no CE references
  - non-CE ammo/reload system
- CE folder:
  - `1.6/CombatExtended/Assemblies/CeleTech_Shuttle_CE.dll`
  - `1.6/CombatExtended/Defs/*.xml`
  - `1.6/CombatExtended/Patches/*.xml`
- `LoadFolders.xml`:
  - base folders always loaded
  - CE folder only when `CETeam.CombatExtended` is active.

Pros:

- Safest non-CE behavior.
- Can hard-reference CE types in compat DLL.
- Mirrors Celestial Arsenal.
- XML CE classes can be used directly.
- Easier to compile/test CE-specific code.

Cons:

- Adds second project/build artifact.
- Requires packaging workflow to include conditional folder.
- Requires explicit build/load order validation.

### Scheme B: Main Assembly Soft Reflection

Structure:

- Main `CeleTech_Shuttle.dll` does not reference CE.
- Runtime detects CE with `ModsConfig.IsActive("CETeam.CombatExtended")`.
- Uses reflection/type lookup for CE types.

Pros:

- One DLL.
- No conditional CE assembly packaging.

Cons:

- Fragile reflection over CE internals.
- Harder to compile/test.
- Harder to use CE generic methods/fields safely.
- Easy to introduce type-load mistakes through accidental static references.
- Bad fit for CE-heavy integration like `CompAmmoUser`, `AmmoDef`, `AmmoSetDef`, `VerbPropertiesCE`.

### Scheme C: Pure XML CE Patch

Structure:

- No CE DLL.
- CE-only XML patches convert hidden gun defs to CE guns and define ammo/projectiles.

Pros:

- Simple packaging.
- No CE C# compile dependency.
- Good for ordinary weapons.

Cons:

- Shuttle weapons use hidden guns, custom muzzle injection, and shuttle-owned runtime.
- Pure XML cannot bridge CE ammo status into shuttle UI/read models.
- Pure XML cannot safely coordinate shuttle module runtime reload state with CE magazine state.
- Pure XML cannot provide CE-specific shuttle muzzle verb behavior if required.

### Recommended Scheme

Recommend Scheme A.

Reason:

- It is the proven local pattern in Celestial Arsenal.
- It avoids non-CE type load errors.
- It supports real CE APIs without reflection.
- It keeps the main ShuttleExtension architecture clean.
- It allows an explicit CE bridge layer where CE owns ammo state.

Non-CE safety:

- Main assembly has no `using CombatExtended`.
- CE hard-reference DLL is only in CE folder.
- CE XML only in CE folder or guarded with `MayRequire`.

Loading:

- Add `LoadFolders.xml` in ShuttleExtension if implementing Scheme A.
- Add `CETeam.CombatExtended` to `loadAfter` when CE active if needed.
- CE folder should load after CE and after main ShuttleExtension defs.

Build:

- Add separate C# project targeting .NET Framework 4.7.2.
- References:
  - `CeleTech_Shuttle.dll`
  - `CombatExtended.dll`
  - RimWorld/Verse/Unity/Harmony as needed.
- Output:
  - `1.6/CombatExtended/Assemblies/CeleTech_Shuttle_CE.dll`

CE detection:

- Main assembly:
  - `ModsConfig.IsActive("CETeam.CombatExtended")` only for badges/fail-safe text, not CE type access.
- CE assembly:
  - It only loads when CE folder is active.
  - It can register CE bridges at static init.

### CE-Specific Bridge Proposal

Add in CE compat assembly:

- `ShuttleWeaponCEAmmoBridge`
  - Reads CE `CompAmmoUser` from hidden gun if present.
  - Exposes selected ammo, current magazine, capacity, reload job/status if available.
  - Never used by non-CE assembly directly through CE types.
- `IShuttleWeaponAmmoBridge` or existing external runtime-like registration in main assembly:
  - Main defines CE-free interface with strings/ints only.
  - CE compat implements and registers it.

NeedsVerification:

- Current main API does not yet define a weapon CE bridge registration seam.
- Implementing one must not become a broad third-party API. Keep it internal if possible.

## 7. CE Concrete Integration Points

Confirmed CE assembly name:

- `CombatExtended.dll`

Confirmed CE types used by local CE compat source/XML:

- `CombatExtended.CompRangedGizmoGiver`
- `CombatExtended.CompAmmoUser`
- `CombatExtended.CompProperties_AmmoUser`
- `CombatExtended.VerbPropertiesCE`
- `CombatExtended.Verb_LaunchProjectileCE`
- `CombatExtended.Verb_ShootCE`
- `CombatExtended.AmmoDef`
- `CombatExtended.AmmoSetDef`
- `CombatExtended.ProjectilePropertiesCE`
- `CombatExtended.Building_TurretGunCE`
- `CombatExtended.CompInventory`
- `CombatExtended.CompCharges`
- `CombatExtended.CompProperties_Charges`
- `CombatExtended.ToolCE`
- `CombatExtended.NonSnapTurretExtension`
- `CombatExtended.PatchOperationMakeGunCECompatible`
- `CombatExtended.Compatibility.AmmoUtility`
- `CombatExtended.GenExplosionCE`
- `CombatExtended.CE_StatDefOf`

Patch Def types:

- Hidden shuttle gun `ThingDef`s from `Defs/ModularShuttle/Runtime/Weapons_ShuttleTurrets.xml`.
- New CE ammo ThingDefs.
- New CE projectile ThingDefs.
- New CE ammo set defs.
- Optional StatDef parts if CE bridge needs custom stat display.

CompProperties:

- CE-native:
  - `CompProperties_AmmoUser` via `<AmmoUser>` in `PatchOperationMakeGunCECompatible`.
- Shuttle CE-specific:
  - Optional custom comp analogous to `CompProperties_SecondaryAmmo` only if mode switching or shuttle-specific bridge state is needed.

VerbProperties:

- CE gun conversion:
  - `verbClass` should be `CombatExtended.Verb_ShootCE` if no custom muzzle behavior is needed.
- Shuttle muzzle:
  - NeedsVerification: CE may require a custom `Verb_ShuttleMuzzleShootCE` deriving from CE verb to preserve shuttle muzzle source.

Ammo set / ammo def:

- Use `CombatExtended.AmmoSetDef`.
- Map ammo defs to projectile defs in `<ammoTypes>`.
- Use `ThingDef Class="CombatExtended.AmmoDef"` for ammo items.

Projectile mapping:

- Use `ThingDef ParentName="BaseBulletCE"` or appropriate CE projectile parent.
- Use `<projectile Class="CombatExtended.ProjectilePropertiesCE">`.
- Define damage, speed, armor penetration, secondary damage, EMP behavior as needed.

Magazine capacity and reload time:

- Configure in `<AmmoUser>`:
  - `magazineSize`
  - `reloadTime`
  - `ammoSet`
  - optional `reloadOneAtATime`
  - optional `AmmoGenPerMagOverride`

Whether ShuttleExtension still needs ammo state in CE:

- It should not own active CE magazine or shot decrement.
- It may need:
  - selected shuttle ammo mapping for UI intent
  - last CE bridge failure reason
  - CE active flag
  - fallback display when CE bridge is unavailable
- If CE cannot operate on hidden shuttle guns, use non-CE shuttle ammo state even when CE is loaded, and only use CE projectile/armor calculations through a CE-specific verb. This is a fallback and requires verification.

## 8. Implementation Phases

### Phase 0: Read-Only Analysis And Design

This document.

No code changes.

### Phase 1: Non-CE Foundation

Files likely touched:

- `Source/Defs/ShuttleWeaponModuleDef.cs` or new ammo def/extension files.
- `Defs/ModularShuttle/Modules/Modules_Weapons.xml`
- `Defs/ModularShuttle/Runtime/Weapons_ShuttleTurrets.xml`
- New ammo Def XML.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeState.cs`
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs`
- `Source/Runtime/Modules/Weapon/ShuttleRuntimeWeaponCommandService.cs`
- `Source/Commands/ShuttleWeaponCommands.cs`
- `Source/Commands/ShuttleWeaponCommandHandler.cs`
- `Source/Presentation/ShuttleWeaponBayReadModel.cs`
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`
- `Source/UI/V2/ShuttleControlDefensePage.cs`
- language keyed XML.

Scope:

- Def ammo config.
- Runtime ammo state.
- Manual reload command.
- Runtime reload ticks.
- Fire gate and consume.
- Save/load.
- Read model/UI display.
- Cargo broker stock query and staged consumption.

### Phase 2: CE Minimum Viable Compatibility

Scope:

- Add `LoadFolders.xml` with CE folder.
- Add CE compat C# project.
- Add CE-only DLL output path.
- Add CE ammo/projectile defs.
- Add CE patches for shuttle hidden gun defs.
- Add CE bridge/read model adapter.
- Verify non-CE launch does not load CE types.

### Phase 3: UI Polish / Error Handling

Scope:

- Ammo selector.
- Auto reload toggle.
- Reload/cancel/unload controls.
- CE active badge.
- Tooltips and localized issue text.
- Cargo stock detail cache.
- Clear user-facing failure reasons.

### Phase 4: Stress And Edge Testing

Scope:

- Save/load during reload.
- Multiple shuttles.
- Multiple weapon modules.
- Multiple ammo types.
- Cargo ammo source edge cases.
- CE/non-CE toggles in development.
- Missing ammo defs.
- CE version drift.

## 9. Risk Table

| Risk | Severity | Trigger | Avoidance | Test |
| --- | --- | --- | --- | --- |
| CE hard reference crashes non-CE | Critical | CE DLL in base `Assemblies` or main project references CE | Separate CE folder/DLL with `IfModActive`; main assembly no CE references | Start game with ShuttleExtension only, no CE |
| Ammo double consume | Critical | Shuttle runtime and CE `CompAmmoUser` both decrement on shot | Authority rule: non-CE shuttle owns; CE owns in CE path | Fire CE weapon and inspect magazine/stock after each shot |
| Reload save/load corruption | High | Save while ammo staged or reload in progress | Persist staged owner and progress; post-load recovery | Save mid-reload, reload game, finish/cancel reload |
| Ammo stack split/merge loss | High | Taking partial stacks from cargo | Use cargo broker staged `ThingOwner`; rollback on failure | Reload from partial cargo stacks |
| Projectile/verb mismatch | High | CE projectile with vanilla verb or CE verb with shuttle muzzle path mismatch | CE-specific XML validation and possible `Verb_ShuttleMuzzleShootCE` | Fire every ammo type at pawn and cell target |
| UI/runtime mismatch | Medium | UI caches ammo stock while cargo changes | Use read model cache TTL and invalidate on reload/cargo change | Open page, move ammo, reload, verify labels |
| Multi-shuttle cross-talk | High | State keyed only by def or global singleton | Store ammo state per module instance in module runtime bucket | Two shuttles with same module reload independently |
| Def load order | High | CE patches run before base defs or CE ammo defs | CE folder load order; `loadAfter`; conditional patches | Start CE game, inspect XML error log |
| CE API version drift | High | CE changes fields/methods like `TryMakeReloadJob` | Keep CE integration in small compat DLL; WarningOnce fail-safe | Test against current CE and one updated CE version |
| Performance | Medium | UI scans cargo/defs every draw | Cache read models; use cargo broker snapshots; no LINQ in hot row draw | Profile open/closed weapon page |
| Cargo boundary violation | High | Weapon runtime directly mutates transporter contents | Use `IShuttleCargoResourceBroker` only | Code review and reload tests |
| Launch/cargo interaction | Medium | Reload staged ammo blocks launch or disappears during launch | Prelaunch validation for staged reload ammo; cancel/finish before launch | Attempt launch during reload |
| Module removal during reload | High | Module removed with staged ammo | Removal validation blocks active staged reload or refunds staged ammo | Try remove module mid-reload |
| CE reload job holder missing | High | CE `CompAmmoUser.TryMakeReloadJob()` expects pawn holder | Do not call CE job until verified; use CE bridge fallback | CE test with shuttle hidden gun |
| Hidden gun persistence | Medium | Hidden gun saved with CE comps and stale refs | Sanitize/recreate gun on reconcile; keep ammo authority clear | Save/load with CE hidden gun |

## 10. Test Plan

### Non-CE

1. No ammo:
   - Weapon cannot fire or reports reload/no ammo issue.
2. Reload with ammo:
   - Cargo ammo decreases/stages.
   - Reload progress advances.
   - Loaded count reaches capacity.
3. Fire after reload:
   - Successful shot decrements loaded ammo by expected amount.
4. Save/load during reload:
   - Reload resumes or can cancel safely.
   - No ammo duplication/loss.
5. Multiple weapons:
   - Each module instance has independent selected ammo, loaded count, and reload progress.
6. Cargo ammo source:
   - Ammo loaded from normal cargo and refrigerated/other cargo rules remain behind broker.
7. Invalid ammo def:
   - Development post-load resets to default or disables ammo selection with DevMode diagnostic.
8. Module removal:
   - Active reload blocks removal or stages refund safely.
9. Launch:
   - Active reload/staged ammo behavior is explicit and non-lossy.

### CE

1. CE enabled:
   - CE folder loads.
   - CE DLL loads only with CE.
   - CE XML patches apply.
2. CE ammo set:
   - AmmoSetDef exists and maps ammo to projectile.
3. CE reload:
   - Magazine capacity and reload time match XML.
   - If CE job path is used, it works; otherwise bridge marks NeedsVerification/fallback.
4. CE shot consumption:
   - CE magazine decrements once per shot/burst as designed.
   - Shuttle non-CE ammo count does not also decrement.
5. CE ammo switching:
   - Selected ammo changes through CE-supported path if implemented.
6. CE projectile behavior:
   - Damage and armor penetration match CE projectile defs.
7. No CE:
   - Main mod loads without CE compat DLL.
   - No missing assembly/type errors.
8. Main mod only:
   - Shuttle weapons use non-CE ammo runtime.
9. CE enabled but compat disabled:
   - Behavior is explicit:
     - either non-CE shuttle ammo continues with vanilla projectiles, or warning says CE compat missing.
10. CE version drift:
   - CE bridge fails safe with WarningOnce, no crash.

## 11. Open Questions / NeedsVerification

- NeedsVerification: Does CE `Verb_ShootCE` support the shuttle's non-caster muzzle source, or is a `Verb_ShuttleMuzzleShootCE` required?
- NeedsVerification: Can `CompAmmoUser.TryMakeReloadJob()` operate when the gun is a hidden Thing bound to a shuttle host rather than pawn equipment?
- NeedsVerification: Should non-CE ammo consumption be per `TryStartCastOn`, per burst projectile, or per projectile in burst? Current vanilla callback timing must be verified.
- NeedsVerification: Should loaded ammo be abstract count or actual ThingOwner-held ammo? Recommendation is abstract count after commit for Phase 1, staged ThingOwner during reload.
- NeedsVerification: Does module removal currently call weapon runtime pre-removal validation, or must this be added through existing removal validation seams?
- NeedsVerification: Should active reload block launch, cancel on launch, or carry over to world object? Recommendation is block launch in Phase 1.
- NeedsVerification: Current project lacks `LoadFolders.xml`; adding CE folder support should be part of Phase 2 packaging design.
- NeedsVerification: Whether to fold ammo fields into `ShuttleWeaponModuleDef` during development or use a separate `DefModExtension` to avoid growing the module def.
