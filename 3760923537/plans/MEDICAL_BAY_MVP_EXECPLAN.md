# MEDICAL_BAY_MVP ExecPlan

## Purpose

Plan a small, reviewable Medical Bay feature line for the modular shuttle.

Medical Bay is a new module/capability line. It must not rename Habitat, replace Habitat, or turn Habitat into a medical system. The first implementation path reuses the proven Habitat holder/eject/read-model safety patterns where appropriate, while keeping Medical Bay state, commands, records, and profile boundaries separate.

## Non-Goals

- Do not implement Medical Bay code in M0.
- Do not implement surgery in the MVP.
- Do not implement doctor jobs in the MVP.
- Do not implement tend quality in the MVP.
- Do not implement automatic hediff treatment in the MVP.
- Do not consume medicine or drugs in the MVP.
- Do not make Medical Bay cargo truth.
- Do not put runtime patients, live treatment progress, or pawn state in `ShuttleProfile`.
- Do not put installed module topology in `RuntimeState`.
- Do not make bridge code own Medical Bay orchestration.
- Do not let UI directly access holders, records, or mutable runtime state.

## Architectural Direction

Medical Bay follows this route:

1. Add a new module/capability line.
2. Keep profile data static and derived.
3. Keep live patient containment in a dedicated holder/record/service path, not in `ShuttleProfile`.
4. Use command handlers for writes.
5. Use read models for UI.
6. Reuse Habitat's safety lessons:
   - root holder ownership,
   - record reconciliation,
   - safe eject/drop paths,
   - map-null preservation,
   - launch fail-closed when occupants are inside,
   - save/load reconciliation.
7. Keep Habitat and Medical Bay boundaries clear.

## Milestones

### M0: Plan And Guardrails

Scope:

- Create/update root `AGENTS.md`.
- Create this ExecPlan.
- Record Medical Bay scope, non-goals, milestones, verification requirements, and decision log.
- Do not change C# behavior.
- Do not change gameplay XML.

Build/review boundary:

- Documentation-only.
- May run build as a no-regression check.

Acceptance:

- `AGENTS.md` includes Medical Bay guardrails.
- This plan exists and defines M1-M5.
- Progress, Verification, Decision Log, and Outcome are updated.

### M1: MedicalBay Profile-Only Capability

Scope:

- Add static Medical Bay module data.
- Add or extend module type definitions only as needed.
- Add `MedicalBayProfile` or equivalent typed profile section.
- Add contributor, accumulator fields, finalizer wiring, and `ShuttleProfile` access.
- Add profile validation for non-negative slots and finite positive static factors.
- Add XML defs only for profile capability if needed for review.

Explicitly out of scope:

- No pawn behavior.
- No holder.
- No patient records.
- No UI.
- No command.
- No surgery.
- No tending.
- No medicine consumption.
- No hediff treatment.

Build/review boundary:

- Must compile independently.
- Review focuses on AssemblyState/Profile/Runtime separation.

Acceptance:

- Installed Medical Bay module contributes static medical capability.
- `ShuttleProfile` remains non-persistent.
- No runtime patient state exists.
- Existing Habitat sleep/dining/joy behavior is unchanged.

### M2: Medevac Loading Support

Scope:

- Add load-cargo UI/read-model markers for injured pawns.
- Add one-click selection for medevac candidates if it can reuse the existing cargo command flow.
- Keep cargo truth in the existing cargo backend.
- Mark medevac capability in read models without adding medical holders.
- Add `MedicalEvacuationUtility.IsMedevacCandidate(pawn)` or equivalent selection helper.
- Treat `pawn.Downed` as one of the highest-priority medevac candidate signals.
- Ensure "select injured" / "select critical injured" actions prioritize downed pawns before less urgent candidates.
- When a downed pawn is selected for medevac loading, still route through `BeginLoadCargoCommand` and the vanilla transporter loading flow.
- Surface UI text explaining that downed patients will be carried aboard by a capable colonist.

Explicitly out of scope:

- No Medical Bay occupancy.
- No patient storage.
- No treatment.
- No medicine consumption.
- No direct cargo container mutation from UI.
- No new doctor jobs.
- No direct `DeSpawn` of downed pawns into a Medical Bay holder.
- No Medical Bay holder or admission jobs.

Build/review boundary:

- Must compile independently.
- Review focuses on UI read-model and command-only write path.

Acceptance:

- UI can identify likely medevac pawns.
- Downed pawns are recognized and prioritized as medevac candidates.
- Downed medevac selection uses existing cargo commands and transporter loading; it does not bypass loading by directly storing the pawn.
- UI communicates that downed patients require a mobile colonist to carry them aboard.
- Selection uses existing cargo command/backend boundaries.
- No Medical Bay holder exists yet.
- Existing cargo loading queue behavior is unchanged except for controlled selection intent.

### M3: Medical Occupancy Skeleton

Scope:

- Add dedicated Medical Bay holder/record/service/command/read-model.
- Implement safe contain, read, eject, save/load, and reconciliation.
- Add launch fail-closed if Medical Bay occupants are inside.
- Reuse Habitat safety patterns where appropriate, but do not merge Medical Bay into Habitat.
- Admission must distinguish two modes:
  - `SelfAdmit`: the patient can move and enters the Medical Bay themselves.
  - `CarriedAdmit`: the patient is downed, unconscious, or otherwise unable to move and is carried by another pawn.
- Downed, unconscious, or immobile pawns must not execute an `EnterMedicalBay` self-use job.
- Plan or implement the following M3 boundaries if Medical Bay containment is implemented:
  - `JobDriver_EnterMedicalBay` for mobile patients.
  - `JobDriver_CarryPatientToMedicalBay` for carried patients.
  - `MedicalBayUtility.CanAdmitPatient(...)`.
  - `MedicalBayUtility.CanCarryPatientToMedicalBay(...)`.
  - `CompShuttleMedicalBayOccupancy.TryAdmitPatient(...)`.
  - `CompShuttleMedicalBayOccupancy.TryAdmitCarriedPatient(...)`.
- The M3 first interaction path may be a shuttle right-click flow:
  - select a healthy/mobile colonist,
  - right-click the shuttle,
  - choose "Carry downed patient to Medical Bay...",
  - show a `FloatMenu` listing rescuable downed patients,
  - assign `CarryPatientToMedicalBay` for the chosen carrier/patient pair.

Explicitly out of scope:

- No treatment.
- No tend quality.
- No doctor job.
- No hediff changes.
- No medicine/drug consumption.
- No surgery.
- No passive joy/mood comfort yet unless explicitly split into this milestone by a plan update.
- No "selected healthy colonist right-clicks downed patient -> rescue to Medical Bay" polish in the first M3 slice, because that may require patching `FloatMenuMakerMap`.

Build/review boundary:

- Must compile independently.
- Review focuses on holder safety, save/load, ejection, map-null behavior, and launch blocking.
- Review carried-admission code separately from self-admission code.

Acceptance:

- Medical occupants are not lost on save/load.
- Medical occupants are not lost on shuttle despawn/destroy paths where map-safe ejection exists.
- Map-null paths preserve state instead of silently deleting pawns.
- UI reads a Medical Bay read model, not holder internals.
- Commands own all write actions.
- `SelfAdmit` is available only to patients that can execute the job themselves.
- `CarriedAdmit` requires a carrier that is mobile, capable of carrying, and able to reserve both the patient and the shuttle.
- `CarriedAdmit` requires the patient to be alive and not already inside another holder/container.
- `CarriedAdmit` requires available Medical Bay capacity.
- `CarriedAdmit` requires the shuttle to be spawned, reachable, and powered according to the Medical Bay utility checks.
- Admission failure never deletes the patient.
- Save/load during or after admission must not lose the patient.
- Medical Bay patients must not be mixed into Habitat sleeping, dining, or joy occupant records.

### M4: Passive Comfort MVP

Scope:

- Add passive comfort for conscious Medical Bay occupants.
- Maintain limited joy and/or mood comfort while contained.
- Add a Medical Bay comfort thought if minimum conditions are met.
- Keep comfort distinct from treatment.

Explicitly out of scope:

- No hediff treatment.
- No doctor job.
- No tend quality.
- No medicine/drug consumption.
- No surgery.
- No automatic curing.

Build/review boundary:

- Must compile independently.
- Review focuses on need mutation safety, thought deduplication, and no medical-treatment side effects.

Acceptance:

- Conscious contained patients can receive limited joy/mood support.
- Comfort does not heal injuries, tend wounds, improve immunity, or consume medicine.
- Comfort stops safely when module/power/occupancy becomes invalid.
- Existing Habitat joy system remains unchanged.

### M5: Stabilization Later

Scope:

- Design only.
- Document options for medicine consumption, tend quality, doctor jobs, bed compatibility, surgery boundaries, and hediff stabilization.
- Identify vanilla APIs and risks before implementation.

Explicitly out of scope:

- No implementation.
- No C# behavior changes.
- No XML gameplay changes unless the plan is explicitly updated.

Build/review boundary:

- Documentation-only.
- Review focuses on risk, boundaries, and future milestone slicing.

Acceptance:

- Follow-up stabilization design exists.
- It separates medicine inventory/cargo access, doctor work, and hediff mutation.
- It identifies save/load and failure-path requirements before any implementation begins.

### M6.3A: MedicalBay Patient Holder Transfer Local Roundtrip

Scope:

- Add only the local MedicalBay patient holder transfer roundtrip.
- Extend the holder launch manifest with MedicalBay patient entries.
- Add a dedicated local MedicalBay patient staging `ThingOwner` owned by `CompShuttleHolderLaunchTransferState`.
- Add DevMode export, rollback, restore, and manifest dump coverage.
- Preserve the current host-level aggregate MedicalBay holder; do not fake per-module `moduleInstanceID`.

Explicitly out of scope:

- No real launch export.
- No incoming impact restore.
- No launch blocker relaxation.
- No flight treatment, drug consumption, medicine consumption, or treatment reservation continuation.
- No per-module MedicalBay holder refactor.
- No ordinary cargo conversion.

Acceptance:

- MedicalBay patients can move from the MedicalBay holder to local patient staging and back.
- Manifest entries preserve patient identity and admission snapshot fields.
- Rollback and restore rebuild patient records and clear only MedicalBay patient entries on success.
- Staging and manifest are Scribe-saved and owned by the shuttle holder transfer state comp.
- Repeat export is refused while staging or manifest entries are active.
- Generic DevMode manifest clear refuses MedicalBay patient entries.
- No failure path destroys or vanishes a Pawn.

### M6.3B: MedicalBay Real Launch Export Failure Boundary

Goal:

- Validate the real launch failure boundary for MedicalBay patient holder transfer.
- Exercise `MedicalBay holder -> real launch handoff/staging -> rollback to MedicalBay holder` after normal cargo commit and before leaving skyfaller spawn.

Non-goals:

- No incoming impact restore.
- No flight treatment, drug consumption, medicine consumption, or treatment reservation continuation.
- No normal successful launch with MedicalBay patients.
- No relaxation of the ordinary MedicalBay occupied launch blocker outside the explicit DevMode failure-injection path.
- No per-module MedicalBay holder refactor and no ordinary cargo conversion.

Export boundary:

- MedicalBay patient export runs only after normal cargo handoffs are committed and before leaving skyfallers are created.
- M6.3B uses the same real launch handoff destination shape as Habitat holder transfer.
- The DevMode one-shot M6.3B path must force launch failure immediately after successful MedicalBay export and then rollback, so patients cannot depart before M6.3C arrival restore exists.

Rollback order:

- Rollback follows reverse export order.
- For the M6.3B forced failure path, MedicalBay rollback runs before any earlier holder/cold-cargo/normal-cargo rollback.
- Rollback failure must keep the manifest active for diagnostics and recovery.
- No failure path destroys or vanishes a Pawn.

Active transfer guards:

- Active MedicalBay patient manifest or staging blocks repeat launch.
- Active MedicalBay patient manifest or staging blocks removing/replacing MedicalBay modules.
- Generic DevMode manifest clear refuses MedicalBay entries.
- Because MedicalBay occupancy is host-level aggregate in this milestone, MedicalBay module guards are broad across all MedicalBay modules.

Failure-injection testing:

- A DevMode one-shot test flag allows a launch attempt with MedicalBay patients to pass validation only for this M6.3B rollback test.
- The launch execution must export patients to the real handoff, force a failure before skyfaller spawn, rollback patients to the MedicalBay holder, restore patient records, clear MedicalBay manifest entries, and then return a failed launch result.
- Successful launch with MedicalBay patients remains blocked until M6.3C arrival restore exists.
- Review follow-up changed the player-facing test entry to a direct DevMode rollback-test gizmo instead of routing through world targeting. The direct test still commits a real launch handoff and exercises export/rollback, but it never opens `WorldTargeter` and never relaxes normal MedicalBay occupied launch validation.

### M6.3C: MedicalBay Incoming Restore Before Impact

Goal:

- Restore MedicalBay patients exported into a real launch handoff back into the MedicalBay holder before `ModularShuttleIncoming.base.Impact()` can treat them as ordinary cargo.
- Validate `MedicalBay holder -> real launch handoff -> flight/save-load -> incoming pre-impact restore -> MedicalBay holder` through a DevMode one-shot path only.

Non-goals:

- No flight treatment, drug consumption, medicine consumption, treatment progress, automatic eject, or doctor behavior.
- No per-module MedicalBay holder refactor.
- No ordinary cargo conversion and no visible map fallback for MedicalBay patients.
- No formal relaxation of the ordinary MedicalBay occupied launch blocker outside the explicit DevMode restore test.
- No launch mass/capacity policy changes; M6.3D will handle formal blocker relaxation and mass integration if not already complete.

Incoming restore boundary:

- MedicalBay restore runs from the holder launch transfer service during `ModularShuttleIncoming.Impact()` and before ordinary `base.Impact()`.
- MedicalBay patients are searched in shuttle cargo staging/active transporter contents first and the incoming skyfaller container second.
- MedicalBay restore must not be cleared by Habitat or DevTest restore; each manifest record family clears only its own entries.

Two-phase restore design:

- Phase A builds a read-only plan from `MedicalBayPatient` manifest entries and staged pawns.
- The plan validates the MedicalBay occupancy comp, source pawn identity, defName, destroyed state, duplicate holder membership, slot capacity, and patient-record rebuild safety.
- Phase B moves pawns back to the MedicalBay holder, rebuilds patient records from manifest admission snapshots, marks entries restored, and removes only MedicalBay entries.
- If Phase B fails after moving any pawn, moved pawns are rolled back to their original source owner where possible and the manifest stays active.

Failure strategy:

- Failure must never Destroy/Vanish a Pawn.
- Failed restore keeps MedicalBay manifest entries active for diagnostics and recovery.
- Because `base.Impact()` follows this hook, unresolved MedicalBay manifest pawns still present in incoming/source holders are quarantined into `MedicalBayPatientStagingThings` instead of being allowed to fall through as ordinary cargo.
- Quarantine failure is logged as a critical recovery problem; the manifest remains active.

DevMode test checklist:

- Ordinary MedicalBay occupied launch remains blocked without the M6.3C one-shot flag.
- `[DEV] Enable MedicalBay launch restore test` allows exactly one supported real launch attempt with MedicalBay patients.
- Patients export into the real launch handoff, the leaving skyfaller departs, and incoming restore runs before `base.Impact()`.
- Landing restores patients to the MedicalBay holder, rebuilds patient records, clears MedicalBay manifest entries, and does not spawn patients on the map.
- Flight save/load preserves the manifest and the staged pawns in the real handoff.
- Corrupt/missing source data fails closed, keeps the manifest, and does not Destroy/Vanish or ordinary-drop patients.

### M6.3D: Formal MedicalBay Patient Launch Transfer

Goal:

- Promote MedicalBay patient holder launch transfer from DevMode restore test to the ordinary launch path.
- A shuttle with MedicalBay patients may launch when MedicalBay patient transfer prevalidation passes and the selected arrival action supports pre-impact restore.
- MedicalBay patient mass must count toward launch quote, cargo capacity validation, and displayed cargo mass usage.

Non-goals:

- No flight treatment, treatment progress, medicine consumption, tending automation, automatic eject, or doctor behavior.
- No per-module MedicalBay holder refactor.
- No patient admission/ejection gameplay changes.
- No new arrival action support beyond the already audited shuttle `LandInSpecificCell` and spawned `VisitSite` paths.

Formal launch rules:

- Active holder manifests or MedicalBay patient staging still block launch.
- Invalid MedicalBay patient records still block launch.
- Unsupported arrival actions still block launch with a MedicalBay-specific transfer reason.
- The M6.3B rollback test and M6.3C restore one-shot remain DevMode diagnostics only; ordinary launches no longer require either flag.

Mass integration:

- `ShuttleCargoSnapshot` records MedicalBay patient count and mass separately from ordinary cargo rows.
- Flight quote and validator include MedicalBay patient mass in loaded payload mass.
- Capacity checks treat MedicalBay patients like loaded payload so the MedicalBay holder cannot become a free mass pocket.

Verification:

- Ordinary launch with no patients remains unchanged.
- Ordinary launch with MedicalBay patients and a supported arrival succeeds without pressing the DevMode restore one-shot.
- MedicalBay patients export to the real launch handoff, survive flight/save-load, and restore to the MedicalBay holder before `base.Impact()`.
- Unsupported arrival actions still fail closed.
- Patient mass increases `LoadedCargoMassKg`, total launch mass, required energy, and cargo capacity usage.
- Flight treatment, medicine consumption, automatic eject, and per-module holders remain deferred.

## Cross-Cutting Safety Requirements

- Medical Bay must not change Habitat sleep, dining, cargo-food, or recreation behavior unless the active milestone explicitly says so.
- Medical Bay must not expose `ThingOwner` to UI.
- Medical Bay must not expose mutable record lists to UI.
- Medical Bay must not directly access `CompTransporter.innerContainer` from UI, JobDriver, or occupancy code.
- Downed, unconscious, or otherwise immobile patients must never be assigned self-admission jobs.
- Carried admission must keep carrier and patient responsibilities distinct: the carrier performs the job, the patient is the cargo/patient target.
- Failure paths must preserve the patient in their previous valid state or in a safe holder/map location; admission jobs must not delete patients.
- Launch validation must fail closed while Medical Bay occupants are contained.
- Save/load code must reconcile records to contained pawns.
- Map-null paths must preserve occupants rather than destroy or drop them blindly.
- Destroy/despawn paths must prefer safe eject when a map is available.
- Runtime truth belongs in runtime state or holder/records as appropriate, not in profile.

## Verification

Preferred command for implementation milestones:

```powershell
dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

M0 verification:

- Documentation files created/updated.
- No C# behavior code intentionally changed.
- Build may be run as a no-regression check.

M1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Medical Bay changes are profile-only static capability changes.
- No pawn behavior, holder, patient record, UI, surgery, tending, medicine, or hediff treatment code was added.

M1.1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Medical Bay polish remains profile-only and translation-only.
- No Medical Bay occupancy, holder, JobDriver, pawn needs, hediff, tending, surgery, Habitat behavior, or launch validation changes were added.

M1.2 verification:

- Documentation-only update.
- No C# behavior code, XML gameplay data, UI code, jobs, holders, or launch validation changes.
- Build not required for the documentation-only constraint update.

M2 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Load Cargo / Passengers UI medevac actions only adjust transient passenger transferables.
- Final loading still routes through `BeginLoadCargoCommand`, cargo backend `BeginLoading`, `AddToTheToLoadList`, and `TransporterUtility.InitiateLoading`.
- No Medical Bay holder, occupancy comp, patient record, admission JobDriver, treatment, tending, surgery, hediff mutation, pawn needs mutation, Habitat behavior change, or launch validation change was added.

M2.1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Medevac loading polish remains inside M2 UI/read-model/triage boundaries.
- `MedicalEvacuationUtility.cs` is included in the project file.
- English and Simplified Chinese medevac keyed translation entries are present.
- No Medical Bay occupancy, `ThingOwner`, patient record, admission JobDriver, hediff mutation, tending, surgery, doctor job, pawn needs mutation, Habitat behavior change, or launch validation change was added.

M3A verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Medical Bay containment is implemented as an independent comp/holder/record/service/command/read-model path.
- Patient slots are read from `ShuttleProfile.MedicalBay`; patient runtime state is not stored in profile.
- No treatment, passive comfort, doctor job, admission JobDriver, right-click menu, hediff mutation, direct pawn need mutation, Habitat behavior change, or launch validation change is added in this slice.

M3A.1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- `CompProperties_ShuttleMedicalBayOccupancy` remains wired onto `CT_ModularShuttleHost`.
- Medical Bay command/read-model/occupancy files remain included in the explicit project file.
- Medical Bay command translation keys are present in English and Simplified Chinese.
- No admission JobDriver, right-click menu, treatment, passive comfort, doctor job, Habitat behavior change, or launch validation change is added.

M3B verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Self-admission uses `CT_Shuttle_EnterMedicalBay` and `JobDriver_EnterMedicalBay`.
- The right-click entry creates a self-admit job only for mobile spawned patients; downed patients are rejected with a carried-admission message.
- The job admits through `ShuttleMedicalBayOccupancyService` and `CompShuttleMedicalBayOccupancy.TryAdmitSelfPatient`, not by directly manipulating holders.
- No carried admission, treatment, passive comfort, doctor job, hediff mutation, pawn joy gain, thought/memory, Habitat behavior change, or launch validation change is added.

M3B.1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Shared self-admit validation lives outside the AI namespace in `MedicalBayAdmissionValidator`.
- `CompShuttleMedicalBayOccupancy` does not depend on `AI.MedicalBay.MedicalBayUtility`.
- Unpowered Medical Bay self-admission returns `CT_Shuttle_MedicalBay_Unpowered`.
- `JobDriver_EnterMedicalBay` reserves with stackCount `-1`.
- No carried admission, treatment, passive comfort, doctor job, hediff mutation, pawn joy gain, thought/memory, Habitat behavior change, or launch validation change is added.

M3C verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Carried admission uses `CT_Shuttle_CarryPatientToMedicalBay` and `JobDriver_CarryPatientToMedicalBay`.
- The shuttle right-click entry lists carryable downed/immobile patients for a mobile carrier and creates the carried-admit job only.
- The job uses RimWorld carry toils to pick up the patient, then admits through `ShuttleMedicalBayOccupancyService` and `CompShuttleMedicalBayOccupancy.TryAdmitCarriedPatient`.
- `TryAdmitCarriedPatient` only accepts a patient already in the carrier's `carryTracker`; it does not reuse the spawned-only self-admit path.
- No treatment, passive comfort, doctor job, hediff mutation, pawn joy gain, thought/memory, Habitat behavior change, or launch validation change is added.

M3C.1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- XML parse check passes for active `Defs` and `Languages`.
- `JobDriver_CarryPatientToMedicalBay` no longer has a global `TargetIndex.A` despawn failure after the patient is carried.
- The carried-admit job registers a finish action that drops a still-carried patient near the shuttle/carrier if admission did not complete and a map is available.
- Carried-admit validation rejects non-humanlike, non-colonist, enemy, animal, or self-target patients in this MVP slice.
- Carried-admit validation rejects carriers already carrying a different thing.
- No treatment, passive comfort, doctor job, hediff mutation, pawn joy gain, thought/memory, Habitat behavior change, or launch transfer policy is added.

M3D verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- XML parse check passes for active `Defs` and `Languages`.
- `ShuttleController.BuildAssemblyReadinessIssues()` emits a distinct `medical-bay-occupied` Error issue when `CompShuttleMedicalBayOccupancy.HasPatients` is true.
- `ShuttleLaunchValidator.Validate()` explicitly blocks launch when Medical Bay patients are contained, even if a caller bypasses the UI/readiness display.
- No Medical Bay launch transfer, cargo conversion, automatic eject, treatment, passive comfort, doctor job, hediff mutation, pawn joy gain, thought/memory, or Habitat behavior change is added.

M4 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- XML parse check passes for active `Defs` and `Languages`.
- Passive comfort is driven only from `CompShuttleMedicalBayOccupancy` for held Medical Bay patients.
- Passive comfort base eligibility requires Medical Bay profile support, patient slots, power, consciousness above the comfort threshold, and no mental state.
- Joy gain is low intensity and capped by `MedicalBayProfile.PassiveJoyCapPct`.
- `CT_Shuttle_MedicalBayComfort` is applied through a non-stacking memory path and clamps the profile stage index.
- No treatment, stabilization, medicine consumption, doctor job, hediff mutation, launch policy change, or Habitat behavior change is added.

M4.1 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- XML parse check passes for active `Defs` and `Languages`.
- Passive joy and passive mood comfort are evaluated independently after shared base eligibility.
- Joy at cap or missing joy need only disables joy gain; it does not block Medical Bay comfort memory.
- Read models expose combined passive comfort status plus separate joy and mood comfort active/inactive reasons.
- `MedicalBayComfortUtility.cs` remains included in the project file, and `CT_Shuttle_MedicalBayComfort` remains a lightweight memory thought.
- No treatment, stabilization, medicine consumption, doctor job, hediff mutation, launch policy change, or Habitat behavior change is added.

M4.2 verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- XML parse check passes for active `Defs` and `Languages`.
- SelfAdmit, CarriedAdmit, holder/save-load, launch blocker, passive comfort, medevac loading UI, csproj, JobDef, ThoughtDef, and localization wiring were reviewed for regression risk.
- Medical Bay patient counting now fails closed by counting unique held pawns even if patient records have not reconciled yet.
- No treatment, stabilization, medicine consumption, doctor job, hediff mutation, automatic eject, launch transfer policy, or Habitat behavior change is added.

M5 design-only verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- `plans/MEDICAL_BAY_STABILIZATION_DESIGN.md` exists and covers M5A-M5E, stabilization options, Hediff/Tend boundaries, medicine sourcing, doctor-assisted tending, launch transfer policy, UI/player operation, acceptance criteria, and recommended next step.
- No C# behavior code, XML gameplay data, JobDef, Hediff mutation, medicine consumption, Tend call, surgery, doctor job, launch transfer, UI behavior code, or Habitat behavior change is added.

M6.3A verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- DevMode local export with no patients is a clean no-op.
- One patient exports to local staging, leaves the MedicalBay holder, and writes one `MedicalBayPatient` manifest entry.
- Rollback returns the patient to the MedicalBay holder, rebuilds the patient record, empties staging, and clears MedicalBay entries.
- Restore uses the separate restore path and reaches the same final state.
- Two patients roundtrip without duplicate records.
- Repeat export is refused while MedicalBay patient staging or manifest entries are active.
- Save/load during local staging preserves the staged Pawn and manifest.
- Patients do not spawn on the map during local export, rollback, or restore.
- MedicalBay patient entries block generic DevMode manifest clear.

M6.3B verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- DevMode one-shot flag exists for the M6.3B MedicalBay real launch rollback test.
- Normal successful launch with MedicalBay patients remains blocked unless that DevMode one-shot is active.
- The M6.3B path exports MedicalBay patients only after normal cargo commit and before leaving skyfaller spawn.
- The M6.3B path forces failure before skyfaller spawn, rolls MedicalBay patients back to the MedicalBay holder, and does not create a successful departure path.
- If MedicalBay rollback fails, recovery inspects MedicalBayPatient manifest pawns in committed handoffs, quarantines recoverable pawns into MedicalBay patient staging, and blocks normal cargo rollback while any manifest pawn remains in handoff containers.
- Active MedicalBay patient manifest/staging blocks repeat launch and MedicalBay module removal/replacement.
- Incoming impact restore, flight treatment, medicine consumption, per-module MedicalBay holder ownership, and ordinary cargo conversion remain unimplemented.

M6.3C verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- DevMode one-shot restore flag exists separately from the M6.3B direct rollback test.
- Normal MedicalBay occupied launch remains blocked unless the M6.3C restore test flag and a supported arrival action are active.
- MedicalBay patients export into the committed real launch handoff after cargo commit and before leaving skyfaller spawn.
- Incoming restore runs through `ShuttleHolderLaunchTransferService.TryRestoreMedicalBayPatientsBeforeImpact(...)` before `base.Impact()`.
- Restore searches shuttle cargo staging/active transporter contents and incoming skyfaller contents, rebuilds MedicalBay patient records, and clears only MedicalBay patient manifest entries on success.
- Restore failure keeps the manifest active and quarantines unresolved incoming/source pawns into `MedicalBayPatientStagingThings` before ordinary impact can spawn them as cargo.
- Flight treatment, medicine consumption, automatic eject, per-module MedicalBay holders, formal blocker relaxation, and launch mass integration remain deferred.
- Review hardening: MedicalBay incoming restore now reports a fatal unresolved status when quarantine cannot fully remove manifest pawns from incoming/source holders, and `ModularShuttleIncoming.Impact()` refuses to call `base.Impact()` in that fatal state.
- Usability follow-up: enabling the DevMode restore one-shot reports current transfer readiness, and unsupported arrival/failure paths while the flag is active no longer display the generic eject-patient blocker.

M6.3D verification:

- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Ordinary MedicalBay patient launch validation now uses `CanUseMedicalBayPatientLaunchTransfer(host, arrivalAction, out reason)` and does not require the M6.3C DevMode restore flag.
- `ElectricShuttleLaunchService` exports MedicalBay patients whenever they are held, except for the M6.3B forced rollback test path.
- MedicalBay Site / ClaimableSite destination preparation no longer requires the DevMode restore flag.
- `ShuttleCargoSnapshot.MedicalBayPatientMassKg` contributes to quote loaded payload mass and cargo capacity validation.
- Concurrent Habitat holder transfer remains blocked for MedicalBay patient transfer pending a separate mixed-holder audit.
- M6.4 treatment, medicine consumption, flight treatment progress, automatic eject, and per-module MedicalBay holders remain deferred.

MedicalBay module XML wiring audit verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `Defs/MedicalBay/Shuttle_MedicalBayModuleDefs.xml` defines one minimal `ShuttleMedicalBayModuleDef` for install/testing.
- The module uses `moduleTypeID` `medical-bay`, has one patient slot, supports medevac priority and passive comfort, and leaves stabilization disabled.
- Support and Living segment module allow-lists include `medical-bay`, so the module can install into existing optional module slots without adding new segment topology.
- No C# behavior code, holder behavior, Habitat behavior, launch blocker, treatment, stabilization, Tend, surgery, doctor job, Hediff mutation, or medicine consumption is changed.

M5A.1R verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `ShuttleMedicalBayReadModelBuilder` scans contained patient health/hediff data only for UI-facing read models and caps per-patient hediff summaries at 10 entries.
- Tendability/tended status is read through `Hediff.TendableNow(false)` and `HediffComp_TendDuration.AllowTend` / `IsTended`; no mutating `Hediff.Tended(...)`, Tend, surgery, doctor job, medicine consumption, Hediff mutation, stabilization, launch policy change, holder behavior change, comfort tick change, or Habitat behavior change is added.

M5A.2 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Shuttle control now has a Medical Bay tab that renders `ShuttleMedicalBayReadModel` / `ShuttleMedicalPatientReadModel` fields only.
- Per-patient display includes admission mode, consciousness, pain, bleeding status, medical summary, tend summary, infection summary, medicine-advice label, passive comfort status, joy comfort status, mood comfort status, and top hediff summaries.
- The Medical Bay UI does not access `patient.health`, holders, `ThingOwner`, or Medical Bay occupancy internals, and it adds no Tend, surgery, doctor job, medicine consumption, stabilization, automatic eject, launch transfer, launch validation, comfort ticking, or Habitat behavior changes.

M5A.3 verification:

- Documentation-only checkpoint added in `plans/MEDICAL_BAY_MVP_PLAYTEST_CHECKLIST.md`.
- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- No C# files, XML gameplay defs, language files, csproj entries, launch behavior, or Habitat behavior are intentionally changed.
- The checklist covers current MVP inventory, hand tests, failure-path tests, known limitations, balance notes, and next-stage candidates without authorizing treatment, Tend, surgery, medicine consumption, doctor jobs, stabilization, launch transfer, automatic eject, or Hediff mutation.

M5D.0 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `MedicalBayTreatmentService.TryTendContainedPatientNoMedicineForSpike(...)` is compiled as an isolated service method only; no UI, command, float menu, JobDef, JobDriver, Harmony patch, medicine source, Medical Bay bonus, launch transfer, launch validation, Habitat behavior, or automatic treatment path is added.
- The service calls only `TendUtility.DoTend(doctor, patient, null)` after validating a powered Medical Bay, a reachable spawned doctor, a contained unspawned patient, and at least one untended tendable hediff; it catches exceptions and checks post-call tended/untended state without falling back to `Hediff.Tended(...)`.
- Build/XML verification proves the spike API compiles and stays unconnected. Runtime safety for a real holder-contained patient is determined by invoking this service in a dev/test session; that gate was later satisfied by the M5D.0.1 in-game spike before M5D.1.

M5D.0.1 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- The spike invocation is visible only through the shuttle-owned right-click float menu when `Prefs.DevMode == true`.
- The selected pawn is passed as the doctor, each contained Medical Bay patient is passed by `thingIDNumber`, and feedback is shown through `Messages` plus dev log output.
- This remains a dev-only spike hook. It adds no formal UI button, command path, JobDef, JobDriver, Harmony patch, medicine source, Medical Bay bonus, launch transfer, launch validation, Habitat behavior, automatic treatment, or fallback hediff mutation.
- Automated build/XML validation cannot prove `TendUtility.DoTend` runtime safety against a holder-contained unspawned pawn; subsequent in-game hand testing confirmed the spike succeeded before M5D.1.

M3C.2 carried-admit job-count hotfix verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Newly created `CT_Shuttle_CarryPatientToMedicalBay` jobs set `job.count = 1` before `TryTakeOrderedJob`, so RimWorld `Toils_Haul.StartCarryThing(TargetIndex.A)` no longer receives the default `-1` count.
- Per playtest direction, no legacy queued-job or old-save compatibility fallback is added to the JobDriver.
- No automatic rescue assignment, WorkGiver, JobGiver, treatment, stabilization, medicine use, launch policy change, Habitat behavior change, or holder behavior change is added.

M5D.1 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `CT_Shuttle_TendMedicalBayPatient` uses the shuttle as the only map target and stores the holder-contained patient thing ID in `job.count`; the patient is never used as a path target.
- `CompShuttleMedicalBayOccupancy` owns contained-patient treatment reservations, releases them on job finish/interruption and ejection/removal paths, and clears stale reservations on tick/load reconciliation.
- `MedicalBayTreatmentService.TryTendContainedPatientNoMedicine(...)` is the only formal path that calls `TendUtility.DoTend(doctor, containedPatient, null)`.
- The player entry is a shuttle right-click float-menu option for the selected doctor; the menu only queues the job and does not directly Tend or mutate holder contents.
- No medicine source, medicine consumption, cargo medicine, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

M5D.1.1 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `CT_Shuttle_TendMedicalBayPatient` still exists, its `driverClass` points to `JobDriver_TendMedicalBayPatient`, and `JobDriver_TendMedicalBayPatient.cs` remains included in the project file.
- English and Simplified Chinese keyed translations include all formal treatment keys: tend option/job labels, no-tendable, reserved, doctor unavailable, failed/succeeded, no-medicine notice, unpowered, and patient-not-held.
- Formal treatment doctor eligibility now requires a spawned, alive, non-downed, non-mental-state, player-faction humanlike colonist who can manipulate, is not incapable of caring/doctoring, is on the shuttle map, and can reach the shuttle interaction cell.
- Treatment reservation now refuses or clears reservations when the patient no longer has an untended tendable hediff.
- The formal right-click option and success message surface the no-medicine treatment notice while still consuming no medicine.
- The DevMode spike remains a `[DEV]`-labeled test entry only; the formal Tend option does not use the dev label.
- No medicine source, medicine consumption, cargo medicine, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

M5D.1.2 verification:

- Documentation-only update to `plans/MEDICAL_BAY_MVP_PLAYTEST_CHECKLIST.md` and this ExecPlan.
- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- The playtest checklist now covers M5D.1/M5D.1.1 normal no-medicine Tend flow, doctor eligibility, treatment reservation behavior, failure paths, boundary checks, known limitations, and next-stage candidates.
- No C#, XML gameplay defs, language files, medicine source, medicine consumption, Tend bonus, Harmony patch, stabilization, launch blocker, or Habitat behavior is changed.

MedicalBay UX1 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Shuttle control Medical Bay tab now exposes panel-driven actions for self-admit candidate selection, carried-admit patient/carrier selection, contained-patient no-medicine doctor Tend assignment, and patient/all-patient eject.
- Panel actions queue the existing `CT_Shuttle_EnterMedicalBay`, `CT_Shuttle_CarryPatientToMedicalBay`, and `CT_Shuttle_TendMedicalBayPatient` jobs or execute `EjectMedicalBayPatientsCommand`; they do not call `TendUtility`, mutate hediffs, or access the Medical Bay holder directly.
- Right-click shuttle entries remain available as shortcuts.
- No medicine source, medicine consumption, cargo medicine, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

MedicalBay UX1.1 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Medical Bay panel candidate FloatMenu headers now read as title-style `— Select patient —`, `— Select carrier —`, and `— Select doctor —` in English and Simplified Chinese.
- Boundary review confirms panel self-admit only queues `CT_Shuttle_EnterMedicalBay`, carried-admit only queues `CT_Shuttle_CarryPatientToMedicalBay`, doctor Tend only queues `CT_Shuttle_TendMedicalBayPatient`, and eject only sends `EjectMedicalBayPatientsCommand`.
- No medicine source, medicine consumption, cargo medicine, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, direct holder mutation, direct hediff mutation, launch policy change, launch blocker change, or Habitat behavior change is added.

MedicalBay carried-admit carrier candidate hotfix verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Carried-admit carrier validation now requires a player-controlled humanlike colonist before reach/reservation checks, so panel candidate menus and right-click carry options do not list animals, enemies, guests, prisoners, or other non-player pawns as carriers.
- The fix only narrows carrier eligibility; it does not change patient eligibility, holder behavior, job flow, treatment, medicine, launch blocking, or Habitat behavior.

M5D.2.0 verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `MedicalBayTreatmentService.TryTendContainedPatientWithDoctorInventoryMedicineForSpike(...)` compiles as a dev-only spike path and reuses the M5D.1 contained-patient, doctor, shuttle, powered, reservation-conflict, and tendable validation.
- The spike searches only the selected doctor's inventory for real `Medicine` things and accepts only `stackCount == 1` medicine until stack consumption behavior is proven.
- The DevMode right-click entry is separate from the formal no-medicine Tend option and does not change `CT_Shuttle_TendMedicalBayPatient`.
- Automated verification cannot prove runtime medicine consumption; in-game hand testing must confirm whether vanilla `TendUtility.DoTend(doctor, containedPatient, medicine)` consumes exactly one medicine and keeps the patient held.
- No cargo medicine, medicine source service, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

M5D.2.1 doctor inventory medicine formal verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `CT_Shuttle_TendMedicalBayPatient` remains the explicit no-medicine job.
- `CT_Shuttle_TendMedicalBayPatientWithMedicine` is added as a separate formal JobDef that shares `JobDriver_TendMedicalBayPatient` and selects the doctor-inventory medicine mode by `job.def`.
- The right-click shuttle entry and Medical Bay panel show distinct medicine and no-medicine treatment choices instead of silently changing mode based on the assigned doctor's inventory.
- The medicine-mode job requires usable `Medicine` in the assigned doctor's inventory and passes exactly one Medicine to vanilla `TendUtility.DoTend`.
- Stacked doctor inventory medicine uses `SplitOff(1)` before Tend, with best-effort return/drop rollback if the split medicine remains unconsumed after failure.
- The no-medicine job continues to pass `medicine = null` and remains available as the fallback player choice.
- Patient inventory medicine and cargo medicine are not searched, reserved, moved, or consumed.
- No Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

M5D.2.1.1 doctor inventory medicine polish verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Doctor inventory medicine selection reads the contained patient's `playerSettings.medCare` and filters candidate Medicine with vanilla `MedicalCareUtility.AllowsMedicine(...)`.
- Medicine selection remains doctor-inventory-only and uses `StatDefOf.MedicalPotency` to prefer higher-potency allowed Medicine.
- The formal medicine path reports `CT_Shuttle_MedicalBay_NoAllowedDoctorMedicine` separately from "no doctor medicine" when a doctor carries Medicine but the patient's medical care policy disallows it.
- Stack-count handling remains one-unit-only for formal Tend: stack-count-one Medicine is passed directly, larger stacks are split with `SplitOff(1)` before Tend, and unconsumed split medicine is returned or dropped on failure.
- The playtest checklist now includes a manual `10 -> 9` doctor inventory medicine stack test and failure rollback/drop checks.
- No cargo medicine, map stockpile medicine, pending-load medicine, patient inventory medicine, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

M5D.2.2 doctor inventory medicine checkpoint verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- This checkpoint is documentation-only and changes no C#, XML gameplay defs, localization, or gameplay behavior.
- The stable treatment baseline is now documented as explicit doctor-assisted Medical Bay Tend only: no-medicine Tend and doctor-inventory Medicine Tend are supported.
- Holder-contained patients remain valid targets for vanilla `TendUtility.DoTend` through `MedicalBayTreatmentService`; patients must remain in the Medical Bay holder after Tend.
- Doctor-inventory Medicine is the only implemented medicine source. Cargo medicine, map stockpile medicine, pending-load medicine, and patient inventory medicine are not searched, reserved, transferred, or consumed.
- Stack-count handling remains one Medicine per Tend: larger doctor inventory stacks use `SplitOff(1)` with best-effort return/drop protection for unconsumed split medicine on failure.
- The regression checklist now captures single Medicine, stack `10 -> 9`, patient medical care policy, no-medicine fallback, interruption, patient eject, unpowered shuttle, and treatment reservation release scenarios.
- Cargo medicine source design, Medical Bay Tend quality offset, Harmony patches, surgery, stabilization tick, automatic treatment, and launch transfer policy remain unimplemented future work.

M5D.2.3 vanilla Tend loop research verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Added `plans/MEDICAL_BAY_TEND_LOOP_RESEARCH.md` as a research-only document.
- Local RimWorld `Assembly-CSharp.dll` was inspected with Mono.Cecil IL output for `JobDriver_TendPatient`, `Toils_Tend`, `TendUtility`, `WorkGiver_Tend`, and `HealthAIUtility`.
- Research confirms vanilla `JobDriver_TendPatient` loops inside one job, running a wait and `FinalizeTend`/`DoTend` round until the patient no longer needs tending or the job is stopped.
- Research confirms one `TendUtility.DoTend` can tend multiple hediffs through `GetOptimalHediffsToTendWithSingleTreatment(...)`, especially medicine-backed injury groups and `tendAllAtOnce` hediff defs.
- Research confirms vanilla wait duration is based on `600 / doctor.GetStatValue(StatDefOf.MedicalTendSpeed)`, while medicine and bed affect quality rather than wait time.
- Research confirms vanilla `DoTend` consumes the medicine argument by decrementing stack count by one when `stackCount > 1`, or destroying a single-count medicine.
- M5D.2.4 recommendation is to use a same-job Medical Bay Tend loop with one vanilla-style wait per `DoTend` round, per-round medicine re-selection, explicit no-fallback behavior for medicine-only mode, centralized treatment service mutation, and fail-closed reservation/medicine rollback handling.
- No C#, XML gameplay defs, localization, loop Tend implementation, medicine source changes, Tend quality bonus, Harmony patch, stabilization, launch blocker change, or Habitat behavior change is added.

M5D.2.4 Medical Bay Tend loop verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `MedicalBayTreatmentService` now exposes read-only continuation helpers for counting untended tendable hediffs, checking whether a contained patient still needs Tend, and verifying whether the current reserved doctor can continue the selected no-medicine or doctor-inventory-medicine mode.
- `JobDriver_TendMedicalBayPatient` now runs a same-job loop: check continuation, wait one vanilla-style Tend duration, call one service Tend round, then jump back to the continuation check.
- Each Tend round still calls exactly one centralized service method. The JobDriver does not call `TendUtility`, `Hediff.Tended(...)`, or mutate hediffs directly.
- Tend wait duration is `ceil(600 / doctor MedicalTendSpeed)` ticks, clamped to a minimum of `60` ticks and a maximum of `2500` ticks.
- The no-medicine job performs every round with `medicine = null`.
- The doctor-inventory medicine job rechecks allowed doctor inventory Medicine each round and stops with a depletion/remaining-wounds message if the doctor runs out or policy blocks the carried Medicine. It does not silently fall back to no-medicine.
- Each medicine-backed round still uses at most one doctor-inventory Medicine through the existing `SplitOff(1)` plus rollback/drop protection.
- Final success is reported once when no untended tendable hediffs remain; failure/stop messages are reported once for early stops.
- Medical Bay panel/right-click text now describes Tend actions as continuing "until done", and panel buttons expose the detailed mode text through tooltips.
- No cargo medicine, map stockpile medicine, pending-load medicine, patient inventory medicine, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, or Habitat behavior change is added.

M5D.2.4.1 Tend loop QA polish verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `MedicalBayTreatmentService` now marks whether a formal medicine-mode Tend round took Medicine from a larger stack through `SplitOff(1)`.
- If a successful Tend leaves a split Medicine alive, unheld, and unspawned, the service emits a DevMode warning and uses the existing return/drop recovery path so the split item is not orphaned. Destroyed Medicine, held Medicine, and spawned Medicine are left to vanilla/current state.
- `JobDriver_TendMedicalBayPatient` message behavior was rechecked: no per-round success messages are emitted, `loopFinished` gates final success/stop messages to one per job, and the existing finish action releases contained-patient treatment reservation on success, fail, or interruption.
- The playtest checklist now explicitly covers multi-round no-medicine Tend, per-round medicine consumption, `10 -> 7` or better after three rounds, medicine depletion without no-medicine fallback, interruption/failure reservation release, no patient loss, no split-medicine swallow, cargo exclusion, and launch blocker regression.
- No cargo medicine, Medical Bay Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch policy change, launch blocker change, Habitat behavior change, UI-direct Tend, or direct hediff mutation is added.

M5C.0 cargo medicine source design verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Added `plans/MEDICAL_BAY_CARGO_MEDICINE_DESIGN.md` as a design-only cargo medicine source checkpoint.
- Current cargo code inspection confirms loaded cargo real Things live in resolved `CompTransporter` direct held contents / `innerContainer`; pending load queue lives separately in `leftToLoad`.
- Cargo snapshots are read-only projections for UI/diagnostics and must not be used as mutation or ownership truth.
- The existing `IShuttleCargoResourceBroker` is def/count oriented and can consume or transfer abstract matching stacks, but it does not provide the specific real `Medicine` Thing transaction that `TendUtility.DoTend` needs.
- The recommended future path is a narrow Medical Bay cargo supply source modeled after `ShuttleHabitatFoodSource`, with one-Medicine withdrawal, medCare filtering, potency ordering, and cargo/doctor/drop rollback.
- No C#, XML gameplay defs, localization, formal cargo-medicine UI, formal job mode, Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch blocker change, or Habitat behavior change is added.

M5C.1 cargo medicine source interface / read-only listing verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Added `IShuttleMedicalSupplySource` and `ShuttleLoadedCargoMedicineSupplySource` as read-only Medical Bay supply listing boundaries.
- The source scans only loaded cargo contents from resolved `CompTransporter.GetDirectlyHeldThings()` / `innerContainer`; it does not read `leftToLoad`, map stockpiles, cargo snapshots, or abstract cargo resource counts.
- Added `ShuttleMedicineSupplyReadModel` fields for medicine def/defName, label, stack count, potency, patient-medCare allowed flag, source label, and source thing ID diagnostics.
- `ShuttleMedicalBayReadModel` now exposes loaded cargo medicine stack count, total count, allowed count, summary label, and read-only medicine rows.
- Each Medical Bay patient read-model row now exposes loaded cargo medicine allowed count and summary label for that patient's current `medCare` policy.
- The Medical Bay panel shows loaded cargo medicine totals and a display-only warning that cargo medicine is not yet used for Medical Bay tending.
- No cargo medicine withdrawal, reservation, `SplitOff`, consumption, formal Tend job mode, DevMode cargo Tend spike, Tend quality bonus, Harmony patch, stabilization, launch blocker change, or Habitat behavior change is added.

M5C.2 DevMode-only loaded cargo medicine Tend spike verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `ShuttleLoadedCargoMedicineSupplySource.TryTakeOneLoadedMedicineForPatient(...)` can take exactly one allowed real Medicine from resolved loaded transporter contents and return an `IShuttleMedicalSupplyWithdrawal`.
- The withdrawal records source/taken thing IDs, source stack count before/current, source label, and the taken real Medicine Thing for spike diagnostics.
- Rollback order is original cargo container, doctor inventory, shuttle-near drop, then doctor-near drop. Returning to cargo calls `CompTransporter.Notify_ThingAdded(...)`.
- The take path scans only `CompTransporter.GetDirectlyHeldThings()` loaded cargo. It does not scan `leftToLoad`, map stockpiles, `ShuttleCargoSnapshot`, or `IShuttleCargoResourceBroker`.
- `MedicalBayTreatmentService.TryTendContainedPatientWithLoadedCargoMedicineForSpike(...)` performs the one-round DevMode Tend spike and logs medicine/source stack/destroy state plus patient held/spawned state.
- `ShuttleMedicalBayFloatMenuUtility` exposes `[DEV] Tend contained MedicalBay patient with loaded cargo medicine spike` only under `Prefs.DevMode`.
- No formal cargo medicine JobDef, Tend loop integration, regular UI button, cargo medicine gameplay, Tend quality bonus, Harmony patch, stabilization, launch blocker change, Habitat behavior change, or formal no-medicine/doctor-inventory behavior change is added.

M5C.2.1 loaded cargo medicine spike no-op guard verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Medical Bay treatment gates and health read-model tendable counts now align with vanilla `Hediff.TendableNow(false)` / `HasHediffsNeedingTend(false)` so a DevMode cargo-medicine spike refuses before taking cargo medicine when vanilla `TendUtility.DoTend` would no-op.

M5C.3 formal loaded cargo medicine verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `CT_Shuttle_TendMedicalBayPatientWithMedicine` now means "available medicine": each Tend round tries allowed doctor inventory Medicine first, then one real allowed loaded cargo Medicine.
- Cargo Medicine is taken only from loaded `CompTransporter.GetDirectlyHeldThings()` contents through `IShuttleMedicalSupplyWithdrawal`; pending load queues, map stockpiles, cargo snapshots, and abstract cargo resource counts are not used.
- No-medicine Tend remains a separate explicit `CT_Shuttle_TendMedicalBayPatient` job and is not used as an automatic fallback when medicine runs out.
- No Tend quality bonus, Harmony patch, stabilization tick, launch blocker change, Habitat behavior change, UI-direct Tend, or manual hediff mutation is added.

M5C.3.1 loaded cargo medicine UI text polish verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Medical Bay panel cargo-medicine notice now uses `CT_Shuttle_MedicalBay_CargoMedicineUsableNotice` instead of the stale `CT_Shuttle_MedicalBay_CargoMedicineNotYetUsable` key.
- English and Simplified Chinese text now state that loaded cargo medicine can be used by Tend with available medicine, with doctor inventory medicine used first.
- This is text/documentation polish only and does not change treatment logic, medicine source priority, launch behavior, Habitat behavior, or any Medical Bay treatment boundaries.

MedicalBay doctor-tend wording polish verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Medical Bay patient-row button and shuttle right-click text now describe doctor assignment/tending instead of sounding like automatic Medical Bay treatment.
- The formal path still queues `CT_Shuttle_TendMedicalBayPatient` and uses `medicine = null`; it does not add medicine-backed treatment, automatic treatment, cargo medicine, or UI-direct Tend.

M6.0 holder launch transfer lifecycle design verification:

- Added `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md` as design-only research for Habitat/Medical Bay holder launch transfer.
- Updated `plans/MEDICAL_BAY_STABILIZATION_DESIGN.md` to point launch-transfer planning at the M6.0 manifest/export/restore design.
- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- No C# gameplay behavior, XML gameplay defs, language files, Habitat behavior, Medical Bay behavior, launch validation, or current blocker policy was intentionally changed by M6.0.

M6.0.1 holder launch safety baseline verification:

- Removed the temporary Habitat launch blocker bypass used for holder-loss testing.
- Habitat holder occupants again produce a readiness error and fail explicit launch validation.
- Medical Bay holder patients remain blocked by readiness and explicit launch validation.
- Holder transfer remains unimplemented: no manifest, export, restore, `ActiveTransporterInfo`, incoming impact, or cargo-flow behavior was added.
- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes.

M6.1 DevMode dummy holder transfer spike verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- `CompShuttleHolderLaunchTransferState` is mounted on `CT_ModularShuttleHost` and owns only the DevMode M6.1 dummy holder plus shuttle-owned manifest.
- `ShuttleHolderLaunchTransferService` exports only DevTest holder contents after cargo commit and before leaving skyfaller spawn, rolls them back before cargo rollback on failure, and restores them before incoming `base.Impact()`.
- DevMode-only gizmos can add ordinary map item Things to the dummy holder, dump/clear the manifest, and eject dummy holder contents.
- Habitat and Medical Bay occupied-holder launch blockers remain active; no real Habitat occupants, Medical Bay patients, Habitat records, Medical Bay patient records, or treatment reservations are transferred.

M6.1.1 Dev holder transfer wiring / safety polish verification:

- XML parse check passes for active `Defs` and `Languages` when read as UTF-8 XML: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- Confirmed `CompProperties_ShuttleHolderLaunchTransferState` is wired on `CT_ModularShuttleHost` in `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`.
- `ModularShuttleIncoming.Shuttle` now scans the incoming skyfaller container for a `ThingWithComps` with `CompModularShuttleCore` before falling back to index zero.
- DevMode clear-manifest gizmo text now states that it clears only the manifest and does not move/recover Things.
- Restore failure remains logged and non-blocking for `base.Impact()` in M6.1; Habitat and Medical Bay blockers remain active.

M6.1.2 Dev holder transfer spike checkpoint verification:

- Documentation-only checkpoint based on in-game hand testing.
- DevTest holder accepted ordinary item Things including packaged survival meals and pistols, and ejected them back to the map.
- DevTest holder items survived normal launch and landing, restored to the dummy holder, and could be ejected after arrival.
- DevTest holder items survived save/load during world travel and restored to the dummy holder after landing.
- No tested DevTest item was observed to disappear, duplicate, remain as ordinary cargo, or be spawned by incoming impact before dummy-holder restore.
- This checkpoint does not validate real Habitat occupants, Medical Bay patients, pawn/world-pawn handling, Habitat records, Medical Bay records, treatment reservations, caravan arrival, or formal launch blocker relaxation.

M6.2A.0 Living Habitat / Recreation boundary audit verification:

- Documentation-only audit; no C#, XML, launch, Habitat, Recreation Room, or Medical Bay gameplay behavior changed.
- Added `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md` as the detailed M6.2A audit.
- Confirmed `CompShuttleHabitatOccupancy` currently owns one root holder plus separate sleep, dining, and joy record lists.
- Confirmed Recreation Room modules are joy-only XML definitions with sleep/dining support disabled and joy support enabled.
- Confirmed installable Living Habitat sleep/dining XML exists in `Defs/Habitat/Shuttle_HabitatModuleDefs.xml` with `CT_Shuttle_Habitat_I` through `CT_Shuttle_Habitat_IV`.
- Documented sleep snapshot fields: pawn identity, `restStartTick`, `restedTicks`, `isSleeping`, export phase, and diagnostics.
- Documented dining snapshot fields: pawn identity, food identity/stack count, `diningStartTick`, `chewTicksLeft`, `chewTicksTotal`, `isDining`, `finalized`, paired activity ID, export phase, and diagnostics.
- Documented dining food transaction risk and the requirement that dining pawn and dining food export/rollback/restore atomically.
- Recommended manifest-authoritative export over adding exported/transferring state to live records for the first M6.2A implementation.
- Confirmed current launch readiness and launch validation still use `HasAnyOccupants`, so sleep, dining, and joy occupants all remain blocked until their separate transfer policies are proven.
- Updated `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md` to split M6.2 into M6.2A Living Habitat sleep/dining transfer and M6.2B Recreation Room joy transfer.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.

M6.2A.1 Living Habitat manifest extension verification:

- Extended `ShuttleHolderLaunchManifestConstants` with Living Habitat holder kinds `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood`, activity kinds `Sleep` and `Dining`, and record-kind constants.
- Extended `ShuttleHolderLaunchManifestEntry` with Scribed activity, grouping, sleep snapshot, and dining/food snapshot fields plus post-load defaults and debug-dump output.
- Added primitive-field helpers on `ShuttleHolderLaunchManifest` to add Habitat sleep, dining pawn, and dining food entries, and to find entries by activity ID or holder kind.
- DevTest manifest behavior remains represented by `DevTest` holder kind and is not converted to Habitat schema.
- No Habitat export, restore, record mutation, launch validation change, blocker relaxation, Recreation Room transfer, or Medical Bay transfer was implemented.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.2 adds DevMode-only Living Habitat export/rollback helpers, keeps incoming restore unimplemented for Habitat, and keeps formal Habitat/MedicalBay launch blockers active.
- M6.2A.2 verification: sleep/dining manifest snapshot fields are populated through `CompShuttleHabitatOccupancy`, dining pawn/food entries share `ActivityID`, rollback rebuilds live records from manifest, and DevTest restore now filters only `DevTest` entries so Habitat living manifest entries are not accidentally restored to the dummy holder.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.2.1 verification: active holder-transfer manifests produce readiness and launch-validation errors, Habitat living export refuses non-empty local staging, and DevMode clear-manifest refuses Habitat living entries.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.3 verification: DevMode local-staging restore reconstructs sleep/dining records from manifest, removes only Habitat living entries on success, and keeps launch guard active on failure.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.4 verification: DevMode one-shot launch flag gates validation, real launch export uses committed shuttle handoff `ActiveTransporterInfo.innerContainer`, incoming restore runs before `base.Impact()`, and rollback hooks run before cargo rollback on launch failure.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.4.1 verification: incoming Habitat living restore is manifest-driven and no longer fails solely because `Prefs.DevMode` is false, while the one-shot launch-start flag and gizmo remain DevMode-only.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.4.2 verification: Habitat living export/restore uses non-merging transfers for manifest Things so stackable dining food keeps identity, and incoming restore can recover one unambiguous matching dining food stack for older manifests whose food already merged.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.4.3 playtest checkpoint: user hand testing verified the normal Habitat occupied blocker without the DevMode flag, successful DevMode one-shot real launch handoff for one sleeping pawn plus one dining pawn/packaged-survival-meal pair, save/load during travel, landing without observed pawn loss, and no observed cargo loss.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.5.0 verification: added the documentation-only formal readiness audit in `plans/HABITAT_LIVING_FORMAL_TRANSFER_READINESS.md` and linked it from the M6 holder transfer design docs. This did not change C#, XML gameplay defs, language files, launch validation, incoming impact, export/restore behavior, Habitat records, Medical Bay behavior, or occupied-holder blockers.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.5.1 verification: Living Habitat sleep/dining launch transfer is now formally gated and exported without the DevMode one-shot flag. `CanTransferLivingForLaunch(...)` and `TryExportLivingForLaunch(...)` are non-Dev helpers; validator/readiness suppress Habitat occupied errors only for supported sleep/dining state; export runs after cargo commit and before leaving skyfaller spawn; joy, Medical Bay, active manifest, null arrival, caravan arrival, unknown holders, orphan food, and invalid records remain blocked.
- XML parse check passes for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.5.1.1 verification: Living Habitat dining restore now batch-allocates paired food entries so several dining pawns eating the same stackable food def can recover after launch/incoming stack identity changes. Exact food IDs are reserved first; oversized stacks are split to the manifest count; missing exact IDs use remaining exact-split stacks before falling back to the older unique matching def/count stack rule.
- XML parse check passes for `Defs`, `Languages`, `Patches`, and `About` when read as UTF-8 XML: 58 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.5.1.2 verification: Living Habitat launch restore now preflights mixed sleep/dining manifests before moving any sleep pawn back into the holder, and formal restore failure safe-ejects found unresolved manifest Things near the incoming shuttle before falling back to Dev staging quarantine.
- XML parse check passes for `Defs`, `Languages`, `Patches`, and `About` when read as UTF-8 XML: 58 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.5.2 verification: Living Habitat formal incoming restore now uses a read-only plan, a move-only apply phase, and a final record commit phase. Failed apply rolls moved Things back to original owners or safe-ejects them while keeping the manifest active.
- XML parse check passes for `Defs`, `Languages`, `Patches`, and `About` when read as UTF-8 XML: 58 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.5.1.1 Launch GroupID safety verification: launch handoff planning now allocates a vanilla transporter group ID when the resolved shuttle transporter group still has `groupID = -1`, and launch service fail-fast validation runs before holder export and before leaving skyfaller creation.
- XML parse check passes for `Defs`, `Languages`, `Patches`, and `About` when read as UTF-8 XML: 58 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.6 verification: DevMode logs now record selected arrival action type/string and Habitat transfer diagnostics, and Living Habitat transfer now returns a specific unsupported-arrival failure for non-whitelisted arrival actions. No new distant quest/site/settlement/caravan path is formally supported.
- XML parse check passes for `Defs`, `Languages`, `Patches`, and `About` when read as UTF-8 XML: 58 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passes with 0 warnings and 0 errors.
- M6.2A.6.1 verification: XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors after adding transfer-aware `VisitSite` options for Site / ClaimableSite targets and accepting spawned `TransportersArrivalAction_VisitSite` in the Living Habitat supported-arrival predicate.
- M6.2B.0 verification: documentation-only audit added for Recreation Room / joy occupant transfer. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.1 verification: XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors after extending the holder manifest schema for future Recreation Room joy entries.
- M6.2B.0/B.1 boundary cleanup verification: before M6.2B.2, `rg` confirmed `AddHabitatJoyEntry(...)` was schema-only and formal Living Habitat validation failed closed when `joyOccupants.Count > 0`. This was later superseded by M6.2B.5 for joy-only formal launch transfer; mixed sleep/dining + joy remains blocked.
- M6.2A.6.1 safe VisitSite polish verification: formal Living Habitat validation still fails closed when `joyOccupants.Count > 0`, and the Site / ClaimableSite path remained sleep/dining-only at that milestone. M6.2B.5 later added a separate joy-only formal path without changing the M6.2A Living Habitat gate.
- M6.2A.6.1 playtest checkpoint verification: documentation records hand-tested ClaimableSite coverage for sleeping colonists, dining occupant + food, mixed sleep/dining, save/load during flight, Habitat-holder restore, and no dining-food duplication/loss. This checkpoint changed documentation only; XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2A.5.2 naming/failure policy polish verification: formal sleep/dining transfer messages no longer describe production export/restore as a DevMode spike; final launch/readiness reasons distinguish joy unsupported, invalid Habitat transfer state, unsupported arrival, active manifest, and MedicalBay occupied. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.2 verification: DevMode-only Habitat joy local staging export/rollback was added without connecting real launch handoff, incoming restore, formal validator relaxation, or new arrival support. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.3 verification: DevMode-only Habitat joy local staging restore was added without connecting real launch handoff, incoming restore, formal validator relaxation, or new arrival support. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.4 verification: DevMode-only, one-shot, joy-only real launch handoff spike was added. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.4.1 playtest checkpoint verification: documentation records joy-only DevMode real launch handoff manual test results, including ordinary map landing, save/load during flight, incoming pre-`base.Impact()` restore, joy record field recovery, manifest cleanup, and no ordinary cargo spawn. This checkpoint changed documentation only. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.5 verification: formal joy-only Habitat launch transfer gate/export/rollback wiring was added without mixed joy+sleep/dining support, MedicalBay transfer, or new arrival support. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2B.5.1 verification: joy-only Site / ClaimableSite `VisitSite` compatibility was added by reusing the vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` fallback with transfer-aware Habitat holders. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.0 verification: documentation-only mixed Habitat occupant transfer audit added `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md` and cross-references. No C#, XML gameplay defs, language files, validator, export, restore, or incoming impact behavior changed. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.1 verification: added only a read-only mixed Habitat restore plan helper and diagnostics data structures; no production restore/export/validator/incoming path calls it yet. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.2 verification: added DevMode-only mixed Habitat local staging export/restore/rollback for sleep/dining/joy without connecting real launch handoff, incoming restore, validator relaxation, MedicalBay transfer, or new arrival support. Follow-up safety polish made the older living-only and joy-only DevMode local restore/rollback tools refuse mixed manifests. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.2.1 verification: documentation-only playtest checkpoint records successful DevMode local staging mixed export/restore coverage for sleep + joy, dining + joy, and sleep + dining + joy, with records restored, dining food preserved, staging emptied, and manifest cleanup confirmed. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.3 verification: added a DevMode-only one-shot mixed real launch handoff spike. Mixed validation requires the one-shot flag, export uses the committed launch `ActiveTransporterInfo.innerContainer`, incoming restore uses unified mixed restore before `base.Impact()`, and ordinary mixed launch remains blocked without the flag. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.3.1 verification: documentation-only playtest checkpoint records successful mixed real launch handoff testing for sleep + joy, dining + joy, and sleep + dining + joy through real launch handoff, world travel/save-load, incoming pre-`base.Impact()` restore, Habitat-holder recovery, record restoration, dining-food preservation, and manifest cleanup. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.4 verification: formal mixed Habitat launch transfer gate/export/rollback wiring was added. Mixed sleep/dining + joy no longer requires DevMode one-shot flag, export uses the committed `ActiveTransporterInfo.innerContainer`, incoming restore remains unified before `base.Impact()`, and supported arrivals remain unchanged. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2C.5 verification: obsolete holder-transfer DevMode buttons were removed from the visible gizmo surface. Manifest dump remains, and clear-manifest is now labeled `[DEV DANGER] Clear non-Habitat test manifest only` and refuses Habitat manifest entries. Formal Habitat transfer paths, MedicalBay blockers, and arrival support were not changed. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- Comment pass verification: added maintenance comments across Habitat/Recreation, MedicalBay, and holder-transfer boundaries without changing gameplay logic, XML defs, launch behavior, or transfer semantics. XML parse passed for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.3A verification: DevMode-only MedicalBay patient local export/rollback/restore code was added without real launch wiring or blocker relaxation. Release build passed with 0 warnings and 0 errors. In-game local roundtrip and save/load staging checks remain the required manual validation.
- P0 spawned-pawn holder transfer hardening verification: `rg` confirmed the only remaining `DeSpawnOrDeselect(DestroyMode.Vanish)` call is inside `ShuttlePawnHolderTransferUtility.TryMoveSpawnedPawnIntoHolderSafely(...)`, and Release build passed with 0 warnings and 0 errors.
- MedicalBay patient transfer lifecycle hardening verification: export now creates manifest entries only during movement commit, removes patient records/reservations only after the whole move batch succeeds, and restores patients through a read-only plan plus movement commit plus final record/manifest commit. Quarantine paths release patient reservations when the MedicalBay comp is available. Release build passed with 0 warnings and 0 errors.

