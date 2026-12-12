# Shuttle Info Panel Tabs Refactor

## Purpose / Big Picture

Refactor the Shuttle Control V2 bottom-left information panel into three clear views: player-facing current issues, launch-specific diagnostics, and developer-only message history/diagnostics. This keeps normal players away from resolved/history rows while preserving the existing diagnostic history for DevMode.

## Scope

- Rename bottom info tab semantics to Current Issues, Launch Diagnostics, and Developer Diagnostics.
- Add simple issue row data models under `UI/V2/Issues`.
- Add current-issues and launch-diagnostics builders with no UI drawing or command side effects.
- Split the information panel drawing into focused drawer classes.
- Add UI-only issue action routing for page switching and best-effort focus.
- Add Defense-page issue actions for weapon/defense runtime status rows.
- Add higher-value current and launch issue coverage for assembly, power, cargo, refrigeration, defense, medical, and prison-cell read models without scanning the map or touching backends.
- Preserve tutorial target IDs while mapping their behavior to the new tab semantics.
- Add keyed translations for new tab labels, ready states, issue actions, and cargo overload issue text.
- Update explicit project compile includes for new `.cs` files.

## Non-Goals

- Do not implement a complex navigation resolver or provider framework.
- Do not add provider frameworks or issue provider interfaces.
- Do not let issue models hold delegates or UI selection/expanded state.
- Do not mutate cargo backends, `ThingOwner`, `innerContainer`, assembly state, runtime state, or launch state from the panel.
- Do not call `BeginLaunchTargetingCommand` to build UI diagnostics.
- Do not execute cargo, assembly, external module, or launch commands from issue actions; actions are UI navigation only.
- Do not change save/load fields, Scribe keys, Def names, balance, or gameplay behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User request for first-round Shuttle Control V2 information panel refactor.

## Architecture Constraints

- UI reads from read models and snapshots; writes stay behind command/action routers.
- `ShuttleSystemMessageTracker` is history/debug UI state, not player-facing current issue truth.
- Current Issues must be rebuilt from the current read model/snapshot every draw/cache cycle and must not contain resolved rows.
- Launch Diagnostics must reuse side-effect-free readiness/checklist read model data.
- No holder transfer, cargo transfer, launch, rollback, or recovery ownership changes.

## Touched Files

- `plans/SHUTTLE_INFO_PANEL_TABS_EXECPLAN.md`: active execution record.
- `Source/UI/V2/ShuttleControlV2ViewState.cs`: bottom tab enum semantics/default.
- `Source/UI/V2/ShuttleControlV2MessagePanelDrawer.cs`: top-level panel coordinator.
- `Source/UI/V2/Issues/*.cs`: new issue models, builders, and drawers.
- `Source/UI/V2/Issues/ShuttleIssuePlayerTextHelper.cs`: player-facing issue detail and evidence text helper.
- `Source/UI/V2/Issues/ShuttleIssueActionRouter.cs`: UI-only issue navigation router.
- `Source/UI/V2/CargoPage/ShuttleCargoBayListDrawer.cs`: consume cargo bay focus requests and draw temporary highlight.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Segments.cs`: consume segment focus requests and draw temporary highlight.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs`: consume module focus requests and draw temporary highlight.
- `Source/UI/V2/ShuttleControlV2ReadModelCache.cs`: clarify system message tracker as Dev history source.
- `Source/UI/V2/Messages/ShuttleSystemMessageTracker.cs`: clarify Dev-only history responsibility.
- `Source/UI/V2/ShuttleControlV2ModalLauncher.cs`: launch failure tab target.
- `Source/UI/V2/ShuttleControlV2TutorialCoordinator.cs`: tutorial pre-action tab mapping.
- Page files that draw the shared message panel: pass cargo snapshots to the new issue builders.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: new/updated keyed text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: new/updated keyed text.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes.

## Migration / Save-Load Risk

No save/load risk. This task does not add or rename persisted fields, Scribe labels, Def names, holder records, runtime buckets, world objects, skyfaller payload data, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add issue data models, sorting, and side-effect-free builders.
- Verification: New files compile after csproj update.

