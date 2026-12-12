# P2-B6 Partial Split Hygiene ExecPlan

## Goal

Verify the P2-B1 through P2-B5 partial splits are wired consistently and clean up low-risk hygiene issues without changing gameplay behavior, public/internal APIs, save fields, UI layout, `ThingOwner` behavior, manifest behavior, or launch transfer semantics.

## Scope

This plan does:

- Confirm all new partial files are included in the old-style csproj.
- Confirm original large files do not retain duplicate method implementations.
- Clean unused `using` directives and obvious double blank lines only in newly created partial files.
- Update stale partial-split TODO comments to `TODO P2C` where the partial split is complete.
- Mark P2-B plan status as completed where needed.

This plan does not:

- Handle release packaging or P0 cleanup.
- Introduce service extraction.
- Change gameplay, UI layout, Scribe fields, command behavior, or launch transfer behavior.

## Progress

- 2026-05-14: Started P2-B6 partial split hygiene pass.
- 2026-05-14: Verified all P2-B partial files are included in the old-style csproj.
- 2026-05-14: Verified original large files do not retain moved method implementations.
- 2026-05-14: Updated stale source partial-split TODO comments to `TODO P2C` follow-up notes.
- 2026-05-14: Removed obvious unused `using` directives and normalized namespace-adjacent blank lines in newly created partial files.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Keep hygiene conservative: only single-file `using`/blank-line cleanup in the new partial files and no whole-repo formatting.
- Re-added a few required usings found by the compiler after conservative cleanup; no behavior or API changes.

## Outcome

- P2-B6 hygiene pass is complete. Partial compile includes are consistent, stale split TODOs are updated, and Release build passes.
