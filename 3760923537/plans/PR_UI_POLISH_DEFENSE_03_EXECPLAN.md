# PR-UI-POLISH-DEFENSE-03: Defense Visual Hierarchy Pass

## Purpose / Big Picture

Reduce the visual noise visible in the Defense page after the previous four-panel polish. The page currently has too many equally bright borders, filled buttons, outlined chips, and overlay tags competing with the ship and selected weapon state. This pass makes the Defense content panels quieter and more intentional while preserving behavior.

## Scope

- Lighten Defense panel title/body chrome.
- Further reduce weapon list, center overlay tag, action button, and status chip visual weight.
- Make shield slider rows cleaner by drawing endpoint labels as small secondary text instead of relying on loud built-in slider labels.
- Keep changes under `Source/UI/ShuttleControl/Pages/Defense/`.

## Non-Goals

- Do not change the global top header or metrics strip.
- Do not change bottom system message behavior.
- Do not change commands, action routing, read models, runtime behavior, save/load, targeting, ammo/reload, shield charging, or fire-control semantics.
- Do not add localization keys or change user-visible text.
- Do not add large abstractions or new source files.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/PR_UI_POLISH_DEFENSE_02_EXECPLAN.md`
- User request: "照着你的建议改一下看看"

## Architecture Constraints

- UI remains read-model driven and command/action-only for writes.
- No state-layer changes: no AssemblyState, ShuttleProfile, RuntimeState, save/load, or runtime bucket edits.
- No profile dirty calls from UI.
- Preserve all existing click targets and command methods.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Defense/V3DefensePanelDrawer.cs`: lighter panel chrome and action buttons.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseSystemPanel.cs`: quieter weapon list rows and center overlay tags.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseShieldPanel.cs`: cleaner slider labels and reduced card/chip weight.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseActionPanel.cs`: quieter selected weapon blocks and footer/buttons.
- `plans/PR_UI_POLISH_DEFENSE_03_EXECPLAN.md`: living plan and handoff.

## Migration / Save-Load Risk

No save/load risk. This task changes only drawing/layout code in Defense UI files.

## Implementation Plan / Milestones

### Milestone 1: Reduce Shared Defense Chrome

- Action: Replace heavy panel chrome for Defense panels with lighter local title/body framing and reduce shared button fill/border.
- Verification: Build compiles; titles remain readable.

### Milestone 2: Reduce Content Noise

- Action: Make left list rows, center overlay tags, shield cards, and selected weapon blocks less saturated and less border-heavy.
- Verification: Existing click behavior remains on the same row/tag/button rects.

### Milestone 3: Clean Shield Slider Rows

- Action: Stop using built-in slider endpoint labels; draw small aligned endpoint labels below the slider.
- Verification: Slider value writes remain unchanged.

### Milestone 4: Validate

- Action: Run build, diff check, and UI guard searches.
- Verification: 0 build warnings/errors; guard searches return 0 hits.

## Verification Commands

```powershell
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
```

```powershell
git diff --check
```

```powershell
rg -n "UI\.V3|namespace .*UI\.V3|using .*UI\.V3" Source
```

```powershell
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
```

```powershell
rg -n "ProfileDirtyReason|MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Manual smoke to record if run:

- Defense page opens.
- Four content panels render with lighter visual weight.
- Center weapon tags remain readable and clickable.
- Shield slider still previews/applies/resets correctly.
- Selected weapon buttons still invoke the same actions.

## Progress

- [x] 2026-06-06: Created ExecPlan before another multi-file Defense UI polish pass.
- [x] 2026-06-06: Applied shared Defense chrome/button reduction.
- [x] 2026-06-06: Applied panel-specific visual hierarchy changes.
- [x] 2026-06-06: Ran validation.
- [x] 2026-06-06: Recorded outcome.

## Surprises & Discoveries

- RimWorld's built-in slider endpoint labels were a major source of visual loudness in the shield panel, so this pass draws smaller endpoint labels manually while preserving the same slider value handling.

## Decision Log

- 2026-06-06: Keep global header untouched for this pass even though it is visually loud; the request is best served by first reducing content-panel noise without changing broader shell chrome.
- 2026-06-06: Replace Defense panel chrome locally through `V3DefensePanelDrawer` instead of changing shared `ShuttleUIPanelChrome`, avoiding unrelated page churn.
- 2026-06-06: Keep center weapon tags as clickable rects but reduce them to single-line pin-style HUD tags to make the ship visual dominant.

## Outcome / Handoff

- Current state: Implemented the Defense visual hierarchy pass. Defense panel chrome is lighter, action buttons have lower fill/border intensity, center overlay tags are smaller single-line HUD pins, left weapon cards are quieter, shield slider labels are smaller/manual, and right-side status/metadata blocks use lower-opacity frames.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors. `git diff --check` passed with only existing LF/CRLF warnings. The `UI.V3`, `UI.V2`, and UI `MarkProfileDirty` guard searches returned 0 hits.
- Remaining risk: Manual RimWorld smoke was not run in this environment.
- Next step: Check the page in game. If the top global header still overpowers the page, treat that as a separate shell/header polish PR.
