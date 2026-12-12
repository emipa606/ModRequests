# Shuttle Idle Tick Fast Paths ExecPlan

## Purpose / Big Picture

Reduce the remaining ordinary shuttle Tick overhead after the page-scoped dashboard checkpoint.
The current profile spends measurable time repeatedly proving that durable runtime buckets are
already initialized and entering inactive module-removal/construction services. The change should
make those paths constant-time while preserving all active work and save/load repair behavior.

The performance dashboard should also include the controller preamble (`EnsureRuntimeState` plus
profile acquisition), because Dubs measures the whole Tick method while the existing internal total
starts after that preamble.

## Scope

- Add a transient initialization-complete latch to `ShuttleRuntimeState`.
- Invalidate the latch while loading and run the full repair pass during `PostLoadInit`.
- Skip removal Tick service entry when no removal record is active.
- Skip construction Tick service entry when no construction order is active.
- Preserve the exact active removal/refund/construction behavior and Tick ordering.
- Extend page/log-only controller profiling to include the runtime/profile preamble.
- Add the corresponding Performance-page phase label in English and Simplified Chinese.

## Non-Goals

- Do not change Scribe labels, persisted fields, save version, runtime buckets or migration policy.
- Do not change removal completion, refunds, holders, construction materials, queues or jobs.
- Do not change cargo, launch, rollback, recovery, weapons, power-demand semantics or module cadence.
- Do not gate medical, unload or boarding work in this milestone; their existing entry checks are
  already close to the required state predicate and need separate evidence.
- Do not introduce a manager, superclass, general activity registry or tag-driven fast path.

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
- `plans/SHUTTLE_400_MOD_PERFORMANCE_EXECPLAN.md`
- `plans/SHUTTLE_PERFORMANCE_DASHBOARD_EXECPLAN.md`

## Architecture Constraints

- Runtime buckets remain durable truth in `ShuttleRuntimeState`; the initialization latch is only a
  transient proof that null repair and nested initialization have completed for the current object.
- Page/log profiling remains independently gated. Ordinary play must not gain timestamps or metric
  publication when both gates are off.
- The Tick pipeline may read typed active-state flags but may not mutate removal or construction
  state; the existing focused services retain all behavior and ownership.
- Holder and refund containers continue to be initialized by the full repair pass after load.

## Touched Files

- `plans/SHUTTLE_IDLE_TICK_FAST_PATH_EXECPLAN.md`: living implementation record.
- `Source/Core/ShuttleRuntimeState.cs`: transient initialization latch and load invalidation.
- `Source/Core/ShuttleControllerTickPipeline.cs`: whole-Tick preamble profiling and typed idle gates.
- `Source/UI/ShuttleControl/Pages/Performance/V3PerformanceMetricsDrawer.cs`: localized preamble
  phase mapping.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: preamble phase label.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: preamble phase label.
- `Docs/Performance/ProfilingAndLogging.md`: document whole-Tick coverage and idle fast path.
- `Assemblies/CeleTech_Shuttle.dll`: validated Release output.

## Migration / Save-Load Risk

No persisted schema changes are allowed. The new boolean is private, runtime-only and never passed
to Scribe. `LoadingVars` invalidates it before loaded nested references are accepted; `PostLoadInit`
invalidates it again, performs the existing full repair/sanitize sequence, then marks the object
ready. Old saves therefore continue through the same field repair and migration path.

The risk is behavioral only: an incorrectly retained latch could skip post-load null repair. The
implementation and manual matrix explicitly cover old/current save load and active removal/
construction state restoration.

## Implementation Plan / Milestones

### Milestone 1: Runtime Initialization Latch

- Add one non-Scribed readiness flag with an early return in `EnsureInitialized`.
- Clear it during loading and before the existing post-load repair pass.
- Set it only after every current nested state has completed `EnsureInitialized`.
- Verification: inspect `ExposeData`, build, and save/load manual matrix.

### Milestone 2: Typed Idle Service Gates

- Read `ModuleRemoval.HasActiveRemoval` and `AssemblyConstruction.HasActiveOrder` directly from
  initialized runtime state before entering their services.
- Preserve service calls without modification whenever their active predicates are true.
- Verification: source review and active/inactive manual matrix.

### Milestone 3: Whole-Tick Profiling Coverage

