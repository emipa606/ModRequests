# Shuttle Performance Dashboard ExecPlan

## Purpose / Big Picture

Add an opt-in shuttle performance dashboard that attributes module runtime Tick cost and
controller phase cost while, and only while, the dashboard page is open. The page reuses the
existing V3 integrated header/global command chrome, presents a bounded cached history, and is
hidden from the page menu unless the player enables it in shuttle performance settings.

The important performance outcome is negative as well as positive: hiding or leaving the page
must end every dashboard capture lease so ordinary shuttle Tick does not take timestamps, update
dashboard dictionaries, publish snapshots, or advance chart history. A single inactive boolean
branch is the only new steady-state check. Existing developer performance-log settings remain
independent and retain their existing opt-in cost.

## Scope

- Add a persisted mod setting that controls whether the Performance page appears in the page menu.
- Add a V3 integrated-header Performance page using the existing shared header, status-card and
  global-command builders.
- Start a per-controller capture lease from page `OnEnter` and release it from `OnExit`/window close.
- Attribute dispatched runtime-system elapsed time to module instance, module label, runtime-system
  key and authored Tick interval.
- Aggregate controller Tick phase timing for the same active capture window.
- Publish a detached read-model snapshot no more often than every 15 active game ticks.
- Retain the last bounded runtime-only dashboard cache while inactive and resume it when reopened
  if the profile revision is unchanged; reset automatically after a profile revision change.
- Provide an explicit reset action on the page.
- Add English and Simplified Chinese UI text and the page Def.

## Non-Goals

- Do not run dashboard timestamps, metric aggregation, snapshot publication or chart updates while
  no Performance page capture lease is active.
- Do not make the page visibility setting enable existing performance logs or detailed profilers.
- Do not persist capture samples, module metrics, chart history, leases or profiler state in a save.
- Do not change module runtime ordering, Tick intervals, target selection, weapon behavior, cargo,
  holder transfer, launch, rollback, recovery or profile rebuild policy.
- Do not expose the dashboard through the public third-party API in this milestone.
- Do not introduce a superclass, general-purpose manager, or expand `ShuttleController` with UI
  layout/formatting responsibilities.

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

## Architecture Constraints

- UI reads only a detached dashboard read model through an internal read port.
- Page lifecycle and reset requests use a narrow internal capture-control port; UI does not reach
  into the controller profiler or runtime dictionaries.
- Capture state is transient diagnostics state, not `AssemblyState`, `ShuttleProfile`, or durable
  `RuntimeState` truth.
- The Tick dispatcher owns attribution at the direct module call boundary and passes stable binding
  metadata; the page never times runtime work itself.
- Existing shared V3 chrome remains the owner of identity, status cards and global commands.
- Focused capture/session, read-model and drawer classes keep controller and page classes small.

## Touched Files