### Milestone 2

- Action: Split the bottom info panel into current issues, launch diagnostics, developer info, and row drawers.
- Verification: Message panel draw method remains a coordinator and ordinary players cannot select Dev history.

### Milestone 3

- Action: Update tab semantics, launch failure/tutorial mappings, translations, and read-model cache comments.
- Verification: `git diff --check` and Release build.

### Milestone 4

- Action: Add UI-only issue action routing, distinguish row clicks from action clicks, and consume focus requests in cargo/assembly drawers.
- Verification: Release build, diff hygiene, and content validation.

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

Not required for this task; no holder/cargo/launch behavior changed. Manual UI smoke testing should still cover: default Issues tab, Launch Check tab, Dev tab hidden outside DevMode, Dev tab visible in DevMode, and launch failure switching to Launch Check.

## Progress

- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3
- [x] Follow-up patch: removed the dead `fallbackMessages` drawer parameter, fixed narrow-layout rect safety, moved cockpit colonist launch blocking to Launch Check, stabilized IDs, and split loaded/planned cargo overload semantics.
- [x] Second-round display enhancement: added compact/expanded/detail states, issue row selection, detail cards, and reserved action display without adding navigation commands.
- [x] Second-round polish: expanded overlay now cancels when there is not enough vertical space, compact header title widths are clamped, and reserved action row-click behavior is documented for the future action pass.
- [x] Third-round navigation pass: added `ShuttleIssueActionRouter`, made issue actions clickable, routed page switching through view state, and added best-effort cargo/assembly focus highlights.
- [x] Fourth-round polish: converted expanded display into an integrated upward drawer, widened issue rows, removed debug fields from player-facing detail/evidence, and made focus highlights expire cleanly.
- [x] Fourth-round follow-up: narrowed cargo player-detail text to overload/mass issue codes and added indexed `segment.slot.N` fallback labels.
- [x] Fifth-round polish: expanded state now covers the compact panel as a single taller info bar, weapon/defense status actions can open the Defense page, cockpit module naming is distinguished as pilot station/驾驶室 module text, and focus highlights now blink before expiring.
- [x] Compact-state polish: renamed the player tab to Status, moved Expand into the tab/summary row, removed duplicate compact content titles, and added a subtle severity accent line.
- [x] Compact summary polish: renamed the player tab to System Messages, wrapped the top summary in a compact status card, moved the more-count into that card, and raised compact row limits to three.
- [x] Compact summary chip polish: replaced debug-like single-letter summary text with chip badges, hid zero-count chips, and showed Ready when no current issues are present.
- [x] Compact summary follow-up: removed the ambiguous more-count chip, added compact expand tooltips, narrowed Dev tab width, and softened chip backgrounds.
- [x] Local UI polish: removed the visible outer summary-card border while preserving chip badges, widened chip padding/min widths, and clipped the vanilla `ThingFilterUI` bulk button strip in cargo bay config.
- [x] Issue coverage pass: added low-noise current issues for assembly waiting/disabled required modules, internal power, near-capacity cargo, refrigerated cargo at risk, defense runtime state, shuttle-scoped medical patients, and shuttle-scoped prisoners; added launch power diagnostics.
- [x] Issue coverage follow-up: missing medical/prison modules now route to Assembly, near-capacity cargo warning threshold is 95%, shuttle-scoped medical/prison comments were added, and launch defense diagnostics are documented as a future hook.

## Surprises & Discoveries

- The existing bottom tab tutorial target IDs can be preserved while remapping their behavior to the new Current Issues and Launch Check semantics.
- `ShuttleSystemMessageTracker` output was already available on the read model, so the Dev tab can retain history without feeding ordinary player-facing issues through the tracker.
- English duplicate launch keys were cleaned up; content validation now passes.
- `ShuttleControlMetricFormatter.GetCargoCurrentMassKg` intentionally prefers `TotalPlannedMassKg`, so player-facing Current Issues must use `LoadedMassKg` directly when reporting current cargo overload.

