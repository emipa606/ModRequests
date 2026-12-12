# Installed Shuttle CE Weapons ExecPlan

## Purpose / Big Picture

Make the shuttle's installed 6mm point-defense weapon and 40mm CIWS use their own authored Combat
Extended ammunition and, later, a typed CE firing backend. The finished path must not use the
temporary 7.62x51mm probe weapon or silently keep both the core magazine and `CompAmmoUser` as live
authorities.

The cutover is staged. First, the existing ammunition ThingDefs become CE `AmmoDef` instances only
when CE is active, retaining the same DefNames, recipes, artwork, mass, value, labels and shuttle
ammo-definition mappings. The current shuttle reload service remains the only magazine authority
during that stage. A later milestone introduces and validates the typed CE backend before magazine
ownership is switched.

## Scope

- Resolve `CT_ShuttleAmmo_6mmAP` and `CT_ShuttleAmmo_40mmAPHE` as CE `AmmoDef` types when CE is
  active, without changing their non-CE shape.
- Give each authored ammunition type its own CE `AmmoSetDef` mapped to the existing authored CE
  projectile.
- Preserve the current cargo-broker and bounded Pawn-haul reload path until typed CE magazine
  ownership is ready.
- Add a conditionally loaded typed CE backend for the installed shuttle weapons.
- Cut firing, selected ammunition, loaded count, reload commit, save/load and refund projection to
  that backend as one explicit authority transfer.
- Keep the main assembly free of a static Combat Extended reference.

## Non-Goals

- Do not allow the 6mm or 40mm weapons to consume 7.62x51mm or another unrelated CE caliber.
- Do not reuse CE's stock 6mm railgun ammunition or 40mm grenade ammunition as the shuttle's
  authored item.
- Do not change weapon damage, range, cadence, sound, muzzle placement, magazine capacity, labels,
  artwork or module design.
- Do not attach a live `CompAmmoUser` while `ShuttleWeaponAmmoState.loadedAmmoCount` is still being
  consumed by the firing path.
- Do not move or rewrite cargo holders, transporter contents, launch transfer, rollback, arrival or
  recovery code.
- Do not copy Celestial Arsenal turret, Pawn job or UI ownership into the shuttle. Its CE code is a
  reference for CE contracts and single-authority behavior only.
- Do not turn the backend registry into a public universal weapon SDK or a super-class.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`
- `plans/CE_AMMO_CARGO_VISIBILITY_EXECPLAN.md`
- Installed Combat Extended 16.7.3.0 Defs and decompiled assembly
- Celestial Arsenal 1.6 CE definitions and `CeleTechXCE_DLL` source, read-only

## Architecture Constraints

- `RuntimeState` continues to own durable weapon state; `ShuttleProfile` remains derived and is not
  persisted.
- Exactly one backend owns loaded ammunition, selected ammunition, cycle and shot consumption for
  a weapon at a time.
- Cargo item truth and withdrawal remain behind the existing cargo resource broker and transaction
  seam.
- The main assembly contains only CE-neutral contracts. Typed CE code belongs in a conditionally
  loaded assembly and registers through the internal backend registry.
- Backend selection, magazine mutation, cargo commit, firing, muzzle resolution, persistence and UI
  projection remain separate responsibilities.
- The existing `ShuttleWeaponMuzzleResolver` remains the source of authored muzzle coordinates.

## Touched Files

Milestone 1:

- `1.6/CombatExtended/Patches/ShuttleWeapons_CE.xml`: conditionally change the two authored ammo
  ThingDefs to CE Def classes and add only CE-specific metadata.
- `1.6/CombatExtended/Defs/ShuttleWeaponAmmoSets_CE.xml`: define the two typed CE ammo sets.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeInstalledAmmoDebugActions.cs`:
  report the resolved Def classes, ammo-set links and old/new map stack runtime classes in DevMode.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CT_Shuttle_WeaponCE_RuntimeProbe.csproj`:
  explicitly compile the focused development-only report action.
- `tools/Test-ShuttleModContent.ps1`: include version-conditional XML in parse validation.
- `plans/INSTALLED_SHUTTLE_CE_WEAPONS_EXECPLAN.md`: stage and record the authority cutover.
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`: link the installed-weapon CE cutover and record status.

Later milestones will update this list before implementation. Expected areas are the internal
backend contracts/registry, a conditional production CE integration project, the runtime magazine
projection and focused validation/probe code.

Milestone 1B:

- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendContracts.cs`: add separate
  read/command/refund facets; do not merge them into a universal backend interface.
- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendBinding.cs`: require the three new
  facets for a complete binding.
- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponAmmoSnapshot.cs`: define the detached,
  CE-neutral magazine/read projection returned by a backend.
- `Source/Runtime/Modules/Weapon/Backends/Legacy/LegacyWeaponAmmoReadDriver.cs`: adapt the existing
  reload service to the detached snapshot.
- `Source/Runtime/Modules/Weapon/Backends/Legacy/LegacyWeaponAmmoCommandDriver.cs`: adapt existing
  player ammo commands without changing reload behavior.
- `Source/Runtime/Modules/Weapon/Backends/Legacy/LegacyWeaponBackendFactory.cs`: compose the new
  Legacy facets from the same reload service instance.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRemovalRefundContributor.cs`: become the Legacy
  refund facet while retaining quote-only responsibility.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs`: route ammo reads, player commands
  and removal quotes through the selected binding.
- `Source/Runtime/Modules/Weapon/ShuttleRuntimeWeaponCommandService.cs`: stop bypassing the selected
  backend for player ammo commands.
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`: consume the detached backend snapshot instead
  of inspecting Legacy magazine state.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly compile the new files.

Milestone 2:

- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendRegistry.cs`: expose one shared
  internal registry instance so a conditionally loaded friend assembly registers into the same
  selector used by runtime weapons.
- `Source/Properties/AssemblyInfo.cs`: grant internal access only to the named production CE
  assembly.
- `Source/Compatibility/CombatExtended/Production/CT_Shuttle_WeaponCE.csproj`: build and deploy the
  conditional production DLL against the installed CE API.
- `Source/Compatibility/CombatExtended/Production/AssemblyInfo.cs`: production assembly identity.
- `Source/Compatibility/CombatExtended/Production/CeWeaponBackendBootstrap.cs`: register exactly
  one CE factory at static startup.
- `Source/Compatibility/CombatExtended/Production/CeWeaponBackendFactory.cs`: provide factory
  identity/priority while deliberately deferring selection until magazine authority cutover.
- `Source/Compatibility/CombatExtended/Production/CeWeaponCompatibilityEvaluator.cs`: validate the
  two authored module/ammo-set/ammo/projectile relationships with typed CE APIs and no mutation.
- `Source/Compatibility/CombatExtended/Production/CeWeaponBackendDebugActions.cs`: report
  registration, typed compatibility and selected Legacy fallback in DevMode.
- `Source/CMC_Shuttle_Extension.csproj`: build the production CE project when the CE reference is
  installed; do not add a CE reference to the main assembly.
- `.gitignore`, `tools/New-ReleasePackage.ps1`, `tools/Test-ShuttleModContent.ps1`: retain and require
  the production conditional DLL while continuing to exclude the development Runtime Probe.

Milestone 4 formal cutover:

- `ShuttleWeaponBackendProbeContext`, `ShuttleWeaponRuntimeState` and
  `ShuttleWeaponRuntimeSystem`: carry and enforce the complete cycle/reload idle transition gate.
- `CeWeaponBackendFactory` and `CeWeaponCompatibilityEvaluator`: select one complete typed binding
  for an authored idle Legacy source or a valid already-authoritative CE runtime gun.
- `CeWeaponBackendLifecycleDriver`: initialize only the pre-transfer core source, perform the proven
  synchronous authority transfer and rebind the typed owner/Verb after load.
- `CeWeaponBackendTickDriver`, `CeWeaponBackendPowerDemandDriver` and
  `CeWeaponBackendForcedTargetEvaluator`: own production CE cycle advancement, bounded idle scan,
  firing demand and forced-target evaluation only.
- `CeWeaponAmmoReadDriver` and `CeWeaponAmmoCommandDriver`: project the sole CE magazine and retain
  common player policy controls without implementing cargo refill.
- `CeWeaponRemovalRefundGuard`: allow empty removal and block positive loaded removal until the
  exact Milestone 5 refund quote exists.
- `CeWeaponBackendAuthorityReportWriter` and `CeWeaponBackendDebugActions`: report selected-shuttle
  authority/count/Registry evidence without mutating gameplay state.
- `ShuttleWeaponRuntimeGuns_CE.xml`: author `CeWeaponMuzzleVerb` as the two runtime guns' persistent
  Verb type so Verse can match the saved load ID and concrete type instead of discarding it on load.
- `tools/Test-ShuttleModContent.ps1`: require that exact persistent Verb contract for both authored
  CE runtime guns.
- `CT_Shuttle_WeaponCE.csproj`: explicitly compile every new focused production class.

Milestone 5 cargo reload/refund cutover:

- `IShuttleWeaponManualReloadDriver`, `ShuttleWeaponBackendBinding` and
  `ShuttleWeaponRuntimeSystem`: make Pawn reload planning/claim/completion a required selected-
  backend facet instead of a controller-side Legacy assumption.
- `LegacyWeaponManualReloadDriver` and `ShuttleRuntimeWeaponCommandService`: preserve the existing
  Legacy Pawn path while routing both Legacy and CE jobs through the selected binding; failed-job
  release clears only common claim state and never recreates a core magazine.
- `ShuttleWeaponCargoCommitIntegrationPort`: retain the probe overload and add a production overload
  over the runtime context's cargo broker and existing exact withdrawal/recovery chain.
- `CeWeaponReloadDriver` and `CeWeaponCargoReloadTransaction`: own CE reload request/work/power,
  automatic-loader admission, exact cargo withdrawal, CE magazine commit, rollback and partial-
  stack continuation without mirroring loaded count.
- `CeWeaponManualReloadDriver`: adapt the existing bounded Pawn hauling Job to the CE magazine;
  mutate first, consume the exact carried delta second and roll back the magazine if consumption
  fails.
- `CeWeaponAmmoReadDriver` and `CeWeaponBackendAuthorityReportWriter`: expose cargo stock, common
  reload progress/request/executor/blocker and the sole CE count through detached diagnostics.
- `CeWeaponRemovalRefundGuard`: replace the temporary positive-loaded removal block with an exact
  CE AmmoDef/count quote; the existing removal transaction still creates, holds and deposits/drops
  refund Things.
- Main and conditional old-style projects explicitly compile the new focused drivers.

Milestone 6 read-model/diagnostic cutover and Legacy execution gate:

- `ShuttleWeaponAmmoStateInitializer` and `ShuttleWeaponReloadService`: extract the CE-neutral
  durable source-state initializer from the monolithic Legacy reload implementation while keeping
  Legacy behavior and save fields unchanged.
- `CeWeaponBackendLifecycleDriver`: use only that narrow initializer for the one-time idle Legacy
  source migration; do not instantiate or execute the Legacy reload service after CE selection.
- `CeWeaponCompatibilityEvaluator`: fail closed for malformed authored 6mm/40mm CE tuples while
  continuing to return `NotApplicable` for unrelated weapons and a busy, still-Legacy transfer.
- `CeWeaponAmmoReadDriver`, `CeWeaponReloadDriver` and `CeWeaponAmmoCommandDriver`: keep CE magazine
  truth behind the detached snapshot and make the existing logistics-auto-feed setting enforce the
  same logistics-core admission rule instead of exposing a no-op setting.
- `V3DefenseWeaponCardText`, `V3DefenseActionPanel` and `V3DefenseWeaponSettingsMenu`: stop replacing
  actionable CE reload state/policy/tooltips with the obsolete “CE controls ammo” placeholder.
- `CeWeaponBackendDebugActions` and `CeWeaponBackendAuthorityReportWriter`: separate definition
  readiness from live Registry evidence and report an explicit cut-over/Legacy-execution invariant.
- Main and conditional old-style projects plus `tools/Test-ShuttleModContent.ps1`: compile the
  narrow initializer and statically guard the fail-closed/UI/lifecycle cutover contracts.

Milestone 6-H1 adaptive reload UX hardening:

- `ShuttleWeaponAmmoStateInitializer` and `CeWeaponBackendLifecycleDriver`: normalize the authored
  Pawn fallback permission as part of one adaptive executor policy; retain old saved fields only
  for compatibility and add no Scribe label.
- `LegacyWeaponAmmoCommandDriver` and `CeWeaponAmmoCommandDriver`: cancellation also disables
  automatic refill so an empty auto-fire weapon cannot recreate `RequiredForFire` on the next tick.
- `V3DefenseWeaponCardActionDrawer` and `V3DefenseWeaponSettingsMenu`: reuse the existing fourth
  card action as Settings, expose one automatic-reload switch there and remove the redundant
  player-facing Pawn/logistics switches; add no card button.
- `V3DefenseText`, `V3DefenseWeaponCardText` and `V3DefenseActionPanel`: present the single automatic
  reload policy as its available executor set (`off`, `Pawn`, or `ammo-loader/Pawn`) and report full
  magazines accurately.
- `ShuttleDefenseWeaponAmmoUIActions`, `ShuttleDefenseWeaponGroupUIActions` and
  `V3DefenseWeaponGroupPanel`: report weapon/count/round totals for reload requests and report
  “ammo full” when all magazines are full instead of a generic applied/failed/skipped message.
- English/Chinese keyed translations and `tools/Test-ShuttleModContent.ps1`: define and guard the
  consolidated policy, cancellation and feedback contracts.

## Migration / Save-Load Risk

No DefName or Scribe label changes in Milestone 1. Without CE, both ammunition ThingDefs remain
unchanged. With CE, newly created stacks use CE's `AmmoThing`. Existing saves can contain
`Class="ThingWithComps"` stacks under the same DefName; those instances are not replaced, moved or
destroyed. The current shuttle resource broker and reload path match the current ThingDef and can
consume both old instances and new CE instances.

Before the typed backend cutover, an old-save load test must prove that map, shuttle cargo and
pending reload stacks remain count-conserving. The later authority transfer must initialize the CE
magazine from the durable core magazine exactly once, retain a rollback snapshot until verified,
and never persist two writable copies.

Milestone 4 uses the already-added save-version-9 authority discriminator and existing deep-scribed
gun field; it adds no new Scribe label. An idle authored Legacy magazine is transferred once to the
CE runtime gun, and post-load lifecycle reconstructs only transient owner/Verb bindings. Busy
Legacy cycles do not migrate mid-session. Removing CE after saving CE authority is fail-closed and
must not revive the relinquished core magazine; CE-active idle save/load remains a mandatory live
gate before accepting the cutover.

No holder record, world object, skyfaller payload or launch transaction changes are authorized.

Milestone 6 adds no Scribe label and does not rename the persisted `legacy` authority token. That
token remains the migration source marker for old/non-CE saves. The global Legacy factory and
implementation remain available for CE-off and non-cut-over weapons until the parent plan has a
complete Native replacement; this milestone removes only runtime Legacy execution/dependency for
CE-active authored 6mm/40mm after their authority is cut over.

## Implementation Plan / Milestones

### Milestone 1: Authored ammunition enters the CE type system

- Change only the CE-active XML shape of the two existing ammunition ThingDefs.
- Define `CombatExtended.AmmoSetDef` entries using the same logical ammo-set DefNames as the core
  typed Def databases and map them to the existing CE projectiles.
- Keep `ShuttleWeaponAmmoState.loadedAmmoCount` and the existing reload service authoritative.
- Do not add `CompAmmoUser` to either installed weapon.
- Verification: XML/content checks, non-CE build, runtime CE Def-type inspection, old-save stack
  load, recipe output and custom shuttle reload with both an old and a new stack.

### Milestone 2: Conditional production assembly and backend registration

- Prove and document assembly load order before adding a typed factory.
- Add a narrowly scoped conditional CE assembly with no production behavior until registration and
  cold-load gates pass.
- Register a typed factory only for compatible installed shuttle weapons.
- During this gate the CE factory returns `NotApplicable` with
  `authority-cutover-pending` after a successful typed match. Legacy remains selected; returning
  `Supported` before a complete CE binding exists would make an incomplete backend authoritative.
- Verification: game starts with and without CE; main DLL metadata has no CE reference; unsupported
  weapons resolve to their existing backend with an explicit compatibility report.

### Milestone 1B: Complete the internal ammo-facing backend boundary

- Add focused, independent backend facets for detached ammo reads, player ammo commands and module
  removal refund quotes.
- Wrap the current implementation with Legacy adapters and route the command service, Weapon Bay
  read-model builder and removal-refund dispatcher through the selected binding.
- Keep firing, automatic reload ticking and Pawn reload Job execution on their existing Legacy
  paths; this milestone changes dispatch ownership, not gameplay behavior or saved state.
- Verification: identical read-model values and command behavior, exact loaded-ammo refund, no
  Scribe-label change, Release build and content validation.

### Milestone 3: Single magazine authority transfer

- First add an installed-weapon migration preflight over separate CE runtime gun Defs. It must
  construct the exact authored 6mm/40mm `CompAmmoUser`, stage the current core count and selection,
  validate capacity/ammo-set/count conservation, and discard the transient gun without mutating
  the installed runtime state. This is the final live gate before any durable authority marker or
  hidden-gun replacement is written.
- Define one typed magazine facet for loaded count, capacity and selected CE AmmoDef.
- Migrate an existing core magazine to CE once, with count/selection validation and rollback.
- Stop all core firing/reload mutation for a binding only after CE ownership is confirmed.
- Verification: fresh game, old save, empty/partial/full magazine, save during transition, reload
  after load and exact no-duplication/no-loss evidence.

### Milestone 4: CE firing and authored muzzle cutover

- Reuse the current muzzle resolver for the CE shot source.
- Use the typed CE Verb/shot lifecycle proven by the runtime probe.
- Keep target validation and command routing in the existing core seams.
- Verification: all installed weapons, every landed rotation, single/burst fire, projectile origin,
  callback completion and exact magazine delta.

### Milestone 5: Cargo-backed CE reload and refunds

- Stage cargo withdrawal separately from CE magazine mutation.
- Commit only after the magazine accepts the exact delta; otherwise roll back through the existing
  cargo recovery chain.
- Quote the sole CE magazine through the existing module-removal refund seam.
- Verification: map haul, shuttle cargo, partial stacks, insufficient source, interruption,
  save/load, replacement/removal and exact conservation.

### Milestone 6: Read models, diagnostics and Legacy removal gate

- Project CE-owned state through existing read models and commands.
- Remove runtime Legacy ownership/dependency for CE-authoritative authored 6mm/40mm now that their
  manual and automatic matrices pass. Retain Legacy globally for CE-off and non-cut-over weapons.
- Reject malformed authored CE configuration before lower-priority Legacy fallback can revive a
  second execution path; a busy still-Legacy migration remains allowed to finish at the idle gate.
- Present the real CE reload request/progress/policies through Defense rows, action panel and
  settings, and make logistics auto-feed a real admission policy rather than a no-op toggle.
- Report definition readiness separately from live module Registry/cached-binding evidence.
- Verification: Defense rows, Gizmo commands, settings, diagnostics and no Legacy execution for
  cut-over weapons.

### Milestone 6-H1: Adaptive reload UX hardening

- Keep one player policy switch: automatic reload on/off.
- Choose the executor adaptively: an enabled loader with suitable cargo wins; otherwise an authored
  Pawn reload path may satisfy manual/required-for-fire requests.
- Cancel means stop the current request and pause automatic reload. A player can still issue a
  later manual Reload or re-enable automatic reload from the existing Settings action.
- Single Reload reports the weapon and requested round deficit. Reload All reports affected weapon
  count and total requested rounds; if every magazine is full it reports that fact explicitly.
- The selected-map compound fire-control Reload cell is a two-state action: an active request turns
  the same cell into Cancel Reload, and a successful interaction invalidates its bounded read-model
  cache immediately.
- Verification: empty auto-fire cancel remains canceled, manual Reload still queues with automatic
  refill off, the selected-map panel changes Reload to Cancel Reload and back, compact-card Settings
  exposes the one switch, partial batch reports exact counts and a full batch reports all magazines
  full.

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

Later typed-assembly milestones must also build their conditional project and audit assembly
references.

Latest automated verification after the M6-H1 executor-label/localization hardening: the combined
Release build, including the conditional CE production assembly, completes with 0 warnings and 0
errors. Content validation parses 172 XML files, finds 21 required runtime assets and validates
matching 3472-key English/Chinese tables with 0 failures. The source-contract audit finds no former
`AutoReloadOn`, `AdaptiveExecutor`, card policy-composition key, hard-coded disabled-option join or
hard-coded group ammunition separator. `git diff --check` reports line-ending warnings only.

The user completed the three focused live acceptance checks on 2026-08-04. The selected-map reload/
cancel and adaptive executor-label flow passes; the CE-off/CE-on save comparison preserves the old
40mm stack `CT_ShuttleAmmo_40mmAPHE11627` at exactly 30 rounds; and the fixed-east compact weapon-map
hotspot aligns with the authored mount. These close the remaining Milestone 1 old-stack gate and
the focused M6-H1 live gate. Broader parent-plan UI and Vanilla weapon matrices remain independent.

Latest automated verification after the formal firing/muzzle cutover source: the combined Release
build, including the conditional CE production assembly, completes with 0 warnings and 0 errors;
content validation parses 172 XML files, requires 21 runtime assets and reports 0 failures;
`git diff --check` reports only the repository's existing LF-to-CRLF warnings. The transient 40mm
and 6mm firing-cycle actions pass. The first full-process `test1` load after deployment also passes
the idle Legacy-to-CE authority transition for both installed weapon families: all three modules
select the typed CE backend with exact full magazine counts and an empty relinquished core
magazine. Ordinary installed-state play then consumes both CE magazine families while leaving core
state empty. The first already-CE-authoritative `test2` load exposed a concrete Verb-type mismatch;
runtime-gun Defs now author the custom muzzle Verb directly. The clean rerun restores the exact
`269/280`, `274/280` and `883/1000` counts, retains CE Registry authority and emits no replacement
warning in the supplied record. Combined with the isolated exact-burst probes and ordinary-combat
consumption evidence, this closes Milestone 4.

Milestone 5 adds no Scribe label. It reuses the durable common reload request, work, executor and
Pawn-claim fields while `CompAmmoUser` remains the only loaded-count/selected-ammo authority. A save
during automatic or Pawn work therefore persists intent/claim plus the untouched CE magazine; no
withdrawn cargo Thing crosses a tick or save boundary because cargo-to-magazine commit is
synchronous at work completion. Live interruption/save-load and pending-refund tests remain
mandatory before accepting the milestone.

The first Milestone 5 live record exercises the CE Pawn path rather than cargo: both installed 40mm
magazines commit exactly `240 -> 280` with `committed=40`. The commit record is emitted only after
the exact carried count has been consumed successfully. The preceding
`compatible-cargo-ammo-missing` warning matches `cargoAmmo=0` for 40mm and is expected fallback
evidence, not a failed Pawn commit. The 6mm cargo path was not exercised because that magazine was
already `1000/1000` despite 500 matching rounds in cargo.

A later record exercises a partial 6mm Pawn commit: `module-16` changes `0 -> 500` with
`committed=500`. The retained Manual fill-magazine request is expected to block firing until a
second trip completes or the player uses Cancel Reload; `ammo-loader-unavailable` explains why the
automatic executor cannot finish it. This proves the first partial commit, not continuation or
cargo reload.

The cancel/fire follow-up closes that diagnosis and the manually requested cargo transaction gate.
This was initiated by the player's Reload command, not by AutoTopOff. Canceling the
retained Manual request lets 6mm consume 33 rounds (`500 -> 467`, inferred from the immediately
following cargo-commit baseline), after which the same module commits exactly 500 cargo rounds:
magazine `467 -> 967`, cargo `500 -> 0`. The final report retains CE authority, core `<none>:0`,
`reloadRequested=False:None`, zero work, no executor and no blocker.

The loaded-removal follow-up closes the basic refund gate. Before removal, module-10 held
`280/280` 40mm rounds and cargo held zero; afterward module-10 is absent and the surviving module-11
reports `cargoAmmo=280`. Module-11 remains CE-authoritative with `coreAmmo=<none>:0`, so the removed
magazine was refunded exactly once to cargo without core resurrection.

The automatic-top-off follow-up closes the trigger and conservation gate without a player Reload
command. The baseline is module-11 `278/280`, cargo 280 and no request. The in-flight burst reaches
271 before the idle reload transaction commits the current deficit exactly:
`magazine=271->280`, `cargo=280->271`, `committed=9`. The final report clears request/work/executor/
blocker and retains CE authority plus core `<none>:0`, proving the automatic path does not overwrite
concurrent burst consumption.

The Pawn save/load test has a valid pre-save baseline for new module-18:
`ceLoaded=0/280`, cargo 0, `reloadRequested=True:Manual`, `reloadExecutor=Pawn`, core empty and CE
authority active. `reloadWork=0/0` is expected because Pawn Job toil owns its own progress rather
than the automatic-loader counter. The first post-load action reports `selectedShuttle=false`, so it
contains no post-load module evidence; keep the game paused, select the shuttle and rerun the report.

The follow-up unpauses after load and the same claimed Job completes exactly:
`module-18 magazine=0->40 committed=40`. Because this diagnostic is emitted only after the exact
carried count is consumed, it proves functional Pawn-claim/save-load continuation even though no
selected-shuttle snapshot was captured between load and resume. A final selected report remains
useful for the partial Manual request postcondition, but is not needed to prove Job survival.

Without another Reload command, the retained Manual request then acquires a second bounded Pawn
trip and commits exactly `magazine=40->80`, `committed=40`. This closes partial-stack continuation:
each carried stack is consumed once, the existing request survives the gap between trips, and the
CE magazine advances only by the two reported exact deltas.

Milestone 6 source is implemented. The CE lifecycle now depends on the narrow CE-neutral
`ShuttleWeaponAmmoStateInitializer`, not the Legacy reload implementation. Authored CE tuple
failures return `Rejected`; unrelated weapons and busy valid Legacy migrations retain their prior
safe behavior. Defense cards/action/settings now display backend-routed request, progress, policy,
cancel and failure state. Logistics auto-feed now enforces the derived logistics-core admission
rule, and the registration report separates definition candidacy from live module evidence while
reporting `readModel`, cached backend, `legacyRuntimeActive` and `cutoverInvariant`.

Automated verification after this cutover: the combined Release build deploys the main,
integrations and conditional CE assemblies with 0 warnings and 0 errors. Content validation parses
172 XML files, requires 21 runtime assets and passes the new CE cutover source contracts with zero
failures. `git diff --check` reports only the repository's existing LF-to-CRLF warnings. A fresh CE
process plus Defense UI/report smoke test remains the acceptance gate.

The first fresh-process Milestone 6 report passes the live backend/read-model/Legacy-execution gate
for all three installed weapons on the selected shuttle, which are currently 40mm modules. Their CE
magazines and backend-routed read models match exactly at `240/280`, `240/280` and `90/280`; every
module reports `readCe=True`, `cached=selected=combat-extended`,
`legacyRuntimeActive=False` and `cutoverInvariant=True`, with empty core magazine state. The 6mm
definition candidate also passes, but no installed 6mm module appears in this selected-shuttle
record, so its Milestone 6 live read-model check and the Defense control interaction check remain.

The accompanying Defense-page screenshot closes the visual projection half of that gate. The three
40mm rows show the same `240/280`, `240/280` and `90/280` counts as the backend report, real
`Reload: standby` state, enabled auto/Pawn reload policy labels and an actionable Reload button on
the selected partial magazine. The obsolete CE-controls-ammo placeholder is absent. A Reload ->
Cancel interaction and one installed 6mm report remain.

The follow-up installs module-16 6mm and closes the remaining live family gate. Its authoritative
CE magazine and backend read model both report `0/1000`, core magazine remains `<none>:0`, cached
and selected backends are `combat-extended`, `legacyRuntimeActive=False` and
`cutoverInvariant=True`. The empty weapon has a `RequiredForFire` request with
`readCanCancel=True`; the accompanying `ammo-loader-unavailable` deferral means the module's segment
has no enabled automatic loader and does not indicate backend fallback. Player Reload is proven in
source to issue `Manual`, so this request came from the empty firing path. The prior Milestone 5
live test already proves the same 6mm Cancel command releases a pending request and restores fire.
Together with the new actionable UI/read-model evidence, repeating that mutation is unnecessary.

## Manual Test Matrix

- Start with CE disabled; both ammunition ThingDefs, recipes and reload behavior are unchanged.
- Start with CE enabled; both authored ammunition defs resolve as `CombatExtended.AmmoDef`, and new
  stacks are `CombatExtended.AmmoThing`.
- Load `test1.rws`; existing `ThingWithComps` 6mm/40mm stacks remain present and count-correct.
- Load old map stock into the shuttle and reload the matching installed weapon.
- Craft a new CE-shaped stack, load it into shuttle cargo and reload the matching weapon.
- Exercise empty, partial and full 6mm/40mm magazines with map and cargo sources.
- Save/load with old and new ammo stacks on the map, in shuttle cargo and while reload is pending.
- Replace/remove a loaded weapon module and verify exact ammunition refund.
- Confirm no cargo, occupant, refrigerated cargo, launch or arrival behavior changes.

## Progress

- [x] Current installed weapon, ammo, projectile, reload and backend authority boundaries audited.
- [x] Milestone 1 implemented and automated validation passed.
- [x] Milestone 1 live CE Def shape plus matching cargo/Pawn reload paths completed.
- [x] Milestone 1B backend ammo read/command/refund boundary completed.
- [x] Milestone 1 CE-off startup and exact old-save stack-identity/count checks completed.
- [x] Milestone 2 production source, build, metadata and package gates implemented.
- [x] Milestone 2 CE-on RimWorld cold-load and Registry-selection gate completed.
- [x] Milestone 2 CE-off RimWorld cold-load gate completed.
- [x] Milestone 3 installed 6mm/40mm magazine-transfer preflight completed in game.
- [x] Milestone 3 synchronous authority commit/rollback boundary implemented and automated checks passed.
- [x] Milestone 3 installed-state commit/rollback transaction probe completed in game.
- [x] Milestone 3 magazine authority cutover validated for all three installed full magazines on
  the first production `test1` load.
- [x] Milestone 4 production CE owner/Verb/muzzle components implemented behind a transient probe.
- [x] Milestone 4 production single-shot boundary completed in game.
- [x] Milestone 4 production full-burst boundary implemented behind a bounded transient probe.
- [x] Milestone 4 production full-burst boundary completed in game.
- [x] Milestone 4 production target/warmup/burst/cooldown/power cycle implemented behind an isolated probe.
- [x] Milestone 4 production firing cycle completed in game for one installed 40mm and the
  installed 6mm weapon family.
- [x] Milestone 4 CE firing/muzzle cutover source implemented and automated validation passed.
- [x] Milestone 4 production idle authority transition completed in game for both installed weapon
  families with exact CE counts, empty core counts and CE Registry selection.
- [x] Milestone 4 ordinary installed-state CE fire observed for both weapon families with positive
  CE magazine consumption and no revived core magazine.
- [x] Milestone 4 CE-authoritative idle save/load/rebind validation completed after the persistent-
  Verb fix, with exact count continuity and no replacement warning in the supplied rerun.
- [x] Milestone 4 CE firing/muzzle production cutover accepted.
- [x] Milestone 5 cargo reload, Pawn haul, read projection and exact removal-refund source
  implemented; automated validation passed.
- [x] Milestone 5 basic CE Pawn reload commit validated live for both installed 40mm modules with
  exact `240 -> 280`, `committed=40` magazine/carried-stack deltas.
- [x] Milestone 5 partial 6mm CE Pawn commit observed live at exact `0 -> 500`, `committed=500`;
  cancel/fire and second-trip continuation remain separate checks.
- [x] Milestone 5 Cancel Reload releases the retained partial Manual request for firing, and the
  manually requested 6mm cargo commit conserves exactly `+500` magazine / `-500` cargo; automatic
  top-off triggering remains a separate check.
- [x] Milestone 5 loaded 40mm module removal refunds its exact `280` CE rounds to cargo with no
  duplicate, loss or core-magazine resurrection.
- [x] Milestone 5 automatic 40mm top-off triggers without a Manual Reload command and conserves
  exactly `+9` magazine / `-9` cargo after the active burst reaches its idle boundary.
- [x] Milestone 5 Pawn-claim save/load continuation: pre-save module-18 Manual/Pawn claim resumes
  after load and commits exactly `0 -> 40`, `committed=40`.
- [x] Milestone 5 partial Pawn-stack continuation completes a second `40 -> 80`, `committed=40`
  trip without another Reload command.
- [x] Milestone 5 cargo reload/refund cutover validated.
- [x] Milestone 6 source cutover implemented and automated validation passed.
- [x] Milestone 6 fresh-process backend/read-model/Legacy-execution report passed for all three
  installed 40mm modules on the selected shuttle.
- [x] Milestone 6 Defense rows visually match the 40mm backend report and expose the real reload
  state, policies and Reload action without the obsolete CE placeholder.
- [x] Milestone 6 installed 6mm live read-model/backend/Legacy-execution invariant passed at
  `0/1000` with an actionable pending-request cancellation projection.
- [x] Milestone 6 read-model cutover and Legacy execution gate completed.
- [x] Milestone 6-H1 adaptive reload UX hardening source implemented; Release build, XML/content,
  bilingual-key and source-contract validation pass.
- [x] Milestone 6-H1 selected-map Reload/Cancel, executor-label states and durable-cancel behavior
  validated live by the user.

## Surprises & Discoveries

- CE's map-range reload search enumerates `AmmoThing`, but the shuttle's resource broker matches the
  ThingDef. This permits old `ThingWithComps` save instances and new CE instances to coexist during
  a bounded compatibility stage without moving stacks.
- CE enables ordinary ammo visibility by scanning weapon `CompAmmoUser` definitions. During the
  pre-backend stage the shuttle ammo is already a real consumer outside that scan, so its
  visibility/drop policy must be explicit rather than faked with a second live magazine.
- CE names the Def-authored full `burstShotCount` mode `AutoFire`. `BurstFire` is a separate short
  aimed burst and is available only when `CompProperties_FireModes.aimedBurstShotCount > 1`; the
  authored shuttle runtime guns intentionally define no second short-burst count.
- The current 6mm/40mm CE patch replaces only projectiles; the installed weapons have no CE ammo
  user or CE magazine today.
- Verse restores a saved Verb only when both its calculated load ID and concrete type match the
  current Def's `verbClass`. Runtime-replacing an authored stock `Verb_ShootCE` with
  `CeWeaponMuzzleVerb` therefore works during play but causes `VerbTracker.ExposeData` to discard
  the saved Verb on every load. This is unsafe for active fire and noisy even for an idle save.
- The first live report resolves both authored ThingDefs as `CombatExtended.AmmoDef`, creates new
  stacks as `CombatExtended.AmmoThing`, links each exact AmmoSet/projectile, and leaves both items
  visible/droppable. All eight observed map stacks were AmmoThings. The current `test1.rws` still
  contains one saved 30-round 40mm stack serialized as `ThingWithComps`, so its runtime conversion
  is observed but exact per-Thing ID/count continuity is not yet recorded by the aggregate report.
- The existing `LoadFolders.xml` already isolates `1.6/CombatExtended` with `IfModActive`, and the
  deployed runtime probe has previously loaded from that folder while referencing the main DLL.
  The first production cold start exposed that the conditional directory was listed before `/`.
  Mono scanned the production factory's implemented internal interface before the current main
  assembly context was ready and rejected the whole conditional assembly with a
  `ReflectionTypeLoadException`. Base `/` now loads first and the CE directory second; no public
  registry API or reflection-based CE discovery is needed.
- A partial Manual reload intentionally retains its fill-magazine request. Both the established
  Legacy pipeline and the CE tick treat that Manual request as firing-blocking until completion or
  explicit cancellation; therefore a successful partial commit can still leave a usable magazine
  unable to fire while the request remains queued.

## Decision Log

- Use the existing 6mm/40mm ammo DefNames in both environments. This preserves recipes, cargo
  filters, runtime selected-ammo strings and old saved stacks.
- Use dedicated authored CE AmmoSetDefs rather than CE's stock 6mm railgun or 40mm grenade sets.
- Do not add `CompAmmoUser` in Milestone 1. A CE Def class is safe to introduce independently; a
  second writable magazine is not.
- Keep old save instances in place. The shuttle path can consume them by Def; destructive item
  replacement would expand into holder/cargo migration without need.
- Keep ammo reads, player ammo commands and removal refund quotes as three separate backend facets.
  A backend must supply all three before its binding is considered complete, but no universal ammo
  manager or UI-aware backend superclass is introduced.
- Return a detached CE-neutral ammo snapshot to the Weapon Bay builder. Runtime payloads remain
  private to the active backend, and the UI still writes only through existing commands.
- Leave Pawn reload Job claim, completion and release on the Legacy service in Milestone 1B. Those
  operations transport real map stacks and belong to the later cargo-backed CE reload cutover, not
  to the player-command routing change.
- Register the typed CE factory during Milestone 2 but return `NotApplicable` after a successful
  6mm/40mm typed match. The explicit `authority-cutover-pending` result proves compatibility while
  guaranteeing that Registry still selects the complete Legacy binding. A CE-branded wrapper over
  Legacy behavior would obscure authority instead of proving it.
- Keep registration internal through `InternalsVisibleTo("CeleTech_Shuttle_CombatExtended")`; do
  not turn the Registry into a public third-party weapon API.
- Do not CE-patch the existing hidden gun Defs while Legacy remains selected. A separate,
  non-placeable CE runtime gun lets the exact `CompAmmoUser` shape be constructed and validated
  without making Legacy tick a CE Verb or creating a second magazine inside installed state. The
  runtime gun enters `ShuttleWeaponRuntimeState.gun` only in the later atomic authority transfer.
- Add one durable `magazineAuthorityBackendId` discriminator to the existing weapon runtime Scribe
  root and advance its save version 8 -> 9. Missing/empty means `legacy`; the value changes only as
  the final step of a synchronous validated transfer. Do not persist a `Prepared` state or a copied
  backup magazine: RimWorld cannot save in the middle of that call, and a durable intermediate or
  backup would create ambiguous dual authority. Once the marker names CE, CE compatibility failure
  must reject Legacy fallback rather than revive the cleared core magazine.
- Commit only while the Legacy weapon cycle and both reload executors are idle. A queued reload
  request and player policy settings remain common shuttle state, but loaded count and selected
  ammunition are relinquished together. The current Pawn-haul entry points reject any state whose
  marker no longer names Legacy, preventing `GetOrCreateAmmoState` from rebuilding a second core
  magazine after CE takes ownership.
- Validate the real installed-state writer with a synchronous commit/rollback DevMode probe before
  wiring it into backend selection. The probe stages a separate CE gun, commits the marker/gun/
  magazine boundary, immediately restores the exact original gun/count/selection, and returns
  before a game tick or save can interleave. It is a transaction-boundary test, not the production
  cutover trigger.
- Follow Celestial Arsenal and CE's actual turret lifecycle contracts—tick the owned VerbTracker,
  start fire through `TryStartCastOn`, and enter cooldown from the completion callback—without
  inheriting or embedding `Building_TurretGunCE` into the shuttle. Its building owns target search,
  power, reload Jobs and state, which would violate the shuttle runtime boundary.
- Bind the production muzzle Verb directly to module Def, parent slot and RuntimeState. Do not call
  the controller-facing muzzle integration port per projectile: the 6mm hot path must perform only
  the existing stateless coordinate resolution and CE's shot work, with no Controller lookup,
  profile read or installed-module scan.
- Advance transient and future production CE bursts through the owned `VerbTracker` once per game
  tick. The completion callback ends the burst session; no Job loop, synchronous fast-forward or
  shuttle-wide scan is allowed to stand in for CE cadence.
- Select a complete authored burst through CE `AutoFire` and read the expected delta back from
  `Verb_ShootCE.ShotsPerBurst`. Do not equate CE's optional `BurstFire` enum with the generic idea of
  firing more than one shot.
- Keep warmup, cooldown and firing-power tuning in one backend-neutral, stateless cycle policy.
  Legacy and CE may execute different Verb/ammo lifecycles, but they must not independently copy
  the shuttle's timing or combat-setting multipliers.
- Give backend Verbs an internal validation-muzzle seam when their own `CanHitTargetFrom` requires
  the authored muzzle to be installed first. Validation may not advance a barrel, launch, consume
  ammo or become a public third-party API.
- Derive CE Bulk from the installed CE reference of the same physical family while preserving the
  already-authorized projectile-only mass: 6mm uses the CE 6mm railgun Bulk/Mass ratio, and 40mm
  uses the CE 40x311mm autocannon ratio. This yields `0.0048` and `0.707` without changing shuttle
  mass or market value.
- Treat the inconclusive North transient-muzzle record as retained regression coverage rather than
  a blocker after the user accepted the risk. East/South/West already pass all authored mounts;
  the North record failed for an explicitly destroyed target and an intervening chunk, not a
  demonstrated transform error.
- Select the production CE backend only when the existing Legacy weapon, common cycle fields and
  both reload executors are idle. A busy weapon continues using its cached Legacy binding for that
  session; no backend drains or rewrites another backend's active cycle.
- Milestone 4 may expose the authoritative CE magazine through a detached read facet and preserve
  common player policy toggles, but cargo refill remains fail-closed and a loaded CE module cannot
  be removed until Milestone 5 supplies the exact cargo-backed reload/refund transaction. This
  keeps the binding complete without disguising an unimplemented refund as successful.
- Treat the first post-deployment `test1` load report as proof of the idle Legacy-to-CE production
  transition, not as proof of CE-authoritative save/load rebind. Close the persistence gate only
  after saving the already-CE-owned runtime state, fully restarting, loading it again and observing
  the same CE gun/count/Registry tuple before and after ordinary fire.
- Author `CeWeaponMuzzleVerb` directly in both conditional CE runtime-gun Defs. Keep the installer's
  exact-stock replacement only as a bounded compatibility path; the production authored shape must
  let Verse preserve the base Verb's saved burst state by matching load ID and concrete type.
- Do not require the ordinary compound fire-control surface to isolate exactly one cannon or stop
  after exactly one burst as a backend acceptance condition. That interaction is not reliably
  controllable in the current UI. Use the isolated production probes for exact 8/12-shot cadence;
  use ordinary combat only to prove positive CE-magazine consumption, retained CE authority, empty
  core state and save/load continuity.
- Keep CE loaded count and selection exclusively in `CompAmmoUser`; reuse common reload state only
  for request kind, work, executor/claim, retry and player policies. Main/controller code routes the
  Pawn hauling shell through a backend facet and must never call `GetOrCreateAmmoState` for CE-owned
  weapons.
- For automatic-loader cargo work, stage one exact `ShuttleCargoWithdrawal`, apply and verify the CE
  magazine delta, then finalize cargo consumption. A rejected magazine commit requests exact
  magazine rollback and runs the existing source/transfer-state/near-host cargo recovery chain.
- For Pawn work, the carried stack is already outside cargo. Apply and verify the CE magazine delta
  before consuming the exact carried count; roll the magazine back if that consumption cannot be
  completed. Partial Manual/RequiredForFire work requeues the strongest existing intent.
- The CE removal facet quotes only the authoritative AmmoDef/count. It does not clear the magazine,
  create Things or select a destination; the existing durable removal refund holder and cargo/near-
  host fallback remain the transaction owner.
- Treat `compatible-cargo-ammo-missing` as an expected automatic-loader deferral when the matching
  cargo count is zero. It does not invalidate a later successful Pawn commit; cargo acceptance
  still requires a separate positive cargo-to-magazine conservation record.
- Preserve the established Manual fill-magazine contract during the CE cutover: a queued Manual
  request blocks firing, while AutoTopOff waiting remains non-blocking. Use the existing Cancel
  Reload command to release a partially filled weapon for firing; revisit this only as a separate
  fire-control/reload UX decision, not as an implicit backend semantic change.
- Accept the first cargo gate from the transaction diagnostic plus the final authority report: the
  diagnostic supplies both exact before/after magazine and cargo counts, while the report proves
  the completed request/executor state and CE/core authority invariants. A separate pre-report is
  not needed when those records are contiguous and unambiguous.
- Keep reload intent distinct from reload transport in live evidence. A player-issued Manual request
  can complete through the cargo transaction; that proves manual-command cargo conservation, not
  automatic `AutoTopOff` triggering.
- Accept the loaded-removal refund gate when the pre-removal authoritative CE count and cargo count,
  post-removal module absence and surviving same-ammo weapon's cargo projection form one exact
  conservation record. The removed runtime gun need not remain available for a post-removal report.
- For AutoTopOff, permit an already-active burst to keep consuming before reload owns the idle
  executor. Commit must calculate the exact deficit from the authoritative CE magazine at completion;
  the live `278` baseline, `271 -> 280` commit and cargo `280 -> 271` prove no stale-count overwrite.
- A backend report with `selectedShuttle=false` after load is selection evidence only, not reload-
  persistence evidence. Do not unpause or infer claim loss until the same shuttle is selected and
  its per-module authority/request/executor fields are reported.
- Functional post-load completion can close the Pawn Job persistence gate even if the paused module
  snapshot was missed: require a pre-save claimed executor and a post-load exact `pawn commit` from
  the same module. A final selected report remains useful for request/authority display evidence,
  but the authority-gated exact commit is sufficient for this functional persistence gate.
- Accept partial-stack continuation from consecutive exact commits on the same module when the
  retained Manual request, rather than another player command, owns the second trip. The existing
  Cancel Reload live result covers deliberate release of that retained request.
- Keep global Legacy registration until the parent weapon plan supplies the Native replacement.
  “No Legacy execution” in this child milestone means an authored CE-active 6mm/40mm with CE
  authority resolves/caches only `combat-extended`; it does not authorize breaking CE-off saves or
  unrelated weapons.
- Treat an authored 6mm/40mm CE tuple failure as `Rejected` once CE is loaded. Silent Legacy
  fallback is unsafe after the complete cutover because it can recreate a second magazine/cycle
  path. Unrelated weapon Defs remain `NotApplicable`, and a busy Legacy source may remain Legacy
  only until its existing cycle/reload reaches the transfer-idle boundary.
- Keep `LogisticsAutoFeedEnabled` as common durable policy. In the CE backend it gates cargo
  automatic-loader admission on the derived cargo-logistics capability, matching the established
  Legacy meaning without exposing cargo holders or changing the exact withdrawal transaction.
- Definition-only diagnostics must use an explicitly labeled, synthetic idle Legacy-source
  context. They report backend candidacy, not the selected backend of any live module; only the
  per-module authority/read-model/cache fields are runtime evidence.
- Treat loader-versus-Pawn as executor selection, not two independent player policy switches. The
  remaining player switch controls whether refill requests are generated automatically; explicit
  Reload remains available when automatic refill is off.
- Cancel must suppress immediate automatic request regeneration. Therefore cancellation clears the
  current executor/request and disables automatic refill for that weapon, without changing Hold
  Fire, target, magazine count or cargo.
- Reuse the selected-map compound fire-control Reload cell as the Cancel Reload entry whenever any
  weapon request is active. The action cancels only weapons whose detached read model reports
  `CanCancelReload`; it does not add another Gizmo cell or mutate runtime state from draw code.
- Keep ordinary reload notifications player-facing: name the affected weapon/count and ammunition
  need by selected ammunition label, group mixed ammunition by type, suppress applied/failed/skipped
  counters during normal success, and show a technical reason only when a command actually fails.
- Supersede the earlier separate logistics-feed policy for M6-H1. Retain its serialized field and
  command seam for save compatibility, but normalize it off and do not expose it in weapon UI.
  Automatic reload is the sole player policy; an enabled ammo-loader selects direct cargo execution,
  otherwise eligible requests remain available to the Pawn hauling path.
- Describe automatic reload by the executor routes available to the player, not by the internal
  loader-first selection rule: off is `Automatic reload: off`, enabled without an installed loader
  is `Automatic reload: colonist`, and enabled with an enabled loader on that weapon's segment is
  `Automatic reload: ammo loader / colonist`. Resolve loader availability from
  `ShuttleModuleType.AmmoLoader`, never from DefName or localized-label substrings. Player-visible
  option/list punctuation also belongs to keyed text.
- Accept the 2026-08-04 user-run three-check matrix as focused live evidence: M6-H1 interaction,
  exact CE-off/CE-on old-stack identity/count continuity, and fixed-east compact-map hotspot
  alignment. Do not use that focused pass to close unrelated Vanilla, scale or broad UI matrices.

## Outcome / Handoff

Milestone 6-H1 source is implemented. The Defense card and Settings menu now expose one automatic-
reload policy as `off`, `colonist`, or `ammo loader / colonist`; the redundant logistics-feed policy
is normalized off and hidden, and fixed-ammunition weapons no longer show a disabled ammo-selection
pseudo-command. Loader presence is derived from the typed module classification rather than name or
label substrings, and the recent reload/menu player-text audit routes option and list formatting
through English/Chinese keyed text.

The final focused acceptance pass is complete. The user verified all three requested checks:
adaptive reload interaction, exact old-stack identity/count continuity across the CE-off/CE-on
comparison, and fixed-east compact-map hotspot alignment. The installed 6mm/40mm CE child plan has
no remaining unchecked Progress item; further work resumes from the parent weapon-system plan.
Single and group Reload feedback reports affected
weapons and requested rounds, including an explicit all-full result. The selected-map compound
fire-control panel now changes its existing Reload cell into Cancel Reload while a request is active,
dispatches the existing per-weapon cancel command in a group, and immediately invalidates its
60-tick projection cache after a successful command. Both CE and Legacy cancel drivers also disable
automatic refill so an empty auto-fire weapon cannot recreate `RequiredForFire` on the next tick.
The Release build completes with 0 warnings/0 errors, content validation parses 172 XML files and
both 3472-key language tables with 0 failures, and the adaptive Defense/map source-contract gate
passes. The user subsequently accepted the live selected-map reload/cancel, automatic-reload actor
labels and durable-cancel behavior; Milestone 6-H1 is closed.

Milestone 6 source and automated gates are complete. CE-active authored 6mm/40mm runtime code has
no reference to `ShuttleWeaponReloadService`, `LegacyWeaponBackend` or the old tick/burst pipeline.
The persisted `legacy` marker remains only as the one-time migration source token, and global
Legacy registration remains available for CE-off/non-cut-over weapons. Fresh-process reports prove
matching CE/read-model counts, CE cached/selected authority, `legacyRuntimeActive=False` and
`cutoverInvariant=True` for three installed 40mm modules and the installed 6mm module. The Defense
screenshot exposes the real state/policies/actions, and the existing M5 live record proves the same
backend-routed 6mm Cancel command restores firing. Milestone 6 and the installed 6mm/40mm CE child
plan are accepted. Global Legacy removal remains a separate parent milestone and must wait for the
Native replacement used by CE-off/non-cut-over weapons.

Milestone 1 source is implemented. With CE active, the two existing authored ammo DefNames are
patched to `CombatExtended.AmmoDef`, inherit the appropriate CE ammo base, remain explicitly visible
and droppable before backend registration, and map through their own CE AmmoSetDefs to the existing
authored CE projectiles. The installed weapons do not yet receive a `CompAmmoUser`; the current core
magazine and reload service remain the only live authority.

The main Release build and the development probe Release build pass with 0 warnings/0 errors.
Content validation now includes version-conditional XML and parses 171 files with 0 failures. Exact
XML checks find both base nodes, all seven ammo patch selectors, both AmmoSetDefs, both projectile
links and both CE ammo categories. The main DLL has 0 Combat Extended assembly references. The
392-file release manifest includes the new CE AmmoSet XML and excludes the development probe.
Built/deployed probe hashes both equal
`746A6D27053D09C9A9D8BDA5E7C738C459B1830C7546F0FA5A1B440FD6CE17A2`.

The CE-active Def and reload portion of the Milestone 1 live gate passes. CE-off startup and exact
old-save per-stack identity/count continuity remain. No production CE backend or magazine authority
transfer is complete until the later gates and manual tests pass.

The first supplied live run passes the CE-active behavior gate. It reports 1,800 rounds across four
6mm AmmoThing stacks and 410 rounds across four 40mm AmmoThing stacks, with the correct ammo classes,
AmmoSets and projectiles. Two 40mm weapons consumed exactly 40 cargo rounds each and reached
`280/280`, leaving source counts of 60 and 20. The 6mm weapon first consumed 200 cargo rounds, then
one Manual command completed two bounded Pawn trips (`200 -> 700 -> 1000`); the partial completion
retained the Manual request and the final completion cleared it. The completion profile records
three full and one partial completion with zero `partial reload stopped manual` events. No
incompatible-ammo, CE owner or duplicate-consumption error appears. Stack traces still name
`LegacyWeaponTickDriver`, which is expected and proves Milestone 1 did not silently introduce a
second CE magazine authority.

Milestone 1B is implemented. Backend bindings now require independent ammo-read, ammo-command and
removal-refund facets. `LegacyWeaponBackendFactory` adapts the existing reload service into those
facets, the Defense read-model builder consumes a detached backend snapshot, player select/reload/
cancel/policy commands resolve the selected binding, and module removal asks that binding for the
sole magazine quote. No Scribe field, magazine count, reload cadence, firing path, Pawn Job or cargo
transaction changed.

Verification for Milestone 1B: the combined main Release build, CE feasibility project and CE
runtime-probe project each pass with 0 warnings/0 errors. Content validation parses 171 XML files,
finds 19 required runtime assets and finishes with 0 failures. `git diff --check` reports only the
repository's existing LF-to-CRLF conversion warnings. Live UI command and loaded-module replacement
smoke tests remain appropriate before Milestone 3, but the next implementation milestone is the
conditional production assembly and registration/cold-load gate.

Milestone 2 source and automated gates are complete. `CeleTech_Shuttle_CombatExtended.dll` is built
directly into the CE-conditional assembly folder. Its static bootstrap registers one typed factory
into the shared internal Registry. Compatibility evaluation recognizes only the authored 6mm and
40mm module/ammo-set/ammo/projectile tuples, creates no gun or runtime state, and reports
`authority-cutover-pending`; Registry therefore continues to select `legacy`. A focused DevMode
action reports registration, both typed probes and the selected fallback.

The main Release build automatically builds the production CE assembly and passes with 0 warnings/
0 errors. The production, feasibility and runtime-probe projects also pass independently with
0 warnings/0 errors. Metadata validation proves the main DLL has no `CombatExtended` reference and
the conditional DLL references both `CeleTech_Shuttle` and `CombatExtended`. Content validation
parses 171 XML files, requires 20 runtime assets and finishes with 0 failures. The 393-file release
manifest contains `CeleTech_Shuttle_CombatExtended.dll` and excludes the development probe; the
created zip passes contamination and all 20 required-entry checks. `git diff --check` reports only
the repository's LF-to-CRLF conversion warnings.

The remaining Milestone 2 gate is necessarily in-game: full-process cold start once with CE active
and once without CE, plus the DevMode registration report on the CE-active run. No further authority
or firing code should be added until those records pass.

The first CE-active cold start did not pass: neither the bootstrap log nor DebugAction appeared.
`Player.log` proves the DLL was found, then rejected during `Assembly.GetTypes()` because
`IShuttleWeaponBackendFactory` could not be resolved from the main assembly context. The authored
DLL, friend name and referenced type all validate offline; the causal difference is load-folder
order. `LoadFolders.xml` now loads `/` before `1.6/CombatExtended`, so the main assembly and its
internal contracts are present before the conditional factory is scanned. A second full-process
restart is required to close the gate.

The second CE-active cold start passes after correcting load-folder order. The bootstrap reports
`registered=True`, assembly `CeleTech_Shuttle_CombatExtended`, backend `combat-extended`, and the
loaded CE assembly's authored metadata version `0.0.0.0`. The DevMode report resolves both authored
module Defs. Each typed probe returns `NotApplicable:authority-cutover-pending`, while Registry
resolution succeeds with `selected=legacy` and `Supported:legacy-runtime`. This is the exact
Milestone 2 safety result: the typed assembly and compatibility checks are live, but no CE magazine
or firing authority has been activated. Only the CE-off full-process restart remains.

The CE-off full-process restart also passes. The conditional assembly is absent as intended and no
missing CE type/reference error appears, closing Milestone 2. Milestone 3 begins with a read-only
installed-magazine migration preflight: it may construct and mutate only a transient CE runtime
gun, must prove the source core count remains unchanged, and may not set a durable authority marker
or replace `ShuttleWeaponRuntimeState.gun` until that live report passes.

The Milestone 3 preflight source is implemented. Two separate conditional runtime gun Defs model
the exact installed 6mm/40mm capacities and authored CE AmmoSets. Focused production classes own
the compatibility tuple, transient gun creation, typed magazine access, exact staging and detached
reporting. The DevMode action `CE installed magazine transfer: preflight selected shuttle` stages
each selected shuttle weapon's current count into a transient `CompAmmoUser`, proves the source
core count/selection did not change, and logs per-module conservation evidence. It does not cache
the gun, modify `ShuttleWeaponRuntimeState`, set an authority marker, tick a CE Verb or consume
cargo. Main and production Release builds pass with 0 warnings/0 errors; content validation parses
172 XML files, requires 21 runtime assets and reports 0 failures; the 394-file release dry-run
retains the new conditional Def file. Live Def inheritance, `MagSize` and exact installed-state
reports remain the gate before durable transfer code.

The supplied selected-shuttle preflight passes all three installed weapons. Two 40mm magazines
stage exactly `240/280 -> 240/280`, the empty 6mm magazine stages `0/1000 -> 0/1000`, every source
reports `sourceUnchanged=True`, and the summary is `inspected=3 ready=3 allReady=True`. This closes
the transient construction/capacity/conservation gate for both authored calibers. The unrelated
preceding `WeaponRefundBaseline` entry quotes 90 rounds from a replaced 40mm module and does not
participate in the preflight.

The synchronous authority-transfer boundary is now implemented but not connected to Registry
selection. Runtime save version 9 carries the single authority discriminator. The source magazine
relinquishes count/selection only when its expected values still match and no automatic/Pawn
reload executor or weapon cycle is active; the separate CE gun is already fully staged before that
write. Rollback restores the original gun and exact core values in the same call. Direct Legacy
Pawn-reload entry points now reject CE-owned state, closing the path that could otherwise recreate
an empty core magazine after cutover. The combined Release build passes with 0 warnings/0 errors,
content validation parses 172 XML files and reports 0 failures, and `git diff --check` reports only
the repository's existing LF-to-CRLF warnings. The next live gate is the DevMode action
`CE installed magazine transfer: commit/rollback selected shuttle`; production selection still
remains Legacy until CE firing and reload drivers can assume authority in the same cutover.

The supplied transaction probe closes that gate for full magazines: both 40mm modules preserve
`280`, the 6mm module preserves `1000`, every commit changes authority to `combat-extended`, every
rollback returns it to `legacy`, and the summary is `inspected=3 passed=3 allPassed=True`.

Milestone 4 now has focused production components for typed gun access, the minimal CE magazine
owner token, exact-stock `Verb_ShootCE` replacement, authored muzzle injection and shot start. The
custom Verb reuses the already-proven CE line/collision/projectile implementation and binds
directly to module/slot/runtime references, so it performs no controller/profile lookup per shot.
A separate transient production probe stages the installed count, forces SingleFire/Snapshot,
fires one real CE projectile per authored installed weapon, and verifies callback count, CE ammo
delta, fractional projectile origin and unchanged Legacy source. It still does not commit magazine
authority or change Registry selection. Combined Release build and 172-file content validation
pass with 0 warnings/errors/failures; the production shot boundary is the next live gate.

The first production shot boundary run passes both 40mm modules and safely rejects the 6mm shot.
Each 40mm transient magazine changes `280 -> 279`, reports one completion callback, an attached CE
owner, exact fractional projectile-origin parity and an unchanged `280 -> 280` Legacy source. The
6mm source also remains unchanged at `1000`, and its CE magazine remains `1000`, but CE rejects
`TryStartCastOn` before a callback or projectile. Verse's exact start path proves this means
`CanHitTarget` returned false for the fresh Idle Verb; it is not an ammo-owner or consumption
failure. Do not bypass CE's decision. The deployed follow-up now records CE's own hit report plus a
failure-only line trace containing range and actual Pawn/cover cells. This diagnostic does not run
on successful shots or the production hot path. Release build and content validation continue to
pass with 0 warnings/errors/failures; rerun against a clear cell to classify the 6mm rejection.

The clear-cell rerun closes the production single-shot gate for every installed weapon. Both 40mm
modules consume exactly one CE round (`280 -> 279`), and the 6mm module consumes exactly one CE
round (`1000 -> 999`). All three casts are accepted, each produces one completion callback, each
leaves the Legacy source count unchanged, and every observed projectile origin matches the existing
fractional muzzle resolver output; the summary is `inspected=3 passed=3 allPassed=True`. The earlier
6mm rejection was therefore target-specific CE hit validation, not module replacement, ownership,
ammo compatibility or muzzle binding. CE's rejection remains authoritative and is not bypassed.

The next production gate is implemented as a bounded, runtime-only full-burst batch. Each compatible
installed module stages its own transient CE gun, selects BurstFire/Snapshot and then advances only
that gun's `VerbTracker` once per normal game tick. Separate session, batch coordinator and report
types keep asynchronous testing out of the shot lifecycle and backend factory. The report requires
the authored 6mm `12`-round or 40mm `8`-round delta, one completion callback, unchanged Legacy source
and final fractional projectile-origin parity. It neither commits the authority marker nor replaces
the installed gun. Combined Release build passes with 0 warnings/0 errors, content validation parses
172 XML files with 0 failures, and `git diff --check` reports line-ending warnings only. The next
live gate is `CE production burst boundary: fire transient installed weapons...` against a clear
cell within 30 tiles.

The first full-burst run safely stops all three installed 40mm modules before casting with
`ce-fire-mode-unavailable:BurstFire`. Owner attachment and transient magazine staging succeed, while
both the Legacy and CE counts remain unchanged. Current CE source inspection explains the result:
`AutoFire` returns the Def-authored full `burstShotCount`; `BurstFire` exists only for an optional,
smaller `aimedBurstShotCount`. The shared shot lifecycle now exposes a narrowly named full-burst
selection that chooses `AutoFire` and returns CE's actual `ShotsPerBurst`; the probe no longer guesses
the enum from its English name.

The corrected full-burst run closes the cadence gate for both authored weapon families. Each 40mm
module consumes exactly `8` transient CE rounds (`280 -> 272`) over `49` tracker ticks; the 6mm
module consumes exactly `12` (`1000 -> 988`) over `33` tracker ticks. All three casts are accepted,
produce one completion callback, preserve the complete Legacy source, and report matching final
fractional muzzle/projectile origins; the summary is `inspected=3 passed=3 allPassed=True`. The
unrelated refund-baseline line only quotes the previously loaded 40mm module and does not
participate in the burst transaction.

The proven one-tick `VerbTracker` operation now lives behind a focused production driver rather
than inside the DevMode session. The probe consumes that same driver, and its next report includes
the landed host rotation so the remaining North/East/South/West muzzle matrix is attributable
without relying on screenshots or player memory. Registry selection and magazine authority remain
unchanged.

The separately deployed development Runtime Probe still contains an owner-token `BurstFire` action
for the earlier two-shot/save-mid-burst experiment. Selecting an authored shuttle runtime gun in
that old action correctly rejects it because those guns expose full `AutoFire`, not optional short
`BurstFire`. Its DevMode labels now say `short-burst (legacy dev)`, and its failure message directs
the tester to the production full-burst action. This is probe-menu clarification, not a production
weapon-mode change.

The next firing-only production slice is implemented without selecting the CE backend. A focused
CE cycle driver binds the owned Verb, delegates forced/automatic target decisions to the existing
engagement and targeting services, advances the CE tracker once per game tick, and applies warmup,
completion cooldown and active-power state through the shared cycle policy. A separate projection
reports firing watts only; it does not know cargo or reload. Legacy now consumes that same stateless
timing/power policy, removing duplicated backend calculations without changing its shot or ammo
path.

The live probe creates an isolated `ShuttleWeaponRuntimeState`, a transient prepared CE gun and a
private power-demand sink for one selected installed module. It preflights a hostile forced target,
runs target acquisition, warmup, a full CE burst and complete cooldown at normal game-tick cadence,
then checks exact ammo delta, callback count, power watts, authored muzzle origin and unchanged
installed source. It never replaces the installed gun, commits the magazine-authority marker,
withdraws cargo, or sends test demand to the real shuttle bus. The next live action is
`CE production firing cycle: selected installed weapon...`.

The family-level firing-cycle live gate is now closed. The earlier installed 40mm `module-11`
record reports `expectedShots=8`, `burstTrackerTicks=49`, `callbacks=1`, exact `5400/5400` peak
power, unchanged Legacy source and matching projectile origin. The supplied installed 6mm
`module-16` rerun reports `warmup=1/1`, `expectedShots=12`, `burstTrackerTicks=33`,
`callbacks=1`, `cooldownAtCompletion=4/4`, `ce=1000->988`, `source=1000->1000`,
`peakWatts=1400/1400`, `originMatches=True`, `passed=True` and `failure=none`. The surrounding
`WeaponBaseline` records belong to separate Legacy automatic-fire cycles; they do not mutate the
probe's transient magazine.

Formal Milestone 4 cutover source is now implemented. The conditional factory returns a complete
CE binding only for an already-authoritative CE gun or an authored Legacy weapon at a fully idle
transfer boundary. Lifecycle performs the proven synchronous magazine/gun transfer and binds the
production CE muzzle Verb; focused drivers own CE tick, forced-target evaluation, firing-power
projection, detached ammo reads, common policy commands and the temporary loaded-removal guard.
The CE tick owns no cargo operation or reload commit. Insufficient ammunition stops firing and
retains a durable reload intent; actual cargo refill and positive loaded-ammo refund remain
Milestone 5. A selected-shuttle registration report now records authority, runtime gun, CE count,
empty relinquished core count and Registry selection for live verification.

Automated verification after this cutover source passes: the combined Release build deploys the
main, integrations and conditional CE assemblies with 0 warnings and 0 errors; content validation
parses 172 XML files, finds 21 required runtime assets and reports 0 failures; `git diff --check`
reports no whitespace errors and only the repository's existing LF-to-CRLF warnings.

The first production authority report after a full-process `test1` load passes all three installed
weapons. `module-10` and `module-11` each bind `CT_Shuttle_CE_RuntimeGun_40mmCIWS` with
`ceLoaded=280/280`; `module-16` binds `CT_Shuttle_CE_RuntimeGun_6mmPointDefense` with
`ceLoaded=1000/1000`. Every module reports `authority=combat-extended`, `coreAmmo=<none>:0`,
`resolved=True`, `selected=combat-extended` and `Supported:ce-authority-active`. There is no CE
backend lifecycle warning. The two preceding Def-only lines still select Legacy because they have
no installed authority context and are not evidence of live-module fallback. This closes the
production idle transition but not ordinary fire or a reload of an already-CE-authoritative save.

Ordinary installed-state execution is now observed for both families. Before loading `test2`, the
selected-shuttle authority report still shows all three modules on the typed CE backend, with core
ammo empty and CE counts reduced to `module-10=269/280`, `module-11=274/280` and
`module-16=883/1000`. The 2,500-tick profile records weapon power demand and no invalid Registry
binding. Exact full-burst deltas are not claimed because the supplied interval contains ordinary
automatic/interrupted combat rather than an isolated one-burst record.

The subsequent `test2` load did not yet pass persistence. Verse emitted one
`Replaced verb CombatExtended.Verb_ShootCE/...` warning for each runtime gun, then the report was
run with `selectedShuttle=false`, so neither preserved counts nor post-load module binding were
recorded. Source comparison identifies the mismatch: the saved tracker contained the runtime-
installed `CeWeaponMuzzleVerb`, while each Def requested a new stock `Verb_ShootCE`. Both runtime
Defs now declare `CeWeaponMuzzleVerb` directly, and content validation requires that contract.
Release build passes with 0 warnings/0 errors; content validation passes 172 XML files, 21 runtime
assets and the new two-gun persistent-Verb assertion with 0 failures. A full-process reload is
required because RimWorld does not reload Def-authored Verb classes inside the current process.

The clean `test2` rerun closes the persistence gate. Its selected-shuttle report restores the exact
pre-save counts `269/280`, `274/280` and `883/1000`; every module remains
`authority=combat-extended`, uses the matching CE runtime gun, reports `coreAmmo=<none>:0`, resolves
to `combat-extended` with `Supported:ce-authority-active`, and the supplied record contains no new
Verb-replacement warning. Over the following 2,500 ticks the weapon runtime records positive firing
power demand, 10,000 valid power-dispatch bindings and zero invalid bindings. Because the current
compound fire-control UI cannot reliably isolate one cannon for exactly one burst, the exact
per-burst requirement remains owned by the already-passing transient 8-shot/12-shot probes; it is
not repeated through ordinary controls. Milestone 4 is accepted. Proceed to Milestone 5 cargo-backed
CE reload and exact refund without removing Legacy yet.

Milestone 5 production source is now deployed. The backend binding requires a manual-reload facet;
Legacy and CE both use the existing Pawn hauling shell through their own implementation. CE
automatic-loader work submits the authored reload watts, waits the authored work ticks, withdraws
one exact cargo stack through the proven synchronous transaction and commits the same positive delta
to `CompAmmoUser`. Partial stacks requeue the strongest intent. Pawn completion uses the same
magazine accessor and consumes only the exact carried delta after the magazine accepts it. Loaded
module removal now quotes the CE AmmoDef/count into the existing durable refund preparation chain.
The report action includes cargo stock and reload request/work/executor/blocker fields.

Automated Milestone 5 verification passes: the combined Release build deploys main, integrations
and conditional CE assemblies with 0 warnings and 0 errors; content validation parses 172 XML files,
requires 21 runtime assets, preserves the persistent CE muzzle-Verb assertion and reports 0
failures. Static audit finds no CE `LoadAmmo`, CE/Pawn reload entry point or irreversible core cargo
consume call in the production compatibility source, and controller manual-job routing no longer
calls the Legacy reload service or recreates common magazine values. Live cargo/Pawn/refund
conservation remains open.

The first Milestone 5 live log closes the basic Pawn-commit gate for both 40mm modules. Each CE
magazine changes from `240/280` to `280/280` with `committed=40`; because the diagnostic is written
after exact carried-stack destruction, each record proves the matching map-ammo decrement. CE
authority and empty core magazines are retained in the supplied baseline report. Cargo commit,
partial/interrupted Pawn work, save/load and loaded-module refund remain open.

The next supplied record also commits exactly 500 carried 6mm rounds into an empty CE magazine.
It then remains under the still-queued Manual fill request because no enabled same-segment Ammo
Loader can finish the remaining 500. This explains the observed no-fire result; canceling reload
should release the already-loaded 500 rounds without altering their count. Cargo commit and a
cancel-then-fire confirmation remain open.

The follow-up closes both of those immediate checks. After Cancel Reload, module-16 fires 33 rounds
from its partial magazine and then completes the first manually requested cargo transaction with
exact conservation; this is not AutoTopOff evidence:
`magazine=467->967`, `cargo=500->0`, `committed=500`. The final backend report shows
`authority=combat-extended`, `coreAmmo=<none>:0`, `reloadRequested=False:None`, `reloadWork=0/0`,
`reloadExecutor=None` and no blocker. Basic Pawn and cargo commits now pass; at that point loaded
removal/refund, partial-stack continuation, interruption and save/load still remained open.

The following report closes loaded removal/refund for module-10: its authoritative `280/280`
magazine disappears with the module and the surviving 40mm module reports cargo rising from 0 to
280. CE authority remains active and core remains empty. Basic Pawn, manually requested cargo and
loaded-removal/refund gates now pass; automatic top-off, partial/interrupted continuation and
save/load remain open.

The automatic-top-off record then closes the remaining basic trigger gate. With no Manual Reload
command, module-11 starts from `278/280`, finishes its active burst at 271 and automatically commits
nine cargo rounds to reach 280 while cargo falls from 280 to 271. Final state is idle, request-free,
CE-authoritative and core-empty. Only partial-stack continuation plus interruption/save-load remain
before Milestone 5 acceptance.

The next save/load attempt records module-18's pre-save Manual request and Pawn executor while the
CE magazine is empty. The post-load report was run without a selected shuttle and is therefore
inconclusive; a paused, selected-shuttle report must precede resuming the Pawn Job.

After resume, that same module-18 Job commits exactly 40 carried rounds into the empty CE magazine.
This closes functional Pawn save/load continuity. Since the magazine remains partial, the retained
Manual request should acquire another bounded Pawn trip without a second Reload command; that is the
next partial-stack continuation check.

The retained request subsequently commits the second map stack exactly `40 -> 80` without another
Reload command, closing the last open partial-continuation gate. Together with exact manual cargo,
AutoTopOff, loaded removal/refund, cancel-then-fire and claimed-Pawn save/load evidence, installed CE
Milestone 5 is accepted. No additional M5 game test is required.

## Next Session Resume Note (2026-08-03)

Resume this plan at Milestone 4. Do not start the formal CE backend cutover yet. The production CE
firing components exist, but Registry selection and installed magazine authority intentionally
remain Legacy until the complete firing-cycle probe passes in game.

The current working tree is intentionally dirty and contains the accumulated weapon/CE work after
commit `383d174` (`Checkpoint reload promotion and CE audit`). Do not reset, checkout or discard
uncommitted files. The last automated verification after the firing-cycle implementation was:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`:
  0 warnings, 0 errors; main, integrations and conditional CE DLLs deployed.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: 172 XML files,
  21 required runtime assets, 0 failures.
