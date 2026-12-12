# Profiling And Logging

## Purpose

This document explains the logging gates used by shuttle diagnostics and
profilers. The gates exist so real FPS/tick measurements are not polluted by
profiler `Log.Message` calls.

## Current Behavior

`ShuttleDiagnosticGate` exposes five gates:

- `ShouldLogBasicDiagnostics`
- `ShouldCollectPerformanceSamples`
- `ShouldLogPerformanceSummaries`
- `ShouldLogDetailedPerformanceBreakdowns`
- `ShouldLogHighFrequencyDiagnostics`

Basic diagnostics are controlled by the existing ordinary dev logging setting.
They are for low-frequency diagnostic messages and state-change notes. They do
not enable performance profilers.

Performance summary logs are controlled by the performance summary setting.
They are throttled summaries such as:

- `ShuttleController.Tick` profile
- module runtime system profile
- weapon runtime summary
- cargo UI time summary
- power demand collection summary

Detailed performance breakdown logs require performance summaries plus the
detailed breakdown setting. They include temporary deep diagnostics such as:

- weapon cooldown/idle/reload blocker/completion profiles
- cargo UI primitive timings
- power demand dispatch breakdown

The shuttle Performance page is visible by default and uses a separate
page-lifetime capture gate. Entering that page acquires a capture lease for the displayed shuttle;
switching pages or closing the dialog releases it. This gate does not enable
performance summary logs or detailed breakdown logs.

The page-visibility option lives under Shuttle Settings -> Gameplay because it
controls whether a gameplay-facing navigation page exists. It defaults on, but
the page itself is not selected automatically and therefore does not begin
sampling when the shuttle dialog opens. Performance presets do not reset that
choice. The dashboard labels distinguish total cost, combined module cost,
other process cost, per-Tick averages, per-call averages, and single-Tick
peaks. Its Per-Tick tasks table lists named work such as profile sync, power,
construction, cargo, boarding, module dispatch, and cache updates. Sampling itself has a small observation cost,
which is stated on the page in blue; a yellow notice points to the Gameplay
setting that hides the page.

While the page is closed and performance logging is also disabled, the
controller profiler performs only its inactive gate check: it does not start
stopwatches, update dictionaries, or publish snapshots. Leaving the page
freezes a bounded, runtime-only snapshot cache. Reopening the page resumes the
same aggregate only when the shuttle profile revision is unchanged. The cache
is cleared by a revision change or the page's reset command and is never
written to the game save.

Controller Tick totals cover the runtime-state/profile bootstrap as well as the
ordinary runtime phases, matching whole-method profilers more closely. Durable
runtime-state initialization uses a transient completion latch after the full
repair pass, and inactive removal/construction services are skipped through
their typed RuntimeState activity predicates. The latch is invalidated during
load and is not persisted.

Ordinary automatic weapon scans acquire candidates through RimWorld's
`AttackTargetsCache`. The reusable RimWorld temporary list is copied immediately
into one weak per-shuttle snapshot and may be shared by Native, Combat Extended,
and Particle Lance selectors for 15 Ticks. The snapshot is populated only when
an existing weapon scan is already due; it has no Tick owner and is not saved.
Every weapon still performs its own fire-control, range, muzzle, line-of-sight,
backend-specific engagement, scoring, and final target validation. Point defense
continues to use its projectile-specific selector.

High-frequency diagnostics are not exposed through normal settings and should
remain false unless a dedicated short-lived developer session explicitly changes
that behavior.

## Important Invariants

- All `PerfSummary` logs are off by default.
- The ordinary logging button must not enable profilers.
- When performance sampling is off, tick/repaint hot paths should not take
  timestamps, build runtime system keys, update profiler dictionaries, or build
  log strings.
- `Log.Message` can trigger Unity stack trace work. Keep all profiler logs
  throttled, and disable them for real FPS/tick tests.
- Detailed breakdowns are for short sessions only.
- The Performance page must never turn on detailed power, cargo UI, or weapon
  logging profilers as a side effect.
- Shared weapon candidate acquisition must not become a final-target cache for
  unlike weapons or a background map scanner.

## How To Test

1. All logging/profiling off.
   - No `[CeleTech Shuttle] PerfSummary...` logs.
2. Basic diagnostics on, performance logs off.
   - Low-frequency diagnostics may appear.
   - No `PerfSummary` logs.
3. Performance summary on, detailed off.
   - Summary logs appear at their throttle interval.
   - Detailed weapon reload/cargo primitive/power dispatch logs do not appear.
4. Performance summary and detailed on.
   - Detailed logs appear, still throttled.
5. Turn performance logs off before FPS/tick measurement.
   - Re-run the test window and confirm no new `PerfSummary` output.
6. Leave the Performance page visible and open it with performance logs off.
   - Values update while the page remains open, without `PerfSummary` logs.
7. Switch away from the Performance page or close the shuttle dialog.
   - Values remain available as a frozen cache when reopened.
   - No page-capture timers or snapshot updates continue in the background.
