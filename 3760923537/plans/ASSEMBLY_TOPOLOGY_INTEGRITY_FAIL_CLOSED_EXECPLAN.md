# Assembly Topology Integrity Fail Closed

## Purpose / Big Picture

Replace unsafe AssemblyState duplicate instance ID auto-repair with integrity detection. Corrupt topology must be detected, reported, and blocked from topology mutation instead of rewriting segment/module IDs that may leave stale slot, runtime, cargo, or transfer references.

## Scope

- Add a transient AssemblyState integrity report and validator.
- Detect duplicate/missing/mismatched segment and module topology references.
- Stop auto-generating replacement IDs for duplicate saved segment/module IDs.
- Fail closed in `ShuttleAssemblyMutationGuard` when topology integrity is blocking.
- Surface a translated current/launch issue for corrupted topology.
- Add English and ChineseSimplified translation keys.

## Non-Goals

- Do not preserve corrupted saves or migrate old broken data.
- Do not mutate runtime, cargo, holder transfer, occupancy, launch, or module runtime references.
- Do not change public API, balance, VFX, UI polish, or assembly work-order behavior beyond corruption blocking.
- Do not make `ShuttleProfile` persistent or move topology truth out of `AssemblyState`.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`

## Architecture Constraints

- `AssemblyState` remains durable topology truth.
- The integrity report is transient and not Scribed.
- Topology mutation remains behind command/service/guard boundaries.
- Runtime/cargo/transfer state is not rewritten to repair assembly corruption.
- UI/read models should degrade enough to show a blocking issue instead of throwing.

## Touched Files

- `Source/AssemblyState/Integrity/*.cs`: new issue/report/validator.
- `Source/AssemblyState/ShuttleAssemblyState.cs`: remove duplicate ID repair and hold transient integrity report.
- `Source/Runtime/AssemblyMutation/ShuttleAssemblyMutationGuard.cs`: block topology mutation on integrity failure.
- `Source/UI/V2/Issues/*` and/or `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`: surface translated diagnostics.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: new keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: new keys.
- `Source/CMC_Shuttle_Extension.csproj`: compile includes for new files.

## Migration / Save-Load Risk

This changes post-load behavior for corrupted development saves only. No new persisted fields or Scribe labels are added. Duplicate/malformed topology is no longer auto-repaired; it is detected and blocks unsafe operations.

## Implementation Plan / Milestones

### Milestone 1

- Action: Inspect existing `ShuttleAssemblyState` initialization and index rebuild logic.
- Verification: Identify and remove duplicate ID reassignment paths only.

### Milestone 2

- Action: Add integrity issue/report/validator and wire it into index rebuild/initialization as transient state.
- Verification: Grep confirms duplicate IDs are no longer repaired by allocating replacement IDs.

### Milestone 3

- Action: Block topology mutation through `ShuttleAssemblyMutationGuard`.
- Verification: Guard returns `CT_Shuttle_Command_AssemblyTopologyCorrupted`.

### Milestone 4

- Action: Surface translated issue/diagnostic and add localization.
- Verification: Build and content validation pass.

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

- Load or construct a valid shuttle state and confirm no integrity issue appears.
- Inject duplicate segment instance IDs and confirm topology mutation is blocked.
- Inject duplicate module instance IDs and confirm topology mutation is blocked.
- Inject missing slot references and parent/slot mismatches and confirm a translated issue appears.
- Confirm no runtime/cargo/transfer/occupancy state is rewritten.

## Progress

- [x] ExecPlan created.
- [x] Inspect current repair/indexing behavior.
- [x] Add integrity validator/report.
- [x] Wire fail-closed guard and diagnostics.
- [x] Validate build/content.

## Surprises & Discoveries

- `ShuttleAssemblyState.RebuildIndexes()` was reallocating duplicate segment/module instance IDs and marking topology dirty; that path is now removed.
- Valid install paths still allocate fresh IDs through `ShuttleAssemblyMutationController`; the removed behavior only affected unsafe post-load/index repair.
- Follow-up integration found that the exposed integrity properties needed to refresh through dirty indexes themselves, not rely on callers to rebuild first.

## Decision Log

- This task is detection and fail-closed only; no ID remapping or compatibility repair will be kept.
- Duplicate IDs are kept out of lookup caches by keeping the first entry for UI stability, while the full persisted lists are scanned by the integrity validator and marked blocking.
- The player-facing issue is a single translated readiness/current issue; detailed object/reference diagnostics are kept in logs/dev diagnostics.
- `ShuttleAssemblyState.TryGetBlockingIntegrityFailureReason` is now the narrow guard-facing entry point; it refreshes the transient report before returning.

## Outcome / Handoff

- Current state: Implemented.
- Verification: `git diff --check`, Release build, and mod content validation all passed. Follow-up Release build after freshness/guard closure also passed.
- Next step: Manual dev-save injection can verify duplicate segment/module IDs and missing parent references block mutation and launch as expected.
