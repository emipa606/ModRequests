# Medical Bay Stabilization / Treatment Design

Status: design-only. This document plans work after the Medical Bay MVP. It does not authorize implementation by itself.

## Scope And Guardrails

This design covers future stabilization, medicine consumption, doctor-assisted tending, and Medical Bay launch transfer policy.

Hard boundaries:

- Do not implement stabilization tick from this document alone.
- Do not call RimWorld Tend APIs until a later implementation milestone explicitly allows it.
- Do not call Surgery or create operation behavior in the stabilization MVP line.
- Do not modify hediffs, bleeding, infection, immunity, pain, or capacities without a dedicated implementation plan.
- Do not consume medicine until medicine source, rollback, and UI rules are implemented.
- Do not change `CompShuttleMedicalBayOccupancy`, `ShuttleLaunchValidator`, Habitat, or UI behavior from this design-only task.
- Keep runtime patients in Medical Bay holder/records, not in `ShuttleProfile`.
- Keep UI reads through read models and writes through commands/jobs/services.

## Current Baseline

Implemented before this design:

- M2: Load Cargo medevac selection identifies injured humanlike colonists and submits selected pawns through the existing cargo loading command/backend flow.
- M3: Medical Bay has an independent holder, patient records, service/command boundary, self-admit, carried-admit, safe eject, save/load reconciliation, and a temporary launch blocker.
- M4: Medical Bay provides passive comfort only: low, capped joy support and a non-stacking comfort memory for conscious contained patients.

Not implemented:

- No stabilization.
- No Tend or tend quality.
- No doctor job.
- No medicine consumption.
- No surgery.
- No hediff mutation.
- No launch transfer for Medical Bay holder patients.

## Recommended M5 Route

### M5A: Stabilization Read-Model Only

Goal: show medical risk clearly without changing patient state.

Add read-model fields only:

- bleeding rate and bleeding severity label,
- infection/immunity summary,
- untreated/tended wound counts,
- tend status and tend quality if vanilla exposes it safely,
- pain and consciousness,
- moving/manipulation/blood filtration/blood pumping capacity summary,
- estimated medicine need,
- doctor job eligibility status,
- launch transfer status: blocked by current M3D policy.

Rules:

- Read hediffs only.
- Do not change hediffs.
- Do not create jobs.
- Do not consume medicine.
- Do not change comfort.

Recommendation: do this first. It is the lowest-risk bridge from MVP containment to real treatment because it improves player decisions and exposes API facts before mutation.

### M5B: Passive Stabilization Decision Point

Goal: decide whether passive stabilization exists at all.

Two acceptable outcomes:

- Decide not to implement passive stabilization. Medical Bay remains medevac plus comfort until doctor-assisted tending.
- Implement a tiny non-Tend stabilization effect only if it can be represented without fighting RimWorld/modded hediff semantics.

Strict limit if implemented:

- No Tend.
- No immunity changes.
- No infection cure.
- No pain reduction.
- No injury healing.
- No medicine consumption unless M5C is already complete.
- No hidden emergency healing that replaces doctor work.

Recommendation: prefer no passive stabilization for the first treatment path. It is easy to make hidden medical mutation feel magical, unbalanced, and incompatible with modded hediffs.

### M5C: Medicine Inventory Integration

Goal: define safe medicine sourcing before any treatment job consumes medicine.

M5C.0 design checkpoint:

- `plans/MEDICAL_BAY_CARGO_MEDICINE_DESIGN.md` records the cargo-medicine source plan.
- Cargo medicine must be a real loaded `Medicine` Thing from shuttle cargo, not pending load, map stockpile, or an abstract resource count.
- Current code inspection shows loaded cargo truth lives in resolved `CompTransporter` direct held contents / `innerContainer`; cargo snapshots are read-only display projections.
- The existing `IShuttleCargoResourceBroker` is too abstract for Tend medicine because `TendUtility.DoTend` needs a specific real Medicine Thing.
- A future `IShuttleMedicalSupplySource` should follow the Habitat food withdrawal pattern: scan loaded cargo internally, take exactly one Medicine, return a transaction handle, and roll back to cargo/doctor/drop if the Tend round fails.

Sources to design:

- doctor inventory medicine,
- patient inventory medicine, only if intentionally allowed,
- loaded/onboard shuttle cargo medicine through a narrow cargo service,
- optional future Medical Bay internal stock, if separately designed.