## Decision Log

- Current Issues are rebuilt directly from `ShuttleControlReadModel` plus `ShuttleCargoSnapshot`; this avoids resolved/history rows and keeps the tracker as a Dev-only history source.
- Launch Diagnostics convert the existing side-effect-free launch checklist and simple cargo/cooldown snapshot checks into the shared issue row shape.
- First-round issue action buttons are displayed as reserved/disabled UI only. Navigation/focus behavior remains intentionally deferred.
- Cockpit colonist-required is treated as launch diagnostics rather than a persistent Current Issues warning.
- Second-round expanded issue display stayed UI-only with reserved action buttons; third-round actions now perform UI navigation only.
- Insufficient vertical space should close the expanded state instead of reusing the compact rect; the compact panel is too small for a detail-card layout.
- Issue actions now route only to UI state. Open Cargo and Open Loading switch to Loading and optionally focus a cargo bay; Open Assembly switches to Main and optionally focuses segment/module slots; Open Launch switches to Launch Check without starting launch targeting.
- Row selection and action clicks are intentionally separated so future real action behavior does not also trigger row selection.
- Expanded issue display is now anchored directly to the compact panel's top edge so it reads as one upward drawer rather than a separate floating window.
- Player-facing issue details and evidence are built through `ShuttleIssuePlayerTextHelper`; raw code/scope/reference data remains in the Dev history/diagnostic drawers.
- Navigation focus and persistent selection stay separate: focus draws the strong attention highlight and expires after a short tick window, while selected state can remain as the normal UI selection.
- Cargo-category player detail must not imply overload unless the issue code clearly describes overload, mass, or over-capacity; unrelated future cargo issues should fall back to their own title/message.
- Internal `segment.slot.N` references get a weak indexed fallback so ordinary players see a readable slot label even when the display-name resolver cannot resolve the slot.
- Expanded info state uses the compact panel's bottom edge as its bottom edge; it intentionally covers the compact panel so players see one enlarged information bar rather than two stacked panels.
- Weapon/defense runtime or status issues use `OpenDefense`; required/missing/empty slot or module issues still prefer `OpenAssembly` so installation blockers keep their assembly focus behavior.
- Focus highlights store start and end ticks. They draw solid for roughly 120 ticks, blink for roughly 60 ticks, then clear without clearing normal selected state.
- Cockpit segment text remains cockpit/驾驶舱. Cockpit module text is now pilot station module/驾驶室模块 to avoid segment-module ambiguity.
- Compact-state polish is intentionally limited to the bottom bar's collapsed view. Expanded overlay layout, expanded title bar, detail cards, issue builders, action router, and backend behavior remain unchanged.
- The Current Issues enum/name remains unchanged in code; only the player-facing tab label changed to Status/状态.
- Compact content no longer repeats the current tab title. The tab strip owns the title, and the compact list uses a narrow severity-colored accent line instead of another text header.
- The collapsed tab label can continue to use the CurrentIssues code enum while presenting as System Messages/系统消息. This is display language only, not a model rename.
- The compact more-count belongs in the top summary card so the collapsed list can show three issue rows instead of reserving a fourth row for “more”.
- Compact summary tokens are drawn as chips rather than flat text. Error and warning chips have priority; zero-count chips are hidden to keep the status area calm.
- The compact more-count chip was removed because it did not clearly belong to System Messages, Launch Check, or Dev diagnostics. The Expand button is the clear path to the full list.
- Refrigeration risk issues are intentionally skipped in this round because the current snapshot does not expose a reliable “refrigerated bay exists but inactive and cargo at risk” signal.

