# Fire Control W4 ExecPlan

## Goal

Expose weapon fire-control runtime state on the V2 Defense Page and route fire-control UI actions through the W2 command boundary.

## Scope

- Extend weapon bay and defense page read models with fire-control link, mode, priority, auto-fire, availability, and unavailable reason fields.
- Wire the existing Defense Page fire-control button to toggle `FireControlLinked`.
- Add a small fire-control settings menu for mode, target priority, and auto-fire.
- Do not change W3 runtime targeting/firing behavior, FireControlProfile, Hull, MedicalBay, Cargo, or Launch.

## Progress

- [x] Inspect current Defense Page weapon read model and button layout.
- [x] Extend weapon control read model.
- [x] Extend Defense Page entry model and tooltip/status text.
- [x] Add Defense action router methods for W2 commands.
- [x] Wire button and settings FloatMenu.
- [x] Add translations.
- [x] Build validation.
- [x] Content validation.
- [x] Revise fire-control link semantics so `FireControlLinked` means player permission, while effective linking depends on radar and weapon support.
- [x] Split fire-control mode and target-priority UI into separate controls.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- PASS after semantic correction: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS after semantic correction: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- UI continues to mutate weapon state only through commands.
- W4 does not add scanner/navigation UI gating because W3 intentionally leaves those requirements as a later capability-profile task.
- W2 fire-control commands remain internal; V2 UI is in the same assembly and can instantiate them without widening the public API.
- Defense summary wording uses "linked fire control" / "接入火控" because the metric counts weapons currently linked to fire control, not generic online fire-control hardware.
- Development saves are intentionally not migrated. New weapon runtime defaults are allowed to change to fire-control permitted, auto-defense, closest hostile, and auto-fire enabled.
- `FireControlLinked` now represents player permission to link, not actual radar-backed linkage. UI and runtime derive effective linkage from player permission, fire-control radar profile, and weapon `canAutoFire`.

## Outcome

W4 completed. The Defense Page now surfaces per-weapon fire-control link, mode, target priority, auto-fire state, availability, and unavailable reasons through read models. The existing fire-control button toggles `FireControlLinked` through the W2 command boundary, and the new settings FloatMenu routes mode, priority, and auto-fire changes through commands. The Defense summary copy was corrected to "linked fire control" / "接入火控". W3 runtime targeting logic was not changed in this phase.

Follow-up semantic correction completed. New weapon runtime state now defaults to player-permitted fire control, `AutoDefense`, `ClosestHostile`, and auto-fire enabled. Runtime automatic fire uses effective linkage: player permission plus radar profile plus weapon `canAutoFire`. Defense UI now labels the toggle as enable/disable fire control and separates fire-control mode from target priority menus. No old development save migration was added.
