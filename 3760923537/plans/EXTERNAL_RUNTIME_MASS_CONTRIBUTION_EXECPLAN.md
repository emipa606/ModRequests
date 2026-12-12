# External Runtime Mass Contribution ExecPlan

## Goal

Add a generic External Runtime SDK hook that lets third-party runtimes report dynamic
runtime-owned mass in kilograms, and include that mass in shuttle load projections,
launch mass checks, flight energy/range inputs, and DevMode diagnostics without adding
DBH-specific logic.

## Scope

- Add read-only public API context for external runtime mass contributions.
- Add a runtime hook on external and internal runtime system contracts.
- Aggregate contributions from currently bound and enabled runtime hosts.
- Feed the aggregate into cargo snapshots, load cargo read models, launch mass checks,
  and control read model mass projections.
- Document third-party usage.

Out of scope:

- DBH hygiene/bladder behavior.
- Plumbing, cargo bridge behavior, holder/occupancy rules, shield, weapons, or launch
  logic unrelated to mass.
- Save compatibility shims; this SDK is still in development.

## Progress

- Added `ShuttleExternalMassContributionContext` with safe `AddMassKg` overloads.
- Added `CollectMassContribution` hooks to external and internal runtime system contracts.
- Added internal contribution collector/service and routed external runtime adapter data
  into it.
- Included external mass in cargo snapshots, load cargo read model available mass, launch
  loaded mass, and flight energy input mass.
- Reserved external runtime mass during load-command capacity validation.
- Added DevMode diagnostics for per-runtime mass contribution and total external runtime
  mass.
- Documented add-on implementation pattern in `Docs/ThirdPartyRuntimeSdk.md`.
- Added bilingual English/Chinese SDK, boundary, and testing documentation for third-party
  module authors.

## Verification

- Passed: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Passed: `git diff --check -- Docs\ThirdPartyRuntimeSdk.md Docs\ThirdPartyCommandBoundary.md Docs\ThirdPartyModuleUIBoundary.md Docs\ThirdPartyRuntimeTestingChecklist.md`.

## Decision Log

- Keep `ShuttleProfile` itself pure and assembly-derived; dynamic runtime mass is applied
  through cargo/load/control read projections and launch snapshots instead of becoming
  profile truth.
- Treat external runtime mass as occupied load capacity, not as normal cargo. It reduces
  available regular cargo capacity and participates in launch mass checks.
- Ignore invalid or non-positive contribution amounts silently to keep third-party hooks
  safe and non-fatal.
- Dev diagnostics expose runtime full keys and module instance ids; ordinary player UI does
  not need detailed runtime mass lines in this first pass.

## Outcome

Implemented the generic external runtime mass contribution path. Third-party runtimes can
report positive dynamic mass through the SDK, and the main module now counts that mass in
cargo/load projections, flight energy inputs, launch mass readiness checks, and DevMode
diagnostics without adding any DBH-specific behavior. Third-party author documentation now
has English and Chinese guidance for SDK usage, command/UI boundaries, dynamic mass
contributions, and validation checks.