- Cargo bay config keeps the V2 bulk filter buttons. The brown vanilla `ClearAll`/`AllowAll` row comes from `ThingFilterUI.DoThingFilterConfigWindow`, so the dialog clips only that fixed strip and leaves the vanilla search/tree editor intact.
- Medical and prison-cell issue checks are restricted to shuttle read models/snapshots (`MedicalBay`, `PrisonCell`, and cargo snapshot patient counts). They deliberately do not scan map pawns, colony patients, or map prisoners.
- External module and third-party module issues remain out of scope for this pass; the added issues come from typed core read models and snapshots only.
- Defense runtime issues use the existing weapon bay read model. Page draw calls now pass that model into the message panel so the builders can remain read-only.
- Missing medical bay / prison cell rows are assembly root causes, so their actions route to Assembly. Medical/prison runtime rows still route to their feature pages.
- Near-capacity cargo is a warning only at 95% capacity to avoid making ordinary high-load transport feel like a persistent problem.
- `ShuttleLaunchDiagnosticsBuilder` accepts `ShuttleWeaponBayReadModel` as an intentional future extension point; current launch checks avoid defense runtime status so Launch Check stays launch-specific.

## Outcome / Handoff

- Current state: The bottom info panel now has player-facing Current Issues, Launch Check diagnostics, and Dev-only history/diagnostics.
- Follow-up state: stale fallback message plumbing was removed from the panel drawer API, summary/row layout guards were tightened, stable IDs no longer fall back to localized messages, and loaded/planned cargo overload text is split.
- Second-round state: compact panels show up to two priority rows plus a more count, expanded overlays anchor above the compact panel, and selected issue rows show detail/evidence/reserved action cards.
- Polish state: narrow compact headers avoid negative title widths, and expanded overlay calculation now fails closed when the anchored area cannot fit at least 180px.
- Third-round state: issue detail/row action buttons now execute UI navigation through `ShuttleIssueActionRouter`; cargo bays, segment slots, and module slots can receive temporary focus highlights when the read model provides a usable target.
- Fourth-round state: expanded issue content opens as an attached bottom drawer, row/action/detail widths use more of the compact panel width, regular player detail cards no longer show Raw/Code/Scope/Reference, and cargo/assembly/module focus highlights clear after their focus tick expires.
- Fourth-round follow-up state: generic Cargo issues no longer inherit cargo-overload detail text, and unresolved `segment.slot.N` references display as indexed segment slots instead of falling back directly to Unknown slot.
- Fifth-round state: expanded issue content now replaces the compact panel footprint instead of sitting above it, Defense actions are available for weapon/defense runtime issue rows, pilot station module naming is separated from cockpit segment naming, and cargo/assembly/module focus borders blink before disappearing.
- Compact polish state: the collapsed tab now reads Status/状态, Expand lives in the tab/summary row, collapsed content starts directly with rows or ready/passed text, and a subtle green/blue/yellow/red accent indicates the highest current severity.
- Compact summary state: the collapsed tab now reads System Messages/系统消息, the summary is drawn as a subtle bordered card with colored severity tokens, `+N more`/`还有 N 条` appears in that card, and compact Issues/Launch Check lists can show three rows.
- Compact chip state: the summary now displays chip badges such as Error/Warning/Ready/Launch/+N more, hides zero values, and keeps the Expand button as the protected rightmost control.
- Compact summary follow-up state: the summary now omits remaining-count chips entirely, shows only clear category chips such as Error/Warning/Info/Ready/Launch/Dev, and uses Expand tooltips to explain where the full list is available.
- Local UI polish state: the compact summary no longer has an obvious long outer frame around the chips, chip labels have more horizontal breathing room, and cargo bay filter editors hide the vanilla brown bulk buttons without removing the V2-styled controls.
- Issue coverage state: System Messages now includes more root-cause rows for assembly, power, cargo capacity, refrigerated cargo, defense runtime, and shuttle-scoped medical/prison state. Launch Check now includes side-effect-free power diagnostics alongside the existing checklist/cargo/crew/cooldown checks.
- Issue coverage follow-up state: missing medical/prison modules navigate to Assembly, near-capacity cargo is quieter at 95%, and defense power-low wording now reads as a defense impact from the shared power root cause.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed. `tools\Test-ShuttleModContent.ps1` passed with 0 failures.
- Next step: A future round can add a deliberate navigation target resolver for ambiguous `ReferenceID` values and more precise assembly scrolling.
