# V3 UI Migration Boundary

This document freezes the intended ownership boundaries for the shuttle control UI
de-V2 migration. The goal is to abandon V2 as the owner of the V3 normal path,
not to delete every stable V2-era implementation.

## Final Ownership

### UI/Common

`Source/UI/Common` is neutral shared UI infrastructure.

Allowed responsibilities:

- Shared layout, style, text, tooltip, feedback, and presentation helpers.
- Shared action interfaces whose parameters are neutral, V3-native, or domain-level.
- Shared read-model cache helpers after they are removed from V2/V3 ownership.
- Small, reusable UI components with no version-specific ownership.

Forbidden responsibilities:

- No `UI.V2` references.
- No `UI.V3` references.
- No V2 page enum, V2 view state, V2 page renderer, V2 dialog, or V3 shell type.
- No runtime/cargo/holder/launch mutation policy.

### UI/V2

`Source/UI/V2` is the legacy fallback UI.

Allowed responsibilities:

- V2 pages, dialogs, page enum, view state, renderer, routers, modal launchers,
  tutorial support, issue panels, search, paint preview, read-model/cache support,
  and legacy fallback draw flow.
- Dependencies on `UI/Common`.

Forbidden responsibilities:

- No `UI.V3` references.
- No ownership of V3 state, V3 page identity, V3 composition, V3 global chrome,
  V3 read-model hub, or V3 normal modal flow.
- No deletion until a dedicated fallback retirement plan proves replacement,
  caller safety, and smoke coverage.

### UI/V3/Shell

`Source/UI/V3/Shell` owns the V3 normal path shell.

Allowed responsibilities:

- V3 window/host orchestration.
- V3 composition root.
- V3 page registry and page lifecycle.
- V3 page identity and navigation.
- V3 page frame and global chrome.
- V3 read-model hub/cache orchestration.
- V3 modal entry points through V3-facing interfaces.

Forbidden responsibilities:

- No direct `UI.V2` references in the final state.
- No direct ownership of V2 view state.
- No use of `ShuttleControlV2Page` as canonical page identity.
- No ordinary V3 action composition under `LegacyBridge`.
- No business policy, cargo transfer, holder transfer, launch transfer, save/load,
  or runtime-system ownership.

If V2 compatibility is still required during migration, shell code must depend on
small V3-facing interfaces and receive compatibility implementations from
`Source/UI/V3/LegacyBridge`.

### UI/V3/State

`Source/UI/V3/State` owns V3-native UI state only.

Allowed responsibilities:

- Current V3 page identity.
- V3 page-local state containers.
- V3-only UI selections, scroll positions, drafts, and transient presentation state.

Forbidden responsibilities:

- No `ShuttleControlV2ViewState`.
- No `LegacyViewState` property or field.
- No canonical `ShuttleControlV2Page`.
- No direct V2 state synchronization. Compatibility sync belongs under
  `UI/V3/LegacyBridge`.

### UI/V3/Pages

`Source/UI/V3/Pages` owns page-specific drawing and page-specific interaction.

Allowed responsibilities:

- Page-specific layout and panels.
- Page-specific model building from narrow page inputs.
- Page-specific action invocation through narrow page actions.
- Page-specific state updates that do not mutate core runtime truth directly.

Forbidden responsibilities:

- No `UI.V2` references.
- No `UI.V3.LegacyBridge` references.
- No direct V2 dialog construction.
- No direct raw runtime/read/write ports such as `IShuttleCommandExecutor`,
  `IShuttleCargoReadPort`, `IShuttleExternalModuleUIReadPort`,
  `IShuttleCargoBackend`, `CompTransporter`, or `leftToLoad`.
- No ownership of global chrome such as load cargo, queued load, page switch, or
  launch buttons.
- No direct runtime/cargo/holder/launch/save mutation.

Pages should receive narrow page models, narrow page actions, page-specific state,
and shell-provided frame services. They should not pull from a global read-model
bag unless that page actually owns the data and the access is scheduled for
PR-DEV2-08 cleanup.

### UI/V3/LegacyBridge

`Source/UI/V3/LegacyBridge` is the only V3 subtree allowed to know about V2.

Allowed responsibilities:

- Compatibility adapters for V2 dialogs, V2 view state, V2 page menu behavior,
  V2 tutorial target services, V2 icon/paint preview services, and other
  transitional V2 fallback flows.
- Thin implementations of V3-facing interfaces when the implementation still
  delegates to V2.

Forbidden responsibilities:

- Must not become the V3 composition root.
- Must not create or own ordinary V3 actions except as a temporary debt targeted
  by PR-DEV2-04.
- Must not expose V2 types back into V3 pages, V3 state, or V3 shell normal-path
  APIs.
- Must not own gameplay behavior, transaction policy, cargo backend state,
  holder transfer, launch transfer, save/load, or runtime systems.

## Dependency Direction

Final dependency direction:

```text
Core / Runtime / Cargo / Assembly / Profile
  -> read ports and command ports
  -> UI-neutral read models and action targets
  -> UI/Common
  -> UI/V3/Shell + UI/V3/State + UI/V3/Pages
  -> UI/V3/LegacyBridge
  -> UI/V2 fallback
```

Forbidden final directions:

```text
UI/Common -> UI/V2
UI/Common -> UI/V3
UI/V2 -> UI/V3
UI/V3/Shell -> UI/V2
UI/V3/State -> UI/V2
UI/V3/Pages -> UI/V2
UI/V3/Pages -> UI/V3/LegacyBridge
```

