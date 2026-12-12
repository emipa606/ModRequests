# Medical Bay MVP Playtest Checklist

Status: M5C.3 formal loaded-cargo Medicine checkpoint.

This checklist describes the current Medical Bay MVP as implemented in the repository, including doctor-assisted Tend, available-Medicine tending with doctor inventory first and loaded cargo second, and UX1/UX1.1 panel-driven operation entry points. It does not authorize pending-load medicine, map stockpile medicine, abstract cargo medicine, Tend quality bonus, Harmony patches, stabilization, launch-transfer, or Habitat work.

## Current MVP Feature Inventory

- `CT_Shuttle_MedicalBay_I` module XML exists in `Defs/MedicalBay/Shuttle_MedicalBayModuleDefs.xml`.
- The module uses `moduleTypeID` `medical-bay`, contributes one patient slot, supports medevac priority, supports passive comfort, and leaves stabilization disabled.
- Support and Living segment allow-lists include `medical-bay`, so the module can be installed into existing optional module slots.
- Medical Bay profile capability is derived from installed module defs and exposed through `ShuttleProfile.MedicalBay`; live patient state is not stored in profile.
- Load Cargo / Passenger medevac support can identify injured humanlike colonists, prioritize downed patients, and submit selections through the existing cargo loading command/backend flow.
- Mobile patients can self-admit through `CT_Shuttle_EnterMedicalBay` when the shuttle has a powered Medical Bay, free capacity, and reachable interaction cell.
- Downed or immobile humanlike colonist patients can be carried into the Medical Bay by a mobile carrier through `CT_Shuttle_CarryPatientToMedicalBay`.
- Medical Bay has a dedicated holder, patient records, save/load reconciliation, patient snapshots, service/command boundaries, and eject support.
- Shuttle launch is blocked while any Medical Bay patient is contained. The current blocker is intentional until a formal launch transfer policy exists.
- Conscious contained patients can receive limited passive comfort: capped joy support and a non-stacking comfort thought when conditions allow.
- Health read models expose read-only patient health summaries, tendable/untended/tended counts, bleeding totals, infection/immunity-like flags, medicine-advice labels, and hediff summaries.
- Shuttle control has a Medical Bay health tab that displays read-model health summary, hediff summary, medicine advice, and passive comfort state.
- The Medical Bay tab now exposes panel-driven action buttons for self-admit, carried-admit, no-medicine doctor Tend assignment, available-Medicine Tend assignment, and patient eject. Existing right-click shuttle entries remain shortcuts.
- Panel actions only queue existing jobs or send the Medical Bay eject command. The panel must not directly access the holder, call `TendUtility`, mutate hediffs, or consume medicine.
- Panel action menus may scan current-map pawns read-only to build candidate lists; any mutation must still be performed by the assigned JobDriver or command/service path.
- A qualified player-controlled humanlike colonist doctor can right-click the shuttle and queue no-medicine `CT_Shuttle_TendMedicalBayPatient` or, when carrying usable Medicine, `CT_Shuttle_TendMedicalBayPatientWithMedicine` for a contained patient with untended tendable hediffs. A single job now loops until no untended tendable hediff remains or a stop condition fires.
- Doctor-assisted Medical Bay tending uses vanilla `TendUtility.DoTend` through `MedicalBayTreatmentService`. `CT_Shuttle_TendMedicalBayPatient` is no-medicine only, and `CT_Shuttle_TendMedicalBayPatientWithMedicine` consumes at most one real Medicine per Tend round from the assigned doctor's inventory first, then loaded shuttle cargo.
- Doctor-inventory Medicine selection respects the contained patient's medical care policy and prefers higher-potency allowed Medicine from the assigned doctor's inventory.
- Loaded cargo Medicine selection respects the contained patient's medical care policy, scans only loaded transporter contents, and prefers higher-potency allowed Medicine when doctor inventory has no allowed Medicine.
- Medical Bay occupancy tracks contained-patient treatment reservations so two doctors cannot tend the same holder patient at the same time.

