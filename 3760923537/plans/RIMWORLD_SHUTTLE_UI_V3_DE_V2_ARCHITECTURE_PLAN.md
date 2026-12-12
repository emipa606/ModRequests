# RimWorld Shuttle UI V3 De-V2 Architecture Plan

> Active source of truth as of 2026-06-02. "De-V2" now means deleting V2 fallback ownership, not merely isolating it. This document supersedes earlier compatibility-retention versions of this plan.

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

- Quick load, quick launch, and quick passenger unload now route through V3
  modal/launcher paths.
- `V3CrewLegacyUnloadDialogBridge` was removed; V3 Crew page unload/eject uses
  the V3 crew unload launcher.
- Remaining modal/LegacyBridge debt is deferred to later fallback-retirement
  PRs. PR-FB-10 remains future post-retirement naming cleanup only.

### PR-FB-03: Retire V2 page identity and V2 view-state sync

Scope: page identity, state, page menu, tutorial state.

Status: completed for V3 page identity, shell state, page menu, and
page-availability ownership on 2026-06-02. Remaining tutorial/LegacyBridge
service neutralization is deferred to PR-FB-04+.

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

Status: completed on 2026-06-02 for V3 normal-path boot animation, icon,
paint preview, research fingerprint/invalidation, tutorial overlay shell, and
quick-action gizmo ownership.

Move or rewrite these into `UI/Common` or `UI/V3` with neutral/V3 names:

- Boot animation service and port.
- Icon registry/service.
- Paint preview provider/cache/drawer service.
- Research invalidation/fingerprint service.
- Tutorial target service.

Delete the corresponding `ShuttleLegacy*` and `*Compatibility` wrappers once the
new service is wired.

Completion notes:

- Boot animation now lives under `Source/UI/V3/Shell/Boot` as separate port,
  mode, state, utility, controller, and service classes.
- Icon ownership now uses `ShuttleControlV3IconService` and
  `ShuttleControlV3IconRegistry`.
- Paint preview ownership now uses `ShuttleControlV3PaintPreviewService` and
  V3 shell paint helper classes.
- Research ownership now uses `ShuttleControlV3ResearchFingerprintService` and
  `ShuttleControlV3ResearchInvalidationService`.
- Quick-action gizmo ownership now lives under `Source/UI/V3/Shell/Gizmos`.
- `ShuttleControlV3TutorialCompatibility` was replaced with
  `ShuttleControlV3TutorialOverlayService`.
- Remaining non-dialog tutorial debt:
  `ShuttleLegacyTutorialTargetService` still depends on the V2 tutorial target
  registry/overlay model and is deferred to later tutorial retirement work.
- PR-FB-10 remains future post-retirement naming cleanup only.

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
ShuttleProcessingLegacyDialogLauncher
ShuttleCrewLegacyDialogLauncher
ShuttleMedicalLegacyDialogLauncher
ShuttleSettingsLegacyDialogLauncher
```

PR-FB-05 replacements:

```text
ShuttleProcessingLegacyDialogLauncher -> Source/UI/V3/Pages/Processing/Dialogs/ShuttleProcessingDialogLauncher.cs
Dialog_ShuttleAutoWorkTableProductionPolicyV2 -> Dialog_ShuttleProcessingProductionPolicyV3.cs
ShuttleCrewLegacyDialogLauncher -> Source/UI/V3/Pages/Crew/Dialogs/ShuttleCrewDialogLauncher.cs
Dialog_ShuttleHabitatJoyConfigV2 -> Dialog_ShuttleHabitatJoyConfigV3.cs
ShuttleMedicalLegacyDialogLauncher -> Source/UI/V3/Pages/Medical/Dialogs/ShuttleMedicalDialogLauncher.cs
Dialog_ShuttleMedicalAdmitPatientV2 -> Dialog_ShuttleMedicalAdmissionV3.cs
Dialog_ShuttleMedicalSurgerySelector -> Dialog_ShuttleMedicalSurgerySelectorV3.cs
ShuttleSettingsLegacyDialogLauncher -> Source/UI/V3/Pages/Settings/Dialogs/ShuttleSettingsDialogLauncher.cs
Settings performance/combat/paint dialogs -> Source/UI/V3/Pages/Settings/Dialogs
```

Remaining post-PR-FB-05 debt:

```text
PR-FB-06: complete. ShuttleLegacyTutorialTargetService was replaced by V3 shell tutorial target ownership.
PR-FB-10: future post-retirement naming cleanup only.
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

