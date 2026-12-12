# UI V3 Fallback Retirement ExecPlan

> Active source of truth as of 2026-06-02. This plan supersedes the earlier
> V3 incremental-adapter, post-boundary hygiene, and compatibility-retention
> plans. V3 is no longer an experimental shell with V2 fallback. V3 is the only
> control UI target, and V2 fallback must be retired.

## 0. Decision

The project direction is now:

```text
V3 is the only shuttle control UI.
V2 fallback is not retained.
LegacyBridge is a temporary deletion target, not a stable architecture layer.
V2 code may be mined for behavior parity, then moved/renamed into UI/Common or
UI/V3. Do not preserve V2 as an executable fallback path.
```

Any older plan text that says to keep V2 fallback, keep `UseV3ControlUI`
default `false`, keep `Dialog_ShuttleControlV2`, add V2 adapters, move more
code into `LegacyBridge`, or postpone fallback deletion is obsolete.

## 1. Current static baseline

Static scan from the current source package:

| Metric | Current value | Retirement target |
|---|---:|---:|
| `Source/UI/V2` `.cs` files | 0 | 0 |
| `.csproj` `UI\\V2` compile includes | 0 | 0 |
| `Source/UI/V3/LegacyBridge` `.cs` files | 0 | 0 |
| `UI.V2` references under `Source/UI/V3` | 0 | 0 |
| Core/settings V2-entry/fallback routing hits | 2 inert `UseV3ControlUI` Scribe compatibility reads | 0 routing hits |

The first code PR must make these numbers monotonically decrease. Do not accept
PRs that improve compatibility structure while increasing or preserving V2
fallback ownership. The two remaining `UseV3ControlUI` source hits are
deprecated load-only save compatibility and must not affect routing.

## 2. Hard constraints for every PR

### Required

- `OpenControlUI(...)` must become V3-only.
- V3 open failure must log/reject, never fall back to V2.
- Quick actions must open V3 modal/dialog/action paths only.
- V3 pages, state, shell, and shared dialogs must not reference `UI.V2`.
- `Source/UI/Common` must remain neutral and must not reference `UI.V2` or
  `UI.V3`.
- Any still-needed V2-era implementation must be moved or rewritten into
  `Source/UI/Common` or `Source/UI/V3` with neutral/V3 names.
- Any moved `.cs` file must be updated in `Source/CMC_Shuttle_Extension.csproj`.
- Each source PR must run `git diff --check` and a Release build when the local
  environment supports it.

### Forbidden

- Do not add new `Fallback`, `Compatibility`, `LegacyBridge`, `V2Adapter`, or
  `ToLegacyV2Page` layers.
- Do not keep `UseV3ControlUI` as a runtime route selector.
- Do not add a dev gizmo or debug command that opens `Dialog_ShuttleControlV2`.
- Do not keep V2 page identity as an accepted V3 dialog/page input.
- Do not move ordinary V3 composition into `LegacyBridge`.
- Do not hide V2 ownership by renaming wrappers while still constructing V2
  pages/dialogs/routers underneath.
- Do not combine this retirement work with gameplay behavior changes.

## 3. Ownership target

```text
Source/UI/Common
  Neutral presentation helpers, draw utilities, text/tooltip helpers,
  reusable read-model helpers, icon/paint/research invalidation services once
  neutralized. No UI.V2 or UI.V3 references.

Source/UI/V3
  The only active shuttle control UI. Owns dialog/window lifecycle, shell,
  state, page identity, page registry, read-model hub, page frame, global
  chrome, V3 pages, V3 shared dialogs, and V3 modal/action entry points.

Source/UI/V2
  Deleted by PR-FB-08. No runtime entry, no fallback guarantee, no source tree,
  and no project compile includes remain.

Source/UI/V3/LegacyBridge
  Temporary deletion queue only. No new files. Existing files must be retired
  by replacing V2 delegation with V3/Common implementations, then deleting the
  directory.
```

## 4. PR sequence

### PR-FB-00: Plan reset and guardrails

Scope: docs-only.

Required changes:

- Mark old V3 adapter/fallback plans as superseded.
- Make `UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md` the active plan.
- Update migration boundary/checklist docs to state that fallback is deleted, not
  retained.
- Update smoke checklists to test V3-only behavior and absence of V2 fallback.

Acceptance:

```bash
git diff --check
rg -n "keep .*V2 fallback|retain.*V2 fallback|UseV3ControlUI default remains false|OpenControlUIV2|OpenShuttleControlV2FallbackForDev" \
  plans/UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md \
  plans/UI_V3_Refactor_Plan.md \
  plans/RIMWORLD_SHUTTLE_UI_V3_DE_V2_ARCHITECTURE_PLAN.md \
  plans/RIMWORLD_SHUTTLE_UI_ARCHITECTURE_REFACTOR_MASTERPLAN.md \
  Docs/UI/V3MigrationBoundary.md \
  Docs/UI/V3MigrationChecklist.md
```

Expected: no active-plan matches except grep commands documenting deletion
checks.

### PR-FB-01: Make V3 the only control UI entry

Scope: routing/settings/core entry only.

Required code work:

- Change `CompModularShuttleCore.OpenControlUI(...)` to always open V3.
- Delete `OpenControlUIV2(...)`.
- Delete `OpenShuttleControlV2FallbackForDev(...)` and any dev gizmo using it.
- Delete `FindOpenControlDialogForHost()` if it only serves V2 dialogs.
- Remove the `ShouldUseV3ControlUI()` route decision.
- Remove normal runtime use of `UseV3ControlUI`; if save compatibility needs the
  field, load it as ignored/deprecated data only.
- Remove settings UI/read-model rows that expose the V3 toggle.
- Remove `ToLegacyV2Page()` usage from core routing.
- When V3 controller/composition is unavailable, show a reject/log message and
  return. Do not construct V2.

Acceptance grep:

```bash
rg -n "OpenControlUIV2|OpenShuttleControlV2FallbackForDev|FindOpenControlDialogForHost|Dialog_ShuttleControlV2|ShouldUseV3ControlUI|ToLegacyV2Page|UseV3ControlUI" Source -g "*.cs"
```

Expected after this PR: no routing hits. A deprecated settings field hit is
allowed only if it is load-only and cannot affect UI routing.

Manual smoke:

- Normal shuttle control gizmo opens V3.
- Opening the control UI twice refocuses or behaves as V3 currently does; it must
  not open V2.
- Missing controller/composition reports an error/reject and does not open V2.

### PR-FB-02: Convert quick actions to V3-only

Scope: building/comp quick action paths.

Status: completed for quick-action modal entry replacement on 2026-06-02.

Required code work:

- Replace `OpenQuickLoadCargoWindow()` V2 modal launcher usage with V3 load cargo
  modal composition.
- Replace `OpenQuickLaunchFlow()` V2 modal launcher usage with V3 launch flow or
  direct V3 launch targeting command path.
- Replace `OpenQuickPassengerUnloadDialog()` with a native V3 crew unload
  selector/action path.
- Delete `OpenQuickModal(...)` if it exists only to construct
  `ShuttleControlV2ModalLauncher`.
