# Shuttle Control V2 Bottom Info Panel ExecPlan

## Context

The Shuttle Control V2 bottom message panel currently shows a single shared "system messages" list. This task upgrades that bottom panel into a tabbed information surface while preserving the existing top controls and controller/UI boundaries.

## Scope

- Add first-version read-model support for system messages, launch checklist items, and developer diagnostics.
- Keep system messages as the default bottom panel tab.
- Build launch checklist content from full controller readiness issues, not only profile issues.
- Show developer diagnostics only in Dev Mode.
- Add bounded in-memory lists for system messages and developer/performance diagnostics.
- Avoid gameplay balance, Def, or broad architecture changes.

## Non-Goals

- No new top-right launch alert button.
- No replacement of the existing launch/top-button flow.
- No save-format changes.
- No full profiler rewrite.
- No functional page-jump action routing beyond preserving action fields.

## Progress

- [x] Read existing read models, message drawer, controller readiness, launch validator, and tick profiler.
- [x] Add tab/read-model fields and bounded diagnostic models.
- [x] Add tabbed drawer for System Messages, Launch Checklist, and Developer Diagnostics.
- [x] Feed launch checklist from `BuildAssemblyReadinessIssues()`.
- [x] Add Prison Cell launch-transfer readiness issue if missing.
- [x] Add localization and run validation build.
- [x] Follow-up: route the system-update prepared notice through structured system messages.
- [x] Follow-up: use the shared bottom-message height helper on Crew, Medical, Cargo, Processing, Defense, Prison Cell, and External Modules pages.
- [x] Follow-up: mark first-pass row actions as disabled/reserved and document the legacy message-row fallback.
- [x] Follow-up: increase the V2 window height to 840 and reduce the default bottom-message target height to about 160.
- [x] Follow-up: route Main page layout through the shared bottom-message helper so segment, overview, and module panels regain vertical room.
- [x] Follow-up: compact Medical patient vitals into the summary card and give the Hediff/detail list the reclaimed space.
- [x] Follow-up: sanitize player-facing Launch Checklist/System Message text so slot IDs stay out of normal player tabs.
- [x] Follow-up: localize severity/category badges and the bottom panel summary.
- [x] Follow-up: add Chinese DefInjected labels for the Kun Peng shuttle ThingDef and clamp V2 InitialSize to screen-safe bounds.
- [x] Follow-up: carry slot display keys from XML through assembly snapshots/read models and resolve player labels through a centralized display-name resolver.
- [x] Follow-up: backfill missing slot display metadata on existing runtime slots and switch display-key probing to `Translator.CanTranslate`.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Build output updated `Assemblies/CeleTech_Shuttle.dll`.
- Follow-up passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Layout follow-up passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Localization/readability follow-up passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Checked newly added info-panel keyed entries: English and ChineseSimplified each have 55 matching severity/category/summary/slot keys.
- Display-name resolver follow-up passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Checked `Defs/**/*.xml` parse successfully after adding slot label keys.
- Checked English and ChineseSimplified keyed totals across each language folder remain matched at 1883 keys each, with no missing requested slot/checklist keys.
- Slot metadata follow-up passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- Rechecked `Defs/**/*.xml` parse successfully and English/ChineseSimplified keyed totals remain matched at 1883 keys each.

## Decision Log

- Use transient read/UI caches only for first-version system messages and developer diagnostics; do not persist either list.
- Keep launch checklist rebuilt on each control read-model build.
- Keep the top/header launch controls unchanged. Failed launch-targeting command feedback switches only the bottom info panel to Launch Checklist.
- Reuse existing tick section profiling and record only throttled slow-section diagnostics in memory.
- Keep action buttons in system/checklist rows display-only for this first pass.
- Keep `SystemMessagesSaveMax` as a documented future save-history cap; current history remains runtime-only.
- Use one shared bottom-message layout helper so shorter windows shrink the bottom panel/content split predictably instead of producing negative heights.
- Keep bottom information rows scrollable and reduce the default bottom target height instead of expanding page-specific content math.
- Reuse the existing Medical patient read model semantics; display `FoodPct` as a compact hunger vital without changing medical behavior.
- Keep internal issue identifiers available in Developer Diagnostics and DevMode tooltips, but sanitize normal System Messages and Launch Checklist display strings.
- Use DefInjected, not V2 fallback labels, for the shuttle's build-menu/inspect-pane Chinese label.
- Prefer a target V2 window size of 1200x820, clamped to `Verse.UI.screenWidth/screenHeight - 80` with low-resolution fallback.
- Treat `labelKey`, `shortLabelKey`, and `descriptionKey` as optional display metadata; old XML/save data can omit them and fall back through slot type, default/installed labels, then ordinal labels.
- Keep legacy string cleanup in `ShuttleControlV2MessageBuilder` as a safety net, but route primary slot/module issue display through `ShuttleControlDisplayNameResolver`.
- Backfill only missing display metadata keys on saved runtime slots; existing non-empty saved keys are preserved.
- Keep `ShuttleControlDisplayNameResolver` in `ShuttleControlReadModel.cs` for this small patch to avoid a large file move in an already-active UI/read-model change set.

## Outcome

- Implemented a bottom tabbed information panel with System Messages, Launch Checklist, and DevMode-only Developer Diagnostics.
- System messages are deduplicated by `Code + Category + ReferenceID` and capped at 100 in memory. No save persistence was added.
- Launch checklist now uses full controller readiness plus first-pass launch-validator style blockers for crew, cargo, roof, cooldown, base stored energy, environment, runtime prelaunch, holder transfer, refrigerated cargo, medical, mech, and prison cell readiness.
- Developer Diagnostics show profile issues and bounded runtime/performance diagnostics. They are not written to save data.
- The system-update prepared notice now enters the structured system-message candidate path, so the System Messages tab can display it.
- Row actions are visibly disabled and carry a reserved-action tooltip until page navigation is wired.
- The Main page, common pages, and Medical page now get more vertical space from the smaller bottom panel and taller dialog default.
- Medical overview no longer uses a separate large vitals card; Hediff / injury / status details receive the reclaimed middle-panel space.
- Launch Checklist required segment/module slot issues now show player slot labels or ordinal fallback labels instead of `segment.slot.*` / `module.slot.*`.
- Bottom-panel badge and summary labels now draw through translation keys.
- `CT_ModularShuttleHost` Chinese ThingDef label/description now use 鲲鹏穿梭机 text.
- Segment/module slot XML can now declare display keys; the snapshot/read model carries translated display labels for System Messages, Launch Checklist, and diagnostics rendering.
- The centralized display-name resolver is now the main path for slot issue wording, with raw IDs still available only through Developer Diagnostics, DevMode tooltips, and logs.
- Existing saved segment/module slots receive missing display metadata from their current Def topology during bootstrap/topology repair.
- `CT_Shuttle_InfoPanel_NamedSlot` is now `{0}`; slot label keys provide complete phrases such as "cockpit slot" / "驾驶舱槽位".
- TODO: Action routing from row buttons to target pages remains reserved in the model but disabled in UI.
- TODO: Target-dependent launch checks such as "selected destination too far" still require an active target/quote and remain handled by the actual launch flow.
- TODO: Many older V2 page bodies still contain `this.T(...)` fallback copy; the most visible header/badge/checklist paths were cleaned in this pass.