## Available Medicine Treatment Baseline

Current supported treatment baseline:

- Holder-contained Medical Bay patients can be safely treated through vanilla `TendUtility.DoTend` when the call is centralized in `MedicalBayTreatmentService`.
- `CT_Shuttle_TendMedicalBayPatient` supports explicit doctor-assisted no-medicine Tend and repeats Tend rounds until no untended tendable hediff remains or the job is stopped.
- `CT_Shuttle_TendMedicalBayPatientWithMedicine` supports explicit doctor-assisted Tend using one real Medicine per Tend round from the assigned doctor's inventory first, then loaded shuttle cargo.
- Doctor-inventory Medicine selection respects the contained patient's medical care policy and prefers higher-potency allowed Medicine.
- Doctor inventory stacks greater than one are split with `SplitOff(1)` so a single Tend consumes at most one Medicine.
- One doctor Tend job can perform multiple vanilla Tend rounds. This is not one Medicine for all wounds; each round waits separately and may consume at most one Medicine.
- Medicine-mode Tend stops when allowed doctor-carried and loaded cargo Medicine run out or become disallowed. It does not silently fall back to no-medicine.
- If a split Medicine remains unconsumed after failure or exception, the service attempts to return it to the doctor's inventory and otherwise drops it near the doctor. If an abnormal successful Tend leaves split Medicine alive, unheld, and unspawned, the service logs a DevMode warning and recovers it rather than leaving an orphan.
- The patient must remain in the Medical Bay holder after Tend; Tend must not spawn, delete, eject, or cargo-convert the patient.
- Loaded cargo Medicine is used only by the explicit medicine-mode Tend path, only after doctor inventory Medicine is unavailable, and only from already-loaded cargo contents.

Regression scenarios captured by this checkpoint:

- Doctor inventory contains a single allowed Medicine; medicine-mode Tend consumes that Medicine, updates tend state, and keeps the patient held.
- Doctor inventory contains a stack of 10 allowed Medicine; medicine-mode Tend consumes exactly one and leaves 9.
- Patient medical care policy allows the carried Medicine; the medicine-mode option is available and uses an allowed Medicine.
- Patient medical care policy disallows the doctor's Medicine; the medicine-mode option is hidden or fails with the no-allowed-medicine reason, while no-medicine Tend remains available.
- No-medicine Tend remains available as a separate explicit action when no available Medicine is present or allowed.
- Doctor interruption, job interruption, patient eject, patient death/destroy, shuttle unpowered, shuttle despawned, and path failure must release treatment reservation, must not lose the patient, and must not swallow an unconsumed split Medicine.
- Treatment reservation release is verified after success, failure, interruption, patient no-longer-needs-Tend, eject, dead/destroyed reconciliation, and save/load reconciliation.
- Patient inventory medicine, pending-load medicine, map stockpile medicine, and abstract cargo resource counts remain untouched. Loaded cargo Medicine may be consumed only by the explicit medicine-mode Tend path.

Still not implemented in this baseline:

- Cargo medicine reservation at job assignment time.
- Pending-load medicine, map stockpile medicine, abstract cargo resource medicine, and patient inventory medicine.
- Medical Bay Tend quality bonus or offset.
- Harmony patch support for treatment.
- Surgery or operation behavior.
- Passive stabilization or stabilization tick.
- Automatic treatment or WorkGiver-driven doctor work.
- Medical Bay launch transfer policy; contained patients still block launch.

Next-stage candidates after this checkpoint:

- M5D.3: optional Medical Bay Tend quality offset, only after a separate balance/design pass.
- M5C.4: cargo medicine UI polish for clearer per-source labels and disabled reasons after formal loaded-cargo Medicine integration.
- M5E: launch transfer policy for contained Medical Bay patients.
- UI polish: compact patient cards, clearer warning colors, better hediff overflow indicators, and clearer action availability.

## Basic Installation And Capability Tests

