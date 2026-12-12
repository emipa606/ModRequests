# Medical Bay Cargo Medicine Source Design

Status: M5C.3.1 loaded-cargo Medicine UI text polish. Formal medicine-mode Medical Bay Tend uses doctor inventory first and loaded cargo second, and the panel text now reflects that loaded cargo Medicine is usable by the available-medicine Tend mode.

Date: 2026-04-30

Scope:

- Design how doctor-assisted Medical Bay tending can use real Medicine loaded in shuttle cargo.
- Confirm where real loaded cargo Things live in the current backend.
- Define a narrow future source interface and rollback model.
- Do not add formal UI buttons, JobDefs, JobDriver modes, cargo medicine consumption, Tend quality bonus, Harmony patches, stabilization, launch transfer, launch blocker changes, Habitat changes, or direct hediff mutation.

## Current Baseline

Implemented treatment baseline:

- Medical Bay holder-contained patients can be treated by a selected doctor through vanilla `TendUtility.DoTend`.
- `CT_Shuttle_TendMedicalBayPatient` performs explicit no-medicine Tend.
- `CT_Shuttle_TendMedicalBayPatientWithMedicine` uses available real Medicine: assigned doctor's inventory first, then loaded shuttle cargo.
- One doctor Tend job now loops through multiple vanilla-style Tend rounds until no untended tendable hediff remains or a stop condition fires.
- Each medicine-backed round consumes at most one Medicine.
- Doctor-inventory stacks greater than one use `SplitOff(1)` plus recovery protection for unconsumed split items.
- Patient medical care policy is respected for doctor-inventory and loaded cargo Medicine.

Still excluded:

- Patient inventory medicine.
- Map stockpile medicine.
- Pending load queue medicine.
- Medical Bay Tend quality bonus.
- Harmony patches.
- Surgery.
- Stabilization tick.
- Automatic treatment.
- Medical Bay launch transfer policy.

## Cargo Medicine Definition

Medical Bay cargo medicine means:

- A real `Medicine` Thing.
- Currently loaded in the shuttle cargo backend.
- Held by a loaded cargo holder such as a `CompTransporter` direct held ThingOwner.
- Allowed by the contained patient's current medical care policy.
- Still alive, not destroyed, and with `stackCount > 0` at the instant a Tend round tries to take it.

Medical Bay cargo medicine must not mean:

- Medicine in `CompTransporter.leftToLoad`.
- Medicine visible only in a load-cargo selection or pending queue.
- Medicine on the map in a stockpile.
- Medicine represented only by an abstract resource count.
- Medicine generated or spawned by the Medical Bay.

Reason: `TendUtility.DoTend(doctor, patient, medicine)` requires a real `Medicine` Thing argument. An abstract count cannot safely carry vanilla medicine quality, stack ownership, destruction, rollback, or modded medicine behavior.

## Current Cargo Storage Finding

Observed current cargo code:

- `VanillaTransporterCargoBackend` is the cargo boundary used by UI, launch, and module services.
- `VanillaTransporterAdapter.ResolveTransportersForLaunch(host)` resolves the current vanilla `CompTransporter` group.
- Loaded cargo truth is held by each transporter's `innerContainer` / `GetDirectlyHeldThings()`.
- Pending load truth is held separately in `CompTransporter.leftToLoad`.
- `CargoSnapshotBuilder` reads `innerContainer` and `leftToLoad` into `ShuttleCargoSnapshot`, but the snapshot is display-only and explicitly not cargo ownership truth.
- `IShuttleCargoResourceBroker` exposes `CountAvailable`, `TryConsume`, and `TryTransferTo` by `ThingDef` and count. That is useful for abstract module consumption/transfer, but it does not choose or preserve a specific real Medicine Thing for `TendUtility`.
- `ShuttleHabitatFoodSource` is the closest existing pattern: it scans loaded transporter contents only, takes a real Thing into a destination, and returns a transaction handle that can commit or roll back.

Conclusion:

- The real loaded cargo Medicine storage location is the resolved `CompTransporter` direct held ThingOwner / `innerContainer`.
- Snapshots are not acceptable for mutation.
- The existing cargo resource broker is too abstract for Medical Bay Tend medicine.
- A Medical Bay cargo medicine source should be a narrow service that internally scans loaded transporter containers and returns a one-Medicine transaction handle.

## M5C.1 Read-Only Listing Checkpoint

Implemented as read-only listing only:

- `IShuttleMedicalSupplySource` exposes `ListLoadedMedicineForPatient(...)`.
- `ShuttleLoadedCargoMedicineSupplySource` scans resolved `CompTransporter.GetDirectlyHeldThings()` / loaded contents.
- `ShuttleMedicineSupplyReadModel` carries medicine def, defName, label, stack count, potency, medCare allowed flag, source label, and source thing ID for diagnostics.
- `ShuttleMedicalBayReadModel` now includes loaded cargo medicine stack/total counts and a display-only summary.
- Each `ShuttleMedicalPatientReadModel` includes the count of loaded cargo Medicine currently allowed by that patient's medical care policy.
- The Medical Bay panel displays loaded cargo medicine totals and per-patient allowed counts.

Still not implemented by M5C.1:

- No cargo medicine withdrawal.
- No cargo medicine reservation.
- No `SplitOff` or cargo `Take`.
- No cargo medicine consumption.
- No cargo medicine Tend job mode.
- No cargo medicine Tend button.
- No DevMode cargo Tend spike.

M5C.1 patient medCare behavior:

- If `patient != null` and `patient.playerSettings != null`, loaded Medicine rows set `AllowedByPatientMedCare` through `MedicalCareUtility.AllowsMedicine(patient.playerSettings.medCare, medicine.def)`.
- If `patient == null`, the source still lists loaded Medicine for shuttle-level totals, but `AllowedByPatientMedCare` is `false` because there is no patient policy context.
- The source never modifies patient medical care policy.

## M5C.2 DevMode-Only Loaded Cargo Medicine Tend Spike

Implemented as a DevMode-only spike, not formal gameplay:

- `ShuttleLoadedCargoMedicineSupplySource.TryTakeOneLoadedMedicineForPatient(...)` takes exactly one allowed Medicine from loaded cargo.
- `IShuttleMedicalSupplyWithdrawal` records the selected real Medicine, source label, source thing ID, taken thing ID, source stack count before, and current source stack count.
- `MedicalBayTreatmentService.TryTendContainedPatientWithLoadedCargoMedicineForSpike(...)` is the only new Tend caller for this path.
- `ShuttleMedicalBayFloatMenuUtility` adds a `[DEV] Tend contained MedicalBay patient with loaded cargo medicine spike` option only when `Prefs.DevMode` is true.

Cargo source rules verified by code structure:

- The spike scans only resolved `CompTransporter.GetDirectlyHeldThings()` loaded contents.
- It does not scan `leftToLoad`.
- It does not scan map stockpiles.
- It does not use `ShuttleCargoSnapshot`.
- It does not use `IShuttleCargoResourceBroker` or abstract cargo resource counts.
- It respects patient medical care policy with `MedicalCareUtility.AllowsMedicine(...)`.
- It chooses allowed Medicine by potency first, then deterministic label/source ID.

One-medicine transaction behavior:

- The source removes one Medicine from loaded cargo with owner-aware `ThingOwner.Take(..., 1)`, which is the cargo-container-safe one-item split/take path.
- If the loaded stack was greater than one, the source cargo stack remains loaded with one fewer item and the taken Medicine has `stackCount == 1`.
- If the loaded stack was exactly one, the real Medicine Thing is removed from cargo and can be rolled back to the same cargo owner.
- `CompTransporter.Notify_ThingRemoved(...)` is called after a successful take.
- Failure rollback order is original cargo container, doctor inventory, shuttle-near drop, then doctor-near drop.
- Returning to the original cargo container calls `CompTransporter.Notify_ThingAdded(...)`.

