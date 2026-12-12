# Arrival Recovery, Medical Priority, And Target Option Gate Fix

## Purpose / Big Picture

Three unrelated-looking gates currently share the same failure pattern: a broad negative
condition prevents a narrower valid action from running.

- The safe-arrival wrapper delegates `StillValid` to its inner action, so RimWorld can replace
  the wrapper before its recovery logic gets a chance to preserve the shuttle payload.
- A pawn selected for ordinary passenger boarding is rejected by Medical Bay admission even
  though a patient held by the Medical Bay is already considered aboard for launch.
- A disabled world-target option increases the option count and prevents later compatible
  arrival options from being offered.

The intended outcome is to preserve recovery ownership, let actual medical admission take
priority over an ordinary boarding queue without losing the passenger's durable boarding
intent, and distinguish visible-but-disabled target explanations from actionable options.

## Scope

- Keep the safe-arrival wrapper installed whenever its own destination remains valid.
- Re-check the inner arrival action inside the wrapper and use the existing recovery service
  when the inner action became invalid or throws.
- Remove the ordinary boarding restriction from Medical Bay validation only.
- At actual Medical Bay admission, cancel the patient's pending vanilla boarding queue entry
  and retain an idempotent durable boarding intent.
- Treat only enabled world-target options as blockers for subsequent compatibility, Medical
  Bay, and habitat fallback options.
- Build the Release DLL and run repository content and diff validation.

## Non-Goals

- Do not change same-tile world-object precedence or selection/final-launch target identity.
- Do not weaken habitat, mech-charger, prison, or other facility boarding restrictions.
- Do not redesign holder transfer, launch export, rollback, restore, quarantine, or recovery.
- Do not change arrival destinations, cargo capacity rules, patient eligibility, or treatment
  policy.
- Do not remove disabled target options; they remain useful explanations to the player.
- Do not add a broad gate framework, superclass, or all-purpose service.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`

## Architecture Constraints

- The safe-arrival decorator must remain the owner of fallback recovery after an arrival action
  is selected; it must reuse `ModularShuttleArrivalRecoveryService`.
- Medical validators remain read-only. Queue cancellation occurs only after validation passes
  and an actual admission has begun.
- Medical admission may coordinate through `ShuttleController`, the internal passenger
  boarding backend, and the existing durable passenger-intent state; it must not mutate
  transporter internals directly.
- The targeted queue adapter removes only the selected pawn and must leave unrelated pawn and
  cargo transferables unchanged.
- If holder admission fails after queue cancellation, the durable passenger intent must allow
  normal reconciliation to requeue the pawn after the pawn is available on the map.
- No runtime truth is added to `ShuttleProfile`, and no UI writes state directly.

## Touched Files

- `Source/World/ModularShuttleSafeArrivalAction.cs`: preserve the wrapper and validate the
  inner action at execution time before invoking it.
- `Source/Medical/MedicalBayAdmissionValidator.cs`: remove the ordinary passenger boarding
  restriction from read-only medical eligibility.
- `Source/Comps/MedicalBay/MedicalBayOccupancyAdmissionService.cs`: coordinate boarding intent
  takeover immediately before actual patient holder admission.
- `Source/Cargo/IShuttlePassengerBoardingBackend.cs`: add the narrow internal cancellation
  operation.
- `Source/Cargo/VanillaPassengerBoardingQueueAdapter.cs`: delegate targeted passenger
  cancellation.
- `Source/Cargo/VanillaTransporterCargoBackend.cs`: implement the internal boarding seam.
- `Source/Cargo/VanillaTransporterAdapter.cs`: remove one selected pawn from pending vanilla
  load queues and release its loading job/lord state.
- `Source/Cargo/ShuttlePassengerBoardingIntentState.cs`: idempotently add one durable passenger
  intent without replacing the existing set.
- `Source/Core/ShuttleController.Cargo.cs`: coordinate medical admission with the passenger
  queue and durable intent.
- `Source/Launch/ShuttleWorldTargetingService.cs`: gate fallbacks on newly added enabled
  options rather than raw list count.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `plans/ARRIVAL_RECOVERY_MEDICAL_PRIORITY_TARGET_OPTION_GATE_FIX_EXECPLAN.md`: execution
  record, verification, decisions, and handoff.

## Migration / Save-Load Risk

No Scribe labels, persistent fields, Def names, XML keys, holder record shapes, or runtime
bucket types are added or renamed. The medical fix reuses the existing persisted
`ShuttlePassengerBoardingIntentState`.

An in-flight save using the safe-arrival wrapper remains compatible because the existing
`innerAction` Scribe label is unchanged. A save made after a medical patient takes over an
ordinary boarding selection persists the same durable passenger-intent record already used by
the current natural-completion transfer system.

## Implementation Plan / Milestones

### Milestone 1: Preserve safe-arrival recovery

- Make wrapper validity depend on the wrapper's own destination validity.
- In `Arrived`, safely check the inner action's current validity.
- Invoke the inner action only when valid; otherwise continue through existing unresolved
  payload recovery.
- Verification: focused diff and Release build.

### Milestone 2: Medical priority over ordinary boarding

- Remove the generic passenger-facility gate from both medical validation paths.
- Add a narrow targeted passenger cancellation operation behind the internal cargo backend.
- Add an idempotent one-pawn operation to the existing durable intent state.
- Coordinate cancellation and durable intent from `ShuttleController`.
- Call the coordinator only from actual spawned and carried admission paths after validation.
- Verification: focused diff, build, and manual matrix.

### Milestone 3: Enabled-option target gating

- Add a small helper that detects whether a stage added at least one enabled option.
- Continue compatibility, Medical Bay, or habitat fallback evaluation when a prior stage added
  only disabled options.
- Preserve the existing order and retain disabled explanatory options.
- Verification: focused diff and build.

### Milestone 4: Validation and handoff

- Run whitespace, Release build, and content validation.
- Review the complete source diff against architecture and holder-transfer constraints.
- Record automated results and remaining in-game tests.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Release packaging is not required for this focused internal fix; no package or upload was
requested.

## Verification

- `git diff --check`: passed. Git reported only the repository's normal LF-to-CRLF
  working-copy warnings; no whitespace errors were found.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors. The build updated
  `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed with
  0 failures. XML parsing, Def identities, texture references, localization keys, required
  runtime assets, and Windows/macOS shader bundle metadata all passed.
