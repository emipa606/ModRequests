# Fire Control W1 ExecPlan

## Goal

Add per-weapon fire-control runtime state fields for future command/UI/runtime gating work.

## Scope

- Add fire-control mode and target-priority enums.
- Persist per-weapon fire-control link, mode, priority, and auto-fire enabled state.
- Sanitize loaded enum values.
- Do not change weapon runtime firing behavior, UI, commands, fire-control profile, module XML, Hull, MedicalBay, Cargo, or Launch.

## Progress

- [x] Inspect current ShuttleWeaponRuntimeState save/load and initialization shape.
- [x] Add weapon fire-control enums.
- [x] Add persisted W1 state fields and sanitize logic.
- [x] Build validation.
- [x] Content validation.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- New weapon runtime states default to `fireControlLinked = false`.
- `ManualOnly` is the default fire-control mode.
- `ClosestHostile` is the default target priority.
- `autoFireEnabled = true` is persisted now but will not affect actual firing until a later runtime gating phase.
- The weapon runtime save version is allowed to advance because this mod has no old save compatibility burden during development.

## Outcome

W1 is complete. Each weapon runtime state now persists fire-control link, mode,
target priority, and auto-fire preference values. These fields are intentionally
not consumed by weapon runtime behavior, UI, or commands yet.