- `git diff --check`: no whitespace errors; only the repository's existing LF-to-CRLF warnings.

The latest supplied full-burst log contains four orientation runs:

- `hostRotation=1` (East), `2` (South) and `3` (West) all pass all three installed weapons.
  Each 40mm gun consumes exactly 8 transient CE rounds (`280 -> 272`) over 49 tracker ticks; the
  6mm gun consumes exactly 12 (`1000 -> 988`) over 33 tracker ticks. Every run reports one callback,
  `sourceUnchanged=True`, `originObserved=True` and `originMatches=True`.
- `hostRotation=0` (North) is inconclusive, not a demonstrated rotation bug. That run targeted
  `Thing_Limestone17425`. The first 40mm cast was accepted but stopped after 5 rounds, consistent
  with the target being destroyed during the burst. The other 40mm and 6mm casts were rejected by
  CE with `没有视线`; the trace explicitly contains an intervening `ChunkSlate`. Repeat only the
  North run with `CE production burst boundary: fire transient installed weapons...`, targeting a
  clear empty cell within 30 tiles with no chunk, wall or shuttle footprint on the line. Do not use
  the legacy-development short-burst actions.

After the North matrix is closed, run the new action
`CE production firing cycle: selected installed weapon...`:

1. Fully restart RimWorld so both newly built DLLs load.
2. Land and power the shuttle. Put the real installed weapons on hold fire so Legacy fire cannot
   damage the probe target concurrently.
