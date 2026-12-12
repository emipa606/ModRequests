# External SDK P1 Cargo Transaction Minimal Consume ExecPlan

## Purpose / Big Picture

Implement the first write-capable External SDK cargo surface without opening the broad cargo backend. P1-04B adds only quote/dry-run and immediate consume for normal loaded item cargo. It must exclude queued cargo, blocked cargo, refrigerated cargo, pawns, corpses, launch/holder transfer cargo, and every deposit/transfer/reserve/launch/UI/job/combat surface.

The user-visible outcome for third-party modders is a copied DTO API that can ask, "Could this shuttle consume item def X count Y from currently loaded normal cargo?" and then perform that consume through a narrow provider. The internal outcome is a small validator/gate/planner/executor/diagnostics split, not a cargo transaction super-class.

## Scope

- Add public SDK transaction provider and copied DTOs for quote/consume only.
- Add optional cargo transaction host seam following the cargo read optional host pattern.
- Add internal external-SDK transaction provider, request validator, state gate, loaded-normal-only planner, consume executor, and diagnostics helper.
- Update SDK feature keys, SDK info, and SDK API version from `1.3.1` to `1.4.0`.
- Update explicit `.csproj` compile includes.
- Validate with build, diff check, and targeted search checks.

## Non-Goals

- No cargo deposit API.
- No item creation API.
- No cargo transfer API.
- No durable reserve API.
- No transporter queue mutation.
- No `CompTransporter.leftToLoad` mutation.
- No refrigerated cargo mutation.
- No launch/holder transfer mutation.
- No pawn, corpse, prisoner, medical, mech, job, work, declarative UI, combat, shield, weapon, power, or assembly placement API.
- No broad cargo backend refactor.
- No public controller, command executor, backend, `ThingOwner`, live `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ActiveTransporter`, or manifest exposure.
- No unrelated Cargo/UI/AutoWorkTable edits.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`
- This ExecPlan.

## Architecture Constraints

- Cargo truth remains behind the controller/cargo backend boundary.
- Public SDK types contain only copied primitive/string/enum DTO data.
- Internal transaction code may use Verse/RimWorld live objects only inside internal classes.
- Transaction code must scan normal loaded transporter inner containers only.
- Transaction code must never use SDK read rows as authoritative write handles.
- Transaction code must not touch queued `leftToLoad` or refrigerated records.
- Failure returns structured results; expected caller errors should not spam logs.
- Internal rollback failure should log a bounded error.

## Current Worktree Isolation Note

The worktree already contains pre-existing dirty SDK, Cargo UI, AutoWorkTable, runtime, plan, tool, and binary files. This PR must work with those changes and not revert them.

`git status --short` at start of this P1-04B implementation:

```text
 M About/About.xml
 M Assemblies/CeleTech_Shuttle.dll
 M Source/API/Runtime/IShuttleExternalRuntimeStateStore.cs
 M Source/API/Runtime/NullShuttleExternalRuntimeStateStore.cs
 M Source/API/Runtime/ShuttleExternalHostReadModels.cs
 M Source/API/Runtime/ShuttleExternalOccupantReadModels.cs
 M Source/CMC_Shuttle_Extension.csproj
 M Source/Core/CompModularShuttleCore.cs
 M Source/Core/ShuttleProfile.cs
 M Source/Extensions/ShuttleProfileContributorResolver.cs
 M Source/Profile/Extensions/ShuttleProfileContributionContext.cs
 M Source/Profile/Extensions/ShuttleProfileContributorRegistry.cs
 M Source/Profile/ShuttleModuleProfileContributorRunner.cs
 M Source/Profile/ShuttleProfileBuildContext.cs
 M Source/Profile/ShuttleProfileFinalizer.cs
 M Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs
 M Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs
 M Source/Runtime/Modules/External/ExternalRuntimeDiagnostics.cs
 M Source/Runtime/Modules/External/ExternalRuntimeStateKeys.cs
 M Source/Runtime/Modules/External/ExternalRuntimeStateStore.cs
 M Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs
 M Source/UI/Common/Diagnostics/ShuttleUIProfileSection.cs
 M Source/UI/Common/Diagnostics/ShuttleUIProfiler.cs
 M Source/UI/Common/ShuttleUILayout.cs
 M Source/UI/Common/ShuttleUITooltip.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoHeader.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsConnectionBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsModelBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsPanel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoPage.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionKeyBuilder.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoReadModel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackDetailPanel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackListPanel.cs
 M Source/UI/ShuttleControl/Pages/Cargo/V3CargoText.cs
 M Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBayContentsV3.cs
 M Source/UI/ShuttleControl/Shell/ShuttleUIReadModelHub.cs
