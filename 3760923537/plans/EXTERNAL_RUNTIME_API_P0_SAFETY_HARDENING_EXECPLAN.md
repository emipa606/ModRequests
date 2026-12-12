# External Runtime API P0 Safety Hardening

## Purpose / Big Picture

Harden the third-party external runtime SDK before the API surface widens. This task fixes P0 safety issues around reserved runtime state keys, external runtime schema migration, and stable read models exposing live Verse references.

The expected outcome is that third-party runtime systems can keep their own state and read safe host/occupant snapshots, while internal shuttle metadata remains protected and schema upgrades fail closed without destroying saved values.

## Scope

- Add an authoritative reserved-key policy for external runtime state keys.
- Reject third-party writes/removes/clear operations against reserved keys, while keeping internal system writes available.
- Replace normal schema-mismatch reset behavior with a real `Migrate(context, loadedSchemaVersion)` path.
- Preserve saved external values on migration success/failure/future-schema cases unless third-party migration deliberately changes them.
- Mark stable live Verse read-model references as obsolete unsafe compatibility references.
- Add safe snapshot/handle-style fields to external host and occupant read models.
- Keep diagnostics narrow and useful for rejected reserved-key operations and migrations.

## Non-Goals

- Do not add cargo transaction APIs.
- Do not add launch, flight, arrival, or participant hook expansion.
- Do not add generic capability/profile tag systems.
- Do not add declarative UI systems.
- Do not add combat, power, cargo, occupant, pawn, or live-mutation services.
- Do not change gameplay balance or module Def XML semantics.
- Do not rewrite the external runtime architecture wholesale.
- Do not move large folders or canonicalize namespaces.
- Do not remove existing public SDK methods unless absolutely necessary.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
- User PR request: `SDK-P0-01: External Runtime API P0 Safety Hardening`

## Architecture Constraints

- Third-party extensions cannot directly write core state.
- External runtime state buckets remain owned by runtime state, not profile or assembly state.
- Internal shuttle metadata may use reserved keys; public third-party state APIs must not mutate those keys.
- Runtime migration must preserve saved values and fail closed.
- Stable read models should expose snapshot values for SDK consumers; retained live Verse references are unsafe compatibility surface only.
- No cargo, holder transfer, launch transaction, rollback, recovery, or save root schema changes are in scope.

## Touched Files

Expected files:

- `Source/API/Runtime/IShuttleExternalRuntimeStateReader.cs`: SDK read API comments if needed.
- `Source/API/Runtime/IShuttleExternalRuntimeStateStore.cs`: add non-breaking Try APIs and comments.
- `Source/API/Runtime/NullShuttleExternalRuntimeStateStore.cs`: implement new Try APIs.
- `Source/API/Runtime/ShuttleExternalHostReadModels.cs`: add safe host snapshot fields and obsolete unsafe live references.
- `Source/API/Runtime/ShuttleExternalOccupantReadModels.cs`: add safe occupant snapshot fields and obsolete unsafe live reference.
- `Source/Runtime/Modules/External/ExternalRuntimeStateKeys.cs`: reserved-key policy home.
- `Source/Runtime/Modules/External/ExternalRuntimeStateStore.cs`: enforce public reserved-key policy and add internal-only system write path.
- `Source/Runtime/Modules/External/ExternalRuntimeStateReader.cs`: preserve read behavior.
- `Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs`: migration/failure support if existing state flags need extension.
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`: replace schema reset path with migration path.
- `Source/Runtime/Modules/External/ExternalRuntimeContextFactory.cs`: ensure migration uses normal context.
- `Source/Runtime/Modules/External/ShuttleExternalHostReadPort.cs`: populate host snapshot fields.
- `Source/Runtime/Modules/External/ShuttleExternalOccupantReadPort.cs`: populate occupant snapshot fields.
- `Source/Runtime/Modules/External/ExternalRuntimeDiagnostics.cs`: narrow migration/rejection diagnostics if applicable.
- `Source/Commands/External/SetExternalRuntimeEnabledCommandHandler.cs`: keep internal enabled key updates working through internal-only path.
- `Source/CMC_Shuttle_Extension.csproj`: add any new `.cs` compile includes.

## Migration / Save-Load Risk

This task changes external runtime state migration behavior. It should not add or rename root Scribe labels. Existing external user values and system keys must survive load and migration. Invalid user keys should continue to be sanitized as before. Future schema states and migration failures must preserve saved values and block runtime calls safely.

## Implementation Plan / Milestones

### Milestone 1: Audit Current External Runtime API

- Action: Read current public SDK interfaces, runtime state bucket, adapter migration path, diagnostics, and host/occupant read ports.
- Verification: Identify exact write paths for public state calls and internal system key updates.

### Milestone 2: Reserved Key Enforcement

- Action: Add reserved-key policy for `__ct.`; reject public `Set*`, `Remove`, and `Clear` against reserved keys. Add Try APIs without breaking existing void APIs. Keep internal system write/remove available.
- Verification: Search for all store call sites and confirm runtime enabled key updates use internal-only path.

### Milestone 3: Real Schema Migration

- Action: Replace normal schema reset on mismatch with migrate/fail-closed path. Migration success sets schema to target; failure and future schema preserve values and block runtime calls.
- Verification: Search confirms no normal preparation/launch path calls schema reset and no normal mismatch logs mention dev-stage reset.

### Milestone 4: Stable Safe Read Models

- Action: Add host/occupant snapshot fields and mark old live Verse references obsolete unsafe compatibility fields.
- Verification: Read ports populate new fields; no internal code starts depending on unsafe live properties.

### Milestone 5: Validation

- Action: Run build, whitespace check, and required search checks.
- Verification: Build passes and grep checks show forbidden scope was not added.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Search checks:

```powershell
rg "LegacyBridge" Source
rg "UI/V2|UI\.V2" Source
rg "ResetForSchemaChange|ResetStateForSchemaChange|dev-stage schema reset" Source\Runtime\Modules\External
rg "cargo transaction|launch participant|declarative UI|pawn service|combat provider" Source\API Source\Runtime\Modules\External
```

## Manual Test Matrix

Not required for holder/cargo/launch transfer behavior; this task does not change holder transfer, cargo transfer, launch handoff, rollback, arrival, or recovery. Static/manual validation should cover:

- Public state store rejects `__ct.runtime.enabled` write/remove.
- Internal enabled command still updates `__ct.runtime.enabled`.
- Public `Clear()` preserves system keys and removes user keys.
- Load sanitization preserves valid system keys and removes invalid/excess user values.
- Schema upgrade calls `Migrate` and preserves values.
- Migration exception marks failure and preserves values.
- Future schema blocks runtime safely and preserves values.
- Host and occupant DTOs expose safe snapshot fields.
- Old live `Pawn` / `Thing` / `Map` properties are obsolete unsafe compatibility references.

## Progress

- [x] Created ExecPlan.
- [x] Audited current external runtime code.
- [x] Implemented reserved key policy.
- [x] Implemented real schema migration.
- [x] Added safe snapshot read-model fields.
- [x] Ran validation.

## Surprises & Discoveries

- Adding members directly to `IShuttleExternalRuntimeStateStore` would break third-party implementations, so the non-throwing write/remove APIs were added through the optional `IShuttleExternalRuntimeStateTryStore` interface.
- Existing host and occupant read models already carried useful snapshot fields, so this task only needed to mark legacy live Verse references obsolete and add explicit unsafe aliases instead of changing constructor contracts.

## Decision Log

- Keep this task strictly P0: no new cargo/launch/pawn services or broader capability APIs.
- Reserve all `__ct.` external runtime state keys for internal shuttle metadata.
- Public third-party store operations reject reserved-key writes/removes and clear only user values; internal code uses system-only helpers for `__ct.runtime.enabled`.
- Normal runtime preparation now calls `Migrate(context, loadedSchemaVersion)` on schema upgrades. Migration failures and future-schema states preserve saved values, mark failure, and block later runtime calls.
- Retained legacy `Pawn`, `Thing`, and `Map` DTO properties for source compatibility, but marked them obsolete unsafe compatibility references and exposed explicit `UnsafeLive*` aliases.

## Outcome / Handoff

- Current state: P0 hardening implemented.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check` passed; Git reported only existing LF-to-CRLF working-copy warnings.
  - `rg "LegacyBridge" Source` returned no matches.
  - `rg "UI/V2|UI\.V2" Source` returned no matches.
  - `rg "ResetForSchemaChange|ResetStateForSchemaChange|dev-stage schema reset" Source\Runtime\Modules\External` returned no matches.
  - `rg "cargo transaction|launch participant|declarative UI|pawn service|combat provider" Source\API Source\Runtime\Modules\External` returned no matches.
- Runtime package note: the Release build updated `Assemblies/CeleTech_Shuttle.dll`.
- Deferred work: any P1/P2 SDK expansion, cargo/launch hooks, declarative UI, pawn/live mutation service, or gameplay capability API remains out of scope.

## SDK-P0-02 Closeout Audit

### Worktree Isolation Note

- `git status --short` at audit start showed pre-existing dirty files outside this PR scope, including `About/About.xml`, cargo/UI performance files, `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs`, handoff/package helper files, and earlier cargo/AutoWorkTable plans.
- This audit did not revert or edit those unrelated files.
- This audit intentionally stayed inside External Runtime API/state closeout files plus this ExecPlan and the normal Release build output DLL.

### Files Intentionally Changed

- `Source/API/Runtime/IShuttleExternalRuntimeStateStore.cs`
- `Source/API/Runtime/NullShuttleExternalRuntimeStateStore.cs`
- `Source/Runtime/Modules/External/ExternalRuntimeStateStore.cs`
- `Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs`
- `plans/EXTERNAL_RUNTIME_API_P0_SAFETY_HARDENING_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll` was refreshed by the Release build.

