# BUGFIX-03 Tick Cache Dirty Revision Audit And Narrow Fix

## Purpose / Big Picture

Audit tick-driven cache invalidation, dirty flags, revision keys, and stale read-model risks in the modular shuttle UI/runtime pipeline. Fix only concrete correctness or performance bugs found during inspection. Prefer documenting no safe source fix over speculative cache architecture changes.

## Scope

- Inspect shuttle tick pipeline, controller dirty/profile state, cargo snapshot/projection caches, runtime module/external module caches, and UI read-model hubs.
- Classify tick invalidations as required, dirty/revision driven, harmless but inefficient, or stale-risk.
- Verify cache/read-model dirty behavior after cargo changes, module changes, external runtime changes, power/mass changes, pawn presence changes, launch/arrival, and post-load normalization.
- Keep work narrow and local.

## Non-Goals

- No UI style/layout/page redesign work.
- No tutorial or localization cleanup.
- No launch/cargo/holder transfer behavior changes.
- No XML Def tuning changes.
- No V2/LegacyBridge/fallback references.
- No global cache manager, service, superclass, broad cache architecture rewrite, or persistent UI/read-model cache.

## Worktree Boundary

- `git status --short` was run before editing.
- The worktree is already dirty with unrelated UI/style, language, world-arrival, processing, cargo dialog, tutorial, and BUGFIX-02 changes.
- BUGFIX-03 must not fold unrelated dirty files into its scope.

## Files Inspected

- `Source/Core/ShuttleControllerTickPipeline.cs`
- `Source/Core/ShuttleController.Commands.cs`
- `Source/Core/ShuttleController.Cargo.cs`
- `Source/Core/ShuttleControllerCargoCache.cs`
- `Source/Core/ShuttleControllerCargoReadModelFacade.cs`
- `Source/Core/ShuttleControllerCargoFacade.cs`
- `Source/Core/ShuttleController.ReadModels.cs`
- `Source/Core/ShuttleControllerUIPort.cs`
- `Source/Core/ShuttleController.Lifecycle.cs`
- `Source/Core/ShuttleRuntimeState.cs`
- `Source/AssemblyState/ShuttleAssemblyState.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatcher.cs`
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatchPlan.cs`
- `Source/Runtime/Modules/ShuttleRuntimeDispatchRevisionSnapshot.cs`
- `Source/Runtime/Modules/ShuttleRuntimePowerDemandService.cs`
- `Source/Runtime/Modules/ShuttleRuntimeMassContributionService.cs`
- `Source/Runtime/Modules/ShuttleRuntimeMassContributionCollector.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeStateBucket.cs`
- `Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs`
- `Source/Runtime/Modules/External/ExternalRuntimeStateStore.cs`
- `Source/Snapshots/ShuttleCargoSnapshot.cs`
- `Source/UI/Common/ReadModels/ShuttleControlReadModelCache.cs`
- `Source/UI/Common/ReadModels/ShuttleControlReadModelRefreshPolicy.cs`
- `Source/UI/Common/ReadModels/ExternalModules/ShuttleExternalModulesReadModelCache.cs`
- `Source/UI/Common/ReadModels/ExternalModules/ShuttleExternalModulesReadModelCacheKey.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnPresenceSnapshotCache*.cs`
- `Source/UI/Common/ReadModels/Pawns/ShuttlePawnDynamicStatusSnapshotCache*.cs`
- `Source/UI/ShuttleControl/Shell/ShuttleUIReadModelHub.cs`
- `Source/UI/ShuttleControl/Shell/Messages/V3SharedMessageRowCache*.cs`
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionKey*.cs`
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionCache.cs`
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoVisibleStackCache.cs`
- Note: the request listed `Source/Runtime/ShuttleRuntimeState.cs`; the current project location is `Source/Core/ShuttleRuntimeState.cs`.

## Tick Invalidation Inventory

- Required every tick:
  - `ShuttleControllerTickPipeline.Tick` must run power demand collection, `powerSystem.Tick`, module removal/construction runtime, medical procedure runtime, module runtime ticks, power plant output apply, and `runtimeState.NotifyTick`.
  - Module runtime ticks are gated by each runtime system's `TickInterval` through `ShuttleRuntimeDispatchSupport.ShouldTick`.
  - Runtime tick and power-demand dispatch plans are identity/revision gated, so binding lists are reused until topology/profile/registry/runtime-bucket dispatch revision changes.
- Dirty or low-frequency driven:
  - Profile/runtime sync runs when `ShuttleDirtyFlags.RuntimeSync` or profile revision changes.
  - External host sync runs when `ShuttleDirtyFlags.ExternalSync` or profile revision changes.
  - Refrigerated cargo registry reconcile runs immediately when dirty, plus a low-frequency fallback.
  - Cargo broker inventory snapshots rebuild on explicit invalidation or a soft TTL.
  - UI read-model caches refresh on dirty flags or configured UI refresh intervals.
- Conservative per-tick invalidation:
  - After module runtime ticks, the controller invalidates load-cargo read-model and external runtime mass caches.
  - This is intentional with the current API because runtime systems can mutate cargo-related state or return mass contributions from arbitrary runtime state/tick data, and external runtime state does not expose a shared value revision.