- Release package creation and release-zip validation were not run because this is a focused
  internal fix and no package or upload was requested.
- RimWorld in-game testing remains pending.

## Manual Test Matrix

- Invalidate a selected inner arrival action after launch; confirm safe-arrival recovery still
  preserves the shuttle, pawns, and cargo instead of allowing vanilla to replace the wrapper.
- Repeat the invalid-inner-action test after saving and loading in flight.
- Confirm a still-valid normal site/map arrival and a Milira compatibility arrival continue to
  invoke their selected inner action.
- Select a pawn in the ordinary boarding plan, then self-admit that pawn to the Medical Bay;
  confirm the pending vanilla queue entry disappears, the patient is held by the bay, and
  launch does not report that pawn as unboarded.
- Select a downed pawn for boarding, then have another pawn carry and admit the patient; confirm
  the same queue/holder/launch behavior.
- Force Medical Bay holder admission to fail after queue takeover if possible; confirm the pawn
  is not forgotten and is requeued when available on the map.
- Confirm a boarding-selected pawn is still blocked from habitat, mech-charger, and prison
  admission.
- Target a world object that supplies only a disabled vanilla option and has a valid compatible
  fallback; confirm both the disabled explanation and enabled fallback are visible.
- Confirm an enabled original world-object option still suppresses compatibility fallbacks.

These scenarios require RimWorld and are not automated by the repository validation scripts.

## Progress

- [x] Root causes and affected boundaries reviewed.
- [x] Milestone 1: safe-arrival recovery preservation implemented.
- [x] Milestone 2: Medical Bay boarding-intent takeover implemented.
- [x] Milestone 3: enabled-option target gating implemented.
- [x] Milestone 4: automated validation completed.
- [ ] In-game manual matrix completed by the user.

## Surprises & Discoveries

- RimWorld validates an arrival action before calling `Arrived` and can replace it entirely,
  which means recovery implemented only inside `Arrived` is unreachable if the wrapper
  delegates validity to the inner action.
- A patient held by the Medical Bay is already included in the shuttle's held-passenger query,
  but the original pending vanilla loading entry can still block launch unless it is
  reconciled during actual admission.
- The world-target pipeline currently uses list growth as a proxy for an actionable option,
  even though disabled `FloatMenuOption` entries are deliberately used for player-facing
  failure explanations.

## Decision Log

- Keep the safe-arrival wrapper valid on its own terms and move inner-action validity handling
  into `Arrived`, where the wrapper can preserve recovery ownership.
- Medical Bay admission takes priority only at the moment of actual admission. Read-only
  validation does not cancel loading work or mutate durable intent.
- Preserve the passenger's durable boarding intent during medical admission. The Medical Bay
  holder satisfies that intent while occupied, and the existing reconciliation path can
  recover it if admission or a later holder transition returns the pawn to the map.
- Stop only the vanilla `EnterTransporter` job during targeted medical queue takeover. The
  active self-admission job also targets the shuttle and must not be interrupted merely because
  its target overlaps the former boarding destination.
- Keep disabled target options visible, but require an enabled option before suppressing later
  fallback providers.

## Outcome / Handoff

- The safe-arrival decorator now remains installed when its own destination is valid. It
  checks the inner action inside `Arrived` and invokes existing unresolved-payload recovery
  when that action is invalid or throws.
- Medical Bay eligibility no longer rejects a pawn solely because that pawn is in the same
  shuttle's ordinary passenger plan. Actual spawned or carried admission cancels only that
  pawn's selected vanilla queue entry and records the existing durable boarding intent.
- Target option fallback now distinguishes disabled explanatory entries from enabled actions.
  Disabled options remain visible while compatible, Medical Bay, or habitat providers may
  still add an actionable option.
- Unchanged: same-tile world-object precedence, final launch target identity, non-medical
  facility admission policy, save schema, cargo/holder ownership, and arrival recovery
  implementation.
- Verification: Release build, content validation, and diff hygiene passed.
- Remaining risk: the manual invalid-arrival, medical takeover, and disabled-option UI
  scenarios must be confirmed in RimWorld.
