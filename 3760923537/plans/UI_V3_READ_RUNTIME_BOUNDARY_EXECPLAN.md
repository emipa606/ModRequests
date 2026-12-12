# UI V3 Read/Runtime Boundary ExecPlan

> Superseded on 2026-06-02 by the V3 fallback retirement plan.
> The previous version classified Cargo and ExternalModules raw runtime paths for
> containment behind compatibility panels. The new target is deletion of V2
> ownership, not containment of fallback.

## Active plan

```text
plans/UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md
```

## Updated boundary principle

Cargo, Main, Settings, ExternalModules, and any other V3 page may keep stable
runtime/read-model semantics, but the owner must be V3 or Common.

```text
Do not carry raw V2 page dependencies in V3 page models.
Do not delegate active V3 drawing to V2 pages.
Do not solve read/runtime boundary issues by adding LegacyBridge payloads.
Move stable read-model/cache behavior to UI/Common or UI/V3, then delete V2 usage.
```

## Replacement work items

These items are now part of `PR-FB-06: Remove V2-backed page/runtime panels`:

- Audit Cargo for any remaining V2 page construction, V2 cargo action router
  dependency, or V2 read-model cache ownership in active V3 draw/action paths.
- Preserve Cargo snapshot revision semantics and heavy/light refresh behavior
  while moving ownership away from V2.
- Audit ExternalModules for raw provider read-port/command executor ownership in
  V3 page models. Keep public third-party API stable, but do not route through
  V2 page adapters.
- Audit Main and Settings for V2 drawer/runtime panel construction.
- Delete any `V2*Adapter` or `LegacyBridge` panel once its behavior is replaced.

## Guard commands

```bash
rg -n "IShuttleCargoReadPort|ShuttleControlV2CargoActionRouter|CargoSnapshotRevision|IShuttleExternalModuleUIReadPort|IShuttleCommandExecutor|new ShuttleControl.*Page|V2.*Adapter|LegacyBridge|UI\.V2" Source/UI/V3 -g "*.cs"
```

Expected final result: no V2-owned active page/runtime paths. Raw domain ports are
allowed only if the owning implementation is V3/Common and the access is a
stable public read/action seam, not a V2 page bridge.
