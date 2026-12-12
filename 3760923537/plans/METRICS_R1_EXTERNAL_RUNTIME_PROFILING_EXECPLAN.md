# Metrics R1 External Runtime Profiling ExecPlan

## Goal

Collect lightweight, framework-owned metrics for external runtime systems and surface them
through existing internal UI read models.

## Scope

This plan does:

- Measure external `Reconcile`, `Tick`, and `CollectPowerDemand` hook durations in the
  internal adapter.
- Track latest external power demand watts.
- Track cumulative stored-energy consumption performed through the public runtime context.
- Aggregate metrics by `moduleInstanceID + runtimeSystemKey`.
- Feed the existing External Modules page and main-page EXT tooltip through read models.

This plan does not:

- Change third-party public runtime APIs.
- Let third-party systems report their own timings.
- Add new writable third-party interfaces.
- Perform major UI layout changes or runtime profiling for built-in systems.

## Progress

- 2026-05-14: Started Metrics R1 external runtime profiling.
- 2026-05-14: Added internal external runtime metrics registry with rolling averages, peaks, latest power demand, and cumulative stored-energy consumption.
- 2026-05-14: Instrumented the external runtime adapter for `Reconcile`, `Tick`, and `CollectPowerDemand`, and wrapped runtime-context stored-energy consumption.
- 2026-05-14: Fed metrics into External Module UI read models, summary totals, External Modules page cards/details, and main-page EXT tooltips.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Metrics are measured inside the core-owned external runtime adapter and context factory, not by third-party code.
- 2026-05-14: Tick cost UI uses lightweight rolling average and lifetime/session peak; DevMode tooltips include reconcile and power-demand pass timing details.
- 2026-05-14: Stale metrics cleanup is deferred. A later pass can add `Remove(moduleInstanceID, runtimeSystemKey)` or assembly-state pruning if frequent install/remove churn makes the static metrics dictionary too large.

## Outcome

- Metrics R1 is implemented without changing third-party public runtime APIs.
- External Modules read models now expose real latest demand, tick rolling average, lifetime peak, and cumulative stored-energy consumption.
