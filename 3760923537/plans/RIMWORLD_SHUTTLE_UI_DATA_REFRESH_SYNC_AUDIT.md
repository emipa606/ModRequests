# DATA-AUDIT-01: V3 Data Synchronization / Refresh Cost / Shared Projection Boundary Audit

## Purpose / Big Picture

Audit the current V3 UI data path before adding new caching or shared projection behavior. The goal is to record, with code references, whether V3 only unified source read-model acquisition or whether it also unified page-level projection data; where pawn/passenger/patient facts are duplicated; how refresh and dirty behavior works; and which future PRs should handle the work without creating a global manager or all-page model.

This is a planning-only task. It intentionally does not implement Cargo cache, pawn snapshots, profiler wiring, or new read-model architecture.

## Scope

- Inspect current V3 source read flow in `Source/UI/Common/ReadModels`, `Source/UI/V3/Shell`, and `Source/UI/V3/Dialog_ShuttleControlV3.cs`.
- Inventory page-level projection work for Main, Cargo, Crew, Medical, PrisonCell, Defense, Processing, ExternalModules, and Settings.
- Compare V3 source acquisition and page projection cost against historical V2 references:
  - current `HEAD` V2 files via `git show`;
  - stable reference snapshot at `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\UI`.
- Inspect refresh, dirty, revision, settings, and profiler/log usage.
- Produce a future PR sequence with explicit boundaries and validation.

## Non-Goals

- No behavior changes.
- No C# implementation files.
- No `.csproj` edits.
- No runtime systems, save/load, cargo backend, holder transfer, launch transfer, command handler, gameplay logic, localization, or UI layout/style behavior changes.
- No restored V2 architecture, V2 dependencies, LegacyBridge, compatibility bridge classes, V2 action routers, or V2 state.
- No super class, global manager, all-page renderer, all-page adapter, or all-page projection builder.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/RIMWORLD_SHUTTLE_UI_ARCHITECTURE_REFACTOR_MASTERPLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_V3_DE_V2_ARCHITECTURE_PLAN.md`
- Historical comparison only: `Source/UI/V2` from `HEAD` and `_ModDevReference/.../UI`.

## Architecture Constraints

- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` remain separate.
- UI reads through read models, read ports, snapshots, and page-local adapters.
- UI writes stay behind commands/actions.
- Cargo truth remains behind the cargo backend/controller boundary.
- Holder transfer, launch transfer, rollback, restore, save/load, and recovery are untouched.
- `ShuttleUIReadModelHub` remains a narrow source acquisition/context fill facade; it must not become a page projection owner.
- Shared future projections must be domain-specific neutral facts, not page models.

## Touched Files

- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: audit, future-work ExecPlan, PERF-01 closeout evidence, DATA-02B correctness closeout, CACHE-PARITY-01 docs-only V2/V3 cache and refresh parity audit, PERF-02 profiler wiring record, SMOKE-01 tracking/manual-smoke status, PERF-03 ExternalModules cache parity record, PERF-03A cache semantics closeout, DATA-03 shared message row cache record, DATA-04 pawn snapshot cache record, SMOKE-01B profiler/smoke readiness closeout, SMOKE-01C partial visual sanity observation, FOUNDATION-01 page input provider split, FOUNDATION-02 chrome/layout contract freeze, and FOUNDATION-03 page style migration playbook/guardrail.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: FOUNDATION-03 cross-reference so old STYLE handoff notes point future page style PRs to the frozen FOUNDATION-02/FOUNDATION-03 guardrails.
- `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`: DATA-FIX-01 narrow Cargo snapshot refresh routing fix.
- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`: PERF-01A page-local projection and visible-stack cache wiring.
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionKey.cs`: PERF-01A immutable Cargo projection cache key.
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`: PERF-01A V3 Cargo key/shape-key builder; PERF-01B public special-filter allowance shape hashing.
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionCache.cs`: PERF-01A Cargo page projection cache.
- `Source/UI/V3/Pages/Cargo/V3CargoVisibleStackCache.cs`: PERF-01A visible stack list cache.
- `Source/CMC_Shuttle_Extension.csproj`: PERF-01A explicit compile includes for new Cargo cache files.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceKind.cs`: DATA-01 neutral pawn presence source-kind flags.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceRecord.cs`: DATA-01 neutral pawn identity/source/classification record.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshot.cs`: DATA-01 read-only pawn presence collection and lookup.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceBuilder.cs`: DATA-01 source-only presence snapshot builder.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusRecord.cs`: DATA-02 neutral pawn dynamic status record.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshot.cs`: DATA-02 read-only pawn dynamic status collection and lookup.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusBuilder.cs`: DATA-02 neutral dynamic status builder; DATA-02B medical patient source-priority merge hardening.
- `Source/UI/V3/Shell/ShuttlePageReadModels.cs`: DATA-01 exposes the neutral presence snapshot in V3 draw context; ISSUE-03 exposes rich Common `CurrentIssues` and `LaunchDiagnostics` lists without changing V3 panels.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: DATA-01 builds the neutral presence snapshot from existing source read models; ISSUE-03 builds Common issue read models during context fill without moving issue UI or actions into the Hub.
- `Source/UI/V3/Pages/Crew/V3CrewPageInputs.cs`: DATA-01 carries presence snapshot into Crew page inputs.
- `Source/UI/V3/Pages/Crew/V3CrewPageModelBuilder.cs`: DATA-01 passes presence snapshot to the Crew read-model builder.
- `Source/UI/V3/Pages/Crew/V3CrewReadModelBuilder.cs`: DATA-01 uses presence records for safe Crew source selection.
- `Source/UI/V3/Pages/Medical/V3MedicalPageInputs.cs`: DATA-01 carries presence snapshot into Medical page inputs.
- `Source/UI/V3/Pages/Medical/V3MedicalPageModelBuilder.cs`: DATA-01 passes presence snapshot to the Medical read-model builder.
- `Source/UI/V3/Pages/Medical/V3MedicalReadModelBuilder.cs`: DATA-01 threads presence snapshot to Medical patient, occupant, and admission builders.
- `Source/UI/V3/Pages/Medical/V3MedicalPatientModelBuilder.cs`: DATA-01 consumes presence label/display/basic kind facts for patient cards.
- `Source/UI/V3/Pages/Medical/V3MedicalAdmissionModelBuilder.cs`: DATA-01 consumes presence label/display/basic kind facts for admission candidates and carriers.
- `Source/UI/V3/Pages/Medical/V3MedicalOccupantModelBuilder.cs`: DATA-01 consumes presence label/display facts for the active doctor occupant.
- `Source/UI/Common/Diagnostics/ShuttleUIProfileSection.cs`: PERF-02 stable V3 UI profiler section ids.
- `Source/UI/Common/Diagnostics/ShuttleUIProfileCounter.cs`: PERF-02 stable V3 UI profiler counter ids.
- `Source/UI/Common/Diagnostics/ShuttleUIProfileScope.cs`: PERF-02 disposable timing scope.
- `Source/UI/Common/Diagnostics/ShuttleUIProfiler.cs`: PERF-02 lightweight V3 UI sampler/counter summary logger.
- `Source/CMC_Shuttle_Extension.csproj`: PERF-02 explicit compile includes for new diagnostics files.
- `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`: PERF-02 source read refresh timing scopes.
- `Source/UI/Common/ReadModels/ShuttleControlSystemMessageCache.cs`: PERF-02 shared system-message refresh timing scope.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: PERF-02 hub fill, pawn presence, dynamic status, shared message conversion, and ExternalModules read scopes.
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionCache.cs`: PERF-02 Cargo projection cache hit/miss counters and miss-build scope.
- `Source/UI/V3/Pages/Cargo/V3CargoVisibleStackCache.cs`: PERF-02 Cargo visible stack cache hit/miss counters and miss-build scope.
- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`: PERF-02 Cargo projection and body draw scopes.
- `Source/UI/V3/Pages/Crew/V3CrewPage.cs`: PERF-02 Crew projection and body draw scopes.
- `Source/UI/V3/Pages/Medical/V3MedicalPage.cs`: PERF-02 Medical projection and body draw scopes.
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesPage.cs`: PERF-02 ExternalModules page projection scope.
- `Source/UI/V3/Shared/V3SharedMessageRowsBuilder.cs`: PERF-02 shared message panel row-build scope; ISSUE-04 adapts Current Issues and Launch Diagnostics tabs from rich Common issue read models.
- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`: ISSUE-04 small V3 adapter from Common rich issue read models to existing V3 shared rows and Common chrome row specs.
- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`: ISSUE-04 consumes rich Current Issues read models while keeping existing system-message rows and chrome ownership.
- `Source/UI/V3/Pages/Main/V3MainPage.cs`: ISSUE-04 passes rich Current Issues from page read models into the Main issue panel without changing page inputs.
- `Assemblies/CeleTech_Shuttle.dll`: updated by PERF-02 Release build.
- `Source/UI/Common/ReadModels/ExternalModules/ShuttleExternalModulesReadModelCache.cs`: PERF-03 Common-side ExternalModules full/badge read-model cache; PERF-03A last-good cache preservation on refresh failure.
- `Source/UI/Common/ReadModels/ExternalModules/ShuttleExternalModulesReadModelCacheKey.cs`: PERF-03 ExternalModules registry/control/selection cache key.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: PERF-03 routes ExternalModules full/badge source lists through the Common cache and marks that cache dirty through existing invalidation.
- `Source/CMC_Shuttle_Extension.csproj`: PERF-03 explicit compile includes for new ExternalModules cache files.
- `Source/UI/V3/Shell/Messages/V3SharedMessageRowCache.cs`: DATA-03 V3 shared/system message row conversion cache.
- `Source/UI/V3/Shell/Messages/V3SharedMessageRowCacheKey.cs`: DATA-03 stable source message fingerprint key for cached V3 shared rows.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: DATA-03 routes shared message row conversion through the row cache and marks it dirty through existing invalidation.
- `Source/CMC_Shuttle_Extension.csproj`: DATA-03 explicit compile includes for new shared message row cache files.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshotCache.cs`: DATA-04 Common-side last-good cache for `ShuttlePawnPresenceSnapshot`.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshotCacheKey.cs`: DATA-04 stable control/cargo pawn-presence fingerprint key.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshotCache.cs`: DATA-04 Common-side last-good cache for `ShuttlePawnDynamicStatusSnapshot`.
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshotCacheKey.cs`: DATA-04 stable presence/included-kind/current-tick dynamic status fingerprint key.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: DATA-04 routes pawn presence and dynamic status snapshot construction through the new caches and marks both dirty through existing invalidation.
- `Source/CMC_Shuttle_Extension.csproj`: DATA-04 explicit compile includes for new pawn snapshot cache files.
- `Source/UI/V3/Shell/Inputs/IShuttlePageInputProvider.cs`: FOUNDATION-01 page input provider interface.
- `Source/UI/V3/Shell/Inputs/ShuttlePageInputBuildContext.cs`: FOUNDATION-01 shared read-model carrier for page input assembly.
- `Source/UI/V3/Shell/Inputs/ShuttlePageInputProviderSet.cs`: FOUNDATION-01 small provider set used by the Hub to fill page inputs.
- `Source/UI/V3/Pages/Main/V3MainPageInputProvider.cs`: FOUNDATION-01 Main page input assembly.
- `Source/UI/V3/Pages/Cargo/V3CargoPageInputProvider.cs`: FOUNDATION-01 Cargo page input assembly.
- `Source/UI/V3/Pages/Crew/V3CrewPageInputProvider.cs`: FOUNDATION-01 Crew page input assembly.
- `Source/UI/V3/Pages/Medical/V3MedicalPageInputProvider.cs`: FOUNDATION-01 Medical page input assembly.
- `Source/UI/V3/Pages/Defense/V3DefensePageInputProvider.cs`: FOUNDATION-01 Defense page input assembly.
- `Source/UI/V3/Pages/Processing/V3ProcessingPageInputProvider.cs`: FOUNDATION-01 Processing page input assembly.
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellPageInputProvider.cs`: FOUNDATION-01 PrisonCell page input assembly.
- `Source/UI/V3/Pages/Settings/V3SettingsPageInputProvider.cs`: FOUNDATION-01 Settings page input assembly.
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesPageInputProvider.cs`: FOUNDATION-01 ExternalModules page input assembly.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: FOUNDATION-01 now delegates `V3*PageInputs` construction to page input providers after preparing shared read models.
- `Source/CMC_Shuttle_Extension.csproj`: FOUNDATION-01 explicit compile includes for new input provider files.

## Migration / Save-Load Risk

No save/load risk. This audit changes no Scribe labels, persisted fields, Def names, runtime state buckets, holder records, world object payloads, migration behavior, runtime systems, or gameplay logic.

## Section 1: V3 Source Read Model Flow

| File / class / method | Reads | Caches | Refreshes / dirty / revision | IMGUI event behavior | Scope |
| --- | --- | --- | --- | --- | --- |
| `Source/UI/V3/Dialog_ShuttleControlV3.cs`, `DrawCurrentPageContentsCore` | Calls `composition.CheckResearchInvalidation()`, `ReadModelSource.GetControlModelForUI()`, `EnsureCurrentPageAvailableAndSync(controlModel)`, then `Host.Draw(inRect, controlModel)` | None directly | Depends on composition/cache | Called from window draw; underlying cache gates refresh to Repaint or cache-missing paths | Global dialog draw entry |
| `Source/UI/V3/Shell/Composition/ShuttleControlV3DialogComposition.cs` | Builds control, cargo, weapon, worktable read ports; constructs cache and hub; wires command invalidation and research invalidation | Owns `ShuttleControlReadModelCache` instance through composition lifetime | `MarkDirty()` calls `readModelCache.MarkDirty()`; research invalidation and invalidating command executor call dirty | Dirty call can occur from commands or draw-time research check; actual rebuild remains cache-policy gated | Global dialog composition |
| `Source/UI/Common/ReadModels/ShuttleControlReadModelCacheReader.cs` | `IShuttleControlReadPort.BuildControlReadModel()`, `IShuttleCargoReadPort.BuildCargoSnapshot()`, `IShuttleWeaponBayReadPort.BuildWeaponBayReadModel()`, `IShuttleAutoWorkTableReadPort.BuildAutoWorkTableReadModel()` | None | Safe wrappers return fallback models and log read failures once | Invoked only when cache decides to refresh | Global neutral source reader |
| `Source/UI/Common/ReadModels/ShuttleControlReadModelRefreshPolicy.cs` | `Find.TickManager.TicksGame`; `CeleTechShuttleMod.EffectiveSettings.ControlRefreshTicks`; `HeavyRefreshTicks`; `Event.current` | None | `ShouldRefresh` returns true for dirty, missing, tick regression, or elapsed interval. Light and heavy refresh are allowed on `EventType.Repaint` or cache missing | Repaint-only for normal refresh; cache-missing bypass allowed | Global policy |
| `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`, `GetControlModelForUI` | Control read port through reader | `cachedControlModel`, `cachedControlModelTick`, `UIModelCacheDirty` | Refreshes on missing or light Repaint plus `ControlRefreshTicks`/dirty. Marks shared messages dirty after rebuild | Repaint-only except missing | Global source model |
| `ShuttleControlReadModelCache.RefreshControlModelForPageMenu` | Control read port | Same control cache | Unconditional rebuild; marks shared messages dirty | Any caller event | Global source model for page menu |
| `ShuttleControlReadModelCache.GetCargoSnapshotForUI(bool heavyAllowed)` | Cargo read port through reader | `cachedCargoSnapshot`, `cachedCargoSnapshotTick`, `cargoSnapshotDirty`, `cachedCargoSnapshotRevision` | Missing refreshes immediately. Dirty refresh requires heavy Repaint. If `heavyAllowed` is false, returns cached data without interval refresh. If `heavyAllowed` is true, interval refresh uses `HeavyRefreshTicks`. Revision increments only on refresh | Repaint-only for heavy refresh except missing | Global source cargo snapshot |
| `ShuttleControlReadModelCache.GetCargoSnapshotForCargoPageUI` | Cargo read port through reader | Same cargo cache | As of DATA-FIX-01, delegates to `GetCargoSnapshotForUI(true)`: missing refreshes immediately, dirty refreshes on heavy Repaint, and clean snapshots refresh on the configured heavy interval | Repaint-only for dirty/interval refresh except missing | Cargo page source snapshot path |
| `ShuttleControlReadModelCache.GetWeaponBayModelForUI(bool heavyAllowed)` | Weapon read port through reader | `cachedWeaponBayModel`, `cachedWeaponBayModelTick`, `weaponBayModelDirty` | Missing refresh may return `Empty` on non-Repaint if light refresh is not allowed. Dirty refresh requires heavy Repaint. If `heavyAllowed`, interval refresh uses `HeavyRefreshTicks` even when not dirty | Repaint-gated except allowed missing path | Global/Defense-heavy source model |
| `ShuttleControlReadModelCache.GetAutoWorkTableModelForUI` | Auto worktable read port through reader | `cachedAutoWorkTableModel`, `cachedAutoWorkTableModelTick`, `autoWorkTableModelDirty` | Missing or heavy Repaint plus `HeavyRefreshTicks`/dirty | Repaint-only except missing | Processing source model |
| `ShuttleControlSystemMessageCache.GetSharedMessagesForUI` | Control model and cargo snapshot | `cachedSharedMessages`, tick, dirty, tracker state | Refreshes on missing or light Repaint plus `ControlRefreshTicks`/dirty. It assigns tracked messages back to `controlModel.SystemMessages` | Repaint-only except missing | Shared source message model |
| `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`, `FillContext` | Shared cache plus cargo read port, external module UI read port | No page projection cache; fills one `ShuttlePageDrawContext` | Per draw: picks page-specific source models, cargo region settings, message rows, external module models | Runs on each host draw; source models internally Repaint-gated | Global context fill facade |
| `ShuttleUIReadModelHub.GetCargoRegionSettingsForPage` | `IShuttleCargoReadPort.GetCargoRegionSettings(i, regionCount)` | None | Cargo page only; loops all regions every context fill | Every draw on Cargo page | Cargo-specific source settings |
| `ShuttleUIReadModelHub.BuildSharedMessageRowsForUI` | Shared message cache | No row conversion cache | Converts `ShuttleSystemMessageModel` to `V3SharedMessageRow` each context fill | Every draw | Shared V3 row adapter |
| `ShuttleUIReadModelHub.GetExternalModuleModelsForPage` | `BuildExternalModuleUIReadModels()` on ExternalModules; `BuildExternalModuleUIBadgeReadModels()` on Main | None in hub | No dirty/revision gate visible in hub | Every draw for those pages | Page-specific external module source |
| `Source/UI/V3/Shell/ShuttleControlV3Host.cs`, `Draw` | Receives control model; calls page context binder; draws current page | One reusable `ShuttlePageDrawContext`; cached page instances via registry | Page changes and some host operations call `MarkDirty()`; then `state.ClearDirty()` after draw | Every host draw | Global shell and page lifetime |
| `Source/UI/V3/Shell/ShuttlePageDrawContext.cs` and `ShuttlePageReadModels.cs` | Holds filled read model references and page inputs | Reused object, but not a projection cache | Values overwritten by hub each draw | Every draw | Shared draw payload |

Conclusion: V3 has unified source read model acquisition through the common cache and hub. It has not unified page-level projection data; most page builders still rebuild page-specific models each draw.

## Section 2: Per-Page Data Acquisition Inventory

| Page | Source read models consumed | Page builders / projection models | Every draw? | Cached? | Cargo scan? | Pawn / health / needs scan? | Visible row/list rebuild? |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Main | `ControlModel`, `CargoSnapshot` via `GetCargoSnapshotForUI(false)`, `WeaponBayModel` via `GetWeaponBayModelForUI(false)`, badge external models, shared messages | `V3MainPageModelBuilder.Fill` fills `V3MainPageModel` | Yes | No page projection cache | Uses cached snapshot values, no full page cargo stack scan found | No page-local pawn health scan found | Main panels draw from model each draw |
| Cargo | `ControlModel`, `CargoSnapshot` via `GetCargoSnapshotForCargoPageUI`, cargo region settings, shared messages | `V3CargoPageModelBuilder`, `V3CargoReadModelBuilder`, `V3CargoBayModelBuilder`, `V3CargoStackModelBuilder`, `V3CargoSelection` build `V3CargoPageReadModel` and visible stacks | Yes | No page model cache. `V3CargoPageState.TrackCargoSnapshotRevision` records last revision but does not key a cache | Yes. Normal cargo loops `cargoSnapshot.Items`; refrigerated cargo loops module items; capacity summary scans snapshot | Cargo stack builder excludes pawn items from ordinary stacks; Cargo does not present pawn facts except source snapshot contains them | Yes. `BuildVisibleStacks` filters by selected category every draw |
| Crew | `ControlModel`, `CargoSnapshot` | `V3CrewPageModelBuilder`, `V3CrewReadModelBuilder`, `V3CrewCardModelBuilder` build `V3CrewPageData` | Yes | No | Scans `cargoSnapshot.Items` to find loaded pawns | Yes. Direct `Pawn.needs` reads for cargo pawns; direct pawn classification; `V3CrewPawnHealthIssueBuilder` scans health/hediffs for live pawns | Yes. Crew cards/lists are rebuilt every draw |
| Medical | `ControlModel.MedicalBay` | `V3MedicalPageModelBuilder`, `V3MedicalReadModelBuilder`, patient/admission/occupant/vital/detail builders build `V3MedicalPageReadModel` | Yes | No | No cargo item scan in V3 page builder; upstream medical read model may include cargo/held candidates in control model | Yes. Patient builder uses live pawn for moving capacity; detail builder scans direct hediffs beyond source hediffs; doctor vitals read live pawn needs | Yes. Patient, admission, occupant, metric rows rebuilt every draw |
| PrisonCell | `ControlModel.PrisonCell` | `V3PrisonCellPageModelBuilder`, `V3PrisonCellReadModelBuilder`, prisoner/candidate/worker copy builders | Yes | No | No page-local cargo scan found | V3 page mostly copies upstream prisoner/candidate/worker read models; upstream cached control read model performs pawn scans | Yes. Prisoner/candidate/worker lists copied every draw |
| Defense | `ControlModel`, `WeaponBayModel` via `GetWeaponBayModelForUI(true)` on Defense | `V3DefensePageModelBuilder`, `V3DefenseReadModelBuilder`, weapon/shield/metric builders build `V3DefensePageReadModel` | Yes | No page projection cache | No | No | Weapon/shield rows rebuilt every draw |
| Processing | `ControlModel`, `AutoWorkTableModel` via `GetAutoWorkTableModelForUI` only on Processing | `V3ProcessingPageModelBuilder`, read model/workbench/recipe/bill/metric builders build `V3ProcessingReadModel` | Yes | No page projection cache | No V3 cargo scan; source worktable model may include ingredient status | No pawn scan found in page projection | Workbench, recipe, bill rows rebuilt every draw |
| ExternalModules | `ControlModel`, full external module UI models from read port | `V3ExternalModulesPageModelBuilder`, summary builder, segment label lookup | Yes | No in hub/page | No | No | External module card lists and segment label dictionary rebuilt every draw |
| Settings | No shuttle state beyond settings source | `V3SettingsPageModelBuilder` calls `ShuttleSettingsReadModelBuilder.Build` | Yes | No | No | No | Settings rows/cards rebuilt every draw |

Cargo details:

- Cargo snapshot acquisition is source-cached in `ShuttleControlReadModelCache`; as of DATA-FIX-01, `GetCargoSnapshotForCargoPageUI()` uses the same heavy-aware path as `GetCargoSnapshotForUI(true)`.
- Cargo page projection construction is not cached. `V3CargoPage.Draw` calls `modelBuilder.Fill(...)` each draw, which calls `V3CargoReadModelBuilder.Build(...)`.
- Visible stack construction is not cached. `V3CargoSelection.BuildVisibleStacks(...)` loops all bays/items and filters by selected category each draw.
- `V3CargoPageState.TrackCargoSnapshotRevision(...)` stores the current revision but does not invalidate or serve a cached page model.
- There is no V3 equivalent yet to V2's cargo page model shape-key cache.

Crew / Medical / PrisonCell details:

- Crew derives identity, activity/source, pawn kind, needs, health issues, and presentation in page-local V3 builders.
- Medical derives patient kind/triage, vitals, hediff details, admission rows, occupant rows, and doctor vitals in page-local V3 builders.
- PrisonCell V3 mostly copies `ShuttlePrisonCellReadModel`; the heavier prisoner/candidate/worker facts are built upstream in the cached control read model.
- Cargo excludes pawn items from stack rows, while Crew consumes pawn items from the same cargo snapshot. Cargo therefore participates in pawn presence indirectly through the source snapshot but does not display a shared pawn presence projection.

## Section 3: Shared Pawn / Passenger / Occupant Duplication

Duplicated or overlapping pawn facts were found across Crew and Medical, with PrisonCell relying more on upstream read models:

- Pawn kind classification: `V3CrewClassificationFormatter` and `V3MedicalClassificationFormatter` both distinguish humanlike, mechanoid, animal, entity, colonist, prisoner, slave, and related labels/keys.
- Source/location derivation: `V3CrewReadModelBuilder` merges cargo loaded pawns, habitat occupants, medical patients, and charging mechs. Medical derives patient, occupant, doctor, carrier, and admission views from `controlModel.MedicalBay`. PrisonCell copies prisoner/candidate/worker source rows.
- Needs/vitals: `V3CrewCardModelBuilder` reads direct pawn food/rest/joy/mood for cargo pawns; `V3MedicalVitalModelBuilder.BuildDoctorVitals` reads direct doctor food/rest/mood/joy; upstream Habitat and Medical read models already carry some need/vital facts.
- Health issue derivation: `V3CrewPawnHealthIssueBuilder` directly scans live pawn health, hediffs, capacities, bleed, pain, tendable/tended, immunizable, heatstroke, bloodloss, and injuries. `V3MedicalPatientDetailModelBuilder` also scans direct hediffs and duplicates much of that classification while combining it with `ShuttleMedicalHediffReadModel`.
- Display identity/status: Crew and Medical both build title, fallback icon, appearance/classification tooltip, risk/severity labels, and current activity/patient-state text from overlapping pawn facts.

Future small shared boundary, to implement later:

- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceRecord.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshot.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceBuilder.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusRecord.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshot.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusBuilder.cs`

Required shape:

- Presence records are neutral source/location facts only: pawn id, display thing, def/name labels, loaded cargo/habitat/medical/prison/mech-charge source, source keys, source priority, and optional source model references or IDs.
- Dynamic status records are neutral health/needs/vitals facts only: kind, faction/colonist/prisoner/slave/mech/animal flags, food/rest/joy/mood, energy, consciousness, moving, pain, bleed, hediff issue facts, treatment urgency.
- These classes must not become Crew page models, Medical page models, Prison page models, Cargo page models, all-page models, or action-routing owners.
- Page adapters remain page-local and translate neutral facts into page-specific cards.

## Section 4: Refresh / Dirty / Revision Behavior

1. Main control model refresh interval: `ShuttleControlReadModelRefreshPolicy.ControlRefreshTicks`, resolved from `CeleTechShuttleMod.EffectiveSettings.ControlRefreshTicks`, controls `GetControlModelForUI()` and shared message cache refresh.
2. Heavy UI data refresh interval: `ShuttleControlReadModelRefreshPolicy.HeavyRefreshTicks`, resolved from `EffectiveSettings.HeavyRefreshTicks`, controls heavy interval refresh for cargo snapshots when `GetCargoSnapshotForUI(true)` is used, weapon bay models when heavy allowed, and auto worktable models.
3. Data sources that refresh only when dirty or cache-missing:
   - No current Cargo page source snapshot path remains dirty-only after DATA-FIX-01. Cargo projection and visible stack lists still rebuild instead of using invalidated caches.
   - External module models are rebuilt by the external module read port each applicable page draw; no cache/dirty contract is visible in `ShuttleUIReadModelHub`.
   - Cargo region settings are rebuilt every Cargo page context fill and have no visible dirty/revision key in hub.
4. Data sources that refresh on interval even if not dirty:
   - Control model, on light Repaint and `ControlRefreshTicks`.
   - Cargo snapshot through `GetCargoSnapshotForUI(true)`, including the Cargo page path via `GetCargoSnapshotForCargoPageUI()` after DATA-FIX-01.
   - Weapon bay model when `heavyAllowed` is true.
   - Auto worktable model.
   - Shared message source cache on light interval.
5. Data sources that may become stale if external runtime/job/tick changes do not call `MarkDirty()`:
   - Cargo page snapshot stale risk from missing clean heavy interval refresh was resolved by DATA-FIX-01. Source data can still be stale until the next safe Repaint interval if an external change does not mark dirty.
   - Cargo region settings can be rebuilt every draw but depend on underlying read port state; no snapshot revision key is used by the page projection.
   - External module full/badge models are not cached by hub, but their own source freshness depends on the external read port implementation.
   - Page projections rebuilt from stale source models stay stale until the source cache refreshes or is dirtied.
6. Cargo page snapshot acquisition now reaches heavy interval refresh through `GetCargoSnapshotForCargoPageUI()` delegating to `GetCargoSnapshotForUI(true)`.
7. Page projections are generally not keyed by revisions/fingerprints in V3. Cargo stores `CargoSnapshotRevision` in page state but does not use it to cache the page model. Shared message rows are not keyed by message revision.
8. Page projections that rebuild every draw despite unchanged source data:
   - Cargo page model, visible stacks, category filtering, stats, filter copies, refrigerated stacks.
   - Crew page data/cards.
   - Medical page read model/cards/details/admission/occupants/metrics.
   - PrisonCell copy model.
   - Defense page model.
   - Processing page model.
   - ExternalModules summary and segment labels.
   - Settings read model.

## Section 5: V2 vs V3 Cost Comparison

Historical references used:

- Current `HEAD:Source/UI/V2/ShuttleControlV2ReadModelCache.cs`: a facade over `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`, so current-HEAD V2 and V3 share the same source cache rules.
- Stable reference `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\UI\V2\ShuttleControlV2ReadModelCache.cs`: older direct V2 cache with the same broad concepts: control/heavy refresh ticks, dirty flags, cargo snapshot revision, Repaint gating, and shared message cache.
- Stable reference and current `HEAD` `ShuttleControlCargoPage.cs`: V2 cargo page model cache keyed by profile revision, cargo snapshot revision, cargo snapshot shape key, control shape key, and cargo read port identity.
- Stable reference `ShuttleCargoUIProfiler` in `ShuttleControlCargoPage.cs` and detail cargo dialog: cargo UI timing, cache hit/miss, visible bay/row counts, text/icon timings, and event counts.
- Stable reference `ShuttleControlV2PerfToggles.cs`: settings-fed toggles for cargo icons, compact cargo list, meter detail, UI profiler, and related draw-cost switches.

V2 findings:

- Source read model cache: yes. Current `HEAD` V2 wraps the common cache; stable reference V2 had an equivalent direct implementation.
- Cargo page model cache: yes. `GetCargoPageModelForUI()` cached `ShuttleCargoPageReadModel` with cargo/control shape keys and cargo snapshot revision.
- Cargo visible stack/list cache: partial. V2 had cached bay item counts and virtualized visible row draw ranges; it did not fully cache every filtered visible stack list in the current V3 sense.
- Cargo UI profiler: yes, in `ShuttleCargoUIProfiler`.
- Refresh tick overrides: yes, through effective settings and performance dialogs.
- Dirty/revision logic: yes, source dirty flags and cargo snapshot revision; cargo page model cache used that revision.

V3 findings:

- Source read model caching: yes, through `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`.
- Page-specific projection caching: generally no.
- Cargo projection caching: no V3 page model/shape-key cache yet.
- Visible stack caching: no; `V3CargoSelection.BuildVisibleStacks` rebuilds every draw.
- Pawn status projection caching: no; Crew and Medical rebuild page-local pawn status/card/detail facts every draw from cached source models and live pawn objects.
- Profiler/timing support: runtime/tick profilers and source cargo read timing exist, but no V3 page projection or V3 cargo UI profiler scope is wired.
- Settings-driven refresh control: source cache refresh intervals are configurable; page projection rebuild cost is mostly not configurable.

Evidence-based conclusions:

- V3 source read acquisition is roughly equivalent to V2. Compared to current `HEAD` V2, it is the same common cache. Compared to stable reference V2, it is a refactored common version of similar refresh/dirty/revision behavior.
- Cargo V3 page projection is likely more expensive than V2 for unchanged data because V3 lacks V2's cargo page model cache and visible draw-cost/profiler support, while rebuilding cargo page models and visible stacks every draw.
- Crew/Medical V3 page projection is likely roughly equivalent to or more expensive than V2. V2 also rebuilt Crew/Medical page data per draw, but V3 keeps similar direct pawn/hediff/needs work and spreads it through more page-local builders. There is insufficient evidence that V3 is cheaper.

## Section 6: Configurable Refresh / Performance Settings Audit

| Setting | Classification | Actual usage |
| --- | --- | --- |
| `UIRefreshPreset` | Source read refresh setting, actually used | Feeds `ShuttleEffectiveSettings.ControlRefreshTicks` and `HeavyRefreshTicks` unless advanced overrides are enabled |
| `ControlRefreshTicksOverride` | Source read refresh setting, actually used | Used by `ShuttleControlReadModelRefreshPolicy.ControlRefreshTicks` through effective settings |
| `HeavyRefreshTicksOverride` | Source/heavy read refresh setting, actually used | Used by `ShuttleControlReadModelRefreshPolicy.HeavyRefreshTicks` through effective settings |
| `HeaderMeterStyle` | Drawing/detail setting, actually used | Used by `Source/UI/Common/Chrome/ShuttleHeaderStatusCardDrawer.cs` for numeric/linear/circular/header meter behavior |
| `VisualQuality` | Drawing/detail setting, partially used | Used by V3 boot animation utility and V2-style perf toggle reference; current V3 page projection cost does not key off it |
| `TransparentButtons` / `UseTransparentButtons` | Drawing/detail setting, actually used narrowly | Used in V3 settings dialogs for transparent button styling |
| `HoverGlow` / `UseHoverGlow` | UI-only setting, not actually used yet | Present in effective settings and UI, but no current draw usage found outside constants/settings |
| `WindowAnimations` / `UseWindowAnimations` | Visual effect draw setting, actually used | Used by V3 boot animation controller/utility |
| `SystemUpdateAnimations` / `UseSystemUpdateAnimations` | Visual effect draw setting, actually used | Used by V3 boot animation controller/utility |
| `CargoIcons` / `UseCargoIcons` | Stale for V3 page cost; used in V2 reference | Current V3 search found settings/read-model display only, no V3 cargo draw switch |
| `ForceCompactCargoList` | Stale for V3 page cost; used in V2 reference | Current V3 search found settings/read-model display only, no V3 cargo list behavior switch |
| `EnableUIProfiler` | Stale/dead for current V3 UI measurement | Displayed and saved; no V3 UI profiler scope reads it. Effective setting is gated by Dev Mode |
| `DevTimeCostLoggingEnabled` | Profiler/logging setting, actually used outside page projection | `ShuttleDiagnosticGate.ShouldLogBasicDiagnostics` and cargo read facade low-frequency diagnostics use it, Dev Mode gated |
| `EnablePerformanceSummaryLogs` | Profiler/logging setting, actually used outside page projection | Enables controller tick and weapon runtime PerfSummary sampling/logging through `ShuttleDiagnosticGate` |
| `EnableDetailedPerformanceBreakdownLogs` | Profiler/logging setting, actually used outside page projection | Enables detailed performance breakdown logging when summary logs are enabled and Dev Mode is on |

Required answers:

1. Can the player currently reduce source read refresh cost? Yes. `UIRefreshPreset`, `ControlRefreshTicksOverride`, and `HeavyRefreshTicksOverride` affect source cache refresh intervals.
2. Can the player currently reduce page projection build cost? Mostly no. V3 page projections rebuild every draw and are not keyed by visual/performance settings.
3. Can the player currently reduce heavy cargo list construction cost? Not in current V3. `ForceCompactCargoList` and `CargoIcons` do not appear wired to V3 cargo projection/list construction.
4. Can the player currently reduce visual effect draw cost? Yes, partly. Boot/system update animation settings and visual quality affect V3 boot animation paths. Header meter style affects shared header meter drawing.
5. Are profiler/log settings actually connected to measurement code? Partly. Runtime/controller/weapon/source cargo diagnostics are connected through `ShuttleDiagnosticGate`. `EnableUIProfiler` is not currently connected to V3 page projection/draw timing.

## Section 7: Recommended Future PRs

1. `DATA-AUDIT-01` closeout
   - Target files: this audit plan only.
   - Allowed changes: docs-only clarifications and verification updates.
   - Forbidden changes: any C# behavior, `.csproj`, cargo backend, runtime, holder, launch, command handlers, localization, V2 dependencies.
   - Validation: `git diff --check`; forbidden dependency grep; no new C# classes; optional build only because docs-only.

2. `PERF-01: V3 Cargo Projection Cache`
   - Target files: `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`, `V3CargoPageState.cs`, `V3CargoPageModelBuilder.cs`, `V3CargoReadModelBuilder.cs`, `V3CargoSelection.cs`; optionally small page-local cache files under `Source/UI/V3/Pages/Cargo`.
   - Allowed changes: page-local cargo page model cache keyed by profile revision, cargo snapshot revision, cargo/control shape keys; visible stack cache keyed by cached page model revision and selected category; cache hit/miss counters if local.
   - Forbidden changes: cargo backend, transporter contents, cargo commands, holder transfer, launch, `ShuttleUIReadModelHub` owning cargo projection, global manager.
   - Validation: `git diff --check`; Release build if C# changed; manual Cargo page smoke: load, queued load, unload, refrigerated cargo display, category filter, selection after cargo changes.

3. `DATA-01: Shared Pawn Presence Snapshot` (completed below)
   - Target files: new small files under `Source/UI/Common/ReadModels/Pawns`; Crew/Medical/Prison/Cargo adapters in later PRs only if scoped.
   - Allowed changes: neutral presence facts and builder using existing control/cargo read models.
   - Forbidden changes: page model replacement, action routing, live holder mutation, save/load, all-page model, global pawn manager.
   - Validation: Release build; grep for V2 dependencies; compare Crew/Medical/Prison/Cargo visible counts before/after where adapters are touched.

4. `DATA-02: Shared Pawn Dynamic Status Snapshot` (completed below)
   - Target files: new small dynamic status records/builders under `Source/UI/Common/ReadModels/Pawns`; page-local adapters as needed.
   - Allowed changes: neutral health/needs/vitals facts only.
   - Forbidden changes: treatment policy, medical commands, holder/launch behavior, page-specific cards in common layer.
   - Validation: Release build; manual Crew/Medical health/needs/vitals display checks for human, mech, animal, prisoner, patient, doctor.

5. `PERF-02: V3 UI Profiler Scope Wiring`
   - Target files: small profiler scope utility under `Source/UI/V3/Shell` or `Source/UI/Common/Diagnostics`; V3 Cargo/Crew/Medical projection entry points.
   - Allowed changes: timing scopes for source read, page projection, draw, cache hit/miss, visible row counts; use existing Dev Mode/settings gates.
   - Forbidden changes: profiler owns data flow, global page manager, gameplay logic, non-Dev spam.
   - Validation: Release build; Dev Mode on/off log smoke; confirm no logs when disabled.

6. `DATA-03: Shared Message Rows Cache`
   - Target files: `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs` or a small V3 message row cache under `Source/UI/V3/Shell`.
   - Allowed changes: revision/reference keyed conversion cache from shared neutral messages to `V3SharedMessageRow`.
   - Forbidden changes: message business policy, source message tracker semantics, all-page projection ownership.
   - Validation: Release build; messages update after command/research/cargo changes; no duplicate stale messages.

7. `UI-OPTIONS-01: Visual Options Object`
   - Target files: `Source/UI/Common` drawers, V3 shell/page context, settings read model.
   - Allowed changes: pass a small immutable visual options object into drawers that need it.
   - Forbidden changes: settings persistence changes, global UI data manager, page projection cache changes.
   - Validation: Release build; visual settings smoke for header meter, animations, transparent buttons, cargo icon/compact options if wired.

## Section 8: Anti-Super-Class Rules For Future Work

Future work must not create:

- one global read model manager;
- one global pawn manager;
- one global page projection builder;
- one all-page data hub;
- one all-page model;
- one class that knows all page models and builds them;
- a class that owns source reads, page projections, action routing, caching, and profiling together;
- a larger `ShuttleUIReadModelHub` that performs page projection work.

Explicitly forbidden names and shapes:

- `ReadModelManager`
- `DataManager`
- `PassengerManager`
- `PawnManager`
- `ProjectionManager`
- `UnifiedReadModelManager`
- `UnifiedPassengerModel`
- `AllPageProjectionBuilder`
- `PageDataHub`
- `GlobalRevisionManager`
- any mega class, all-page renderer, all-page adapter, global all-page builder, global pawn/passenger manager, or global read model manager.

Preferred pattern:

- Source acquisition hub stays narrow.
- Shared projections are domain-specific and neutral.
- Page adapters stay page-local.
- Caches are page-local or domain-local.
- Profiler is scope-based and does not own data flow.
- `ShuttleUIReadModelHub` may provide source snapshots to pages, but page projection remains outside the hub.

## PERF-01: V3 Cargo Projection Cache Closeout

Post-PERF-01A note: this closeout records the pre-implementation state that existed before PERF-01A. PERF-01A below now implements the V3 Cargo page-local projection cache and visible stack cache that this closeout identified as missing.

### 1. Changed Files

PERF-01 cache implementation files found in current source:

- New files: none. No `V3CargoProjectionCache`, visible stack cache, Cargo cache key, or Cargo projection revision file exists under `Source/UI/V3/Pages/Cargo`.
- Modified Cargo UI files: none found by `git diff -- Source\UI\V3\Pages\Cargo`; current Cargo page code still calls `V3CargoPageModelBuilder.Fill(...)` and `V3CargoSelection.BuildVisibleStacks(...)` during draw.
- Modified docs: `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md` was updated for this closeout.
- Modified csproj: no PERF-01 Cargo cache include was added. `Source/CMC_Shuttle_Extension.csproj` is modified in the broader dirty worktree for V2 removal/V3 migration work, but inspection found no Cargo projection cache entry.
- Build artifact: `dotnet build ... -p:Configuration=Release -p:Platform=AnyCPU` output `Assemblies/CeleTech_Shuttle.dll`; the artifact was already modified in the dirty worktree before this closeout.

The worktree contains many pre-existing V2-removal and V3-migration changes outside PERF-01. This closeout did not modify source code.

### 2. Cache Ownership

No V3 Cargo projection cache implementation is present in the current source. Therefore there is no implemented cache owner to close out.

Current state:

- `V3CargoPage` owns page state and calls the page model builder every draw.
- `V3CargoPageModelBuilder` builds/fills the page model every draw.
- `V3CargoSelection` builds visible stack lists every draw.

The cache is not owned by:

- `ShuttleUIReadModelHub`;
- common read model cache;
- any global manager;
- any all-page projection system.

### 3. Projection Cache Key

No projection cache key is implemented. The current Cargo page does not key projection reuse by:

- profile/control revision;
- cargo snapshot revision;
- cargo snapshot shape key;
- control shape key;
- cargo region settings shape key;
- UI setting key.

Current evidence:

- `V3CargoPageState.LastCargoSnapshotRevision` stores the latest source cargo snapshot revision, but it is not used as a cache key.
- `V3CargoPage.Draw` still calls `modelBuilder.Fill(...)` each draw.
- `V3CargoPageModelBuilder.Fill(...)` still calls `V3CargoReadModelBuilder.Build(...)` each draw.

### 4. Cargo Snapshot Shape Key

The implementation did not adapt the old V2-style Cargo snapshot shape key logic.

No V3 shape key currently covers:

- stack count;
- item count;
- loaded stack count;
- assigned load count;
- refrigerated stack count;
- mass values;
- capacity values;
- region count;
- transporter state;
- medical patient mass/count.

This remains follow-up debt for the next Cargo cache implementation. The V2 reference had shape-key logic in `ShuttleControlCargoPage.GetCargoPageModelForUI(...)`; V3 has not yet ported that idea into a page-local cache.

### 5. Control Shape Key

The implementation did not adapt the old V2-style control shape key logic.

No V3 Cargo projection key currently covers:

- internal bus power;
- cargo logistics availability;
- transfer support;
- consumption/deposit support;
- max stacks moved per tick;
- cargo region count;
- cargo mass capacity.

This remains follow-up debt for the next Cargo cache implementation.

### 6. Visible Stack Cache

`V3CargoSelection.BuildVisibleStacks(...)` is not cached.

Current behavior:

- `V3CargoPage.Draw` calls `BuildVisibleStacks(...)` every draw.
- `BuildVisibleStacks(...)` loops the current page model bays and items and filters by selected category every call.
- `V3CargoStackListPanel.GetVisibleStacksForBay(...)` also builds a per-bay filtered list for drawing.

No visible stack cache key is implemented. Deferred expected key fields:

- Cargo projection key or projection revision;
- selected category/filter;
- selected bay/filter if added later;
- search/sort if added later.

Visible stack cache was deferred because no PERF-01 cache implementation is present in current source.

### 7. Invalidation Conditions

No Cargo page projection cache exists, so there are no implemented invalidation conditions.

Current source behavior still rebuilds instead of invalidating/reusing a cache:

- cargo snapshot revision changed: `V3CargoPageState.TrackCargoSnapshotRevision(...)` records it, but no cache is invalidated;
- cargo snapshot shape key changed: no shape key exists;
- control/profile revision changed: no Cargo projection key uses it;
- control shape key changed: no shape key exists;
- cargo region settings changed: region settings are read by the hub for Cargo page context, but no Cargo projection cache key uses them;
- relevant UI setting changed: no UI setting key exists;
- Cargo command changed state and marked dirty: common source read cache can be dirtied, but no page projection cache exists to invalidate;
- selected category changed: visible stacks rebuild every draw, so selection does not invalidate a cache.

### 8. Source Snapshot Heavy Refresh

Fixed in DATA-FIX-01.

The DATA-AUDIT-01 risk was:

`Cargo page snapshot path refreshes on missing/dirty, not clean heavy interval.`

DATA-FIX-01 changed:

- `ShuttleControlReadModelCache.GetCargoSnapshotForCargoPageUI()` now delegates to `GetCargoSnapshotForUI(true)`.
- `ShuttleUIReadModelHub.GetCargoSnapshotForPage(...)` still calls `readModelCache.GetCargoSnapshotForCargoPageUI()` for the Cargo page.
- The Cargo page path now reaches missing refresh, dirty heavy Repaint refresh, and clean heavy interval refresh through the existing shared cache logic.

### 9. Behavior Scope

Confirmed for this closeout:

- no cargo backend changes;
- no holder/launch transfer changes;
- no queued-load runtime changes;
- no command handler changes;
- no save/load changes;
- no non-Cargo page behavior changes;
- no source code changes made by this closeout.

The broader working tree contains unrelated V3 migration changes, but this PERF-01 closeout touched only this plan document.

### 10. Validation

1. `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
2. Release build: passed. Command: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`. Result: 0 warnings, 0 errors, output to `Assemblies\CeleTech_Shuttle.dll`.
3. Forbidden grep result: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
4. No-super-class check: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for new `Manager`, `Unified`, `Mega`, `AllPages`, `ReadModelManager`, `ProjectionManager`, `CargoManager`, `DataManager`, `UnifiedReadModelManager`, `AllPageProjectionBuilder`, `PageDataHub`, or `GlobalRevisionManager` class/name patterns.
5. Cargo static/manual smoke result: static inspection completed; no Cargo projection cache implementation was found. Manual in-game Cargo smoke was not run; only static/build validation was completed.

### 11. Cargo Smoke Checklist

Manual in-game Cargo smoke was not run; only static/build validation was completed.

### 12. Remaining Risks

- PERF-01 Cargo projection cache is not implemented in current source.
- Visible stack cache remains deferred.
- UI settings are not included in a Cargo projection cache key because no key exists yet.
- External runtime changes that do not mark the source read cache dirty can still remain stale until the next safe heavy Repaint interval.
- No manual in-game Cargo smoke was run.
- The working tree is heavily dirty with unrelated V2-removal/V3-migration work, so future cache work should isolate Cargo changes carefully.

### 13. Next Recommended PR

`PERF-01A: V3 Cargo Projection Cache Implementation`

Reason: the source snapshot clean heavy refresh risk is resolved; the remaining Cargo performance work is the page-local projection and visible stack cache.

Post-PERF-01A status: implemented by the PERF-01A section below. PERF-01B static correctness review and DATA-01 pawn presence boundary work are also complete below. The next recommended PR is now `DATA-02: Shared Pawn Dynamic Status Snapshot` or `PERF-02: V3 UI Profiler Scope Wiring`, unless manual Cargo validation finds a new cache correctness issue.

## DATA-FIX-01: Cargo Snapshot Clean Heavy Refresh

### 1. Previous Cargo Snapshot Acquisition Path

Previous V3 Cargo path:

```text
V3CargoPage.Draw
  -> V3CargoPageModelBuilder.Fill(context.CargoInputs)
  -> ShuttleUIReadModelHub.FillContext
  -> ShuttleUIReadModelHub.GetCargoSnapshotForPage(ShuttleControlPageId.Cargo)
  -> ShuttleControlReadModelCache.GetCargoSnapshotForCargoPageUI()
```

Before DATA-FIX-01, `GetCargoSnapshotForCargoPageUI()` handled:

- missing-cache refresh immediately;
- dirty refresh when `CanRefreshHeavyUINow(...)` allowed it, normally on Repaint;
- clean cache hit reuse.

It did not call `ShouldRefresh(...)` with `GetHeavyUICacheRefreshTicks()` for clean snapshots.

### 2. Why It Could Become Stale

If Cargo-related source state changed without a UI command or other path calling `MarkDirty()`, the Cargo page could keep reusing the cached cargo snapshot indefinitely after the initial load. The clean heavy interval refresh logic existed in `GetCargoSnapshotForUI(true)`, but the Cargo page-specific method did not reach it.

### 3. Exact Method Changed

- `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`
- Method changed: `GetCargoSnapshotForCargoPageUI()`

The method now returns `this.GetCargoSnapshotForUI(true)`.

### 4. New Refresh Behavior

New V3 Cargo path:

```text
V3CargoPage.Draw
  -> V3CargoPageModelBuilder.Fill(context.CargoInputs)
  -> ShuttleUIReadModelHub.FillContext
  -> ShuttleUIReadModelHub.GetCargoSnapshotForPage(ShuttleControlPageId.Cargo)
  -> ShuttleControlReadModelCache.GetCargoSnapshotForCargoPageUI()
  -> ShuttleControlReadModelCache.GetCargoSnapshotForUI(true)
```

Behavior now:

- cache missing: rebuilds immediately, preserving existing behavior;
- dirty: rebuilds on the next heavy-safe event, preserving dirty behavior;
- clean and heavy interval elapsed: rebuilds on the next heavy-safe event;
- clean and interval not elapsed: reuses the cached snapshot.

### 5. Repaint Gating

Repaint gating is preserved. Clean heavy interval refresh uses the existing `CanRefreshHeavyUINow(...)` policy, which allows refresh when `Event.current` is null, on `EventType.Repaint`, or when the cache is missing. It does not rebuild on every Layout or MouseMove event.

### 6. Dirty Refresh

Dirty refresh still works. `MarkDirty()` still sets `cargoSnapshotDirty = true`, and `GetCargoSnapshotForUI(true)` still refreshes dirty cargo snapshots when `CanRefreshHeavyUINow(...)` allows it.

### 7. CargoSnapshotRevision Behavior

`CargoSnapshotRevision` behavior did not change. It still increments only inside `RefreshCargoSnapshotCache(int ticks)`, which runs when a new snapshot is built. Cache hits do not increment the revision.

### 8. Intentionally Not Changed

- No Cargo projection cache was added.
- No visible stack cache was added.
- No shared pawn snapshot logic was added.
- No profiler architecture was added.
- No Cargo page draw/model builder behavior was changed.
- No cargo backend, holder transfer, launch transfer, queued-load runtime, command handler, gameplay logic, or save/load behavior was changed.
- No V2 dependency, LegacyBridge, manager, super class, or all-page system was introduced.

### 9. Next Recommended PR

`PERF-01A: V3 Cargo Projection Cache Implementation`

Reason: Cargo source snapshots now clean-refresh on the heavy interval. The remaining performance work is page-local Cargo projection caching and visible stack caching.

### 10. Validation

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build: passed. Command: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`. Result: 0 warnings, 0 errors, output to `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class check: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for the forbidden manager/super-class patterns.
- No Cargo projection cache check: no matches for `V3CargoProjectionCache`, `V3CargoProjectionKey`, `V3CargoVisibleStackCache`, `VisibleStackCache`, `CargoProjectionCache`, or `ProjectionCache` in the V3 Cargo/common/shell scopes.
- Static verification: Cargo page snapshot path now reaches `GetCargoSnapshotForUI(true)`; dirty refresh still exists; missing-cache refresh still exists; clean cache hit still reuses the cached snapshot; refresh remains heavy/Repaint-gated; `CargoSnapshotRevision` is not incremented on cache hit; no Cargo projection cache was added.
- Manual smoke: not run. Manual in-game Cargo smoke was not run; only static/build validation was completed.

## PERF-01A: V3 Cargo Projection Cache Implementation

### 1. Cargo Build Path

Before PERF-01A:

```text
V3CargoPage.Draw(...)
  -> V3CargoPageModelBuilder.Fill(context.CargoInputs)
  -> V3CargoReadModelBuilder.Build(...)
  -> V3CargoSelection.BuildVisibleStacks(...)
```

After PERF-01A:

```text
V3CargoPage.Draw(...)
  -> V3CargoProjectionKeyBuilder.Build(context.CargoInputs)
  -> V3CargoProjectionCache.GetOrBuild(...)
     -> V3CargoPageModelBuilder.Fill(...) only on projection cache miss
     -> V3CargoReadModelBuilder.Build(...) only on projection cache miss
  -> V3CargoVisibleStackCache.GetOrBuild(...)
     -> V3CargoSelection.BuildVisibleStacks(...) only on visible stack cache miss
