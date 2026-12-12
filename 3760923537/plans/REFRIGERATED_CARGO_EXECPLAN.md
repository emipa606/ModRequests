# REFRIGERATED_CARGO_EXECPLAN

## Purpose / Big Picture

Implement refrigerated shuttle cargo as a dedicated temperature-controlled cargo
holder system. Refrigerated cargo must remain separate from normal transporter
cargo, support multiple installed refrigerated module instances, preserve cold
storage semantics during launch/world travel/arrival, and provide an optional
automatic transfer path from normal loaded cargo into cold cargo.

The design must not globally turn `CompTransporter.innerContainer` or
`ActiveTransporterInfo.innerContainer` into cold storage.

## Scope

This plan does:

- Add refrigerated cargo module defs and XML configuration.
- Add a host-level refrigerated cargo registry that owns per-module cold holders
  keyed by `moduleInstanceID`.
- Add a lightweight fixed-temperature holder contract used by a narrow
  temperature patch.
- Add a service boundary for normal cargo to refrigerated cargo transfer.
- Add manual and optional automatic transfer from normal loaded cargo into cold
  cargo.
- Add launch export, rollback, flight staging, and arrival restore for cold
  cargo without losing flight-time temperature.
- Count refrigerated cargo mass in cargo display, cargo capacity checks, and
  launch validation.

This plan does not:

- Freeze ordinary `CompTransporter` or `ActiveTransporterInfo` holders globally.
- Put cargo truth in `ShuttleProfile`.
- Store installed module topology in runtime state.
- Scan map storage, stockpiles, or jobs for automatic transfer.
- Spawn a real building per refrigerated module.
- Treat cold cargo as free mass or hidden storage.

## Architecture Constraints

- AssemblyState remains install topology and static per-instance configuration.
- RuntimeState may store only live tick/throttle/status values for automatic
  transfer, not cold cargo contents.
- ShuttleProfile may expose derived refrigerated capability snapshots, but must
  not own cargo contents.
- UI reads through read models and writes through commands.
- Runtime systems must not directly access `CompTransporter`, normal cargo
  `ThingOwner`, or launch staging containers. They call a cargo cold transfer
  service.
- Bridge/service code may adapt to current vanilla transporter cargo backend,
  but this boundary must stay narrow so a later native cargo backend can replace
  `CompTransporter`.

## Refrigerated Cargo Invariants

- Cold cargo is owned by dedicated `IThingHolder` instances, never by a Def.
- If multiple refrigerated modules exist, cold holders are keyed by
  `moduleInstanceID`.
- Every cold holder can resolve the module instance it belongs to.
- Only active cold holders and refrigerated launch staging holders may return
  the target cold temperature.
- Do not patch `CompTransporter` or `ActiveTransporterInfo` globally.
- Disabled or unpowered refrigeration must not continue returning
  `targetTemperatureC`.
- If refrigeration is inactive, the fixed-temperature holder contract returns
  false and the vanilla parent-holder ambient chain decides temperature.
- Cold cargo mass counts toward cargo display, cargo capacity, and launch
  validation.
- Auto-transfer scans normal loaded cargo only through a cargo service/broker
  boundary.
- Auto-transfer never scans maps, storage zones, stockpiles, jobs, or
  WorkGivers.
- Transfer into cold cargo is atomic: failure leaves source and cold holder
  unchanged.
- Cold holder non-empty blocks removal of its owning module unless explicitly
  transferred out first.
- Launch with cold cargo requires refrigerated launch transfer support.
- Cold cargo must not be mixed into ordinary `ActiveTransporterInfo.innerContainer`
  for flight unless flight-time temperature behavior is explicitly accepted.
- Arrival restore happens before `base.Impact()` handles ordinary cargo.
- Restore failure must never destroy cold cargo.

## Non-Negotiable Gate

These checks are hard requirements for implementation batches:

1. Do not patch `CompTransporter`.
2. Do not globally patch `ActiveTransporterInfo` temperature.
3. Cold cargo must not use ordinary `ActiveTransporterInfo.innerContainer` as
   its final flight holder.
4. All cold holders are keyed by `moduleInstanceID`.
5. Disabled or unpowered holders must not return `targetTemperatureC`.
6. Automatic transfer must not scan maps or stockpiles.
7. Transfer/export/restore failure must not destroy or vanish cold cargo.
8. Cold cargo mass must count in snapshots, capacity, and launch validation
   before any player-facing transfer path exists.
9. Non-empty cold holders must block removal of their owning module.
10. Launch must be blocked when cold cargo exists and refrigerated launch
    transfer service is unavailable.

Minimal foundation batch status:

- Gates 1-2: satisfied by only patching `ThingOwnerUtility.TryGetFixedTemperature`
  for `IShuttleFixedTemperatureHolder`.
- Gate 3: no launch path exists yet; future launch batch must use refrigerated
  staging holder.
- Gate 4: satisfied by per-module records keyed by `moduleInstanceID`.
- Gate 5: satisfied by `TryGetFixedTemperature` returning false unless
  reconcile marks cooling active.
- Gates 6-7: no transfer/export/restore path exists in the foundation batch;
  there are still no map, stockpile, destroy, or vanish paths in refrigerated
  cargo code.
- Gate 8: mass is available through registry service methods, but snapshot,
  capacity display, and launch-mass accounting remain Milestone 3 work. Current
  launch validation blocks non-empty cold holders before cold cargo can fly.
- Gate 9: implemented for remove, replace, and segment-removal command paths.
- Gate 10: implemented as a launch-validator placeholder until refrigerated
  launch transfer staging exists.

## Fixed Temperature Contract

Add a small holder-facing interface:

```csharp
internal interface IShuttleFixedTemperatureHolder
{
    bool TryGetFixedTemperature(out float temperatureC);
}
```

The Harmony patch for `ThingOwnerUtility.TryGetFixedTemperature` should do only:

```csharp
if (holder is IShuttleFixedTemperatureHolder fixedHolder &&
    fixedHolder.TryGetFixedTemperature(out float temperatureC))
{
    __result = true;
    temperature = temperatureC;
    return false;
}
```

The patch must not scan modules, cargo, profiles, maps, or power networks. All
expensive validation is owned by the holder/registry/runtime state and cached or
updated through normal module/profile/power events.

## Module Def Fields

Expected fields for `ShuttleRefrigeratedCargoModuleDef`:

- `targetTemperatureC = -10f`
- `coldCargoMassCapacityKg`
- `requirePoweredCooling = true`
- `inactiveTemperatureFallbackC = 14f` optional and not used by default
- `blockLaunchIfColdCargoCannotBeTransferred = true`
- `blockRemovalWhenColdCargoNotEmpty = true`
- `autoTransferEnabledByDefault`
- `autoTransferIntervalTicks`
- `maxStacksMovedPerInterval`
- `autoTransferOnlyWhenCoolingActive = true`
- `requiresCargoLogisticsForAutoTransfer = true`
- `autoTransferRottableItems = true`
- `allowCorpses`
- `allowPartialStackTransfer = false`
- `autoTransferFilter`

`autoTransferFilter` is reserved for future automatic transfer candidate
selection. Manual transfer does not use it as a cold cargo acceptance filter.
If refrigerated cargo needs XML-configured admission rules for manual transfer,
add a separate `coldCargoAcceptanceFilter` field instead of overloading the
auto-transfer setting.

