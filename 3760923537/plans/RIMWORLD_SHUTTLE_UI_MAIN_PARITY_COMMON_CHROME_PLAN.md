# RimWorld Shuttle UI Main Parity And Common Chrome Plan

## Purpose / Big Picture

Restore V3 Main page visual and interaction parity with the old shuttle control Main UI while making shared chrome reusable across all pages. Header chrome and issue/message chrome are public UI surfaces, not Main-only implementation details. This plan keeps V3 as the only active UI and mines V2-era code only as a visual/behavior reference.

## Scope

- Define a staged Main parity checklist from old Main regions to current V3/Common owners.
- Stabilize shared header chrome ownership for logo, five compact status cards, four command buttons, and summary/flight ribbon.
- Add shared issue/message chrome specs and drawers so Main, Cargo, Crew, Medical, Defense, Processing, and future pages can consume a consistent issue surface.
- Wire Main to shared issue chrome only after the Common contract is in place.
- Restore Main visual parity in later milestones through V3/Common-owned code only.

## Non-Goals

- Do not restore `Source/UI/V2`, V2 fallback, `LegacyBridge`, compatibility bridge, V2 adapters, V2 routers, or V2 dialog paths.
- Do not add all-page renderers, page managers, chrome managers, header managers, style migration managers, or model hubs.
- Do not let Common reference `UI.V3` or page-specific models.
- Do not change runtime systems, save/load, cargo backend, holder transfer, launch transfer, command handlers, gameplay logic, routing, or module provider contracts.
- Do not make Main the source template for page chrome. Main adapts data to Common specs; Common owns shared chrome drawing.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/RIMWORLD_SHUTTLE_UI_V3_DE_V2_ARCHITECTURE_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

## Architecture Constraints

- UI reads through read models and writes through commands/actions only.
- Common chrome accepts neutral specs, colors, labels, icons, tooltips, progress values, and callbacks only.
- Common chrome must not inspect `ShuttlePageDrawContext`, V3 page models, runtime services, cargo internals, holder state, launch state, or save/load data.
- Page-specific spec builders may translate current page read models into neutral specs.
- Main parity work must not revive V2 ownership. Old V2 source is reference material only.

## Touched Files

