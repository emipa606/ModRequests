# Power Demand Collection

## Purpose

This document describes the current module power-demand collection pass and its
profiling boundaries.

## Current Behavior

Power demand collection runs before `PowerSystem.Tick`. It reports transient
internal-bus demand for the current tick; it does not mutate stored shuttle
energy truth. Stored energy remains in `ShuttleRuntimeState.Power.StoredEnergyWd`.

The collection path is:

1. `ShuttleController.Tick`
2. `ShuttleModuleRuntimeCoordinator.CollectPowerDemand`
3. `ShuttleRuntimePowerDemandService.CollectPowerDemand`
4. cached `ShuttleRuntimePowerDemandDispatchPlan`
5. direct dispatch to `IShuttleModuleRuntimeSystem.CollectPowerDemand`

The power-demand dispatch plan caches module/runtime-system bindings. Stable
plans skip per-binding validation on most ticks and run safety validation at a
low frequency. If a binding becomes invalid, the plan is rebuilt.

Power demand context creation uses a power-demand-specific fast context. It
preuses fields captured in the dispatch binding and does not resolve cargo
broker, cold transfer service, or auto-transfer config. Direct dispatch avoids
per-binding lambda allocations while preserving the same runtime exception
logging behavior.

## Important Invariants

- Do not create missing runtime state during power-demand collection.
- Do not perform gameplay actions such as firing, reloading, target scanning,
  cargo movement, or production in `CollectPowerDemand`.
- Do not change the watts that a runtime system reports while adjusting
  profiling or dispatch code.
- Plan reuse is valid only while host, profile, assembly/runtime revisions, and
  registry dispatch fingerprint remain compatible.
- External runtime systems still report demand through the same demand sink
  contract.

## Profiling

Performance summaries can split power demand into:

- total collection
- runtime system demand
- static/module aggregation
- runtime context creation
- dispatch overhead/unattributed
- by-runtime-system demand and timings

Detailed breakdown adds:

- plan get/reuse/build
- binding validation and skipped validation
- dispatch loop counts
- direct dispatch counts
- fast/full context creation counts

## How To Test

1. Stable idle shuttle.
   - Plan reuses should dominate plan builds.
   - Binding validation calls should remain low.
2. Install/remove/disable/enable a module.
   - Plan should rebuild or validate correctly.
   - Power demand values should stay correct.
3. Trigger weapon reload/firing, shield activity, refrigerated cargo, and
   auto-worktable activity.
   - Demand should be reflected in the relevant runtime system totals.
4. Turn off performance logs for real tick timing.
   - No `PerfSummary power demand...` logs should appear.