Per-module player options such as automatic transfer enabled/disabled live in
the module instance `instanceConfig`, not in RuntimeState.

## Runtime / Holder Model

Use a host-level registry comp, not one holder comp per installed module:

- `CompShuttleRefrigeratedCargoRegistry : ThingComp, IThingHolder`
- `RefrigeratedCargoHoldRecord : IExposable, IThingHolder,
  IShuttleFixedTemperatureHolder`

Each hold record stores:

- `moduleInstanceID`
- `moduleDefName`
- `ThingOwner<Thing> contents`
- transfer/temperature diagnostics if needed

The registry reconciles records against installed modules:

- Create missing records for installed refrigerated modules.
- Keep orphaned records for recovery if they still contain cargo.
- Refuse module removal when the corresponding record is non-empty, unless an
  explicit transfer-out path succeeds.
- Expose child holders so save/load, nested holders, and inspection work
  correctly.

## Cooling Activation

Cooling is active only when the owning module instance is valid and all required
conditions pass:

- Module instance still exists.
- Module is enabled.
- Module def resolves and has refrigerated cargo capability.
- Cooling has required power, or `requirePoweredCooling` is false.
- The holder is not orphaned or failed.

When cooling is inactive, `TryGetFixedTemperature` returns false. It should not
force 14C; the vanilla ambient holder chain decides the fallback temperature.

UI should show:

- `Cooling: Active`
- `Cooling: Disabled`
- `Cooling: Unpowered`
- `Effective temperature: -10C` or `ambient`

## Progress

- Added load-time cold routing so selected cargo can carry a pending refrigerated
  destination plan while vanilla hauling still owns the actual map pickup and
  delivery flow.
- Disabled the refrigerated cargo background auto-transfer scan by default; cold
  movement now happens on load delivery or through explicit manual transfer
  commands.
- Hardened pending cold destination matching with optional quality and
  hit-point fingerprints for fallback def/stuff matches while preserving old
  save compatibility when those fields are absent.
- Updated Load Cargo tooltip text and refrigerated bay configuration language to
  describe "cold routing on load" instead of implying a continuing background
  auto-transfer scan.

## Verification

- Build target: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Manual checks still needed in-game: matching food routes to cold storage after
  pawn delivery; non-matching cargo enters ordinary cargo; cancel/clear queued
  load removes pending destinations; save/load preserves pending routes; no
  idle background transfer moves ordinary cargo.

## Decision Log

- Kept existing internal `AutoTransfer` class/property names for this small
  compatibility pass, but changed player-facing language to "cold routing on
  load" so the UI matches the new delivery-time routing behavior.
- Pending destination records only enforce quality/hit-point comparisons when a
  new record actually saved those values. Old records fall back to def/stuff
  matching.

## Outcome

- Cold-routing semantics remain command/backend owned: `BeginLoading` plans only,
  pawns still haul, and delivered things are routed at transporter acceptance.

## Cargo Transfer Service

Add a service boundary:

```csharp
internal interface IShuttleCargoColdTransferService
{
    bool TryAutoTransferToColdCargo(
        string moduleInstanceID,
        int maxStacks,
        ThingFilter filter,
        out int movedCount,
        out string failureReason);
}
```

Implementation details may inspect the current normal cargo backend
(`CompTransporter`) internally, but runtime systems and UI must not.

Transfer transaction order:

1. Select candidate stack from normal loaded cargo.
2. Check refrigerated module capacity before taking anything.
3. Take from normal cargo holder.
4. Add to the target cold holder.
5. On any failure, return the thing to the original normal cargo holder and
   notify transporter/backend state as needed.

Capacity checks include:

- Per-module refrigerated capacity.
- Whole-shuttle cargo/launch mass, including normal cargo plus refrigerated
  cargo plus module mass.

## Automatic Transfer

The refrigerated cargo runtime system only handles throttling and command-level
coordination:

- No map scans.
- No direct transporter scans.
- No UI direct holder mutation.
- Call `IShuttleCargoColdTransferService`.
- Respect `autoTransferOnlyWhenCoolingActive`.
- Use `autoTransferIntervalTicks`.
- Move at most `maxStacksMovedPerInterval`.
- Use deterministic ordering supplied by the transfer service.

Candidate order should be stable:

- transporter index
- loaded index
- thing ID
- defName

Default candidate filter:

- item category only
- rottable items when `autoTransferRottableItems` is true
- optional corpse support through `allowCorpses`
- XML `autoTransferFilter`

## Launch Transfer Design

Do not export cold cargo directly into ordinary `ActiveTransporterInfo.innerContainer`
for flight-time ownership.

Use a refrigerated launch staging holder:

```text
Cold holder on landed shuttle
  -> refrigerated launch export
  -> RefrigeratedLaunchStagingHolder
  -> incoming restore before base.Impact
  -> same moduleInstanceID cold holder on landed shuttle
```

The staging holder must implement `IShuttleFixedTemperatureHolder` and preserve
the exported source temperature while in flight. It may be attached to a shuttle
holder transfer state object, a custom active transporter extension, or another
durable launch payload holder, but it must be saved across world travel.

If a temporary implementation must put cold cargo into ordinary
`ActiveTransporterInfo.innerContainer`, the plan must explicitly accept that
flight-time refrigerated temperature is not guaranteed or prove that held
rottables do not tick during flight. This is not the preferred path.

## Launch Transaction Boundary

Launch should treat normal cargo and refrigerated cargo as one transaction:

1. Validate normal cargo and refrigerated cargo.
2. Begin launch transaction.
3. Export normal cargo.
4. Export refrigerated cargo to refrigerated staging.
5. Create manifest entries.
6. Create leaving skyfaller.
7. Commit.

Failure rollback order:

1. Roll back refrigerated cargo export.
2. Roll back normal cargo export.
3. Restore launch runtime/energy state as current launch service requires.

Cold export must not be a detached side effect outside the launch transaction.

## Manifest Requirements

`ShuttleHolderLaunchManifest` entries for refrigerated cargo must include:

- `HolderKind = RefrigeratedCargo`
- `ModuleInstanceID`
- source holder kind
- thing ID / load ID
- defName
- original stack count
- mass at export
- source temperature C
- export tick
- transfer phase

Restore must target the same `moduleInstanceID`. If the module instance no
longer exists, use the failure policy below rather than destroying the thing.

## Arrival Restore Failure Policy

Arrival restore runs before `base.Impact()`.

Preferred path:

1. Restore to the same moduleInstanceID cold holder.
2. If that fails but normal cargo is available, move to normal cargo and log a
   warning.
3. If that fails, leave it for `base.Impact()` to place as ordinary cargo.

Restore failure must never destroy cold cargo. It should log enough diagnostic
context to identify the module instance and thing.

## UI / Commands

UI read model should expose per refrigerated module:

- module label
- moduleInstanceID
- cooling status
- effective temperature label
- capacity used / capacity max
- content rows
- auto-transfer enabled
- transfer blocked reason

Commands:

- Toggle automatic transfer for a refrigerated module instance.
- Transfer selected normal cargo stack to a selected refrigerated module.
- Transfer selected refrigerated stack back to normal cargo.
- Optional later command: empty refrigerated module into compatible cold/normal
  storage before removal.

