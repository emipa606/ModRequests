# Milira Story Expanded Arrival Validation Fix

## Purpose / Big Picture

The modular shuttle can select the dedicated compatibility arrival action for The Tale of
Milira caravan world objects, but RimWorld validates that action again after the shuttle has
entered `TravellingTransporters`. The existing modular-shuttle resolver recognizes pre-launch
`CompTransporter` holders and post-arrival `Caravan` holders, but not in-flight
`ActiveTransporterInfo` holders. The compatibility action therefore becomes invalid at
arrival, RimWorld silently replaces it with `TransportersArrivalAction_FormCaravan`, and the
Milira world object's `Notify_CaravanArrived` callback never resolves the quest.

The intended outcome is that the selected compatibility arrival action remains valid while
the modular shuttle is in flight, so arrival forms the caravan and then invokes the existing
Milira caravan-arrival callback.

## Scope

- Teach the existing modular-shuttle holder resolver to recognize an in-flight modular
  shuttle stored in `ActiveTransporterInfo`.
- Preserve the existing Milira compatibility action, caravan construction, cargo transfer,
  arrival registry, and reflective callback paths.
- Build the Release DLL and run repository content and diff validation.

## Non-Goals

- Do not modify The Tale of Milira workshop files or compiled assembly.
- Do not change the supported Milira world-object Def-name list.
- Do not change cargo, occupant, holder export, rollback, restore, quarantine, or recovery
  ownership.
- Do not remove or weaken the arrival action's `StillValid` checks.
- Do not refactor the launch pipeline, safe-arrival decorator, or caravan arrival action.
- Do not add a broad compatibility framework or a new superclass.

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

- The change is a read-only holder-resolution adaptation; it must not mutate cargo or holder
  contents.
- Existing launch and arrival transaction ownership must remain unchanged.
- The compatibility action remains responsible only for adapting the modular shuttle payload
  to the third-party mod's existing caravan-arrival contract.
- No persistent state, profile state, runtime bucket, UI command path, or bridge ownership is
  changed.
- The resolver must continue to use the existing modular-shuttle identity utility instead of
  duplicating Def-name or component checks.

## Touched Files

- `Source/World/ModularShuttleExistingMapLandingTargeter.cs`: recognize an in-flight
  `ActiveTransporterInfo` holder and resolve its modular shuttle.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `plans/MILIRA_STORY_EXPANDED_ARRIVAL_VALIDATION_FIX_EXECPLAN.md`: execution record,
  verification, decisions, and handoff.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, XML keys, holder records, runtime state buckets,
world-object payload fields, or migration behavior are changed.

The existing compatibility arrival action already persists its target world-object reference,
and the safe-arrival decorator already persists its inner action. An in-flight save containing
that action should therefore benefit from the resolver fix after loading, provided the target
world object still exists and the payload still contains the modular shuttle.

## Implementation Plan / Milestones

### Milestone 1: In-flight holder recognition

- Target: `Source/World/ModularShuttleExistingMapLandingTargeter.cs`.
- Add an `ActiveTransporterInfo` branch to `TryResolveModularShuttle`.
- Resolve the shuttle through `ActiveTransporterInfo.GetShuttle()` and validate identity with
  `ModularShuttleVisitSiteArrivalUtility.IsModularShuttle`.
- Do not alter existing `CompTransporter` or `Caravan` behavior.
- Verification: inspect the focused diff and build the project.

### Milestone 2: Validation and handoff

- Run whitespace, Release build, and content validation.
- Confirm no unrelated source files changed after the pre-fix checkpoint.
- Record automated results and the required in-game test matrix.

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

Release packaging is not required for this focused internal fix; no release zip was requested.

## Verification

- `git diff --check`: passed. Git reported only the repository's normal LF-to-CRLF
  working-copy warning; no whitespace errors were found.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors. The build updated
  `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed with
  0 failures. XML parsing, Def identities, texture references, localization keys, required
  runtime assets, and Windows/macOS shader bundle metadata all passed.
- Release package creation and release-zip validation were not run because this is a focused
  internal fix and no package or external handoff was requested.
- RimWorld in-game arrival testing remains pending.

## Manual Test Matrix

- Launch directly to `TaleOfMilira_TheMiliraSupply`; confirm the outcome dialog/reward occurs,
  the quest receives `Resolved`, and the event world object disappears.
- Save and reload while the modular shuttle is travelling to that event; confirm the same
  completion behavior after arrival.
- Visit one supported `_m` Milira event and confirm its callback executes.
- Remove or invalidate the destination world object after launch in DevMode; confirm RimWorld's
  normal safe fallback still preserves the pawn, shuttle, and cargo without duplication or
  loss.
- Confirm a normal empty-tile form-caravan arrival still works.
- Confirm a normal map/site landing still works.

These scenarios require RimWorld and are not automated by the repository validation scripts.

## Progress

- [x] Root cause confirmed from the selected arrival action, RimWorld arrival validation, and
  holder-type mismatch.
- [x] Milestone 1: in-flight holder recognition implemented.
- [x] Milestone 2: automated validation completed.
- [ ] In-game manual matrix completed by the user.

## Surprises & Discoveries

- RimWorld replaces an invalid transporters arrival action before calling its `Arrived` method.
  This explains why the observed result was a normal walking caravan and why no compatibility
  callback exception appeared in the log.
- The Tale of Milira task completion code is functional: its caravan-arrival callback sends the
  `Resolved` signal and destroys the world object. The callback was never reached.

## Decision Log

- Use the existing holder resolver as the single modular-shuttle identity boundary. This keeps
  pre-launch, in-flight, and caravan-held resolution together without weakening arrival
  validation.
- Do not remove the modular-shuttle check from `CanVisit`; doing so would allow malformed or
  non-modular payloads to retain the third-party compatibility action.
- Do not modify holder transfer or recovery code because the failure occurs before arrival
  execution and requires only read-only in-flight holder recognition.

## Outcome / Handoff

- Current state: `TryResolveModularShuttle` now recognizes modular shuttles held by
  `ActiveTransporterInfo`, preserving the selected Milira compatibility action through
  RimWorld's arrival-time `StillValid` check.
- Unchanged: Milira workshop code, supported Def-name list, caravan construction, cargo and
  occupant transfers, safe-arrival recovery, save schema, and launch transaction ownership.
- Verification: Release build, content validation, and diff hygiene passed.
- Remaining risk: RimWorld in-game arrival behavior and the save/load-in-flight scenario must
  be manually confirmed.
- Next step: test `TaleOfMilira_TheMiliraSupply` in game and report whether its outcome,
  `Resolved` signal, and world-object removal all occur.
