# P2-C4 Profiler-Driven Tick Optimization ExecPlan

## Goal

Reduce low-risk ShuttleController tick overhead and improve DevMode profiler diagnostics without changing gameplay order, public APIs, save/load state, or UI behavior.

## Scope

- Confirm current tick profiler section coverage.
- Keep cargo broker and cold transfer services identity/revision gated.
- Confirm module runtime dispatch plan reuse and external TickInterval gating.
- Confirm refrigerated cargo registry reconcile uses dirty/interval gating.
- Confirm tick path does not build UI read models.

## Progress

- [x] Inspected ShuttleController.Tick section coverage.
- [x] Inspected cargo broker/cold transfer cache keys.
- [x] Inspected runtime tick dispatch plan reuse and TickInterval gating.
- [x] Applied low-risk cache/profiler diagnostics patch.
- [x] Confirmed runtime dispatch cache key and external TickInterval gate.
- [x] Release build verification.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Result: 0 warnings, 0 errors.

## Decision Log

- Keep tick call order unchanged.
- Split refrigerated cargo registry reconcile into its own profiler section because it was previously folded into cargo broker/cold transfer timing.
- Add assembly state identity to cargo broker cache key to match the existing cold transfer service boundary.
- Runtime tick dispatch plan already reuses bindings through host/profile/runtime/assembly/registry identity plus profile revision, registry fingerprint, module dispatch revision, and runtime state dispatch revision.
- External runtime negative TickInterval is explicitly clamped to 0 with once-only warning; TickInterval exceptions remain once-only and disable ticking.

## Outcome

Completed. Tick order stayed unchanged. The cargo broker cache now includes assembly-state identity in its reuse key. DevMode tick profiling reports the slowest sections first and separates refrigerated cargo registry reconcile from cargo broker/cold transfer service construction. Runtime tick dispatch plan reuse was confirmed; external negative/exception TickInterval values disable tick without changing reconcile, power demand, launch validation, or lifecycle callback frequency.
