# Unicode Escape Localization Cleanup

## Purpose / Big Picture

Make Chinese strings readable in source and XML by replacing Unicode escape sequences and numeric XML entities with literal UTF-8 Chinese text.

The goal is maintainability only. This task should not change runtime behavior, localization keys, Def identities, command boundaries, save/load data, or UI layout.

## Scope

- Replace Chinese `\uXXXX` escapes in C# string literals with readable UTF-8 Chinese.
- Replace numeric XML character references used for Chinese labels/report strings with readable UTF-8 Chinese.
- Preserve intentional XML control entities such as `&#10;` for line breaks.
- Keep English text and non-Chinese entities unchanged.

## Non-Goals

- No localization rewrite or copy editing beyond decoding escapes.
- No key renames, Def renames, UI restructuring, or runtime logic changes.
- No changes to unrelated dirty worktree files.

## Touched Files

- `plans/UNICODE_ESCAPE_LOCALIZATION_CLEANUP_EXECPLAN.md`
- `Defs/Jobs/JobDefs_AssemblyConstruction.xml`
- `Defs/Jobs/WorkGiverDefs_AssemblyConstruction.xml`
- `Defs/ModularShuttle/UI/UI_ShuttleControl.xml`
- `Source/Runtime/AssemblyConstruction/ShuttleConstructionMaterialUtility.cs`
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionSystem.cs`
- `Source/Core/ShuttleMedicalBayReadModelBuilder.cs`
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBayConfigV3.cs`
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigDialogChrome.cs`
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigDialogDrawer.cs`
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigEditorDrawer.cs`

## Implementation Plan

1. Scan active content for `\uXXXX` and XML numeric character references.
2. Decode only Chinese escapes/entities, preserving `&#10;`.
3. Verify no Chinese escape/numeric-entity remnants remain in active content.
4. Run whitespace, build, and content validation.

## Progress

- [x] Scan active content.
- [x] Decode C# Unicode escapes.
- [x] Decode XML numeric Chinese entities.
- [x] Run validation.

## Decision Log

- Keep `&#10;` because it intentionally represents line breaks inside XML text nodes.
- Treat this as a mechanical readability cleanup; no behavior or architecture changes are intended.
- Decode exact existing text rather than rewriting localization copy.

## Verification

- `rg -n "\\u[0-9a-fA-F]{4}|&#x[0-9a-fA-F]+;|&#(1[1-9]|[2-9][0-9]|[1-9][0-9]{2,});" Languages Defs About Source Patches 1.6 LoadFolders.xml` found no remaining Unicode escapes or non-newline XML numeric entities.
- `git diff --check` passed; only Git CRLF conversion warnings were printed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

## Outcome

- Current state: implemented.
- Chinese Unicode escapes in the touched C# files are now readable UTF-8 Chinese.
- Chinese numeric XML entities in assembly construction jobs and shuttle UI Def labels are now readable UTF-8 Chinese.
- Intentional `&#10;` line break entities remain unchanged.