## Milestones

### Milestone 1: Plan and defs

Goal:
- Establish XML-driven refrigerated cargo module config and invariants.

Actions:
- Add `ShuttleRefrigeratedCargoModuleDef`.
- Add XML def(s).
- Add profile contribution fields if needed for read models/capability summary.

Verification:
- Config errors catch invalid temperatures, capacity, and intervals.

### Milestone 2: Registry and fixed-temperature holder

Goal:
- Store per-module cold cargo safely and provide active fixed temperature.

Actions:
- Add registry comp and hold records.
- Add holder initialization/reconciliation.
- Add `IShuttleFixedTemperatureHolder`.
- Add narrow Harmony patch for fixed temperature.

Verification:
- Save/load preserves multiple cold holders.
- Disabled/unpowered holders do not return target temperature.

Manual persistence checklist for this milestone:

- Spawn or load a modular shuttle with `CompShuttleRefrigeratedCargoRegistry`.
- Install two refrigerated cargo modules and confirm two records are created,
  each with a different `moduleInstanceID`.
- Inject a rottable test item into each record through a temporary dev/debug
  helper, debugger, or save edit.
- Confirm that an item held by an enabled and powered record reports
  `AmbientTemperature` equal to the module `targetTemperatureC`.
- Disable the module through a temporary save/debug edit and confirm the record
  no longer returns the target fixed temperature.
- Save and reload.
- Confirm both records still exist, each item remains in the same
  `moduleInstanceID` record, and each item's `ParentHolder` chain points through
  its `RefrigeratedCargoRecord`.
- Confirm records are `awaiting-reconcile` or inactive immediately after load
  until controller tick reconciliation runs.
- Confirm an enabled, powered module returns `targetTemperatureC`.
- Confirm disabling the module causes `TryGetFixedTemperature` to return false.
- Confirm unpowered internal bus causes `TryGetFixedTemperature` to return false.
- Confirm removing a module record in AssemblyState leaves non-empty cold cargo
  orphaned and non-cooling, not destroyed.
- Confirm two refrigerated modules never share or swap cold holder contents.
- Confirm ordinary transporter cargo and other non-refrigerated `IThingHolder`
  chains are unaffected by the temperature patch.
- Confirm a non-empty cold holder blocks module removal and launch until the
  future explicit transfer/staging path is implemented.

### Milestone 3: Cargo read model and mass accounting

Goal:
- Make cold cargo visible and counted.

Actions:
- Extend cargo snapshot/read models.
- Include cold cargo in mass display and launch mass validation.
- Add UI rows/status for refrigerated modules.

Verification:
- Cold cargo is not free mass.
- UI distinguishes normal cargo from refrigerated cargo.

### Milestone 4: Manual and automatic transfer

Goal:
- Move loaded normal cargo into cold cargo through a service boundary.

Actions:
- Add `IShuttleCargoColdTransferService`.
- Add atomic transfer and rollback.
- Add commands for manual movement.
- Add runtime throttling for auto-transfer.

Verification:
- Full cold holder leaves normal cargo unchanged.
- Failed add rolls back to original normal cargo.
- Auto-transfer does not scan maps or touch UI state.

Earlier manual-transfer scoped batch:

- Implement only the reusable manual transfer service and command boundary.
- Do not add automatic transfer runtime ticking.
- Do not add launch staging or manifest changes.
- Do not add full UI.
- Service may adapt to the temporary vanilla transporter backend internally, but
  UI/runtime/launch callers must not directly manipulate `ThingOwner`.

5D scoped batch: minimal automatic transfer

- Add a built-in `RefrigeratedCargoRuntimeSystem` registered through
  `BuiltInShuttleModuleRuntimeRegistry`.
- Runtime scheduling is per installed refrigerated module instance. The runtime
  state stores only live throttle/status fields such as next check tick, last
  moved tick, last moved count, last failure tick, and last failure reason.
  Cargo contents remain in the registry/backend holders.
- The runtime system ticks at a coarse interval and each module also observes
  its XML `autoTransferIntervalTicks`; there is no per-tick cargo scan.
- Automatic transfer is enabled from the module def default for this minimal
  batch. Future player-facing toggles should store per-instance settings in
  `ShuttleModule.instanceConfig`, not runtime state.
- Eligibility rules:
  - module is installed and enabled;
  - no active refrigerated launch manifest/staging exists;
  - the cold record exists and, when configured, is actively cooling;
  - cargo logistics/item transfer support is available when required;
  - only already-loaded ordinary cargo is considered;
  - map storage, stockpiles, listers, WorkGivers, jobs, and launch staging are
    never scanned;
  - candidate things must be items, not pawns, and corpses require
    `allowCorpses`;
  - when `autoTransferRottableItems=true`, candidates must have
    `CompRottable`;
  - `autoTransferFilter`, when present, further restricts automatic candidates;
  - capacity and partial-stack rules follow the existing cold transfer service.
- Reuse `ShuttleCargoColdTransferService` for the actual atomic movement. The
  runtime system must not directly inspect or mutate normal cargo `ThingOwner`
  instances.
- Lifecycle guards:
  - disabled or unpowered modules do not auto-transfer;
  - active refrigerated launch transfer blocks auto-transfer;
  - failed transfer attempts do not destroy or vanish cargo;
  - automatic transfer never moves cold cargo back to ordinary cargo.
- Failure throttling:
  - expected no-candidate states are recorded without warning spam;
  - hard failures are stored in runtime state and retried after the configured
    interval or a conservative backoff;
  - repeated failures do not log every tick.
- Test checklist:
  - with auto-transfer disabled by XML, loaded ordinary cargo remains in normal
    cargo;
  - with auto-transfer enabled by XML, loaded rottable items move into the
    matching cold holder after the interval;
  - non-rottable items do not move when `autoTransferRottableItems=true`;
  - disabled or unpowered modules do not auto-transfer;
  - active refrigerated launch staging suppresses auto-transfer;
  - full cold holder leaves normal cargo unchanged;
  - failed destination add rolls back to normal cargo;
  - save/load preserves runtime throttle state without moving cargo during load;
  - build passes and static search finds no map/storage/job scans in the auto
    transfer runtime path.

5E scoped batch: per-module auto-transfer filter and configuration boundary

- Keep two filter concepts separate:
  - Auto-transfer filter controls which already-loaded ordinary cargo is moved
    into refrigerated cargo by the runtime scheduler.
  - Cold cargo acceptance filter would control what may enter the cold holder at
    all. It is not implemented in 5E and must never block transfer out when it
    is added later.
- Add `ShuttleRefrigeratedCargoConfigState` under AssemblyState, with one
  `ShuttleRefrigeratedCargoModuleConfig` per `moduleInstanceID`.
- Persist per-module fields:
  - `moduleInstanceID`
  - `autoTransferEnabled`
  - `hasCustomAutoTransferFilter`
  - `autoTransferFilter`
- RuntimeState remains live-only: next check tick, last moved counts, last
  failure tick/reason/status. It must not own configuration.
- Effective config resolution:
  - enabled comes from instance config when present, otherwise
    `moduleDef.autoTransferEnabledByDefault`;
  - filter comes from custom instance filter when present, otherwise
    `moduleDef.autoTransferFilter`;
  - missing filter means pass after hard safety rules.
