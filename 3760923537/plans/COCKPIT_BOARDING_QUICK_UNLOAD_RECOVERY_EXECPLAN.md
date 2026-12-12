# Cockpit Boarding Quick Unload Recovery

## Purpose / Big Picture

Fix user-visible cases where cockpit boarding leaves stale vanilla transporter loading state behind. The original case covered multiple colonists queued or loaded together, then quickly unloaded, after which a spawned colonist could no longer use the right-click cockpit boarding option. A follow-up case covers a pawn ordered into the cockpit, drafted while entering, then the queued load sequence being cleared, after which the pawn can no longer board. The expected outcome is that unloading or canceling a cockpit passenger leaves vanilla transporter loading state coherent so the same pawn can be queued again through the existing cargo backend.

## Scope

- Clean up stale pawn-specific vanilla transporter `leftToLoad` entries after unloading that pawn from loaded cargo.
- Release completed vanilla loading lords after unload when no pending load queue remains.
- Reset transporter group ids once the queue and loaded contents are empty.
- Stop a just-unloaded pawn's still-running vanilla transporter-entry job when it targets this shuttle transporter group.
- Release the just-unloaded pawn from restrictive vanilla loading lords left behind by ordinary transporter unload.
- Clean up pawn-specific vanilla transporter job/lord state when queued load entries are cleared or canceled before the pawn enters.
- Keep right-click cockpit boarding on the existing `BeginLoadCargoCommand` path.

## Non-Goals