## Progress

- 2026-04-29 M0 started: read architecture docs, acceptance checklist, module gameplay design, tech debt, and current Habitat holder/read-model/launch/profile/runtime references.
- 2026-04-29 M0 completed: root guardrails updated and this Medical Bay MVP ExecPlan created.
- 2026-04-29 M1 started: read profile/module type/contributor/finalizer chain and implemented static Medical Bay profile contribution.
- 2026-04-29 M1 completed: added `ShuttleMedicalBayModuleDef`, Medical Bay module type catalog entry, `MedicalBayProfile`, contributor, accumulator/sink/finalizer wiring, and csproj entries.
- 2026-04-29 M1.1 completed: polished Medical Bay profile gates, made passive comfort def validation conditional on passive-comfort support, and added module type translation keys.
- 2026-04-30 M1.2 completed: documented downed-patient medevac and admission rules for M2/M3 without implementing code.
- 2026-04-30 M2 completed: added read-only medevac triage utility, Load Cargo read-model medevac summary fields, passenger-tab medevac selection buttons, and English/Simplified Chinese UI keys.
- 2026-04-30 M2.1 completed: increased medevac panel height, made medevac auto-selection skip multi-pawn transferables, and switched severe bleeding detection to read-only total bleed rate with a conservative fallback.
- 2026-04-30 M3A completed: added independent Medical Bay occupancy skeleton with private holder, lightweight patient records, eject command/service boundary, read model, host comp wiring, and save/load reconciliation.
- 2026-04-30 M3A.1 completed: verified host comp/csproj wiring, added the single-patient eject translation/result path, clarified spawned-only admission, and documented no-map destroy recovery limits.
- 2026-04-30 M3B completed: added self-admit utility checks, `AdmitMedicalBayPatientCommand`, service admission path, `JobDriver_EnterMedicalBay`, `CT_Shuttle_EnterMedicalBay` JobDef, and shuttle right-click entry for mobile patients.
- 2026-04-30 M3B.1 completed: moved shared self-admit validation and shuttle float-menu helper to the non-AI `Source/Medical` layer, split unpowered feedback from missing Medical Bay feedback, fixed reservation stackCount, and verified XML/csproj/translation wiring.
- 2026-04-30 M3C completed: added carried-admission validation, `JobDriver_CarryPatientToMedicalBay`, `CT_Shuttle_CarryPatientToMedicalBay`, service/occupancy carried-admit entry, shuttle right-click carry options, and carried-admit localization.
- 2026-04-30 M3C.1 completed: removed post-carry patient despawn failure, added carried-job finish cleanup, restricted carried patients to humanlike colonists, rejected self-target and carrier-already-carrying-other cases, and verified job/XML/project/translation wiring.
- 2026-04-30 M3D completed: added a temporary Medical Bay occupied launch blocker through readiness issue projection and explicit launch validation, with English/Simplified Chinese messaging.
- 2026-04-30 M4 completed: added passive Medical Bay comfort utility, occupancy comfort ticking, capped joy support, non-stacking comfort thought, read-model comfort status fields, ThoughtDef, and English/Simplified Chinese localization.
- 2026-04-30 M4.1 completed: split passive joy and passive mood comfort eligibility, added separate read-model fields/reasons, and verified ThoughtDef/project/localization wiring.
- 2026-04-30 M4.2 completed: ran integration QA across Medical Bay M2-M4 paths, verified build/XML/project/localization wiring, and hardened Medical Bay patient counting against orphan held pawns before record reconciliation.
- 2026-04-30 M5 design-only completed: created `plans/MEDICAL_BAY_STABILIZATION_DESIGN.md` to plan read-model stabilization, passive-stabilization decision, medicine integration, doctor-assisted tending, and launch transfer policy without behavior changes.
- 2026-04-30 MedicalBay module XML wiring audit/fix completed: confirmed no active MedicalBay module XML existed, added a minimal installable `CT_Shuttle_MedicalBay_I` module def, added English/Simplified Chinese DefInjected labels/descriptions, and allowed `medical-bay` modules in support/living segment optional slots without changing C# behavior.
- 2026-04-30 M5A.1R completed: expanded the Medical Bay patient health read model with read-only hediff/tend/bleeding/infection-like/medicine-advice summaries and localized labels without adding treatment behavior.
- 2026-04-30 M5A.2 completed: added a shuttle control Medical Bay health tab that displays M5A.1R read-model fields, top hediff summaries, and passive comfort status without scanning hediffs or adding medical actions.
- 2026-04-30 M5A.3 completed: added `plans/MEDICAL_BAY_MVP_PLAYTEST_CHECKLIST.md` to document the current MVP feature inventory, playtest paths, failure-path checks, limitations, balance notes, and deferred next-stage candidates.
- 2026-04-30 M5D.0 completed: added an isolated `MedicalBayTreatmentService` spike method to validate no-medicine `TendUtility.DoTend` against a Medical Bay holder-contained patient without adding gameplay entry points or medicine/doctor-job systems.
- 2026-04-30 M5D.0.1 completed: added a `Prefs.DevMode`-only shuttle right-click float-menu invocation for the M5D.0 spike service, passing the selected pawn as doctor and the chosen contained Medical Bay patient by thing ID.
- 2026-04-30 M3C.2 hotfix completed: set `job.count = 1` when creating right-click carried-admit jobs so vanilla haul carry toils do not log an invalid `-1` count.
- 2026-04-30 M5D.1 completed: promoted the successful contained-patient Tend spike into `CT_Shuttle_TendMedicalBayPatient`, added holder-patient treatment reservations, a formal no-medicine treatment service path, and a selected-doctor shuttle right-click entry without adding medicine, bonus, Harmony, stabilization, or automatic treatment.
- 2026-04-30 M5D.1.1 completed: tightened formal doctor eligibility, surfaced no-medicine wording on the formal tend path, treated no-longer-tendable patients as stale treatment reservations, and reconfirmed JobDef/project/localization wiring.
- 2026-04-30 M5D.1.2 completed: updated the Medical Bay MVP playtest checklist with doctor-assisted no-medicine Tend normal-path tests, doctor eligibility cases, reservation/failure-path coverage, boundaries, known limitations, and next-stage candidates.
- 2026-04-30 MedicalBay UX1 completed: added Medical Bay panel action buttons for self-admit, carried-admit, no-medicine doctor Tend assignment, and patient eject while preserving the existing right-click shuttle shortcuts.
- 2026-04-30 MedicalBay UX1.1 completed: polished Medical Bay panel candidate menu titles, documented the read-only map-scan boundary, and refreshed playtest checklist coverage for panel-driven admission/tend/eject actions.
- 2026-04-30 MedicalBay carried-admit carrier candidate hotfix completed: tightened carrier validation so carried-admit menus list only player-controlled humanlike colonists who also pass movement, manipulation, reachability, reservation, and availability checks.
- 2026-04-30 M5D.2.0 completed: added a DevMode-only doctor-inventory medicine Tend spike for holder-contained Medical Bay patients, restricted to single-count medicine stacks and logging medicine stack/destroy details before and after `TendUtility.DoTend`.
- 2026-04-30 MedicalBay doctor-tend wording polish completed: changed formal treatment UI text from ambiguous "no-medicine treatment" wording to doctor-assignment wording while preserving the same doctor job behavior.
- 2026-04-30 M5D.2.1 completed: split formal doctor-assisted Tend into explicit no-medicine and doctor-inventory-medicine JobDefs, added panel/right-click choices for both modes, and kept medicine use limited to one item from the assigned doctor's inventory.
- 2026-04-30 M5D.2.1.1 completed: tightened doctor-inventory medicine selection to respect patient medical care policy, prefer higher-potency allowed Medicine, distinguish policy-blocked medicine from missing medicine, and document stack-count hand tests.
- 2026-04-30 M5D.2.2 completed: documented the doctor-inventory medicine checkpoint and regression baseline for no-medicine Tend, doctor-inventory Medicine Tend, stack splitting, rollback/drop protection, cargo exclusion, and deferred next-stage treatment work.
- 2026-04-30 M5D.2.3 completed: researched vanilla `JobDriver_TendPatient` / `TendUtility` loop behavior and documented a future Medical Bay same-job Tend loop recommendation without implementing code.
- 2026-04-30 M5D.2.4 completed: changed formal Medical Bay doctor-assisted Tend jobs to loop within the same JobDriver until the contained patient has no untended tendable hediffs or a stop condition fires, with one vanilla-style wait and one service Tend call per round.
- 2026-04-30 M5D.2.4.1 completed: added QA polish for medicine-mode Tend loops by guarding successful split-stack Medicine against an alive/unheld/unspawned orphan state and documenting loop/reservation regression checks.
- 2026-04-30 M5C.0 completed: documented the cargo medicine source design, confirmed loaded cargo real Thing ownership, and recommended a future Medical Bay supply source interface without implementing formal cargo medicine gameplay.
- 2026-04-30 M5C.1 completed: added a read-only Medical Bay cargo medicine supply source, exposed loaded cargo medicine summaries in the Medical Bay read model, and displayed cargo medicine availability in the Medical Bay panel without enabling cargo medicine treatment.
- 2026-04-30 M5C.2 completed: added a DevMode-only one-round loaded cargo medicine Tend spike with a real-Medicine withdrawal/rollback handle, leaving formal cargo medicine gameplay deferred.
- 2026-05-01 M5C.2.1 completed: tightened Medical Bay tendability checks to the same vanilla gate used by `TendUtility.DoTend`, preventing the loaded cargo medicine spike from withdrawing medicine for patients that only looked tendable through the broader read model.
- 2026-05-01 M5C.3 completed: formally connected loaded cargo Medicine as the second source for medicine-mode Medical Bay Tend, after doctor inventory Medicine and before stopping for no available medicine.
- 2026-05-01 M5C.3.1 completed: replaced the stale Medical Bay cargo medicine "not yet usable" panel notice with accurate available-medicine Tend wording and updated cargo medicine design notes.
- 2026-05-01 M6.0 completed: documented the shuttle holder launch transfer lifecycle, including current vanilla/project launch flow, manifest placement, export/restore transactions, Habitat and Medical Bay record handling, failure paths, and phased M6.1-M6.4 implementation route without changing gameplay code.
- 2026-05-01 M6.0.1 completed: restored the launch safety baseline by removing the temporary Habitat occupied-holder bypass from readiness issues and explicit launch validation; Medical Bay occupied-holder blockers remain active and holder transfer remains unimplemented.
- 2026-05-01 M6.1 completed: added a DevMode-only dummy holder launch transfer spike with a shuttle-owned manifest comp, export after cargo commit, rollback before cargo rollback, restore before incoming impact, and dev gizmos for adding/dumping/clearing/ejecting test items while leaving real Habitat/MedicalBay blockers active.
- 2026-05-01 M6.1.1 completed: confirmed the DevTest holder transfer state comp is wired on the real shuttle host, made incoming shuttle lookup scan for `CompModularShuttleCore`, clarified manifest-only clear wording, and documented restore-failure/base-impact behavior without entering real Habitat/MedicalBay transfer.
- 2026-05-01 M6.1.2 completed: recorded successful in-game DevTest holder transfer checkpoint results for ordinary items across add/eject, launch/landing, and save/load during world travel while keeping real Habitat/MedicalBay transfer out of scope.
- 2026-05-01 M6.2A.2 completed: added a DevMode-only Living Habitat export/rollback spike for sleep pawns and dining pawn/food pairs, using manifest-authoritative snapshots and a private `ActiveTransporterInfo.innerContainer` staging holder without incoming restore or blocker relaxation.
- 2026-05-01 M6.2A.2.1 completed: added active-manifest launch/readiness blocking, empty-staging enforcement for Habitat living export, and clear-manifest refusal for Habitat living entries while keeping M6.2A.2 as a local staging export/rollback spike.
- 2026-05-01 M6.2A.3 completed: added a DevMode-only local-staging restore spike that restores Habitat sleep pawns and dining pawn/food pairs from `devHabitatLivingActiveTransporter.innerContainer`, rebuilds records, and clears only Habitat living manifest entries on success.
- 2026-05-01 M6.2A.4 completed: added a one-shot DevMode real launch handoff spike for supported Living Habitat sleep/dining, exporting to the committed launch `ActiveTransporterInfo.innerContainer` and restoring before incoming `base.Impact()` while keeping formal blockers unchanged.
- 2026-05-01 M6.2A.4.1 completed: removed the DevMode gate from incoming Habitat living launch restore so an in-flight manifest can restore after save/load even if DevMode is disabled, while keeping spike startup DevMode-only.
- 2026-05-01 M6.2A.4.2 completed: made Habitat living transfer identity-preserving for stackable dining food by using non-merging transfers and adding a conservative one-stack food recovery fallback for older merged manifests.
- 2026-05-01 M6.2A.4.3 completed: recorded the successful Living Habitat real launch handoff playtest checkpoint for sleep/dining, save-load during travel, landing, and cargo preservation while keeping formal blocker relaxation deferred.
- 2026-05-01 M6.2A.5.0 completed: added a documentation-only formal readiness audit for promoting the DevMode one-shot Living Habitat sleep/dining launch transfer to a normal launch path, including formal validator rules, readiness issue design, export/restore formalization, failure policy, Dev naming cleanup, playtest checklist, and next-stage recommendation.
- 2026-05-01 M6.2A.5.1 completed: formalized Living Habitat sleep/dining launch transfer by extracting non-Dev validation/export helpers, aligning validator/readiness gates, and wiring formal export into launch after cargo commit without requiring the DevMode one-shot flag.
- 2026-05-01 M6.2A.5.1.1 completed: hardened Living Habitat dining restore for multiple simultaneous same-def dining foods by allocating paired food entries as a batch and splitting oversized matching stacks instead of failing on ambiguous per-entry fallback.
- 2026-05-01 M6.2A.5.1.2 completed: hardened mixed sleep/dining restore by preflighting all sleep pawn, dining pawn, and dining food allocations before moving any restored pawn, and by safe-ejecting unresolved manifest Things on formal restore failure.
- 2026-05-01 M6.2A.5.2 completed: converted formal Living Habitat incoming restore into a three-phase transaction: read-only restore plan, move-only apply with original-owner rollback, and final record commit after every sleep/dining move succeeds.
- 2026-05-01 M6.2A.5.1.1 Launch GroupID safety fix completed: ensured launch cargo handoff planning initializes a valid vanilla transporter group ID before holder export and added fail-fast launch validation for invalid committed handoff group IDs.
- 2026-05-01 M6.2A.6 completed: added DevMode arrival-action diagnostics and a narrow fail-closed supported-arrival predicate for Living Habitat sleep/dining transfer; distant quest/site/settlement/caravan paths remain audit-only and unsupported until proven to use the modular incoming restore seam.
- 2026-05-01 M6.2A.6.1 completed: added a narrow Site / ClaimableSite compatibility path that creates explicit edge/center `TransportersArrivalAction_VisitSite` options when vanilla site shuttle options are absent because all non-downed colonists are inside Living Habitat holders.
- 2026-05-01 M6.2A.6.1 playtest checkpoint completed: recorded ClaimableSite hand-test results and reaffirmed forbidden joy, MedicalBay, caravan, settlement, space, null-arrival, and unknown modded arrival paths.
- 2026-05-01 M6.2A.5.2 naming/failure policy polish completed: cleaned formal sleep/dining transfer messages away from Dev/spike wording, improved readiness/final-launch failure reason selection, and confirmed restore failure still prefers visible safe eject before debug staging quarantine.
- 2026-05-01 M6.2B.0 completed: added a documentation-only Recreation Room / joy occupant transfer audit, confirming joy records need a separate manifest/export/restore path before launch blockers can be relaxed for joy occupants.
- 2026-05-01 M6.2B.1 completed: extended the shuttle holder launch manifest schema so future Recreation Room joy entries can be represented without connecting joy export, restore, validation, or blocker relaxation.
- 2026-05-01 M6.2B.2 completed: added DevMode-only Habitat joy local staging export/rollback, snapshotting joy records to manifest and rebuilding them on rollback without touching formal launch handoff or incoming restore.
- 2026-05-01 M6.2B.3 completed: added DevMode-only Habitat joy local staging restore, restoring staged joy pawns to the Habitat holder and rebuilding joy records from manifest fields without touching formal launch handoff or incoming restore.
- 2026-05-02 M6.2B.4 completed: added DevMode-only joy-only real launch handoff spike with a one-shot flag, real launch handoff export, incoming pre-impact restore, and launch-attempt flag cleanup.
- 2026-05-02 M6.2B.4.1 completed: recorded manual playtest results and boundaries for the DevMode-only joy real launch handoff spike without changing C#, XML, language files, or gameplay.
- 2026-05-02 M6.2B.5 completed: formalized joy-only Habitat launch transfer as an ordinary launch path, while keeping mixed sleep/dining + joy, MedicalBay patients, active manifests, and unsupported arrivals fail-closed.
- 2026-05-02 M6.2B.5.1 completed: extended the existing safe Site / ClaimableSite `VisitSite` fallback to joy-only Habitat transfer without adding mixed support, MedicalBay transfer, or new arrival classes.
- 2026-05-02 M6.2C.0 completed: added a documentation-only mixed sleep/dining/joy transfer audit and designed the future unified mixed export/restore transaction.
- 2026-05-02 M6.2C.1 completed: added a read-only mixed Habitat restore plan helper that preflights sleep, dining, dining food, and joy manifest entries together without moving Things, creating records, clearing manifest entries, or changing launch behavior.
- 2026-05-02 M6.2C.2 completed: added DevMode-only mixed Habitat local staging export, restore, and rollback gizmos that snapshot sleep/dining/joy together, move them through the private staging holder, and rebuild records transactionally without enabling formal mixed launch.
- 2026-05-02 M6.2C.2.1 completed: recorded successful manual mixed local staging playtests and froze the safety baseline that mixed manifests must be recovered only through mixed restore or mixed rollback.
- 2026-05-02 M6.2C.3 completed: added a DevMode-only one-shot mixed real launch handoff spike with flagged validator allowance, real handoff export, skyfaller-failure rollback, and unified incoming mixed restore before `base.Impact()`.
- 2026-05-02 M6.2C.3.1 completed: recorded successful manual mixed real launch handoff playtests and kept the formal mixed gate deferred to M6.2C.4.
- 2026-05-02 M6.2C.4 completed: formalized mixed sleep/dining + joy Habitat launch transfer for the existing supported arrival set without adding MedicalBay transfer or new arrival classes.
- 2026-05-02 M6.2C.5 completed: removed obsolete holder-transfer spike DevMode gizmos while retaining manifest dump and restricted non-Habitat manifest clear diagnostics.
- 2026-05-02 comment pass completed: added concise boundary and transaction comments to Habitat/Recreation, MedicalBay, and holder-transfer code without changing behavior.
- 2026-05-02 M6.3A completed: added DevMode-only MedicalBay patient local export, rollback, and restore through a dedicated holder-transfer-state staging owner and MedicalBay manifest entries, without wiring real launch or relaxing MedicalBay occupied launch blockers.
- 2026-05-02 M6.3B completed: added a DevMode-only one-shot real launch rollback test for MedicalBay patients. The test path allows validation only for the explicit rollback spike, exports patients into the committed launch handoff after normal cargo commit, forces failure before skyfaller spawn, and rolls patients back without enabling successful departure.
- 2026-05-02 M6.3B review fix completed: hardened MedicalBay rollback failure recovery so normal cargo rollback cannot proceed while MedicalBay manifest pawns remain in committed handoffs; recoverable pawns are quarantined into MedicalBay patient staging and the manifest stays active for recovery.
- 2026-05-03 M6.3B hang hotfix completed: replaced the one-shot "enable then use normal launch" DevMode flow with a direct `[DEV] Run MedicalBay launch rollback test` gizmo. Normal launch/readiness once again always blocks MedicalBay patients; the Dev test prepares and commits the real cargo handoff internally, exports MedicalBay patients, forces rollback, and never opens world targeting or permits departure.
- 2026-05-03 M6.3B hang investigation continued: the direct Dev test no longer calls ordinary cargo prepare/commit or transporter group resolution. It now creates a synthetic `ActiveTransporter` handoff container and logs step markers around prevalidation, handoff creation, MedicalBay export, rollback, and completion so any remaining freeze can be localized by the last emitted log line.
- 2026-05-03 M6.3B synthetic handoff root-cause fix: confirmed vanilla `ActiveTransporterInfo.SetShuttle(host)` despawns and stores the shuttle Thing. The synthetic Dev handoff no longer calls `SetShuttle`, starts with an empty `ActiveTransporterInfo.innerContainer`, and must never take ownership of the shuttle host.
- 2026-05-03 M6.3C completed: added a separate DevMode restore-test one-shot, real launch handoff export without forced rollback, MedicalBay incoming pre-`base.Impact()` restore, and failure quarantine to MedicalBay patient staging while leaving formal MedicalBay occupied launch blocked outside the explicit Dev test.
- 2026-05-03 M6.3C review hardening completed: added fatal unresolved incoming restore status, explicit success/quarantined/fatal DevMode diagnostics, and a `ModularShuttleIncoming.Impact()` guard that holds impact instead of calling `base.Impact()` while MedicalBay manifest pawns may remain in incoming/source owners.
- 2026-05-03 M6.3C usability follow-up completed: the DevMode restore one-shot now immediately reports current transfer readiness, and launch/readiness failures while the one-shot is active surface the real blocker instead of falling back to the generic "eject patients" MedicalBay occupied message.
- 2026-05-03 M6.3C DevMode button clarity follow-up completed: the M6.3B rollback test now explicitly says it does not arm M6.3C, and the M6.3C gizmo shows an ARMED label while the restore flag is active.
- 2026-05-03 M6.3C one-shot consumption fix completed: validation, arrival, quote, cargo prepare, or other failures before MedicalBay export no longer consume the restore one-shot; it is cleared only after the launch path reaches the MedicalBay patient export branch.
- 2026-05-03 M6.3C world-targeting correction completed: reverted the temporary custom existing-map landing targeter and removed its TargetDiag Harmony probes. MedicalBay now follows the Habitat-preparation pattern for Site / ClaimableSite by adding vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` options with transfer-aware MedicalBay holders when the M6.3C Dev restore one-shot is armed.
- 2026-05-03 M6.3C MedicalBay/Habitat divergence fix completed: MedicalBay real launch export no longer requires the committed `ActiveTransporterInfo.innerContainer` to be empty. That empty-holder rule remains only for local Dev staging; real handoff export now matches Habitat and can add patients beside the shuttle host and normal cargo.
- 2026-05-03 M6.3C rollback hardening completed: committed shuttle cargo rollback now removes the shuttle host from the `ActiveTransporterInfo` before returning remaining contents to the shuttle transporter's cargo holder, then respawns the shuttle at the rollback cell. This prevents post-commit failures from putting the shuttle host into its own cargo holder.
- 2026-05-03 M6.3D formalization completed: ordinary MedicalBay patient launch transfer no longer requires the M6.3C DevMode restore flag. Validation, readiness, targeting, and launch execution now use the formal MedicalBay transfer checks, while M6.3B/M6.3C Dev controls remain diagnostics.
- 2026-05-03 M6.3D mass integration completed: `ShuttleCargoSnapshot` now records MedicalBay patient mass and the quote/validator count it as loaded payload mass for range, energy, and cargo capacity.
- 2026-05-01 M6.2A.0 completed: added `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md`, audited the current shared `CompShuttleHabitatOccupancy` holder boundary, documented sleep/dining snapshot requirements and dining-food transaction risks, confirmed living Habitat XML exists, and split future holder transfer planning into Living Habitat sleep/dining transfer and separate Recreation Room joy transfer.
- 2026-05-01 M6.2A.1 completed: extended the shuttle holder launch manifest schema and debug helpers so it can represent Living Habitat sleep entries and paired dining pawn/food entries without connecting any real Habitat export or restore behavior.
- 2026-05-03 P0 spawned-pawn holder transfer hardening completed: added a shared `ShuttlePawnHolderTransferUtility` try/catch/finally transfer wrapper and routed MedicalBay spawned admission plus Habitat joy/sleep/dining entry through it, using the shuttle holder transfer state's emergency recovery owner before map placement when a despawned pawn cannot enter the destination holder.
- 2026-05-03 MedicalBay patient transfer lifecycle hardening completed: tightened MedicalBay export/restore into plan, validate, movement commit, and record/manifest commit phases; added batch reservation cleanup after export, restore, quarantine, eject, record removal, and post-load reconcile cleanup.

## Decision Log

- 2026-04-29: Medical Bay will be a new module/capability line, not a rename or conversion of Habitat.
- 2026-04-29: Medical Bay may reuse Habitat holder/eject/save-load/read-model safety patterns, but it must keep separate records, commands, services, and read models.
- 2026-05-02: M6.3A keeps MedicalBay launch transfer local and DevMode-only. It uses the current host-level aggregate MedicalBay holder identity instead of faking per-module patient ownership; per-module MedicalBay holder ownership remains future work.
- 2026-05-02: M6.3B may use the real launch handoff only inside a DevMode one-shot forced-failure path. Successful launch with MedicalBay patients remains blocked until M6.3C implements incoming restore before `base.Impact()`.
- 2026-05-03: M6.3C allows successful MedicalBay patient flight only behind a separate DevMode one-shot restore test. Ordinary launch remains blocked until M6.3D formally relaxes the blocker and integrates patient mass/capacity.
- 2026-05-03: M6.3C restore failure quarantines unresolved manifest pawns into `MedicalBayPatientStagingThings` before `base.Impact()` instead of safe-ejecting or letting them become ordinary cargo.
- 2026-05-03: M6.3C fatal restore failure now means quarantine failed and manifest pawns may remain in incoming/source owners. In that state, incoming impact is held for Dev recovery rather than letting vanilla impact consume or drop those pawns.
- 2026-05-03: The M6.3C one-shot does not make every world-target arrival safe. Unsupported arrival actions now report a MedicalBay-specific unsupported-arrival reason while the one-shot flag is active.
- 2026-05-03: The M6.3C restore one-shot is consumed only when the MedicalBay export branch is reached. Pre-export launch failures should leave the flag armed so the tester can choose a corrected target/action without re-arming.
- 2026-05-03: The MedicalBay/Habitat divergence was in destination preparation, not in the core holder handoff. MedicalBay M6.3C should follow the proven Habitat Site / ClaimableSite route by adding vanilla `VisitSite` options with transfer-aware holders when the Dev restore one-shot is armed.
- 2026-05-03: Spawned Pawn admission into Habitat or MedicalBay holders must use one shared utility with a `finally` ownerless-pawn recovery check. Callers may create occupant/patient/dining records only after the utility reports destination holder success; failure paths roll back food/withdrawals and do not continue as successful admission.
- 2026-05-03: The temporary custom existing-map landing targeter was reverted. Existing-map exact landing now stays on the vanilla targeter path again; it is not the primary MedicalBay transfer test route until modular-host exact landing is separately audited.
- 2026-05-03: MedicalBay local staging constraints must not leak into real launch handoff constraints. Local MedicalBay patient staging is required to be empty before export, but committed `ActiveTransporterInfo.innerContainer` is expected to contain the shuttle host after `SetShuttle(...)` and must be treated like Habitat's non-empty launch destination.
- 2026-05-03: Formal MedicalBay patient launch transfer remains intentionally incompatible with simultaneous Habitat holder transfer until mixed MedicalBay/Habitat ownership and restore ordering are audited.
- 2026-05-03: MedicalBay patients are not ordinary cargo rows, but their mass is loaded payload mass for launch quote, range, energy, capacity, and mass display totals.
- 2026-05-03: MedicalBay patient export/restore must not treat manifest phases as proof of movement until the owning `ThingOwner` postcondition is verified. Patient records and reservations are committed only after the pawn movement batch succeeds; failures keep manifest/recovery truth active.
- 2026-04-29: MVP excludes surgery, doctor jobs, tend quality, automatic hediff treatment, and medicine consumption.
- 2026-04-29: Passive joy/mood comfort is allowed only in M4 and must not become treatment.
- 2026-04-29: Stabilization and real medical treatment are deferred to design-only M5 or a later dedicated ExecPlan.
- 2026-04-29: M1 keeps Medical Bay data static and derived: module defs describe capability, accumulator aggregates it, and `ShuttleProfile.MedicalBay` exposes the rebuilt snapshot.
- 2026-04-29: `HasMedicalBay` means an enabled Medical Bay module contributed to profile, while patient slots and passive comfort support remain separate capability fields.
- 2026-04-29: M1.1 treats medevac priority and stabilization as patient-slot-backed capabilities; `MedicalPatientSlots > 0` is required before those profile booleans become true.
- 2026-04-29: Passive comfort tuning fields are strict only when `supportsPassiveComfort` is true, so non-comfort Medical Bay defs are not forced to tune unused comfort values.
- 2026-04-30: Downed, unconscious, or immobile patients cannot self-admit; they require a separate carried-admission flow with a mobile carrier.
- 2026-04-30: M2 medevac loading support must prioritize downed pawns but still use `BeginLoadCargoCommand` and vanilla transporter loading instead of directly storing pawns.
- 2026-04-30: M3 Medical Bay occupancy must keep `SelfAdmit` and `CarriedAdmit` separate and must not mix Medical Bay patients into Habitat occupant records.
- 2026-04-30: M2 medevac triage is read-only and conservative: humanlike colonists only, downed pawns at top priority, then severe bleeding, low consciousness, extreme pain, major injury, reduced moving, and bleeding.
- 2026-04-30: M2 uses `MedicalPatientSlots` only as an automatic-selection cap for medevac loading; it does not imply patients are inside a Medical Bay.
- 2026-04-30: M2.1 medevac auto-selection requires a single-pawn transferable before it estimates priority or mass; grouped pawn transferables are skipped instead of guessed from `AnyThing`.
- 2026-04-30: M2.1 severe bleeding uses `HediffSet.BleedRateTotal` when available, with hediff-count fallback retained only for conservative compatibility.
- 2026-04-30: M3A introduces a Medical Bay private `ThingOwner` inside `CompShuttleMedicalBayOccupancy` only; UI and commands see service/read-model boundaries and never receive the holder or mutable records.
- 2026-04-30: M3A reads patient slot capacity from `ShuttleProfile.MedicalBay`, not from module defs, keeping profile as a derived capability snapshot and live patient containment in the comp holder/records.
- 2026-04-30: M3A does not change `ShuttleLaunchValidator`; Medical Bay launch policy remains a separate follow-up design so it does not accidentally reuse Habitat occupied semantics.
- 2026-04-30: M3A.1 confirms `CompProperties_ShuttleMedicalBayOccupancy` is mounted directly on `CT_ModularShuttleHost`, so shuttles with Medical Bay profile capability can resolve `TryGetComp<CompShuttleMedicalBayOccupancy>()`.
- 2026-04-30: M3A.1 keeps `TryAdmitPatientForTestOrCommand` as a spawned-patient-only seam. M3C must add `TryAdmitCarriedPatient` or equivalent for carried/downed patients instead of reusing this path.
- 2026-04-30: M3A.1 records that no-map destroy paths can only log and preserve holder contents. Full world/skyfaller recovery, launch policy, and arrival policy for Medical Bay patients require a later dedicated design.
- 2026-04-30: M3B self-admission requires a spawned, mobile, non-downed, non-drafted, non-mental-state patient on the same map as a powered shuttle Medical Bay with free patient capacity.
- 2026-04-30: M3B uses the shuttle-owned `CompModularShuttle.CompFloatMenuOptions` quarantine boundary for the right-click entry instead of adding Harmony or vanilla float-menu patches.
- 2026-04-30: M3B keeps carried/downed admission out of scope. Downed patients receive a disabled self-admit option when the Medical Bay is otherwise visible; M3C must implement the carrier job separately.
- 2026-04-30: M3B still does not change `ShuttleLaunchValidator`; Medical Bay launch fail-closed behavior remains a separate policy task because this slice was scoped to self-admit only.
- 2026-04-30: M3B.1 keeps `MedicalBayAdmissionValidator` and `ShuttleMedicalBayFloatMenuUtility` in the non-AI `Medical` layer so comps/services and shuttle host comps can share admission/menu checks without depending on job helpers.
- 2026-04-30: M3B.1 keeps `AdmitMedicalBayPatientCommand` for future UI/button/test entry. The self-admit job currently calls the service boundary directly after reaching the shuttle instead of routing back through the command executor.
- 2026-04-30: M3B.1 treats unpowered Medical Bay as a distinct player-facing failure from missing Medical Bay by using `CT_Shuttle_MedicalBay_Unpowered`.
- 2026-04-30: M3C keeps carried admission separate from self-admission. `TryAdmitCarriedPatient` requires the carrier to already carry the patient, while `TryAdmitPatientForTestOrCommand` remains spawned-patient-only.
- 2026-04-30: M3C uses shuttle right-click options for carried admission instead of adding a broader pawn FloatMenu Harmony patch. "Right-click patient -> rescue to Medical Bay" remains later polish.
- 2026-04-30: M3C counts both self-admit and carried-admit jobs against Medical Bay patient slots, while allowing a running carried-admit job to ignore its own carrier during slot revalidation.
- 2026-04-30: M3C still does not change launch validation. Medical Bay occupant launch policy remains a separate follow-up despite patient containment now supporting both admission modes.
- 2026-04-30: M3C.1 keeps carried-admit patient scope aligned with M2 medevac support: humanlike colonists only. Prisoners, guests, animals, enemies, and broader rescue semantics need a later design before support.
- 2026-04-30: M3C.1 uses `JobDriver.AddFinishAction` for carried-job cleanup because this RimWorld version's `JobDriver.Cleanup(JobCondition)` is not virtual.
- 2026-04-30: M3C.1 does not solve Medical Bay launch transfer policy. Next policy step should be either M3D temporary launch blocker for Medical Bay patients or a formal MedicalBay launch/arrival policy.
- 2026-04-30: M3D uses a temporary launch blocker for Medical Bay occupants because Medical Bay holder patients are not launch-transfer-safe yet.
- 2026-04-30: M3D deliberately does not auto-eject, auto-convert to cargo, or move `medicalHeldThings` through skyfaller/world object/arrival. A future milestone must design either holder transfer through the launch chain or conversion into cargo/passenger loading.
- 2026-04-30: M3D gives Medical Bay its own issue code (`medical-bay-occupied`) and localization, separate from Habitat occupancy, so the two holder systems remain distinct.
- 2026-04-30: M4 passive comfort uses vanilla `JoyKindDefOf.Meditative` as the quiet comfort joy kind and runs only every 250 ticks with a much lower gain rate than dedicated Habitat recreation.
- 2026-04-30: M4.1 treats "at passive joy cap" as joy-only inactive. It stops joy gain but does not block the Medical Bay comfort memory.
- 2026-04-30: M4 applies `CT_Shuttle_MedicalBayComfort` only when no existing memory of that def is present, avoiding repeated stacking or refresh spam.
- 2026-04-30: M4 keeps comfort separate from treatment: it reads consciousness and mental state for gating but does not mutate hediffs, capacities, bleeding, immunity, infection, pain, or medicine state.
- 2026-04-30: M4.1 defines `PassiveComfortActive` as "any passive comfort subsystem is active" rather than requiring joy to be active. Read models also expose `PassiveJoyActive` and `PassiveMoodComfortActive` separately for UI.
- 2026-04-30: M4.2 treats the Medical Bay holder as the fail-closed occupant truth for launch/readiness counting. If held pawns exist before records reconcile, `PatientCount` must still include them.
- 2026-04-30: M5 planning recommends `M5A` read-model only as the next implementation step. Passive stabilization is not recommended for the first treatment path because generic hediff mutation is high-risk for balance and mod compatibility.
- 2026-04-30: M5 planning keeps the M3D launch blocker until a dedicated holder-transfer or explicit cargo-conversion policy is implemented and tested.
- 2026-04-30: M5 planning recommends doctor-assisted tending over doctorless automatic Tend. Any future Tend call must be behind a Medical Bay treatment service and must include contained-patient reservation and medicine-source rules.
- 2026-04-30: The first active Medical Bay module XML is a conservative single-slot `medical-bay` module for installation/testing only. It enables medevac priority and passive comfort, leaves stabilization false, and does not imply treatment capability.
- 2026-04-30: Existing optional slots are used for the Medical Bay module by adding `medical-bay` to Support and Living segment module allow-lists. No dedicated Medical Bay segment or slot topology is introduced in this wiring pass.
- 2026-04-30: M5A.1R reads tendability with `Hediff.TendableNow(false)` and `HediffComp_TendDuration.AllowTend`, and reads tended state with `HediffComp_TendDuration.IsTended`. It deliberately does not call mutating Tend/Tended APIs.
- 2026-04-30: M5A.1R treats infection/immunity-like hediffs as those exposing `HediffComp_Immunizable`; it exposes only count/summary flags for now and does not surface or alter immunity values.
- 2026-04-30: M5A.1R medicine need is advisory read-model text only. "Required soon" is used for severe total bleed rate, multiple untended hediffs, or downed patients needing tend; "recommended" is used for lower bleeding, untended, or immunizable conditions. No medicine source, reservation, or consumption is added.
- 2026-04-30: M5A.1R caps per-patient hediff read-model entries at 10 and sorts bleeding first, then untended tendable hediffs, infection/immunity-like hediffs, severity, and label.
- 2026-04-30: M5A.2 uses a dedicated shuttle control Medical Bay tab instead of squeezing health details into the existing Assembly/Habitat area, keeping the display readable without changing the existing Habitat panel.
- 2026-04-30: M5A.2 deliberately adds no Medical Bay treatment controls. Medicine need is displayed as advisory text only, and the existing M3D launch blocker remains unchanged.
- 2026-04-30: M5A.2 displays only read-model hediff summaries and caps visible hediff rows at 5 per patient; it does not rescan `patient.health` in UI.
- 2026-04-30: M5A.3 treats the current Medical Bay line as an MVP checkpoint. Further work should start from playtest findings and a dedicated follow-up plan rather than adding treatment/stabilization opportunistically.
- 2026-04-30: The MVP playtest checklist keeps `CT_Shuttle_MedicalBay_I` tuning as provisional: one patient slot, 300W idle power, 12 mass, passive joy gain factor 0.75, and passive joy cap 0.5 need real playtest feedback before balancing.
- 2026-04-30: M5B passive stabilization remains not recommended as an immediate implementation. M5C medicine source design, M5D doctor-assisted tending, and M5E launch transfer policy stay separate future candidates.
- 2026-04-30: M5D.0 keeps Tend mutation behind a single Medical Bay treatment service method and does not expose it through UI, commands, float menus, JobDrivers, or automatic ticks.
- 2026-04-30: M5D.0 deliberately does not call `Hediff.Tended(...)` directly and does not spawn holder-contained patients onto the map as a treatment workaround. If `TendUtility.DoTend` fails or leaves no tended/untended state change, M5D.1 must stop and revisit design instead of hacking hediff state.
- 2026-04-30: M5D.1 doctor-assisted tending was gated on a real dev/test invocation of `TryTendContainedPatientNoMedicineForSpike(...)` returning success for a contained unspawned Medical Bay patient without exception, patient loss, or unexpected spawn state.
- 2026-04-30: M5D.0.1 uses the existing shuttle-owned float-menu boundary only as a controlled `Prefs.DevMode` spike invocation. This is not a player-facing treatment feature and must not be treated as a formal UI/command/doctor job path.
- 2026-04-30: M5D.0.1 selects the doctor from the currently selected pawn and selects the patient from the Medical Bay holder read path by `thingIDNumber`; the entry must not expose the holder or mutate hediffs outside `TendUtility.DoTend`.
- 2026-04-30: M5D.0.1 still leaves M5D.1 gated. Build/XML success proves wiring only; contained-patient Tend safety needs in-game hand test confirmation.
- 2026-04-30: M3C carried-admit jobs use vanilla haul carry toils, so the created job must provide a positive carry count. The right-click entry now sets `job.count = 1`; no JobDriver compatibility shim is added for already queued legacy jobs.
- 2026-04-30: M5D.0/M5D.0.1 contained-patient `TendUtility.DoTend(doctor, patient, null)` spike succeeded in game, so M5D.1 can proceed with a formal doctor job.
- 2026-04-30: M5D.1 uses vanilla `TendUtility.DoTend` with `medicine = null`; no Medical Bay tend quality bonus, cargo medicine, medicine source, or medicine consumption is introduced.
- 2026-04-30: M5D.1 keeps treatment mutation centralized in `MedicalBayTreatmentService`; JobDriver and float-menu code must not call `TendUtility`, `Hediff.Tended(...)`, or mutate hediff state directly.
- 2026-04-30: M5D.1 reserves holder-contained patients through `CompShuttleMedicalBayOccupancy` because vanilla map reservations cannot target an unspawned held pawn. One patient can have one treatment doctor at a time, and stale reservations are cleaned during load/tick reconciliation.
- 2026-04-30: `CT_Shuttle_TendMedicalBayPatient` targets the shuttle only and stores the contained patient thing ID in `job.count`; this is deliberately separate from haul jobs, where `job.count` remains an item count.
- 2026-04-30: M5D.1 does not add Harmony patches, automatic treatment ticks, surgery, stabilization, launch transfer, launch blocker changes, or Habitat behavior changes.
- 2026-04-30: M5D.1.1 keeps formal doctor eligibility in `MedicalBayAdmissionValidator` so service, job, and reservation paths share the same read-only gate. The first polish slice excludes non-player/non-humanlike/non-colonist pawns and pawns incapable of caring/doctoring, but it does not check the Doctor work setting yet; explicit right-click orders remain allowed regardless of work-priority toggles until a WorkGiver/automation design exists.
- 2026-04-30: M5D.1.1 treats "patient no longer has an untended tendable hediff" as a fail-closed treatment reservation stale condition. The reservation is refused or cleared rather than letting a completed/no-longer-needed Tend job block that patient.
- 2026-04-30: M5D.1.1 uses `CT_Shuttle_MedicalBay_NoMedicineTendNotice` on the formal right-click and completion feedback. This is text only and does not introduce medicine sourcing, reservation, cargo lookup, or consumption.
- 2026-04-30: M5D.1.1 leaves the DevMode spike in place as `[DEV]`-labeled test plumbing only. The formal Tend option is separate and queues the job rather than calling Tend directly.
- 2026-04-30: M5D.1.2 is documentation-only. It records playtest expectations for the current doctor-assisted no-medicine Tend behavior and does not authorize medicine, Tend quality bonus, Harmony, stabilization, launch transfer, launch blocker changes, Habitat changes, or new gameplay behavior.
- 2026-04-30: The checklist treats M5D.3 optional Medical Bay tend quality offset, M5C cargo medicine source design, and M5E launch transfer policy as separate future candidates rather than implicit follow-ups to doctor-assisted Tend.
- 2026-04-30: MedicalBay UX1 makes the shuttle control Medical Bay tab the primary player-facing operation surface while keeping the right-click shuttle float-menu entries as shortcuts.
- 2026-04-30: MedicalBay UX1 candidate lists are generated ephemerally on button click by scanning the current map through validators/services; they are not persisted in `ShuttleProfile`, runtime state, or read models.
- 2026-04-30: MedicalBay UX1 UI only queues existing jobs or sends the eject command. It must not call `TendUtility`, mutate hediffs, manipulate the Medical Bay holder, or bypass the command/service boundaries.
- 2026-04-30: MedicalBay panel may scan current map pawns read-only to build action candidate menus. Mutating operations still go through JobDriver or command/service. UI must not directly mutate holder, hediff, needs, or treatment state.
- 2026-04-30: Carried-admit carrier eligibility must be at least as narrow as the player-facing action implies: only player-controlled humanlike colonists can be offered as carriers. Animals, enemies, guests, prisoners, and other non-player pawns must not appear in Medical Bay carried-admit carrier menus.
- 2026-04-30: M5D.2.0 doctor inventory medicine spike is not yet a gameplay feature. It is a DevMode-only runtime test of `TendUtility.DoTend(doctor, containedPatient, medicine)` using real medicine from the selected doctor's inventory.
- 2026-04-30: Automated build/XML verification proves only that the M5D.2.0 spike compiles. Doctor-inventory medicine spike success, correct medicine consumption, and holder safety still require in-game hand testing.
- 2026-04-30: M5D.2.0 does not prove passing `stackCount > 1` medicine stacks directly to Tend is safe. The spike intentionally rejects larger stacks. M5D.2.1 therefore uses explicit one-unit handling plus rollback/restore/drop handling instead of passing an entire stack to Tend.
- 2026-04-30: M5D.2.1 still requires hand testing to confirm doctor inventory medicine is consumed correctly, the patient remains in the Medical Bay holder, and failure paths do not swallow medicine when it remains unconsumed.
- 2026-04-30: Cargo medicine remains intentionally deferred. M5D.2.0 does not add a medicine source service, cargo lookup, cargo reservation, cargo transfer, Medical Bay tend quality bonus, Harmony patch, surgery, stabilization, automatic treatment, launch policy change, or Habitat behavior change.
- 2026-04-30: Formal Medical Bay treatment UI wording should make the actor clear: the player assigns a doctor, and the doctor performs the Tend job at the shuttle interaction cell. "No medicine" is a resource notice, not a statement that the Medical Bay automatically treats patients.
- 2026-04-30: M5D.2.1 treats doctor inventory as the first formal medicine source because it is local to the assigned doctor and does not cross the cargo backend boundary. Cargo medicine remains a separate M5C design.
- 2026-04-30: M5D.2.1 keeps `CT_Shuttle_TendMedicalBayPatient` as no-medicine only and adds `CT_Shuttle_TendMedicalBayPatientWithMedicine` for doctor-inventory medicine. The two player-facing options are explicit so treatment does not silently use a different resource mode than the player picked.
- 2026-04-30: M5D.2.1 passes a stack-count-one Medicine directly when it is the only item in the doctor's inventory stack; larger stacks use `SplitOff(1)` and rollback/restore/drop handling so a whole medicine stack is never passed to Tend.
- 2026-04-30: M5D.2.1 does not add medicine quality selection yet; inventory medicine selection remains first usable Medicine in doctor inventory order until a later balance pass chooses a stable potency comparison.
- 2026-04-30: M5D.2.1 does not add patient care policy checks, patient inventory medicine, cargo medicine, Medical Bay tend quality bonus, Harmony, surgery, stabilization, automatic treatment, launch policy changes, or Habitat behavior changes.
- 2026-04-30: M5D.2.1.1 confirmed the vanilla policy API: patient medical care lives at `patient.playerSettings.medCare`, and `MedicalCareUtility.AllowsMedicine(MedicalCareCategory, ThingDef)` is public and stable for filtering doctor-inventory Medicine.
- 2026-04-30: M5D.2.1.1 confirmed medicine potency can be read with `StatDefOf.MedicalPotency` through `GetStatValueAbstract`, so formal doctor-inventory medicine selection now prefers higher-potency allowed Medicine instead of raw inventory order.
- 2026-04-30: M5D.2.1.1 treats a missing/unsupported patient medical care policy as no allowed Medicine for the medicine-backed job. The no-medicine Tend option remains available, and the service does not change the patient's medical care policy.
- 2026-04-30: M5D.2.1.1 adds `CT_Shuttle_MedicalBay_NoAllowedDoctorMedicine` so UI/service failures distinguish "doctor carries no Medicine" from "doctor carries Medicine disallowed by the patient's medical care policy."
- 2026-04-30: M5D.2.1.1 still does not add patient care policy editing, patient inventory medicine, cargo medicine, map stockpile medicine, pending-load medicine, Medical Bay tend quality bonus, Harmony, surgery, stabilization, automatic treatment, launch policy changes, or Habitat behavior changes.
- 2026-04-30: M5D.2.2 freezes the current Medical Bay treatment baseline as explicit doctor-assisted Tend only: `CT_Shuttle_TendMedicalBayPatient` for no-medicine Tend and `CT_Shuttle_TendMedicalBayPatientWithMedicine` for doctor-inventory Medicine Tend.
- 2026-04-30: M5D.2.2 treats doctor-inventory Medicine as stable only through one-unit consumption, patient medical care filtering, and split-stack rollback/drop protection. It does not authorize broader medicine sourcing.
- 2026-04-30: Cargo medicine remains a separate M5C design because it must define real `Medicine` Thing transfer, reservation, consumption, and rollback through the cargo backend boundary before any implementation.
- 2026-04-30: M5D.3 Medical Bay Tend quality offset, Harmony patches, surgery, stabilization tick, automatic treatment, and M5E launch transfer policy remain future candidates, not implicit behavior in the current treatment baseline.
- 2026-04-30: M5D.2.2 is documentation-only. It records regression expectations and accepted manual test coverage without changing treatment code, XML defs, localization, launch blocking, Habitat, or gameplay behavior.
- 2026-04-30: M5D.2.3 confirms vanilla tending is normally a loop inside `JobDriver_TendPatient`: one job can run repeated wait-and-DoTend rounds until vanilla end conditions say the patient no longer needs tending or the job is interrupted.
- 2026-04-30: M5D.2.3 confirms a single `TendUtility.DoTend` can cover a selected group of hediffs. The selection comes from `GetOptimalHediffsToTendWithSingleTreatment(...)`: highest tend priority first, same-def `tendAllAtOnce` grouping, and medicine-backed injury grouping up to the cumulative severity threshold.
- 2026-04-30: M5D.2.3 records vanilla Tend timing as one wait per treatment round, with duration based on doctor `MedicalTendSpeed`. Medicine, bed, and doctor Tend quality affect quality, not the observed wait duration.
- 2026-04-30: M5D.2.3 recommends M5D.2.4 implement a same-job Medical Bay Tend loop rather than instant tend-all or repeated UI requeue, preserving one vanilla-style wait per `DoTend` call.
- 2026-04-30: M5D.2.3 recommends medicine-mode Medical Bay loops reselect doctor-inventory Medicine each round and stop when allowed carried Medicine runs out, unless a future UI explicitly offers fallback to no-medicine.
- 2026-04-30: M5D.2.3 is research-only. It does not authorize cargo medicine, Tend quality bonus, Harmony patches, surgery, stabilization, automatic treatment, launch transfer, launch blocker changes, Habitat changes, or direct hediff mutation.
- 2026-04-30: M5D.2.4 makes one player command/job perform multiple vanilla Tend rounds for the same contained Medical Bay patient until no untended tendable hediff remains or an explicit stop condition fires.
- 2026-04-30: M5D.2.4 is not "one medicine treats all wounds". Each loop round performs one wait and one `MedicalBayTreatmentService` Tend call; vanilla `TendUtility.DoTend` decides the hediff group for that single treatment round.
- 2026-04-30: M5D.2.4 keeps medicine use per-round. A medicine-backed round may consume at most one doctor-inventory Medicine, and stacked Medicine still uses `SplitOff(1)` with rollback/drop protection if the split item remains unconsumed after failure.
- 2026-04-30: M5D.2.4 keeps doctor-inventory Medicine as the only medicine source. Cargo medicine, patient inventory medicine, map stockpile medicine, and pending-load medicine remain out of scope.
- 2026-04-30: M5D.2.4 medicine-mode jobs stop when allowed doctor-carried Medicine is depleted or blocked by patient medical care policy. They do not silently switch to no-medicine Tend.
- 2026-04-30: M5D.2.4 clamps Tend wait duration to `ceil(600 / MedicalTendSpeed)` with a `60` tick minimum and `2500` tick maximum to avoid instant tend-all and pathological delays.
- 2026-04-30: M5D.2.4 preserves the existing boundaries: no Medical Bay Tend quality bonus, no Harmony patch, no surgery, no stabilization tick, no automatic treatment, no launch transfer policy, no launch blocker change, no Habitat behavior change, and no UI-direct Tend.
- 2026-04-30: M5D.2.4.1 keeps normal vanilla medicine consumption unchanged, but adds a fail-safe for the abnormal case where a `SplitOff(1)` Medicine survives a successful Tend while ownerless and unspawned. In DevMode this logs a warning and recovers the item through the existing return/drop path.
- 2026-04-30: M5D.2.4.1 confirms loop messaging remains one final success or one early-stop message per job. There are no per-round success messages.
- 2026-04-30: M5D.2.4.1 confirms contained-patient treatment reservation release remains tied to the JobDriver finish action, covering success, fail, and interruption.
- 2026-04-30: M5D.2.4.1 is QA polish only. It adds no cargo medicine, Medical Bay Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch transfer policy, launch blocker change, Habitat behavior change, UI-direct Tend, or manual hediff mutation.
- 2026-04-30: M5C.0 defines cargo medicine as a real loaded `Medicine` Thing inside shuttle cargo. Pending load queue entries, map stockpiles, abstract resource counts, and generated Medicine are explicitly excluded.
- 2026-04-30: M5C.0 confirms loaded cargo truth currently lives in `CompTransporter` direct held contents / `innerContainer`; `ShuttleCargoSnapshot` is a read-only projection and must not be used as mutation truth.
- 2026-04-30: M5C.0 keeps medicine source priority as doctor inventory first, then loaded cargo through a future Medical Bay supply source, then explicit no-medicine only when the player chose a no-medicine mode.
- 2026-04-30: M5C.0 recommends a future `IShuttleMedicalSupplySource` / withdrawal-handle pattern modeled after Habitat cargo food withdrawal, not direct UI/JobDriver access to `CompTransporter`.
- 2026-04-30: M5C.0 requires loaded cargo Medicine to respect patient `medCare`, choose allowed Medicine by potency where stable, and take/split exactly one Medicine per Tend round.
- 2026-04-30: M5C.0 cargo medicine rollback order is original cargo container, doctor inventory, shuttle drop, then doctor drop. Cargo failure must not eject or delete the patient.
- 2026-04-30: M5C.0 does not implement formal cargo medicine gameplay. Cargo medicine source interface/read-only listing, dev-only cargo Tend spike, formal doctor-inventory-then-cargo job mode, and UI source display are separate future milestones.
- 2026-04-30: M5C.1 is read-only listing only. It may inspect loaded transporter contents behind `IShuttleMedicalSupplySource`, but it must not withdraw, reserve, split, consume, or transfer cargo Medicine.
- 2026-04-30: M5C.1 UI display does not imply cargo Medicine is usable for Medical Bay treatment yet. Formal Tend jobs still use only no-medicine mode or doctor-inventory Medicine mode.
- 2026-04-30: M5C.1 excludes pending load queues, map stockpiles, `ShuttleCargoSnapshot` mutation, and abstract cargo resource counts from medicine availability.
- 2026-04-30: M5C.1 treats `patient == null` cargo medicine listing as shuttle-level totals only; `AllowedByPatientMedCare` remains false without a patient policy context.
- 2026-04-30: M5C.1 keeps all mutation boundaries unchanged: no cargo medicine Tend job, no cargo medicine button, no DevMode cargo Tend spike, no Tend quality bonus, no Harmony patch, no stabilization tick, no launch blocker change, no Habitat behavior change, and no manual hediff mutation.
- 2026-04-30: M5C.2 is DevMode-only. Loaded cargo medicine mutation is a spike path and is not formal gameplay.
- 2026-04-30: M5C.2 uses real `Medicine` Things from loaded `CompTransporter.GetDirectlyHeldThings()` only. Pending load queues, map stockpiles, cargo snapshots, and the abstract cargo resource broker remain forbidden as medicine sources.
- 2026-04-30: M5C.2 uses an `IShuttleMedicalSupplyWithdrawal` handle for one-Medicine spike withdrawals. Rollback order is source cargo container, doctor inventory, shuttle-near drop, then doctor-near drop.
- 2026-04-30: M5C.2 keeps cargo medicine outside formal Tend loops. Formal no-medicine and doctor-inventory Medicine jobs are unchanged; formal cargo medicine job/mode remains deferred to M5C.3.
- 2026-04-30: M5C.2 adds no regular UI button, no cargo medicine Tend JobDef, no Tend quality bonus, no Harmony patch, no stabilization tick, no launch blocker change, no Habitat behavior change, and no manual hediff mutation.
- 2026-05-01: M5C.2.1 treats `HediffComp_TendDuration.AllowTend` as insufficient for Medical Bay Tend eligibility by itself. Formal and spike treatment gates now require the vanilla tend need reported by `Hediff.TendableNow(false)` and `Pawn_HealthTracker.HasHediffsNeedingTend(false)`, matching the path that `TendUtility.DoTend` actually services.
- 2026-05-01: M5C.3 formal medicine source priority is doctor inventory first, loaded cargo second. If both sources lack patient-medCare-allowed Medicine, the medicine job stops and does not automatically fallback to no-medicine Tend.
- 2026-05-01: M5C.3 uses one real Medicine Thing per Tend round. Loaded cargo Medicine is withdrawn through `IShuttleMedicalSupplyWithdrawal`; success commits vanilla consumption, and failure/exception/patient invalid/no-state-change paths roll back to cargo, then doctor inventory, then shuttle/doctor drop.
- 2026-05-01: M5C.3 keeps pending load queues, map stockpiles, cargo snapshots, and `IShuttleCargoResourceBroker` abstract counts forbidden for Medical Bay Tend medicine.
- 2026-05-01: M5C.3 adds no Medical Bay Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch blocker change, launch transfer policy, Habitat behavior change, UI-direct Tend, or manual hediff mutation.
- 2026-05-01: M5C.3.1 is UI text and documentation polish only. It removes the old read-only / not-yet-usable cargo medicine panel wording now that M5C.3 formally uses loaded cargo Medicine in the available-medicine Tend mode; it changes no medicine priority, no treatment logic, and no forbidden system boundaries.
- 2026-05-01: M6.0 chooses a shuttle-owned manifest comp as the preferred durable holder-transfer state because the original shuttle Thing travels inside `ActiveTransporterInfo`, survives `TravellingTransporters` save/load, and is recovered by incoming shuttle arrival. Transfer state must not live in `ShuttleProfile`, read models, cargo snapshots, or abstract cargo brokers.
- 2026-05-01: M6.0 treats `ActiveTransporterInfo.innerContainer` as a temporary travel/staging container only. Habitat occupants and Medical Bay patients must be restored to their own holders and records before vanilla unload/spawn paths can treat them as ordinary cargo or passengers.
- 2026-05-01: M6.0 keeps current occupied-holder launch blockers as the safe default. The blocker may be relaxed only after a manifest/export/restore implementation passes launch, world travel, save/load, incoming impact, rollback, unsupported-arrival, and destroy-path tests.
- 2026-05-01: M6.0 requires Medical Bay active treatment sessions/reservations to block launch even after patient transfer exists. Treatment reservations are map/job state and should be cleared rather than carried across flight.
- 2026-05-01: M6.0 recommends the first implementation block unsupported arrival modes such as caravan formation while custom holder occupants are exported, unless a dedicated arrival wrapper restores holder contents before vanilla consumes transporter contents.
- 2026-05-01: M6.0.1 restores the occupied-holder launch safety baseline. Habitat and Medical Bay holder contents must continue to block launch until a dedicated shuttle-owned manifest/export/restore lifecycle is implemented and verified; holder contents must not be treated as ordinary cargo.
- 2026-05-01: M6.1 is a DevMode-only dummy holder spike. It validates container lifecycle only and does not authorize player-facing Habitat or Medical Bay holder launch transfer.
- 2026-05-01: M6.1 stores manifest state on a shuttle-owned comp, not in `ShuttleProfile`, read models, cargo snapshots, or abstract cargo brokers.
- 2026-05-01: M6.1 exports after cargo commit and before leaving skyfaller spawn, because `ActiveTransporterInfo.innerContainer` exists and rollback can still return dummy holder contents before cargo rollback.
- 2026-05-01: M6.1 restores before incoming `base.Impact()` and removes manifest Things from shuttle cargo staging before vanilla unload/spawn paths can treat them as ordinary cargo.
- 2026-05-01: M6.1 supports only map-landing shuttle lifecycle tests. Caravan and non-shuttle arrival modes remain unsupported while holder manifests are present.
- 2026-05-01: M6.1.1 keeps restore failure non-blocking for incoming `base.Impact()` to avoid broad landing behavior changes during the DevMode spike. Failed DevTest restore logs diagnostics and leaves formal Habitat/MedicalBay transfer decisions for later milestones.
- 2026-05-01: M6.1.1 confirms `CompShuttleHolderLaunchTransferState` is wired directly on `CT_ModularShuttleHost`; ordinary players still have no UI because the comp gizmos are gated behind `Prefs.DevMode`.
- 2026-05-01: M6.1.2 hand testing validates the item-container lifecycle for ordinary DevTest holder Things, including world-travel save/load. It does not validate pawns, Habitat record reconstruction, Medical Bay patient records, treatment reservations, unsupported arrival actions, or formal launch blocker relaxation.
- 2026-05-01: M6.2A.0 recognizes Recreation Room as a separate gameplay category from Living Habitat. Current code stores joy records in `CompShuttleHabitatOccupancy`, but M6.2A must not export or restore `joyOccupants`; those require a separate M6.2B Recreation Room transfer path.
- 2026-05-01: M6.2A.0 keeps the current `HasAnyOccupants` launch blocker fail-closed for sleep, dining, and joy occupants until each category has its own proven transfer policy. Medical Bay patients remain blocked separately.
- 2026-05-01: M6.2A.0 recommends a manifest-authoritative export model for Living Habitat sleep/dining. Live records should be rebuilt from manifest on restore/rollback instead of adding exported/transferring state to every record and reconcile path in the first implementation.
- 2026-05-01: M6.2A.0 requires dining pawn and dining food to travel as one activity transaction. The pawn and food must export, roll back, and restore together; missing food must not be replaced and neither side may silently become ordinary cargo.
- 2026-05-01: M6.2A.0 confirms `Defs/Habitat/Shuttle_HabitatModuleDefs.xml` already provides installable Living Habitat modules for M6.2A playtesting, while `Defs/ShuttleModules/ShuttleHabitatModules_Recreation.xml` remains joy-only Recreation Room content.
- 2026-05-01: M6.2A.1 only extends manifest schema. It deliberately does not read from `CompShuttleHabitatOccupancy`, move Habitat holder contents, clear/rebuild sleep or dining records, change launch validation, or relax the current Habitat blocker.
- 2026-05-01: M6.2A.1 uses `ActivityID` to associate later `HabitatDiningPawn` and `HabitatDiningFood` entries so M6.2A.2+ can treat dining pawn and food as one transaction.
- 2026-05-01: M6.2A.1 keeps manifest-authoritative export as the recommended next implementation model; M6.2A.2 should populate these entries only after export prevalidation succeeds.
- 2026-05-01: M6.2A.2 is a DevMode-only Living Habitat export spike. It snapshots sleep records and dining pawn/food records into the shuttle holder manifest, stages the corresponding Things in a private `ActiveTransporterInfo.innerContainer`, and provides explicit DevMode rollback that rebuilds sleep/dining records from manifest fields.
- 2026-05-01: M6.2A.2 does not implement incoming restore and does not relax Habitat or Medical Bay launch blockers. `ModularShuttleIncoming` remains connected only to M6.1 DevTest restore until the later real launch handoff / incoming restore phase.
- 2026-05-01: M6.2A.2 treats dining pawn and dining food as one `ActivityID` transaction, refuses joy occupants, refuses unknown holder contents, and fails closed for invalid records or orphan dining food.
- 2026-05-01: M6.2A.2 uses an explicit DevMode gizmo seam instead of normal launch because production `HasAnyOccupants` blocker remains active. The spike must be rolled back before normal play; it is not formal holder transfer gameplay.
- 2026-05-01: M6.2A.2.1 clarifies that the Habitat living export uses local staging in `CompShuttleHolderLaunchTransferState.devHabitatLivingActiveTransporter.innerContainer`, not the formal launch handoff `ActiveTransporterInfo`. The real launch handoff path is handled separately by M6.2A.4.
- 2026-05-01: M6.2A.2.1 adds a fail-closed active-manifest readiness/launch guard, refuses Habitat living export when the local staging holder is non-empty, and makes clear-manifest-only refuse Habitat living manifest entries so rollback remains the normal cleanup path.
- 2026-05-01: M6.2A.3 restores only from the local staging holder. It does not use the formal launch handoff `ActiveTransporterInfo`, does not modify `ElectricShuttleLaunchService`, and does not connect to incoming impact restore.
- 2026-05-01: M6.2A.3 rebuilds `ShuttleHabitatOccupantRecord` for sleep entries and treats dining pawn + dining food as one `ActivityID` transaction before rebuilding `ShuttleHabitatDiningOccupantRecord`.
- 2026-05-01: M6.2A.3 leaves joy occupants, Medical Bay patients, caravan arrival, and formal blocker relaxation unsupported. Active manifest launch guard remains active until local restore or rollback succeeds.
- 2026-05-01: M6.2A.4 is DevMode-only and one-shot. It allows the next launch attempt to bypass the Habitat occupied blocker only when all Habitat contents prevalidate as supported sleep/dining; the flag is cleared after the attempt succeeds or fails.
- 2026-05-01: M6.2A.4 exports Habitat living entries to the real launch handoff after cargo commit and before leaving skyfaller spawn. It does not use local staging for launch export.
- 2026-05-01: M6.2A.4 restores Habitat living entries before incoming `base.Impact()`, removes restored Things from cargo/incoming staging, and keeps dining pawn + dining food all-or-nothing by `ActivityID`.
- 2026-05-01: M6.2A.4 still keeps normal Habitat launch transfer closed without the DevMode flag. Joy occupants, Medical Bay patients, active manifests, unknown holder contents, caravan arrival, and formal blocker relaxation remain unsupported.
- 2026-05-01: M6.2A.4.1 treats an in-flight Habitat living manifest as the restore authority. DevMode remains required only to start the one-shot spike; incoming restore attempts recovery from manifest even if `Prefs.DevMode` is false after save/load.
- 2026-05-01: M6.2A.4.1 keeps restore failure fail-diagnostic rather than silent: failed entries remain in manifest and logs include manifest entry details such as thing ID, `ActivityID`, and transfer phase. `base.Impact()` continuation behavior is unchanged from M6.2A.4.
- 2026-05-01: M6.2A.4.2 records that Habitat living manifest Things must not merge with cargo stacks during export/restore because manifest restore is thingID-based. Dining food uses non-merging transfers, and old merged-food manifests may recover only from a single unambiguous matching stack by def/count.
- 2026-05-01: M6.2A.4.3 playtest establishes a positive spike checkpoint, not a formal release gate. The observed passing scenario covers a sleeping pawn and a dining pawn/food pair, plus ordinary cargo preservation; it does not extend support to Recreation Room joy, Medical Bay patients, caravan arrival, or non-DevMode launch transfer.
- 2026-05-01: M6.2A.5.0 recommends formalization only after extracting non-Dev sleep/dining transfer validation and export helpers. A validator-only blocker relaxation is unsafe because it could permit occupied Habitat launch without automatically exporting those occupants.
- 2026-05-01: M6.2A.5.0 keeps active manifests, joy occupants, unknown held pawns, orphan dining food, unsupported arrival modes, and Medical Bay patients fail-closed for any formal Living Habitat transfer path.
- 2026-05-01: M6.2A.5.0 identifies restore failure before `base.Impact()` as the main remaining formalization risk. The formal path must not leave unresolved Habitat manifest Things in ordinary cargo staging where vanilla impact/unload can spawn or unload them as normal cargo.
- 2026-05-01: M6.2A.5.1 formalizes only Living Habitat sleep/dining transfer. Recreation Room joy occupants, Medical Bay patients, unknown held pawns, orphan dining food, invalid records, active manifests, null/contents-lost arrival, and caravan arrival remain blocked.
- 2026-05-01: M6.2A.5.1 keeps the export position after cargo commit and before leaving skyfaller spawn, and keeps incoming restore before `base.Impact()`.
- 2026-05-01: M6.2A.5.1 keeps Dev local staging tools as debug-only utilities and defers broad Dev/spike naming cleanup to a later polish stage.
- 2026-05-01: M6.2A.5.1.1 treats loss of dining food `ThingID` during stack merge/arrival staging as recoverable only within the existing dining activity manifest. Restore first reserves exact food matches, then allocates missing food entries from remaining exact-split stacks, and only then uses the older unique matching def/count stack rule. This does not invent food, convert cargo to holder truth, support joy transfer, support Medical Bay transfer, or change launch blockers outside the formal sleep/dining gate.
- 2026-05-01: M6.2A.5.1.2 treats mixed sleep/dining restore as a preflighted batch. The restore path validates sleep pawns, dining pawns, and dining food before moving any sleep pawn back to the holder, reducing partial restore states. If formal incoming restore still fails, found unresolved manifest Things are safe-ejected to the landing map before falling back to Dev staging quarantine; manifest diagnostics are not silently cleared.
- 2026-05-01: M6.2A.5.2 makes formal Living Habitat incoming restore transaction-authoritative. Restore now builds a read-only `HabitatLivingRestorePlan`, applies only moves while tracking original owners and split food, and commits sleep/dining records only after every planned Thing is held again. Dining pawn/food groups remain all-or-nothing by `ActivityID`, and failed apply phases keep the manifest active after rollback/safe-eject attempts.
- 2026-05-01: M6.2A.5.2 naming/failure policy polish keeps the formal sleep/dining behavior unchanged while removing Dev/spike wording from production manifest notes and logs. Dev local staging tools remain debug-only. Restore failures keep manifest diagnostics active when required Things are missing, and found unresolved manifest Things prefer visible safe eject before debug staging quarantine.
- 2026-05-01: M6.2A.5.2 launch/readiness polish separates failure text for joy occupants, invalid Habitat transfer state, unsupported arrival action, active holder-transfer manifest, and MedicalBay occupied state. This is messaging/diagnostics only; it does not support joy, MedicalBay, caravan, settlement, space, null, or unknown arrivals.
- 2026-05-01: M6.2A.5.1.1 Launch GroupID safety fix treats `groupID = -1` as a cargo/launch-layer invariant failure, not a Habitat restore issue. Handoff planning allocates a vanilla transporter group ID through `Find.UniqueIDsManager.GetNextTransporterGroupID()` when needed, and launch service refuses invalid group IDs before holder export or leaving skyfaller spawn.
- 2026-05-01: M6.2A.6 treats arrival-action compatibility as a separate launch safety gate. Living Habitat sleep/dining transfer is allowed only for `TransportersArrivalAction_LandInSpecificCell` with `landInShuttle=true`, the action shape currently expected to route through `CT_ModularShuttleIncoming` and pre-`base.Impact()` holder restore. Caravan, null/contents-lost, quest/site/settlement/special, and modded actions remain fail-closed until DevMode logs prove they use the same restore seam.
- 2026-05-01: M6.2A.6.1 adds a specific `TransportersArrivalAction_VisitSite` exception for spawned vanilla `Site` targets. Original site menu generation can miss the option when colonists are in Living Habitat instead of transporter holders, so the shuttle targeter creates the same edge/center site-visit actions after Living Habitat prevalidation. Null/contents-lost, caravan, settlement, space, joy, and MedicalBay remain blocked.
- 2026-05-01: M6.2A.6.1 safe VisitSite polish keeps Site / ClaimableSite as the only remote compatibility exception, but now creates the fallback via vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` using a transfer-aware holder list. This preserves vanilla click-time `CanVisit(...)` revalidation, cooldown messaging, and confirmation behavior while allowing Habitat-held sleep/dining colonists to satisfy the non-downed colonist check.
- 2026-05-01: M6.2A.6.1 playtesting confirms the ClaimableSite path for sleeping colonists, dining occupant + food, and mixed sleep/dining after save/load during flight. This does not expand the supported set beyond vanilla `VisitSite`; joy occupants, MedicalBay patients, caravan, settlement trade/gift/visit/attack, space sites, null/contents-lost arrival, and unknown modded arrival actions remain blocked.
- 2026-05-01: M6.2B.0 records Recreation Room joy occupants as a separate transfer category. They share `CompShuttleHabitatOccupancy.habitatHeldThings`, but `ShuttleHabitatJoyOccupantRecord` has joy kind/progress/gain/max-tick semantics that must not be folded into M6.2A sleep/dining transfer.
- 2026-05-01: M6.2B should pause joy during flight for the first implementation, then restore the joy record only if the arrival shuttle still has powered Recreation Room support for the saved joy kind. Otherwise the future policy should safe-eject or end the joy session with diagnostics.
- 2026-05-01: M6.2B.0 recommends starting with manifest schema only, then DevMode local staging export/restore, then real launch handoff spike, and only then formal mixed sleep/dining/joy gate relaxation. Joy occupants remain blocked until that path is implemented and verified.
- 2026-05-01: M6.2B.1 is manifest-schema only. It adds `HabitatJoy` / `Joy` / `HabitatJoyPawn` constants, joy fields, `AddHabitatJoyEntry(...)`, `RemoveHabitatJoyEntries()`, and debug dump output, but no production path writes those entries yet.
- 2026-05-01: M6.2B.1 does not read `joyOccupants`, move pawns, rebuild joy records, change `CompShuttleHabitatOccupancy`, change `ShuttleHolderLaunchTransferService`, relax launch blockers, support caravan arrival, or alter Medical Bay behavior.
- 2026-05-01: M6.2B.0/B.1 boundary cleanup confirms `HabitatJoy` manifest fields are owned by M6.2B.1. M6.2A remains limited to `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood`, and joy occupants continue to block formal launch.
- 2026-05-01: M6.2B.2 is DevMode-only local staging. It is the first code path that calls `AddHabitatJoyEntry(...)`, but only through debug export/rollback gizmos at that milestone. M6.2B.5 later promotes `HabitatJoy` entries into the formal joy-only launch path.
- 2026-05-01: M6.2B.2 preserves the current formal blocker policy. Joy occupants still block launch, active manifests still block launch, MedicalBay patients still block launch, and no caravan/settlement/space/null/unknown arrival support is added.
- 2026-05-01: M6.2B.3 restores Habitat joy entries only from the DevMode local staging holder. It preflights pawn/joy-kind presence and live-record conflicts before moving pawns, rebuilds `ShuttleHabitatJoyOccupantRecord` only after staging moves succeed, and clears `HabitatJoy` manifest entries only after restore succeeds.
- 2026-05-01: M6.2B.3 deliberately does not connect real launch handoff, incoming impact restore, formal validator relaxation, new arrival action support, or MedicalBay transfer. Joy occupants and active manifests remain formal launch blockers.
- 2026-05-02: M6.2B.4 is DevMode-only and one-shot. Ordinary joy occupants still block launch; only DevMode plus `[DEV] Enable next Habitat joy launch transfer spike` can allow the next joy-only launch attempt.
- 2026-05-02: M6.2B.4 export runs after cargo commit and before leaving skyfaller spawn, using the real handoff `ActiveTransporterInfo.innerContainer`. Incoming restore runs before `ModularShuttleIncoming.base.Impact()`.
- 2026-05-02: M6.2B.4 remains joy-only. Mixed sleep/dining + joy occupants, MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrival actions, and new arrival paths remain blocked.
- 2026-05-02: M6.2B.4.1 confirms by hand test that joy-only DevMode real launch handoff can survive world travel and save/load, restore before incoming `base.Impact()`, clear manifest entries, and avoid ordinary cargo spawn.
- 2026-05-02: M6.2B.5 formalizes joy-only transfer only. Mixed sleep/dining + joy remains a separate future phase, and failure fallback naming that mixes living/joy terms can be cleaned during polish rather than during gate formalization.
- 2026-05-02: Formal joy-only export runs after cargo commit and before leaving skyfaller spawn, using the same shuttle-owned manifest/real handoff/incoming pre-impact restore chain as the M6.2B.4 spike. Dev one-shot and local staging tools remain diagnostics, not production requirements.
- 2026-05-02: Joy-only formalization does not add MedicalBay transfer, new arrival action support, caravan/settlement/space/null/unknown arrival support, or mixed sleep/dining + joy support.
- 2026-05-02: M6.2B.5.1 treats Site / ClaimableSite as the same audited `VisitSite` arrival seam for joy-only as for sleep/dining. The world targeter reuses vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` with a transfer-aware holder list; no hand-written arrival action or new arrival class is added.
- 2026-05-02: M6.2C.0 decides mixed sleep/dining + joy must be implemented as one unified transaction. Future code must not simply call `TryRestoreLivingFromLaunchStaging(...)` and `TryRestoreJoyFromLaunchStaging(...)` independently for mixed holders.
- 2026-05-02: M6.2C.0 keeps MedicalBay patient transfer, new arrival actions, caravan/settlement/space/null/unknown arrival, active-manifest bypass, and ordinary cargo conversion out of scope.
- 2026-05-02: M6.2C.1 adds only a read-only mixed restore plan helper. It may inspect manifest entries and staging owners, but it must not move Things, split food, create records, clean manifest entries, mutate transfer phase/debug notes, or change production launch/restore behavior.
- 2026-05-02: M6.2C.1 keeps mixed launch unsupported. Future M6.2C.2 must use the helper in a DevMode local staging spike before any real launch handoff or formal gate work.
- 2026-05-02: M6.2C.2 remains DevMode local staging only. It does not connect real launch handoff, incoming impact restore, validator/readiness relaxation, MedicalBay transfer, new arrival action support, or ordinary UI.
- 2026-05-02: M6.2C.2 mixed export snapshots sleep/dining/joy together and removes live records only after the full local staging move batch succeeds. Mixed restore uses the read-only plan helper, a move-only apply phase, and a final all-record commit; partial record creation and manifest cleanup on failure remain forbidden.
- 2026-05-02: M6.2C.2 safety polish keeps one-category DevMode tools from processing mixed manifests. M6.2A living-only rollback/restore refuses manifests with `HabitatJoy`, and M6.2B joy-only rollback/restore refuses manifests with living entries; mixed manifests must use mixed rollback or mixed restore.
- 2026-05-02: M6.2C.2.1 confirms by manual test that DevMode local staging can round-trip `sleep + joy`, `dining + joy`, and `sleep + dining + joy` without observed record loss, dining-food loss/duplication, stale staging contents, or uncleared successful manifests.
- 2026-05-02: M6.2C.2.1 keeps ordinary mixed launch blocked. M6.2C.3 should be a DevMode-only real launch handoff spike with a one-shot flag, real `ActiveTransporterInfo` handoff, world travel/save-load, and unified pre-impact mixed restore.
- 2026-05-02: M6.2C.3 is DevMode-only and one-shot. Mixed sleep/dining + joy launch validation remains blocked unless `Prefs.DevMode` and `[DEV] Enable next Habitat mixed launch transfer spike` are active for that attempt.
- 2026-05-02: M6.2C.3 exports mixed Habitat contents to the real committed `ActiveTransporterInfo.innerContainer` after cargo commit and before leaving skyfaller spawn. Incoming restore detects mixed manifests and uses one unified mixed transaction before `base.Impact()`, not separate living and joy restore calls.
- 2026-05-02: M6.2C.3 does not add MedicalBay transfer, formal mixed launch, new arrival actions, caravan/settlement/space/null/unknown support, or changes to existing sleep/dining and joy-only formal paths.
- 2026-05-02: M6.2C.3.1 playtesting confirms the DevMode one-shot mixed real launch chain works for `sleep + joy`, `dining + joy`, and `sleep + dining + joy`, including world travel/save-load and pre-impact holder restore. Formal mixed launch remains deferred to M6.2C.4 and must keep the same supported-arrival set unless a separate arrival audit expands it.
- 2026-05-02: M6.2C.4 formalizes mixed sleep/dining + joy Habitat launch transfer. The production mixed gate no longer depends on `Prefs.DevMode` or the one-shot debug flag, but it still requires valid records, no active manifest, no MedicalBay patient, and a supported modular incoming arrival path.
- 2026-05-02: M6.2C.4 keeps mixed export and restore unified. The launch service selects mixed transfer before joy-only or living-only, and incoming restore must continue using the unified mixed transaction for manifests containing both Habitat living and Habitat joy entries.
- 2026-05-02: M6.2C.5 removes obsolete DevMode staging/spike buttons from the visible holder-transfer surface after formal transfer stabilization. The underlying helper methods remain for diagnostics/old-save recovery, but ordinary testing should use the formal launch paths.
- 2026-05-02: M6.2C.5 keeps manifest clearing intentionally narrow. The visible clear action is danger-labeled, only clears non-Habitat test manifests, refuses Habitat living/joy entries, and does not move or restore Things.
- 2026-05-02: Maintenance comments should clarify ownership boundaries without becoming gameplay specifications. Runtime truth remains in comps/services, profile/defs stay static/read-side, and holder transfer must remain distinct from cargo.

## Outcome

M0 establishes planning and guardrails only. No Medical Bay gameplay code is implemented by this milestone.

M1 establishes the Medical Bay profile-only capability. No Medical Bay pawn behavior, holder, patient records, UI, surgery, tending, medicine consumption, hediff treatment, or passive comfort runtime is implemented by this milestone.

M1.1 keeps the profile-only boundary intact while tightening capability gates and translation coverage. It does not enter M2 or implement any pawn-facing Medical Bay behavior.

M1.2 adds downed-patient handling rules to the plan. It does not implement medevac UI, jobs, holders, FloatMenu patches, or Medical Bay behavior.

M2 implements medevac loading assistance only. It identifies and prioritizes injured passengers in the shuttle loading dialog and submits selected pawns through the existing cargo loading command/backend flow. It does not implement Medical Bay containment, treatment, comfort, or admission behavior.

M2.1 polishes the existing M2 medevac loading support without entering M3. It improves panel layout, safer passenger transferable handling, and read-only bleeding triage while preserving the existing cargo loading command path.

M3A establishes the Medical Bay occupancy skeleton only. It can safely contain/eject patients through an independent holder/record/service/command/read-model path and reconcile save/load state. It does not implement treatment, comfort, admission jobs, right-click menus, or launch blocking.

M3A.1 hardens the M3A integration surface. It confirms comp/project wiring, fixes single-patient eject messaging, adds missing localization, and clarifies future carried-admission and no-map recovery boundaries without entering M3B/M3C.

M3B implements the mobile-patient self-admission loop. A selected mobile pawn can right-click a powered Medical Bay shuttle, take `CT_Shuttle_EnterMedicalBay`, walk to the interaction cell, and be admitted through the Medical Bay service/occupancy boundary. It does not implement carried admission, treatment, passive comfort, doctor work, or launch blocking.

M3B.1 polishes the self-admission integration. It moves shared validation out of the AI namespace, improves unpowered feedback, aligns reservation stackCount with `CanReserve`, and records the command/job boundary decision without entering carried admission or medical treatment work.

M3C implements the carried-admission loop. A selected mobile carrier can right-click a powered Medical Bay shuttle, choose a downed or immobile patient, carry that patient with RimWorld carry toils, and transfer the real carried pawn into the Medical Bay holder through the service/occupancy boundary. It does not implement treatment, passive comfort, doctor work, hediff mutation, joy/mood changes, or launch-policy changes.

M3C.1 hardens carried admission without adding new medical behavior. The carried job no longer fails merely because the patient target despawns into the carrier's carryTracker, failed carried jobs attempt to drop the patient safely instead of leaving fragile state, candidate patients are constrained to humanlike colonists, and launch transfer policy remains deferred.

M3D adds a temporary Medical Bay launch safety blocker. While any patient remains inside the Medical Bay holder, shuttle-owned readiness reporting shows a distinct Medical Bay occupied error and actual launch validation fails. This milestone does not implement formal Medical Bay launch transfer policy, cargo conversion, automatic ejection, treatment, or comfort behavior.

M4 implements passive comfort for conscious Medical Bay patients only. Held patients can receive slow, capped joy support and a non-stacking comfort memory when the Medical Bay supports passive comfort and is powered. The read model now exposes comfort active/inactive status for UI. This milestone does not implement treatment, stabilization, medicine consumption, doctor jobs, hediff mutation, launch transfer, or Habitat behavior changes.

M4.1 keeps the M4 boundary but separates joy and mood comfort. Missing joy needs or joy at the configured cap no longer make the whole comfort system inactive if the mood memory path is available. This polish does not enter M5 and does not add treatment, stabilization, medicine use, launch transfer, doctor work, hediff mutation, or Habitat changes.

M4.2 is an integration QA and regression pass only. It verifies the M2-M4 Medical Bay paths and fixes a launch/readiness safety edge where a held patient without a reconciled record could be undercounted. It does not add stabilization, treatment, medicine use, automatic ejection, launch transfer, doctor work, hediff mutation, or Habitat changes.

M5 design-only creates the stabilization/treatment planning document. It recommends doing M5A read-model-only health visibility next, defers passive stabilization until after a risk decision, prefers doctor-assisted tending over automatic doctorless Tend, and keeps the M3D launch blocker until a formal transfer policy exists. It does not implement stabilization, treatment, medicine use, doctor jobs, launch transfer, UI behavior changes, Hediff mutation, or Habitat changes.

MedicalBay module XML wiring audit/fix makes the existing Medical Bay profile and occupancy systems reachable from gameplay installation by adding a minimal `CT_Shuttle_MedicalBay_I` XML module and localized labels/descriptions. It also permits `medical-bay` modules in existing support/living optional slots. This does not implement treatment, stabilization, medicine use, doctor jobs, launch transfer, Hediff mutation, Habitat changes, holder behavior changes, or C# behavior changes.

M5A.1R completes the Medical Bay health read-model-only pass. Contained patients now expose read-only hediff summaries, tendable/untended/tended counts, bleeding totals, infection/immunity-like summary state, and advisory medicine-need labels for future UI display. This does not implement treatment, stabilization, medicine use, doctor jobs, launch transfer, Hediff mutation, comfort behavior changes, holder behavior changes, or Habitat changes.

M5A.2 connects the Medical Bay health read model to shuttle control UI through a dedicated Medical Bay tab. The panel shows per-patient admission mode, vital summaries, health/tend/infection/medicine-advice labels, passive comfort status, and up to five read-model hediff summaries. It does not implement treatment, stabilization, medicine use, doctor jobs, launch transfer, automatic eject, Hediff mutation, direct holder access, comfort behavior changes, launch validation changes, or Habitat changes.

M5A.3 creates the Medical Bay MVP playtest checkpoint. `plans/MEDICAL_BAY_MVP_PLAYTEST_CHECKLIST.md` now records implemented MVP behavior, installation and admission tests, Medical Bay UI checks, passive comfort checks, eject/save-load/launch blocker tests, failure-path tests, known limitations, provisional balance notes, and next-stage candidates. It is documentation-only and does not change C# behavior, XML gameplay defs, localization, launch validation, Habitat behavior, treatment, stabilization, medicine use, doctor jobs, launch transfer, automatic eject, or Hediff state.

M5D.0 adds a narrow TendUtility safety spike service. `MedicalBayTreatmentService.TryTendContainedPatientNoMedicineForSpike(...)` can validate a selected holder-contained Medical Bay patient, invoke no-medicine `TendUtility.DoTend`, catch exceptions, and check read-only tended/untended state changes while preserving holder containment. This is not a gameplay path: it adds no UI, command, float menu, JobDef, JobDriver, Harmony patch, medicine consumption/source, cargo access, treatment bonus, stabilization tick, launch transfer, launch blocker change, Habitat behavior change, or automatic treatment. Build/XML validation passes, and the later M5D.0.1 in-game spike confirmed the runtime safety gate for M5D.1.

M5D.0.1 adds the missing dev/test invocation for the M5D.0 service. In DevMode only, selecting a spawned doctor pawn and right-clicking a shuttle with contained Medical Bay patients shows `[DEV] Tend contained MedicalBay patient spike: <patient>`, then calls the spike service with the shuttle, selected doctor, and patient thing ID. Success/failure is reported with a message and log entry. This still is not a formal treatment feature: it adds no doctor job, command, formal Medical Bay UI action, medicine source or consumption, tend quality bonus, Harmony patch, stabilization, launch transfer, launch blocker change, Habitat change, automatic treatment, temporary patient spawn, or direct `Hediff.Tended(...)` fallback. Automated validation passes, and user-reported in-game testing confirmed the spike succeeded before M5D.1.

M3C.2 fixes a carried-admit playtest error where `CT_Shuttle_CarryPatientToMedicalBay` reached `Toils_Haul.StartCarryThing` with RimWorld's default `job.count = -1`. Newly created shuttle right-click carried-admit jobs now set `job.count = 1` before being queued. This is a narrow job-construction hotfix only: it adds no old queued-job compatibility shim, automatic rescue assignment, WorkGiver, JobGiver, treatment, stabilization, medicine use, launch policy change, Habitat behavior change, or holder behavior change.

M5D.1 implements the first formal doctor-assisted Medical Bay tending path. A selected spawned doctor can right-click a powered shuttle with a contained patient who has an untreated tendable condition and queue `CT_Shuttle_TendMedicalBayPatient`; the doctor walks to the shuttle interaction cell, reserves the contained patient through Medical Bay occupancy, and calls the centralized treatment service for vanilla no-medicine `TendUtility.DoTend`. This adds controlled treatment, but still adds no medicine source or consumption, no Medical Bay tend quality bonus, no Harmony patch, no surgery, no stabilization tick, no automatic treatment, no launch transfer policy, no launch blocker change, no Habitat behavior change, and no direct hediff mutation outside the vanilla Tend call.

M5D.1.1 polishes the M5D.1 path without widening treatment scope. Formal Medical Bay tending now requires a real player-controlled humanlike colonist doctor who is medically and work-tag eligible to care, the no-medicine nature is visible in the formal right-click/completion text, treatment reservations fail closed when a patient no longer needs Tend, and the JobDef/project/localization wiring was reconfirmed. This does not add medicine use, cargo medicine, tend quality bonus, Harmony patches, surgery, stabilization, automatic treatment, launch transfer, launch blocker changes, Habitat changes, UI-direct Tend, or direct hediff mutation.

M5D.1.2 documents the doctor-assisted no-medicine Tend playtest pass. `plans/MEDICAL_BAY_MVP_PLAYTEST_CHECKLIST.md` now covers the normal Tend path, doctor eligibility exclusions, reservation contention and cleanup, failure paths that must preserve patients, no-medicine/no-bonus/no-Harmony/no-stabilization boundaries, launch blocker confirmation, and next-stage treatment candidates. It is documentation-only and does not change C#, XML gameplay defs, localization, medicine behavior, treatment quality, Harmony patches, stabilization, launch validation, Habitat behavior, or runtime gameplay.

MedicalBay UX1 improves the player operation surface without widening Medical Bay behavior. The Medical Bay tab can now arrange self-admit jobs for eligible ambulatory injured pawns, arrange carried-admit jobs by choosing a patient then carrier, arrange contained-patient doctor Tend jobs by choosing an eligible doctor, and eject one or all patients through the existing command. The UI does not directly treat patients, mutate hediffs, consume medicine, manipulate the holder, implement stabilization, change launch transfer/blocking, or alter Habitat behavior; existing right-click entries remain available.

MedicalBay UX1.1 is a polish pass only. It makes the panel candidate FloatMenu header entries read like headers, records that panel candidate scans are read-only current-map scans, and keeps all mutations behind existing JobDrivers or Medical Bay commands/services. It does not add medicine, Tend quality bonus, Harmony patches, stabilization, automatic treatment, launch policy changes, Habitat changes, direct holder mutation, or direct hediff mutation.

The carried-admit carrier candidate hotfix narrows carrier validation to player-controlled humanlike colonists before existing availability, movement, manipulation, reachability, and reservation checks run. This fixes Medical Bay panel/float-menu carrier lists showing unrelated map pawns as potential carriers. It does not add new medical capability, treatment automation, medicine use, holder mutation, launch policy changes, or Habitat behavior changes.

M5D.2.0 adds a doctor-inventory medicine Tend spike only. In DevMode, selecting a doctor and right-clicking a shuttle can run a separate inventory-medicine spike against a contained Medical Bay patient who still needs Tend. The service selects only real `Medicine` from the doctor's inventory and only if the medicine stack count is exactly one; it logs medicine def, stack count before/after, destroyed state, and patient held/spawned state around the vanilla Tend call. At the spike stage this did not alter the formal job, add cargo medicine, add a medicine-backed UI button, add tend quality bonus, add Harmony, add stabilization, change launch blocking, or change Habitat behavior. Formal doctor-inventory medicine use is handled by the later M5D.2.1 path.

The doctor-tend wording polish clarifies the existing formal path. The Medical Bay panel now asks the player to assign a doctor, and the right-click option says the doctor will tend the patient in the Medical Bay. The underlying behavior is unchanged: a selected/assigned doctor takes `CT_Shuttle_TendMedicalBayPatient`, walks to the shuttle interaction cell, and the centralized treatment service runs vanilla no-medicine Tend. No new medical capability is added.

M5D.2.1 upgrades formal doctor-assisted Tend with an explicit doctor-inventory medicine mode. `CT_Shuttle_TendMedicalBayPatient` remains no-medicine only, while `CT_Shuttle_TendMedicalBayPatientWithMedicine` uses one Medicine from the assigned doctor's inventory and fails if that doctor no longer carries usable medicine. The Medical Bay panel and shuttle right-click menu expose both choices where appropriate. Treatment remains centralized in `MedicalBayTreatmentService`, stacked medicine is split to one item before Tend, and the path still excludes cargo medicine, patient inventory medicine, Medical Bay tend quality bonus, Harmony, surgery, stabilization, automatic treatment, launch policy changes, and Habitat behavior changes.

M5D.2.1.1 polishes the doctor-inventory medicine path without expanding medical capability. Medicine-backed Medical Bay Tend now respects the contained patient's medical care policy, distinguishes policy-blocked medicine from missing doctor medicine, and prefers higher-potency allowed Medicine from the assigned doctor's inventory. Stack-count handling remains one medicine per Tend with manual checklist coverage for `10 -> 9` inventory stacks and rollback/drop behavior. This still excludes cargo medicine, map stockpile medicine, pending-load medicine, patient inventory medicine, Medical Bay tend quality bonus, Harmony, surgery, stabilization, automatic treatment, launch policy changes, launch blocker changes, and Habitat behavior changes.

M5D.2.2 freezes the current doctor-assisted treatment baseline as a documentation checkpoint. Medical Bay treatment currently supports holder-contained no-medicine Tend and doctor-inventory Medicine Tend through the centralized treatment service; stacked doctor Medicine is split to one item and protected by rollback/drop handling if a failure leaves it unconsumed. The checkpoint records regression coverage for single Medicine, stack `10 -> 9`, patient medical care policy filtering, no-medicine fallback, doctor interruption, patient eject, unpowered shuttle, reservation release, holder containment, and cargo-medicine exclusion. It adds no C#, XML gameplay defs, localization, cargo medicine, Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch transfer policy, launch blocker change, or Habitat behavior change.

M5D.2.3 records vanilla Tend loop research only. `plans/MEDICAL_BAY_TEND_LOOP_RESEARCH.md` documents that vanilla `JobDriver_TendPatient` loops within one job, waits once per treatment round using doctor `MedicalTendSpeed`, calls `TendUtility.DoTend` through `Toils_Tend.FinalizeTend`, and lets one `DoTend` cover a selected hediff group through `GetOptimalHediffsToTendWithSingleTreatment(...)`. The recommended future M5D.2.4 approach is a same-job Medical Bay loop with one vanilla-style wait per round, per-round doctor-inventory medicine selection, explicit stop when medicine-mode resources run out, centralized treatment-service mutation, holder safety checks, reservation release, and split-medicine rollback/drop protection. It adds no C#, XML gameplay defs, localization, loop Tend implementation, cargo medicine, Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch transfer policy, launch blocker change, or Habitat behavior change.

M5D.2.4 implements the Medical Bay same-job Tend loop. A single no-medicine or doctor-inventory-medicine Tend job now reserves the contained patient once, walks the doctor to the shuttle interaction cell, repeats vanilla-style wait rounds, and calls the centralized treatment service once per round until no untended tendable hediff remains or a stop condition fires. This is still doctor-assisted treatment, not automatic Medical Bay treatment. It is not "one medicine handles all wounds": each loop round may consume at most one doctor-inventory Medicine, and medicine-mode jobs stop instead of falling back to no-medicine when carried allowed Medicine runs out. This milestone adds loop control, continuation checks, final/stop messages, and clearer UI text only; it still excludes cargo medicine, patient inventory medicine, map stockpile medicine, pending-load medicine, Medical Bay tend quality bonus, Harmony patches, surgery, stabilization tick, automatic treatment, launch transfer policy, launch blocker changes, Habitat changes, UI-direct Tend, and direct hediff mutation outside vanilla Tend.

M5D.2.4.1 hardens the M5D.2.4 Tend loop without adding new medical capability. Medicine-mode rounds that split one Medicine from a larger doctor-inventory stack now fail safe if vanilla Tend succeeds but leaves the split item alive, unheld, and unspawned: DevMode logs the anomaly and the existing recovery path returns or drops the item. The loop still sends only one final success or stop message, reservations still release from the JobDriver finish action, and all forbidden scope remains unchanged: no cargo medicine, no Medical Bay Tend quality bonus, no Harmony, no stabilization, no automatic treatment, no launch behavior change, no Habitat change, and no direct hediff mutation outside vanilla Tend.

M5C.0 is a design-only cargo medicine source checkpoint. `plans/MEDICAL_BAY_CARGO_MEDICINE_DESIGN.md` records that future cargo-backed Medical Bay Tend must use real loaded `Medicine` Things from resolved transporter contents, not pending load queues, map stockpiles, cargo snapshots, or abstract resource counts. The recommended route is a narrow Medical Bay supply source with one-Medicine withdrawal and transaction rollback, keeping doctor inventory as first priority and loaded cargo as second priority. This milestone adds no C# behavior, formal cargo medicine job/UI, Tend quality bonus, Harmony patch, surgery, stabilization tick, automatic treatment, launch blocker change, launch transfer policy, Habitat behavior change, or hediff mutation.

M5C.1 implements only the first read-only cargo medicine visibility layer. A new Medical Bay supply source lists real Medicine already loaded in resolved transporter contents and projects stack totals/patient-medCare allowed counts into the Medical Bay read model and panel. This gives players and later milestones visibility into onboard medicine, but it deliberately does not take, split, reserve, transfer, consume, or pass cargo Medicine to Tend. Existing treatment behavior is unchanged: no-medicine and doctor-inventory Medicine Tend remain the only formal Medical Bay Tend modes.

M5C.2 adds a controlled DevMode-only runtime spike for loaded cargo Medicine. The source can withdraw one real allowed Medicine from loaded transporter contents, hand it to `MedicalBayTreatmentService`, call one vanilla `TendUtility.DoTend` against the contained patient, and roll back/drop unconsumed Medicine on failure. The spike is exposed only by a `[DEV]` shuttle right-click option and logs cargo source/stack/patient-held details for hand testing. It is not formal gameplay and does not change existing no-medicine or doctor-inventory Tend jobs.

M5C.2.1 tightens the spike and read-model eligibility boundary after a live no-op Tend report. Medical Bay now considers a hediff tendable for treatment/UI counts only when vanilla `Hediff.TendableNow(false)` agrees, and treatment context building also requires `HasHediffsNeedingTend(false)`. This prevents cargo medicine from being withdrawn for patients that vanilla `TendUtility.DoTend` will not actually tend, while preserving the existing rollback path and keeping cargo medicine DevMode-only.

M5C.3 promotes loaded cargo Medicine from DevMode spike to the formal medicine-mode Tend path. The existing `CT_Shuttle_TendMedicalBayPatientWithMedicine` job now performs each Tend round with available Medicine: it first uses patient-allowed Medicine from the assigned doctor's inventory, then patient-allowed Medicine already loaded in shuttle cargo. Cargo Medicine is always a real loaded Thing, never pending load or abstract cargo count, and it is protected by one-item withdrawal plus rollback/drop handling. No-medicine treatment remains an explicit separate job and is not an automatic fallback.

M5C.3.1 aligns player-facing Medical Bay panel text with the M5C.3 behavior. The panel now describes loaded cargo Medicine as usable by the available-medicine Tend mode while preserving the source-priority warning that doctor inventory Medicine is used first. No C# treatment behavior, medicine withdrawal logic, launch behavior, Habitat behavior, Tend quality bonus, Harmony patch, or stabilization behavior changed.

M6.0 creates the design baseline for future shuttle-owned holder launch transfer. `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md` documents the current vanilla/project launch lifecycle, recommends a shuttle comp manifest, defines export and restore transaction responsibilities, separates Habitat and Medical Bay record risks, covers failure paths, and lays out M6.1-M6.4 implementation stages. It is documentation-only and does not implement holder transfer, remove launch blockers, alter Habitat or Medical Bay behavior, or convert holder occupants into ordinary cargo.

M6.0.1 restores the safe launch baseline after holder-loss testing. Habitat occupied-holder readiness and explicit launch validation are active again, Medical Bay occupied-holder blockers remain active, and no holder transfer, cargo conversion, manifest, export, restore, or incoming impact behavior was implemented.

M6.1 implements the first narrow runtime spike for shuttle-owned holder launch transfer. The new `CompShuttleHolderLaunchTransferState` holds only a DevMode dummy `ThingOwner` and manifest, while `ShuttleHolderLaunchTransferService` moves dummy holder items through the active transporter travel container and restores them before incoming impact. This proves the container lifecycle without transferring real Habitat occupants or Medical Bay patients, without changing Habitat/Medical Bay records, and without removing the occupied-holder launch blockers.

M6.1.1 polishes the M6.1 spike wiring without expanding scope. The DevTest transfer comp is confirmed on the real shuttle host, incoming shuttle lookup no longer depends only on `innerContainer[0]`, manifest-only clear wording is more explicit, and restore failures remain logged while normal `base.Impact()` continues. No formal holder transfer, Habitat transfer, Medical Bay transfer, record transfer, treatment-session transfer, ordinary UI, or launch-blocker relaxation is added.

M6.1.2 freezes the DevTest holder transfer spike as an item-lifecycle checkpoint. User hand testing confirmed ordinary item Things can enter the dummy holder, survive launch and landing, survive save/load during world travel, restore to the dummy holder, and eject afterward without observed loss, duplication, cargo leakage, or incoming-impact spawn. This does not promote the spike to gameplay and does not prove Habitat/MedicalBay pawn transfer.

M6.2A.0 is a documentation-only boundary audit for the next holder transfer stage. `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md` records the Living Habitat holder structure, sleep/dining record snapshot fields, dining food transaction risks, export-aware reconcile options, manifest extensions, restore-before-impact design, blocker relaxation conditions, living Habitat XML availability, and a phased M6.2A route. The transfer design now treats Living Habitat sleep/dining and Recreation Room joy as separate milestones even though current code stores sleep, dining, and joy records in `CompShuttleHabitatOccupancy`. M6.2A is limited to sleep/dining pawns and dining food; Recreation Room joy occupants remain blocked until M6.2B, and Medical Bay patients remain blocked until M6.3.

M6.2A.1 adds only the data shape needed for later Living Habitat transfer. The shuttle holder manifest can now store sleep and dining activity metadata, including `ActivityID` grouping for dining pawn/food pairs, but no gameplay path writes those entries from Habitat records yet. DevTest item transfer remains the only connected export/restore behavior, and occupied Habitat/MedicalBay launch blockers remain active.

M6.2A.2 adds the first DevMode-only Living Habitat export/rollback spike. The shuttle can snapshot current sleep and dining state, move sleep pawns and dining pawn/food pairs to a private `ActiveTransporterInfo.innerContainer`, and rollback them to `habitatHeldThings` with live records rebuilt from manifest data. This still does not restore on incoming impact, does not relax launch blockers, does not export joy occupants, does not touch Medical Bay patients, and does not create player-facing holder transfer gameplay.

M6.2A.2.1 hardens that spike without widening scope. Active holder-transfer manifests now block readiness and explicit launch validation, Habitat living export requires an empty local staging holder, and clear-manifest-only refuses Habitat living entries so staged pawns/food cannot be orphaned by a casual DevMode cleanup click. It still does not implement incoming restore, formal launch handoff, blocker relaxation, joy transfer, Medical Bay transfer, caravan arrival, or Habitat gameplay changes.

M6.2A.3 completes the local staging round-trip spike for Living Habitat sleep/dining. DevMode can now export to the private staging `ActiveTransporterInfo.innerContainer`, restore sleep pawns and dining pawn/food pairs back into `habitatHeldThings`, rebuild live records from manifest fields, and clear only Habitat living manifest entries after success. This remains local staging only: no formal launch handoff, no incoming impact restore, no launch blocker relaxation, no joy transfer, no Medical Bay transfer, and no caravan arrival support.

M6.2A.4 connects that Living Habitat sleep/dining transfer to the real launch lifecycle under a one-shot DevMode flag. Supported sleep/dining occupants can now be exported into the committed launch handoff, survive world travel/save-load as manifest-backed contents, and restore before incoming impact. This is still a spike: ordinary launches without the flag remain blocked by Habitat occupancy, joy and Medical Bay remain unsupported, and formal blocker relaxation is deferred.

M6.2A.4.1 tightens the restore safety boundary for that spike. Starting the real launch transfer remains DevMode-only, but incoming restore now follows the manifest instead of `Prefs.DevMode`, so a save/load with DevMode disabled before landing should still recover exported sleep/dining contents before vanilla impact. This does not relax formal Habitat blockers, transfer joy occupants, transfer Medical Bay patients, support caravan arrival, or make holder contents permanent cargo.

M6.2A.4.2 fixes the first real-launch dining-food restore failure found in playtest. Stackable dining food is now moved through the Habitat living transfer path without stack merging, so packaged survival meals and similar foods should keep the manifest Thing identity instead of merging into ordinary cargo. For already-created old manifests where the original food Thing was merged, restore can recover one unambiguous matching food stack by def/count; ambiguous matches still fail closed.

M6.2A.4.3 records the first successful real-launch handoff checkpoint for Living Habitat sleep/dining. User testing confirmed that the normal Habitat occupied blocker still works without the DevMode flag, the one-shot DevMode flag allows the supported sleep/dining manifest path, save/load during world travel did not lose the tested Habitat pawns, and cargo contents were not observed lost after landing. This remains a spike checkpoint rather than formal blocker relaxation.

M6.2A.5.0 completes a documentation-only readiness audit for formal Living Habitat sleep/dining launch transfer. `plans/HABITAT_LIVING_FORMAL_TRANSFER_READINESS.md` records the remaining DevMode/spike dependencies, formal validator and readiness rules, export/restore formalization strategy, failure policy, Dev naming cleanup list, playtest checklist, and a staged recommendation. It makes no gameplay changes and keeps Habitat blocker relaxation, joy transfer, Medical Bay patient transfer, caravan support, launch validator edits, and incoming impact behavior changes deferred.

M6.2A.5.1 promotes Living Habitat sleep/dining transfer to the normal launch path. Supported sleep occupants and dining pawn/food pairs no longer require the DevMode one-shot flag; validator/readiness allow them only through the formal transfer gate, and launch export automatically snapshots records and moves real Things into the launch handoff before leaving skyfaller spawn. This does not transfer joy occupants, Medical Bay patients, unsupported holder contents, null/contents-lost arrival, or caravan arrival, and it does not make Habitat contents ordinary cargo.

M6.2A.5.1.1 fixes the multi-diner packaged-food restore failure found after formalization. Dining restore now plans all food allocations for the manifest batch before rebuilding records, so same-def foods that merged or changed identity during launch/incoming staging can be split back into one real food Thing per dining activity. Joy occupants, Medical Bay patients, unsupported arrivals, active manifest blocking, and ordinary cargo boundaries remain unchanged.

M6.2A.5.1.2 fixes the mixed sleep+dining restore safety gap. Launch restore now preflights all supported Habitat living entries before moving any sleep pawn, so a later dining failure cannot leave the shuttle in a half-restored state. The formal failure fallback now safe-ejects found unresolved manifest Things near the incoming shuttle before using the hidden Dev staging quarantine, which should make future restore failures visible instead of looking like pawn loss.

M6.2A.5.2 makes the formal Living Habitat restore path transactional. Incoming restore first builds a complete read-only plan, then moves all sleep/dining Things back to the Habitat holder without creating records, and only commits sleep/dining records plus manifest cleanup after all moves succeed. Apply failure rolls back moved Things and split food to original owners or safe-ejects them near the incoming shuttle, keeping the manifest active if recovery cannot be completed.

M6.2A.5.1.1 Launch GroupID safety fix closes the all-sleep Habitat launch loss case at the cargo/launch layer. Even when ordinary transporter contents are empty and all colonists are held by Living Habitat records, launch planning now initializes a legal transporter group ID before any holder export can run, and the launch service refuses to spawn a leaving skyfaller with `GroupID < 0`. Habitat restore semantics, joy blocking, Medical Bay blocking, active manifest blocking, and caravan support remain unchanged.

M6.2A.6 adds arrival-action diagnostics and fail-closed gating for Living Habitat transfer. It does not formally unlock remote quests, sites, settlements, caravans, contents-lost fallback, joy occupants, or MedicalBay patients; it only makes the selected arrival action visible in DevMode logs and returns a specific unsupported-arrival failure when Habitat occupants would need a restore path that is not yet proven.

M6.2A.6.1 narrows that unsupported-arrival result for ordinary Site / ClaimableSite targets. When vanilla site menu generation returns no shuttle option because all non-downed colonists are inside Living Habitat holders, the shuttle targeter now adds edge/center `TransportersArrivalAction_VisitSite` choices and the Living Habitat arrival predicate accepts spawned `VisitSite` actions. This is still not a general remote-arrival unlock: null/contents-lost, caravan, settlement, space, joy/Recreation Room, MedicalBay, and unsupported modded actions remain blocked.

M6.2A.6.1 safe VisitSite polish tightens that compatibility path without widening scope. The fallback Site / ClaimableSite options are now produced by vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` against a transfer-aware holder list, rather than by hand-built menu options. The final supported-arrival predicate also rejects `VisitSite` actions that point at an unspawned site, a space site, or an entry-cooldown-blocked site. Joy transfer remains unimplemented and blocked.