1. Create or load a test map with a modular shuttle.
2. Install `CT_Shuttle_MedicalBay_I` into a valid Support or Living optional module slot.
3. Confirm the module installs as a Medical Bay module and contributes one patient slot.
4. Open shuttle control and confirm the Medical Bay tab is present.
5. Confirm the Medical Bay tab shows an empty state when no patients are contained.
6. Confirm the module balance values for this pass:
   - patient slots: `1`
   - idle power: `300W`
   - mass: `12`
   - passive joy gain factor: `0.75`
   - passive joy cap percent: `0.5`

## Panel-Driven Operation Tests

1. Open the shuttle control Medical Bay tab with a powered Medical Bay installed.
2. Without right-clicking the shuttle, use `Admit injured` / `安排伤员进入` and confirm a `— Select patient —` / `— 选择患者 —` menu lists eligible mobile injured patients.
3. Pick a candidate and confirm the panel only assigns `CT_Shuttle_EnterMedicalBay` to that patient.
4. Without right-clicking the shuttle, use `Carry patient in` / `安排搬运入仓` and confirm a `— Select patient —` / `— 选择患者 —` menu lists eligible downed/immobile humanlike colonist patients only.
5. Pick a carried-admit patient, then confirm a `— Select carrier —` / `— 选择搬运者 —` menu lists eligible player-controlled humanlike colonist carriers only.
6. Pick a carrier and confirm the panel only assigns `CT_Shuttle_CarryPatientToMedicalBay` to the carrier with the patient as target.
7. Admit a patient with multiple untreated tendable conditions, then use the patient-row `Medicine` / `用药治疗` button.
8. Confirm a `— Select doctor —` / `— 选择医生 —` menu lists eligible doctors who can use patient-allowed Medicine from their inventory or from loaded shuttle cargo, and choosing one only assigns `CT_Shuttle_TendMedicalBayPatientWithMedicine` with the contained patient's thing ID.
9. Use the patient-row `No medicine` / `无药治疗` button and confirm the doctor menu lists eligible doctors without requiring carried Medicine, then assigns `CT_Shuttle_TendMedicalBayPatient`.
10. Confirm each assigned doctor Tend job loops inside the same JobDriver until no untended tendable hediff remains or a stop condition fires.
11. Confirm the medicine-mode job consumes at most one real Medicine per Tend round, using doctor inventory before loaded cargo, and the no-medicine job reports that no medicine was used. Neither path applies a Medical Bay tend quality bonus.
12. Use the patient-row eject button and confirm it only executes `EjectMedicalBayPatientsCommand` for that patient.
13. Use the `Eject all` / `弹出全部` button with patients inside and confirm it only executes the Medical Bay eject-all command.
14. Confirm right-click shuttle self-admit, carried-admit, and Tend entries still work as shortcut paths with separate available-medicine/no-medicine Tend-until-done options.
15. Confirm the UI panel does not directly call `TendUtility`, call `CompShuttleMedicalBayOccupancy.TryAdmit/TryEject`, access `ThingOwner`, alter hediffs, mutate needs/treatment state, despawn pawns, or bypass Medical Bay command/service boundaries.

## Admission Tests

### Self-Admit With Power

1. Ensure shuttle internal bus is powered.
2. Select a mobile, non-downed colonist on the same map.
3. Right-click the shuttle.
4. Choose `Enter medical bay`.
5. Confirm the patient walks to the interaction cell and is admitted.
6. Confirm shuttle control Medical Bay tab shows:
   - patient name,
   - admission mode `SelfAdmit`,
   - consciousness,
   - pain,
   - bleeding state,
   - health summary,
   - passive comfort state.

### Self-Admit Without Power

1. Disable shuttle internal power.
2. Select a mobile, non-downed colonist.
3. Right-click the shuttle.
4. Confirm self-admit is unavailable or rejected with the unpowered Medical Bay message.
5. Confirm the patient remains on the map and is not moved into the holder.

