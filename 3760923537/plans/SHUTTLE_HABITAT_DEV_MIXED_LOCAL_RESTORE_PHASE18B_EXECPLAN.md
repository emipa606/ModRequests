# Shuttle Habitat Dev Mixed Local Restore Phase 18B ExecPlan

## Goal

Split Dev Habitat mixed local staging restore into a focused service while
preserving gameplay behavior, DevMode gating, failure text, source count checks,
local staging rollback behavior, manifest removal timing, and save data.

## Scope

This plan does:

- Add `HabitatDevMixedLocalRestoreService`.
- Move `TryRestoreDevMixedFromLocalStaging` into that service.
- Keep the existing `CompShuttleHabitatOccupancy` internal method signature as a
  thin wrapper.
- Reuse the existing plan builder, validation, transaction runner, committer, and
  rollback service through owner methods.

This plan does not:

- Move production mixed restore.
- Move production living or joy restore.
- Move dev living or joy local staging restore.
- Move plan builder, dining allocator, transaction runner, committer, rollback
  service, or export rollback main flows.
- Move Scribe fields, XML, defs, translation keys, or save keys.
- Touch holder-transfer handlers, controller, UI, weapon, or shield code.

## Progress

- 2026-05-20: Started scan of dev mixed local restore and existing Habitat
  restore seams.
- 2026-05-20: Added `HabitatDevMixedLocalRestoreService` and moved
  `TryRestoreDevMixedFromLocalStaging` into it.
- 2026-05-20: Kept `TryRestoreDevMixedFromLocalStaging` on
  `CompShuttleHabitatOccupancy` as a thin wrapper with the same signature.
- 2026-05-20: Added the new service file to the explicit project compile
  includes.
- 2026-05-20: Confirmed production living/mixed/joy restore, dev living/joy
  local restore, and export rollback main flows remain in their existing files.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Confirmed `TryRestoreDevMixedFromLocalStaging` is implemented in
  `HabitatDevMixedLocalRestoreService`; the owner file keeps only the wrapper.
- Confirmed the dev mixed service still calls the existing mixed plan builder,
  local staging validator, transaction runner wrapper, rollback wrapper, and
  committer wrapper with the legacy arguments.

## Smoke Checklist

- Dev mixed local restore remains DevMode-only.
- Manifest null failure unchanged.
- Source null failure unchanged.
- Living entry detection unchanged.
- Joy entry detection unchanged.
- Missing living or joy entry failure unchanged.
- Mixed plan build args unchanged.
- `TryBuildHabitatMixedRestorePlan` arguments unchanged.
- Empty mixed plan failure unchanged.
- Local staging validation unchanged.
- `TryValidateHabitatMixedLocalStagingRestorePlan` call unchanged.
- Apply call uses `null` / `IntVec3.Invalid` / `allowFoodSplits=false`.
- `TryApplyHabitatMixedRestorePlan` arguments unchanged.
- `allowFoodSplits=false` behavior unchanged.
- `source.Count != 0` failure unchanged.
- `source.Count` failure unchanged.
- Rollback call uses transaction / `null` / `IntVec3.Invalid`.
- Rollback call uses `null` map and `IntVec3.Invalid` fallback unchanged.
- Commit timing unchanged.
- `manifest.RemoveHabitatLivingEntries` timing unchanged.
- `manifest.RemoveHabitatJoyEntries` timing unchanged.
- failureReason text unchanged.
- Production mixed restore unchanged.
- Production living restore unchanged.
- Production joy restore unchanged.
- Dev living local restore unchanged.
- Dev joy local restore unchanged.

## Decision Log

- Keep owner entry point signature as a wrapper so public/internal occupancy API
  and holder transfer callers do not change.
- Only migrate `TryRestoreDevMixedFromLocalStaging`; all underlying helper
  implementations remain in their existing focused services.
- No access-level changes were needed; durable state and `ThingOwner` fields stay
  on `CompShuttleHabitatOccupancy`.

## Outcome

- Dev Habitat mixed local staging restore now lives behind
  `HabitatDevMixedLocalRestoreService`, with the original occupancy method
  preserved as a thin wrapper. DevMode gating, source count checks,
  `allowFoodSplits=false`, rollback arguments, manifest removal timing, and
  failure text were preserved.
