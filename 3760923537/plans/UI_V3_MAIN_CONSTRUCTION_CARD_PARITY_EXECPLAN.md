# UI V3 Main Construction Card Parity

## Purpose / Big Picture

Restore the V3 main assembly construction cards for segment and module work so they match the V2 user-facing behavior closely enough to avoid missing status, material, progress, and action cues. This is UI parity work only: the construction order system already owns the runtime state and commands.

## Scope

- Compare V2 segment/module install selection cards against the V3 segment/module install dialogs.
- Align V3 candidate card dimensions, icon sizing, spacing, and disabled text treatment with V2.
- Fix the V3 module selection action label so install and replace modes use the correct phase text.
- Compare the V2 selected-module construction card against `V3MainConstructionPanel`.
- Restore separate material-fill and construction-work progress presentation in V3.
- Expose the existing debug material-fill command through the V3 main construction UI action interface.

## Non-Goals

- Do not change construction order rules, validation, work speed, resource staging, refunds, or completion logic.
- Do not change `AssemblyState`, `ShuttleProfile`, `RuntimeState`, Scribe labels, Def names, or migration behavior.
- Do not touch holder transfer, cargo transfer, launch, arrival, rollback, or recovery logic.
- Do not reintroduce V2 UI classes into runtime V3 screens or depend on the backup folder at runtime.
- Do not broaden UI write access; V3 remains read-model plus command-action driven.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/UI_V3_VISUAL_PARITY_PLAN.md`
- `plans/ASSEMBLY_CONSTRUCTION_ORDER_EXECPLAN.md`
- V2 comparison reference only: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI\V2\Dialog_ShuttleSegmentSelectionV2.cs`
- V2 comparison reference only: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI\V2\Dialog_ShuttleModuleSelectionV2.cs`
- V2 comparison reference only: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI\V2\MainPage\ShuttleControlMainPage.Modules.cs`
- V2 comparison reference only: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI\V2\MainPage\ShuttleMainAssemblyConstructionTextResolver.cs`

## Architecture Constraints

- Construction runtime truth remains in `ShuttleRuntimeState` and read models.
- V3 UI reads `ShuttleAssemblyConstructionReadModel` and sends commands through `IShuttleMainAssemblyConstructionUIActions`.
- Candidate dialogs may call only the provided install callback; they must not mutate assembly/runtime state directly.
- Existing construction debug commands may only be reachable in DevMode.

## Touched Files

- `plans/UI_V3_MAIN_CONSTRUCTION_CARD_PARITY_EXECPLAN.md`: active plan and handoff record.
- `Source/UI/ShuttleControl/Pages/Main/Dialog_ShuttleMainSegmentInstallV3.cs`: V2-like candidate card layout.
- `Source/UI/ShuttleControl/Pages/Main/Dialog_ShuttleMainModuleSelectionV3.cs`: V2-like candidate card layout and install/replace action label.
- `Source/UI/ShuttleControl/Pages/Main/V3MainConstructionPanel.cs`: V2-like construction card material/work progress and Dev buttons.
- `Source/UI/ShuttleControl/Pages/Main/V3MainSelectedModulePanel.cs`: use dynamic construction card height so material lines do not overlap module rows.
- `Source/UI/Common/Actions/Main/IShuttleMainAssemblyConstructionUIActions.cs`: expose existing debug material-fill action.
- `Source/UI/ShuttleControl/Actions/Main/ShuttleMainAssemblyConstructionUIActions.cs`: route debug material-fill action through the existing command.

## Migration / Save-Load Risk

No save/load risk. This task changes no Scribe labels, persisted fields, Def names, runtime buckets, holder records, world objects, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Record V2/V3 UI comparison findings and scope.
- Verification: Plan exists before multi-file edits.

### Milestone 2

- Action: Align V3 segment/module candidate cards to the V2 card geometry and fix module action text.
- Verification: Static diff confirms only layout/text selection changed in dialogs.

### Milestone 3

- Action: Restore V2 construction-card semantics in `V3MainConstructionPanel`: material percent, material summary, work percent, work count, cancel, debug fill, debug complete.
- Verification: Build confirms action interface and implementation compile.

### Milestone 4

- Action: Run focused whitespace and build validation, then update this plan.
- Verification: `git diff --check` and Release build.

## Verification Commands

```powershell
git diff --check -- Source\UI\ShuttleControl\Pages\Main\Dialog_ShuttleMainSegmentInstallV3.cs Source\UI\ShuttleControl\Pages\Main\Dialog_ShuttleMainModuleSelectionV3.cs Source\UI\ShuttleControl\Pages\Main\V3MainConstructionPanel.cs Source\UI\ShuttleControl\Pages\Main\V3MainSelectedModulePanel.cs Source\UI\Common\Actions\Main\IShuttleMainAssemblyConstructionUIActions.cs Source\UI\ShuttleControl\Actions\Main\ShuttleMainAssemblyConstructionUIActions.cs plans\UI_V3_MAIN_CONSTRUCTION_CARD_PARITY_EXECPLAN.md
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] 2026-06-08: Compared V2 candidate dialog models/builders and V3 candidate models/builders.
- [x] 2026-06-08: Compared V2 segment/module selection card geometry with V3 dialog card geometry.
- [x] 2026-06-08: Compared V2 selected-module construction card with `V3MainConstructionPanel`.
- [x] 2026-06-08: Aligned V3 segment/module candidate card height, icon size, spacing, empty state height, and frameless icon rendering to the V2 selection dialogs.
- [x] 2026-06-08: Restored V3 construction-card material/work split, dynamic material height, and Dev Fill/Complete action parity.
- [x] 2026-06-08: `git diff --check -- ...` passed with LF/CRLF warnings only.
- [x] 2026-06-08: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Surprises & Discoveries

- V2 and V3 candidate models are intentionally similar; the visible mismatch is mostly card geometry and text/action presentation.
- V3 already has the backend command for debug material fill, but the V3 main construction UI action interface does not expose it.
- V3 currently draws construction labels directly from the read model; V2 resolves material and status text through a construction text resolver.
- The selected-module panel must use dynamic construction card height; otherwise the restored material summary line can overlap the first module row.

## Decision Log

- Keep this as a V3-local UI parity pass instead of restoring V2 classes; V2 remains a comparison source only.
- Do not add new runtime state or construction commands; use the existing `DebugFillAssemblyConstructionMaterialsCommand`.
- Preserve V3 shell/frame/button drawing primitives while restoring V2 information layout, so the fix stays local to the V3 UI surface.

## Outcome / Handoff

- Current state: Implemented. V3 segment/module candidate cards now use the V2 selection-dialog height, icon sizing, spacing, empty-card height, and frameless icon presentation. The V3 selected-module construction card now separates material-fill progress from construction-work progress, uses dynamic material text height, and exposes Dev Fill plus Dev Complete through the V3 action interface.
- Verification: `git diff --check -- Source\UI\ShuttleControl\Pages\Main\Dialog_ShuttleMainSegmentInstallV3.cs Source\UI\ShuttleControl\Pages\Main\Dialog_ShuttleMainModuleSelectionV3.cs Source\UI\ShuttleControl\Pages\Main\V3MainConstructionPanel.cs Source\UI\ShuttleControl\Pages\Main\V3MainSelectedModulePanel.cs Source\UI\Common\Actions\Main\IShuttleMainAssemblyConstructionUIActions.cs Source\UI\ShuttleControl\Actions\Main\ShuttleMainAssemblyConstructionUIActions.cs plans\UI_V3_MAIN_CONSTRUCTION_CARD_PARITY_EXECPLAN.md` passed with LF/CRLF warnings only. `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Next step: Manual in-game check by opening a segment install menu, module install/replace menu, and an active assembly construction order in V3.
