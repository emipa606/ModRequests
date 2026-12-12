# Load Cargo Search UI

## Purpose / Big Picture

Add a search box to the Shuttle Control V2 load-cargo dialog so players can filter already-built passenger/cargo candidate rows without rebuilding cargo snapshots or changing load/unload behavior.

## Scope

- Add lightweight UI search classes for normalization, query parsing, per-row search blobs, index caching, result caching, controller state, and drawing.
- Add a transient `SearchCorpusKey` to `ShuttleLoadCargoReadModel`.
- Wire search into `Dialog_ShuttleLoadCargoV2` available-row drawing only.
- Add English and Chinese keyed UI text for the search box, counts, tooltip, and empty result state.
- Update explicit compile includes for new `.cs` files.

## Non-Goals

- Do not change load, unload, queued-load, cargo backend, transporter, holder transfer, or command behavior.
- Do not rescan maps or rebuild cargo snapshots for search.
- Do not persist search state in saves.
- Do not change cargo admission rules, capacity rules, medevac selection, or selection restoration.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`

## Architecture Constraints

- UI reads from `ShuttleLoadCargoReadModel` and existing `TransferableOneWay` rows only.
- Search is a transient UI concern owned by the current dialog instance.
- Cargo backend/controller ownership remains unchanged.
- New `.cs` files must be explicitly included in `Source/CMC_Shuttle_Extension.csproj`.

## Touched Files

- `Source/Cargo/ShuttleLoadCargoReadModel.cs`: add transient search corpus key.
- `Source/Cargo/LoadCargoReadModelBuilder.cs`: set search corpus key after rows are built.
- `Source/UI/V2/Dialog_ShuttleLoadCargoV2.cs`: add search controller/drawer fields.
- `Source/UI/V2/LoadCargo/Dialog_ShuttleLoadCargoV2.Rendering.cs`: draw search box and filtered row indices.
- `Source/UI/V2/LoadCargo/Dialog_ShuttleLoadCargoV2.Lifecycle.cs`: notify search state after read-model refresh.
- `Source/UI/V2/Search/*.cs`: new search classes.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: search UI keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: search UI keys.
- `Source/CMC_Shuttle_Extension.csproj`: compile includes.

## Migration / Save-Load Risk

No save/load risk. `SearchCorpusKey` and search state are transient read-model/UI fields and are not Scribed.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add search model/controller/index/drawer classes and compile includes.
- Verification: project builds.

### Milestone 2

- Action: Add `SearchCorpusKey` to load-cargo read model and compute it from already-built transferables.
- Verification: no cargo backend behavior changes; build passes.

### Milestone 3

- Action: Wire drawer/controller into load-cargo available panel and use row indices for visible filtered rows.
- Verification: build passes and content validation passes.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed. UI manual checks should cover empty query, matching query, no-result query, passenger tab, cargo tab, selection after filtering, refresh button, and tab switching.

## Progress

- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3

## Surprises & Discoveries

- The load-cargo dialog already has a stable split between read-model refresh, row metrics, and rendering, so search could stay entirely in the dialog UI layer.

## Decision Log

- Search will filter existing `TransferableOneWay` row lists by cached row indices; it will not ask read ports for a refreshed model.
- `SearchCorpusKey` is computed from already-built read-model rows and admission rows, then used only to decide when the transient search index/result cache should be rebuilt.
- The search drawer owns only current-window UI input. It does not persist state and does not touch cargo commands.
- Empty searches also return a complete `RowIndices` list. Drawing code treats `RowIndices` as the single source of row visibility instead of interpreting `null` or `IsEmptyQuery`.
- `SearchCorpusKey` uses a transient `long` hash to reduce accidental cache-key collisions while remaining save/load neutral.

## Outcome / Handoff

- Current state: implemented and refined. Load Cargo V2 now has a search box above passenger/cargo tabs, with token-AND filtering, result counts, clear action, no-result empty state, explicit full-row results for empty search, and a `long` search corpus key.
- Verification: `git diff --check` passed; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors; `tools\Test-ShuttleModContent.ps1` passed.
- Next step: in-game UI check for passenger tab, cargo tab, no-result search, and selection behavior while filtered.
