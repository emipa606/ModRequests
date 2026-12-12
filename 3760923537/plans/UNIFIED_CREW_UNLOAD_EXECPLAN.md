# Unified Crew Unload Selector

## Purpose / Big Picture

Expand the existing colonist-only unload selector into one crew unload selector for ordinary colonists, mechanoids, and animals. Keep holder and cargo transfer ownership unchanged: the selector only builds UI options and dispatches each option through the existing loaded-cargo, Habitat, or mech-charger action port.

## Scope

- Rename the Crew-page and quick-action entry points from unload colonists to unload crew.
- Include ordinary colonists loaded in the cockpit/cargo or housed in Habitat.
- Include mechanoids loaded in the cockpit/cargo or occupying mech-charger slots.
- Include animals loaded in the cockpit/cargo.
- Merge the separate bulk mech-eject dialog into the unified selector.
- Update English, Simplified Chinese, and the Crew tutorial wording.

## Non-Goals

- Do not change `ThingOwner`, cargo backend, transporter, Habitat, mech-charger, launch, rollback, or recovery implementations.
- Do not add saved state, runtime buckets, profile data, holder abstractions, transfer managers, or a shared super class.
- Do not include Medical Bay patients, prisoners, slaves, or anomaly entities; their dedicated workflows remain authoritative.
- Do not make the multi-source batch transactional. Preserve the existing prevalidation plus stop-on-first-execution-failure behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/QUICK_ACTION_GIZMOS_AND_CREW_UNLOAD_EXECPLAN.md`
- User request to expand unload colonists into unload crew for colonists, mechanoids, and animals.

## Architecture Constraints

- UI reads from `V3CrewPageData` and invokes only existing action ports.
- Loaded cockpit/cargo entries use `IShuttleCrewLoadedCrewUIActions`.
- Habitat occupants use `IShuttleCrewHabitatUIActions`.
- Mech-charger occupants use `IShuttleCrewMechChargerUIActions`.
- Loaded entries execute in descending transporter/load index order to preserve index safety.
- No UI class directly mutates holders, cargo truth, assembly state, runtime state, or pawn jobs.

## Implementation Plan / Milestones

### Milestone 1

- Replace passenger/mech-specific candidate builders with one source-aware crew candidate builder.
- Verify humans, mechs, and animals are included only from supported sources.

### Milestone 2

- Replace passenger/mech execution modes with one batch executor that partitions by existing action port.
- Verify all options are prevalidated and loaded entries remain reverse-index ordered.

### Milestone 3

- Merge Crew-page operations and quick action into one unload-crew entry point.
- Update translations and tutorial wording.

### Milestone 4

- Run diff hygiene, Release build, and content validation.
- Record manual in-game coverage still required.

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

## Manual Test Matrix

- Put an ordinary colonist in the cockpit/cargo and another in Habitat; verify both appear and unload through their original routes.
- Put a mechanoid in loaded cargo and another in a mech-charger slot; verify both appear in the same selector and unload/eject correctly.
- Load one or more animals; verify they appear and unload as single pawn entries.
- Mix colonists, mechanoids, and animals across multiple transporters; select all and verify no wrong entry is unloaded after list indexes shift.
- Verify Medical Bay patients, prisoners, slaves, and anomaly entities do not appear.
- Change occupancy after opening the selector; verify prevalidation rejects stale selection without mutation.
- Force or observe a mid-batch failure; verify processing stops, the dialog closes, and reopening reflects current state.
- Open the selector from both the Crew page and the shuttle quick gizmo; verify identical candidates.
- Save/load with mixed crew aboard; verify the selector rebuilds from current read models and no new save data is required.

## Progress

- [x] Audited current candidate sources, action ports, and execution ordering.
- [x] Build unified crew candidates.
- [x] Unify batch execution and dialog launch paths.
- [x] Update UI labels and tutorial wording.
- [x] Run verification.

## Surprises & Discoveries

- The loaded-cargo crew action is already pawn-type agnostic; only the selector filtered it to humans.
- Loaded mechanoids were not covered by the separate mech dialog, which only listed mech-charger occupants.
- Individual Crew cards already route removals by source, so the unified batch selector can mirror that boundary without new transfer logic.

## Decision Log

- Treat "crew" here as ordinary colonists, mechanoids, and animals only.
- Partition batch work by source rather than pawn type because source owns the correct unload operation.
- Keep dedicated Medical Bay, prison, and anomaly handling outside the unified selector.
- Remove the separate bulk mech-eject button; mech-charger occupants are represented in the unified crew selector.
- Exclude dead pawns from the crew selector; corpses remain cargo rather than crew.
- Execute loaded entries first in descending transporter/load index order, followed by Habitat and mech-charger entries.

## Outcome / Handoff

- Current state: Implemented. The Crew page and quick gizmo now open one selector for supported ordinary colonists, mechanoids, and animals. The former separate bulk mech-eject entry was folded into this selector.
- Boundary check: Candidate building reads only `V3CrewPageData`. Batch execution calls only `IShuttleCrewLoadedCrewUIActions`, `IShuttleCrewHabitatUIActions`, and `IShuttleCrewMechChargerUIActions`; no holder, cargo backend, durable state, or launch code was changed.
- Save/load risk: None intended; this change adds no persisted fields or Def identities.
- Verification: Release build passed with 0 warnings and 0 errors. Content validation passed with 0 failures. Focused `git diff --check` passed with line-ending warnings only. A boundary search found no direct holder, durable-state, or transfer mutation calls in the selector code.
- Remaining risk: Mixed-source, multi-transporter, stale-selection, and save/load behavior still requires the in-game manual matrix above.
