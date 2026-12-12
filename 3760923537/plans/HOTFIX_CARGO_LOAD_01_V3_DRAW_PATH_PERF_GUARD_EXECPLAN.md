# HOTFIX-CARGO-LOAD-01: V3 Load Cargo Draw-Path Perf Guard

## Purpose / Big Picture

Reduce V3 Load Cargo UI stalls in large mod lists by restoring V2-style draw-path protections around filtering, tooltip construction, and icon rendering. The change is a presentation/read-model consumption hotfix: it should keep load-cargo selection, queue, capacity, mass, admission, cargo backend, and launch behavior unchanged.

## Scope

- Cache V3 Load Cargo filtered row indices so the available list is not rebuilt every IMGUI draw when inputs are unchanged.
- Split search text lookup from full transferable metrics so search does not force mass/stat metrics for every candidate.
- Build row tooltips only for the hovered row.
- Add an instance-level compact icon mode for large Load Cargo lists and use a lightweight icon path in that mode.
- Update this ExecPlan with progress, verification, and handoff.

## Non-Goals

- Do not change `CargoTransferFilter.cs`.
- Do not change `TransporterUtility.AllSendableItems` or candidate semantics.
- Do not change cargo backend, queued-load backend, holder transfer, launch transfer, save/load, or external SDK cargo APIs.
- Do not add ASF-specific compatibility behavior.
- Do not add new persisted fields, Scribe state, or gameplay cargo rules.
- Do not add background-thread scans of RimWorld or Verse objects.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/LOAD_CARGO_V2_PERFORMANCE_EXECPLAN.md`
- User-provided hotfix request for `HOTFIX-CARGO-LOAD-01`

## Architecture Constraints

- UI must read through existing read models/read ports and write through existing commands/actions only.
- Cargo truth stays behind the cargo backend/controller boundary.
- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` are not touched.
- No holder, cargo transfer, rollback, recovery, launch, or save/load ownership changes.
- The hotfix is instance-local UI caching only; no static cache across dialogs.

## Touched Files