### Carried-Admit For Downed Patient

1. Create or find a downed humanlike colonist patient.
2. Select a mobile carrier colonist who is not drafted, downed, or in a mental state.
3. Right-click the powered shuttle.
4. Choose the carry-to-Medical-Bay option for the downed patient.
5. Confirm the carrier picks up the patient, carries them to the shuttle interaction cell, and admits them.
6. Confirm Medical Bay tab shows:
   - patient name,
   - admission mode `CarriedAdmit`,
   - medical summary,
   - hediff summary if available,
   - medicine-advice text.

### Candidate Filtering

1. Place or identify non-colonist, animal, enemy, guest, or prisoner pawns near the shuttle.
2. Select a valid carrier colonist.
3. Right-click the shuttle.
4. Confirm non-colonist, animal, enemy, guest, and prisoner pawns do not appear as carried-admit candidates in this MVP scope.
5. Confirm a mobile patient who can self-admit is not offered as a carried-admit target.
6. Confirm non-player pawns, animals, enemies, guests, prisoners, downed pawns, drafted pawns, mental-state pawns, and pawns without movement/manipulation do not appear as carried-admit carrier candidates.

## Medical UI Tests

1. Admit a patient with no major hediffs and confirm `HealthStable` style summary appears.
2. Admit or create a bleeding patient and confirm:
   - bleeding summary appears,
   - bleed rate is displayed,
   - bleeding hediff count is displayed when read-model data exists.
3. Admit a patient with untended tendable injuries and confirm:
   - needs-tend summary appears,
   - tendable / untended / tended counts appear.
4. Admit a patient with an infection/immunizable condition and confirm infection summary appears.
5. Confirm `MedicineNeedLabel` appears only as advice. No medicine should be reserved, moved, consumed, spawned, or required by the UI.
6. Confirm hediff summary displays only read-model entries and shows at most the top 5 hediffs in the UI.
7. Confirm Medical Bay health display uses read-model summaries only. The UX1 action buttons may arrange no-medicine Tend, available-Medicine Tend, or eject commands, but the UI must not directly Tend, Stabilize, Consume Medicine, Launch Transfer, automatically eject, access holder contents, or scan `patient.health`.

## Doctor-Assisted Medical Bay Tending Tests

### Normal Path

1. Admit a patient into the Medical Bay holder with multiple untended tendable injuries or conditions.
2. Select a qualified doctor:
   - player-controlled humanlike colonist,
   - alive, spawned, not downed,
   - not in a mental state,
   - can manipulate,
   - not incapable of caring/doctoring,
   - on the same map as the shuttle,
   - able to reach the shuttle interaction cell.
3. Open the Medical Bay tab and click the patient-row `Medicine` / `用药治疗` action.
4. Confirm the doctor selection menu lists qualified doctors who can access patient-allowed Medicine from their inventory or loaded shuttle cargo, and no ineligible pawns.
5. Choose the doctor and confirm the doctor walks to the shuttle interaction cell.
6. Confirm `CT_Shuttle_TendMedicalBayPatientWithMedicine` waits one Tend duration per round, repeats inside the same job, and completes only when no untended tendable hediff remains or a stop condition fires.
7. Confirm each medicine-backed round consumes at most one real Medicine from doctor inventory first, then loaded cargo if the doctor has no allowed Medicine, and the patient remains contained in the Medical Bay holder after every round.
8. Confirm the Medical Bay health UI updates tended/untended state after the read model refreshes.
9. Repeat with the patient-row `No medicine` / `无药治疗` action and confirm it queues `CT_Shuttle_TendMedicalBayPatient`, loops as no-medicine Tend until done, and reports `No medicine used` / `未使用药品`.
10. Confirm patient inventory medicine, pending-load medicine, map stockpile medicine, and abstract cargo resource counts are not consumed.
11. Put a stack of 10 ordinary Medicine in the doctor's inventory, allow ordinary Medicine in the patient's medical care policy, create a patient that needs 3 Tend rounds, complete the medicine-mode Tend, and confirm at most 3 Medicine are consumed.
12. Give the doctor fewer allowed Medicine than remaining Tend rounds and no loaded cargo Medicine; confirm the job stops when available Medicine is depleted, confirm remaining wounds are not silently treated without medicine, and confirm the reservation releases.
13. Confirm that if treatment fails after one Medicine is split from a larger stack and that Medicine is not consumed, it returns to the doctor's inventory or drops near the doctor.
14. Also confirm the older right-click shuttle option exposes separate `Tend <patient> in medical bay until done - No medicine` and `Tend <patient> in medical bay until done - Tend with available medicine` choices when the selected doctor can access allowed Medicine.