- Expose only a read-only resolved config service/snapshot to runtime context.
  Do not expose mutable AssemblyState to runtime systems.
- Add command boundary:
  - `SetRefrigeratedCargoAutoTransferEnabledCommand`
  - `SetRefrigeratedCargoAutoTransferFilterCommand`
  - `ClearRefrigeratedCargoAutoTransferFilterCommand`
- Commands validate `moduleInstanceID`, require
  `ShuttleRefrigeratedCargoModuleDef`, mutate AssemblyState config only, mark
  read models dirty, and never touch runtime state, cold holders, or transfer
  services.
- Update `ShuttleCargoColdTransferService.TryAutoTransferLoadedCargoToCold` to
  accept the effective auto-transfer filter. Manual normal-to-cold and
  cold-to-normal transfer must not use this filter.
- Candidate ordering remains:
  1. hard safety rules;
  2. effective auto-transfer filter;
  3. cold capacity;
  4. existing authoritative transfer method.
- Add only minimal Cargo View controls on refrigerated cards:
  - auto-transfer enabled checkbox;
  - `Refrigerated auto-transfer filter` configure button;
  - clear custom filter button when a custom filter is active.
- Future map loading is explicitly out of scope. A future flow may use this
  filter to help select map things for the normal cargo loading queue, then the
  5D/5E runtime moves already-loaded matching cargo into cold holders.

### Milestone 5: Launch staging and manifest

Goal:
- Preserve cold cargo ownership and temperature during launch/world travel.

Actions:
- Add refrigerated staging holder.
- Extend holder launch manifest with refrigerated cargo entries.
- Export cold cargo after normal cargo commit and before leaving skyfaller spawn.
- Roll back refrigerated export before rolling back normal cargo.
- Restore before incoming `base.Impact()`.

Verification:
- Multiple refrigerated modules restore to their matching `moduleInstanceID`.
- Flight staging holder returns refrigerated temperature when active.
- Restore failure does not destroy cargo.

Next scoped batch:

- Implement launch staging only after the current manual transfer UI checkpoint.
- Add a dedicated refrigerated launch staging holder that implements
  `IThingHolder` and `IShuttleFixedTemperatureHolder`.
- Do not put refrigerated cargo into ordinary
  `ActiveTransporterInfo.innerContainer` as its flight-time holder.
- Extend the holder transfer manifest with refrigerated entries keyed by
  `moduleInstanceID`, source record identity, thing ID, defName, stack count,
  mass, source temperature, and transfer phase.
- Add launch validation that allows non-empty cold cargo only when refrigerated
  launch staging support is available.
- Export cold cargo after normal launch cargo is prepared, and roll it back
  before normal cargo rollback if any later launch step fails.
- Restore refrigerated cargo to the matching module record before ordinary
  impact cargo handling.
- Define restore fallback without destroying cargo: matching cold holder first,
  then normal cargo if safe, then ordinary impact cargo as the last resort.
- Keep automatic transfer and any broader refrigerated cargo UI out of this
  batch.

### Milestone 6: Removal, disabled, and failure states

Goal:
- Close lifecycle edge cases.

Actions:
- Block module removal while that module's cold holder is non-empty.
- Stop cooling and auto-transfer when disabled or unpowered.
- Surface clear UI reasons.
- Keep orphaned non-empty holders recoverable.

Verification:
- Disabled module with contents no longer returns target temperature.
- Removing one of two refrigerated modules checks only its own holder.
- Disabled or unpowered refrigerated modules with cold cargo block launch.
- Inactive cooling must not enter refrigerated launch staging.

## Progress

- 2026-05-02: Drafted plan from design discussion. Adopted dedicated per-module
  cold holders, fixed-temperature holder contract, service-bound auto-transfer,
  refrigerated launch staging, and pre-impact restore.
- 2026-05-02: Implemented foundation batch: refrigerated module def, host-level
  registry comp, per-module `RefrigeratedCargoRecord`, fixed-temperature holder
  interface, narrow `ThingOwnerUtility.TryGetFixedTemperature` patch, host XML
  comp registration, and per-tick registry reconciliation after power tick.
- 2026-05-02: Hardened the foundation batch: added registry read/service methods
  for records, mass, cooling status, removal checks, and launch blocking; added
  lifecycle reconciliation from controller bind, creation, load, command success,
  profile reconciliation, tick after power, and arrival; added command-level
  removal protection for refrigerated modules.
- 2026-05-02: Finished foundation cleanup: launch readiness now reports the
  refrigerated cargo launch-transfer blocker, and the temporary cargo-sensitive
  assembly guard treats any non-empty cold holder as loaded cargo until cargo
  snapshot integration includes refrigerated cargo.
- 2026-05-02: Fixed selection-time `IThingHolder` compatibility on the registry:
  `GetDirectlyHeldThings()` now returns a non-null empty direct holder so vanilla
  `ContainingSelectionUtility.SelectableContainedThings()` cannot throw while
  clicking the shuttle.
- 2026-05-02: Implemented the manual refrigerated cargo transfer service batch:
  added `IShuttleCargoColdTransferService`, atomic normal-cargo-to-cold and
  cold-to-normal transfer methods, command objects, and a command handler wired
  into the controller dispatcher. This batch intentionally does not add
  auto-transfer, UI, launch staging, or manifest changes.
- 2026-05-02: Tightened the manual transfer pass: confirmed
  `ShuttleRefrigeratedCargoCommandHandler` is registered immediately after
  `ShuttleCargoCommandHandler`, enforced exact `index + thingIDNumber + defName`
  cargo matching, honored `allowPartialStackTransfer`, and reconciled the
  refrigerated registry before and after each transfer operation.
- 2026-05-02: Fixed manual transfer review issues before merge: split
  direction-level validation so moving cargo out of cold storage is allowed when
  cooling is disabled or unpowered, split item validation so move-out does not
  apply cold admission rules, selected normal cargo destinations by
  per-transporter free mass, and made rollback failures explicit with error logs.
- 2026-05-02: Added the minimal player-facing manual transfer entry in Cargo
  View: cargo snapshots now include refrigerated module read rows, normal loaded
  cargo rows can open a cold-holder target menu, cold cargo rows can move back
  to normal cargo, and the cargo card grid is responsive with at most two
  columns.
- 2026-05-02: Started Milestone 5A launch staging scaffolding: added durable
  per-module `RefrigeratedLaunchStagingHolder`, refrigerated launch manifest
  entries, host-level save/load ownership through
  `CompShuttleHolderLaunchTransferState`, and export/rollback/restore service
  skeletons. The existing non-empty cold holder launch block remains in place.
- 2026-05-02: Applied Milestone 5A review fixes: export now refuses any
  non-empty cold holder that is not actively cooling, restore-to-cold accepts an
  explicit success phase so rollback and arrival restore do not mix phases, and
  DevMode-only local export/rollback/dump gizmos were added for staging
  validation without real launch or launch-block relaxation.
- 2026-05-02: Implemented Milestone 5B launch lifecycle wiring after local
  DevMode export/dump/rollback validation passed: real launch now exports cold
  cargo to refrigerated staging after normal cargo handoff commit, rolls it back
  before normal cargo rollback on later launch failures, and restores staged
  cargo before incoming `base.Impact()`.