```

### 2. Files And Ownership

Added:

- `Source/UI/V3/Pages/Cargo/V3CargoProjectionKey.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionCache.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoVisibleStackCache.cs`

Modified:

- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

Cache ownership:

- `V3CargoPage` owns `V3CargoProjectionKeyBuilder`, `V3CargoProjectionCache`, and `V3CargoVisibleStackCache`.
- `V3CargoProjectionCache` owns one cached `V3CargoPageModel` entry and a projection revision.
- `V3CargoVisibleStackCache` owns one cached visible stack list.
- No cache is stored in `ShuttleUIReadModelHub`, common read model cache, a static global, a manager, or an all-page projection class.

### 3. Projection Key Fields

`V3CargoProjectionKey` fields:

- profile revision;
- cargo snapshot revision;
- cargo snapshot shape key;
- control shape key;
- cargo region settings shape key;
- UI setting shape key.

On projection cache hit, PERF-01A refreshes the cached page model source references (`ControlModel`, `CargoSnapshot`, and `CargoSnapshotRevision`) from current inputs while reusing the previously built `CargoPageModel`. This keeps header/source display fields current when projection-shaping data is unchanged.

### 4. Cargo Snapshot Shape Key

The Cargo snapshot shape key adapts the old V2 aggregate key and adds item/module shape guards used by V3 projection:

- transporter availability;
- cargo region count;
- stack/thing counts;
- loaded stack/thing counts;
- assigned stack/thing counts;
- blocked stack count;
- refrigerated stack/thing counts;
- medical patient count/mass;
- external runtime mass contribution count;
- normal item list count;
- refrigerated module list count;
- structural mass;
- loaded mass;
- queued mass;
- total planned mass;
- external runtime mass;
- compatibility mass usage aliases;
- mass capacity;
- refrigerated mass;
- normal cargo item identity/count/mass/source/region flags;
- refrigerated module identity/enabled/cooling/filter/auto-transfer/capacity/mass/count fields;
- refrigerated item identity/count/mass fields.

### 5. Control Shape Key

The control shape key includes the requested V2-style fields:

- internal bus power;
- cargo logistics availability;
- item transfer support;
- item consumption support;
- item deposit support;
- max stacks moved per tick;
- cargo region count;
- cargo mass capacity.

It also includes nutrition-distribution support and a Cargo-local module-slot shape for fields `V3CargoModuleLookup` reads while building logistics rows:

- segment slot id/type and installed segment identity/label/type;
- module slot id/type;
- installed module instance id;
- installed module def name;
- installed module label;
- installed module type id;
- installed module enabled state.

### 6. Cargo Region Settings Shape Key

The region settings key uses V3 `ShuttleCargoRegionReadModel` fields instead of old V2 read-port reference equality:

- region list count;
- region index;
- display label;
- human/animal/mech allowance flags;
- item filter shape.

The filter shape includes public `ThingFilter` display/allowance data:

- summary;
- `OnlySpecialFilters`;
- allowed def count;
- order-independent allowed def hash/count;
- allowed hit point range;
- allowed mental break chance range;
- allowed quality range;
- `CaresAboutHitPoints`.

PERF-01B update: public special-filter allowances are now hashed by the Cargo filter shape key below. Remaining limitation: the key still avoids reflection/private-field hashing by design.

### 7. UI Setting Key Decision

The UI setting shape key is present but currently returns `0`. PERF-01A inspected current V3 Cargo usage and did not find `ForceCompactCargoList`, `CargoIcons`, or other effective settings wired into V3 Cargo page model shape. V3 Cargo icon drawing uses stack display things at draw time through the current Cargo page context, not a model-shaping setting.

### 8. Visible Stack Cache

`V3CargoVisibleStackCache` key fields:

- Cargo projection revision from `V3CargoProjectionCache`;
- selected Cargo category.

When the category changes, visible stacks rebuild without rebuilding the Cargo page projection if the projection key is unchanged. There is no selected bay, search, sort, or text filter dimension in current V3 Cargo, so none was added.

### 9. Invalidation Conditions

Projection cache miss conditions:

- profile revision changes;
- cargo snapshot revision changes;
- cargo snapshot shape key changes;
- control shape key changes;
- cargo region settings shape key changes;
- future nonzero UI setting shape key changes;
- first draw or missing cached model.

Visible stack cache miss conditions:

- projection revision changes after a projection cache miss;
- selected category changes;
- first draw or missing cached visible stack list.

Cargo commands still rely on the existing invalidating command path and `ShuttleControlReadModelCache.MarkDirty()`. PERF-01A did not add scattered manual invalidation calls; source snapshot revision/shape and region/control shape keys drive projection invalidation.

### 10. V2 Logic Adapted

Adapted from the stable V2 reference:

- keying by profile/control revision;
- keying by cargo snapshot revision;
- V2-style aggregate cargo snapshot shape key;
- V2-style control shape key for power/logistics/capacity fields;
- page-local one-entry Cargo projection cache.

Intentionally not copied:

- V2 draw/body/drawer code;
- V2 view state;
- V2 action routers;
- V2 modal launchers;
- V2 icon registry;
- V2 tutorial target path;
- V2 profiler architecture;
- old `cachedCargoReadPort` reference-equality key dimension.

### 11. Behavior Scope

Intentionally unchanged:

- cargo backend;
- holder transfer;
- launch transfer;
- queued-load runtime;
- command handlers;
- gameplay logic;
- save/load;
- non-Cargo pages;
- Crew/Medical/pawn status logic;
- profiler architecture;
- style/chrome behavior;
- category filter semantics;
- selected bay/stack state;
- unload, quantity unload, transfer, bay config, bay contents, queued-load indicator, tooltip, localization, and layout behavior.

### 12. Validation

Validation status after implementation:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `ReadModelManager`, `ProjectionManager`, `CargoManager`, `DataManager`, `UnifiedReadModelManager`, `AllPageProjectionBuilder`, `PageDataHub`, or `GlobalRevisionManager`.
- Static Cargo verification: Cargo page projection build is now behind `V3CargoProjectionCache.GetOrBuild(...)`; visible stack build is now behind `V3CargoVisibleStackCache.GetOrBuild(...)`; selected category changes rebuild visible stacks; projection revision changes rebuild visible stacks; source snapshot revision/shape changes rebuild projection; region settings shape changes rebuild projection; cache ownership stays in `V3CargoPage`; no cache was added to hub/common/global manager.
- Manual in-game smoke: not run. Manual in-game Cargo smoke was not available in this validation pass.

### 13. Remaining Risks

- Manual in-game Cargo smoke has not been run.
- `V3CargoStackListPanel.GetVisibleStacksForBay(...)` still builds per-bay filtered lists during drawing; PERF-01A only caches the page-level visible stack list identified by the audit.
- Public `ThingFilter` shape fields may not catch private special-filter-only changes; this is documented as the main correctness watchpoint.
- External runtime changes that do not mark the source cache dirty still wait for the existing clean heavy Repaint interval before the source snapshot revision can change.

### 14. Next Recommended PR

Recommended next PR: `DATA-02: Shared Pawn Dynamic Status Snapshot` or `PERF-02: V3 UI Profiler Scope Wiring`.

Fallback next PR: a narrow Cargo cache correctness fix only if manual Cargo smoke finds a new stale projection behavior.

## PERF-01B: V3 Cargo Projection Cache Correctness Review

### 1. Review Scope

Reviewed the PERF-01A V3 Cargo cache implementation and Cargo action refresh path without starting DATA-01, profiler wiring, pawn snapshot work, global managers, all-page projection caches, or V2 restoration.

Reviewed files:

- `Source/UI/V3/Pages/Cargo/V3CargoProjectionCache.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionKey.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoVisibleStackCache.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoSelection.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoStackListPanel.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoStackDetailPanel.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoLogisticsPanel.cs`
- Cargo page read-model builders and Cargo V3 action/dialog/launcher paths.

### 2. Source Change

Source changed: yes. PERF-01B found one concrete correctness gap and made a narrow Cargo-local fix in `V3CargoProjectionKeyBuilder`.

`BuildThingFilterShapeKey(...)` now includes a public special-filter allowance shape key built from `DefDatabase<SpecialThingFilterDef>.AllDefsListForReading` and `ThingFilter.Allows(SpecialThingFilterDef)`. This avoids stale cached copied filters when a storage or refrigerated auto-transfer filter changes only special-filter allowances.

No backend, holder transfer, launch transfer, save/load, command handler, common read-model cache, hub, global manager, all-page cache, or V2 dependency was added.

### 3. Projection Cache Hit Correctness

`V3CargoProjectionCache.GetOrBuild(...)` returns the cached `V3CargoPageModel` only when `V3CargoProjectionKey.Matches(...)` succeeds. On cache hit it refreshes source fields (`ControlModel`, `CargoSnapshot`, `CargoSnapshotRevision`) but intentionally reuses `CargoPageModel`.

Static review did not find another current projection-shaping field missing from the key. Header/source fields that are not part of the heavy projection are refreshed on cache hit.

### 4. Projection Revision Semantics

`ProjectionRevision` advances only on projection cache miss after a model rebuild or fallback fill. It wraps from `int.MaxValue` to `1`. The visible stack cache keys on this projection revision plus selected category, so source/key changes rebuild projection and visible stacks, while category changes rebuild only visible stacks.

### 5. Visible Stack Mutation Safety

`V3CargoSelection.EnsureSelectedStack(...)` reads the cached visible-stack list and mutates page selection state only. `V3CargoStackListPanel` receives the cached visible-stack list, but per-bay filtering builds a new temporary list before drawing bay rows. `V3CargoStackDetailPanel` receives the selected stack only, and `V3CargoLogisticsPanel` does not mutate visible stacks.

No mutation of the cached visible-stack list was found.

### 6. Visible Stack Key Completeness

Current V3 Cargo visible-stack construction depends on the projection model and `SelectedCargoCategory`. No current selected-bay filter, search text, sort mode, per-bay filter, hidden category set, compact setting, or icon setting participates in visible-stack construction.

Category clicks update page state during draw, so the next draw uses a new visible-stack key and rebuilds the list, matching current IMGUI behavior.

### 7. Projection Key Completeness

The projection key covers profile revision, cargo snapshot revision, cargo aggregate shape, normal cargo item identity/count/mass/source/region fields, refrigerated module/item shape, normal and refrigerated filter shape, Cargo logistics/control fields, Cargo-local module-slot fields used by logistics rows, cargo region settings, and a reserved UI setting shape key.

No current V3 Cargo projection use of `ForceCompactCargoList`, `CargoIcons`, or another effective UI setting was found, so `BuildUISettingShapeKey()` remains zero-valued.

### 8. ThingFilter Correctness

Before PERF-01B, the filter key covered summary, `OnlySpecialFilters`, allowed defs, allowed counts, quality/hit-point/mental-break ranges, and `CaresAboutHitPoints`, but it did not directly hash public special-filter allow/disallow state.

PERF-01B fixes that by hashing every `SpecialThingFilterDef.defName` with `filter.Allows(def)`. Remaining limitation: this still avoids reflection/private-field hashing by design. No current public `ThingFilter` state used by Cargo copied filters is known to be omitted after this fix.

### 9. Draw Allocation Review

PERF-01A removed the page-level visible-stack rebuild on cache hit, but `V3CargoStackListPanel.GetVisibleStacksForBay(...)` still allocates a temporary per-bay filtered list while drawing visible cargo bays.

Recommended follow-up if profiling still shows Cargo draw allocation: `PERF-01C: Cargo Per-Bay Visible Stack Filtering Cache`. Do not implement it until profiling or manual smoke shows the allocation matters.

### 10. Cargo Command Refresh Path

Unload and quantity-unload actions call `markDirty()` through `ShuttleCargoStackUnloadUIActions.ShowResult(...)` on success.

Loaded-to-refrigerated and refrigerated-to-loaded transfers call `markDirty()` through `ShuttleCargoStackTransferUIActions.ShowResult(...)` on success; transfer dialogs also invoke their success callback before closing.

Normal bay config and refrigerated config writes call `markDirty()` through `ShuttleCargoBayUIActions.ShowResult(...)` on successful command execution.

Load-cargo and queued-load commands stay command-only in `ShuttleCargoLoadUIActions`. The V3 load-cargo launcher marks dirty when the load dialog closes after a successful begin-load. The queued-load dialog calls its command-completed callback after clear/cancel commands, and the queued-load launcher wires that callback to `MarkDirty()`.

### 11. Validation Status

Validation completed after PERF-01B:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `ReadModelManager`, `ProjectionManager`, `CargoManager`, `DataManager`, `UnifiedReadModelManager`, `AllPageProjectionBuilder`, `PageDataHub`, or `GlobalRevisionManager`.
- Trailing-whitespace grep on the touched Cargo key source and this audit document: no matches.
- Manual in-game Cargo smoke: not run. Manual smoke was not available in this validation pass.

## DATA-01: Shared Pawn Presence Snapshot

### 1. Duplicated Presence Logic Found

Crew and Medical both derive cheap pawn identity and basic classification from live/read-model pawns:

- Crew cargo, habitat, medical-patient, and mech-charging loops dedupe by pawn thing id and copy source identity into page cards.
- Crew and Medical both classify humanlike, mechanoid, animal, colonist, prisoner, and slave from `Pawn.RaceProps` plus pawn colony/prisoner/slave flags.
- Medical patient, admission candidate/carrier, and active doctor builders each repeat label/display thing fallback behavior.
- PrisonCell V3 mostly copies upstream prisoner/candidate/worker identity read models and does not currently rebuild rich page-specific pawn cards.
- Cargo carries pawn presence through `ShuttleCargoItemSnapshot.IsPawn`, loaded/assigned flags, transporter indices, labels, and transient display things, but Cargo page intentionally excludes pawn stacks from ordinary Cargo list behavior.

Mixed blocks that also derive needs, hediffs, triage, treatment, surgery, buttons, tooltips, or drawer-specific display remain page-local.

### 2. New Common/Pawns Files

Added:

- `ShuttlePawnPresenceKind`
- `ShuttlePawnPresenceRecord`
- `ShuttlePawnPresenceSnapshot`
- `ShuttlePawnPresenceBuilder`

These files live under `Source/UI/Common/ReadModels/Pawns/` and are explicitly included in `Source/CMC_Shuttle_Extension.csproj`.

### 3. Presence Snapshot Includes

Each `ShuttlePawnPresenceRecord` includes neutral source-only facts:

- stable pawn thing id or source key;
- `Pawn`, `Thing DisplayThing`, and label when available;
- `ShuttlePawnPresenceKind` flags for Cargo, Habitat, Medical, PrisonCell, and MechCharging sources;
- source key, source label, source index, and optional original source read-model reference;
- cheap classification booleans: humanlike, colonist, prisoner, slave, animal, mech;
- source booleans: loaded cargo, assigned-to-load, medical patient, occupant;
- cargo source indices: cargo region, transporter, loaded index, queue index.

`ShuttlePawnPresenceSnapshot` exposes a read-only record list plus lookup by pawn thing id and by pawn thing id plus kind. It also records profile revision and cargo snapshot revision.

### 4. Presence Snapshot Excludes

DATA-01 intentionally excludes:

- hediff scanning;
- treatment urgency;
- surgery status;
- detailed vitals;
- food/rest/joy/mood/need values;
- pain, bleeding, consciousness, moving, or downed summaries;
- dynamic medical issue summaries;
- page card models, drawer models, action targets, commands, holder mutation, or runtime state ownership.

Those remain candidates for `DATA-02: Shared Pawn Dynamic Status Snapshot` or stay page-local if they are page-specific.

### 5. Build Location

`ShuttleUIReadModelHub` builds the snapshot once during `FillContext(...)` from the already-available `ShuttleControlReadModel`, `ShuttleCargoSnapshot`, and cargo snapshot revision.

The builder reads only existing source read models:

- Cargo snapshot items;
- Habitat occupants;
- Medical patients, active doctor, admission candidates, and admission carriers;
- Mech charger occupants;
- PrisonCell prisoners, candidates, carriers, feeders, and doctors.

It does not scan the map, query global pawn collections, call commands, mutate runtime data, or build page projections.

### 6. Exposure

The snapshot is exposed through `ShuttlePageReadModels.PawnPresenceSnapshot`.

It is also carried into `V3CrewPageInputs` and `V3MedicalPageInputs` so those page builders can consume neutral facts without reaching back into the hub.

### 7. Page Call Sites Updated

Crew:

- `V3CrewReadModelBuilder` now uses `ShuttlePawnPresenceSnapshot` records for source selection and dedupe across Cargo loaded pawns, Habitat occupants, Medical patients, and MechCharging occupants.
- Existing Crew card builders still create page-specific cards and still own needs, health issue, activity, color, title, and unload-action-facing fields.

Medical:

- `V3MedicalPatientModelBuilder` uses presence label/display/basic kind facts for patient card identity and kind key selection.
- `V3MedicalAdmissionModelBuilder` uses presence label/display/basic kind facts for admission candidates and carrier rows.
- `V3MedicalOccupantModelBuilder` uses presence label/display facts for the active doctor occupant row.

### 8. Duplicated Logic Remaining Page-Local

Remaining page-local duplication is intentional for this PR:

- Crew presentation colors, activity labels, card grouping, need bars, health issue summaries, and unload eligibility.
- Medical triage, treatment state, vitals, hediff details, procedure details, surgery option copying, and admission action behavior.
- PrisonCell upstream copy builders, food/health/tend labels, candidate reason labels, worker eligibility, and action-panel text.
- Cargo stack categorization, visible-stack filtering, bay/logistics models, and Cargo action targets.

### 9. Boundary Decision

No manager, super-class, all-page model, page data hub, or global cache was introduced.

`ShuttlePawnPresenceBuilder` is a narrow source-fact builder. `ShuttleUIReadModelHub` remains a source/context binder and does not build Crew, Medical, PrisonCell, or Cargo page models.

### 10. Validation Status

Validation completed after DATA-01:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `PawnManager`, `PassengerManager`, `CrewMedicalManager`, `ReadModelManager`, `ProjectionManager`, `DataManager`, `PageDataHub`, or `GlobalRevisionManager`.
- Dynamic-status grep in `Source\UI\Common\ReadModels\Pawns`: no matches for hediff, needs, food/rest/joy/mood pct, pain, bleed, consciousness, triage, treatment, surgery, or vitals terms.
- Touched-file trailing-whitespace grep: no matches.
- Static page verification: Crew, Medical, PrisonCell, and Cargo compile in the Release build. No page-specific card model moved into Common. No health/vitals scanning moved into the presence layer.
- Manual in-game smoke: not run. Cargo manual in-game smoke is still not run.

### 11. Next Recommended PR

Recommended next PR: `DATA-02: Shared Pawn Dynamic Status Snapshot` or `PERF-02: V3 UI Profiler Scope Wiring`.

Fallback next PR: `PERF-01C: Cargo Per-Bay Visible Stack Filtering Cache` if Cargo allocation becomes the priority after profiling or smoke.

## DATA-01B: Shared Pawn Presence Snapshot Correctness Review

### 1. Presence Source Coverage

Static review found complete DATA-01 source coverage for the requested neutral presence sources:

- Cargo pawn item records are created for every `ShuttleCargoItemSnapshot` with `IsPawn`.
- Loaded cargo pawns get `CargoItem | CargoLoaded`.
- Assigned-to-load cargo pawns get `CargoItem | CargoAssignedToLoad`.
- Habitat occupants are included from `ShuttleHabitatReadModel.Occupants`.
- Medical patients are included from `ShuttleMedicalBayReadModel.Patients`.
- Medical admission candidates and admission carriers are included from `AdmissionCandidates` and each candidate's `CarryCandidates`.
- Active doctor is included from `ShuttleMedicalBayReadModel.ActiveProcedureDoctorThingID` when present.
- Mech charger occupants are included from `ShuttleMechChargerReadModel.ChargingMechs`.
- Prison cell occupants, candidates, carriers, feeders, and doctors are included from the existing PrisonCell read model lists.

No new runtime read path, map scan, global pawn query, holder mutation, or command path was introduced.

### 2. Crew Dedupe And Source Priority

Crew source priority remains equivalent to the old explicit loops:

1. loaded cargo pawn;
2. habitat occupant;
3. medical patient;
4. mech charging occupant.

The shared builder orders records as Cargo, Habitat, Medical, MechCharging, then PrisonCell. `V3CrewReadModelBuilder` only creates Crew cards for loaded cargo, habitat, medical patient, and mech charging records. Other presence records return `null` and do not mark the pawn id as seen, so assigned-only cargo, admission, carrier, active-doctor, and PrisonCell records do not suppress later valid Crew card sources.

No Crew source-priority fix was needed.

### 3. Medical Identity Correctness

Medical consumers use presence facts only for identity and basic kind facts:

- Patient cards prefer presence label/display thing and basic human/animal/mech/colonist/prisoner/slave classification.
- Admission candidates and carriers prefer presence label/display thing and basic kind key.
- Active doctor occupant prefers presence label/display thing.

Medical-specific triage, treatment state, active procedure, surgery options, hediff details, vitals, food, pain, bleeding, consciousness, moving, and medicine state remain sourced from Medical page/read-model builders.

No Medical identity correctness fix was needed.

### 4. Common/Pawns Neutrality

`Source/UI/Common/ReadModels/Pawns` contains only:

- presence kind flags;
- neutral presence records;
- a read-only snapshot wrapper;
- a source-only builder over existing control and cargo read models.

It does not contain Crew card models, Medical patient card models, PrisonCell card models, Cargo visible stack models, UI drawing, actions, command executors, treatment logic, surgery logic, hediff scanning, need scanning, or vitals scanning.

`SourceModel` remains a transitional source reference so page-local adapters can reuse the existing source read models without Common building page cards. It is acceptable for DATA-01B, but should remain watched as cleanup debt if future pages start depending on broad object casts.

### 5. Hardcoded Text Classification

Hardcoded `SourceLabel` values such as `Cargo`, `Habitat`, `Medical patient`, `Medical doctor`, `Mech charger`, and `Prison cell occupant` are internal source labels in `ShuttlePawnPresenceRecord`. Current code does not draw them, localize them, or expose them in page UI.

`SourceKey` and fallback stable keys are internal lookup/diagnostic strings. Presence `Label` values come from existing read models or `Thing.LabelCap` and may be user-visible only when page builders explicitly choose them.

No user-visible hardcoded string was found in the DATA-01B presence layer.

### 6. Snapshot Mutability And Lookup

`ShuttlePawnPresenceSnapshot.Records` is exposed as `IReadOnlyList<ShuttlePawnPresenceRecord>`. The underlying records remain mutable internal objects, but static review found page code only reads records and does not mutate them.

`FindByPawnThingID(...)` and `FindByPawnThingIDAndKind(...)` are deterministic because they scan the builder's stable record order. Duplicate records for the same pawn with different source kinds are intentional; pages ask for the specific kind they need. Records with `PawnThingID <= 0` keep source-key-based `StableKey` values, though lookup by id intentionally ignores non-positive ids.

No snapshot mutability fix was needed.

### 7. Refresh And Revision Behavior

Presence snapshots are rebuilt in `ShuttleUIReadModelHub.FillContext(...)` from the already-cached `ShuttleControlReadModel`, `ShuttleCargoSnapshot`, and cargo snapshot revision.

The snapshot records `ProfileRevision` and `CargoSnapshotRevision`, but DATA-01B did not add a cache, runtime callback, independent scan, or global revision manager. Refresh behavior remains tied to existing source read-model refresh policy.

### 8. Dynamic Status Remains Page-Local

Dynamic status remains page-local. No Common/Pawns code moved or performs:

- hediff scanning;
- needs scanning;
- treatment urgency;
- surgery status;
- vitals;
- pain, bleeding, consciousness, moving, food, rest, joy, or mood derivation.

### 9. Source Changes

No source code changes were made for DATA-01B. This was a correctness review and documentation update only.

### 10. Validation Status

Validation completed after DATA-01B:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `PawnManager`, `PassengerManager`, `CrewMedicalManager`, `ReadModelManager`, `ProjectionManager`, `DataManager`, `PageDataHub`, or `GlobalRevisionManager`.
- Dynamic-status leak grep in `Source\UI\Common\ReadModels\Pawns`: no matches for `Hediff`, `Need`, `Vitals`, `Triage`, `Treatment`, `Surgery`, `Pain`, `Bleed`, `Conscious`, `Food`, `Rest`, `Joy`, or `Mood`.
- Trailing-whitespace grep on this audit document: no matches.

### 11. Manual Smoke Status

Manual in-game smoke was not run. Cargo manual in-game smoke is still not run.

### 12. Previous Next Recommended PR

Recommended next PR at DATA-01B closeout: `DATA-02: Shared Pawn Dynamic Status Snapshot`.

Alternative next PR: `PERF-02: V3 UI Profiler Scope Wiring`.

Fallback if Cargo allocation becomes priority: `PERF-01C: Cargo Per-Bay Visible Stack Filtering Cache`.

Post-DATA-02 status: DATA-02 is complete below.

## DATA-02: Shared Pawn Dynamic Status Snapshot

### 1. Scope

Implemented a small neutral dynamic status snapshot under `Source/UI/Common/ReadModels/Pawns`.

The new shared status covers:

- dead/downed/consciousness/moving/pain/bleeding;
- food/rest/joy/mood;
- mech durability, damage, and energy.

It does not include Medical treatment policy, surgery options, active procedure behavior, admission/carry decisions, commands, tooltips, localization, card layout, holder transfer, launch transfer, cargo backend mutation, save/load, or a page projection model.

### 2. Shared Files

Added:

- `ShuttlePawnDynamicStatusRecord`
- `ShuttlePawnDynamicStatusSnapshot`
- `ShuttlePawnDynamicStatusBuilder`

The builder consumes only `ShuttlePawnPresenceSnapshot` records and each record's already-available `Pawn`/source read-model reference. It does not scan the map, discover pawns globally, mutate state, or own page card projection.

### 3. Exposure

`ShuttleUIReadModelHub` now builds the dynamic status snapshot immediately after the presence snapshot and exposes it through:

- `ShuttlePageReadModels.PawnDynamicStatusSnapshot`;
- `V3CrewPageInputs.PawnDynamicStatusSnapshot`;
- `V3MedicalPageInputs.PawnDynamicStatusSnapshot`.

The hub remains a source/context binder. It still does not build Crew or Medical page models.

### 4. Crew Consumption

Crew now looks up dynamic status by pawn id when adapting presence records into Crew cards.

Status is used for neutral need/energy values and the low-level downed/consciousness/bleeding/pain facts that feed Crew health issue display. Detailed Crew hediff issue enumeration and issue presentation remain in `V3CrewPawnHealthIssueBuilder`.

Cargo mech cards continue to leave energy unavailable in the cockpit card path; the dynamic energy fact is only used where the page already displayed energy, such as Medical patients and charging mechs.

### 5. Medical Consumption

Medical patient cards now prefer dynamic status for neutral vitals:

- downed;
- pain;
- consciousness;
- bleeding severity;
- moving;
- food;
- mech durability/damage/energy.

Medical patient triage, pending treatment counts, treatment state, active procedure decoration, surgery option copying, detail lines, and admission/carry rows remain page-local Medical logic.

Active doctor vitals use dynamic food/rest/mood/joy percentages when available while keeping the existing Medical vital labels and role/status behavior.

### 6. Boundaries

No super class, all-page model, global manager, page data hub, page renderer, or all-page projection builder was introduced.

`Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatus*.cs` contains no surgery, recipe, active procedure, admission, carry, treat, schedule, command, or action terms.

### 7. Validation Status

Validation completed after DATA-02:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `PawnManager`, `PassengerManager`, `CrewMedicalManager`, `ReadModelManager`, `ProjectionManager`, `DataManager`, `PageDataHub`, or `GlobalRevisionManager`.
- Dynamic-status Medical-boundary grep: no matches in `Source\UI\Common\ReadModels\Pawns\ShuttlePawnDynamicStatus*.cs` for `SurgeryOption`, `RecipeDef`, `Procedure`, `AdmissionMode`, `CanAdmit`, `CanCarry`, `CanTreat`, `CanSchedule`, `Command`, or `Action`.
- Folder-wide Common/Pawns Medical-boundary grep only matched the pre-existing DATA-01 active-doctor presence fields in `ShuttlePawnPresenceBuilder`; the new DATA-02 dynamic-status files were clean.
- Static page verification: Crew and Medical consume neutral status facts only; Medical treatment/surgery/admission/action logic remains page-local; Crew detailed hediff enumeration remains page-local.

### 8. Manual Smoke Status

Manual in-game Crew/Medical smoke was not run. Cargo manual in-game smoke is still not run.

### 9. Next Recommended PR

Recommended next PR: `PERF-02: V3 UI Profiler Scope Wiring`.

Fallback if Cargo allocation becomes priority: `PERF-01C: Cargo Per-Bay Visible Stack Filtering Cache`.

## DATA-02A: Dynamic Status Scope Freeze + V2 Cache Parity Containment Review

### 1. Inventory

Broad `git diff --stat` status: the working tree is heavily dirty with unrelated V2 retirement, Main/V3 migration, Cargo cache, and plan work. The broad stat currently spans 330 files, including large V2 deletions. DATA-02A therefore reviewed the DATA-02 containment surface separately.

DATA-02 added files:

- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusBuilder.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusRecord.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshot.cs`

Current `Source/UI/Common/ReadModels/Pawns` files:

- `ShuttlePawnPresenceKind.cs`
- `ShuttlePawnPresenceRecord.cs`
- `ShuttlePawnPresenceSnapshot.cs`
- `ShuttlePawnPresenceBuilder.cs`
- `ShuttlePawnDynamicStatusRecord.cs`
- `ShuttlePawnDynamicStatusSnapshot.cs`
- `ShuttlePawnDynamicStatusBuilder.cs`

DATA-02 modified or consumed these Crew files:

- `V3CrewPageInputs.cs`
- `V3CrewPageModelBuilder.cs`
- `V3CrewReadModelBuilder.cs`
- `V3CrewCardModelBuilder.cs`
- `V3CrewCardPresentationBuilder.cs`
- `V3CrewPawnHealthIssueBuilder.cs`

DATA-02 modified or consumed these Medical files:

- `V3MedicalPageInputs.cs`
- `V3MedicalPageModelBuilder.cs`
- `V3MedicalReadModelBuilder.cs`
- `V3MedicalPatientModelBuilder.cs`
- `V3MedicalOccupantModelBuilder.cs`
- `V3MedicalVitalModelBuilder.cs`

Shared V3 shell and project files:

- `ShuttleUIReadModelHub.cs`
- `ShuttlePageReadModels.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Assemblies/CeleTech_Shuttle.dll` after Release build
- this audit plan

No DATA-02 source changes were made to PrisonCell, Cargo, Defense, Processing, ExternalModules, runtime/backend, command handlers, holder transfer, launch transfer, queued-load runtime, save/load, gameplay logic, or medical action behavior. The broader dirty worktree does contain unrelated changes in some of those areas; they are not part of DATA-02A.

### 2. Classification

Safe to keep:

- neutral dynamic status record/snapshot/builder;
- page input/context threading for Crew and Medical;
- Crew use of neutral need/energy/status facts;
- Medical use of neutral patient and active-doctor vital facts;
- `.csproj` includes for the new dynamic status files;
- no drawing, command execution, runtime mutation, action gating, page-card ownership, all-page model, global manager, or save/load behavior in Common/Pawns.

Needs adjustment, fixed in DATA-02A:

- Before containment, `ShuttleUIReadModelHub` built dynamic status on every page. This was broader than V2 page-local pawn-status projection. It now returns `ShuttlePawnDynamicStatusSnapshot.Empty` unless the current page is Crew or Medical.
- Before containment, the dynamic builder scanned every presence record. It now accepts included presence kinds, and the hub requests only the kinds consumed by the current page: loaded cargo, habitat occupants, medical patients, and charging mechs for Crew; medical patients and active doctor for Medical.
- Before containment, medical patients could receive raw pawn pain/bleed/need scans even though cached `ShuttleMedicalPatientReadModel` already carries those facts. Medical patient dynamic status now uses the cached source facts first and reads only the tiny direct pawn supplement needed for dead/moving identity-style facts.

Must rollback:

- None found. No treatment decision logic, surgery options, active procedure logic, admission action logic, command executors, drawing, page card models, holder mutation, map-wide scan, super class, manager, or all-page cache was introduced into Common/Pawns.

### 3. V2 Cache / Refresh Parity Findings

V2 source acquisition:

- `ShuttleControlV2ReadModelCache` wrapped the current common `ShuttleControlReadModelCache`.
- `ShuttleControlReadModelCache` used dirty flags, tick intervals, and Repaint gating through `ShuttleControlReadModelRefreshPolicy`.
- Control reads used the light refresh interval; cargo/weapon/worktable used heavy refresh behavior where requested.
- V2 page transitions marked the common source cache dirty.

V2 Crew behavior:

- `ShuttleControlCrewPage.Draw(...)` rebuilt `ShuttleCrewPageDataBuilder.BuildCrewPageData(...)` on draw.
- Crew used cached source models for control/cargo acquisition, then page-local projection read live pawn needs for cargo pawns and live pawn health/capacity/bleed/pain/hediffs through `ShuttleCrewHealthIssueBuilder`.
- Habitat, Medical, and Mech charger source read models already supplied some need/energy facts, while detailed health issue enumeration stayed page-local.

V2 Medical behavior:

- `ShuttleControlMedicalPage.Draw(...)` rebuilt `ShuttleMedicalPageReadModelBuilder.Build(...)` on draw.
- Medical patients used cached `ShuttleMedicalPatientReadModel` values for most vitals, treatment counts, triage, surgery options, and hediff read-model rows.
- Medical patient moving capacity, direct hediff detail enrichment, and active doctor needs were read directly at page projection time.
- Admission/carry/action facts stayed in Medical page/read-model/action-router boundaries, not in a shared pawn status layer.

Current V3/Common behavior after DATA-02A:

- Source read refresh parity is preserved because dynamic status consumes the already-filled V3 context source models.
- Dynamic status no longer runs for every page.
- Dynamic status no longer runs for unused presence kinds.
- Medical patient cached source facts remain primary; direct pawn reads are limited to facts V2 already read directly at page projection time or to cheap identity-state supplements.

### 4. Scope Fence

`Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatus*.cs` contains no `SurgeryOption`, `RecipeDef`, `Procedure`, `AdmissionMode`, `CanAdmit`, `CanCarry`, `CanTreat`, `CanSchedule`, `Command`, `Action`, `Dialog`, or `Drawer` terms.

Folder-wide Common/Pawns boundary grep still finds the pre-existing DATA-01 active-doctor presence fields in `ShuttlePawnPresenceBuilder`; those are identity/source presence facts, not DATA-02 dynamic-status action/procedure logic.

### 5. Refresh / Cost Decision

Decision: dynamic status may continue after DATA-02A, but only under the current page-scoped and presence-kind-scoped containment.

Dynamic status rebuilds with the existing V3 hub/source refresh path and does not add a new global refresh manager or all-page cache. After DATA-02A it is not a global all-page status scan.

`CACHE-PARITY-01` is not required before `DATA-02B` if DATA-02B stays inside the same neutral Crew/Medical status scope. `CACHE-PARITY-01` remains recommended before broader cache, Defense, Cargo, or all-page projection work.

### 6. Confirmation

- No V2 runtime dependency was introduced.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, V2 action router, LegacyBridge, old V2 state, or old V2 modal launcher dependency was introduced into V3/Common runtime paths.
- No manager, super class, all-page model, global all-page cache, page data hub, or global revision manager was introduced.
- No cargo backend, holder transfer, launch transfer, queued-load runtime, command handler, gameplay logic, save/load, Cargo cache, Defense runtime, Medical action behavior, treatment/surgery/procedure scheduling, admission action logic, or UI chrome/style behavior was modified for DATA-02A.

### 7. Validation Status

Validation completed after DATA-02A source containment:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `PawnManager`, `PassengerManager`, `CrewMedicalManager`, `ReadModelManager`, `ProjectionManager`, `DataManager`, `CacheManager`, `RefreshManager`, `PageDataHub`, or `GlobalRevisionManager`.
- Common/Pawns dynamic-status boundary grep: no matches in `ShuttlePawnDynamicStatus*.cs` for `SurgeryOption`, `RecipeDef`, `Procedure`, `AdmissionMode`, `CanAdmit`, `CanCarry`, `CanTreat`, `CanSchedule`, `Command`, `Action`, `Dialog`, or `Drawer`.
- Folder-wide Common/Pawns boundary grep only matched pre-existing DATA-01 active-doctor presence fields in `ShuttlePawnPresenceBuilder`.
- Manual in-game Crew/Medical smoke was not run.

### 8. Next Recommended PR

Recommended next PR: `DATA-02B: Shared Pawn Dynamic Status Snapshot Continue`.

Constraint for DATA-02B: do not add fields or raw scans unless they are neutral, page-scoped, presence-kind-scoped, and checked against V2 source/read-model behavior.

## DATA-02B: Shared Pawn Dynamic Status Correctness Review

### 1. Scope

DATA-02B reviewed the existing DATA-02 shared pawn dynamic status implementation for correctness, containment, and boundary safety. The review intentionally did not add new dynamic status fields.

Files inspected:

- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusBuilder.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusRecord.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshot.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceBuilder.cs`
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`
- Crew page inputs/model/read/card/presentation/issue builders
- Medical page inputs/model/read/patient/occupant/vital/detail/admission builders

### 2. Findings

Page scope is correct after DATA-02B: `ShuttleUIReadModelHub.BuildPawnDynamicStatusSnapshot(...)` returns `ShuttlePawnDynamicStatusSnapshot.Empty` unless the current page is Crew or Medical.

Presence-kind scope is correct:

- Crew requests only `CargoLoaded`, `HabitatOccupant`, `MedicalPatient`, and `MechCharging`.
- Medical requests only `MedicalPatient` and `MedicalActiveDoctor`.
- Admission candidates, admission carriers, PrisonCell records, Cargo stack records, Defense, Processing, ExternalModules, and Settings do not build dynamic status.

Medical patient source priority is now correct:

- Medical patient source facts own downed/consciousness/pain/bleeding/food/rest/joy/mood/mech durability/mech energy values.
- The raw pawn supplement for medical patients only supplies missing cheap facts: pawn/display identity, dead state, and moving capacity.
- Medical patient source records are applied after non-medical records so duplicate pawn ids cannot end with weaker raw/non-medical values overwriting cached Medical patient facts.

Crew usage remains page-owned:

- Crew consumes dynamic status as neutral need/energy/health input.
- Crew still owns card construction, source labels, activity labels, issue text, risk sorting, presentation, and action-facing behavior.

Medical usage remains page-owned:

- Medical consumes dynamic status for patient vitals/treatment display and active-doctor need vitals.
- Surgery options, active procedure details, admission candidates, carry candidates, action flags, and command-facing behavior remain in Medical-specific page/read-model/action boundaries.

Common/Pawns boundary remains neutral:

- Dynamic status files contain no surgery/admission/action/drawing logic.
- The folder-wide Common/Pawns boundary grep still reports `ActiveProcedureDoctor*` in `ShuttlePawnPresenceBuilder`; this is the expected `MedicalActiveDoctor` presence identity source, not dynamic status procedure policy.

Refresh/cost remains page-scoped:

- Dynamic status rebuilds from the already-filled presence/source read models in the V3 hub.
- No new global scan, manager, all-page model, all-page cache, refresh manager, or global revision manager was added.

Mutability and merge behavior:

- `ShuttlePawnDynamicStatusSnapshot` exposes records as `IReadOnlyList` and lookup is deterministic by linear `FindByPawnThingID`.
- Duplicate presence records merge by pawn id through `GetOrCreateRecord`.
- No consumer writes to `dynamicStatus.*` were found; records are mutated only by the builder during snapshot construction.

### 3. Source Change

DATA-02B made one corrective source change in `ShuttlePawnDynamicStatusBuilder`:

- process non-medical presence records first, then medical patient source records;
- add `IsMedicalPatientSource(...)` and `ApplyPresenceRecord(...)` helpers to keep the ordering explicit;
- remove raw pawn `Downed` supplementation for medical patients.

No other DATA-02B source changes were made.

### 4. Validation

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on existing dirty tracked files; no whitespace errors were reported.
- Release build passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors and updated `Assemblies\CeleTech_Shuttle.dll`.
- Forbidden dependency grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `UI.V2`, `ShuttleControlV2`, `Dialog_.*V2`, `LegacyBridge`, `ActionRouter`, `Open.*V2`, or `ToLegacyV2Page`.
- No-super-class grep: no matches in `Source\UI\Common`, `Source\UI\V3`, or `Source\Core` for `class .*Manager`, `class .*Unified`, `class .*Mega`, `class .*AllPages`, `PawnManager`, `PassengerManager`, `CrewMedicalManager`, `ReadModelManager`, `ProjectionManager`, `DataManager`, `CacheManager`, `RefreshManager`, `PageDataHub`, or `GlobalRevisionManager`.
- Common/Pawns dynamic-status boundary grep: no matches in `ShuttlePawnDynamicStatus*.cs` for `SurgeryOption`, `RecipeDef`, `Procedure`, `AdmissionMode`, `CanAdmit`, `CanCarry`, `CanTreat`, `CanSchedule`, `Command`, `Action`, `Dialog`, `Drawer`, or `FloatMenu`.
- Folder-wide Common/Pawns boundary grep only matched DATA-01 active-doctor presence fields in `ShuttlePawnPresenceBuilder`.
- Consumer mutation grep for `dynamicStatus.* =`: no matches.
- Manual in-game Crew/Medical smoke was not run.

### 5. Next Recommended PR

Recommended next PR: `PERF-02: V3 UI Profiler Scope Wiring`.

Reason: DATA-02B closes the shared dynamic status correctness review. Further DATA-02 expansion should wait for a concrete missing neutral fact; measurement should come before broader cache or all-page performance work. Use `CACHE-PARITY-01` before broader cache/all-page/perf expansion, and use `PERF-DEF-01` only if the next milestone is specifically Defense-focused.

## CACHE-PARITY-01: V2 ReadModel Cache / Refresh Optimization Parity Audit

### 1. Scope And Source Change

CACHE-PARITY-01 is a docs-only parity audit. It did not implement caches, snapshots, profilers, projections, runtime behavior, gameplay behavior, commands, cargo behavior, holder/launch transfer behavior, save/load behavior, or UI chrome/style changes.

Files changed in CACHE-PARITY-01:

- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

Source code changed in CACHE-PARITY-01: no.

Stable historical reference inspected:

- `E:/SteamLibrary/steamapps/common/RimWorld/_ModDevReference/CeleTech Arsenal - Shuttle Extension/UI/V2`

Current V3/Common source inspected:

- `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`
- `Source/UI/Common/ReadModels/ShuttleControlReadModelCacheReader.cs`
- `Source/UI/Common/ReadModels/ShuttleControlReadModelRefreshPolicy.cs`
- `Source/UI/Common/ReadModels/ShuttleControlSystemMessageCache.cs`
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`
- `Source/UI/V3/Shell/ShuttlePageReadModels.cs`
- `Source/UI/V3/Shell/ShuttlePageDrawContext.cs`
- Cargo, Defense, Crew, Medical, Processing, ExternalModules, SharedMessage, Main issue-panel, settings, and diagnostic-gate V3 paths.

### 2. V2 Optimization Summary

Stable V2 did not have one broad page data object. Its useful optimizations were domain/local:

| Area | Stable V2 behavior | Cache / throttle shape |
| --- | --- | --- |
| Control/source read models | `ShuttleControlV2ReadModelCache` owned control, cargo snapshot, weapon bay, auto worktable, and shared message caches. | Light refresh used control ticks; heavy reads used heavy ticks; normal refresh was Repaint-only except cache-missing paths; `MarkDirty()` set all source dirty flags. |
| Cargo | `ShuttleControlCargoPage` had a page-local Cargo page model cache. | Keyed by cargo read-port identity, profile revision, cargo snapshot revision, cargo snapshot shape, and control shape. Cache misses rebuilt the page model and cleared list drawer caches. |
| Defense weapon/ammo/auto-feed | Weapon bay source read was heavy-cached. Defense page projection rebuilt from the cached source model. | Ammo stock/count and reload/auto-feed facts came from the weapon bay source read model, so expensive scans were source-cache gated. |
| Processing | Auto worktable source read was heavy-cached. Processing page model rebuilt from that cached source model. | V2 did not show a separate Processing page projection cache. |
| ExternalModules | Stable V2 had an ExternalModules page cache. | Keyed by external read-port hash, external runtime registry revision, panel registry revision, control fingerprint, selected module id, and selected runtime key; refreshed on dirty or 60-tick interval. |
| Messages / issues | Stable V2 cached tracked shared message rows in `ShuttleControlV2ReadModelCache`; current issues were rebuilt directly from current source data. | Shared message row conversion was cached; player-facing current issue rows were not supposed to use the tracker as truth. |
| Profiling / settings | V2 Cargo and main-page UI profiler hooks existed, gated by `ShuttleDiagnosticGate`. V2 perf toggles used settings such as cargo icons, compact Cargo list, header meter detail, and UI profiler display state. | Timing samples were collected only when performance summary/breakdown gates were active; most timings were Repaint-focused. |

### 3. V3 Parity Summary

| Area | Current V3/Common state | Parity result |
| --- | --- | --- |
| Control/source read models | Common cache preserves control, cargo snapshot, weapon bay, worktable, and shared message dirty/tick gates. `ShuttleControlReadModelRefreshPolicy` reads effective control/heavy refresh ticks. | Preserved. V3/Common moved the same source-cache role out of V2 and into shared read-model code. |
| Cargo | Cargo source snapshot is heavy-aware, and PERF-01A adds a page-local `V3CargoProjectionCache` plus `V3CargoVisibleStackCache`. The V3 projection key is stricter than V2 because it includes Cargo region settings and special filter allowance shape. | Preserved/replaced with a stronger Cargo-local implementation. Remaining draw allocation is smaller and local. |
| Defense weapon/ammo/auto-feed | V3 requests heavy weapon bay source only on the Defense page. V3 Defense projection rebuilds every draw from cached `ShuttleWeaponBayReadModel`, matching V2's lack of page projection cache. | Source throttling preserved. No immediate parity bug found, but future Defense caching needs explicit ammo/reload/auto-feed/weapon/shield shape keys. |
| Crew / Medical | V3 now builds neutral pawn presence and dynamic status from already acquired source models, scoped to Crew and Medical pages and to consumed presence kinds. | Preserved enough for current scope. V2 rebuilt these page projections on draw; V3 must not turn them into all-page scans. |
| Processing | V3 calls `GetAutoWorkTableModelForUI()` only on Processing and uses the common heavy source cache. Controller-side inventory snapshots are also cached per game tick/profile revision. | Preserved. Page projection still rebuilds each draw like V2. |
| ExternalModules | V3 preserves the full-model versus badge-model split, but `ShuttleUIReadModelHub` calls external module read-port builders every matching page/context fill. No V3 equivalent of the stable V2 page cache was found. | Partially preserved. This is the largest non-Cargo cache parity gap. |
| Messages / issues | Common caches source `ShuttleSystemMessageModel` lists, but `V3SharedMessageRowsBuilder` rebuilds Current/Launch/Developer row lists each panel draw. `V3MainIssuePanel` also rebuilds issue rows from the cached control model each draw. | Source message tracking preserved; converted V3 message/issue row caching is missing compared with stable V2 shared message rows. |
| Profiler / settings | Source refresh settings are wired. Performance summary/breakdown gates feed runtime/tick profilers. `EnableUIProfiler` is displayed and persisted, but no current V3 page-section UI profiler was found. `ForceCompactCargoList` and `CargoIcons` are still settings/effective values, but current V3 Cargo projection/list cost does not appear to use them. | Partially preserved. Settings exist, but V3 page draw/projection profiler parity is missing. |

### 4. Cargo Finding

Cargo parity is mostly closed by DATA-FIX-01, PERF-01A, and PERF-01B:

- V2 page-local Cargo cache was replaced by a V3 page-local Cargo projection cache and visible stack cache owned by `V3CargoPage`.
- V3 Cargo projection key includes profile revision, cargo snapshot revision, cargo snapshot shape, control shape, Cargo region settings shape, special filter allowance shape, and a reserved UI setting shape.
- DATA-FIX-01 fixed the Cargo page source path so clean heavy interval refresh is now reached through `GetCargoSnapshotForUI(true)`.
- PERF-01B fixed the special filter cache-key gap.

Remaining Cargo parity/cost notes:

- `V3CargoStackListPanel.GetVisibleStacksForBay(...)` still allocates a per-bay filtered list from the cached visible stack list.
- `CountVisibleStacks(...)` still scans bay items for content height.
- V2's compact-list/cargo-icon draw-cost toggles are not clearly wired to current V3 Cargo projection/list cost.
- Manual in-game Cargo smoke is still not recorded in this ExecPlan.

Next Cargo-specific work would be `PERF-01C` only if profiler evidence or manual smoke shows Cargo draw allocation is still the top user-visible cost.

### 5. Defense Weapon / Ammo / Auto-Feed Finding

Stable V2 and current V3 both protect expensive weapon/ammo/reload/auto-feed work through the weapon bay source read model cache.

Current V3 evidence:

- `ShuttleUIReadModelHub` calls `GetWeaponBayModelForUI(page == ShuttleV3PageKey.Defense)`, so clean heavy refresh is only requested from the Defense page.
- `ShuttleControlReadModelCache.GetWeaponBayModelForUI(bool heavyAllowed)` uses missing/dirty/heavy interval gates and Repaint-only heavy refresh.
- `ShuttleWeaponBayReadModelBuilder.BuildAmmoProjection(...)` still owns ammo option and stock-count reads; V3 page projection copies those facts rather than re-scanning ammo from UI widgets.
- `V3DefensePage` and its builders rebuild the Defense page model each draw, but this matches the stable V2 Defense projection shape.

Conclusion: no CACHE-PARITY-01 source bug was found for Defense. `PERF-DEF-01` is not the next required PR unless the next milestone specifically changes Defense page caching/projection or adds Defense profiler scopes. If Defense caching is added later, it must key shield, weapon, ammo, reload request/progress, auto-feed/logistics, cooldown, selected ammo, weapon availability, profile revision, and source read-model freshness explicitly.

### 6. Crew / Medical Finding

Crew and Medical parity is acceptable after DATA-02A and DATA-02B:

- V3 dynamic status construction is page-scoped to Crew and Medical.
- V3 dynamic status records are presence-kind-scoped, so unrelated presence kinds do not pay status-scan cost.
- Medical patient facts prefer cached `ShuttleMedicalPatientReadModel` source data and cannot be overwritten by weaker raw/non-medical duplicate records after DATA-02B.
- V3 still leaves detailed hediff issue enumeration, surgery, treatment, admission/carry actions, and page card construction in page-local builders.

Conclusion: broader DATA-02 expansion should wait for a concrete missing neutral fact. There is no reason from CACHE-PARITY-01 to build shared Crew/Medical page projections or to scan all pawn facts on all pages.

### 7. Processing Finding

Processing parity is preserved:

- V3 requests `ShuttleAutoWorkTableReadModel` only on the Processing page.
- Common cache heavy-gates the worktable source read.
- `ShuttleController.GetAutoWorkTableInventorySnapshotForRead(...)` caches inventory snapshots per game tick and profile revision.
- V3 Processing page projection rebuilds each draw, which matches stable V2 behavior.

No Processing parity follow-up is recommended from this audit.

### 8. ExternalModules Finding

ExternalModules is the clearest non-Cargo parity gap:

- Stable V2 had a page cache with dirty/60-tick refresh and a key that included external runtime registry revision, external panel registry revision, control fingerprint, selected module id, and selected runtime key.
- Current V3 preserves separate badge and full model builders, but the hub calls badge/full builders per matching context fill and no V3 page-local ExternalModules cache was found.
- V3 page model building also rebuilds summary and segment labels each draw.

Conclusion: this is a real optimization parity gap, but CACHE-PARITY-01 does not implement it. Because the currently named follow-up options do not include a dedicated ExternalModules cache PR, `PERF-02` should include ExternalModules page/context scopes so the team can decide whether to introduce a small page-local ExternalModules cache in a later, focused PR.

### 9. Messages / Issues Finding

Message source tracking is preserved, but converted row caching is not:

- Stable V2 cached `List<ShuttleControlV2MessageModel>` shared message rows after tracker update.
- Current Common caches `List<ShuttleSystemMessageModel>` through `ShuttleControlSystemMessageCache`.
- Current V3 `V3SharedMessagePanel` calls `V3SharedMessageRowsBuilder.BuildCurrentIssueRows(...)`, `BuildLaunchRows(...)`, and `BuildDeveloperRows(...)` every panel draw.
- Current V3 `V3MainIssuePanel` rebuilds main issue rows every draw from the cached control model.

Conclusion: DATA-03 may be justified if profiler evidence shows message row conversion/duplicate filtering is meaningful cost. It should be a small V3 row-cache or page-local message panel cache, not a shared all-page read-model system.

### 10. Profiler / Settings Finding

Profiler/settings parity is incomplete:

- `ControlRefreshTicks` and `HeavyRefreshTicks` are actively used by `ShuttleControlReadModelRefreshPolicy`.
- `PerformanceSummaryLogsEnabled` and `DetailedPerformanceBreakdownLogsEnabled` feed `ShuttleDiagnosticGate`, and current runtime/tick profilers use that gate.
- `EnableUIProfiler` is persisted, surfaced in settings, and available through `ShuttleEffectiveSettings`, but no current V3 page projection/draw profiler consumes it.
- V2 Cargo had detailed UI profiler sections for page model build, draw body/header/cargo bay/logistics/stats/messages, detail dialog, rows, tooltips, icons, buttons, cache hits/misses, and visible row counts.
- Current V3 has no equivalent UI profiler for Cargo, Crew, Medical, Defense, ExternalModules, or shared message row conversion.

Conclusion: `PERF-02: V3 UI Profiler Scope Wiring` is the best next PR. It should measure, not refactor, and it should cover Cargo remaining draw allocation, ExternalModules context/page rebuilds, shared message row conversion, Defense projection copy cost, and Crew/Medical projection cost.

### 11. Guardrails Added By CACHE-PARITY-01

- Do not add a V2 dependency to V3 or Common runtime paths.
- Do not add a super class, broad read-model manager, global cache, all-page projection model, or hub-owned page model cache.
- Keep source acquisition in Common/source read caches and page projection in page/domain-local owners.
- Keep Cargo truth behind the cargo backend/controller boundary.
- Keep weapon/ammo/reload/auto-feed truth behind the existing weapon runtime/source read-model boundary.
- Keep Crew/Medical page projection, treatment, surgery, admission/carry actions, and detailed issue policy page-owned.
- Keep holder transfer, launch transfer, rollback, restore, save/load, commands, gameplay, and cargo/holder internals untouched.
- Treat `_ModDevReference/.../UI` as historical optimization evidence only, not an implementation dependency or current specification.

### 12. Next Recommended PR

Recommended next PR: `PERF-02: V3 UI Profiler Scope Wiring`.

Reason: Cargo page caching is mostly implemented; Defense source throttling parity is preserved; Crew/Medical dynamic status is contained; Processing parity is preserved. The remaining gaps are spread across ExternalModules, shared message row conversion, Cargo residual draw allocation, and missing UI profiler/settings parity. Measurement should come before adding another cache.

Alternate follow-ups after PERF-02 evidence:

- `PERF-01C` if Cargo per-bay visible-stack allocation remains the top draw cost.
- `DATA-03` if shared message row conversion/duplicate filtering is measured as meaningful cost.
- `PERF-DEF-01` if Defense page projection or ammo/reload display cost becomes the next focused milestone.
- A focused ExternalModules page-local cache PR if profiler data confirms the V2 page-cache gap is user-visible.
- `SMOKE-01` before release handoff if manual Cargo/Crew/Medical UI validation is the priority.

### 13. CACHE-PARITY-01 Verification

Validation for this docs-only audit:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Forbidden V2 dependency grep over `Source/UI/Common`, `Source/UI/V3`, and `Source/Core`: no matches.
- No-super/all-page source grep over `Source/UI/Common`, `Source/UI/V3`, and `Source/Core`: no matches.
- Direct trailing-whitespace grep on this untracked audit document: no matches.
- `git status --short -- plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: file is untracked, so normal `git diff --check` does not cover its content until it is staged or tracked.

Release build was not run for CACHE-PARITY-01 because no C# or project files changed in this task.

## PERF-02: V3 UI Profiler Scope Wiring

### 1. Plan Tracking Status

Before source work:

- `git status --short plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: showed the audit plan as untracked.
- `git ls-files plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: returned no tracked path.
- Action taken: `git add -- plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md` was run so the audit document is tracked in the index for this PR.

### 2. Existing Settings Found

Existing settings inspected:

- `EnableUIProfiler`
- `DevTimeCostLoggingEnabled`
- `EnablePerformanceSummaryLogs`
- `EnableDetailedPerformanceBreakdownLogs`
- `ControlRefreshTicksOverride`
- `HeavyRefreshTicksOverride`
- visual/detail settings such as `VisualQuality`, `HeaderMeterStyle`, `CargoIcons`, and `ForceCompactCargoList`

Settings mapping used by PERF-02:

| Setting | PERF-02 behavior |
| --- | --- |
| `EnableUIProfiler` | Global V3 UI profiler sampling/counter gate through `ShuttleEffectiveSettings.EnableUIProfiler`. This remains DevMode-gated by existing effective settings. |
| `EnablePerformanceSummaryLogs` | Required for periodic V3 UI profile summary log output through `ShuttleDiagnosticGate.ShouldLogPerformanceSummaries`. |
| `EnableDetailedPerformanceBreakdownLogs` | Adds detailed section breakdown log output after the periodic summary. |
| `DevTimeCostLoggingEnabled` | Left as the existing low-frequency/basic diagnostics gate. PERF-02 did not make it emit UI profiler summaries. |
| `ControlRefreshTicksOverride` / `HeavyRefreshTicksOverride` | Unchanged. They still feed the common source read refresh policy. |
| visual/detail/cargo settings | Unchanged. PERF-02 did not wire visual toggles to projection/cache behavior. |

### 3. New Diagnostics Files

PERF-02 added:

- `Source/UI/Common/Diagnostics/ShuttleUIProfileSection.cs`
- `Source/UI/Common/Diagnostics/ShuttleUIProfileCounter.cs`
- `Source/UI/Common/Diagnostics/ShuttleUIProfileScope.cs`
- `Source/UI/Common/Diagnostics/ShuttleUIProfiler.cs`

Responsibilities:

- `ShuttleUIProfiler`: enabled gate, aggregate timing/counter arrays, throttled summary/detail logging.
- `ShuttleUIProfileScope`: disposable struct timing scope.
- `ShuttleUIProfileSection`: stable section ids and names.
- `ShuttleUIProfileCounter`: stable counter ids.

These diagnostics files do not own source reads, page projections, actions, drawing, routing, refresh policy, cache keys, or data flow.

### 4. Scopes Instrumented

Source/cache/hub scopes:

- `Hub.FillContext`
- control source refresh
- Cargo snapshot source refresh
- weapon bay source refresh
- auto worktable source refresh
- shared system-message source refresh
- shared message row conversion in the hub
- pawn presence build
- pawn dynamic status build
- ExternalModules full model read
- ExternalModules badge model read

Page/projection scopes:

- Cargo page projection
- Cargo projection miss build
- Cargo visible stack miss build
- Crew page projection
- Medical page projection
- ExternalModules page projection

Optional draw scopes added:

- Cargo body draw
- Crew body draw
- Medical body draw

### 5. Counters Instrumented

PERF-02 added counters for:

- Cargo projection cache hit
- Cargo projection cache miss
- Cargo visible stack cache hit
- Cargo visible stack cache miss

No Cargo projection key, visible stack key, refresh policy, or cache invalidation semantics were changed.

### 6. Disabled-Overhead Strategy

When `EnableUIProfiler` is off:

- `ShuttleUIProfiler.Scope(...)` returns an inactive struct scope.
- No stopwatch timestamp is taken.
- No sample list is allocated.
- No log string is built.
- Counter calls return before touching the counter arrays.
- Existing source read, cache, page projection, action, and draw behavior is unchanged.

When enabled, PERF-02 stores aggregates in static arrays keyed by enum ids. It does not allocate per-frame sample lists.

### 7. Logging / Throttling Strategy

- Summary logging is checked from `ShuttleUIReadModelHub.FillContext`, so no global scheduler was added.
- Summary logs require both `EnableUIProfiler` and `EnablePerformanceSummaryLogs`.
- Detailed breakdown logs additionally require `EnableDetailedPerformanceBreakdownLogs`.
- Summary interval is 120 game ticks.
- Log strings are built only after profiler, summary-log, interval, and sample-existence gates pass.
- The logger emits one summary line per interval, plus one detailed line only when detailed breakdowns are enabled.

### 8. V2 Profiler Behavior Considered

Stable V2 Cargo profiling used Repaint-focused timing sections, cache hit/miss counters, summary throttling, and detailed breakdown gates through `ShuttleDiagnosticGate`. PERF-02 kept those principles but did not copy V2 architecture:

- cheap disabled path,
- no per-frame log spam,
- counters for hit/miss signals,
- summary logs gated and throttled,
- detailed logs separately gated,
- profiler does not alter cache behavior.

### 9. Intentionally Not Instrumented

PERF-02 intentionally did not instrument:

- every page helper or drawer,
- every Cargo bay/card/list row helper,
- Defense page projection/draw,
- Processing page projection/draw,
- Main page layout/draw,
- Settings/PrisonCell page projection/draw,
- ExternalModules provider panel draw internals,
- individual pawn health/hediff helper loops.

Reason: the task requested coarse high-value scopes first, and adding dozens of small scopes would increase noise and risk.

### 10. Caches Intentionally Not Added

PERF-02 did not add:

- ExternalModules page cache,
- shared message row cache,
- Cargo per-bay visible stack filtering cache,
- Defense page projection cache,
- all-page projection cache,
- source read cache changes,
- new snapshot semantics.

Reason: PERF-02 measures before choosing the next cache.

### 11. No Manager / Super-Class / All-Page System

No class was added that owns source reads, page projections, actions, drawing, routing, and profiling together. The profiler is a small diagnostic utility with section ids, counters, aggregate arrays, and throttled logging only.

`ShuttleUIReadModelHub` remains a source acquisition/context fill facade. Page projections remain page-owned.

### 12. PERF-02 Verification

Release build:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Result: passed with 0 warnings and 0 errors.
- Output updated `Assemblies/CeleTech_Shuttle.dll`.

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on existing dirty tracked files; no whitespace errors were reported.
- `git diff --cached --check`: passed with exit code 0 for the staged audit plan content.
- Forbidden V2 dependency grep over `Source\UI\Common`, `Source\UI\V3`, and `Source\Core`: no matches.
- No-super/all-page source grep over `Source\UI\Common`, `Source\UI\V3`, and `Source\Core`: no matches.
- Profiler-disabled static check: log strings and `StringBuilder` construction are isolated inside `ShuttleUIProfiler` after enabled/summary/detail gates. Stopwatch timestamps are taken only when `EnableUIProfiler` is effective. No source refresh behavior, cache key behavior, page action behavior, or UI layout/style behavior was changed.

Manual in-game smoke was not run during PERF-02 implementation.

### 13. Next Recommended PR

Recommended next PR: `SMOKE-01: V3 Cargo/Crew/Medical Manual Smoke`.

Reason: PERF-02 adds measurement but does not yet provide in-game samples. The next safest step is to open Main, Cargo, Crew, Medical, and ExternalModules with profiler disabled, then repeat with profiler + summary logs enabled to collect real cost evidence before selecting `PERF-EXT-01`, `DATA-03`, `PERF-01C`, or `PERF-DEF-01`.

## SMOKE-01: V3 Manual Smoke And Profiler Sample Collection

### 1. Git Tracking Cleanup Result

Initial required checks:

- `git status --short`: showed required profiler diagnostics files staged, required Cargo projection/cache files not fully tracked yet, and a large existing dirty V3 migration worktree.
- `git ls-files Source/UI/V3/Pages/Cargo/V3CargoProjectionCache.cs`: initially returned no path.
- `git ls-files Source/UI/V3/Pages/Cargo/V3CargoVisibleStackCache.cs`: initially returned no path.
- `git ls-files plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: returned the plan path after PERF-02 staging.

Cleanup performed:

- Added the required Cargo projection/cache files:
  - `Source/UI/V3/Pages/Cargo/V3CargoProjectionKey.cs`
  - `Source/UI/V3/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`
  - `Source/UI/V3/Pages/Cargo/V3CargoProjectionCache.cs`
  - `Source/UI/V3/Pages/Cargo/V3CargoVisibleStackCache.cs`
- Confirmed the PERF-02 diagnostics files are tracked:
  - `Source/UI/Common/Diagnostics/ShuttleUIProfiler.cs`
  - `Source/UI/Common/Diagnostics/ShuttleUIProfileScope.cs`
  - `Source/UI/Common/Diagnostics/ShuttleUIProfileSection.cs`
  - `Source/UI/Common/Diagnostics/ShuttleUIProfileCounter.cs`
- Confirmed the audit plan is tracked:
  - `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- Added remaining untracked `.cs` files under `Source/UI/Common` and `Source/UI/V3` from the current compile surface so build-required V3/Common C# files are not left untracked.
- Rechecked `git ls-files --others --exclude-standard Source/UI/Common Source/UI/V3 | Select-String -Pattern "\.cs$"`: no remaining untracked `.cs` paths under Common/V3.

### 2. Profiler Disabled Smoke Result

Not run.

Reason: this Codex shell session does not provide a controllable RimWorld client/GUI for opening the V3 control UI, switching pages, executing Cargo transfers/unloads/config dialogs, checking Crew/Medical records, or validating ExternalModules provider panels.

No pass/fail claim is made for:

- Main open/switching
- Cargo page open/filter/unload/quantity unload/loaded-to-refrigerated transfer/refrigerated-to-loaded transfer/bay config/bay contents/queued-load indicators/row refresh
- Crew page open/classification/details/unload dialogs
- Medical page open/patient vitals/procedures/surgery/admission/active doctor/status facts
- ExternalModules page list/provider/detail/command dirty-refresh behavior

### 3. Profiler Enabled Summary Log Result

Not run.

Reason: profiler samples require an in-game V3 UI session with `EnableUIProfiler = true` and `EnablePerformanceSummaryLogs = true`. No RimWorld UI session/log sample was available from this shell session.

Representative summary log lines: none collected.

### 4. Detailed Breakdown Sample Result

Not run.

Reason: detailed profiler samples require a brief in-game run with `EnableDetailedPerformanceBreakdownLogs = true`. No controllable RimWorld UI session/log sample was available.

Detailed log lines: none collected.

### 5. Top Profiler Sections

No profiler ranking is available because no in-game profiler samples were collected.

Do not infer top sections from static code alone. The current profiler is ready to report:

- source/hub/pawn/message/ExternalModules read scopes,
- Cargo/Crew/Medical/ExternalModules projection scopes,
- Cargo/Crew/Medical body draw scopes,
- Cargo projection and visible-stack cache counters.

### 6. Cache Hit / Miss Observations

No real Cargo cache hit/miss observations were collected.

Static readiness only:

- Cargo projection cache hit/miss counters are wired.
- Cargo visible stack cache hit/miss counters are wired.
- No Cargo cache key or invalidation behavior was changed in SMOKE-01.

### 7. Regressions Found

No in-game regressions were found because no in-game smoke was run.

No source behavior changes were made during SMOKE-01 beyond tracking cleanup and this documentation update.

### 8. Manual Test Gaps

All requested manual smoke/profiler sample items remain open:

- profiler-disabled Main/Cargo/Crew/Medical/ExternalModules smoke,
- Cargo transfer/unload/config/dialog refresh checks,
- Crew classification/detail/unload checks,
- Medical vitals/procedure/surgery/admission/doctor checks,
- ExternalModules provider/detail/command refresh checks,
- profiler-enabled summary samples,
- detailed profiler samples,
- profiler top-section and cache hit/miss analysis.

### 9. SMOKE-01 Validation

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on existing dirty tracked files; no whitespace errors were reported.
- `git diff --cached --check`: passed with exit code 0.
- Forbidden V2 dependency grep over `Source\UI\Common`, `Source\UI\V3`, and `Source\Core`: no matches.
- No-super-class grep over `Source\UI\Common`, `Source\UI\V3`, and `Source\Core`: no matches.

### 10. Recommended Next PR

Recommended next PR: `SMOKE-01-CONTINUE: V3 Manual Smoke And Profiler Sample Collection`.

Reason: SMOKE-01 completed the tracking cleanup but did not collect in-game evidence. Choosing `PERF-EXT-01`, `DATA-03`, `PERF-01C`, or `PERF-DEF-01` would be premature without real profiler samples or smoke failures.

## PERF-03: V3 ExternalModules Source ReadModel Cache Parity

PERF-03 restores ExternalModules source read-model cache parity for V3 full and badge model acquisition. It does not claim full restoration of the old ExternalModules page projection cache. It did not restore V2 source, add a LegacyBridge, change layout/text/icons, change provider APIs, or move ExternalModules page projection into a global manager.

Old source read-model cache parity goal:

- Avoid rebuilding ExternalModules full UI models on every ExternalModules context fill.
- Avoid rebuilding ExternalModules badge UI models on every Main context fill.
- Preserve V3 page behavior, provider panel behavior, command behavior, and player-visible text.
- Reuse the existing Common refresh policy for heavy refresh interval and Repaint gating.

New/modified cache files:

- `Source/UI/Common/ReadModels/ExternalModules/ShuttleExternalModulesReadModelCache.cs`
- `Source/UI/Common/ReadModels/ExternalModules/ShuttleExternalModulesReadModelCacheKey.cs`
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`
- `Source/CMC_Shuttle_Extension.csproj`

Cache key fields:

- `ExternalShuttleRuntimeRegistry.Revision`
- `ExternalModulePanelRegistry.Revision`
- a stable control model fingerprint built from profile revision, dirty flag, page availability, slot counts, segment slot identity, installed segment identity/type, module slot identity, installed module instance/def/type, enabled state, locked state, and removal state
- selected module instance id for the full ExternalModules page path
- selected runtime system key for the full ExternalModules page path
- badge models use the same key shape with null selection fields

Dirty / invalidation behavior:

- `ShuttleUIReadModelHub.MarkDirty()` now marks both `ShuttleControlReadModelCache` and `ShuttleExternalModulesReadModelCache` dirty.
- Existing command invalidation remains the trigger path: `ShuttleControlV3InvalidatingCommandExecutor` calls the existing successful-command dirty callback, and ExternalModules provider command completion still calls the host dirty path.
- No global event bus, all-page manager, or runtime callback was added.
- Cache refresh is still gated by `ShuttleControlReadModelRefreshPolicy.GetHeavyUICacheRefreshTicks()` and `CanRefreshHeavyUINow(...)`; missing caches may refresh immediately, while dirty/interval refresh waits for the heavy UI refresh path.

Restored source read-model cache semantics:

- Runtime registry revision changes invalidate ExternalModules full and badge source lists.
- Panel registry revision changes invalidate ExternalModules full and badge source lists.
- Control topology/shape changes invalidate ExternalModules full and badge source lists.
- Selected ExternalModules page module/runtime changes are part of the full-list key, matching the old page-cache selection sensitivity.
- Dirty commands invalidate both full and badge caches through the existing V3 dirty entry point.
- PERF-02 full/badge read profiler scopes now time cache miss rebuilds rather than every Hub context fill.

Not restored from the old page projection cache:

- `V3ExternalModulesPageModelBuilder` still rebuilds the page summary from the source list.
- Segment labels by module id are still rebuilt in the page model builder.
- Selected module/runtime projection remains page-local and is not served from a new page projection cache.
- No generic page projection cache, all-page cache, or ExternalModules page manager was added.

Watchpoints:

- Provider panel context remains direct through `V3ExternalModulePanelModelProvider.BuildProviderPanel(...)` and `BuildExternalModulePanelContext(...)`; this is intentional because provider-owned panel state is selected-context-specific and not part of the full/badge list cache.
- External runtime metrics can still update between cache refreshes; PERF-03 matches the old interval/repaint tradeoff rather than forcing every-draw metrics rebuilds.
- Selected module/runtime keys are retained in the full-list key for old cache parity and future projection split watchpoints, even though the current full/badge read-port builders do not use selection directly.
- The first ExternalModules draw can populate page selection after the Hub has already filled context; the next draw includes the selected module/runtime in the full-list key.
- Manual in-game smoke and profiler sample collection remain not run.

PERF-03 verification:

- Release build: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- No-super/all-page source grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Touched-file trailing whitespace grep: no matches.
- `.csproj` include check: both new ExternalModules cache `.cs` files are included in `Source/CMC_Shuttle_Extension.csproj`.
- Direct full/badge ExternalModules read-port build calls are now limited to Core read-port implementations and the new Common cache miss paths; `ShuttleUIReadModelHub` no longer calls those builders directly.
- Manual smoke: not run.

PERF-03 outcome:

- ExternalModules full and badge source model construction now has Common-side cache parity.
- `ShuttleUIReadModelHub` remains a narrow context-fill facade and does not own page projection.
- No runtime, save/load, Cargo, holder transfer, launch transfer, third-party provider API, player-visible text, layout, color, icon, or localization behavior was changed.

## PERF-03A: ExternalModules Cache Semantics Closeout

PERF-03A closes out the small cache semantics gap left by PERF-03. It does not add a page projection cache, alter ExternalModules UI behavior, change provider APIs, or expand `ShuttleUIReadModelHub`.

Read-model cache parity restored by PERF-03/PERF-03A:

- ExternalModules full source read models are cached for the ExternalModules page path.
- ExternalModules badge source read models are cached for the Main page badge path.
- Runtime registry revision, panel registry revision, control model shape, dirty state, and heavy Repaint/interval gating participate in refresh.
- Existing command-success dirty paths invalidate the ExternalModules source read-model cache.

Old page projection cache semantics not restored:

- V3 page summary still rebuilds in `V3ExternalModulesPageModelBuilder`.
- Segment label lookup still rebuilds in `V3ExternalModulesPageModelBuilder`.
- Selected module/runtime projection remains page-local.
- Provider panel context remains direct/uncached through `V3ExternalModulePanelModelProvider` and `BuildExternalModulePanelContext(...)`.
- No generic page projection cache or ExternalModules page projection cache was added.

Refresh failure behavior:

- If `BuildExternalModuleUIReadModels()` throws during a refresh and a full-model cache exists, PERF-03A returns the last good full-model cache instead of replacing it with an empty list.
- If `BuildExternalModuleUIBadgeReadModels()` throws during a refresh and a badge-model cache exists, PERF-03A returns the last good badge cache instead of replacing it with an empty list.
- If no last good cache exists, the fallback remains the existing empty list.
- `ShuttleReadModelFailureLogger.LogOnce(...)` remains the failure logging path.
- A failed refresh does not clear the dirty bit or advance the cache key/tick, so later eligible refreshes can retry.

Selected key behavior:

- The current full/badge read-port builders do not consume selected module/runtime directly.
- PERF-03A keeps selected module/runtime in the full-list key for old cache parity and as a future watchpoint if ExternalModules page projection is later split into a dedicated page-local cache.
- Badge models continue using null selection fields.

Profiler check:

- `ShuttleUIReadModelHub` wraps the whole context fill in `HubFillContext` only.
- ExternalModules full/badge profiler sections are scoped inside `ShuttleExternalModulesReadModelCache` cache-miss rebuild paths only.
- There is no duplicate Hub outer `ExternalModulesFullRead` or `ExternalModulesBadgeRead` scope around the cache calls.

PERF-03A verification:

- Build: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- No-super/all-page source grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Touched-file trailing whitespace grep: no matches.
- ExternalModules profiler/direct-call grep: `ExternalModulesFullRead` and `ExternalModulesBadgeRead` appear only in `ShuttleExternalModulesReadModelCache`; direct full/badge read-port build calls are absent from `ShuttleUIReadModelHub`.
- Manual smoke: not run.

## DATA-03: V3 Shared Message Row Cache

DATA-03 closes the shared/system message row cache parity gap found in CACHE-PARITY-01. The Common source cache already stores `List<ShuttleSystemMessageModel>`, but V3 was still converting that source list into `List<V3SharedMessageRow>` during each Hub context fill. DATA-03 adds a small V3 row-conversion cache without changing issue logic, diagnostics logic, launch checklist logic, localization, layout, or page projection ownership.

Old message row cache parity gap:

- Stable V2 cached already-converted UI message rows.
- Current V3 cached source `ShuttleSystemMessageModel` objects but rebuilt `V3SharedMessageRow` objects on each Hub context fill.
- The cached source message list can be reused across multiple draws, so the V3 row conversion should also be reused when the source message fingerprint is unchanged.

New/modified cache files:

- `Source/UI/V3/Shell/Messages/V3SharedMessageRowCache.cs`
- `Source/UI/V3/Shell/Messages/V3SharedMessageRowCacheKey.cs`
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`
- `Source/CMC_Shuttle_Extension.csproj`

Row cache key fields:

- source message count
- source message order, represented by hashing the message index before each message fingerprint
- `Code`
- `Category`
- `ReferenceID`
- `Severity`
- resolved `Message`
- `Tooltip`
- `ActionText`
- `TargetPage`
- `IsActive`

Timestamp/lifetime fields considered:

- `FirstSeenTick`, `LastSeenTick`, and `SeenCount` are not included in the DATA-03 row key because the current V3 shared row conversion does not display those values or use them for click behavior.
- Ordering changes from the source tracker are still represented by the ordered source message sequence in the fingerprint.
- Watchpoint: if V3 rows later display tick/lifetime/seen-count data, those fields must be added to the row key.

Dirty / invalidation behavior:

- `ShuttleUIReadModelHub.MarkDirty()` now marks the Common source read-model cache, the ExternalModules cache, and the V3 shared message row cache dirty.
- Successful commands and settings/research dirty flows continue to use the existing Hub invalidation path.
- The row cache also rebuilds when its stable source message fingerprint changes, even if no explicit dirty call occurs.
- No global message manager, event bus, or page projection cache was added.

Restored cache semantics:

- V3 now reuses converted `V3SharedMessageRow` lists while the source message fingerprint is unchanged.
- `SharedMessageRowConversion` profiler timing now measures cache miss row conversion instead of every Hub context fill.
- Existing source message ordering, severity, text, tooltip, `IsNormal`, and fallback behavior are preserved.

Watchpoints:

- `V3SharedMessageRowsBuilder` still builds current issue rows, launch checklist rows, and developer diagnostic rows in the shared panel; DATA-03 does not cache those page/panel row sets.
- `V3MainIssuePanel` still reads `controlModel.SystemMessages` directly when building Main issue rows; DATA-03 does not refactor Main issue row behavior.
- `Category = "Runtime"` in Hub shared rows is preserved from the previous V3 conversion path; DATA-03 does not change that user-visible row behavior.
- Manual RimWorld smoke/profiler samples remain deferred.

DATA-03 verification:

- Build: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- No-super/all-page source grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Touched-file trailing whitespace grep: no matches.
- Shared row cache wiring grep: `SharedMessageRowConversion` appears in `V3SharedMessageRowCache`; `ConvertSharedMessages` is absent from `ShuttleUIReadModelHub`.
- Manual smoke: not run / deferred.

## DATA-04: PawnPresence / PawnDynamicStatus Snapshot Cache

DATA-04 closes the next narrow cache parity gap for the shared pawn snapshots introduced by DATA-01 and DATA-02. V3 now has neutral `ShuttlePawnPresenceSnapshot` and `ShuttlePawnDynamicStatusSnapshot` models, but the Hub still rebuilt both snapshots during each context fill. DATA-04 adds small Common-side snapshot caches without adding a global pawn manager, page projection cache, or shared Crew/Medical page model.

Old snapshot cache parity gap:

- DATA-01/DATA-02 moved shared pawn facts into neutral snapshots, but those snapshots were still rebuilt by `ShuttleUIReadModelHub` on every fill.
- Stable V2 cached converted page/pawn facts more aggressively than the new V3 shared snapshot boundary.
- The V3 Common source read models can remain unchanged across repeated draws, so the neutral snapshots can also be reused when their stable input fingerprints are unchanged.

New/modified cache files:

- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshotCache.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshotCacheKey.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshotCache.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshotCacheKey.cs`
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`
- `Source/CMC_Shuttle_Extension.csproj`

Presence cache key fields:

- control model `ProfileRevision`
- `CargoSnapshotRevision`
- control dirty/profile shape bit
- cargo transporter/region/item order shape, including pawn item identity, load/queue state, transporter/load/queue indices, label/def/category, mass/count, and pawn display identity/classification
- Habitat presence shape, including occupant order, pawn id, labels, display identity/classification, activity, urgent need, need percentages, and critical flag
- Medical presence shape, including patient order/ids/labels/display identity, active procedure doctor/patient/id/status/progress shape, patient downed/conscious/pain/bleed/need/mech/passive-comfort fields, admission candidates, and carry candidates
- Mech charging presence shape, including charging pawn order/id/label/display identity and energy
- Prison cell presence shape, including prisoners, candidates, carriers, feeders, doctors, worker availability/status text, and display identity

Dynamic status cache key fields:

- presence snapshot `ProfileRevision`
- presence snapshot `CargoSnapshotRevision`
- included `ShuttlePawnPresenceKind` mask for the active page
- current game tick from `ShuttleTickUtility.TicksGameOrZero()`
- ordered presence record count/fingerprint, including pawn id, stable key, kind, source key/label, cargo indices, classification flags, and relevant source model dynamic facts for medical patients, habitat occupants, and charging mechs

