# Shuttle 400-Mod Performance Hardening ExecPlan

Status: Milestone 10 stable binding validation and Particle Lance scan sharing are built and packaged.

## Purpose / Big Picture

Reduce shuttle performance cost observed in a roughly 400-Mod RimWorld environment without weakening launch validation, cargo ownership, weapon behavior, or extension boundaries. The supplied profile shows two actionable local hotspots: the light UI control-model refresh implicitly rebuilds a full cargo snapshot, and each installed native weapon performs avoidable allocation and repeated hidden-gun/Verb binding work every game tick.

The intended outcome is that ordinary UI refreshes reuse the existing heavy cargo snapshot, launch confirmation still rebuilds one authoritative snapshot, and idle native weapon ticks avoid diagnostic allocation and repeated binding verification. Profiler/logging behavior remains opt-in.

Later full-log inspection established that Combat Extended was not active in the reported run. The
three installed weapons instead resolve to the standalone `shuttle-particle-lance` backend. The next
follow-up therefore targets that backend's actual per-Tick path: repeated hidden-gun component/Verb
resolution, repeated lifecycle binding verification, and an idle `VerbTracker.VerbsTick()` call that
has no work unless the custom sustained-laser Verb is bursting.

The first live capture from the Particle Lance package isolates only about `0.004 ms` per sampled
weapon call inside its lifecycle and target/cycle sections, while the complete weapon runtime-system
call remains about `0.084-0.088 ms`. The next follow-up therefore targets work outside the backend
driver: the general Tick dispatcher currently constructs a fresh `ShuttleModuleRuntimeContext`,
copies module configuration, and creates a capturing `Action` for every dispatched binding. The
power-demand dispatcher already proves the intended replacement pattern: cache a context on the
revision-gated binding, refresh only per-frame services/state, and invoke through a typed exception
boundary.

The Milestone 7 live comparison remained within noise: the stable controller/dispatcher/weapon
averages changed from `0.448/0.351/0.084 ms` to `0.457/0.355/0.085 ms`. The generated lambda frame
is gone, so the implementation is working but was not the dominant measured cost. Particle Lance
sections remain only `0.005 ms` combined. Their global one-in-thirty counter can repeatedly select
the same weapon in a fixed three-weapon dispatch order, so the next package must attribute facade
binding and backend-driver time per runtime-state instance before another optimization is attempted.

The user requested a broader capture because three weapons explain only about half of controller
Tick cost. Source review also found that runtime-system profiling resolves and normalizes the
system key before stopping its timer, so the reported outer weapon time includes profiler work.
Milestone 9 first corrects that boundary and caches the normalized key on the revision-gated
binding, then samples dispatcher plan lookup, binding validation/scheduling, context refresh,
runtime calls and residual overhead once per thirty ticks. The focused metrics store remains
separate from `ShuttleControllerTickProfiler`.

The Milestone 9 live capture resolves the remaining costs. In the stable window, the dispatcher is
`0.363 ms`: actual runtime calls are `0.267 ms`, per-Tick validation/scheduling of seven bindings is
`0.076 ms`, context refresh is `0.012 ms`, plan reuse is `0.006 ms`, and residual profiling work is
`0.001 ms`. Three Particle Lances account for the full `0.267 ms` runtime-call component. Their
authored five-Tick scans alias with both thirty-call diagnostic schedules, hiding the expensive
frames; the outer timer peaks at `1.699 ms`. Milestone 10 therefore shares one automatic target
result within each existing five-Tick scan epoch and applies the power-demand dispatcher's proven
500-Tick recovery validation cadence to stable Tick plans.

## Scope

- Remove the hidden `BuildCargoSnapshot()` call from the reusable readiness implementation by accepting an already-built snapshot.
- Reuse the UI cargo snapshot for control-model readiness while preserving the public read-port contract.
- Cache the detached UI readiness issue list by cargo snapshot reference and profile revision so light refreshes do not rerun launch preflight rules.
- Build the confirmation-time launch profile and cargo snapshot once and use the same objects for readiness and launch input construction.
- Remove disabled weapon-diagnostics heap allocation.
- Add a native hidden-gun binding fast path that reuses validated runtime-only references and invalidates them when the binding inputs change.
- Cache immutable CE hidden-gun component handles and authored ammunition extensions.
- Cache CE ammo-loader availability by immutable profile snapshot and segment, and cadence idle automatic top-off discovery to 60 ticks.
- Add low-overhead sampled CE weapon section diagnostics so a second live capture identifies any remaining CE cost without profiling every weapon Tick.
- Cache Particle Lance hidden-gun/Comp/Verb binding handles per weapon runtime state.
- Tick the Particle Lance Verb tracker exactly once while bursting and not at all while its custom
  Verb is idle, warming through shuttle state, or cooling down through shuttle state.