M6.2A.6.1 playtest checkpoint records the current stable ClaimableSite behavior. Sleeping colonists, a dining occupant with food, and mixed sleep/dining occupants were tested through ClaimableSite launch, world travel save/load, and incoming restore; pawns restored to the Habitat holder and dining food was not duplicated or lost. The known limits are unchanged: joy occupants, MedicalBay patients, caravan arrival, settlement trade/gift/visit/attack, space site arrival, `arrivalAction=null`, and unknown modded arrival actions are still forbidden.

M6.2A.5.2 naming/failure policy polish stabilizes the formal sleep/dining transfer presentation. Production export/restore notes no longer present the formal path as a DevMode spike, Dev local staging tools remain debug-only, and launch/readiness failures now choose specific text for joy unsupported, invalid Habitat transfer state, unsupported arrival, active manifest, and MedicalBay occupied. Restore failure policy remains conservative: successful restore clears Habitat living manifest entries, missing required Things keep the active manifest, and found unresolved manifest Things are safe-ejected near the incoming shuttle before any debug staging quarantine fallback. No joy transfer, MedicalBay transfer, new arrival action, or sleep/dining gameplay behavior change was added.

M6.2B.0 starts the Recreation Room / joy occupant transfer line as a documentation-only audit. `plans/HABITAT_RECREATION_LAUNCH_TRANSFER_AUDIT.md` records the current joy holder and record structure, joy snapshot fields, tick/complete/abort semantics, manifest extension needs, export/restore transaction model, mixed sleep/dining/joy policy, failure policy, and a staged M6.2B route. No C#, XML gameplay defs, localization, launch validation, incoming restore, Habitat records, Medical Bay behavior, or blocker rules changed; joy occupants remain blocked.