Initial priority recommendation:

1. Doctor inventory, because it mirrors vanilla tending expectations and minimizes cargo rollback complexity.
2. Loaded/onboard cargo through a narrow Medical Bay medicine source service.
3. Patient inventory only if UI explains it.
4. No pending load queue. Never consume queued-but-not-loaded medicine.

Required service boundary:

- A future `IShuttleMedicalSupplySource` or similar should transfer or reserve real medicine Things.
- JobDrivers must not directly touch `CompTransporter`, `innerContainer`, or `leftToLoad`.
- Consumption must be transactional: selected medicine is either consumed by a successful treatment path or returned/dropped safely on failure.

No-medicine behavior:

- Doctor job can run as no-medicine tending only if game balance permits and UI says so.
- Emergency no-medicine stabilization, if any, must be weaker than medicine-backed tending and clearly labelled.

### M5D: Doctor-Assisted Tending

Goal: a capable doctor stands at the shuttle interaction cell and tends a selected patient inside the Medical Bay holder.

Recommended model:

- Doctor is the job actor.
- Shuttle host is the primary target.
- Patient is referenced by stable thing ID or a lightweight service-selected patient token, not by exposing the holder to UI.
- Medical Bay occupancy/service selects and validates the contained patient at job start and before applying treatment.

Important reservation rule:

- Reserve shuttle for the doctor.
- Add a Medical Bay patient treatment reservation layer in the Medical Bay service/comp, keyed by patient thing ID and doctor, because contained patients are not map-spawned targets.
- Do not rely on vanilla map reservation for holder-contained patients.

Tend quality:

- Calculate quality using vanilla-compatible doctor, medicine, room/tool factors only after confirming the correct RimWorld API.
- If vanilla Tend APIs require spawned patient assumptions, do not call them directly on holder patients until tested.
- Prefer a service wrapper that has one implementation point for Tend call or custom treatment effect.

Safer patient handling:

- Preferred: treat the holder-contained patient in place if vanilla APIs safely support it.
- Fallback: temporarily materialize a hidden/internal treatment proxy only if a separate plan proves save/load and failure safety.
- Avoid spawning the patient onto the map just to tend, because it risks AI interruption, map reservations, pathing side effects, and pawn loss.

Deferred heavier option: doctor staff holder / treatment session

- This is a future design candidate, not current MVP scope.
- Add a second Medical Bay holder for doctors/staff, separate from the existing patient holder.
- Keep `medicalHeldThings` patient-only. Do not mix doctors into patient records, patient counts, launch blockers, health read-model rows, or patient eject commands.
- A doctor would still take a normal map job to walk to the shuttle interaction cell first.
- After arrival, a command/service could move the doctor into a dedicated staff holder and create a treatment session record keyed by doctor thing ID, patient thing ID, medicine mode, wait ticks, and session state.
- Treatment would then be driven by Medical Bay occupancy/service ticking, not by trying to run vanilla map pathing/reservation toils inside a holder.
- Each session round should keep the vanilla-like wait cadence, choose medicine through the existing treatment service/source boundaries, and call `TendUtility.DoTend` only through `MedicalBayTreatmentService`.
- Stop/failure paths must eject or recover the doctor safely, release the contained-patient treatment reservation, preserve the patient in the patient holder, and avoid medicine loss or duplication.
- Launch must remain blocked while either patient holder or staff-treatment sessions are active until a dedicated holder transfer policy exists.
- This option is attractive for immersion, but it is heavier than the current doctor-at-interaction-cell model because it adds a new holder, new staff records, save/load reconciliation, session ticking, doctor recovery/eject paths, UI state, and launch-blocker semantics.
- Do not implement this before a DevMode-only spike proves: doctor enters staff holder safely, one delayed Tend round works, doctor and patient remain recoverable, save/load preserves both holders, and interruptions do not strand pawns.

### M5E: Launch Transfer Policy

Goal: replace the temporary M3D launch blocker only if Medical Bay patients can safely survive launch, world travel, skyfaller travel, arrival, save/load, and failure paths.

Options:

- Keep blocking launch while patients are contained.
- Transfer Medical Bay holder and records through the launch payload/world object/arrival chain.
- Convert patients into the cargo/passenger loading flow before launch.

