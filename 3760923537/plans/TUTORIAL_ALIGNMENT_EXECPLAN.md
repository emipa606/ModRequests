# Shuttle Tutorial Alignment

## Purpose / Big Picture

Align the live shuttle tutorials with the current V3 page layouts and runtime behavior. Players should be shown the actual panel or button described by each step, and tutorial text must not promise states, exclusions, or capabilities that the implementation does not provide.

## Scope

- Correct Chinese and English tutorial text that disagrees with current behavior.
- Align prison, processing, medical, cargo, and crew tutorial steps with their current UI targets.
- Normalize the Chinese prison-cell page name to `囚犯牢房`.
- Preserve tutorial page progress keys and existing tutorial enable/auto-start behavior.

## Non-Goals

- Do not change cargo loading or unloading behavior.
- Do not change medical procedure, prisoner, processing, crew, or module runtime behavior.
- Do not change page layout, read models, commands, save/load data, or holder transfer paths.
- Do not refactor tutorial infrastructure or create a larger tutorial manager class.
- Do not remove legacy target IDs merely because a live step no longer uses them.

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
- This ExecPlan

## Architecture Constraints

- Tutorial UI remains read-only and may only register highlight rectangles for existing UI.
- No UI code may write `AssemblyState`, `ShuttleProfile`, `RuntimeState`, cargo holders, or module runtime state.
- Existing page classes retain layout ownership; tutorial builders only define tutorial sequencing.
- Existing text helpers and translation keys remain the only source of player-facing tutorial text.
- Cargo, holder, launch, rollback, and recovery behavior must remain untouched.

## Touched Files

