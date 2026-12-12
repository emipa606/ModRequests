# Assembly Slot Display Consistency ExecPlan

## Goal

Make the Shuttle Control V2 assembly UI render module slots consistently between the functional module panel and the module install/replace panel.

## Scope

- Inspect current assembly page read models and drawing paths.
- Ensure the module install/replace panel renders rows from the selected segment's real module slots rather than synthesized candidate module types.
- Share slot label/type display logic between panels where practical.
- Do not change module command semantics, fire-control runtime behavior, Hull, MedicalBay, Cargo, or Launch.

## Progress

- [x] Inspect functional module panel data source.
- [x] Inspect module install/replace panel data source.
- [x] Identify mismatched slot label or row synthesis logic.
- [x] Patch panel rendering/read model to use real module slots.
- [x] Build validation.
- [x] Content validation.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- Development saves do not require migration; this task only fixes current UI/read model consistency.
- The function-module panel now uses the selected segment's real `ModuleSlots`, matching the module install/replace panel.
- Existing slot label helper logic is reused so both panels display slot type from the slot itself and installed module label separately.

## Outcome

Completed. The main page function-module panel no longer aggregates module slots from every segment, and empty or occupied rows show slot label and installed module consistently with the selected-segment install/replace panel.