Recommendation: keep the M3D blocker until a dedicated transfer plan exists. If transfer is implemented, prefer holder transfer over cargo conversion because patients admitted to Medical Bay are semantically not ordinary cargo. Cargo conversion is simpler but would blur user expectations and medical state boundaries.

## Stabilization Options

### Option A: No Automatic Treatment

Medical Bay provides medevac, containment, eject, read-model health information, launch safety, and passive comfort only.

Gameplay value:

- Gives a safe evacuation and staging tool without replacing doctors.
- Keeps RimWorld medical gameplay intact.

Implementation risk:

- Low.

Save/load risk:

- Low. Existing holder/record save-load model remains enough.

Mod compatibility risk:

- Low. Hediffs are read-only.

Balance risk:

- Low. The module helps logistics and morale, not healing.

Recommendation:

- Recommended baseline and fallback.

### Option B: Low-Intensity Passive Stabilization, No Tend

Medical Bay provides a limited stabilizing effect, such as slowing deterioration from selected safe conditions, without calling Tend.

Gameplay value:

- Makes evacuation feel medically meaningful even before a doctor arrives.
- Helps distant emergency rescues.

Implementation risk:

- Medium to high. RimWorld hediff progression is not uniform, and modded hediffs may not expose safe generic knobs.

Save/load risk:

- Medium. Any tick-based modifier must persist enough state to avoid double-application or lost rollback.

Mod compatibility risk:

- High unless limited to vanilla-only hediff classes and explicitly documented.

Balance risk:

- Medium to high. Passive stabilization can replace medicine and doctors if too strong.

Recommendation:

- Not recommended for the first treatment milestone. Revisit only after M5A read-model and M5D doctor job research.

### Option C: Automatic Tend / Doctorless Tend

Medical Bay directly tends wounds without a doctor, possibly consuming medicine or using built-in module quality.

Gameplay value:

- Strong fantasy of an automated med pod.
- Powerful for expedition rescue.

Implementation risk:

- High. Tend APIs, medicine, quality, thought records, illness progression, modded hediffs, and failure paths all interact.

Save/load risk:

- High. Treatment progress, selected medicine, patient selection, and failure rollback need durable state.

Mod compatibility risk:

- High. Doctorless tending may bypass modded requirements or special hediff components.

Balance risk:

- High. It can trivialize doctors, hospital rooms, and medicine economy.

Recommendation:

- Do not implement in the MVP line. If desired later, make it a separate "automed suite" module with explicit balance costs, power demand, medicine consumption, and compatibility warnings.

## Hediff / Tend Boundaries

Read-only in M5A:

- `pawn.health.hediffSet.hediffs`,
- `Hediff.Bleeding`,
- `HediffSet.BleedRateTotal`,
- `HediffSet.PainTotal`,
- consciousness / moving / manipulation capacities,
- infection/immunity display values if exposed by vanilla hediff properties,
- tend status and quality if exposed without mutation.

Never directly change in M5A-M5B:

- injury severity,
- infection severity,
- immunity,
- bleeding flags,
- pain,
- capacity values,
- pawn health trackers,
- hediff comps.

Tend API policy:

- M5A and M5B must not call Tend.
- M5D may call Tend only after a spike confirms vanilla APIs are safe for holder-contained patients or after a safe treatment proxy design is accepted.
- Any Tend call must live behind a Medical Bay treatment service, not in UI or raw JobDriver code.

Modded hediff protection:

- Treat unknown hediffs as read-only.
- Do not assume every bleeding hediff is a vanilla injury.
- Do not directly alter hediff severity unless the implementation plan whitelists the exact vanilla type and fallback behavior.
- If a modded hediff has special tending components, prefer vanilla Tend path over custom mutation.

Infection/immunity:

- Read-only until a later explicit treatment milestone.
- Do not boost immunity passively in M5B.

Bleeding:

- Read-only in M5A.
- Passive bleeding stabilization is not recommended; if revisited, it must be vanilla-only and weaker than tending.

Pain:

- Read-only. Comfort thought may help mood but must not reduce pain stat or hediff pain.

## Medicine Consumption Design

Medicine sources:

- Doctor inventory: best first source for M5D.
- Loaded cargo: possible after M5C through a narrow service.
- Patient inventory: optional and lower priority.
- Dedicated Medical Bay stock: future feature, not required for M5.

Medicine quality selection:

- Respect pawn/doctor medical care settings if available.
- Prefer the lowest medicine tier that satisfies the selected treatment policy.
- Allow UI to show "none / herbal / industrial / glitterworld" need summary.

No medicine:

- Show no-medicine status in read model.
- Allow no-medicine tending only if vanilla and doctor settings allow it.
- Do not consume abstract medicine.
- Do not generate medicine.

Cargo medicine service requirements:

- Only use loaded/onboard cargo.
- Do not touch pending load queue.
- Do not expose cargo containers to JobDrivers or UI.
- Return a transactional handle if medicine must be moved before treatment.
- Roll back selected medicine on job failure unless treatment consumed it.

UI/read-model needs:

- Per patient: medicine needed, care policy, best available medicine, and blocking reason.
- Shuttle summary: onboard medicine counts by quality.
- Treatment job button: disabled reason if no doctor, no medicine, no powered Medical Bay, or patient already reserved.

## Doctor Job Design

Recommended future JobDef:

- `CT_Shuttle_TendMedicalBayPatient`

Targets:

- Target A: shuttle host.
- Patient selected by patient thing ID in job metadata or by service at job start.
- Optional Target B: medicine Thing only if it is map-spawned or carried by doctor. Cargo medicine should be handled through service, not raw target.

Patient selection:

- Service returns the highest-priority contained patient or validates a player-selected patient ID.
- Prioritize bleeding, untreated severe injuries, infection/tend expiration, low consciousness, high pain.

Reservation:

- Reserve shuttle through vanilla reservation.
- Reserve contained patient through Medical Bay service state, not map reservation.
- Reserve/move medicine through inventory/cargo service.

Tend quality:

- Use vanilla calculation where possible.
- Inputs may include doctor medical skill, manipulation/sight/consciousness, medicine quality, module quality, and power state.
- Do not invent high quality without cost.

Failure safety:

- Patient remains in Medical Bay holder.
- Medicine is returned or left in doctor inventory if not consumed.
- Doctor job ends incompletable with message.
- No patient despawn/drop occurs from a failed treatment job.

Doctor positioning:

- Doctor stands at shuttle interaction cell.
- Patient remains held unless a later spike proves safe temporary materialization.

Safer approach:

- Treat in holder through a service if vanilla APIs permit.
- If not, design a custom "stabilization record" instead of pretending to Tend. Do not spawn patient on map as a shortcut.

## Launch Transfer Policy

Current policy:

- M3D blocker remains active. Medical Bay patients block launch.
- M6.0 adds `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md` as the dedicated design for Habitat/Medical Bay holder launch transfer. It confirms the blocker should remain until a manifest/export/restore implementation is proven through launch, world travel, save/load, incoming impact, restore fallback, and failure rollback.

Allowing launch with patients requires carrying:

- `medicalHeldThings`,
- `ShuttleMedicalPatientRecord` list,
- pawn references,
- admission mode and admission tick,
- launch payload data,
- skyfaller payload data,
- world object payload data,
- arrival reconstruction data,
- failure recovery data.

Option 1: Continue blocking launch

- Safest.
- Clear player instruction: eject patients or use medevac cargo loading.
- Recommended until transfer is fully designed.

Option 2: Holder transfer

- Semantically best: Medical Bay patients remain Medical Bay patients.
- Requires payload serialization of holder and records.
- Must handle save/load in skyfaller/world object states.
- Must handle crash/destroy/arrival ejection.

Option 3: Convert to cargo/passengers

- Simpler integration with existing transporter flow.
- Risks confusing users: admitted patients become cargo/passenger queue.
- Must not silently remove comfort/medical status without UI.

Recommendation:

- Keep launch blocked for now.
- Later implement holder transfer only if world/skyfaller payload architecture is ready.
- Avoid cargo conversion except as an explicit command like "move Medical Bay patients to launch passenger loading".
- Prefer the M6.0 manifest route over permanent cargo conversion: export holder Things only as a travel/staging mechanism, keep record semantics in a shuttle-owned manifest, and restore Medical Bay patients back into Medical Bay records before vanilla unload/spawn paths can treat them as normal cargo.

## UI And Player Operations

Medical Bay patient panel should show:

- patient name and admission mode,
- downed/consciousness,
- pain,
- bleeding rate and bleeding severity,
- infection/immunity summary,
- tend status and tend quality,
- time since admission,
- comfort status,
- treatment reservation status,
- medicine need and available medicine summary,
- launch blocked status while patients are contained.

