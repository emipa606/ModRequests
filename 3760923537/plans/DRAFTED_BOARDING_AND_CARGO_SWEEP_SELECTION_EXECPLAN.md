# Drafted Boarding And Cargo Sweep Selection ExecPlan

## Purpose / Big Picture

Confirm and preserve the modular shuttle's own drafted-colonist right-click boarding path, and add Windows-like left-button sweep selection to the load and unload dialogs. A press on a selectable cargo row establishes either select or clear mode; dragging across additional rows applies the same mode once to every crossed row. Cargo selection must stop the inherited whole-window drag from taking the gesture, while ordinary dragging outside cargo rows remains unchanged.

## Scope

- Verify that a single drafted player colonist receives the shuttle-owned cockpit boarding float-menu option.
- Allow a multi-selection of player colonists to issue one shuttle-owned cockpit boarding command for every currently eligible selected pawn.
- Preserve boarding through `BeginLoadCargoCommand` and the cargo backend; do not restore vanilla transporter mutation.
- After that command succeeds, give drafted right-click selections the same player-ordered `EnterTransporter` job used by vanilla so their drafted think tree cannot suppress boarding.
- Add one small transient UI gesture component for row sweep state.
- Load dialog: sweep-select each crossed row to its current maximum fitting count, or sweep-clear when the gesture starts on a selected row.
- Unload dialog: sweep-select each crossed stack to its available count, or sweep-clear when the gesture starts on a selected row.
- Consume only left-button gestures that start on an available cargo row after existing row controls have had first chance to handle the event.
- Preserve ordinary window dragging outside rows, scrollbar behavior, info buttons, quantity buttons/fields, filters and batch actions.
- Update the existing load/unload header hints in English and Simplified Chinese.

## Non-Goals

- Do not bypass cargo commands, read ports, capacity/mass admission or unloading commands.
- Do not begin actual loading/unloading while sweeping; the gesture edits only the dialog selection model.
- Do not change cargo holders, transporter contents, passenger intent persistence, launch, arrival or rollback behavior.
- Do not make the dialogs resizable or redesign their layouts.
- Do not add a superclass, generic window base, global Harmony input patch or saved UI gesture state.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- RimWorld 1.6 `Verse.Window.InnerWindowOnGUI`: `DoWindowContents` runs before the inherited final `GUI.DragWindow()` call, so a row control can consume its own event without replacing window behavior globally.

## Architecture Constraints

- Float-menu UI may create command intent only; cargo backend/controller retains transporter ownership.
- Sweep selection may mutate only dialog-local selection models/read-model transfer counts already owned by the existing UI flow.
- Actual load/unload writes remain behind the current UI actions and commands.
- The gesture component owns only transient mouse state and is never persisted.
- Existing quantity controls receive events before row sweep admission so exact-count editing remains authoritative.

## Touched Files

