# Tutorial Overlay Phase 1 ExecPlan

## Purpose

Add a minimal Shuttle Control V2 tutorial overlay framework without changing
business behavior. Phase 1 only highlights the header logo on the Main page.

## Scope

- Tutorial target registration and per-frame registry.
- In-dialog tutorial session state, instance-local only.
- IMGUI overlay drawing and input interception.
- Main page header logo target registration.
- Translation keys and csproj includes.

## Progress

- [x] Added tutorial framework classes.
- [x] Integrated Dialog_ShuttleControlV2 stable-page overlay gate.
- [x] Registered the header logo target.
- [x] Added translation keys.
- [x] Ran Release build validation.
- [x] Applied phase-1 input/missing-target follow-up fixes.
- [x] Applied phase-2 input follow-up: ESC skips the active page tutorial
  without closing Shuttle Control V2.
- [x] Added the active overlay ESC hint near the header logo.
- [x] Applied phase-3 header tutorial expansion for the Main page action
  buttons.
- [x] Applied phase-3.5 Header tutorial UX tuning: intro-only guide step,
  tighter button highlights, and ESC hint avoidance.
- [x] Applied phase-4 Main page body tutorial expansion for panel-level
  targets, info-panel tabs, fallback targets, pre-draw UI tab actions, and
  minimum hold timing.
- [x] Applied phase-4 target-rect alignment follow-up: shared rect utility,
  visible-bound clipping at registration, and window intersection after
  highlight padding.
- [x] Applied phase-5A segment-layer tutorial expansion: required segment row
  targets, optional segment row target, and segment/module relationship step.
- [x] Applied phase-5B contextual tutorial event framework for successful
  segment installation events.
- [x] Applied phase-5B safety follow-up: pending contextual event cap, EventID
  dedupe, and selected-segment validation before view-state selection.
- [x] Applied phase-5C contextual module-slot tutorial expansion for
  installed cockpit, power, and cargo segments.
- [x] Applied phase-5C follow-up: optional missing module-slot steps now skip
  only on Repaint, and cold-storage matching recognizes cooling slot IDs.
- [x] Applied phase-6 tutorial persistence and reset entry points: page tutorial
  completion is stored in mod settings, contextual events remain in-memory, and
  reset controls are available from the shuttle gizmo and Settings page.
- [x] Applied phase-7A Settings page tutorial: Settings page panel/button
  targets are registered and a short six-step Settings definition is available
  through the existing multi-page tutorial flow.
- [x] Applied Settings-page layout follow-up: the upper configuration/info area
  now keeps a readable height, the lower settings controls scroll independently,
  and the building-level tutorial reset gizmo was removed.
- [x] Applied phase-7B Crew page tutorial: Crew page panel targets are
  registered and a short five-step Crew definition is available through the
  existing page tutorial flow.
- [x] Applied phase-7C Loading/Cargo page tutorial: stable cargo page panel
  targets are registered and a short six-step Loading definition is available
  through the existing page tutorial flow.
- [x] Applied phase-7D Defense page tutorial: Defense page panel targets are
  registered and a short six-step Defense definition is available through the
  existing page tutorial flow.
- [x] Applied phase-7E Medical page tutorial: Medical page panel targets are
  registered, an eight-step Medical definition is available, and tutorial
  instruction boxes support an optional localized warning line.
- [x] Applied phase-7F PrisonCell page tutorial: PrisonCell page panel targets
  are registered and a short six-step PrisonCell definition is available
  through the existing page tutorial flow.
- [x] Applied phase-7G Processing page tutorial: Processing page panel targets
  are registered and a short six-step Processing definition is available
  through the existing page tutorial flow.
- [x] Applied phase-7H contextual tutorial dedupe and segment-specific copy:
  completed context tutorial keys persist in mod settings, repeated same-kind
  segment install tutorials are suppressed, and segment-installed definitions
  branch by cockpit/power/cargo/weapon/medical/prison/processing/living/support.