M6.2B.1 adds only the manifest data shape for future Recreation Room joy transfer. The shuttle holder manifest can now store joy occupant metadata, including joy kind, progress ticks, gain rate, max ticks, and active joying state, and its debug dump can show those fields. No real joy occupant export/restore is connected yet, and launch behavior remains unchanged.

M6.2B.2 adds the first DevMode-only joy transfer spike. `[DEV] Export Habitat joy spike` snapshots `joyOccupants` into `HabitatJoy` manifest entries, moves joy pawns to the local staging holder, and removes live joy records only after successful moves. `[DEV] Rollback Habitat joy export` moves staged joy pawns back to `habitatHeldThings`, rebuilds `ShuttleHabitatJoyOccupantRecord` from joy kind, start tick, progress ticks, gain rate, max ticks, and active state, then removes only `HabitatJoy` entries. This remains local staging only: no formal launch handoff, no incoming restore, no validator relaxation, no new arrival action, no MedicalBay transfer, and no sleep/dining semantic change.

M6.2B.3 completes the local staging joy spike loop by adding `[DEV] Restore Habitat joy from local staging`. The restore path reads `HabitatJoy` manifest entries, resolves staged pawns and saved joy kinds, moves pawns back to `habitatHeldThings`, rebuilds joy records from joy kind/start/progress/gain/max/active fields, marks entries restored, and removes only `HabitatJoy` entries after success. Failures keep the manifest active for diagnosis. This still does not connect real launch handoff, incoming restore, formal blocker relaxation, new arrival support, MedicalBay transfer, or ordinary UI.