- `plans/DRAFTED_BOARDING_AND_CARGO_SWEEP_SELECTION_EXECPLAN.md`: living plan and verification record.
- `Source/UI/ShuttleControl/Shared/V3CargoRowSweepSelectionGesture.cs`: focused transient row-sweep state machine.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailablePanel.cs`: apply sweep ranges through the existing load-selection callbacks.
- `Source/UI/ShuttleControl/Shared/V3CargoUnloadPanelDrawer.cs`: apply sweep ranges to the existing unload selection model.
- `Source/UI/ShuttleControl/Shared/V3CargoUnloadRowDrawer.cs`: expose the existing edit-admission result to its owning panel without duplicating policy.
- `Source/Comps/CompModularShuttle.cs`: route multi-pawn float-menu requests into the shuttle-owned boarding utility.
- `Source/Cargo/ShuttleCockpitBoardingFloatMenuUtility.cs`: filter, snapshot, revalidate and submit eligible selected pawns as one command.
- `tools/Test-ShuttleModContent.ps1`: protect the command-before-job ordering and drafted-only direct-job fallback with a source contract.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new gesture source.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: update existing gesture discovery hints.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: update existing gesture discovery hints.
- `Docs/TECH_DEBT.md`: record implemented/manual-pending interaction status.

## Migration / Save-Load Risk

No Scribe label, persisted field, Def name, holder record, cargo record, runtime bucket or world payload changes. Sweep state exists only for the lifetime of an open dialog. Existing saves are unaffected.

## Implementation Plan / Milestones

### Milestone 1: Verify drafted boarding boundary

- Confirm `CompModularShuttle` owns the float-menu path and does not delegate to vanilla entries.
- Confirm `IsPotentialBoardingPawn` permits `Drafted` colonists and final mutation goes through `BeginLoadCargoCommand`.
- Match vanilla's drafted behavior by issuing `JobDefOf.EnterTransporter` as a player-ordered job only after the cargo command succeeds; do not auto-undraft the pawn.

### Milestone 2: Focused row-sweep gesture

- Track one active left-button gesture, select/clear mode, last filtered row index and already-applied row indices.
- Consume row mouse-down/drag events so inherited `GUI.DragWindow()` cannot move the window for that gesture.
- Apply skipped intermediate rows when a fast pointer move jumps across multiple visible rows.
- End on mouse-up, ignored/cancelled input, or a new unrelated press.

### Milestone 3: Load/unload integration

- Run normal row controls first; only an unconsumed row event may start/continue sweep selection.
- Load sweep uses the existing maximum-fit/clear callbacks, preserving capacity checks and batch undo semantics.
- Unload sweep uses the existing selection model and remains disabled while unloading is active.
- Keep all actual cargo execution behind the existing confirmation buttons and UI action services.

### Milestone 4: Verification and handoff

- Run Release build, content validation and diff hygiene.
- Update hints, technical-debt status, Progress, Decision Log and Outcome.
- Provide a focused in-game mouse/boarding test matrix.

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

1. Draft one player colonist, right-click the modular shuttle, choose the shuttle-owned cockpit-entry option and verify the pawn boards through the normal loading queue.
2. Select multiple drafted colonists, right-click the shuttle and verify the menu reports the eligible count and queues all eligible pawns through one loading command.
3. Mix an unreachable or otherwise ineligible pawn into the multi-selection; verify eligible pawns still queue and the displayed count excludes the invalid pawn. If all selected pawns are invalid, verify the entry is disabled.
4. Fill the shuttle close to capacity and issue multi-boarding; verify an over-capacity group is rejected as one batch rather than partially queued.
5. Verify undrafted single-colonist boarding remains available and critical damage/no cockpit/invalid cargo-region cases remain rejected.
6. In Load Cargo, press an unselected row label and sweep downward quickly; every crossed filtered row selects its maximum fitting count without moving the window.
7. Start on a selected load row and sweep across selected rows; every crossed row clears once without capacity warning spam.
8. Repeat across passenger and cargo tabs, filtered results, partial stacks and a nearly full mass/capacity budget.
9. In Unload Cargo, sweep from an unselected row to select whole crossed stacks, then start on a selected row to clear crossed stacks.
10. Verify load/unload info buttons, quantity buttons, numeric fields, scrollbar, mouse wheel, filters, batch menus and confirmation buttons retain their current behavior.
11. Drag outside the available-row list, including the window edge/header/background, and verify the window still moves normally; a row-origin sweep must never move it.
12. While an unload task is active, verify row sweeping cannot change the locked selection and does not move the window.
13. Confirm actual loading/unloading still begins only from the existing confirmation button and preserves partial stack counts, mass limits and cargo totals without duplication or loss.

No holder, launch, arrival or saved cargo ownership path changes; the cargo portion of this matrix verifies the existing command boundary remains intact.

## Progress

- [x] Confirmed the single-pawn float-menu path is shuttle-owned and permits drafted colonists.
- [x] Confirmed both cargo dialogs inherit whole-window dragging and their available rows currently leave drag events unconsumed.
- [x] Confirmed RimWorld calls `DoWindowContents` before the final inherited `GUI.DragWindow()`.
- [x] Implemented focused row-sweep input state.
- [x] Integrated load and unload selection panels through their existing selection boundaries.
- [x] Completed Release build, content validation, diff hygiene and manual handoff preparation.
- [x] Routed multi-pawn right-click boarding through one shuttle-owned cargo command.
- [x] Re-ran Release build, content validation and diff hygiene for the expanded boarding scope.
- [x] Identified the drafted-only blocker: the modular path created a loading Lord but did not issue vanilla's direct player-ordered boarding job.
- [x] Added the drafted-only direct-job fallback after successful command admission.
- [x] Added a source contract and reran Release build, content validation, release packaging and diff hygiene.

## Surprises & Discoveries

- The requested drafted-colonist shortcut already exists as a modular-shuttle command path; multi-select right-click was intentionally absent until the user expanded the scope.
- The dialogs are not resizable. The reported movement comes from `draggable=true` applying `GUI.DragWindow()` to any left gesture not consumed by a child control.
- Drawing row controls before sweep admission lets their normal `Event.Use()` behavior win. The focused gesture therefore does not need knowledge of quantity/info control geometry.
- A drag event can jump over row ordinals at low frame rates, so applying the inclusive range from the previous row to the current row is required for reliable fast sweeps.
- `BeginLoadCargoCommand` already accepts multiple passenger transferables and performs one aggregate capacity admission, so multi-boarding required no new command or backend mutation path.
- Vanilla multi-boarding filters unreachable/disallowed pawns instead of blocking every valid selected pawn. The shuttle-owned entry mirrors that partial eligibility rule while retaining atomic capacity rejection for the resulting group.
- Vanilla `CompShuttle` calls `TryTakeOrderedJob(JobDefOf.EnterTransporter, JobTag.Misc, false)` from both single- and multi-selection float-menu actions. The modular path only called `TransporterUtility.MakeLordsAsAppropriate`; drafted combat thinking can outrank that Lord duty, which explains why undrafting appeared to be required.

## Decision Log

- 2026-08-08: Keep the existing single-pawn drafted boarding implementation unchanged. Reason: it already replaces the vanilla entry and respects command/cargo ownership boundaries.
- 2026-08-08: Consume only available-row gestures after child controls draw. Reason: this preserves quantity/info controls and leaves window movement outside rows untouched.
- 2026-08-08: Sweep changes selection intent, not cargo state. Reason: actual cargo writes must remain behind confirmation and commands.
- 2026-08-08: Starting on an unselected row selects maximum fit/available; starting on a selected row clears. Reason: one stable mode across the gesture matches paint-selection expectations and avoids per-row toggling ambiguity.
- 2026-08-08: Apply each filtered row ordinal at most once per gesture and fill skipped ordinal ranges. Reason: prevents repeated warning/callback work while preserving fast pointer movement across virtualized lists.
- 2026-08-08: Supersede the earlier multi-pawn non-goal after the user explicitly requested it. Filter invalid selections like vanilla, snapshot eligible pawns for the menu action, revalidate on click, and issue one `BeginLoadCargoCommand`. Reason: this preserves expected multi-select usability without bypassing capacity or cargo ownership.
- 2026-08-08: Add the vanilla-equivalent `CanReach(..., PathEndMode.Touch, Danger.Deadly)` admission to both single and multi boarding. Reason: a pawn that cannot reach the shuttle must not enter a loading queue it can never complete.
- 2026-08-25: Keep `BeginLoadCargoCommand` as the authoritative admission/write boundary, then issue a direct `EnterTransporter` player job only to still-valid drafted pawns after success. Reason: this restores vanilla drafted behavior without auto-undrafting, bypassing capacity checks, or changing ordinary load-dialog/Lord behavior.

## Outcome / Handoff

- Current state: drafted single- and multi-pawn boarding are shuttle-owned and available; drafted right-click orders now start immediately without first leaving drafted mode; load/unload row sweep selection is implemented.
- Multi-boarding behavior: the menu snapshots unique eligible selected pawns and displays their count, revalidates them when clicked, filters pawns that became invalid, and submits the remaining group through one `BeginLoadCargoCommand`. Aggregate capacity failure rejects the whole submitted group.
- Drafted behavior: after that command succeeds, still-valid drafted pawns receive the same player-ordered `EnterTransporter` job used by vanilla. The shuttle does not auto-undraft them, and failed cargo admission never dispatches the direct job.
- Behavior: an unselected starting row establishes maximum-select mode, a selected starting row establishes clear mode, fast jumps fill intermediate rows, and each row is applied once. Quantity/info controls keep priority, while gestures outside available rows continue to reach the draggable window.
- Architecture: the gesture owns only transient mouse state. Load/unload execution remains behind the existing confirmation actions and cargo command/backend boundaries; no save or holder data changed.
- Verification on 2026-08-08:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: PASS after multi-boarding, 0 warnings and 0 errors; all four configured assemblies built.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: PASS after multi-boarding, 177 XML files parsed, 3,475 keys per language, 0 failures.
  - `git diff --check`: PASS; only existing LF-to-CRLF working-copy notices were reported.
- Verification on 2026-08-25:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: PASS, 0 warnings and 0 errors; all four configured assemblies built.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: PASS, including the drafted-boarding command-before-job source contract.
  - `git diff --check`: PASS; only existing LF-to-CRLF working-copy notices were reported.
  - `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package`: PASS, 401 manifest files packaged.
  - Release zip validation: PASS, 429 archive entries scanned, all 22 required runtime entries present, 0 failures.
- Remaining handoff: run the in-game drafted single/multi boarding cases in the manual matrix, plus the existing cargo sweep interaction checks.
