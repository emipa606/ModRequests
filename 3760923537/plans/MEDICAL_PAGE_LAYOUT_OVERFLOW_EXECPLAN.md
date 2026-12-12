# Medical Page Layout Overflow ExecPlan

## 1. Purpose / Big Picture

Fix the Shuttle Control V2 Medical page overflow where the right-side treatment/status panels and header medical summary can be clipped outside the visible control window. The outcome is a responsive Medical page that keeps all drawn rects inside the page viewport and uses vertical scrolling when the available width is too small for the original three-column layout.

## 2. Scope

- Add responsive Medical page body layouts for wide, medium, and narrow widths.
- Clamp and clip tutorial target registration to actual visible panel rects.
- Allow the treatment action drawer to map button tutorial targets when it is drawn inside an outer scroll view.
- Add compact/two-row behavior for the Medical header summary strip.

## 3. Non-Goals

- Do not change dirty flags, ViewRevision, read model cache invalidation, command routing, controller behavior, runtime systems, save/load, or Def/XML balance.
- Do not create a global UI manager.
- Do not add hardcoded user-facing text.

## 4. Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- User request for Medical page layout-only overflow repair.

## 5. Architecture Constraints

- UI continues to read through existing read models and write through existing routers/commands.
- No `ShuttleController`, `AssemblyState`, `RuntimeState`, command, or read-model cache boundary changes.
- Layout state remains local to the Medical page UI only.

## 6. Touched Files

- `Source/UI/V2/ShuttleControlMedicalPage.cs`: responsive body layouts and visible tutorial target clipping.
- `Source/UI/V2/MedicalPage/ShuttleMedicalPageHeaderDrawer.cs`: summary strip compact/two-row fallback.
- `Source/UI/V2/MedicalPage/ShuttleMedicalPatientDetailDrawer.cs`: patient detail card status badge and medicine advice placement.
- `Source/UI/V2/MedicalPage/ShuttleMedicalTreatmentActionPanel.cs`: optional tutorial target rect mapper for scroll-contained action buttons.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: localized urgent medicine advice wording.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: matching English urgent medicine advice wording.

## 7. Migration / Save-Load Risk

No save/load risk. The task changes only transient UI layout and tutorial target registration; it does not alter Scribe labels, persisted fields, Def names, runtime buckets, holder records, launch payloads, or migration behavior.

## 8. Implementation Plan / Milestones

1. Replace the fixed Medical three-column body with wide, medium, and narrow layout paths. Wide preserves three columns; medium keeps patient list and overview side-by-side and moves action/status below; narrow stacks all sections vertically. Medium/narrow use an outer vertical scroll view when content exceeds the viewport.
2. Clamp all generated child rects to non-negative sizes and register tutorial targets only after clipping them to the actual visible viewport.
3. Add an optional tutorial target mapper to the treatment action panel so button-specific targets do not register stale local scroll coordinates.
4. Add a compact/two-row Medical summary layout when the header strip cannot fit all metrics in one row.

## 9. Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Progress

- Created plan and confirmed the issue is the fixed Medical body layout plus single-row summary strip.
- Replaced the fixed Medical body with wide, medium, and narrow layout paths.
- Added clipped tutorial target registration for visible Medical panels and mapped treatment/surgery button targets when drawn inside the outer scroll view.
- Added Medical summary two-row compact fallback when one row would overflow.
- Moved the selected-patient triage badge to the upper-right of the detail card and placed the medicine advice below it.
- Updated the medicine-required-soon translation key so Simplified Chinese displays "急需药物" instead of the longer old wording.

## Verification

- `git diff --check` passed. Git reported only existing line-ending normalization warnings for edited files.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Re-ran both commands after the patient-detail badge/medicine label adjustment; both still passed, with only line-ending normalization warnings from Git.

## Decision Log

- Keep the fix inside Medical UI drawers; do not touch dirty flags, read models, commands, controller, runtime, or XML.
- Keep the message panel fixed at the bottom in medium/narrow layouts so existing info-panel internal tutorial targets remain in normal window coordinates.

## Outcome

- Medical page now preserves the original three-column layout only when the body is wide/tall enough. Medium width uses two top columns with action/status panels below inside a vertical scroll area, and narrow width stacks all Medical content vertically inside that scroll area. Header medical summary metrics switch to two rows before they can draw outside the strip.