Spike treatment behavior:

- The service validates the contained patient, selected doctor, shuttle, power, tendable state, and treatment reservation conflicts through the existing treatment context.
- It calls one `TendUtility.DoTend(doctor, containedPatient, loadedCargoMedicine)`.
- On success, it checks that the patient still remains in the Medical Bay holder and that tended/untended state changed.
- On failure, exception, no state change, or patient invalidation, it rolls back or drops any unconsumed Medicine.
- Logs include medicine def, source label, source thing ID, taken thing ID, source stack before/current, medicine stack/destroyed state, patient held state, and patient spawned state.

Still not implemented by M5C.2:

- No formal cargo medicine JobDef.
- No regular Medical Bay UI cargo medicine button.
- No Tend loop integration for cargo medicine.
- No cargo medicine reservation beyond the one spike take.
- No cargo medicine use outside DevMode.
- No changes to no-medicine or doctor-inventory Medicine formal jobs.

## M5C.3 Formal Loaded Cargo Medicine Integration

Implemented as formal medicine-mode gameplay:

- `CT_Shuttle_TendMedicalBayPatientWithMedicine` keeps the existing JobDef and JobDriver, but its meaning is now "Tend with available Medicine."
- Each Tend round still waits vanilla-style duration before calling `MedicalBayTreatmentService`.
- Each Tend round re-selects Medicine immediately before Tend.
- Source priority is fixed:
  1. assigned doctor's inventory Medicine,
  2. loaded cargo Medicine already held by resolved `CompTransporter.GetDirectlyHeldThings()`.
- If both sources lack Medicine allowed by the contained patient's medical care policy, the medicine-mode job stops and reports unavailable medicine.
- The medicine-mode job does not automatically fallback to no-medicine Tend. `CT_Shuttle_TendMedicalBayPatient` remains the separate explicit no-medicine job.

Formal cargo source rules:

- The cargo source uses only real loaded `Medicine` Things.
- The cargo source does not scan `CompTransporter.leftToLoad`.
- The cargo source does not scan map stockpiles.
- The cargo source does not use `ShuttleCargoSnapshot`.
- The cargo source does not use `IShuttleCargoResourceBroker` or abstract cargo resource counts.
- The cargo source respects patient medical care policy through `MedicalCareUtility.AllowsMedicine(...)`.
- Allowed loaded cargo Medicine candidates are sorted by `StatDefOf.MedicalPotency`, then deterministic label/source tie-breaks.

Formal one-Medicine transaction behavior:

- `ShuttleLoadedCargoMedicineSupplySource.TryTakeOneLoadedMedicineForPatient(...)` withdraws exactly one Medicine through the same `IShuttleMedicalSupplyWithdrawal` handle proven by M5C.2.
- Loaded cargo stacks larger than one are reduced by exactly one item for the current Tend round.
- If vanilla Tend consumes/destroys the one Medicine, the withdrawal is committed.
- If Tend throws, fails, invalidates the patient, or leaves no Tend state change, the withdrawal rolls back to original cargo, then doctor inventory, then shuttle-near drop, then doctor-near drop.
- If successful Tend leaves the withdrawn cargo Medicine alive, unheld, and unspawned, the service recover-guards it through the withdrawal fallback instead of only logging.

Still not added by M5C.3:

- No cargo Medicine reservation at job assignment time.
- No cargo Medicine UI button separate from the existing medicine-mode Tend button.
- No pending-load or stockpile medicine.
- No abstract cargo resource consumption.
- No Medical Bay Tend quality bonus.
- No Harmony patch.
- No surgery or stabilization.
- No automatic treatment or WorkGiver.
- No launch blocker or Habitat behavior change.

## M5C.3.1 Loaded Cargo Medicine UI Text Polish

Implemented as text and documentation polish only:

- The Medical Bay panel no longer displays the old read-only / not-yet-usable cargo medicine notice.
- The panel now states that loaded cargo medicine can be used by "Tend with available medicine" and that doctor inventory medicine is used first.
- The stale `CT_Shuttle_MedicalBay_CargoMedicineNotYetUsable` text was reworded to avoid misleading future reuse, while the panel uses the new `CT_Shuttle_MedicalBay_CargoMedicineUsableNotice` key.

