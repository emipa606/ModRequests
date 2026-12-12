# P2-C1 Habitat Launch Transfer Transaction ExecPlan

## Goal

Extract a small Habitat launch export transaction helper from the Habitat launch transfer export paths to reduce duplicated rollback and move-failure handling without changing gameplay behavior, public/internal APIs, manifest entry order, `ThingOwner.TryAddOrTransfer` order, record removal timing, failure text, or rollback behavior.

## Scope

This plan does:

- Add a private nested `HabitatLaunchTransferTransaction` helper in a new Habitat launch transfer partial file.
- Wire the helper into living, joy, and mixed export cores for completed/finally rollback, move failure phase marking, dining-pair failure phase marking, and rollback notice append.
- Keep restore logic untouched.
- Add the new partial file to the old-style csproj.
- Build the project in Release.

This plan does not:

- Extract restore transaction logic.
- Introduce a service object.
- Change manifest add calls, loop order, transfer phases, live record removal timing, or failure text.
- Touch unrelated UI/controller/medical files.

## Progress

- 2026-05-14: Started P2-C1 transaction extraction.
- 2026-05-14: Added private nested `HabitatLaunchTransferTransaction` helper for export transaction state, move failure handling, and incomplete rollback.
- 2026-05-14: Wired living, joy, and mixed export cores to the transaction helper while keeping manifest add calls and record removal timing in place.
- 2026-05-14: Added the new transaction partial file to the old-style csproj.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Prefer a private nested helper so the transaction can call existing private rollback methods without widening visibility or changing APIs.
- Keep manifest creation and live record mutation in the export cores; the transaction only owns completed state, touched entries/moved things diagnostics, move failure marking, rollback calls, and rollback notice append.

## Outcome

- P2-C1 is complete. Habitat living, joy, and mixed export paths now share the same small transaction helper without changing public/internal APIs, manifest entry order, `ThingOwner.TryAddOrTransfer` order, live record removal timing, failure text, or rollback behavior.