- `plans/SHUTTLE_PERFORMANCE_DASHBOARD_EXECPLAN.md`: living implementation record.
- `Source/Settings/CeleTechShuttleModSettings.cs`: persisted page-visibility preference only.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttlePerformanceSettingsV3.cs`:
  visibility toggle in Advanced settings.
- `Source/Defs/ShuttleControlUIDefs.cs`: Performance page kind.
- `Defs/ModularShuttle/UI/UI_ShuttleControl.xml`: page-menu Def.
- `Source/UI/ShuttleControl/Shell/ShuttleControlPageId.cs`: native page identity.
- `Source/UI/ShuttleControl/Shell/ShuttlePageRegistry.cs`: register the focused page.
- `Source/UI/ShuttleControl/Shell/Navigation/ShuttleControlPageNavigation.cs`: setting-gated
  availability and localized label.
- `Source/UI/ShuttleControl/State/ShuttleControlState.cs`: page-local scroll/tab/lease state.
- `Source/UI/ShuttleControl/Shell/ShuttlePageServices.cs`: narrow internal dashboard ports.
- `Source/UI/ShuttleControl/Shell/Composition/ShuttleControlContextComposition.cs`: bind ports.
- `Source/UI/ShuttleControl/Shell/Composition/ShuttleControlDialogComposition.cs`: cast the existing
  controller UI adapter to internal dashboard ports.
- `Source/UI/ShuttleControl/Shell/ShuttleControlHost.cs`: pass the focused ports into context
  composition without adding dashboard business logic.
- `Source/Presentation/ShuttlePerformanceDashboardReadModel.cs`: detached snapshot models.
- `Source/Presentation/ShuttlePerformanceUIPorts.cs`: internal read/control boundaries.
- `Source/Core/ShuttlePerformanceCaptureSession.cs`: active leases, bounded cache and publication.
- `Source/Core/ShuttlePerformanceCaptureMetrics.cs`: focused metric/key value types.
- `Source/Core/ShuttlePerformanceDashboardSnapshotBuilder.cs`: detached snapshot projection,
  sorting and bounded trend copy.
- `Source/Core/ShuttleController.Performance.cs`: narrow controller delegation surface.
- `Source/Core/ShuttleControllerTickProfiler.cs`: independent log/dashboard gates and forwarding.
- `Source/Core/ShuttleControllerTickPipeline.cs`: finalize active dashboard samples once per Tick.
- `Source/Core/ShuttleControllerUIPort.cs`: implement focused dashboard ports.
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatchPlan.cs`: cache stable module display metadata.
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatcher.cs`: pass binding attribution at the existing
  direct-call timer boundary and keep detailed dispatch sampling separately gated.
- `Source/UI/ShuttleControl/Pages/Performance/*`: integrated header page and focused drawers/state.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English labels/tooltips.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Simplified Chinese labels/tooltips.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Docs/Performance/ProfilingAndLogging.md`: document the independent page-session gate.

Update this list if implementation discovers a smaller safe path.

## Migration / Save-Load Risk

No game-save schema, Scribe label in shuttle state, Def identity, holder record, runtime bucket,
world object or skyfaller payload changes. One additive mod-settings boolean is saved with a false
default. Dashboard cache and capture leases are non-persisted and reconstruct empty after restart.

## Implementation Plan / Milestones

### Milestone 1: Visibility And Lifecycle Boundary

- Add the false-by-default visibility setting and page-menu availability rule.
- Register a V3 Performance page using shared integrated chrome.
- Bind internal read/control ports and acquire/release an idempotent capture lease in page lifecycle.
- Verification: hidden page absent; enabled page present; page switch/window close releases lease.

### Milestone 2: Focused Capture And Bounded Cache

- Add a per-controller capture session with lease tracking, controller/module accumulators, a
  60-point trend ring and 15-Tick snapshot publication.
- Retain frozen cached data without active work; resume only for the same profile revision.
- Reset on explicit request or profile revision change.
- Verification: inactive fast path does no timestamp/dictionary/snapshot work; cached snapshot stays
  stable while inactive.

### Milestone 3: Dashboard Rendering

- Render summary cards, module/controller tabs, sortable cost rows, percentage bars, Tick
  composition, recent trend and the page-only sampling notice.
- Keep formatting and scroll state page-local.
- Verification: narrow window remains usable; sparse modules show both ms/Tick and ms/call.

### Milestone 4: Validation And Handoff

- Run diff hygiene, Release build and content validation.
- Review source contracts for inactive capture, lifecycle release and bounded cache.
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

Focused static checks:

```powershell
rg -n "BeginPerformanceCapture|EndPerformanceCapture|IsDashboardCaptureActive|ShowPerformanceDashboard" Source
```

## Manual Test Matrix

Not required for holder/cargo/launch behavior; none of those paths change. Dashboard-specific manual
checks:

- With the setting off, Performance is absent from the page menu and ordinary Tick produces no new
  dashboard samples.
- Enable the setting, open Performance, and confirm sample Tick count/module rows advance.
- Switch to Main and wait; reopen Performance and confirm cached numbers did not advance during the
  gap, then resume from the cached values.
- Close the shuttle window while Performance is active; reopen and confirm capture was stopped
  during the closed interval.
- Open more than one window for the same shuttle if possible; closing one lease must not stop the
  other.
- Change installed topology/profile while capture is active; old rows must not contaminate the new
  revision.
- Reset sampling and confirm all summaries/history restart.
- Save/load and confirm the visibility preference remains while dashboard data starts empty.
- Enable existing performance log settings separately and confirm page visibility/capture does not
  alter their logging policy.

## Progress

- [x] 2026-08-24: Defined the page-session-only capture, setting gate and bounded-cache design.
- [x] 2026-08-24: Milestone 1: added false-by-default visibility setting, page registration,
  internal ports and idempotent `OnEnter`/`OnExit` capture leases.
- [x] 2026-08-24: Milestone 2: added lazy per-controller capture, module/controller aggregates,
  60-point trend, 15-active-Tick publication and frozen runtime-only cache.
- [x] 2026-08-24: Milestone 3: rendered the shared integrated header, summary cards,
  module/controller tables, composition, trend, reset and page-only notice.
- [x] 2026-08-24: Milestone 4: Release build, XML/content validation and diff hygiene passed.

## Surprises & Discoveries

- The V3 shell already guarantees `OnExit` on page changes and calls every page's `OnExit` from
  `Dialog_ShuttleControl.PostClose`, providing the required no-background lifecycle seam.
- Existing performance summary logging aggregates runtime-system keys globally for a controller;
  module-instance attribution must be captured at the stable dispatch binding instead of inferred
  later from log dictionaries.
- `ShuttleRuntimeTickDispatchDiagnostics` already required the detailed-log gate, so it needed no
  dashboard change. The page receives only the existing direct runtime-call timer attribution.
- The first post-refactor sandboxed full build could compile the main DLL but could not write the
  integration project's ignored `obj/Release` outputs. Running the same build outside that sandbox
  completed all four projects with zero warnings and errors.

## Decision Log

- 2026-08-24: Keep page visibility persisted but keep sampling/cache transient. Visibility is a
  user preference; diagnostic samples are not game truth.
- 2026-08-24: Freeze and retain a bounded runtime-only snapshot on exit instead of clearing it. This
  answers the request for previous-data caching without continuing background work.
- 2026-08-24: Resume cached data only when profile revision matches. A revision change resets the
  session so removed/replaced module rows cannot distort current attribution.
- 2026-08-24: Keep existing developer-log sampling independent. Opening the page may enable the
  narrow dashboard timers, but it does not enable console logs or their detailed profiler families.
- 2026-08-24: Keep dashboard read access as a narrow controller UI read port rather than placing
  transient diagnostic data into the ordinary read-model hub cache.
- 2026-08-24: Lazily allocate the capture session only on first page entry. Controllers whose page
  is never opened retain no dashboard dictionaries, ring buffer or snapshot-builder allocations.
- 2026-08-24: Split lifecycle/aggregation, metric value types and snapshot projection into separate
  focused files instead of growing a performance manager or controller superclass.

## Outcome / Handoff

- Current state: implementation complete. The Performance page is hidden by default, enabled from
  Advanced performance settings, and samples only while at least one page lease is active.
- Verification: `git diff --check` passed; full Release build passed all four projects with 0
  warnings/0 errors; `tools/Test-ShuttleModContent.ps1` passed 177 XML files, both 3533-key language
  tables, runtime assets and source contracts with 0 failures.
- Generated runtime output: `Assemblies/CeleTech_Shuttle.dll` was refreshed by the Release build;
  dependent integration, CE and Particle Lance assemblies also built successfully.
- Remaining risk: an in-game IMGUI/manual lifecycle run is still required for visual density,
  multiple-window lease behavior and confirming frozen values across real page transitions.
