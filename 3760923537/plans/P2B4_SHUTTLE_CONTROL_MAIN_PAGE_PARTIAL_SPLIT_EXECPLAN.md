# P2-B4 Shuttle Control Main Page Partial Split ExecPlan

## Goal

Reduce `Source/UI/V2/ShuttleControlMainPage.cs` file complexity by moving responsibility groups into partial files without changing visual layout, button behavior, selected segment/module behavior, external runtime badge behavior, action router calls, tooltip text, or translation keys.

## Scope

This plan does:

- Convert `ShuttleControlMainPage` to a partial class.
- Move existing methods into focused `Source/UI/V2/MainPage/ShuttleControlMainPage.*.cs` partial files.
- Keep layout constants and the `Draw(...)` entry point in the main file.
- Update the old-style csproj compile list.

This plan does not:

- Introduce renderer/service extraction.
- Change `Draw(...)` parameters.
- Change action router types, external runtime model types, or callback semantics.
- Change visual constants, tooltip text, or translation keys.

## Progress

- 2026-05-14: Started P2-B4 Shuttle Control Main Page partial split.
- 2026-05-14: Converted `ShuttleControlMainPage` to `partial` and moved existing methods into MainPage responsibility partial files.
- 2026-05-14: Updated old-style csproj compile list for the new partial files.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.

## Decision Log

- Use partial files first; defer renderer/view model extraction to P2-C after method boundaries stabilize.
- Kept layout constants and the `Draw(...)` entry point in the main file.
- Moved method bodies verbatim by responsibility; no renderer/service extraction or behavior changes in this pass.

## Outcome

- P2-B4 split is complete. The main page file now acts as the entry/composition file, while header, layout, segment, module, external runtime, issues/tooltips, and text/formatting helpers live in focused partial files.
