# P0 Manifest Death And Habitat AI Fix ExecPlan

## Purpose / Big Picture

Fix two source-confirmed P0 failures without broadening the shuttle
coordinators. A Prison Cell passenger who dies while travelling must no longer
leave the incoming shuttle permanently held above the map, and a pawn whose
allowed area excludes the shuttle must not repeatedly select an onboard
Habitat job that the JobDriver immediately rejects.

The same implementation pass also routes delayed passenger queue creation
through the existing transporter-Lord lifecycle seam before vanilla assigns a
fresh loading group.

## Scope

- Resolve a Prison Cell manifest identity as either a live top-level Pawn or a
  top-level Corpse containing the manifest Pawn as `InnerPawn`.
- Restore only live prisoners to the Prison Cell.
- Treat an identified corpse as safely resolved while leaving it in its
  current incoming payload owner for ordinary arrival handling.
- Preserve fail-closed behavior for missing, invalid, or ambiguous manifest
  identities.
- Make Habitat sleep, dining, and joy admission reject a shuttle forbidden to
  the requesting pawn before a Job is issued.
- Invoke the existing old-Lord reset seam before delayed passenger intent
  starts a fresh vanilla loading group.

## Non-Goals

- No migration layer or special compatibility behavior for existing saves.
- No persisted manifest, holder, runtime-state, Scribe-label, or Def schema
  changes.
- No general recursive `ThingOwner` search and no change to unrelated Medical
  Bay, Habitat launch-transfer, or Mech Charger restore behavior.
- No attempt to diagnose or suppress an unknown "activity reference" error
  without its original log and stack trace.
- No redesign of cargo, launch, arrival, rollback, or emergency recovery.
- No direct UI or module mutation of holder/cargo state.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/SHUTTLE_PRISON_CELL_LAUNCH_TRANSFER_PHASE27_EXECPLAN.md`
- `plans/POST_0713_P0_P1_STABILITY_EXECPLAN.md`
- `plans/COCKPIT_BOARDING_QUICK_UNLOAD_RECOVERY_EXECPLAN.md`
- `plans/PASSENGER_BOARDING_INTENT_EXECPLAN.md`

## Architecture Constraints

- The manifest remains identity/transaction metadata, not a new runtime truth
  owner.
- Actual Pawn and Corpse ownership stays in the existing `ThingOwner`
  containers until the holder transaction or vanilla impact moves them.
- Corpse resolution is Prison Cell-specific and does not weaken generic holder
  lookup semantics.
- Missing, duplicate, or mismatched identities remain fatal rather than being
  silently discarded.
- Habitat candidate discovery and JobDriver validation must agree about
  forbidden targets.
- Passenger loading continues through the cargo backend and vanilla
  transporter adapter; the delayed-intent adapter only invokes the existing
  Lord lifecycle service.

## Touched Files

- `plans/P0_MANIFEST_DEATH_AND_HABITAT_AI_FIX_EXECPLAN.md`: active plan and
  verification record.
- `Source/Comps/PrisonCell/PrisonCellManifestPawnResolver.cs`: narrow typed
  resolver for live Pawn versus containing Corpse.
- `Source/Comps/PrisonCell/PrisonCellLaunchTransferAdapter.cs`: plan live
  restores separately from resolved deaths.
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.Recovery.cs`:
  allow incoming recovery to quarantine the containing Corpse if the primary
  restore fails for another reason.
- `Source/AI/Habitat/HabitatUtility.cs`: enforce forbidden-target consistency.
- `Source/Cargo/VanillaPassengerBoardingQueueAdapter.cs`: use the existing Lord
  reset before a fresh delayed loading group.
- `Source/Cargo/ShuttleTransporterLordLifecycle.cs`: make the existing
  pre-manifest reset remove a stale Lord even when vanilla loading flags have
  already cleared.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new
  resolver.

## Migration / Save-Load Risk

No schema or migration changes are planned. The resolver reads the existing
manifest Pawn `thingID` and the existing vanilla `Corpse.InnerPawn` identity.
The user explicitly does not require compatibility work for old saves.

Save/load during flight remains in the manual matrix because the changed
arrival behavior still consumes persisted world-object payload and manifest
data.

## Implementation Plan / Milestones

### Milestone 1: Narrow manifest identity resolver

- Add an allocation-light Prison Cell-specific resolver over the two incoming
  owners.
