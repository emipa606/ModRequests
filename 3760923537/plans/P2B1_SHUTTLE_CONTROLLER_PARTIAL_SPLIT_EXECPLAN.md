# P2-B1 ShuttleController Partial Split ExecPlan

## Goal

Reduce `Source/Core/ShuttleController.cs` single-file complexity by moving responsibility groups into partial files without changing gameplay behavior, public API, save fields, tick order, or command/launch/cargo semantics.

## Scope

This plan does:

- Convert `ShuttleController` to a partial class.
- Move existing methods into focused `ShuttleController.*.cs` partial files.
- Keep fields, constructor, core properties, and Scribe field names intact.
- Update the old-style csproj compile list.

This plan does not:

- Introduce new large services.
- Split UI, MedicalBay, Habitat, or other large classes.
- Change command/runtime/launch/cargo behavior.
- Handle packaging or release cleanup.

## Progress

- 2026-05-14: Started P2-B1 ShuttleController partial split.
- 2026-05-14: Converted `ShuttleController` to `partial` and moved methods into responsibility-focused partial files.
- 2026-05-14: Updated old-style csproj compile list for the new partial files.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Use partial files first; defer service extraction to P2-C where needed.
- Kept fields, constructor, constants, core properties, and Scribe field names in the main `ShuttleController.cs` composition file.
- Moved method bodies verbatim by responsibility; no service extraction or call-order changes in this pass.

## Outcome

- P2-B1 split is complete. `ShuttleController.cs` now acts as the composition root, while tick, lifecycle, commands, read models, cargo, launch, medical/crew, and dev helpers live in focused partial files.
