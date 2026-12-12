# Power Demand Hot Path Hardening ExecPlan

## Purpose / Big Picture

Reduce steady-state modular-shuttle power-demand dispatch overhead and managed allocations found in
the supplied 24-module profiling log. The intended result is a smaller dispatch plan, a read-only
external power-demand path, reusable internal dispatch contexts, and allocation-light external
metrics without changing gameplay power values, runtime ownership, save data, or public SDK
behavior.

## Scope

- Add an internal, explicit power-demand participation declaration for module runtime systems.
- Exclude runtime systems with the inherited no-op power hook from power-demand dispatch plans.
- Make the external adapter's power-demand path validate already-prepared state instead of running
  initialization or migration preparation.
- Reuse one internal power-demand context per stable dispatch binding.
- Cache detached external module facts and state readers as non-persisted runtime-only data.
- Replace concatenated-string external metrics keys with a small composite value key.
- Disable DBH/BH Lite scheduled Tick when their host dependency is absent while preserving
  registration and reconcile diagnostics.
- Extend DevMode counters so allocations and context reuse remain distinguishable.

## Non-Goals

- Do not change weapon firing, targeting, cooldown, reload, or ammo-source policies.
- Do not add dynamic event-driven weapon sleeping or a general runtime scheduler.
- Do not change Surface Shield rendering.
- Do not change profile rebuild rules.
- Do not change cargo, holder transfer, launch, arrival, rollback, or recovery behavior.
- Do not change public third-party runtime interfaces in this task.
- Do not add a broad manager, service locator, superclass, or cross-subsystem orchestration object.
- Do not move runtime truth into `ShuttleProfile` or topology into `RuntimeState`.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/P2C4_PROFILER_DRIVEN_TICK_OPTIMIZATION_EXECPLAN.md`
- `plans/METRICS_R1_EXTERNAL_RUNTIME_PROFILING_EXECPLAN.md`

## Architecture Constraints

- `ShuttleProfile` remains derived, rebuildable, and non-persisted.
- Durable module live values remain in their owned runtime state payloads.
- Power-demand collection reads existing state only; it must not initialize, migrate, create state,
  fire weapons, acquire targets, mutate assembly, or touch cargo backend internals.
- `ShuttleController` keeps orchestration ownership; the dispatch plan remains a narrow cached read
  path and must not become a business controller.
- External DTO caches are transient derived data and are not Scribed.
- Public external runtime compatibility is preserved: the external adapter continues to opt into
  power-demand dispatch for all existing registrations.
- Context reuse is binding-local. No global pool or broad reusable superclass is introduced.

## Touched Files

- `Source/Runtime/Modules/IShuttleModuleRuntimeSystem.cs`: internal participation contract.
- `Source/Runtime/Modules/ShuttleModuleRuntimeSystemBase.cs`: conservative no-power default.
- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`: include participation in the
  dispatch fingerprint.
- `Source/Runtime/Modules/ShuttleRuntimePowerDemandDispatchPlan.cs`: filter no-op systems and own
  binding-local reusable contexts.
- `Source/Runtime/Modules/ShuttleRuntimePowerDemandService.cs`: use cached contexts and report
  allocation/reuse metrics.
