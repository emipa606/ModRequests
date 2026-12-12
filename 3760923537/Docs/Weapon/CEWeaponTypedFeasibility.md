# Combat Extended Weapon Typed Feasibility

Status: compile gate, full-source audit, first runtime firing and post-shot idle save/load checks are
complete against the locally installed Combat Extended 16.7.3.0 build. The stock `CompAmmoUser`
hidden-host owner shape is runtime-confirmed as a production-backend blocker, while the typed turret
owner token has passed the last-round, multi-tick BurstFire, active-burst save/load and detached
reload-staging checks. The existing-resolver-to-CE muzzle integration probe is implemented and
cold-load validated, but its live rotation/mount matrix and the real shuttle-cargo transaction
remain pending; the token is not a production owner adapter until those broader lifecycle checks
also pass.

## Scope

This is the early Milestone 2C feasibility gate from `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`. It records facts that may constrain the Native backend before that backend is designed. It does not register a CE backend, change either existing weapon Def, or claim full CE compatibility.

The compile-only project is:

- `Source/Compatibility/CombatExtended/Feasibility/CT_Shuttle_WeaponCE_Feasibility.csproj`
- `Source/Compatibility/CombatExtended/Feasibility/CeWeaponTypedApiProbe.cs`

Its output stays under the ignored `Source/**/bin` tree. Nothing is copied to `Assemblies/` or `1.6/CombatExtended/`, so RimWorld cannot load the probe as production code.

Milestone 2C-B also has a separate development-only runtime project:

- `Source/Compatibility/CombatExtended/RuntimeProbe/CT_Shuttle_WeaponCE_RuntimeProbe.csproj`
- candidate resolution, hidden-gun construction, persisted session ownership and reporting are kept
  in separate focused source files beside that project

Its default output also stays under `Source/**/bin`. Supplying `-p:DeployRuntimeProbe=true` copies
only `CT_Shuttle_WeaponCE_RuntimeProbe.dll` to `1.6/CombatExtended/Assemblies`, which RimWorld loads
only while CE is active. That exact DLL path is ignored by Git and rejected by both release manifest
construction and release-content validation. The probe deliberately does not reference the main
shuttle DLL because the CE-gated folder is loaded before the mod root; the tester selects the real
shuttle host manually. It is a DevMode test harness, not a backend.

The exact installed DLL was also decompiled with dnSpyEx into the external reference tree:

- `D:/Document/Riwmrold/CombatExtended-16.7.3.0`
- 641 C# files, generated from the 2026-06-28 workshop `CombatExtended.dll`

That directory is evidence/reference material only and is not part of this repository or release.

## Exact Reference Build

- Package ID: `CETeam.CombatExtended`
- Workshop item: `2890901044`
- `About/About.xml` mod version: `16.7.3.0`
- Assembly: `Assemblies/CombatExtended.dll`
- CLR assembly/file version: `0.0.0.0`; compatibility must therefore be keyed by the Mod metadata/version and verified API surface, not the CLR version alone.

The project accepts an explicit `CombatExtendedDir` MSBuild property. Its local default points to workshop item `2890901044` only so the checked feasibility result is reproducible on this installation.

## Evidence Table

