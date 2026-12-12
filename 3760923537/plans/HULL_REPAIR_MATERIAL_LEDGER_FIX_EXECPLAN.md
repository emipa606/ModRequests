# Hull Repair Material Ledger Fix

## Purpose / Big Picture

Hull repair can repeatedly haul more material than the displayed repair cost and never begin
work. The current job drops each carried stack with vanilla `ThingPlaceMode.Near`, which may
place items much farther from the shuttle than the repair service's configured three-cell scan
radius. Those deliveries are then forgotten, and completion scans and consumes unrelated loose
map items rather than the materials delivered by this repair job.

The fix gives each hull-repair Job a small, saveable delivery ledger. The Job records the exact
map Thing references and counts produced by each drop, uses only that ledger to decide whether
delivery is complete, and consumes only the registered counts. Failed or cancelled jobs leave
the registered items spawned and release them back to normal hauling. This preserves visible
map-side hauling without introducing another cargo or runtime holder.

## Scope

- Freeze material requirements to the repair HP selected when the Job starts.
- Record the exact Thing/count results produced by every repair-material drop.
- Determine missing materials from the Job ledger instead of a proximity scan.
- Consume only the exact registered material counts after a full preflight.
- Persist the repair HP, work duration, delivery state, and material ledger with the Job.
- Drop any material still carried by the pawn when the Job fails or is cancelled.
- Release all delivered map items for ordinary hauling when the Job ends.

## Non-Goals

- Do not change hull HP, armor multipliers, batch size, work time, or repair-cost balance.
- Do not create or modify a `ThingOwner`, shuttle cargo holder, refrigerated holder, launch
  payload, world object, skyfaller, arrival, rollback, or holder recovery transaction.
- Do not consume materials from shuttle cargo.
- Do not change launch validation or assembly mutation rules.
- Do not add automatic hull-repair WorkGivers or redesign the manual right-click command.
- Do not remove the existing profile tuning field in this focused bug fix even though exact
  delivery tracking supersedes its old proximity-scan role.