- Return typed live, corpse, missing, invalid, or ambiguous results.
- Do not mutate any owner or manifest from the resolver.
- Verification: build and inspect all call sites for fail-closed handling.

### Milestone 2: Prison Cell arrival and recovery

- Build live return plans only for live Pawns.
- Record identified deaths as resolved and keep the Corpse in the payload.
- If a later restore failure enters quarantine, move the containing Corpse
  rather than trying to move `InnerPawn`.
- Verification: diff review for transaction ordering and rollback behavior.

### Milestone 3: Habitat and delayed boarding

- Reject forbidden Habitat hosts from all three admission paths.
- Reset the previous transporter Lord before delayed boarding initiates a new
  group.
- Verification: ensure no UI or state-layer writes were introduced.

### Milestone 4: Automated verification and handoff

- Run diff hygiene, Release build, and content validation.
- Record automated results and the remaining in-game test matrix.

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

- Launch with one living Prison Cell prisoner and land: the Pawn returns to the
  Prison Cell exactly once.
- Launch with one Prison Cell prisoner, kill the Pawn during world travel, and
  land: impact completes; the corpse remains accessible; no Pawn/corpse is
  duplicated or lost.
- Repeat with one living and one dead prisoner in the same flight.
- Save/load after the prisoner dies but before arrival, then land.
- Force a Prison Cell restore failure with a dead manifest Pawn: the containing
  Corpse reaches emergency recovery and impact does not remain permanently
  held.
- Abort a launch after Prison Cell export: living prisoners roll back exactly
  once.
- Exclude the shuttle from a hungry pawn's allowed area: the pawn does not
  receive the Habitat ingest Job and can select ordinary food/work.
- Repeat the allowed-area test for sleep and joy.
- Select a Pawn currently inside a Habitat as the only passenger, allow the
  activity to finish naturally, and verify it enters the new transporter group.
- Repeat delayed boarding after cancel/unload and after a previous loading
  group existed; verify no stale Lord, repeated entry Job, duplication, or loss.

## Progress

- [x] Root-cause and architecture audit completed.
- [x] Milestone 1: manifest resolver.
- [x] Milestone 2: Prison Cell arrival and recovery.
- [x] Milestone 3: Habitat and delayed boarding.
- [x] Milestone 4: automated verification and handoff.

## Surprises & Discoveries

- Vanilla death inside a `ThingOwner` replaces the top-level Pawn with a
  top-level Corpse whose `InnerPawn` retains the manifest Pawn identity.
- Mech Charger candidate discovery already rejects forbidden hosts; the
  confirmed admission mismatch is in Habitat sleep/dining/joy.
- The original Lord lifecycle helper only called `TryRemoveLord` while vanilla
  loading flags were active. That guard made it unable to clear the exact stale
  Lord state that can outlive those flags. Existing cargo cleanup paths already
  prove `TryRemoveLord` is used idempotently without that guard.

## Decision Log

- Use a Prison Cell-specific typed resolver rather than making the generic
  holder lookup recursively traverse arbitrary nested holders.
- Leave a normally resolved Corpse in its current incoming payload owner so
  ordinary impact/cargo behavior remains the movement owner.
- Keep missing and ambiguous identities fatal.
- Do not add save migration because no persisted representation changes and
  the user explicitly does not require old-save support.
- Remove a transporter Lord unconditionally at the narrowly scoped
  `ResetBeforeNewManifest` seam; do not broaden Lord removal to ordinary ticks
  or unrelated cargo operations.

## Outcome / Handoff

- Current state: implementation complete. Living Prison Cell passengers restore
  as before; a manifest Pawn represented by a Corpse is resolved without moving
  `InnerPawn`, and the Corpse remains owned by the ordinary incoming payload.
  Invalid or ambiguous identity remains fail-closed. Habitat admission now
  rejects forbidden shuttle hosts, and a fresh delayed passenger group clears
  any previous transporter Lord first.
- Verification: `git diff --check` passed with line-ending notices only.
  Release build passed with 0 warnings and 0 errors. Content validation passed:
  168 XML files, 384 concrete Def identities, 193 texture references, 3332
  English keys, 3332 Simplified Chinese keys, and all required runtime assets;
  0 failures.
- Not run: the manual game matrix. Automated validation cannot simulate world
  travel death, incoming skyfaller holder ownership, allowed-area work
  selection, or vanilla Lord transitions.
- Remaining risk: the private-report "activity reference" red error is not
  changed because no original error line or stack trace is available.