### Reserved Key Audit Result

- Pass with one tiny P0 closeout fix.
- `ExternalRuntimeStateKeys.ReservedPrefix` remains the single authoritative reserved prefix for `__ct.` keys.
- Public third-party `SetString`, `SetInt`, `SetFloat`, `SetBool`, `Remove`, and `Clear` cannot mutate reserved `__ct.*` values. `Clear()` removes only user keys.
- Internal runtime-enabled updates still use `ExternalRuntimeStateUtility.SetRuntimeEnabled()` and `SetSystemRaw()`, so `__ct.runtime.enabled` remains compatible.
- Load sanitization preserves valid system keys, keeps user values capped, and still removes invalid/excess user entries.
- Tiny bugfix: added optional `IShuttleExternalRuntimeStateTryStoreWithReasons` so callers can receive concise rejection reasons without changing the old void APIs or the bool-only try interface.
- Tiny bugfix: bounded rejected-write logging by runtime/owner/failure reason instead of runtime/key/failure reason, preventing dynamic rejected keys from producing per-frame log spam.

### Migration Audit Result

- Pass.
- Matching schema returns without migration.
- Older schema calls `Migrate(context, loadedSchemaVersion)` through normal runtime preparation.
- Successful migration sets the state schema to the target version and preserves values unless the external system intentionally changes them through the state store.
- Migration exceptions preserve values, mark `migrationFailed`, record last failure information, log once, and block later runtime calls.
- Future schema preserves values, marks migration failure, logs once, and blocks runtime calls.
- `Tick`, `Reconcile`, power/mass collection, install/remove/arrival callbacks, removal validation, and launch callbacks cannot proceed when the state has a runtime failure or is unprepared.
- Launch validation and launch-success callback paths use `IsStatePreparedForExternalCall()` and do not reset schema.
- `DevSchemaResetState()` is retained only as an explicit DevMode reset helper and is not called by normal schema mismatch handling.

### Live Reference / Snapshot Audit Result

- Pass.
- Old live `Pawn`, `Thing`, and `Map` properties remain source-compatible and are marked obsolete with unsafe-reference warnings.
- Explicit `UnsafeLivePawn`, `UnsafeLiveShuttleHost`, and `UnsafeLiveMap` properties exist.
- Host and occupant read ports populate stable identity/status snapshot fields such as thing IDs, def names, labels, faction def names, map/tile/position/rotation, occupied/adjacent cells, occupant role/source, and serviceability flags.
- Internal code does not consume the obsolete DTO live properties; read ports use the host object they already own.
- XML comments state that live references are unsafe compatibility references and should not be mutated by third-party systems.

### Diagnostics Audit Result

- Pass.
- Runtime state diagnostics include `initializationFailed`, `migrationFailed`, `runtimeExecutionFailed`, and `lastFailure`.
- Diagnostics expose copied/debug string output, not mutable backing state.
- Migration/failure logs are WarningOnce/ErrorOnce and rejected write logs are now bounded by runtime/owner/failure reason.
- No broad compatibility center or P1/P2 diagnostics framework was introduced.

### Backward Compatibility Result

- Pass.
- Existing third-party source using old void state store APIs still compiles and now routes through reserved-key safety.
- Existing third-party source using the bool-only `IShuttleExternalRuntimeStateTryStore` remains source-compatible.
- New reason-returning APIs are on a second optional interface to avoid breaking implementations of the bool-only try interface.
- Existing third-party source using old live DTO properties still compiles with obsolete warnings instead of errors.
- Existing saved external runtime values are not destroyed by schema mismatch or load sanitization; valid `__ct.runtime.enabled` values remain compatible.
- No public API was removed.

### Build Result

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

### Search / Grep Result

- `rg "LegacyBridge" Source` returned no matches.
- `rg "UI/V2|UI\.V2" Source` returned no matches.
- `rg "ResetForSchemaChange|ResetStateForSchemaChange|dev-stage schema reset" Source\Runtime\Modules\External` returned no matches.
- `rg "cargo transaction|launch participant|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system" Source\API Source\Runtime\Modules\External` returned no matches.
- Existing test search found content validation/manual checklist assets but no suitable NUnit/xUnit/MSTest-style test project for focused External Runtime unit tests, so no new test framework was added.

### Tiny P0 Bugfixes Made

- Added `IShuttleExternalRuntimeStateTryStoreWithReasons` and implemented it in the real and null state stores.
- Changed rejected state write warning hashes so repeated rejected writes with changing keys are still bounded.

### Explicit Deferred List

- SDK-P1 read snapshots/discovery.
- Cargo transaction API.
- Launch/flight/arrival hooks.
- Pawn service.
- Declarative UI.
- Combat/power expansion.
- Capability/tag system.
