# Passenger Facility Admission Gate Fix

## Purpose / Big Picture

Replace the over-broad autonomous occupancy gate that disables every Habitat
and Mech Charger entry while any cargo remains in a transporter load plan.
Ordinary cargo loading must not prevent unrelated pawns from sleeping, dining,
recreating, or charging. A pawn that is itself assigned to the shuttle load
plan must still be prevented from entering a competing module holder.

Medical Bay and Prison Cell admission must use the same pawn-specific conflict
check at both validation and final holder-admission boundaries so a load plan
submitted while a pawn is en route cannot leave the vanilla manifest waiting
for a pawn moved into another holder.

## Scope

- Replace the shuttle-wide unfinished-load check with a pawn-specific boarding
  conflict policy.
- Read both durable held-passenger intent and vanilla queued/loaded passenger
  state through the controller and existing cargo backend seam.
- Apply the policy to Habitat sleep, dining, joy, and Mech Charger admission.
- Apply the policy to Medical Bay and Prison Cell admission validators.
- Recheck the policy immediately before Medical Bay and Prison Cell holder
  mutation.
- Add localized conflict text.
- Preserve all existing launch and holder-transfer safety gates.

## Non-Goals

- Do not change launch validation, launch handoff, holder export, rollback,
  restore, arrival, quarantine, or emergency recovery.
- Do not change transporter queue mutation or passenger boarding intent
  persistence.
- Do not add cargo manifest reservation for food, medicine, or surgery
  ingredients.
- Do not change the player-home onboard-facility setting.
- Do not change cargo withdrawal, refrigerated cargo, capacity, mass, or
  transaction behavior.
