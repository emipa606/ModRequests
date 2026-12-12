# P2-B3 Load Cargo Dialog Partial Split ExecPlan

## Goal

Reduce `Source/UI/V2/Dialog_ShuttleLoadCargoV2.cs` file complexity by moving responsibility groups into partial files without changing UI behavior, `TransferableOneWay` selection semantics, count/mass cache behavior, command payloads, refresh behavior, tab behavior, or close lifecycle.

## Scope

This plan does:

- Convert `Dialog_ShuttleLoadCargoV2` to a partial class.
- Move existing methods into focused `Source/UI/V2/LoadCargo/Dialog_ShuttleLoadCargoV2.*.cs` partial files.
- Keep constants, fields, constructor, `InitialSize`, and `LoadCargoTab` in the main file.
- Update the old-style csproj compile list.

This plan does not:

- Introduce service/model extraction.
- Change command classes or command payload construction.
- Change list ownership for `passengerTransferables` / `cargoTransferables`.
- Change UI layout, labels, scroll behavior, or tab behavior.

## Progress

- 2026-05-14: Started P2-B3 Load Cargo dialog partial split.
- 2026-05-14: Converted `Dialog_ShuttleLoadCargoV2` to `partial` and moved existing methods into LoadCargo responsibility partial files.
- 2026-05-14: Updated old-style csproj compile list for the new partial files.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Use partial files first; defer selection model/service extraction to P2-C after method boundaries stabilize.
- Kept constants, fields, constructor, `InitialSize`, and the `LoadCargoTab` enum in the main file.
- Moved method bodies verbatim by responsibility; no service extraction or behavior changes in this pass.

## Outcome

- P2-B3 split is complete. The main Load Cargo dialog file now acts as the state and construction file, while lifecycle, selection, rendering, row metrics, command, and label/text helpers live in focused partial files.
