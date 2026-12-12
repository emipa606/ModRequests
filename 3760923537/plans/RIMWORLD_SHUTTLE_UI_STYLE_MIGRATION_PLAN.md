# RimWorld Shuttle UI Style Migration Plan

## Purpose / Big Picture

STYLE-01A extracts the old integrated shuttle header/chrome silhouette into V3-safe Common UI primitives. The outcome is a small reusable baseline for a 176px old-style header and summary ribbon without restoring V2 architecture or wiring every V3 page yet.

## Current Guardrail Cross-Reference

This plan is a historical STYLE-01A/01B/01C execution and handoff log. As of FOUNDATION-03, future page-by-page style migration PRs must inherit the current chrome/layout/style/boundary contract and playbook in `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`:

- `FOUNDATION-02: V3 Chrome / Layout Contract Freeze`
- `FOUNDATION-03: Page Style Migration Playbook / Guardrail`
- `FOUNDATION-04: V3 Display Text Utility Parity`

Do not use this older STYLE plan as permission to batch migrate pages, add page-specific visual systems, change commands/data/runtime behavior, introduce V2/LegacyBridge dependencies, or bypass the FOUNDATION-02/FOUNDATION-03/FOUNDATION-04 checklist.

## Scope

- Create `Source/UI/Common/Chrome/` with narrow model-free header layout, spec, and drawer classes.
- Preserve the old header baseline: integrated top row, compact status cards, command tiles, summary ribbon, and body content starting below the header.
- Update `Source/CMC_Shuttle_Extension.csproj` explicit compile includes for new `.cs` files.
- Do not globally replace V3 page headers in this PR.

## Non-Goals

- Do not add `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility bridge, fallback router, V2 state, V2 modal, or V2 action router dependencies.
- Do not touch runtime systems, save/load, cargo backend, holder transfer, launch transfer, command handlers, gameplay logic, or localization.
- Do not create a manager, all-page renderer, page model conversion hub, router, or action/runtime orchestrator.
- Do not make Common aware of Main, Cargo, Crew, Medical, Defense, Processing, page models, V3 action interfaces, command executors, or runtime services.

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
- `Docs/TECH_DEBT.md`
- `plans/UI_V3_VISUAL_PARITY_PLAN.md`
- User prompt `PROMPT STYLE-01A`

## Architecture Constraints

- Common Chrome may draw visual elements and calculate rectangles only.
- Common Chrome accepts neutral specs: text, colors, icons, tooltips, enabled flags, and optional callbacks.
- UI read-model adaptation remains page-owned and belongs to later PRs.
- No save/load, runtime, command, cargo, holder, launch, or bridge boundary is touched by this task.

## Touched Files

- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: active ExecPlan, STYLE-01A handoff record, and FOUNDATION-03 guardrail cross-reference.
- `Source/UI/Common/Chrome/ShuttleControlHeaderLayout.cs`: old-style integrated header constants and rect calculation.
- `Source/UI/Common/Chrome/ShuttleHeaderCommandSpec.cs`: neutral immutable command button spec.
- `Source/UI/Common/Chrome/ShuttleHeaderMetricSpec.cs`: neutral immutable summary metric spec.
- `Source/UI/Common/Chrome/ShuttleHeaderStatusSpec.cs`: neutral immutable compact status spec.
- `Source/UI/Common/Chrome/ShuttleSummaryRibbonDrawer.cs`: model-free summary ribbon and metric cell drawing.
- `Source/UI/Common/Chrome/ShuttleControlHeaderDrawer.cs`: model-free integrated header drawing using neutral specs.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for the new Common Chrome files.

## Migration / Save-Load Risk

No save/load risk. This task adds UI drawing primitives and compile includes only. It does not add persisted fields, Scribe labels, Def names, runtime state buckets, holder records, world object payload data, launch handoff data, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Record STYLE-01A scope, anti-super-class rule, old header baseline, and verification expectations in this ExecPlan.
- Verification: Plan contains Progress, Verification, Decision Log, and Outcome sections for handoff.

### Milestone 2

- Action: Add neutral Common Chrome specs and layout helpers under `Source/UI/Common/Chrome/`.
- Verification: Files contain no page model, V3 action interface, runtime service, V2 namespace, or V2 type dependency.

### Milestone 3

- Action: Add model-free header and summary ribbon drawers that use existing Common style/layout primitives.
- Verification: Drawer methods accept only neutral specs and callbacks; no page model conversion or routing is introduced.

### Milestone 4

- Action: Update the project file compile includes.
- Verification: Release build catches missing includes or compile errors.

### Milestone 5

- Action: Run validation commands and grep checks.
- Verification: Build passes; grep checks show no new V2 architecture dependencies or mega-class names from this PR.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|Compatibility|ActionRouter|Open.*V2|ToLegacyV2Page" Source/UI/Common Source/UI/V3 Source/Core -g "*.cs"
```

