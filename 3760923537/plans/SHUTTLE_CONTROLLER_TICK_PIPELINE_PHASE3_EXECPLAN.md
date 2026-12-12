# Shuttle Controller Tick Pipeline Phase 3 ExecPlan

## Goal

Reduce `ShuttleController` tick/update complexity by moving the controller tick
flow and tick profiler details into focused helper files while preserving
runtime behavior, save data, public controller facades, command routing, read
model output, power-demand dispatch, cache invalidation timing, and profiler
semantics.

## Scope

This plan does:

- Add a controller tick pipeline helper under `Source/Core` for the existing
  `ShuttleController.Tick` sequence.
- Move profile/runtime sync and external host sync helper bodies with the tick
  pipeline because they are part of the tick/reconcile flow.
- Move the controller tick profiler, section metric, and power-demand runtime
  system metric into a separate source file.
- Update the old-style project file compile list for new helper source files.

This plan does not:

- Move persisted `ShuttleController` fields out of the controller.
- Change XML, def names, translation keys, save keys, or Scribe keys.
- Change command, cargo, read-model, launch, or UI public/internal facades.
- Refactor Habitat launch transfer, `ShuttleHolderLaunchTransferService`,
  WeaponRuntime, ShieldVisual, or UI page rendering.
- Rewrite runtime-system dispatch rules, power-demand collection, or gameplay
  tick behavior.

## Progress

- 2026-05-19: Started Phase 3 ShuttleController tick pipeline split.
- 2026-05-19: Added `ShuttleControllerTickPipeline.cs` and delegated
  `ShuttleController.Tick`, `ReconcileProfileToHost`, profile/runtime sync, and
  external host sync to the pipeline without changing tick order.
- 2026-05-19: Moved the controller tick profiler, section metric, and
  power-demand runtime system metric into `ShuttleControllerTickProfiler.cs`.
- 2026-05-19: Updated the old-style project file compile list for the new
  controller helper source files.

## Verification

- 2026-05-19: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors. The Release build refreshed
  `Assemblies/CeleTech_Shuttle.dll`.
- 2026-05-19: Confirmed the new controller helper files are present in the
  explicit project compile list.
- 2026-05-19: Scope check shows changed source is limited to
  `ShuttleController`, its tick partial, the new controller tick helpers, and
  the project file; Habitat, HolderLaunchTransfer, WeaponRuntime, ShieldVisual,
  and UI page source were not edited.
- 2026-05-19: Phase 3 cleanup confirmed
  `Core\ShuttleControllerTickPipeline.cs` and
  `Core\ShuttleControllerTickProfiler.cs` are already in the explicit project
  compile list.

## Smoke Test Checklist

- [ ] A newly created shuttle initializes runtime state on its first tick.
- [ ] Profile/runtime sync runs after assembly changes.
- [ ] External host sync runs after profile/runtime sync.
- [ ] Power demand collection runs before `powerSystem.Tick`.
- [ ] Module runtime tick runs after cargo broker and cold transfer service are
  prepared.
- [ ] LoadCargo read model cache is invalidated after module runtime tick.
- [ ] External runtime mass contribution cache is invalidated after module
  runtime tick.
- [ ] Power plant output is applied after module runtime tick.
- [ ] `runtimeState.NotifyTick` remains at the tail of the tick flow.
- [ ] Prisoner runtime tick remains before module runtime tick.
- [ ] Medical procedure tick remains before module runtime tick.
- [ ] Refrigerated cargo registry reconcile remains before cargo broker and cold
  transfer service build.
- [ ] Performance summary logs still honor `ShuttleDiagnosticGate` toggles and
  the 2500 tick window.
- [ ] Slow section diagnostics still appear in the developer diagnostics
  snapshot.
- [ ] Power demand runtime system metrics still aggregate by runtime system key.
- [ ] Launch, cargo, read-model, and command flows are unchanged by the tick
  split.

## Decision Log

- Prefer a nested pipeline helper inside the `ShuttleController` partial type so
  the split can access existing private controller seams without widening
  persisted state or cache fields.
- Keep runtime module dispatch in `ShuttleModuleRuntimeCoordinator` and
  `ShuttleRuntimeTickDispatcher`; this phase only moves the controller-level
  orchestration.
- Move the profiler to a top-level internal helper because it already owns its
  own metrics and implements the runtime/power-demand profile sink interfaces
  without needing controller private state.

## Outcome

- Phase 3 ShuttleController tick pipeline split is complete. The controller
  still owns persisted state and public/internal facades, while the extracted
  pipeline and profiler carry the existing tick orchestration and metrics logic.
