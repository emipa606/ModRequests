# Phase 31 Cargo UI Read-Model Builder Split ExecPlan

## Goal

Reduce Cargo page read-model builder complexity by moving read-only row aggregation and status formatting helpers into focused CargoPage helpers.

## Scope

- Extract cargo stack aggregate/stat/category summary construction.
- Extract cargo filter/status label formatting.
- Keep ShuttleCargoPageReadModelBuilder as the orchestrator for existing cargo page read model assembly.
- Preserve cargo snapshot, cache, controller API, and gameplay behavior.

## Out Of Scope

- Controller cargo cache logic.
- Cargo snapshot building.
- External runtime mass calculation.
- Refrigerated cargo transfer service.
- Launch readiness checks and command handlers.
- Holder occupancy, launch transfer, weapon, shield, or medical runtime code.
- XML, Def, save keys, or layout changes.

## Progress

- Added ShuttleCargoStackListBuilder for aggregate stat lines and category summaries.
- Added ShuttleCargoStatusFormatter for cargo filter/status text formatting.
- Updated ShuttleCargoPageReadModelBuilder to delegate the moved logic while preserving existing read-model assembly flow.
- Added the new helper files to the explicit project compile includes.

## Smoke Checklist

- Cargo page read-model bays unchanged.
- Normal cargo bay stack ordering unchanged.
- Refrigerated cargo bay stack ordering unchanged.
- Loaded cargo stack stats unchanged.
- Refrigerated cargo stack stats unchanged.
- Item stat aggregate order unchanged.
- ItemStats sort order unchanged.
- Category summary order/count unchanged.
- CategorySummaries category order unchanged.
- Category labels unchanged.
- Cargo filter summary text unchanged.
- Normal cargo filter summary unchanged.
- Refrigerated cargo filter/status text unchanged.
- Refrigerated cargo filter summary unchanged.
- Item filter fallback text unchanged.
- Cargo logistics tooltip pending text unchanged.
- Pending/unavailable text unchanged.
- Cargo bay order unchanged.
- Refrigerated bay order unchanged.
- Cargo logistics output unchanged.
- Read-model field values unchanged.
- Warning/status severity unchanged.
- Cargo snapshot/cache behavior unchanged.
- Cargo snapshot/cache/gameplay untouched.
- Controller public/internal API unchanged.
- Holder occupancy/launch transfer/weapon/shield/medical runtime untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Kept helpers internal and read-only; they receive existing DTO/read-model inputs rather than controller state.
- Deferred section-builder extraction because the low-risk duplication is currently concentrated in status formatting and stack summary construction.

## Outcome

- Phase 31 Cargo UI read-model builder split is complete. Release build passes with 0 warnings and 0 errors.