Stabilization status should show:

- no stabilization available,
- read-only monitoring only,
- comfort active,
- awaiting doctor,
- medicine missing,
- patient reserved by another doctor,
- unpowered,
- launch blocked.

Doctor job entry:

- Shuttle Medical Bay panel: "tend selected patient" and "tend most urgent patient".
- Shuttle right-click menu for doctor: "tend Medical Bay patient...".
- Do not let UI operate holder directly.

Medicine shortage:

- Show warning in Medical Bay panel.
- Show disabled reason on doctor job button.
- Load Cargo medevac panel can optionally show medicine shortage, but M2 loading behavior should remain cargo-command based.

Patient death:

- Read model displays dead patient state if still held.
- Eject/cleanup command must be explicit.
- Do not silently delete corpse or record.

Relation to M2 medevac:

- M2 is for getting injured pawns onto the shuttle through cargo/passenger loading.
- Medical Bay admission is separate containment inside a powered shuttle.
- Future UI can suggest medevac loading when launch is blocked by Medical Bay patients.

## Acceptance By Phase

### M5A Acceptance

Build:

- Release build passes.
- XML parse passes if XML changed.

Hand tests:

- Patients with bleeding/infection/pain display health summary.
- No patient health values change over time from M5A.
- Save/load preserves existing patients and read model rebuilds.

Forbidden:

- No Tend.
- No hediff mutation.
- No medicine consumption.
- No doctor job.
- No launch policy change.

Rollback point:

- Remove read-model/UI additions only.

### M5B Acceptance

Build:

- Release build passes.
- XML parse passes if XML changed.

Hand tests:

- If passive stabilization is rejected, no behavior changes.
- If implemented, effect is tiny, bounded, visible, and never Tend.
- Modded hediffs are ignored unless explicitly whitelisted.

Forbidden:

- No Tend.
- No surgery.
- No medicine consumption unless M5C completed.
- No direct infection/immunity/pain edits.

Rollback point:

- Disable stabilization tick behind profile/config gate.

### M5C Acceptance

Build:

- Release build passes.
- XML parse passes if XML changed.

Hand tests:

- Doctor inventory medicine is detected.
- Loaded cargo medicine is detected only through service.
- Pending load medicine is ignored.
- Failed selection/transfer does not delete medicine.

Forbidden:

- No cargo container access from UI or JobDrivers.
- No abstract medicine consumption.
- No generated medicine.

Rollback point:

- Disable cargo medicine source and fall back to doctor inventory only.

### M5D Acceptance

Build:

- Release build passes.
- XML parse passes.

Hand tests:

- Doctor can tend one contained patient.
- Multiple doctors cannot treat the same contained patient.
- Job failure preserves patient and medicine.
- Save/load mid-job does not lose patient.
- Treatment quality is explainable and bounded.

Forbidden:

- No surgery.
- No direct holder access from UI.
- No patient map-spawn shortcut unless separately approved.
- No treatment without a selected doctor path.

Rollback point:

- Disable doctor JobDef/FloatMenu/button while keeping read model and containment.

### M5E Acceptance

Build:

- Release build passes.
- XML parse passes if XML changed.

Hand tests:

- Patients survive launch, save/load during skyfaller/world travel, and arrival.
- Destroy/crash failure path preserves or explicitly resolves patients.
- Launch blocker is removed only for transfer-safe states.

Forbidden:

- No silent cargo conversion.
- No silent auto-eject.
- No lost records or pawns.

Rollback point:

- Restore M3D launch blocker.

## Recommended Next Step

Do M5A read-model only next.

Do not implement passive stabilization until M5A exposes enough health facts and a separate decision confirms that the effect is worth the mod compatibility risk.

Do not implement doctor job until medicine source and contained-patient reservation rules are designed in detail.

Do not remove the M3D launch blocker until a dedicated holder-transfer or explicit cargo-conversion policy is implemented and tested.

Technical debt to resolve before doctor treatment:

- A contained-patient reservation mechanism inside Medical Bay occupancy/service.
- A narrow medicine source service that can read doctor inventory and optionally loaded cargo without exposing cargo containers.
- A launch payload policy for non-cargo holders, or a deliberate decision to keep Medical Bay launch blocked.
- More complete read-model health fields for tend status, immunity/infection, and medicine need.