Dirty / invalidation behavior:

- `ShuttleUIReadModelHub.MarkDirty()` now marks the Common read-model cache, ExternalModules cache, shared message row cache, pawn presence snapshot cache, and pawn dynamic status snapshot cache dirty.
- Successful commands and existing settings/research dirty flows continue to converge on the existing Hub invalidation path.
- No global event bus, global pawn manager, all-page manager, or generic page projection cache was added.

Failure / last-good behavior:

- `ShuttlePawnPresenceSnapshotCache` logs key/build failures through `ShuttleReadModelFailureLogger.LogOnce(...)`.
- `ShuttlePawnDynamicStatusSnapshotCache` logs key/build failures through `ShuttleReadModelFailureLogger.LogOnce(...)`.
- If a refresh fails and a last-good snapshot exists, the cache returns that last-good snapshot.
- If no last-good snapshot exists, the fallback is `ShuttlePawnPresenceSnapshot.Empty` or `ShuttlePawnDynamicStatusSnapshot.Empty`.
- A failed refresh does not clear the dirty bit or advance the cache key, so a later context fill can retry instead of treating the failed data as current.

Restored cache semantics:

- Hub no longer directly calls `ShuttlePawnPresenceBuilder.Build(...)` during every context fill.
- Hub no longer directly calls `ShuttlePawnDynamicStatusBuilder.Build(...)` during every Crew/Medical context fill.
- `PawnPresenceBuild` and `PawnDynamicStatusBuild` profiler sections are now owned by cache miss rebuild paths, not cache hits.
- Snapshot reuse now covers repeated fills where source control/cargo/presence fingerprints are unchanged.

Projection parity boundary:

- DATA-04 does not add a Crew page cache, Medical page cache, PrisonCell page cache, generic page projection cache, or all-page pawn model.
- Crew and Medical page models still rebuild their page-local projections from the shared snapshots and page-local source models.
- Detailed Crew health issue rows, Medical procedure/detail rows, admission action targets, and PrisonCell page rows remain page-owned.

Watchpoints:

- The dynamic status key intentionally includes current game tick as a conservative live-pawn invalidator. This prevents stale needs/health while still avoiding repeated same-tick context-fill rebuilds.
- Presence key coverage is intentionally broad because `ShuttlePawnPresenceRecord.SourceModel` retains read-model object references. If future source models add visible pawn-status fields, add them to the presence/dynamic fingerprints.
- Manual RimWorld smoke and profiler sample collection remain not run / deferred.

DATA-04 verification:

- Build: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- `.csproj` include check: all four new pawn snapshot cache `.cs` files are included in `Source/CMC_Shuttle_Extension.csproj`.
- Manual smoke: not run / deferred.

## SMOKE-01B: V3 Cache Profiler Readiness And Smoke Checklist Closeout

SMOKE-01B is a smoke/profiler readiness documentation pass. It does not run RimWorld, does not claim manual smoke passed, and does not change source code. Static review found the relevant profiler sections and display labels already exist, so no `.cs` changes were needed.

Recent cache PR status:

- Cargo page projection cache: complete. `V3CargoProjectionCache` caches page-local Cargo projection, and `V3CargoVisibleStackCache` caches visible stack lists.
- ExternalModules full/badge source read-model cache: complete. `ShuttleExternalModulesReadModelCache` caches ExternalModules page full models and Main badge models with last-good fallback.
- Shared message row conversion cache: complete. `V3SharedMessageRowCache` caches converted `V3SharedMessageRow` lists by stable source message fingerprint.
- PawnPresence snapshot cache: complete. `ShuttlePawnPresenceSnapshotCache` caches neutral presence snapshots with last-good fallback.
- PawnDynamicStatus snapshot cache: complete. `ShuttlePawnDynamicStatusSnapshotCache` caches neutral dynamic status snapshots with last-good fallback.

Known rebuild/direct paths that remain intentional:

- Crew page-local projection still rebuilds in `V3CrewPageModelBuilder` / `V3CrewReadModelBuilder`.
- Medical page-local projection still rebuilds in `V3MedicalPageModelBuilder` / `V3MedicalReadModelBuilder`.
- ExternalModules page summary, segment labels, selected module projection, and selected runtime projection still rebuild in the page model path.
- ExternalModules provider panel context remains direct/uncached through the provider panel model/context path.
- `V3MainIssuePanel` still reads `controlModel.SystemMessages` directly for Main issue rows.
- `V3SharedMessageRowsBuilder` still builds current issue rows, launch checklist rows, and developer diagnostic rows during shared panel draw.

Profiler checklist:

| Profiler section / counter | Open / action to observe | Expected readiness observation |
| --- | --- | --- |
| `HubFillContext` | Open any V3 page and switch pages | Expected on each context fill; use as baseline shell cost. |
| `ExternalModulesFullRead` | Open ExternalModules page, then redraw without commands | Should appear on cache miss/eligible refresh, not every warm draw. |
| `ExternalModulesBadgeRead` | Open Main page with external module badges, then redraw | Should appear on badge cache miss/eligible refresh, not every warm draw. |
| `ExternalModules.Projection` | Open ExternalModules page and change selection | Still expected because page summary/selection projection is not cached. |
| `SharedMessageRowConversion` | Open pages with shared bottom messages | Should appear only on row-cache miss, source message fingerprint change, or dirty refresh. |
| `SharedMessagePanelRows` | Open shared message panel / bottom message draw path | Still expected for current issue, launch checklist, and developer diagnostic panel row builds. |
| `PawnPresenceBuild` | Open Crew/Medical repeatedly, then trigger occupant/cargo/medical changes | Should appear on presence cache miss or dirty/fingerprint change, not every warm same-input fill. |
| `PawnDynamicStatusBuild` | Open Crew/Medical repeatedly in same game tick and across game ticks | Should avoid same-tick repeated rebuilds; cross-tick rebuilds are expected by design. |
| `Cargo.Projection` | Open Cargo page | Page-level projection wrapper remains visible around Cargo projection/cache lookup. |
| `Cargo.ProjectionBuild` | Open Cargo page, then change cargo/source/filter shape | Should appear on projection cache miss only. |
| `Cargo.VisibleStackBuild` | Change Cargo selected category/filter/stack visibility | Should appear on visible-stack cache miss only. |
| `CargoProjectionHit` / `CargoProjectionMiss` | Open Cargo page and redraw | Warm unchanged Cargo redraws should trend toward hits. |
| `CargoVisibleStackHit` / `CargoVisibleStackMiss` | Open Cargo page and redraw selected category | Warm unchanged visible-stack redraws should trend toward hits. |
| `Crew.Projection` | Open Crew page | Still expected on each Crew page model build; no page-local Crew projection cache exists. |
| `Medical.Projection` | Open Medical page | Still expected on each Medical page model build; no page-local Medical projection cache exists. |

DATA-04 cache watchpoints:

- `PawnDynamicStatus` key includes current game tick. This mainly avoids same-tick repeated rebuilds; it is not intended to be a cross-tick dynamic status cache while the game is ticking.
- `PawnDynamicStatus` has one cache slot keyed by included presence kinds, so switching between Crew and Medical can rebuild by design.
- `PawnPresence` key is currently conservative and includes some dynamic fields plus non-pawn cargo item shape. If profiler samples show excessive presence misses, do key tightening in a follow-up; do not rewrite the key in SMOKE-01B.

Cache hit/miss watchpoints:

- ExternalModules source caches should not emit full/badge read sections on every warm draw.
- Shared message row conversion should not emit on every warm draw when source message fields are unchanged.
- PawnPresence should not emit on every warm same-input fill; if it does, inspect conservative key churn before changing behavior.
- PawnDynamicStatus may emit once per game tick while Crew/Medical is visible; this is expected and should not be misreported as a cache failure.
- Cargo projection/visible-stack counters should show hits on warm unchanged redraws.
- Crew/Medical page projection sections are not cache misses; they represent still-uncached page-local projection.

Manual smoke checklist, not run:

- Main page opens; message badge displays; external module badge displays.
- Cargo page opens; filter/category changes work; stack list displays; visible stack cache can be sampled.
- Crew page opens; loaded pawn, Habitat occupant, Medical patient, and Mech charging display paths render.
- Medical page opens; patient list, active doctor, and status display paths render.
- ExternalModules page opens; provider list, detail panel, and provider command refresh paths work.
- Settings page opens.
- Defense page basic open.
- Processing page basic open.
- PrisonCell page basic open.
- Profiler disabled pass: open Main, Cargo, Crew, Medical, ExternalModules, Settings, Defense, Processing, PrisonCell with UI profiler disabled.
- Profiler enabled summary pass: enable UI profiler and performance summary logs, repeat the page-open sequence, collect summary log samples.
- Profiler detailed pass: enable detailed performance breakdown logs, repeat cache-relevant page sequence, collect detailed samples.

Manual smoke status:

- RimWorld manual smoke: not run / deferred.
- Profiler sample collection: not run / deferred.
- This PR is readiness/checklist closeout only.

SMOKE-01B verification:

- Build: not run; docs-only PR and no `.cs` files changed.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Manual smoke: not run / deferred.

## SMOKE-01C: Partial V3 Manual Visual Sanity Note

SMOKE-01C records a partial manual visual sanity observation from a rough in-game RimWorld check of the current V3 UI. This is not a full SMOKE-01 pass, not a full profiler pass, and not a release validation claim.

Observed:

- RimWorld was opened and the current V3 UI was roughly hand-checked.
- The visible V3 UI looked generally sane in the observed paths.
- No obvious red errors, blank pages, layout collapse, or visually obvious refresh abnormality were reported in the observed pass.

Explicit limits:

- This does not claim manual smoke passed.
- This does not claim profiler passed.
- This does not claim all pages were covered.
- This does not claim all commands were covered.
- This does not claim all provider panels or provider command paths were covered.
- This does not claim every migration gap was covered.
- Many V3 functions/pages are still not fully migrated, so this observation is only a partial visual sanity note.

Open work:

- Full `SMOKE-01-CONTINUE` manual smoke remains open.
- Profiler sample collection remains open.
- The SMOKE-01B profiler checklist remains the checklist for the full follow-up pass.

SMOKE-01C verification:

- Build: not run; docs-only PR and no `.cs` files changed.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.

## FOUNDATION-01: V3 Page Input Provider Split

FOUNDATION-01 splits page input assembly out of `ShuttleUIReadModelHub` without changing page behavior. The goal is to keep the Hub as the shared source/cache coordinator instead of letting it grow into a center class that constructs every page's inputs directly.

Why split page input providers:

- `ShuttleUIReadModelHub` already coordinates source read-model cache access, Cargo snapshots, ExternalModules cache, SharedMessageRow cache, PawnPresence cache, and PawnDynamicStatus cache.
- Directly constructing all `V3*PageInputs` in the Hub made it responsible for every page input contract.
- Small providers let each page own its input construction while keeping source/cache reads in the Hub.
- This creates a foundation for future page work without introducing a service locator, global page manager, all-page projection cache, or behavior change.

Hub responsibilities after FOUNDATION-01:

- Reads `ControlModel` through the Common read-model cache.
- Reads page-appropriate `CargoSnapshot` and Cargo region settings.
- Reads `WeaponBayModel` and `WorkTableModel` through existing cache paths.
- Reads ExternalModules full/badge models through `ShuttleExternalModulesReadModelCache`.
- Converts shared/system messages through `V3SharedMessageRowCache`.
- Builds/reuses `PawnPresenceSnapshot` and `PawnDynamicStatusSnapshot` through Common/Pawns caches.
- Writes the shared read models into `context.ReadModels`.
- Creates `ShuttlePageInputBuildContext` and delegates page input assignment to `ShuttlePageInputProviderSet`.

Provider responsibilities:

- Each provider only sets its matching `context.XInputs`.
- Providers consume only `ShuttlePageInputBuildContext` values prepared by the Hub.
- Providers preserve the same constructor arguments previously used by `ShuttleUIReadModelHub.FillPageInputs(...)`.

Provider non-responsibilities:

- Providers do not read runtime.
- Providers do not execute commands.
- Providers do not call read ports.
- Providers do not own or mutate caches.
- Providers do not build page-local projection models.
- Providers do not change UI layout, text, localization, colors, icons, or page model builders.
- Providers do not reference V2 or LegacyBridge.

Modified/new files:

- `Source/UI/V3/Shell/Inputs/IShuttlePageInputProvider.cs`
- `Source/UI/V3/Shell/Inputs/ShuttlePageInputBuildContext.cs`
- `Source/UI/V3/Shell/Inputs/ShuttlePageInputProviderSet.cs`
- `Source/UI/V3/Pages/Main/V3MainPageInputProvider.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoPageInputProvider.cs`
- `Source/UI/V3/Pages/Crew/V3CrewPageInputProvider.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalPageInputProvider.cs`
- `Source/UI/V3/Pages/Defense/V3DefensePageInputProvider.cs`
- `Source/UI/V3/Pages/Processing/V3ProcessingPageInputProvider.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellPageInputProvider.cs`
- `Source/UI/V3/Pages/Settings/V3SettingsPageInputProvider.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesPageInputProvider.cs`
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

FOUNDATION-01 verification:

- Build: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Hub direct page-input construction check: `rg "new V3.*PageInputs" Source/UI/V3/Shell/ShuttleUIReadModelHub.cs` had no matches.
- Manual smoke: not run / deferred.

## FOUNDATION-02: V3 Chrome / Layout Contract Freeze

FOUNDATION-02 is a docs-only chrome/layout contract freeze. It records how the current V3 shell, shared chrome, page frame, page content rects, and shared style helpers should be used by later page-by-page migration work. It is not a Main/Cargo/Crew/Medical style migration, not a feature migration, and not a visual-output change.

Static review scope:

- `Source/UI/V3/Shell/ShuttlePageFrame.cs`
- `Source/UI/V3/Shell/ShuttlePageFrameLayout.cs`
- `Source/UI/V3/Shell/ShuttlePageBottomMessageLayout.cs`
- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs`
- `Source/UI/V3/Shell/ShuttleGlobalChromeActions.cs`
- `Source/UI/V3/Shell/Inputs/*`
- `Source/UI/Common/ShuttleUIStyle.cs`
- `Source/UI/Common/ShuttleUILayout.cs`
- `Source/UI/Common/ShuttleUIPanelChrome.cs`
- `Source/UI/Common/ShuttleUIActionButtonDrawer.cs`
- `Source/UI/Common/ShuttleUIHeaderCommandButtonDrawer.cs`
- `Source/UI/Common/ShuttleUIStatusBadgeDrawer.cs`
- `Source/UI/Common/Chrome/*`
- `Source/UI/V3/Shared/V3SharedMessagePanel.cs`
- `Source/UI/V3/Shared/V3SharedMessageRowsBuilder.cs`
- Representative V3 page files that use `ShuttlePageFrameLayout`, `ShuttlePageBottomMessageLayout`, shared panel/card helpers, and page-local scroll views.

Frozen V3 chrome layers:

- Window/frame: `Dialog_ShuttleControlV3`, `ShuttleControlV3Host`, and `ShuttlePageFrame` own the outer page draw entry, exception fallback, and global chrome reservation.
- Global command bar: `ShuttleGlobalCommandBar` owns the non-Main global command strip and uses `ShuttleGlobalChromeActions` for command delegates.
- Page header: pages that present a V3 page header should use the existing header/body split through `ShuttlePageFrameLayout.HeaderBody(...)` and shared header drawers/constants where practical.
- Page summary/status: shared header summary/status cards should use `Source/UI/Common/Chrome` specs/drawers and `ShuttleUIStatusBadgeDrawer` instead of each page inventing a separate status visual vocabulary.
- Page content: each page owns layout inside the rect passed by `ShuttlePageFrame`; pages must not expand back into shell-reserved command/header/message space.
- Shared message/status area: pages that reserve a bottom message area should use `ShuttlePageBottomMessageLayout.FromBodyHeight(...)` / `ShuttleUILayout.CalculateBottomMessageLayout(...)` and draw through `V3SharedMessagePanel` or existing page message surfaces.
- Page-local cards/lists: pages may keep page-specific panels, rows, and cards, but should route backgrounds, borders, fitted labels, action buttons, badges, and common spacing through shared helpers whenever new migration work touches them.

Frozen layout contract:

- The shell owns the outer page rect and global command bar reservation. For non-Main pages, `ShuttlePageFrame.DrawGlobalChrome(...)` reserves `ShuttleGlobalCommandBar.Height` plus `ShuttleUIStyle.Gap`; Main currently keeps the full rect.
- `ShuttlePageFrameLayout.HeaderBody(...)` is the current page header/body helper. Its header height is `ShuttleUIStyle.HeaderHeight` and its vertical gap is `ShuttleUIStyle.Gap`.
- `ShuttleControlHeaderLayout` is the shared detailed header layout contract for logo, title, status cards, command tiles, and summary ribbon geometry.
- Page code owns scroll rects and scroll state inside its page content area. The frame does not own page-local scroll views.
- Bottom shared message space is page-reserved, not globally overlaid by the shell. Pages that need it should calculate content/message heights through `ShuttlePageBottomMessageLayout` or the Common bottom-message layout helper.
- Page-local panels and lists should use `ShuttleUIStyle.StandardPadding`, `StandardGap`, `SmallGap`, `LargeGap`, `StatusRowHeight`, `ThinBorder`, and `ThickBorder` instead of new unrelated constants when new layout work is done.
- Dialog-specific layout remains under `Source/UI/V3/Shared/Dialogs/ShuttleV3DialogStyle.cs` and `ShuttleV3DialogLayout.cs`; it is related but not the main page chrome contract.

Frozen style contract:

- Normal/primary/danger text buttons should use `ShuttleUILayout.DrawButton(...)`, `ShuttleUILayout.DrawIconTextButton(...)`, or `ShuttleUIActionButtonDrawer` unless a page already owns a temporary legacy drawer.
- Header icon command buttons should use `ShuttleUIHeaderCommandButtonDrawer` and `ShuttleUIHeaderCommandButtonSpec`.
- Disabled buttons use shared disabled background, subtle border, muted text, and no enabled highlight. Hover and active/pressed states follow shared lightening/darkening and border-thickness rules.
- Selected cards use `ShuttleUILayout.DrawCardBackground(..., selected: true, ...)` semantics: selected fill plus blue/thick border. Disabled cards use shared disabled/muted colors.
- Status chips/badges/square indicators should use `ShuttleUIStatusBadgeDrawer`; severity/accent colors should come from existing shared status colors or page domain colors passed into the shared helper.
- Panel/card/background layering should use `ShuttleUILayout.DrawPanelBackground`, `DrawHeaderBackground`, `DrawCardBackground`, `DrawRectBorder`, and `ShuttleUIPanelChrome` before adding page-specific drawing code.
- Future old-style migration must not let each page define a new complete visual system. Page-local accent colors are acceptable for domain meaning; page-local replacement button/card/chip frameworks are not.

Frozen boundary contract:

- Shell/chrome owns outer draw sequencing, global command chrome, shell-level actions, page registry/selection, reusable draw context, and source/cache context fill through the Hub.
- `ShuttleUIReadModelHub` owns source/cache coordination and shared read-model preparation; it should not own page-local layout, page style, or page projection builders.
- PageInputProvider owns only `context.XInputs` assignment from `ShuttlePageInputBuildContext`; it must not read runtime, call read ports, execute commands, own caches, or build page projection models.
- Page model builders own page-local projection from page inputs into page models; they should not draw UI, mutate runtime, or reach into shell chrome.
- Pages own layout and drawing inside the frame-provided page rect, including page-local scroll state and panel composition; they should call commands through provided action surfaces.
- Draw helpers own presentation primitives only. They may return click results or call supplied delegates where that is already the helper contract, but they must not perform runtime reads, source-cache reads, save/load changes, or direct command orchestration.

Shared helpers/constants approved for future page migration:

- `ShuttleUIStyle` for shared colors, gap/padding, row heights, border widths, disabled/hover/selected constants, and status colors.
- `ShuttleUILayout` for panel/header/card backgrounds, fitted single-line labels, icon-or-fallback drawing, buttons, meters, borders, and bottom message layout calculation.
- `ShuttleUIPanelChrome` for panel title, compact panel title, inner rects, and empty-state messages.
- `ShuttleUIActionButtonDrawer` for normal, primary, danger, accent, tinted, and action-row buttons.
- `ShuttleUIHeaderCommandButtonDrawer` for icon command tiles.
- `ShuttleUIStatusBadgeDrawer` for chips, badges, and square indicators.
- `Source/UI/Common/Chrome` header, summary ribbon, issue chrome, and progress frame drawers/specs.
- `ShuttlePageFrameLayout` and `ShuttlePageBottomMessageLayout` for page-level header/body and bottom-message geometry.
- `ShuttleV3DialogStyle` and `ShuttleV3DialogLayout` for V3 dialog-specific surfaces only.

Deferred / unstable items:

- Some pages still have page-local panel drawer classes and page-local magic numbers. They remain deferred to page-by-page style migration and were not changed in FOUNDATION-02.
- `V3SharedMessagePanel` still owns local tab geometry and local tab colors. This is acceptable for the current message panel but should be revisited if a shared tab helper is introduced.
- `ShuttleUIStyle.HeaderHeight` and `ShuttleControlHeaderLayout.HeaderHeight` both encode the 176px header height. Static review found no behavior bug, but future cleanup may consolidate the source of truth if done without visual drift.
- Crew/Medical page-local projection rebuild, ExternalModules page summary/selected projection rebuild, provider panel direct context, Main issue panel direct system-message rows, and draw-time current issue/launch/developer rows remain the data/cache watchpoints from earlier PRs.
- Full manual SMOKE-01 and profiler sample collection remain open. SMOKE-01C was only a partial visual sanity note.

Recommended page style migration order after this contract:

1. Main
2. Cargo
3. Crew
4. Medical
5. ExternalModules
6. Defense
7. Processing
8. PrisonCell
9. Settings

FOUNDATION-02 verification:

- `.cs` changes: none.
- Build: not run because this is docs-only.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Hub direct page-input construction check: `rg "new V3.*PageInputs" Source/UI/V3/Shell/ShuttleUIReadModelHub.cs` had no matches.
- Manual smoke: not run / deferred.

## FOUNDATION-03: Page Style Migration Playbook / Guardrail

FOUNDATION-03 freezes the playbook for future page-by-page V3 style migration PRs. It does not migrate Main, Cargo, Crew, Medical, or any other page. It only records the rules, checklist, migration order, and prompt template that future style PRs must follow. The existing `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md` remains a historical STYLE-01A/01B/01C execution log and now cross-references this guardrail instead of duplicating it.

Page style migration principles:

- Each style PR migrates exactly one page or one clearly named shared sub-area.
- Page style migration may change draw/layout/style code only.
- Data sources, read ports, read models, input providers, page model builder semantics, cache keys, command behavior, runtime behavior, save/load, Cargo backend, holder transfer, and launch transfer must not change.
- Player-visible text and localization keys must not change. Do not add new hardcoded player-visible text.
- No V2 dependency, LegacyBridge, fallback router, V2 action router, V2 modal, or V2 state may be introduced.
- No style mega-manager, all-page style adapter, all-page renderer, page manager, or global page projection cache may be introduced.
- A style PR must align with FOUNDATION-02. It is not a local beautification pass, screenshot-only tweak pass, or opportunity to freely redesign page behavior.
- Future page accent colors may preserve domain meaning, but new visual primitives must reuse the approved shared helpers/constants unless the PR explicitly documents why a narrow page-local helper remains temporary.

Allowed changes per page style PR:

- Replace page-internal magic numbers with approved shared constants from `ShuttleUIStyle`, `ShuttlePageFrameLayout`, `ShuttlePageBottomMessageLayout`, `ShuttleControlHeaderLayout`, or page-local constants that are explicitly named and scoped.
- Use approved shared helpers from FOUNDATION-02: `ShuttleUILayout`, `ShuttleUIPanelChrome`, `ShuttleUIActionButtonDrawer`, `ShuttleUIHeaderCommandButtonDrawer`, `ShuttleUIStatusBadgeDrawer`, `Source/UI/Common/Chrome`, and V3 dialog layout helpers where appropriate.
- Adjust page-internal card/list/row/header spacing to match the FOUNDATION-02 layout contract.
- Migrate buttons, status chips, badges, card backgrounds, card borders, selected/disabled/hover states, and action rows to shared helpers.
- Delete page-local duplicate drawers only when the replacement is clearly equivalent and behavior-preserving.
- Rename or split tiny page-local draw helpers only when it makes the style boundary clearer and does not create a broad manager.
- Preserve command wiring, click behavior, sorting, filtering, selection, scroll state ownership, and source model usage.

Forbidden changes per page style PR:

- Do not change action commands, command delegates, command executor paths, command success/dirty behavior, or provider command behavior.
- Do not change read models, read ports, source caches, page input providers, page model builders, projection cache keys, or dirty/invalidation rules.
- Do not change runtime/save-load/Cargo/holder/launch transfer code.
- Do not add, remove, or rename localization keys.
- Do not write new player-visible hardcoded strings.
- Do not push page-specific exceptions into Shell/Chrome.
- Do not move shared chrome logic into a page.
- Do not batch rewrite multiple pages.
- Do not backfill missing feature migration, page functionality, provider behavior, diagnostics behavior, or issue/checklist semantics.
- Do not claim full manual smoke or profiler pass unless a real RimWorld session and profiler sample pass were run.

Required checklist for every future page style PR:

- PR name and scoped page or shared sub-area.
- Changed files.
- New files.
- FOUNDATION-02 contract pieces applied.
- Shared helpers/constants used.
- What did not change, including commands, read models, input providers, page model builders, cache keys, runtime, save/load, Cargo, holder transfer, launch transfer, localization, and player-visible text.
- User-visible text check result.
- V2/LegacyBridge grep result.
- Build result if any `.cs` changed.
- `git diff --check` result.
- Hub page-input construction regression grep result when relevant.
- Manual smoke status; write `not run / deferred` if it was not run.
- Remaining visual watchpoints.
- Recommended next page.

Page migration order and intent:

| Order | Page | Intent |
| --- | --- | --- |
| 1 | Main | Establish the main dashboard/status/message/header style baseline. |
| 2 | Cargo | Establish the complex list/card/filter/visible-stack style baseline. |
| 3 | Crew | Establish pawn card/status/action row style baseline. |
| 4 | Medical | Reuse the pawn-card baseline while preserving medical-specific status clarity. |
| 5 | ExternalModules | Establish provider/detail-panel style baseline without changing provider APIs. |
| 6 | Defense | Migrate weapon/status/action groups. |
| 7 | Processing | Migrate production/worktable/status groups. |
| 8 | PrisonCell | Migrate prisoner/candidate/status groups. |
| 9 | Settings | Migrate last so settings-page style does not contaminate main UI norms. |

Reusable future page PR prompt template:

```text
# PR name
STYLE-<PAGE>-01: <Page> V3 Style Contract Migration

# Background
FOUNDATION-02 froze the V3 chrome/layout/style/boundary contract.
FOUNDATION-03 froze the page style migration playbook and guardrails.
This PR migrates only the <Page> page style surface. It does not migrate
features, data, commands, runtime behavior, or other pages.

# Scope
- Page or sub-area: <Page or sub-area>
- Goal: align draw/layout/style with FOUNDATION-02 approved helpers/constants.
- Non-goal: functional migration, data/cache changes, command changes, localization
  changes, runtime/save-load/Cargo/holder/launch transfer changes.

# Allowed changes
- Replace page-local magic numbers with approved shared constants where equivalent.
- Use approved shared helpers: ShuttleUIStyle, ShuttleUILayout,
  ShuttleUIPanelChrome, ShuttleUIActionButtonDrawer,
  ShuttleUIHeaderCommandButtonDrawer, ShuttleUIStatusBadgeDrawer,
  Source/UI/Common/Chrome, ShuttlePageFrameLayout, and
  ShuttlePageBottomMessageLayout.
- Adjust page-internal card/list/row/header spacing to match FOUNDATION-02.
- Migrate buttons/chips/badges/card borders/selected/disabled/hover states to
  shared helpers.
- Remove page-local duplicate drawers only when clearly behavior-equivalent.

# Forbidden changes
- Do not change action commands or command behavior.
- Do not change read models, read ports, input providers, page model builders,
  cache keys, dirty/invalidation behavior, runtime, save-load, Cargo, holder
  transfer, or launch transfer.
- Do not change localization keys or add new hardcoded player-visible text.
- Do not add V2, LegacyBridge, a style mega-manager, PageProjectionCache, or an
  all-page renderer.
- Do not touch another page except for a clearly documented shared helper.
- Do not claim manual smoke or profiler passed unless actually run.

# Required validation
Run:
git diff --check
rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source/UI/V3 Source/UI/Common Source/Core
rg "new V3.*PageInputs" Source/UI/V3/Shell/ShuttleUIReadModelHub.cs

If any .cs changed, also run:
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release

# Required report
1. PR name
2. Changed files
3. New files
4. What changed
5. FOUNDATION-02 contract pieces applied
6. Shared helpers/constants used
7. What explicitly did not change
8. User-visible text check
9. Validation results
10. Remaining visual watchpoints
11. Recommended next page
```

FOUNDATION-03 verification:

- `.cs` changes: none.
- Build: not run because this is docs-only.
- `git diff --check`: passed with exit code 0; it reported LF-to-CRLF warnings on existing dirty tracked files and no whitespace errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no matches.
- Hub direct page-input construction check: `rg "new V3.*PageInputs" Source/UI/V3/Shell/ShuttleUIReadModelHub.cs` had no matches.
- Manual smoke: not run / deferred.

## Implementation Plan / Milestones

### Milestone 1: Source Read Flow Audit

- Action: Inspect current common cache, reader, refresh policy, system message cache, V3 dialog composition, hub, host, and context classes.
- Verification: Record source chain and refresh behavior in Section 1 and Section 4.
- Status: Complete.

### Milestone 2: Per-Page Projection Audit

- Action: Inspect V3 page builders and page draw methods for Main, Cargo, Crew, Medical, PrisonCell, Defense, Processing, ExternalModules, and Settings.
- Verification: Record source inputs, page builders, cache status, cargo/pawn scans, and row rebuild behavior in Section 2.
- Status: Complete.

### Milestone 3: V2 Cost Reference

- Action: Compare current `HEAD` V2 and `_ModDevReference` V2 for source cache, cargo page cache, profiler, settings toggles, and page projection patterns.
- Verification: Record evidence-based comparison in Section 5.
- Status: Complete.

### Milestone 4: Settings / Profiler Audit

- Action: Inspect settings, effective settings, diagnostics gates, V3 settings dialogs, shared drawers, and runtime profilers.
- Verification: Classify each setting and answer configurability questions in Section 6.
- Status: Complete.

### Milestone 5: Future PR Plan And Validation

- Action: Write future PR order, anti-super-class rules, progress, verification, decisions, and outcome.
- Verification: Run required docs/source validation.
- Status: Complete.

## Verification Commands

```powershell
git diff --check
```

```powershell
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|ActionRouter|Open.*V2|ToLegacyV2Page" Source\UI\Common Source\UI\V3 Source\Core
```

```powershell
rg -n "class .*Manager|class .*Unified|class .*Mega|class .*AllPages|ReadModelManager|DataManager|PassengerManager|PawnManager|ProjectionManager|UnifiedReadModelManager|UnifiedPassengerModel|AllPageProjectionBuilder|PageDataHub|GlobalRevisionManager" Source\UI\Common Source\UI\V3 Source\Core
```

Release build is required for PERF-01A because C# and `.csproj` files changed:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Validation results:

- `git diff --check`: passed with exit code 0. It reported LF-to-CRLF warnings on pre-existing dirty tracked files; no whitespace errors were reported.
- Forbidden dependency grep over `Source\UI\Common`, `Source\UI\V3`, and `Source\Core`: no matches.
- No-super-class source grep over `Source\UI\Common`, `Source\UI\V3`, and `Source\Core`: no matches.
- Trailing-whitespace grep on this audit document: no matches.
- Release build: passed with 0 warnings and 0 errors.
- Static Cargo verification: PERF-01A cache wiring is page-local to `V3CargoPage`; projection build is skipped on projection cache hit; visible stack build is skipped on visible stack cache hit; selected category changes rebuild visible stacks; source snapshot revision/shape and region settings shape changes rebuild projection; no hub/common/global cache was added.
- Manual in-game Cargo smoke: not run.
- CACHE-PARITY-01 docs-only validation: `git diff --check` passed with only LF-to-CRLF warnings on pre-existing dirty tracked files; forbidden V2 dependency grep had no matches; no-super/all-page source grep had no matches; direct trailing-whitespace grep on this untracked audit document had no matches; release build was not run because CACHE-PARITY-01 changed only this plan document.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Read repository source-of-truth docs and plan format.
- [x] Inspected V3 source read chain and cache policy.
- [x] Inspected V3 page projection builders and draw-time model construction.
- [x] Inspected Crew/Medical/Prison/Cargo pawn fact overlap.
- [x] Compared against current `HEAD` V2 and stable `_ModDevReference` UI reference.
- [x] Inspected refresh, dirty, revision, settings, and profiler/log wiring.
- [x] Run docs-only validation commands and record results.
- [x] Added PERF-01 closeout evidence and validation results.
- [x] Completed DATA-FIX-01 Cargo snapshot clean heavy refresh and recorded validation.
- [x] Completed PERF-01A V3 Cargo page-local projection cache implementation and recorded validation.
- [x] Completed PERF-01B V3 Cargo projection cache correctness review and recorded validation.
- [x] Completed DATA-01 neutral shared pawn presence snapshot implementation.
- [x] Completed DATA-01B shared pawn presence snapshot correctness review.
- [x] Completed DATA-02 neutral shared pawn dynamic status snapshot implementation.
- [x] Completed DATA-02A dynamic status scope freeze and V2 cache parity containment review.
- [x] Completed DATA-02B shared pawn dynamic status correctness review.
- [x] Completed CACHE-PARITY-01 V2 read-model cache and refresh optimization parity audit.
- [x] Completed PERF-02 V3 UI profiler scope wiring.
- [x] Completed SMOKE-01 git tracking cleanup and validation.
- [x] Completed PERF-03 V3 ExternalModules full/badge read-model cache parity.
- [x] Completed PERF-03A ExternalModules cache semantics closeout.
- [x] Completed DATA-03 V3 shared/system message row cache.
- [x] Completed DATA-04 PawnPresence/PawnDynamicStatus snapshot cache.
- [x] Completed SMOKE-01B V3 cache profiler readiness and smoke checklist closeout.
- [x] Recorded SMOKE-01C partial V3 manual visual sanity observation.
- [x] Completed FOUNDATION-01 V3 page input provider split.
- [x] Completed FOUNDATION-02 V3 chrome/layout contract freeze.
- [x] Completed FOUNDATION-03 page style migration playbook / guardrail.
- [ ] SMOKE-01 full in-game manual smoke remains open.
- [ ] SMOKE-01 profiler sample collection remains open.

## Surprises & Discoveries

- Current `HEAD` V2 had already been refactored to wrap `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`, so V3 source acquisition is not meaningfully different from current-HEAD V2.
- The stable `_ModDevReference` V2 still shows the older direct V2 cache. Its behavior matches the same broad refresh/dirty/revision model now moved into the common cache.
- V3 Cargo stores `CargoSnapshotRevision` in page state but does not use it for page model caching.
- DATA-FIX-01 changed `GetCargoSnapshotForCargoPageUI()` to route through `GetCargoSnapshotForUI(true)`, so the Cargo page source snapshot now reaches clean heavy interval refresh.
- `EnableUIProfiler` is displayed and persisted, but no current V3 page projection/draw profiler reads it.
- `ForceCompactCargoList` and `CargoIcons` were meaningful V2 cargo draw-cost toggles; current V3 search did not find them wired to Cargo projection/list cost.
- PERF-01A confirmed V3 Cargo logistics rows read module-slot fields through `V3CargoModuleLookup`, so the control shape key includes a Cargo-local module-slot shape in addition to the V2-style high-level logistics fields.
- CACHE-PARITY-01 found ExternalModules as the clearest non-Cargo cache parity gap: stable V2 had a keyed 60-tick page cache, while current V3 rebuilds badge/full external module read models on matching context fills.
- CACHE-PARITY-01 found that V3 caches source system messages but rebuilds converted shared message row lists and Main issue rows during draw, unlike stable V2's cached shared message rows.
- CACHE-PARITY-01 found that V3 source read refresh settings are wired, but V3 page projection/draw profiler scopes are not wired to a current UI profiler.
- PERF-02 needed both `git diff --check` and `git diff --cached --check` because the previously untracked audit plan was intentionally added to the index before source work.
- PERF-02 touched two Cargo cache files that are still part of the broader dirty/untracked V3 Cargo worktree state from PERF-01A; the profiler changes inside them are limited to counters and miss-build timing scopes.
- PERF-03 confirmed that both `ExternalShuttleRuntimeRegistry` and `ExternalModulePanelRegistry` already expose internal `Revision` properties, so no runtime API or registry behavior had to be invented.
- PERF-03 confirmed that `ShuttleControlV3Host.MarkExternalModuleCommandCompleted()` and `ShuttleControlV3InvalidatingCommandExecutor` already converge on the existing dirty path, so command-success invalidation could stay local to the Hub/cache boundary.
- PERF-03A confirmed that `ShuttleUIReadModelHub` no longer has outer ExternalModules full/badge profiler scopes; only the cache miss rebuild paths use those sections.
- DATA-03 initially used a `Shell.Messages` namespace, which shadowed existing `Verse.Messages.Message(...)` calls from classes in the `Shell` namespace. The cache namespace was changed to `Shell.MessageRows` while keeping the folder path unchanged.
- DATA-04 confirmed that pawn presence/dynamic status profiler sections can move into Common/Pawns cache miss paths without adding duplicate Hub scopes.
- SMOKE-01B static review confirmed the requested cache/projection profiler sections and labels already exist, so no readiness code patch was needed.
- SMOKE-01C recorded that a rough in-game visual pass found no obvious visible V3 UI breakage in observed paths, but the observation is intentionally partial.
- FOUNDATION-01 confirmed that `ShuttleUIReadModelHub` can keep source/cache coordination while per-page providers own only `context.XInputs` assignment.
- FOUNDATION-02 found enough existing shared chrome/layout helpers to freeze a contract without changing `.cs` files or visual output.
- FOUNDATION-03 found that the older `RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md` should remain a historical STYLE execution log while the current page-by-page guardrail lives beside FOUNDATION-02 in this audit plan.

## Decision Log

- Decision: Keep this PR docs-only. Reason: the task explicitly requests an audit/planning PR and forbids implementing cache, profiler, pawn snapshots, or new architecture now.
- Decision: Treat `_ModDevReference/.../UI` as historical comparison only. Reason: it helps verify V2 cost/profiler behavior, but active specification remains current docs and current source.
- Decision: Recommend page-local/domain-local caches instead of expanding `ShuttleUIReadModelHub`. Reason: the architecture requires the hub to stay a narrow source acquisition/context fill boundary.
- Decision: Recommend neutral pawn presence/dynamic status facts instead of shared Crew/Medical/Prison/Cargo page models. Reason: shared page models would collapse page boundaries and invite an all-page projection class.
- Decision: Call Cargo page source staleness the highest-risk stale-data path. Reason: Cargo page snapshot retrieval lacks clean interval refresh and relies on dirty/cache-missing refresh.
- Decision: Call V3 Cargo page projection the highest-risk performance path. Reason: it rebuilds page model, filter copies, stats, refrigerated rows, and visible stack filters every draw without the V2 cargo page model cache.
- Decision: Close PERF-01 as not implemented in the current source. Reason: no Cargo source diff, no Cargo cache class, no cache key, and no visible stack cache were found.
- Decision: Complete `DATA-FIX-01: Cargo Snapshot Clean Heavy Refresh` with a narrow source-cache routing change. Reason: resolving source snapshot freshness should happen before introducing a Cargo projection cache.
- Decision: Own PERF-01A caches in `V3CargoPage`. Reason: Cargo projection reuse is page-local and should not expand `ShuttleUIReadModelHub` or common source cache responsibilities.
- Decision: Replace V2 `cachedCargoReadPort` reference equality with a Cargo region settings shape key. Reason: V3 receives detached region read models, and reference identity would miss same-data reuse or force unnecessary misses.
- Decision: Keep the UI setting shape key present but zero-valued. Reason: current V3 Cargo projection shape is not wired to `ForceCompactCargoList`, `CargoIcons`, or another effective setting.
- Decision: Refresh source model references on projection cache hit. Reason: header/source fields can stay current without rebuilding the heavier Cargo page projection when projection-shaping fields are unchanged.
- Decision: Hash public special-filter allowance state in the Cargo filter shape key. Reason: copied Cargo filters can change via `SpecialThingFilterDef` allowances without a reliable allowed-def-count or summary-only guarantee.
- Decision: Leave per-bay visible-stack filtering as a documented follow-up. Reason: it is a draw allocation concern, but not a cache correctness bug.
- Decision: Build pawn presence in `ShuttleUIReadModelHub` from existing source read models. Reason: the hub may bind shared source facts into context, while page projection remains in page-local builders.
- Decision: Store source read-model references in `ShuttlePawnPresenceRecord.SourceModel`. Reason: this lets pages consume neutral source identity without moving page-card conversion or dynamic status logic into Common.
- Decision: Do not add a pawn presence cache in DATA-01. Reason: source models are already cached, and this PR creates the boundary rather than a new global cache/revision system.
- Decision: Leave DATA-01B source unchanged. Reason: static correctness review found no source bug, and the remaining `SourceModel` looseness is cleanup debt rather than a current correctness failure.
- Decision: Build dynamic status from `ShuttlePawnPresenceSnapshot` instead of rediscovering pawns. Reason: DATA-02 should share neutral facts while preserving the presence/source boundary.
- Decision: Keep detailed hediff issue enumeration, treatment state, surgery options, active procedure behavior, and admission/carry decisions out of Common/Pawns. Reason: those are page-specific Medical/Crew projections or command-facing policy, not neutral status facts.
- Decision: Keep DATA-02 as record/snapshot/builder classes only. Reason: the user explicitly forbade generating a super class, and the architecture requires shared boundaries to stay domain-specific.
- Decision: Scope dynamic status construction to Crew and Medical pages only. Reason: V2 rebuilt pawn status projection in page draw paths, not as an all-page status scan in the hub.
- Decision: Scope dynamic status records to page-consumed presence kinds. Reason: admission candidates, carriers, PrisonCell records, and unrelated presence records should not pay dynamic status cost until a page actually consumes those facts.
- Decision: Prefer cached `ShuttleMedicalPatientReadModel` facts for Medical patients. Reason: V2 used source read-model values for most Medical patient vitals, so DATA-02 should not add redundant raw pain/bleed/need scans for those facts.
- Decision: Apply Medical patient source facts after non-medical presence facts in the dynamic status builder. Reason: duplicate pawn ids must not let weaker raw/non-medical values overwrite cached Medical patient facts.
- Decision: Keep CACHE-PARITY-01 docs-only. Reason: the task explicitly forbids implementing new caches, profilers, snapshots, projections, runtime behavior, or broad architecture.
- Decision: Treat V3/Common source read cache parity as preserved. Reason: the common cache has the same control/cargo/weapon/worktable/shared-message dirty/tick/Repaint gates that stable V2 owned directly.
- Decision: Treat ExternalModules as the main non-Cargo parity gap. Reason: stable V2 had a keyed page cache and current V3 has only badge/full builder separation without an equivalent page cache.
- Decision: Recommend `PERF-02` next. Reason: the remaining gaps span ExternalModules, shared message row conversion, Cargo residual draw allocation, and missing V3 UI profiler scopes, so measurement should come before another cache.
- Decision: Gate V3 UI sampling on `EnableUIProfiler`, not on summary logging. Reason: the profiler setting should be the global sampling gate, while summary/detail settings control output.
- Decision: Keep `DevTimeCostLoggingEnabled` out of PERF-02 summary emission. Reason: it is already the basic diagnostics gate; using it for profiler summaries would make UI profiler logs appear outside the explicit performance summary setting.
- Decision: Call `ShuttleUIProfiler.MaybeLog()` from `ShuttleUIReadModelHub.FillContext`. Reason: this avoids a scheduler and logs only while the V3 UI is active.
- Decision: Use enum-keyed aggregate arrays instead of per-frame sample lists. Reason: disabled and enabled overhead should stay small, and detailed storage is not needed for the current summary goal.
- Decision: Add only coarse scopes. Reason: the next cache decision needs high-level cost signals without noisy helper-level instrumentation or layout refactors.
- Decision: Do not claim SMOKE-01 manual pass/fail results from static validation. Reason: the requested page opens, transfers, dialogs, and profiler log samples require an in-game RimWorld UI session that was not available in this shell environment.
- Decision: Stage untracked build-required Common/V3 C# files during SMOKE-01 cleanup. Reason: the task explicitly required not leaving build-required C# files untracked before smoke/build reporting.
- Decision: Put PERF-03 ExternalModules full/badge caching in a small Common read-model cache. Reason: source list reuse belongs beside the existing Common cache policy, while V3 page projection and provider panels stay page-owned.
- Decision: Include selected module/runtime in the full-list key even though the read port list itself is not selection-specific. Reason: stable V2's page cache was selection-sensitive, and this preserves parity without changing visible behavior.
- Decision: Leave provider panel context uncached in PERF-03. Reason: provider panel context is selected runtime state for third-party UI and should remain direct unless a dedicated provider-panel cache PR designs that boundary.
- Decision: Preserve last-good ExternalModules caches on refresh exceptions. Reason: a transient provider/read-port failure should not blank the ExternalModules page or Main badge list when valid cached data exists.
- Decision: Leave dirty/key/tick unchanged when an ExternalModules refresh fails. Reason: the cache should retry on a later eligible refresh instead of treating a failed refresh as current.
- Decision: Do not add an ExternalModules page projection cache in PERF-03A. Reason: this closeout only fixes source read-model cache semantics and documentation boundaries.
- Decision: Put DATA-03 in a V3 Shell row cache rather than Common read models. Reason: `V3SharedMessageRow` is a V3 UI type, while Common already owns the source `ShuttleSystemMessageModel` cache.
- Decision: Use a stable source-message fingerprint instead of list reference identity. Reason: the Common source cache can return the same list while message fields mutate across refreshes, and callers should not depend on object identity.
- Decision: Exclude `FirstSeenTick`, `LastSeenTick`, and `SeenCount` from the DATA-03 key. Reason: current V3 shared rows do not display those fields or use them for behavior; source list order and visible row fields are already fingerprinted.
- Decision: Do not cache current issue, launch checklist, developer diagnostic, or Main issue panel rows in DATA-03. Reason: this PR is scoped to the Hub shared/system message row conversion gap only.
- Decision: Put DATA-04 caches beside the existing Common/Pawns builders. Reason: the cached values are neutral `ShuttlePawnPresenceSnapshot` and `ShuttlePawnDynamicStatusSnapshot` instances, not V3 page rows.
- Decision: Keep dynamic status page-scoped by included presence kinds. Reason: DATA-04 should cache the existing Crew/Medical snapshot path, not introduce an all-page pawn status scan.
- Decision: Include current game tick in the dynamic status cache key. Reason: live Pawn needs/health can change between ticks; same-tick reuse is useful, but stale cross-tick dynamic status is not acceptable.
- Decision: Preserve last-good pawn snapshots on cache refresh failure. Reason: transient source/model exceptions should not blank Crew/Medical pawn facts when a valid snapshot already exists.
- Decision: Keep SMOKE-01B docs-only. Reason: all requested profiler sections and labels are already present, and the task is readiness/checklist closeout rather than actual in-game smoke.
- Decision: Do not tighten DATA-04 cache keys in SMOKE-01B. Reason: key tuning should be based on profiler samples, and this PR must not rewrite DATA-04 behavior.
- Decision: Treat SMOKE-01C as a partial visual sanity observation, not a smoke pass. Reason: many pages/functions/migration gaps and all profiler samples remain unverified.
- Decision: Split page input assembly into one provider per page. Reason: this moves page input contracts out of the Hub while preserving page ownership and avoiding a generic page projection manager.
- Decision: Keep `ShuttlePageInputProviderSet` as a small composition helper, not a service locator. Reason: it only invokes fixed providers and does not resolve services, read ports, commands, caches, or runtime state.
- Decision: Keep FOUNDATION-02 docs-only. Reason: static review did not find a required common chrome/layout code cleanup, and the task is a contract freeze rather than a visual migration.
- Decision: Freeze shared helper usage before per-page style migration. Reason: later page work should reuse existing shared style/layout primitives instead of creating page-specific visual systems.
- Decision: Keep FOUNDATION-03 docs-only. Reason: the task is a playbook/guardrail and explicitly forbids starting any concrete page style migration.
- Decision: Cross-reference the existing style migration plan instead of duplicating the full guardrail there. Reason: one source of truth avoids drift between old STYLE handoff notes and the current FOUNDATION-02/FOUNDATION-03 constraints.

## Outcome / Handoff

- Current state: Audit written; DATA-FIX-01 source refresh fix completed; PERF-01A Cargo page-local projection and visible stack cache completed; CACHE-PARITY-01 V2/V3 cache parity audit completed.
- Source read summary: V3 source acquisition is unified through common read ports, cache reader, refresh policy, and read-model hub.
- Page projection summary: V3 page projections are mostly page-local. Cargo now has a page-local projection cache and visible stack cache; other pages are not generally revision-keyed.
- Pawn duplication summary: Crew and Medical duplicate pawn classification, needs/vitals, health/hediff issue, identity, and status derivation; PrisonCell mostly consumes upstream cached prisoner/candidate facts; Cargo indirectly carries pawn presence through cargo snapshot but excludes pawn stacks from cargo item display.
- Cost summary: V3 source read cost is roughly equivalent to V2; PERF-01A reduces unchanged Cargo page projection/list rebuild cost; Crew/Medical are likely roughly equivalent to or more expensive than V2.
- Settings summary: Players can reduce source refresh and some visual effect draw cost, but not most V3 page projection build cost or heavy Cargo list construction cost.
- Remaining risk: manual Cargo smoke is still needed; per-bay visible-stack filtering remains a smaller draw-time allocation.
- PERF-01 closeout: no V3 Cargo projection cache implementation was found before PERF-01A; PERF-01A now adds the Cargo page-local projection cache and visible stack cache.
- DATA-FIX-01 closeout: Cargo page source snapshots now use the existing heavy-aware snapshot refresh path.
- PERF-01A closeout: Cargo page projection and visible stack caching are implemented without V2 dependencies, global managers, all-page caches, source-cache changes, backend changes, command changes, holder/launch transfer changes, gameplay changes, or save/load changes.
- PERF-01B closeout: Cargo cache correctness review found and fixed the public special-filter key gap; no other cache correctness bug was found in static review.
- DATA-01 closeout: neutral pawn presence snapshot is built from existing source read models, exposed through V3 draw context, and consumed by Crew and Medical for safe identity/source/basic-classification facts only.
- DATA-01B closeout: correctness review found complete requested presence coverage, unchanged Crew priority, Medical identity-only consumption, neutral Common/Pawns ownership, and no dynamic-status leak; no source code changes were needed.
- DATA-02 closeout: neutral pawn dynamic status snapshot is built from presence records, exposed through V3 draw context, and consumed by Crew/Medical for low-level status/vital/need facts without moving page projection, treatment, surgery, admission, action, holder, cargo, launch, or save/load behavior into Common.
- DATA-02A closeout: dynamic status is now page-scoped, presence-kind-scoped, and source-first for cached Medical patient facts after V2 parity review; no rollback was required.
- DATA-02B closeout: correctness review found the shared dynamic status boundary safe after one source-priority merge fix; Crew/Medical remain page-owned, dynamic status remains Crew/Medical page-scoped, and cached Medical patient facts cannot be overwritten by weaker raw/non-medical duplicate records.
- CACHE-PARITY-01 closeout: V3/Common preserves V2 source-cache throttling; Cargo projection parity is mostly closed; Defense/Processing source parity is preserved; Crew/Medical dynamic status remains contained; ExternalModules page caching, shared message row caching, and V3 UI profiler scopes remain the main parity gaps.
- PERF-02 closeout: V3 UI profiler scope wiring is implemented with small Common diagnostics files, coarse hub/source/page scopes, Cargo cache hit/miss counters, throttled summary/detail logging, and no data-flow ownership changes.
- SMOKE-01 closeout: tracking cleanup and validation are complete; required Cargo cache/key files, PERF-02 diagnostics files, and the audit plan are tracked; no untracked `.cs` files remain under `Source/UI/Common` or `Source/UI/V3`; in-game smoke and profiler sample collection were not run.
- PERF-03 closeout: ExternalModules full and badge source models now have Common-side registry/control/selection keyed caches, dirty through existing V3 invalidation, and refresh through the existing heavy Repaint/interval policy.
- PERF-03A closeout: ExternalModules cache refresh failures now preserve last-good full/badge caches when available, documentation now distinguishes source read-model parity from old page projection cache parity, and provider panel context remains a documented direct/uncached path.
- DATA-03 closeout: Hub shared/system message row conversion now uses a small V3 row cache keyed by stable source message fields and dirty through the existing Hub invalidation path.
- DATA-04 closeout: Hub pawn presence and dynamic status snapshot construction now uses small Common/Pawns caches with broad stable fingerprints, same-tick dynamic status reuse, last-good fallback on refresh failure, and dirty through the existing Hub invalidation path.
- SMOKE-01B closeout: profiler readiness and manual smoke checklist are documented; actual RimWorld smoke and profiler sample collection remain not run / deferred.
- SMOKE-01C closeout: a partial in-game visual sanity observation found no obvious visible V3 UI breakage in observed paths, but it does not count as full manual smoke or profiler validation.
- FOUNDATION-01 closeout: Hub now prepares shared read models and delegates page input assignment through `ShuttlePageInputProviderSet`; each provider only fills its page's `context.XInputs`.
- FOUNDATION-02 closeout: V3 chrome/layout/style/boundary contracts are documented for future page migrations; no `.cs` files, UI behavior, player-visible text, runtime, cache keys, or page model builders changed.
- FOUNDATION-03 closeout: future page style migration principles, allowed changes, forbidden changes, required checklist, migration order, per-page intent notes, and reusable `STYLE-<PAGE>-01` prompt template are documented; no page style migration was started.
- Next recommended step: `SMOKE-01-CONTINUE: V3 Manual Smoke And Profiler Sample Collection`; include ExternalModules/Main badge cache behavior, SharedMessageRowConversion cache miss behavior, and PawnPresence/PawnDynamicStatus cache miss behavior in the manual profiler sample pass.
- Verification: `git diff --check` passed with only LF-to-CRLF warnings from pre-existing dirty files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; source super-class grep had no matches; static Cargo cache wiring verification passed; manual in-game Cargo smoke was not run.
- PERF-01B verification: `git diff --check` passed with only LF-to-CRLF warnings from pre-existing dirty files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; source super-class grep had no matches; touched-file trailing-whitespace grep had no matches; manual in-game Cargo smoke was not run.
- CACHE-PARITY-01 verification: `git diff --check` passed with only LF-to-CRLF warnings on pre-existing dirty tracked files; forbidden V2 dependency grep had no matches; no-super/all-page source grep had no matches; direct trailing-whitespace grep on this untracked audit document had no matches; release build was not run because no C# or project files changed in CACHE-PARITY-01.
- PERF-02 verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with only LF-to-CRLF warnings on existing dirty tracked files; `git diff --cached --check` passed; forbidden V2 dependency grep had no matches; no-super/all-page source grep had no matches; profiler-disabled static check found log string construction behind profiler/log gates; manual in-game smoke was not run.
- SMOKE-01 verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with only LF-to-CRLF warnings on existing dirty tracked files; `git diff --cached --check` passed; forbidden V2 dependency grep had no matches; no-super-class grep had no matches; manual in-game smoke/profiler sampling was not run.
- PERF-03 verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; no-super/all-page source grep had no matches; touched-file trailing-whitespace grep had no matches; `.csproj` includes were confirmed; manual in-game smoke was not run.
- PERF-03A verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; no-super/all-page source grep had no matches; touched-file trailing-whitespace grep had no matches; ExternalModules profiler/direct-call grep found no duplicate Hub scope or direct Hub read-port build calls; manual in-game smoke was not run.
- DATA-03 verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; no-super/all-page source grep had no matches; touched-file trailing-whitespace grep had no matches; shared row cache wiring grep confirmed `SharedMessageRowConversion` is cache-owned and Hub no longer has `ConvertSharedMessages`; manual in-game smoke was not run.
- DATA-04 verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; `.csproj` includes were confirmed; manual in-game smoke was not run / deferred.
- SMOKE-01B verification: build not run because this is docs-only; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; manual RimWorld smoke was not run / deferred.
- SMOKE-01C verification: build not run because this is docs-only; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; full manual smoke and profiler sample collection remain open.
- FOUNDATION-01 verification: Release build passed with 0 warnings and 0 errors; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; Hub direct page-input construction grep had no matches; manual smoke was not run / deferred.
- FOUNDATION-02 verification: build not run because this is docs-only; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; Hub direct page-input construction grep had no matches; manual smoke was not run / deferred.
- FOUNDATION-03 verification: build not run because this is docs-only; `git diff --check` passed with LF-to-CRLF warnings only; forbidden V2/LegacyBridge grep had no matches; Hub direct page-input construction grep had no matches; manual smoke was not run / deferred.

## STYLE-MAIN-01: Main Page Style Migration Closeout

STYLE-MAIN-01 migrates only the V3 Main page draw/layout/style surface onto the FOUNDATION-02/FOUNDATION-03 shared chrome and layout contract. It does not migrate Main functionality and does not change page input assembly, page model semantics, read-model cache keys, command/action behavior, runtime systems, save/load, cargo backend, holder transfer, launch transfer, localization keys, or non-Main pages.

### STYLE-MAIN-01 Changed Files

- `Source/UI/V3/Pages/Main/V3MainPage.cs`: Main now uses `ShuttlePageFrameLayout.HeaderBody` for header/body layering instead of duplicating equivalent rect math locally.
- `Source/UI/V3/Pages/Main/V3MainModuleAreaPanel.cs`: Main body layout constants are named at the layout-owner level, and bottom message layout uses `ShuttlePageBottomMessageLayout` rect helpers.
- `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs`: Main panel facade now delegates panel chrome, empty-message chrome, action buttons, and status badges to shared Common visual helpers.
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: records the STYLE-MAIN-01 migration handoff and watchpoints.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: records this closeout.

### STYLE-MAIN-01 FOUNDATION-02/03 Contract Applied

- Used `ShuttlePageFrameLayout` for page header/content layering.
- Used `ShuttlePageBottomMessageLayout` for shared bottom message-area boundaries.
- Used `ShuttleUIPanelChrome` for Main panel title and empty-message chrome.
- Used `ShuttleUIActionButtonDrawer` for Main local button chrome while preserving existing callbacks.
- Used `ShuttleUIStatusBadgeDrawer` for Main status badge/chip visuals.
- Kept the existing `ShuttleControlHeaderDrawer` + `V3MainHeaderSpecBuilder` integrated Main header path.

### STYLE-MAIN-01 Preserved Boundaries

- No `V3MainPageInputs`, `V3MainPageInputProvider`, read-model hub, source cache, page model builder semantics, command/action implementation, runtime/save-load/cargo/holder/launch transfer behavior, localization key, or cache key changed.
- No Cargo, Crew, Medical, ExternalModules, Defense, Processing, PrisonCell, or Settings page changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback, compatibility bridge, V2 router, V2 page state, or V2 modal path was introduced.
- No style mega-manager, all-page renderer, or page model conversion hub was added.

### STYLE-MAIN-01 Remaining Watchpoints

- Segment/module cards still retain page-local geometry and action-rail constants for screenshot-driven tuning.
- Main install/selection dialogs still retain page-local card layout constants; dialog polish is a later focused pass.
- Pixel-perfect Main visual parity still needs in-game screenshot validation against the original UI reference.
- Manual RimWorld smoke was not run / deferred.

### STYLE-MAIN-01 Verification

- Release build: run in this PR; passed with 0 warnings and 0 errors.
- `git diff --check`: run in this PR; passed with existing LF-to-CRLF warnings only.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: run in this PR; no forbidden V2/LegacyBridge dependency hits.
- Hub direct page-input construction grep: run in this PR; no direct construction hits in `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`.
- Extra `new V3.*PageInputs` grep over Main/Shell: run in this PR; no forbidden Main page direct construction introduced.
- User-visible Chinese hardcode grep over `Source/UI/V3/Pages/Main`: run in this PR; no hits.
- Manual RimWorld smoke/profiler: not run / deferred.

### STYLE-MAIN-01 Outcome

- Main page style migration is complete at the shared-contract level.
- Remaining Main visual work is screenshot-driven tuning only, especially segment/module card density, action rail details, and Main install/selection dialogs.
- Next recommended page migration: `STYLE-CARGO-01: Cargo Page Style Migration`.
- DATA-01 verification: `git diff --check` passed with only LF-to-CRLF warnings from pre-existing dirty files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; no-super-class grep had no matches; Common/Pawns dynamic-status grep had no matches; touched-file trailing-whitespace grep had no matches; manual in-game smoke was not run.
- DATA-01B verification: `git diff --check` passed with only LF-to-CRLF warnings from pre-existing dirty files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; no-super-class grep had no matches; Common/Pawns dynamic-status leak grep had no matches; audit trailing-whitespace grep had no matches; manual in-game smoke was not run.
- DATA-02 verification: `git diff --check` passed with only LF-to-CRLF warnings from pre-existing dirty files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; no-super-class grep had no matches; dynamic-status Medical-boundary grep had no matches; manual in-game smoke was not run.
- DATA-02A verification: `git diff --check` passed with only LF-to-CRLF warnings from pre-existing dirty files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; no-super-class grep had no matches; dynamic-status boundary grep had no matches; manual in-game smoke was not run.
- DATA-02B verification: `git diff --check` passed with only LF-to-CRLF warnings from existing dirty tracked files; Release build passed with 0 warnings and 0 errors; forbidden dependency grep had no matches; no-super-class grep had no matches; dynamic-status boundary grep had no matches; folder-wide Common/Pawns boundary grep only matched DATA-01 active-doctor presence fields; consumer mutation grep had no matches; manual in-game Crew/Medical smoke was not run.

## ISSUE-01: V2 Issue System Parity And V3 Integration Audit

ISSUE-01 is a docs/static audit only. It reviews the mature V2 issue system from the historical reference path `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI` and compares it to the current V3/Common message-panel path. It does not migrate code, change UI behavior, change issue rules, change actions, or touch read-model/cache/input/runtime behavior.

### ISSUE-01 V2 Issue Inventory

V2 has a rich issue system centered on `ShuttleIssueRowModel`:

- `ShuttleIssueRowModel`: stable issue row data with `StableId`, `Severity`, `Category`, `Title`, `Detail`, `Evidence`, `ActionKind`, `ActionLabel`, `NavigationTarget`, and `SortPriority`.
- `ShuttleIssueEvidenceLine`: label/value detail evidence row.
- `ShuttleIssueEnums`: V2 severity, category, action kind, and navigation target enums.
- `ShuttleIssueNavigationTarget`: focus payload for cargo bays, segment slots, module slots, external runtime targets, and empty/no-target cases.
- `ShuttleIssueSortComparer`: deterministic sort by severity priority, sort priority, category, and stable id.
- `ShuttleIssuePlayerTextHelper`: player-facing detail/evidence text and slot/module reference display helpers.
- `ShuttleCurrentIssuesBuilder`: player-facing current issue builder. It builds issue rows from control issues plus assembly construction/materials, disabled required modules, power, cargo capacity, refrigeration, defense, medical, and prison-cell state. It sorts rows and dedupes by `StableId`.
- `ShuttleLaunchDiagnosticsBuilder`: launch-specific diagnostics builder. It converts launch checklist, cargo planned mass, queued cargo, crew cockpit requirement, launch cooldown, and launch power state into the same rich issue row model.
- `ShuttleIssueActionRouter`: V2 view-state navigation router. It mutates `ShuttleControlV2ViewState` only and never executes commands.
- `ShuttleCurrentIssuesPanelDrawer`, `ShuttleLaunchDiagnosticsPanelDrawer`, `ShuttleDeveloperInfoPanelDrawer`, `ShuttleIssueRowDrawer`, `ShuttleIssueDetailDrawer`, and `ShuttleControlV2MessagePanelDrawer`: V2-specific drawing, compact/expanded bottom-info tab chrome, selected issue state, and developer diagnostics UI.

### ISSUE-01 Current V3 State

Current V3 has useful pieces, but not V2 issue parity:

- `V3SharedMessageRow` carries only `Severity`, `Category`, `Message`, `Tooltip`, and `IsNormal`.
- `V3SharedMessageRowsBuilder` builds current rows from `controlModel.Issues`, `controlModel.SystemMessages`, and Hub-cached `SharedMessageRows`; launch rows are built directly from `controlModel.LaunchChecklist`; developer rows are built from system messages and `DeveloperDiagnostics`.
- `V3SharedMessagePanel` owns tab drawing for current issues, launch diagnostics, and developer diagnostics, but it receives lightweight rows instead of rich issue read models.
- `V3MainIssuePanel` directly reads `controlModel.Issues`, `controlModel.SystemMessages`, and up to four blocking `LaunchChecklist` rows, then converts them into `ShuttleIssueRowSpec`.
- `ShuttleIssueChromeDrawer`, `ShuttleIssuePanelSpec`, and `ShuttleIssueRowSpec` are Common visual chrome only. `ShuttleIssueRowSpec` currently has severity, badge label, message, and tooltip; it does not carry issue identity, detail, evidence, action, or navigation.
- `ShuttleControlReadModelMessageBuilder`, `ShuttleReadModelIssueMessageFormatter`, and `ShuttleControlSystemMessageCache` build and cache system-message candidates, not rich issue read models.
- `ShuttleUIReadModelHub` currently exposes `SharedMessageRows` through `ShuttlePageReadModels`; it does not build or expose `CurrentIssues` / `LaunchDiagnostics` rich read models.

### ISSUE-01 Parity Decision

Decision: do not optimize issue business rules before parity. The V2 rules are mature and should be ported first into neutral Common read models with behavior preserved as closely as possible.

Known watchpoints to record, not fix in ISSUE-01:

- V2 severity names and current Common chrome severity names differ (`Blocking` vs current `Critical`, plus current `Ready`/`Pending`). ISSUE-02 should define a deliberate neutral mapping rather than silently collapsing severity semantics.
- V2 builders depend on V2-era display helpers such as `ShuttleControlDisplayNameResolver` and `ShuttleControlV2` message helpers. The port should use current Common display-text utilities from FOUNDATION-04 instead of reintroducing V2 names.
- V2 launch diagnostics intentionally skipped some defense runtime status despite accepting `weaponBayModel`; keep that parity behavior first and document any later diagnostic expansion separately.

### ISSUE-01 Migration Boundary

Should migrate to Common, with neutral names and no V2 namespace:

- issue row read model;
- evidence line;
- issue severity/category/action/navigation enums or equivalent neutral value types;
- navigation target payload;
- sort/dedupe comparer;
- current issues builder;
- launch diagnostics builder;
- player text/detail/evidence helper.

Should not migrate:

- V2 drawers and detail drawer as-is;
- `ShuttleControlV2MessagePanelDrawer`;
- V2 bottom-info tab state and selected-row state;
- `ShuttleIssueActionRouter` as-is, because it mutates `ShuttleControlV2ViewState`;
- V2 visual chrome constants/classes.

### ISSUE-01 V3 Integration Plan

Proposed V3 integration path:

1. Common issue builders generate neutral `CurrentIssues` and `LaunchDiagnostics` read models from existing `ShuttleControlReadModel`, `ShuttleCargoSnapshot`, and `ShuttleWeaponBayReadModel` inputs.
2. Hub or Common read-model cache owns issue read-model creation/caching. The Hub remains a source/context filler, not an all-page issue manager.
3. `ShuttlePageReadModels` exposes `CurrentIssues` and `LaunchDiagnostics` lists alongside existing `SharedMessageRows`.
4. `V3SharedMessagePanel` and `V3MainIssuePanel` adapt those issue read models to current V3/Common chrome rows.
5. A V3 navigation/action handler replaces the V2 action router. It should switch V3 pages and set V3-native focus/deep-focus state only; it must not execute launch/cargo/runtime commands.
6. Developer diagnostics can remain a separate V3 row path initially, but should continue to coexist with the issue tabs.

### ISSUE-01 Current V3 Gaps

- No issue `StableId` in V3 shared rows.
- No issue `Detail`.
- No evidence lines.
- No `ActionKind` / `ActionLabel`.
- No `NavigationTarget`.
- No V2 issue sort parity.
- Current issues and launch diagnostics are built separately and simplistically.
- `V3MainIssuePanel` directly reads `controlModel.SystemMessages` and `LaunchChecklist` rather than a shared issue read model.
- `V3SharedMessageRowsBuilder` still builds current/launch/developer presentation rows during draw-time panel construction.
- Current Common issue chrome is row display only, not an issue read-model contract.

### ISSUE-01 Follow-up PR Sequence

- `ISSUE-02: Common Issue ReadModel Port`
  - Port neutral row model, evidence, enums/value types, navigation target, sort/dedupe, current issues builder, launch diagnostics builder, and player text helper.
- `ISSUE-03: V3 Issue ReadModels in Hub`
  - Build/cache/expose `CurrentIssues` and `LaunchDiagnostics` through Common read-model cache or Hub context without expanding Hub into an issue mega-manager.
- `ISSUE-04: V3 SharedMessagePanel Issue Adapter`
  - Adapt rich issue read models into V3 shared panel rows and Main issue panel specs while preserving current V3 visual ownership.
- `ISSUE-05: V3 Issue Navigation Handler / Deep Focus`
  - Implement V3-native issue navigation and focus handling. Do not restore V2 view state, V2 router, or V2 fallback.

### ISSUE-01 Preserved Boundaries

- No `.cs` files changed.
- No UI behavior changed.
- No issue business rules changed.
- No command/action behavior changed.
- No data/cache/input provider behavior changed.
- No runtime, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.
- No `UI.V2`, `LegacyBridge`, `ShuttleControlV2*`, `Dialog_*V2`, fallback, compatibility bridge, adapter, or V2 router was introduced.

### ISSUE-01 Verification

- `git diff --check`: run in this PR; passed with LF-to-CRLF warnings only, matching the existing dirty worktree normalization noise.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: run in this PR; no forbidden V2/LegacyBridge dependency hits.
- Hub direct page-input construction grep: run in this PR; no direct construction hits in `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`.
- Release build: not run because ISSUE-01 is docs/static audit only and no `.cs` files were intentionally changed.
- Manual RimWorld smoke/profiler: not run / deferred.

### ISSUE-01 Outcome

- V2 issue system parity should be pursued as a Common read-model port before further V3 issue-panel behavior work.
- Next recommended step: `ISSUE-02: Common Issue ReadModel Port`.

## FOUNDATION-04: V3 Display Text Utility Parity

FOUNDATION-04 backfills the display-text utility layer needed before continuing page-by-page style migration. The old V2 UI had centralized display-name fallback and fitted-label behavior; V3 now has an explicit Common-owned equivalent so future STYLE PRs do not create page-local `FitLabelText`, hand-written `Substring`, or direct `Truncate(width)` code while tuning layout.

### FOUNDATION-04 Changed Files

- `Source/UI/Common/ShuttleAssemblyDisplayTextResolver.cs`: new Common-owned resolver for display text and fallback labels.
- `Source/UI/Common/ShuttleUILayout.cs`: adds/centralizes safe-label, fitted single-line label, tooltip-aware fit, and fallback helpers.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new Common resolver.
- V3 page text facades: Main, Cargo, Crew, Medical, Defense, Processing, PrisonCell, and ExternalModules now delegate safe-label and fitted-label behavior to Common.
- V3 Main display-name callers: install candidate text, selected module panel, segment card tooltip, and module card tooltip now use the Common resolver for module/segment names and descriptions.
- V3 shared/dialog call sites: Cargo load/transfer style helpers, cargo bay dialogs, cargo row drawer, queued message row drawer, Medical admission/surgery dialogs, Crew habitat joy dialog, and Processing production policy dialog now route obvious fitted-label fallbacks through Common.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md` and `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: record FOUNDATION-04 and follow-up guardrails.

### FOUNDATION-04 Resolver Responsibility

- `ShuttleAssemblyDisplayTextResolver` resolves segment/module display names, descriptions, slot labels, status text, def labels/descriptions, module-def translation-key fallback, and safe empty-label fallback.
- It is intentionally display-text only. It does not read runtime state, route commands, inspect cargo holders, mutate assembly/runtime/save data, or own page model conversion.
- The resolver is Common-owned and neutral. It does not reference `UI.V2`, V2 dialogs, V2 page state, LegacyBridge, fallback routers, or page-specific action services.

### FOUNDATION-04 Text Fitting Responsibility

- `ShuttleUILayout.FitSingleLineLabelText` is the preferred single-line fitted text entry for page and dialog code.
- `ShuttleUILayout.DrawSafeSingleLineLabel` and `FitSingleLineTextWithTooltip` provide V2-parity safe draw/tooltip behavior without duplicating truncation code.
- `ShuttleUILayout.ResolveSafeDisplayText` is the shared fallback for empty labels, currently `-`.
- Future STYLE PRs must not add new page-local truncation loops, new direct `Truncate(width)` UI label paths, or ad hoc `Substring` label fitting. Existing page-local wrapper names may remain only as thin compatibility facades while a page is being migrated.

### FOUNDATION-04 Preserved Boundaries

- No page visual style migration was intentionally started by FOUNDATION-04.
- No colors, icon paths, button chrome, shell routing, action behavior, page input provider behavior, page model semantics, cache keys, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or localization key semantics changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback, compatibility bridge, adapter, or all-page/mega display manager was introduced.

### FOUNDATION-04 Watchpoints

- Several existing page text facades still expose `FitLabelText(...)` as thin wrappers around `ShuttleUILayout`; remove or rename them opportunistically during each page's own STYLE PR.
- `ShuttleV3DialogLayout` still has its own dialog-local fitted text helpers. It predates FOUNDATION-04 and should be reviewed separately before broad dialog polish.
- Remaining `Substring` hits are mostly central fitting/fallback-icon/internal-token parsing paths, not page-local label truncation loops.
- Existing Chinese/English `T(...)` and `Existing(...)` helper strings remain in Processing and Medical/Crew builders/dialogs. They are pre-existing localization debt and were not expanded in this PR.

### FOUNDATION-04 Verification

- Release build: run in this PR; passed with 0 warnings and 0 errors.
- `git diff --check`: run in this PR; passed with LF-to-CRLF warnings only, matching the existing dirty worktree normalization noise.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: run in this PR; no forbidden V2/LegacyBridge dependency hits.
- Hub direct page-input construction grep: run in this PR; no direct construction hits in `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`.
- Local truncation grep: run in this PR; remaining hits are classified above as Common helpers, thin wrappers, dialog layout helper debt, parser code, numeric input, or fallback glyph paths.
- User-visible Chinese hardcode grep: run in this PR; existing Processing/Medical/Crew `T(...)` and `Existing(...)` helper strings remain as documented watchpoints.
- Manual RimWorld smoke/profiler: not run / deferred.

### FOUNDATION-04 Outcome

- Display-name and fitted-label parity is available in Common for subsequent STYLE PRs.
- Next recommended step: continue page-by-page style migration with `STYLE-CARGO-01` or, if Main still needs screenshot tuning, a focused Main visual tune that uses these display text helpers.

## ISSUE-02: Common Issue ReadModel Port

ISSUE-02 ports only the neutral Common issue read-model layer from the mature V2 issue system. It does not connect the new issue read models to `ShuttleUIReadModelHub`, `ShuttlePageReadModels`, `V3SharedMessagePanel`, `V3MainIssuePanel`, or any V3 page draw path.

### ISSUE-02 Changed Files

- `Source/UI/Common/Issues/ShuttleIssueReadModel.cs`: neutral rich issue row read model with `StableId`, `Severity`, `Category`, `Title`, `Detail`, `Evidence`, `ActionKind`, `ActionLabel`, `NavigationTarget`, and `SortPriority`.
- `Source/UI/Common/Issues/ShuttleIssueEvidenceLine.cs`: neutral label/value evidence row.
- `Source/UI/Common/Issues/ShuttleIssueEnums.cs`: neutral issue severity/category/action/navigation enums, preserving V2 `Blocking` semantics without collapsing them into chrome `Critical`.
- `Source/UI/Common/Issues/ShuttleIssueNavigationTarget.cs`: neutral issue navigation payload for cargo bays, segment slots, module slots, module instances, external runtime systems, and empty/no-target cases.
- `Source/UI/Common/Issues/ShuttleIssueSortComparer.cs`: deterministic V2-parity sort by severity priority, sort priority, category, and stable id.
- `Source/UI/Common/Issues/ShuttleIssuePlayerTextHelper.cs`: retained only as a small existing entry point; implementation is split out so it does not become a text mega-helper.
- `Source/UI/Common/Issues/ShuttleIssueDetailTextBuilder.cs`: issue detail text only.
- `Source/UI/Common/Issues/ShuttleIssueEvidenceBuilder.cs`: issue evidence lines only.
- `Source/UI/Common/Issues/ShuttleIssueSlotReferenceResolver.cs`: segment/module slot reference parsing and display-name resolution only.
- `Source/UI/Common/Issues/ShuttleIssueReadModelFactory.cs`: simple issue construction only.
- `Source/UI/Common/Issues/ShuttleIssueReadModelSet.cs`: stable-id dedupe helpers only.
- `Source/UI/Common/Issues/ShuttleIssueClassifier.cs`: severity/category and issue-text classification only.
- `Source/UI/Common/Issues/ShuttleIssueActionResolver.cs`: action kind and action label resolution only.
- `Source/UI/Common/Issues/ShuttleIssueNavigationTargetFactory.cs`: navigation target creation only.
- `Source/UI/Common/Issues/ShuttleCurrentIssuesReadModelBuilder.cs`: thin Common current-issues orchestrator ported from V2 ordering.
- `Source/UI/Common/Issues/ShuttleCurrentSourceIssuesBuilder.cs`, `ShuttleCurrentAssemblyIssuesBuilder.cs`, `ShuttleCurrentPowerIssuesBuilder.cs`, `ShuttleCurrentCargoIssuesBuilder.cs`, `ShuttleCurrentDefenseIssuesBuilder.cs`, `ShuttleCurrentMedicalIssuesBuilder.cs`, and `ShuttleCurrentPrisonIssuesBuilder.cs`: current issue sub-builders split by source domain.
- `Source/UI/Common/Issues/ShuttleLaunchDiagnosticsReadModelBuilder.cs`: thin Common launch-diagnostics orchestrator ported from V2 ordering.
- `Source/UI/Common/Issues/ShuttleLaunchChecklistDiagnosticsBuilder.cs`, `ShuttleLaunchCargoDiagnosticsBuilder.cs`, `ShuttleLaunchPowerDiagnosticsBuilder.cs`, `ShuttleLaunchCrewDiagnosticsBuilder.cs`, and `ShuttleLaunchCooldownDiagnosticsBuilder.cs`: launch diagnostic sub-builders split by source domain.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for the new Common issue files.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md` and `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`: record ISSUE-02 status and keep issue integration out of STYLE work.

### ISSUE-02 Migrated V2 Pieces

- Migrated: issue row model, evidence line, enums/value types, navigation target, sort/dedupe, player text helper, current issues builder, and launch diagnostics builder.
- Not migrated: V2 issue drawers, V2 message panel drawer, developer panel drawer, `ShuttleIssueActionRouter`, V2 view state, V2 modal/page switching, V2 fallback routing, and any `UI.V2` namespace dependency.

### ISSUE-02 Parity Notes

- Current issue rules remain parity-first: source control issues, assembly construction/material waits, disabled required modules, power, cargo capacity, refrigerated cargo risk, defense power/shield/weapon-control state, medical patient/module/medicine state, and prison-cell prisoner care state follow the V2 builder semantics.
- Launch diagnostics remain parity-first: launch checklist items, planned cargo over-capacity, queued cargo, cockpit colonist requirement, launch cooldown, and launch power state follow the V2 builder semantics.
- Stable ids, severity/category/sort priority, evidence shape, action kind, action label, and navigation target shape were ported as read-model data only.
- V2 accepted `weaponBayModel` in launch diagnostics but did not use defense runtime status there; ISSUE-02 preserves that behavior and records any expansion as future work.
- Anti-mega-class split: current issue and launch diagnostic top-level builders now only orchestrate sub-builders and sort results; shared issue support is split into small factory/dedupe/classifier/action/navigation/detail/evidence/reference classes.

### ISSUE-02 Display Text Integration

- `ShuttleIssuePlayerTextHelper` uses `ShuttleAssemblyDisplayTextResolver` for safe fallback labels and module/segment slot display names.
- Cargo/power mass evidence uses existing `ShuttleUIMetricFormatter`; no V2 metric formatter was restored.
- Model issue title formatting uses existing Common `ShuttleReadModelIssueMessageFormatter`; no V2 `ShuttleMessageFormattingHelper` dependency was reintroduced.
- No new page-local `FitLabelText(...)`, direct UI `Truncate(width)`, or label-fitting `Substring` path was added. The new `Substring` calls are reference-parser logic for module slot ids and indexed slot fallback, matching the V2 parser role.

### ISSUE-02 Preserved Boundaries

- No V3 panel, Hub, shell read-model exposure, page draw, page layout, style, icon, command/action, input provider, cache key, runtime, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.
- No `UI.V2`, `LegacyBridge`, `ShuttleControlV2*`, `Dialog_*V2`, fallback, compatibility bridge, adapter, V2 router, or V2 view state was introduced.
- ISSUE-02 intentionally does not claim any issue UI behavior change because the new Common issue read models are not wired into V3 UI yet.

### ISSUE-02 Watchpoints

- `ISSUE-03` should decide whether Common read-model cache or Hub context owns construction/caching of `CurrentIssues` and `LaunchDiagnostics`; avoid making Hub an all-page issue manager.
- `ISSUE-04` should adapt rich issue read models into `V3SharedMessagePanel` and `V3MainIssuePanel` row specs without moving visual ownership into Common issues.
- `ISSUE-05` should implement V3-native issue navigation/focus handling; do not restore V2 action router or V2 view state.
- Existing lightweight `V3SharedMessageRowsBuilder` and `V3MainIssuePanel` still build rows from `controlModel.Issues`, `SystemMessages`, and `LaunchChecklist` until ISSUE-03/04.
- Do not add new issue rules directly to the top-level current/launch orchestrators. Add them to the appropriate domain sub-builder, or create a new small sub-builder if the source domain is new.

### ISSUE-02 Verification

- Release build: run in this PR after code port; final result to be recorded in the task response.
- `git diff --check`: run in this PR; final result to be recorded in the task response.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: run in this PR; final result to be recorded in the task response.
- Hub direct page-input construction grep: run in this PR; final result to be recorded in the task response.
- Local truncation/parser grep: run in this PR; final result to be recorded in the task response.
- Manual RimWorld smoke/profiler: not run / deferred.

### ISSUE-02 Outcome

- Common rich issue read-model parity is now available for ISSUE-03/04/05.
- Next recommended step: `ISSUE-03: V3 Issue ReadModels in Hub`.

## ISSUE-03: V3 Issue ReadModels in Hub

ISSUE-03 is data plumbing only. It exposes the Common rich issue read models through the V3 read-model context so later panel adapters can consume them, but it does not switch any visible V3 panel to the new issue rows.

### ISSUE-03 Changed Files

- `Source/UI/V3/Shell/ShuttlePageReadModels.cs`: adds `CurrentIssues` and `LaunchDiagnostics` as read-only rich issue lists.
- `Source/UI/V3/Shell/ShuttleUIReadModelHub.cs`: owns the two Common issue builders and fills both lists from the current `ShuttleControlReadModel`, `ShuttleCargoSnapshot`, and `ShuttleWeaponBayReadModel`.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: records the ISSUE-03 data-only boundary, cache decision, and follow-up watchpoints.

### ISSUE-03 Data Behavior

- `CurrentIssues` are built by `ShuttleCurrentIssuesReadModelBuilder`.
- `LaunchDiagnostics` are built by `ShuttleLaunchDiagnosticsReadModelBuilder`.
- Both lists are produced during `ShuttleUIReadModelHub.FillContext`, after the source control, cargo, and weapon read models are selected for the current draw context.
- `ShuttlePageReadModels` now carries the rich issue lists beside existing `SharedMessageRows`.
- `ShuttlePageInputBuildContext` is intentionally unchanged because no page input or panel consumes the rich issue lists in ISSUE-03.

### ISSUE-03 Preserved Boundaries

- No V3 panel consumes `CurrentIssues` or `LaunchDiagnostics` yet.
- `V3SharedMessagePanel`, `V3MainIssuePanel`, and `V3SharedMessageRowsBuilder` still use the existing lightweight rows and direct source fields, so visible UI output is not intentionally changed.
- No issue business rules, sort rules, action routing, navigation/deep focus, page input providers, cache keys, runtime systems, save/load, cargo backend, holder transfer, launch transfer, UI layout, style, colors, icons, or localization changed.
- No `UI.V2`, `LegacyBridge`, `ShuttleControlV2*`, `Dialog_*V2`, fallback, compatibility bridge, adapter, V2 router, or V2 view state was introduced.

### ISSUE-03 Cache Decision

- ISSUE-03 does not add an issue cache. The builders are narrow Common read-model projections and are constructed alongside the existing Hub context fill.
- Cache/profiler decision is deferred until ISSUE-04 or later, after the shared panel and Main issue panel actually consume the rich issue rows and real draw cost can be observed.
- If caching becomes necessary, it should be a small issue-domain cache, not a global issue manager or all-page model.

### ISSUE-03 Watchpoints

- `ISSUE-04` should adapt rich issue read models into `V3SharedMessagePanel` and `V3MainIssuePanel` without moving visual ownership into Common issue builders.
- `ISSUE-05` should add V3-native issue navigation/focus handling without restoring the V2 action router or V2 view state.
- If profiler output shows issue row construction is costly after panel integration, add a small issue read-model cache with stable inputs and invalidation rules.
- Existing lightweight issue rows remain the visible UI path until ISSUE-04.

### ISSUE-03 Verification

- Release build: run in this PR; passed with 0 warnings and 0 errors.
- `git diff --check`: run in this PR; passed with existing LF-to-CRLF warnings only.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: run in this PR; no forbidden V2/LegacyBridge dependency hits.
- Hub direct page-input construction grep: run in this PR; no direct `new V3*PageInputs` hits in `ShuttleUIReadModelHub.cs`.
- Common issue V2-router/view-state grep: run in this PR; no V2 action router, V2 view state, V2 dialog, or `UI.V2` hits.
- Manual RimWorld smoke/profiler: not run / deferred.

### ISSUE-03 Outcome

- V3 read-model context now carries Common rich current issues and launch diagnostics for future panel adapters.
- Next recommended step: `ISSUE-04: V3 SharedMessagePanel Issue Adapter`.

## ISSUE-04: V3 SharedMessagePanel Issue Adapter

ISSUE-04 consumes the rich Common issue read models in the V3 issue/message panels. It adapts issue data into the existing V3 shared-row and Common chrome-row surfaces without restoring V2 drawers, V2 action routing, V2 view state, or V2 fallback.

### ISSUE-04 Changed Files

- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`: new small V3 adapter that converts `ShuttleIssueReadModel` into `V3SharedMessageRow` and `ShuttleIssueRowSpec`.
- `Source/UI/V3/Shared/V3SharedMessageRowsBuilder.cs`: Current Issues and Launch Diagnostics tabs now use `context.ReadModels.CurrentIssues` and `context.ReadModels.LaunchDiagnostics` when available; developer/system diagnostics keep the existing path.
- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`: Main system message panel now receives rich Current Issues rows through the adapter and still appends existing system-message rows.
- `Source/UI/V3/Pages/Main/V3MainPage.cs`: passes `context.ReadModels.CurrentIssues` into the Main issue panel without changing page inputs.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new V3 adapter.
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`: records ISSUE-04 behavior and deferred navigation boundary.

### ISSUE-04 Panel Adapter Behavior

- Shared panel Current Issues tab uses Common rich `CurrentIssues` rows when the Hub supplies them.
- Shared panel Launch Diagnostics tab uses Common rich `LaunchDiagnostics` rows when the Hub supplies them.
- Shared panel Developer Diagnostics tab remains on existing system/developer diagnostic rows.
- Main issue panel consumes rich Current Issues rows and uses the existing `ShuttleIssueChromeDrawer` surface. Existing system-message rows remain appended so runtime/system status messages are not silently dropped.
- Rich issue `Title` is used as the row text; `Detail`, evidence lines, and action label text are folded into the row tooltip through the V3 adapter.
- Existing fallback paths remain only for null rich issue lists, so broken or partial contexts can still draw old lightweight rows.

### ISSUE-04 Deferred Navigation / Action Behavior

- `ActionKind`, `ActionLabel`, and `NavigationTarget` remain read-model data only.
- Action label text may appear in tooltips when present, but no button executes it.
- Row click navigation, page switching, target focus, and deep focus are intentionally deferred to `ISSUE-05`.
- Action target available in data, V3 navigation deferred to ISSUE-05.

### ISSUE-04 Preserved Boundaries

- No issue business rules, Common issue builders, sort semantics, Hub construction rules, input providers, cache keys, command/action behavior, runtime systems, save/load, cargo backend, holder transfer, launch transfer, page style migration, or V3 page routing changed.
- No V2 drawers, `ShuttleIssueActionRouter`, V2 view state, `UI.V2`, `LegacyBridge`, `ShuttleControlV2*`, `Dialog_*V2`, fallback, compatibility bridge, or V2 modal/page path was restored.
- `V3SharedMessagePanel` keeps existing chrome/tab ownership; ISSUE-04 only changes the row data supplied through `V3SharedMessageRowsBuilder`.

### ISSUE-04 Watchpoints

- `ISSUE-05` should implement V3-native issue navigation/focus handling after page style migration, using V3 page identity/state only.
- If rich issue row conversion becomes visible in profiler output, add a small issue-domain cache rather than a global issue manager.
- Main issue panel currently uses single-line row chrome and tooltip detail/evidence. A later style PR may add richer expanded-row chrome, but that is not ISSUE-04 scope.

### ISSUE-04 Verification

- Release build: run in this PR; passed with 0 warnings and 0 errors.
- `git diff --check`: run in this PR; passed with existing LF-to-CRLF warnings only.
- Forbidden dependency grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: run in this PR; no forbidden V2/LegacyBridge dependency hits.
- Common issue V2-router/view-state grep: run in this PR; no V2 action router, V2 view state, V2 dialog, or `UI.V2` hits.
- Hub direct page-input construction grep: run in this PR; no direct `new V3*PageInputs` hits in `ShuttleUIReadModelHub.cs`.
- New/changed V3 issue adapter files: no hardcoded Chinese player-visible strings added; category/severity strings are internal resolver tokens.
- Manual RimWorld smoke/profiler: not run / deferred.

### ISSUE-04 Outcome

- V3 shared issue/message panels now display Common rich Current Issues and Launch Diagnostics data.
- Navigation/deep focus remains intentionally deferred.
- Next recommended step: continue page style migration, then `ISSUE-05: V3 Issue Navigation Handler / Deep Focus`.

## STYLE-MAIN-02: Main Four-Panel Visual Parity Tune

STYLE-MAIN-02 is a focused visual/layout pass for Main page panel interiors only. It tunes Segment Brief, Function Modules, Selected Segment, and Shuttle Overview toward the original Main control page proportions while preserving the current V3 read-model, command, action, input-provider, runtime, save/load, cargo, holder-transfer, launch-transfer, and Shell-routing behavior.

### STYLE-MAIN-02 Changed Files

- `Source/UI/V3/Pages/Main/V3MainSegmentListPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02 Data / Behavior Boundary

- No read-model fields, issue builders, Hub plumbing, page input providers, cache keys, commands/actions, runtime systems, save/load data, cargo backend, holder transfer, launch transfer, gameplay behavior, or localization keys changed.
- Function Modules remains V3-owned live data; it was visually tuned using old module-row proportions rather than restored from the old V2 placeholder panel.
- Existing XML-configured icon lookup remains the texture source. No drawer hardcodes player-visible text or texture paths.

### STYLE-MAIN-02 Verification

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Hub direct page-input construction grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

### STYLE-MAIN-02 Watchpoints

- In-game screenshot comparison is still needed to judge exact icon/card/text density.
- If a Main icon still falls back to a glyph, fix the XML icon def or `V3MainIconKeyResolver` mapping narrowly rather than adding hardcoded texture paths to drawers.
- Further panel-specific visual work should remain page-local and should not create a Main mega renderer.

## STYLE-MAIN-02A: Main V2 Functional Design Parity Correction

STYLE-MAIN-02A follows the user's correction that V3 supplies the architecture, while V2 remains the mature Main-page functional design reference. This is still a Main presentation PR only: it does not change source read models, Hub behavior, page inputs, runtime systems, save/load, cargo backend, holder transfer, launch transfer, command handlers, gameplay logic, or Shell routing.

### STYLE-MAIN-02A Changed Files

- `Source/UI/V3/Pages/Main/V3MainCardActionRailDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`
- `Languages/English/Keyed/CeleTech_Shuttle.xml`
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02A Data / Behavior Boundary

- Function Modules now uses the V2 global module-row information design: 56px rows, module slot title, installed module line, compact installed/empty indicator, power status square, and action expansion.
- Selected Segment now uses the V2 module replacement panel design: title/current segment header plus selected segment module-slot rows. The V3-only selected segment card and separate module detail card were removed.
- Selected module rows now use V2 three-line slot/status/module labels and direct icon-only manage/toggle/remove buttons while preserving the existing V3 action interfaces.
- Segment Brief now uses V2 segment-card descriptors: requirement/removal lines and module dots, with the status/action rail retained on the right.
- Shuttle Overview now uses V2 node composition: short title, divider, descriptor lines, and a 22px status glyph. Large icon nodes were removed.
- `CT_Shuttle_Main_Removable` and `CT_Shuttle_Main_Locked` were added to localization so restored descriptor lines are not hardcoded in C#.
- XML-driven icon lookup remains the texture source; no drawer hardcodes texture paths.

### STYLE-MAIN-02A Verification

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Hub direct page-input construction grep: no hits.
- Main `Widgets.ButtonText` grep: no hits.
- Main hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

### STYLE-MAIN-02A Watchpoints

- External runtime badges from the V2 module rows remain deferred; add a narrow V3-owned badge drawer only if the Main screenshot/design requires it.
- Final pixel tuning still needs in-game screenshot validation against the V2 reference.
- Continue fixing missing icons through XML/resolver mapping, not drawer-local texture paths.

## STYLE-MAIN-02B: Function Modules Decorative Panel Restore

STYLE-MAIN-02B restores the Main page Function Modules area to the V2 behavior: the right-top panel is a pure decorative AI/branding panel. This removes the V3-only global module list from that area while keeping actual module install/replace/remove/enable behavior in the Selected Segment module-slot panel.

### STYLE-MAIN-02B Changed Files

- `Source/UI/V3/Pages/Main/V3MainFunctionModuleDecorationDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleAreaPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainPageState.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Languages/English/Keyed/CeleTech_Shuttle.xml`
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02B Data / Behavior Boundary

- The Function Modules panel no longer counts module slots, scrolls rows, or calls `V3MainModuleCardDrawer`.
- The removed `ModuleGridScroll` state was stale after this restore and was deleted to keep Release build warning-free.
- The new decorative drawer uses existing current project textures: `Icon/CeleTech/Dragon`, `Icon/CeleTech/CeleTech_row`, and `UI/Shuttle/Console/CELETECH_frame_only_straight_top`.
- Plaque text uses localization keys instead of C# hardcoded player-facing English.
- No read-model fields, Hub behavior, page input providers, command/action behavior, runtime systems, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or Shell routing changed.

### STYLE-MAIN-02B Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/Legacy grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Main `Widgets.ButtonText` / hardcoded Chinese grep: no hits.
- Hub direct page-input construction grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02C: Main System Information Row Parity

STYLE-MAIN-02C restores the Main page System Information row presentation to the V2 issue-row functional design while preserving the V3/Common ownership split. It is a presentation pass only: rich issue data remains supplied by ISSUE-03/04, and ISSUE-05 navigation/deep focus remains deferred.

### STYLE-MAIN-02C Changed Files

- `Source/UI/Common/Chrome/ShuttleIssueRowSpec.cs`
- `Source/UI/Common/Chrome/ShuttleIssueChromeDrawer.cs`
- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02C Data / Behavior Boundary

- System Information rows now expose severity badge, localized issue category badge, title text, and a right-side action label button slot.
- Action buttons are intentionally disabled/no-op because V3 issue navigation/deep focus is not implemented yet.
- No issue row click handler, issue action router, page switching, deep focus, or command execution was added.
- No issue business rules, sort order, CurrentIssues/LaunchDiagnostics builders, Hub cache policy, page inputs, runtime systems, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or Shell routing changed.
- Detail/evidence/action text continues to flow through the existing Common issue read model and tooltip path.

### STYLE-MAIN-02C Verification

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Hub direct page-input construction grep: no hits.
- Touched display-code hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02D: Main System Information Function Parity

STYLE-MAIN-02D restores the Main page System Information functionality after the visual-only row restore. The Main page now reuses the existing V3 shared message panel instead of maintaining a Main-local simplified list, so the mature V2 bottom-info concepts map back to V3-owned tab, summary, expand, Current Issues, Launch Diagnostics, and Developer Diagnostics behavior.

### STYLE-MAIN-02D Changed Files

- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainPage.cs`
- `Source/UI/V3/Pages/Main/V3MainPageState.cs`
- `Source/UI/V3/Shared/V3SharedMessageRow.cs`
- `Source/UI/V3/Shared/V3SharedMessageRowDrawer.cs`
- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`
- `Source/UI/V3/Shared/V3SharedMessageRowsBuilder.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02D Data / Behavior Boundary

- Main System Information now has Current Issues, Launch Diagnostics, and Developer Diagnostics tabs through the shared V3 panel path.
- Current Issues is fed by Common rich `CurrentIssues` read models and no longer mixes ordinary `SystemMessages` into that tab.
- Launch Diagnostics is fed by Common rich `LaunchDiagnostics` read models.
- Developer Diagnostics remains the ordinary system-message/developer-diagnostic path.
- Rich issue tooltips carry title, detail, evidence lines, action label, and the localized reserved-action note.
- Action buttons are intentionally disabled/no-op placeholders because V3 navigation/deep focus is still deferred.
- No issue action router, page switching, deep focus, target selection, command execution, runtime systems, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or Shell routing changed.

### STYLE-MAIN-02D Verification

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Hub direct page-input construction grep: no hits.
- Main/shared touched-code hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02E: System Information Color And Dev Gate Tune

STYLE-MAIN-02E is a small presentation/visibility correction after the Main System Information function restore. It does not change issue data, business rules, navigation, action routing, runtime behavior, or page routing.

### STYLE-MAIN-02E Changed Files

- `Source/UI/V3/Shared/V3SharedMessagePanel.cs`
- `Source/UI/V3/Shared/V3SharedMessageSummaryDrawer.cs`
- `Source/UI/V3/Shared/V3SharedMessageRowDrawer.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02E Behavior / Visual Boundary

- Developer Diagnostics tab now appears only when both Dev Mode and God Mode are active.
- If God Mode is disabled while the panel state is on Developer Diagnostics, the panel returns to Current Issues.
- Developer diagnostic counts in the summary tooltip are also hidden unless God Mode is active.
- Tabs now use the shared tinted button drawer and Common style colors.
- Summary and issue-row badges/cards now use Common style state colors, fills, borders, and highlights instead of temporary hardcoded gray/white box colors.
- Action buttons remain disabled/no-op placeholders; issue navigation/deep focus remains deferred.

### STYLE-MAIN-02E Verification

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Shared touched-code hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## STYLE-MAIN-02F: Header Logo-Only Restore

STYLE-MAIN-02F restores the Main integrated header brand area to the V2 logo-only behavior. The V3/Common header still owns the drawing path, but it now crops the configured `console_logo` by alpha content bounds and does not render the shuttle label text beside it when the logo is available.

### STYLE-MAIN-02F Changed Files

- `Source/UI/Common/Chrome/ShuttleControlHeaderDrawer.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MAIN-02F Behavior / Visual Boundary

- The header brand area uses the existing `console_logo` icon def supplied by the V3 icon service.
- The logo is drawn with alpha-bound texture coordinates, matching the V2 visual reference behavior.
- The old adjacent title text is no longer drawn in the brand area.
- If the image cannot be loaded or read, the existing small fallback logo path remains available.
- No status cards, command buttons, summary ribbon, page routing, issue panel, read-model data, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.
- No V2 namespace/type, LegacyBridge, fallback router, compatibility layer, adapter, bridge, or super class was introduced.

### STYLE-MAIN-02F Verification

- Release build: passed with 0 warnings and 0 errors.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3`, `Source/UI/Common`, and `Source/Core`: no hits.
- Header drawer hardcoded Chinese grep: no hits.
- Manual RimWorld smoke / screenshot validation: not run / deferred.

## FOUNDATION-05: V3 Shared Chrome / Message Closeout Before Style Migration

FOUNDATION-05 is a narrow shared/chrome/message closeout before page style migration. It does not migrate V2 page style, restore V2 fallback, or change runtime behavior.

### FOUNDATION-05 Changed Files

- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandSpecBuilder.cs`
- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs`
- `Source/UI/V3/Pages/Main/V3MainHeaderSpecBuilder.cs`
- `Source/UI/V3/Shared/V3IssueRowAdapter.cs`
- `Source/UI/V3/Pages/Main/V3MainStatusPanel.cs` deleted
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### FOUNDATION-05 Closeout Decisions

- The top global commands are now built from one V3 shell source, `ShuttleGlobalCommandSpecBuilder`.
- The Main integrated header and non-Main global command bar both consume the same four command specs: load cargo, task queue, page switch, and launch.
- The command spec builder only owns command labels, tooltips, icon keys, enabled state, and click delegates. It does not own page navigation, status cards, messages, issue actions, or page style.
- The Main five header status cards continue through the active shared path: `V3MainHeaderPanel -> ShuttleControlHeaderDrawer -> ShuttleHeaderStatusCardDrawer -> ShuttleHudProgressFrameDrawer`.
- `V3MainStatusPanel` had no live source references and was removed with its `.csproj` include.
- Shared message display remains reusable. Rich issue rows may carry action targets in data, but V3 action/navigation/deep focus remains deferred; `ActionEnabled=false` is intentional.

### FOUNDATION-05 Boundaries

- No page style migration was performed.
- No issue navigation, deep focus, or V2 `ShuttleIssueActionRouter` behavior was restored.
- No runtime, command handler, save/load, cargo backend, holder transfer, or launch transfer behavior was changed.
- No `UI.V2`, `LegacyBridge`, `ShuttleControlV2*`, `Dialog_*V2`, V2 modal/page/open path, fallback, compatibility, adapter, or bridge was introduced.
- Manual RimWorld smoke was not run / deferred.

### FOUNDATION-05 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep for `Source/UI/V3 Source/Core`: no matches.
- Top command key/icon grep: the four global command translation/icon keys remain only in `ShuttleGlobalCommandSpecBuilder`; Main header and global bar consume the builder.
- `V3MainStatusPanel` grep for `Source/UI/V3 Source/CMC_Shuttle_Extension.csproj`: no matches.
- Shared message action boundary grep: `V3IssueRowAdapter` keeps issue action targets data-only and `ActionEnabled=false`.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## COMMON-RESTORE-01: Integrated Header Defense Pilot

COMMON-RESTORE-01 starts the shared public-area restoration for non-Main V3 pages. It uses the deleted V2 UI only as a visual/function reference and keeps the V3 architecture, page identity, read models, actions, and shell routing V3-owned.

### COMMON-RESTORE-01 Changed Files

- `Source/UI/V3/Pages/IShuttleIntegratedHeaderPageV3.cs`
- `Source/UI/V3/Shell/Chrome/ShuttlePageHeaderIdentitySpecBuilder.cs`
- `Source/UI/V3/Shell/Chrome/ShuttlePageHeaderStatusSpecBuilder.cs`
- `Source/UI/V3/Shell/ShuttlePageFrame.cs`
- `Source/UI/V3/Pages/Defense/V3DefenseHeader.cs`
- `Source/UI/V3/Pages/Defense/V3DefensePage.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### COMMON-RESTORE-01 Decisions

- Defense is the first non-Main pilot page to use the integrated header path.
- `IShuttleIntegratedHeaderPageV3` is a narrow marker so `ShuttlePageFrame` can skip the standalone global command bar for pages whose header already draws the commands.
- `ShuttlePageHeaderIdentitySpecBuilder` owns only shared page title/logo spec creation.
- `ShuttlePageHeaderStatusSpecBuilder` owns only the five shared header status card specs: power, shield, payload, battery, and armor.
- Defense still owns its page-specific metric list and maps it locally into `ShuttleHeaderMetricSpec` for the common summary ribbon.
- Preferred surface-shield header selection is now available for Defense without reintroducing V2 page classes or state.

### COMMON-RESTORE-01 Boundaries

- This is shared chrome/public-area restoration only.
- Main page visuals were not changed in this pilot.
- Cargo, Crew, Medical, PrisonCell, Processing, ExternalModules, and Settings were not migrated yet.
- No issue navigation, deep focus, action router, runtime behavior, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, input provider behavior, or cache key changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### COMMON-RESTORE-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/Core`: no matches.
- Integrated header wiring grep confirms `V3DefensePage` implements `IShuttleIntegratedHeaderPageV3`, `ShuttlePageFrame` skips the standalone command bar for integrated-header pages, and `V3DefenseHeader` consumes the shared identity/status/command builders.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## COMMON-RESTORE-02: Integrated Header Processing / PrisonCell Batch

COMMON-RESTORE-02 advances the shared public-area restoration to two additional low-risk pages: Processing and PrisonCell. Both pages had local title/summary header drawers that matched the same old V2 header pattern closely enough to convert without touching page body behavior.

### COMMON-RESTORE-02 Changed Files

- `Source/UI/V3/Pages/Processing/V3ProcessingHeader.cs`
- `Source/UI/V3/Pages/Processing/V3ProcessingPage.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellHeader.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellPage.cs`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### COMMON-RESTORE-02 Decisions

- `V3ProcessingPage` and `V3PrisonCellPage` now implement `IShuttleIntegratedHeaderPageV3`, so the shell does not draw the separate global command bar above them.
- Both pages now use the shared header identity builder, five-card status spec builder, global command spec builder, and `ShuttleControlHeaderDrawer`.
- Processing keeps its processing metric model and maps it locally into common ribbon metric specs. The no-auto-worktable fallback remains localized and display-only.
- PrisonCell keeps its prison read model and maps installed/capacity/free-slot/candidate counts locally into common ribbon metric specs.
- Shield status for these pages uses aggregate shield hit points rather than the Defense preferred-surface shield selection.

### COMMON-RESTORE-02 Boundaries

- This is still shared chrome/public-area restoration only.
- Cargo, Crew, Medical, ExternalModules, and Settings were not migrated in this batch.
- No page body layout, read-model calculation, action behavior, issue navigation, deep focus, runtime behavior, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, input provider behavior, or cache key changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### COMMON-RESTORE-02 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/Core`: no matches.
- Integrated header wiring grep confirms Defense, Processing, and PrisonCell implement `IShuttleIntegratedHeaderPageV3` and use the shared header identity/status drawer path.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## COMMON-RESTORE-03: Integrated Header Medical / Settings / ExternalModules Batch

COMMON-RESTORE-03 advances integrated header restoration to Medical, Settings, and ExternalModules. These pages now share the same public-area chrome while keeping their page-specific summary data local.

### COMMON-RESTORE-03 Changed Files

- `Source/UI/V3/Pages/Medical/V3MedicalHeader.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalPage.cs`
- `Source/UI/V3/Pages/Settings/V3SettingsHeader.cs`
- `Source/UI/V3/Pages/Settings/V3SettingsPage.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesHeader.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesPage.cs`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### COMMON-RESTORE-03 Decisions

- `V3MedicalPage`, `V3SettingsPage`, and `V3ExternalModulesPage` now implement `IShuttleIntegratedHeaderPageV3`.
- Medical uses the shared identity/status/command/header drawer path and maps its existing medical summary metrics into common ribbon metrics.
- Settings uses the shared header path and maps version/authors/credits into common ribbon metrics without changing settings rows or save behavior.
- ExternalModules uses the shared header path and maps module/enabled/disabled/missing/demand summary counts into common ribbon metrics without changing provider panel behavior.
- These pages use aggregate shield HP in the shared status cards.

### COMMON-RESTORE-03 Boundaries

- This remains public-area restoration only.
- Cargo and Crew were not migrated in this batch.
- No page body layout, read-model calculation, action behavior, issue navigation, deep focus, provider runtime behavior, settings persistence, runtime behavior, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, input provider behavior, or cache key changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### COMMON-RESTORE-03 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/Core`: no matches.
- Integrated header wiring grep confirms Medical, Settings, and ExternalModules implement `IShuttleIntegratedHeaderPageV3` and use the shared header identity/status drawer path.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## COMMON-RESTORE-04: Integrated Header Cargo / Crew Final Batch

COMMON-RESTORE-04 completes the current shared public-area integrated header pass by converting Cargo and Crew.

### COMMON-RESTORE-04 Changed Files

- `Source/UI/V3/Pages/Cargo/V3CargoHeader.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`
- `Source/UI/V3/Pages/Crew/V3CrewHeader.cs`
- `Source/UI/V3/Pages/Crew/V3CrewPage.cs`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### COMMON-RESTORE-04 Decisions

- `V3CargoPage` and `V3CrewPage` now implement `IShuttleIntegratedHeaderPageV3`.
- Cargo uses the shared header path for logo, five status cards, global commands, and cargo summary metrics.
- Cargo category filtering remains active, but the category strip moved from the local header into the top of the Cargo body so interactive page state does not become part of common header chrome.
- Crew uses the shared header path and maps cockpit/habitat/recreation/medical/mech-charger/brig/total crew status into common ribbon metrics.
- These pages use aggregate shield HP in the shared status cards.

### COMMON-RESTORE-04 Boundaries

- This completes the public-area integrated header pass for all current V3 pages.
- No Cargo backend behavior, cargo transfer, cargo cache, crew unload dialog behavior, habitat/mech/medical/prison runtime behavior, issue navigation, deep focus, save/load, holder transfer, launch transfer, gameplay behavior, input provider behavior, or cache key changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### COMMON-RESTORE-04 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/Core`: no matches.
- Page wiring grep confirms Cargo, Crew, Medical, Settings, ExternalModules, Processing, PrisonCell, and Defense implement `IShuttleIntegratedHeaderPageV3`; Main remains the existing Main integrated-header special case.
- Cargo category grep confirms `SelectedCargoCategory` remains wired through the category strip, stack list filtering, and stack detail category stats.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## COMMON-RESTORE-05: Shared Message Bar Size / Row Width Parity

COMMON-RESTORE-05 tightens the shared message/info panel dimensions after the integrated header pass.

### COMMON-RESTORE-05 Changed Files

- `Source/UI/V3/Shared/V3SharedMessagePanel.cs`
- `Source/UI/V3/Shared/V3SharedMessageRowDrawer.cs`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### COMMON-RESTORE-05 Decisions

- V2 reference confirmed the shared bottom message layout uses target height `160`, minimum content height `130`, and minimum message height `132`.
- V3 already routes page bottom-message sizing through `ShuttleUILayout.CalculateBottomMessageLayout`, preserving the V2 height rule for all pages that use `ShuttlePageBottomMessageLayout`.
- The shared compact message row no longer subtracts a fixed `16f` from the scroll view width. Row/card right edges now align with the message list width and the top expand button group.
- The shared message top-bar minimum item width now matches V2's `88f` value.

### COMMON-RESTORE-05 Boundaries

- This is a shared message/info panel size and alignment fix only.
- No page-specific body style migration, issue rule change, issue navigation/deep focus, action routing, runtime behavior, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, input provider behavior, or cache key changed.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### COMMON-RESTORE-05 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/Core`: no matches.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## COMMON-RESTORE-06: Unified V3 Right Column Width

COMMON-RESTORE-06 standardizes V3 page right-column sizing to match the Main page.

### COMMON-RESTORE-06 Changed Files

- `Source/UI/Common/ShuttleUIStyle.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleAreaPanel.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`
- `Source/UI/V3/Pages/Crew/V3CrewPage.cs`
- `Source/UI/V3/Pages/Defense/V3DefensePage.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesPage.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalPage.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellPage.cs`
- `Source/UI/V3/Pages/Processing/V3ProcessingPage.cs`
- `Source/UI/V3/Pages/Settings/V3SettingsSectionPanel.cs`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### COMMON-RESTORE-06 Decisions

- `ShuttleUIStyle.PageRightPanelWidth` is the single shared right-column width token and is set to the Main page width, `350f`.
- Main, Cargo, Crew, Defense, ExternalModules, Medical, PrisonCell, Processing, and Settings now reference this shared token for their right column.
- Medical and Settings wide layouts no longer shrink the right column by percentage; their center/left-middle areas adapt from the remaining width instead.
- Existing middle-column calculations continue to derive from the remaining left-center width, so the middle column adapts when the unified right width is applied.

### COMMON-RESTORE-06 Boundaries

- This is a page layout size-token pass only.
- No page functionality, issue rules, issue navigation/deep focus, command/action behavior, runtime behavior, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, input provider behavior, or cache key changed.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### COMMON-RESTORE-06 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/Core`: no matches.
- Right-column token grep confirms page right columns use `ShuttleUIStyle.PageRightPanelWidth`; no numeric local `RightPanelWidth` / `DetailPanelWidth` definitions remain.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-CREW-01: Crew Page V2 Design Parity

STYLE-CREW-01 restores the Crew page's V2 design and interaction surface inside V3-owned page classes.

### STYLE-CREW-01 Changed Files

- `Source/UI/V3/Pages/Crew/V3CrewActionPanel.cs`
- `Source/UI/V3/Pages/Crew/V3CrewCardDrawer.cs`
- `Source/UI/V3/Pages/Crew/V3CrewDetailPanel.cs`
- `Source/UI/V3/Pages/Crew/V3CrewPanelDrawer.cs`
- `Source/UI/V3/Pages/Crew/V3CrewText.cs`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`

### STYLE-CREW-01 Decisions

- V2 reference files reviewed: `ShuttleControlCrewPage`, `ShuttleCrewRosterListDrawer`, `ShuttleCrewMemberDetailDrawer`, and `ShuttleCrewActionPanelDrawer`.
- V3 keeps the V2 page function split: human roster, mech roster, right-column operations / animal / entity panels, selected crew detail panel, and shared message panel.
- Crew card action buttons use the V3-owned expand icon path and fall back to the previous geometric indicator if the texture is unavailable.
- Crew cards and detail sections now use Common border/fitted-label/action-row primitives instead of default RimWorld text buttons.
- Language-aware Crew need/detail label widths follow the V2 English/Chinese layout behavior through `ShuttleUIText.IsEnglishLanguage()`.

### STYLE-CREW-01 Boundaries

- This is Crew page visual/function-surface parity only.
- No Crew read-model builder, page input provider, action command, unload dialog command behavior, issue rule, runtime behavior, save/load, cargo backend, holder transfer, launch transfer, gameplay behavior, or cache key changed.
- No V2 namespace/type, LegacyBridge, fallback, compatibility, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### STYLE-CREW-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Forbidden V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no matches.
- Crew page `Widgets.ButtonText` grep over `Source/UI/V3/Pages/Crew`: no matches.
- Hardcoded Chinese grep over touched Crew page files: no matches.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-DEFENSE-01: Defense Page V2 Design Parity

STYLE-DEFENSE-01 is a Defense presentation pass only. It restores the V2 Defense page's mature visual/function organization while keeping V3 ownership, V3 action interfaces, V3 read models, and the shared integrated-header/message infrastructure.

### STYLE-DEFENSE-01 Changed Files

- `Source/UI/V3/Pages/Defense/V3DefensePanelDrawer.cs`
- `Source/UI/V3/Pages/Defense/V3DefenseSystemPanel.cs`
- `Source/UI/V3/Pages/Defense/V3DefenseShieldPanel.cs`
- `Source/UI/V3/Pages/Defense/V3DefenseActionPanel.cs`
- `Source/UI/V3/Pages/Defense/V3DefenseText.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-DEFENSE-01 Decisions

- Defense layout remains the V2 shape: 286px weapon brief list, center defense overview, 350px right column, top shield control, bottom selected weapon control, and bottom shared message panel under left+center.
- Defense page-local primitive drawing now uses Common panel chrome, status badge, meter, safe-label, and fitted-label helpers.
- The weapon card, shield card, selected weapon card, icon fallback, and command button visual style now match the V2 design direction more closely without restoring V2 namespaces.
- Existing selected-weapon actions, settings menu, shield range/recharge controls, targeting, hold-fire, reload, and disabled feedback stay on their V3 paths.

### STYLE-DEFENSE-01 Boundaries

- No read-model builder semantics changed.
- No page input provider behavior changed.
- No command/action runtime behavior changed.
- No issue rules, navigation, deep focus, runtime, save/load, cargo backend, holder transfer, launch transfer, or Shell routing changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-DEFENSE-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused grep over `Source/UI/V3/Pages/Defense Source/UI/Common Source/Core` for `Widgets.ButtonText|UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2`: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-MEDICAL-01: Medical Page V2 Design Parity

STYLE-MEDICAL-01 is a Medical presentation pass only. It restores the V2 Medical page's mature visual/function organization while keeping V3 ownership, V3 action interfaces, V3 read models, V3 dialogs, and the shared integrated-header/message infrastructure.

### STYLE-MEDICAL-01 Changed Files

- `Source/UI/V3/Pages/Medical/V3MedicalPanelDrawer.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalText.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalPatientListPanel.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalDetailPanel.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalAdmissionPanel.cs`
- `Source/UI/V3/Pages/Medical/V3MedicalActionPanel.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-MEDICAL-01 Decisions

- Medical layout remains the V2 responsive shape: wide patient list, patient overview, right action/status column, and bottom shared message panel; medium/narrow layouts remain stacked scroll layouts.
- Medical page-local primitive drawing now uses Common panel chrome, status badge, meter, safe-label, fitted-label, and action-row helpers.
- Patient cards, occupant cards, patient detail summary, hediff detail rows, treatment action rows, and medical bay status rows now match the V2 design direction more closely without restoring V2 namespaces.
- Existing admission, treatment, surgery, patient eject, procedure cancel/recover, and eject-all actions stay on their V3 paths.

### STYLE-MEDICAL-01 Boundaries

- No read-model builder semantics changed.
- No page input provider behavior changed.
- No command/action runtime behavior changed.
- No admission dialog or surgery selector behavior changed.
- No issue rules, navigation, deep focus, runtime, save/load, cargo backend, holder transfer, launch transfer, or Shell routing changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-MEDICAL-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused grep over `Source/UI/V3/Pages/Medical Source/UI/Common Source/Core` for `Widgets.ButtonText|UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2`: no hits.
- Focused grep over touched Medical drawing files for hardcoded Chinese: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-CARGO-01: Cargo Page V2 Design Parity

STYLE-CARGO-01 is a Cargo presentation/function-surface pass only. It restores the V2 Cargo page's mature normal-page organization while keeping V3-owned read models, action interfaces, dialogs, integrated header, and shared message infrastructure.

### STYLE-CARGO-01 Changed Files

- `Source/UI/V3/Pages/Cargo/V3CargoPanelDrawer.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoStackListPanel.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoStackDetailPanel.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoLogisticsPanel.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoHeader.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoText.cs`
- `Source/UI/V3/Pages/Cargo/V3CargoPage.cs`
- `Languages/English/Keyed/CeleTech_Shuttle.xml`
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-CARGO-01 Decisions

- V2 reference files reviewed: `ShuttleControlCargoPage`, `ShuttleCargoBayListDrawer`, `ShuttleCargoStackDetailDrawer`, `ShuttleCargoLogisticsPanelDrawer`, `ShuttleCargoPageHeaderDrawer`, and `ShuttleCargoActionPanelDrawer`.
- Cargo page body now mirrors V2: left cargo bay overview grid, right-top cargo logistics panel, right-bottom category-driven item stats panel, and bottom shared messages under the left content area.
- Cargo bay Config/Details remain wired to existing V3 action interfaces and V3 dialogs; V2 dialog/router code remains deleted.
- Stack-level page actions were removed from the normal page surface to match V2. Stack unload/transfer actions remain available through the existing V3 cargo bay contents dialog path.
- Category colors/order/short labels now come from neutral current UI XML defs through `ShuttleCargoCategoryUIDef`.

### STYLE-CARGO-01 Boundaries

- No Cargo read-model builder semantics changed.
- No page input provider behavior changed.
- No cargo backend, cargo transfer policy, cargo holder/launch transfer, runtime behavior, save/load, cache key, issue rule, Shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-CARGO-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused Cargo page `Widgets.ButtonText` grep over `Source/UI/V3/Pages/Cargo`: no hits.
- Focused Cargo page hardcoded Chinese grep: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-PROCESSING-01: Processing Page V2 Design Parity

STYLE-PROCESSING-01 is a Processing presentation pass only. It restores the V2 Processing page's mature card/chrome/button organization while keeping V3-owned read models, action interfaces, production policy dialog, integrated header, and shared message infrastructure.

### STYLE-PROCESSING-01 Changed Files

- `Source/UI/V3/Pages/Processing/V3ProcessingPanelDrawer.cs`
- `Source/UI/V3/Pages/Processing/V3ProcessingWorkTablePanel.cs`
- `Source/UI/V3/Pages/Processing/V3ProcessingActionPanel.cs`
- `Source/UI/V3/Pages/Processing/V3ProcessingText.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-PROCESSING-01 Decisions

- V2 reference files reviewed: `ShuttleControlProcessingPage`, `ShuttleProcessingWorkbenchListDrawer`, `ShuttleProcessingRecipeQueueDrawer`, `ShuttleProcessingActionPanelDrawer`, and `ShuttleProcessingReadModelFormatter`.
- Processing retains the V2 function split: current-recipe/bill panel, selectable recipe panel, right-side workbench selection/status panel, and bottom shared messages.
- Page-local primitive drawing now uses Common panel chrome, status badge, fitted-label, card background, action button, and icon fallback helpers.
- Existing V3 action calls and disabled reject feedback remain in place for Clear, Pause/Resume, Production Policy, and Select.

### STYLE-PROCESSING-01 Boundaries

- No read-model builder semantics changed.
- No page input provider behavior changed.
- No production policy dialog behavior changed.
- No workbench/recipe command behavior, issue rules, runtime, save/load, cargo backend, holder transfer, launch transfer, Shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-PROCESSING-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused Processing page `Widgets.ButtonText` grep over `Source/UI/V3/Pages/Processing`: no hits.
- Focused touched Processing drawing files hardcoded Chinese grep: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-PRISONCELL-01: Prison Cell Page V2 Design Parity

STYLE-PRISONCELL-01 is a Prison Cell presentation/function-surface pass only. It restores the V2 Prison Cell page's mature roster/action-panel organization while keeping V3-owned read models, action interfaces, integrated header, and shared message infrastructure.

### STYLE-PRISONCELL-01 Changed Files

- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellPanelDrawer.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellText.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellListPanel.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellActionPanel.cs`
- `Source/UI/V3/Pages/PrisonCell/V3PrisonCellWorkerPanel.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-PRISONCELL-01 Decisions

- V2 reference files reviewed: `ShuttleControlPrisonCellPage`, `ShuttlePrisonerRosterDrawer`, `ShuttlePrisonCellActionPanelDrawer`, `ShuttlePrisonCellPageHeaderDrawer`, and `ShuttlePrisonCellStatusFormatter`.
- Prison Cell retains the V2 function split: candidate prisoner list, held prisoner list, right-side operation mode/action/worker panel, and bottom shared messages.
- Page-local primitive drawing now uses Common panel chrome, fitted-label, card background, action button, and icon fallback helpers.
- Pawn cards retain the V2 icon sizes and `P` fallback glyph for missing pawn textures.
- Candidate and worker unavailable labels now use the V2 localized fallback behavior.

### STYLE-PRISONCELL-01 Boundaries

- No read-model builder semantics changed.
- No page input provider behavior changed.
- No selection semantics changed.
- No carry/feed/tend/eject command behavior, issue rules, runtime, save/load, cargo backend, holder transfer, launch transfer, Shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-PRISONCELL-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused Prison Cell page `Widgets.ButtonText` grep over `Source/UI/V3/Pages/PrisonCell`: no hits.
- Focused touched Prison Cell drawing files hardcoded Chinese grep: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-EXTERNALMODULES-01: External Modules Page V2 Design Parity

STYLE-EXTERNALMODULES-01 is an External Modules presentation/function-surface pass only. It restores the V2 External Modules card/action/status density while keeping V3-owned read models, neutral provider panels, action interfaces, integrated header, and shared message infrastructure.

### STYLE-EXTERNALMODULES-01 Changed Files

- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesText.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesPanelDrawer.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesListPanel.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesDetailPanel.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesProviderCommandStrip.cs`
- `Source/UI/V3/Pages/ExternalModules/V3ExternalModuleDetailsProviderDrawer.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-EXTERNALMODULES-01 Decisions

- V2 reference files reviewed: `ShuttleControlExternalModulesPage`, `ShuttleExternalModulesInstalledColumnDrawer`, `ShuttleExternalModulesSelectedColumnDrawer`, `ShuttleExternalModuleCardDrawer`, `ShuttleExternalModuleActionButtonDrawer`, and `ShuttleExternalModuleStatusFormatter`.
- External Modules retains the current V3 architecture split: installed runtime host list, provider-owned neutral panel host, selected runtime detail panel, and bottom shared messages.
- Installed host rows now show V2-style module icon/fallback, status dot, Enable/Disable action, and Open Details action through existing V3 action interfaces.
- Selected runtime details now show the V2-style icon/status/detail metric stack, including peak tick and total energy metrics already available in the read model.
- Disabled runtime status now renders as neutral grey, matching V2's display semantics rather than error red.

### STYLE-EXTERNALMODULES-01 Boundaries

- No read-model builder semantics changed.
- No page input provider behavior changed.
- No provider panel context behavior changed.
- No runtime enablement command semantics changed.
- No details dialog ownership changed.
- No issue rules, runtime, save/load, cargo backend, holder transfer, launch transfer, Shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-EXTERNALMODULES-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused External Modules page `Widgets.ButtonText` grep over `Source/UI/V3/Pages/ExternalModules`: no hits.
- Focused touched External Modules drawing files hardcoded Chinese grep: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

## STYLE-SETTINGS-01: Settings Page V2 Design Parity

STYLE-SETTINGS-01 is a Settings presentation/function-surface pass only. It restores the V2 Settings page's card/button/preview organization while keeping V3-owned read models, action interfaces, dialogs, integrated header, and shared message infrastructure.

### STYLE-SETTINGS-01 Changed Files

- `Source/UI/V3/Pages/Settings/V3SettingsRowDrawer.cs`
- `Source/UI/V3/Pages/Settings/V3SettingsPreviewPanel.cs`
- `Source/UI/V3/Pages/Settings/V3SettingsSectionPanel.cs`
- `plans/RIMWORLD_SHUTTLE_UI_STYLE_MIGRATION_PLAN.md`
- `plans/RIMWORLD_SHUTTLE_UI_DATA_REFRESH_SYNC_AUDIT.md`

### STYLE-SETTINGS-01 Decisions

- V2 reference reviewed: `ShuttleControlSettingsPage`, V2 performance/combat/paint dialogs, and V2 paint preview helpers.
- Settings retains the current V3 layout split: left config/actions, center shuttle preview plus effective settings, right info column, and bottom messages.
- Page-local row drawing now uses Common panel chrome, action buttons, card backgrounds, fitted labels, and hover borders.
- Center preview uses the existing V3 paint preview service and `ShuttlePaintPreviewDrawer`; no V2 paint preview class was restored.
- The existing V3 settings dialogs remain the owners for performance, combat tuning, and paint configuration behavior.

### STYLE-SETTINGS-01 Boundaries

- No read-model builder semantics changed.
- No page input provider behavior changed.
- No settings persistence behavior changed.
- No performance/combat/paint dialog behavior changed.
- No tutorial settings action behavior changed.
- No issue rules, runtime, save/load, cargo backend, holder transfer, launch transfer, Shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, or bridge dependency was introduced.
- No super-class or all-page renderer was added.
- Manual RimWorld smoke was not run / deferred.

### STYLE-SETTINGS-01 Verification

- Release build: passed with 0 warnings and 0 errors.
- Focused Settings page `Widgets.ButtonText` grep over `Source/UI/V3/Pages/Settings`: no hits.
- Focused touched Settings drawing files hardcoded Chinese grep: no hits.
- Final V2/LegacyBridge grep over `Source/UI/V3 Source/UI/Common Source/Core`: no hits.
- `git diff --check`: passed with existing LF-to-CRLF warnings only.

### STYLE-SETTINGS-01 Follow-up: Preview Browser Correction

- Rechecked V2 `ShuttleControlSettingsPage.DrawPreviewPanel`.
- `V3SettingsPreviewPanel` no longer renders effective settings rows in the center preview/browser area.
- The preview area now uses the full panel inner rect for the shuttle browser card and preserves V3-owned paint preview service ownership.
- Removed unused `V3SettingsPageState.HelpScroll` after the effective settings list was removed.
- No read-model, settings persistence, command/action, runtime, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.

## TUTORIAL-01: V3 Tutorial Foundation

TUTORIAL-01 restores the V3-owned tutorial foundation after V2 fallback deletion. This is not the full page tutorial definition port; it only makes the V3 tutorial pipeline real and ready for page-by-page tutorial content.

- V2 reference reviewed: `ShuttleControlV2TutorialCoordinator`, `ShuttleControlTutorialSession`, `ShuttleControlTutorialOverlay`, `ShuttleControlTutorialTargetRegistry`, tutorial model classes, and existing tutorial localization files.
- V3 target registration now has a frame-local target registry instead of the previous no-op service.
- V3 overlay drawing now wraps page drawing in the same safe order as the mature V2 design: drain tutorial events, handle tutorial input, apply V3 UI pre-actions, begin target frame, draw page, update session, draw overlay.
- The overlay and page draw context now share one `ShuttleControlV3TutorialTargetService` instance.
- Tutorial model/progress/session pieces are split into small V3-owned files under `Source/UI/V3/Shell/Tutorial`.
- Tutorial progress uses existing settings fields and does not add new Scribe labels.
- The active definition provider is intentionally empty in TUTORIAL-01, so page tutorial content and contextual tutorial content are not restored yet. Full definition builders are deferred to TUTORIAL-02.
- V3 pre-actions only mutate V3 UI state: message panel tab, Main segment scroll, selected segment, and focused segment. No runtime/gameplay state is touched.
- This did not change read-model builders, page input providers, command/action behavior, issue rules, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

### TUTORIAL-01 Remaining Work

- TUTORIAL-02 should replace the empty definition provider with split page/context definition builders using existing `CT_Shuttle_Tutorial_*` localization keys.
- TUTORIAL-03 should audit/register missing header, command-button, info-panel tab, and Main contextual slot tutorial targets.
- TUTORIAL-04 should run manual tutorial smoke in RimWorld.

## STYLE-CARGO-DIALOGS-01: Load Cargo / Task Queue Dialog Interior Parity

STYLE-CARGO-DIALOGS-01 is a presentation-only closeout for the V3 load-cargo and queued-load dialog interiors.

- V2 reference reviewed: `Dialog_ShuttleLoadCargoV2`, `Dialog_ShuttleLoadCargoV2.Rendering`, `Dialog_ShuttleLoadCargoV2.Lifecycle`, `Dialog_ShuttleQueuedLoadV2`, and `ShuttleLoadCargoSearchDrawer`.
- The load-cargo dialog interior now matches the V2 section/chip/row/summary/meter structure while continuing to use the existing V3 read port, selection model, and cargo load actions.
- The queued-load dialog interior now matches the V2 current-queue / queue-summary row structure while continuing to use the existing V3 queued-load read model builder and cargo load actions.
- The outer modal shell, close-X ownership, launch/load/cancel/clear command behavior, read-model refresh path, and disabled reject feedback boundary remain unchanged.
- No cargo backend, holder transfer, launch transfer, runtime, save/load, cache key, issue rule, shell routing, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, bridge, or super class was introduced.
- Manual RimWorld smoke was not run / deferred.

## STYLE-CARGO-DIALOGS-02: Cargo Details / Logistics Visual Follow-up

STYLE-CARGO-DIALOGS-02 is a focused Cargo presentation follow-up. It does not change cargo behavior.

- V2 reference reviewed: `Dialog_ShuttleCargoBayContentsV2` and `ShuttleCargoLogisticsPanelDrawer`.
- `Dialog_ShuttleCargoBayContentsV3` now draws its bottom action bar buttons through V3 dialog accent-button primitives instead of default RimWorld text buttons.
- `V3CargoBayContentsRowDrawer` now uses the V2-style selected-row border color and thickness for detail rows.
- `V3CargoPanelDrawer` now supports fallback glyphs for Cargo page icon cards, so missing logistics textures do not render as empty boxes.
- `V3CargoLogisticsPanel` now draws logistics endpoint state with the V2 PowerOn/PowerOff action textures and keeps the plus placeholder for missing endpoints.
- Existing V3 cargo transfer/unload/config action calls, cargo read models, cargo backend, holder transfer, launch transfer, runtime, save/load, cache keys, issue rules, shell routing, and gameplay behavior were not changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, compatibility, fallback, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors. Manual RimWorld smoke was not run / deferred.

## ISSUE-05: V3 Issue Navigation Handler / Deep Focus

ISSUE-05 restores the V2-style issue action button behavior through V3-owned message rows and V3 state.

- V2 reference reviewed: `ShuttleIssueRowDrawer` and `ShuttleIssueActionRouter`.
- `V3IssueRowAdapter` now carries `ActionKind` and `NavigationTarget` into `V3SharedMessageRow` and enables action buttons when a rich issue has an action.
- `V3SharedMessageRowDrawer` still owns row/button drawing only; it now returns action clicks to the shared message panel.
- `V3SharedMessagePanel` routes Current Issues and Launch Diagnostics action button clicks to `ShuttleIssueNavigationHandler`.
- `ShuttleIssueNavigationHandler` is V3-owned shell code. It mutates only V3 UI state: page identity, Cargo selected bay, Main selected/focused segment/module slot, Launch Diagnostics tab, and External Modules selected runtime.
- Issue action buttons do not execute commands. They do not launch, load, unload, transfer cargo, mutate runtime state, or call V2 action routers.
- Developer/System diagnostics remain display-only.
- No issue business rules, Common issue builders, read-model cache keys, page input providers, runtime systems, save/load, cargo backend, holder transfer, launch transfer, or gameplay behavior changed.
- No `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `ShuttleIssueActionRouter`, `ShuttleControlV2ViewState`, `LegacyBridge`, fallback, compatibility, adapter, bridge, or super class was introduced.
- Release build passed with 0 warnings and 0 errors. Manual RimWorld smoke was not run / deferred.
