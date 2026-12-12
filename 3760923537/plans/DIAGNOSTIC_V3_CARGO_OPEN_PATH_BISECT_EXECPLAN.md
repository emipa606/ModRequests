# DIAGNOSTIC-V3-CARGO-OPEN-PATH-BISECT

## Purpose / Big Picture

Add small, default-off diagnostic switches that let testers bisect V3 Cargo / Load Cargo freezes in large mod environments. This task does not attempt to fix the freeze. It provides controlled UI-layer bypasses so the next patch can target the actual V3-only regression rather than guessing at mod conflicts.

## Scope

- Add compile-time diagnostic flags for V3 Cargo and V3 Load Cargo open paths.
- Add a V3 Cargo page skeleton-only path that skips cargo page projection/data/model work.
- Add a V3 Cargo bay model path that skips expensive `ThingFilter.Summary` and `ThingFilter.CopyAllowancesFrom` display work.
- Split the V3 Cargo bay filter diagnostic into summary-only and copy-only switches after the combined bypass passed in-game.
- Add a V3 Load Cargo launcher path that opens the dialog with an empty stub read model and avoids real candidate scanning.
- Add a V3 Load Cargo summary placeholder path that avoids summary panel mass/capacity aggregation draw work.
- Record a short V2/V3 static comparison for the suspected open-path differences.

## Non-Goals

- Do not change `CargoTransferFilter.cs`.
- Do not change `TransporterUtility.AllSendableItems` or candidate semantics.
- Do not change cargo backend, queued-load backend, holder transfer, launch transfer, rollback, recovery, save/load, ASF compatibility, External SDK cargo, or gameplay cargo rules.
- Do not add settings UI, Scribe fields, persisted state, per-frame logs, background threads, or a broad diagnostic framework.
- Do not redesign V3 Cargo or Load Cargo layout/visuals.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/CARGO_PAGE_PERFORMANCE_HOTFIX_EXECPLAN.md`
- `plans/LOAD_CARGO_V2_PERFORMANCE_EXECPLAN.md`
- V2 reference UI path provided by the user: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\UI`
- User request for `diagnostic/v3-cargo-open-path-bisect`

## Architecture Constraints

- UI reads stay behind existing read models/read ports.
- UI writes continue through existing command/action services only.
- Cargo truth stays behind the cargo backend/controller boundary.
- The diagnostic switches must be default `false`, non-persisted, and local to UI open/draw paths.
- No state-layer changes: `AssemblyState`, `ShuttleProfile`, and `RuntimeState` remain untouched.

## Touched Files

- `Source/UI/ShuttleControl/Diagnostics/ShuttleCargoOpenPathDiagnosticFlags.cs`: default-off diagnostic flags.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoPage.cs`: skeleton-only diagnostic draw path.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: combined, summary-only, and copy-only filter display diagnostic bypasses.
- `Source/UI/ShuttleControl/Shell/ModalLaunchers/ShuttleCargoLoadModalLauncher.cs`: stub Load Cargo read model diagnostic path.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`: summary-panel placeholder diagnostic path.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new diagnostic flags file.
- `plans/DIAGNOSTIC_V3_CARGO_OPEN_PATH_BISECT_EXECPLAN.md`: execution record.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output if validation succeeds.

## Migration / Save-Load Risk

No save/load risk. This task adds no Scribe labels, persisted fields, Def names, XML keys, holder records, runtime state buckets, world object data, skyfaller payload data, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1: Diagnostic Flags

- Action: add a small `internal static` flags class with all source-level switches set to `false`.
- Prohibited changes: no settings UI, Scribe, mod settings, or runtime toggles.
- Verification: grep confirms all four flags exist and default to `false`.

### Milestone 2: V3 Cargo Page Bypass

- Action: when `CargoPageSkeletonOnly` is enabled, draw only a simple title/skeleton message and return before projection/model/visible-stack work.
- Prohibited changes: do not call `BuildCargoSnapshot`, `BuildCargoPageModel`, `V3CargoBayModelBuilder`, `ThingFilter.Summary`, `CopyFilter`, visible stack builder, or projection cache in skeleton mode.
- Verification: code path returns before projection key/cache/model work.

### Milestone 3: V3 Cargo Bay Filter Bypass

- Action: when `CargoPageSkipBayFilterSummaryAndCopy` is enabled, use cheap placeholder summaries and `null` copied filters for UI display model fields.
- Prohibited changes: no cargo backend or config apply behavior changes.
- Verification: grep confirms the bypass is in the UI bay model builder only.

### Milestone 4: Load Cargo Dialog Bypasses

