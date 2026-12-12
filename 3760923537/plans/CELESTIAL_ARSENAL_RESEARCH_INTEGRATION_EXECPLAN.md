# Celestial Arsenal Research Integration

## Purpose / Big Picture

Merge the shuttle research tree into Celestial Arsenal's research tab when CeleTech Arsenal MKIII is loaded, while keeping the standalone shuttle research tab for installs without Celestial Arsenal.

The user also requested removing the retired `CT_Shuttle_FieldCommsAndScanning` compatibility research because current development testing does not require old-save compatibility.

## Scope

- Add optional load ordering after Celestial Arsenal.
- Add a conditional XML patch that moves shuttle research projects into Celestial Arsenal's `CMC_Research` tab.
- Reposition shuttle research as a compact lower research cluster inside Celestial Arsenal's already-long tree.
- Add a small number of Celestial Arsenal prerequisite anchors.
- Remove `CT_Shuttle_FieldCommsAndScanning` and its localization keys.

## Non-Goals

- Do not change runtime shuttle behavior, cargo, launch, holder transfer, save/load code, UI code, or third-party APIs.
- Do not alter Celestial Arsenal source files.
- Do not rename active shuttle research defNames.
- Do not rebalance research costs in this task.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Defs/Research/Research_ShuttleCore.xml`
- Celestial Arsenal reference: `D:\Document\Rimworld\Mods\[DPC]Celestial_Arsenal\[DPC]Celestial_Arsenal\1.6\Defs\Research\Research.xml`
- Celestial Arsenal packageId: `TOT.CeleTech.MKIII`
- Celestial Arsenal research tab: `CMC_Research`

## Architecture Constraints

- This task is XML Def and patch content only.
- Preserve AssemblyState/ShuttleProfile/RuntimeState boundaries by not touching source runtime code.
- Preserve cargo/holder/launch transaction ownership by not touching those systems.
- Compatibility with Celestial Arsenal must remain optional.

## Touched Files

- `About/About.xml`: add optional loadAfter ordering for Celestial Arsenal.
- `Patches/Shuttle_CelestialArsenalResearchPatch.xml`: new conditional research integration patch gated by Celestial Arsenal.
- `Defs/Research/Research_ShuttleCore.xml`: remove retired FieldComms compatibility research.
- `Languages/English/DefInjected/ResearchProjectDef/CeleTech_Shuttle_Research.xml`: remove FieldComms localization.
- `Languages/ChineseSimplified/DefInjected/ResearchProjectDef/CeleTech_Shuttle_Research.xml`: remove FieldComms localization.
- `plans/CELESTIAL_ARSENAL_RESEARCH_INTEGRATION_EXECPLAN.md`: execution record.

## Migration / Save-Load Risk

No C# save/load schema changes, Scribe labels, holder records, runtime state buckets, or world object payloads are touched.

Removing `CT_Shuttle_FieldCommsAndScanning` is a Def-name compatibility break for old colonies that stored research progress for that project. The user explicitly requested removal and stated old-save compatibility is not required during development testing.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add optional Celestial Arsenal load ordering and conditional research patch.
- Verification: XML content validation.

### Milestone 2

- Action: Remove `CT_Shuttle_FieldCommsAndScanning` from research Defs and language files.
- Verification: `rg` confirms no live Def/localization references remain outside historical plans.

### Milestone 3

- Action: Run whitespace and content validation.
- Verification: `git diff --check`; `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`.

## Verification Commands

```powershell
git diff --check
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Build validation is not required unless XML validation reveals a source/content issue, because this task does not touch C# source or project compile includes.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Read Celestial Arsenal research tab, research positions, and DefOf code.
- [x] Add optional load ordering and research integration patch.
- [x] Remove FieldComms research and localization keys.
- [x] Run validation.
- [x] Reposition Celestial Arsenal integration layout after in-game screenshot showed the lower cluster did not fit comfortably.

## Surprises & Discoveries

- Celestial Arsenal's research C# code only defines `DefOf` references and does not customize research drawing.
- Celestial Arsenal's research tab is `CMC_Research`; existing tree spans approximately X=0..9 and Y=0..6.3.
- `CT_Shuttle_FieldCommsAndScanning` had no live references outside `Defs`, language files, and historical plan notes.
- The first integration layout used Y=7.0..9.8 and was too low for the in-game research window, so the shuttle cluster was moved to the lower-right side of the Celestial Arsenal tree.

## Decision Log

- Use XML patching instead of C# or Harmony because RimWorld research Defs can be moved by replacing `tab` and coordinates.
- Keep standalone shuttle research intact when Celestial Arsenal is absent.
- Remove the standalone shuttle research tab only when Celestial Arsenal is present and after shuttle projects are moved into `CMC_Research`.
- Place shuttle research below the existing Celestial Arsenal tree to avoid extending the already-long horizontal research layout.
- Gate the patch with both package `MayRequire="TOT.CeleTech.MKIII"` and `PatchOperationFindMod` for `CeleTech Arsenal MKIII`.
- Use a right-side extension layout capped at Y=7.7 instead of a below-tree layout capped at Y=9.8; this keeps the shuttle nodes out of the bottom scrollbar area at the cost of modest horizontal extension.

## Outcome / Handoff

- Current state: Implemented optional Celestial Arsenal research integration, removed `CT_Shuttle_FieldCommsAndScanning`, and adjusted the integration layout to fit better in the in-game research window.
- Verification: `git diff --check` passed with only existing LF/CRLF warnings. `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures after the layout adjustment.
- Next step: In-game check with Celestial Arsenal enabled to confirm the lower-right `CMC_Research` shuttle cluster has acceptable visual spacing.
