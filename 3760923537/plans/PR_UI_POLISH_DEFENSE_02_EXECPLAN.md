# PR-UI-POLISH-DEFENSE-02: Defense Four-Panel Visual Polish And Space Rebalance

## Purpose / Big Picture

Polish the Defense page's four main content panels so the page reads as one coherent, space-efficient dashboard. The task is visual/layout-only: improve hierarchy, spacing rhythm, panel density, and card language while preserving all Defense behavior, read models, commands, runtime systems, and save/load paths.

## Scope

- Polish the left weapon brief panel.
- Polish the center defense overview panel.
- Polish the right-top shield control panel.
- Polish the right-bottom selected weapon control panel.
- Keep all work under `Source/UI/ShuttleControl/Pages/Defense/`.
- Reuse existing style helpers, fitted-label helpers, and action methods.

## Non-Goals

- Do not change the global top header or top metrics strip.
- Do not change bottom system message behavior.
- Do not change page architecture, model construction, read model shape, runtime behavior, save/load, commands, targeting, ammo/reload logic, shield charging logic, or fire-control semantics.
- Do not change localization keys or user-visible text except by reusing existing keys/helpers.
- Do not reintroduce V2, LegacyBridge, compatibility, or fallback architecture.
- Do not add large abstractions, service locators, or new compile-included source files.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- User request: `PR-UI-POLISH-DEFENSE-02`
- Previous local work: `PR-UI-POLISH-DEFENSE-01A` and `01A2` in `V3DefenseSystemPanel.cs`

## Architecture Constraints

- UI reads through existing read models and writes only through existing command/action services.
- No direct mutation of assembly/runtime state, cargo backend internals, holder internals, or external runtime internals.
- No profile dirty triggers or profile rebuild logic in UI.
- No save/load labels, persisted fields, runtime state buckets, or migration behavior changes.
- Preserve existing click targets and action semantics for weapon selection, weapon commands, shield controls, ammo/reload, targeting, and fire control.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseSystemPanel.cs`: left weapon list card polish and center overview spacing/tag/armor polish.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefensePanelDrawer.cs`: quieter shared Defense action button visual language.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseShieldPanel.cs`: right-top shield control layout/spacing polish.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseActionPanel.cs`: right-bottom selected weapon hierarchy/action layout polish.
- `plans/PR_UI_POLISH_DEFENSE_02_EXECPLAN.md`: living plan and handoff.

## Migration / Save-Load Risk

No save/load risk. This task changes only local Defense UI drawing/layout code and does not touch Scribe labels, persisted fields, Def names, XML keys, holder records, runtime buckets, world objects, skyfaller payloads, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1: Inspect Current Four-Panel Layout

- Action: Read `V3DefenseSystemPanel.cs`, `V3DefenseShieldPanel.cs`, `V3DefenseActionPanel.cs`, and relevant existing style helpers.
- Verification: Confirm changes can stay in Defense page drawers and do not require model/API changes.

### Milestone 2: Left And Center Panel Polish

- Action: Tighten weapon list card layout; preserve scroll/selection. Refine center overview spacing, tag contrast, connector and armor strip integration only as visual updates.
- Verification: Build compiles; click logic remains `Widgets.ButtonInvisible` on the same visual card/tag regions.

### Milestone 3: Right Panel Polish

- Action: Rebalance shield control and selected weapon panels with clearer summary/metadata/action/footer hierarchy while preserving action calls.
- Verification: Existing action methods remain the only command paths.

### Milestone 4: Validation And Handoff

- Action: Run requested validation commands and update this plan.
- Verification: Build passes with 0 warnings/0 errors; guard searches return 0 hits; `git diff --check` passes aside from known LF/CRLF warnings.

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

Manual smoke to record if run in RimWorld:

- Defense page opens.
- Four main panels render and remain visually balanced.
- Center weapon tags remain aligned and clickable.
- Selected weapon tag/list card remain clear.
- Shield slider/buttons behave unchanged.
- Selected weapon action buttons behave unchanged.
- Left weapon list and bottom message panel behavior remain unchanged.

## Progress

- [x] 2026-06-06: Created ExecPlan before multi-panel visual polish.
- [x] 2026-06-06: Inspected current panel implementations and confirmed no read-model/action/API changes were needed.
- [x] 2026-06-06: Applied scoped visual/layout polish to the four Defense panels.
- [x] 2026-06-06: Ran requested validation.
- [x] 2026-06-06: Recorded outcome.

## Surprises & Discoveries

- The right-top shield panel could use the existing page height more intentionally by sizing the control card to the remaining panel body instead of fixed heights.
- The selected-weapon footer looked cleaner when anchored near the bottom of its scroll view when space is available.

## Decision Log

- 2026-06-06: Keep work local to existing Defense drawers; no shared UI abstraction unless a tiny helper already fits inside an existing drawer.
- 2026-06-06: Reused existing Defense read-model fields and command/action methods; no presentational model changes were necessary.
- 2026-06-06: Tuned the existing Defense button drawer rather than introducing a new action-button component, keeping the PR visual-only and scoped.

## Outcome / Handoff

- Current state: Implemented PR-UI-POLISH-DEFENSE-02. The left weapon list is tighter, the center overview keeps the 01A/01A2 polish while using space more intentionally, the shield control panel has a compact summary plus remaining-height control card, and the selected weapon panel now has a clearer summary/metadata/action/footer hierarchy.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors. `git diff --check` passed with only existing LF/CRLF warnings. The `UI.V3`, `UI.V2`, and UI `MarkProfileDirty` guard searches returned 0 hits.
- Remaining risk: Manual RimWorld smoke was not run in this environment.
- Next step: In-game smoke test the Defense page with no weapons, one/few weapons, many weapons, range-shield and surface-shield configurations.