- 2026-05-02: Refined refrigerated launch readiness: non-empty cold holders no
  longer block solely because they contain cargo, but launch still blocks when
  refrigerated transfer state is unavailable, a refrigerated transfer is already
  active, the module def is missing, cooling is inactive, or the target
  temperature is invalid. Refrigerated cargo mass is included in launch loaded
  mass for energy and capacity validation.
- 2026-05-02: Applied Milestone 5B review follow-up: removed the old
  registry-level launch blocker entry point, added manifest consistency checks
  before restoring staged refrigerated cargo to cold holders, and documented the
  current direct `CompTransporter` arrival fallback as a last-resort path to
  replace with a cargo-backend restore seam later.
- 2026-05-02: Implemented Milestone 5C launch/recovery hardening: active
  refrigerated launch transfers now block removal/replacement of the referenced
  module instance, arrival normal-cargo fallback moved out of
  `ModularShuttleIncoming`, restore/rollback diagnostics now flag missing
  staging holders and unmatched staging contents, and DevMode dump includes
  detailed staging holder state.
- 2026-05-02: Applied Milestone 5C small hardening fixes: launch readiness now
  blocks inactive cooling and invalid target temperatures regardless of
  `blockLaunchIfColdCargoCannotBeTransferred`, active refrigerated staging is
  treated as transient loaded cargo during assembly mutation checks, and arrival
  fallback now documents its temporary `CompTransporter` adapter boundary.
- 2026-05-02: Implemented Milestone 5D minimal automatic transfer: added a
  per-module refrigerated cargo runtime state and runtime system, exposed a
  narrow refrigerated cold transfer service to runtime contexts, added automatic
  loaded-cargo candidate selection inside `ShuttleCargoColdTransferService`, and
  enabled automatic rottable transfer by default in the refrigerated module XML.
- 2026-05-02: Implemented Milestone 5E per-module auto-transfer configuration:
  added AssemblyState-owned refrigerated cargo config records, commands for
  enable/filter/clear, read-only runtime resolution, effective-filter transfer
  service input, and minimal Cargo View controls for the auto-transfer filter.
- 2026-05-02: Updated the 5E filter dialog close semantics: closing the
  refrigerated auto-transfer filter window saves changed edits, while opening
  and closing without changes does not create a redundant custom filter.
- 2026-05-02: Hardened 5E auto-transfer activation: refrigerated config
  commands now mark runtime sync dirty, and explicit XML/player auto-transfer
  filters can select non-rottable item cargo without being blocked by the
  default rottable-only fallback.
- 2026-05-03: Fixed the P0 refrigerated arrival fail-open path. Arrival restore
  now returns a structured `RefrigeratedCargoRestoreResult`, blocks
  `base.Impact()` on `FatalUnresolved`, explicitly marks normal/impact fallback
  phases, and keeps unresolved but still-owned cargo in refrigerated staging as
  a saved recovery quarantine instead of allowing an owner/manifest mismatch to
  proceed silently.
- 2026-05-03: Added shuttle-owned emergency transfer recovery for P0
  rollback-to-source/staging failures. `CompShuttleHolderLaunchTransferState`
  now saves an emergency recovery `ThingOwner`, and refrigerated export,
  refrigerated restore/fallback, refrigerated cold-transfer rollback, cargo
  broker rollback, MedicalBay patient rollback, and Habitat food rollback paths
  try that owner before leaving any taken Thing/Pawn unresolved.
- 2026-05-12: Reworked refrigerated load admission toward load-plan routing:
  `BeginLoadCargoCommand` still writes only vanilla transporter `leftToLoad`,
  but now also records a durable pending cold-destination plan under
  `ShuttleRuntimeState`. `CompModularTransporter` listens for the vanilla
  `INotifyHauledTo` delivery event and routes the just-delivered stack into the
  planned cold holder through `ShuttleCargoColdTransferService`, falling back to
  normal cargo if the target is no longer valid. The old background runtime
  scan is skipped by default.

## Verification

- 2026-05-02: Planning-only change. No build run; no source files changed.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-02: Static search over refrigerated foundation files found no
  `CompTransporter`, `ActiveTransporterInfo`, `Destroy`, `Vanish`, map lister,
  stockpile, slot group, or store settings references. The only Harmony patch is
  `ThingOwnerUtility.TryGetFixedTemperature`.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after foundation hardening.
- 2026-05-02: Static search confirmed only `RefrigeratedCargoRecord` implements
  `IShuttleFixedTemperatureHolder`; the registry, normal transporter cargo, and
  ActiveTransporterInfo do not implement the fixed-temperature contract.
- 2026-05-02: Confirmed `CompProperties_ShuttleRefrigeratedCargoRegistry` is
  present on `CT_ModularShuttleHost`.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after readiness/assembly-guard cleanup.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the registry selection fix.
- 2026-05-02: Static search over refrigerated transfer service and command
  files found no `Destroy`, `Vanish`, map, stockpile, launch staging,
  auto-transfer, or tick references.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the manual transfer service batch.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after refrigerated load-plan routing.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the manual transfer P0 tightening.
- 2026-05-02: Static search over refrigerated transfer service and command
  files found no `Destroy`, `Vanish`, map, stockpile, launch staging,
  auto-transfer, or tick references after the P0 tightening.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the manual transfer review fixes.
- 2026-05-02: Static search over refrigerated transfer service and command
  files again found no `Destroy`, `Vanish`, map, stockpile, launch staging,
  auto-transfer, or tick references after the manual transfer review fixes.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after adding the minimal Cargo View
  refrigerated transfer UI and two-column responsive card layout.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after Milestone 5A launch staging
  scaffolding.
- 2026-05-02: Static search over `Source\Cargo\Refrigerated` found no
  `ActiveTransporterInfo`, `innerContainer`, `Destroy`, `Vanish`,
  auto-transfer, UI, command gizmo, or tick references in the refrigerated cargo
  implementation.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the Milestone 5A review fixes.
- 2026-05-02: Static search over `Source\Cargo\Refrigerated` still found no
  `ActiveTransporterInfo`, `innerContainer`, `Destroy`, `Vanish`,
  auto-transfer, or tick references after the review fixes.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after Milestone 5B real launch wiring.
- 2026-05-02: Static search over refrigerated launch staging/manifest/service
  files found no `ActiveTransporterInfo`, `innerContainer`, `Destroy`,
  `Vanish`, auto-transfer, stockpile, or map-lister references. The only `Tick`
  search hits were `exportTick` manifest timestamps.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the Milestone 5B review follow-up.
- 2026-05-02: Static search confirmed launch validation/readiness uses only
  `ShuttleRefrigeratedCargoLaunchTransferService.TryGetLaunchReadinessBlocker`;
  the old `TryGetLaunchBlockedColdCargo` entry point has been removed.
- 2026-05-02: Static search confirmed DevMode local recovery hooks remain:
  `[DEV] Dump refrigerated cargo manifest` and
  `[DEV] Rollback refrigerated cargo staging`.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after Milestone 5C launch/recovery
  hardening.
- 2026-05-02: Static search confirmed
  `ShuttleRefrigeratedCargoLaunchTransferService` has no
  `ActiveTransporterInfo` or `innerContainer` references.