- Delete all `ShuttleControlV2ModalLauncher` use from non-`UI/V2` code.

Acceptance grep:

```bash
rg -n "ShuttleControlV2ModalLauncher|OpenQuickModal|Dialog_ShuttleControlV2" Source/Core Source/Presentation Source/UI/V3 -g "*.cs"
```

Expected: no hits outside files scheduled for immediate deletion under
`Source/UI/V2`.

Manual smoke:

- Building quick load opens V3 load cargo modal.
- Building quick launch starts the V3 launch flow.
- Building quick passenger unload opens V3 unload flow.

Completion notes:

- `CompModularShuttleCore.OpenQuickLoadCargoWindow()` now opens
  `ShuttleCargoLoadV3ModalLauncher.OpenLoadCargoWindowV3(...)`.
- `CompModularShuttleCore.OpenQuickLaunchFlow()` now opens
  `ShuttleLaunchV3ModalLauncher.OpenLaunchTargetingV3()`.
- `CompModularShuttleCore.OpenQuickPassengerUnloadDialog()` now opens the V3
  crew unload launcher.
- `V3CrewLegacyUnloadDialogBridge` was removed and the V3 Crew page now uses
  the same V3 crew unload launcher for colonist unload and mech ejection.
- Remaining quick-action debt: `ShuttleQuickActionGizmoProvider` still lives
  under `Source/UI/V2`, but it only builds gizmos and no longer routes quick
  actions through V2 modal/window infrastructure.
- Remaining modal debt outside PR-FB-02: V2 modal classes remain under
  `Source/UI/V2` as fallback class definitions, and other V3 LegacyBridge dialog
  launchers still exist for later PR-FB-03 through PR-FB-07 work.

### PR-FB-03: Retire V2 page identity and V2 view-state sync

Scope: page identity, state, page menu, tutorial state.

Required code work:

- Delete V3 APIs accepting `ShuttleControlV2Page`.
- Delete `ShuttleControlPageIdLegacyAdapter` and all `ToLegacyV2Page`/legacy page
  mapping paths.
- Delete `ShuttleControlV3LegacyViewStateBridge` and
  `IShuttleControlV3LegacyStateSync` after state callers are V3-native.
- Make page menu and page availability use `ShuttleControlPageId`,
  `ShuttleControlV3State`, and V3 read models only.
- Move tutorial target lookup to V3/Common without V2 page enum/view state.

Acceptance grep:

```bash
rg -n "ShuttleControlV2Page|ToLegacyV2Page|ToLegacyPage|LegacyViewState|ShuttleControlV2ViewState|ShuttleControlPageIdLegacyAdapter" Source/UI/V3 Source/Core -g "*.cs"
```

Expected: no hits.

### PR-FB-04: Neutralize V2-era shared services

Scope: services that are useful but incorrectly owned/named as legacy.

Move or rewrite these into `UI/Common` or `UI/V3` with neutral/V3 names:

- Boot animation service and port.
- Icon registry/service.
- Paint preview provider/cache/drawer service.
- Research invalidation/fingerprint service.
- Tutorial target service.

Delete the corresponding `ShuttleLegacy*` and `*Compatibility` wrappers once the
new service is wired.

Acceptance grep:

```bash
rg -n "ShuttleLegacy|Compatibility|LegacyBridge" Source/UI/V3/Shell Source/UI/V3/State Source/UI/V3/Pages Source/UI/V3/Dialog_ShuttleControlV3.cs -g "*.cs"
```

Expected: no hits in the V3 normal path.

### PR-FB-05: Replace remaining V2 dialogs with V3/Common dialogs

Scope: dialog launchers and modal flows still opening `Dialog_...V2`.

Status: complete as of 2026-06-02. V3 normal-path dialog launchers now open
V3-owned dialogs only.

Known candidates to audit and replace:

```text
Dialog_ShuttleAutoWorkTableProductionPolicyV2
Dialog_ShuttleHabitatJoyConfigV2
Dialog_ShuttleMedicalAdmitPatientV2
Dialog_ShuttlePerformanceSettings
Dialog_ShuttleCombatTuningSettings
Dialog_ShuttlePaintSettings
V3CrewLegacyUnloadDialogBridge
ShuttleProcessingLegacyDialogLauncher
ShuttleCrewLegacyDialogLauncher
ShuttleMedicalLegacyDialogLauncher
ShuttleSettingsLegacyDialogLauncher
```

Required code work:

- Move/rewrite each still-needed dialog to `Source/UI/V3/Shared`,
  `Source/UI/V3/Pages/<Page>`, or `Source/UI/Common` as appropriate.
- Rename classes to V3/neutral names when they remain active.
- Delete legacy dialog launcher classes after replacement.

Acceptance grep:

```bash
rg -n "Dialog_.*V2|LegacyDialogLauncher|LegacyUnload|V3CrewLegacyUnloadDialogBridge" Source/UI/V3 Source/Core -g "*.cs"
```

Expected: no hits.

### PR-FB-06: Retire tutorial target/overlay LegacyBridge debt

Scope: remove the last V3 normal-path tutorial dependency on the V2 tutorial
target registry/model.

Status: complete as of 2026-06-02. V3 tutorial target registration is
intentionally inert until a V3 tutorial renderer owns target consumption.

Required code work:

- Replace `ShuttleLegacyTutorialTargetService` with a V3-owned tutorial target
  service under `Source/UI/V3/Shell/Tutorial`.
- Do not reference `UI.V2`, `ShuttleControlV2*`, the V2 tutorial target
  registry, or the V2 overlay model from the V3 tutorial service.
- Delete `Source/UI/V3/LegacyBridge/Tutorial/ShuttleLegacyTutorialTargetService.cs`
  and remove its `.csproj` compile include.
- Delete `Source/UI/V3/LegacyBridge` if it becomes empty.

Acceptance grep:

```bash
rg -n "ShuttleLegacyTutorialTargetService|LegacyBridge|UI\.V2|ShuttleControlV2|TutorialCompatibility|TutorialAdapter|TutorialBridge|IShuttleControlV3TutorialTargetService|ShuttleControlV3TutorialOverlayService" Source/UI/V3 Source/Core -g "*.cs"
```

Expected: only V3-owned tutorial service/overlay hits, with no `UI.V2`,
`ShuttleControlV2*`, or `LegacyBridge` normal-path dependency.

### PR-FB-07: V3-only static closeout and V2 deletion readiness audit

Status: complete as of 2026-06-02.

Scope: prove `Source/UI/V2` isolation and remove trivial stale non-V2 residue
without deleting the V2 tree yet.

Required code work:

- Find all references from outside `Source/UI/V2` into `Source/UI/V2`.
- Count all files under `Source/UI/V2`.
- Count all `UI\\V2` compile includes in `Source/CMC_Shuttle_Extension.csproj`.
- Classify outside V2 references as delete-now stale, move/rename needed,
  intentionally retained non-UI dependency, or false positive string/doc text.
- Remove only trivial stale non-V2 residue.

Acceptance grep:

```bash
rg -n "UI\.V2|ShuttleControlV2|Dialog_ShuttleControlV2|Dialog_.*V2|ShuttleControlV2Page|ShuttleControlV2ViewState|ShuttleControlV2ModalLauncher|OpenControlUIV2|UseV3ControlUI|ToLegacyV2Page" Source -g "*.cs"
```

Expected: hits outside `Source/UI/V2` are zero except explicitly justified inert
`UseV3ControlUI` save compatibility.

### PR-FB-08: Delete `Source/UI/V2`

Status: complete as of 2026-06-02.

Scope: final V2 source removal.

Required code work:

- Delete `Source/UI/V2/**` after all active references are gone. PR-FB-07
  found the tree isolated and ready; current inventory is 254 files.
- Remove every `UI\\V2` compile include from `Source/CMC_Shuttle_Extension.csproj`.
  PR-FB-07 counted 254 matching includes with no missing-file mismatch.
- Remove V2-only localization/settings labels that only existed for the deleted
  toggle or deleted fallback paths.
- Update docs/checklists to stop referring to V2 smoke or V2 fallback.

Acceptance grep:

```bash
test ! -d Source/UI/V2
rg -n "UI\\V2" Source/CMC_Shuttle_Extension.csproj
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|V2Page|UseV3ControlUI|LegacyBridge|ToLegacyV2Page" Source -g "*.cs"
```

Expected: no V2 UI/source/include hits. If `UseV3ControlUI` remains, the only
allowed hit is the inert deprecated Scribe compatibility read and it must be
explicitly justified.

### PR-FB-09: V3-only smoke and closeout

Scope: manual smoke, build, documentation closeout.

Required validation:

- Release build passes.
- `git diff --check` passes.
- V3-only smoke checklist passes.
- No normal route can open V2.
- No active doc instructs Codex to keep V2 fallback.

Manual smoke minimum:

- Open/close V3 through normal shuttle control entry.
- Switch all V3 pages repeatedly.
- Open V3 load cargo, queued load, cargo quantity unload, cargo bay config, and
  cargo bay contents dialogs.
- Use quick load, quick launch, and quick passenger unload.
- Use representative actions on Main, Crew, Defense, Medical, PrisonCell,
  Processing, ExternalModules, and Settings.
- Confirm no red errors.

### PR-FB-10: Post-retirement neutral rename

Scope: naming only, after V2 fallback, `Source/UI/V2`, and
`Source/UI/V3/LegacyBridge` have been deleted and the V3-only control UI has
passed build and smoke validation.

Required code work:

- Rename `Source/UI/V3` to `Source/UI/ShuttleControl`.
- Rename active `V3*` class names to final neutral `ShuttleControl*` names.
- Update namespaces, explicit `.csproj` compile includes, localization comments,
  and docs that refer to the temporary V3 path/name.

Non-goal:

- Do not perform this rename while V2 fallback or LegacyBridge still exists.
  The `V3` name remains temporary until the deletion phases are complete.

## 5. Global guard commands

Run these before closing each PR and record the result.

```bash
rg -n "OpenControlUIV2|OpenShuttleControlV2FallbackForDev|FindOpenControlDialogForHost|Dialog_ShuttleControlV2|ShuttleControlV2ModalLauncher|ToLegacyV2Page|UseV3ControlUI" Source -g "*.cs"
```

```bash
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|V2.*Adapter|LegacyBridge|ShuttleLegacy|Compatibility" Source/UI/V3 Source/Core Source/Settings Source/Presentation -g "*.cs"
```

```bash
rg -n "UI\\V2" Source/CMC_Shuttle_Extension.csproj
```

```bash
rg -n "UI\.V2|UI\.V3" Source/UI/Common -g "*.cs"
```

Final target:

```text
No active V2 UI entry.
No V2 fallback.
No LegacyBridge.
No UI/V2 compile includes.
No Source/UI/V2 directory.
V3 is the only control UI.
```

## 6. PR-FB-01 execution record

### Progress

- [x] Read the active V3 fallback-retirement plan and related V3 architecture
  reset plans.
- [x] Ran the required pre-change routing grep and recorded the current V2
  routing/settings hits.
- [x] Removed the normal `UseV3ControlUI` runtime route decision from
  `CompModularShuttleCore`.
- [x] Removed the normal/dev V2 control UI entry methods from
  `CompModularShuttleCore`.
- [x] Removed settings UI/read-model rows that exposed the V2/V3 control UI
  mode.
- [x] Kept the old `UseV3ControlUI` Scribe label as ignored compatibility data
  only.
- [x] Recorded that V3 naming remains temporary until V2 fallback and
  LegacyBridge are deleted, with a future post-retirement rename phase.

### Verification

- Pre-change routing grep had 46 hits. Post-change routing grep had 16 hits.
  Remaining hits are: the ignored `UseV3ControlUI` Scribe label in settings,
  PR-FB-02 quick action `ShuttleControlV2ModalLauncher` paths, existing
  `Source/UI/V2` class definitions, and existing V3 LegacyBridge page mapping
  scheduled for later PRs. No remaining hit is a normal `OpenControlUI(...)`
  route to V2.
- Ran the requested V3 dependency grep. It returned exit code 1 because
  `Source/UI/ShuttleControl` does not exist yet and the command also scans all
  of `Source`. Relevant V3 normal-path dependencies still remain in
  `Dialog_ShuttleControlV3`, `ShuttleControlV3Host`,
  `ShuttleControlV3DialogComposition`, and `Source/UI/V3/LegacyBridge`; these
  are scheduled for PR-FB-03 through PR-FB-07.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- V3 is now the only normal shuttle control UI entry. If V3 construction fails,
  the code logs and rejects visibly instead of constructing V2.
- Quick action modal paths that still use `ShuttleControlV2ModalLauncher` remain
  in place for PR-FB-02; this PR only retires the normal control UI entry and
  player-facing mode setting.
- `Source/UI/V3` and `V3*` naming remains temporary. Neutral naming is deferred
  until the post-retirement rename phase after V2 fallback and LegacyBridge are
  deleted.

### Outcome

- PR-FB-01 complete. The normal shuttle control UI entry is V3-only, the V2
  fallback/dev control entry is removed, the player-facing V2/V3 setting is
  removed, and the old persisted `UseV3ControlUI` label is inert compatibility
  data only.

## 7. PR-FB-02 execution record

### Progress

- [x] Ran the required pre-change quick-action grep.
- [x] Replaced quick load with the existing V3 cargo load modal launcher.
- [x] Replaced quick launch with the existing V3 launch targeting launcher.
- [x] Added a V3 crew unload selector/dialog/launcher for colonist unload and
  mech ejection using V3 crew read models and common crew action interfaces.
- [x] Replaced the V3 Crew page unload dialog action with the V3 launcher.
- [x] Removed `V3CrewLegacyUnloadDialogBridge` and its compile include.
- [x] Added explicit `.csproj` compile includes for the new V3 unload files.

### Verification

- Required quick-action grep after PR-FB-02 has no
  `ShuttleControlV2ModalLauncher`, `OpenLoadCargoWindowV2`,
  `OpenLaunchFlowV2`, `ShuttlePassengerUnloadDialogLauncher`, or
  `Dialog_ShuttlePassengerUnloadSelector` hits in `Source/Core` or
  `Source/UI/V3`. Remaining hits are V3 quick-action method names, the new V3
  crew unload dialog, V3 cargo quantity unload, and `Source/UI/V2` fallback
  class definitions.
