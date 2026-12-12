# External SDK P1 Cargo Transaction Diagnostics ExecPlan

## Purpose / Big Picture

Add read-only Dev-audit diagnostics for the existing External SDK cargo transaction surfaces. This PR tracks quote consume, consume, quote deposit, and deposit attempts through bounded copied records so third-party modders can diagnose SDK usage without gaining new cargo mutation power.

The outcome is SDK API version `1.5.1`, a feature key for cargo transaction diagnostics, optional diagnostics provider discovery, and a non-persistent internal recorder. Existing cargo behavior must remain unchanged.

## Scope

- Add public copied diagnostics DTOs.
- Add optional cargo transaction diagnostics provider/host interfaces.
- Add SDK facade helpers for diagnostics provider/snapshot access.
- Add feature/info metadata for cargo transaction diagnostics.
- Add internal bounded non-persistent recorder/provider.
- Instrument existing transaction provider public calls to record exactly one diagnostics row per attempt.
- Update explicit `.csproj` compile includes.
- Refresh `Assemblies/CeleTech_Shuttle.dll` after successful Release build.

## Non-Goals

- No cargo transfer API.
- No durable reserve API.
- No refrigerated consume/deposit/transfer.
- No queued/assigned cargo mutation.
- No blocked cargo mutation.
- No target region selection.
- No live item handles.
- No stuff, quality, hit point, minified/building/pawn/corpse/special item support.
- No launch manifest participant or launch rule provider.
- No pawn, medical, prisoner, mech, UI, combat, shield, weapon, power, job, work, reservation, or assembly placement API.
- No controller, command executor, cargo backend, `ThingOwner`, live `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, or `TransferableOneWay` exposure.
- No gameplay balance change.
- No UI page.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.
- No save/load schema change.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_FOUNDATION_EXECPLAN.md`
- This ExecPlan.

## Architecture Constraints

- Cargo truth remains behind controller/cargo backend boundaries.
- Diagnostics are not gameplay truth.
- Diagnostics are read-only, copied, bounded, and non-persistent.
- Diagnostics may reset across reload/session.
- Public diagnostics DTOs contain only strings, ints, floats, bools, SDK enums, and copied read-only lists.
- Internal recorder stores no live `Thing`, `ThingOwner`, `CompTransporter`, controller, backend, command executor, or manifest references.
- Diagnostics recording must not throw into transaction callers.
- Diagnostics recording must not call cargo read/query builders or mutate cargo.
- Keep implementation split into small DTO/provider/entry/recorder classes, not a transaction super-class.

## Current Worktree Isolation Note

`git status --short` was recorded at the start of this P1-04E implementation. The worktree already contains pre-existing dirty/untracked SDK, Cargo UI, AutoWorkTable, runtime, plan, tool, binary, and source files. This PR must not revert them and must not edit unrelated dirty Cargo/UI/AutoWorkTable files.

Intended P1-04E changes are limited to:

- Public SDK diagnostics DTO/provider/facade/feature/info files.
- Internal external SDK cargo transaction diagnostics recorder/provider/entry files.
- Existing external SDK cargo transaction provider instrumentation.
- `CompModularShuttleCore` optional diagnostics host seam.
- `Source/CMC_Shuttle_Extension.csproj` compile includes.
- This ExecPlan.
- `Assemblies/CeleTech_Shuttle.dll` after successful Release build.

## Touched Files

Expected:

- `Source/API/SDK/ShuttleExternalCargoTransactionDiagnosticsModels.cs`
- `Source/API/SDK/ShuttleExternalSDK.cs`
- `Source/API/SDK/ShuttleExternalSDKProviders.cs`
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`
- `Source/Core/CompModularShuttleCore.cs`
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnosticEntry.cs`
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnosticsRecorder.cs`
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnosticsProvider.cs`
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionProvider.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_DIAGNOSTICS_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll`

## Migration / Save-Load Risk

No Scribe fields, save labels, runtime buckets, or durable diagnostics records are intended. Diagnostics live in a process-local bounded recorder and may be lost across reloads or session reset.

## Implementation Plan / Milestones

### Milestone 1: Public Read-Only Surface

- Add copied diagnostics snapshot/record/failure summary/source summary DTOs.
- Add optional provider/host interfaces.
- Add SDK facade helpers.
- Add feature key, SDK info boolean, and API version `1.5.1`.

### Milestone 2: Internal Recorder

- Add internal copied entry model.
- Add bounded non-persistent recorder with max 128 recent records, max 64 source summaries, bounded source/message/item fields, total counts, per-kind counts, failure distribution, source summaries, revision, truncation flag, and monotonic sequence ids.
- Add read-only diagnostics provider that returns copied snapshots.

### Milestone 3: Instrumentation

- Record one diagnostics entry from each public transaction provider method:
  - `TryQuoteConsume`
  - `TryConsume`
  - `TryQuoteDeposit`
  - `TryDeposit`
- Record after result creation so validator, state gate, planner, executor, exception, and success paths are uniform.
- Swallow recorder exceptions so diagnostics cannot affect transaction results.

### Milestone 4: Validation And Handoff

- Run Release build, diff check, and targeted forbidden-scope searches.
- Record validation, decisions, and outcome here.

## Dev Audit Semantics

- Diagnostics are for debugging and third-party support only.
- Diagnostics are bounded and can drop old recent records.
- Diagnostics may reset across reload/session.
- Diagnostics do not prove current cargo truth; they record SDK transaction attempts/results.
- Diagnostics include copied source trace, item defName, counts, mass, result status, and bounded message.
- Diagnostics help answer which mod called transaction APIs, which operation failed, why it failed, and whether a caller repeatedly submits invalid transactions.

## Bounds And Truncation Policy

- Recent records max: 128.
- Source summary max: 64 source pairs.
- Message max: 512 characters.
- Source fields and item defName max: 128 characters.
- Old recent records are dropped when the ring buffer is full; `RecordsTruncated` becomes true.
- Failure summaries are aggregate counters by SDK failure enum.
- Source summaries are bounded aggregate counters by owner package id and local requester key.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

Search checks:

```powershell
rg -n "LegacyBridge|UI/V2|UI\.V2" Source
```

```powershell
rg -n "TryReserve|CargoReservation|ReserveCargo|ReservationRequest|DurableReserve|TryTransferCargo|ShuttleExternalCargoTransfer" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "leftToLoad|AddToTheToLoadList|CleanUpLoadingVars" Source\Runtime\Modules\External -g "ExternalSDKCargo*Diagnostics*.cs" -g "ExternalSDKCargoTransactionDiagnostic*.cs"
```

```powershell
rg -n "CompShuttleRefrigeratedCargoRegistry|RefrigeratedCargoRecord|TryTransferLoadedCargoToCold|TryTransferColdCargoToLoaded|RefrigeratedCargoLaunch" Source\Runtime\Modules\External -g "ExternalSDKCargo*Diagnostics*.cs" -g "ExternalSDKCargoTransactionDiagnostic*.cs"
```

```powershell
rg -n "using Verse|using RimWorld|\bThingOwner\b|\bThing\b|\bPawn\b|\bMap\b|\bCompTransporter\b|\bThingDef\b|\bThingFilter\b|\bTransferableOneWay\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

```powershell
rg -n "IShuttleExternal.*Launch.*Provider|LaunchRuleProvider|LaunchParticipant|PawnService|DeclarativeUI|CombatProvider|ShieldProvider|PowerLoad|LoadShedding|JobProvider|WorkProvider" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "public .*Controller|public .*CommandExecutor|public .*CargoBackend|TryGet.*Controller|TryGet.*CommandExecutor|TryGet.*CargoBackend" Source\API\SDK Source\Core\CompModularShuttleCore.cs
```

## Manual Test Matrix

No automated SDK test framework is currently known. Manual in-game/dev validation should cover:

- Quote consume records one row.
- Consume success records one row.
- Consume failure records one row.
- Quote deposit records one row.
- Deposit success records one row.
- Deposit failure records one row.
- Repeated invalid calls update failure summaries and source summaries.
- Recent record cap truncates old entries.
- SDK info reports `external.cargo.transaction.diagnostics`.
- Public diagnostics DTOs expose no live Verse/RimWorld refs.

## Progress

- [x] Read P1-04E request.
- [x] Recorded dirty worktree status.
- [x] Reviewed current transaction, deposit, SDK info, health, host, and compile include patterns.
- [x] Implement public diagnostics DTO/provider/feature/version changes.
- [x] Implement internal bounded recorder/provider.
- [x] Instrument transaction provider.
- [x] Update compile includes.
- [x] Run build and search validation.
- [x] Record verification and outcome.

