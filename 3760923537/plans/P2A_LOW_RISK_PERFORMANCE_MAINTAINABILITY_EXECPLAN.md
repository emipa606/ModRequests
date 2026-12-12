# P2-A Low-Risk Performance and Maintainability ExecPlan

## Goal

Improve tick diagnostics, safe tick access, cache boundary clarity, and high-frequency log throttling without gameplay changes, broad refactors, UI redesign, or P0 packaging cleanup.

## Scope

This plan does:

- Add a shared safe tick utility for lifecycle/UI/command paths.
- Expand `ShuttleController.Tick` DevMode profiling sections without changing call order.
- Review targeted controller caches for obvious invalidation gaps.
- Throttle high-frequency runtime dispatcher logging.
- Add a few P2B extraction TODOs and refresh TECH_DEBT status.

This plan does not:

- Split large classes.
- Change public API names or behavior.
- Restore old external runtime save compatibility.
- Clean release/bin/obj/IDE artifacts.

## Progress

- 2026-05-14: Started P2-A low-risk hardening.
- 2026-05-14: Added shared `ShuttleTickUtility` and moved targeted controller, command, launch, and UI/read-model tick reads to safe helpers.
- 2026-05-14: Expanded `ShuttleController.Tick` DevMode profiling sections without changing call order.
- 2026-05-14: Converted high-frequency runtime dispatcher warnings/errors to `WarningOnce`/`ErrorOnce` with module/runtime/action hashes.
- 2026-05-14: Added limited P2B extraction TODOs for controller tick orchestration, medical bay records, load-cargo selection, and main-page module map drawing.
- 2026-05-14: Updated `Docs/TECH_DEBT.md` with concise P1/P2-A status.
- 2026-05-14: P2-A closeout removed direct `Find.TickManager` reads from `CompShuttleMedicalBayOccupancy`, added DevMode-only UI fallback warnings, and throttled external command top-level exception logging.

## Verification

- 2026-05-14: Release build succeeded with 0 warnings and 0 errors.
- 2026-05-14: Targeted scans show no direct `Find.TickManager` usage remains in the patched command/launch/UI/controller lifecycle paths.
- 2026-05-14: Targeted runtime dispatcher scan shows no plain `Log.Warning`/`Log.Error` remains in the patched high-frequency dispatch helpers.
- 2026-05-14: Closeout scan found no direct `Find.TickManager` usage in `CompShuttleMedicalBayOccupancy`; Release build succeeded with 0 warnings and 0 errors.

## Decision Log

- Prefer small, shared safe tick helper over additional controller-local helpers in new lifecycle/UI/command call sites.
- Cache review found no clearly safe invalidation gap beyond existing bind/load/profile/cargo invalidation paths; no cache behavior was changed in P2-A.
- Remaining direct `Find.TickManager` usage is left in explicit tick/job/comp-local paths or existing local throttle helpers for a future narrower pass.

## Outcome

- P2-A low-risk hardening is implemented and builds cleanly. Manual DevMode validation should verify profiler output cadence and runtime dispatcher log throttling in-game.
