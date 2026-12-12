# UI V3 Boundary Refactor ExecPlan

> Superseded on 2026-06-02 by the V3 fallback retirement plan.
> This file is kept only as a boundary summary. Do not continue the old
> `V3 shell + V2 compatibility bridge` route.

## Active plan

Use this file as the implementation source of truth:

```text
plans/UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md
```

## Boundary decision

The old boundary goal was to isolate V2 behind `LegacyBridge`. That is no longer
enough. The new goal is to remove V2 from all active UI paths.

```text
Old target: V3 shell + LegacyBridge + V2 fallback.
New target: V3 only, no LegacyBridge, no Source/UI/V2 compile includes.
```

## Updated boundary rules

### `Source/UI/Common`

- Neutral shared UI code only.
- Must not reference `UI.V2` or `UI.V3`.
- May receive V2-era utilities only after they are renamed and detached from V2
  types.

### `Source/UI/V3`

- Owns the active shuttle control UI.
- Owns shell, state, page identity, page frame, page registry, read-model hub,
  global chrome, V3 pages, V3 shared dialogs, and V3 modal/action entry points.
- Must not use `ShuttleControlV2Page`, `ShuttleControlV2ViewState`, V2 page
  renderers, V2 action routers, V2 modal launchers, or V2 dialogs.

### `Source/UI/V3/LegacyBridge`

- Deletion target.
- No new files.
- Existing files must be retired by moving behavior to `UI/Common` or `UI/V3`,
  then deleting the bridge.

### `Source/UI/V2`

- Deletion target.
- No new features.
- No fallback guarantee.
- No new call sites.

## Cancelled instructions from the old plan

The cancelled old plan protected these things: `Source/UI/V2`, V2 adapters,
the old default entry, V2 fallback behavior, and more `LegacyBridge`
containment. Those protections are no longer valid. The current plan deletes or
replaces those surfaces instead.

## Replacement PR order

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

## Guard commands

```bash
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|V2.*Adapter|LegacyBridge|ShuttleLegacy|Compatibility" Source/UI/V3 Source/Core Source/Settings Source/Presentation -g "*.cs"
```

```bash
rg -n "OpenControlUIV2|OpenShuttleControlV2FallbackForDev|FindOpenControlDialogForHost|ToLegacyV2Page|UseV3ControlUI" Source -g "*.cs"
```

```bash
rg -n "UI\\V2" Source/CMC_Shuttle_Extension.csproj
```