```powershell
rg -n "Manager|Unified|Mega|Main.*Cargo.*Crew.*Medical|Cargo.*Crew.*Medical" Source/UI/Common/Chrome -g "*.cs"
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Verification

- `git diff --check`: Passed. Git reported existing LF-to-CRLF normalization warnings only.
- Direct trailing-whitespace scan for `Source/UI/Common/Chrome` and this ExecPlan: Passed; no hits.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: Passed with 0 warnings and 0 errors.
- Broad forbidden-pattern grep over `Source/UI/Common`, `Source/UI/V3`, and `Source/Core`: only found two existing `Compatibility` word hits in `Source/UI/Common/Actions/Main/ShuttleMainInstallPolicy.cs` for `ShuttleSegmentInstallCompatibility`; no V2 namespace/type, LegacyBridge, ActionRouter, or V2-open hits from this PR.
- Narrow forbidden-pattern grep over `Source/UI/Common/Chrome`: Passed; no hits.
- No-mega-class grep over `Source/UI/Common/Chrome`: Passed; no `Manager`, `Unified`, `Mega`, or all-page renderer hits.
- Project include grep for `UI\V2`, `Source\UI\V2`, and `ShuttleControlV2` in `Source/CMC_Shuttle_Extension.csproj`: Passed; no hits.

## Old Header Baseline

- Target integrated header height: `176f`.
- Top row responsibilities: logo/title block on the left, compact status cards in the center, command icon tiles on the right.
- Summary ribbon responsibilities: second-row metric cells using neutral labels, values, tooltips, and accent colors.
- Body starts below the integrated header via `ShuttleControlHeaderLayout.GetBodyRect(Rect fullRect)`.

## New Common Chrome Files

- `ShuttleControlHeaderLayout`: owns constants and rect math; must not draw or know models/actions.
- `ShuttleHeaderCommandSpec`: owns command label, tooltip, icon, callback, and enabled flag only; must not route commands.
- `ShuttleHeaderMetricSpec`: owns summary metric label, value, tooltip, and accent color only; must not calculate metrics.
- `ShuttleHeaderStatusSpec`: owns compact status label, value, tooltip, and severity color only; must not inspect read models.
- `ShuttleSummaryRibbonDrawer`: draws the metric ribbon only; must not know pages or actions.
- `ShuttleControlHeaderDrawer`: draws the integrated header using neutral specs and calls `ShuttleSummaryRibbonDrawer`; must not adapt page models or own page routing.

## Anti-Super-Class Rule

- No manager class.
- No all-page renderer.
- No page model conversion hub.
- No router/action/runtime access.
- No class that owns layout, model adaptation, drawing, actions, and page routing at the same time.

## Progress

- [x] Read controlling architecture, review, baseline, invariant, and visual parity context.
- [x] Created STYLE-01A ExecPlan.
- [x] Added Common Chrome specs and layout helpers.
- [x] Added Common Chrome drawers.
- [x] Updated project compile includes.
- [x] Ran validation commands.

## Surprises & Discoveries

- The worktree already contains a broad V2 removal/rename and V3 visual parity effort. STYLE-01A must treat that as in-progress user work and add only the narrow Common Chrome baseline.
- `Source/UI/Common/ShuttleUIStyle.cs`, `ShuttleUILayout.cs`, and small Common visual drawers already contain several old-style color and primitive tokens from earlier parity prompts.

## Decision Log

- Use the old V2 files as visual references only, including `ShuttleControlV2Style.cs`, `ShuttleControlV2LayoutUtility.cs`, `ShuttleControlV2HeaderDrawer.cs`, `ShuttleControlMainPage.Header.cs`, `ShuttleCargoPageHeaderDrawer.cs`, `ShuttleMainHeaderPanelDrawer.cs`, `ShuttleControlV2MeterDrawer.cs`, and `ShuttleControlSummaryMetricRibbonDrawer.cs`.
- Create a dedicated `Common/Chrome` folder instead of wiring page-specific V3 headers now, because STYLE-01A is a skeleton/baseline stage.
- Keep metric and status value calculation outside Common; future page adapters will translate V3 read models into the neutral specs.
- Reuse existing neutral Common button, tooltip, style, and layout primitives where possible instead of creating a parallel chrome stack.

## Outcome / Handoff

- Current state: Common Chrome skeleton implemented.
- Verification: Release build and static checks passed as recorded above.
- Next recommended prompt: `PROMPT STYLE-01B` or `PROMPT STYLE-02` to wire the Common header into `ShuttlePageFrame`, `ShuttleGlobalCommandBar`, and/or page-specific V3 headers without touching runtime or page business logic.

## STYLE-01B: Main Header Old-Style Integration

### Purpose

Wire the STYLE-01A Common old-style header into the V3 Main page only. Main now uses the 176px integrated header silhouette while non-Main pages remain untouched.

### Files Changed

- `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs`: replaced the compact header drawing path with `ShuttleControlHeaderDrawer`.
- `Source/UI/V3/Pages/Main/V3MainPage.cs`: uses `ShuttleControlHeaderLayout.GetHeaderRect` and `GetBodyRect` so the body begins below the 176px header.
- `Source/CMC_Shuttle_Extension.csproj`: added the explicit compile include for the new Main adapter.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: records STYLE-01B scope, boundaries, verification, and handoff.

### Files Added

- `Source/UI/V3/Pages/Main/V3MainHeaderSpecBuilder.cs`: Main-local adapter from current V3 Main data/actions to neutral Common Chrome specs.

### Shell Chrome Touch Status

- `Source/UI/V3/Shell/ShuttlePageFrame.cs`: not touched. It already skips the separate global command bar for Main.
- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs`: not touched. Main consumes `context.GlobalChromeActions` directly through neutral `ShuttleHeaderCommandSpec` values.

### Main Data And Action Adaptation

- Status specs come from `V3MainPageModel.ControlModel`, `CargoSnapshot`, and `WeaponBayModel`.
- Summary metric specs come from the same Main model data plus existing external-module read models.
- Command specs come from `context.GlobalChromeActions` for load cargo, queued load, page switch, and launch.
- Icons come from the existing `context.Services.Icons` V3 icon service.
- The adapter does not draw, route pages, call command handlers, or access runtime services.

### Boundary Confirmations

- Common Chrome remains page-neutral. No `Source/UI/Common/Chrome/*` file references Main models, V3 page classes, page ids, command executors, runtime services, or page routing.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, V2 ActionRouter, V2 state, or V2 modal launcher dependency was introduced.
- No super class was added. There is no manager, unified renderer, all-page adapter, or cross-page conversion hub.
- Runtime, save/load, cargo backend, holder transfer, launch transfer, command handlers, gameplay logic, localization, and non-Main page behavior were not changed.

### Known Visual Gaps

- The status cards use neutral label/value specs and accent strips, not the old V2 meter-frame progress renderer.
- The summary ribbon is non-interactive because `ShuttleHeaderMetricSpec` intentionally has no action field; opening external runtime details remains available through existing Main module card paths.
- Pixel-perfect header spacing and text density still need screenshot-driven tuning.

### STYLE-01B Verification

