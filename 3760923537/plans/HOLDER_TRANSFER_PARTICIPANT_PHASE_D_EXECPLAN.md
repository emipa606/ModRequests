# Holder Transfer Participant Phase D ExecPlan

## Scope

Enable Medical Bay patients and Habitat occupants to travel in the same holder
launch transfer transaction.

## Non-Goals

- Do not enable Habitat plus Medical Bay plus MechCharger concurrency.
- Do not change MechCharger behavior beyond keeping all-three blocked.
- Do not split Habitat mixed transfer into separate participants.
- Do not rewrite Medical Bay or Habitat holder internals.
- Do not add Harmony.

## Plan

1. Keep participant order unchanged: Habitat before Medical Bay.
2. Add a MedicalBay gate that allows Habitat occupants only when MechCharger
   occupants are absent.
3. Add a transaction-only MedicalBay export path that accepts an active
   manifest only when every entry is a valid active Habitat entry created
   earlier in the current participant transaction.
4. Keep normal MedicalBay gate fail-closed for non-transaction paths.
5. Update launch validation, readiness issues, and world targeting menu gates
   to use the Phase D gate only for Habitat + MedicalBay.
6. Build and XML-parse check.

## Progress

- 2026-05-05: Started Phase D implementation.
- 2026-05-05: Added MedicalBay + Habitat concurrency gate, transaction-only
  MedicalBay export path, launch validator/readiness/world-target gate updates,
  and translated failure messages.
- 2026-05-05: Added explicit `NeedsAnyHabitatLaunchTransfer` helper and routed
  Phase D MedicalBay gate selection through it for participant validation,
  launch validation, readiness issue suppression, and world targeting.

## Verification

- 2026-05-05: XML parse check passed with `System.Xml.XmlDocument.Load(...)`
  across About, Defs, Languages, and Patches.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj
  -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and
  0 errors.
- 2026-05-05: Re-ran the Release build after the targeted Phase D helper fix;
  passed with 0 warnings and 0 errors.

## Decision Log

- Phase D relaxes only the MedicalBay-vs-Habitat gate. The normal MedicalBay
  gate remains fail-closed for non-transaction callers.
- MedicalBay may export after Habitat only when the active holder manifest
  contains valid active Habitat holder entries and nothing else.
- All-three Habitat + MedicalBay + MechCharger transfer remains blocked by the
  Phase D MedicalBay gate before export.
- Phase D gate selection uses an explicit any-Habitat helper so living, joy-only,
  and mixed Habitat transactions all take the same MedicalBay concurrency path.

## Outcome

- Phase D implementation is ready for manual tests.