- Add low-overhead sampled Particle Lance lifecycle, Verb and cycle diagnostics.
- Reuse one Tick context per revision-gated dispatch binding and refresh only its per-frame inputs.
- Replace per-binding capturing Tick lambdas with a typed direct exception boundary.
- Sample facade binding and backend-driver time on an instance-staggered schedule while performance
  diagnostics are enabled.
- Stop runtime-system timers at the actual dispatch boundary and reuse a normalized profile key
  cached by the revision-gated binding.
- Sample the complete module Tick dispatcher by plan, binding/scheduling, context, runtime-system
  and residual sections, including per-sample binding/context/call counts.
- Print all ordinary controller Tick sections in the current controller section set rather than
  hiding ten behind the old eight-section display cap.
- Validate bindings on stable Tick plans every 500 ticks while continuing to rebuild immediately
  when topology/profile/registry/runtime revisions change.
- Share automatic target selection only across equivalent Particle Lance queries on the same host
  and within the existing five-Tick scan epoch; each consuming weapon still revalidates the target.
- Time actual automatic target scans and cache hits directly instead of relying on a phase-aliased
  one-in-thirty sample.
- Add or adjust focused tests where the repository has an established test seam; otherwise rely on build, content validation, static call-site checks, and the manual matrix below.

## Non-Goals

- Do not cache or reuse UI data for authoritative launch confirmation.
- Do not change cargo holders, transporter contents, cargo transfer, rollback, recovery, load/unload, or refrigerated-cargo transaction semantics.
- Do not change launch blockers, blocker messages, ordering, severity, or external runtime preflight policy.
- Do not change weapon damage, range, warmup, cooldown, burst cadence, reload policy, target selection policy, ammunition authority, power demand, or backend selection.
- Do not change `ShuttleWeaponRuntimeSystem.TickInterval` or omit the single `VerbsTick()` call while
  the Particle Lance Verb is bursting. The idle no-op tracker call may be removed because warmup and
  cooldown are shuttle runtime-state gates and active bursts remain Verse-owned.
- Do not change persisted fields, Scribe labels, Def names, or public third-party APIs.
- Do not introduce a general-purpose manager or a tag-driven performance path.
- Do not reuse a Tick context after its dispatch plan becomes invalid, or let a runtime system retain
  ownership of the dispatcher-owned context.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `Docs/Performance/ProfilingAndLogging.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`

## Architecture Constraints

- UI continues to read through detached read models/read ports and writes only through commands.
- Cargo truth remains behind the controller/cargo backend. The UI may reuse a detached `ShuttleCargoSnapshot`, but may not mutate cargo or transporter internals.
- `ShuttleProfile` remains rebuildable and non-persisted; no performance cache is added to save data.
- `RuntimeState` remains the durable owner of live weapon state. Native binding references are backend-owned runtime-only cache data and are not persisted.
- `ShuttleController` remains the launch orchestration root. Confirmation builds fresh authoritative inputs before launch execution.
- Optional backend code remains behind the existing weapon backend contracts. Main assembly gains no CE or Celestial Arsenal type dependency.

## Touched Files

- `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`: accept caller-provided profile/cargo inputs and remove hidden duplicate snapshot construction.
- `Source/Core/ShuttleController.ReadModels.cs`: expose internal readiness overloads without changing public API.
- `Source/Core/ShuttleControllerUIPort.cs`: build cached-input UI control models through an internal optional read port and cache UI-only readiness results by detached input identity.
- `Source/Core/ShuttleController.Launch.cs`: reuse one fresh confirmation-time profile and cargo snapshot.
- `Source/Presentation/ShuttleUIPorts.cs`: add an internal cached-control read seam; public `IShuttleControlReadPort` remains unchanged.
- `Source/UI/Common/ReadModels/ShuttleControlReadModelCacheReader.cs`: use the internal cached-input seam when available.
- `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`: provide/reuse the heavy cargo snapshot and re-dirty the control model when that snapshot advances.
- `Source/UI/ShuttleControl/Pages/Crew/Unload/ShuttleCrewUnloadDialogLauncher.cs`: reuse its single cargo snapshot when constructing the modal control model.
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadSnapshotBuilder.cs`: reuse its already-built profile and cargo snapshot for readiness projection.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTickDiagnostics.cs`: use allocation-free value diagnostics and sample section timing once per 30 weapon calls.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponHost.cs`: cache validated gun/Comp/Verb binding references.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponTickDriver.cs`: obtain diagnostics through the allocation-free disabled factory path.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeProfiler.cs`: name CE-specific sampled sections.
- `Source/Compatibility/CombatExtended/Production/CeWeaponRuntimeGunAccess.cs`: weak-cache immutable CE gun component and installed muzzle-Verb references.
- `Source/Compatibility/CombatExtended/Production/CeWeaponBackendLifecycleDriver.cs`: reuse the authored CE ammo extension on the lifecycle fast path.
- `Source/Compatibility/CombatExtended/Production/CeWeaponReloadDriver.cs`: cache Def/profile-derived lookups and cadence idle top-off discovery.
- `Source/Compatibility/CombatExtended/Production/CeWeaponBackendTickDriver.cs`: emit sampled CE lifecycle/reload/cycle timings.
- `Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserBindingCache.cs`: own weak
  per-runtime-state cached gun, Comp, Verb and stable binding handles.
- `Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserTickDiagnostics.cs`: own
  allocation-free disabled behavior and sampled Particle Lance section timing.
- `Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserHost.cs`: consume the
  focused cache while preserving hidden-gun creation, callback binding and burst muzzle refresh.
- `Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserLifecycleDriver.cs`: return
  the ready typed Verb to the Tick driver without a second component lookup.
- `Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserTickDriver.cs`: preserve
  cycle ordering, use sampled diagnostics and tick the Verse Verb only while bursting.
- `Source/Compatibility/CelestialArsenal/Production/CT_Shuttle_ParticleLance.csproj`: explicitly
  compile the two focused new source files.
- `Source/Runtime/Modules/ShuttleModuleRuntimeContext.cs`: refresh only mutable per-Tick inputs on a
  binding-owned cached context, following the existing power-demand frame pattern.
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatchPlan.cs`: let each revision-gated Tick binding
  acquire/reuse its own context and retain its normalized profiling key.
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatcher.cs`: acquire the binding context and use a
  direct typed dispatch call instead of a capturing lambda; stop system timers before profiling
  aggregation, feed the sampled dispatcher breakdown, and cadence stable-plan recovery validation.
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatchDiagnostics.cs`: contain the small allocation-
  free sampled dispatcher stopwatch value and immutable result value.