- `Source/Runtime/Modules/ShuttleModuleRuntimeContext.cs`: narrow power-frame refresh method.
- `Source/Core/ShuttleControllerTickProfiler.cs`: distinguish power context allocations/reuses.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs`: opt into power demand.
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`: opt into power demand.
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`: opt in and use the
  read-only prepared-state fast path plus cached external facts.
- `Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs`: non-persisted external
  power-demand dispatch cache fields.
- `Source/Runtime/Modules/External/ExternalRuntimeContextFactory.cs`: cached-facts power context
  overload.
- `Source/Runtime/Modules/External/ExternalRuntimeMetricsRegistry.cs`: composite value key.
- `Source/Integrations/Compatibility/DubsBadHygiene/DBHModuleRuntime.cs`: disable scheduled Tick
  when DBH is unavailable.
- `Source/Integrations/Compatibility/BadHygieneLite/BHLiteModuleRuntime.cs`: disable scheduled Tick
  when BH Lite is unavailable.
- `plans/POWER_DEMAND_HOT_PATH_HARDENING_EXECPLAN.md`: living execution record.

No new `.cs` file is currently planned, so no project compile include should change. If a focused
helper file becomes necessary, both the relevant old-style `.csproj` and this section must be
updated first.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, runtime system keys, state schema versions, Def names, holder
records, world objects, or launch payloads change. External DTO/read-port caches are ordinary
non-persisted fields and are rebuilt during reconcile after load.

## Implementation Plan / Milestones

### M1: Explicit power-demand participation

- Add `ParticipatesInPowerDemand` to the internal runtime-system contract.
- Default it to false in the existing internal base class.
- Opt in weapon, auto worktable, and the external adapter.
- Include the declaration in the registry fingerprint.
- Filter non-participants before module iteration when building the power plan.
- Expected supplied-log result: dispatch iterations fall from 30,000 to 15,000 per 2,500 ticks.

### M2: External read-only power fast path

- Replace full runtime-context preparation in external power collection with the existing
  prepared-state read-only check.
- Record zero demand and return if state is disabled, failed, uninitialized, or schema-stale.
- Keep initialize/migrate/reconcile ownership in normal runtime sync.
- Make DBH/BH Lite TickInterval return zero while the corresponding dependency is absent.

### M3: Binding-local context reuse and external fact caching

- Cache one `ShuttleModuleRuntimeContext` per power-demand binding.
- Refresh only runtime state reference, active demand sink, tick, and internal-bus status.
- Keep immutable binding identity/profile/module facts unchanged until plan invalidation.
- Cache `ShuttleExternalModuleInfo` and `ExternalRuntimeStateReader` as non-persisted fields on the
  external state, refreshing them during reconcile.
- Continue creating a small public `ShuttleExternalPowerDemandContext` per external dispatch; do
  not reuse public context objects without a separate SDK lifetime contract.
- Report context allocations and reuses separately.

### M4: Allocation-light external metrics key

- Replace newline-concatenated string keys with an `IEquatable<T>` composite struct key.
- Preserve metrics values, locking, rolling-average semantics, and snapshot output.
- Do not add timing sampling or weaken thread-safety in this task.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
dotnet build Source\Integrations\CT_Shuttle_Integrations.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Targeted source checks:

```powershell
rg "ParticipatesInPowerDemand|power demand context allocations|power demand context reuses" Source
```

```powershell
rg "CreateRuntimeContext\(this\.registration, context, state\)" Source\Runtime\Modules\External\ExternalShuttleModuleRuntimeSystemAdapter.cs
```

Verification results on 2026-07-10:

- Passed: `git diff --check` (line-ending conversion warnings only; no whitespace errors).
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
  The build compiled both the core and integration projects with 0 warnings and 0 errors and
  refreshed both runtime DLLs.
- Passed: `dotnet build Source\Integrations\CT_Shuttle_Integrations.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Passed: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` with 0 failures.
- Confirmed: no `Source/API` file or public external runtime interface changed.
- Confirmed: the only built-in concrete power-demand overrides remain weapon and auto worktable;
  the external adapter opts in conservatively for compatibility.
- Confirmed: cached external module facts/readers are ordinary fields and are not included in
  `ExposeData()`.

## Manual Test Matrix

Not required for holder/cargo/launch transfer safety because this task does not change those
behaviors. Runtime smoke coverage is still required:

- DBH module installed with DBH absent: missing-dependency diagnostics remain and demand is zero.
- DBH present: configured demand is collected and scheduled service Tick remains active.
- BH Lite absent/present: same dependency behavior.
- Weapon empty, reloading, firing, and idle: power demand matches the prior behavior.
- Auto worktable paused, idle, and producing: power demand matches the prior behavior.
- External runtime enabled/disabled: demand changes immediately and correctly.
- Save/load with external runtime state: reconcile rebuilds transient caches before power dispatch.
- Install/remove/enable/disable a participating module: the dispatch plan rebuilds without stale
  context identity.
- Toggle detailed performance logging during play: the reused context refreshes to the active
  demand sink and profiler counters remain correct.

Performance comparison on the same machine/save should record:

- power dispatch loop iterations per 2,500 ticks;
- context allocations and reuses;
- average/peak power-demand collection cost;
- Gen-0/1/2 collection deltas if a runtime profiler is available;
- one shuttle versus multiple identical shuttles at normal and high game speed.

## Progress

- [x] 2026-07-10: Reviewed the supplied log, DeepSeek proposal, architecture docs, and current hot
  path implementation.
- [x] 2026-07-10: Confirmed targeted source files do not overlap existing uncommitted source edits;
  existing assembly outputs and unrelated UI/AutoWorkTable state changes remain user-owned.
- [x] 2026-07-10: M1 explicit power-demand participation completed.
- [x] 2026-07-10: M2 external read-only power fast path completed.
- [x] 2026-07-10: M3 binding-local context reuse and external fact caching completed.
- [x] 2026-07-10: M4 allocation-light external metrics key completed.
- [x] 2026-07-10: Automated build, whitespace, and content verification passed.
- [ ] Manual RimWorld smoke/performance verification.

## Surprises & Discoveries

- The supplied `source empty: 7500` metric counts the cached reload blocker reason, not 7,500
  inventory scans; weapon retry backoff already exists.
- Six of the twelve power bindings in the supplied log inherit the no-op base power hook.
- External power collection currently constructs a full writable runtime context before creating
  the read-only power context, even though runtime sync precedes power collection.
- External metrics currently allocate a concatenated identity key on each record lookup.
- The BH Lite compatibility helper exposes `IsLiteLoaded` and `FullDbhHasPriority`, not a generic
  `IsLoaded`; dependency-aware Tick gating must preserve full-DBH priority semantics.

## Decision Log

- 2026-07-10: Keep the first pass internal and preserve the public third-party runtime interface.
- 2026-07-10: Use explicit opt-in rather than inferring inactivity from a previous zero-watt result.
- 2026-07-10: Reuse contexts per stable binding instead of adding a global pool or superclass.
- 2026-07-10: Do not reuse public external context objects; third-party code has no explicit
  non-retention contract yet.
- 2026-07-10: Keep metrics locking and sampling semantics unchanged; remove only proven key
  allocation in M4.
- 2026-07-10: Cache external detached module facts on the owning external runtime state as
  non-persisted data, refreshed by reconcile. This avoids a global cache manager and keeps cache
  identity aligned with the module/runtime state pair.
- 2026-07-10: If a prepared external state lacks its transient power cache, fail closed with zero
  demand and a once-only warning; power collection must not initialize or repair runtime state.

## Outcome / Handoff

Current state: M1 through M4 are implemented. Power dispatch excludes inherited no-op hooks,
external power collection is read-only, internal contexts are binding-local and reusable, external
module facts/readers are cached as transient state, and external metrics use a composite value key.

Verification: core/integration Release builds, `git diff --check`, and content validation passed.
Manual RimWorld smoke and same-save performance comparison remain pending.

Next step: run the manual matrix and capture a new 2,500-tick detailed performance window. The
expected stable result for the supplied 24-module topology is approximately 15,000 dispatch
iterations, near-zero internal context allocations after plan warm-up, and context reuse on the
remaining bindings.