## Current Migration Policy

Existing violations are tracked migration debt. Do not normalize them as design.

During PR-DEV2 work:

- New V2 compatibility code belongs only under `Source/UI/V3/LegacyBridge`.
- New shared code belongs in `Source/UI/Common` only if it is truly neutral.
- New V3 page code must use narrow page models/actions/state.
- No PR may mix de-V2 architecture cleanup with gameplay behavior changes.
- No PR may touch cargo backend, holder transfer, launch transfer, save/load, or
  runtime systems unless the active PR explicitly requires it.
- No PR may remove V2 fallback without a dedicated retirement plan and exact
  caller audit.

## Boundary Checks

Run these from the repository root.

```bash
rg -n "UI\.V2|UI\.V3" Source/UI/Common -g "*.cs"
```

```bash
rg -n "UI\.V3" Source/UI/V2 -g "*.cs"
```

```bash
rg -n "UI\.V2|ShuttleControlV2ViewState|ShuttleControlV2Page" Source/UI/V3/State Source/UI/V3/Shell Source/UI/V3/Pages -g "*.cs"
```

```bash
rg -n "LegacyBridge" Source/UI/V3/Pages -g "*.cs"
```

```bash
rg -n "IShuttleCommandExecutor|IShuttleCargoReadPort|IShuttleExternalModuleUIReadPort|IShuttleCargoBackend|CompTransporter|leftToLoad" Source/UI/V3/Pages -g "*.cs"
```

```bash
rg -n "CT_Shuttle_UI_LoadCargo|CT_Shuttle_UI_TaskQueue|CT_Shuttle_UI_PageSwitch|CT_Shuttle_UI_Launch" Source/UI/V3/Pages -g "*.cs"
```

Final expected result: no real hits outside explicitly approved compatibility
locations. Until each cleanup PR lands, record current hits as known debt and do
not add new ones.

## PR-DEV2-12 Compatibility Owner Audit

PR-DEV2-12 records the remaining compatibility owners after V3 became a
configurable normal control UI entry. This section is descriptive, not permission
to expand compatibility code.

Known hard-retain fallback:

```text
Source/UI/V2
  Dialog_ShuttleControlV2
  V2 pages
  V2 renderer
  V2 page enum
  V2 view state
  V2 routers
  V2 modal launcher
  V2 issue/diagnostics panels
  V2 tutorial support
  V2 fallback dialogs
  V2 paint preview and icon support
```

These remain because `UseV3ControlUI` defaults to `false` and V2 is still the
explicit fallback. Do not delete them without a dedicated fallback retirement
plan, exact caller audit, and manual smoke.

Known compatibility island:

```text
Source/UI/V3/LegacyBridge
  ShuttleControlPageIdLegacyAdapter
  StateSync/ShuttleControlV3LegacyViewStateBridge
  Shell/ShuttleControlV3PageMenuCompatibility
  Shell/ShuttleControlV3TutorialCompatibility
  Shell/ShuttleControlV3ResearchInvalidationCompatibility
  Shell/DialogLaunchers/*
  Crew/V3CrewLegacyUnloadDialogBridge
  Shell/ShuttleLegacyBootAnimationService
  Shell/ShuttleLegacyIconService
  Shell/ShuttleLegacyPaintPreviewService
  Shell/ShuttleLegacyResearchFingerprintService
  Tutorial/ShuttleLegacyTutorialTargetService
```

These are allowed compatibility residues for now. Each future retirement should
be small and should classify the owner as one of:

```text
Hard-retain V2 fallback
Compatibility adapter
Move-to-Common candidate
Replace-with-V3 candidate
Delete-later candidate
Unexpected normal-path debt
Temporary Shell scratch
```

Known normal-path debt:

```text
Source/UI/V3/Dialog_ShuttleControlV3.cs
  PR-DEV2-14 moved direct V2-era icon, boot animation, invalidating command
  executor, paint preview, research fingerprint, read-model, host, and legacy
  shell bridge construction out of the dialog.

  PR-DEV2-FIX-14 removed the temporary LegacyBridge compatibility
  factory/composition and moved composition ownership back to V3 Shell.

  Remaining V2 hits are compatibility signatures:
    IShuttleControlV2BootAnimationPort
    ShuttleControlV2Page overloads
```

This is not a reason to delete V2. Retire the remaining signatures only after
an exact caller audit and a narrow compatibility-contract PR. Stable icon, paint
preview, and research invalidation implementations are still wrapped by
LegacyBridge and may later move to Common only after neutral interfaces/models
are extracted.

Default setting gate:

```text
UseV3ControlUI default: false
```

Do not change the default to `true` until manual in-game smoke validates V3
normal open/refocus, page switching, global command bar actions, representative
page actions, V2 fallback open/page switching, and explicit V3 dev entry.

## PR-DEV2-13 Default Decision Gate

PR-DEV2-13 did not run RimWorld manual smoke. Therefore:

```text
UseV3ControlUI default remains false.
V3 remains configurable through the normal player entry when the setting is enabled.
V2 remains the explicit fallback and the default normal entry behavior.
```

The default may be reconsidered only after a later PR records one of these:

```text
Full manual smoke passed:
  It is acceptable to consider changing UseV3ControlUI default to true.

Shallow manual smoke passed:
  Prefer keeping default false or deferring the default-true decision.

Manual smoke failed:
  Keep default false and create targeted fix PRs.

Manual smoke not run:
  Keep default false.
```
