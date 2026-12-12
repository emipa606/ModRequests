# Starter Preset Onboarding ExecPlan

## Purpose / Big Picture

Add a once-per-save new-colony choice between the existing empty-airframe assembly
flow and a complete basic shuttle construction package. The choice is presented as
an RPG-style dialogue using the project's unnamed `BGPlanet` shipboard AI.

The basic package is one RimWorld building project, not a module construction queue.
Its research gate, material bill, and construction work combine the normal shuttle
host with the cockpit, pilot station, power bay, compact reactor, battery, and cargo
bay. When the frame finishes, the new shuttle immediately owns those installed
segments/modules and exposes basic crewed launch and ordinary cargo loading.

## Scope

- Show the once-per-save dialogue for every newly created save, with no global
  opt-out that can silently preselect a mode.
- Replace the old new-save prompt toggle with a direct current-save mode toggle
  in Other Settings. Applying it does not reopen the RPG dialogue.
- Remove the invented AI name from both supported languages.
- Preserve the current empty-airframe cost/research/result in From Scratch mode.
- In Basic Flight and Cargo mode, dynamically expose the combined host build gate:
  - all research prerequisites used by the six included parts;
  - host plus included-part construction materials;
  - host plus included-part construction work.
- Install the authored basic topology once when the host building completes.
- Reuse normal assembly commands for final topology mutation and module runtime
  initialization, but do not create assembly construction orders.
- Keep selection truth in the save-level `GameComponent`; installed topology remains
  in `ShuttleAssemblyState`.
- Reuse the existing `UI/Shuttle/Console/BGPlanet` texture with a portrait crop.

## Non-Goals

