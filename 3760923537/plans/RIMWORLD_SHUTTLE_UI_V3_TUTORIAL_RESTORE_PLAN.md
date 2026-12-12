# V3 Tutorial Restore Plan

## Purpose / Big Picture

Restore the shuttle control tutorial layer on the V3-only UI without bringing back V2 fallback, V2 page state, or LegacyBridge code. V2 tutorial code is historical visual/behavior reference only; V3 owns the target registry, session, progress, and overlay rendering.

## Scope

- Rebuild V3-owned tutorial target registry and overlay plumbing.
- Port neutral tutorial model concepts: definition, step, placement, pre-action, event, progress.
- Keep tutorial drawing/model classes small and single-purpose.
- Reuse existing tutorial localization keys.
- Preserve existing Settings tutorial toggles and reset behavior.

## Non-Goals

- Do not restore `Source/UI/V2`.
- Do not reference `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, or `LegacyBridge`.
- Do not reintroduce fallback routing or V2 page/view state.
- Do not implement full page tutorial definitions in TUTORIAL-01.
- Do not change gameplay, runtime, save/load, cargo, holder transfer, launch transfer, or command behavior.
- Do not add compatibility, fallback, adapter, bridge, or mega-manager classes.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- Historical V2 files from git history are reference only.

## Architecture Constraints

- UI reads through read models/read ports and writes only through existing actions/commands.
- Tutorial overlay may draw and consume overlay input, but must not mutate runtime/gameplay state.
- Tutorial pre-actions may only update V3 UI state such as selected tab, scroll, selected segment, or page-local focus.
- Tutorial target registration is frame-local and V3-owned.
- Tutorial progress uses existing settings fields; no new save labels in TUTORIAL-01.

## Touched Files

- `Source/UI/V3/Shell/Tutorial/*`: V3 tutorial model/session/overlay/target registry.
- `Source/UI/V3/Shell/Composition/ShuttleControlV3DialogComposition.cs`: share one tutorial target registry between pages and overlay.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new tutorial files.
- `plans/RIMWORLD_SHUTTLE_UI_V3_TUTORIAL_RESTORE_PLAN.md`: this plan.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: record tutorial restore progress.
- `Source/UI/ShuttleControl/Shell/Tutorial/Shuttle*TutorialDefinitionBuilder.cs`: V3-owned page tutorial definitions.
- `Source/UI/ShuttleControl/Pages/Main/V3MainSegmentListPanel.cs`: visible segment-row tutorial target registration.
- `Source/UI/ShuttleControl/Pages/Main/V3MainSelectedModulePanel.cs`: visible selected module-slot tutorial target registration.
- `Source/UI/ShuttleControl/Shared/V3SharedMessagePanel.cs`: shared info-panel tab/list tutorial target registration.

## Migration / Save-Load Risk

No new Scribe labels are planned for TUTORIAL-01. The tutorial progress layer continues to use existing settings fields:

- `ShuttleControlTutorialsEnabled`
- `ShuttleControlTutorialsAutoStart`
- `CompletedShuttleControlTutorialPages`
- `CompletedShuttleControlContextTutorials`

## Implementation Plan / Milestones

### TUTORIAL-01: V3 Tutorial Foundation

- Action: implement V3 target registry, progress helper, model classes, session skeleton, overlay drawer skeleton, and composition sharing.
- Verification: forbidden grep, Release build, `git diff --check`.

### TUTORIAL-02: Definition Library Split

- Action: port V2 tutorial steps into small V3 page/context builders.
- Verification: target coverage audit, forbidden grep, Release build.

### TUTORIAL-03: Target Coverage / Chrome Registration

- Action: register header/logo/status/button/info-panel/detail targets missing from current V3.
- Verification: tutorial steps resolve targets in manual UI smoke.

### TUTORIAL-04: Manual Tutorial Smoke

- Action: test first-run page tutorial, settings reset, contextual segment-installed tutorials, ESC/Skip/Next, missing target behavior.
- Verification: RimWorld manual smoke, no red errors.

## Verification Commands

```powershell
rg -n "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2|Fallback|Compatibility|Adapter|Bridge" Source/UI/V3 Source/UI/Common Source/Core -g "*.cs"
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Read current V3 tutorial no-op service and V3 target registrations.
- [x] Read V2 tutorial coordinator/session/overlay/library as historical reference.
- [x] TUTORIAL-01 implementation.
- [x] TUTORIAL-01 verification.
- [x] Reset repair: V3 tutorial reset now clears progress through `ShuttleTutorialProgress.ResetAll()`, invalidates the active `ShuttleTutorialSession`, and reconnects Main/Settings/context definitions through small V3-owned builders.
- [x] Header target repair: Main header now registers logo, status-card, and four command-button tutorial rects from the shared header layout.
- [x] TUTORIAL-02 page definition restore: Crew, Loading/Cargo, Defense, Medical, PrisonCell, and Processing page definitions are split into V3-owned page builders and connected through the provider.
- [x] TUTORIAL-03 Main target repair: required segment row targets, cockpit action/status rail target, optional segment target, selected module-slot targets, and info-panel tab/list targets are registered from current V3 page rectangles.

## Surprises & Discoveries

- V3 already has many tutorial target ids and page target registrations.
- Current V3 overlay service and target service are separate objects; they must share one registry instance.
- Header and info-panel target ids exist but are not all registered yet.
- TUTORIAL-01 compiles with an intentionally empty definition provider, so it does not display tutorial content until TUTORIAL-02 supplies page/context steps.
- Settings reset did clear persisted page/context completion lists, but the overlay still used an empty definition provider; reset therefore had no visible tutorial content to restart.
- Reset also needed an in-memory session invalidation signal so an already open V3 dialog does not continue using stale tutorial state after settings are cleared.
- The `after_bug_fixed` V2 tutorial library had complete non-Main page definitions, but current V3 provider only returned Main and Settings. The missing provider cases made page tutorials appear incomplete even though page target ids and localization keys already existed.
- Current V3 Main page already had pre-actions for optional-segment focus and context segment selection, but only panel-level targets were registered. Row-level and module-slot targets needed restoration from V3 draw geometry.

## Decision Log

- TUTORIAL-01 will not port the full V2 tutorial library. That library is too large and would become a mega class again.
- V3 tutorial progress will reuse existing settings fields instead of adding new persisted data.
- V3 tutorial overlay will consume V3 page identity and page-local state only.
- TUTORIAL-01 keeps tutorial content inactive through `ShuttleTutorialEmptyDefinitionProvider`; this avoids partially restored page tutorials while the target coverage audit is still pending.
- The reset repair starts TUTORIAL-02 narrowly with small builders for Main, Settings, and segment-installed context hints. Remaining page definition parity stays future work rather than recreating one large V2-style library.
- Continue avoiding a single V2-style tutorial library class. Each restored page uses a small builder that only creates tutorial steps and does not read/write runtime, assembly, cargo, holder, launch, or command state.
- Segment and module tutorial targets are classified from stable slot type IDs and slot IDs, not translated labels, icon keys, UI text, or DefDatabase scans.
- Shared message panel target registration is frame-local only. It exposes generic info-panel rectangles for Main tutorial steps without making shared message UI aware of tutorial session/progress.

## Outcome / Handoff

- Current state: TUTORIAL-01 complete.
- Verification: Release build passed with 0 warnings and 0 errors; V2/LegacyBridge grep had no hits; tutorial directory `LegacyBridge|Compatibility|Adapter|Bridge|Fallback` grep had no hits; `git diff --check` passed with existing LF-to-CRLF warnings only.
- Reset repair verification: Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep had no hits. `git diff --check` passed with existing LF-to-CRLF warnings only.
- TUTORIAL-02/TUTORIAL-03 partial restore verification: Release build passed with 0 warnings and 0 errors; forbidden V2/LegacyBridge grep across restored tutorial/Main/shared files had no hits; `git diff --check` passed with LF-to-CRLF warnings only.
- Manual RimWorld smoke: not run / deferred.
- Next step: manual RimWorld smoke for first-run page tutorials, settings reset replay, contextual segment-installed steps, missing optional target skip behavior, and ESC/Skip/Next input capture.