- [x] Applied phase-7H capability-source follow-up: segment-installed
  contextual copy and optional module-slot steps now use the installed segment
  Def's `installableModuleTypes` and `moduleSlots` instead of assuming module
  abilities from the segment kind name.
- [x] Applied Main segment-card controls tutorial follow-up: the Main page now
  explains the cockpit segment card action button and passive status indicator
  immediately after the cockpit segment step, and empty segment status glyphs
  now draw as a dash instead of a plus.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings
  - 0 errors
- Follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-2 follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-3 header tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-3.5 UX tuning build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-4 Main body tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-4 target-rect alignment follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-5A segment-layer tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-5B contextual tutorial event build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-5B safety follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-5C contextual module-slot tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-5C tutorial localization XML parsed successfully for English and
  ChineseSimplified.
- Phase-5C follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-6 tutorial persistence build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7A Settings page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Settings-page layout follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7B Crew page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7B Crew tutorial localization XML parsed successfully for English and
  ChineseSimplified.
- Phase-7C Loading/Cargo page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7C Loading tutorial localization XML parsed successfully for English
  and ChineseSimplified.
- Phase-7D Defense page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7D Defense tutorial localization XML parsed successfully for English
  and ChineseSimplified.
- Phase-7E Medical page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7E Medical tutorial localization XML parsed successfully for English
  and ChineseSimplified.
- Phase-7F PrisonCell page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7F PrisonCell tutorial localization XML parsed successfully for English
  and ChineseSimplified.
- Phase-7G Processing page tutorial build passed with the same command.
  - 0 warnings
  - 0 errors
- Phase-7G Processing tutorial localization XML parsed successfully for English
  and ChineseSimplified.
- Phase-7H contextual dedupe and segment-specific tutorial build passed with
  the same command.
  - 0 warnings
  - 0 errors
- Phase-7H contextual tutorial localization XML parsed successfully for English
  and ChineseSimplified.
- Phase-7H capability-source tutorial localization XML parsed successfully for
  English and ChineseSimplified.
- Phase-7H capability-source follow-up build passed with the same command.
  - 0 warnings
  - 0 errors
- Main segment-card controls follow-up passed: `git diff --check`.
- Main segment-card controls follow-up build passed:
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings
  - 0 errors
