# BUGFIX-02 SaveLoad And InstanceId Boundary Hardening

## Purpose / Big Picture

Harden persisted modular shuttle assembly state against corrupted or stale save data that can make segment/module instance ID allocation unsafe. The pass is narrow: keep normal gameplay behavior unchanged while preventing allocator wraparound, duplicate IDs, invalid IDs, and stale post-load next-ID counters from silently corrupting AssemblyState.

## Scope

- Inspect assembly save/load, installed segment/module records, controller load synchronization, runtime post-load normalization, and instance ID allocation.
- Prevent `nextSegmentInstanceId` and `nextModuleInstanceId` from wrapping to zero, negative, or duplicate values.
- Detect zero, negative, duplicate, or malformed loaded segment/module instance IDs.
- Normalize loaded next-ID counters so future IDs are greater than the maximum valid loaded ID when that is possible.
- Fail safely on future install attempts if the loaded state cannot allocate another safe ID.

## Non-Goals

- No UI, style, localization, tutorial, or Def XML tuning changes.
- No launch, cargo, holder transfer, rollback, recovery, or world arrival behavior changes.
- No architecture rename, V2/LegacyBridge/fallback UI reference, broad migration registry rewrite, global manager, service, or superclass.
- No persistent profile/read-model cache.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User-provided BUGFIX-02 request.

## Architecture Constraints

- `AssemblyState` remains installed topology and static configuration truth.
- `ShuttleProfile` remains rebuildable and non-persisted.
- `RuntimeState` remains durable runtime truth and owns its own post-load normalization.
- UI continues to write through commands only; this pass does not touch UI.
- Save-load hardening should stay local to existing assembly/controller boundaries.

## Touched Files

- `plans/BUGFIX_02_SAVELOAD_INSTANCE_ID_HARDENING_EXECPLAN.md`: task plan and closeout.
- `Source/AssemblyState/ShuttleAssemblyState.cs`: allocator guards, post-load next-ID normalization, safe ID parsing helpers, exhausted allocator warnings.
- `Source/AssemblyState/ShuttleAssemblyInstanceIDRules.cs`: small ID format/parsing/validation rules.
- `Source/AssemblyState/ShuttleAssemblyInstanceIDAllocator.cs`: small allocator normalization and candidate selection helper.
- `Source/AssemblyState/Integrity/ShuttleAssemblyIntegrityValidator.cs`: blocking invalid ID detection for loaded segments, modules, and slot references.
- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`: mutation/install entry guards for corrupted assembly state and exhausted allocators.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for the new small helper files.
- `Assemblies/CeleTech_Shuttle.dll`: updated Release build output.

## Migration / Save-Load Risk

No new persisted fields are planned unless inspection proves they are necessary. Preferred approach is post-load validation/normalization using existing saved integer ID counters and installed record IDs. Old saves should remain compatible; corrupted saves should fail safe rather than allocate unsafe IDs.

## Implementation Plan / Milestones

### Milestone 1

- Action: Inspect instance ID allocation, installed record save/load, controller post-load synchronization, and runtime normalization.
- Verification: Static review notes in this plan.

### Milestone 2

- Action: Add narrow local hardening for allocator overflow/stale counters and loaded invalid/duplicate IDs, only where inspection shows a real gap.
- Verification: Build plus allocator pattern greps.

### Milestone 3

- Action: Confirm derived state dirtiness, profile cache non-persistence, and runtime post-load normalization behavior.
- Verification: Build, `git diff --check`, V2/Legacy grep.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -c Release
```

```powershell
git diff --check
```

```powershell
rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source
```

```powershell
rg "nextSegmentInstanceId\+\+|nextModuleInstanceId\+\+" Source
```

```powershell
rg "AllocateNextSegment|AllocateNextModule|InstanceId" Source/AssemblyState Source/Core Source/Comps
```

## Manual Test Matrix

Manual RimWorld smoke is not planned unless source inspection finds behavior that cannot be validated statically. If not run, the final response and this plan will say so explicitly.

## Progress

