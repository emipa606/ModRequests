# P2-C2 Habitat Restore Transaction ExecPlan

## Goal

Extract a small Habitat restore transaction helper from the Habitat restore apply paths to reduce duplicated move/rollback bookkeeping without changing gameplay behavior, public/internal APIs, manifest restore order, `ThingOwner` transfer order, `TryReturnThingToHabitatHolder` order, failure text, notice text, or restore plan builders.

## Scope

This plan does:

- Add a private nested `HabitatRestoreTransaction` helper in a new Habitat launch-transfer partial file.
- Wrap the existing `HabitatLivingRestoreTransaction` carrier rather than replacing restore plan types.
- Wire living/mixed apply paths and joy restore moved-pawn rollback paths through the helper.
- Keep restore plan building, manifest lookup, validation, commit record construction, and manifest cleanup timing unchanged.
- Add the new partial file to the old-style csproj and run Release build.

This plan does not:

- Rewrite restore plan builders.
- Extract a public/internal service object.
- Refactor export transaction, UI, controller, medical bay, Defs, or XML.

## Progress

- 2026-05-14: Started P2-C2 restore transaction extraction.
- 2026-05-14: Added private nested `HabitatRestoreTransaction` helper wrapping the existing restore carrier.
- 2026-05-14: Wired formal living and mixed restore apply paths through the helper while keeping plan builders and commit methods untouched.
- 2026-05-14: Wired joy local and launch restore moved-pawn rollback bookkeeping through the helper.
- 2026-05-14: Added the new restore transaction partial file to the old-style csproj.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Prefer a private nested helper to avoid widening access to Habitat private fields and private rollback/recovery helpers.
- Keep the existing `HabitatLivingRestoreTransaction` data carrier for compatibility within the current private implementation and wrap it with the new helper.
- Keep mixed restore rollback parameters as `null`/`IntVec3.Invalid` inside apply, matching the pre-existing behavior rather than silently changing recovery routing.

## Outcome

- P2-C2 is complete. Restore apply and joy moved-pawn rollback bookkeeping now route through a small private transaction helper without changing restore plan build logic, manifest restore order, record reconstruction timing, manifest cleanup timing, failure text, notice text, or public/internal APIs.