- Start the gated total/section timer before runtime initialization and profile acquisition.
- Prepare the dashboard revision after profile acquisition, then record the preamble phase.
- Keep all timestamps disabled when neither dashboard capture nor log profiling is enabled.
- Verification: source gate review and translated page phase.

### Milestone 4: Validation And Handoff

- Run diff hygiene, full Release build and content validation.
- Update Progress, Verification, Surprises & Discoveries, Decision Log and Outcome.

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

Focused checks:

```powershell
rg -n "initializationComplete|LoadingVars|HasActiveRemoval|HasActiveOrder|runtime/profile bootstrap" Source
```

## Manual Test Matrix

- Load a current save with an idle shuttle; Tick continues without errors or missing runtime state.
- Load an older save where optional runtime buckets may be absent; missing buckets and holder roots
  are repaired as before.
- Save/load with an active module removal, including `RefundPending`; work/refund resolution resumes.
- Save/load with active construction and staged ingredients; order/material state remains intact.
- Start/cancel/complete removal and construction after the shuttle has spent time idle; service Tick
  begins on the next Tick without a wake-up delay.
- Open Performance and confirm `Runtime/profile bootstrap` appears; close it and confirm no
  dashboard samples continue.
- Confirm cargo, launch and occupant holder behavior is unchanged; no related implementation paths
  are modified by this milestone.

## Progress

- [x] 2026-08-24: Committed dashboard checkpoint `3c09119` before beginning this milestone.
- [x] 2026-08-24: Audited RuntimeState initialization and inactive removal/construction entry paths.
- [x] 2026-08-24: Milestone 1 implemented the transient runtime initialization latch and load invalidation.
- [x] 2026-08-24: Milestone 2 added typed idle removal/construction service gates.
- [x] 2026-08-24: Milestone 3 expanded gated profiling to cover the whole Tick preamble.
- [x] 2026-08-24: Milestone 4 completed automated validation and prepared the handoff.

## Surprises & Discoveries

- The internal `total controller tick` timer currently begins after `EnsureRuntimeState` and
  `GetProfileForRead`, while Dubs includes both. The dashboard therefore needs one explicit preamble
  phase before evaluating the fast-path result.
- Inactive removal and construction services both repeat RuntimeState and nested-state
  initialization through their command-context accessors despite returning immediately afterward.
- Nested RuntimeState initialization methods are invariant repair only. The pending-load state also
  removes unusable records, but its mutating/read entry points run its own initialization and
  consumption removes exhausted records immediately, so removing the unrelated per-Tick sweep does
  not defer active cargo work.
- `RefundPending` remains an active module-removal record, so the outer typed gate continues to enter
  the service and retry refund resolution.

## Decision Log

- 2026-08-24: Gate only removal and construction in this milestone because their durable activity
  predicates exactly match their service no-work exits. Avoid speculative gating of unrelated
  services.
- 2026-08-24: Put the readiness latch on `ShuttleRuntimeState`, not `ShuttleController`, so every
  property and service caller benefits while loaded-state repair remains owned by RuntimeState.
- 2026-08-24: Keep the latch transient and preserve the current save version; it is an execution
  optimization, not durable game truth.
- 2026-08-24: Measure the runtime/profile preamble only when page capture or diagnostic log sampling
  was already active before the Tick. This preserves zero `Stopwatch.GetTimestamp` work in normal
  play while making the captured total comparable to whole-method profilers.

## Outcome / Handoff

- Current state: implementation complete and left uncommitted after checkpoint `3c09119`, ready for
  in-game comparison and review.
- Verification: `git diff --check` passed (line-ending warnings only); all four Release projects built
  successfully with 0 warnings and 0 errors; content validation passed 177 XML files, 3,534 English
  keys, 3,534 Simplified Chinese keys and every runtime/source contract with 0 failures.
- Behavioral result: an initialized shuttle no longer traverses every nested durable bucket on each
  Tick, and idle removal/construction services no longer allocate a command context or enter their
  service validation paths. Active work keeps the previous service implementation and ordering.
- Profiling result: the page now exposes `Runtime/profile bootstrap`, and `total controller tick`
  begins before RuntimeState/profile acquisition while both timers remain off outside an explicit
  dashboard/log capture.
- Remaining risk: the manual save/load and active removal/construction matrix still requires a
  RimWorld session; no automated harness can exercise Verse holder restoration here.
