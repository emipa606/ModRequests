# V3 UI Migration Checklist

Use this checklist after each PR in the UI de-V2 migration. The checklist is a
boundary guard; it does not approve broad rewrites or V2 fallback deletion.

## PR Order

```text
PR-DEV2-01  Boundary Freeze And Documentation Update
PR-DEV2-02  Move Neutral Read Model Cache From V3 To Common
PR-DEV2-03  Extract V2 ViewState Out Of V3 State
PR-DEV2-04  Split V3 Composition From LegacyBridge
PR-DEV2-05  Make ShuttlePageFrame Own Global Chrome
PR-DEV2-06  Remove LegacyBridge Leakage From V3 Pages
PR-DEV2-07  Hide Raw Read Ports From V3 Pages
PR-DEV2-08  Replace Global Read Model Bag With Per-Page Inputs
PR-DEV2-09  Narrow Page Action Contexts
PR-DEV2-10  Convert V3 Dialog Entry To V3-Native Page Identity
PR-DEV2-11  Make V3 The Canonical Configurable Entry
PR-DEV2-12  V2 Compatibility Owner Retirement Audit
PR-DEV2-13  Manual V3 Canonical Entry Smoke And Default Decision
PR-DEV2-13B Run Manual V3 Canonical Entry Smoke
PR-DEV2-14  Dialog_ShuttleControlV3 Service Construction Cleanup
PR-DEV2-FIX-14 Reverse LegacyBridge Expansion And Restore Narrow Compatibility Island
```

Do not skip ahead. Each PR should leave the tree reviewable and should document
known residue for the next PR.

## Boundary Checks

Run from the repository root.

### Common Must Stay Neutral

```bash
rg -n "UI\.V2|UI\.V3" Source/UI/Common -g "*.cs"
```

Expected final result: no hits.

### V2 Must Not Reference V3

```bash
rg -n "UI\.V3" Source/UI/V2 -g "*.cs"
```

Expected final result: no hits. After PR-DEV2-02, this check should stay at no
hits.

### V3 State, Shell, And Pages Must Not Directly Reference V2

```bash
rg -n "UI\.V2|ShuttleControlV2ViewState|ShuttleControlV2Page" Source/UI/V3/State Source/UI/V3/Shell Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no hits outside `Source/UI/V3/LegacyBridge`. After
PR-DEV2-03, V3 state should stay at no hits.

### V3 Pages Must Not Reference LegacyBridge

```bash
rg -n "LegacyBridge" Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no hits. Comment-only hits should be cleaned up as part
of the same boundary hygiene. After PR-DEV2-06, this check should stay at no
hits.

### V3 Pages Must Not Use Raw Runtime/Read/Write Ports

```bash
rg -n "IShuttleCommandExecutor|IShuttleCargoReadPort|IShuttleExternalModuleUIReadPort|IShuttleCargoBackend|CompTransporter|leftToLoad" Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no hits in page/draw classes. If a page-model builder still
uses a raw port during migration, document it as PR-DEV2-07 or PR-DEV2-08 debt
and do not add more.
After PR-DEV2-07, this check should stay at no hits in `Source/UI/V3/Pages`.

### V3 Pages Must Not Consume Global Read-Model Bag

```bash
rg -n "ShuttlePageReadModels" Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no hits. After PR-DEV2-08, V3 pages and page model
builders should consume page-specific inputs instead of the global read-model
bag. Temporary Shell/Hub/shared-message orchestration can be audited with:

```bash
rg -n "ShuttlePageReadModels" Source/UI/V3 -g "*.cs"
```

Allowed temporary hits should stay outside `Source/UI/V3/Pages`.

### V3 Pages Must Not Consume Broad Action/Service Bags

```bash
rg -n "context\.Actions|context\.Services" Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no hits. After PR-DEV2-09, V3 pages should use their
page-specific `V3*PageContext` instead of pulling from `ShuttlePageActions` or
`ShuttlePageServices`.

```bash
rg -n "OpenLoadCargo|OpenQueuedLoad|OpenPageMenu|OpenLaunch" Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no hits. Global shell actions belong to shell/frame/chrome
contexts only.

### Global Chrome Must Live In The Shell

```bash
rg -n "CT_Shuttle_UI_LoadCargo|CT_Shuttle_UI_TaskQueue|CT_Shuttle_UI_PageSwitch|CT_Shuttle_UI_Launch" Source/UI/V3/Pages -g "*.cs"
```

Expected final result: no page-owned global chrome buttons. Global chrome belongs
to `Source/UI/V3/Shell`, especially `ShuttlePageFrame` or shell chrome helpers.

## Forbidden Changes During De-V2 PRs

- Do not delete V2 fallback.
- Do not remove or rename V2 files just because their names contain V2.
- Do not add V2 references to V3 pages, V3 state, V3 shell normal path, or Common.
- Do not move ordinary V3 composition into LegacyBridge.
- Do not bind V3 pages back to `ShuttleControlV2Page`,
  `ShuttleControlV2ViewState`, V2 routers, V2 page renderer, or V2 modal flow.
- Do not let pages directly mutate runtime state, cargo backend internals,
  holder internals, launch transfer, save/load, or external runtime internals.
- Do not combine architecture cleanup with gameplay behavior changes.
- Do not add hardcoded user-visible text.
- Do not add `%1`, `%2` localization placeholders.
- Do not broaden service bags when a narrow page model/action/state would work.

## Per-PR Handoff Checklist

Every PR should report:

- PR name.
- Changed files.
- What changed.
- What did not change.
- Boundary checks run.
- Build/check result.
- Remaining debt.
- Recommended next PR.

## Validation

Docs-only PRs:

```bash
git diff --check
```

