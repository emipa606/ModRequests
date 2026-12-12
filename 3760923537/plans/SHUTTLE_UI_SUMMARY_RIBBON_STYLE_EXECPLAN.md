# Shuttle UI Summary Ribbon Style

## Purpose / Big Picture

Unify Shuttle Control V2 summary and metric rows around the main page visual language: one integrated dark summary ribbon containing lightweight metric cells. This reduces the visual fragmentation caused by per-metric strong card borders or semantic-color block backgrounds.

## Scope

- Add small summary ribbon and metric cell helpers to the existing V2 layout utility.
- Route header summary rows and similar metric strips through the shared style.
- Preserve existing read models, commands, tooltips, click regions, page dimensions, and safe text fitting behavior.

## Non-Goals

- Do not change business logic, cargo, launch, defense, medical, processing, paint, shader, or skyfaller behavior.
- Do not affect top HUD compact status cards.
- Do not affect normal list cards, module cards, weapon cards, or detailed content cards.
- Do not create a broad manager or superclass.

## Touched Files

- `Source/UI/V2/ShuttleControlV2LayoutUtility.cs`: add summary ribbon and summary metric cell primitives.
- `Source/UI/V2/ShuttleControlV2MeterDrawer.cs`: make shared metric tiles use lightweight summary cells.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Header.cs`: route main summary cells through the shared helper while preserving the reference layout.
- `Source/UI/V2/CrewPage/ShuttleCrewPageHeaderDrawer.cs`: remove per-chip strong borders and use integrated summary cells.
- `Source/UI/V2/CargoPage/ShuttleCargoPageHeaderDrawer.cs`: replace category block cards with integrated summary cells and subtle selected underline.
- `Source/UI/V2/DefensePage/ShuttleDefensePageHeaderDrawer.cs`: use shared ribbon background.
- `Source/UI/V2/MedicalPage/ShuttleMedicalPageHeaderDrawer.cs`: use shared ribbon background and shared lightweight metric cells.
- `Source/UI/V2/ProcessingPage/ShuttleProcessingPageHeaderDrawer.cs`: use shared ribbon background.
- `Source/UI/V2/PrisonCellPage/ShuttlePrisonCellPageHeaderDrawer.cs`: use shared ribbon background.
- `Source/UI/V2/ExternalModulesPage/ShuttleExternalModulesSectionDrawer.cs`: use shared ribbon background and tighter cell gap.
- `Source/UI/V2/ExternalModulesPage/ShuttleExternalModuleCardDrawer.cs`: use shared summary metric cells.
- `Source/UI/V2/ShuttleControlSettingsPage.cs`: use shared summary ribbon/cell primitives.

## Migration / Save-Load Risk

No save/load risk. This is UI rendering only and does not add persisted state, Def names, Scribe fields, or runtime transfer behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add `DrawSummaryRibbonBackground` and `DrawSummaryMetricCell`.
- Verification: Build catches helper signature mistakes.

### Milestone 2

- Action: Route shared metric tiles and key page summary rows through the helpers.
- Verification: Build succeeds; manual visual pass checks summary style consistency.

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

## Progress

- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3

## Surprises & Discoveries

- Defense, Medical, Processing, and Prison header rows already share `DrawMetricTile`, so moving that tile to the new summary cell style covers several pages without page-specific visual rewrites.

## Decision Log

- Keep the helper in `ShuttleControlV2LayoutUtility` because it is a rendering primitive, not a manager.
- Use semantic color only for value text and very subtle selected indicators, not for full metric block backgrounds.

## Outcome / Handoff

- Current state: Implemented.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed; it only reported existing CRLF normalization warnings.
- Next step: Inspect main, crew, medical, cargo, defense, prison, processing, settings, and external modules summary rows in game.
