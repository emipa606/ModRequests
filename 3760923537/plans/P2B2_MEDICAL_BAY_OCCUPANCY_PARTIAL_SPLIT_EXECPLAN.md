# P2-B2 Medical Bay Occupancy Partial Split ExecPlan

## Goal

Reduce `Source/Comps/CompShuttleMedicalBayOccupancy.cs` file complexity by moving responsibility groups into partial files without changing pawn ownership, `ThingOwner` behavior, save/load field names, admission/ejection, reservation, record reconciliation, or launch transfer semantics.

## Scope

This plan does:

- Convert `CompShuttleMedicalBayOccupancy` to a partial class.
- Move existing methods into focused `Source/Comps/MedicalBay/CompShuttleMedicalBayOccupancy.*.cs` partial files.
- Keep constants, fields, constructor, core properties, `PostExposeData`, `CompTick`, `PostDestroy`, and `IThingHolder` methods in the main file.
- Update the old-style csproj compile list.

This plan does not:

- Introduce service objects.
- Change `Scribe` field names or `ThingOwner` initialization.
- Change CompTick order, reservation timeout logic, patient record reconciliation, or launch transfer rollback behavior.
- Split UI, Habitat, ShuttleController, or other large classes.

## Progress

- 2026-05-14: Started P2-B2 Medical Bay occupancy partial split.
- 2026-05-14: Converted `CompShuttleMedicalBayOccupancy` to `partial` and moved existing methods into MedicalBay responsibility partial files.
- 2026-05-14: Updated old-style csproj compile list for the new partial files.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Use partial files first; defer service extraction to P2-C after method boundaries stabilize.
- Kept constants, fields, constructor, basic properties, `PostExposeData`, `CompTick`, `PostDestroy`, and `IThingHolder` methods in the main file.
- Moved method bodies verbatim by responsibility; no service extraction or behavior changes in this pass.

## Outcome

- P2-B2 split is complete. The main Medical Bay occupancy file now acts as the holder/save-load composition file, while reservations, admission, ejection, records, tick helpers, launch transfer, profile/validation, and logging live in focused partial files.