Scope: remove the final V3 normal-path dependency on the V2 tutorial target
registry/model.

Status: complete as of 2026-06-02.

Outcome:

- `ShuttleLegacyTutorialTargetService` was deleted.
- V3 composition now uses `ShuttleControlV3TutorialTargetService` under
  `Source/UI/V3/Shell/Tutorial`.
- `Source/UI/V3/LegacyBridge` was deleted after its last live C# file was
  removed.
- Tutorial target registration is intentionally disabled/deferred until a V3
  tutorial renderer owns target consumption. This is not preserved tutorial
  overlay behavior.

Required code work:

- Keep `Source/UI/V3` and V3 names temporary until post-retirement rename.
- Do not reintroduce V2 page identity, V2 view-state sync, V2 modal launchers,
  V2 dialogs, or V2 tutorial registry/model dependencies.

Acceptance grep:

```bash
rg -n "ShuttleLegacyTutorialTargetService|LegacyBridge|UI\.V2|ShuttleControlV2|TutorialCompatibility|TutorialAdapter|TutorialBridge|IShuttleControlV3TutorialTargetService|ShuttleControlV3TutorialOverlayService" Source/UI/V3 Source/Core -g "*.cs"
```

Expected: only V3-owned tutorial overlay/service hits, with no V2 or
LegacyBridge dependency.

### PR-FB-07: V3-only static closeout and V2 deletion readiness audit

Status: complete as of 2026-06-02.

Scope: prove `Source/UI/V2` isolation and remove trivial stale non-V2 residue
without deleting the V2 tree yet.

Outcome:

- `Source/UI/V3/LegacyBridge` was already deleted by PR-FB-06 and remains absent.
- Outside `Source/UI/V2`, no C# file references `UI.V2`, `ShuttleControlV2*`,
  `Dialog_*V2`, `ShuttleControlV2ModalLauncher`, `OpenControlUIV2`,
  `ToLegacyV2Page`, V2 page identity, or V2 view state.
- The only outside `Source/UI/V2` required-grep hits are
  `Source/Settings/CeleTechShuttleModSettings.cs` deprecated
  `UseV3ControlUI` Scribe compatibility reads. They are inert and cannot route
  UI.
- `Source/UI/V2` inventory is 254 files. The csproj has 254 `UI\V2` compile
  includes. File/include mismatch counts are both zero.
- Stale non-code V2 UI localization keys were removed: old V2 boot/update keys,
  V2 dev-open labels, and V2/V3 control UI selection setting labels.
- `Source/Defs/ShuttleControlV2UIDefs.cs` was renamed to
  `Source/Defs/ShuttleControlUIDefs.cs`; its contained def types were already
  neutral.

Deletion readiness classification:

```text
A. delete-now stale reference:
   - removed stale V2 UI localization keys
   - renamed stale non-V2 def filename/include to ShuttleControlUIDefs.cs
B. move/rename needed before deletion:
   - none found outside Source/UI/V2
C. intentionally retained non-UI dependency:
   - deprecated UseV3ControlUI Scribe read only, for old save/settings compatibility
D. false positive string/doc/comment:
   - plan text documenting V2 deletion and PR-FB-08 scope
```

PR-FB-08 deletion map:

```text
Delete Source/UI/V2/**, currently 254 files.
Remove all 254 UI\V2 compile includes from Source/CMC_Shuttle_Extension.csproj.
Keep UseV3ControlUI only if still needed as inert old Scribe compatibility.
Do not rename Source/UI/V3 yet.
```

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

Outcome:

```text
Deleted Source/UI/V2 file count: 254
Removed Source/CMC_Shuttle_Extension.csproj UI\V2 compile include count: 254
Source/UI/V2 directory: deleted
UI\V2 compile includes: zero
V2 UI C# references: zero
UseV3ControlUI: retained only as inert old Scribe compatibility
Remaining debt:
1. V3 tutorial overlay/renderer still deferred/no-op.
2. Manual V3-only smoke still required.
3. PR-FB-10 future naming cleanup: Source/UI/V3 -> Source/UI/ShuttleControl and V3* -> neutral names.
```

### PR-FB-09: V3-only smoke and closeout