?? Docs/HANDOFF_CURRENT_VERSION.md
?? Source/API/SDK/
?? Source/Profile/Extensions/IShuttleExternalProfileExpressionSink.cs
?? Source/Profile/ExternalExpressions/
?? Source/Runtime/Modules/External/ExternalSDKCargoQueryEvaluator.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoReadProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoReadSnapshotBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoRowBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoSummaryBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKHealthProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKHealthReportBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKReadSnapshotBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKReadSnapshotProvider.cs
?? Source/Snapshots.zip
?? plans/AUTO_WORKTABLE_TICK_PERFORMANCE_HOTFIX_EXECPLAN.md
?? plans/CARGO_PAGE_PERFORMANCE_HOTFIX_EXECPLAN.md
?? plans/EXTERNAL_RUNTIME_API_P0_SAFETY_HARDENING_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_READ_QUERY_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md
?? plans/EXTERNAL_SDK_P1_PROFILE_EXPRESSION_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md
?? tools/New-HandoffPackage.ps1
```

## Touched Files

Expected intended changes for this PR:

- `Source/API/SDK/ShuttleExternalCargoTransactionModels.cs`: New copied transaction DTOs/enums.
- `Source/API/SDK/ShuttleExternalSDKProviders.cs`: Add transaction provider and optional host seam.
- `Source/API/SDK/ShuttleExternalSDK.cs`: API version bump and convenience methods.
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`: Quote/consume feature keys.
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`: SDK info booleans for implemented transaction features.
- `Source/Core/CompModularShuttleCore.cs`: Optional cargo transaction host implementation.
- `Source/Core/ShuttleController.Cargo.cs`: Internal cache invalidation seam for successful external SDK cargo consume.
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`: Feature list/info update.
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionProvider.cs`: Public facade.
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionRequestValidator.cs`: Request validation and safe internal `ThingDef` resolution.
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionStateGate.cs`: Host/runtime/transfer safety checks.
- `Source/Runtime/Modules/External/ExternalSDKCargoConsumePlanner.cs`: Loaded-normal-only candidate scan and dry-run plan.
- `Source/Runtime/Modules/External/ExternalSDKCargoConsumeExecutor.cs`: Staged take, rollback, destroy.
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnostics.cs`: Bounded messages/log helpers.
- `Source/Runtime/Modules/External/ExternalSDKCargoConsumePlan.cs`: Internal plan/candidate/taken records.
- `Source/CMC_Shuttle_Extension.csproj`: Explicit compile includes.
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md`: Plan/progress/verification.

## Migration / Save-Load Risk

No save/load schema changes are intended. This PR does not add persisted fields or Scribe labels. Cargo consume mutates existing vanilla loaded cargo holders only when the new SDK consume method is called.

## Implementation Plan / Milestones

### Milestone 1: Public SDK Surface

- Action: Add copied DTOs/enums, transaction provider interface, optional transaction host, SDK convenience methods, feature keys, info properties, and API version `1.4.0`.
- Verification: Public SDK DTO search confirms no live Verse/RimWorld types are exposed.

### Milestone 2: Internal Split

- Action: Add focused provider, validator, state gate, planner, executor, diagnostics, and plan classes.
- Verification: New transaction code has no `leftToLoad` writes and no refrigerated cargo mutation.

### Milestone 3: Host Seam And Compile Includes

- Action: Implement optional host on `CompModularShuttleCore`, update `.csproj` includes.
- Verification: Release build succeeds.

### Milestone 4: Validation And Handoff

- Action: Run build, diff check, and targeted search checks. Record results.
- Verification: This plan and final report list results and deferred items.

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
rg -n "deposit|transfer|reserve|reservation|launch participant|launch rule provider|pawn service|declarative UI|combat provider|shield provider" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "leftToLoad" Source\Runtime\Modules\External\ExternalSDKCargo*Transaction*.cs Source\Runtime\Modules\External\ExternalSDKCargoConsume*.cs
```

```powershell
rg -n "public .*\\b(ThingOwner|Thing|Pawn|Map|CompTransporter|ThingDef|ThingFilter|TransferableOneWay|ShuttleController|IShuttleCommandExecutor)\\b|\\b(ThingOwner|Thing|Pawn|Map|CompTransporter|ThingDef|ThingFilter|TransferableOneWay|ShuttleController|IShuttleCommandExecutor)\\b .*\\{ get;" Source\API\SDK
```

## Manual Test Matrix

No automated test framework is known for this SDK surface. Static/build validation is required. Manual in-game validation should cover:

- Quote succeeds for loaded normal item cargo.
- Quote returns insufficient items for queued-only matching cargo.
- Quote returns insufficient items for refrigerated-only matching cargo.
- Consume succeeds for full stack normal item cargo.
- Consume succeeds for partial stack normal item cargo when exact count is requested and enough stack count exists.
- Consume rejects invalid defName.
- Consume rejects invalid quantity.
- Consume rejects pawns/corpses.
- Consume rejects blocked cargo.
- Consume rejects active holder/launch transfer state.
- Quote performs no mutation.
- Consume rollback leaves no loss/duplication if a staged take failure is injectable.

## Progress

- [x] Read P1-04B request and P1-04A boundary plan.
- [x] Recorded initial dirty worktree status.
- [x] Implement public SDK DTO/provider/feature/version changes.
- [x] Implement internal validator/gate/planner/executor/diagnostics split.
- [x] Update compile includes and build.
- [x] Run diff/search validation.
- [x] Record verification and outcome.

## Surprises & Discoveries

- Existing `ShuttleCargoResourceTransferExecutor` scans refrigerated cargo after regular cargo. P1-04B will not reuse it directly.
- Successful external SDK consume needs the same internal inventory/read-model cache invalidation used by existing cargo resource mutations, so `ShuttleController.Cargo.cs` now exposes that invalidation point internally.

## Decision Log

- Decision: Implement a dedicated loaded-normal-only planner/executor instead of reusing `ShuttleCargoResourceTransferExecutor` directly. Reason: the existing executor can consume refrigerated cargo when normal cargo is insufficient.
- Decision: Use optional host pattern, not required `IShuttleExternalSDKHost` expansion. Reason: cargo transaction is an optional SDK surface like cargo read.

## Outcome / Handoff

- Current state: Implemented minimal quote/consume cargo transaction API for loaded normal cargo only.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors. This refreshed `Assemblies/CeleTech_Shuttle.dll`.
  - `git diff --check`: passed with no whitespace errors. Git reported LF/CRLF warnings on pre-existing dirty tracked files.
  - `rg -n "LegacyBridge|UI/V2|UI\.V2" Source`: no matches.
  - Targeted deposit/transfer/reserve API search in `Source\API\SDK` and `Source\Runtime\Modules\External`: no matches for cargo deposit API, cargo transfer API, durable reserve API, or reservation request types.
  - Targeted queue mutation search in new external SDK cargo transaction files: no `leftToLoad`, `AddToTheToLoadList`, or `CleanUpLoadingVars` matches.
  - Public SDK live type search: no `using Verse`, `using RimWorld`, `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, or `IShuttleCommandExecutor` matches in `Source\API\SDK`.
  - Launch/rule/pawn/UI/combat/shield/power/job provider search: no matching new API surfaces in `Source\API\SDK` or `Source\Runtime\Modules\External`.
  - Public controller/backend/command executor exposure search: no matches.
- Worktree note: `Source\UI\...` and `Source\Runtime\Modules\AutoWorkTable\AutoWorkTableCycleRunner.cs` remain dirty from the pre-existing worktree state; this PR did not intentionally edit them.
- Deferred: deposit, transfer, durable reserve, refrigerated mutation, queued/assigned mutation, blocked mutation, pawn/corpse services, launch participant/rule provider, declarative UI, combat/shield/power/job services.

## SDK-P1-04B-A: Cargo Consume Transaction Correctness Closeout

### Closeout Worktree Note

- `git status --short` was recorded before closeout work. The worktree remained dirty from the existing SDK/Cargo UI/AutoWorkTable/runtime work, with the P1-04B SDK and transaction files still untracked.
- Intended closeout edits were limited to `Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnostics.cs`, this ExecPlan, and the Release DLL refresh from the validation build.
- No unrelated UI, AutoWorkTable, cargo backend, launch, holder transfer, job, combat, shield, weapon, power, or assembly placement files were intentionally edited for P1-04B-A.

### Progress

- [x] Audited public SDK cargo transaction DTO/provider boundary.
- [x] Audited quote path for no mutation.
- [x] Audited planner source scope.
- [x] Audited blocked cargo semantics.
- [x] Audited partial stack behavior.
- [x] Audited staged take and rollback behavior.
- [x] Audited transporter notification behavior.
- [x] Audited state gate strictness.
- [x] Audited cache invalidation behavior.
- [x] Audited diagnostics/result semantics.
- [x] Applied one tiny P1-04B correctness fix for unsanitized request echo on validation-failure/exception result paths.
- [x] Rebuilt Release DLL and reran targeted search validation.

### Audit Findings

- Public API boundary: DTOs expose only copied primitive/string/enum data and copied source DTOs. The public SDK surface has quote/consume only, the transaction host seam remains optional, and the host implementation does not expose controller, backend, command executor, `ThingOwner`, live `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, or `TransferableOneWay`.
- Quote correctness: `TryQuoteConsume` validates, runs the same state gate, builds a fresh plan, and returns from diagnostics without calling the executor. Static search confirmed `Take`, `Destroy`, `Notify_ThingRemoved`, `Notify_ThingAdded`, and cache invalidation calls are confined to `ExternalSDKCargoConsumeExecutor`.
- Planner source scope: the planner resolves current vanilla transporters and scans only `GetDirectlyHeldThings()`. It does not inspect or mutate `leftToLoad`, refrigerated records, launch/holder staging holders, or SDK read rows. Optional category/stuff/quality filters are internal read-only string comparisons.
- Blocked cargo semantics: loaded cargo with no stable accepting active cargo region is intentionally excluded. If matching cargo exists only in blocked form, the result uses `BlockedCargoExcluded`. A null cargo region config or zero active cargo regions remains treated as blocked because the normal cargo snapshot also reports such items with region `-1`, and a zero-region shuttle has no active normal cargo surface.
- Partial stack behavior: partial stack consume is supported through `ThingOwner.Take(thing, takeCount)`. The plan and result count only the intended taken count and mass via `CargoDisplayUtility.GetThingMass(thing, takeCount)`, not the original full stack mass.
- Staged apply and rollback: consume stages every `Take` before any irreversible `Destroy(DestroyMode.Vanish)`. If a candidate disappears, a take fails, or the taken count mismatches the plan, staged takes are rolled back to their original `ThingOwner`. Rollback failure returns `RollbackFailed`; successfully rolled-back partial apply failures return `PartialApplyRejected`.
- Transporter notifications: successful staged takes call `Notify_ThingRemoved` after the take. Rollback calls `Notify_ThingAdded` after `TryAddOrTransfer` succeeds. Quote performs no transporter notifications.
- State gate: the transaction surface rejects missing/destroyed/unmapped hosts, critical damage restrictions, active holder/launch transfer or recovery state, active medical bay local patient transfer, active module removal, and failed external runtime buckets. The external runtime failure block is an intentional conservative rule for this first write-capable SDK surface.
- Cache invalidation: successful consume invalidates cargo inventory/read-model/external mass/AutoWorkTable inventory caches through the controller. Quote and failed consume do not invalidate caches except that rollback restores staged contents before returning.
- Diagnostics/result: expected caller failures return structured results without log spam. Rollback, partial apply, and internal failures log bounded diagnostics. The closeout fix now trims and clamps `BuildFailureFromRequest` result `ItemDefName` and `Source` fields so invalid request or exception paths do not echo unsanitized raw caller strings.