- [x] Created BUGFIX-02 ExecPlan.
- [x] Milestone 1: inspection.
- [x] Milestone 2: narrow hardening if required.
- [x] Milestone 3: validation and closeout.

## Surprises & Discoveries

- Working tree already contains unrelated modified UI, language, world, and plan files from earlier tasks; BUGFIX-02 will not revert or fold them into this scope.
- The requested installed segment/module files are named `ShuttleSegment.cs` and `ShuttleModule.cs` in the current tree.
- `ShuttleController.ExposeData` already persists assembly/runtime state only and resets profile/read-model/runtime sync dirtiness on post-load; `ShuttleProfile` remains non-persisted.
- `CompModularShuttleCore.PostExposeData` already calls `NotifyLoadedFromSave`, and `ShuttleRuntimeState` already runs runtime bucket normalization/migration during `PostLoadInit`.
- Existing integrity validation already detected duplicate IDs and relationship mismatches, but it did not reject malformed, zero, negative, or too-near-`int.MaxValue` instance IDs.
- Automatic repair by renumbering loaded IDs would require rewriting segment slots, module parent IDs, module slot references, and runtime records together. That is not a narrow safe repair, so corrupted IDs are treated as blocking integrity issues.

## Decision Log

- Keep hardening inside existing save/load and assembly mutation boundaries; do not introduce a new manager, service, or superclass.
- Keep saved field types unchanged. `nextSegmentInstanceID` and `nextModuleInstanceID` remain persisted `int` values.
- Use non-persisted allocator-exhausted flags derived during initialization/normalization instead of adding new save fields.
- Reject future installation/replacement mutations when assembly integrity is blocking or an allocator is exhausted.
- Preserve compatibility wrappers `AllocateNextSegmentInstanceID` and `AllocateNextModuleInstanceID`, but route them through the safe `TryAllocate...` paths.
- Follow-up split: move instance ID text rules and allocator scanning/progression out of `ShuttleAssemblyState` into two focused internal helpers, avoiding a new manager/service/superclass.

## Outcome / Handoff

- Current state: BUGFIX-02 implementation complete.
- Super-class follow-up: complete. `ShuttleAssemblyState` now delegates ID parsing/validation to `ShuttleAssemblyInstanceIDRules` and allocator normalization/candidate selection to `ShuttleAssemblyInstanceIDAllocator`.
- Allocator overflow: was possible before through direct persisted-counter increment and stale post-load counters. Allocation now validates candidate space, avoids duplicates, advances counters only after bounds checks, and rejects allocation when too close to `int.MaxValue`.
- Duplicate/invalid loaded IDs: duplicate IDs still flow through existing blocking integrity issues; malformed, zero, negative, and too-near-`int.MaxValue` segment/module IDs and slot references now also become blocking integrity issues. The system logs clear allocator exhaustion warnings and mutation entry points reject unsafe changes.
- Old saves: ordinary saves with positive `segment-N` / `module-N` IDs remain compatible. Stale next-ID counters are advanced to greater than the maximum valid loaded ID. Corrupted saves are not silently repaired by renumbering.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release`: passed, 0 warnings, 0 errors.
  - `git diff --check`: passed with existing CRLF conversion warnings only; no whitespace errors.
  - `rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source`: no matches.
  - `rg "nextSegmentInstanceId\+\+|nextModuleInstanceId\+\+" Source`: no matches.
  - Additional sanity grep `rg "nextSegmentInstanceID\+\+|nextModuleInstanceID\+\+" Source`: no matches.
  - `rg "AllocateNextSegment|AllocateNextModule|InstanceId" Source/AssemblyState Source/Core Source/Comps`: only safe allocator wrappers and mutation-controller `TryAllocate...` call sites matched for BUGFIX-02.
  - Follow-up `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release`: passed, 0 warnings, 0 errors after the helper split.
  - Follow-up `rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source`: no matches.
  - Follow-up `rg "nextSegmentInstanceId\+\+|nextModuleInstanceId\+\+|nextSegmentInstanceID\+\+|nextModuleInstanceID\+\+" Source`: no matches.
- Manual RimWorld smoke: not run.