Release build is optional for docs-only PRs. If skipped, say that no source
behavior changed.

Source PRs:

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Manual smoke is required after shell, modal, page frame, canonical entry, or
fallback-retirement work. At minimum, smoke V3 open/close, page switching, load
cargo, queued load, launch entry, and V2 fallback open/page switching.

## Known Non-Goals

- No cargo backend work.
- No holder transfer work.
- No launch transfer work.
- No save/load work.
- No runtime system work.
- No third-party API redesign unless a later PR explicitly scopes it.

## Post DEV2 Closeout

PR-DEV2-12 is an audit-only closeout PR. It does not approve deleting V2
fallback or flipping `UseV3ControlUI` to default `true`.

After PR-DEV2-12, treat the remaining compatibility owners as follows:

- `Source/UI/V2` is hard-retain fallback until a dedicated fallback retirement
  plan exists.
- `Source/UI/V3/LegacyBridge` is the compatibility island for V2 page identity,
  legacy view-state sync, page menu, tutorial, dialog launchers, crew unload,
  icon, paint preview, and research invalidation adapters.
- Direct V2-era service construction in `Dialog_ShuttleControlV3` was moved in
  PR-DEV2-14. PR-DEV2-FIX-14 removed the temporary LegacyBridge
  factory/composition owner and restored Shell-owned composition. Remaining
  dialog V2 hits are compatibility signatures for
  `IShuttleControlV2BootAnimationPort` and `ShuttleControlV2Page`.
- `ShuttlePageReadModels`, `ShuttlePageActions`, and `ShuttlePageServices` are
  temporary Shell scratch surfaces. They should stay out of `Source/UI/V3/Pages`.
- `UseV3ControlUI` must stay default `false` until manual in-game smoke passes.

Recommended post-DEV2 order:

```text
PR-DEV2-13  Manual V3 Canonical Entry Smoke And Default Decision
PR-DEV2-13B Run Manual V3 Canonical Entry Smoke
PR-DEV2-14  Dialog_ShuttleControlV3 Service Construction Cleanup
PR-DEV2-FIX-14 Reverse LegacyBridge Expansion And Restore Narrow Compatibility Island
PR-DEV2-15  Retire Temporary Shell Scratch Surfaces
PR-DEV2-16  Move Stable Icon/Paint Preview Services To Common
PR-DEV2-17  Replace Selected V2 Dialog Compatibility Adapter With Native V3 Dialog
PR-DEV2-18  Exact Caller Audit For V3 Dialog Compatibility Overloads
```

PR-DEV2-13 status:

```text
Manual in-game smoke: not run.
Default decision: keep UseV3ControlUI default false.
Reason: V3 player path has not been manually smoked yet.
Next step: PR-DEV2-13B should run the manual checklist below.
```

PR-DEV2-13B status:

```text
Manual in-game smoke: not run.
PASS items: none.
FAIL items: none.
NOT RUN items: all manual smoke checklist items below.
Default decision: keep UseV3ControlUI default false.
Reason: RimWorld UI smoke could not be run from the current environment.
Next step: PR-DEV2-13C should run the manual checklist below, or the user should
provide manual smoke results for recording.
```

PR-DEV2-14 status:

```text
Dialog_ShuttleControlV3 no longer directly constructs V2-era icon, boot
animation, invalidating command executor, paint preview, research fingerprint,
read-model, host, or legacy shell bridge services.
PR-DEV2-FIX-14 removed the temporary LegacyBridge compatibility factory and
composition bundle. V3 Shell composition now wires leaf adapters directly.
Remaining dialog V2 hits are compatibility signatures only.
Manual in-game smoke is deferred to the final unified smoke phase.
UseV3ControlUI default remains false.
Next step: PR-DEV2-15 should retire temporary Shell scratch surfaces.
```

Manual V3 canonical entry smoke before changing the default:

```text
A. V3 entry / window behavior
1. Enable UseV3ControlUI in mod settings.
2. Use normal player shuttle gizmo/action to open control UI.
3. Confirm V3 opens, not V2.
4. Close and reopen.
5. Confirm refocus/no duplicate behavior.
6. Open V3 explicit/dev entry if retained.
7. Confirm explicit V2 fallback entry still opens V2.
8. Switch UseV3ControlUI off.
9. Confirm normal OpenControlUI opens V2.

B. V3 shell/global chrome
1. Confirm global command bar appears once.
2. Open Load Cargo.
3. Open Queued Load / Task Queue.
4. Open Page Switch.
5. Open Launch.
6. Confirm shared status/messages still visible.
7. Confirm no header/content overlap.

C. V3 page navigation
1. Main page opens and refreshes.
2. Cargo page opens and renders cargo snapshot.
3. Crew page opens and renders occupants.
4. Defense page opens and renders weapons/shields.
5. Medical page opens and renders patients/procedures.
6. PrisonCell page opens.
7. Processing page opens.
8. ExternalModules page opens.
9. Settings page opens.
10. Switch pages repeatedly and confirm state does not corrupt.

D. Representative page actions
1. Main: install/replace/remove flow opens correctly if safe.
2. Cargo: load dialog opens; queued-load dialog opens; stack unload/transfer if safe.
3. Crew: unload dialog opens.
4. Defense: representative weapon/shield action if safe.
5. Medical: representative patient/procedure action if safe.
6. PrisonCell: representative prisoner action if available.
7. Processing: policy dialog/action if safe.
8. ExternalModules: details dialog/provider panel opens; safe provider command if available.
9. Settings: toggle setting if safe.

E. V2 fallback regression
1. Disable UseV3ControlUI.
2. Open normal control UI.
3. Confirm V2 opens.
4. Switch V2 pages.
5. Confirm V2 modal flows still open.
```