## Decision Log

- Decision: Use an optional diagnostics host/provider seam instead of adding required methods to `IShuttleExternalCargoTransactionProvider`. Reason: preserves source compatibility for existing callers and follows the current optional SDK host pattern.
- Decision: Use a process-local non-persistent recorder. Reason: diagnostics are Dev-audit data, not gameplay truth or save/load state.
- Decision: Keep diagnostics separate from integration health for this PR. Reason: the requested data can be larger than health rows and should remain separately discoverable.
- Decision: Record diagnostics in the four public transaction provider methods after result creation. Reason: this produces exactly one row per SDK attempt and covers validation, state-gate, planner, executor, exception, and success paths uniformly.
- Decision: Store host identity only as a copied `thingID:<id>` string. Reason: Dev audit benefits from host correlation without storing live host/controller references.

## Outcome / Handoff

Current state: Implemented `SDK-P1-04E` cargo transaction diagnostics / Dev audit.

Public SDK additions:

- `ShuttleExternalCargoTransactionDiagnosticsSnapshot`
- `ShuttleExternalCargoTransactionDiagnosticRecord`
- `ShuttleExternalCargoTransactionFailureSummary`
- `ShuttleExternalCargoTransactionSourceSummary`
- `IShuttleExternalCargoTransactionDiagnosticsProvider`
- `IShuttleExternalSDKCargoTransactionDiagnosticsHost`
- `ShuttleExternalSDK.TryGetCargoTransactionDiagnosticsProvider`
- `ShuttleExternalSDK.TryGetCargoTransactionDiagnostics`
- Feature key `external.cargo.transaction.diagnostics`
- SDK info property `ExternalCargoTransactionDiagnosticsAvailable`
- SDK API version `1.5.1`

Internal additions:

- `ExternalSDKCargoTransactionDiagnosticEntry`
- `ExternalSDKCargoTransactionDiagnosticsRecorder`
- `ExternalSDKCargoTransactionDiagnosticsProvider`

Instrumentation:

- `ExternalSDKCargoTransactionProvider.TryQuoteConsume`
- `ExternalSDKCargoTransactionProvider.TryConsume`
- `ExternalSDKCargoTransactionProvider.TryQuoteDeposit`
- `ExternalSDKCargoTransactionProvider.TryDeposit`

Bounds and persistence:

- Recent records max: 128.
- Source summaries max: 64.
- Source/item fields max: 128 chars.
- Message max: 512 chars.
- Recorder is process-local and non-persistent.
- Old recent records are dropped when the cap is reached; aggregate counters continue.

Verification:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors. This refreshed `Assemblies/CeleTech_Shuttle.dll`.
- `git diff --check`: passed with no whitespace errors. Git reported LF/CRLF warnings on pre-existing dirty tracked files.
- `rg -n "LegacyBridge|UI/V2|UI\.V2" Source`: no matches.
- Transfer/reserve API search in `Source\API\SDK` and `Source\Runtime\Modules\External`: no matches.
- Diagnostics queue mutation search: no `leftToLoad`, `AddToTheToLoadList`, or `CleanUpLoadingVars` matches.
- Diagnostics refrigerated mutation search: no refrigerated registry/record/transfer/launch mutation matches.
- Public SDK live type search: no `using Verse`, `using RimWorld`, `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, or `IShuttleCommandExecutor` matches.
- Launch/rule/pawn/UI/combat/shield/power/job provider search: no matches.
- Public controller/backend/command executor exposure search: no matches.
- Diagnostics recorder live-reference/mutation search: no stored `ThingOwner`, live `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, command executor, cargo backend, `Take`, `Destroy`, `TryAdd`, transporter notify, cargo cache invalidation, `ThingMaker`, cargo snapshot builder, or cargo query calls found in the new recorder/provider/entry files.
- Positive implementation check confirmed API version, feature key, provider seam, four instrumentation points, recorder bounds, and csproj compile includes.

No automated SDK test framework pattern was introduced. Static validation and manual test coverage remain recorded in this ExecPlan.

Deferred remains unchanged: transfer API, durable reserve API, refrigerated mutation, queued/assigned mutation, blocked mutation, target region selection, stuff, quality, live item handles, launch/rule/pawn/medical/prisoner/mech/UI/combat/shield/weapon/power/job/work services, and diagnostics UI page.
