# Phase 34 Cargo Bay/Card Builder Split ExecPlan

## Goal

Move Cargo page bay/card construction out of ShuttleCargoPageReadModelBuilder while preserving cargo read-model field semantics, category assignment, stack stats, and logistics output.

## Scope

- Extract normal cargo bay card construction.
- Extract refrigerated cargo bay card construction.
- Extract cargo stack card construction.
- Keep ShuttleCargoPageReadModelBuilder as orchestration only.
- Preserve cargo snapshot/cache/controller behavior.

## Out Of Scope

- Stack stats/category summary implementation.
- Status formatter implementation.
- Logistics read-model builder.
- Category classifier and diagnostics.
- Cargo snapshot/cache/controller logic.
- Holder occupancy, launch transfer, weapon, shield, medical runtime, XML, Def, or save key changes.

## Progress

- Added ShuttleCargoBayCardBuilder.
- Moved normal cargo bay, refrigerated cargo bay, stack card, filter copy, region/capacity, and ordinary item filtering helpers into the new builder.
- Updated ShuttleCargoPageReadModelBuilder to orchestrate helper calls only.
- Added the new helper file to explicit project compile includes.

## Smoke Checklist

- Normal bay ordering unchanged.
- Aggregate fallback behavior unchanged.
- BayKey values unchanged.
- RegionIndex values unchanged.
- Normal bay labels unchanged.
- Filter summaries unchanged.
- Placeholder flags unchanged.
- Pawn filter details unchanged.
- Item filter copy behavior unchanged.
- Standard cargo status text unchanged.
- Normal capacity math unchanged.
- Ordinary item inclusion rules unchanged.
- Stack field values unchanged.
- Loaded cargo source metadata unchanged.
- Refrigerated bay ordering unchanged.
- Refrigerated BayKey/ModuleInstanceID unchanged.
- Refrigerated status text unchanged.
- Refrigerated cooling/filter/auto-transfer fields unchanged.
- Refrigerated stack metadata unchanged.
- Used mass/capacity values unchanged.
- Stack stats accumulation calls unchanged.
- Category classifier behavior unchanged.
- Category diagnostics behavior unchanged.
- Logistics output behavior unchanged.
- Cargo snapshot/cache/controller logic untouched.
- Holder occupancy/launch transfer/weapon/shield/medical runtime untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Passed ShuttleCargoCategoryClassifier and ShuttleCargoStackListBuilder into ShuttleCargoBayCardBuilder so category assignment and stats accumulation stay on the same helpers introduced in prior phases.
- Kept ShuttleCargoPageReadModelBuilder as orchestration rather than retaining thin wrappers for bay/card details.

## Outcome

- Phase 34 Cargo bay/card builder split is complete. Release build passes with 0 warnings and 0 errors.