| Concern | Compile/metadata evidence | Consequence for the shuttle backend | Runtime proof still required |
|---|---|---|---|
| Typed fire path | `Verb_ShootCE` derives from `Verb_LaunchProjectileCE`; `Available`, `CanHitTargetFrom`, `TryStartCastOn`, `TryCastShot`, `WarmupComplete` and `VerbTickCE` are callable. | CE firing must delegate to the CE Verb rather than manually launching `ProjectileCE`. | A hidden gun with a non-Pawn shuttle caster must complete a burst without a null-owner failure. |
| Caster shape | The inherited `Verb.caster` accepts `Thing`; CE exposes `Shooter` as `Thing` and `ShooterPawn` separately. Runtime probe `QBZoneooneXuanMing_Elite` accepted both a synchronous `SingleFire` cast and a two-shot `BurstFire` cast with the landed shuttle as caster and exactly one completion callback per cast. The same BurstFire resumed and completed after an active save/load boundary. | A shuttle can be bound at the Verb type level without pretending to be a Pawn, but it still requires the separate `CompAmmoUser` owner adaptation. | Cover exact muzzle/effect branches; detached reload staging is complete. |
| Magazine authority | `CompAmmoUser` publicly owns `CurMagCount`, `MagSize`, `CurrentAmmo`, `SelectedAmmo`, `TryPrepareShot`, `Notify_ShotFired` and `Notify_PostShotFired`. Runtime recorded `isEquippedGun=False`, `holder=null`, `turret=null`, followed by CE's hard `tried reducing its ammo count without a wielder` error. CE still decremented the magazine from 24 to 23. | `CompAmmoUser` remains the only acceptable CE magazine authority, but a stock hidden gun is runtime-confirmed as an unsupported owner shape. A production backend needs a narrow typed ownership adaptation or must fail closed; it may not suppress the error, tolerate it per shot, or mirror the count into core state. | Prove the ownership adaptation first, including the empty-magazine/post-shot branch, then verify save/load and partial shuttle-cargo reload preserve exactly one count and selected ammo Def. |
| Owner-token experiment | CE 16.7.3.0 tests only `IsEquippedGun` or non-null `CompAmmoUser.turret` before shot consumption. The development probe supplies an unspawned `Building_Turret` token inside a transient map-rooted holder, while the real shuttle remains the Verb caster. The last-round run reported `1 -> 0`; the follow-up XuanMing runs retained `ownerAttached=True` and `ownerContext=True` through ordinary completion, active-burst save/load/resume and the detached reload matrix. None contained the earlier owner error or a token exception. | This validates owner identity/context through synchronous out-of-ammo, ordinary multi-tick firing, active-burst restoration and CE-side magazine commit without changing shuttle inheritance, spawning a ghost building, registering target acquisition, owning reload, or duplicating magazine state. Its `OrderAttack` still throws if CE unexpectedly promotes it into a firing controller. | Preserve the same contract when the real cargo transaction replaces the detached grant. Passing the probe alone is insufficient for production registration. |
| Shot consumption | Installed CE IL shows `Verb_ShootCE.TryCastShot()` calls `CompAmmoUser.TryPrepareShot()` before the projectile path. On success, `OnCastSuccessful()` calls `Notify_ShotFired(...)` and then `Notify_PostShotFired()`. Runtime proved single-shot `24 -> 23`, last-round `1 -> 0`, ordinary XuanMing BurstFire `24 -> 22`, and the same exact two-round delta across an active save/load boundary, each with one completion callback. | The shuttle fire driver must not reserve core ammo or call CE consumption methods around `TryStartCastOn`; doing so would double-consume. | Recheck exact consumption during cargo-backed reload; firing and active-burst persistence are runtime-proven. |
| Reload ownership | `CompAmmoUser.Holder` and `Wielder` are `Pawn`; `TryMakeReloadJob()` returns no job without a Pawn holder or CE turret, while `TryStartReload()` dispatches through Pawn jobs or CE turret reload registries. `LoadAmmo()` also owns source-Thing destruction and calls `turret.SetReloading(false)`. CE's own `Building_AutoloaderCE.ReloadFinalize()` instead transfers a bounded count by writing `CurrentAmmo`, `SelectedAmmo` and `CurMagCount` directly. The live XuanMing probe passed insufficient staging, staged save/load, injected mutation rollback, cancellation, partial commit and final full commit without invoking a CE reload entry point or Pawn Job. | Do not call CE's Pawn/turret reload entry points or `LoadAmmo()` for a shuttle-owned cargo transaction. After the cargo boundary grants a staged count, a typed CE magazine committer may follow the CE autoloader's direct-authority pattern, verify the exact delta, and restore the previous CE fields before source rollback if verification fails. | The detached CE-side commit gate is complete. Actual shuttle-cargo withdrawal/recovery and item conservation remain a later production-integration gate. |
| Fire/aim modes | `CompFireModes` exposes current/available `FireMode` and `AimMode` values and persists them in `PostExposeData()`. Post-load runtime evidence preserved `SingleFire` and `Snapshot` with `savedSnapshotMatches=True`. | Mode/channel facets can be typed and stable; raw Verb array indices are unnecessary. | Verify a changed BurstFire-capable mode affects a multi-tick shot sequence and survives save/load. |
| Persistence | `CompAmmoUser.PostExposeData()` scribes magazine count, reload marker, current ammo and selected ammo. `CompFireModes.PostExposeData()` scribes fire, aim and target modes. The post-shot idle probe reloaded without duplicate consumption. The active probe restored `loaded=23`, `BurstFire`, `Snapshot` and `verbState=Bursting`, then completed the remaining shot at tracker tick 10 with `loaded=22` and one callback. The detached reload grant also restored `requested=24`, `staged=8`, `loaded=0` with `savedSnapshotMatches=True`. | The deep-scribed hidden gun is runtime-proven as the idle and active-burst CE state owner; the probe reload session preserves only its external staged grant. No duplicate CE magazine fields should be added to common runtime state. | Firing and detached reload-staging persistence are proven; real cargo-transaction persistence is not. |
| Muzzle | `Verb_ShootCE.drawPos` is public, but exact CE 16.7.3 source shows that its ordinary casing path uses it only when `ShooterPawn != null`; the shuttle caster therefore still falls back to `caster.DrawPos`. Shoot-line resolution uses `caster.Position`, while `ShiftTarget()` seeds projectile `sourceLoc` from `GenThing.TrueCenter(caster)`. Both `TryFindCEShootLineFromTo(...)` and `ShiftTarget(...)` are public virtual. The development probe installs an exact-stock-only transient subclass that overrides both paths, preserves CE multi-barrel offsets and reads the spawned `ProjectileCE.origin` after CE launches it. A second integrated action now obtains the source from the existing `ShuttleWeaponMuzzleResolver` for a selected installed module instead of asking for a manual point. | Setting `drawPos` is insufficient. A conditional CE muzzle Verb must consume the common muzzle source through typed ballistic overrides, while the shuttle owns its visible muzzle flash. Stock casing placement remains a separate cosmetic limitation for a non-Pawn caster. Arbitrary/custom `Verb_ShootCE` subclasses cannot claim mount parity through replacement. | Run the existing-resolver integration action and compare resolver source, returned shoot-line root, actual projectile origin and visible flash for every authored mount rotation. |
| Verb ticking | CE Harmony transpiles `VerbTracker.VerbsTick()` so every `Verb_LaunchProjectileCE` receives one additional `VerbTickCE()` call inside the normal tracker loop. `Building_TurretGunCE` itself calls only `GunCompEq.verbTracker.VerbsTick()`. XuanMing's authored two-shot BurstFire fired its first shot synchronously and its second after exactly ten probe-owned tracker ticks both normally and across an active save/load boundary, then completed with one callback. | The CE lifecycle driver must call `VerbTracker.VerbsTick()` exactly once and must never call `VerbTickCE()` directly. This lifecycle contract is runtime-proven for the selected weapon. | Reuse this exact tick ownership in the production backend; do not add a second burst countdown. |
| Celestial secondary ammo | Celestial `CompSecondaryAmmo` snapshots two CE `AmmoData` records, then swaps the one active `CompAmmoUser.props`, `CurMagCount`, `SelectedAmmo` and Verb props. Both channels remain CE `AmmoDef`/`AmmoSetDef` channels. Its empty-magazine path calls `TryMakeReloadJob()` and its `Holder` resolution is Pawn-oriented. | Preserve the useful one-active-authority rule, but do not copy the class or its Pawn reload path. A future special channel adapter may own both inactive snapshots while the active channel remains the only `CompAmmoUser` authority exposed to common reload code. | Test only if that special weapon receives an explicit compatibility entry in Milestone 6/7. |