## Dirty / Revision Inventory

- Profile dirtying:
  - `MarkProfileDirty` sets controller `profileDirty`, accumulates `ProfileDirtyReason`, invalidates profile-dependent runtime caches, marks refrigerated cargo registry dirty, and sets assembly dirty flags for Profile, RuntimeSync, ExternalSync, ReadModel, plus AssemblyTopology for topology changes.
  - Successful commands invalidate cargo inventory snapshot caches and mark refrigerated cargo registry dirty.
  - Post-load clears the cached profile, resets sync revisions, invalidates profile-dependent caches, marks registry dirty, and marks assembly Profile/AssemblyTopology/RuntimeSync/ExternalSync/ReadModel dirty.
- Runtime dispatch revisions:
  - `ShuttleAssemblyState.ModuleDispatchRevision` changes on installed module topology changes.
  - `ShuttleModuleRuntimeStateBucket.DispatchRevision` changes when runtime records are added, removed, normalized, or repaired after load.
  - Tick and power-demand dispatch plans use profile revision, registry fingerprint, assembly module dispatch revision, and runtime bucket dispatch revision.
- Cargo/read-model revisions:
  - `ShuttleRuntimeMassContributionSnapshot.Revision` is a content hash of external mass contribution records and total mass.
  - Load-cargo read-model cache keys include host, assembly/runtime identity, profile revision, external mass revision, and a refresh window.
  - UI `ShuttleControlReadModelCache.CargoSnapshotRevision` advances when the cached cargo snapshot is rebuilt.
  - Cargo page projection cache keys include profile revision, cargo snapshot revision, cargo snapshot shape, control shape, cargo-region setting shape, and UI setting shape.
  - Visible cargo stack cache keys off cargo projection revision plus selected category.
  - Shared message row cache uses both a dirty flag and a source-message fingerprint.

## Stale-Risk Findings

- No concrete stale read-model bug was found that can be safely fixed in this narrow pass.
- External module UI models intentionally refresh on the heavy UI interval and registry/control-shape keys. They include runtime metrics that can change without a model-key change, but the throttled refresh policy is the existing performance design.
- External runtime state can be changed through `ExternalRuntimeStateStore` without exposing a shared value revision. That prevents a safe narrower cache key for external mass or external runtime UI without an API change.
- Cargo page projection keys appear to include the relevant displayed cargo, refrigerated cargo, region filter, control/logistics, and module shape inputs.

## Over-Invalidation Findings

- The post-module-runtime invalidation of load-cargo and external-mass caches is broad and may defeat the load-cargo read-model time-window cache during active ticking.
- This is harmless for correctness but can be inefficient. The existing `ShuttleControllerCargoCache` comment already states the safe boundary: do not stretch external mass cache across ticks unless all mass providers expose revision sources.
- A source optimization would require a new explicit runtime-state or mass-provider revision contract. That is outside BUGFIX-03 and would risk becoming a broader cache architecture change.

## Source Changes

- Docs-only for BUGFIX-03.
- No source files were intentionally changed for this pass.
- No UI files, style files, localization files, XML tuning values, launch/cargo/holder transfer behavior, V2/LegacyBridge paths, global manager/service, or super-class were introduced or changed for BUGFIX-03.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -c Release
```

Result: passed. `0` warnings, `0` errors. Output assembly path:
`Assemblies\CeleTech_Shuttle.dll`.

```powershell
git diff --check
```

Result: exit code `0`. Git reported existing line-ending normalization warnings for dirty files, but no whitespace errors.

```powershell
rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source
```

Result: no matches, exit code `1`.

```powershell
rg "MarkProfileDirty|ProfileDirtyReason" Source/UI
```

Result: no matches, exit code `1`.

```powershell
rg "Invalidate.*Cache|MarkDirty|Revision|Dirty" Source/Core Source/Cargo Source/Runtime Source/UI
```

Result: exit code `0`. Matches were inspected/summarized in the inventories above; they are expected cache, dirty flag, revision, and invalidation references.

## Manual Test Matrix

Manual RimWorld smoke was not run for BUGFIX-03.

## Progress

- [x] Created BUGFIX-03 ExecPlan.
- [x] Inspect tick/cache/dirty/revision paths.
- [x] Decide whether source changes are necessary.
- [x] Run validation and close out.

## Decision Log

- Keep BUGFIX-03 separate from the already-dirty page style migration and BUGFIX-02 work.
- Do not change source during BUGFIX-03 because the only notable over-invalidation is conservative and currently justified by missing external runtime value revisions.
- Avoid adding a cache manager, dirty bus, or superclass; any future optimization should be a focused provider revision contract with a dedicated plan.

## Outcome / Handoff

- Current state: BUGFIX-03 completed as docs-only audit.
- BUGFIX-03 intentionally changed only this ExecPlan. The worktree already contained unrelated dirty source/UI/localization/XML/runtime files before this pass; a Release build may also leave `Assemblies\CeleTech_Shuttle.dll` dirty.
- Verification: Release build passed; `git diff --check` passed with existing line-ending warnings; V2/LegacyBridge grep returned no matches; UI profile-dirty grep returned no matches; dirty/revision inventory grep returned expected matches.
- Manual RimWorld smoke: not run.
