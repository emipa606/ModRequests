# Medical Page Doctor Occupant ExecPlan

## 1. Purpose / Big Picture

Show the active medical-bay doctor in the Shuttle Control V2 Medical page left-side list without treating that doctor as a patient. The doctor card is a read-only occupant display that shows role/status and treatment target while preserving patient-only selection, hediff detail, eject, and treatment actions.

## 2. Scope

- Add a small Medical page occupant card model alongside the existing patient model.
- Populate occupants from the existing medical read model, including a doctor occupant when an active procedure has a doctor.
- Draw occupant cards in the left list, falling back to patients when occupants are absent.
- Ensure doctor cards are not passed to patient actions or patient detail logic.
- Add localization keys for doctor occupant status text.

## 3. Non-Goals

- Do not change dirty flags, ViewRevision, read-model cache invalidation, controller, command routing, runtime procedure ownership, save/load, or medical bay mutation behavior.
- Do not let UI drawers query medical bay comps/controllers directly.
- Do not create a broad manager.

## 4. Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- User request for Medical page doctor-occupant display only.

## 5. Architecture Constraints

- Core read model can expose display-only active doctor data already known while formatting active procedure state.
- V2 UI builds its own page model from read models and keeps writes through existing action routers.
- Doctor occupant cards are not patients and must not be used for patient eject/treatment/hediff paths.

## 6. Touched Files

- `Source/Presentation/ShuttleMedicalBayReadModel.cs`: display-only active doctor thing reference.
- `Source/Core/MedicalBay/MedicalBayTreatmentStatusFormatter.cs`: fill active doctor display reference from existing procedure occupancy lookup.
- `Source/UI/V2/ShuttleMedicalPageReadModel.cs`: occupant model and occupant list.
- `Source/UI/V2/ShuttleMedicalPageReadModelBuilder.cs`: build occupant list after patients and active procedure state.
- `Source/UI/V2/MedicalPage/ShuttleMedicalPatientListDrawer.cs`: draw occupant cards while keeping patient selection patient-only.
- `Source/UI/V2/ShuttleControlMedicalPage.cs`: selected patient remains patient-only.
- `Languages/.../CeleTech_Shuttle.xml`: localized doctor occupant text.

## 7. Migration / Save-Load Risk

No save/load risk. The change adds transient read-model/UI fields only and does not alter Scribe labels, persisted fields, Def names, runtime buckets, holder records, launch payloads, or migrations.

## 8. Implementation Plan / Milestones

1. Add active doctor display data to the medical bay read model and populate it from the existing active-procedure formatter.
2. Add a V2 occupant card model and build patient/doctor occupants from existing page state.
3. Update the patient list drawer to render Occupants first and only mutate selected patient state for selectable patient occupants.
4. Add localization keys for "Treating {0}" and unavailable doctor status text.
5. Build and diff-check.

## 9. Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Progress

- Created plan after confirming active procedure already carries doctor ID/label but not a doctor card model.
- Added display-only active doctor `Thing` to the core medical bay read model and filled it from the existing active-procedure formatter.
- Added V2 Medical `Occupants` and `ShuttleMedicalOccupantCardModel`, with patient occupants wrapping existing patient cards and doctor occupants separate from patient action/detail state.
- Updated the left patient list drawer to render Occupants first and draw active doctor cards with role, procedure status, treatment target, and available need bars.
- Added localized `CT_Shuttle_MedicalProcedure_TreatingPatient`.

## Verification

- `git diff --check` passed. Git reported only line-ending normalization warnings for edited files.
- First build caught RimWorld 1.6 lacking `NeedDefOf.Mood/Joy`; doctor need labels were changed to use each actual need's localized def label.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Decision Log

- Use an Occupants list in the V2 page model so doctor display stays separate from patient action/detail logic.
- Doctor cards deliberately do not update `SelectedMedicalPatientThingID`, so the existing selected patient remains the only input to patient detail, eject, and treatment actions.

## Outcome

- Active procedure doctors now appear in the Medical page left list as doctor occupants. Patient cards keep their original behavior; doctor cards are read-only display cards and disappear when the active procedure/read model no longer reports an active doctor.