## Existing CE Support Boundary

The current `1.6/CombatExtended` patch only replaces the existing shuttle Verbs' `defaultProjectile` with CE projectile Defs. The main `Verb_ShuttleMuzzleShoot` then launches a `ProjectileCE` through reflection. It does not instantiate `Verb_ShootCE`, `CompAmmoUser` or `CompFireModes`, so it is projectile compatibility, not a typed CE weapon backend.

Celestial Arsenal's apparent support for two ammunition systems is an environment-level switch,
not a runtime bridge between vanilla ammunition and CE ammunition. Its `LoadFolders.xml` loads the
`1.6/CombatExtended` folder only when CE is active. That folder contributes typed CE code, CE
`AmmoDef`/`AmmoSetDef` records and `PatchOperationMakeGunCECompatible` operations that replace the
final weapon shape with `Verb_ShootCE`, `CompAmmoUser` and CE fire modes. Without CE, the ordinary
weapon Def remains active. With CE, CE is the only live magazine authority for the resolved gun.

The shuttle follows the same selection principle while retaining its own runtime boundary:

- select a backend from the final resolved weapon Def after all conditional patches;
- keep Core/Native ammo authoritative for a non-CE resolved weapon;
- keep `CompAmmoUser` authoritative for a CE resolved weapon;
- move exact CE `AmmoDef` Things through the shuttle cargo transaction boundary without converting
  them into `ShuttleWeaponAmmoDef` counts;
- never mirror a CE magazine into `ShuttleWeaponAmmoState.LoadedAmmoCount`.

This does not permit reusing Celestial's `TryMakeReloadJob()` path. That path still assumes a Pawn
holder and inventory, while the shuttle must use its broker-backed withdrawal and rollback
transaction.

## Architectural Result

The early gate changes the later design in three concrete ways:

1. `IShuttleWeaponFireDriver` must own the complete shot start for its backend. Common code cannot pre-consume ammunition.
2. The magazine facet must be authoritative rather than observational. Core and CE magazine state cannot be updated together.
3. Muzzle injection cannot be assumed to be a shared `drawPos` setter. Native and CE fire drivers
   consume the same resolver output but require different typed application strategies. For the
   non-Pawn CE caster, `drawPos` does not even redirect the stock casing path; projectile geometry
   must use the two virtual ballistic seams and the shuttle must own its visible muzzle flash.
4. A stock `CompAmmoUser` hidden gun is not yet a valid shuttle magazine host. The backend must
   prove a narrow owner adaptation before registration; public `CurMagCount` access alone is not
   sufficient.
5. CE tick ownership no longer needs a speculative branch: one `VerbTracker.VerbsTick()` is the
   audited lifecycle contract, with CE Harmony supplying `VerbTickCE()`.

No additional general-purpose interface is justified by this gate. Tick ownership is proven. Exact
muzzle behavior remains an explicit runtime gate instead of being hidden behind a speculative
shared setter.

## Verification

Compile command:

```powershell
dotnet build Source\Compatibility\CombatExtended\Feasibility\CT_Shuttle_WeaponCE_Feasibility.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Observed result: 0 warnings, 0 errors.

Runtime-probe compile command:

```powershell
dotnet build Source\Compatibility\CombatExtended\RuntimeProbe\CT_Shuttle_WeaponCE_RuntimeProbe.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Explicit local deployment for a RimWorld DevMode test:

```powershell
dotnet build Source\Compatibility\CombatExtended\RuntimeProbe\CT_Shuttle_WeaponCE_RuntimeProbe.csproj -p:Configuration=Release -p:Platform=AnyCPU -p:DeployRuntimeProbe=true
```

After hardening manual muzzle-source selection, this deployment build passes with 0 warnings and
0 errors. Content validation still reports 0 failures, the 391-file dry-run release manifest
contains no runtime-probe entry, and the deployed DLL hash matches the Release output. The main
assembly was not rebuilt for this correction because only the development-only CE probe and its
documentation changed.

After starting a CE-enabled map, use the `CeleTech Shuttle` debug actions in this order:

1. `CE hidden weapon runtime probe...` retains the stock-owner baseline. Select a spawned modular
   shuttle, choose a resolved CE magazine weapon, and then select a valid target.
2. For the next owner-contract check, run `CE owner-token last-round probe...` through the same
   selections. This creates an unspawned typed owner token, starts the magazine at one round, and
   deliberately exercises `Notify_PostShotFired()` after the shot reaches zero. This check has now
   passed for `QBZoneooneXuanMing_Elite`.
3. Run `CE owner-token burst probe...` with `QBZoneooneXuanMing_Elite` and a durable target or clear
   target cell. The factory requires CE to expose `BurstFire`, fills CE's magazine, and preserves the
   same owner token while the session advances `VerbTracker` once per active game tick.
4. Inspect log records beginning with `[CeleTech Shuttle][CE Runtime Probe]`. The harness records cast
   acceptance/completion, the single tracker-tick count, CE magazine delta, CE owner shape and modes.
   For the authored XuanMing BurstFire mode, expect `burstRequested=True`, `fireMode=BurstFire`,
   `shotsPerBurst=2`, `initialLoaded=24`, `loaded=22`, `consumed=2`, `trackerTicks=10` and
   `callbacks=1`, with owner attachment/context still true and no owner/token error.
   This ordinary multi-tick run has now passed exactly as authored.
5. For the active-burst persistence gate, run `CE owner-token held-burst save probe...`. Its first
   shot occurs immediately, after which the development runner stops ticking the Verb while leaving
   CE's own `verbState=Bursting` intact. Save the game before using the resume action.
6. Load that save and briefly unpause once. The held session cannot advance, but it emits
   `phase=post-load`; require `active=True`, `loaded=23`, `consumed=1`, `trackerTicks=0`,
   `verbState=Bursting`, `verbBursting=True`, `resumeAuthorized=False` and
   `savedSnapshotMatches=True`. Rebinding is intentionally deferred from `PostLoadInit` until the
   spawned host is available on a game tick; the success record must also show
   `postLoadRebindPending=False`, `ownerAttached=True` and `ownerContext=True`.
   The corrected XuanMing run now passes this checkpoint exactly, with zero failed rebind attempts.