- Action: when `LoadCargoUseStubReadModel` is enabled, open the V3 Load Cargo dialog with a minimal empty read model instead of calling the real read port builder.
- Action: when `LoadCargoSkipSummaryPanel` is enabled, draw a placeholder instead of `V3CargoLoadSummaryPanel.Draw(...)`.
- Prohibited changes: do not enable Start Loading or submit cargo operations from the stub model; do not change command actions.
- Verification: static grep confirms the launcher avoids read-port build in the stub branch and summary skip is draw-only.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

```powershell
rg "CargoPageSkeletonOnly|CargoPageSkipBayFilterSummaryAndCopy|LoadCargoUseStubReadModel|LoadCargoSkipSummaryPanel" Source
rg "TransporterUtility\.AllSendableItems|CargoTransferFilter" Source\UI
rg "Scribe_|Scribe\." Source\UI\ShuttleControl
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended in-game diagnostic order:

1. Full V3 baseline, all diagnostic flags false.
2. Enable `CargoPageSkeletonOnly`.
3. Disable skeleton, enable `CargoPageSkipBayFilterSummaryAndCopy`.
4. Disable cargo-page flags, enable `LoadCargoUseStubReadModel`.
5. Disable stub, enable `LoadCargoSkipSummaryPanel`.
6. If none fixes it, suspect outer V3 shell/hub refresh or parent window repaint while child modal is open.

## V2/V3 Static Comparison Notes

This comparison uses the user-provided V2 reference UI path:
`E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\UI`.

1. V2 Cargo page has a cached page model path in `ShuttleControlCargoPage.GetCargoPageModelForUI(...)`, keyed by profile revision, cargo snapshot revision, snapshot shape, control shape, and cargo read port.
2. V2 Cargo page also builds bay filter summaries and copies `ThingFilter` display models in `ShuttleCargoBayCardBuilder`; this is not unique to V3, so the new V3 flag is an isolation switch rather than an assumed fix.
3. V2 Cargo snapshot access is throttled through `ShuttleControlV2ReadModelCache`, with heavy refresh gated by dirty state, refresh interval, and Repaint/cache-missing checks.
4. V3 Cargo page builds a projection through `V3CargoProjectionCache.GetOrBuild(...)` and then builds visible stacks before drawing; the skeleton flag tests whether this V3 projection/model layer is the freeze source.
5. V2 Load Cargo launcher synchronously calls `BuildLoadCargoReadModel()` before opening `Dialog_ShuttleLoadCargoV2`; V3 currently does the same for `Dialog_ShuttleCargoLoadV3`.
6. V2 parent control window has `childModalOpen` suspension and draws only a minimal backdrop while the child dialog is open; V3 has the same broad mechanism in `Dialog_ShuttleControl`.
7. In both V2 and V3 launcher code, the Load Cargo read model is built before `setChildModalOpen(true)`, so a pre-dialog freeze still points at read-model construction/candidate scan rather than parent repaint suspension.

## Progress

- [x] 2026-06-15: Created ExecPlan and recorded scoped diagnostic goals.
- [x] 2026-06-15: Add diagnostic flags and compile include.
- [x] 2026-06-15: Wire V3 Cargo page diagnostics.
- [x] 2026-06-15: Wire V3 Load Cargo diagnostics.
- [x] 2026-06-15: Run build and static verification.
- [x] 2026-06-15: In-game test reported `CargoPageSkeletonOnly=true` does not freeze. Outer V3 shell/window is unlikely to be the immediate freeze source; suspect V3 Cargo page projection/model/visible-stack/filter-summary layer.
- [x] 2026-06-15: In-game test reported `CargoPageSkipBayFilterSummaryAndCopy=true` also does not freeze. Leading suspect is now the V3 bay filter display-model path: `ThingFilter.Summary`, `ThingFilter.CopyAllowancesFrom`, or work directly caused by constructing those UI fields.
- [x] 2026-06-15: Split the bay filter diagnostic into `CargoPageSkipBayFilterSummary` and `CargoPageSkipBayFilterCopy`.
- [x] 2026-06-15: Built summary-only test state: `CargoPageSkipBayFilterSummary=true`, `CargoPageSkipBayFilterCopy=false`, combined skip disabled.
- [x] 2026-06-15: In-game test reported summary-only skip does not freeze. This strongly implicates `ThingFilter.Summary`; next confirmation is copy-only skip with summary restored.
- [x] 2026-06-15: Built copy-only test state: `CargoPageSkipBayFilterSummary=false`, `CargoPageSkipBayFilterCopy=true`, combined skip disabled.
- [x] 2026-06-15: In-game test reported copy-only skip still freezes. `ThingFilter.Summary` is confirmed as the dominant freeze trigger; `CopyAllowancesFrom` alone is not sufficient to avoid the freeze.

## Surprises & Discoveries

- Existing UI profiler diagnostics are settings-driven and runtime-facing; the requested switches are compile-time constants and are intentionally separate.
- `ShuttleLoadCargoReadModel` has a safe empty constructor and defaults `HasTransporter` to `false`, which keeps Start Loading unavailable in stub mode.
- The user-provided V2 reference path confirms V2 and V3 both build the Load Cargo read model before setting the child-modal suspension flag.
- The V2 reference path confirms bay filter summary/copy exists in V2 too, so that diagnostic switch should be interpreted as a path-isolation test, not proof that V3 alone introduced the concept.
- `CargoPageSkeletonOnly=true` passed in the user's freeze environment, which narrows the current Cargo-page freeze away from the outer V3 shell/window and toward Cargo page data/projection/model work.
- `CargoPageSkipBayFilterSummaryAndCopy=true` passed in the user's freeze environment, which narrows the strongest current suspect to bay filter summary/copy display-model construction.
- Current test state isolates `ThingFilter.Summary`: summary is skipped, `CopyAllowancesFrom` still runs.
- `CargoPageSkipBayFilterSummary=true` with `CargoPageSkipBayFilterCopy=false` passed in-game, so `ThingFilter.Summary` is the leading freeze trigger.
- Current test state isolates `ThingFilter.CopyAllowancesFrom`: copy is skipped, `ThingFilter.Summary` runs normally.
- `CargoPageSkipBayFilterCopy=true` with `CargoPageSkipBayFilterSummary=false` still froze in-game, confirming the active freeze path is `ThingFilter.Summary`.

## Decision Log

- 2026-06-15: Use a dedicated small flags class under `UI/ShuttleControl/Diagnostics` instead of existing profiler settings, because the request requires default-off diagnostic-only path switches with no settings/Scribe wiring.
- 2026-06-15: Keep diagnostic bypasses in UI/open-path code only; do not change backend builders or cargo transfer semantics.
- 2026-06-15: Use `static readonly bool` switches instead of `const bool` switches so default-false diagnostic branches do not create unreachable-code warnings in Release builds. Testers can still flip one source file and rebuild.
- 2026-06-15: Keep `LoadCargoUseStubReadModel` in the V3 launcher instead of the cargo read port/backend. This preserves the real candidate scan semantics while allowing the dialog draw path to be tested in isolation.
- 2026-06-15: Split bay filter summary and copy diagnostics before implementing a fix, because the combined passing result was too broad to tell whether `ThingFilter.Summary` or `CopyAllowancesFrom` is the dominant freeze trigger.

## Outcome / Handoff

Implemented `diagnostic/v3-cargo-open-path-bisect`.

Changed:

- Added default-off source-level diagnostic flags for Cargo page skeleton, bay filter summary/copy skip, Load Cargo stub read model, and Load Cargo summary-panel skip.
- Added a skeleton-only early return in `V3CargoPage.Draw(...)` before projection key/cache/model/visible-stack work.
- Added display-model-only placeholders in `V3CargoBayModelBuilder` that skip `ThingFilter.Summary` and `ThingFilter.CopyAllowancesFrom` when the bay filter diagnostic flag is enabled.
- Added a `ShuttleCargoLoadModalLauncher` stub read model branch that avoids `BuildLoadCargoReadModel()` in diagnostic mode while keeping Start Loading unavailable.
- Added a `Dialog_ShuttleCargoLoadV3` summary placeholder that avoids `V3CargoLoadSummaryPanel.Draw(...)` aggregation in diagnostic mode.

Explicitly not changed:

- cargo backend
- `CargoTransferFilter.cs`
- `TransporterUtility.AllSendableItems` semantics
- save/load
- holder/launch transfer
- queued load backend
- External SDK cargo
- ASF compatibility
- gameplay cargo rules

Verification:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors.
- `git diff --check`: passed with LF-to-CRLF warnings only.
- `rg "CargoPageSkeletonOnly|CargoPageSkipBayFilterSummaryAndCopy|LoadCargoUseStubReadModel|LoadCargoSkipSummaryPanel" Source`: confirms the four flags and their scoped call sites.
- `rg "TransporterUtility\.AllSendableItems|CargoTransferFilter" Source\UI`: 0 matches.
- `rg "Scribe_|Scribe\." Source\UI\ShuttleControl`: 0 matches.

Remaining risk:

- This PR does not fix the freeze by itself. It only provides controlled path-bisect switches so the next patch can target the actual V3-only regression instead of guessing mod conflicts.
- The current passing diagnostic combines summary and copy, so the next implementation pass should either split `ThingFilter.Summary` from `ThingFilter.CopyAllowancesFrom` or apply a narrow UI-only fix that avoids both on the Cargo page open path.
- The next implementation pass should remove `ThingFilter.Summary` from the V3 Cargo page open/projection path and use a lightweight UI summary instead. `CopyAllowancesFrom` can be handled separately, but it was not enough to prevent the freeze when summary remained active.