No behavior changed:

- Medicine source priority remains doctor inventory first, loaded cargo second.
- Pending load queues, map stockpiles, cargo snapshots, and abstract cargo resource counts remain forbidden.
- No Tend quality bonus, Harmony patch, surgery, stabilization, automatic treatment, launch blocker change, or Habitat behavior change was added.

## Medicine Source Priority

Recommended formal priority:

1. Doctor inventory Medicine.
2. Loaded shuttle cargo Medicine.
3. No-medicine Tend only when the player selected a no-medicine job/mode.

Rationale:

- Doctor inventory mirrors vanilla doctor tending expectations and has already been proven stable.
- Loaded cargo is the next safest shuttle-owned source because it is already inside the shuttle and behind the cargo backend boundary.
- Map stockpiles should not be searched automatically because that would cross into vanilla hauling/reservation/workgiver behavior and could silently steal colony supplies from outside the shuttle.
- Pending load queues should not be used because they represent intent to load, not cargo actually onboard.
- No-medicine fallback must remain explicit. A medicine-mode job should not silently switch to no-medicine when cargo medicine runs out unless a future UI mode says so.

## Recommended Interface

Add a Medical-specific narrow source in a later implementation milestone:

```csharp
internal interface IShuttleMedicalSupplySource
{
    bool CanListLoadedMedicine(ThingWithComps shuttleHost);

    bool TryFindBestLoadedMedicine(
        ThingWithComps shuttleHost,
        Pawn patient,
        out ShuttleMedicalSupplyCandidate candidate,
        out string failReason);

    bool TryBeginLoadedMedicineWithdrawal(
        ThingWithComps shuttleHost,
        Pawn patient,
        string reason,
        out ShuttleMedicalMedicineWithdrawal withdrawal,
        out string failReason);
}
```

Recommended candidate fields:

- `ThingDef MedicineDef`
- `string Label`
- `float MedicalPotency`
- `int StackCount`
- `int TransporterIndex`
- `int ThingIDNumber`
- `string SourceLabel`

Recommended withdrawal handle:

- `Medicine Medicine`
- `ThingDef MedicineDef`
- `int Count`
- `CompTransporter SourceTransporter`
- `ThingOwner SourceContents`
- `ThingWithComps ShuttleHost`
- `bool IsCommitted`
- `bool IsRolledBack`
- `TryCommitConsumedOrAccepted()`
- `TryRollbackToCargoThenDoctorThenDrop(Pawn doctor)`

Important boundary:

- UI and JobDrivers should not access `CompTransporter`, `innerContainer`, or `leftToLoad` directly.
- `MedicalBayTreatmentService` should be the only Tend mutation boundary.
- The future source service can live beside cargo/Habitat source services and internally use the cargo backend to resolve transporters.

## Acquisition And Transaction Design

Per Tend round:

1. JobDriver waits one vanilla-style Tend duration.
2. JobDriver calls `MedicalBayTreatmentService` for one Tend round.
3. Service validates doctor, patient, holder containment, shuttle power, treatment reservation, and remaining untended tendable hediffs.
4. If the selected mode allows cargo medicine, service first tries doctor inventory medicine.
5. If no allowed doctor inventory Medicine exists, service asks `IShuttleMedicalSupplySource` for one loaded cargo Medicine.
6. The source scans only loaded transporter contents.
7. The source chooses one allowed Medicine candidate.
8. The source takes exactly one Medicine Thing out of loaded cargo and returns a withdrawal handle.
9. Service calls `TendUtility.DoTend(doctor, containedPatient, withdrawal.Medicine)`.
10. If Tend succeeds and vanilla consumes/destroys the Medicine, the withdrawal is committed as consumed.
11. If Tend succeeds but the Medicine remains alive and unowned, the service logs/recover-guards as in M5D.2.4.1.
12. If Tend fails, throws, or patient containment is invalid after Tend, rollback runs:
    - first to the original cargo container,
    - then to doctor inventory,
    - then drop near the shuttle if possible,
    - then drop near the doctor if the shuttle map/cell is unavailable.