- Required dependency grep after PR-FB-02 has zero
  `ShuttleControlV2ModalLauncher` hits in `Source/Core` and `Source/UI/V3`.
  Remaining `UI.V2`/`LegacyBridge`/`Compatibility`/`Adapter` hits are existing
  boot/page/dialog compatibility debt outside quick-action modal routing.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- The quick load and launch paths reuse existing V3 modal launchers rather than
  adding another wrapper layer.
- The passenger/mech unload selector was recreated as V3 UI because the existing
  V3 Crew page and quick action path both needed a non-V2 dialog path.
- Cargo backend, holder transfer, launch transfer, save/load, cache, and
  gameplay runtime systems were not changed.
- `Source/UI/V3` and `V3*` names remain temporary; PR-FB-10 stays the future
  post-retirement naming cleanup.

### Outcome

- PR-FB-02 complete. Normal quick load, quick launch, and quick passenger unload
  no longer call V2 modal/window infrastructure.
- Remaining modal debt is explicitly deferred to later fallback-retirement PRs:
  V2 UI source remains compiled, other V3 LegacyBridge dialog launchers remain,
  and `ShuttleQuickActionGizmoProvider` still lives under `Source/UI/V2` even
  though its actions now dispatch to V3/core methods.

## 8. PR-FB-03 execution record

### Progress

- [x] Ran the required pre-change page identity/view-state grep.
- [x] Removed V3 dialog APIs that accepted `ShuttleControlV2Page`.
- [x] Deleted `ShuttleControlPageIdLegacyAdapter` and removed all
  `ToLegacyV2Page` / V2 page-id conversion use from the V3/Core normal path.
- [x] Deleted `ShuttleControlV3LegacyViewStateBridge` and
  `IShuttleControlV3LegacyStateSync`.
- [x] Deleted `ShuttleControlV3PageMenuCompatibility`.
- [x] Added `ShuttleControlV3PageNavigation` as the V3-native page menu and
  page-availability owner.
- [x] Made V3 page menu and availability operate on `ShuttleControlPageId`,
  `ShuttleControlV3State`, `ShuttlePageRegistry`, V3 page defs, and
  `ShuttleControlReadModel.PageAvailability`.
- [x] Changed external-runtime navigation from the Main page to write
  `ShuttleControlV3State.ExternalModules` directly.
- [x] Removed V2 view-state use from `ShuttleControlV3TutorialCompatibility`;
  full tutorial neutralization remains later LegacyBridge debt.
- [x] Removed obsolete `.csproj` compile includes and added the new V3
  navigation compile include.

### Verification

- Required pre-change grep returned 380 lines. Required after grep returned
  328 matched lines / 331 matches, all under `Source/UI/V2`.
- The same required grep scoped to `Source/UI/V3 Source/Core` returned no hits
  for `ShuttleControlV2Page`, `ShuttleControlV2ViewState`,
  `ToLegacyV2Page`, `ShuttleControlPageIdLegacyAdapter`,
  `ShuttleControlV3LegacyViewStateBridge`,
  `ShuttleControlV3PageMenuCompatibility`,
  `ShuttleControlV2PageMenuController`, or
  `ShuttleControlV2PageAvailabilityService`.
- Additional dependency grep still reports existing PR-FB-04+ debt:
  V2-named boot animation port/service, legacy icon/paint/research services,
  tutorial target/compatibility wrappers, legacy dialog launchers, and the
  V2-owned quick-action gizmo provider. `Fallback`/`Adapter` hits also include
  non-UI false positives such as refrigerated-cargo revision fallback names and
  external command handler adapter names.
- No `ShuttleControlV2ModalLauncher` dependency remains in `Source/Core` or
  `Source/UI/V3`.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- V3 shell navigation now treats `ShuttleControlPageId` as the only page
  identity. The V3 dialog no longer accepts V2 page IDs.
- V3 page switching updates `ShuttleControlV3State` directly. There is no V2
  view-state sync bridge in the V3/Core normal path.
- V3 page availability now mirrors the existing read-model availability flags
  directly; the Cargo page maps to the old `Loading` page-kind data because the
  persisted page def vocabulary has not been renamed in this PR.
- Tutorial overlay compatibility remains deferred. The existing V3 tutorial
  compatibility wrapper no longer uses V2 page/view-state, but neutral tutorial
  target/service ownership is recorded as PR-FB-04+ debt.
- `Source/UI/V3` and `V3*` names remain temporary. PR-FB-10 is still the future
  post-retirement naming cleanup only.

### Outcome

- PR-FB-03 complete. V3 shell/page navigation is V3-native for page identity,
  state, page menu, and availability, and the targeted V2 page/view-state/menu
  dependencies were removed from the V3/Core normal path.
- Remaining LegacyBridge debt for PR-FB-04+:
  boot animation, icon service, paint preview, research invalidation,
  tutorial target/service ownership, legacy dialog launchers, and final removal
  of V2-owned source/compile includes.

## 9. PR-FB-04 execution record

### Progress

- [x] Ran the required pre-change V2-era shared service grep.
- [x] Replaced the V2-named boot animation port with
  `IShuttleControlBootAnimationPort` under `Source/UI/V3/Shell/Boot`.
- [x] Added V3 boot animation controller/state/utility/service ownership under
  `Source/UI/V3/Shell/Boot` and removed the V3 normal-path dependency on
  `ShuttleControlV2BootAnimationController` and V2 system-update utility.
- [x] Replaced `ShuttleLegacyIconService` with
  `ShuttleControlV3IconService` and `ShuttleControlV3IconRegistry`.
- [x] Replaced `ShuttleLegacyPaintPreviewService` with
  `ShuttleControlV3PaintPreviewService` and V3 shell paint preview provider,
  baker, texture resolver, material provider, and render-texture cache.
- [x] Replaced `ShuttleLegacyResearchFingerprintService` and
  `ShuttleControlV3ResearchInvalidationCompatibility` with
  `ShuttleControlV3ResearchFingerprintService` and
  `ShuttleControlV3ResearchInvalidationService`.
- [x] Replaced the no-op `ShuttleControlV3TutorialCompatibility` shell wrapper
  with `ShuttleControlV3TutorialOverlayService`.
- [x] Moved normal quick-action gizmo ownership from `Source/UI/V2` to
  `Source/UI/V3/Shell/Gizmos` without changing quick-action behavior.
- [x] Added V3 boot localization key aliases for the copied boot/system-update
  labels so V3 code no longer references V2-named localization keys.
- [x] Removed obsolete V3 LegacyBridge service compile includes and added the
  new V3 shell service compile includes.

### Verification

- Required after grep for the PR-FB-04 target service names now reports only
  `ShuttleLegacyTutorialTargetService` as a direct target hit. The V2-named
  boot port/service, legacy icon service, legacy paint preview service, legacy
  research fingerprint service, and V3 tutorial compatibility wrapper are gone
  from `Source/UI/V3`, `Source/Core`, `Source/Presentation`, and
  `Source/Settings`.
