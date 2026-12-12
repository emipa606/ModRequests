# Install Selection Cost Display

## Purpose / Big Picture

Show construction material costs directly on the V2 segment and module selection cards so players can compare install options before creating an assembly construction order. This belongs in the install candidate/read-only UI path and must not change command execution, material staging, or topology mutation.

## Scope

- Add construction material summaries to segment and module install candidate models.
- Populate summaries from existing construction cost definitions and fallback cost logic.
- Draw the summaries on `Dialog_ShuttleSegmentSelectionV2` and `Dialog_ShuttleModuleSelectionV2` cards.
- Add localization for the visible material-cost prefix.

## Non-Goals

- Do not change construction order creation, material payment, staging, refund, work progress, or validation.
- Do not add new persisted fields or Scribe data.
- Do not alter module/segment compatibility rules.
- Do not change holder, cargo, launch, rollback, or recovery behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/ASSEMBLY_CONSTRUCTION_ORDER_EXECPLAN.md`

## Architecture Constraints

- UI remains read-only and writes only through existing assembly commands.
- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` remain unchanged.
- Material truth remains owned by the assembly construction runtime path; this task only mirrors static requirement text on selection cards.

## Touched Files

- `Source/UI/V2/ShuttleModuleInstallCandidateModel.cs`: add display summary field.
- `Source/UI/V2/ShuttleSegmentInstallCandidateModel.cs`: add display summary field.
- `Source/UI/V2/ShuttleAssemblyInstallCandidateBuilder.cs`: populate display summary from construction cost utility.
- `Source/UI/V2/Dialog_ShuttleModuleSelectionV2.cs`: draw cost summary on cards.
- `Source/UI/V2/Dialog_ShuttleSegmentSelectionV2.cs`: draw cost summary on cards.
- `Source/Runtime/AssemblyConstruction/ShuttleConstructionCostUtility.cs`: expose shared cost-summary formatting.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add cost display key.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add cost display key.

## Migration / Save-Load Risk

No save/load risk. This task does not change Scribe labels, persisted fields, Def names, runtime buckets, holder records, launch payloads, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Extend candidate models and builder with construction material summaries.
- Verification: build.

### Milestone 2

- Action: Draw material summaries on both selection card types without changing install actions.
- Verification: build and content validation.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Extend candidate models and builder.
- [x] Draw cost summaries on selection cards.
- [x] Mark hull armor deferred stuff cost in the module card summary.
- [x] Run validation.

## Surprises & Discoveries

- The install/replace flow already has static `constructionCostList` fields and fallback cost logic.
- The module and segment picker cards were compact, so card height was increased from `112f` to `132f` to keep the material row clear of the action button.
- Hull plating can add selected-stuff cost only after the player chooses a material, so the module card reports the base materials plus a deferred armor-material count.

## Decision Log

- Use the existing construction cost utility so the selection card text matches the construction order path's fallback behavior.
- Keep the material summary as display data on candidate models; selection dialogs still only draw and execute the existing install callbacks.
- Avoid pretending the hull armor material is known before the follow-up material picker; the card instead states that armor material is selected next.

## Outcome / Handoff

- Current state: implemented.
- Verification: `git diff --check`, `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`, and `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed.
- Next step: in-game visual smoke test to confirm long material summaries truncate cleanly and are fully visible in tooltips.
