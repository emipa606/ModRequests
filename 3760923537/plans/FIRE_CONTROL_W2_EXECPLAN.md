# Fire Control W2 ExecPlan

## Goal

Add weapon fire-control commands and route them through the existing shuttle command boundary into the weapon runtime command service.

## Scope

- Add commands for fire-control link, fire-control mode, target priority, and auto-fire enabled state.
- Route the new commands through `ShuttleWeaponCommandHandler`.
- Add coordinator and weapon command service methods that update `ShuttleWeaponRuntimeState` through its W1 setters.
- Do not change weapon firing behavior, automatic target acquisition, UI, read models, fire-control hardware/profile, Hull, MedicalBay, Cargo, or Launch.

## Progress

- [x] Inspect current weapon command boundary.
- [x] Add W2 weapon fire-control commands.
- [x] Add handler and coordinator routing.
- [x] Add runtime weapon command service mutations.
- [x] Add command result translations.
- [x] Build validation.
- [x] Content validation.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- W2 intentionally does not check `FireControlProfile.HasFireControlRadar`; W3 runtime gating and W4 UI affordances will handle hardware availability.
- Commands mutate W1 runtime state only and do not clear targets, warmup, cooldown, or hidden weapon runtime internals.
- `ShuttleCommandResult` has no separate UI-refresh flag; these runtime-only commands use the existing success result and do not mark `ProfileChanged`.

## Outcome

W2 is complete. Weapon fire-control link, mode, target priority, and auto-fire
commands now route through the existing command handler, module runtime
coordinator, and weapon runtime command service into the W1 runtime state
setters. No weapon firing, target acquisition, UI, or fire-control radar gating
behavior was changed.
