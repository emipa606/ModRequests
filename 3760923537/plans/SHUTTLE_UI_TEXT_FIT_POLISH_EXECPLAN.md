# Shuttle UI Text Fit Polish

## Purpose / Big Picture

Improve short summary, metric, and info text rendering across Shuttle Control V2 so Chinese labels, values, and compact numeric strings fit gracefully in narrow cards. The visible outcome is less hard clipping in header summary rows, metric cards, settings summaries, and similar info surfaces, with tooltips preserving full text when fitting is required.

## Scope

- Add small text-fitting helpers to the existing V2 layout utility.
- Apply them to shared metric/status card drawing and key summary/info rows.
- Keep existing page layouts, data sources, tooltips, and interaction regions.

## Non-Goals

- Do not change business logic, read models, commands, cargo, launch, defense runtime, paint, shader, or skyfaller behavior.
- Do not globally shrink every UI font.
- Do not rewrite page layout or list/card systems.
- Do not create a broad manager or superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User request for summary / metric / info card text polish.

## Architecture Constraints

- UI continues to read detached read models and route writes through commands.
- Text fitting helpers must not own page layout, state, or command behavior.
- Existing tooltip and mouse regions should remain intact.

## Touched Files

- `Source/UI/V2/ShuttleControlV2LayoutUtility.cs`: add shared fitted label, safe single-line, safe line-height, vertical-safe rect, and metric label/value helpers.
- `Source/UI/V2/ShuttleControlV2MeterDrawer.cs`: apply fitted/safe text helpers to status cards, compact status cards, and metric tiles.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Header.cs`: improve cooldown summary label/bar layout.
- `Source/UI/V2/CargoPage/ShuttleCargoPageHeaderDrawer.cs`: apply fitted text to cargo category summary cards.
- `Source/UI/V2/CargoPage/Dialog_ShuttleUnloadQuantityV2.cs`: apply fitted text to unload quantity summary.
- `Source/UI/V2/CrewPage/ShuttleCrewPageHeaderDrawer.cs`: apply fitted text to cabin status chips.
- `Source/UI/V2/ExternalModulesPage/ShuttleExternalModuleCardDrawer.cs`: apply fitted text to external module summary metric cards and metric lines.
- `Source/UI/V2/LoadCargo/Dialog_ShuttleLoadCargoV2.Rendering.cs`: apply fitted text to load summary rows.
- `Source/UI/V2/PrisonCellPage/ShuttlePrisonCellActionPanelDrawer.cs`: apply fitted text to operation summary rows.
- `Source/UI/V2/ShuttleControlV2MessagePanelDrawer.cs`: apply fitted/safe text and tooltip to message summary chips and compact tab buttons.
- `Source/UI/V2/ShuttleControlSettingsPage.cs`: improve settings summary/config/info cards.

## Migration / Save-Load Risk

No save/load risk. This task does not add Scribe fields, Def names, persisted data, runtime state buckets, holders, cargo transfer state, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add small text-fit and vertical-safe single-line helpers to `ShuttleControlV2LayoutUtility`.
- Verification: Build catches signature or enum mistakes.

### Milestone 2

- Action: Route shared metric/status card and common summary/info rows through the helpers.
- Verification: Build succeeds; manual check confirms summary labels fit or tooltip.

### Milestone 3

- Action: Run whitespace and build validation.
- Verification: `git diff --check` and Release build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3

## Surprises & Discoveries

- Most page headers already funnel through shared status/metric drawers, so improving `ShuttleControlV2MeterDrawer` covered defense, medical, processing, prison header summaries, and the compact top status cards.
- A few short-info surfaces were custom-drawn, so cargo category summaries, crew cabin chips, external module metric cards, message summary chips, and several dialog summary rows were routed through the same helper.
- Horizontal fitting alone was not enough for Chinese labels: the final draw rect also needed a safe line height and a vertically centered single-line anchor.

## Decision Log

- Keep the implementation inside existing UI utility/drawer classes to avoid a new manager or broad page-level refactor.
- Use a small helper in `ShuttleControlV2LayoutUtility` rather than page-local truncation logic, so fitted labels consistently fall back to Tiny text and expose the full string through tooltips.
- Preserve existing card dimensions and command/click regions; the polish only changes text rendering and small summary spacing.
- Keep `SafeLabel` as a low-level wrapper, and make new fitted/safe helper calls responsible for line height, final font, vertical centering, horizontal fitting, and tooltip registration.

## Outcome / Handoff

- Current state: Implemented.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed; it only reported existing CRLF normalization warnings.
- Next step: In-game visual pass on main, cargo, crew, defense, medical, processing, settings, and narrow-window states.