- `git diff --check`: Passed. Git reported existing LF-to-CRLF normalization warnings only.
- Direct trailing-whitespace scan for STYLE-01B touched/new files plus Common Chrome and this plan: Passed; no hits.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: Passed with 0 warnings and 0 errors.
- Forbidden dependency grep over `Source/UI/Common`, `Source/UI/V3`, and `Source/Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, and `ToLegacyV2Page`: Passed; no hits.
- Broad no-super-class grep found only the existing `Find.TickManager` word inside `Source/UI/V3/Shell/ShuttlePageFrame.cs`; focused checks on STYLE-01B touched/new files and Common Chrome found no `Manager`, `Unified`, `Mega`, `AllPages`, `PageChromeManager`, `HeaderManager`, or `StyleMigrationManager` hits.
- Common Chrome page-neutral grep: Passed; no Main/page/runtime/action/router references in `Source/UI/Common/Chrome`.
- Main adapter page-domain grep: Passed; no Crew, Medical, Defense, Processing, PrisonCell, Settings, or page-type references. The adapter uses current Main model cargo snapshot/load-cargo action and external-module summary data only.
- Static visual smoke: Main uses `ShuttleControlHeaderLayout.GetHeaderRect` / `GetBodyRect`, header height is the Common 176px target, Main body is offset below the header, `CompactHeight = 124f` is removed, no separate Main global command bar is drawn by `ShuttlePageFrame`, and command specs reuse existing `context.GlobalChromeActions`.

### STYLE-01B Outcome / Handoff

- Current state: Main header integration implemented and validated.
- Next recommended PR: `STYLE-01C: Main Header Visual Polish` if screenshots show silhouette issues, otherwise `STYLE-02A: Cargo Header Old-Style Integration`.

## STYLE-01C: Header HUD Effects Recovery

### Purpose

Restore the old V2 compact header HUD effects inside the new Common/V3 path without bringing back V2 architecture, page super classes, runtime state ownership, or command routing.

### Files Changed

- `Source/UI/Common/Chrome/ShuttleHeaderStatusSpec.cs`: added neutral `Progress01` while preserving the existing constructor.
- `Source/UI/Common/Chrome/ShuttleControlHeaderDrawer.cs`: delegates status card chrome to the new Common status-card drawer.
- `Source/UI/Common/Chrome/ShuttleSummaryRibbonDrawer.cs`: added subtle cell border and accent tick polish with no layout change.
- `Source/UI/Common/ShuttleUIHeaderCommandButtonDrawer.cs`: restored pressed darkening and inner highlight chrome for header command tiles.
- `Source/UI/V3/Pages/Main/V3MainHeaderSpecBuilder.cs`: passes normalized Main status progress to neutral status specs while preserving current label/value text.
- `Source/CMC_Shuttle_Extension.csproj`: added explicit compile includes for the new Common Chrome drawers.

### Files Added

- `Source/UI/Common/Chrome/ShuttleHeaderStatusCardDrawer.cs`: Common-owned compact status card drawer that respects `ShuttleHeaderMeterStyle`.
- `Source/UI/Common/Chrome/ShuttleHudProgressFrameDrawer.cs`: Common-owned chamfered HUD progress frame primitive with repaint-only expensive drawing guard.

### Effects Restored

- Dark compact status card background: `new Color(0.060f, 0.078f, 0.105f, 0.94f)`.
- HUD frame contraction: `rect.ContractedBy(4f)`.
- Chamfer cut: `12f`.
- Track color: `new Color(0.10f, 0.22f, 0.28f, 0.42f)`.
- Progress thickness curve: `Mathf.Lerp(2.0f, 4.5f, progress01)`.
- Three progress glow/active layers:
  - `thickness + 4f`, alpha `0.05f + (0.07f * progress01)`.
  - `thickness + 2f`, alpha `0.10f + (0.12f * progress01)`.
  - `thickness`, alpha `0.72f + (0.20f * progress01)`.
- Repaint-only guard for expensive chamfer progress drawing: `Event.current == null || Event.current.type == EventType.Repaint`.
- Command tile hover/pressed/disabled chrome remains Common-owned; pressed tiles now darken and enabled tiles draw an inner highlight.
- Summary ribbon metric cells retain their compact layout and now have a subtle border plus accent tick.

### HeaderMeterStyle Status

- `NumericOnly`: draws dark status card text and border only; no meter visuals.
- `Linear`: draws dark status card text plus compact linear meter.
- `HudFrame`: draws the restored chamfered HUD progress frame.
- `Circular`: intentionally falls back to the restored HUD frame, matching the existing phase-1 circular fallback behavior.

### Boundary Confirmations

- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, V2 `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page` dependency was introduced.
- No manager, unified renderer, mega class, all-page renderer, header manager, chrome manager, or style migration manager was added.
- Common Chrome still accepts neutral specs and colors only; it does not inspect Main page models, runtime services, commands, cargo internals, holder state, launch state, save/load data, or routing.
- Main only adapts existing read-model values into neutral header specs. It does not change runtime/gameplay behavior.
- `ShuttlePageFrame`, `ShuttleGlobalCommandBar`, Main body panels, non-Main pages, runtime, save/load, cargo, holder transfer, launch, command handlers, and gameplay were not changed by STYLE-01C.

### STYLE-01C Verification

- `git diff --check`: Passed. Git reported existing LF-to-CRLF normalization warnings only.
- Direct trailing-whitespace scan for STYLE-01C touched/new files and this ExecPlan: Passed; no hits.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: Passed with 0 warnings and 0 errors.
- Forbidden dependency grep over `Source/UI/Common`, `Source/UI/V3`, and `Source/Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, and `ToLegacyV2Page`: Passed; no hits.
- Focused no-super-class grep over STYLE-01C touched header files for `Manager`, `Unified`, `Mega`, `AllPages`, `HeaderManager`, `ChromeManager`, and `StyleMigrationManager`: Passed; no hits.
- Static visual smoke: Main still uses the existing Common header route; status cards now flow through Common `ShuttleHeaderStatusCardDrawer`; current numeric values remain visible; progress data comes from Main read models; command buttons still use existing Common header command drawer.
- In-game visual smoke: Not run in this environment.

### STYLE-01C Gaps

- Circular meter rendering is still deferred and currently falls back to HUD frame.
- Pixel-perfect screenshot tuning and in-game visual verification remain pending.
- Other pages are not wired to the Common header by this task.

### STYLE-01C Decision Log

- Use old V2 HUD meter code as visual reference only; do not port `ShuttleHudFrameDrawer.DrawSciFiFrame` or any V2 class.
- Keep the chamfer/progress math in a narrow Common primitive so the status card drawer owns card composition and the integrated header owns only top-row composition.
- Preserve current Main status value strings instead of regressing compact cards to percent-only text.
- Keep the old numeric HUD constants intact where the prompt called out visual recovery.

### STYLE-01C Outcome / Handoff

- Current state: Header HUD effects are restored in the Common/V3 Main header path and validated by static checks plus Release build.
- Next recommended prompt: `STYLE-01D: Screenshot-Driven Header Pixel Tune` for in-game spacing/brightness checks, or `STYLE-02A: Cargo Header Old-Style Integration` if Main header visuals are accepted.

## STYLE-MAIN-01: Main Page Style Migration

### Purpose

Migrate the V3 Main page's own draw/layout/style surface onto the frozen FOUNDATION-02/FOUNDATION-03 chrome and layout contract. This is a Main page presentation-layer PR only; it does not migrate Main functionality, page inputs, read models, commands, runtime behavior, save/load, cargo transfer, holder transfer, launch transfer, localization, or Shell routing.

### Files Changed

- `Source/UI/V3/Pages/Main/V3MainPage.cs`: now uses `ShuttlePageFrameLayout.HeaderBody` for the Main page header/body split.
- `Source/UI/V3/Pages/Main/V3MainModuleAreaPanel.cs`: centralizes Main body panel width constants and uses `ShuttlePageBottomMessageLayout` rect helpers for the bottom message boundary.
- `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs`: delegates panel chrome, empty messages, action buttons, and status badges to Common visual helpers.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: records STYLE-MAIN-01 closeout and remaining watchpoints.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: records this migration status and handoff.

### Shared Contract Applied

- `ShuttlePageFrameLayout` owns the Main page header/body layering.
- `ShuttlePageBottomMessageLayout` owns the Main bottom message-panel boundary.
- `ShuttleUIPanelChrome` owns panel title and empty-message chrome used by Main panel surfaces.
- `ShuttleUIActionButtonDrawer` owns Main local action-button chrome while preserving existing callbacks.
- `ShuttleUIStatusBadgeDrawer` owns small status badge/chip chrome used by Main cards.
- `ShuttleControlHeaderDrawer` and `V3MainHeaderSpecBuilder` remain the Main integrated header path.

### Boundaries Preserved

- No `V3MainPageInputs`, `V3MainPageInputProvider`, page input provider set, read-model hub, page model semantics, command/action behavior, runtime system, save/load, cargo backend, holder transfer, launch transfer, cache key, localization key, Shell/Chrome routing, or non-Main page behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback router, compatibility bridge, V2 page state, or V2 modal path was introduced.
- No style mega-manager, all-page renderer, or page model conversion hub was added.

### Remaining Watchpoints

- Main segment/module cards still intentionally keep page-local card geometry and action-rail constants. They are visual watchpoints for screenshot-driven tuning, not shared architecture.
- Main dialog cards under `Dialog_ShuttleMainModuleSelectionV3` and `Dialog_ShuttleMainSegmentInstallV3` still have page-local layout constants; they were not broadened in this PR.
- Pixel-perfect Main page parity still needs in-game screenshot validation against the original reference.
- Main issue panel rich issue parity is tracked separately by ISSUE-01/ISSUE-02 in `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`; do not fold issue read-model migration or Hub/panel integration into a STYLE PR.
- Manual RimWorld smoke was not run / deferred.

### STYLE-MAIN-01 Verification

- Release build: run for this PR; see the audit plan verification record for exact result.
- `git diff --check`: run for this PR; see the audit plan verification record for exact result.
- Forbidden dependency grep: run for this PR; see the audit plan verification record for exact result.
- User-visible Chinese hardcode grep for `Source/UI/V3/Pages/Main`: run for this PR; see the audit plan verification record for exact result.

### STYLE-MAIN-01 Outcome / Handoff

- Current state: Main page style migration is complete at the shared-contract level, with remaining work limited to screenshot-driven visual tuning and later page-by-page migrations.
- Next recommended step: `STYLE-CARGO-01: Cargo Page Style Migration`.

## FOUNDATION-04: Display Text Utility Parity Backfill

### Purpose

Before continuing page-by-page STYLE work, V3 needs a shared display text and single-line fitting utility layer. Old V2 had centralized fallback/name/fitted-label behavior; FOUNDATION-04 recreates that capability in Common-neutral code without restoring V2 architecture.

### Files Changed

- `Source/UI/Common/ShuttleUILayout.cs`: owns safe display text, fitted single-line label text, safe single-line draw, and tooltip-aware fit helpers.
- V3 page text facades and selected shared/dialog files: obvious safe-label and fitted-label implementations now delegate to Common helpers.
- `Source/CMC_Shuttle_Extension.csproj`: includes the new display resolver file.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: records the main FOUNDATION-04 closeout.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: records this cross-reference so later STYLE work follows the new text utility contract.

### Files Added

- `Source/UI/Common/ShuttleAssemblyDisplayTextResolver.cs`: Common-owned display-name/description/fallback resolver for shuttle assembly UI text.

### Shared Contract Applied

- Future STYLE PRs should use `ShuttleAssemblyDisplayTextResolver` for module/segment/slot/status/fallback display text instead of page-local fallback copies.
- Future STYLE PRs should use `ShuttleUILayout.FitSingleLineLabelText`, `DrawSafeSingleLineLabel`, and `FitSingleLineTextWithTooltip` instead of adding new local truncation loops or direct `Truncate(width)` label paths.
- Page-local `FitLabelText(...)` names may remain temporarily only as thin wrappers until that page's own STYLE PR removes or renames them.

### Boundaries Preserved

- No page style, shell routing, commands/actions, input providers, read-model semantics, cache keys, runtime systems, save/load, cargo backend, holder transfer, launch transfer, localization key semantics, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback router, compatibility bridge, adapter, or display-text mega-manager was introduced.

### Remaining Watchpoints

- `ShuttleV3DialogLayout` still has an older dialog-local fitted-text helper; review before broad dialog visual polish.
- Existing Processing/Medical/Crew Chinese/English helper literals are localization debt and were not expanded by FOUNDATION-04.
- Some fallback glyph/icon initials still use `Substring(0, 1)` intentionally; those are not text truncation paths.

### FOUNDATION-04 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep: no hits.
- Hub direct page-input construction grep: no hits.
- `git diff --check`: passed with LF-to-CRLF warnings only, matching the existing dirty worktree normalization noise.
- Manual RimWorld smoke: not run / deferred.

### FOUNDATION-04 Outcome / Handoff

- Current state: Common display text utility parity is available for later page-by-page style work.
- Next recommended step: continue with `STYLE-CARGO-01: Cargo Page Style Migration`, or run a focused Main screenshot tune if Main visual parity is still not accepted.

## STYLE-MAIN-02: Main Four-Panel Visual Parity Tune

### Purpose

Restore the Main page's local panel/card proportions for the four screenshot-problem areas: Segment Brief, Function Modules, Selected Segment, and Shuttle Overview. This is a focused Main presentation pass only; it does not change read models, commands, page inputs, runtime behavior, save/load, cargo, holder transfer, launch transfer, localization keys, or Shell routing.

### Reference Used

- Old visual reference: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI`.
- V2 Main reference used for segment card, selected-module row, action rail, status indicator, connector, and overview-node proportions.
- Backup V3 Main reference used for V3-only Function Modules / Selected Segment ownership where V2 only had a placeholder panel.
- Current XML icon configuration in `Defs/ModularShuttle/UI/UI_ShuttleControl.xml` was retained as the texture source; no hardcoded texture paths were added.

### Files Changed

- `Source/UI/V3/Pages/Main/V3MainSegmentListPanel.cs`: restored old Main row pitch/card-height behavior for segment cards.
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`: increased segment icon/status-badge proportions within the existing V3 card/action-rail path.
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`: enlarged Function Modules row height and spacing to support icon-led module cards.
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`: increased compact module icon size, status badge width, and text/detail spacing.
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`: replaced the debug-like 124px detail chip block with a compact icon/detail card and enlarged selected-segment header.
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`: enlarged overview nodes/icons and restored the old paint-preview rect proportion.

### Boundaries Preserved

- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback router, compatibility bridge, V2 page state, or V2 modal path was introduced.
- No V2 files/classes were restored. V2 and backup code were used as visual reference only.
- No new mega renderer, manager, all-page renderer, bridge, compatibility, fallback, or adapter class was added.
- No page inputs, read-model builders, Hub behavior, command/action behavior, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.
- No user-visible hardcoded English/Chinese text was added.

### Remaining Watchpoints

- In-game screenshot validation is still required for exact pixel parity, especially right-panel density at different UI scales.
- Function Modules is V3-only live data, so it cannot be a literal V2 restore; it now follows the old module-row visual language using the existing V3 action rail.
- The XML icon map appears complete for the common segment/module defNames reviewed in this pass; future missing icons should be fixed in XML/resolver mapping, not by hardcoding texture paths in drawers.

### STYLE-MAIN-02 Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: Passed with 0 warnings and 0 errors.
- `git diff --check`: Passed; Git reported existing LF-to-CRLF normalization warnings only.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core` for `UI.V2`, `LegacyBridge`, `ShuttleControlV2`, and `Dialog_.*V2`: Passed; no hits.
- Hub direct page-input construction grep: Passed; no direct `new V3*PageInputs` hits in `ShuttleUIReadModelHub.cs`.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

### STYLE-MAIN-02 Outcome / Handoff

- Current state: Main four-panel visual proportions have been retuned toward the original Main control page while keeping the V3-only architecture.
- Next recommended step: in-game Main screenshot check, then continue page-by-page style migration or do another focused Main panel pass if screenshot differences remain.

## STYLE-MAIN-02A: Main V2 Functional Design Parity Correction

### Purpose

STYLE-MAIN-02A corrects the previous Main four-panel pass from a mostly proportional tune into a V2 functional-design parity pass. The V3 Main page keeps the V3 architecture, read models, actions, XML icon lookup, and page ownership, but the concrete information organization for Segment Brief, Function Modules, Selected Segment, and Shuttle Overview now follows the mature V2 Main page design.

### Files Changed

- `Source/UI/V3/Pages/Main/V3MainCardActionRailDrawer.cs`: exposes narrow icon-only manage/toggle/remove helpers and a glyph-only status drawer for V2-style selected-module rows and overview nodes.
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`: restores V2 segment-card information structure: segment icon tile, title, requirement/removal descriptor lines, module dots, and right-side status/action rail.
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`: restores the V2 global module-row density with 56px rows.
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`: splits compact global module rows from selected-segment module rows; compact rows use V2 title/module/status-dot/power/expand structure, while selected rows use V2 three-line module slot text and direct icon buttons.
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`: removes the V3-only selected-segment/detail cards and restores the V2 panel header plus selected segment module-slot list.
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`: restores V2 overview node structure with short title, divider, descriptor lines, and 22px status glyph instead of large icon nodes.
- `Languages/English/Keyed/CeleTech_Shuttle.xml` and `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add localized `CT_Shuttle_Main_Removable` and `CT_Shuttle_Main_Locked` labels for the restored segment descriptor lines.

### Boundaries Preserved

- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback router, compatibility bridge, adapter, V2 page state, or V2 modal path was introduced.
- No V2 files/classes were restored. The V2 backup remains visual/functional-design reference only.
- No new mega renderer or all-page manager was added; the work stays split across existing Main area drawers.
- No read-model fields, Hub plumbing, page input providers, cache keys, runtime systems, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or Shell routing changed.
- Existing V3 action interfaces remain the command boundary; the direct selected-module icon buttons call the same V3 Main action services used by the prior menu path.
- Texture selection remains XML/resolver-driven; no drawer hardcodes texture paths.

### Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed with 0 warnings and 0 errors.
- `git diff --check`: passed; Git reported existing LF-to-CRLF normalization warnings only.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core` for `UI.V2`, `LegacyBridge`, `ShuttleControlV2`, and `Dialog_.*V2`: no hits.
- Hub direct page-input construction grep: no hits.
- Main `Widgets.ButtonText` grep: no hits.
- Main hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

### Remaining Watchpoints

- In-game screenshot validation is still required for final icon density, text clipping, and row spacing.
- External runtime badges from V2 global/selected module rows were not rebuilt in this pass; if needed, add a narrow V3-owned badge drawer using existing external read models.
- Missing module/segment icons should continue to be fixed in `Defs/ModularShuttle/UI/UI_ShuttleControl.xml` or `V3MainIconKeyResolver`, not by hardcoding texture paths in drawers.

## STYLE-MAIN-02B: Function Modules Decorative Panel Restore

### Purpose

Restore the Main page Function Modules area to the V2 functional design: a pure decorative AI/branding panel, not a live global module list. Module install/replace/remove/enable behavior remains in the Selected Segment module-slot panel.

### Files Changed

- `Source/UI/V3/Pages/Main/V3MainFunctionModuleDecorationDrawer.cs`: new V3-owned decorative drawer using current texture assets and localized plaque strings.
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`: reduced to a thin decorative panel caller; it no longer counts module slots, opens a scroll view, or draws global module rows.
- `Source/UI/V3/Pages/Main/V3MainModuleAreaPanel.cs`: constructs the Function Modules panel without passing the module card drawer.
- `Source/UI/V3/Pages/Main/V3MainPageState.cs`: removes stale `ModuleGridScroll` and updates the outdated migration comment.
- `Source/CMC_Shuttle_Extension.csproj`: includes the new V3 decoration drawer.
- `Languages/English/Keyed/CeleTech_Shuttle.xml` and `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add localized decoration plaque keys.

### Boundaries Preserved

- No `UI.V2`, V2 class, V2 fallback, or LegacyBridge path was restored.
- No read-model, command/action, runtime, save/load, cargo, holder-transfer, launch-transfer, or gameplay behavior changed.
- Texture paths remain limited to the V3-owned decoration asset loader and point at existing current project textures.

### Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed with 0 warnings and 0 errors.
- Forbidden V2/Legacy grep: no hits.
- Main `Widgets.ButtonText` / hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02C: Main System Information Row Parity

### Purpose

Restore the Main page System Information row structure to the mature V2 issue-row design while keeping V3/Common architecture and leaving issue navigation/deep focus unimplemented.

### Files Changed

- `Source/UI/Common/Chrome/ShuttleIssueRowSpec.cs`: adds neutral display-only category/action fields.
- `Source/UI/Common/Chrome/ShuttleIssueChromeDrawer.cs`: restores 36px issue rows with severity badge, category badge, title text, and a right-side action button slot.
- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`: maps Common rich issue category/action labels into the chrome row spec.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### Behavior Boundary

- Action labels/targets are rendered as disabled no-op buttons only.
- No issue action router, deep focus, page switching, or navigation behavior is implemented in this pass.
- Existing detail/evidence tooltip behavior remains the information surface for row details.
- No read-model builder, Hub behavior, command/action runtime, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or Shell routing changed.
- No `UI.V2`, V2 class, V2 fallback, LegacyBridge, Compatibility, Fallback, Adapter, or Bridge dependency was introduced.

### Verification

- Release build: run for this pass; see the data-refresh audit record for exact result.
- Forbidden V2/Legacy grep: run for this pass; see the data-refresh audit record for exact result.
- Hub direct page-input construction grep: run for this pass; see the data-refresh audit record for exact result.
- Hardcoded Chinese grep over touched display code: no hits before final build validation.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02D: Main System Information Function Parity

### Purpose

Restore the Main page System Information functionality that was lost when the area was reduced to a simple system-message list. The restored path uses the existing V3 shared message panel instead of reintroducing V2 drawers or creating a Main mega panel.

### Files Changed

- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`: now hosts the existing `V3SharedMessagePanel`.
- `Source/UI/V3/Pages/Main/V3MainPage.cs`: passes full draw context to the Main issue panel.
- `Source/UI/V3/Pages/Main/V3MainPageState.cs`: adds shared message panel state for tab, expanded, launch-scroll, and dev-scroll behavior.
- `Source/UI/V3/Shared/V3SharedMessageRow.cs`: adds display-only action fields.
- `Source/UI/V3/Shared/V3SharedMessageRowDrawer.cs`: draws reserved/no-op action buttons on rich issue rows.
- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`: passes rich issue action labels and reserved-action tooltip text into shared rows.
- `Source/UI/V3/Shared/V3SharedMessageRowsBuilder.cs`: keeps Current Issues focused on rich current issues instead of mixing ordinary system messages into that tab.

### Functionality Restored

- Current Issues / Launch Diagnostics / Developer Diagnostics tabs are available through the Main System Information panel.
- Summary and Expand/Collapse behavior uses the existing V3 shared message panel path.
- Current Issues uses Common rich issue read models and shows a ready row when there are no active issues.
- Launch Diagnostics uses Common rich launch diagnostics and shows the existing launch-passed row when there are no diagnostics.
- Developer Diagnostics remains the place for ordinary system messages and developer diagnostics.
- Rich issue tooltips include title/detail/evidence and the localized reserved-action note when an action target exists.

### Deferred Behavior

- Action buttons are visual placeholders only: disabled/no-op.
- No issue action router, deep focus, page switching, target selection, command execution, or navigation behavior was added.
- ISSUE-05 remains the future V3-native navigation/deep-focus pass.

### Boundaries Preserved

- No V2 file/class, `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, LegacyBridge, fallback, compatibility, adapter, or bridge dependency was introduced.
- No issue business rules, Common issue builders, Hub issue construction, page input providers, command/action runtime, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or Shell routing changed.
- No user-visible hardcoded English/Chinese text was added.

### Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Hub direct page-input construction grep: no hits.
- Main/shared touched-code hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02E: System Information Color And Dev Gate Tune

### Purpose

Tune the restored System Information panel colors toward the V2/Common style tokens and gate the Developer Diagnostics tab behind God Mode instead of regular Dev Mode visibility.

### Files Changed

- `Source/UI/V3/Shared/V3SharedMessagePanel.cs`: tab buttons now use the shared tinted button drawer and Developer Diagnostics is visible only when Dev Mode and God Mode are both active.
- `Source/UI/V3/Shared/V3SharedMessageSummaryDrawer.cs`: summary card uses state-color fill/border/highlight and only includes developer counts when God Mode is active.
- `Source/UI/V3/Shared/V3SharedMessageRowDrawer.cs`: row cards and badges now use Common style colors and borders instead of temporary hardcoded gray/white box colors.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### Boundaries Preserved

- No issue business rules, data sources, Hub construction, action routing, navigation/deep focus, page switching, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.
- No new super class, manager, compatibility layer, fallback, adapter, bridge, V2 file/class, `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, or LegacyBridge dependency was introduced.
- No user-visible hardcoded English/Chinese text was added.

### Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Shared touched-code hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02F: Header Logo-Only Restore

### Purpose

Restore the Main integrated header's left brand area to the V2 behavior: draw the configured `console_logo` image by alpha-cropped content bounds, and do not draw a shuttle title text next to it.

### Files Changed

- `Source/UI/Common/Chrome/ShuttleControlHeaderDrawer.cs`: draws the console logo across the brand area using texture alpha bounds and skips title text when the logo is available.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### Boundaries Preserved

- This is a Common Chrome visual primitive change only.
- No Main page read models, header specs, actions, runtime systems, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, Shell routing, or issue panel behavior changed.
- No V2 file/class, `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, LegacyBridge, fallback, compatibility, adapter, bridge, or new super class was introduced.

### Verification

- `dotnet build Source/CMC_Shuttle_Extension.csproj -c Release`: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Header drawer hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## FOUNDATION-05: V3 Shared Chrome / Message Closeout Before Style Migration

FOUNDATION-05 closes shared chrome/message surfaces before continuing page-by-page style migration.

- Top global command specs are now single-sourced by `ShuttleGlobalCommandSpecBuilder` and consumed by both the Main integrated header and the non-Main global command bar.
- Main header status meters now have one active drawer path: `V3MainHeaderPanel -> ShuttleControlHeaderDrawer -> ShuttleHeaderStatusCardDrawer -> ShuttleHudProgressFrameDrawer`.
- The unused `V3MainStatusPanel` source file and project include were removed.
- Shared message display remains reusable; issue action/navigation/deep focus stays deferred until after style migration and is intentionally not wired in this closeout.
- This closeout did not migrate page style, copy V2 drawers, restore fallback, or change runtime/save-load/cargo/launch/holder-transfer behavior.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; manual RimWorld smoke was not run / deferred.

## COMMON-RESTORE-01: Integrated Header Defense Pilot

COMMON-RESTORE-01 starts the page-by-page restoration of shared public areas before deeper per-page style work.

- Defense is the first non-Main page to use the integrated header path.
- Shared header identity is built by `ShuttlePageHeaderIdentitySpecBuilder`.
- Shared five-card header status specs are built by `ShuttlePageHeaderStatusSpecBuilder`.
- `IShuttleIntegratedHeaderPageV3` lets the shell skip the standalone global command bar only for pages that already draw the shared integrated header.
- Defense keeps its own page-specific metric model and only maps those metrics into common ribbon specs.
- This did not migrate Cargo/Crew/Medical/PrisonCell/Processing/ExternalModules/Settings yet.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, super class, runtime change, save-load change, cargo backend change, holder transfer change, or launch transfer change was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## COMMON-RESTORE-02: Integrated Header Processing / PrisonCell Batch

COMMON-RESTORE-02 extends the integrated header path to Processing and PrisonCell.

- `V3ProcessingPage` and `V3PrisonCellPage` now use `IShuttleIntegratedHeaderPageV3`.
- Processing and PrisonCell headers now consume the shared header identity, status-card, global-command, and common header drawer path.
- Processing maps its existing processing metrics into common summary ribbon metrics and preserves the localized no-worktable fallback.
- PrisonCell maps its existing installed/capacity/free-slot/candidate summary into common summary ribbon metrics.
- These pages use aggregate shield HP in the shared status cards; Defense remains the preferred-surface shield page.
- Cargo, Crew, Medical, ExternalModules, and Settings remain future public-area migration batches.
- No page body behavior, action routing, issue navigation/deep focus, runtime, save-load, cargo backend, holder transfer, or launch transfer behavior changed.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## COMMON-RESTORE-03: Integrated Header Medical / Settings / ExternalModules Batch

COMMON-RESTORE-03 extends the integrated header path to Medical, Settings, and ExternalModules.

- `V3MedicalPage`, `V3SettingsPage`, and `V3ExternalModulesPage` now use `IShuttleIntegratedHeaderPageV3`.
- Medical maps its existing summary metrics into common ribbon metrics.
- Settings maps version/authors/credits into common ribbon metrics and leaves settings row behavior untouched.
- ExternalModules maps module/enabled/disabled/missing/demand summary data into common ribbon metrics and leaves provider panel behavior untouched.
- These pages use aggregate shield HP in the shared status cards.
- Cargo and Crew remain the final public-area migration batch.
- No page body behavior, action routing, issue navigation/deep focus, provider runtime, settings persistence, runtime, save-load, cargo backend, holder transfer, or launch transfer behavior changed.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## COMMON-RESTORE-04: Integrated Header Cargo / Crew Final Batch

COMMON-RESTORE-04 converts Cargo and Crew to the same integrated header path, completing this public-area pass for all current V3 pages.

- `V3CargoPage` and `V3CrewPage` now use `IShuttleIntegratedHeaderPageV3`.
- Cargo maps loaded/queued/cold/mass/region summary data into common ribbon metrics.
- Cargo category filtering remains active and has been moved to the top of the Cargo body instead of being embedded in common header chrome.
- Crew maps cockpit/habitat/recreation/medical/mech-charger/brig/total status into common ribbon metrics.
- These pages use aggregate shield HP in the shared status cards.
- No page action behavior, crew unload dialog behavior, cargo backend, cargo transfer, cargo cache, runtime, save-load, holder transfer, or launch transfer behavior changed.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## COMMON-RESTORE-05: Shared Message Bar Size / Row Width Parity

COMMON-RESTORE-05 closes a shared message/info panel sizing gap found during the public-area page pass.

- V2 reference for the bottom message layout remains `target message height = 160`, `minimum content height = 130`, and `minimum message height = 132`.
- V3 page body layouts continue to use `ShuttlePageBottomMessageLayout -> ShuttleUILayout.CalculateBottomMessageLayout` so all shared message panels follow the same height rule.
- Compact message rows now draw to the full visible list width instead of subtracting a fixed `16f`, so the row/card right edge aligns with the expand button right edge.
- The top message bar minimum item width now matches V2's `88f` token.
- This did not change issue rules, issue navigation/deep focus, action routing, page body behavior, runtime/save-load/cargo/backend/holder/launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## COMMON-RESTORE-06: Unified V3 Right Column Width

COMMON-RESTORE-06 standardizes page right-column width before continuing page-specific style migration.

- `ShuttleUIStyle.PageRightPanelWidth` is the single shared right-column width token and matches the Main page value, `350f`.
- Main, Cargo, Crew, Defense, ExternalModules, Medical, PrisonCell, Processing, and Settings now use that token for their right column.
- Medical and Settings wide layouts no longer shrink the right column by percentage; their middle/left-center content areas adapt from the remaining width.
- Existing middle-column calculations remain page-owned and derive from the remaining left-center width rather than new fixed middle-column tokens.
- This did not change page functionality, issue rules, issue navigation/deep focus, action routing, runtime/save-load/cargo/backend/holder/launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; right-column token grep confirmed no numeric local right-width definitions remain; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-CREW-01: Crew Page V2 Design Parity

STYLE-CREW-01 restores the Crew page's mature V2 page design through V3-owned page classes.

- V2 reference reviewed: `ShuttleControlCrewPage`, `ShuttleCrewRosterListDrawer`, `ShuttleCrewMemberDetailDrawer`, and `ShuttleCrewActionPanelDrawer`.
- The V3 page keeps the V2 functional layout: humans on the left, mechs in the middle, right column operations plus animals/entities, and selected crew detail replacing the right column.
- Crew card visuals now use V2-style expand action icon, compartment pills, issue chips, risk bars, need meters, and language-aware need-label widths.
- Crew detail visuals now use V3/Common button and border primitives instead of default `Widgets.ButtonText`, while preserving Summary, Position, Status, Needs, Impact, and Actions sections.
- Crew operation rows continue to expose Habitat Joy Config, Unload Colonists, and Eject Mechs through existing V3 action surfaces.
- This did not change Crew read-model builders, page inputs, selection semantics, unload dialog command behavior, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no matches; Crew page `Widgets.ButtonText` grep had no matches; hardcoded Chinese grep over touched Crew page files had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-DEFENSE-01: Defense Page V2 Design Parity

STYLE-DEFENSE-01 restores the Defense page's mature V2 visual/function surface through V3-owned page classes.

- V2 reference reviewed: `ShuttleControlDefensePage`, `ShuttleDefenseWeaponSectionDrawer`, `ShuttleDefenseShieldControlPanel`, and `ShuttleDefenseSelectedWeaponCommandPanel`.
- The V3 page keeps the V2 functional geometry: 286px weapon brief list, center defense overview, Main-width 350px right column, right-top shield control, right-bottom selected weapon control, and the bottom shared message panel under the left+center area.
- Defense panel primitives now delegate title, compact title, inner rect, empty message, status badge, and meter drawing to Common helpers.
- Defense command buttons no longer use default `Widgets.ButtonText`; they draw V2-style accented controls while preserving V3 action calls and disabled reject feedback.
- Weapon cards now use left-column card color, V2-size icon/fallback drawing, status badges, fitted labels, and tooltips.
- Shield and selected-weapon cards now use right-column card colors, fitted labels, V2-size icon/fallback drawing, and the existing shield range/recharge plus weapon command surface.
- This did not change Defense read-model builders, page inputs, selection semantics, settings menu behavior, weapon/shield commands, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; focused Defense/Common/Core forbidden grep had no matches; Defense page `Widgets.ButtonText` grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-MEDICAL-01: Medical Page V2 Design Parity

STYLE-MEDICAL-01 restores the Medical page's mature V2 visual/function surface through V3-owned page classes.

- V2 reference reviewed: `ShuttleControlMedicalPage`, `ShuttleMedicalPatientListDrawer`, `ShuttleMedicalPatientDetailDrawer`, `ShuttleMedicalTreatmentActionPanel`, and `ShuttleMedicalBayStatusPanel`.
- The V3 page already keeps the V2 responsive geometry: wide patient list / patient overview / right action+status column, plus medium/narrow stacked scroll layouts and a bottom shared message panel.
- Medical panel primitives now delegate title, inner rect, empty message, card border, status badge, meter, fitted labels, and icon fallback drawing to Common/V3-safe helpers.
- Medical command buttons no longer use default `Widgets.ButtonText`; admission, treatment, surgery, eject, cancel, and eject-all rows now draw V2-style accented controls while preserving V3 action calls and disabled reject feedback.
- Patient and occupant cards now use V2 card colors, 46px thing icon/fallback drawing, status badges, vital meters, fitted labels, and tooltips.
- Patient detail summary, hediff detail rows, and medical bay status rows now use the V2 card color hierarchy and fitted text behavior.
- This did not change Medical read-model builders, page inputs, selection semantics, admission dialog behavior, surgery selector behavior, treatment/eject/procedure commands, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; focused Medical/Common/Core forbidden grep had no matches; Medical page `Widgets.ButtonText` grep had no matches; focused touched-file Chinese hardcoded grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-CARGO-01: Cargo Page V2 Design Parity

STYLE-CARGO-01 restores the Cargo page's mature V2 page function design inside V3-owned page classes.

- V2 reference reviewed: `ShuttleControlCargoPage`, `ShuttleCargoBayListDrawer`, `ShuttleCargoStackDetailDrawer`, `ShuttleCargoLogisticsPanelDrawer`, `ShuttleCargoPageHeaderDrawer`, and `ShuttleCargoActionPanelDrawer`.
- Cargo left content now follows the V2 normal-page design: a 3-column cargo bay overview grid with hover-only Config/Details buttons, filter summary, mass meter, and compact bay summary.
- Stack-level unload/transfer controls were removed from the normal page surface and remain available through the existing V3 cargo bay details dialog path; no V2 dialog/router was restored.
- The right-top logistics panel now follows the V2 layout: large cargo logistics icon, enabled/missing status, capability summary, cold routing summary rows, and V2-style connection rows with inline status and state symbols.
- The right-bottom panel now follows the V2 item-stats design: category selection drives item stats rows, with no issue navigation/deep focus or stack action execution added.
- Cargo category summary now uses the neutral `ShuttleCargoCategoryUIDef` color/order/short-label data from current UI XML, not the old V2 registry.
- This did not change Cargo read-model builders, page inputs, cargo backend, stack transfer/unload policy, cargo holder/launch transfer, runtime, save/load, cache keys, issue rules, shell routing, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; focused Cargo page `Widgets.ButtonText` grep had no matches; Cargo page hardcoded Chinese grep had no matches; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-PROCESSING-01: Processing Page V2 Design Parity

STYLE-PROCESSING-01 restores the Processing page's V2 card/chrome/button visual surface inside V3-owned page classes.

- V2 reference reviewed: `ShuttleControlProcessingPage`, `ShuttleProcessingWorkbenchListDrawer`, `ShuttleProcessingRecipeQueueDrawer`, `ShuttleProcessingActionPanelDrawer`, and `ShuttleProcessingReadModelFormatter`.
- Processing keeps the V2 functional layout: left current-recipe/bill panel, center selectable-recipe panel, Main-width right workbench list, and bottom shared message panel.
- Processing panel primitives now delegate panel title, inner rect, empty message, card background, status badge, fitted label, and icon fallback behavior to Common/V3-safe helpers.
- Current-recipe cards now use V2 left-column card color and `B` fallback icons; selectable recipe cards use normal card color and `R` fallback icons; workbench cards use right-column card color and `W` fallback icons.
- Processing command buttons no longer use default `Widgets.ButtonText`; Clear, Pause/Resume, Production Policy, and Select keep their V3 action calls and disabled reject feedback.
- This did not change Processing read-model builders, page inputs, production policy dialog behavior, workbench/recipe action semantics, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; Processing page `Widgets.ButtonText` grep had no matches; focused touched-file Chinese hardcoded grep had no matches; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-PRISONCELL-01: Prison Cell Page V2 Design Parity

STYLE-PRISONCELL-01 restores the Prison Cell page's mature V2 visual/function surface through V3-owned page classes.

- V2 reference reviewed: `ShuttleControlPrisonCellPage`, `ShuttlePrisonerRosterDrawer`, `ShuttlePrisonCellActionPanelDrawer`, `ShuttlePrisonCellPageHeaderDrawer`, and `ShuttlePrisonCellStatusFormatter`.
- The V3 page already keeps the V2 functional layout: candidate prisoners on the left, held prisoners in the center, Main-width right operation panel, and bottom shared message panel.
- Prison Cell panel primitives now delegate panel title, inner rect, empty message, card border, fitted labels, and action-button chrome to Common/V3-safe helpers.
- Prisoner and candidate cards keep the V2 card sizes and 42px/38px thing icon treatment, including the `P` fallback glyph when no pawn texture can be drawn.
- Candidate and worker unavailable labels now use the same localized fallback behavior as V2 instead of showing placeholder-only text.
- Operation tabs and the primary Carry/Feed/Tend/Eject button no longer use default `Widgets.ButtonText`; they keep existing V3 action calls and disabled reject feedback.
- This did not change Prison Cell read-model builders, page inputs, selection semantics, carry/feed/tend/eject command behavior, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; Prison Cell page `Widgets.ButtonText` grep had no matches; focused touched-file Chinese hardcoded grep had no matches; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

## STYLE-EXTERNALMODULES-01: External Modules Page V2 Design Parity

STYLE-EXTERNALMODULES-01 restores the External Modules page's V2 card/action/status visual surface through V3-owned page classes.

- V2 reference reviewed: `ShuttleControlExternalModulesPage`, `ShuttleExternalModulesInstalledColumnDrawer`, `ShuttleExternalModulesSelectedColumnDrawer`, `ShuttleExternalModuleCardDrawer`, `ShuttleExternalModuleActionButtonDrawer`, and `ShuttleExternalModuleStatusFormatter`.
- The V3 page keeps the current V3 architecture split: installed runtime host list, provider-owned neutral panel host, selected runtime detail panel, and bottom shared messages.
- Installed host rows now recover V2 density: 76px rows, 38px module icon/fallback, status dot, Enable/Disable button, and Open Details button wired through existing V3 details actions.
- Selected runtime details now recover V2 density: 44px module icon/fallback, status badge, segment/instance/tick/peak/demand/energy rows, and bottom action buttons.
- External module status color parity now treats disabled runtime state as neutral grey instead of error red; missing/invalid/enabled states keep warning/error/success colors.
- Page-local primitive drawing now uses Common panel chrome, card background, status badge/dot, fitted-label, action button, and icon fallback helpers.
- This did not change External Modules read-model builders, page inputs, provider panel context behavior, runtime enablement command semantics, details dialog ownership, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; External Modules page `Widgets.ButtonText` grep had no matches; focused touched-file Chinese hardcoded grep had no matches; forbidden V2/LegacyBridge grep had no matches.
- Manual RimWorld smoke was not run / deferred.

## STYLE-SETTINGS-01: Settings Page V2 Design Parity

STYLE-SETTINGS-01 restores the Settings page's V2 card/button/preview visual surface through V3-owned page classes.

- V2 reference reviewed: `ShuttleControlSettingsPage`, the V2 performance/combat/paint dialogs, and V2 paint preview helpers.
- The V3 page keeps the current V3 layout split: left config/actions, center shuttle preview plus effective settings, Main-width right info column, and bottom messages.
- Settings row primitives now delegate panel title, action buttons, checkbox rows, fitted labels, card borders, message rows, and info-card hover chrome to Common/V3-safe helpers.
- Settings action buttons no longer use default `Widgets.ButtonText`; Performance, Combat Tuning, Paint, and Reset Tutorials keep their existing V3 action calls.
- The center preview now uses the existing V3 paint preview service and `ShuttlePaintPreviewDrawer` to restore the V2-style large shuttle appearance preview without restoring V2 paint preview classes.
- Paint swatches and preview HUD corner decorations now use the shared V3 style tokens.
- This did not change Settings read-model builders, page inputs, settings persistence, performance/combat/paint dialog behavior, tutorial settings action behavior, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors; Settings page `Widgets.ButtonText` grep had no matches; focused touched-file Chinese hardcoded grep had no matches; forbidden V2/LegacyBridge grep had no matches; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Manual RimWorld smoke was not run / deferred.

### STYLE-SETTINGS-01 Follow-up: Preview Browser Correction

- V2 reference rechecked: `ShuttleControlSettingsPage.DrawPreviewPanel`.
- The Settings center preview panel now matches the V2 browser intent: the whole panel body is a large shuttle preview card with HUD corner decorations.
- The center preview panel no longer displays Current Effective Settings rows, current appearance text, or paint swatches.
- Preview fallback uses the existing V3 `shuttle_kunpeng` icon through the V3 icon service when the generated browser preview is unavailable.
- Removed the now-unused `HelpScroll` Settings page state field.
- No settings persistence, performance/combat/paint dialog behavior, tutorial settings action behavior, read-model builder semantics, runtime, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.

## STYLE-CARGO-DIALOGS-01: Load Cargo / Task Queue Dialog Interior Parity

STYLE-CARGO-DIALOGS-01 restores the internal visual/function surface of the V3 load-cargo and queued-load dialogs while leaving the outer modal shell unchanged.

- V2 reference reviewed: `Dialog_ShuttleLoadCargoV2`, `Dialog_ShuttleLoadCargoV2.Rendering`, `Dialog_ShuttleLoadCargoV2.Lifecycle`, `Dialog_ShuttleQueuedLoadV2`, and `ShuttleLoadCargoSearchDrawer`.
- The load-cargo dialog now uses the V2 internal structure: compact header with right-side current/queue chip, section headers for Loadable Objects / Selected Load / Load Summary, V2-style row/card chrome, fixed row heights, status text, quantity buttons, load summary rows, mass meter, and current cargo preview.
- The task queue dialog now uses the V2 internal structure: compact header with queue chip, Current Queue section, row status/detail layout, Queue Summary rows, and summary hint card.
- Button drawing for these dialog interiors now routes through V3-owned dialog primitives instead of default `Widgets.ButtonText`, keeping disabled reject feedback at the cargo dialog style boundary.
- Existing V3 cargo load actions, queued-load actions, read ports, selection model, cancel/clear behavior, and modal outer shell were not changed.
- No cargo backend, holder transfer, launch transfer, runtime, save/load, cache key, issue rule, shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

## STYLE-CARGO-DIALOGS-02: Cargo Details / Logistics Visual Follow-up

STYLE-CARGO-DIALOGS-02 tightens the remaining Cargo visual parity gaps reported after the first Cargo dialog pass.

- V2 reference reviewed: `Dialog_ShuttleCargoBayContentsV2` and `ShuttleCargoLogisticsPanelDrawer`.
- Cargo bay detail dialog action buttons now use V3-owned dialog accent-button chrome instead of default `Widgets.ButtonText`.
- Cargo bay detail selected rows now use the V2-style blue selected border while preserving the existing V3 selection and stack action targets.
- Cargo logistics icon drawing now has V2-style fallback glyphs when configured textures are missing.
- Cargo logistics connection rows now use the V2 PowerOn/PowerOff action textures for installed endpoint state markers; missing endpoints keep the V2 plus placeholder.
- Existing V3 cargo transfer/unload/config actions, cargo read models, cargo backend, holder transfer, launch transfer, runtime, save/load, cache keys, issue rules, shell routing, and gameplay behavior were not changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors. Manual RimWorld smoke was not run / deferred.

## ISSUE-05 Cross-Reference: Shared Message Action Navigation

- V2 issue row action buttons were restored through V3-owned shared message row plumbing and `ShuttleIssueNavigationHandler`.
- Current Issues and Launch Diagnostics rows can now use their rich issue `ActionKind` / `NavigationTarget` data to switch V3 pages and focus V3 UI state.
- This is UI navigation only. It does not execute issue actions as commands and does not restore V2 `ShuttleIssueActionRouter`.
- Message action navigation remains a shared message surface capability for later page style work; page-specific STYLE PRs should not add their own local issue routers.
