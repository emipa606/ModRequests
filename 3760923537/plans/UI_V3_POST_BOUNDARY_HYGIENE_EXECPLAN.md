# UI V3 Post-Boundary Hygiene ExecPlan

> Cancelled on 2026-06-02.
> This plan intentionally retained fallback, LegacyBridge, V2 adapters, and
> compatibility bridges. That objective is obsolete.

## Replacement

Use the active fallback-retirement plan instead:

```text
plans/UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md
```

## Cancellation rationale

The old hygiene plan optimized the bridge rather than removing it. It asked PRs
to retain:

```text
V2 fallback
LegacyBridge runtime panels
V2 adapters
flat compatibility accessors
fallback action construction
V2 dialog launchers
```

The current product direction is the opposite:

```text
V3-only entry
V3-only quick actions
V3-native page identity and state
V3/Common services instead of ShuttleLegacy* services
V3/Common dialogs instead of Dialog_.*V2 launchers
delete Source/UI/V3/LegacyBridge
delete Source/UI/V2 compile includes and files
```

## Cancelled PRs

Do not continue the old `PR-UI-HYGIENE-*` sequence. In particular, do not execute
PRs whose main outcome is to move V2 drawer/action/dialog construction into
LegacyBridge while retaining fallback behavior.

## New PR sequence

```text
PR-FB-01  Make V3 the only control UI entry
PR-FB-02  Convert quick actions to V3-only
PR-FB-03  Retire V2 page identity and V2 view-state sync
PR-FB-04  Neutralize V2-era shared services
PR-FB-05  Replace remaining V2 dialogs with V3/Common dialogs
PR-FB-06  Remove V2-backed page/runtime panels
PR-FB-07  Delete Source/UI/V3/LegacyBridge
PR-FB-08  Delete Source/UI/V2
PR-FB-09  V3-only smoke and closeout
```

## Closeout condition for this cancelled plan

This file is considered closed when all active PR work references
`UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md` rather than the old hygiene sequence.
