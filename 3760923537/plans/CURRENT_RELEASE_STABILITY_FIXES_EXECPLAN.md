# Current Release Stability Fixes

## Purpose / Big Picture

Stabilize current player-facing shuttle behavior before release with small, bounded fixes. The primary goal is to close refrigerated cargo launch rollback gaps after cold cargo export, while also hiding unfinished medical panel actions and hardening profile tuning against non-finite Def values.

## Scope

- Ensure refrigerated cargo launch exports are rolled back on every failed launch path after cold cargo export and before launch ownership is safely transferred.
- Hide unfinished medical treatment action buttons from the default player UI while keeping real treatment, surgery, admission, and eject actions available.
- Sanitize `ShuttleProfileTuning.FromDef` float values so `NaN` and infinities cannot enter launch/range/hull calculations.
- Check whether `CancelLaunchWarmupCommand` is player-visible and avoid exposing it if needed.
- Optionally reduce benign hull repair float-menu noise if it is low-risk.

## Non-Goals

- No third-party extension SDK/API work.
- No release package cleanup, `.gitignore`, `bin`, `obj`, or `.vs` work.
- No new dependencies.
- No holder transfer redesign, cargo backend redesign, save schema changes, or launch architecture refactor.
- No new medical treatment, mech repair, charge, animal treatment, or warmup-cancel feature implementation.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md`
- `plans/REFRIGERATED_CARGO_EXECPLAN.md`
- `plans/MEDICAL_BAY_MVP_EXECPLAN.md`

## Architecture Constraints

- Cargo truth remains behind the cargo backend/refrigerated cargo services.
- Holder transfer rollback owns non-cargo holder recovery; refrigerated cargo rollback stays in the refrigerated launch transfer service.
- UI must not write holders, runtime state, cargo internals, or transporter internals directly.
- `ShuttleProfile` remains derived and non-persisted.
- Runtime launch state changes are refunded through existing launch runtime rollback logic only.

## Touched Files

- `Source/Launch/ElectricShuttleLaunchService.cs`: close cold cargo rollback gaps on failed launch paths.
- `Source/UI/V2/MedicalPage/ShuttleMedicalTreatmentActionPanel.cs`: hide unfinished actions from player UI.
- `Source/Profile/ShuttleProfileTuning.cs`: add finite-safe profile tuning sanitation.
- `Source/Commands/ShuttleLaunchCommandHandler.cs`: document warmup cancel as future-only because no current player UI constructs it.
- `Source/Core/CompModularShuttleCore.cs`: suppress benign hull repair "not needed" float-menu noise.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build.
- `plans/CURRENT_RELEASE_STABILITY_FIXES_EXECPLAN.md`: execution record.

## Migration / Save-Load Risk

No save schema, Scribe labels, Def names, XML keys, holder record structure, runtime buckets, or world object payload data are intentionally changed. The launch rollback fix changes failure cleanup behavior only.

## Implementation Plan / Milestones

### Milestone 1

- Action: inspect launch, cold cargo transfer, holder transfer, medical action, profile tuning, warmup command, and hull repair entry points.
- Verification: confirm exact player-visible failure/UI paths before editing.

### Milestone 2

- Action: update launch failure paths to call one refrigerated cleanup helper after cold cargo export, with no repeated rollback attempts.
- Verification: build and manual test matrix focused on cold cargo plus holder export/rollback failures.

### Milestone 3

- Action: hide unfinished medical action buttons from default player UI, keeping true treatment/surgery/eject actions.
- Verification: build; manually inspect human, mechanoid, animal, and other patient action lists.

### Milestone 4

- Action: add finite-safe tuning helpers for float fields and preserve existing valid XML behavior.
- Verification: build; manually inspect fallback/clamp behavior for non-finite values.

### Milestone 5

- Action: check warmup cancel and hull repair menu entry visibility, applying only low-risk visibility fixes.
- Verification: build and in-game float-menu/UI checks if changed.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

- Launch with refrigerated cargo plus Medical Bay patient; force holder export failure and confirm cold transfer clears and launch checklist reopens.
- Launch with refrigerated cargo plus Habitat occupant; force rollback failure and confirm cold transfer does not remain active unless recovery deliberately retains unresolved cargo.
- Repeat equivalent launch failure checks with Mech Charger and Prison Cell occupants.
- Confirm successful launch with refrigerated cargo still restores on incoming impact.
- Confirm Medical page shows treatment, surgery, and eject actions where supported, but hides unfinished mech repair/charge and animal/other policy actions in default player UI.
- Confirm invalid non-finite tuning values fall back to built-in safe defaults and legal XML values behave unchanged.

## Progress

- [x] Created focused ExecPlan.
- [x] Inspected relevant code paths.
- [x] Implemented launch rollback fix.
- [x] Implemented medical UI exposure fix.
- [x] Implemented profile tuning finite sanitation.
- [x] Checked optional warmup and hull repair visibility.
- [x] Ran verification commands.

## Surprises & Discoveries

- `CancelLaunchWarmupCommand` has no player UI construction path; only the command type and handler fallback exist.
- Content validation currently fails on four pre-existing English keyed duplicates in launch translation files; this task did not change language files.

## Decision Log

- Keep the fix in existing services and UI surfaces rather than introducing new orchestration or backend abstractions.
- Cold cargo rollback is attempted in holder export uncleared-handoff failures and holder rollback failures, but ordinary cargo rollback remains blocked when holder handoffs are not clear.
- The refrigerated cleanup helper clears its local exported flag before attempting rollback so later failure handling cannot retry the same transfer.
- Medical mech/animal/other placeholder policy buttons are hidden instead of disabled; real human treatment, surgery, admission, and eject paths remain visible.
- Warmup cancel remains future-only because no current player UI constructs `CancelLaunchWarmupCommand`.
- Hull repair float-menu suppression only hides the benign "not needed" state; player-actionable blocked states still display a disabled reason.

## Outcome / Handoff

- Refrigerated cargo launch export rollback now runs on all inspected post-export pre-success failure return paths.
- Unfinished medical treatment policy and mech charge/repair actions are no longer shown in default player UI.
- Profile tuning float sanitation now falls back for `NaN` and infinities before existing non-negative/range clamps.
- Verification passed: `git diff --check` and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
- Verification attempted but failed on existing data: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` reports four English duplicate keyed translations unrelated to this change.