- Required broad grep still reports existing false-positive `Fallback` and
  `Adapter` names outside this PR's service scope, plus remaining
  `LegacyBridge` debt for tutorial targets and V2 dialog launchers.
- Additional dependency grep reports no boot/page/view-state/modal regression.
  Remaining `UI.V2`/`Dialog_.*V2` hits in `Source/UI/V3` are the existing
  tutorial target service and legacy dialog launchers only:
  `ShuttleCrewLegacyDialogLauncher`, `ShuttleMedicalLegacyDialogLauncher`,
  `ShuttleProcessingLegacyDialogLauncher`, and
  `ShuttleSettingsLegacyDialogLauncher`.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- Boot animation was split into small V3 shell classes rather than one shared
  super-service: port, mode, state, system-update utility, animation utility,
  controller, and service remain separate.
- Paint preview was copied into V3 shell paint ownership as narrow helper
  classes instead of keeping a V3 service that imports `UI.V2.PaintPreview`.
- Tutorial target registration remains deferred because it still depends on the
  V2 tutorial target registry/overlay model. Replacing it safely belongs with
  tutorial retirement work, not PR-FB-04 service renaming.
- Remaining V2 dialog launchers are dialog-related debt for PR-FB-05 and were
  not broadened in this PR.
- Cargo backend, holder/launch transfer, save/load, runtime/cache, transporter,
  and gameplay behavior were not changed.
- `Source/UI/V3` and `V3*` names remain temporary. PR-FB-10 is still future
  post-retirement naming cleanup after V2 and LegacyBridge deletion.

### Outcome

- PR-FB-04 complete. The V3 normal path now uses V3-owned boot animation, icon,
  paint preview, research fingerprint/invalidation, tutorial overlay shell, and
  quick-action gizmo services.
- Remaining dialog-related debt for PR-FB-05:
  `ShuttleCrewLegacyDialogLauncher`, `ShuttleMedicalLegacyDialogLauncher`,
  `ShuttleProcessingLegacyDialogLauncher`, and
  `ShuttleSettingsLegacyDialogLauncher`.
- Remaining non-dialog LegacyBridge debt: `ShuttleLegacyTutorialTargetService`
  and the underlying V2 tutorial target registry/overlay dependency.

## 10. PR-FB-05 execution record

### Progress

- [x] Ran the required pre-change dialog launcher grep.
- [x] Replaced `ShuttleProcessingLegacyDialogLauncher` with
  `Source/UI/V3/Pages/Processing/Dialogs/ShuttleProcessingDialogLauncher.cs`.
- [x] Replaced `Dialog_ShuttleAutoWorkTableProductionPolicyV2` with
  `Source/UI/V3/Pages/Processing/Dialogs/Dialog_ShuttleProcessingProductionPolicyV3.cs`.
- [x] Replaced `ShuttleCrewLegacyDialogLauncher` with
  `Source/UI/V3/Pages/Crew/Dialogs/ShuttleCrewDialogLauncher.cs`.
- [x] Replaced `Dialog_ShuttleHabitatJoyConfigV2` with
  `Source/UI/V3/Pages/Crew/Dialogs/Dialog_ShuttleHabitatJoyConfigV3.cs`.
- [x] Replaced `ShuttleMedicalLegacyDialogLauncher` with
  `Source/UI/V3/Pages/Medical/Dialogs/ShuttleMedicalDialogLauncher.cs`.
- [x] Replaced medical admission and surgery selector flows with
  `Dialog_ShuttleMedicalAdmissionV3.cs` and
  `Dialog_ShuttleMedicalSurgerySelectorV3.cs`.
- [x] Replaced `ShuttleSettingsLegacyDialogLauncher` with
  `Source/UI/V3/Pages/Settings/Dialogs/ShuttleSettingsDialogLauncher.cs`.
- [x] Replaced settings performance, combat tuning, and paint dialogs with V3
  settings dialog classes under `Source/UI/V3/Pages/Settings/Dialogs`.
- [x] Moved dialog drawing helper ownership to
  `Source/UI/V3/Shared/Dialogs` and copied paint preview drawing to
  `Source/UI/V3/Shell/Paint`.
- [x] Removed the four V3 LegacyBridge dialog launcher class files and their
  `.csproj` compile includes.

### Verification

- Required after grep for
  `ShuttleProcessingLegacyDialogLauncher|ShuttleCrewLegacyDialogLauncher|ShuttleMedicalLegacyDialogLauncher|ShuttleSettingsLegacyDialogLauncher|Dialog_.*V2|UI\.V2|LegacyBridge|LegacyDialog|Compatibility|Fallback|Adapter`
  no longer reports the four legacy dialog launcher classes, their
  composition construction sites, or any `Dialog_.*V2` reference in
  `Source/UI/V3` or `Source/Core`.
- The after grep count is lower than the pre-change baseline because the four
  V3 LegacyBridge dialog launcher files and their V2 dialog creation sites were
  removed. Remaining matches are broad-pattern false positives such as ordinary
  `Fallback` labels, `ExternalShuttleCommandHandlerAdapter`, and the deferred
  tutorial target service.
- Focused V2-dialog grep reports only
  `Source/UI/V3/LegacyBridge/Tutorial/ShuttleLegacyTutorialTargetService.cs`
  for `UI.V2`; no V2 dialog/modal launcher path remains in the V3 normal path.
- Stale migration-comment grep for `V2 page renderer cache choices`,
  `adapter shell`, `shell bridge`, and `legacy path` reports no hits.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- Existing V2 dialogs that were behaviorally generic were copied into V3 page
  ownership and renamed rather than wrapped by another compatibility launcher.
- Medical admission and surgery selector V3 dialogs keep only Common
  action/read-model entry points; old V2 model adapter constructors were not
  carried forward.
- Combat tuning UI metadata moved with the V3 settings dialog because it is
  dialog configuration data, not runtime combat behavior.
- Tutorial target registration remains deferred because
  `ShuttleLegacyTutorialTargetService` still depends on the V2 tutorial target
  registry/overlay model. This is recorded as PR-FB-06 debt.
- Cargo backend, holder/launch transfer, transporter runtime, save/load, cache,
  external-module provider runtime, and gameplay behavior were not changed.
- `Source/UI/V3` and `V3*` names remain temporary. PR-FB-10 is still future
  post-retirement naming cleanup after V2 and LegacyBridge deletion.

### Outcome

- PR-FB-05 complete. V3 normal-path processing, crew, medical, and settings
  dialog flows no longer instantiate V2 dialogs or the four LegacyBridge dialog
  launchers.
- Dialog flow owners after PR-FB-05:
  processing production policy -> `Source/UI/V3/Pages/Processing/Dialogs`;
  crew habitat joy config -> `Source/UI/V3/Pages/Crew/Dialogs`;
  medical admission/surgery selector -> `Source/UI/V3/Pages/Medical/Dialogs`;
  settings performance/combat/paint -> `Source/UI/V3/Pages/Settings/Dialogs`.