- 2026-05-02: Static search confirmed `ModularShuttleIncoming` no longer
  directly references `CompTransporter` or `GetDirectlyHeldThings`.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the Milestone 5C small hardening
  fixes.
- 2026-05-02: Static search confirmed the refrigerated launch transfer service
  still has no `ActiveTransporterInfo` or `innerContainer` references after the
  small hardening fixes.
- 2026-05-02: Static search confirmed `ModularShuttleIncoming` still has no
  direct `CompTransporter` or `GetDirectlyHeldThings` references after the
  small hardening fixes.
- 2026-05-02: User reported Milestone 5C passed in-game validation.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after Milestone 5D minimal automatic
  transfer.
- 2026-05-02: Static search over `Source\Runtime\Modules\RefrigeratedCargo` and
  `ShuttleCargoColdTransferService` found no map, stockpile, lister,
  WorkGiver, job, `ActiveTransporterInfo`, `innerContainer`, `Destroy`, or
  `Vanish` usage in the 5D auto-transfer path. The only `Destroyed` hits are
  validity checks against already-selected things.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after Milestone 5E per-module
  auto-transfer filter configuration.
- 2026-05-02: Static search over `Source\Runtime\Modules\RefrigeratedCargo` and
  `ShuttleCargoColdTransferService` found no map, stockpile, lister,
  WorkGiver, job, `ActiveTransporterInfo`, `innerContainer`, `Destroy`, or
  `Vanish` usage in the 5E auto-transfer path.
- 2026-05-02: Static search over the 5E config/command/UI/runtime files found
  no fixed-temperature patch, launch staging export, or arrival restore
  changes.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the refrigerated auto-transfer
  filter dialog close-semantics fix.
- 2026-05-02: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the close-to-save and explicit
  filter auto-transfer fixes.
- 2026-05-02: Static search over `Source\Runtime\Modules\RefrigeratedCargo` and
  `ShuttleCargoColdTransferService` still found no map, stockpile, lister,
  WorkGiver, job, `ActiveTransporterInfo`, `innerContainer`, `Destroy`, or
  `Vanish` usage after the close-to-save and explicit-filter fixes.
- 2026-05-03: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after the refrigerated arrival
  fail-closed restore fix.
- 2026-05-03: Static search confirmed `TryRestoreBeforeImpact` now has one
  structured-result caller in `ModularShuttleIncoming`, and no old ignored bool
  restore call remains.
- 2026-05-03: Static search over `Source\Cargo\Refrigerated` and
  `Source\World\ModularShuttleIncoming.cs` found no refrigerated
  `ActiveTransporterInfo` usage. The remaining `innerContainer` hits are the
  incoming skyfaller owner itself and the explicit ordinary-impact fallback
  argument.
- 2026-05-03: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors after adding emergency transfer recovery.
- 2026-05-03: Static search over `Source\Cargo Source\Comps Source\Launch`
  found remaining `ThingOwner.Take(...)` paths only in refrigerated transfer,
  cargo broker, Habitat food withdrawal, and Habitat inventory dining food;
  each touched path now has source/staging, emergency-owner, or map-drop
  recovery. Larger Habitat manifest rollback diagnostics remain a manual audit
  follow-up.

Manual local validation checklist for 5A review fixes:

- In DevMode, install and power a refrigerated cargo module.
- Put one rottable item into the module's cold holder through Cargo View.
- Use `[DEV] Export refrigerated cargo staging`.
- Confirm the item leaves the cold holder and appears in the matching
  `RefrigeratedLaunchStagingHolder`.
- Confirm the item's `AmbientTemperature` while staged is the module
  `targetTemperatureC`.
- Use `[DEV] Dump refrigerated cargo manifest` and confirm it records
  `moduleInstanceID`, source module defName, thing defName, stack count, mass,
  source temperature, target temperature, and `InFlight` phase.
- Use `[DEV] Rollback refrigerated cargo staging`.
- Confirm the item returns to the same `moduleInstanceID` cold holder.
- Confirm staging holders and refrigerated manifest clear after successful
  rollback.
- Disable or unpower a refrigerated module that still contains cargo and confirm
  `[DEV] Export refrigerated cargo staging` fails before export.
- Confirm launch is still blocked while any cold holder is non-empty.

Manual real-game validation checklist for 5B:

- Launch with no cold cargo and confirm behavior is unchanged.
- Launch with cold cargo and confirm launch succeeds.
- Confirm cold cargo exports to `RefrigeratedLaunchStagingHolder`, not ordinary
  `ActiveTransporterInfo.innerContainer`.
- Force or simulate a launch failure after refrigerated export and confirm
  rollback restores cargo to the cold holder.
- Confirm incoming refrigerated restore runs before ordinary `base.Impact()`.
- Confirm landing restores cold cargo to the same `moduleInstanceID`.
- Save/load during flight and confirm refrigerated staging plus manifest persist.
- Disable or unpower a cold module with contents and confirm launch is blocked.
- Leave an active refrigerated transfer and confirm a subsequent launch is
  blocked.

## Decision Log

- 2026-05-02: Use host-level registry plus per-module hold records instead of a
  single `ThingComp` representing one cold module.
- 2026-05-02: Do not globally patch `CompTransporter` or
  `ActiveTransporterInfo` as refrigerated holders.
- 2026-05-02: Flight staging must also be a refrigerated fixed-temperature
  holder. Ordinary `ActiveTransporterInfo.innerContainer` is not acceptable for
  cold cargo unless flight-time temperature behavior is explicitly waived.
- 2026-05-02: Disabled or unpowered refrigeration returns no fixed temperature;
  vanilla ambient fallback decides the effective temperature.
- 2026-05-02: Runtime auto-transfer must call a cold transfer service rather than
  directly reading transporter containers.
- 2026-05-02: Until refrigerated launch staging exists, non-empty cold holders
  block launch instead of silently entering ordinary `ActiveTransporterInfo`
  cargo.
- 2026-05-02: Removal protection lives at the assembly command boundary for now,
  because it can check the exact `moduleInstanceID` being removed without adding
  a refrigerated runtime system in the foundation batch.
- 2026-05-02: Until refrigerated cargo joins the normal cargo snapshot, assembly
  commands that already block on loaded/queued cargo also treat non-empty cold
  holders as loaded cargo.
- 2026-05-02: Registry remains the parent/service holder for per-module cold
  records, but it also owns a non-null empty direct holder to satisfy vanilla
  `IThingHolder` callers that do not null-check `GetDirectlyHeldThings()`.
- 2026-05-02: Manual transfer uses a reusable service plus command boundary.
  The service may adapt to the current transporter cargo backend internally,
  while UI/runtime/launch callers continue to avoid direct `ThingOwner`
  mutation.
- 2026-05-02: Manual transfer remains item-only and module-capacity/whole-cargo
  capacity checked. It captures the taken stack count before `TryAdd` so target
  stack merging cannot falsely fail the transaction.
- 2026-05-02: Manual transfer commands require exact source identity. The UI
  must supply a current holder index, `thingIDNumber`, and `defName`; if any no
  longer matches, the service fails instead of searching for a replacement item.
- 2026-05-02: Moving into refrigerated cargo requires the selected cold holder to
  be actively cooling. Moving out of refrigerated cargo does not require active
  cooling and does not re-apply item admission rules, so disabled or unpowered
  modules cannot trap existing cargo.