Status: static closeout complete as of 2026-06-02. RimWorld manual smoke was
not run, so smoke pass is not claimed.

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

Static closeout result:

```text
V2 UI C# references: zero
UI\V2 csproj compile includes: zero
LegacyBridge C# references: zero
UseV3ControlUI: retained only as inert old Scribe compatibility
Release build: passed, 0 warnings / 0 errors
git diff --check: passed, line-ending warnings only
Manual V3-only RimWorld smoke: NOT RUN
Remaining debt:
1. V3 tutorial overlay/renderer still deferred/no-op.
2. Manual V3-only smoke still required before smoke pass can be claimed.
3. PR-FB-10 future naming cleanup: Source/UI/V3 -> Source/UI/ShuttleControl and V3* -> neutral names.
```

### PR-FB-09-FIX-A: Restore V3 Main visual/layout polish

Status: static/build repair complete as of 2026-06-02. Main-page icon/layout
follow-up against `3ab8862 after_bug_fixed` is also complete at static/build
level. A later Main-control style parity pass using the external Backup/UI V2
visual reference is also complete at static/build level. RimWorld visual
validation and screenshot capture were not run, so no in-game visual pass is
claimed.

Reference:

```text
Latest backup ref by time: backup/master / 101d11c before 0.9.2
Detached reference worktree: ../shuttle_visual_backup_101d11c
Reference note: this backup ref had polished Main presentation under old V2
style/Main files, not Source/UI/V3. Only presentation logic was ported into
V3/Common-owned files.
Follow-up visual reference: 3ab8862 after_bug_fixed
External visual reference: E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI
```

Scope completed:

- Restored V3/Common card, meter, fitted-label, hover/disabled button, primary
  button, danger button, and icon+text command button primitives.
- Reworked V3 Main header, segment cards, module cards, selected-detail cards,
  construction card, visualization nodes, issue rows, and Main install dialogs
  to avoid default debug-like `Widgets.DrawBox` / `Widgets.ButtonText`
  presentation.
- Restored Main-page status, segment, module, selected-detail,
  visualization-node, and install/replace candidate icons using V3-owned
  drawing code.
- Added XML-configured `ShuttleControlIconDef` texture mappings and changed
  `ShuttleControlV3IconRegistry` to read paths from XML instead of hardcoded
  C# switches.
- Ported only V2-era Main visual presentation details from the external
  Backup/UI reference into V3-owned helpers: segment card frames, module row
  frames, status-meter frames, frameless icon rendering, slot dots, and
  visualization node/connector styling.
- Split the visual port into narrow Main helper classes:
  `V3MainFrameDrawer`, `V3MainIconTileDrawer`, and `V3MainSlotDotsDrawer`.
- Kept `Source/UI/V2`, V2 fallback, and `Source/UI/V3/LegacyBridge` deleted.
- Added no compatibility, fallback, adapter, bridge, or LegacyBridge classes.

Verification:

```text
Main wireframe grep under Source/UI/V3/Pages/Main + Source/UI/V3/Shell/Chrome + Source/UI/Common: zero Widgets.ButtonText / Widgets.DrawBox( hits
V3/Core V2/LegacyBridge grep: zero hits
Source/CMC_Shuttle_Extension.csproj UI\V2 grep: zero hits
git diff --check: passed, line-ending warnings only
Release build: passed, 0 warnings / 0 errors
Content validation: passed, 0 failures
V3 UI C# image-path grep: zero Icon/ or Things/Building/ModularShuttle hits
V3/Core LegacyBridge/Compatibility/class Fallback/Adapter/Bridge grep: zero hits
Manual RimWorld visual validation: NOT RUN
```

Remaining debt:

1. V3 tutorial overlay/renderer still deferred/no-op.
2. Manual V3-only smoke still required before smoke pass can be claimed.
3. Manual V3 Main screenshot/visual validation still required before PR-FB-10
   naming cleanup is unblocked.
4. PR-FB-10 future naming cleanup: Source/UI/V3 -> Source/UI/ShuttleControl
   and V3* -> neutral names.

### PR-FB-10: Post-retirement neutral rename

Scope: naming only, after V2 fallback, `Source/UI/V2`, and
`Source/UI/V3/LegacyBridge` have been deleted and the V3-only control UI has
passed build, visual, and smoke validation.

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