- Remaining tutorial target/overlay debt for PR-FB-06:
  `ShuttleLegacyTutorialTargetService` and its dependency on the V2 tutorial
  target registry/overlay model.

## 11. PR-FB-06 execution record

### Progress

- [x] Ran the required pre-change tutorial LegacyBridge grep.
- [x] Confirmed the PR-FB-01 through PR-FB-05 regression grep had zero hits for
  V2 page/view-state/modal/dialog/control routing targets in `Source/UI/V3` and
  `Source/Core`.
- [x] Added
  `Source/UI/V3/Shell/Tutorial/ShuttleControlV3TutorialTargetService.cs` as the
  V3-owned `IShuttleTutorialTargetService` implementation.
- [x] Removed V3 normal-path registration to the V2 tutorial target registry.
- [x] Replaced `new ShuttleLegacyTutorialTargetService()` in V3 composition with
  `new ShuttleControlV3TutorialTargetService()`.
- [x] Deleted
  `Source/UI/V3/LegacyBridge/Tutorial/ShuttleLegacyTutorialTargetService.cs`.
- [x] Replaced the old LegacyBridge tutorial compile include with the new V3
  tutorial target service include.
- [x] Deleted the now-empty `Source/UI/V3/LegacyBridge` directory tree.

### Verification

- Required after grep for
  `ShuttleLegacyTutorialTargetService|LegacyBridge|UI\.V2|ShuttleControlV2|TutorialCompatibility|TutorialAdapter|TutorialBridge|IShuttleControlV3TutorialTargetService|ShuttleControlV3TutorialOverlayService`
  reports only `ShuttleControlV3TutorialOverlayService` hits in
  `Source/UI/V3/Shell/Tutorial` and its V3 composition field/construction site.
- `ShuttleLegacyTutorialTargetService` has zero hits.
- `Source/UI/V3/LegacyBridge` has no live C# files and the directory was
  deleted. `rg --files Source/UI/V3/LegacyBridge` now fails because the path no
  longer exists.
- Additional regression grep for
  `ShuttleControlV2Page|ShuttleControlV2ViewState|ShuttleControlV2ModalLauncher|Dialog_.*V2|OpenControlUIV2|UseV3ControlUI|ToLegacyV2Page`
  returned no hits in `Source/UI/V3` or `Source/Core`.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- Full tutorial overlay behavior was not preserved in this PR. The existing V3
  overlay service already draws through without a V2 overlay; target
  registration is now intentionally inert until a V3 tutorial renderer owns
  target consumption.
- The V3 tutorial target service keeps V3-local rect validation, clipping, and
  scrolled visible-rect calculations so page code can continue to call the same
  `IShuttleTutorialTargetService` surface without touching V2.
- No tutorial compatibility, adapter, bridge, or fallback class was added.
- Cargo backend, holder/launch transfer, transporter runtime, save/load, cache,
  external-module provider runtime, and gameplay behavior were not changed.
- `Source/UI/V3` and `V3*` names remain temporary. PR-FB-10 is still future
  post-retirement naming cleanup after V2 deletion.

### Outcome

- PR-FB-06 complete. The V3 normal path no longer references `UI.V2`, V2
  tutorial registry/model, or `Source/UI/V3/LegacyBridge`.
- V3 LegacyBridge is retired: `Source/UI/V3/LegacyBridge` has been deleted.
- Tutorial behavior status: V3 target registration is intentionally disabled
  and deferred; this is not claimed as preserved tutorial overlay behavior.

## 12. PR-FB-07 execution record

### Progress

- [x] Ran the required V2 reference grep across `Source`.
- [x] Ran the required outside-`Source/UI/V2` focused grep.
- [x] Listed `Source/UI/V2` files and counted the deletion target inventory.
- [x] Counted `Source/CMC_Shuttle_Extension.csproj` `UI\V2` compile includes
  and checked file/include mismatches.
- [x] Checked non-code resources for stale V2 UI settings/dev-open/boot/update
  text.
- [x] Removed stale V2 UI localization keys from English and Simplified
  Chinese keyed language files.
- [x] Renamed `Source/Defs/ShuttleControlV2UIDefs.cs` to
  `Source/Defs/ShuttleControlUIDefs.cs` because its contained def types were
  already neutral and the old filename/include was stale V2 residue.
- [x] Updated the fallback-retirement plans with the PR-FB-07 inventory and
  PR-FB-08 deletion map.

### Verification

- Required outside-`Source/UI/V2` C# grep now reports only
  `Source/Settings/CeleTechShuttleModSettings.cs` lines 204-205:
  the deprecated inert `UseV3ControlUI` Scribe compatibility read.
- `rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V2|using .*UI\.V2" Source -g "*.cs" -g "!Source/UI/V2/**"`
  reports no hits.
- `rg -n "UI\.V2|ShuttleControlV2|Dialog_ShuttleControlV2|Dialog_.*V2|ShuttleControlV2Page|ShuttleControlV2ViewState|ShuttleControlV2ModalLauncher|OpenControlUIV2|UseV3ControlUI|ToLegacyV2Page" Source/Core Source/UI/V3 -g "*.cs"`
  reports no hits.
- `Source/UI/V2` inventory: 254 files.
- `Source/CMC_Shuttle_Extension.csproj` inventory: 254 `UI\V2` compile
  includes.
- V2 files missing compile includes: 0.
- V2 compile includes missing files: 0.
- Top-level `Source/UI/V2` deletion groups:
  root files 85, CargoPage 18, CombatTuning 3, Common 8, Crew 10, CrewPage 8,
  DefensePage 7, ExternalModulesPage 9, Issues 14, LoadCargo 7, MainPage 19,
  MedicalPage 13, Messages 4, PaintPreview 7, PrisonCellPage 4,
  ProcessingPage 10, QuickActions 1, Search 8, Tutorial 19.
- Focused resource grep after cleanup reports only the 254 V2 csproj compile
  includes and the inert `UseV3ControlUI` Scribe read. No About/Defs/Languages/
  Patches/Textures stale V2 UI text remains from the old V2/V3 control mode
  selector or V2 dev-open path.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- `Source/UI/V2` is ready for PR-FB-08 deletion. No non-V2 code requires V2
  types for compile; the only remaining V2 source ownership is the V2 tree and
  its project includes.
- Deletion-readiness classification:
  A. delete-now stale reference: removed stale V2 UI localization keys and
  renamed stale non-V2 def filename/include to `ShuttleControlUIDefs.cs`.
  B. move/rename needed before deletion: none found outside `Source/UI/V2`.
  C. intentionally retained non-UI dependency: deprecated `UseV3ControlUI`
  Scribe read only, for old settings/save compatibility.
  D. false positive string/doc/comment: plan text documenting V2 deletion and
  PR-FB-08 scope.
- `Source/UI/V2` was not deleted in PR-FB-07. PR-FB-08 should delete the entire
  tree and remove all 254 `UI\V2` compile includes.
- `Source/UI/V3` and `V3*` names remain temporary. PR-FB-10 is still future
  post-retirement naming cleanup after V2 deletion.
- No gameplay/runtime/cache/save-load/cargo/holder/launch transfer behavior was
  changed.

### Outcome