- Do not create a cockpit holder, seat record, runtime bucket, or save/load schema.
- Do not bypass cargo backend ownership from UI or float-menu code.
- Do not change launch transfer, rollback, arrival restore, or holder transfer behavior.
- Do not clear unrelated queued load entries for other pawns or cargo.
- Do not change cargo capacity, cargo-region filtering, or launch crew validation rules.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/COCKPIT_BOARDING_FLOATMENU_EXECPLAN.md`

## Architecture Constraints

- Cargo truth remains behind `IShuttleCargoBackend` and `VanillaTransporterAdapter`.
- UI and float-menu code may create command intent only.
- `ShuttleProfile` remains derived and non-persisted.
- Cargo load/unload changes must not trigger profile rebuilds.
- Holder transfer, launch rollback, and arrival restore remain untouched.

## Touched Files

- `plans/COCKPIT_BOARDING_QUICK_UNLOAD_RECOVERY_EXECPLAN.md`: execution record for this bugfix.
- `Source/Cargo/VanillaTransporterAdapter.cs`: pawn-specific unload and queue-cancel cleanup for stale vanilla load queue/lord state.

## Migration / Save-Load Risk

No save/load risk. This task adds no Scribe labels, persisted fields, Def names, holder records, runtime buckets, world-object payloads, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Inspect cockpit float-menu boarding, cargo load/unload command handling, and V3 quick passenger unload execution.
- Verification: Confirm the right-click entry and quick unload both route through existing cargo commands/backend.

### Milestone 2

- Action: Add pawn-specific stale queue cleanup during loaded-cargo unload, and reset transporter group state when unload leaves no queue or loaded contents.
- Verification: Review that unrelated queued entries remain intact and only the unloaded pawn is removed from `leftToLoad`.

### Milestone 3

- Action: Add narrowly targeted cleanup for an unloaded pawn that still has a current vanilla transporter entry job or restrictive loading lord from this shuttle unload.
- Verification: Build passes and the cleanup does not interrupt unrelated pawn jobs.

### Milestone 4

- Action: Run focused validation.
- Verification: `git diff --check` and Release build pass or failures are recorded.

### Milestone 5

- Action: Collect pawns from cleared/canceled vanilla `leftToLoad` entries before removing the queue, then release only those pending pawns from transporter-entry jobs and restrictive loading lords.
- Verification: Build passes; review confirms cargo/item queue cleanup behavior remains unchanged and no loaded cargo is dropped.

### Milestone 6

- Action: Add a narrow legacy recovery scan when clearing the loading queue so already-blocked spawned player colonists can be released even if the old bug already removed their `leftToLoad` entry.
- Verification: Build passes; review confirms the scan is limited to same-map free colonists with a current transporter-targeting job or a restrictive transporter loading lord.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

- Queue multiple healthy player-controlled colonists into the cockpit/loading plan.
- After at least one pawn loads, quickly unload selected loaded colonists through the quick passenger unload flow.
- Right-click the shuttle with an unloaded colonist selected and verify `Enter cockpit` is available.
- Re-enter the cockpit and verify the pawn queues and loads through the normal cargo loading path.
- Repeat with another pawn still queued or loading and verify their queued load is not canceled.
- After all loaded passengers are unloaded, verify launch diagnostics again requires a cockpit colonist.
- Order one colonist into the cockpit, draft the colonist while they are walking/entering, clear the queued load sequence, undraft if needed, then right-click the shuttle and verify `Enter cockpit` is available.
- Repeat the same interruption but cancel only that queued pawn entry from the queued-load dialog; verify the pawn can be queued again.

## Progress

- [x] Milestone 1 inspected cockpit float-menu, cargo command/backend, and V3 quick passenger unload paths.
- [x] Milestone 2 implemented focused backend cleanup.
- [x] Milestone 3 implemented targeted pawn job/lord cleanup.
- [x] Milestone 4 reran validation.
- [x] Milestone 5 implemented queue-clear and single-entry-cancel interruption cleanup.
- [x] Milestone 6 implemented clear-queue recovery for already-blocked legacy colonists.
- [x] 2026-06-08: Focused `git diff --check` passed with LF/CRLF warnings only.
- [x] 2026-06-08: Release build passed with 0 warnings and 0 errors.
- [x] 2026-06-08: Legacy recovery patch focused `git diff --check` passed with the existing LF/CRLF warning only.
- [x] 2026-06-08: Legacy recovery patch Release build passed with 0 warnings and 0 errors.

## Surprises & Discoveries

- Right-click cockpit boarding reuses `BeginLoadCargoCommand`; the disabled text appears when the selected pawn is not returned by vanilla `TransporterUtility.AllSendablePawns`.
- V3 quick passenger unload executes loaded cargo unload commands one pawn at a time.
- Existing unload cleanup releases the loading lord only when `leftToLoad` has no positive-count entries, but it does not remove stale entries for the pawn just unloaded.
- The unload cleanup also did not reset transporter `groupID` after the last loaded pawn left, leaving completed transporter group state behind.
- Historical cutover notes record the same underlying symptom: unloaded pawns can retain `LordJob_LoadAndEnterTransporters` with `AllowSatisfyLongNeeds=false` after ordinary CrewBay unload.
- The first follow-up fix still allowed a two-colonist repro where one pawn remained blocked, pointing to pawn-lord membership in addition to queue/group cleanup.
- A new repro shows that a pawn drafted while entering the cockpit can remain blocked after the queued load sequence is cleared, because clear-queue cleanup did not have pawn-specific job/lord cleanup.
- Already-blocked pawns from saves made before this fix may no longer be present in `leftToLoad`, so queue-entry based cleanup alone cannot discover them.

## Decision Log

- Keep the fix inside `VanillaTransporterAdapter` because that is the cargo backend boundary that owns vanilla transporter state.
- Remove only the just-unloaded pawn from pending load queues; do not clear the whole queue, since other pawns may still be legitimately loading.
- Reset transporter group ids only when no loaded contents remain, mirroring the existing queue-cancel cleanup behavior.
- Interrupt only the unloaded pawn's current job when that job targets this shuttle's transporter group; do not clear arbitrary jobs after unload.
- Use `Lord.Notify_PawnLost(... ForcedToJoinOtherLord)` only for the just-unloaded pawn when its current lord toil is restrictive; this releases the stale loading lord membership without tearing down other legitimate pending loaders.
- For clear/cancel queue recovery, collect pending pawns before clearing `leftToLoad`; after the queue mutation, release only those pawns instead of scanning unrelated colonists.
- For old stuck pawns, scan only same-map free colonists during explicit queue clear, and only collect pawns whose current job targets this shuttle's transporter group or whose restrictive lord job type is transporter-related.

## Outcome / Handoff

- Current state: follow-up implemented after user reproduced a draft-while-entering case where clearing the queued load sequence left the pawn unable to re-board, plus a legacy recovery path for pawns already blocked by older builds.
- Verification: `git diff --check -- Source\Cargo\VanillaTransporterAdapter.cs plans\COCKPIT_BOARDING_QUICK_UNLOAD_RECOVERY_EXECPLAN.md` passed with the existing LF/CRLF warning only; `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Next step: manual in-game check: load the updated build, select the affected shuttle, click clear queued load once, undraft if needed, then right-click re-boarding the same pawn.