- `Source/UI/ShuttleControl/Shared/V3CargoLoadPanelState.cs`: available-list filter cache fields and dirty helpers.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailablePanel.cs`: cached filtering and empty-search direct row mapping.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSearchFilter.cs`: use lightweight search text lookup.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadTransferableMetrics.cs`: separate search text cache from full metrics.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailableRowDrawer.cs`: hover-only tooltip and compact icon option.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectedPanel.cs`: hover-only tooltip and compact icon option.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadDialogStyle.cs`: lightweight compact icon drawing.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`: compute compact icon mode after read-model bind/refresh.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output updated by validation.
- `plans/HOTFIX_CARGO_LOAD_01_V3_DRAW_PATH_PERF_GUARD_EXECPLAN.md`: execution record.

No new `.cs` files are planned, so `Source/CMC_Shuttle_Extension.csproj` should not need compile include changes.

## Migration / Save-Load Risk

No save/load risk. The hotfix adds no persisted fields, Scribe labels, Def names, XML keys, holder records, runtime state buckets, world objects, skyfaller payloads, or migration behavior.

## Implementation Plan / Milestones

1. Filter cache
   - Target files: `V3CargoLoadPanelState.cs`, `V3CargoLoadAvailablePanel.cs`.
   - Behavior: rebuild filtered rows only when search text, tab, source list reference/count, or read-model refresh marks the cache dirty.
   - Prohibited changes: do not change candidate admission or selection semantics.
   - Verification: static grep confirms no unconditional every-draw `RefreshFilteredRows(...)` before search/tab handling.

2. Lightweight search
   - Target files: `V3CargoLoadSearchFilter.cs`, `V3CargoLoadTransferableMetrics.cs`.
   - Behavior: search uses `GetSearchText(...)` cache and avoids full metrics/mass/stat build for filtering.
   - Prohibited changes: do not remove existing searchable fields unless required for safety.
   - Verification: static grep confirms search filter no longer calls `GetMetrics(...)`.

3. Tooltip and icon guards
   - Target files: `V3CargoLoadAvailableRowDrawer.cs`, `V3CargoLoadSelectedPanel.cs`, `V3CargoLoadDialogStyle.cs`, `Dialog_ShuttleCargoLoadV3.cs`.
   - Behavior: tooltip strings are constructed only under `Mouse.IsOver(rect)`; large lists use compact icon drawing.
   - Prohibited changes: do not change row buttons, click behavior, quantity adjustment, or load action.
   - Verification: static grep confirms tooltip construction is hover-gated and compact icon path avoids `Widgets.GetIconFor(Thing)`.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Additional static checks:

```powershell
rg -n "RefreshFilteredRows|BuildFilteredRows|GetMetrics|TooltipHandler\.TipRegion|DrawThingIcon" Source\UI\ShuttleControl\Shared
```

## Manual Test Matrix

Not required for holder/cargo/launch behavior; this task does not change cargo transfer, holder transfer, launch, arrival, rollback, recovery, save/load, or destruction behavior.

Recommended in-game smoke checks:

- Open V3 Load Cargo on a normal mod list and verify passengers/cargo tabs still show candidates.
- Search by item label/def name and clear search.
- Add one, add all, remove, and clear selected rows.
- Start loading selected cargo and verify existing queue confirmation still appears when needed.
- Open the same UI with a large candidate list and confirm scrolling remains responsive.

## Progress

- [x] 2026-06-14: Created ExecPlan and scoped hotfix boundaries.
- [x] 2026-06-14: Implemented filtered-row cache and empty-search direct row mapping in `V3CargoLoadAvailablePanel`.
- [x] 2026-06-14: Split lightweight search text cache from full transferable metrics.
- [x] 2026-06-14: Added hover-only row tooltip construction and large-list compact icon mode.
- [x] 2026-06-14: Ran static checks, `git diff --check`, and Release build.
- [x] 2026-06-14: Updated closeout.

## Surprises & Discoveries

- `git diff --check` reports LF-to-CRLF normalization warnings across the already dirty working tree, but no whitespace errors.
- `metricsResolver.GetDisplayThing(...)` previously routed through full metrics; returning the raw first thing keeps behavior equivalent while preventing admission lookup from forcing mass/stat metrics.

## Decision Log

- 2026-06-14: Keep this PR in the V3 Load Cargo UI layer only. The cold candidate scan remains a known possible follow-up because this hotfix is intended to reduce draw-path stalls without changing cargo backend semantics.
- 2026-06-14: Empty search now uses direct row mapping instead of building an all-row index list. This keeps default open/scroll behavior unchanged while avoiding unnecessary list rebuilds.
- 2026-06-14: Compact icon mode falls back to the lightweight letter fallback when `thing.def.uiIcon` is unavailable, instead of falling through to the full Thing icon resolver.

## Outcome / Handoff

Implemented V3 Load Cargo draw-path guards:

- Filtered rows are rebuilt only when search text, tab, source list reference/count, or explicit dirty state changes.
- Empty search avoids building filtered indices and maps visible rows directly to source transferables.
- Search filtering uses a separate cached search text path instead of full mass/stat metrics.
- Available and selected row tooltips build only for hovered rows.
- Large candidate lists use compact icon rendering through `thing.def.uiIcon` or fallback text.

Explicitly not changed:

- `CargoTransferFilter.cs`
- cargo backend and queued-load backend
- holder transfer, launch transfer, rollback, recovery, save/load
- external SDK cargo APIs
- ASF-specific compatibility
- gameplay cargo admission/capacity/load semantics

Verification:

- `git diff --check`: passed with LF-to-CRLF warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors.
- Static grep confirmed no references to `CargoTransferFilter`, `ExternalSDKCargo`, `Scribe`, or `TransporterUtility.AllSendableItems` in the edited source files.
- Static grep confirmed `V3CargoLoadSearchFilter` no longer calls `metricsResolver.GetMetrics(...)`.

Remaining risk:

- If the window still pauses before first paint, the next investigation should target the cold scan path `BuildLoadCargoReadModel -> CargoTransferFilter -> TransporterUtility.AllSendableItems`.
- This hotfix only reduces V3 Load Cargo draw-path cost; it does not claim to solve all ASF or large-mod cargo candidate scan cost.
- Manual in-game verification with the 240/392 mod lists is still pending.
