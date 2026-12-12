# Crew Page Member Card Polish

## Purpose / Big Picture

Improve the V2 Crew Page member cards so human crew entries read as compact personnel cards: stable compartment assignment, current activity, folded status chips, and an on-page detail panel. The change stays inside Crew Page presentation and uses existing command routes for ejection.

Follow-up repair pass: keep this work scoped to UI and read-only status display fixes. Add an explicit way to leave Crew Details, remove card FloatMenu behavior, localize visible Crew detail strings, surface health hediffs such as heatstroke, and repair Medical Bay layout regressions without broad middle-layer refactoring.

## Scope

- Rework Crew Page member card presentation for clearer human card hierarchy.
- Add selected-member view state and a right-side Crew Details panel.
- Replace the always-visible red remove button with an existing expand/more icon action button.
- Fold crew status chips to two visible chips plus a `+N` tooltip.
- Add a disabled placeholder for compartment reassignment.
- Add a close/return action to the Crew Details title row.
- Move card menu actions into the Crew Details action section.
- Add a small read-only health issue collector so Crew cards/details can surface hediff status.
- Repair Medical Bay panel sizing where the Crew card polish affected visible treatment/status controls.

## Non-Goals

- Do not implement real compartment reassignment.
- Do not add a cabin overview.
- Do not change holder, cargo, launch, rollback, recovery, or runtime mutation logic.
- Do not restructure the whole Crew Page or move data ownership across UI/read-model boundaries.
- Do not add new texture assets.
- Do not implement a broad Crew/Medical shared middleware in this pass.
- Do not turn any Crew or Medical drawer into a large all-purpose UI class.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User request for Crew Page member card/detail polish in this session.

## Architecture Constraints

- UI reads existing read models/snapshots and writes only through existing command/action routers.
- Crew detail selection is transient `ShuttleControlV2ViewState`; no save/load state.
- Ejection keeps using `ShuttleControlV2CrewMedicalActionRouter`.
- No holder/cargo/launch transaction behavior changes.

## Touched Files

- `Source/UI/V2/ShuttleControlCrewPage.cs`: route selection, detail panel, and action menu.
- `Source/UI/V2/CrewPage/ShuttleCrewRosterListDrawer.cs`: member card layout, folded chips, action icon.
- `Source/UI/V2/CrewPage/ShuttleCrewPageDataBuilder.cs`: derive display fields and issue chips from existing read data.
- `Source/UI/V2/CrewPage/ShuttleCrewMemberDetailDrawer.cs`: new right-side selected member detail panel.
- `Source/UI/V2/CrewPage/ShuttleCrewVisuals.cs`: new small visual/priority helpers.
- `Source/UI/V2/CrewPage/ShuttleCrewActionPanelDrawer.cs`: draw existing expand icon button for card actions.
- `Source/UI/V2/CrewPage/ShuttleCrewHealthIssueBuilder.cs`: small read-only health issue collector.
- `Source/UI/V2/MedicalPage/ShuttleControlMedicalPage.cs`: preserve right-side treatment/status panel sizing.
- `Source/UI/V2/MedicalPage/ShuttleMedicalBayStatusPanel.cs`: keep dangerous footer actions visible.
- `Source/UI/V2/MedicalPage/ShuttleMedicalPatientCardReadModelBuilder.cs`: preserve direct hediff details such as heatstroke.
- `Source/UI/V2/ShuttleControlV2ViewState.cs`: transient selected crew/detail scroll fields.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new `.cs` files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: Crew UI localization keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Crew UI localization keys.

## Migration / Save-Load Risk

No save/load risk. The task adds only transient UI state and presentation-only helper models; no Scribe labels, Def names, runtime buckets, holder records, or migration behavior change.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add view state fields and read-model presentation fields for compartment, identity, current activity, risk, and issue chips.
- Verification: Source compiles.

### Milestone 2

- Action: Rework roster cards and action button/menu interaction while preserving ejection command routing.
- Verification: Cards render with selection highlight and folded chips.