### Decision Log

- Decision: Keep blocked loaded cargo excluded from consume when no active region accepts it. Reason: the cargo page/read snapshot already treats such cargo as blocked, and P1-04B should not create a new backdoor around cargo region policy.
- Decision: Keep the state gate conservative around failed external runtime buckets. Reason: this is the first write-capable SDK surface and can be relaxed later with a narrower, documented policy once transaction ownership grows.
- Decision: Sanitize request echo in diagnostics instead of changing public DTO constructors. Reason: it fixes the concrete correctness bug without expanding the API or touching caller-facing contracts.

### Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors. This refreshed `Assemblies/CeleTech_Shuttle.dll`.
- `git diff --check`: passed with no whitespace errors. Git reported LF/CRLF warnings on existing dirty tracked files.
- `rg -n "LegacyBridge|UI/V2|UI\.V2" Source`: no matches.
- Deposit/transfer/reserve/durable reserve search in `Source\API\SDK` and `Source\Runtime\Modules\External`: no matches.
- Queue mutation search in `ExternalSDKCargo*.cs`: no `leftToLoad`, `AddToTheToLoadList`, or `CleanUpLoadingVars` matches.
- Refrigerated mutation search in `ExternalSDKCargo*.cs`: no refrigerated registry/record/transfer/launch mutation matches.
- Launch/rule/pawn/declarative UI/combat/shield/power/job provider search: no matches.
- Public SDK live type search: no `using Verse`, `using RimWorld`, `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, or `IShuttleCommandExecutor` matches.
- Public controller/backend/command executor exposure search: no matches.
- Mutation call locality search: `Take`, `Destroy`, `Notify_ThingRemoved`, `Notify_ThingAdded`, and `InvalidateCargoInventorySnapshotCaches` appear only in `ExternalSDKCargoConsumeExecutor` among the transaction provider/planner/executor files.

### Outcome

- P1-04B-A closeout is complete.
- The minimal cargo consume transaction API remains quote/consume only for loaded normal cargo.
- The only source fix made during closeout was diagnostics sanitization for invalid request/exception result paths.
- Deferred remains unchanged: deposit, item creation, transfer, durable reserve, queue mutation, refrigerated mutation, launch participant/rule provider, pawn/medical/prisoner/mech services, declarative UI, combat/shield/weapon/power/job/work services, and assembly placement tags require separate future plans.
