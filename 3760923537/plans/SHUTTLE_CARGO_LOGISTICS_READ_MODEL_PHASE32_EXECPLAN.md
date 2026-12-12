# Phase 32 Cargo Logistics Read-Model Builder Split ExecPlan

## Goal

Move Cargo page logistics connection/read-model assembly out of ShuttleCargoPageReadModelBuilder while preserving cargo snapshot/cache/controller behavior and read-model field semantics.

## Scope

- Extract cargo logistics module state projection.
- Extract logistics connection row/link construction.
- Extract Habitat cargo food connection state projection.
- Extract medical/processing module matching used by logistics connection rows.
- Keep cargo category classification, cargo mass calculation, and cache/controller logic unchanged.

## Out Of Scope

- Cargo snapshot building or cache invalidation.
- Controller cargo facade or cargo runtime mass calculation.
- Cargo category classifier and diagnostics.
- Logistics/mass/category classifier follow-up splits.
- Holder occupancy, launch transfer, weapon, shield, medical runtime, XML, Def, or save key changes.

## Progress

- Added ShuttleCargoLogisticsReadModelBuilder.
- Moved ApplyCargoLogistics and its logistics-only helpers into the new builder.
- Updated ShuttleCargoPageReadModelBuilder to delegate logistics read-model assembly to the new helper.
- Added the new helper file to explicit project compile includes.

## Smoke Checklist

- Cargo logistics module installed/enabled flags unchanged.
- Cargo logistics capability summary unchanged.
- Standard cargo logistics row unchanged.
- Refrigerated cargo logistics row unchanged.
- Habitat cargo food logistics row unchanged.
- Medical bay logistics row unchanged.
- Processing logistics row unchanged.
- Logistics status key mapping unchanged.
- Logistics status labels unchanged.
- Logistics tooltip text unchanged.
- Habitat cargo food description unchanged.
- Cargo bay order unchanged.
- Refrigerated bay order unchanged.
- Cargo category classifier/diagnostics untouched.
- Cargo snapshot/cache/controller logic untouched.
- Holder occupancy/launch transfer/weapon/shield/medical runtime untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Kept the new helper internal and read-only; it receives existing page/control read models and does not query controller runtime state.
- Kept T/IsEnglishLanguage local to the helper to preserve existing UI text behavior without widening ShuttleCargoPageReadModelBuilder internals.

## Outcome

- Phase 32 Cargo logistics read-model builder split is complete. Release build passes with 0 warnings and 0 errors.