- No free research, materials, hauling, or construction work.
- No module/segment construction queue automation.
- No delayed research watcher that adds parts to an already-built basic shuttle.
- No duplicate shuttle `ThingDef` or alternate launch/arrival host type.
- No broad mutation of global Def fields when loading or switching saves.
- No retroactive conversion of completed shuttles when the current-save mode changes.
- No holder, cargo transfer, launch transaction, rollback, or recovery changes.
- No replacement of the existing Shuttle Control tutorial system.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md` through `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/PLAYER_CONFIG_SETTINGS_PHASE1_EXECPLAN.md`
- `plans/SETTINGS_HUB_V3_EXECPLAN.md`
- `plans/SHUTTLE_RESEARCH_GATING_EXECPLAN.md`
- `plans/TECH_P1_RESEARCH_TREE_AUDIT_CLEANUP_EXECPLAN.md`
- `plans/ASSEMBLY_CONSTRUCTION_ORDER_EXECPLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_V3_TUTORIAL_RESTORE_PLAN.md`
- RimWorld reference sources for `BuildableDef`, `Designator_Build`,
  `Blueprint_Build`, `Frame`, `CostListCalculator`, and `StatExtension`.

## Architecture Constraints

- `ShuttleStarterPresetGameComponent` owns only the per-save choice/prompt lifecycle.
- `ShuttleStarterPresetBuildPolicy` owns combined research/cost/work calculation.
- Focused Harmony patches only adapt vanilla build reads to the build policy for
  `CT_ModularShuttleHost`; they own no campaign or assembly state.
- `ShuttleStarterPresetAssemblyInstaller` resolves authored slots and submits normal
  install commands after the host materializes its empty layout.
- Installed topology remains in `ShuttleAssemblyState`; runtime initialization stays
  behind module runtime coordination; `ShuttleProfile` remains derived.
- The RPG dialogue writes only the campaign selection.
- Other Settings submits a campaign-mode change through the component boundary; it
  does not write assembly topology or apply a starter package to existing hosts.
- No module UI, bridge, patch, or GameComponent directly mutates assembly fields.

## Complete Basic Package

The package installs these six authored steps:

1. Cockpit segment.
2. Pilot station module.
3. Power segment.
4. Compact fission reactor module.
5. Composite battery bank module.
6. Cargo segment.

The effective basic-mode bill is derived from the live host and part Defs rather
than duplicated numeric XML. At the current authored values this totals:

- Steel: 1820
- Plasteel: 570
- Industrial components: 50
- Advanced components: 8
- Uranium: 30
- Authored construction work: 96000; effective work at the new default 1x
  construction-work setting: 9600

The authoritative values remain the individual Defs. Future balancing changes are
automatically reflected in the aggregate.

## Research / Tech Tree Policy

- From Scratch keeps the current host requirement: Modular Airframe.
- Basic mode requires every prerequisite used by the package. At present this means
  Modular Airframe, Internal Power Bus, and Cargo Bay Engineering.
- The mode never finishes a project. The host designator remains unavailable until
  all package research is complete.
- Existing research projects and prerequisite edges are not merged or rewritten;
  their requirements are combined at the complete-host build gate.
- Dialogue copy explicitly explains that the basic host appears only after all
  included systems are researched.

## Vanilla Build Adaptation

- Patch `BuildableDef.CostList` only for the modular shuttle host while the current
  save is in Basic mode, returning an aggregated cloned list.
- Patch `BuildableDef.IsResearchFinished` only for that host/mode, requiring all
  package prerequisites.
- Patch `StatExtension.GetStatValueAbstract` only for the host's `WorkToBuild`,
  adding the included segment/module construction work.
- Reset vanilla `CostListCalculator` caching when a game starts, loads, or resolves
  the dialogue so one save's mode cannot leak into another save's blueprint cost.

## Final Assembly Policy

- First spawn materializes only the normal empty segment slots.
- If the save selected Basic mode, the installer resolves each authored target and
  executes normal `InstallSegmentCommand` / `InstallModuleCommand` calls in order.
- Because construction was gated by the combined research and paid the combined
  bill, no secondary material reservation or assembly construction order is made.
- New-module runtime initialization, profile invalidation, battery initialization,
  readiness validation, and contextual segment events stay on existing command paths.
- A configuration/install failure logs an explicit error; it must not silently report
  a complete basic shuttle.

## Tutorial Adaptation

- From Scratch copy points players toward the normal assembly/tutorial flow.
- Basic copy explains the all-in-one research, material, and construction tradeoff.
- The completed shuttle still uses normal control, loading, crew, and launch pages,
  so their existing tutorials remain applicable.
- Initial segment installation continues through controller commands, preserving
  existing contextual segment events without a second tutorial framework.

## Migration / Save-Load Risk

- Saves predating the feature continue to resolve silently to From Scratch.
- Version-1 test saves from the superseded queue implementation keep their selected
  mode but discard obsolete per-host automation records.
- The component selection is saved once; built topology persists normally in the
  shuttle assembly state.
- Each host captures a one-shot starter-package construction decision in
  `ShuttleAssemblyState` when it is first created. Completion consumes that pending
  decision, so later launch/arrival respawns cannot retrofit a previously completed
  empty shuttle after the save-level mode changes.
- No holder, cargo, launch, or runtime save label changes.
- Assembly save schema version 3 treats pre-version-3 hosts as already decided with
  no pending starter installation, preserving old completed shuttles conservatively.
- Dynamic build adaptation reads the active save every time and does not rewrite
  `ThingDef.costList`, `ThingDef.statBases`, or research prerequisite lists.
- The obsolete global prompt preference is ignored. Every genuinely new save asks
  once; existing saves retain their already-resolved per-save mode.
- A current-save mode change is rejected while any loaded map contains a shuttle
  host blueprint or construction frame, preventing a paid bill/work total from
  changing midway through vanilla construction.

## Manual Test Matrix

- Every new save: the unnamed AI dialogue appears once after the map becomes playable
  and never replays after choosing.
- Other Settings uses a direct check/cross control for complete-basic mode. Applying
  it changes the active save without reopening the dialogue.
- Toggle modes with no shuttle project in progress: future host designators use the
  new research, bill, work, and completion result immediately; completed shuttles
  remain unchanged.
- Build an empty From Scratch host, switch the save to Basic, then launch and return
  it: the old host remains empty while the next newly constructed host gets the package.
- Toggle modes while a host blueprint or frame exists: application is rejected with
  an actionable message and no other working-copy settings are partially committed.
- From Scratch: host appears after Modular Airframe, uses the original 250 steel / 150
  plasteel / 6 component bill and 3600 effective work at the default 1x setting,
  and finishes with empty assembly slots.
- Basic mode before all three projects: host designator is unavailable.
- Basic mode after all research: designator shows the aggregate bill and 9600
  effective work at the default 1x setting.
- Save/load a basic blueprint and partially supplied frame: material requirements and
  work total remain stable without double counting.
- Finish a basic host: no module construction orders exist; cockpit/pilot, power/
  reactor/battery, and cargo are already installed.
- Verify basic loading UI is available and launch readiness reaches normal crew,
  energy, destination, weather, cooldown, roof, and loading checks.
- Build a second basic host: it receives the same complete package independently.
- Load an established pre-feature save: no dialogue and unchanged scratch behavior.
- Switch between a basic save and scratch save in one application session: cached
  construction costs do not leak between saves.
- Tutorials enabled/disabled: the starter dialogue still appears once for every new
  save; normal page tutorials continue following their existing settings.

## Progress

- [x] Confirmed the user-corrected all-in-one construction semantics.
- [x] Audited vanilla research visibility, blueprint/frame cost reads, cost caching,
  and WorkToBuild reads.
- [x] Audited existing controller command and module runtime initialization paths.
- [x] Replace queue automation with build policy patches and final assembly installer.
- [x] Remove AI naming and update dialogue/tutorial copy.
- [x] Validate build/content/static routes and update handoff.
- [x] Make every new save ask once and remove the obsolete global prompt preference.
- [x] Add a direct, guarded current-save preset toggle to Other Settings.
- [x] Revalidate build/content/static routes and update handoff.
- [x] Polish the English and Simplified Chinese dialogue, research notes,
  setting label, blockers, and completion letter into natural player-facing copy.
- [x] Replace the awkward Chinese term “基础成品机” with the consistent
  player-facing name “基础型穿梭机”.
- [x] Shorten the dialogue footer to the current-save settings route and render
  it as a bold cyan navigation hint in both supported languages.

## Surprises & Discoveries

- Vanilla blueprint and frame material requirements both call
  `BuildableDef.CostListAdjusted`, which caches by BuildableDef/stuff but not by save.
  The mode transition must explicitly reset that cache.
- The host construction Def is also used by launch/arrival infrastructure. A second
  host Def would create unnecessary compatibility risk, so this plan keeps one host
  Def and adapts only vanilla build reads.
- Existing install commands already perform research checks, mutation validation,
  profile reconciliation, and module runtime installation notifications.
- `PostSpawnSetup(false)` is also used after flight arrival. Empty-topology checking
  alone cannot distinguish a newly completed airframe from an older empty shuttle,
  so construction eligibility must be captured and consumed per host.

## Decision Log

- Supersede the earlier queue-autofill interpretation. Basic mode is now one paid,
  research-gated complete building project with immediate final assembly.
- Include part construction work as well as materials so the one-step result does not
  bypass the labor represented by its included systems.
- Keep the AI unnamed; use a role label only.
- Derive aggregate values from authored Defs rather than duplicating balance numbers.
- Use narrow vanilla read patches rather than mutating global Def fields or creating
  a second shuttle host Def.
- Apply the final package only to a completely empty assembly. An existing shuttle
  returning to a map may also receive `PostSpawnSetup(false)` and must never be
  refilled, overwritten, or announced as newly completed.
- Add concise complete-package notes to Modular Airframe, Internal Power Bus, and
  Cargo Bay Engineering descriptions so the dynamic build gate is discoverable in
  the research tree as well as in the starter dialogue.
- Treat the preset as per-save construction policy. The startup dialogue is mandatory
  once for every new save, while later changes use a direct settings toggle.
- Block policy changes during host blueprint/frame construction instead of attempting
  to migrate vanilla material delivery or work progress between two different bills.
- Capture starter-package eligibility on the individual host at true creation and
  consume it after installation. The new-save scenario applicator may explicitly
  schedule the package for hosts spawned before the mandatory dialogue resolves.
- Present the choice as a straightforward build option spoken by an unnamed
  onboard terminal; avoid protocol, delivery, and implementation terminology.
- Use “基础型穿梭机” as the Simplified Chinese option name; it describes the
  installed configuration without implying that the player receives a free finished craft.
- Emphasize the settings-route footer with a local cloned `GUIStyle`, bold font,
  and the existing primary-button text color. Do not embed presentation markup in
  localization strings or mutate the shared Verse text style.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed: 168 XML files parsed, 385 Def-like nodes checked, 193 texture references
  checked, 3072 keyed entries in each supported language, and 0 failures.
- `git diff --check` passed with only repository line-ending conversion notices.
- A focused Def-derived aggregation check produced Steel 1820, Plasteel 570,
  ComponentIndustrial 50, ComponentSpacer 8, Uranium 30, authored WorkToBuild
  96000, and effective default WorkToBuild 9600.
- Focused route scan found only `InstallSegmentCommand` and `InstallModuleCommand`
  in onboarding assembly work; no begin-construction command remains.
- Static lifecycle review added a persisted one-shot per-host decision in AssemblyState
  and consumes it after installation; version-2 and older hosts migrate to no pending
  installation. Launch arrival/respawn therefore cannot retrofit an old empty host.
- Focused route scan found no remaining global prompt preference reads or obsolete
  prompt-toggle localization keys. `StartedNewGame` always creates one pending choice.
- Mode-change application scans vanilla Blueprint and BuildingFrame lister groups before
  changing policy, and rejects before committing the other settings working copy.
- Manual in-game execution of the new-save, Architect visibility, blueprint/frame
  persistence, construction completion, launch/arrival, and tutorial matrix remains
  required because RimWorld was not launched in this environment.
- Footer polish validation: Release build passed with 0 warnings and 0 errors;
  content validation passed all 168 XML files and all 3072 keyed entries in each
  supported language.

## Outcome / Handoff

- The once-per-save RPG dialogue now presents an unnamed shipboard AI and the
  corrected choice between an empty airframe and a complete basic shuttle project.
- Basic mode dynamically combines the package research gate, authored materials,
  and authored construction work without changing global Def fields or creating a
  second shuttle host Def.
- Finishing the host installs cockpit/pilot, power/reactor/battery, and cargo through
  normal controller commands. It creates no assembly construction queue entries.
- From Scratch retains its original Modular Airframe gate, host bill, and empty
  topology; its effective work is now 3600 at the default 1x work multiplier.
- The three relevant research descriptions explain their role in complete-basic-
  shuttle mode, while existing tech costs and prerequisite edges remain unchanged.
- Every new save now shows the choice once. Later changes are made directly with the
  current-save check/cross option in Gameplay settings and never reopen the dialogue.
- Applying a mode change updates future designator research, cost, work, and completion
  behavior immediately. Active host blueprint/frame projects block the transition, and
  completed shuttles retain the one-shot construction decision captured at creation.
- Copy polish now describes the concrete empty-airframe and basic-shuttle outcomes,
  while preserving the unnamed speaker and all existing mechanics. Content validation
  passed with 3072 keyed entries in each supported language.
- The footer now contains only the route for changing the current save's build
  option and is displayed as a centered bold cyan hint instead of muted body text.