7. Run `CE runtime probe: resume held burst` and leave the game unpaused. Require a
   `phase=resume-requested` record followed by `phase=cast-complete` with `loaded=22`, `consumed=2`,
   `trackerTicks=10`, `callbacks=1`, `verbState=Idle` and `verbBursting=False`.
8. For completed idle sessions, save and reload the test game, then check the automatic
   `phase=post-load` record. Its
   `savedSnapshotMatches=True` value compares the deep-scribed CE magazine, selected ammo and modes
   plus the public Verb state with the snapshot taken during saving.
9. Use `CE runtime probe: report current` for another detached report and `clear current` before
   changing candidate/host. Test saves only may retain the development session node.

For the separate CE reload-commit gate, use these DevMode actions:

1. Run `CE owner-token reload staging probe...`, select the spawned shuttle and then
   `QBZoneooneXuanMing_Elite`. The start record must show an empty CE magazine, matching current and
   selected ammo, and a valid typed owner context.
2. Run `CE reload probe: stage insufficient`. For XuanMing's 24-round magazine this requests 24,
   stages 8 and leaves `loaded=0`; this count models an already-withdrawn source grant and is not a
   second magazine or a real cargo transaction.
3. Save, load and briefly unpause. Require `phase=reload-post-load`, `requested=24`, `staged=8`,
   `loaded=0`, `savedSnapshotMatches=True`, `ownerAttached=True` and `ownerContext=True`.
4. Run `CE reload probe: inject commit rollback`. Require `phase=reload-rollback-verified`,
   `opLoadedBefore=0`, `opLoadedAfter=0`, `opRolledBack=8`,
   `magazineMutationRolledBack=True`, and require the staged 8-count grant to remain pending.
5. Run `CE reload probe: cancel staged`. Require `loaded=0`, `staged=0`, `opRolledBack=8`; restage
   the insufficient grant and run `commit staged`. Require `loaded=8`, `opCommitted=8` and no staged
   remainder.
6. Run `CE reload probe: stage remaining`, then `commit staged`. Require a 16-round grant and final
   `loaded=24`, `full=True`, with exact `8 -> 24` magazine change.
7. Every reload record must retain `commitPath=direct-ce-magazine`,
   `ceReloadEntryPointInvoked=False` and `pawnReloadJobCreated=False`. Any no-owner warning, CE reload
   Job, duplicate commit, overfill or staged-count drift fails the gate.

The supplied XuanMing run passes this matrix exactly. It restored the staged 8-round grant after
load with `savedSnapshotMatches=True`; the injected failure restored the CE magazine to 0 while
retaining all 8 staged rounds; cancellation cleared and reported those 8 rounds; the later commits
changed the CE magazine first from `0 -> 8` and then from `8 -> 24`. Owner attachment/context stayed
true, and every record retained `ceReloadEntryPointInvoked=False` and
`pawnReloadJobCreated=False`. No no-wielder warning, CE reload Job, duplicate commit, overfill or
staged-count drift was present in the supplied log.

The detached reload probe deliberately uses a persisted count rather than a `Thing` or `ThingOwner`.
It proves only the CE side of the transaction boundary. A separate synchronous real-cargo action is
now implemented to test immediate transporter withdrawal, exact CE commit and source rollback; its
live matrix remains pending. Save/load, launch interaction and any long-lived grant remain mandatory
only if later production work allows a transaction to survive beyond one action call.

For the real shuttle-cargo reload gate:

1. Keep the internal bus plus cargo-logistics consumption available.
2. Run `CE owner-token reload staging probe...`, select the spawned modular shuttle and choose the CE
   candidate. The menu and start message show the exact CE ammo label, `AmmoDef` name,
   `AmmoSetDef` name and magazine size. Put the displayed `requiredCargoThingDef` into ordinary
   shuttle cargo. Do not substitute `CT_ShuttleAmmo_6mmAP` or `CT_ShuttleAmmo_40mmAPHE` unless that
   exact Def is displayed. The probe starts with an empty CE magazine; do not stage a detached
   grant. Its `reload-started` record must report
   `selectedAmmoClass=CombatExtended.AmmoDef`,
   `magazineAuthority=CombatExtended.CompAmmoUser`, and the expected `selectedAmmoSet`.
3. Run `CE reload probe: inject cargo rollback`. Require
   `phase=reload-cargo-rollback-verified`, `sourceModel=real-shuttle-cargo`,
   `cargoRolledBack=True`, `magazineRollbackRequested=True`,
   `magazineRollbackAccepted=True`, unchanged `loaded`, and
   `cargoStoredBefore == cargoStoredAfter`.