- Do not add UI layout or read-model features.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/PASSENGER_BOARDING_INTENT_EXECPLAN.md`
- `plans/P0_MANIFEST_DEATH_AND_HABITAT_AI_FIX_EXECPLAN.md`

## Architecture Constraints

- `ShuttleRuntimeState.PassengerBoardingIntents` remains the durable intent
  owner.
- Vanilla queue and transporter-holder truth remain behind the cargo backend.
- `ShuttleController` only coordinates a narrow read across runtime intent and
  the existing passenger boarding backend.
- Admission policies remain read-only.
- Medical Bay and Prison Cell holder mutation stays in their existing
  occupancy admission services.
- No new state bucket, persisted field, public API, or broad coordinator is
  introduced.

## Touched Files

- `plans/PASSENGER_FACILITY_ADMISSION_GATE_FIX_EXECPLAN.md`: active execution
  and verification record.
- `Source/AI/ShuttleAutonomousOccupancyPolicy.cs`: replaced by the
  pawn-specific facility admission policy.
- `Source/AI/ShuttlePassengerFacilityAdmissionPolicy.cs`: focused read-only
  boarding conflict policy.
- `Source/Core/ShuttleController.Cargo.cs`: narrow passenger-plan read method.
- `Source/AI/Habitat/HabitatUtility.cs`: pawn-specific admission checks.
- `Source/MechCharging/MechChargerAdmissionValidator.cs`: pawn-specific
  admission check.
- `Source/Medical/MedicalBayAdmissionValidator.cs`: patient-specific boarding
  conflict validation.
- `Source/Comps/MedicalBay/MedicalBayOccupancyAdmissionService.cs`: final
  pre-mutation conflict recheck.
- `Source/Prisoners/PrisonCellAdmissionValidator.cs`: prisoner-specific
  boarding conflict validation.
- `Source/Comps/PrisonCell/PrisonCellOccupancyAdmissionService.cs`: final
  pre-mutation conflict recheck.
- `Source/CMC_Shuttle_Extension.csproj`: replace the explicit compile include.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: localized conflict reason.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: localized conflict
  reason.

## Migration / Save-Load Risk

No save/load schema changes. Existing passenger boarding intent records,
transporter queues, holder records, runtime buckets, Scribe labels, Def names,
and launch manifests are unchanged.

## Implementation Plan / Milestones

### Milestone 1: Pawn-specific read boundary

- Add a controller read that reports whether one pawn is already represented
  by durable intent or the cargo backend passenger queue/holder.
- Replace the shuttle-wide policy with a focused admission policy.
- Verification: inspect that no queue or holder mutation occurs.

### Milestone 2: Facility admission integration

- Route Habitat and Mech Charger entry through the new policy.
- Add Medical Bay and Prison Cell validation plus final pre-holder checks.
- Verification: all facility call sites pass the exact pawn being admitted.

### Milestone 3: Localization and automated validation

- Add English and Simplified Chinese failure text.
- Run diff hygiene, Release build, and content validation.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

- Submit a cargo-only load plan with one distant item: unrelated colonists can
  enter Habitat sleep, dining, and joy.
- Repeat cargo-only loading with a low-energy mech: it can enter the shuttle
  charger.
- Select pawn A as a passenger while cargo remains: pawn A cannot start or
  finish entry into Habitat, Medical Bay, or another applicable holder; pawn B
  remains unaffected.
- Start a Medical Bay or Prison Cell carry job, then add that patient/prisoner
  to the passenger load plan while the carrier is en route: final holder
  admission refuses without losing or duplicating the pawn.
- Select a currently held Habitat/Medical/Prison/Mech occupant in the load
  plan and allow its supported natural completion path to run: existing
  durable intent and direct-transfer/fallback behavior remain intact.
- Launch with an incomplete cargo queue remains blocked.
- Complete or cancel the queue and verify launch, holder export, rollback, and
  arrival restore are unchanged.
- Save/load with active passenger intent and repeat the pawn-specific entry
  check.

## Progress

- [x] Root-cause and boundary audit completed.
- [x] Milestone 1: pawn-specific read boundary.
- [x] Milestone 2: facility admission integration.
- [x] Milestone 3: localization and automated validation.

## Surprises & Discoveries

- Medical Bay and Prison Cell did not use the broad load gate, but their final
  holder-admission services also did not coordinate with a passenger plan
  submitted while a pawn was en route.
- Existing `IShuttlePassengerBoardingBackend.ContainsPassenger` already reads
  both vanilla `leftToLoad` and the transporter holder, so no new reflection or
  queue access is needed.

## Decision Log

- Keep the independent incomplete-cargo launch validator unchanged.
- Use a positive, pawn-specific boarding conflict instead of inferring safety
  from whether any cargo remains.
- Recheck at the final Medical Bay and Prison Cell mutation seam to close the
  validation-to-commit race.
- Defer cargo-resource reservation because it is a separate cargo transaction
  design and is not required to fix facility admission.
- Reuse `IShuttlePassengerBoardingBackend.ContainsPassenger` rather than read
  `CompTransporter.leftToLoad` from the admission policy.
- Keep the controller addition to one read-only coordinator method; no new
  state owner or general facility manager was added.

## Outcome / Handoff

- Current state: implementation complete. Cargo-only load plans no longer
  disable Habitat or Mech Charger entry. A pawn represented by either durable
  held-passenger intent or the vanilla queue/holder is blocked from entering a
  competing Habitat, Mech Charger, Medical Bay, or Prison Cell holder.
  Medical Bay and Prison Cell perform a second check at their final admission
  mutation seam.
- Verification: `git diff --check` passed with line-ending notices only.
  Release build passed with 0 warnings and 0 errors. Content validation passed
  with 168 XML files, 384 concrete Def identities, 193 texture references,
  3335 English keys, 3335 Simplified Chinese keys, all required runtime assets,
  and 0 failures.
- Not run: the manual in-game matrix. Automated validation cannot simulate
  vanilla transporter Lord timing, a load plan submitted during an admission
  job, or held-passenger natural completion.
- Remaining risk: loaded food, medicine, and surgery ingredients are still
  consumable cargo without a launch-manifest reservation model. That behavior
  predates this fix and was deliberately not broadened into cargo transaction
  work.