M6.2B.4 adds the first real launch handoff joy spike, still DevMode-only and one-shot. The new `[DEV] Enable next Habitat joy launch transfer spike` flag allows only a joy-only Habitat holder state through the existing supported arrival chain. The launch service exports joy pawns into the committed handoff after cargo commit and before leaving skyfaller spawn; incoming restore handles `HabitatJoy` entries before `base.Impact()` and rebuilds joy records from manifest fields. This does not formally relax the joy blocker, does not support mixed sleep/dining + joy, does not support new arrival actions, does not transfer MedicalBay patients, and does not make joy pawns ordinary cargo.

M6.2B.4.1 freezes the joy-only real launch spike as a tested checkpoint. Manual testing confirms ordinary map landing, save/load during flight, incoming pre-`base.Impact()` restore, Habitat-holder recovery, restoration of joy kind/start/progress/gain/max/active fields, manifest cleanup, and no ordinary cargo spawn. Current limits are unchanged: no formal joy launch gate yet, no mixed sleep/dining + joy, no MedicalBay patient transfer, no new arrival action support, and active manifest still blocks launch. Recommended next stage is M6.2B.5: formal joy-only Habitat launch transfer gate.

M6.2B.5 promotes joy-only Habitat launch transfer to the ordinary launch path. Joy-only Recreation Room occupants no longer need the DevMode one-shot flag; validator/readiness allow them only when records are valid, pawns are held, joy kind is valid, no active manifest exists, and the selected arrival uses the supported modular incoming restore chain. Export, rollback, and incoming restore reuse the proven real handoff path. Mixed sleep/dining + joy, MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and new arrival actions remain blocked.

