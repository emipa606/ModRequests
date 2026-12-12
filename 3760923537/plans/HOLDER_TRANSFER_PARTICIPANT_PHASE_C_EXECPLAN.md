# Holder Transfer Participant Phase C ExecPlan

## Scope

Enable Medical Bay patients and MechCharger occupants to travel in the same
holder launch transfer transaction.

## Non-Goals

- Do not enable Medical Bay plus Habitat concurrency.
- Do not enable Habitat plus Medical Bay plus MechCharger concurrency.
- Do not weaken Habitat mixed transfer behavior.
- Do not rewrite Medical Bay, Habitat, or MechCharger holder internals.
- Do not add Harmony.

## Plan

1. Keep participant order unchanged: Medical Bay before MechCharger.
2. Add a MechCharger gate that allows Medical Bay patients only when Habitat
   occupants are absent.
3. Add a transaction-only MechCharger export path that accepts an active
   manifest only when every entry is a MedicalBay patient entry from the current
   transaction.
4. Keep the Phase B Habitat + MechCharger path unchanged.
5. Keep Medical Bay's Habitat blocker unchanged.
6. Build and XML-parse check.

## Progress

- 2026-05-05: Started Phase C implementation.
- 2026-05-05: Added a MechCharger Medical-concurrency gate and a
  transaction-only export path that accepts MedicalBay patient manifest entries
  created earlier in the same participant transaction.
- 2026-05-05: Updated MechCharger participant export to prefer MedicalBay-only
  active manifests, then Habitat-only active manifests, and otherwise fall back
  to the normal fail-closed export path.
- 2026-05-05: Updated launch validation and readiness issue generation to use
  the Medical-concurrent gate when MedicalBay patients are present.
- 2026-05-05: Fixed a VisitSite arrival regression where vanilla shuttle
  arrival could choose a point that was in-bounds but too close to the map edge
  for the 7x9 modular shuttle footprint, causing `CT_ModularShuttleIncoming`
  to fail spawning after an in-flight save/load.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- XML parse check across `About`, `Defs`, `Languages`, and `Patches` passed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed again after the VisitSite safe-arrival patch with 0 warnings and 0
  errors.

## Decision Log

- Phase C relaxes only the MechCharger-vs-MedicalBay blocker. Medical Bay
  remains the blocker for Habitat concurrency.
- The MedicalBay active-manifest helper accepts only
  `MedicalBayPatientHolderKind` entries and rejects failed, rolled back,
  restored, ejected, quarantined, Habitat, DevTest, MechCharger, unknown, or
  mixed entries.
- Modular shuttle VisitSite arrivals now wrap the vanilla arrival action with a
  safe landing action that validates the shuttle footprint before calling the
  vanilla `DropShuttle` handoff. Existing in-flight saves are migrated on load.

## Outcome

- Phase C implementation is build-clean and ready for manual MedicalBay +
  MechCharger launch transfer tests, including VisitSite arrival after saving
  during the launch/flight stage.