- 2026-05-12: Refrigerated load routing is event-driven from the vanilla haul
  delivery (`INotifyHauledTo`) instead of a tick scan. Pending destination
  records are keyed by source thing/def/stuff and saved in runtime state; stale
  or invalid cold plans are consumed and the cargo remains in normal transporter
  storage.
- 2026-05-12: The first load-plan batch uses a conservative whole-selection
  rule: a selected stack/count goes to one matching cold holder only when it
  fits with currently reserved cold capacity. Otherwise it falls back to normal
  cargo instead of splitting across multiple cold holders.
- 2026-05-02: `autoTransferFilter` remains automatic-transfer-only. Manual
  transfer currently uses built-in cold admission rules; a future XML-driven
  manual admission policy should use a dedicated field.
- 2026-05-02: The first UI entry point for manual refrigerated transfer lives in
  Cargo View rather than a new full refrigerated cargo page. The UI consumes
  rebuilt cargo snapshots and executes commands; it does not mutate registry
  records or `ThingOwner` directly.
- 2026-05-02: Cargo View cards are capped at two columns and drop to one column
  on narrow widths, replacing the previous three-column layout that clipped row
  controls.
- 2026-05-02: Refrigerated launch staging is stored as dedicated per-module
  holders under host holder-transfer state instead of ordinary vanilla
  transporter flight storage. One staging holder per module preserves
  `moduleInstanceID` and per-module temperature.
- 2026-05-02: Milestone 5A only adds staging/manifest/service scaffolding. It
  does not connect export to the live launch transaction and does not remove the
  conservative launch blocker for non-empty cold holders.
- 2026-05-02: Refrigerated cargo may enter launch staging only from an actively
  cooling holder. Disabled, unpowered, or otherwise inactive cold holders with
  contents are refused before flight staging is created.
- 2026-05-02: DevMode refrigerated staging gizmos are local validation hooks
  only. They do not call real launch and must not be treated as launch readiness
  or player-facing UI.
- 2026-05-02: Real launch export runs after normal cargo handoff commit and
  before holder/habitat export and leaving skyfaller spawn. If any later launch
  step fails, refrigerated staging rollback runs before normal cargo rollback.
- 2026-05-02: Arrival restore runs from `ModularShuttleIncoming.Impact()` before
  ordinary `base.Impact()` cargo handling. Restore order is matching cold holder
  first, then normal cargo fallback, then ordinary impact fallback; failed
  restore paths keep cargo owned and do not destroy it.
- 2026-05-02: Readiness now treats refrigerated launch staging as implemented
  but conditional. It allows cold cargo only when the holder is actively cooling
  and the durable staging/manifest state is available.
- 2026-05-02: Flight mass accounting treats refrigerated cargo as already-loaded
  launch cargo even though it is not owned by `CompTransporter`.
- 2026-05-02: Manifest mismatches during refrigerated arrival restore must not
  silently restore to cold holders. The restore path now checks thing ID,
  defName, and stack count before cold-holder restore; mismatch logs an error
  and falls through to the normal cargo or ordinary impact fallback path.
- 2026-05-02: Direct `CompTransporter` access in
  `ModularShuttleIncoming.GetNormalCargoFallbackOwner` is accepted only as a
  Milestone 5B last-resort recovery fallback. Replace it with a cargo-backend
  restore service in a later batch.
- 2026-05-02: Active refrigerated launch transfer ownership is module-instance
  scoped. Removal, replacement, or segment removal blocks only when manifest
  entries or staging contents reference that exact `moduleInstanceID`.
- 2026-05-02: `ModularShuttleIncoming` must not adapt directly to
  `CompTransporter` for refrigerated fallback. The current fallback adaptation
  is isolated in `ShuttleCargoArrivalFallbackService`, which can later be
  replaced with a cargo-backend restore seam.
- 2026-05-02: Failed refrigerated restore or rollback paths must keep manifest
  and staging state intact for DevMode dump/rollback recovery.
- 2026-05-02: `blockLaunchIfColdCargoCannotBeTransferred=false` may only relax
  missing transfer-state/service blocking. It must not allow cold cargo with
  inactive cooling or an invalid target temperature to launch.
- 2026-05-02: Until refrigerated launch transfer state is fully folded into
  cargo snapshots, assembly mutation guards treat any active refrigerated
  manifest or staging holder as loaded/transient cargo.
- 2026-05-02: Minimal automatic transfer uses XML default enablement for now.
  Future player-facing toggles should write a per-module `instanceConfig`
  override rather than runtime state.
- 2026-05-02: `autoTransferEnabledByDefault` remains the only 5D enable switch.
  A per-module player toggle and command/UI/read-model support are deferred to
  a later milestone and should be stored in module `instanceConfig`.
- 2026-05-02: Runtime contexts may receive an
  `IShuttleCargoColdTransferService` as a narrow service seam. Refrigerated
  runtime systems still do not receive or manipulate the cargo backend or cargo
  holders directly.
- 2026-05-02: Automatic candidate scanning belongs inside
  `ShuttleCargoColdTransferService`, where the temporary vanilla transporter
  backend is already isolated. The runtime system only schedules and records
  status/throttle fields.
- 2026-05-02: `ShuttleCargoColdTransferService.TryAutoTransferLoadedCargoToCold`
  must also fail safe when refrigerated launch transfer staging/manifest is
  active, even though the runtime system checks this before calling it.
- 2026-05-02: Refrigerated auto-transfer filter is AssemblyState configuration,
  not runtime state and not a cold cargo admission policy. Manual transfer into
  cold cargo and transfer out of cold cargo intentionally ignore this filter.
- 2026-05-02: Runtime systems receive only a resolved read-only refrigerated
  auto-transfer config, while mutation remains behind command handlers.
- 2026-05-02: Future map auto-loading may use the same auto-transfer filter to
  populate the normal cargo loading queue, but the 5E runtime still only moves
  already-loaded ordinary cargo.
- 2026-05-02: Manual refrigerated transfer remains a deliberate override. It
  continues to ignore the automatic transfer filter, including when that filter
  disallows the item.
- 2026-05-02: `autoTransferRottableItems=true` is now a fallback for modules
  without an explicit auto-transfer filter. Once XML or per-module config
  supplies a filter, that filter controls automatic candidate selection for
  item cargo.
- 2026-05-03: Refrigerated arrival restore is fail-closed. `AllResolved` may
  continue impact after cold-holder restore or explicit normal/impact fallback;
  `Quarantined` may continue only when every unresolved manifest Thing is still
  in a saved recovery owner; `FatalUnresolved` must stop before
  `base.Impact()`.
- 2026-05-03: Disabled, unpowered, removed, or missing refrigerated modules are
  not treated as successful cold restores during arrival. The restore path must
  fall back to ordinary cargo/impact ownership or retain the Thing in
  refrigerated staging quarantine; otherwise it is fatal.
- 2026-05-03: Rollback-to-source/staging failure may not be log-only. Taken
  Things/Pawns must be recovered to the preferred owner, transfer staging,
  shuttle emergency recovery owner, or a valid map drop. If none succeeds, the
  caller must keep manifest/debug state and return/log a fatal unresolved
  result.

## Outcome