4. Run `CE reload probe: commit from shuttle cargo`. Require
   `phase=reload-cargo-commit`, `cargoConsumed=True`, `cargoRolledBack=False`, and equal positive
   deltas: `opLoadedAfter - opLoadedBefore == cargoWithdrawn` and
   `cargoStoredBefore - cargoStoredAfter == cargoWithdrawn`. One action intentionally consumes at
   most one source stack; repeat it if that stack was smaller than the missing magazine capacity.
5. Neither action may report a staged count, Pawn reload Job or CE reload entry point. Missing ammo,
   an offline cargo access gate or a full magazine must reject before either authority changes.

The main port holds no CE reference and exposes no cargo owner. It starts one existing exact
withdrawal, invokes the probe's reversible magazine callback, and destroys the withdrawn Thing only
after CE accepts the count. A rejected CE mutation requests an exact magazine restore and returns the
same Thing to its source through the existing cargo recovery chain. The transaction is synchronous,
so there is no save/load or launch window and no new persisted holder/state.

For the separate CE muzzle gate:

1. Run `CE manual-source muzzle consumer probe...`, select the spawned shuttle and choose
   `QBZoneooneXuanMing_Elite`.
2. The targeter outlines a cyan source-selection area around the shuttle. Click the exact visible
   barrel tip inside that area rather than the shuttle center. The probe records both the selected
   cell and the exact map-space X/Z under the cursor. While selecting the shot target, the accepted
   source remains highlighted and a cyan source-to-target line is drawn; cancel and restart if that
   marker is not on the intended barrel tip.
3. Inspect `[CeleTech Shuttle][CE Muzzle Probe]`. The completion record must show
   `sourceNearHost=True`, a plausible `sourceDistance`, `sourceDistinct=True`,
   `replacementInstalled=True`, `lineCalls` greater than zero, `lineRootMatches=True`, `shiftCalls`
   greater than zero and `sourceInjections` greater than zero.
4. Require `spawnedProjectiles` greater than zero, an `observedProjectileOriginXZ` value and
   `projectileOriginMatchesSource=True`. `projectileSourceDelta=0,0` is expected when the CE weapon
   has no `MultiBarrelExtension`; otherwise the delta is CE's authored barrel offset and must not be
   the host-to-muzzle displacement.
5. Require `consumed=1`, `callbacks=1`, `ownerAttached=True` and `ownerContext=True`. A visible probe
   flash should appear at the clicked source when the selected CE Verb has a positive muzzle-flash
   scale. `stockDrawPosEligible=False` is the expected non-Pawn result and documents why production
   visuals cannot rely on CE's stock `drawPos` branch.
6. Repeat this action for every authored shuttle rotation/mount intended for CE support. Do not save
   an active muzzle session: the runtime-replaced probe Verb is deliberately transient and
   `saveSupported=False`. Active CE Verb persistence was proven separately without replacement.

The muzzle probe does not reference or reflect the main shuttle DLL and therefore cannot calculate
`ShuttleWeaponMuzzleResolver` output itself. Manual source selection deliberately tests the CE-side
consumer contract in isolation. Production integration must pass the resolver's command-time
source into the typed CE adapter and repeat the same origin assertions before registration.

The first supplied muzzle record is not accepted as mount-parity evidence. Its internal CE chain is
consistent (`lineRootMatches=True`, `projectileOriginMatchesSource=True`), but the selected source
was about 18.6 cells from the shuttle center while the Kun Peng footprint/art is only about 9 cells
long. That proves CE consumed the supplied point; it does not prove the supplied point was a real
shuttle muzzle. The probe now rejects source cells outside the shuttle occupied rectangle expanded
by two cells and makes the committed source visible throughout target selection.

For the existing-resolver integration gate:

1. Run `CE existing-resolver muzzle probe...` and select the spawned modular shuttle.
2. Choose one enabled installed weapon module from the first menu. The entry shows the module,
   parent slot and its authored hidden weapon Def. Choose the exact-stock CE execution candidate
   from the second menu, then select the intended shot target. There is no manual muzzle click.
3. Inspect `[CeleTech Shuttle][CE Muzzle Probe]`. Require
   `sourceMode=existing-resolver`, the expected `resolverModule`, `resolverModuleDef`,
   `resolverWeaponDef` and `resolverSlot`, plus `sourceNearHost=True`. For the current visual turret
   mounts, `resolvedUsesFallback=False` is expected.
4. Retain the CE-side requirements: `lineRootMatches=True`, `collisionRaySourceInjected=True`,
   `collisionRaySourceMatches=True`, `sourceInjections` greater than zero,
   `projectileOriginMatchesSource=True`, `consumed=1`, `callbacks=1`, `ownerAttached=True` and
   `ownerContext=True`. The reported `sourceXZ` is now the exact existing resolver output. The
   collision-ray fields are required because CE's integer `ShootLine.Source` alone does not prove
   that its internal cover ray began at the resolver's exact fractional X/Z.
