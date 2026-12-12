# HOTFIX-CARGO-LOAD-02: V3 Search Metrics Cleanup

## Purpose / Big Picture

Clean up two small follow-up details from the V3 Load Cargo draw-path performance hotfix:

- Keep full row metrics from constructing cached search text as a side effect.
- Mark the available-list filter cache dirty after real selection mutations, so non-empty searches that depend on admission/destination/reason text refresh promptly.

This remains a V3 Load Cargo UI-layer patch only.

## Scope

- Update `V3CargoLoadTransferableMetricsResolver.BuildMetrics(...)` so it no longer calls `GetSearchText(...)`.
- Keep `GetSearchText(...)`, `searchTextCache`, and `BuildSearchTextWithoutMass(...)` for non-empty search filtering.
- Mark the available filter dirty after `AdjustSelection(...)`, `SelectAll(...)`, and `ClearSelection(...)`.
- Run Release build and static checks.

## Non-Goals

- Do not change `CargoTransferFilter.cs`.
- Do not change `TransporterUtility.AllSendableItems`.
- Do not change cargo backend, queued-load backend, holder transfer, launch transfer, save/load, ASF compatibility, External SDK cargo, or gameplay cargo rules.
- Do not redesign V3 Load Cargo layout or visuals.
- Do not add per-frame logging, background threads, or new broad classes.

## Touched Files

- `Source/UI/ShuttleControl/Shared/V3CargoLoadTransferableMetrics.cs`
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`
- `plans/HOTFIX_CARGO_LOAD_02_V3_SEARCH_METRICS_CLEANUP_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll` if updated by Release build validation.

## Migration / Save-Load Risk

No save/load risk. This patch adds no persisted fields, Scribe labels, Defs, runtime buckets, holder records, or migration behavior.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
rg "metrics\.SearchText = this\.GetSearchText" Source\UI\ShuttleControl\Shared
rg "GetSearchText\(transferable\)" Source\UI\ShuttleControl\Shared\V3CargoLoadTransferableMetrics.cs
rg "MarkAvailableFilterDirty|MarkFilterDirty" Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoLoadV3.cs
git diff --check
```

## Progress

- [x] 2026-06-14: Removed the `BuildMetrics(...) -> GetSearchText(...)` side effect.
- [x] 2026-06-14: Added `MarkAvailableFilterDirty()` and called it after selection mutations.
- [x] 2026-06-14: Ran Release build, static grep checks, and `git diff --check`.

## Decision Log

- 2026-06-14: Kept `V3CargoLoadTransferableMetrics.SearchText` as an inert field rather than deleting it, to keep the cleanup patch narrow and low-risk.
- 2026-06-14: Dirty the available filter after selection mutation methods only, not in row draw paths or every frame.

## Outcome / Handoff

Implemented the cleanup patch:

- `BuildMetrics(...)` now leaves `metrics.SearchText` as `string.Empty` and no longer constructs search text as a side effect of visible row metrics.
- `GetSearchText(...)`, `searchTextCache`, and `BuildSearchTextWithoutMass(...)` remain in place for non-empty search filtering.
- `AdjustSelection(...)`, `SelectAll(...)`, and `ClearSelection(...)` now mark the available filter dirty after selection mutation.

Verification:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors.
- `rg "metrics\.SearchText = this\.GetSearchText" Source\UI\ShuttleControl\Shared`: 0 matches.
- `rg "GetSearchText\(transferable\)" Source\UI\ShuttleControl\Shared\V3CargoLoadTransferableMetrics.cs`: 0 matches.
- `rg "MarkAvailableFilterDirty|MarkFilterDirty" Source\UI\ShuttleControl\Shared\Dialog_ShuttleCargoLoadV3.cs`: confirms the helper, three selection mutation calls, and the existing read-model refresh dirty mark.
- `git diff --check`: passed with LF-to-CRLF warnings only.

Explicitly not changed:

- `CargoTransferFilter.cs`
- `TransporterUtility.AllSendableItems`
- cargo backend, queued-load backend, holder transfer, launch transfer, save/load
- ASF compatibility
- External SDK cargo
- gameplay cargo rules
- V3 layout or visual design

Remaining risk:

- This patch only completes the V3 Load Cargo draw-path hotfix's search/metrics decoupling details.
- If the window still pauses before it responds, the next investigation should target the cold scan path `BuildLoadCargoReadModel -> CargoTransferFilter -> TransporterUtility.AllSendableItems`.
- This patch does not claim to solve all ASF or large-mod cargo candidate scan cost.
