# UI R1b External Module Panel Provider ExecPlan

## Goal

Allow third-party mods to register read-only panel providers for external runtime modules.
The provider can draw only inside the right-side External Modules host and receives only
detached module info plus a read-only runtime state reader.

## Scope

This plan does:

- Add a public UI facade and read-only panel provider contract.
- Add an internal panel provider registry and exception guard.
- Extend external-module UI read models with panel availability.
- Build read-only panel contexts through the internal UI read port.
- Render a selected provider panel inside the existing External Modules right-side host.

This plan does not:

- Add buttons or command UI.
- Provide writable runtime state to panels.
- Execute `ShuttleExternalCommand`.
- Allow third-party mods to open windows through the UI API.
- Expose `ShuttleController`, `ShuttleRuntimeState`, `ShuttleAssemblyState`, or live modules.
- Allow arbitrary third-party Rect injection into the main control page.

## Progress

- 2026-05-14: Started UI R1b after UI R1a read model and host skeleton validation.
- 2026-05-14: Added public `ShuttleUIAPI` and read-only `IShuttleExternalModulePanelProvider` contract.
- 2026-05-14: Added internal panel provider registry, context factory, and exception guard with session disable threshold.
- 2026-05-14: Extended external-module UI read models with panel availability and wired the right-side host to the first matching provider.
- 2026-05-14: Updated the third-party runtime skeleton sample with a read-only alien scanner panel provider.
- 2026-05-14: Completed UI-R1b closeout: `ShuttleUIAPI` now catches unexpected registration exceptions, panel providers are restricted to same-owner runtime keys, and guarded drawing restores GUI matrix and text word-wrap state.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-14: Re-ran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` after closeout fixes; passed with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Provider availability in `ExternalModuleUIReadModel` is based on registry/runtime-key matching only; `CanShow` is evaluated only while drawing the selected right-side host.
- 2026-05-14: UI-R1b supports a single selected panel by sorted full panel key. Multi-provider selector and command buttons remain future UI-R2 work.
- 2026-05-14: Panel contexts use `ExternalRuntimeStateReader`, not the writable store, so launch/control UI panels cannot write external runtime state through this API.
- 2026-05-14: UI-R1b rejects cross-owner panel/runtime binding. Compatibility panels for other mods require a future explicit compatibility API.

## Outcome

- UI-R1b read-only provider registration, availability, context creation, guarded drawing, and sample documentation are implemented and validated.
- UI-R1b closeout hardening is complete: facade registration is non-throwing, cross-owner runtime keys are rejected, and provider GUI state changes are contained.
- No buttons, command UI, writable state, third-party window opening API, or free-form main-page injection were added.
