# Holder Transfer Participant Phase E ExecPlan

## Scope

Enable full concurrent holder launch transfer for Habitat occupants, Medical Bay
patients, and MechCharger charging mechs in the existing participant transaction.

## Non-Goals

- Do not add Harmony.
- Do not rewrite Habitat, MedicalBay, or MechCharger holder internals.
- Do not split Habitat mixed transfer into separate participants.
- Do not change participant export order.
- Do not broadly allow active manifests or stale/external manifests.

## Plan

1. Add explicit full-concurrency gates for MedicalBay and MechCharger.
2. Keep old, Phase B, Phase C, and Phase D gates behavior-preserving.
3. Add a narrow active manifest helper that accepts only valid active Habitat
   and MedicalBay entries for the MechCharger third-participant export.
4. Route participant validation/export through the full gates only when all
   three holder types are present.
5. Update launch validation, readiness issue suppression, and world targeting
   gate selection to match participant behavior.
6. Build and XML-parse check if XML changed.

## Progress

- 2026-05-05: Started Phase E implementation.
- 2026-05-05: Added full-concurrency MedicalBay and MechCharger gates,
  MechCharger third-participant export, and a narrow active Habitat+MedicalBay
  manifest helper.
- 2026-05-05: Routed participant validation/export, launch validation,
  readiness issues, and world targeting through the full gates when all three
  holder transfer types are present.

## Verification

- 2026-05-05: XML parse check passed with `System.Xml.XmlDocument.Load(...)`
  across About, Defs, Languages, and Patches.
- 2026-05-05: `dotnet build Source\CMC_Shuttle_Extension.csproj
  -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and
  0 errors.

## Decision Log

- Phase E allows all three holder transfer participants only through explicit
  full-concurrency gates; old and pairwise gates remain narrow.
- MechCharger may export third only when the active manifest contains valid
  active Habitat and MedicalBay entries, and rejects DevTest, MechCharger,
  unknown, terminal, or stale entries.
- Incoming restore order remains unchanged: MedicalBay, MechCharger, DevTest,
  then Habitat before `base.Impact()`.

## Outcome

- Phase E implementation is ready for manual tests.