3. Select the shuttle, invoke the action, choose one 40mm module, then select a hostile Pawn or
   building in clear line of sight and range. The cycle probe deliberately disallows empty cells.
4. Repeat for the 6mm module. Use a very durable target (the earlier War Queen is suitable) so it
   survives the complete authored burst; the probe spawns real CE projectiles.
5. Require `[CeleTech Shuttle][CE Production Cycle Probe]` to report `passed=True`, exact
   warmup/cooldown and peak-power pairs, the authored shot delta, `callbacks=1`,
   `sourceUnchanged=True`, `originObserved=True` and `originMatches=True` for both weapon families.

If either cycle report fails, diagnose the exact reported stage before changing backend selection.
If both pass, update Progress/Verification/Outcome, then implement the narrow formal CE firing and
muzzle authority cutover. Keep reload/cargo/refund out of that slice. Subsequent order remains:
Milestone 5 CE cargo reload/refund cutover, then Milestone 6 read-model/UI authority cutover and the
Legacy removal gate. Do not remove LegacyBackend before those gates pass.

## Next Session Resume Note (2026-08-03, formal cutover source)

The transient family-level firing-cycle gate passes and the formal CE firing/muzzle binding is now
built and deployed. Fully restart RimWorld with CE active before testing; the old process still has
the pre-cutover assemblies loaded.

