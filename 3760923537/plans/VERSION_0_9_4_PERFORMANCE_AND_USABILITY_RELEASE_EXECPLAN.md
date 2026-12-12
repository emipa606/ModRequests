# Version 0.9.4 Performance And Usability Release

## Purpose / Big Picture

Publish the current post-0.9.3 work as version 0.9.4 with concise bilingual release notes that
lead with player-visible operation improvements, then summarize performance, weapon-system, and
stability work. Replace technical Performance-page wording with direct task-oriented language and
remove user-visible hard-coded fragments or legacy encoding artifacts found in the release surface.

## Scope

- Change `About/About.xml` metadata from 0.9.3 to 0.9.4.
- Replace the long 0.9.3 in-game announcement with a concise four-section 0.9.4 announcement.
- Lead with load/unload sweep selection, multi-pawn boarding, Defense/fire-control controls, and
  recipe/cargo ordering before implementation details.
- Summarize the 400-Mod hot-path work, default-visible page-scoped performance analysis, weapon
  backend/reload/CE/point-defense work, and high-value stability fixes.
- Rename the Performance tab from an architectural phase term to `Per-Tick tasks` / `每 Tick 处理项`.
- Localize remaining user-visible Performance-page status/system fragments.
- Audit runtime release text for `%uXXXX`, `\uXXXX`, replacement characters, obvious mojibake,
  and newly touched user-facing hard-coded strings.
- Build, validate, package, and validate the release archive.

## Non-Goals