5. Repeat the three installed mounts for East, South, West and North host rotations. The isolated
   manual-source action remains useful for CE consumer diagnostics but cannot close this integrated
   matrix.

The first two East-facing records remain useful partial evidence. For slot 1, the resolver reported
`sourceXZ=138.113,119.878`; that value independently reconstructs from the East-authored mount
`(-2.17,-1.68)`, selected target direction and authored 1.08 muzzle-forward offset. Slots 1 and 2
both returned the expected integer shoot-line root, launched the real projectile from the exact
resolver X/Z, consumed one CE round and emitted one callback with valid owner context.

The first slot-3 attempt then exposed a narrower gap in the typed probe. The resolver correctly
returned the near-host source `143.223,121.58`, but CE rejected the line before projectile creation.
Source review showed that the adapter replaced the integer shoot-line root while CE still built its
internal collision ray from that cell's center (`143.5,121.5`) instead of the fractional resolver
position. The probe now overrides CE's protected collision check only to replace the ray's X/Z while
preserving CE's chosen shot height and all native obstruction rules. It reports the before/applied
ray sources and whether the applied source exactly matches `sourceXZ`. Because the earlier logs did
not contain that proof, no full rotation/mount matrix cell remains accepted until the new probe is
rerun; their projectile-origin evidence is not discarded.

The probe has a compile-time reference to the main assembly only inside integration method bodies;
no main types appear in its fields, base classes or method signatures. RimWorld source proves that
the current load-folder order discovers the conditional assembly before the root assembly. A cold
load test therefore loaded RimWorld/Unity/CE and called `GetTypes()` on the probe without loading
`CeleTech_Shuttle.dll`; all 55 probe types loaded and the main assembly count remained zero. After
loading the main DLL, invoking the adapter bound successfully. `LoadFolders.xml` remains unchanged,
so CE Def/Patch ordering is not disturbed.

The fractional collision-ray correction builds and deploys the development probe with 0 warnings
and 0 errors. The built and deployed DLLs share SHA-256
`2371860AC01D050E2C44B0248CE7FFDE4E68BF889880122AA8EF3C84A40A02BA`. Content validation reports
0 failures, and the 391-file dry-run release manifest contains no runtime-probe entry. The main
assembly was not rebuilt because this correction changes only the release-excluded CE probe and
documentation.

The post-correction slot-3 rerun proves the exact source injection is active but does not remove the
rejection. XuanMing reported `collisionRaySourceXZ=142.812,121.508`, and `QBUS85XWJ` reported
`143.109,121.576`; both had `collisionRaySourceInjected=True`,
`collisionRaySourceMatches=True`, `lineAccepted=False`, zero projectile creation, zero callbacks
and zero ammunition consumption. This rules out candidate-specific ammunition/firing ownership and
the former cell-center offset, but the existing record cannot identify CE's selected cover Thing.
The loaded save is `test_hygiene` with Dubs Bad Hygiene active and contains nearby plumbing, which
is relevant context rather than proof of causation.

A focused development-only line tracer now records distance, min/max range, CE shot height, visited
line cells and the Pawn/cover Thing actually returned at each occupied cell, including Def, caster/
target identity, fillage, highest cover and bounds-ray intersection. It is observational only and
does not replace or relax CE's result. The updated probe builds/deploys with 0 warnings and 0 errors;
the built/deployed SHA-256 values both equal
`A4D8845EA3AC6B11319FE54B93E476157A385493D8D90E9C205DCAEEBCEE6A88`. Content validation remains at
0 failures, and the 391-file dry-run manifest still contains no runtime-probe entry.

The first traced rerun closes four strengthened matrix cells: East slot 3 and South slots 1, 2 and
3. Every completion record reports the expected installed resolver slot, a non-fallback near-host
source, exact fractional collision-ray injection, an accepted CE line, an actual projectile from
the same X/Z, one consumed round and one callback with valid owner context. Where the trace crosses
the shuttle footprint, the only reported cover Thing is `CT_ModularShuttleHost` with `caster=True`;
CE correctly ignores its caster even when the bounds ray intersects it. No Dubs plumbing or other
cover Thing appears in these successful traces. The earlier rejected target paths were therefore
not evidence of a permanent slot-3 defect or a Dubs-specific incompatibility. Their exact blocker
cannot be reconstructed because those records predated the cover tracer. The strengthened rotation/
mount matrix is now 4/12 complete; East slots 1 and 2 and all West/North slots remain to be rerun.

