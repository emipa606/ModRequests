# Holder Occupant Exit Polish ExecPlan

## Scope

Improve holder occupant exit behavior after the holder-transfer work:

1. Medical Bay patients should leave automatically once they no longer need the
   bay.
2. V2 should expose narrow single-occupant leave actions for held pawns/mechs
   where the holder already supports safe ejection semantics.
3. Add comments only around non-obvious safety boundaries introduced or touched
   by this task.

## Non-Goals

- Do not rewrite Habitat, MedicalBay, or MechCharger holder internals.
- Do not bypass command/service boundaries from UI.
- Do not change launch transfer transaction behavior.
- Do not add new medical treatment or charging gameplay.
- Do not add broad project-wide comment churn.

## Plan

1. Audit existing Habitat auto-completion and ejection paths, MedicalBay patient
   health checks, and MechCharger full-charge ejection.
2. Add or reuse command/service methods for single occupant ejection.
3. Wire V2 Crew/Medical pages through routers to command boundary.
4. Add MedicalBay auto-leave when a contained patient no longer needs admission.
5. Add targeted comments at new safety boundaries.
6. Build and verify.

## Progress

- 2026-05-06: Started audit.
- 2026-05-06: Added single Habitat occupant and mech charging bay eject commands
  through command/service boundaries.
- 2026-05-06: Added conservative Medical Bay auto-discharge for stable, mobile
  contained patients.
- 2026-05-06: Wired V2 Crew card remove buttons for cargo, Habitat, Medical Bay,
  and mech charging bay sources.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed.
- XML parse check for `Languages` and `Defs` passed.
- `git diff --check` reported only existing CRLF-normalization warnings.

## Decision Log

- Comments were limited to new safety boundaries: Medical Bay auto-discharge and
  unclassified Habitat holder fallback. No broad comment churn was added.
- Medical Bay auto-discharge intentionally requires stable vitals, no bleeding,
  no untended tendable hediffs, no infection-like hediffs, no major injury, and
  safe movement/consciousness thresholds.

## Outcome

- Pending manual in-game check.
