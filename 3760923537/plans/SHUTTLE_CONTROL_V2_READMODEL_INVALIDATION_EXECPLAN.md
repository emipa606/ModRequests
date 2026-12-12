# Shuttle Control V2 Read Model Invalidation

## Purpose / Big Picture

Fix stale UI caches in the Modular Shuttle V2 control window without coupling controller/runtime state to UI dialogs. Player-visible shuttle control pages should refresh after successful UI commands and after relevant research changes, and heavy cached read models should honor dirty flags instead of returning old data.

## Scope

- Fix `ShuttleControlV2ReadModelCache` cargo and weapon heavy-cache dirty behavior.
- Add a UI-layer command executor wrapper that marks the current control window read-model cache dirty after successful commands.
- Add a research fingerprint provider and a small UI invalidation tracker for research-completion-driven refreshes.
- Refresh segment install dialog candidate lists when research state changes while the dialog is open.
- Check shuttle research XML for description/prerequisite mismatch and report the result.

## Non-Goals

- Do not make `ShuttleController` reference UI, dialogs, page renderers, or read-model caches.
- Do not make UI consume or clear `ShuttleAssemblyState` dirty flags.
- Do not add per-router duplicated success callbacks for this bug.
- Do not rebuild all read models every tick or every repaint.
- Do not add global mutable UI window registries or a broad UI refresh manager.
- Do not treat `Cinematic` or visual quality as unlock logic.
- Do not change holder transfer, cargo transfer, launch, rollback, recovery, or save/load schema.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User request for V2 stale read-model cache repair.

## Architecture Constraints

- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` remain separate.
- UI reads through read models/read ports and writes through commands.
- The command wrapper is UI-layer only and depends only on `IShuttleCommandExecutor` plus an `Action`.
- Research tracking only computes fingerprints and requests UI cache invalidation; it does not mutate research or build install candidates itself.
- Read-model cache rebuild policy remains local to `ShuttleControlV2ReadModelCache`.

## Touched Files

- `Source/UI/V2/ShuttleControlV2ReadModelCache.cs`: fix dirty-cache refresh gates.
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`: wire command invalidation and research invalidation before model reads.
- `Source/Core/CompModularShuttleCore.cs`: route quick-action modal/passenger-unload commands through the same invalidating wrapper with a no-op callback because no parent control-window cache exists.
- `Source/UI/V2/ShuttleControlV2InvalidatingCommandExecutor.cs`: new UI command wrapper.
- `Source/UI/V2/ShuttleResearchFingerprintProvider.cs`: new relevant research fingerprint provider.
- `Source/UI/V2/ShuttleControlV2ResearchInvalidationTracker.cs`: new window-local tracker.
- `Source/UI/V2/ShuttleControlV2PageRenderer.cs`: pass research fingerprint and wrapped command executor to page action routers.
- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`: open provider-backed segment/module selection dialogs and refresh them on research or active construction fingerprint changes.
- `Source/UI/V2/Dialog_ShuttleSegmentSelectionV2.cs`: allow provider-backed candidate refresh on research changes.
- `Source/UI/V2/Dialog_ShuttleModuleSelectionV2.cs`: allow provider-backed candidate refresh on research changes.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new `.cs` files.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build.
- `plans/SHUTTLE_CONTROL_V2_READMODEL_INVALIDATION_EXECPLAN.md`: task plan and verification record.
- `Defs/Research/Research_ShuttleCore.xml`: inspected for research description mismatch; not modified.
- `Defs/ModularShuttle/Assembly/Assembly_ShuttleSegments.xml`: inspected for segment prerequisite mismatch; not modified.

## Migration / Save-Load Risk

No save/load risk. This task does not add Scribe labels, persisted fields, Def names, runtime buckets, world-object payload data, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1: Inspect Existing Call Chain

- Action: read V2 dialog, page renderer, action routers, unload dialog, selection dialog, command executor signatures, research Def classes, and XML research prerequisites.
- Verification: confirm exact interfaces and fields before editing.

### Milestone 2: Repair ReadModelCache Dirty Gates

- Action: ensure cargo and weapon cached models refresh when dirty at safe UI refresh points even if `heavyAllowed == false`, while preserving heavy interval refresh behavior when not dirty.
- Verification: build and review diff for no per-frame heavy rebuild.

### Milestone 3: Add UI Command Invalidation

- Action: add the invalidating command executor and pass it to UI command paths from the current control window.
- Verification: successful UI commands call `readModelCache.MarkDirty()` through the wrapper without changing message behavior.

### Milestone 4: Add Research Invalidation

- Action: add a provider/tracker pair and check it before control model reads; update segment selection dialog to refresh candidates when research fingerprint changes.
- Verification: research completion changes cause dirty marking and open candidate dialogs can recalculate models.

### Milestone 5: Validate And Handoff

- Action: run whitespace/build validation, update this plan, and report XML mismatch findings.
- Verification: `git diff --check` and Release build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Created ExecPlan for V2 read-model invalidation task.
- [x] Milestone 1: inspect existing call chain.
- [x] Milestone 2: repair read-model dirty gates.
- [x] Milestone 3: add UI command invalidation.
- [x] Milestone 4: add research invalidation and candidate refresh.
- [x] Milestone 5: validate and handoff.
- [x] Follow-up audit: confirmed new `.cs` files are explicitly compiled, all V2 page routers receive the wrapped executor, and quick-action modal/unload entry points now also go through the wrapper.

## Surprises & Discoveries

- `Dialog_ShuttlePassengerUnloadSelector` executes through `ShuttleControlV2CrewMedicalActionRouter`, which uses the command executor supplied by the parent page; the invalidating command wrapper covers successful unloads without an extra dialog callback.
- Quick action cargo/load/launch and passenger unload entry points construct UI launchers outside an open control window, so they now use the invalidating wrapper with a no-op callback. There is no current `readModelCache` to mark in that path.
- Delayed pawn/job completions are outside the UI command wrapper. Assembly construction/removal job progress is expected to be picked up by the light control-model refresh interval, but cargo snapshot changes from delayed hauling/loading jobs may still wait for an explicit UI dirty event or cargo-page refresh path; this was recorded rather than hidden with per-frame heavy snapshot rebuilds.
- Both segment and module install dialogs stored one-time candidate lists. Both now have provider-backed constructors that refresh when the shuttle research fingerprint or active construction fingerprint changes.
- `CT_Shuttle_ModularAirframe` says it unlocks a basic cargo segment, while `CT_Shuttle_CargoSegment` is gated by `CT_Shuttle_CargoBayEngineering`. This was not changed because the balance/design intent is not clear from the task.

## Decision Log

- Chose a window-local command wrapper and research tracker rather than controller-driven UI invalidation to preserve controller/UI separation.
- Kept existing cargo/defense page-specific success callbacks because they also handle local page cache invalidation; the new command wrapper covers the general read-model cache.
- Did not add controller revision or any `AssemblyState` dirty-flag polling because command invalidation plus research fingerprinting addresses the reported stale UI paths while preserving state-layer boundaries.
- Did not change XML research balance; report the mismatch for a product decision instead.
- Did not add a special callback to passenger unload dialogs because parent-window usage is command-routed through the wrapped executor; quick-action usage has no parent window cache.

## Outcome / Handoff

- Current state: implementation complete.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed with existing LF-to-CRLF warnings only.
- Next step: manual in-game check for research completion refresh, open install dialog refresh, and successful unload refresh. This environment cannot drive RimWorld UI, so those remain manual runtime checks.