- Foundation pass complete: dedicated per-module cold holders, temperature patch,
  save/load holder ownership, lifecycle reconciliation, launch readiness,
  removal/assembly protection, and launch blocking are in place. Cargo snapshot
  UI, capacity accounting, manual or automatic transfer, and refrigerated launch
  staging remain later milestones.
- Manual transfer service pass complete: normal loaded cargo can be moved into a
  selected cold holder, and cold cargo can be moved back into normal loaded
  cargo, through commands and a reusable service. Full UI, auto-transfer, cargo
  snapshot integration, and refrigerated launch staging remain later milestones.
- Minimal manual transfer UI pass complete: Cargo View now displays refrigerated
  holders, exposes buttons for normal-to-cold and cold-to-normal manual
  transfer, includes cold cargo mass in the cargo snapshot, and uses a
  responsive two-column card layout. Automatic transfer and refrigerated launch
  staging remain later milestones.
- Milestone 5A scaffolding complete: durable refrigerated launch staging
  holders, manifest records, and export/rollback/restore service entry points
  are present and build cleanly. The system still blocks launch with cold cargo
  until the next batch wires and tests the full export/rollback/restore path.
- Milestone 5A review fixes complete: staging export requires active cooling,
  rollback and arrival restore phases are distinct, and DevMode local
  validation hooks are available. Launch remains blocked for non-empty cold
  holders.
- Milestone 5B real launch wiring complete: cold cargo exports into dedicated
  refrigerated staging during launch, remains outside ordinary
  `ActiveTransporterInfo.innerContainer` as its flight holder, rolls back before
  normal cargo rollback on later launch failures, restores before ordinary
  impact handling, and counts toward launch mass/capacity. Automatic transfer
  and broader refrigerated UI remain later work.
- Milestone 5B review follow-up complete: old non-empty-holder-only launch
  blocking has been removed from active code paths, staged cargo restore now
  validates manifest identity before cold-holder restore, DevMode recovery
  hooks remain available, and build passes. Real game flight/save-load tests
  remain the next manual validation step.
- Milestone 5C launch/recovery hardening complete: active refrigerated staging
  blocks lifecycle mutations for the referenced module instance, incoming
  fallback is behind a service boundary, restore diagnostics are clearer, and
  DevMode dump exposes detailed manifest/staging state. Automatic transfer and
  broader UI remain out of scope.
- Milestone 5C small hardening follow-up complete: inactive or invalid cooling
  always blocks launch readiness, active refrigerated staging is covered by the
  temporary assembly cargo guard, and the build remains clean.
- Milestone 5C is validated in-game and ready for checkpoint.
- Milestone 5D minimal automatic transfer implementation complete: eligible
  already-loaded rottable ordinary cargo can move into the owning cold holder on
  a throttled schedule through the existing transfer service. Full refrigerated
  UI, player toggle commands, and auto-transfer back to ordinary cargo remain
  out of scope.
- Milestone 5E implementation complete: each refrigerated
  module now has command-owned auto-transfer enable/filter configuration in
  AssemblyState, runtime resolves effective config without mutating it, and the
  transfer service applies the effective filter only to automatic normal-cargo
  to cold-holder moves.
- Milestone 5E follow-up complete: dirty filter edits are saved on close without
  requiring an extra Apply click, unchanged dialogs do not create redundant
  custom filters, and explicit auto-transfer filters can move non-rottable item
  cargo while manual transfer remains an override.
- P0 arrival fail-closed fix complete: refrigerated restore can no longer
  fail-open into ordinary `base.Impact()`. Fatal unresolved manifests hold the
  incoming skyfaller for recovery, while explicit fallback and quarantine paths
  are surfaced through warning/error diagnostics with manifest and staging
  dumps.
- P0 emergency transfer recovery pass complete for the listed hot paths:
  shuttle-owned emergency recovery is persisted, included in the holder chain,
  and used by refrigerated, cargo broker, MedicalBay, and Habitat food rollback
  paths before any fatal unresolved result is reported.
- Refrigerated load-plan routing pass complete: selected cold-eligible cargo is
  planned at BeginLoad time, remains on the map until pawn hauling completes,
  and is moved into the planned cold holder immediately after vanilla delivery.
  The previous periodic normal-cargo auto-transfer scan is disabled by default;
  manual normal-to-cold and cold-to-normal commands remain available.

## Post-Milestone Follow-up - Incoming Null Restore Fail-Closed

Progress:
- 2026-05-03: TryRestoreBeforeImpact now wraps the refrigerated arrival restore core in try/catch and returns a non-null RefrigeratedCargoRestoreResult.
- 2026-05-03: ModularShuttleIncoming now treats a null refrigerated restore result as fatal when CompShuttleHolderLaunchTransferState.HasRefrigeratedCargoLaunchTransfer is true.
- 2026-05-03: Added read-only diagnostics for refrigerated manifest entry count and staging holder count.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: A null refrigerated restore result is only a no-op warning when no active refrigerated launch transfer exists; active manifest/staging state fails closed and blocks base.Impact.
- 2026-05-03: Null-result and exception diagnostics include shuttle thingID, active transfer flag, refrigerated manifest entry count, staging holder count, and the source restore method.

Outcome:
- Refrigerated arrival restore cannot silently continue ordinary impact after a null service result while cold cargo transfer state is still active.

## Post-Milestone Follow-up - Auto-Transfer Candidate Snapshot

Progress:
- 2026-05-03: Refrigerated auto-transfer now builds a per-tick ordinary cargo candidate snapshot inside ShuttleCargoColdTransferService and reuses it across auto-transfer calls made by the same controller tick.
- 2026-05-03: Auto-transfer movement now uses candidate source owner/transporter handles directly, while preserving the existing take, cold-holder add, rollback-to-source, and emergency recovery semantics.
- 2026-05-03: Auto-transfer move failures now return structured statuses so candidate invalidation/capacity stop are natural no-ops, while destination rejection, emergency recovery, and fatal unresolved results propagate failure even after partial moves.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors after tightening auto-transfer failure semantics.

Decision Log:
- 2026-05-03: The auto-transfer snapshot is runtime-only and may hold Thing references because it is never Scribed and is scoped to one transfer tick/pass. Candidates are marked consumed after move attempts so later modules skip stale entries.
- 2026-05-03: Partial auto-transfer success is not a reason to swallow a later real transfer failure. Only no candidate, candidate invalid, or capacity unavailable may end the pass as success.

Outcome:
- Refrigerated auto-transfer no longer resolves and scans ordinary cargo for every moved stack. Manual transfer APIs, launch/arrival staging, cooling checks, filters, and recovery semantics are unchanged.

## Post-Milestone Follow-up - Auto-Transfer Interval Semantics

Progress:
- 2026-05-14: Fixed `autoTransferIntervalTicks <= 0` semantics so non-positive intervals disable runtime auto-transfer scheduling instead of falling back to 600 ticks.
- 2026-05-14: Added `ConfigErrors()` validation for enabled-by-default refrigerated auto-transfer defs with non-positive intervals.

Verification:
- 2026-05-14: P2-6/P3 cleanup Release build passed with 0 warnings and 0 errors.

Decision Log:
- Non-positive intervals are treated as disabled at runtime. Def validation reports the configuration error when auto-transfer is enabled by default.

Outcome:
- Completed. Non-positive auto-transfer intervals no longer schedule refrigerated auto-transfer runtime passes.