The service should not take cargo Medicine before the wait. That avoids stranded split cargo when a job is interrupted during the wait.

## Stack Count Strategy

Cargo Medicine must follow the same one-unit rule as doctor inventory:

- If the loaded cargo stack has `stackCount == 1`, take that real Medicine Thing.
- If the loaded cargo stack has `stackCount > 1`, use `SplitOff(1)` or `ThingOwner.Take(thing, 1)` to produce a one-count Medicine.
- Never pass an entire stack to `TendUtility.DoTend`, even though vanilla decrements stacks correctly, because Medical Bay rollback semantics should stay explicit and one-item scoped.

Success:

- Vanilla `DoTend` may destroy the one-count Medicine.
- If it is destroyed, the withdrawal commits as consumed.
- If it remains in a valid holder or spawned state, do not duplicate or destroy it.
- If it remains alive, unheld, and unspawned after successful Tend, recover it and log in DevMode.

Failure or exception:

- If the one-count Medicine is not consumed, return it to `SourceContents` and call `SourceTransporter.Notify_ThingAdded(...)`.
- If cargo return fails, try doctor inventory.
- If doctor inventory fails, drop near the shuttle.
- If shuttle drop fails, drop near the doctor.
- Never silently swallow Medicine.

## MedCare Policy

Cargo Medicine must respect the contained patient's medical care policy:

- Use `patient.playerSettings.medCare`.
- Filter candidates with `MedicalCareUtility.AllowsMedicine(patient.playerSettings.medCare, medicine.def)`.
- If patient settings are missing or policy cannot be read, treat cargo Medicine as not allowed and leave no-medicine as the explicit fallback choice.
- Do not modify the patient's medical care policy.

Selection ordering:

1. Filter out destroyed, invalid, non-Medicine, zero-stack, and policy-disallowed candidates.
2. Prefer higher `StatDefOf.MedicalPotency` among allowed candidates.
3. Tie-break by deterministic label/defName and transporter order.

If doctor inventory and cargo both have allowed Medicine:

- The recommended source priority still chooses doctor inventory first.
- Within each source, use potency ordering.
- A later UI polish can display both source summaries, but treatment should not mix sources within a single Tend round.

## Reservation And Concurrency

Existing patient reservation:

- The contained patient remains locked by `CompShuttleMedicalBayOccupancy` treatment reservation.
- One patient can be tended by only one doctor at a time.

Cargo Medicine reservation:

- Do not reserve cargo Medicine at job assignment time.
- Re-select and take one Medicine immediately before each Tend round after the wait.
- This keeps the reservation window short and avoids medicine being held during interrupted waits.

Multiple doctors:

- If future Medical Bay slots allow two doctors tending different patients, both jobs may race for cargo Medicine.
- RimWorld jobs run on the main thread, so the actual take operation is effectively serialized.
- The first service call that takes one Medicine removes it from loaded cargo.
- The second service call must re-scan current loaded cargo and either choose another Medicine or fail/stop cleanly.

Cargo changed before Tend:

- If the previously displayed candidate is gone when the Tend round starts, the source re-scans.
- If no allowed Medicine remains, a medicine-required cargo mode stops with a clear failure reason.
- It must not fallback to no-medicine unless the player chose a mode that explicitly allows fallback.

Future cargo reservation option:

- If UI later needs to reserve a specific Medicine before a long operation, add a cargo reservation token in the medical supply source, not in UI or JobDriver.
- The token should be invalidated by cargo unload, launch handoff, save/load reconciliation, or stack destruction.

## Launch, Eject, And Holder Boundaries

Cargo medicine support must not change Medical Bay launch policy:

- Patients inside the Medical Bay still block launch.
- Cargo medicine availability does not imply patients can launch while held.
- No launch transfer policy is added by M5C.

