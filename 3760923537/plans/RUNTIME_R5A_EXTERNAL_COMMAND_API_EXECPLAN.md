# Runtime R5a External Command API ExecPlan

## Goal

Add the first command boundary for external runtime systems, starting with a main-mod-owned
enable/disable command for an external runtime attached to a module instance.

## Scope

This plan does:

- Add an internal enabled flag in the main-mod-owned external runtime state envelope.
- Make the external runtime adapter respect disabled external runtime state for runtime,
  launch validation, power demand, and removal validation.
- Add a built-in command and handler for setting the external runtime enabled flag.
- Add a public external command API and internal command registry for future third-party
  module panel controls.

This plan may:

- Add a guarded internal adapter for public `ShuttleExternalCommand` if the existing command
  context can provide a safe module/state/power boundary.

This plan does not:

- Add UI pages, module cards, right-side panel host, or custom windows.
- Expose `ShuttleController`, `ShuttleRuntimeState`, `ShuttleAssemblyState`,
  `IShuttleModuleRuntimeSystem`, or `IShuttleModuleRuntimeState`.
- Allow external commands to mutate `AssemblyState` or other mods' runtime state.

## Progress

- 2026-05-14: Started R5a after R1-R4 runtime API, execution, launch hooks, and diagnostics.
- 2026-05-14: Added external runtime enabled state key and internal utility. Missing key defaults to enabled.
- 2026-05-14: Updated the external runtime adapter so disabled external runtimes skip Tick, power demand, launch validation, launch success, arrival, and removal blockers while preserving state.
- 2026-05-14: Added `SetExternalRuntimeEnabledCommand` and handler, and registered the handler in the controller command dispatcher.
- 2026-05-14: Added public external command API types and static registration facade.
- 2026-05-14: Added internal external command registry with duplicate first-wins behavior.
- 2026-05-14: Added guarded `ExternalShuttleCommandHandlerAdapter` for registered `ShuttleExternalCommand` execution.
- 2026-05-14: Added command-boundary documentation for future UI/router usage.
- 2026-05-14: R5a closeout fixed disabled-state check order so Tick and OnArrived still prepare Initialize/Migrate before skipping external hooks.
- 2026-05-14: R5a closeout added adapter-local enabled helper, strengthened external command owner validation after runtime registration lookup, and trimmed/skipped blank argument keys.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-14: R5a closeout build after disabled-state and command-boundary fixes passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Disabled external runtime state pauses runtime participation but does not delete or clear the external state envelope.
- 2026-05-14: `Reconcile` still prepares Initialize/Migrate before checking disabled state so the envelope remains schema-current.
- 2026-05-14: `OnInstalled` and `OnRemoved` still call the external runtime while disabled because they are lifecycle notifications and give the runtime a cleanup opportunity.
- 2026-05-14: Third-party commands can only target runtime keys owned by the same owner package prefix as the registered command key.
- 2026-05-14: External commands can write only their own key-value external runtime state and may consume stored shuttle energy through the provided delegate.
- 2026-05-14: `ShuttleExternalCommand` preserves null argument values but trims nonblank argument keys without lower-casing.

## Outcome

- R5a command infrastructure is implemented and validated.
- No UI pages, card rendering, right-side panel host, or custom window routing were added.