### Tend Loop QA Polish

1. Give one contained patient multiple untended tendable hediffs, run one no-medicine Medical Bay Tend job, and confirm the same job repeats rounds until no tendable wound remains.
2. Run one medicine-mode Medical Bay Tend job and confirm each round consumes at most one Medicine from the assigned doctor's inventory first, then loaded cargo if the doctor has no allowed Medicine.
3. Give the doctor a stack of 10 allowed Medicine and create a patient that needs 3 Tend rounds; confirm at most 3 doctor-inventory Medicine are consumed before any loaded cargo Medicine is touched.
4. Give the doctor fewer allowed Medicine than the patient needs and load cargo Medicine; confirm the job continues with loaded cargo Medicine after doctor inventory runs out.
5. Remove all allowed doctor and loaded cargo Medicine mid-job; confirm the job stops when Medicine is depleted and does not automatically fall back to no-medicine Tend.
6. Interrupt or fail the Tend loop by cutting shuttle power, ejecting the patient, downing the doctor, or manually interrupting the job; confirm the contained-patient reservation releases, the patient is not lost, and any unconsumed split/withdrawn Medicine is returned or dropped.
7. Confirm loop messaging is not per-round spam: one success message appears when all tendable wounds are handled, or one stop message appears when the job stops early.
8. Confirm launch remains blocked while the patient is still inside the Medical Bay holder.

### Doctor Eligibility

1. Try the formal Tend option with a non-colonist pawn and confirm it is unavailable or rejected.
2. Try with an animal or other non-humanlike pawn and confirm it is unavailable or rejected.
3. Try with a pawn incapable of caring/doctoring and confirm it is unavailable or rejected.
4. Try with a downed doctor and confirm it is unavailable or the running job fails safely.
5. Try with a doctor in a mental state and confirm it is unavailable or rejected.
6. Try with a doctor who cannot manipulate and confirm it is unavailable or rejected.
7. Confirm Doctor work priority / work setting is not checked in this milestone. The current design treats the right-click Tend as an explicit player order, not automatic doctor work.

### Medical Care Policy And Medicine Choice

1. Set the contained patient's medical care policy to allow ordinary Medicine, put ordinary Medicine in the assigned doctor's inventory, and confirm the medicine-mode Tend option is available.
2. Set the contained patient's medical care policy to herbal-only, give the doctor only ordinary Medicine, and do not load cargo Medicine; confirm the medicine-mode option is hidden or fails with no allowed medicine.
3. Set the contained patient's medical care policy to allow ordinary Medicine, give the doctor both herbal Medicine and ordinary Medicine, and confirm the higher-potency allowed Medicine is selected.
4. Set the contained patient's medical care policy to allow ordinary Medicine, remove all doctor Medicine, load ordinary Medicine into shuttle cargo, and confirm medicine-mode Tend consumes loaded cargo Medicine.
5. Set the contained patient's medical care policy to herbal-only, remove doctor Medicine, load only ordinary Medicine into shuttle cargo, and confirm loaded cargo Medicine is not used.
6. Put allowed Medicine in both doctor inventory and loaded cargo, then confirm doctor inventory is consumed first even if cargo has stronger Medicine.
7. Set the contained patient's medical care policy to disallow medicine, give the doctor Medicine and load cargo Medicine, and confirm the medicine-mode Tend path is unavailable or rejected while the no-medicine Tend path remains available.
8. Confirm Medical Bay treatment never changes the patient's medical care policy.