- `Languages/ChineseSimplified/Keyed/ShuttleControlTutorial.xml`: correct Chinese tutorial facts and terminology; add separate entity tutorial text.
- `Languages/English/Keyed/ShuttleControlTutorial.xml`: keep English tutorial text behaviorally equivalent.
- `Languages/ChineseSimplified/DefInjected/ShuttleControlPageDef/CeleTech_Shuttle.xml`: normalize the prison-cell page label.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleLoadingTutorialDefinitionBuilder.cs`: merge duplicate cargo-bay steps.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleCrewTutorialDefinitionBuilder.cs`: give animals and entities separate targets.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttlePrisonCellTutorialDefinitionBuilder.cs`: remove the nonexistent standalone detail step and describe the actual action panel.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleProcessingTutorialDefinitionBuilder.cs`: remove the duplicate/misdirected selected-worktable step.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleTutorialContextKeyUtility.cs`: classify installed segments only by the actual segment taxonomy, not module-role words in Def names.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleContextTutorialDefinitionBuilder.cs`: remove medical, prison-cell, and processing branches from the segment-installed tutorial.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingPage.cs`: correct the semantic selected-worktable target alias.
- `Source/UI/ShuttleControl/Pages/Medical/V3MedicalPage.cs`: stop the broad action-panel fallback from overwriting the exact admission-button target.
- `Source/UI/ShuttleControl/Pages/Medical/V3MedicalAdmissionPanel.cs`: register the admission tutorial target on the actual admission button.

No new `.cs` files are planned, so `Source/CMC_Shuttle_Extension.csproj` does not require a compile include change.

## Migration / Save-Load Risk

No save/load schema changes. Scribe labels, persisted fields, Def names, translation keys already used for progress, runtime buckets, holders, world objects, and launch payloads remain unchanged. The tutorial page progress keys remain unchanged; only the number and content of steps within a page changes.

## Implementation Plan / Milestones

### Milestone 1: Correct tutorial text

- Update Chinese and English text for unload exclusions, medical lists/status, prison operations, living/cargo segment capability, and power-regulator behavior.
- Normalize Chinese prison terminology.
- Verification: compare claims against the current model builders, procedure service, segment Defs, and page controls.

### Milestone 2: Align live tutorial targets

- Merge cargo-bay steps that share one rectangle.
- Split animals and entities into exact targets.
- Remove prison and processing steps that have no distinct current panel.
- Register medical admission on the actual button.
- Correct the selected-worktable legacy alias to the right-side workbench panel.
- Verification: every live builder target maps to the panel or button described by its title/body.

### Milestone 3: Validate

- Check Chinese/English key parity and XML content.
- Review the scoped diff and whitespace.
- Run content validation and a Release build.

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

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended in-game UI checks:

- Open Cargo tutorial and confirm the cargo overview is highlighted once.
- Open Crew tutorial and confirm animals and entities are highlighted separately.
- Open Medical tutorial and confirm admission highlights the `收治病人` button.
- Open Prison Cell tutorial and confirm candidates, held prisoners, and operations each match the text.
- Open Processing tutorial and confirm no step calls the production queue a worktable detail panel.
- Open Unload Cargo tutorial and confirm its warning no longer promises that module supplies are hidden.

## Progress

- [x] Audited live tutorial definitions, target registrations, page drawing, and relevant runtime behavior.
- [x] Milestone 1: correct tutorial text.
- [x] Milestone 2: align live tutorial targets.
- [x] Correct the segment/module hierarchy after review: medical bay, prison cell, and processing remain module concepts.
- [x] Milestone 3: revalidate after the hierarchy correction.

## Verification

- Tutorial localization parity: PASS. Chinese and English each contain 225 tutorial keys; no one-language-only keys.
- Tutorial builder key coverage: PASS. All 186 tutorial keys referenced by the tutorial implementation exist in both languages.
- Chinese escape audit: PASS. No `\uXXXX` sequences were introduced in the changed Chinese tutorial/page files.
- `git diff --check`: PASS. Only existing LF-to-CRLF working-copy warnings were reported.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: PASS. 168 XML files parsed, 3,388 English keys and 3,388 Chinese keys checked, zero failures.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: PASS. Zero warnings and zero errors; runtime assemblies were rebuilt.

## Surprises & Discoveries

- The medical procedure tutorial described waiting and paused states that are not exposed by the current procedure runtime.
- Several old semantic target IDs are aliases for larger current panels.
- The power-regulator tutorial text exists but is not currently added by the power-segment tutorial builder.
- The medical page registered its broad action panel after drawing the admission button, so keeping both registrations would have overwritten the precise button target.
- The segment-installed context classifier inferred medical, prison, and processing “segment kinds” from Def-name text even though these are module roles in the current assembly model.

## Decision Log

- Keep existing translation key names and tutorial page progress keys to avoid unnecessary compatibility churn.
- Remove tutorial steps that have no distinct current UI region instead of inventing a false detail panel.
- Keep legacy target IDs registered where harmless; this task aligns live behavior without a broad tutorial infrastructure cleanup.
- Do not change any runtime behavior to make an inaccurate tutorial statement become true.
- Let the admission panel own the precise admission-button target and keep `MedicalActionButtonsPanel` as the broad fallback for other medical steps.
- Treat only actual segment types as segment tutorial contexts. Do not infer a segment role from medical, prison, or processing words in a Def name.
- Keep module-specific tutorial copy available, but do not invent a module-installed context event in this text-alignment task.

## 2026-08-09 Current-Feature Follow-up

### Purpose / Scope

- Align live tutorials and gameplay guides with current header meters, drafted multi-pawn boarding, cargo row-sweep selection, launch-time processing pause, particle-lance requirements, point defense, and powered surface-shield regeneration.
- Use the existing RimWorld `Window.forcePause` mechanism while a control-console page or contextual tutorial is active. Tutorial sequencing remains based on UI repaint frames and `Time.realtimeSinceStartup`, not game ticks.
- Keep all existing tutorial progress keys and enable/auto-start behavior.

### Non-Goals / Architecture Constraints

- Do not change weapon, shield, cargo, holder, boarding, processing, or launch behavior to fit tutorial text.
- Do not manipulate `TickManager`, overwrite the player's selected time speed, or add a global pause owner.
- Keep pause ownership in the existing `Window`; the tutorial service only exposes read-only active state.
- Do not add a manager, superclass, page-layout change, or direct runtime-state write.

### Touched Files

- `Source/UI/ShuttleControl/Dialog_ShuttleControl.cs`: mirror active tutorial state into window-local `forcePause`.
- `Source/UI/ShuttleControl/Shell/Composition/ShuttleControlDialogComposition.cs`: expose the overlay service's pause request.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleControlTutorialOverlayService.cs`: report whether a page/context tutorial is active.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleMainTutorialDefinitionBuilder.cs`: add the registered header-status target.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleCrewTutorialDefinitionBuilder.cs`: add focused boarding guidance.
- `Source/UI/ShuttleControl/Shell/Tutorial/ShuttleDefenseTutorialDefinitionBuilder.cs`: activate ammo guidance and add point-defense guidance.
- `Source/Presentation/ShuttleSettingsReadModelBuilder.cs`: add current weapon, shield, and processing guide cards.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/CombatTuningSettingDefinitions.cs`: qualify broken-downtime scope.
- `Languages/ChineseSimplified/Keyed/ShuttleControlTutorial.xml`: correct and extend live Chinese tutorials.
- `Languages/English/Keyed/ShuttleControlTutorial.xml`: English equivalents.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: current gameplay guides and shield-setting scope.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English equivalents.

No new `.cs` files are planned, so no project include change is required. No Scribe label, persisted field, Def name, runtime bucket, holder record, or launch payload changes. Manual holder/cargo/launch transfer matrix is not required because only explanatory text and window-local tutorial pausing change.

### Milestone / Verification

- [x] Re-audited active builders, target registrations, current runtime behavior, and tutorial timing sources.
- [x] Confirmed hold timing and missing-target handling use unscaled real time and UI repaint frames; game ticks are not required.
- [x] Correct tutorial claims and add focused current-feature steps using existing targets.
- [x] Add control-console `forcePause` parity with load/unload tutorial dialogs.
- [x] Validate Chinese/English key parity, builder coverage, XML content, whitespace, and Release build.

Follow-up verification:

- Tutorial builder key coverage: PASS. All 189 referenced tutorial keys exist in both languages.
- `git diff --check`: PASS. Only repository-wide LF-to-CRLF working-copy warnings were emitted.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: PASS with zero warnings and zero errors; main, integrations, CE, and particle-lance assemblies rebuilt.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: PASS. 177 XML files parsed, 3,494 English keys and 3,494 Chinese Simplified keys checked, zero failures.

### Surprises / Decisions

- Load and unload tutorials already set `Window.forcePause` dynamically. The control-console page/context path is the missing case.
- Resetting tutorial progress also re-enables tutorials and auto-start, so its existing replay claim is valid and should not be changed.
- Pause state follows an active tutorial and also predicts an uncompleted auto-start page before its first draw, matching the load/unload dialog behavior. Completing or skipping removes only this window's force-pause request and lets RimWorld restore the prior effective time state.

## Outcome / Handoff

- Current state: tutorial copy, concept hierarchy, live highlight targets, and gameplay-guide cards are aligned for the audited current features.
- Changed behavior: the control-console window now requests RimWorld's normal force-pause while a page or contextual tutorial is active; operation-window tutorials retain their existing equivalent behavior. Header meters, boarding, cargo sweep selection, launch-time processing pause, particle-lance requirements, ammunition, point defense, and powered Surface Shield recovery are now documented.
- Unchanged behavior: no weapon, shield, cargo, holder, boarding, launch, processing, save/load, or command behavior changed. No global pause state or direct time-speed mutation was added.
- Verification: localization parity, 189 referenced tutorial keys, whitespace, 177 XML files, content contracts, and the Release build all passed.
- Remaining risk: visual placement, window force-pause restoration, and long-text wrapping must be confirmed in game because the RimWorld tutorial overlay cannot be exercised by repository validation scripts.
- Next step: reset tutorials, start at speed 3, and run the main/Crew/Defense/load/unload/Processing checks; confirm time resumes at speed 3 after finishing or skipping each guide.