- PR-FB-07 complete. V3-only static closeout passed, trivial stale V2 UI residue
  outside `Source/UI/V2` was cleaned, and the exact PR-FB-08 deletion map is:
  delete 254 files under `Source/UI/V2` and remove 254 matching `UI\V2`
  compile includes from `Source/CMC_Shuttle_Extension.csproj`.

## 13. PR-FB-08 execution record

### Progress

- [x] Counted `Source/UI/V2` files before deletion: 254.
- [x] Counted `Source/CMC_Shuttle_Extension.csproj` `UI\V2` compile includes
  before deletion: 254.
- [x] Verified the resolved `Source/UI/V2` path was inside the current
  workspace and deleted the directory.
- [x] Removed all `UI\V2` compile include lines from
  `Source/CMC_Shuttle_Extension.csproj`.
- [x] Updated active fallback-retirement plans to mark PR-FB-08 complete and
  PR-FB-09/PR-FB-10 as remaining work.

### Verification

- `rg --files Source/UI/V2` now fails because the path no longer exists.
- Required V2 C# grep after deletion reports no hits:
  `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, V2 modal/page/open paths, and
  `ToLegacyV2Page` are absent from compiled C#.
- Required project grep after deletion reports no `Source\UI\V2` or `UI\V2`
  hits in `Source/CMC_Shuttle_Extension.csproj`.
- Required broad V3/Core grep for `LegacyBridge|Compatibility|Fallback|Adapter`
  reports no `LegacyBridge` or `Compatibility` hits. Remaining hits are ordinary
  non-V2 uses of `Fallback` for text/icon/value fallback behavior and the
  existing `ExternalShuttleCommandHandlerAdapter` command handler adapter.
- Deleted V2 file count: 254.
- Removed V2 compile include count: 254.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Manual RimWorld smoke was not run.

### Decision Log

- `UseV3ControlUI` remains only as the existing inert deprecated Scribe
  compatibility read in settings. It was not deleted in PR-FB-08.
- No V3 behavior was intentionally changed. This PR only removed unreachable
  V2 source and project includes.
- No compatibility, fallback, adapter, bridge, or LegacyBridge class was added.
- Remaining non-architecture debt:
  1. V3 tutorial overlay/renderer remains intentionally deferred/no-op.
  2. Manual V3-only RimWorld smoke remains required.
  3. PR-FB-10 remains future post-retirement naming cleanup:
     `Source/UI/V3 -> Source/UI/ShuttleControl` and `V3* -> neutral names`.

### Outcome

- PR-FB-08 complete. `Source/UI/V2` has been physically deleted and all 254
  `UI\V2` project compile includes have been removed.

## 14. PR-FB-09 execution record

### Progress

- [x] Ran the required V3-only static C# grep after V2 deletion.
- [x] Ran the required project-file `UI\V2` grep.
- [x] Ran the required `UseV3ControlUI` grep.
- [x] Ran Release build.
- [x] Ran `git diff --check`.
- [x] Reviewed the V3 manual smoke checklist and confirmed every item remains
  marked Not run.
- [x] Updated the smoke checklist result summary to state that RimWorld manual
  smoke was not run in this session.

### Verification

- Required static grep for
  `UI\.V2|ShuttleControlV2|Dialog_ShuttleControlV2|Dialog_.*V2|ShuttleControlV2Page|ShuttleControlV2ViewState|ShuttleControlV2ModalLauncher|OpenControlUIV2|ToLegacyV2Page|LegacyBridge|Compatibility`
  reports no V2 UI hits and no `LegacyBridge` hits. Remaining matches are
  unrelated pre-existing non-UI compatibility names:
  `ShuttleSegmentInstallCompatibility`, save/runtime compatibility helpers,
  vanilla transporter mass UI compatibility aliases, old diagnostics aliases,
  and compatibility translation keys. These are not V2 control UI paths and no
  new compatibility wrapper was added.
- Required project grep for `Source\UI\V2|UI\V2` in
  `Source/CMC_Shuttle_Extension.csproj` reports no hits.
- Required `UseV3ControlUI` grep reports only
  `Source/Settings/CeleTechShuttleModSettings.cs` lines 204-205, where the
  old setting key is read into a deprecated local variable for inert Scribe
  compatibility. It does not affect routing.
- Release build passed with 0 warnings and 0 errors.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- Manual RimWorld smoke was not run. Every item in
  `plans/UI_V3_Manual_Smoke_Test_Checklist.md` remains Not run.

### Decision Log

- PR-FB-09 is recorded as static closeout only. No manual smoke pass is claimed.
- V3 tutorial overlay/renderer remains intentionally deferred/no-op.
- `Source/UI/V3` and `V3*` names remain temporary; PR-FB-10 remains future
  post-retirement naming cleanup only.
- No V2 fallback path, LegacyBridge class, Compatibility wrapper, Fallback
  wrapper, Adapter wrapper, or Bridge class was added.

### Outcome

- PR-FB-09 static closeout complete. V2 source/project references remain absent,
  Release build passes, and manual V3-only RimWorld smoke remains required.

## 15. PR-FB-09-FIX-A visual regression repair record

### Progress

- [x] Used the latest non-current backup ref by time as the visual reference:
  `backup/master` / `101d11c before 0.9.2` from 2026-05-27.
- [x] Created a detached backup reference worktree at
  `../shuttle_visual_backup_101d11c` on commit `101d11c`.
- [x] Confirmed that this backup ref has no `Source/UI/V3` visual source. The
  relevant polished Main-page drawing behavior existed under old V2-owned
  Main/style files, so only visual/layout logic was ported.
- [x] Restored V3/Common-owned Main visual primitives for cards, section
  headers, fitted labels, meters, hover/disabled/primary/danger button states,
  subtle borders, and icon+text command buttons.
- [x] Reworked V3 Main segment cards, module cards, selected-segment/detail
  cards, construction card, visualization nodes, issue rows, and Main install
  dialogs to use the V3/Common style primitives instead of default white-outline
  `Widgets.DrawBox` / `Widgets.ButtonText` presentation.
- [x] Kept `Source/UI/V2` deleted and did not restore V2 fallback,
  `LegacyBridge`, or compatibility/fallback/adapter/bridge classes.

### Files touched

- `Source/UI/Common/ShuttleUIStyle.cs`
- `Source/UI/Common/ShuttleUILayout.cs`
- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs`
- `Source/UI/V3/Pages/Main/V3MainText.cs`
- `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainStatusPanel.cs` behavior unchanged; it now
  renders through updated shared panel primitives.