### Treatment Reservation

1. Admit one holder patient with an untended tendable hediff.
2. Queue Medical Bay tending with one qualified doctor.
3. Before the first job completes, try to queue another qualified doctor for the same holder patient.
4. Confirm the second doctor cannot reserve/tend the same contained patient at the same time.
5. Interrupt the first doctor's job before Tend completes.
6. Confirm the treatment reservation is released and another qualified doctor can be assigned afterward.
7. Complete a Tend so the patient no longer needs tending.
8. Confirm the treatment reservation is cleared and the formal Tend option disappears or is rejected with the no-tendable reason.
9. Eject the patient while a treatment job is pending or running.
10. Confirm the reservation is released and the job fails safely without losing the patient.
11. In a controlled test, kill or destroy the contained patient while a treatment reservation exists.
12. Confirm record/holder reconciliation clears the reservation and does not affect unrelated patients.

### Doctor-Assisted Tending Failure Paths

Each failure path should preserve the patient. The patient should remain contained, be safely ejected/dropped by the relevant path, or otherwise remain in a valid RimWorld state. The patient should not disappear.

1. Shuttle loses power:
   - Queue Medical Bay Tend.
   - Disable shuttle internal power before Tend completes.
   - Confirm the job fails safely. If medicine was already taken and not consumed by Tend, it should be returned to the doctor's inventory or dropped near the doctor.
2. Patient ejected:
   - Queue Medical Bay Tend.
   - Eject the patient before Tend completes.
   - Confirm the job fails safely and the patient remains on the map.
3. Patient dead/destroyed:
   - Use a controlled test to make the contained patient dead/destroyed before Tend completes.
   - Confirm the job/reservation fails closed and no unrelated patient is lost.
4. Shuttle despawned:
   - Queue Medical Bay Tend.
   - Despawn or destroy the shuttle before Tend completes.
   - Confirm the job fails safely and existing holder safety behavior applies.
5. Doctor downed:
   - Queue Medical Bay Tend.
   - Down the doctor before Tend completes.
   - Confirm the job stops and reservation releases.
6. Doctor path blocked:
   - Block reachability to the shuttle interaction cell before assigning the job.
   - Confirm the Tend option is unavailable or the job cannot start.
7. Patient no longer has a tendable hediff:
   - Queue or reserve Tend, then make the patient's hediff no longer untended/tendable through normal game/dev tools.
   - Confirm the reservation is cleared and the job cannot apply a redundant Tend.
8. Doctor medicine depleted mid-job:
   - Queue medicine-mode Tend for a patient needing more Tend rounds than the doctor has allowed Medicine.
   - If loaded cargo Medicine is available and allowed, confirm the job continues with loaded cargo Medicine.
   - If no allowed loaded cargo Medicine remains, confirm the job stops with the available-medicine-depleted / remaining-wounds message.
   - Confirm remaining wounds are not automatically treated without medicine and the reservation releases.

9. Cargo medicine failure/rollback:
   - Queue medicine-mode Tend using loaded cargo Medicine.
   - Interrupt or invalidate the job after cargo Medicine is withdrawn but before successful Tend if a controlled dev scenario is available.
   - Confirm unconsumed cargo Medicine returns to cargo, or falls back to doctor inventory / shuttle-near drop / doctor-near drop.
   - Confirm the patient is not lost and no Medicine is duplicated.

### Boundary Confirmation

