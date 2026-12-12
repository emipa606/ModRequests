# TECH-P1 Research Tree Audit Cleanup ExecPlan

## Goal

Audit shuttle research projects against actually implemented modules, segments, UI, commands, and runtime support. Remove or relabel research entries that expose unimplemented functionality.

## Scope

- Research XML under `Defs/**`.
- Research DefInjected translations.
- Research prerequisite references in modular shuttle defs.
- Verification through release build and shuttle content test.

## Non-Goals

- No runtime/gameplay behavior changes.
- No save key or defName changes except removing unimplemented research defs if needed.
- No research cost or balance tuning for implemented features.

## Progress

- Completed: collected the shuttle research inventory from `Defs/Research/Research_ShuttleCore.xml`.
- Completed: mapped research prerequisite references across `Defs/**`.
- Completed: classified all active shuttle research projects against implemented modules, segments, UI, commands, and runtime support.
- Completed: initially removed the unimplemented field communications/scanning research node and cleaned its remaining XML/translation references.
- Completed: restored `CT_Shuttle_FieldCommsAndScanning` as an explicit in-development compatibility research def after save-load testing showed old saves keep ResearchProjectDef keys in `ResearchManager.progress`.
- Completed: kept the scanner module def hidden from player installation and removed its deleted research prerequisite so existing saves can still resolve the def.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Passed: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`.
- Completed: `Select-String -Path Defs\**\*.xml -Pattern "researchPrerequisites|prerequisites|requiredResearch"`.
- Completed: `Select-String -Path Defs\**\*.xml,Languages\**\*.xml -Pattern "TODO|placeholder|future|待开发|未实现"` returned no matches with the requested PowerShell glob.
- Completed: recursive `rg` found no research-tree placeholder text; remaining matches are unrelated Keyed UI strings outside TECH-P1.

## Decision Log

- Keep implemented research if it unlocks real module/segment/functionality.
- Remove or relabel only entries with clear evidence of placeholder or missing implementation.
- `CT_Shuttle_FieldCommsAndScanning` was removed because its only module path was `CT_Shuttle_ScannerModule`, which is `playerInstallable=false` and backed by a no-op diagnostic scanner runtime with no player-facing scanning gameplay.
- Deleting `CT_Shuttle_FieldCommsAndScanning` is not save-compatible for existing colonies because RimWorld stores research progress by `ResearchProjectDef` reference. Keep the defName alive, but make it a no-unlock in-development compatibility node.
- `CT_Shuttle_FireControlRadarNetwork` remains implemented because it unlocks the fire-control radar module and the 70mm rocket launcher, both connected to the Defense V2 page/profile/runtime weapon systems; it now depends only on weapon bay integration.

## Outcome

- TECH-P1 cleanup complete. Implemented research projects expose real shuttle features only. `CT_Shuttle_FieldCommsAndScanning` remains as an explicit in-development compatibility node to prevent old-save `ResearchManager.progress` load errors and has no unlocks or downstream prerequisites.
