# Shuttle Research Gating ExecPlan

## Goal

Introduce a first-pass modular shuttle research tree and gate new segment/module
installation behind completed research, without changing launch, cargo, runtime,
profile, or visual systems.

## Constraints

- Custom `ShuttleModuleBaseDef` and `ShuttleSegmentBaseDef` own static research
  prerequisites only.
- Existing installed modules and segments remain loadable in old saves.
- UI reads Def/read-model state and writes through existing commands.
- Command and mutation layers defensively reject locked new installs/replaces.
- No Harmony patches and no gameplay/runtime absorption changes.

## Progress

- 2026-05-06: Started Phase 1 research-gating implementation.
- 2026-05-06: Confirmed vanilla research defNames from local Core defs:
  `MicroelectronicsBasics`, `TransportPod`, `Batteries`, `MedicineProduction`,
  `Fabrication`, `MultiAnalyzer`, and `GunTurrets`.
- 2026-05-06: Added `researchPrerequisites` fields to module/segment defs,
  shared research gate utility, UI install-menu gating, command rejection, and
  mutation-layer defensive checks.
- 2026-05-06: Added first-pass shuttle research tab/project XML and assigned
  prerequisites across current segment/module XML content.
- 2026-05-06: Added keyed command/UI lock translations and Simplified Chinese
  DefInjected labels/descriptions for the new research tab/projects.
- 2026-05-06: Removed the remaining hardcoded locked-menu label separator by
  adding `CT_Shuttle_UI_LockedOptionFormat`, and added explicit English
  DefInjected research tab/project localization alongside Simplified Chinese.
- 2026-05-06: Refined the tree for the simple safe pass: no dummy/display-only
  ThingDefs, visible unlocks live in ResearchProjectDef descriptions, the
  research tab is now named "CeleTech Foundry - Shuttle Expansion" / "天工铸造-穿梭机拓展",
  and project prerequisites use only the custom shuttle research chain.

- 2026-05-09: Added `CT_Shuttle_HullPlating` as an early shuttle defense
  research project and moved the Hull Plating module gate onto that project.

## Verification

- Passed: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Passed again after localization/hardcoding cleanup with 0 warnings and 0 errors.
- Passed after research-description and tab-name convergence with 0 warnings
  and 0 errors.
- Passed after adding the Hull Plating research gate:
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Passed after adding the Hull Plating research gate:
  `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  with 0 failures.

## Decision Log

- Use `MicroelectronicsBasics` for the vanilla microelectronics prerequisite
  because the local RimWorld Core defs do not define a `Microelectronics`
  research project.
- Later refinement supersedes the first-pass vanilla prerequisite decision:
  vanilla research defNames are intentionally omitted from the research tree for
  now so the first pass is a pure custom shuttle research chain. Previously
  confirmed vanilla defNames remain useful reference only.
- Keep Biotech-specific mech prerequisites out of the first pass to avoid
  hard references to DLC research defs.
- Locked menu entries should be visible but disabled where practical, so the UI
  explains why an item cannot be installed.
- Segment/module XML uses custom shuttle research prerequisite defNames only.
  Biotech-specific mech research is intentionally left as a TODO comment instead
  of a hard DLC reference.
- Do not create fake unlock ThingDefs for the research UI. Future construction
  should target real `ShuttleModuleBaseDef`/`ShuttleSegmentBaseDef` entries or a
  future `ShuttleAssemblyRecipeDef` that points to those real defs.
- Hull Plating uses the existing `researchPrerequisites` /
  `ShuttleResearchGateUtility` install gate. No Hull-specific research checks
  are added in C#.
- `CT_Shuttle_HullPlating` depends on `CT_Shuttle_ModularAirframe`, keeping it
  early in the custom shuttle chain without changing shield, weapon, medical,
  or other module gates.

## Outcome

- First-pass modular shuttle research tree and install/replace research gating
  are implemented. Existing systems outside assembly installation are unchanged.
  The tree now relies on clear description text for visible unlock information
  instead of dummy defs, preserving compatibility with a future bill-like
  shuttle assembly order flow.
- Hull Plating now has its own early defense research gate and continues through
  the same module install/replace gating path as the other shuttle modules.