M6.2B.5.1 extends the existing safe Site / ClaimableSite `VisitSite` compatibility path to joy-only Habitat transfer. The fallback still uses vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` and the same transfer-aware holder list, but its prevalidation can now accept either sleep/dining or joy-only transfer modes. Mixed sleep/dining + joy, MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and new arrival classes remain blocked.

M6.2C.0 documents the future mixed Habitat transfer design without changing gameplay. `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md` audits sleep, dining, dining food, and joy records; explains the risk of separate living/joy restore commits; specifies a unified read-only plan, move-only apply phase, final record commit phase, and one manifest cleanup phase; and recommends staged implementation from read-only helpers through DevMode spikes to a formal mixed gate. Current sleep/dining-only and joy-only behavior remains unchanged.

M6.2C.1 implements the read-only mixed restore plan helper only. `CompShuttleHabitatOccupancy.TryBuildHabitatMixedRestorePlan(...)` can preflight sleep, dining, dining food, and joy manifest entries against staging owners and current holder conflicts, while producing diagnostic plan entries and food allocation metadata. It is not called by production restore/export/validator/incoming paths, does not move Things or split food, does not create records, does not clean manifest entries, and does not relax mixed launch blocking.

M6.2C.2 adds a DevMode-only mixed local staging spike. `[DEV] Export Habitat mixed spike` snapshots valid sleep/dining/joy records into one manifest batch, moves sleep pawns, dining pawns, dining food, and joy pawns to the private staging holder, and removes live records only after the whole batch succeeds. `[DEV] Restore Habitat mixed from local staging` uses the read-only mixed plan helper, moves all staged Things back before creating records, then commits sleep/dining/joy records and clears mixed manifest entries only after full success. `[DEV] Rollback Habitat mixed export` remains available for local recovery. Follow-up safety polish makes the older living-only and joy-only local restore/rollback tools refuse mixed manifests so testing cannot accidentally process only half of a mixed batch. This does not enable formal mixed launch, real launch handoff, incoming restore, MedicalBay transfer, new arrival support, or changes to the existing sleep/dining and joy-only formal paths.

M6.2C.2.1 freezes that local staging spike as a tested checkpoint. User testing confirmed sleep + joy, dining + joy, and sleep + dining + joy can export to local staging and restore back to the Habitat holder; records came back, dining food was preserved, staging emptied, and manifest entries cleaned after successful restore. Mixed ordinary launch, real launch handoff, incoming restore, formal mixed gate, MedicalBay transfer, and new arrival support remain out of scope. The next recommended step is M6.2C.3: DevMode-only mixed real launch handoff spike.

M6.2C.3 adds that DevMode-only mixed real launch spike. A one-shot flag and gizmo allow one DevMode mixed launch attempt to pass validation, export sleep/dining/joy holder contents into the real launch handoff, travel through the existing world/save-load container chain, and restore through the unified mixed transaction before incoming `base.Impact()`. The restore path preflights all mixed entries, moves all Things first, commits sleep/dining/joy records together, and clears manifest entries only after success. Without the one-shot flag, mixed ordinary launch remains blocked. MedicalBay transfer, formal mixed launch, new arrival actions, and existing sleep/dining or joy-only production semantics are unchanged.

M6.2C.3.1 freezes that real launch spike as a tested checkpoint. Manual testing confirmed `sleep + joy`, `dining + joy`, and `sleep + dining + joy` mixed holders can use the DevMode one-shot flag to travel through the real launch handoff, world travel/save-load, and incoming pre-`base.Impact()` restore. Pawns returned to the Habitat holder, sleep/dining/joy records restored, dining food was preserved, and successful restore cleaned mixed manifest entries. The production boundary remains unchanged: ordinary mixed launch still requires M6.2C.4, MedicalBay patients remain blocked, active manifests remain blocked, and no new arrival action class is supported.

M6.2C.4 promotes mixed sleep/dining + joy Habitat transfer to the ordinary launch path. Valid `sleep + joy`, `dining + joy`, and `sleep + dining + joy` holders no longer need the DevMode one-shot flag; they export through the real committed launch handoff and restore through the unified mixed transaction before incoming `base.Impact()`. The supported arrival set is unchanged, and the old Dev flag/gizmos remain debug tools only. MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and new arrival classes remain blocked.

M6.2C.5 cleans the holder-transfer DevMode surface after formal Habitat transfer stabilization. The visible gizmos now keep only manifest dump and a danger-labeled non-Habitat test manifest clear. Habitat living/joy/mixed staging export, rollback, restore, and real-launch spike toggles were removed from the visible UI, along with older DevTest add/eject controls. This is a UI/debug-surface cleanup only; formal sleep/dining, joy-only, and mixed Habitat launch transfer behavior remains unchanged.

The follow-up comment pass adds concise maintenance comments to the Habitat/Recreation module def/profile/runtime boundaries, MedicalBay occupancy/treatment boundaries, Habitat record types, and holder-transfer manifest/service transaction seams. It is documentation-in-code only and does not alter formal transfer, MedicalBay treatment, launch validation, arrival support, or XML gameplay definitions.

M6.3A starts the MedicalBay patient holder transfer line with a local DevMode roundtrip only. The holder transfer manifest can now store MedicalBay patient identity and admission snapshot fields, and `CompShuttleHolderLaunchTransferState` owns a dedicated patient staging `ThingOwner` for local testing. DevMode export, rollback, and restore move patients between `CompShuttleMedicalBayOccupancy` and that staging holder while rebuilding patient records from manifest data. Active MedicalBay patient staging/manifest blocks accidental manifest clear and MedicalBay module removal/replacement. This does not wire real launch export, incoming impact restore, launch blocker relaxation, flight treatment, medicine consumption, per-module MedicalBay holder ownership, or ordinary cargo conversion.

M6.3B connects MedicalBay patients to the real launch handoff only as a DevMode forced-failure boundary test. The current test is a direct DevMode gizmo that prepares and commits the real handoff internally, exports patients to that handoff, forces rollback before any skyfaller can be created, rolls them back to the MedicalBay holder, restores patient records, and reports the result without opening world targeting. Normal successful launch with MedicalBay patients remains blocked, and incoming impact restore remains deferred to M6.3C.

M6.3C adds the incoming restore side of MedicalBay patient holder launch transfer behind a separate DevMode one-shot. When enabled, a supported launch may export MedicalBay patients into the real committed handoff, carry them through flight/save-load, and restore them back into the MedicalBay holder before ordinary incoming impact. Failed restore keeps the manifest active and quarantines unresolved pawns into MedicalBay patient staging so they do not fall through as ordinary cargo. This is still not the formal release gate: normal MedicalBay occupied launch remains blocked without the DevMode restore test, and flight treatment, medicine consumption, per-module holders, automatic eject, mass/capacity integration, and formal blocker relaxation remain deferred.

M6.3C review hardening makes the restore failure boundary explicit. A failed MedicalBay incoming restore can now be non-fatal when all unresolved manifest pawns are quarantined to MedicalBay patient staging, or fatal when any manifest pawn may still be in incoming/source owners. Fatal restore failure holds `ModularShuttleIncoming.Impact()` before `base.Impact()` and logs a recovery message, preventing silent ordinary cargo fallback for MedicalBay patients.

M6.3C usability follow-up keeps the formal gate unchanged but makes the DevMode restore one-shot easier to diagnose. Enabling the one-shot now immediately validates current MedicalBay transfer readiness and warns with the exact blocker if the host still cannot use the test path. If launch later fails while the one-shot is active, validation/readiness returns the exact transfer or unsupported-arrival reason instead of the generic MedicalBay occupied/eject-patient message.

M6.3C world-targeting correction restores the vanilla existing-map landing targeter and removes the temporary diagnostic targeter path. The MedicalBay test route now mirrors Habitat destination preparation for spawned Site / ClaimableSite targets: add vanilla `VisitSite` options using ordinary cargo holders plus the MedicalBay holder, then let the normal world-object arrival flow continue into the shared holder launch transfer.

M6.3C destination-preparation correction reverts the temporary custom existing-map landing targeter and removes the TargetDiag Harmony probes. The follow-up aligns MedicalBay with the proven Habitat Site / ClaimableSite path: when the M6.3C Dev restore one-shot is armed and MedicalBay patients are held, `ShuttleWorldTargetingService` can add vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` options using ordinary cargo holders plus the MedicalBay holder, and MedicalBay restore validation now accepts spawned `VisitSite` arrivals. Existing-map `LandInSpecificCell` remains vanilla-owned and is no longer the primary MedicalBay test route.

