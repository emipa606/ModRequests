# Weapon Runtime System Split Phase 2 ExecPlan

## Goal

Reduce `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs` file
complexity by moving existing weapon runtime responsibilities into focused
helpers while preserving gameplay behavior, runtime state ownership, save keys,
XML defs, command behavior, read model output, and profiling semantics.

## Scope

This plan does:

- Keep `ShuttleWeaponRuntimeSystem` as the runtime-system facade for framework
  methods: key, tick interval, applicability, state creation, reconcile,
  power-demand collection, tick entry, install/arrival hooks.
- Add focused helpers under `Source/Runtime/Modules/Weapon` for tick pipeline,
  fire-control policy, targeting, validation, scoring, verb binding, burst
  execution, and runtime profiling.
- Move existing private method bodies into helpers with minimal logic changes.
- Update the old-style project file compile list for new helper source files.

This plan does not:

- Change XML, def names, translation keys, save keys, ammo defs, or weapon defs.
- Change auto-fire, forced target, fallback auto-defense, line-of-sight,
  cooldown, warmup, burst, reload, power draw, or profiler output semantics.
- Refactor Habitat, HolderLaunchTransfer, ShuttleController, UI, Cargo,
  Medical, or ShieldVisual.
- Rewrite weapon gameplay rules or add new weapon features.

## Progress

- 2026-05-19: Started Phase 2 weapon runtime structural split.
- 2026-05-19: Added focused weapon runtime helpers for tick pipeline,
  fire-control policy, target validation, targeting, target scoring, verb
  binding, burst execution, and runtime profiling.
- 2026-05-19: Reduced `ShuttleWeaponRuntimeSystem.cs` to the runtime-system
  facade: key, tick interval, applicability, state creation, reconcile,
  power-demand collection, tick entry, install hook, and arrival hook.
- 2026-05-19: Updated `ShuttleWeaponReloadService` to call the extracted
  profiler directly for reload completion metrics.
- 2026-05-19: Updated the old-style project file compile list for the new
  weapon helper source files.
- 2026-05-19: Phase 2 cleanup pass confirmed all new weapon helper files are in
  the explicit project compile list, cleaned `CanManualReloadJobHandle`
  formatting only, added tick-path equivalence comments, and documented the
  manual smoke-test checklist.

## Verification

- 2026-05-19: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors. The Release build refreshed
  `Assemblies/CeleTech_Shuttle.dll`.
- 2026-05-19: Confirmed the old nested `WeaponTickProfiler` and large private
  gameplay helper bodies no longer remain in `ShuttleWeaponRuntimeSystem.cs`.
- 2026-05-19: Scope check for this phase shows changed weapon-runtime files,
  the project file, the new ExecPlan, and the build output DLL only; Habitat,
  HolderLaunchTransfer, ShuttleController source, UI, Cargo, Medical, and
  ShieldVisual were not edited by this phase.
- 2026-05-19: Re-ran Release build after cleanup comments/formatting/checklist;
  build passed with 0 warnings and 0 errors.

## Smoke Test Checklist

- [ ] No-ammo-system weapons can auto-fire normally.
- [ ] Ammo-system weapons with empty magazines enter required-for-fire reload.
- [ ] Auto top-off does not block already fireable loaded ammo.
- [ ] Manual reload requests can still be claimed by pawn jobs.
- [ ] Hold fire, Offline mode, and unpowered internal bus stop warmup/current
  target.
- [ ] A valid forced target is preferred over automatic targeting.
- [ ] An invalid forced target is cleared, then targeting falls back through
  automatic fire-control rules.
- [ ] AutoDefense with an effective fire-control link finds hostile pawns.
- [ ] Fallback AutoDefense without a fire-control link targets only within
  fallback range.
- [ ] PointDefense targets only within point-defense radius.
- [ ] `ProjectileFliesOverhead` rejects thick-roof targets.
- [ ] `IShuttleMuzzleVerb` still uses the resolved shuttle muzzle source.
- [ ] Ammo consume failure prevents firing and enters failed-start cooldown.
- [ ] `TryStartCastOn` failure refunds reserved ammo.

## Decision Log

- Prefer helper classes with constructor-injected local services over exposing
  runtime state or module fields publicly.
- Keep the split mechanical: move method bodies first, then trim dead private
  methods after build.
- Keep `ShuttleWeaponRuntimeSystem` as a sealed facade instead of making it a
  broad partial owner; helper classes now own the previously private details.
- Share one `ShuttleWeaponMuzzleResolver` and one `ShuttleWeaponReloadService`
  through constructor injection so muzzle selection, ammo consumption, and
  profiling semantics stay aligned with the previous single-instance runtime
  system behavior.
- Move profiler enums out with `ShuttleWeaponRuntimeProfiler` so the tick
  pipeline can record the same metric categories without retaining the old
  nested class in the facade.

## Outcome

- Phase 2 weapon runtime split is complete. Gameplay logic was not intentionally
  changed; the patch moves existing logic into focused helpers and keeps the
  runtime-system framework entry points stable.