- `Source/UI/V3/Pages/Main/V3MainSummaryPanel.cs` behavior unchanged; it now
  renders through updated shared panel primitives.
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainConstructionPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`
- `Source/UI/V3/Pages/Main/Dialog_ShuttleMainSegmentInstallV3.cs`
- `Source/UI/V3/Pages/Main/Dialog_ShuttleMainModuleSelectionV3.cs`

### Verification

- Main-presentation grep for `Widgets.ButtonText|Widgets.DrawBox(` under
  `Source/UI/V3/Pages/Main`, `Source/UI/V3/Shell/Chrome`, and
  `Source/UI/Common` reports zero hits after the repair.
- Required V3/Core regression grep:
  `rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|Compatibility" Source/UI/V3 Source/Core -g "*.cs"`
  reports no hits.
- Required project grep:
  `rg -n "Source\\UI\\V2|UI\\V2" Source/CMC_Shuttle_Extension.csproj`
  reports no hits.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- RimWorld manual visual validation was not run. No before/after screenshot was
  captured in this session.

### Decision Log

- Because the latest backup ref's polished Main source was V2-owned, this PR
  intentionally ports only presentation-layer behavior into V3/Common-owned
  files. It does not restore V2 files, namespaces, routes, or fallback.
- The V3 tutorial overlay/renderer remains intentionally deferred/no-op.
- `Source/UI/V3` and `V3*` names remain temporary.
- PR-FB-10 remains blocked until the Main visual regression is manually checked
  in RimWorld and the V3-only smoke/visual checklist is recorded.

### Outcome

- PR-FB-09-FIX-A code repair is complete at static/build level. V3 Main no
  longer relies on default debug-like white-outline widgets in the repaired
  Main surface, V2 fallback remains deleted, and manual visual validation is
  still required before naming cleanup.

## 16. PR-FB-09-FIX-A main-page icon/layout follow-up record

### Progress

- [x] Used the user-provided latest saved reference:
  `3ab8862 after_bug_fixed`.
- [x] Compared the current Main page against the reference and old backup-era
  Main visual code. The useful visual reference remained presentation-only:
  icon tiles, card internals, status indicators, node positions, and module row
  composition.
- [x] Kept `Source/UI/V2` deleted and did not restore any V2 route,
  LegacyBridge, compatibility, fallback, adapter, or bridge class.
- [x] Added XML-configurable UI icon resources through
  `ShuttleControlIconDef` entries in `Defs/ModularShuttle/UI/UI_ShuttleControl.xml`.
- [x] Changed `ShuttleControlV3IconRegistry` to resolve texture paths from XML
  defs instead of hardcoded C# path switches.
- [x] Added a narrow V3-owned `V3MainIconKeyResolver` for Main-page
  segment/module/candidate icon keys. It reads only V3/core read models and
  does not route commands or adapt V2 state.
- [x] Restored Main-page visual icon usage for status cards, segment cards,
  module cards, selected-segment/detail cards, visualization nodes, and Main
  install/replace candidate dialogs.
- [x] Updated the V3 paint-preview landed browser texture lookup to use the
  XML-configured `shuttle_kunpeng` texture key instead of a hardcoded UI path.

### Files touched

- `Defs/ModularShuttle/UI/UI_ShuttleControl.xml`
- `Source/Defs/ShuttleControlUIDefs.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Source/UI/V3/Shell/Icons/ShuttleControlV3IconRegistry.cs`
- `Source/UI/V3/Shell/Paint/ShuttlePaintPreviewTextureResolver.cs`
- `Source/UI/V3/Pages/Main/V3MainIconKeyResolver.cs`
- `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainStatusPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`
- `Source/UI/V3/Pages/Main/Dialog_ShuttleMainSegmentInstallV3.cs`
- `Source/UI/V3/Pages/Main/Dialog_ShuttleMainModuleSelectionV3.cs`

### Verification

- Required V3/Core regression grep:
  `rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|Compatibility" Source/UI/V3 Source/Core -g "*.cs"`
  reports no hits.
- Required project grep:
  `rg -n "Source\\UI\\V2|UI\\V2" Source/CMC_Shuttle_Extension.csproj`
  reports no hits.
- UI image-path grep:
  `rg -n "Icon/|Things/Building/ModularShuttle" Source/UI/V3 Source/UI/Common Source/Defs -g "*.cs"`
  reports no hits. V3 UI texture paths are now XML-configured.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed; XML parsed, texture references resolved, and failures were 0.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- RimWorld manual visual validation was not run. No screenshot was captured in
  this session.

### Decision Log

- Missing `Icon/Visualization/*` paths were not restored as files because
  `3ab8862` did not contain those PNGs either. The XML icon defs now map
  status cards to existing module/cargo/shield/power textures that validate.
- This follow-up intentionally remains Main-page/presentation scoped. It does
  not rebuild tutorial overlay behavior and does not start PR-FB-10 naming.
- PR-FB-10 remains blocked until the Main page is checked in RimWorld and the
  V3-only smoke/visual checklist is recorded.

### Outcome

- PR-FB-09-FIX-A main-page icon/layout follow-up is complete at static/build
  level. V3 Main uses XML-configured image resources and restored icon/card
  composition, V2 fallback remains deleted, and manual visual validation is
  still required.

## 17. PR-FB-09-FIX-A main-control V2 visual style parity pass

### Progress

- [x] Used the user-provided external V2 visual reference path:
  `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI`.
- [x] Ported only Main-page presentation details from the V2 reference:
  segment-card frame lines, module-row frame lines, visualization-node frames,
  frameless module/segment icon rendering, status-meter card frames, and segment
  module slot dots.
- [x] Split the port into narrow V3 Main helpers:
  `V3MainFrameDrawer`, `V3MainIconTileDrawer`, and `V3MainSlotDotsDrawer`.
- [x] Kept `V3MainIconKeyResolver` scoped to icon-key resolution and did not
  turn it into a layout/style utility.
- [x] Kept `Source/UI/V2` deleted and did not restore any V2 route,
  LegacyBridge, compatibility, fallback, adapter, or bridge class.

### Files touched

- `Source/CMC_Shuttle_Extension.csproj`
- `Source/UI/V3/Pages/Main/V3MainFrameDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainIconTileDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSlotDotsDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSegmentListPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`

### Verification

- `rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|Compatibility" Source/UI/V3 Source/Core -g "*.cs"`
  reports no hits.
- `rg -n "Source\\UI\\V2|UI\\V2" Source/CMC_Shuttle_Extension.csproj`
  reports no hits.
- `rg -n "Icon/|Things/Building/ModularShuttle" Source/UI/V3 Source/UI/Common Source/Defs -g "*.cs"`
  reports no hits; Main-page texture paths remain XML-configured.
- `rg -n "LegacyBridge|Compatibility|class .*Fallback|class .*Adapter|class .*Bridge" Source/UI/V3 Source/Core -g "*.cs"`
  reports no hits.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 0 failures.
- `git diff --check` passed. Git reported line-ending conversion warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- RimWorld manual visual validation was not run. No screenshot was captured in
  this session.

### Decision Log

- V2 code was used only as a visual reference. No V2 namespace, executable V2 UI
  path, V2 view state, V2 dialog, or V2 fallback was restored.
- The Main visual repair remains presentation-layer scoped. It does not touch
  gameplay/runtime/cache/save-load/cargo/holder/launch transfer behavior.
- PR-FB-10 remains blocked until the Main page is checked in RimWorld and the
  V3-only smoke/visual checklist is recorded.

### Outcome

- PR-FB-09-FIX-A main-control style parity pass is complete at static/build
  level. The Main page now uses V3-owned visual helpers that mirror the
  polished V2-era segment/module/status/topology presentation while preserving
  V3-only architecture.