The real-cargo probe implementation builds in both the main Release and explicitly deployed CE
probe with 0 warnings and 0 errors. The stricter cold-load audit enumerates all 58 probe types and
807 declared type/member signatures without loading `CeleTech_Shuttle`; the former private
resolver-menu helper was corrected to remove its main-assembly parameter type. Main reference audit
still reports zero CE references. The built and deployed probe DLLs share SHA-256
`53DA86DE9AC40F2CF3A82961E249801D3704F5256E61BB2A4EA063E62300496B`. Content validation reports
0 failures, and the 391-file dry-run manifest contains no probe entry. Live cargo commit/rollback
evidence is still required before immediate item conservation is accepted.

The stock-owner run exposes CE's no-wielder/no-turret error; the owner-token last-round run does not.
The ordinary burst run proves the seam while CE owns a multi-tick Verb lifecycle. The held-burst
run also proves that Verse restores CE's remaining shot and active Verb state, reconstructs owner
context without advancing the Verb, and completes the second shot after the original ten-tick
remainder. The detached reload experiment also closes the CE-side magazine-commit gate. Neither
result permits immediate production backend registration: exact muzzle parity and a real
rollback-safe shuttle-cargo transaction are still unproven.

The first held-burst load attempt preserved CE state correctly (`loaded=23`, `consumed=1`,
`verbState=Bursting`, `verbBursting=True`, `savedSnapshotMatches=True`) but exposed a probe timing
fault: owner/caster rebinding ran during `PostLoadInit`, before the host was marked spawned, and the
probe incorrectly cleared its loaded `active=True` state. The revised runner defers rebinding to a
game tick, retries for at most 60 ticks without advancing the Verb, and emits
`post-load-rebind-failed` instead of a false success if the host never becomes available.
The corrected load produced `active=True`, `loaded=23`, `consumed=1`, `trackerTicks=0`,
`verbState=Bursting`, `ownerAttached=True`, `ownerContext=True` and
`savedSnapshotMatches=True`; the lifecycle correction is therefore runtime-confirmed.
After explicit resume, the same loaded session completed at `trackerTicks=10` with `loaded=22`,
`consumed=2`, `callbacks=1`, `verbState=Idle` and `verbBursting=False`. No duplicate shot,
duplicate callback, no-wielder error or owner-context loss was observed.

Reference inspection after the build shows:

- `CeleTech_Shuttle.dll` has no `CombatExtended` assembly reference.
- `CT_Shuttle_WeaponCE_Feasibility.dll` does reference `CombatExtended`.
- The feasibility DLL is not present in a RimWorld load folder.

## Runtime Gate Matrix

The following checks must be completed in RimWorld before Milestone 7 can register a production CE backend:

- CE off: main mod loads and existing 6mm/40mm behavior is unchanged.
- CE on stock-owner characterization: completed. The hidden gun bound to the shuttle, accepted and
  completed one single shot, consumed 24 -> 23 exactly once, and reproduced CE's hard
  no-wielder/no-turret error.
- CE on owner adaptation: prevent that error through a proven typed owner contract, then fire one
  complete multi-tick burst. Last-round, ordinary multi-tick and active-burst save/load/resume checks
  plus detached reload staging are complete. Do not merely suppress the logged error.
- Verify one tick owner by comparing burst count and duration with the authored CE Verb: completed
  for XuanMing's two-shot/ten-tick BurstFire.
- Verify ballistic and visual source at every authored shuttle mount; center-origin fallback is not acceptable for cutover.
  The exact-stock transient muzzle probe is implemented and deployed; its RimWorld origin/flash
  matrix remains pending.
- Verify one shot consumes CE ammo exactly once and never updates the core loaded-count field.
- Detached CE-side reload commit with insufficient supply, cancellation, rollback, partial/full
  commit and save/load: completed without a CE Pawn reload Job. Repeat the conservation matrix with
  the real shuttle cargo broker before production registration.
- Post-shot idle save/load: completed. The loaded count remained 23, selected ammo and modes matched,
  callback count stayed at one, and load caused no duplicate shot or decrement.
- Change to a non-default available fire/aim mode, then save/load and verify behavior as well as value.
- Active-burst save/load is complete with no duplicate gun, shot, callback, ammo or mode state.
  Detached staged-reload save/load is also complete; cargo-backed transaction persistence remains.
- Remove/disable CE and load the same topology: the weapon remains installed, firing fails closed with one compatibility diagnostic, and no saved state is deleted.
