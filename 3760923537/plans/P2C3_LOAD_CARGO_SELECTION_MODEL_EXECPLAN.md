# P2-C3 Load Cargo Selection Model ExecPlan

## Goal

Extract transient load-cargo selection, count, mass, destination capacity, refresh selection preservation, and medevac selection logic from `Dialog_ShuttleLoadCargoV2` into an internal `LoadCargoSelectionModel` without changing UI rendering, command payloads, `TransferableOneWay.CountToTransfer` semantics, list ownership, or mass allocation behavior.

## Scope

This plan does:

- Add `LoadCargoSelectionModel` and a small internal metric resolver interface.
- Keep `Dialog_ShuttleLoadCargoV2` as the renderer/command owner and leave rendering layout unchanged.
- Preserve thin dialog wrappers so existing rendering and command partials have minimal diff.
- Rebind the selection model after read model refresh.
- Add the new file to the old-style csproj and run Release build.

This plan does not:

- Change command classes or command payloads.
- Change cargo backend/read model classes.
- Change rendering layout or tooltip content.
- Touch controller, medical bay, Habitat, Defs, or XML.

## Progress

- 2026-05-14: Started P2-C3 selection model extraction.
- 2026-05-14: Added internal `LoadCargoSelectionModel` and `ILoadCargoSelectionMetricResolver`.
- 2026-05-14: Rewired `Dialog_ShuttleLoadCargoV2.Selection.cs` to thin wrappers around the selection model.
- 2026-05-14: Rebound the selection model after load cargo read model refresh.
- 2026-05-14: Added the new selection model file to the old-style csproj.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Use an internal metric resolver implemented by the dialog so `LoadCargoSelectionModel` can reuse existing row metrics without moving rendering-specific metric caches.
- Keep command payloads in the dialog and continue passing the original `passengerTransferables` / `cargoTransferables` lists to `BeginLoadCargoCommand`.

## Outcome

- P2-C3 is complete. Selection/cache/mass/capacity/medevac logic now lives in `LoadCargoSelectionModel`, while the dialog remains responsible for rendering, messages, refresh, and command execution.
