# P1 Runtime Safety Hardening ExecPlan

## Goal

Fix P1 runtime/save-safety risks without changing public API shape, save format identity, release packaging, or broad UI/controller architecture.

## Scope

This plan does:

- Replace the broad GameEnder prefix short-circuit with a narrower post-vanilla correction.
- Add bounded external runtime state writes while preserving old save loading.
- Persist and honor external runtime initialize/migrate failure isolation flags.
- Detect duplicate assembly index keys during `ShuttleAssemblyState.RebuildIndexes`.
- Add DevMode-only ShuttleController tick section timing diagnostics.

This plan does not:

- Clean packaging, release, bin/obj, or repository hygiene issues.
- Rework runtime dispatch architecture.
- Change third-party public API contracts.
- Add new UI features or command flows.

## Progress

- 2026-05-14: Started P1 runtime safety hardening.
- 2026-05-14: Changed `GameEnder.CheckOrUpdateGameOver` patch from broad Prefix short-circuit to Postfix correction.
- 2026-05-14: Added external runtime state write limits for new writes and persisted initialize/migrate failure diagnostics.
- 2026-05-14: Updated external runtime adapter to mark initialize/migrate failures and skip later calls without repeated retries.
- 2026-05-14: Added duplicate key detection in `ShuttleAssemblyState.RebuildIndexes`.
- 2026-05-14: Added DevMode-only `ShuttleController.Tick` section profiling with low-frequency logging.
- 2026-05-14: Follow-up patch restored unrelated `CanInstallModuleForUi`/`uiPort` naming, routed `SetSystemRaw` through bounded writes, guarded power/launch external calls against unprepared state, limited launch warning spam, and corrected external UI `RuntimeEnabled` semantics.
- 2026-05-14: Final merge-check patch converted repeated external launch/removal exception logs in the adapter to `ErrorOnce` and removed the remaining exact unwanted install-method spelling from plan text.
- 2026-05-14: Dev-stage hardening changed external runtime state load handling from old-data preservation to active sanitization and changed schema mismatch handling to reset-first reinitialization.
- 2026-05-14: Dev-stage assembly repair now reassigns later duplicate segment/module instance IDs instead of only skipping them in indexes.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- 2026-05-14: Static scans confirm `CheckOrUpdateGameOver` now uses Postfix, external state Scribe fields are present, duplicate index paths use `ContainsKey`/`Add`, and tick profiling section labels are wired.
- 2026-05-14: Follow-up Release build succeeded with 0 warnings and 0 errors.
- 2026-05-14: Static scan confirms no unwanted upper-case install-method or port-local temporary identifiers remain.
- 2026-05-14: Final full-repo `rg` found no unwanted upper-case install-method spelling. Release build succeeded with 0 warnings and 0 errors.
- 2026-05-14: Dev-stage hardening Release build succeeded with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: External state limits apply to new writes/updates only; old loaded oversized data is left intact for compatibility.
- 2026-05-14: Initialize/migrate failures are persisted on the main-mod envelope and block later external runtime calls until a future explicit reset/repair path exists.
- 2026-05-14: Runtime enabled state uses the internal system write path so core enable/disable recovery is not blocked by third-party key-count pressure.
- 2026-05-14: Duplicate assembly index keys keep the first loaded object and skip later duplicates; no destructive save repair is attempted in this P1 pass.
- 2026-05-14: `SetSystemRaw` may bypass only the max key-count limit for core-owned sentinel keys; key shape and value length limits still apply.
- 2026-05-14: Launch-side external hooks do not run initialize/migrate because their contexts are read-only; uninitialized or stale-schema state now fails closed for validation and skips success notification.
- 2026-05-14: During development, external runtime schema mismatch resets the main-mod state envelope values/failure flags and re-runs `Initialize`; default release-style `Migrate` is no longer called.
- 2026-05-14: During development, loaded external state values are sanitized in `PostLoadInit`; invalid/oversized/excess entries are discarded with one warning.
- 2026-05-14: During development, duplicate segment/module instance IDs are repaired by assigning new allocator IDs to later duplicates, marking topology/profile/runtime/read-model dirty, and bumping module dispatch revision.

## Outcome

- P1 runtime safety fixes are implemented for the development-stage contract and build cleanly. Manual in-game validation is still required for GameEnder timing, external schema reset/reinitialization, duplicate-ID repair visibility, and DevMode profiler output.