M6.3C MedicalBay/Habitat divergence follow-up fixes the first launch-transaction difference found after restoring vanilla targeting. MedicalBay export had kept the M6.3A local-staging rule that the destination holder must be empty; Habitat real launch export does not require this, and a committed shuttle handoff is intentionally non-empty because `ActiveTransporterInfo.SetShuttle(...)` stores the shuttle host there. MedicalBay now requires an empty holder only for local Dev staging, while real launch export may add patients into the existing handoff. The cargo rollback boundary was also hardened so a failed committed shuttle handoff removes the shuttle host before returning the remaining contents to the shuttle cargo holder and respawns the host on the launch map instead of self-containing it.

M6.3D promotes MedicalBay patient holder launch transfer to the ordinary launch path. The DevMode restore one-shot remains available for diagnostics, but normal validation no longer requires it; supported arrival actions can launch with patients as long as MedicalBay transfer prevalidation passes. Launch execution exports held MedicalBay patients to the committed handoff before leaving skyfaller spawn, and incoming restore remains pre-`base.Impact()`. Patient mass is now included in cargo snapshot payload totals, flight quote loaded mass, energy/range calculation, and cargo capacity validation. This milestone does not add M6.4 treatment behavior, medicine consumption, flight treatment progress, automatic eject, per-module MedicalBay holders, or mixed MedicalBay/Habitat transfer support.

M6.3D.1 hardens the post-formalization gameplay edges found in testing. Launch energy now has an XML-tuned one-time payload lift cost (`payloadLiftEnergyPerKgWd`) so loaded/queued payload consumes extra battery even on same-tile launches, while distance mass cost remains separate. MedicalBay admission now uses durable per-patient admission reservations in the occupancy comp so pending self-admit/carried-admit orders count against slots before the pawn reaches the shuttle; full bays, pending entrants, held patients, and active MedicalBay transfers block unsafe module removal/replacement. The visible DevMode MedicalBay and refrigerated local transfer test buttons were removed from the holder-transfer comp, and a new DevMode core-comp button fills the shuttle runtime battery to current profile capacity for testing. Build verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 errors.

P0 transfer recovery hardening adds a shared emergency recovery owner on `CompShuttleHolderLaunchTransferState` and routes MedicalBay patient export/restore rollback failures through it. Patient rollback now tries the intended MedicalBay/source owner, then the transfer-specific staging owner, then the saved emergency owner or map drop; only if all recovery fails is the path fatal. Build verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

P0 spawned-pawn holder transfer hardening moves the `DeSpawnOrDeselect(DestroyMode.Vanish)` critical section into `ShuttlePawnHolderTransferUtility.TryMoveSpawnedPawnIntoHolderSafely(...)`. MedicalBay spawned admission and Habitat joy/sleep/dining entry now either add the pawn to the destination holder, recover an ownerless pawn through the shuttle emergency recovery owner or map placement, or return failure before records are created. Habitat dining failure paths roll back inventory food or cargo withdrawals instead of recording half-success. Build verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

MedicalBay patient transfer lifecycle hardening makes the formal launch/arrival path stricter without adding new gameplay scope. Export validates held patients and records before movement, writes manifest entries during commit, verifies handoff ownership, and removes records/reservations only after the whole export batch succeeds. Restore builds a read-only plan from MedicalBay manifest entries, validates source/holder/slot/duplicate state, moves pawns back first, then rebuilds patient records, releases reservations, marks entries, and removes MedicalBay manifest entries only after success. Failed restore keeps manifest/recovery truth active and relies on quarantine/fatal incoming status instead of ordinary cargo fallback. Build verification passed with 0 warnings and 0 errors.

## Follow-up - MedicalBay Tick Performance

Progress:
- 2026-05-03: CompShuttleMedicalBayOccupancy CompTick now runs patient record reconcile, stale reservation cleanup, and invalid patient eject through tick intervals instead of every tick.
- 2026-05-03: Reservation cleanup now builds a spawned pawn lookup once per cleanup pass and reuses it for admission/treatment stale checks.
- 2026-05-03: PostLoad and launch/admit/eject/export/restore transaction paths retain immediate reconcile/reservation cleanup where needed.

Verification:
- 2026-05-03: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU passed with 0 warnings and 0 errors.

Decision Log:
- 2026-05-03: next tick interval fields are runtime cache only and reset to -1 on PostLoadInit; no save schema change was needed.

Outcome:
- MedicalBay keeps fail-closed transaction cleanup semantics while reducing per-tick reservation/reconcile/eject overhead.

## Follow-up - V2 Medical Treatment Button Wiring

Progress:
- 2026-05-09: Started a narrow UI wiring pass for the existing Medical Bay treatment chain. Scope is limited to routing V2 treatment buttons through `TreatMedicalBayPatientCommand` and the existing `MedicalBayTreatmentService` / `JobDriver_TendMedicalBayPatient` path.
- 2026-05-09: Human patient action buttons now expose treatment commands instead of the old `Prioritize` placeholder. The V2 treatment router can open doctor menus for any available treatment mode, medicine-only treatment, or no-medicine treatment, and every option still dispatches `TreatMedicalBayPatientCommand`.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Surgery and automatic treatment policy buttons remain disabled/unimplemented in this pass. UI must not directly mutate patient hediffs, Medical Bay holders, medicine, or treatment reservations.

Outcome:
- V2 Medical treatment buttons are wired through the existing command/service/job path. Surgery and automatic treatment policy remain explicit disabled future work.

## Follow-up - M3B Medical Procedure Holder Infrastructure

Progress:
- 2026-05-09: Added a separate `CompShuttleMedicalProcedureOccupancy` on the shuttle host for doctors who will be inside the Medical Bay during future active procedures. It owns only active doctors; patients remain in `CompShuttleMedicalBayOccupancy`.
- 2026-05-09: Added `MedicalBayProcedureRuntimeState` and `MedicalBayProcedureRecord` as durable runtime state for active procedure metadata, procedure IDs, doctor/patient IDs, progress fields, and recovery-oriented status.
- 2026-05-09: Added `MedicalBayProcedureService` as the controller/service boundary for procedure prevalidation, doctor holder entry/exit, procedure creation, cancellation, and active-procedure queries. It does not call `TendUtility.DoTend`, does not execute surgery, and does not mutate hediffs.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Active procedure progress is runtime truth and lives under `ShuttleRuntimeState.MedicalProcedures`; doctor ownership is holder truth and lives in the new host comp.
- 2026-05-09: Held doctors are not ticked by the new procedure holder and are not expected to continue an ordinary JobDriver inside the holder. Existing spawned-doctor tending remains unchanged until the later migration phase.
- 2026-05-09: Controller-level DevMode service seams were added for future tests, but no visible gizmo/UI route was added in this slice.

Outcome:
- M3B now has save/load-capable procedure state and a dedicated active-doctor holder foundation for the later doctor-enter-shuttle treatment/surgery flow. Existing Medical Bay treatment commands and jobs continue to use the previous spawned-doctor path.

## Follow-up - M3C Medical Procedure Launch Blocker

Progress:
- 2026-05-09: Added an active Medical Bay procedure launch blocker. Launch validation now fails when `ShuttleRuntimeState.MedicalProcedures` has an active/recovery procedure or the shuttle host's `CompShuttleMedicalProcedureOccupancy` still holds an active doctor.
- 2026-05-09: Added a matching assembly readiness issue so the control UI can surface "medical procedure in progress" before the player confirms launch.
- 2026-05-09: Tightened the Dev recovery seam so exiting all procedure doctors also cancels active procedure records when recovery succeeds, leaving `HasActiveMedicalProcedure()` false.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: The validator reads active procedure truth from the launch request's runtime state and host comp directly; no extra launch input field was needed because `ShuttleLaunchRequest` already carries both.
- 2026-05-09: Active doctor holder state is a fail-safe launch blocker even if the runtime procedure record is missing or already cancelled.

Outcome:
- M3C now blocks launch while a Medical Bay procedure or active procedure doctor is present and exposes the same condition as a readiness issue. It remains scoped only to launch blocking/readiness and Dev recovery cleanup; it does not migrate existing treatment jobs, execute tending, or add surgery.

## Follow-up - M3D Doctor-Enter-Shuttle Tend Flow

Progress:
- 2026-05-09: Migrated `JobDriver_TendMedicalBayPatient` so it only reserves the patient, walks the doctor to the shuttle interaction cell, and starts a Medical Bay tend procedure through the controller/service boundary.
- 2026-05-09: Added `MedicalBayProcedureRuntimeSystem` and wired it into `ShuttleController.Tick()` so active tend procedures progress from shuttle runtime ticks instead of a held doctor JobDriver.
- 2026-05-09: Added tend-procedure start/validate/complete/fail methods to `MedicalBayProcedureService`. Completion first returns the doctor from the procedure holder to the map, then invokes the existing `MedicalBayTreatmentService` tend methods so `TendUtility.DoTend` runs with a spawned doctor.
- 2026-05-09: Treatment reservations now reject new reservations while an active medical procedure exists, preventing another doctor from starting a competing treatment job during the procedure runtime.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: The first implementation uses the safer completion fallback from the feasibility audit: the doctor is held during procedure work, but is spawned back to the interaction cell before `MedicalBayTreatmentService` calls vanilla tending.
- 2026-05-09: M3C launch blocking remains the authority while the tend procedure is active. Failed doctor exit marks the procedure `RecoveryRequired`; normal completion/failure clears the active blocker.

Outcome:
- Medical Bay tending now follows the doctor-enter-shuttle flow without implementing surgery or letting held doctors continue ordinary JobDriver ticks.

## Follow-up - Runtime Modules Directory Cleanup

Progress:
- 2026-05-09: Moved Hull runtime files from `Source/Runtime/Hull/` to `Source/Runtime/Modules/Hull/` and updated their namespace to `CeleTech.ShuttleExtension.ModularShuttle.Runtime.Modules.Hull`.
- 2026-05-09: Moved Medical procedure runtime files from `Source/Runtime/Medical/` to `Source/Runtime/Modules/Medical/` and updated their namespace to `CeleTech.ShuttleExtension.ModularShuttle.Runtime.Modules.Medical`.
- 2026-05-09: Updated all C# imports and old-style csproj compile includes to the new Runtime/Modules paths.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Hull and Medical procedure runtime are module-driven runtime subsystems and now live beside Weapon, Shield, and AutoWorkTable runtime systems under `Runtime/Modules`.
- 2026-05-09: This was a mechanical directory/namespace/include cleanup only; Hull damage/repair, Medical procedure, launch blocker, and UI behavior were intentionally left unchanged.

Outcome:
- Runtime subsystem layout is now consistent under `Runtime/Modules` for Hull, Medical, Weapon, Shield, and AutoWorkTable.

## Follow-up - M3D Tend Procedure Recovery Correction

Progress:
- 2026-05-09: Corrected the tend completion failure path when the patient is missing. If the doctor cannot exit the Medical Bay procedure holder, the procedure now enters `RecoveryRequired` instead of being marked `Failed`.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: A missing patient can be a normal failure, but a held doctor that cannot be returned is recovery state and must keep the launch blocker/recovery semantics explicit.

Outcome:
- Medical Bay procedure state now distinguishes missing-patient failure from doctor-exit recovery correctly.

## Follow-up - M3D.1 Active Procedure UI Read Model

Progress:
- 2026-05-09: Extended the core Medical Bay read model with active procedure fields sourced from `ShuttleRuntimeState.MedicalProcedures`, the active doctor procedure holder, and held medical-bay patients.
- 2026-05-09: Extended the V2 Medical page model so active procedures mark the matching patient as "treatment in progress", add a detail row with doctor/progress, and expose procedure status/progress to the status panel.
- 2026-05-09: Disabled duplicate treatment actions while an active procedure exists and disabled active-patient eject; bulk patient eject is also blocked while a procedure is active.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Procedure UI reads only through `ShuttleMedicalBayReadModel` and `ShuttleMedicalPageReadModel`; no V2 UI code mutates procedure runtime, patient holders, hediffs, or treatment reservations.
- 2026-05-09: A held doctor without an active procedure record is displayed as recovery-required, matching the launch-blocker fail-safe semantics.

Outcome:
- The Medical page now surfaces active tend procedure status, doctor, patient, and progress, and prevents starting duplicate treatment while the procedure runtime owns the Medical Bay.

## Follow-up - M3D.2 Multi-Cycle Tend Procedure

Progress:
- 2026-05-09: Added tend-cycle bookkeeping to `MedicalBayProcedureRecord`, including completed cycle count and last known remaining untended tendable hediff count.
- 2026-05-09: Changed tend procedure completion so reaching `workTicksTotal` completes one Tend cycle rather than always ending the procedure. After a successful Tend, the service recounts remaining tendable hediffs and either completes the procedure or re-enters the doctor into the procedure holder and resets work for the next cycle.
- 2026-05-09: Kept the safer M3D Tend path: each Tend cycle first returns the doctor to the map before calling `MedicalBayTreatmentService`, then only re-enters the holder if another cycle can continue.
- 2026-05-09: Added medicine-depleted and remaining-wound messages, plus active procedure tooltip cycle/remaining wound details.
- 2026-05-09: Tightened treatment reservation lifetime so a successfully started procedure owns the reservation until the procedure reaches Completed, Failed, Cancelled, or RecoveryRequired.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Available-medicine procedures do not silently fall back to no-medicine tending. If medicine runs out while wounds remain, the procedure fails cleanly, releases the treatment reservation, exits the doctor, and reports remaining wounds.
- 2026-05-09: No-medicine procedures may continue cycling until there are no remaining tendable hediffs or participant/shuttle state invalidates the procedure.

Outcome:
- One Medical Bay treatment procedure can now continue through multiple Tend cycles for the same patient without repeated player clicks, while preserving holder/runtime boundaries and the spawned-doctor TendUtility safety fallback.

## Follow-up - M3D.3 Medical Procedure Cancel/Recovery Command

Progress:
- 2026-05-09: Added `CancelMedicalBayProcedureCommand` and routed it through the Medical Bay command handler to the controller/service boundary.
- 2026-05-09: Added `ShuttleController.TryCancelMedicalBayProcedure`, using a specific procedure ID when available and the cancel-all/recovery path when the UI only has fail-safe active doctor state.
- 2026-05-09: Added Medical page cancel/recover action wiring through `ShuttleControlV2MedicalTreatmentActionRouter`; the V2 page now shows a Cancel or Recover button while an active procedure exists.
- 2026-05-09: Adjusted procedure cancellation so it can recover/cancel procedure state even when the medical bay is not powered, while still returning held doctors through the procedure holder.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Cancel/recover is a command-driven UI action. The page does not directly mutate procedure runtime, holders, hediffs, or treatment reservations.
- 2026-05-09: A failed doctor exit remains `RecoveryRequired`; successful cancellation marks active records cancelled and releases treatment reservations.

Outcome:
- Medical Bay active procedures can now be cancelled or recovered from the V2 Medical page through the command/service boundary.

## Follow-up - M3E Virtual Medical Bay Surgery

Progress:
- 2026-05-09: Added `VirtualMedicalBaySurgeryService` to execute supported `Recipe_Surgery` procedures through the shuttle procedure runtime rather than vanilla bills or vanilla surgery jobs.
- 2026-05-09: Added `ScheduleMedicalBaySurgeryCommand` and routed it through `ShuttleMedicalBayCommandHandler` and `ShuttleController.TryStartMedicalBaySurgeryProcedureFromPawn`.
- 2026-05-09: Extended the Medical Bay read models with surgery option candidates per held human patient, including recipe/body-part IDs, work ticks, material summary, and disabled reasons.
- 2026-05-09: Wired the V2 Medical page surgery button to a two-step surgery menu: select operation, then select surgeon, then issue the surgery command.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after API/signature cleanup.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: M3E does not create `Bill_Medical`, does not run vanilla surgery jobs, and does not spawn held patients. Surgery results are applied only when the procedure runtime completes.
- 2026-05-09: Surgery completion returns the doctor to the map before invoking `RecipeWorker.ApplyOnPawn`, preserving the safer spawned-doctor execution path used by the Tend procedure.
- 2026-05-09: First-version surgery only consumes loaded cargo medicine and rejects surgery recipes requiring non-medicine extra ingredients; staged/cargo ingredient expansion is deferred.

Outcome:
- Medical Bay surgery now has a command-driven scheduling path and runtime scaffold. Supported medicine-only surgery can be selected from the Medical page, assigned to a spawned doctor, progressed as an active medical procedure, and completed through the virtual surgery service.

## Follow-up - M3E.1 Surgery Auto-Discharge Lock and Selector Dialog

Progress:
- 2026-05-09: Added an active-procedure patient lock so Medical Bay auto-discharge skips patients currently owned by a Tend, Surgery, or RecoveryRequired procedure.
- 2026-05-09: Kept the existing treatment-reservation skip in the auto-discharge path so reserved patients cannot be ejected before the procedure has started.
- 2026-05-09: Replaced the surgery operation `FloatMenu` with `Dialog_ShuttleMedicalSurgerySelector`, a scrollable V2 dialog that renders each surgery option as a card and still delegates scheduling to the treatment action router/command path.

Verification:
- 2026-05-09: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-09: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-09: Auto-discharge should only skip patients with active procedure/reservation ownership; the general recovered-patient auto-discharge system remains enabled for unrelated recovered patients.
- 2026-05-09: Surgery option selection is UI-only. The dialog does not mutate patient holders, hediffs, or procedure runtime and only calls back into the existing action router to continue through the command boundary.

Outcome:
- Active surgery/tend procedure patients are now protected from Medical Bay auto-discharge, and surgery operation selection uses a scrollable card dialog instead of an overflowing `FloatMenu`.

## Follow-up - M3E.2 Loaded Cargo Surgery Ingredients

Progress:
- 2026-05-10: Added a surgery ingredient requirement model and loaded-cargo ingredient utility so surgery recipes can require and consume ordinary cargo ingredients such as bionic limbs in addition to medicine.
- 2026-05-10: Updated `VirtualMedicalBaySurgeryService` to parse `RecipeDef.ingredients`, count matching loaded cargo stacks, report concrete required/missing material summaries, and stage ingredients into the `RecipeWorker.ApplyOnPawn` ingredient list without using vanilla bills/jobs.
- 2026-05-10: Extended Medical Bay surgery read models and the scrollable surgery selector dialog to surface required and missing material summaries instead of the previous blanket "extra ingredients unsupported" message.

Verification:
- 2026-05-10: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-10: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-10: Surgery ingredients are taken only from loaded shuttle cargo/transporters. The implementation does not scan or consume map stockpiles, doctor inventory, or spawned patient items.
- 2026-05-10: The virtual surgery service still avoids `Bill_Medical` and vanilla surgery jobs. It returns the doctor to the map before applying the surgery, stages loaded cargo ingredients, calls `ApplyOnPawn`, and then consumes staged ingredients with the recipe worker. If `ApplyOnPawn` throws before consumption, staged ingredients are returned to cargo/doctor/drop fallback.

Outcome:
- Medical Bay surgery can now schedule and complete recipes that require loaded cargo ingredients, such as a bionic limb plus medicine, while reporting concrete missing material summaries in the UI.

## Follow-up - M3E.3 Surgery Selector Completeness Check

Progress:
- 2026-05-10: Rechecked the V2 surgery action route and confirmed `OpenSurgeryMenu` opens `Dialog_ShuttleMedicalSurgerySelector`; only the later surgeon-selection menu still uses `FloatMenu`.
- 2026-05-10: Removed the `MaxSurgeryOptionReadModels = 32` cap from Medical Bay surgery option read-model generation. All supported recipe/body-part combinations are now passed to the scrollable surgery selector dialog.
- 2026-05-10: Reconfirmed Medical Bay auto-discharge skips both treatment-reserved patients and patients locked by an active Medical Bay procedure via `HasActiveMedicalProcedureForPatient`.

Verification:
- 2026-05-10: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-10: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-10: Surgery operation selection is the only menu being replaced by a scrollable dialog. Surgeon selection remains a smaller `FloatMenu` because it lists pawns rather than the potentially large recipe/body-part matrix.
- 2026-05-10: Auto-discharge remains enabled for unrelated recovered patients; only active procedure patients and treatment-reserved patients are skipped.

Outcome:
- The surgery selector can now display more than 32 operation/body-part entries, and active procedure patients remain protected from automatic discharge until the procedure completes, fails, or is cancelled.

## Follow-up - M3E.4 Implicit Surgery Medicine Requirement

Progress:
- 2026-05-10: Tightened `VirtualMedicalBaySurgeryService` medicine detection so only ingredient requirements made entirely of medicine defs count as an explicit medicine requirement.
- 2026-05-10: Added the implicit medical-bay surgery medicine requirement before ordinary recipe ingredients, so recipes such as bionic limb installation require and display medicine x1 plus the implant/material ingredient unless the recipe already declares its own medicine requirement.

Verification:
- 2026-05-10: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-10: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

Decision Log:
- 2026-05-10: Implicit surgery medicine still comes only from loaded shuttle cargo and is staged through the same loaded-cargo ingredient path as recipe ingredients. The service does not consume map stockpiles, create vanilla bills, run vanilla surgery jobs, or spawn held patients.

Outcome:
- Virtual Medical Bay surgery now reports and consumes both recipe ingredients and the required medicine x1 when the recipe does not explicitly declare medicine, without double-charging recipes that already do.