### Milestone 3

- Action: Add right-side member detail panel and disabled reassignment placeholder.
- Verification: Selected member details render with safe fallbacks.

### Repair Milestone 1

- Action: Add detail close behavior and replace card FloatMenu with direct detail selection.
- Verification: Selected member can return to default right-side panels.

### Repair Milestone 2

- Action: Localize Crew detail/action/empty/status text and add read-only hediff status collection.
- Verification: Heatstroke appears as a Crew status issue without hardcoded Chinese.

### Repair Milestone 3

- Action: Repair Medical Bay right-side layout and preserve patient hediff details.
- Verification: Treatment buttons and bottom dangerous actions are visible and not clipped.

## Verification Commands

```powershell
git diff --check -- Source/UI/V2/ShuttleControlCrewPage.cs Source/UI/V2/CrewPage/ShuttleCrewRosterListDrawer.cs Source/UI/V2/CrewPage/ShuttleCrewPageDataBuilder.cs Source/UI/V2/CrewPage/ShuttleCrewMemberDetailDrawer.cs Source/UI/V2/CrewPage/ShuttleCrewVisuals.cs Source/UI/V2/CrewPage/ShuttleCrewActionPanelDrawer.cs Source/UI/V2/ShuttleControlV2ViewState.cs Source/CMC_Shuttle_Extension.csproj plans/CREW_PAGE_MEMBER_CARD_POLISH_EXECPLAN.md
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Existing Crew Page drawer and data builder identified.
- [x] Member card read-model/display fields added.
- [x] Roster card layout and action menu updated.
- [x] Detail panel added.
- [x] Verification run.
- [x] Detail close/return behavior repaired.
- [x] Card FloatMenu behavior removed.
- [x] Crew visible strings localized.
- [x] Health hediff status collection repaired.
- [x] Medical Bay layout regression repaired.
- [x] Repair verification run.

## Surprises & Discoveries

- The current Crew Page already has separate header, roster, action, and data-builder classes, so this can stay local to Crew Page presentation.
- The page already had a right-side habitat operations/animal/entity stack. The detail panel now uses that right column only while a member is selected; otherwise the existing right-side panels remain in place.
- Follow-up issue: health status display can miss visible hediffs when the Crew card only consumes high-level medical flags.
- Medical Bay patient detail already consumes medical hediff read models, but a direct pawn-health fallback keeps conditions like heatstroke visible if they are not in the capped read-model list.

## Decision Log

- Keep the existing right column behavior when no member is selected; use the same right column for details after selection so the global Crew Page layout remains familiar.
- Reuse `ShuttleControlActionIconAssets.Expand` for the card action button instead of adding any new icon resource.
- Keep ejection on the existing `ShuttleControlV2CrewMedicalActionRouter`; the new menu/detail buttons only call the existing removal path.
- Keep this repair to UI/read-only status display. A future shared status read model can be designed later, but this pass uses a small health issue builder only.
- Keep Crew actions in the detail drawer footer and keep Medical Bay dangerous all-patient ejection in a fixed status-panel footer.

## Outcome / Handoff

- Current state: Crew cards now show risk bar, compartment pill, activity line, folded issue chips, more-action icon, and selection highlight. The right column shows selected-member details with needs, issues, impact lines, and safe actions.
- Verification: `git diff --check -- ...` passed with line-ending warnings only. `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Next step: In-game visual pass for text fit in Chinese at common Crew Page window sizes.
- Repair pass state: implemented.
- Repair pass changes: Crew Details now has a `Return`/`返回` close button that clears only transient selected-crew state; card action icons select the member directly and no longer open a FloatMenu; detail actions are localized and live in the detail footer; a small `ShuttleCrewHealthIssueBuilder` surfaces pawn hediffs such as heatstroke; Medical Bay right-side action/status panels reserve visible space for treatment controls and the dangerous all-patient ejection footer.
- Repair pass verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed with line-ending warnings only. `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
