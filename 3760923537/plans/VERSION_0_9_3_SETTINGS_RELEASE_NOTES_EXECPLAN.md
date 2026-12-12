# Version 0.9.3 Settings Release Notes

## Purpose / Big Picture

Publish the mod metadata version as `0.9.3` and use the existing Updates area on
the Settings page to present the approved 0.9.3 announcement in a readable
RimWorld-native layout. The announcement must not depend on Markdown or
user-facing strings embedded in C#.

## Scope

- Update the mod metadata version from `0.9.2` to `0.9.3`.
- Replace the Settings page's placeholder update card with a structured,
  scrollable release-notes view.
- Present the announcement as numbered sections and numbered entries with
  existing UI status colors.
- Add equivalent English and Simplified Chinese localization keys.
- Keep Simplified Chinese as literal UTF-8 Chinese text; do not use `\u`
  escapes.

## Non-Goals

- Do not change settings behavior, commands, persisted settings, or save/load
  state.
- Do not change the Settings page's outer three-column host layout.
- Do not change cargo, holder transfer, launch, arrival, module runtime, or
  gameplay behavior.
- Do not introduce Markdown parsing or rich-text markup in announcement
  content.
- Do not refactor the existing generic settings row/card drawer beyond the
  minimum integration point.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- The user-approved 0.9.3 announcement in the current task

## Architecture Constraints

- The Settings UI reads release-note content through the existing Settings read
  model boundary.
- C# stores translation keys and presentation structure only; all user-facing
  prose remains in keyed localization.
- The release-note renderer is a focused drawer, not a new page superclass and
  not a responsibility added to the already-general settings row drawer.
- The view is read-only and does not write settings, assembly, profile, runtime,
  cargo, or external state.
- Existing style colors and layout helpers are reused.

## Touched Files

- `About/About.xml`: publish version `0.9.3`.
- `Source/Presentation/ShuttleSettingsReadModel.cs`: add the structured
  release-notes read model.
- `Source/Presentation/ShuttleSettingsReadModelBuilder.cs`: populate release
  sections with localization keys.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsInfoPanel.cs`: host the
  release-notes drawer in the existing Updates area.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsReleaseNotesDrawer.cs`:
  draw the numbered, colored, scrollable announcement.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsReleaseNotesLayout.cs`:
  own localized text measurement and the width/language-sensitive layout cache.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly compile the new focused
  drawer.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English announcement text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: approved Chinese
  announcement in literal UTF-8 Chinese.

## Migration / Save-Load Risk

No save/load schema changes. No Scribe labels, persisted fields, Def names,
holder records, runtime buckets, world objects, or skyfaller payloads change.
The footprint compatibility note is announcement content only; the actual 5x9
Def change belongs to the existing footprint task already present in the
working tree.

## Implementation Plan / Milestones

### Milestone 1: Structured release-notes read model

- Action: add a dedicated release read model containing a title format key,
  current version, intro key, numbered sections, entry keys, and footer keys.
- Prohibited changes: no UI strings and no settings mutation in the builder.
- Verification: inspect references and compile.

### Milestone 2: Focused RimWorld-native renderer

- Action: add a scrollable drawer that measures localized text, displays
  numbered colored section headers and numbered entries, and restores global
  RimWorld text/GUI state after drawing.
- Prohibited changes: no Markdown parser, rich-text dependency, broad base
  class, or outer Settings layout rewrite.
- Verification: compile and manually inspect layout in RimWorld.

### Milestone 3: Version and localization

- Action: update `About.xml`, add matching English/Chinese keys, and remove the
  placeholder update card from the active read path.
- Prohibited changes: no `\u` escapes in Chinese and no user-facing prose in
  C#.
- Verification: content validator plus targeted key/escape searches.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Targeted checks:

```powershell
rg -n "\\\\u[0-9A-Fa-f]{4}" Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml
```

```powershell
rg -n "0\.9\.2|0\.9\.3" About Languages Source
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended UI smoke test:

- Open Settings in Simplified Chinese and English.
- Confirm the displayed title uses the current metadata version.
- Confirm all six sections and their entries scroll to the final thank-you
  paragraph.
- Confirm section colors and numbering are readable without Markdown markup.
- Confirm the lower gameplay guide remains usable and independently scrollable.
- Resize/open at the supported UI scale and confirm no text overlaps the
  scrollbar or panel border.

## Progress

- [x] Existing version source, Settings host, localization boundary, and style
  helpers audited.
- [x] Structured release-notes read model implemented.
- [x] Focused release-notes drawer integrated.
- [x] Version and localization updated.
- [x] Automated verification completed.

## Surprises & Discoveries

- The existing Updates area is already present but its generic fixed-height
  `ShuttleInfoCardReadModel` presentation only exposes a short body via tooltip;
  it is unsuitable for a full announcement.
- The Settings page already resolves the displayed mod version from
  `About/About.xml`, so the release title can format the same version rather
  than duplicating it in C#.
- The first renderer draft combined drawing and localization-aware text
  measurement in one class. It was split before handoff so the drawing class
  does not become the accumulation point for future announcement behavior.

## Decision Log

- Use a dedicated release-notes read model and focused drawer while retaining
  the generic gameplay-guide cards. This keeps announcement layout concerns out
  of the existing general row drawer.
- Use generated section/item numbering and existing status colors instead of
  Markdown or embedded rich-text tags.
- Keep all announcement prose in keyed localization and pass the current
  metadata version into a localized title format.
- Cache the measured announcement layout by read-model identity, metadata
  version, active language, and panel width. This avoids recalculating every
  paragraph every UI frame while still rebuilding after a relevant display
  change.
- Split measurement/cache concerns from drawing concerns instead of expanding
  the general settings row drawer or creating a shared Settings superclass.

## Outcome / Handoff

- Current state: version metadata, structured read model, localized
  announcement, cached layout, and Settings-page renderer are implemented.
- Verification: `git diff --check` passed with existing line-ending warnings;
  Release build passed with 0 warnings and 0 errors; content validation passed
  with 0 failures; targeted Chinese `\u` search returned no matches.
- Remaining risk: RimWorld UI rendering still needs the recommended in-game
  smoke test at the player's UI scale.
- Next step: open the Settings page in-game in Simplified Chinese and verify
  visual density, scrolling, and the lower gameplay-guide allocation.