- Main segment-card controls follow-up content validation passed:
  `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  - Failures: 0

## Decision Log

- Keep tutorial progress instance-local for phase 1; no settings/save data.
- Do not pass tutorial state into page Draw methods. Pages/shared widgets only
  call the static target registration helper.
- Keep the opening-animation clipped preview on the existing render path with
  `allowTutorial=false`, so target registration and overlay drawing only happen
  for stable page contents.
- Input interception is tied to active session/page match, not to whether the
  previous frame already produced button rects.
- Missing-target timeout counts only repaint events so Layout/MouseMove cannot
  skip a step too quickly.
- ESC handling belongs to the overlay input layer. It marks only the current
  page tutorial complete in the dialog-local session and consumes the event so
  the parent dialog does not treat it as a cancel action.
- The ESC hint is overlay chrome, not a tutorial step, so the phase-1 Main page
  definition still contains only the header-logo test step.
- Header tutorial targets are registered from `ShuttleControlV2HeaderLayout`
  using existing layout rectangles. The header drawer does not know whether a
  tutorial is active and does not draw tutorial UI.
- The Main page tutorial now covers only the header strip: logo, load cargo,
  task queue, page switch, and launch.
- A tutorial step with no target is treated as an intro step. The overlay dims
  the full window and draws the instruction box at the requested placement,
  while session target probing treats it as not requiring a target.
- Per-step highlight padding lives on `ShuttleControlTutorialStep`, not in the
  header drawer. Header button steps use tighter padding than large-region
  targets.
- The ESC hint is drawn by a dedicated helper and avoids the current
  instruction box before falling back to clamped safe-area placements.
- Main page body targets are panel-level only. The page and message drawer only
  register rectangles; tutorial state remains in the Tutorial layer.
- `ShuttleControlTutorialPreAction` is limited to view-state tab selection for
  the Main page bottom information panel. It does not execute commands or touch
  gameplay state.
- Fallback target resolution is shared by Session and Overlay so missing
  primary targets do not fork behavior.
- `MinHoldSeconds` disables only the Next action; ESC and Skip Page remain
  immediate and all input is still consumed by the overlay.
- Tutorial target rectangles are registered in the same root coordinate space
  used by the overlay. `ShuttleControlTutorialRectUtility` provides tiny
  offset/intersect/validity helpers, and the registry clips targets to the
  current tutorial window as a safety net.
- Overlay padding now intersects the padded target with the current window
  instead of only clamping its origin, so oversized targets cannot bleed beyond
  the visible Shuttle Control surface.
- Segment-layer tutorial targets are registered from visible rows in the
  left-side segment scroll view by converting scroll-content row rects to root
  coordinates and clipping them to the visible list rect.
- Segment tutorial classification uses read-model slot semantics and existing
  segment kind normalization, not translated UI labels.
- Required cockpit, power, cargo, and optional segment steps fall back to the
  full segment panel if a specific visible row is unavailable.
- Contextual tutorials are triggered from successful `InstallSegmentCommand`
  execution in the controller command boundary, not by diffing read models or
  scanning UI rows.
- The domain-facing event is a generic `ShuttleAssemblyEvent`; UI-specific
  `ShuttleControlTutorialEvent` conversion happens inside the Shuttle Control
  dialog, keeping command handlers independent from the tutorial overlay.
- Segment-installed events are stored in a controller-owned in-memory queue so
  one shuttle cannot receive another shuttle's contextual tutorial event.
- Contextual tutorials do not mark the base Main page tutorial complete and do
  not interrupt an already active tutorial. They queue until the Main page is
  available.
- `MainSelectContextSegment` is a tutorial pre-action that only updates
  `viewState.SelectedSegmentSlotID`; it never installs, removes, or mutates
  assembly/runtime/profile state.
- Contextual event queues are capped at 16 pending entries and deduplicated by
  EventID for the current dialog/session lifetime.
- `MainSelectContextSegment` validates the event segment slot against the
  current read model before updating view-state selection.
- Contextual module-slot targets are registered only from the currently selected
  segment module panel. The page registers rectangles but does not inspect
  tutorial session state or trigger tutorial events.
- Contextual module-slot steps use `SkipIfTargetMissing` so absent or
  unrecognized concrete slot targets are skipped instead of falling back to a
  broad panel and showing misleading copy.
- `SkipIfTargetMissing` advances only during Repaint events so Layout/MouseMove
  cannot skip an optional slot step before target registration stabilizes.
- Module-slot tutorial target classification uses stable slot type IDs only,
  not installed module type IDs, translated labels, tooltips, icons, or
  concrete module defNames.
- Page tutorial completion is persisted through
  `ShuttleControlTutorialProgress` and `CeleTechShuttleModSettings`; Dialog code
  continues to call Session/Overlay and does not write settings directly.
- `ShuttleControlTutorialsEnabled` gates both page tutorials and contextual
  tutorials. `ShuttleControlTutorialsAutoStart` gates only page tutorial
  auto-start, so real install-completion context tutorials can still play while
  tutorials are enabled.
- Contextual tutorial events, pending queues, and EventID dedupe remain
  dialog/session-local and are never written to mod settings or save data.
- Resetting tutorials clears only completed page keys and restores tutorial
  toggles; it does not synthesize historical install events or mutate shuttle
  assembly/runtime/profile state.
- Settings page targets are registered by the Settings page only as rectangles.
  The page does not inspect tutorial session/progress state and does not manage
  tutorial flow.
- Settings page tutorial completion uses the same persisted page-completion
  path as Main, so reset/disable/auto-start settings apply without any
  Settings-page-specific persistence code.
- The Settings page left column is split into a reserved configuration/log
  region and a scrollable controls region. Tutorial targets inside the controls
  scroll view are converted back to root coordinates and clipped to the visible
  controls rect before registration.
- Tutorial reset remains available from the Settings page only; the building
  gizmo reset entry was removed to keep the selected-object gizmo set focused.
- Crew page targets are registered by the Crew page only as rectangles. Crew
  tutorial availability remains governed by the existing page availability
  rules and the persisted page-completion flow.
- Loading/Cargo page targets are registered only from stable page-level
  rectangles. The current Cargo page has no embedded queue or selected-load
  panel, so the Loading tutorial uses visible overview/stat/logistics/message
  panels and fallbacks rather than inventing targets or changing cargo behavior.
- Defense page targets are registered only from stable panel-level rectangles.
  Ammo and fire-control tutorial targets are derived from visible regions inside
  the selected-weapon panel without registering concrete weapon rows, ammo rows,
  buttons, or toggles.
- Medical page targets are registered only from stable panel-level rectangles.
  The Medical page does not inspect tutorial session/progress state and does not
  manage tutorial flow.
- `WarningKey` is a generic optional tutorial-step field. The overlay renders it
  as localized amber instruction text below the body copy, without Medical-page
  special cases and without changing game speed or opening any medical action.
- PrisonCell page targets are registered only from stable panel-level
  rectangles. The page does not inspect tutorial session/progress state, does
  not register concrete prisoner rows or buttons, and does not manage tutorial
  flow.
- Processing page targets are registered only from stable panel-level
  rectangles. The page does not inspect tutorial session/progress state, does
  not register concrete worktable, recipe, job, resource, or action rows, and
  does not manage tutorial flow.
- Contextual segment-installed tutorials now use a semantic context key such as
  `segment-installed:weapon` instead of the per-install EventID for completion
  gating. The EventID dedupe remains for duplicate delivery of the same event.
- Completed context tutorial keys are persisted in mod settings, while pending
  contextual events and seen EventIDs remain dialog/session-local and are not
  saved.
- Resetting tutorials clears both completed page keys and completed contextual
  tutorial keys, but still does not synthesize past install events or inspect
  existing segment state.
- Segment-installed contextual tutorial definitions branch by normalized
  tutorial context kind. Optional/special segment kinds are inferred only from
  the install event payload, not by scanning read models or UI rows.
- Segment-installed contextual tutorial copy and concrete module-slot steps use
  a `ShuttleControlTutorialSegmentCapabilitySummary` built from the installed
  `ShuttleSegmentBaseDef` referenced by the tutorial event's `SegmentDefName`.
  The summary reads `InstallableModuleTypeEnums` and `moduleSlots`/slot type IDs
  as the authority for capabilities.
- The semantic context kind remains only a dedupe and broad routing key.
  Shield, scanner, weapon, cargo cold-storage, production, habitat, and other
  module-specific copy is gated by Def-derived capabilities, not by translated
  labels, tooltips, icons, or segment-kind guesses.
- Support contextual copy is neutral by default. Support segments no longer
  mention shields unless the installed segment Def actually allows a shield
  module slot/type.
- The segment-card controls explanation is a Main-page tutorial step after the
  required cockpit segment row step. It registers a narrow target over the
  visible cockpit row's action rail, falling back to the cockpit row if the
  exact control target is unavailable.
- The action rail status glyph is passive state presentation, not an install
  command. Empty segment slots therefore draw a dash instead of a plus so the
  visual language does not imply clicking it will add a segment.

## Outcome

Completed. Phase 1 provides a Main-page test overlay that highlights the header
logo, blocks underlying input while visible, and supports Next / Skip Page for
the current dialog instance only. Phase-2 follow-up adds ESC-to-skip behavior
and a small localized header-logo hint while keeping progress non-persistent.
Phase 3 expands the Main-page definition to the top header actions only.
Phase 3.5 changes the first step into a centered guide card and tightens the
Header button highlight rectangles without changing page lifecycle or business
logic. Phase 4 extends the Main page tutorial through the panel-level body
areas and bottom information tabs, without adding row-level required-module
highlights or persistent progress. The phase-4 follow-up tightens target
registration and clipping only; it does not add tutorial content.
Phase 5A adds segment-layer explanation steps and row-level segment targets
only; it does not install, remove, preview, or mutate any segment/module state.
Phase 5B adds event-triggered contextual tutorials for real segment installation
completion. The trigger comes from successful install commands, the event queue
is per controller instance and in-memory only, and contextual tutorial pre-actions
remain limited to UI view state.
The phase-5B safety follow-up bounds pending contextual events, deduplicates
EventID values, and avoids selecting a stale segment slot if the current read
model no longer exposes it.
Phase 5C extends segment-installed contextual tutorials to optionally highlight
specific visible module slots for cockpit/control, reactor, battery, cargo, and
cold-storage capabilities. Missing slot targets are skipped without blocking the
overlay or changing gameplay state.
The phase-5C follow-up keeps optional slot skipping tied to Repaint timing and
adds the cooling token to cold-storage slot target recognition.
Phase 6 persists completed page tutorial keys in mod settings, adds tutorial
enable/auto-start settings, and exposes reset actions from the shuttle gizmo and
the Shuttle Control V2 Settings page. Contextual event tutorials remain
in-memory only and are not replayed by reset.
Phase 7A adds the first non-Main page tutorial for Settings. It covers the
Settings navigation panel, configuration entry points, tutorial enable/auto-start
controls, reset control, and right-side information panel without changing
Settings page behavior.
The Settings-page follow-up fixes the left-column layout regression by making
the expanded control list scroll independently, while preserving the in-page
tutorial controls and removing the redundant building gizmo reset entry.
Phase 7B adds the Crew page tutorial as the second non-Main page tutorial. It
covers the Crew overview, humans, mechanoids, animals/entities, and habitat
operations/messages panels without changing Crew page behavior or page
availability.
Phase 7C adds the Loading/Cargo page tutorial. It covers the cargo page
overview, cargo bays/capacity, item statistics, category filtering, loading
operations/logistics, and messages without changing cargo read models, cargo
selection, loading commands, or page availability.
Phase 7D adds the Defense page tutorial. It covers the defense overview, shield
panel, weapon list, selected weapon details, ammunition/reload line, and
fire-control/command region without changing weapon, shield, ammo, fire-control,
interception, command, or page-availability behavior.
Phase 7E adds the Medical page tutorial. It covers the medical overview,
patient list, admission path, patient details, basic treatment, surgery
selection, procedure status, and restriction/message areas. The surgery step
uses the generic warning-line support to remind players to pause before
choosing surgery, without automatically pausing or modifying medical state.
Phase 7F adds the PrisonCell page tutorial. It covers the prison cell overview,
prisoner list, admission/candidate area, prisoner detail context, cell
status/actions panel, and restriction/message area without changing prisoner
admission, release/eject, feeding, tending, transfer commands, page visibility,
or real prison-cell state.
Phase 7G adds the Processing page tutorial. It covers the processing overview,
worktable/processing-module list, current worktable/current-recipe area,
available recipes, queue/input-output context, and status/message area without
changing worktable selection, recipes, processing queues, resource consumption,
product generation, commands, page visibility, or real processing state.
Phase 7H adds semantic dedupe for segment-installed contextual tutorials and
separates their copy by segment kind. Completing or skipping a contextual
tutorial marks only that context key complete, so later installs of the same
kind do not repeat the same onboarding, while reset clears those keys for a
fresh run. The trigger remains the existing successful InstallSegmentCommand
event path; no read-model scanning, UI diffing, command behavior change, or
business-state mutation was added.
The phase-7H capability-source follow-up makes the segment-specific copy safer:
the tutorial now derives module capability from the installed segment Def before
adding concrete module-slot explanations. Support no longer defaults to shield
language, Cargo no longer defaults to cold-storage language, and weapon/power
module explanations are shown only when the corresponding Def capability exists.
The Main segment-card controls follow-up adds a focused tutorial step after the
required cockpit segment explanation. It highlights the right-side action rail
and explains that the upper icon opens segment operations while the lower icon
is only a status indicator. Empty segment indicators now render as a dash rather
than a plus, avoiding the old install-action implication without changing
segment commands, assembly state, runtime state, or tutorial persistence rules.
