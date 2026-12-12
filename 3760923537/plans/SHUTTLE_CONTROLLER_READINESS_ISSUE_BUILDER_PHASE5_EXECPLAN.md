# Shuttle Controller Readiness Issue Builder Phase 5 ExecPlan

## Goal

Reduce `ShuttleController.ReadModels.cs` launch/readiness issue complexity by
moving readiness issue orchestration and append helpers into a focused
controller helper while preserving gameplay behavior, issue output, command/read
model APIs, save data, XML, and defs.

## Scope

This plan does:

- Add `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`.
- Move assembly readiness issue orchestration and readiness append helpers from
  `ShuttleController.ReadModels.cs`.
- Keep `ShuttleController.BuildAssemblyReadinessIssues()` as the stable internal
  facade entry point.
- Preserve issue codes, translation keys, messages, severity, scope,
  referenceID, append order, duplicate suppression, exception handling, and
  developer diagnostic timing.
- Update the old-style project file compile list for the new helper source
  file.

This plan does not:

- Change XML, def names, translation keys, save keys, or Scribe keys.
- Change command, cargo/cache, launch execution, or UI page behavior.
- Refactor Habitat LaunchTransfer Restore, `ShuttleHolderLaunchTransferService`,
  WeaponRuntime, ShieldVisual, external module read models, or UI pages.
- Rewrite holder transfer concurrency decisions or launch validator behavior.

## Progress

- 2026-05-19: Started Phase 5 ShuttleController readiness issue builder split.
- 2026-05-19: Added `ShuttleControllerReadinessIssueBuilder`, moved readiness
  orchestration and append helpers out of `ShuttleController.ReadModels.cs`,
  and kept `BuildAssemblyReadinessIssues()` as a thin controller wrapper.
- 2026-05-19: Added the new helper to the explicit
  `Source/CMC_Shuttle_Extension.csproj` compile list.
- 2026-05-19: Added a behavior-boundary comment to
  `ShuttleControllerReadinessIssueBuilder` and documented the Phase 5 smoke
  test checklist.

## Smoke Test Checklist

- Profile build issues enter readiness issues first.
- Holder transfer active/recovery manifest adds the
  `HolderTransferManifestActive` issue.
- Active medical procedure adds the `ActiveMedicalProcedure` issue.
- Refrigerated cargo launch blocker adds the
  `RefrigeratedCargoLaunchTransferUnavailable` issue.
- Habitat occupancy does not block launch when the transfer path is available.
- Habitat occupancy adds the correct habitat issue code when transfer is
  unavailable.
- Medical bay occupancy uses the habitat/mech concurrency branch.
- Mech charger occupancy uses the habitat/medical concurrency branch.
- Prison cell occupancy adds the `PrisonCellOccupied` issue when transfer is
  unavailable.
- Cargo snapshot exception adds cargo backend unavailable and records a dev
  diagnostic.
- Missing transporter backend adds cargo backend unavailable.
- Cockpit shuttle without a loaded colonist adds `cockpit-colonist-required`.
- Queued cargo or pending load queue adds cargo loading incomplete.
- Positive cargo mass with zero capacity adds positive cargo capacity required.
- Cargo over capacity adds cargo exceeds capacity.
- Roofed launch transporter position adds the under-roof issue.
- Launch cooldown adds the cooldown issue.
- Hard range cap at or below zero adds range unavailable.
- Insufficient stored energy adds stored energy insufficient.
- Environment blocker adds launch environment blocked.
- Runtime preflight failure adds runtime preflight.
- Runtime preflight exception adds runtime preflight and records a dev
  diagnostic.
- Duplicate issue code suppression still prevents duplicate additions.

## Verification

- 2026-05-19: Confirmed migrated readiness helpers only remain in
  `ShuttleControllerReadinessIssueBuilder.cs`; `ReadModels.cs` now exposes only
  the stable wrapper.
- 2026-05-19: Ran
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  successfully with 0 warnings and 0 errors.
- 2026-05-19: Re-ran the same Release build after the Phase 5 comment and
  smoke checklist update; build succeeded with 0 warnings and 0 errors.

## Decision Log

- Prefer a nested static helper with an owner parameter so readiness code can
  read existing private controller seams without widening state fields.
- Keep developer diagnostics storage and formatting helpers in
  `ShuttleController.ReadModels.cs`; the readiness builder calls the existing
  owner helper for readiness exception diagnostics.
- Keep `FormatMass` in `ShuttleController.ReadModels.cs` because it is tied to
  external runtime mass diagnostics, not readiness issue construction.

## Outcome

- Phase 5 readiness issue construction now lives in
  `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`. Controller read-model
  public/internal shape is unchanged, issue append order and issue fields were
  preserved, and Release build passes.