1. Confirm Medical Bay Tend is doctor-assisted only, not automatic.
2. Confirm doctor inventory and loaded cargo Medicine are consumed only by the assigned medicine-mode doctor Tend job, at most one medicine per Tend round.
3. Confirm one Medicine does not treat all wounds. One player command can run multiple vanilla Tend rounds, and multiple rounds may consume multiple Medicine.
4. Confirm patient inventory medicine is not consumed.
5. Confirm pending load medicine, map stockpile medicine, and abstract cargo resource counts are not searched, reserved, moved, or consumed.
6. Confirm no Medical Bay tend quality bonus is applied.
7. Confirm no Harmony patch is required for the Tend path.
8. Confirm no surgery or operation behavior is created.
9. Confirm no passive stabilization or automatic treatment tick exists.
10. Confirm launch remains blocked while any patient is still inside the Medical Bay holder.
11. Confirm the DevMode spike option, if DevMode is enabled, is clearly marked `[DEV]` and remains separate from the formal Tend option.

## Passive Comfort Tests

1. Admit a conscious patient into a powered Medical Bay with passive comfort support.
2. Let ticks pass and confirm joy can increase slowly up to the passive Medical Bay cap.
3. Confirm joy stops at roughly `passiveJoyCapPct = 0.5`.
4. Confirm the Medical Bay comfort thought does not repeatedly stack.
5. Confirm unconscious patients, mental-state patients, unpowered Medical Bay, missing joy need, or at-cap joy report inactive comfort reasons in the read model / UI.
6. Confirm passive comfort does not heal, tend, reduce bleeding, change immunity, change infection, reduce pain, or consume medicine.

## Eject And Save/Load Tests

1. Admit a self-admit patient.
2. Use the existing eject command.
3. Confirm the patient is safely dropped near the shuttle and the Medical Bay patient count becomes zero.
4. Admit a carried patient.
5. Save with the patient inside the Medical Bay.
6. Load the save.
7. Confirm patient records reconcile and the same patient appears in the Medical Bay UI.
8. Eject after load and confirm the patient is not lost.

## Launch Blocker Tests

1. Admit any patient into the Medical Bay.
2. Attempt shuttle launch.
3. Confirm launch is blocked with the Medical Bay occupied reason.
4. Confirm readiness/issues display a distinct Medical Bay occupied error.
5. Eject all Medical Bay patients.
6. Attempt launch again after all other launch requirements are satisfied.
7. Confirm the Medical Bay occupied blocker is gone.
8. Confirm this does not enable launch with Medical Bay patients still contained.

## Load Cargo Medevac Regression Tests

1. Open the Load Cargo / Passenger flow with a Medical Bay installed.
2. Confirm injured humanlike colonist passengers are identified as medevac candidates.
3. Confirm downed pawns are prioritized over less urgent candidates.
4. Select critical/injured medevac candidates.
5. Confirm final loading still routes through the existing cargo loading command/backend and vanilla transporter loading flow.
6. Confirm this flow does not directly admit patients into the Medical Bay holder and does not treat them.

## Failure Path Tests

Each failure path should preserve the patient in a valid state. The patient should remain on the map, remain carried, be safely dropped, or remain contained with records intact. The patient should not disappear.

### Carrier Picks Up Patient, Shuttle Loses Power

1. Start a carried-admit job.
2. Let the carrier pick up the patient.
3. Disable shuttle power before the carrier reaches the shuttle.
4. Confirm the job fails safely.
5. Confirm the patient remains carried or is dropped safely near the carrier/shuttle cleanup cell.
6. Confirm the patient is not inside Medical Bay unless admission completed through the service.

### Carrier Picks Up Patient, Medical Bay Becomes Full

1. Start a carried-admit job toward a Medical Bay with one free slot.
2. Fill the Medical Bay before the carrier reaches the shuttle.
3. Confirm the carried job fails safely.
4. Confirm the carried patient is not lost and is not duplicated.

### Patient Dead Or Destroyed

1. Test admission validation with a dead or destroyed patient if a controlled dev scenario is available.
2. Confirm admission rejects invalid patients.
3. If an already-contained patient becomes invalid, confirm records/holder reconcile or eject behavior does not delete unrelated patients.

### Shuttle Despawned Or Destroyed

