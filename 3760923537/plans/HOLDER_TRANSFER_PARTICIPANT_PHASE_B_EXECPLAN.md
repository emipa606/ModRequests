# Holder Transfer Participant Phase B ExecPlan

## Scope

Enable the already-supported participant transaction to carry Habitat occupants
and MechCharger occupants in the same launch transaction.

## Non-Goals

- Do not enable Medical Bay plus Habitat concurrency.
- Do not enable Medical Bay plus MechCharger concurrency.
- Do not enable Habitat plus Medical Bay plus MechCharger concurrency.
- Do not rewrite Habitat or MechCharger holder internals.
- Do not change Medical Bay behavior.
- Do not add Harmony.

## Plan

1. Keep participant order as Habitat before MechCharger.
2. Add a narrow MechCharger gate/export path that allows Habitat manifest
   entries created by the current transaction.
3. Keep stale or unrelated active manifests blocked.
4. Keep Medical Bay blockers intact.
5. Verify incoming restore already resolves both holder kinds before impact.
6. Build and XML-parse check.

## Progress

- 2026-05-05: Started Phase B implementation.
- 2026-05-05: Added a MechCharger Habitat-concurrency gate and a
  transaction-only export path that accepts Habitat manifest entries created
  earlier in the same participant transaction.
- 2026-05-05: Updated launch readiness validation to use the same Phase B
  MechCharger gate so Habitat + MechCharger no longer creates a false launch
  blocker.
- 2026-05-05: Removed the MechCharger participant's cached
  `allowHabitatTransactionExport` flag. Export now checks the active manifest
  directly and only uses the Habitat transaction path when all active entries
  are Habitat holder entries.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- XML parse check across `About`, `Defs`, `Languages`, and `Patches` passed.
- Final robustness build passed with 0 warnings and 0 errors.
- Final XML parse check passed.

## Decision Log

- Phase B only relaxes the MechCharger-vs-Habitat blocker. Medical Bay remains
  the boundary for future phases.
- The normal MechCharger `CanUse`/export path remains fail-closed for active
  manifests and Habitat occupants. Only the participant transaction can invoke
  the Habitat-concurrent export path.
- DevTest + Habitat + MechCharger remains blocked in Phase B. A DevTest or any
  non-Habitat manifest entry is not accepted by the MechCharger Habitat
  transaction path.

## Outcome

- Phase B implementation is build-clean and ready for manual Habitat +
  MechCharger launch transfer tests.
