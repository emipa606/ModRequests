# Medical Bay Tend Loop Research

Status: M5D.2.3 research-only checkpoint.

Date: 2026-04-30

Scope:

- Research RimWorld vanilla doctor tending flow.
- Record implications for a future Medical Bay tend-all/loop milestone.
- Do not implement loop tending, new medicine behavior, Tend quality bonus, Harmony patches, stabilization, Habitat changes, or launch blocker changes.

Research method:

- Read current Medical Bay treatment code:
  - `Source/Medical/MedicalBayTreatmentService.cs`
  - `Source/AI/MedicalBay/JobDriver_TendMedicalBayPatient.cs`
  - `Source/Comps/CompShuttleMedicalBayOccupancy.cs`
- Inspected local RimWorld `Assembly-CSharp.dll` with Mono.Cecil IL output for:
  - `RimWorld.JobDriver_TendPatient`
  - `RimWorld.Toils_Tend`
  - `RimWorld.TendUtility`
  - `RimWorld.WorkGiver_Tend`
  - `RimWorld.HealthAIUtility`

## Vanilla Job Loop

Vanilla `JobDriver_TendPatient` can process multiple treatment rounds inside one job.

Observed flow from `JobDriver_TendPatient.MakeNewToils()`:

1. Add fail/end conditions for patient validity, patient medical care, self-tend permission, mental state, and whether the patient still needs tending.
2. If the job uses medicine, collect or transfer medicine before going to the patient.
3. Go to the patient using a path end mode selected in `Notify_Starting()`:
   - self-tend uses `PathEndMode.OnCell`,
   - patient in bed uses `PathEndMode.ClosestTouch`,
   - normal other-pawn tend uses `PathEndMode.Touch`.
4. Build a wait toil.
5. If medicine is required but not already in the doctor's inventory, jump to the wait toil after medicine pickup.
6. Run the wait toil.
7. Run `Toils_Tend.FinalizeTend(patient)`.
8. If using medicine, run `FindMoreMedicineToil(...)` to update the medicine target if the previous medicine was consumed and another medicine is available.
9. Jump back to the goto-patient toil.

The loop stops through the job end condition rather than by falling out of the iterator after one treatment. The key stop condition is:

- for player-faction doctors: keep going while `HealthAIUtility.ShouldBeTendedNowByPlayer(patient)` is true;
- for player-forced jobs or non-player doctors: keep going while `patient.health.HasHediffsNeedingTend(false)` is true;
- otherwise complete successfully.

`Toils_Tend.FinalizeTend(patient)` can also end the job after one treatment if `job.endAfterTendedOnce` is true.

Implication: vanilla tending is not "one job per hediff" in the common case. A single Tend job normally loops through multiple treatment rounds until the patient no longer needs tending, the doctor stops being valid, medicine/pathing fails, or the job is configured to end after one treatment.

WorkGiver role:

- `WorkGiver_Tend.JobOnThing(...)` creates the initial `TendPatient` job with patient target A and optional medicine target B / medicine-holder target C.
- If a job ends early while the patient still needs tending, vanilla work scanning can later assign another job.
- The normal multi-round behavior is still inside `JobDriver_TendPatient`, not solely in repeated WorkGiver reassignment.

## Single DoTend Scope

`TendUtility.DoTend(doctor, patient, medicine)` is one treatment application, but that application can tend more than one hediff.

Observed `DoTend(...)` flow:

1. Return immediately if `patient.health.HasHediffsNeedingTend(false)` is false.
2. If the medicine argument is destroyed, warn and treat it as null.
3. Calculate base tend quality from doctor, patient, and medicine def.
4. Call `GetOptimalHediffsToTendWithSingleTreatment(patient, medicine != null, tmpHediffsToTend, null)`.
5. For each selected hediff, call `hediff.Tended(quality, maxQuality, index)`.
6. Update records, guest/bond/role/quest side effects.
7. Consume medicine if a medicine argument was provided.

Observed `GetOptimalHediffsToTendWithSingleTreatment(...)` behavior:

1. Build a candidate list from hediffs where `hediff.TendableNow(false)` is true, unless an explicit candidate list was passed.
2. Sort candidates by `hediff.TendPriority`, descending.
3. Select the first/highest-priority hediff.
4. If the first hediff def has `HediffCompProperties_TendDuration.tendAllAtOnce`, include all other candidate hediffs with the same def.
5. Otherwise, if the first hediff is `Hediff_Injury` and medicine is present, include additional injury hediffs while cumulative severity stays at or below `20`.
6. Otherwise, only the first hediff is selected.