1. Start self-admit or carried-admit.
2. Despawn or destroy the shuttle before admission completes.
3. Confirm the job fails safely.
4. If patients were already contained and the shuttle is destroyed on-map, confirm safe eject is attempted.
5. If no map is available, note that full world/skyfaller/no-map recovery is a known limitation rather than an implemented transfer policy.

### Carrier Downed

1. Start a carried-admit job.
2. Down the carrier before admission completes.
3. Confirm the job stops.
4. Confirm the patient remains carried or is dropped by RimWorld/cleanup behavior without being deleted.

### Job Interrupted

1. Start self-admit and cancel/interupt before arrival.
2. Confirm the mobile patient remains on the map.
3. Start carried-admit and cancel/interupt after pickup.
4. Confirm finish cleanup drops the carried patient if admission did not complete and a map is available.

## Known Limitations

- Treatment is limited to explicit doctor-assisted Tend loops for contained Medical Bay patients.
- No automatic treatment exists.
- No surgery exists in the MVP.
- Medicine-backed treatment is limited to the assigned doctor's inventory and already-loaded shuttle cargo Medicine.
- No cargo medicine reservation exists at job assignment time; loaded cargo Medicine is re-selected and withdrawn once per Tend round.
- Doctor inventory medicine support respects patient medical care policy and is covered by the M5D.2.4 per-round consumption, stack splitting, and failure rollback regression baseline.
- No pending-load, map stockpile, abstract cargo resource, or patient-inventory medicine support exists.
- No Medical Bay tend quality bonus exists yet.
- No passive stabilization exists in the MVP.
- No direct custom hediff mutation exists in the MVP: severity, bleeding, infection, immunity, pain, and capacities are not changed outside the vanilla Tend call.
- Doctor work priority / work setting is not checked for the explicit right-click Tend path.
- No Medical Bay launch transfer policy exists.
- Any contained Medical Bay patient continues to block shuttle launch.
- No-map destroy, skyfaller transfer, and world-object transfer for Medical Bay holders are not implemented.
- Health UI is read-only.
- Medicine need is advisory text only. Loaded cargo medicine counts are displayed separately, and actual Medicine consumption occurs only through the explicit medicine-mode doctor Tend job.
- Carried admission is intentionally limited to humanlike colonists in this MVP slice.
- Medical Bay patients must not be mixed into Habitat sleeping, dining, joy, or food records.

## Balance Notes

Current `CT_Shuttle_MedicalBay_I` tuning:

- patient slots: `1`
- idle power: `300W`
- mass: `12`
- passive joy gain factor: `0.75`
- passive joy cap percent: `0.5`
- stabilization support: `false`
- treatment support: explicit doctor-assisted Tend only; no module bonus or automation

These numbers are conservative test values. Rebalance only after playtests cover module cost, power draw, patient slot pressure, passive comfort value, medevac usefulness, and launch-blocker friction.

## Next Stage Candidates

Do not implement any of these from this checklist alone.

- M5B: Passive stabilization decision point. Do not rush this. Only revisit if a separate risk design proves the effect is worth the compatibility and balance risk.
- M5D.3: Optional Medical Bay tend quality offset. Only consider a small, explainable module/tool quality offset after vanilla quality behavior is verified and balanced.
- M5C.4: Cargo medicine UI polish. Show clearer source labels, per-source availability, and disabled reasons for doctor inventory versus loaded cargo.
- M5E: Launch transfer policy. Either keep blocking launch, transfer the Medical Bay holder safely, or design an explicit cargo conversion command. Do not silently allow launch with contained patients.
- UI polish: compact patient cards, clearer alert coloring, better hediff overflow indicator, and optional sorting/filtering within the Medical Bay tab.

## Playtest Pass Notes Template

- Date:
- RimWorld/mod list:
- Shuttle layout:
- Medical Bay module count:
- Test patients:
- Passed tests:
- Failed tests:
- Patient-loss observations:
- Launch blocker observations:
- Balance observations:
- Follow-up issues:
