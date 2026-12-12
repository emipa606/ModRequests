# Fire Control W3 ExecPlan

## Goal

Make shuttle weapon runtime firing behavior obey per-weapon fire-control state, shared fire-control radar capability, fire-control mode, auto-fire preference, and target priority.

## Scope

- Gate automatic target acquisition with `FireControlLinked`, `AutoFireEnabled`, fire-control radar profile support, weapon `canAutoFire`, and fire-control mode.
- Preserve manual forced-target firing without fire-control radar except when hold-fire or offline blocks firing.
- Add simple pawn-only target priority ordering for automatic acquisition.
- Keep UI, read models, commands, FireControlProfile, Hull, MedicalBay, Cargo, and Launch unchanged.

## Progress

- [x] Inspect current weapon runtime target flow.
- [x] Adjust hold-fire runtime state behavior to preserve forced targets.
- [x] Add fire-control runtime gating.
- [x] Add target priority ordering and point-defense radius filtering.
- [x] Build validation.
- [x] Content validation.
- [x] W3 fallback revision: allow explicitly configured close-defense weapons to use basic AutoDefense without Fire Control Core.
- [x] W3 fallback revision build validation.
- [x] W3 fallback revision content validation.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- PASS: W3 fallback revision `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: W3 fallback revision `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- W3 only reads `profile.FireControl`; scanner/navigation-computer requirements remain TODO until a stable capability profile exists.
- Point defense targets pawn threats only in this phase; projectile interception and building targets are out of scope.
- Verb reset is avoided while blocking fire because RimWorld `Verb.Reset()` also clears the cast-complete callback used by the hidden shuttle gun binding.
- Basic no-core auto-defense is opt-in per weapon module and only works in `AutoDefense`; `PointDefense` remains tied to advanced fire-control capability.
- The fallback range limits automatic acquisition/continued auto targets only. Player forced targets remain independent of Fire Control Core and use normal weapon validation.

## Outcome

W3 was completed with advanced fire-control gating, then revised to add a
limited fallback for close-defense weapons without Fire Control Core. Advanced
AutoDefense/PointDefense still use the FireControl profile when a radar link is
available; otherwise only modules with `canAutoFireWithoutFireControl` can run
basic pawn-only AutoDefense inside their configured fallback range. Forced
targets remain usable without radar or fire-control link unless hold-fire or
offline mode blocks firing.