Use a powered landed shuttle with the authored 6mm/40mm weapons idle. After several ticks, select
the shuttle and run `CE production backend: report registration`. Each authored module must report
`authority=combat-extended`, the matching `CT_Shuttle_CE_RuntimeGun_*`, the exact preserved CE
count/capacity, `coreAmmo=<none>:0`, `resolved=True`, `selected=combat-extended` and
`Supported:ce-authority-active`. Then exercise one forced full burst for 40mm and 6mm through the
ordinary shuttle command surface, save/load while idle, and repeat one burst. No production-probe
action should be needed for the ordinary fire path.

The supplied `test1` load now satisfies that first authority-report step for all three installed
weapons. Continue at the ordinary-fire step: fire one normal full burst from either 40mm module and
one from the 6mm module, record the CE magazine deltas, save while every weapon is idle, fully exit
RimWorld, reload that save, rerun the authority report, and repeat the two normal bursts. Do not use
the transient production probes for this acceptance pass.

The supplied follow-up satisfies the corrected `test2` save/load gate with exact count continuity,
CE authority and no replacement warning in the supplied record. Do not require the ordinary fire-
control surface to isolate one cannon or stop at one burst. Milestone 4 is closed; resume at
Milestone 5's live validation.

The Milestone 5 source is built and deployed, so positive loaded removal and reload are no longer
intentionally blocked after a full restart. First run only the cargo path: keep an enabled Ammo
Loader on the weapon's parent segment, place matching authored ammo in shuttle cargo, record the
selected module's `ceLoaded` and `cargoAmmo` from the backend report, press its normal Reload command,
wait until `reloadRequested=False` and `reloadWork=0/0`, then rerun the report. Require magazine gain
to equal cargo loss exactly and retain CE authority/core zero. With detailed diagnostics enabled,
`[CeleTech Shuttle][CE Reload] cargo commit` records the same before/after delta. This test does not
require isolated firing or an exact one-burst setup.

