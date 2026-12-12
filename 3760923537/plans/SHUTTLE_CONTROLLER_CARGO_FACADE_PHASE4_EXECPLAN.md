# Shuttle Controller Cargo Facade Phase 4 ExecPlan

## Goal

Reduce `ShuttleController.Cargo.cs` and cargo-related sections of
`ShuttleController.ReadModels.cs` by moving cargo snapshot, cargo cache, and
load cargo read-model helper bodies into focused controller helper files while
preserving gameplay behavior, cache timing, read-model output, command context
behavior, save data, XML, and defs.

## Scope

This plan does:

- Add controller cargo helper files under `Source/Core`.
- Keep `ShuttleController` as the public/internal facade for cargo commands,
  cargo read ports, read-model entry points, and command context callbacks.
- Move helper bodies for cargo snapshot construction, external runtime mass
  cache, cargo broker cache, refrigerated cold transfer service cache,
  refrigerated registry reconcile, and LoadCargo read-model caching.
- Keep cache fields on `ShuttleController` unless a later phase proves a safe
  narrower state object is worthwhile.
- Update the old-style project file compile list for new helper source files.

This plan does not:

- Move persisted assembly/runtime/profile state or alter Scribe keys.
- Change XML, def names, translation keys, save keys, cargo snapshot fields, or
  read-model output semantics.
- Change command/read-model/cargo public or internal controller APIs.
- Refactor Habitat LaunchTransfer Restore, `ShuttleHolderLaunchTransferService`,
  WeaponRuntime, ShieldVisual, or UI page rendering.
- Rewrite cargo gameplay rules or cache invalidation timing.

## Progress

- 2026-05-19: Started Phase 4 ShuttleController cargo/cache/read-model facade
  split.
- 2026-05-19: Added `ShuttleControllerCargoFacade.cs` for cargo snapshot,
  pending load, selected load, available mass, refrigerated cargo snapshot, and
  medical patient payload snapshot helper bodies.
- 2026-05-19: Added `ShuttleControllerCargoCache.cs` for cargo broker,
  refrigerated cold transfer service, external runtime mass contribution, and
  refrigerated cargo registry cache/reconcile helper bodies.
- 2026-05-19: Added `ShuttleControllerCargoReadModelFacade.cs` for LoadCargo
  read-model build, cache-hit guard, invalidation, external mass application,
  and slow-build diagnostics.
- 2026-05-19: Reduced `ShuttleController.Cargo.cs` and the LoadCargo section of
  `ShuttleController.ReadModels.cs` to thin wrappers while keeping controller
  API shape stable.
- 2026-05-19: Updated the old-style project file compile list for the new cargo
  helper source files.

## Verification

- 2026-05-19: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors. The Release build refreshed
  `Assemblies/CeleTech_Shuttle.dll`.
- 2026-05-19: Confirmed new cargo helper files are present in the explicit
  project compile list.
- 2026-05-19: Scope check shows this phase touched controller cargo/read-model
  wrappers, new controller cargo helper files, the project file, the Phase 4
  ExecPlan, and build output. Habitat LaunchTransfer Restore,
  `ShuttleHolderLaunchTransferService`, WeaponRuntime, ShieldVisual, and UI page
  source were not edited.
- 2026-05-19: Phase 4 cleanup confirmed
  `Core\ShuttleControllerCargoFacade.cs`,
  `Core\ShuttleControllerCargoCache.cs`, and
  `Core\ShuttleControllerCargoReadModelFacade.cs` are already in the explicit
  project compile list.

## Smoke Test Checklist

- [ ] `BuildCargoSnapshot` includes vanilla transporter cargo mass.
- [ ] `BuildCargoSnapshot` includes refrigerated cargo mass, stack count, and
  thing count.
- [ ] `BuildCargoSnapshot` includes medical bay patient mass.
- [ ] `BuildCargoSnapshot` includes external runtime mass contribution.
- [ ] `TotalPlannedMassKg`, `CargoMassUsage`, and `MassUsage` still use loaded,
  queued, refrigerated, medical patient, and external runtime mass.
- [ ] `LoadCargoReadModel` cache hits in the same tick with the same profile
  revision and external mass revision.
- [ ] `forceRefresh=true` bypasses the `LoadCargoReadModel` cache.
- [ ] External runtime mass reduces regular available mass without reducing
  refrigerated auto-transfer available mass.
- [ ] Cargo hauled to a transporter routes to cold cargo and consumes the
  pending destination when the cold destination is valid.
- [ ] Cargo hauled to a transporter consumes a stale cold destination while
  leaving the vanilla cargo result intact.
- [ ] Refrigerated cargo registry reconciles after being marked dirty.
- [ ] Refrigerated cargo registry fallback interval still runs.
- [ ] Module runtime tick invalidates `LoadCargoReadModel` cache and
  external runtime mass contribution cache afterward.
- [ ] Profile-dependent runtime cache invalidation clears cargo broker, cold
  transfer service, external mass, and load cargo read model caches.
- [ ] Auto work table inventory snapshot cache clears with cargo inventory
  invalidation.
- [ ] Launch readiness cargo mass checks remain unchanged.

## Decision Log

- Prefer nested static helpers with an owner parameter, matching the Phase 3
  controller tick split, so private controller cache/state fields do not need
  public or internal widening.
- Keep runtime module dispatch and cache invalidation call sites in their
  existing order; helper extraction must not change when caches are cleared.
- Keep cache fields on `ShuttleController` for this phase. Moving the fields
  into a separate state object would be a larger behavioral/cache guard review.
- Leave `BuildHabitatFoodSource` in `ShuttleController.Cargo.cs` because it is a
  small entry point and this phase explicitly avoids Habitat boundary work.

## Outcome

- Phase 4 cargo/cache/read-model facade split is complete. Cargo snapshot and
  LoadCargo read-model behavior were mechanically moved behind helper facades;
  controller API wrappers and cache field ownership remain stable.
