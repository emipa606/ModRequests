# Starter Preset Research Tree ExecPlan

## Purpose / Big Picture

Make the shuttle research tree reflect the current save's construction plan. When
the save uses the Basic Shuttle option, the three existing projects needed by that
package are presented as a clear `Basic Shuttle I -> II -> III` sequence. When the
save uses From Scratch, or its new-game choice has not been resolved, the authored
modular research names and dependency layout remain intact.

The implementation reuses the existing project Defs so research progress, finished
state, unlock ownership, save references, and third-party references remain stable.
It does not award research or create a parallel set of projects.

## Scope

- Dynamically present these existing projects in Basic mode:
  - `CT_Shuttle_ModularAirframe` as Basic Shuttle I.
  - `CT_Shuttle_InternalPowerBus` as Basic Shuttle II.
  - `CT_Shuttle_CargoBayEngineering` as Basic Shuttle III.
- Make the Basic-mode dependency path linear: I -> II -> III.
- Give each Basic-mode project a concise description of the package stage it
  represents and the systems it unlocks.
- Restore the authored From Scratch labels, descriptions, dependency edge, and
  coordinates whenever Basic mode is not active.
- Never project coordinates or prerequisite edges after another mod has moved the
  shuttle projects into an externally owned research tab. External integrations
  retain full ownership of their tree layout and graph.
- Apply the projection on new-game initialization, save load, onboarding choice,
  and accepted settings changes.
- Preserve research progress when changing modes. If III is the active project
  when entering Basic mode but II is unfinished, pause III and tell the player;
  do not remove its progress.
- Update the onboarding research note and both supported languages.

## Non-Goals

- No new `ResearchProjectDef` identities and no save-data migration.
- No change to research cost, tech level, research bench requirements, techprints,
  unlock lists, or project completion.
- No change to assembly topology, construction cost/work, cargo, holders, launch,
  rollback, or runtime systems.
- No changes to the authored prerequisite graph beyond the III edge.
- No attempt to revoke a finished project if the player switches modes after
  completing it.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md` through `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/STARTER_PRESET_ONBOARDING_EXECPLAN.md`
- RimWorld reference source for `ResearchProjectDef`, `ResearchManager`,
  `MainTabWindow_Research`, and `Designator_Build`.

This plan supersedes the older starter-preset decision that research prerequisite
edges would never be projected. The user has now explicitly requested a dedicated
Basic-mode research sequence.

## Architecture Constraints

- `ShuttleStarterPresetGameComponent` remains the owner of per-save selection.
- A focused onboarding research-tree policy owns the reversible projection and
  no campaign state.
- Structural projection is permitted only while all three projects still belong
  to `CT_Shuttle_ResearchTab`; mode-specific labels/descriptions remain safe on
  externally hosted tabs.
- Harmony presentation patches read the policy and only replace the three project
  labels/descriptions while Basic mode is active.
- The build policy continues deriving package research from the authored package
  parts; it does not duplicate completion truth.
- Global Def projection must be reversible and applied at every game lifecycle
  boundary so one save's Basic presentation cannot leak into another save.
- No UI writes research state or Def fields directly.

## Research Projection

- Keep the three original `defName` values and their existing research costs.
- Cache the post-Def-load authored Cargo Engineering prerequisite list and resolved
  research-tree coordinates once.
- Basic mode replaces Cargo Engineering's direct prerequisite with Internal Power
  Bus, producing Airframe -> Power Bus -> Cargo Engineering, but only on the
  standalone shuttle research tab.
- Basic mode moves the third project into the open research-tree position at
  `(2, 1.4)` so the package sequence reads left-to-right.
- The existing Cargo Engineering descendants are reflowed into the next columns
  while Basic mode is active. This prevents vanilla's straight prerequisite lines
  from crossing backward through nodes after III moves; their edges are unchanged.
- From Scratch restores the cached prerequisite list and every projected coordinate.
- If Celestial Arsenal or another integration moves these projects to a different
  tab, the policy restores and preserves the post-patch external coordinates and
  prerequisites instead of applying the standalone layout.
- Name/description adaptation is getter-based and localized; authored DefInjected
  text remains the From Scratch source of truth.
- Clear the vanilla cached research tooltip description whenever the projection
  changes.

## Lifecycle And Active Research

- `StartedNewGame`: apply From Scratch presentation while the choice is unresolved.
- `LoadedGame`: apply the saved resolved mode; unresolved legacy/test state falls
  back to From Scratch presentation.
- `ResolveSelection`: apply the selected projection immediately.
- `TrySetModeFromSettings`: after guards accept the change, apply immediately.
- When entering Basic mode, stop only the currently selected III project if II is
  unfinished. Its accumulated progress remains in `ResearchManager` and can resume
  after II completes.
- Finished projects remain finished. The complete Basic host still checks every
  package part's research, so a previously finished III never bypasses unfinished II.

## Localization And Player Guidance

- Basic-mode labels use `Basic Shuttle I`, `II`, and `III` in English and
  `基础型穿梭机 I`, `II`, and `III` in Simplified Chinese.
- Descriptions explain the airframe/cockpit, onboard power, and cargo/final package
  stages respectively.
- The onboarding research note refers to the I/II/III sequence instead of asking
  players to translate between Basic mode and modular project names.
- The pause message explains why III stopped and explicitly says its progress was
  kept.

## Migration / Save-Load Risk

- Research progress remains keyed by the same three project Defs.
- No Scribe labels or schema versions change.
- The Def projection is process-global but derived exclusively from the current
  game's resolved selection and restored at every start/load boundary.
- The original state snapshot is immutable after first capture, preventing repeated
  mode toggles from treating projected values as the authored baseline.

## Manual Test Matrix

- New save before choosing: original modular labels/tree are visible and no prior
  Basic save presentation leaks in.
- Choose From Scratch: original names, Cargo prerequisite, and coordinates remain.
- Choose Basic: the three projects read Basic Shuttle I/II/III and form a linear
  prerequisite sequence.
- Complete I only: II is available and III is locked.
- Complete I and II: III becomes available.
- Complete I/II/III: the complete Basic shuttle host becomes buildable under the
  existing aggregate build gate.
- Switch From Scratch -> Basic while Cargo Engineering is active and Power Bus is
  unfinished: Cargo research pauses, its progress remains, and one message appears.
- Switch modes after one or more projects are finished: completion and progress are
  unchanged.
- Switch Basic -> From Scratch: original labels/descriptions/edge/layout return.
- Alternate loading a Basic save and a From Scratch save in one application session:
  no label, prerequisite, or coordinate leakage.
- With Celestial Arsenal active, switch to Basic mode: the three shuttle project
  labels/descriptions change, while `CMC_Research` coordinates and prerequisite
  edges retain their post-XML-patch values.
- English and Simplified Chinese: labels, descriptions, onboarding note, and pause
  message render naturally.

## Progress

- [x] Audit vanilla research label, description, dependency, layout, and active-
  project behavior.
- [x] Define the reversible per-save projection and migration policy.
- [x] Implement the focused research-tree policy and presentation patches.
- [x] Connect all starter-preset lifecycle transitions.
- [x] Add English and Simplified Chinese copy.
- [x] Remove obsolete text that asks players to map the three modular project names
  onto the Basic-mode I/II/III sequence.
- [x] Isolate structural projection from externally owned research tabs so the
  Celestial Arsenal integration layout is never rewritten at runtime.
- [x] Run diff, build, and content validation.

## Verification

- 2026-07-20: `dotnet build Source\CMC_Shuttle_Extension.csproj
  -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and
  0 errors; refreshed `Assemblies/CeleTech_Shuttle.dll`.
- 2026-07-20: `powershell -ExecutionPolicy Bypass -File
  tools\Test-ShuttleModContent.ps1` passed all XML, Def identity, texture,
  bilingual Keyed, runtime asset, and platform shader checks with 0 failures.
- 2026-07-20: `git diff --check` passed. Git reported only the repository's
  expected LF-to-CRLF working-copy notices.
- 2026-07-20: audited
  `Patches/Integrations/CelestialArsenal/Shuttle_CelestialArsenalResearchPatch.xml`;
  it moves shuttle projects to `CMC_Research` and coordinates 12-17. The runtime
  policy now refuses structural projection unless every projected node remains on
  the standalone `CT_Shuttle_ResearchTab`.
- Runtime manual tests in RimWorld remain to be performed, especially switching
  between Basic and From Scratch saves in one application session and observing
  an in-progress III project pause with progress preserved.

## Decision Log

- Reuse the existing three Def identities so old research progress and references
  are preserved.
- Project only Cargo Engineering's prerequisite edge; I and II already form the
  first half of the intended sequence. Reflow its node and downstream branch only
  as needed to keep vanilla prerequisite lines readable.
- Keep completed research complete across mode changes. Only an invalid active III
  selection is paused, with progress preserved.
- Keep mode-specific names/descriptions in focused getter patches instead of
  overwriting localized Def text globally.
- Reflow the Cargo Engineering descendant branch in Basic mode because vanilla
  draws straight prerequisite lines; moving III alone made those lines pass
  backward through downstream nodes.
- Keep the starter-choice research note limited to the no-free-research/materials
  rule; the selected research tree now explains its own route.
- Treat the owning `ResearchTabDef` as the structural boundary. A foreign tab may
  display the Basic labels, but its coordinates and prerequisite graph are not ours
  to rewrite.

## Outcome

- Basic saves now present the existing Airframe, Power Bus, and Cargo Engineering
  projects as the localized Basic Shuttle I -> II -> III sequence.
- III now depends on II in Basic mode, while From Scratch restores the authored
  Cargo Engineering edge and complete original layout.
- The Basic cargo-side branch is reflowed without changing downstream dependencies,
  avoiding node and prerequisite-line collisions on the standalone shuttle tab.
- Celestial Arsenal and other external research tabs retain their integration-
  authored layout and prerequisite graph in both construction modes.
- Research Def identities, costs, completion, and accumulated progress are unchanged.
- Lifecycle hooks prevent the process-global presentation from leaking across new
  games, loaded saves, onboarding resolution, or settings changes.