- `plans/RIMWORLD_SHUTTLE_UI_MAIN_PARITY_COMMON_CHROME_PLAN.md`: active ExecPlan and parity checklist.
- `Source/UI/Common/Chrome/ShuttleIssueSeverity.cs`: neutral severity enum for page issue chrome.
- `Source/UI/Common/Chrome/ShuttleIssueRowSpec.cs`: neutral issue/message row spec.
- `Source/UI/Common/Chrome/ShuttleIssuePanelSpec.cs`: neutral issue panel spec.
- `Source/UI/Common/Chrome/ShuttleIssueChromeDrawer.cs`: shared issue panel and row drawer.
- `Source/UI/Common/Chrome/ShuttleHeaderProgressSpec.cs`: neutral header ribbon progress spec.
- `Source/UI/Common/Chrome/ShuttleHeaderRibbonSpec.cs`: neutral header ribbon container spec.
- `Source/UI/Common/Chrome/ShuttleHeaderMetricSpec.cs`: adds optional compact label for old flight metric density.
- `Source/UI/Common/Chrome/ShuttleSummaryRibbonDrawer.cs`: draws metric-only ribbons and progress-plus-metrics ribbons.
- `Source/UI/Common/Chrome/ShuttleControlHeaderDrawer.cs`: accepts the full header ribbon spec while retaining metric-only overloads.
- `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs`: passes Main header ribbon specs to Common header chrome.
- `Source/UI/V3/Pages/Main/V3MainHeaderSpecBuilder.cs`: adapts Main read-model flight data into Common ribbon specs.
- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`: later Main adapter from current Main read models to issue specs.
- `Source/UI/V3/Pages/Main/V3MainCardActionRailDrawer.cs`: V3-owned old-Main-style card action rail, icon menu, status indicator, and menu geometry.
- `Source/UI/V3/Pages/Main/V3MainAssemblyFocusFeedback.cs`: narrow focus flash helper for Main segment/module actions.
- `Source/UI/V3/Pages/Main/V3MainPageState.cs`: stores the open Main card action menu key and transient focus ids/ticks.
- `Source/UI/V3/Pages/Main/V3MainFrameDrawer.cs`: exposes a small focus border helper.
- `Source/UI/V3/Pages/Main/V3MainModuleAreaPanel.cs`: clears expired Main action focus feedback during body draw.
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`: uses the V3 action rail for segment install/enable/remove actions.
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`: uses the V3 action rail for module install/manage/enable/remove actions.
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`: layers the existing V3 paint preview behind the Main segment node graph.
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`: restores denser selected-module details with read-only slot/type/requirement/def chips.
- `Source/UI/V3/Pages/Main/V3MainConstructionPanel.cs`: restores denser active construction order details with material state, work count, and cost summary.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: adds a short crew label for dense header metric cells.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: adds a short crew label for dense header metric cells.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new `.cs` files.

## Migration / Save-Load Risk

No save/load risk. This task adds UI drawing specs/drawers and optional page adaptation only. It does not add Scribe labels, persisted fields, Def names, XML keys, holder records, runtime state buckets, world object payload data, launch handoff data, or migration behavior.

## Implementation Plan / Milestones

### Milestone 0: Parity Map And Guardrails

- Action: Record old Main region mapping and Common chrome ownership rules in this plan.
- Verification: Plan states what is shared Common chrome versus Main-specific adaptation.

### Milestone 1: Common Issues Chrome Skeleton

- Target files: `Source/UI/Common/Chrome/ShuttleIssueSeverity.cs`, `ShuttleIssueRowSpec.cs`, `ShuttleIssuePanelSpec.cs`, `ShuttleIssueChromeDrawer.cs`, `Source/CMC_Shuttle_Extension.csproj`.
- Intended behavior: Add shared neutral issue/message panel drawing with title, empty state, scrollable rows, severity rail/badge, row text, and tooltip support.
- Prohibited changes: No page models, V3 namespaces, command routing, issue computation, launch diagnostics building, or message ownership in Common.
- Verification: Release build and grep checks.

### Milestone 2: Main Uses Common Issues Chrome

- Target files: `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`.
- Intended behavior: Translate current Main issues, system messages, and blocking checklist rows into neutral Common issue specs while keeping current simplified information content.
- Prohibited changes: Do not restore full V2 message host yet; do not change launch/cargo/runtime behavior.
- Verification: Build and static boundary greps.

### Milestone 3: Header Common Contract Completion

- Target files: `Source/UI/Common/Chrome/*`, `Source/UI/V3/Pages/Main/V3MainHeaderSpecBuilder.cs`.
- Intended behavior: Add enough neutral spec shape for the old flight/status ribbon so page adapters can provide page-specific summary or flight rows consistently.
- Prohibited changes: Do not make Main own shared header visuals; do not add all-page managers.
- Verification: Build and Common neutrality grep.

### Milestone 4: Main Body Parity Pass

- Target files: narrow V3 Main helpers only.
- Intended behavior: Restore old Main segment card action rail, action menu, visualization paint preview, selected module panel density, construction card details, external runtime badge, focus feedback, and right-panel product decision.
- Prohibited changes: No V2 fallback, no runtime/save/cargo/holder/launch changes.
- Verification: Build, static greps, and manual RimWorld screenshot smoke.

### Milestone 5: Bottom Info Product Decision

- Action: Decide whether to migrate old full message/diagnostics host into Common specs or accept the current simplified Main issue list.
- Verification: Decision recorded before implementation.

## Main Parity Map

| Old V2 Main region | Current V3/Common owner | Parity status | Planned treatment |
|---|---|---|---|
| Integrated header logo/title/status/actions | `Source/UI/Common/Chrome/*` plus Main spec builder | Partially restored | Keep Common-owned; complete flight/status ribbon contract. |
| Five compact status HUD cards | `ShuttleHeaderStatusCardDrawer` | Mostly restored | Keep shared across pages via neutral status specs. |
| Four header command tiles | `ShuttleUIHeaderCommandButtonDrawer` | Mostly restored | Keep shared; page adapters provide actions. |
| Flight status ribbon | `ShuttleSummaryRibbonDrawer` | Content differs | Add neutral ribbon/flight spec before Main-specific data. |
| Segment list panel | `Source/UI/V3/Pages/Main/*Segment*` | Partially restored | Restore action rail/menu, status indicator, focus feedback in V3-owned helpers. |
| Visualization panel | `V3MainVisualizationPanel` | Missing old shuttle preview | Use V3 paint preview service and Common/V3 drawing only. |
| Right top panel | `V3MainModuleGridPanel` | Product-level difference | Decide AI decoration versus V3 functional module grid. |
| Selected segment modules panel | `V3MainSelectedModulePanel`, `V3MainConstructionPanel` | Structure differs | Restore selected header, dynamic construction card, row density, action rail. |
| Bottom issues/messages | `V3MainIssuePanel` | Simplified | Add Common issue chrome first; full diagnostics host is a later decision. |

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|ActionRouter|Open.*V2|ToLegacyV2Page" Source/UI/Common Source/UI/V3 Source/Core -g "*.cs"
```

```powershell
rg -n "Manager|Unified|Mega|AllPages|HeaderManager|ChromeManager|StyleMigrationManager" Source/UI/Common/Chrome Source/UI/V3/Pages/Main -g "*.cs"
```

```powershell
rg -n "UI\.V3" Source/UI/Common -g "*.cs"
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Created Main parity and Common chrome ExecPlan.
- [x] Added Common issue chrome skeleton.
- [x] Wired Main issue panel to Common issue chrome.
- [x] Completed first header flight/status ribbon contract.
- [x] Ran static checks and Release build for the header ribbon pass.
- [x] Completed first Main body action rail and focus feedback pass.
- [x] Completed header text tightening pass for fitted title and measured ribbon label selection.
- [x] Completed Main visualization paint preview pass.
- [x] Ran static checks and Release build for the header text and visualization preview pass.
- [x] Completed selected module detail and construction order density pass.
- [x] Ran static checks and Release build for the selected module detail and construction density pass.
- [ ] Completed Main body parity pass.
- [ ] Recorded bottom info product decision.
- [x] Ran first-pass static checks and Release build for Common issue chrome.

## Surprises & Discoveries

- Current V3 Main right-top panel is a functional global module list, while the old V2 shell treated that area as an AI/brand decoration panel.
- Current V3 Main issue panel is a simplified issue/message/checklist list, while the old V2 bottom panel delegated to a richer shared message/diagnostics host.
- Main issue panel can now be a thin adapter because Common issue chrome owns the title, empty state, scroll rows, severity rail, badge, message text, and tooltip drawing.
- The existing header work has shared logo, five compact status cards, and four command tile chrome in Common. The remaining header gap is the old V2 flight/status ribbon content and spec shape.
- Header ribbon now has a neutral progress-plus-metrics spec. Main supplies old V2 flight row content through `V3MainHeaderSpecBuilder`; Common still owns the drawing and does not inspect Main models.
- Old V2 Main used a compact icon-only card action rail instead of stacked text buttons for normal install/manage/toggle/remove actions. V3 now restores that behavior with a V3-owned drawer while leaving removal-in-progress worker/cancel buttons as text actions.
- Header title rendering still used a raw `GUI.Label`, so long localized titles could exceed the top-row title rect. It now uses the shared fitted single-line text helper.
- Header ribbon density depends on text measurement more than fixed pixel thresholds, especially with Chinese labels in six metric cells.
- Main already had a V3 paint preview provider through page services, so the visualization panel could restore a shuttle preview without referencing V2 code.
- Selected module read models already expose enough read-only slot/type/requirement/installed-def data for the old dense detail feel. No backend or command changes were needed.
- Construction read models already expose target/status/material/cost/work fields. The Main card can present them directly without touching assembly runtime state.

## Decision Log

- Treat Header and Issues chrome as shared Common contracts first. Main must consume those contracts through adapters instead of owning page chrome that other pages copy.
- Add small spec/drawer classes instead of managers or all-page renderers.
- Keep the first Main issue wiring content-equivalent to the current simplified V3 list. Restoring the richer V2 diagnostics/message host is deferred until the bottom info decision milestone.
- Model the old V2 flight/status ribbon as a generic header progress lane plus neutral metric chips. This lets other pages provide different metrics without forking header chrome.
- Keep Main card action rail ownership in V3 Main helpers. Do not promote it to Common chrome until another page has a real need for the exact same card action pattern.
- Keep header text fitting in Common chrome. Page adapters may provide shorter labels, but Common owns safe rendering.
- Use the existing V3 paint preview service for Main visualization parity. The preview is page-specific composition behind the segment node graph, not a new shared renderer.
- Keep selected-module and construction detail density in V3 Main drawers. These are page-local presentation details, not Common chrome.

## Outcome / Handoff

- Current state: Common issue chrome skeleton exists and Main issue panel consumes it through neutral specs. Header ribbon now supports a Common progress lane plus metric chips, and Main supplies the old flight/status row data. Header text fitting has been tightened for long localized titles and dense metric cells. Main segment/module cards use a V3-owned icon action rail with expand menu, status indicator, and transient focus feedback. Main visualization now layers the existing V3 shuttle paint preview behind the segment node graph. Selected-module and construction order cards now show denser read-only details.
- Verification: First issue-chrome pass passed `git diff --check` with line-ending warnings only, direct trailing-whitespace scan, V2/LegacyBridge forbidden grep, Common `UI.V3` grep, no-super-class grep, and Release build with 0 warnings and 0 errors. Header ribbon pass passed the same static boundary checks, no-super-class grep, and Release build with 0 warnings and 0 errors. Main action rail pass passed `git diff --check` with line-ending warnings only, direct trailing-whitespace scan, V2/LegacyBridge forbidden grep, Common `UI.V3` grep, no-super-class grep, and Release build with 0 warnings and 0 errors. Header text and visualization preview pass passed `git diff --check` with line-ending warnings only, direct trailing-whitespace scan, V2/LegacyBridge forbidden grep, Common `UI.V3` grep, no-super-class grep, and Release build with 0 warnings and 0 errors. Selected module detail and construction density pass passed `git diff --check` with line-ending warnings only, direct trailing-whitespace scan, V2/LegacyBridge forbidden grep, Common `UI.V3` grep, no-super-class grep, and Release build with 0 warnings and 0 errors.
- Next step: Continue Main body parity with right-top panel product decision and bottom info decision.
