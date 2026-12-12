# Celestial Arsenal and DBH Research Compatibility

## Purpose / Big Picture

Keep the Dubs Bad Hygiene shuttle research readable and semantically complete when
the shuttle research tree is merged into Celestial Arsenal's `CMC_Research` tab.
The hygiene project must remain in the right-side shuttle cluster instead of
overlapping Celestial Arsenal research, and full DBH plumbing must be researched
before the pipe-backed shuttle hygiene module is unlocked.

## Scope

- Give `CT_Shuttle_Research_DBH_HygieneSuite` an explicit position in the
  Celestial Arsenal merged research layout.
- Add DBH's `Plumbing` project as a conditional prerequisite when full Dubs Bad
  Hygiene is active.
- Validate XML/content shape and diff hygiene.

## Non-Goals

- Do not change DBH runtime, pipe, occupant, holder, cargo, launch, UI, or save
  behavior.
- Do not alter Celestial Arsenal or Dubs Bad Hygiene source files.
- Do not rename research or module Defs.
- Do not change Bad Hygiene Lite progression.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/CELESTIAL_ARSENAL_RESEARCH_INTEGRATION_EXECPLAN.md`
- `plans/DBH_INTEGRATION_HARDENING_EXECPLAN.md`

## Architecture Constraints

- Keep this as optional XML compatibility content.
- Do not introduce C# dependency checks or runtime orchestration.
- Preserve all AssemblyState, ShuttleProfile, RuntimeState, cargo, holder, and
  launch boundaries.

## Touched Files

- `Patches/Integrations/CelestialArsenal/Shuttle_CelestialArsenalResearchPatch.xml`:
  position the DBH hygiene project in the merged shuttle cluster.
- `Defs/Integrations/DubsBadHygiene/CT_Shuttle_DBH_Research.xml`: conditionally
  require DBH `Plumbing`.
- `plans/CELESTIAL_ARSENAL_DBH_RESEARCH_COMPATIBILITY_EXECPLAN.md`: task record.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, holder records, runtime buckets,
or world payloads change. Existing completed research remains identified by the
same Def. The new prerequisite only affects progression when full DBH is active.

## Implementation Plan / Milestones

### Milestone 1: Correct the merged layout

- Action: add explicit X/Y replacements for the hygiene project.
- Verification: inspect the merged coordinate set for collisions and backward
  placement.

### Milestone 2: Link full DBH progression

- Action: add a `MayRequire="Dubwise.DubsBadHygiene"` prerequisite for
  `Plumbing`.
- Verification: XML parsing and content validation.

### Milestone 3: Validate and hand off

- Action: run diff hygiene and the repository content validator.
- Verification: record exact results below.

## Verification Commands

```powershell
git diff --check
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

C# build validation is not required because this task changes XML and
documentation only.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended in-game visual check:

- Load Celestial Arsenal, full Dubs Bad Hygiene, and the shuttle extension.
- Open `CMC_Research` and confirm the hygiene node appears above the medical
  branch without overlapping another node.
- Confirm the project requires Habitat Support, Internal Power Bus, and DBH
  Plumbing.
- Load without Celestial Arsenal and confirm the standalone shuttle research
  tab layout remains unchanged.

## Progress

- [x] Audited the Celestial Arsenal merge patch, DBH research Def, upstream
  Celestial Arsenal coordinates, upstream DBH research, and current Player.log.
- [x] Corrected the merged hygiene project position.
- [x] Added the conditional DBH Plumbing prerequisite.
- [x] Ran automated validation.

## Surprises & Discoveries

- The wildcard tab replacement already moved the hygiene project into
  `CMC_Research`; only its standalone coordinates were left behind.
- The old `(4, 1.05)` position shares a column and half-row offset with
  Celestial Arsenal's `(4, 0.7)` node, producing a silent visual collision rather
  than an XML error.

## Decision Log

- Use `(16, 0)` for the hygiene project. It is one standard row above the
  medical project at `(16, 0.7)`, remains to the right of both shuttle
  prerequisites, and does not extend the merged tree beyond its existing
  maximum X coordinate.
- Add `Plumbing` through XML `MayRequire` so full DBH is a soft dependency and
  no C# package-ID branch is introduced.

## Verification

- `git diff --check`: passed. Git reported only working-copy LF-to-CRLF
  conversion warnings, including pre-existing unrelated dirty files.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`:
  passed with 168 XML files parsed, 3334 English keys, 3334
  ChineseSimplified keys, and 0 failures.
- Focused XML inspection confirmed hygiene coordinates `(16, 0)` and
  `Plumbing` guarded by `MayRequire="Dubwise.DubsBadHygiene"`.
- C# build was intentionally not run because no C# or project file changed.
- In-game merged research-tree visual verification remains for the user.

## Outcome / Handoff

- Current state: the DBH hygiene project now occupies a dedicated location in
  the Celestial Arsenal shuttle cluster and conditionally requires DBH
  Plumbing.
- Unchanged: runtime integration, pipe behavior, occupants, UI, holder/cargo/
  launch behavior, save fields, and Def identities.
- Verification: XML parsing, repository content validation, focused condition/
  coordinate inspection, and diff hygiene passed.
- Next step: open the merged `CMC_Research` tab in game and confirm the visual
  spacing and prerequisite display.
