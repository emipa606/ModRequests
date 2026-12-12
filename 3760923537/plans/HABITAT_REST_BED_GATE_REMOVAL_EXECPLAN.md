# Habitat Rest Bed Gate Removal

## Purpose / Big Picture

Allow a powered, reachable Living Habitat to participate as a preferred rest destination
even when RimWorld can find a usable vanilla bed. The existing player-home setting remains
the explicit product gate: when onboard facility use at the player home is disabled,
colonists do not autonomously enter the Habitat; when enabled, the Habitat may outrank
vanilla bed or ground rest.

## Scope

- Remove the absolute `RestUtility.FindBedFor(pawn) != null` rejection from
  `JobGiver_GetHabitatRest`.
- Preserve the existing timetable/rest thresholds and Habitat priority.
- Preserve the existing player-home onboard-facility setting gate.
- Preserve power, enabled-module, sleep-slot, reachability, reservation, forbidden,
  transporter-loading, pawn eligibility, and mental-state checks.

## Non-Goals

- Do not modify Habitat holder admission, sleep ticking, ejection, wake-up, thoughts,
  save/load, launch export, rollback, arrival restore, or recovery.
- Do not patch or replace vanilla `RestUtility`, `Building_Bed`, or `JobGiver_GetRest`.
- Do not introduce a shared superclass, broad AI framework, per-pawn bed assignment system,
  path-distance scoring system, or new setting.
- Do not change dining, recreation, medical, prison, or mech-charging jobs.
- Do not touch the existing uncommitted cargo grouping work.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/SHUTTLE_HABITAT_SLEEP_OCCUPANCY_PHASE20_EXECPLAN.md`

## Architecture Constraints

- `JobGiver_GetHabitatRest` remains a read-only planner that selects a target and creates a
  job; it does not move a pawn or mutate holder/runtime truth.
- Habitat admission and holder mutation remain owned by the existing job driver and
  `CompShuttleHabitatOccupancy` sleep service.
- The player-home facility-use decision remains centralized in
  `ShuttleOnboardDeviceUsePolicy`.
- No state-layer, bridge, cargo, command, public API, or save schema changes are allowed.

## Touched Files

- `Source/AI/Habitat/JobGiver_GetHabitatRest.cs`: remove the vanilla-bed rejection and
  obsolete helper; update the priority comment to describe the setting-controlled behavior.
- `plans/HABITAT_REST_BED_GATE_REMOVAL_EXECPLAN.md`: living execution record.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build verification.

## Migration / Save-Load Risk

No save/load risk. The change adds no fields, Scribe labels, Def names, XML keys, holder
records, runtime buckets, world objects, or migration behavior. Existing sleeping occupants
continue through the unchanged holder and launch-transfer paths.

## Implementation Plan / Milestones

### Milestone 1: Planner gate correction

- Remove `HasUsableVanillaBed` from the Habitat rest target query.
- Keep the existing eligibility, timetable, target selection, and priority paths.
- Verification: focused diff and source scan.

### Milestone 2: Boundary verification

- Confirm the player-home setting is still checked through
  `ShuttleOnboardDeviceUsePolicy.AllowsColonistFacilityUse`.
- Confirm holder, launch, Scribe, and vanilla bed classes are untouched.
- Run Release build, content validation, and diff hygiene.

## Verification Commands

```powershell
rg -n "HasUsableVanillaBed|RestUtility.FindBedFor|AllowsColonistFacilityUse|TryEnterForSleep|ThingOwner|Scribe" Source\AI\Habitat Source\AI\ShuttleOnboardDeviceUsePolicy.cs
```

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

- Player-home setting disabled, usable Habitat and vanilla bed present: pawn uses vanilla
  rest behavior and does not enter the Habitat.
- Player-home setting enabled, usable Habitat and vanilla bed present: eligible tired pawn
  enters the Habitat.
- Player-home setting enabled, no usable vanilla bed: eligible tired pawn enters the Habitat
  instead of sleeping on the ground.
- Habitat unpowered, full, forbidden, unreachable, unreservable, disabled, or blocked by an
  active transporter load: pawn falls back to vanilla bed/ground behavior.
- Sleep timetable triggers Habitat entry at ordinary rest levels; Anything/Joy and Meditate
  retain the existing 0.30 and 0.16 thresholds.
- Drafted, downed, prisoner, slave, non-player, non-humanlike, disallowed mental-state, and
  long-needs-blocked pawns remain excluded.
- A Habitat sleeper wakes/ejects normally; save/reload and launch/arrival holder behavior
  show no pawn duplication or loss. These are regression checks because their code is
  unchanged.

## Progress

- [x] 2026-07-24: Audited vanilla bed search and current Habitat rest job selection.
- [x] 2026-07-24: Confirmed the local MKII player-home onboard-use setting is enabled.
- [x] 2026-07-24: Created the dedicated ExecPlan before source changes.
- [x] 2026-07-24: Milestone 1 complete. Removed the usable-vanilla-bed rejection and its
  obsolete helper while retaining priority, timetable, eligibility, and target selection.
- [x] 2026-07-24: Milestone 2 complete. Boundary scan confirmed the player-home setting,
  autonomous-occupancy, power, slot, reachability, and reservation gates remain in the
  existing policy/helper paths. Release build, content validation, and diff hygiene passed.
- [ ] Player-run manual matrix complete.

## Surprises & Discoveries

- Vanilla bed search uses an effectively map-wide distance, so any valid assigned or
  reachable bed made the old Habitat gate nearly absolute.
- The Habitat rest priority is already `8.1`, slightly above vanilla rest's `8.0`. Removing
  the bed gate intentionally makes an admitted Habitat win rather than merely replace ground
  sleep.
- Current local logs contain no Habitat ThinkTree or JobDef patch failure.

## Decision Log

- 2026-07-24: Use the existing player-home onboard-facility setting as the product control
  instead of silently subordinating Habitat sleep to every usable vanilla bed.
- 2026-07-24: Preserve priority `8.1`; when the player enables onboard facility use, the
  expected result is visible Habitat usage rather than probabilistic competition.
- 2026-07-24: Keep all existing admission and mutation services unchanged; this task changes
  only whether the read-only planner offers the Habitat job.

## Outcome / Handoff

- Current state: implementation and automated verification complete. An admitted Habitat
  now participates as the preferred rest destination even when a usable vanilla bed exists.
- What must remain unchanged: Habitat holder ownership, occupancy records, sleep ticks,
  ejection, launch transfer, rollback/recovery, and save/load.
- Verification: focused scan found no remaining `HasUsableVanillaBed` or
  `RestUtility.FindBedFor` call in the Habitat planner. The existing centralized facility,
  autonomous occupancy, power, slot, reachability, reservation, and job-driver admission
  paths remain. Release build passed with 0 warnings and 0 errors. Content validation passed
  168 XML files, 193 texture references, required runtime assets, and 3,333 matching keys in
  each supported language with 0 failures. `git diff --check` passed with line-ending
  notices only.
- Remaining risk: player-run AI behavior and unchanged holder lifecycle regression checks.
- Next step: run the player-home setting on/off, usable-bed, ground-sleep, unavailable
  Habitat, wake/eject, and save/load checks listed above.
