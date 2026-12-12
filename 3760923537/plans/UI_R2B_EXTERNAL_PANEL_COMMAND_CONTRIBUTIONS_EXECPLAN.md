# UI R2b External Panel Command Contributions ExecPlan

## Goal

Allow read-only third-party panel providers to declare command buttons for the right-side
External Modules host. The host owns button drawing and executes `ShuttleExternalCommand`
through the existing command boundary.

## Scope

This plan does:

- Add a public command contribution DTO and sink interface.
- Extend panel providers with `CollectCommands`.
- Add a provider base class with no-op defaults.
- Add an internal command sink that filters owner/runtime-safe contributions.
- Guard provider command collection.
- Draw provider-declared buttons in the core-owned right-side host.
- Update the runtime skeleton sample with a command contribution and handler.

This plan does not:

- Give providers an `IShuttleCommandExecutor`.
- Give panel contexts writable state.
- Execute commands directly from provider code.
- Add independent windows, arbitrary Rect injection, complex panel selector, or runtime profiling.

## Progress

- 2026-05-14: Started UI R2b after core-owned Enable/Disable controls.
- 2026-05-14: Added public command contribution sink, contribution DTO, and provider base class.
- 2026-05-14: Added internal command sink with owner filtering, duplicate local-key handling, and stable ordering.
- 2026-05-14: Guarded provider `CollectCommands` and rendered host-owned command buttons in the right-side panel command strip.
- 2026-05-14: Updated the third-party runtime skeleton with a panel command contribution and writable command handler example.
- 2026-05-14: Completed UI-R2b closeout: command sink warnings are once-only for invalid contributions, provider comments now describe command contributions, and host command buttons are disabled when the command executor is unavailable.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-14: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after closeout fixes; passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Provider buttons are declaration-only. The host validates and executes `ShuttleExternalCommand`.
- 2026-05-14: Disabled external runtimes may still expose provider commands; provider contribution `Enabled` and command handler validation decide availability.
- 2026-05-14: Contributions whose command key is not owned by the provider owner are rejected in the UI sink before the command adapter's runtime owner checks.

## Outcome

- UI-R2b command contribution flow is implemented and validated.
- UI-R2b closeout hardening is complete.
- Providers still receive no executor and no writable panel state; writable state is available only inside registered external command handlers.