- Do not change weapon damage, targeting policy, cadence, ammo authority, or backend selection.
- Do not change performance capture ownership or enable background sampling.
- Do not change load/unload, boarding, cargo, holder, launch, rollback, or recovery behavior.
- Do not create a general localization framework or rewrite unrelated historical developer text.
- Do not add a broad settings/page superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/SHARED_TARGETING_AND_UI_ORDERING_EXECPLAN.md`
- `plans/SHUTTLE_400_MOD_PERFORMANCE_EXECPLAN.md`
- `plans/SHUTTLE_PERFORMANCE_DASHBOARD_EXECPLAN.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`
- `plans/DRAFTED_BOARDING_AND_CARGO_SWEEP_SELECTION_EXECPLAN.md`
- The current `About/About.xml` version and 0.9.3 release-note presentation are the release baseline.

## Architecture Constraints

- The Settings release-notes read model continues to contain translation keys and structure only.
- All announcement prose remains in keyed English and Simplified Chinese localization.
- Performance capture remains acquired only by Performance-page enter and released by page exit.
- Release copy may describe completed behavior but must not imply shared final weapon targets or
  promise hardware-independent timing gains.
- Existing cargo/holder/launch state and command boundaries remain untouched.

## Touched Files

- `About/About.xml`: publish 0.9.4; preserve the valid UTF-8 author metadata.
- `Source/Presentation/ShuttleSettingsReadModelBuilder.cs`: reduce the announcement to four concise
  sections plus compact save/feedback guidance.
- `Source/UI/ShuttleControl/Pages/Performance/V3PerformancePage.cs`: localize capture-status text.
- `Source/UI/ShuttleControl/Pages/Performance/V3PerformanceMetricsDrawer.cs`: use direct Per-Tick
  task wording and localize the controller/system cell.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: concise Chinese announcement and
  Performance-page labels without encoded Unicode escapes.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: equivalent English announcement and labels.
- `Docs/Performance/ProfilingAndLogging.md`: align terminology.
- `Docs/HANDOFF_CURRENT_VERSION.md`: align the maintainer handoff version metadata.
- `tools/Test-ShuttleModContent.ps1`: enforce literal Chinese release text and focused no-hardcode
  Performance contracts.
- `plans/SHARED_TARGETING_AND_UI_ORDERING_EXECPLAN.md`: record the final Performance terminology.

## Migration / Save-Load Risk

No game-save Scribe label, persisted shuttle field, Def name, runtime bucket, holder record, world
object, or skyfaller payload changes. `modVersion` and localized UI text are release metadata only.
The previously added mod setting remains the same key and defaults visible when absent; an explicit
saved player choice remains authoritative.

## Implementation Plan / Milestones

### Milestone 1 - Terminology and hard-code cleanup

- Replace architectural phase wording with task-oriented Per-Tick wording.
- Localize Performance-page sample status and controller-system display.
- Confirm apparent console mojibake against explicit UTF-8 reads and add literal-text audit contracts.
- Verification: source searches find no `%uXXXX`/`\uXXXX` or replacement-character encoding in
  runtime release text; Performance page contains no targeted hard-coded display fragments.

### Milestone 2 - Concise 0.9.4 announcement

- Publish version 0.9.4.
- Use four sections: operation improvements, performance, weapons/defense, stability/update notes.
- Keep three operation entries and two entries in each remaining section; keep save/feedback
  guidance short.
- Put the version highlights directly in the existing announcement intro text; do not add a
  separate highlight panel, read-model field, or layout path.
- Verification: English and Chinese keys match and the read-model builder references only active
  release-note entries.

### Milestone 3 - Release validation

- Run diff hygiene, Release build, content validation, package creation, and package validation.
- Verification: all automated checks pass and the archive contains required runtime assets without
  source/build contamination.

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

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

## Manual Test Matrix

Not required for behavior mutation; no holder/cargo/launch implementation changes. Release UI smoke:

- Open Settings in Simplified Chinese and English and scroll the complete announcement.
- Confirm title shows 0.9.4 and four numbered sections without stale 0.9.3 text.
- Open Performance and confirm `每 Tick 处理项` / `Per-Tick tasks`, localized status/system text,
  blue sampling guidance, and yellow disable guidance fit at the supported UI scale.
- Confirm opening the shuttle still selects its ordinary default page and does not begin capture.

## Progress

- [x] 2026-08-24: Audited the 0.9.3 release-note structure and post-release feature scope.
- [x] 2026-08-24: Scanned runtime release text for encoded Unicode, replacement characters, and
  obvious mojibake; no `%uXXXX`, `\uXXXX`, or replacement-character matches were found. An explicit
  UTF-8 read confirmed the author metadata is valid; two Performance display fragments were hard-coded.
- [x] 2026-08-24: Milestone 1 - renamed the technical tab to `Per-Tick tasks` /
  `每 Tick 处理项`, localized the status and system labels, and added focused source contracts.
- [x] 2026-08-24: Milestone 2 - published 0.9.4 metadata and replaced the old announcement with
  four sections and nine entries, led by operation improvements.
- [x] 2026-08-24: Milestone 3 - passed diff hygiene, Release build, source/content validation,
  package creation, and release archive validation.
- [x] 2026-08-24: Player-copy follow-up - placed the Highlight summary in the existing intro and
  rewrote implementation-facing entries around player actions and visible outcomes.
- [x] 2026-08-24: Re-ran XML/content validation, rebuilt the package, and passed release archive
  validation after the player-copy follow-up.
- [x] 2026-08-24: Final copy edit - changed the inline label to `更新重点` and removed the
  shared-target-search implementation detail from the player-facing Performance section.

## Surprises & Discoveries

- The Performance page still displayed a composed `Tick` status and literal `Controller` system
  name from C#, despite the rest of the page using keyed localization.
- PowerShell's default display decoding can render the valid UTF-8 author `灵能罐头` as mojibake;
  explicit UTF-8 reads and XML parsing confirm the source file itself is correct.
- The 0.9.3 announcement uses six sections and more than twenty entries; preserving that density
  would hide the requested operation-focused message.
- The only Simplified Chinese C# literal found is the historical `货舱 ` default-label prefix in
  `ShuttleCargoRegionConfigState`; it intentionally recognizes old saved generated labels across
  language changes and is not rendered as current UI copy.

## Decision Log

- 2026-08-24: Use `每 Tick 处理项` / `Per-Tick tasks` instead of `核心阶段` or `主流程明细`.
  Reason: it tells players exactly what the table rows represent without exposing architecture.
- 2026-08-24: Lead the announcement with interaction changes, not backend refactoring. Reason:
  load/unload sweep selection, group fire control, and clearer ordering are immediately actionable.
- 2026-08-24: Describe shared targeting as shared coarse candidate collection only. Reason: final
  target legality, scoring, ballistics, and hit resolution remain per weapon.
- 2026-08-24: Enforce literal Simplified Chinese localization rather than `%u`/`\u` escapes.
- 2026-08-24: Keep three operation entries but reduce each other section to two entries. Reason:
  the requested interaction improvements remain prominent while the full announcement stays short.
- 2026-08-24: Keep Highlight as the first line of the announcement rather than a dedicated card.
  Reason: it stays visible at the front without creating another UI concept or layout branch.

## Outcome / Handoff

- Current state: implementation and the 0.9.4 release package are complete. No performance capture,
  weapon targeting policy, cargo truth, holder, launch, or persisted runtime behavior changed here.
- Announcement: an inline Highlight summary followed by four sections and nine entries covers
  operation improvements, performance, weapons/defense, and stability/updating. The read model
  references only this active set.
- Encoding/hard-code audit: no `%uXXXX`, `\uXXXX`, replacement characters, or targeted user-visible
  Performance-page literals remain. The author metadata is valid literal UTF-8.
- Verification passed on 2026-08-24:
  - `git diff --check`
  - Release build with 0 warnings and 0 errors across all four projects
  - source/content validation with 0 failures and English/Chinese key parity at 3,521 keys each
  - release package creation with 401 source manifest files
  - release archive validation with 429 entries and all 22 required runtime entries
- Package: `release/CeleTech Arsenal - Shuttle Extension.zip`.
- Player-copy follow-up verification: 3,521 keyed entries per language, 0 content failures, and
  429 validated release archive entries.
- Remaining validation: in-game bilingual Settings and Performance-page visual smoke has not been
  run in this environment.