Implications:

- One `DoTend` can tend multiple hediffs.
- With medicine, one treatment can tend a group of injuries up to the cumulative severity threshold.
- Without medicine, ordinary injuries generally resolve one hediff per `DoTend`, unless the selected hediff's def has `tendAllAtOnce`.
- Illnesses or other tend-duration hediffs generally tend one selected hediff unless their def opts into `tendAllAtOnce`.

## Vanilla Wait Duration

Vanilla applies a wait before each treatment round.

Observed wait calculation:

- `JobDriver_TendPatient.BaseTendDuration` is `600` ticks.
- The wait duration is `(int)(600f / doctor.GetStatValue(StatDefOf.MedicalTendSpeed))`.
- The wait toil uses Medicine as the active skill.
- It shows a progress bar and plays `SoundDefOf.Interact_Tend`.
- For drafted tending, vanilla may use `WaitWith(...)` against the patient; otherwise it uses a normal wait toil.

What affects wait duration from inspected IL:

- Doctor `MedicalTendSpeed` affects duration.

What affects quality but not wait duration from inspected IL:

- Doctor `MedicalTendQuality`.
- Medicine `MedicalPotency`.
- Medicine `MedicalQualityMax`.
- Current patient bed `MedicalTendQualityOffset`.
- Self-tend multiplier.

No inspected IL showed medicine, patient, or bed changing the wait duration directly. Bed and medicine affect tend quality.

## Tend Quality

Observed `TendUtility.CalculateBaseTendQuality(...)` behavior:

- No medicine uses potency `0.3` and max quality `0.7`.
- Medicine uses its def's `MedicalPotency` and `MedicalQualityMax`.
- If doctor is non-null, base quality starts from doctor `MedicalTendQuality`; if doctor is null, it starts from `0.75`.
- Base quality is multiplied by medicine/no-medicine potency.
- If the patient has a current bed, the bed's `MedicalTendQualityOffset` is added.
- Self-tend multiplies quality by `0.7`.
- Final quality is clamped between `0` and the medicine/no-medicine max quality.

Medical Bay implication:

- Contained Medical Bay patients are unspawned holder pawns, not bed occupants.
- Current Medical Bay Tend therefore should not receive vanilla bed quality offset unless a future milestone explicitly adds a Medical Bay quality offset.
- No Tend quality bonus exists in the current Medical Bay baseline.

## Medicine Consumption

Observed vanilla medicine path:

- `WorkGiver_Tend.JobOnThing(...)` chooses medicine through `HealthAIUtility.FindBestMedicine(...)`.
- The chosen medicine is stored as job target B.
- If the medicine is held by another pawn/container-like holder, target C can store the medicine holder.
- `CollectMedicineToils(...)` and `Toils_Tend.PickupMedicine(...)` move enough medicine into the doctor's carry tracker/inventory path for tending.
- `Toils_Tend.FinalizeTend(patient)` reads current job target B, casts it to `Medicine`, and calls `TendUtility.DoTend(doctor, patient, medicine)`.
- After each treatment, `FindMoreMedicineToil(...)` checks whether target B is destroyed/null and, if so, calls `HealthAIUtility.FindBestMedicine(doctor, patient, false)` to update job target B for the next loop.

Observed `TendUtility.DoTend(...)` consumption:

- If `medicine.stackCount > 1`, decrement `stackCount` by 1.
- Otherwise, if the medicine is not already destroyed, destroy the medicine.

Implications:

- Vanilla `DoTend` is responsible for consuming the medicine argument.
- Passing a stack-count greater than one directly to `DoTend` consumes only one item by decrementing `stackCount`.
- The current Medical Bay formal path still uses `SplitOff(1)` for stack-count greater than one so that failure rollback/drop remains explicit and does not hand a whole stack to the contained-patient treatment boundary.

## Current Medical Bay Differences

Current Medical Bay behavior differs from vanilla in important ways:

- The patient is inside the Medical Bay holder and is not spawned on the map.
- The doctor path target is the shuttle interaction cell, not the patient.
- Patient reservation is a Medical Bay occupancy reservation keyed by contained patient thing ID, not a vanilla map reservation on the patient.
- The current `JobDriver_TendMedicalBayPatient` performs one instant treatment application after the doctor reaches the shuttle interaction cell.
- Current formal modes are explicit:
  - `CT_Shuttle_TendMedicalBayPatient`: no-medicine Tend.
  - `CT_Shuttle_TendMedicalBayPatientWithMedicine`: doctor-inventory Medicine Tend.
- Medicine source is doctor inventory only.
- Cargo medicine is not implemented and must remain behind a future cargo medicine source design.
- Medical Bay has no Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, or launch transfer policy.

## Recommendation For M5D.2.4

Recommended direction: implement a same-job, per-round Tend loop inside `JobDriver_TendMedicalBayPatient`, modeled after vanilla's loop shape, rather than completing one Tend and relying on immediate requeue.

Recommended loop shape:

1. Reserve the shuttle through vanilla reservation and the contained patient through Medical Bay occupancy.
2. Go to the shuttle interaction cell once.
3. For each treatment round:
   - revalidate doctor, shuttle, power, contained patient, holder containment, treatment reservation, and remaining untended tendable hediffs;
   - wait `(int)(600f / doctor.GetStatValue(StatDefOf.MedicalTendSpeed))` ticks;
   - show progress on the shuttle target and set Medicine as active skill if practical;
   - immediately before applying Tend, choose the resource for this round;
   - call exactly one centralized `MedicalBayTreatmentService` treatment method;
   - re-check patient still held, alive, not destroyed, not spawned, and tend state changed;
   - loop only if the patient still has untended tendable hediffs.
4. Release the contained-patient treatment reservation in a finish action for success, failure, and interruption.

Medicine recommendation:

- For no-medicine job mode, always pass `medicine = null` each round.
- For doctor-inventory medicine job mode, reselect allowed doctor-inventory Medicine each round immediately before Tend.
- Do not split or remove Medicine before the wait, so interruption during the wait cannot strand a split item.
- Continue using `SplitOff(1)` plus return/drop protection for stack-count greater than one.
- If doctor-inventory Medicine runs out or becomes disallowed, stop the medicine-mode job with a clear message. Do not silently fall back to no-medicine unless a future UI exposes an explicit "use medicine, then continue without medicine" mode.
- Cargo medicine should remain out of scope until M5C defines real Thing transfer/reservation/rollback through the cargo boundary.

Balance recommendation:

- Do not make one click instantly tend all injuries.
- Require one vanilla-style wait per `DoTend` call.
- Let `TendUtility.GetOptimalHediffsToTendWithSingleTreatment(...)` decide how many hediffs a single treatment covers, preserving vanilla grouping:
  - no medicine often tends one injury per round,
  - medicine can tend multiple injuries up to the cumulative severity threshold,
  - `tendAllAtOnce` hediffs can group by def.
- Keep Tend mutation centralized in `MedicalBayTreatmentService`; the JobDriver should orchestrate loop/wait/reservation only.

Failure-safety recommendation:

- All Tend calls stay in `MedicalBayTreatmentService`.
- JobDriver must not call `TendUtility`, `Hediff.Tended(...)`, or mutate hediffs directly.
- Each round must revalidate the contained patient after Tend.
- Unconsumed split Medicine must be returned to the doctor inventory or dropped near the doctor.
- Patient loss must be fail-closed: no eject, delete, spawn, cargo conversion, or holder mutation from the Tend loop itself.
- Reservation release must run on every job finish condition.

## Open Questions

- This research is based on local IL inspection, not full decompiled C# source. Control flow and constants are clear, but exact source formatting and comments are not available.
- `Hediff.Tended(...)` internals were not expanded here. The current Medical Bay policy remains to call it only indirectly through vanilla `TendUtility.DoTend`.
- `HealthAIUtility.ShouldBeTendedNowByPlayer(...)` was inspected only to the level needed for loop behavior; it delegates detailed player medical-care/tend checks to health tracker methods.
- For unspawned Medical Bay patients, vanilla bed quality offset should normally be absent, but this should be rechecked before any future Medical Bay Tend quality offset work.
- M5D.2.4 should decide UI wording before implementation: "use doctor medicine only" should stop when medicine runs out, while any fallback-to-no-medicine behavior needs an explicit player-facing mode.
