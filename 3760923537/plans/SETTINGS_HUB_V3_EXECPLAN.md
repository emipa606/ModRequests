# Shuttle Settings Hub V3 ExecPlan

## Purpose / Big Picture

Replace the crowded collection of settings-page action buttons with one primary shuttle-settings entry. The resulting V3 Settings Hub provides stable top-level navigation for global gameplay, combat, performance/interface, current-shuttle paint, and current-shuttle prison supply settings without stacking secondary windows.

The main Settings page becomes an overview and entry surface. The hub owns only shell layout, navigation, fixed footer behavior, and category lifecycle; category editors retain their own settings or command boundaries.

## Scope

- Replace the five large main-page setting buttons with one `Open Shuttle Settings` action.
- Rework the freed left-panel area into a compact current-configuration overview plus tutorial controls.
- Add a single V3 Settings Hub with grouped left navigation:
  - Global: Gameplay, Combat Balance, Performance & Interface.
  - Current Shuttle: Paint, Prisoner Supply.
- Keep the hub header and footer fixed while category content scrolls independently.
- Use compact secondary tabs inside combat and performance content instead of a second vertical navigation column.
- Preserve existing setting persistence, paint commands, prison-supply commands, callbacks, and profile invalidation rules.
- Add English and Simplified Chinese text and update the active manual test matrix.

## Non-Goals

- No gameplay-balance changes.
- No holder, cargo, launch, runtime-state, or save-game schema changes.
- No direct UI mutation of assembly/runtime/cargo/holder state.
- No stacked setting subdialogs from the hub.
- No module-defined free-form modification of the hub layout.
- No rewrite of unrelated Shuttle Control pages.

## Source Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md` through `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/PLAYER_CONFIG_SETTINGS_PHASE1_EXECPLAN.md`
- `plans/OTHER_SETTINGS_DBH_MEDICAL_GUEST_ACCESS_EXECPLAN.md`
- Current V3 Settings page, settings action composition, dialog launcher, and five existing settings dialogs.

## Architecture Constraints

- `Dialog_ShuttleSettingsHubV3` is a shell, not a settings mega-class.
- Each category is represented by a focused editor/section with its own state and draw/apply/reset behavior.
- Global settings continue through `CeleTechShuttleModSettings` and the established save callback.
- Paint and prison supply continue through `IShuttleCommandExecutor`; the hub never writes shuttle instance state directly.
- The main Settings page continues to call only `IShuttleSettingsUIActions`.
- Category switching must not open another `Window` and must not lose unapplied working state.
- Fixed footer controls operate on the active category only, avoiding a multi-command cross-category pseudo-transaction.

## Touched Files

- V3 Settings page navigation/overview layout and settings read-model summaries.
- Settings UI action interface, implementation, composition, and dialog launcher.
- New Settings Hub shell, category definitions/state, and focused category editors.
- Existing settings editor logic where it must be extracted or exposed for embedded use.
- English and Simplified Chinese keyed language files.
- Old-style main project compile includes.

## Migration Risk

- No persisted setting keys change in this task.
- Existing settings retain their values.
- Current-shuttle paint and prison supply remain command-backed and instance-scoped.
- Legacy standalone dialog classes may remain as thin wrappers during the cutover, but the main V3 route no longer opens them.

## Milestones

1. Audit current editors and define the hub/category lifecycle contract.
2. Build the hub shell, grouped navigation, fixed footer, and category state host.
3. Embed gameplay, combat, performance, paint, and prison-supply editors without nested windows.
4. Replace the main-page button stack with overview plus one primary entry.
5. Localize, validate, and document the manual test matrix.

## Manual Test Matrix

- Main Settings page shows one settings entry, compact summaries, tutorial toggles, and no unnecessary scrollbar at normal resolution.
- Hub left navigation displays global and current-shuttle groups with compact rows and a selected state.
- Each category switches without opening another window or losing its current working state.
- Gameplay reset/apply/cancel preserves the existing Other Settings semantics.
- Combat settings still invalidate combat tuning/profile data only after their established change callback.
- Performance settings continue to rebuild effective settings and refresh the V3 page.
- Paint applies only to the currently controlled shuttle and cancel does not issue a paint command.
- Prison supply is disabled with an explanatory tooltip when no prison-cell capability is available; apply targets only the current shuttle.
- Footer remains visible while long category content scrolls.
- English and Simplified Chinese layouts remain readable at common RimWorld UI scales.

## Progress

- 2026-07-19: User approved the single-entry Settings Hub layout and authorized implementation.
- 2026-07-19: Confirmed current global editors write ModSettings, while paint and prison supply use command executors and current-shuttle read models.
- 2026-07-19: Confirmed the current main-page button stack and config log share the left navigation panel and can be replaced without changing other Settings-page panels.
- 2026-07-19: Added the unified hub contract, grouped navigation, fixed category footer, and one current-shuttle-aware launch route.
- 2026-07-19: Embedded all five existing categories without nested windows. Performance and combat now use horizontal secondary tabs in hub mode.
- 2026-07-19: Replaced the five-button main-page stack with one hub entry, retained the compact configuration overview and tutorial controls, and updated tutorial targeting/text.
- 2026-07-19: Split hub navigation and footer drawing into focused collaborators; the hub remains a category lifecycle/layout coordinator rather than a settings mega-class.

## Surprises & Discoveries

- Performance and combat editors currently save immediately, while gameplay, paint, and prison supply use working-copy Apply/Cancel flows. The hub must make this difference explicit or normalize it without pretending there is one cross-category transaction.
- The Settings tutorial referenced the old performance button directly. Its stable target is now mapped to the unified entry and its text describes the single settings center.

## Decision Log

- Use the player-facing label `Shuttle Settings` rather than `Gameplay Settings`, because the hub also contains performance, paint, and prison-supply configuration.
- Keep one fixed top-level navigation column. Combat/performance subcategories use compact horizontal tabs inside the content area.
- Footer reset/apply actions target only the active category. Switching categories preserves each category's editor state.
- Keep tutorial controls on the main Settings page rather than moving them into the hub.
- Preserve whitespace and compact summaries on the main page instead of filling the freed area with new action buttons.
- Performance and combat display a disabled `Live` footer action plus an immediate-save status; gameplay, paint, and prison supply retain explicit Apply/Cancel behavior.
- Keep unavailable current-shuttle categories visible. Prison supply disables Apply and explains the missing Prison Cell instead of hiding navigation.
- Reuse the established category editors through a small embeddable-section contract so global settings and per-shuttle commands continue through their original boundaries.

## Verification

- PASS: `git diff --check` (line-ending notices only; no whitespace errors).
- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` (main and integration assemblies, 0 warnings, 0 errors).
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` (167 XML files parsed, 3023 English and 3023 Simplified Chinese keyed entries, 0 failures).
- PASS: new hub/editor/drawer files are explicitly included in the old-style project; the only normal Settings-page opener now routes to `Dialog_ShuttleSettingsHubV3`.
- NOT RUN: in-game manual test matrix; RimWorld was not launched from this task environment.

## Outcome

Implemented the single-entry V3 Settings Hub. The main page now presents a compact overview, one settings entry, and tutorial controls; the hub groups global and current-shuttle categories, preserves per-category state across navigation, and keeps category-specific save/command semantics. Static build and content validation pass. In-game layout and interaction checks remain for the manual matrix above.