- `Source/Runtime/Modules/ShuttleRuntimeDispatchSupport.cs`: preserve per-module exception isolation
  through one narrow direct Tick method.
- `Source/Core/ShuttleRuntimeTickDispatchMetricsStore.cs`: aggregate and format only sampled
  dispatcher breakdowns, outside the controller profiler.
- `Source/Core/ShuttleControllerTickProfiler.cs`: forward dispatcher samples, consume cached runtime
  keys and display the complete ordinary controller section set.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponFacadeTickDiagnostics.cs`: own the performance-only,
  per-runtime-state staggered facade section sample without counters or gameplay decisions.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs`: bracket only backend binding lookup
  and selected backend Tick-driver invocation with the focused facade diagnostic.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponAutomaticTargetScanCache.cs`: weakly retain one
  equivalent-query result per shuttle host for the current authored scan epoch.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTargetSelector.cs`: reuse the optional cached
  candidate before enumeration and directly time cache hits/full scans.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeProfiler.cs`: name the two facade sections.
- `Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserBackendFactory.cs`: opt the
  Particle Lance binding into the focused target-scan cache.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly compile the focused facade diagnostic.
- `tools/Test-ShuttleModContent.ps1`: add static contracts for the cached Particle Lance hot path
  and active-burst-only Verb tick.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `Assemblies/CeleTech_Shuttle_ParticleLance.dll`: standalone Particle Lance Release output included
  in the handoff package.
- `plans/SHUTTLE_400_MOD_PERFORMANCE_EXECPLAN.md`: living task record.

The two Milestone 9 C# files require explicit main-project compile includes. The Particle Lance files
remain explicitly included by
`Source/Compatibility/CelestialArsenal/Production/CT_Shuttle_ParticleLance.csproj`.

## Migration / Save-Load Risk

No save/load schema change is intended. No Scribe label, persisted field, runtime bucket, Def name, XML key, holder record, world object, or skyfaller payload changes. The native binding cache is runtime-only and reconstructs through existing reconcile/lifecycle paths after load.

## Implementation Plan / Milestones

### Milestone 1: Establish Baseline And Cached Readiness Inputs

- Action: confirm the checkpoint builds before source changes.
- Action: refactor readiness construction so callers can supply one profile and cargo snapshot.
- Action: let the UI control cache reuse its existing cargo snapshot through an internal optional read-port seam.
- Action: reuse the resulting readiness issue list until the heavy cargo snapshot or profile revision advances.
- Prohibited: no public read-port signature change and no authoritative launch use of UI cache.
- Verification: build, call-site search, diff review, and confirm UI cache refresh invalidates control readiness after cargo revision changes.

### Milestone 2: Deduplicate Confirmation-Time Launch Snapshot

- Action: build profile/cargo once in `BuildLaunchExecutionInput` and pass both to readiness and launch input creation.
- Prohibited: no blocker-policy changes, no holder/transfer changes, and no removal of confirmation-time validation.
- Verification: static call-path review and manual launch validation matrix.

### Milestone 3: Remove Idle Native Weapon Overhead

- Action: return a shared inactive diagnostics object when performance sampling is disabled.
- Action: cache validated native gun/equippable/primary-Verb references inside the per-binding native host and invalidate on host, gun, weapon Def, or fire-driver mismatch.
- Prohibited: do not change tick ordering, target scan cadence, `VerbsTick`, burst cadence, reload behavior, or backend selection.
- Verification: build, inspect no-allocation disabled path, and run the weapon manual matrix.

### Milestone 4: Validation And Handoff

- Action: run whitespace, Release build, and content validation.
- Action: update Progress, Verification, Surprises & Discoveries, Decision Log, and Outcome.
- Action: commit the verified performance changes separately from checkpoint `bc79f33`.

### Milestone 5: Follow Up The Live CE Backend Evidence

- Action: preserve the first fix commit and compare the new capture against its supplied baseline.
- Action: optimize the CE backend path actually selected in the 400-Mod environment.
- Action: keep reload execution, cargo transactions, magazine authority, burst cadence, target cadence, and `VerbsTick()` behavior unchanged.
- Verification: Release build including `CeleTech_Shuttle_CombatExtended.dll`, content validation, package validation, and a second in-game timing capture.

### Milestone 6: Follow Up The Live Particle Lance Backend Evidence

- Action: correct the backend diagnosis from CE to `shuttle-particle-lance` using the complete
  startup log and backend registration evidence.
- Action: introduce one weak per-runtime-state binding cache and one sampled diagnostics value type;
  keep lifecycle, Tick coordination, targeting and firing in their existing focused classes.
- Action: preserve exactly one `VerbTracker.VerbsTick()` call for an active burst and skip the idle
  no-op call while shuttle-owned warmup/cooldown state advances.
- Prohibited: no superclass, general-purpose manager, save field, target cadence change, damage/
  pulse/cooldown change, backend selection change or fire-control policy change.
- Verification: Release build, content/static contracts, package validation and a fresh live timing
  capture containing Particle Lance section summaries.

### Milestone 7: Remove General Tick-Dispatch Allocations

- Action: treat commit `becad72` as the clean pre-change checkpoint and preserve its validated
  Particle Lance behavior.
- Action: cache one `ShuttleModuleRuntimeContext` on each `ShuttleRuntimeTickBinding`; refresh runtime
  state, energy/cargo services, refrigerated services, router, tick and internal-bus power each frame.
- Action: replace `() => system.Tick(context)` with a focused direct `TryRunRuntimeTick` exception
  boundary.
- Prohibited: no public API or save change, no registry/interval/applicability change, no context
  sharing between bindings, no new superclass or general-purpose manager.
- Verification: static absence of the capturing Tick lambda, Release build, content validation,
  package validation, and a new live comparison of dispatcher/weapon/controller averages.

### Milestone 8: Attribute The Remaining Weapon Facade Gap

- Action: preserve `3b11f1c` as the clean checkpoint and keep its allocation removal.
- Action: add a small value diagnostic that uses runtime-state identity to stagger one sample per
  thirty ticks for every installed weapon.
- Action: emit per-instance binding and backend-driver sections from the thin weapon facade.
- Prohibited: no new manager/base class, no exact counters, no target/fire/reload/save changes, and
  no expansion of the already-large controller profiler.
- Verification: Release build, content contract, package validation, then compare each instance's
  facade sections with the aggregate `celetech.shuttle/weapon` outer timing.

### Milestone 9: Broaden And Correct Runtime Tick Attribution

- Action: preserve `ec6004c` as the clean checkpoint and keep the per-instance weapon diagnostic.
- Action: capture runtime-system elapsed ticks immediately after direct dispatch and aggregate them
  under a normalized key cached when the revision-gated binding is built.
- Action: add one-in-thirty detailed dispatcher samples for plan lookup, binding validation and
  scheduling, context acquire/refresh, actual runtime calls and residual dispatcher overhead.
- Action: aggregate/format the new breakdown in a focused per-controller store and raise the
  ordinary controller section display cap to cover the current complete set.
- Prohibited: no general manager/superclass, no gameplay cadence or validity-policy change, no save
  field, no exact hot-path counter when detailed diagnostics are disabled, and no speculative
  optimization before the corrected capture.
- Verification: source contracts, Release build, content/package validation and a fresh live log
  comparing corrected system timing with the sampled dispatcher breakdown.

### Milestone 10: Reuse Stable Bindings And Particle Lance Target Scans

- Action: preserve `211370b` as the clean checkpoint and retain the corrected profiler boundaries.
- Action: match stable Tick-plan binding validation to the existing 500-Tick power-demand recovery
  cadence; revision snapshot changes still rebuild before dispatch on the same Tick.
- Action: add one focused weak per-host cache that stores a selected automatic target (including an
  invalid result) only through the end of the current authored scan epoch.
- Action: key reuse by host/map position, module/Verb definition, fire-control mode/link, target
  priority and profile revision; re-run ordinary engagement validation before every weapon accepts
  a cached target.
- Action: record exact scan execution and cache-hit timings while performance diagnostics are on.
- Prohibited: no superclass/general manager, no persisted cache, no scan-interval increase, no
  forced-target caching, no reuse across hosts/maps/equivalence keys, and no damage/cadence/cooldown/
  fire-control change.
- Verification: static cache-key/revalidation/cadence contracts, Release build, content/package
  validation, and a live comparison of scan/cache counts plus dispatcher binding cost.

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

Focused static checks:

```powershell
rg -n "BuildCargoSnapshot\(\)|new ShuttleWeaponTickDiagnostics|EnsureReady\(|TickVerbs\(" Source\Core Source\UI Source\Runtime\Modules\Weapon
```

The user requested a release handoff, so create and validate the release package after source and
build validation.

## Manual Test Matrix

- Open the shuttle control window on Main, Cargo, Defense, Crew, Processing, and Settings pages; values and launch checklist remain populated.
- Add/remove/queue/unload cargo while the window is open; cargo display and launch diagnostics update after invalidation/heavy refresh.
- Confirm launch with valid normal cargo; launch succeeds.
- Confirm launch with queued loading, over-capacity cargo, roof obstruction, insufficient charge, and cooldown; each remains blocked with the existing reason.
- Confirm launch with refrigerated cargo and occupied Habitat/MedicalBay/MechCharger/PrisonCell configurations; existing blockers/allowed paths remain unchanged.
- Trigger a launch failure after confirmation where available; cargo/occupants remain intact and rollback behavior is unchanged.
- Save/load before launch and with installed native weapons; hidden guns rebind and no weapon state is lost.
- Exercise native manual target, automatic target, complete burst, cooldown, automatic reload, manual reload, power loss, and fire-control disable/enable.
- With performance diagnostics disabled, confirm no `PerfSummary` output and compare idle Tick profile.
- With short-lived diagnostics enabled, confirm UI control-model refresh no longer nests a cargo snapshot source read on every light refresh.

## Progress

- [x] 2026-08-23: Created baseline checkpoint `bc79f33` before performance work.
- [x] 2026-08-23: Recorded supplied-log hotspots and defined architecture-safe scope.
- [x] 2026-08-23: Milestone 1 implemented cached cargo/readiness inputs without changing the public UI port.
- [x] 2026-08-23: Milestone 2 deduplicated confirmation and external-read cargo snapshots.
- [x] 2026-08-23: Milestone 3 removed disabled diagnostics allocation and cached native binding handles per runtime state.
- [x] 2026-08-23: Milestone 4 automated build/content/diff validation completed; separate fix commit is being prepared.
- [ ] User manual matrix and fresh 400-Mod timing capture.
- [x] 2026-08-23: First packaged retest reviewed; total Tick remained about 0.469 ms and CE-routed weapon calls remained about 0.093 ms each.
- [x] 2026-08-23: Identified that the first native-backend optimization did not enter the reported CE runtime path.
- [x] 2026-08-23: Milestone 5 CE hot-path implementation, Release build, content checks, and retest package completed.
- [x] 2026-08-24: Full startup log proved CE was inactive and the selected backend was
  `shuttle-particle-lance`; the earlier CE attribution was corrected.
- [x] 2026-08-24: Milestone 6 Particle Lance binding cache, active-burst-only Verb tick, sampled
  diagnostics, Release build, and validated package completed.
- [ ] User manual Particle Lance behavior matrix and fresh 400-Mod timing capture.
- [x] 2026-08-24: Particle Lance idle live capture received; its sampled backend work totals about
  0.004 ms per call, but the full weapon runtime-system call remains 0.084-0.088 ms.
- [x] 2026-08-24: Milestone 7 binding-owned Tick context reuse, direct dispatch, Release build,
  content contracts, and validated package completed.
- [x] 2026-08-24: Milestone 7 live comparison received; the generated lambda frame is absent but
  stable controller/dispatcher/weapon averages did not improve beyond noise.
- [x] 2026-08-24: Milestone 8 per-instance weapon facade attribution implementation, Release build,
  content contracts, and validated package completed.
- [x] 2026-08-24: Milestone 9 source audit found runtime-system timer contamination from key
  normalization and defined a broader sampled dispatcher breakdown.
- [x] 2026-08-24: Milestone 9 corrected system timing, rotating one-in-thirty dispatcher sampling,
  complete controller section output, Release build, content contracts and package completed.
- [x] 2026-08-24: Milestone 9 live capture isolated `0.076 ms` stable binding validation and showed
  the three five-Tick Particle Lance scans consume essentially all `0.267 ms` runtime-call cost.
- [x] 2026-08-24: Milestone 10 stable-plan validation cadence, weak per-host scan-epoch cache,
  exact scan/cache diagnostics, Release build, content contracts and package completed.

## Verification

- Baseline supplied log: `Source.ControlModel` averaged about 9.862 ms; explicit `Source.CargoSnapshot` averaged about 7.648 ms.
- Baseline supplied log: stable `ShuttleController.Tick` averaged about 0.463 ms; three native weapon calls contributed about 0.264 ms per game tick.
- Baseline source inspection: light control-model readiness calls `BuildCargoSnapshot()` internally; confirmation constructs readiness and launch cargo separately.
- Baseline source inspection: disabled weapon sampling still constructs one `ShuttleWeaponTickDiagnostics` class instance per weapon tick.
- Baseline checkpoint Release build: passed with 0 warnings and 0 errors before source changes.
- Final `git diff --check`: passed; only Git line-ending conversion notices were emitted.
- Final Release build with `UseSharedCompilation=false`: passed with 0 warnings and 0 errors. The first sandboxed full-solution retry could not write `Source/Integrations/obj/Release`; the approved out-of-sandbox build passed.
- Final `tools/Test-ShuttleModContent.ps1`: passed all checks with 0 failures; 177 XML files parsed, 397 concrete Def identities and 3,486 keys per language validated.
- Static call-site check: UI cache calls the cached-input read seam, launch confirmation passes one `launchCargoSnapshot`, and the tick driver uses `ShuttleWeaponTickDiagnostics.Create` rather than `new`.
- The first milestone package was created for the original handoff. The CE follow-up package was recreated and validated after the second fix.
- Live manual and 400-Mod timing validation cannot be run from the repository-only environment.
- First retest log: no UI profiler samples were present, so it does not measure the UI snapshot fix.
- First retest log: controller Tick averaged 0.469 ms; three weapon calls averaged 0.093 ms each over 7,500 calls, essentially unchanged from the original 0.463/0.088 ms baseline.
- First retest log: no native weapon section summaries were emitted while CE was installed, confirming that the optimized native driver was not the active weapon backend.
- CE follow-up Release build with `UseSharedCompilation=false`: passed with 0 warnings and 0 errors; it produced the base, integrations, CE, and particle-lance assemblies.
- CE follow-up content validation: passed with 0 failures, including all CE/native weapon source-contract checks.
- CE follow-up package validation: passed with 429 release entries scanned and all 22 required runtime entries present.
- Latest stable Particle Lance evidence: controller Tick averaged about 0.452 ms; three weapon calls
  averaged about 0.084 ms each over 7,500 calls, or about 0.252 ms per shuttle Tick.
- Particle Lance follow-up Release build with `UseSharedCompilation=false`: passed for the base,
  integrations, CE, and Particle Lance assemblies with 0 warnings and 0 errors.
- Particle Lance content validation: passed with 0 failures, including the new weak-cache,
  callback-identity, active-burst-only Verb tick, diagnostics, and class-size contracts.
- Focused source review: `CelestialSustainLaserTickDriver` contains one tracker-tick call guarded by
  `VerbState.Bursting`; Host/TickDriver/BindingCache/Diagnostics remain focused at 190/169/150/78
  lines respectively, with no new base class or general manager.
- Release dry run: passed with 401 package source files. Final zip validation passed with 429 archive
  entries and all 22 required runtime entries present.
- Release package SHA-256:
  `8B0D7712C885EDC582C3CF6374E11FD768CFEA2DE5F81429EE0DFCE4A4D528AE`.
- Particle Lance package live capture: lifecycle/binding averages about 0.001 ms and target/cycle
  about 0.003 ms over 250 sampled calls; no active-Verb section appeared in the idle window.
- The same capture: the complete weapon runtime-system call remains 0.084-0.088 ms over 7,500 calls,
  implying about 0.080 ms per call lies outside the sampled backend sections.
- The stable second window: controller Tick averages 0.448 ms, module runtime dispatcher 0.351 ms,
  and three weapons contribute about 0.252 ms per shuttle Tick.
- Milestone 7 Release build with `UseSharedCompilation=false`: base, integrations, CE and Particle
  Lance assemblies passed with 0 warnings and 0 errors. The sandboxed attempt again failed only on
  the existing Integrations `obj/Release` ACL; the approved build completed successfully.
- Milestone 7 source/content validation: passed with 0 failures, including a contract that requires
  binding-owned Tick context reuse, mutable-frame refresh, direct typed dispatch, and absence of the
  capturing `() => system.Tick(context)` hot-path lambda.
- Milestone 7 package validation: passed with 429 archive entries and all 22 required runtime entries.
- Milestone 7 package SHA-256:
  `4E0C70892309E280B2B03B50B8AF3A2D7961320D12F9C6C1B0C492C1011BA953`.
- Milestone 7 stable live window: controller 0.457 ms, dispatcher 0.355 ms, and weapon 0.085 ms per
  call versus the prior 0.448/0.351/0.084 ms; this is not a measurable reduction.
- Milestone 7 Particle Lance sections remain lifecycle 0.001 ms and target/cycle 0.004 ms over 250
  samples, with no active-Verb samples.
- Milestone 8 Release build: base, integrations, CE and Particle Lance assemblies passed with 0
  warnings and 0 errors.
- Milestone 8 source/content validation: passed with 0 failures; the facade diagnostic is a 104-line
  value type, samples every 30 ticks using runtime-state identity, and is explicitly compiled.
- Milestone 8 package validation: passed with 429 archive entries and all 22 required runtime entries.
- Milestone 8 package SHA-256:
  `28DE8B4C865806F0A5C7EBD004E1528D109597A2E9BCD5F08B26EC8CFF6EF489`.
- Milestone 9 Release build: base, integrations, CE and Particle Lance assemblies passed with 0
  warnings and 0 errors.
- Milestone 9 source/content validation: passed with 0 failures. The new sampled diagnostic/store
  remain focused at 185/115 lines, system elapsed ticks are captured before profiling aggregation,
  and both new files are explicitly compiled.
- Milestone 9 package validation: passed with 429 archive entries and all 22 required runtime entries.
- Milestone 9 package SHA-256:
  `FADE2225E211C918051A2E76266E63FF278B5387E788F2D43F5BF3259A5511B2`.
- Milestone 10 Release build: base, integrations, CE and Particle Lance assemblies passed with 0
  warnings and 0 errors.
- Milestone 10 source/content validation: passed with 0 failures. The runtime-only weak cache is 142
  lines, the target selector remains focused at 202 lines, the Particle Lance XML interval remains
  five ticks, and the existing targeting service still revalidates every selected candidate.
- Milestone 10 package validation: passed with 429 archive entries and all 22 required runtime entries.
- Milestone 10 package SHA-256:
  `B9BB971E046EFD5B275ECB7F83905A0FAC4BE8EC2AED51421FE4EC587194B708`.

## Surprises & Discoveries

- The UI already owns a heavy cargo snapshot cache and revision; the expensive readiness path bypasses it instead of lacking a cache entirely.
- Confirmation-time launch currently rebuilds cargo through readiness and then immediately rebuilds it again for launch input.
- Native weapon `EnsureReady`, primary-Verb lookup, and `TickVerbTracker` repeat component/Verb resolution every tick even after a successful stable bind.
- The native backend factory shares one binding/host across all native weapons. A single last-value cache would thrash with multiple weapons, so the implementation uses a `ConditionalWeakTable` keyed by `ShuttleWeaponRuntimeState`.
- The live 400-Mod path is CE. Before reaching its idle-scan throttle, each CE weapon Tick repeatedly resolves `CompEquippable`, `CompAmmoUser`, the primary Verb, and the ammo ModExtension.
- CE automatic top-off discovery was not cadence-limited. With a low magazine and no enabled ammo loader it can scan the full profile layout and query module Defs every weapon Tick; the native path already limits the equivalent discovery to once per 60 ticks.
- The complete startup log contains no active Combat Extended package or assembly. It registers
  `backend=shuttle-particle-lance`, so the absence of CE diagnostic sections was expected rather
  than evidence of a stale CE DLL.
- Particle Lance repeats `EnsureReady`, `GetComp`/`TryGetComp`, primary-Verb resolution and an idle
  `VerbTracker.VerbsTick()` for each installed lance every Tick. Its custom warmup/cooldown live in
  `ShuttleWeaponRuntimeState`; Verse's Verb tracker owns only the active bursting cadence.
- Before Milestone 7, general Tick dispatch allocated a new context and capturing `Action` for each
  binding. The
  supplied call stack contains the generated `<>c__DisplayClass5_0:<Tick>b__1` frame, while the
  power-demand dispatcher already reuses binding-local contexts and performs direct typed dispatch.
- After Milestone 7 the supplied stack contains `TryRunRuntimeTick` directly and no generated lambda
  frame, yet the outer weapon timing is unchanged. Allocation removal is retained as sound hygiene,
  but it is not the observed dominant cost.
- A single global sample counter across three fixed-order Particle Lance calls selects one recurring
  call position every thirty calls. Aggregate backend sections therefore cannot rule out an
  instance-specific cost or isolate the thin facade boundary.
- `RecordRuntimeSystemTick` resolves and normalizes `RuntimeSystemKey` before reading the ending
  timestamp. The outer per-system numbers therefore include profiler string work and cannot yet be
  subtracted reliably from the dispatcher total.
- The stable window leaves roughly `0.098 ms` per controller Tick inside module dispatch after the
  three weapon calls. Every binding currently performs validity lookup and scheduling checks, so a
  sampled general dispatcher breakdown is needed before changing that policy.
- The corrected stable dispatcher breakdown is `0.267 ms` runtime calls plus `0.076 ms` binding/
  scheduling; plan, context and residual work total only `0.019 ms`.
- Particle Lance scans every five ticks, while its aggregate diagnostic samples every thirty calls
  and its facade diagnostic samples each instance every thirty ticks. Both schedules remain on a
  fixed modulo-five phase and can miss every scan frame. The outer all-call timer's `0.089 ms`
  average and `1.699 ms` peak are therefore authoritative.
- An idle Particle Lance scan enumerates spawned pawns, attack targets and artificial buildings.
  Three equivalent modules on one host repeat the same selection query within each five-Tick epoch.

## Decision Log

- 2026-08-23: Keep authoritative confirmation-time validation fresh. Only detached UI presentation may use the heavy snapshot cache.
- 2026-08-23: Preserve the public `IShuttleControlReadPort`; use an internal optional seam for cached cargo input.
- 2026-08-23: Do not change weapon Tick interval or `VerbsTick` cadence in this plan because the supplied summary does not isolate enough gameplay-safe evidence.
- 2026-08-23: Use a backend-owned native binding cache instead of placing backend-specific references in persisted weapon runtime state.
- 2026-08-23: Cache UI readiness issues by detached cargo snapshot identity plus profile revision. Runtime-only blockers may be visually stale until the configured heavy refresh, while confirmation remains authoritative.
- 2026-08-23: Use weak per-state native binding entries because the production native host is shared across installed weapons.
- 2026-08-23: Treat the unchanged retest as evidence that native-only hardening missed the selected backend; retain the safe UI/native work and add a separate CE follow-up rather than reverting it.
- 2026-08-23: Match CE idle top-off discovery to the native 60-tick cadence. Active reload work and retry state still advance at their existing per-Tick behavior.
- 2026-08-23: Cache only immutable/derived CE lookup results; magazine counts, reload state, targets, cooldowns, and power remain authoritative live state.
- 2026-08-24: Correct the active-backend diagnosis from CE to Particle Lance based on the complete
  startup log; retain the safe earlier changes but do not use their CE sections as this run's gate.
- 2026-08-24: Use focused composition, not inheritance: a small weak binding cache and a small
  sampled diagnostics value type support the existing host/lifecycle/Tick collaborators. No new
  superclass or general manager is introduced.
- 2026-08-24: Continue ticking the Verse Verb tracker exactly once while `Bursting`; skip only its
  idle no-op invocation. Shuttle-owned warmup, cooldown, target scan and power state keep their
  existing per-Tick ordering.
- 2026-08-24: Treat the latest Particle Lance sections as evidence that backend binding/cycle work
  is no longer the dominant idle cost. Follow the existing power-demand design by adding cache/
  refresh behavior to the already-focused Tick binding rather than creating a new context manager.
- 2026-08-24: Preserve exception isolation with a typed `TryRunRuntimeTick` method; do not use a
  capturing delegate in the one-Tick hot path.
- 2026-08-24: Do not attempt another speculative optimization after Milestone 7. Add a focused
  per-instance facade diagnostic outside the large controller profiler and use runtime-state identity
  only to stagger sampling; it remains non-persisted and performance-only.
- 2026-08-24: Correct profiler boundaries before interpreting the remaining weapon gap. Cache only
  the normalized diagnostic key on each non-persisted dispatch binding and pass elapsed stopwatch
  ticks captured at the direct-call boundary.
- 2026-08-24: Keep broad dispatcher aggregation/formatting in a focused store. The controller
  profiler owns and forwards to it but does not absorb another family of metric fields.
- 2026-08-24: Reuse the 500-Tick stable-plan recovery validation cadence already shipped for power
  demand. Revision snapshots remain the immediate invalidation authority; the low-frequency pass
  catches illicit/direct mutation without paying seven bucket lookups every Tick.
- 2026-08-24: Preserve Particle Lance's authored five-Tick response. Share only equivalent query
  results within that epoch and revalidate a cached valid target through the existing targeting
  service before state mutation; do not solve the cost by raising the scan interval.

## Outcome / Handoff

- Current state: the native/UI, CE, and Particle Lance fixes remain committed. General module Tick
  dispatch reuses one context per revision-gated binding and invokes systems without a capturing
  delegate. Milestone 10 now implements both dominant evidence-backed optimizations without changing
  the authored scan interval.
- Changed: ordinary light control-model refreshes reuse the heavy cargo snapshot and cached UI
  readiness; confirmation/external reads reuse one locally authoritative snapshot; weapon section
  diagnostics are allocation-free and sampled; native, CE, and Particle Lance binding/lookup work is
  cached; Particle Lance advances the Verse Verb tracker only while its Verb is actively bursting;
  equivalent Particle Lance automatic scans share a weak per-host five-Tick-epoch result; stable
  general Tick plans validate binding identity every 500 ticks instead of every tick; general Tick
  dispatch no longer allocates a runtime context/config copy and capturing Action for every binding.
- Unchanged: cargo transfer/holder logic, launch blocker policy, confirmation-time freshness, public
  UI port, save schema, backend selection, target cadence, damage, pulse cadence, cooldown, active
  reload execution, burst behavior, and power behavior.
- Verification: final Release build 0 warnings/0 errors, source/content and release-package validation
  0 failures, diff check passed, focused cache-key/revalidation/cadence contracts passed, and the
  direct/context-reuse Tick contract passed.
- Remaining risk: live launch/weapon behavior and actual 400-Mod timing improvement need an in-game run.
- Next step: install Milestone 10, then compare automatic scan/cache sections and the
  sampled dispatcher binding/runtime components. Exercise an active Particle Lance burst separately.