Eject boundaries:

- Patient eject does not move or consume cargo Medicine.
- If patient eject happens before a cargo Medicine Tend round, the job stops and no cargo Medicine should be taken.
- If eject happens after a cargo Medicine was taken but before Tend completes, rollback returns/drops the unconsumed Medicine and the patient remains governed by the eject path.

Cargo failure boundaries:

- Cargo medicine selection failure must not eject the patient.
- Cargo rollback failure must not delete the patient.
- Cargo medicine must not be converted into patient inventory unless rollback explicitly uses doctor inventory as a fallback after cargo return fails.

## Dev-Only Spike Recommendation

M5C.0 does not need a C# spike because current code inspection already identifies the real cargo holder and the existing Habitat food withdrawal pattern. If a runtime spike is desired, make it M5C.2 and keep it DevMode-only.

Dev-only spike shape:

- `Prefs.DevMode` only.
- Selected spawned doctor right-clicks shuttle.
- Menu lists contained Medical Bay patients with untended tendable hediffs.
- Spike searches loaded cargo Medicine only.
- Spike takes exactly one allowed Medicine from loaded cargo.
- Spike calls one `TendUtility.DoTend(doctor, containedPatient, medicine)` through `MedicalBayTreatmentService`.
- Spike logs:
  - medicine defName,
  - transporter index,
  - source stack before/after,
  - withdrawal stack before/after,
  - holding owner before/after,
  - medicine destroyed state,
  - patient still held/spawned state,
  - rollback result if failure.
- Spike must not add formal UI buttons, formal JobDef modes, WorkGivers, cargo medicine gameplay, Tend bonus, Harmony patches, stabilization, launch policy, or Habitat changes.

## Recommended Implementation Route

### M5C.1: Cargo Medicine Source Interface And Read-Only Listing

- Add `IShuttleMedicalSupplySource`.
- Add a cargo-backed implementation modeled after `ShuttleHabitatFoodSource`.
- Expose read-only loaded Medicine summaries for Medical Bay UI/read-model if needed.
- Do not call Tend.
- Do not consume Medicine.

### M5C.2: Dev-Only Cargo Medicine Tend Spike

- Completed as a DevMode-only one-round spike.
- Uses one real loaded cargo Medicine.
- Verifies `DoTend` consumption/destruction through runtime hand test logging.
- Rolls back to cargo/doctor/drop on exception/failure when the Medicine is not consumed.
- Verifies patient remains held through the service post-Tend check.

### M5C.3: Formal Job Mode

- Completed with the existing `CT_Shuttle_TendMedicalBayPatientWithMedicine` JobDef as the available-Medicine mode.
- Per round, try doctor inventory first, then loaded cargo.
- Stop if no allowed Medicine remains.
- Keep no-medicine Tend as a separate explicit player choice.
- Do not add cargo stockpile search or pending load use.

### M5C.4: UI Polish / Source Display

- Display available doctor/cargo medicine source labels.
- Show disabled reasons:
  - no eligible doctor,
  - no allowed doctor inventory Medicine,
  - no allowed loaded cargo Medicine,
  - patient medCare blocks carried/loaded Medicine,
  - shuttle unpowered,
  - Medical Bay unpowered,
  - patient reserved.
- Keep UI as job scheduling only.

## Decision Summary

- Use real loaded Medicine Things only.
- Loaded cargo truth is `CompTransporter` direct held contents, not snapshots or pending queues.
- Do not use abstract resource counts for Tend medicine.
- Doctor inventory remains first priority.
- Loaded cargo is now the formal second priority through a narrow Medical Bay supply source.
- Stack counts are split/taken to one Medicine per Tend round.
- Rollback order is cargo, doctor inventory, shuttle drop, doctor drop.
- Patient medical care policy applies to cargo Medicine.
- Cargo medicine source does not change launch blocker, patient eject behavior, Habitat behavior, Tend quality, Harmony, surgery, stabilization, or automatic treatment.