- Do not modify unrelated dirty-worktree changes.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/HULL_PROFILE_STATIC_EXECPLAN.md` is historical context for the existing hull-repair
  design, not the controlling implementation plan for this fix.

## Architecture Constraints

- Hull capability remains derived in `ShuttleProfile`; live HP remains in
  `ShuttleRuntimeState.Hull`.
- The Job owns only its short-lived delivery bookkeeping. It does not become a new source of
  hull or cargo truth.
- `ShuttleController` remains the coordination boundary between pawn AI and the repair service.
- The repair service owns repair planning, resource validation, exact consumption, and HP
  application; the Job does not mutate runtime state directly.
- Delivered resources remain ordinary spawned map Things. The ledger holds references and
  counts only and is not an `IThingHolder`.
- No UI, cargo backend, bridge, holder-transfer, or launch boundary is changed.

## Touched Files

- `Source/AI/Hull/JobDriver_RepairShuttleHull.cs`: persist the repair plan/ledger, pass the
  frozen plan through each material step, and recover carried/delivered materials on exit.
- `Source/Runtime/Modules/Hull/ShuttleHullRepairMaterialLedger.cs`: focused saveable reference
  ledger for exact delivered counts and atomic-preflight consumption.
- `Source/Runtime/Modules/Hull/ShuttleHullRepairService.cs`: replace proximity-based staging
  discovery/consumption with exact ledger operations.
- `Source/Core/ShuttleController.MedicalAndCrew.cs`: keep the controller coordination methods
  aligned with the frozen repair plan and ledger.
- `Source/CMC_Shuttle_Extension.csproj`: add the explicit compile include for the focused ledger.
- `plans/HULL_REPAIR_MATERIAL_LEDGER_FIX_EXECPLAN.md`: living plan and verification record.

## Migration / Save-Load Risk

The durable shuttle save schema, runtime buckets, holders, Def names, and XML keys do not
change. New Scribe labels exist only inside an active `JobDriver_RepairShuttleHull`:

- `plannedRepairHitPoints`
- `plannedWorkTicks`
- `materialsLoaded`
- `stagedMaterialLedger`

New jobs save and restore their exact delivery ledger. A save made with the old build can load
with default values because all new fields are optional. If such a save resumes an old repair
after its initialization toil, the driver rebuilds the missing plan where possible; old loose
materials have no ledger and therefore cannot be silently consumed. The player may need to
restart that one repair job. No old-development-save migration layer is added, consistent with
`Docs/DevelopmentBaseline.md`.

## Implementation Plan / Milestones

### Milestone 1: Focused exact-delivery ledger

- Action:
  - Add a small `IExposable` ledger containing map Thing references and delivered counts.
  - Merge repeated placement callbacks for the same resulting stack.
  - Cap usable delivery by the Thing's current stack count and map.
  - Preflight every requirement before destroying any resource.
- Prohibited changes:
  - No holder ownership, cargo mutation, or runtime-state persistence.
- Verification:
  - Compile the project after adding the explicit `.csproj` include.

### Milestone 2: Repair Job integration and recovery

- Action:
  - Scribe plan/ledger fields.
  - Use the initial planned repair HP for every haul query and completion.
  - Record all vanilla placement callback results.
  - Protect tracked staged stacks with the active Job reservation when possible.
  - On unsuccessful exit, drop any still-carried item; on every exit, stop tracking spawned
    items so vanilla hauling can manage them.
- Prohibited changes:
  - No automatic resource return job and no direct stockpile mutation.
- Verification:
  - Review every `EndJobWith` path for resource survival.

### Milestone 3: Controller/service cutover

- Action:
  - Remove the active repair path's proximity-radius counting and arbitrary nearby-item
    consumption.
  - Select new haul candidates while excluding only Things already registered to this Job.
  - Complete repair only after exact-ledger preflight and consumption.
- Prohibited changes:
  - No balance changes and no scanning/consuming unrelated nearby stacks.
- Verification:
  - Build, content validation, and diff hygiene.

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

## Verification

- PASS: Release build completed with 0 warnings and 0 errors.
- PASS: content validation scanned 168 XML files and reported 0 failures.
- PASS: `git diff --check` reported no whitespace errors. Git emitted only line-ending
  conversion notices for existing dirty-worktree files.
- NOT RUN: in-game manual matrix. RimWorld runtime behavior cannot be exercised by the
  repository's automated validation commands.
- NOT RUN: release package creation/zip validation. This is a focused source fix, not an
  internal release handoff.

## Manual Test Matrix

This task does not change any holder, cargo, launch, arrival, rollback, or destruction
transaction. It does change map-resource recovery and active-Job save/load, so the following
in-game checks are required:

- Damage enough to display 500 steel plus components; verify exactly the displayed quantities
  are delivered and repair work begins.
- Repeat with more than ten full stacks and with shuttle rotations that move the interaction
  cell.
- Put unrelated matching steel/components beside the shuttle; verify completion consumes only
  the quantities delivered by this repair Job.
- Cancel while walking to material, while carrying a partial/full stack, after several
  deliveries, and during repair work; verify no Thing is destroyed and carried material is
  dropped back onto the map.
- Restart repair after cancellation; verify the old loose materials can be selected and
  registered by the new Job.
- Save/load while walking, carrying, after several deliveries, and during repair work; verify
  the exact ledger resumes without duplicate hauling or duplicate consumption.
- Remove or destroy one registered stack before work completes; verify repair fails without
  consuming the remaining registered stacks.
- Damage the shuttle again while delivery/work is active; verify the running Job does not
  expand beyond its originally displayed repair HP/cost.
- Reduce the missing HP by another repair path before completion; verify only the recalculated
  smaller cost is consumed and any excess delivered items remain on the map.
- Verify normal cargo and refrigerated cargo contents/counts are unchanged throughout.

## Progress

- [x] Reproduce the code-path mismatch between vanilla Near placement and the three-cell scan.
- [x] Confirm repair currently has no dedicated holder or delivery ownership.
- [x] Select a Job-local reference/count ledger to avoid holder/launch scope.
- [x] Implement the exact-delivery ledger.
- [x] Integrate Job save/load and cancellation recovery.
- [x] Cut controller/service over to exact delivery.
- [x] Run automated validation.
- [ ] Complete in-game manual matrix.

## Surprises & Discoveries

- RimWorld's `GenPlace.TryFindPlaceSpotNear` may search to roughly 12.9 cells, while this repair
  implementation only accepted staged material within a three-cell radius.
- The 7x9 shuttle footprint and multi-stack costs make that mismatch common rather than an
  edge case.
- `JobDriver_RepairShuttleHull` did not Scribe its existing repair-plan fields and did not have
  the failed-exit carried-item drop used by the assembly-construction hauling Job.
- Completion could consume any matching loose stack inside the scan radius, including a stack
  not delivered by the active repair Job.
- Vanilla `StartCarryThing` reserves the carried split for the current Job. When a dropped
  stack is absorbed into a different existing stack, the repair service additionally reserves
  that resulting stack so ordinary hauling cannot take it during repair work.

## Decision Log

- Use a Job-local exact delivery ledger, not a new `ThingOwner`. This fixes the observed loss
  and over-hauling without touching cargo, launch payloads, or holder-transfer recovery.
- Keep delivered material visible and spawned on the map. Exact registration replaces spatial
  proximity as transaction ownership.
- Freeze the repair HP selected at Job initialization so later damage cannot silently increase
  a player's accepted material cost.
- Preflight all registered costs before any destruction to prevent partial material loss when
  one resource type is missing.
- Keep the old tuning Def field for compatibility; removing obsolete tuning is a separate
  cleanup task.

## Outcome / Handoff

Implemented a saveable per-Job material ledger and cut the active repair path over from
three-cell proximity scans to exact Thing/count registration. Repair material requirements now
stay bounded by the HP accepted when the Job begins. Completion preflights every registered
requirement, consumes only registered counts, and then applies Hull HP. Failure/cancellation
drops any item still carried by the pawn; already delivered Things remain spawned and become
available to ordinary hauling after Job cleanup.

No `ThingOwner`, runtime-state bucket, cargo backend, launch payload, holder transfer, or
balance value changed.

Automated verification:

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  (final run: 0 warnings, 0 errors).
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  (168 XML files, 0 failures).
- PASS: `git diff --check` (no whitespace errors; Git reported only existing line-ending
  conversion notices for dirty-worktree files).

Remaining risk is limited to RimWorld runtime behavior that automated project validation
cannot exercise: multi-stack placement callbacks, Job reservation cleanup, active-Job
save/load, and player cancellation. Run the manual matrix above before publishing.