After the cargo path passes, test the existing Pawn shell separately by leaving matching ammo on the
map and making the automatic cargo path unavailable; then test one loaded module removal and require
an exact matching ammo refund in cargo or near the shuttle. Save/load/interruption and partial-stack
continuation follow those two basic commits. Do not remove Legacy until Milestone 6 closes.

The supplied follow-up has already passed that basic Pawn shell step for both 40mm modules:
`240 -> 280`, `committed=40` twice. It did not exercise cargo because 40mm reported `cargoAmmo=0`
and the only positive cargo stock belonged to an already-full 6mm magazine. Resume with one
non-full weapon plus matching cargo ammo; no isolated firing count is required to create the
shortage.

The next follow-up also passes the manually requested cargo step for module-16 with exact
`+500/-500` conservation and proves Cancel Reload restores firing from a partial CE magazine. It
does not yet validate automatic top-off triggering. Resume at one loaded-module removal and exact
refund, then automatic top-off and partial/interrupted/save-load continuation.

The supplied removal follow-up now passes that refund step: module-10 is absent and its exact 280
loaded 40mm rounds appear in cargo. Resume at automatic top-off, then partial/interrupted/save-load
continuation; do not remove Legacy until the milestone closes.

The supplied automatic follow-up also passes: no Manual Reload command was issued, and the exact
`magazine=271->280`, `cargo=280->271` transaction completes after the active burst. Resume with one
save/load during in-progress reload, then partial-stack/cancellation interruption coverage.

The current save/load attempt functionally passes: the pre-save module-18 Pawn claim resumes after
load and commits exactly `0 -> 40`. Select the shuttle for a final state report, then place one more
matching partial 40mm stack on the map and require a second `pawn commit` without pressing Reload
again. Cancel afterward to clear the intentionally retained Manual fill request.

The supplied continuation follow-up completes that final check with an exact second
`magazine=40->80`, `committed=40` trip and no new Reload command. Milestone 5 is closed. Cancel any
remaining partial Manual request for ordinary play, then resume development at Milestone 6's
read-model/Legacy-removal gate rather than running another M5 test.
