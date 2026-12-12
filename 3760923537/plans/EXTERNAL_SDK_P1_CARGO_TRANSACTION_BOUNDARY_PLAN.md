# External SDK P1 Cargo Transaction Boundary Plan

## Purpose / Big Picture

This is a plan/audit-only PR for a future External SDK cargo transaction API. The SDK currently has safe runtime, read snapshot, profile expression, and cargo read/query layers. The next source PR needs a narrow cargo mutation boundary, but cargo is one of the highest-risk systems in the shuttle architecture because normal cargo, queued cargo, refrigerated cargo, launch cargo handoff, holder transfer recovery, and vanilla transporter state all overlap.

The outcome of this PR is a written boundary plan for `SDK-P1-04B`, not source behavior. It documents where cargo truth lives today, which mutation paths already exist, which pieces are safe to reuse behind an internal service, and which exposures must remain forbidden to third-party SDK consumers.

## Summary

- Cargo truth is not owned by the SDK. Normal loaded cargo is owned by vanilla `CompTransporter.innerContainer` behind `IShuttleCargoBackend`.
- Assigned/queued cargo is represented by `CompTransporter.leftToLoad` and must not be consumed by SDK transactions.
- Refrigerated cargo is owned by `CompShuttleRefrigeratedCargoRegistry` and `RefrigeratedCargoRecord.Contents`; it should remain read-only to the SDK until a dedicated refrigerated transaction PR.
- Cargo snapshots and SDK cargo read DTOs are copied read models. They are valid for discovery/query but are not transaction state.
- Existing internal cargo broker operations are the closest implementation candidate, but they still expose live `ThingDef`, `ThingOwner`, predicates over `Thing`, and refrigerated scanning. They need a small wrapper and planner, not direct SDK exposure.
- `SDK-P1-04B` should start with quote/dry-run plus immediate consume from loaded normal cargo only. Deposit, transfer, durable reservation, refrigerated mutation, queued cargo, pawns, corpses, and launch hooks should be deferred.

## Scope

- Inspect the existing cargo, snapshot, runtime, launch transfer, command, UI action, and SDK boundaries.
- Record the current worktree state before this plan is added.
- Document current cargo source-of-truth locations.
- Document existing cargo mutation operations and their risk.
- Define safety principles, forbidden exposures, public API direction, internal service direction, failure model, diagnostics model, rollout phases, and exact next PR scope.
- Add only this plan document.

## Non-Goals

- No C# source changes.
- No new public API types.
- No cargo transaction implementation.
- No item consume/deposit/transfer/reserve implementation.
- No transporter queue mutation.
- No launch manifest participant.
- No launch rule provider.
- No pawn, medical, prisoner, mech, combat, shield, weapon, job, reservation, power, or UI service.
- No controller exposure.
- No command executor exposure.
- No `ThingOwner`, live `Thing`, `Pawn`, `Map`, or `CompTransporter` exposure.
- No gameplay balance changes.
- No AutoWorkTable changes.
- No unrelated cargo/UI edits.
- No broad cargo backend refactor.
- No Release DLL refresh for this docs-only PR.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_PROFILE_EXPRESSION_FOUNDATION_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_READ_QUERY_FOUNDATION_EXECPLAN.md`

## Architecture Constraints

- `AssemblyState` owns installed topology and static per-instance configuration.
- `ShuttleProfile` owns rebuildable derived capability snapshots and must not be persisted.
- `RuntimeState` owns durable live runtime values and runtime system buckets.
- Cargo truth stays behind the cargo backend/controller boundary.
- UI and SDK code read through read models/read ports and write only through narrow commands or services.
- Third-party SDK consumers must use copied DTOs, query expressions, and bounded transaction requests.
- Bridges adapt to RimWorld/Verse systems; they must not own business orchestration.
- Holder transfer, launch transfer, rollback, restore, quarantine, and emergency recovery remain internal owned systems.
- Future implementation should avoid a super class. Split host resolution, request validation, state gates, planning, execution, rollback, and diagnostics into small focused classes.

## Current Worktree Isolation Note

This PR starts from a dirty worktree with many pre-existing unrelated SDK, Cargo UI, AutoWorkTable, runtime, and binary changes. Do not revert them and do not edit them for this PR. The intended change for this PR is only:

- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`

`git status --short` captured before this document was created:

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
?? plans/EXTERNAL_SDK_P1_PROFILE_EXPRESSION_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md
?? tools/New-HandoffPackage.ps1
```

## Current Cargo Source-Of-Truth Audit

| Area | Class/file | State owned | Mutable? | Save-loaded? | Safe for SDK direct use? | Possible transaction backend candidate? | Risk notes |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Normal loaded cargo | `Source/Cargo/VanillaTransporterAdapter.cs`, `CompTransporter.innerContainer`, `IShuttleCargoBackend` | Actual normal loaded items and pawns held by vanilla transporters. | Yes | Yes, through vanilla transporter/container save data. | No | Yes, only through an internal planner/executor wrapper. | Directly touches live `Thing`, `Pawn`, `ThingOwner`, `CompTransporter`, and transporter notifications. |
| Assigned/queued cargo | `Source/Cargo/VanillaTransporterAdapter.cs`, `CompTransporter.leftToLoad` | Pending load selections created by vanilla loading flow. | Yes | Vanilla-managed loading state; treat as live mutable state. | No | No for `P1-04B`. | Queue changes affect lords, hauling jobs, and pending destination records. Must not be consumed by SDK. |
| Blocked cargo | `Source/Cargo/CargoSnapshotBuilder.cs`, `Source/Snapshots/ShuttleCargoSnapshot.cs` | Derived snapshot rows with no active allowed cargo region, commonly represented by `CargoRegionIndex < 0`. | No, derived only | No | Read-only DTOs are safe after copying; source snapshot rows are not direct SDK state. | No | Blocked is a read/evaluation state, not a storage owner. |
| Refrigerated cargo | `Source/Cargo/Refrigerated/CompShuttleRefrigeratedCargoRegistry.cs`, `RefrigeratedCargoRecord.cs` | Cold cargo records and their `ThingOwner<Thing>` contents. | Yes | Yes, records and contents are deep-saved by the registry. | No | Later, only after dedicated refrigerated transaction design. | Has module removal guards, cooling/capacity rules, launch staging, rollback, quarantine, and emergency recovery. |
| Pending load destinations | `ShuttleRuntimeState.PendingLoadDestinations`, `VanillaTransporterCargoBackend.BeginLoading`, `CancelQueuedLoadEntry`, `ClearQueuedLoad` | Destination intent for queued cargo that may auto-route to refrigerated cargo after loading. | Yes | Runtime state is durable. | No | No | Must stay synchronized with `leftToLoad`; partial SDK writes would desync queued load semantics. |
| Cargo mass/capacity | `VanillaTransporterCargoBackend.TryGetLoadedMassKg`, `TryGetQueuedMassKg`, `CargoSnapshotBuilder`, profile capacity values | Derived loaded, queued, cold, medical, and external runtime mass. | No, derived from cargo/profile/runtime | No as a standalone structure | Copied scalar values are safe. | Validation input only | Mass calculations include multiple systems; transactions must use fresh internal checks. |
| Cargo region/filter acceptance | `CargoTransferFilter.cs`, `ShuttleCargoLoadAdmissionResolver`, `ShuttleCargoRegionConfigState` | Admission decisions and region settings. | Region config yes; decisions no | Region config belongs to assembly state and is saved. | Copied read data only | Validation input only | Future deposit/transfer must respect filters; consume should not bypass region policies for blocked cargo. |
| Load dialog/read model | `LoadCargoReadModelBuilder.cs` | Transient UI load options, current queued/loaded summaries, admission data. | No | No | No direct source use; SDK has separate copied DTOs. | No | UI model can contain live/Verse-facing details indirectly. |
| Cargo snapshot | `CargoSnapshotBuilder.cs`, `ShuttleCargoSnapshot.cs` | Transient projection of loaded, assigned, blocked, and refrigerated rows. | No | No | Only after conversion into SDK DTOs. | Query/planning seed only | `DisplayThing` is a transient live `Thing` for UI and must never cross the SDK boundary. |
| Resource query snapshot | `ShuttleCargoResourceQueryService.cs`, `ShuttleCargoInventorySnapshot.cs` | Internal counts by `ThingDef`/defName and source refs for regular and refrigerated cargo. | No, built from current cargo | No | No | Yes as a read/planning reference after scope filtering. | It includes refrigerated sources; P1-04B must restrict or explicitly filter source kinds. |
| Resource broker | `ShuttleCargoResourceBroker.cs` | Internal module service for consume, take to owner, transfer, and deposit. | Yes through methods | It mutates save-loaded cargo owners | No | Yes, with a narrow wrapper and stricter scope. | Existing methods accept `ThingDef`, `ThingOwner`, `ThingFilter`, and predicates over live `Thing`; some destroy immediately. |
| Cold transfer service | `IShuttleCargoColdTransferService`, `ShuttleCargoColdTransferService.cs` | Moves normal loaded cargo into cold cargo and back. | Yes | Mutates saved normal/cold holders | No | Later only | Has rollback/emergency paths but also module, cooling, capacity, and active launch transfer gates. |
| Launch cargo handoff | `Source/Cargo/LaunchCargoTransaction.cs`, `ShuttleController.Launch.cs` | In-flight normal cargo export into active/sent transporters for launch. | Yes during launch | Transient/in-flight with recovery and fallback paths | No | No for cargo SDK transactions | Highest-risk area: rollback/finalize can drop or recover cargo and references active transporters. |
| Holder transfer state | `Source/Comps/CompShuttleHolderLaunchTransferState.cs` | Manifests, staging holders, emergency recovery things, refrigerated launch staging. | Yes | Yes | No | State gate only | Transactions must be blocked when active manifests/staging make cargo ownership unstable. |
| UI command actions | `Source/UI/ShuttleControl/Actions/Cargo/*` | User action wrappers around command executor calls. | No state owned | No | No | No direct SDK use | UI action layer depends on command executor and live UI context; SDK must not receive this. |
| Cargo commands | `Source/Commands/ShuttleCargoCommands.cs`, `ShuttleCargoCommandHandler.cs`, refrigerated command files | Copied command requests for UI-driven mutations. | Yes through handlers | Mutates underlying cargo/config | No | Some validation patterns are reusable internally | Commands route through controller context and may touch live transporter/ThingOwner state. |

Answers to source-of-truth questions:

- Loaded cargo is stored in vanilla transporter inner containers reached through `CompTransporter.GetDirectlyHeldThings()` and `CompTransporter.innerContainer`.
- Assigned/queued cargo is represented by `CompTransporter.leftToLoad`.
- Blocked cargo is a derived snapshot/admission state, not an owner.
- Refrigerated cargo is stored in `CompShuttleRefrigeratedCargoRegistry` records and each record's `ThingOwner<Thing>`.
- Cargo mass/capacity is derived from the current profile, transporters, refrigerated cargo, medical bay patient mass, and external runtime mass.
- Cargo region acceptance/filtering is computed by `CargoTransferFilter`, `ShuttleCargoLoadAdmissionResolver`, and `ShuttleCargoRegionConfigState`.
- `CompTransporter.leftToLoad` participates in load queue display, begin loading, cancel entry, clear queue, and queued mass calculations.
- Launch cargo rows are planned from transporter holders through `LaunchCargoTransaction` and launch-side holder transfer systems; UI cargo rows are built by `CargoSnapshotBuilder`.
- Save-loaded cargo structures include vanilla transporter containers, refrigerated registry records/contents, runtime pending destination records, and holder transfer state.
- Transient/read-model structures include `ShuttleCargoSnapshot`, load cargo read models, external SDK cargo read DTOs, query results, and inventory snapshots.
- Existing rollback behavior exists in launch cargo handoff, holder transfer, refrigerated launch transfer, cold transfer, and staged resource broker operations. Ordinary unload and load queue changes are not full transaction rollback boundaries.
- Existing UI-command-backed mutations are safe for UI use, but not safe for direct SDK reuse without wrappers.
- Direct live state touch points include `VanillaTransporterAdapter`, `LaunchCargoTransaction`, `ShuttleCargoResourceBroker`, `ShuttleCargoResourceTransferExecutor`, `ShuttleCargoColdTransferService`, refrigerated launch transfer services, and holder transfer recovery services.

## Existing Mutation Operation Audit

| Operation | Public/internal entry point | Command handler | Validation policy | Failure path | Live `Thing`? | `ThingOwner`? | `leftToLoad`? | Atomic? | Rollback? | Future SDK wrapper safety |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Load item into shuttle | `ShuttleCargoLoadUIActions` -> `BeginLoadCargoCommand` -> `IShuttleCargoBackend.BeginLoading` -> `VanillaTransporterAdapter.BeginLoading` | `ShuttleCargoCommandHandler.ExecuteBeginLoadCargo` | Transferables, selected count, mass, cargo admission, clean queue option, refrigerated pending destination plan | Structured `ShuttleCommandResult` plus backend `failureReason` | Yes, via transferables | Indirect through transporter loading | Yes | Not a complete transaction | No full rollback; queue/lord setup can be cleared separately | Do not expose in P1-04B. It is a transporter queue mutation with hauling/lord side effects. |
| Unload item from shuttle | `UnloadLoadedCargoEntryCommand` / `UnloadLoadedCargoBayCommand` -> backend -> `VanillaTransporterAdapter.UnloadLoadedCargoEntry/Bay` | `ExecuteUnloadLoadedCargoEntry`, `ExecuteUnloadLoadedCargoBay` | Target identity checks: transporter index, loaded index, thing id, expected defName, count | `ShuttleCommandResult.Failed` with reason | Yes | Yes, drops from inner container | No | Single entry mostly atomic; bay unload can partially apply | No robust multi-entry rollback after map drop | Do not expose first. Needs a dedicated drop transaction and rollback policy. |
| Transfer loaded cargo to refrigerated cargo | `TransferLoadedCargoToRefrigeratedCargoCommand` -> `ShuttleCargoColdTransferService.TryTransferLoadedCargoToCold` | `ShuttleRefrigeratedCargoCommandHandler.ExecuteTransferLoadedCargoToCold` | Module/record existence, cooling/capacity, source identity, active launch transfer block | Command failure reason and cold service failure reason | Yes | Yes | No | Planned with rollback points | Rollback/emergency recovery exists | Defer. Cold cargo has its own module/launch constraints. |
| Transfer refrigerated cargo to loaded cargo | `TransferRefrigeratedCargoToLoadedCargoCommand` -> cold transfer service | `ExecuteTransferColdCargoToLoaded` | Module/record/source identity, destination transporter availability, mass/capacity | Command failure reason | Yes | Yes | No | Planned with rollback points | Rollback/emergency recovery exists | Defer. Requires cold transaction design. |
| Clear queued load | `ClearQueuedLoadCommand` -> backend -> `VanillaTransporterAdapter.ClearPendingLoadQueueOnly` | `ExecuteClearQueuedLoad` | Host/backend availability | Command failure reason | May release pawn/job references | No loaded cargo mutation | Yes | Queue-only mutation | No; intentionally avoids `CleanUpLoadingVars` because that can drop loaded cargo | Do not expose. It mutates vanilla queue/lords. |
| Cancel queued load entry | `CancelQueuedLoadEntryCommand` -> backend -> adapter | `ExecuteCancelQueuedLoadEntry` | Transporter index, queue index, count; sync pending destinations | Command failure reason | May release pawn/job references | No loaded cargo mutation | Yes | Queue-entry mutation | No full rollback | Do not expose. Queue semantics are UI/vanilla-loading only. |
| Cargo bay config changes | `UpdateCargoRegionSettingsCommand`, refrigerated config commands | Cargo and refrigerated command handlers | Region/module config validation; copied settings/filter data | Command failure reason | No for ordinary region config; filters may contain `ThingFilter` internally | No cargo holder mutation | No | Yes for config assignment | Not needed | Not a transaction API. Possible future config API, separate from cargo write. |
| Launch cargo export / manifest build | `ShuttleController.Launch`, `LaunchCargoTransaction.Plan/Commit`, refrigerated launch transfer services | Launch services, not cargo command handler | Preflight, active transporter defs, map, holder transfer participants, manifest checks | Fatal/rollback result types and logs | Yes | Yes | No | Multi-step transaction | Yes, with fatal/unresolved recovery cases | Never expose as cargo transaction. Future launch API must be separate. |
| Launch cargo restore / rollback | `LaunchCargoTransaction.Rollback/Finalize`, holder transfer rollback/restore, refrigerated rollback/restore | Launch/arrival services | Manifest and staging state validation | Rollback/finalize result types, recovery, logs | Yes | Yes | No | Recovery-oriented | Yes, but can be fatal | SDK transactions must be blocked while active launch/holder transfer state exists. |
| Cargo notification from transporter | `NotifyCargoHauledToTransporter` and refrigerated auto-route paths | Internal event path | Runtime cargo destination plan and cold admission | Internal failure/log handling | Yes | Yes | May interact with queued destination state | Event-driven | Depends on cold transfer path | Do not expose. Use as a state gate/input only. |
| Resource broker consume/take/deposit | `ShuttleCargoResourceBroker`, `ShuttleCargoResourceTransferExecutor` | No UI command; internal module service | Cargo logistics, power/internal bus, transporters, requirements, filters, destination owner acceptance | Boolean/result out values, logs on rollback failures | Yes | Yes | No | Some staged paths are rollback-safe; immediate destroy is irreversible after commit | Yes before destroy or during staged transfer; not after explicit destruction | Best candidate behind a new narrow SDK wrapper, after removing live types and restricting source kinds. |
| Refrigerated direct item operations | `ShuttleCargoColdTransferService`, refrigerated registry, refrigerated launch transfer service | Refrigerated command handler and launch services | Module, record, capacity, cooling, manifest, transfer active checks | Failure reasons and recovery logs | Yes | Yes | No | Multi-step with rollback in many paths | Yes, with emergency fallback | Defer until `SDK-P1-04D`. |

## Safe Transaction Principles

1. Third-party SDK consumers must never receive `ThingOwner`.
2. Third-party SDK consumers must never receive live mutable `Thing`.
3. Third-party SDK consumers must never receive `CompTransporter`.
4. Third-party SDK consumers must never receive `ShuttleController`.
5. Third-party SDK consumers must never receive `IShuttleCommandExecutor`.
6. Third-party SDK consumers must request operations through copied DTOs, bounded query predicates, and transaction request DTOs.
7. All mutation requests must return structured success/failure results.
8. All mutation requests must have bounded sizes for row count, requested stack count, and diagnostic payload size.
9. All mutation requests must carry source tracing: owner package id, local system key, optional module instance id, and reason/action key.
10. All mutation requests must be deterministic and main-thread only.
11. Invalid defName/category/stuff/quality strings must fail safely.
12. No request may instantiate arbitrary `Thing` classes or resolve types by arbitrary class name.
13. Item creation or deposit must require explicit internal `ThingDef` resolution and safe construction rules.
14. No transaction may silently destroy items on failure.
15. Failure must not partially consume or duplicate cargo.
16. Transaction operations must be blocked while launch transfer, holder transfer, refrigerated launch staging, cargo transfer, module removal, migration failure, runtime failure, or critical host damage unsafe state is active unless a specific operation is proven safe.
17. Transaction operations must respect cargo capacity, mass, cargo bay filters, and ownership rules.
18. Transaction operations must respect refrigerated/non-refrigerated boundaries.
19. Transaction operations must not bypass forbidden, reserved, pawn, corpse, prisoner, medical patient, or player ownership restrictions.
20. Transaction operations must leave a diagnostic trail without spamming normal logs for expected modder/user errors.

## Forbidden Exposures

Future public SDK cargo transaction APIs must not expose:

- `ThingOwner`, `ThingOwner<Thing>`, or `IThingHolder`.
- Live `Thing`, `Pawn`, `Map`, `CompTransporter`, `ActiveTransporter`, `TransferableOneWay`, or `ThingFilter`.
- `ShuttleController`, `CompModularShuttleCore.Controller`, `IShuttleCommandExecutor`, command handlers, or internal command contexts.
- `ShuttleRuntimeState`, `ShuttleAssemblyState`, cargo backend instances, cold cargo registry records, holder transfer manifests, launch staging holders, or recovery holders.
- Raw transporter indices as an authoritative write target without a fresh internal re-validation step.
- Snapshot `DisplayThing` values.
- Arbitrary class names, reflection type names, or user-provided constructors.

## Proposed Public API Shape

These names are design targets for a future source PR, not implemented by this PR:

- `IShuttleExternalCargoTransactionProvider`
- `IShuttleExternalCargoTransaction`
- `ShuttleExternalCargoTransactionRequest`
- `ShuttleExternalCargoQuoteRequest`
- `ShuttleExternalCargoReservationRequest`
- `ShuttleExternalCargoConsumeRequest`
- `ShuttleExternalCargoDepositRequest`
- `ShuttleExternalCargoTransferRequest`
- `ShuttleExternalCargoTransactionResult`
- `ShuttleExternalCargoFailureReason`
- `ShuttleExternalCargoTransactionSource`

Recommended P1-04B public minimum:

- Add a transaction provider entry point only if it can expose a small non-super interface.
- Include quote/dry-run for loaded normal cargo by safe query/defName.
- Include consume only if the internal implementation stages all takes before irreversible destroy and returns structured failure on every rejected path.
- Do not add public deposit or transfer yet.
- Do not add durable reservations yet unless a real reservation state owner, expiry, save/load policy, and cleanup path exist.

Answers for the next source PR:

1. Should P1-04B include reserve-only first? No durable reserve first. Start with quote/dry-run. A method named reserve should not exist until there is actual reservation ownership, expiry, conflict handling, and save/load policy.
2. Should consume be allowed in the same PR? Yes, but only loaded normal cargo, non-pawn, non-corpse, non-refrigerated, non-queued, with full staged validation before destroy.
3. Should deposit be deferred? Yes. Deposit needs safe `ThingDef` resolution, item creation policy, quality/stuff validation, capacity/filter checks, and anti-duplication tests.
4. Should loaded-to-refrigerated transfer be deferred? Yes. It crosses cold module state, cooling, capacity, launch transfer, and rollback boundaries.
5. Should assigned/queued cargo be excluded from consume? Yes. `leftToLoad` is not owned cargo and has hauling/lord/job semantics.
6. Should blocked cargo be excluded from consume? Yes for the first implementation. Blocked rows indicate current cargo bay policies do not accept them; allowing consume would bypass the same policy layer the UI presents.
7. Should refrigerated cargo be queryable but not mutable first? Yes. Existing cargo read/query can report copied refrigerated data, but transactions should not mutate it yet.
8. Should pawn/corpse cargo be excluded initially? Yes. They need pawn/service-specific policy, medical/prisoner ownership rules, and holder transfer constraints.
9. Should nutrition/medicine/ammo use general item consume or specialized helper later? Start with a general non-pawn item consume by defName/count. Add specialized helpers later only when semantic rules matter.
10. Should transactions operate by `RowId`, by query, or both? P1-04B should operate by query/defName/count using a fresh snapshot. RowId can be accepted only as a hint with revalidation, because row IDs are snapshot-scoped and stale quickly.

## Proposed Internal Service Shape

Do not implement a broad "cargo transaction manager" that owns every operation. The future source PR should split responsibilities:

- `ExternalSDKCargoTransactionProvider`: public-safe facade that validates host availability and delegates to internal services.
- `ExternalSDKCargoTransactionRequestValidator`: checks request shape, bounds, source trace fields, defName strings, quantities, and unsupported flags.
- `ExternalSDKCargoTransactionStateGate`: rejects unsafe host/controller/runtime states, active launch transfer, holder transfer, cargo transfer, migration/runtime failure, missing cargo logistics, and unavailable map/host.
- `ExternalSDKCargoTransactionPlanner`: builds a fresh internal cargo view, matches loaded normal cargo candidates, excludes queued/blocked/refrigerated/pawn/corpse rows, and creates a small operation plan.
- `ExternalSDKCargoTransactionExecutor`: performs the staged take/consume operation using internal cargo services and rollback helpers.
- `ExternalSDKCargoTransactionDiagnostics`: records bounded diagnostics and integration health counters.

Potential code reuse:

- Host/read provider pattern from existing SDK read providers.
- Cargo read/query DTO semantics for safe copied inputs and source trace style.
- `ShuttleCargoResourceQueryService` for internal inventory counts, but with source-kind filtering.
- `ShuttleCargoResourceTransferExecutor` or `ShuttleCargoResourceBroker` for actual takes, but only behind a wrapper that prevents refrigerated source usage and avoids exposing live `ThingOwner` or `ThingDef`.
- Existing broker rollback helpers should guide implementation; avoid calling immediate-destroy methods directly unless all candidates have already been validated and rollback-before-destroy is guaranteed.

New code likely required:

- Public copied request/result DTOs in `Source/API/SDK/`.
- A small failure enum/string model.
- Internal source trace DTO.
- A loaded-normal-only cargo candidate planner.
- A consume executor that stages all taken records before destruction and rolls back before commit on any mismatch.
- Tests or focused validation hooks around partial-stack behavior and rollback.

## Transaction Lifecycle Design

Future lifecycle:

1. SDK caller creates a copied request DTO.
2. Public provider validates request shape and bounds.
3. Provider resolves the SDK host to an internal cargo transaction service without exposing controller/backend instances.
4. Internal service checks host, map, runtime, migration, cargo logistics, power/internal bus, transfer, and launch gates.
5. Internal service builds a fresh safe cargo snapshot or internal inventory view.
6. Planner matches candidate rows by defName/query and count.
7. Planner rejects queued, blocked, refrigerated, pawn, corpse, reserved, unsafe, or unsupported rows.
8. Executor prepares an operation plan against live cargo holders.
9. Executor applies under one internal transaction boundary.
10. Executor verifies affected count, mass delta, and no unresolved taken records.
11. Executor commits or rolls back.
12. Provider returns a copied result with success, failure reason, counts, mass delta, affected defNames, source trace echo, and bounded diagnostics.

Reuse map:

- Steps 1-3 need new SDK facade/request DTOs.
- Step 4 should reuse existing integration health/runtime failure signals and holder transfer state gates.
- Steps 5-7 can reuse cargo read/query concepts but need a live-safe internal planner.
- Steps 8-11 can reuse broker/executor rollback patterns, not direct public broker methods.
- Step 12 can reuse SDK diagnostic/read result style.

## Rollback And Failure Model

Suggested failure reasons:

- `Unavailable`
- `InvalidRequest`
- `InvalidDef`
- `InvalidQuantity`
- `CargoUnavailable`
- `InsufficientItems`
- `InsufficientCapacity`
- `FilterRejected`
- `RefrigerationRejected`
- `LaunchTransferActive`
- `CargoTransferActive`
- `HostUnavailable`
- `RuntimeBlocked`
- `UnsafeCargoKind`
- `ReservedByAnotherOperation`
- `InternalError`
- `PartialApplyRejected`
- `RollbackFailed`

Expected user/modder errors:

- `InvalidRequest`, `InvalidDef`, `InvalidQuantity`, `InsufficientItems`, `InsufficientCapacity`, `FilterRejected`, `RefrigerationRejected`, `UnsafeCargoKind`, and `CargoUnavailable`.

Expected state or timing rejections:

- `Unavailable`, `HostUnavailable`, `RuntimeBlocked`, `LaunchTransferActive`, `CargoTransferActive`, and `ReservedByAnotherOperation`.

Internal bug indicators:

- `InternalError`, `PartialApplyRejected`, and `RollbackFailed`.

Logging policy:

- Expected user/modder errors should return structured failures and avoid normal log spam.
- State/timing rejections may update diagnostics counters but should not log every call.
- Internal bug indicators should log with source trace, host thing id, ticksGame, operation kind, and bounded affected stack details.
- `RollbackFailed` should log as an error and attempt emergency recovery through existing holder/cargo recovery paths if applicable.

Rollback policy:

- Validate all candidates before mutating cargo.
- Stage all taken cargo records before irreversible destruction.
- If any take fails before commit, roll back all taken records to their source holders.
- Destroy items only after count/mass/postcondition checks pass.
- If rollback cannot return all items to their source, use existing internal recovery paths and surface `RollbackFailed`.
- Do not consume from cold cargo in P1-04B, because cold rollback and launch staging need their own contract.

## Source Tracing And Diagnostics Model

Each future mutation request should carry:

- Owner package id.
- Local requester/system key.
- Optional module instance id.
- Request kind.
- Target defName/query summary.
- Requested count and optional mass cap.
- Reason/action key.

Each result/diagnostic record should include:

- Success/failure.
- Failure reason.
- `ticksGame`.
- Affected stack count.
- Affected unit count.
- Mass delta.
- Affected defNames.
- Source trace echo.
- Bounded diagnostic message.

Potential diagnostic locations:

- External integration health report counters.
- Cargo transaction provider diagnostic snapshot.
- DevMode-only detailed trace buffer.
- Log-once or rate-limited error logs for internal failures.

Do not add a compatibility center or broad diagnostics UI in P1-04B.

## Staged Implementation Roadmap

### SDK-P1-04B: Cargo Transaction Minimal Quote/Consume Foundation

- Loaded normal cargo only.
- Quote/dry-run by defName/query/count.
- Immediate consume only after staged validation and rollback-safe take.
- No deposit.
- No transfer.
- No refrigerated mutation.
- No pawns/corpses.
- No queued/assigned cargo.
- No launch manifest participant.
- No command executor/controller exposure.

### SDK-P1-04C: Cargo Deposit Foundation

- Safe internal item creation/deposit.
- Explicit `ThingDef` resolution.
- Capacity, mass, region, filter, and ownership checks.
- No arbitrary `Thing` classes.
- No pawn/corpse creation.

### SDK-P1-04D: Refrigerated Cargo Transaction Extension

- Dedicated cold cargo query/consume/deposit contract.
- Cooling, temperature, module instance, capacity, launch transfer, and rollback rules.
- Preserve cold launch staging and module removal guards.

### SDK-P1-04E: Cargo Transaction Diagnostics / Dev Audit

- Source trace counters.
- Failure visibility.
- DevMode diagnostics.
- Rate-limited internal error logs.

### SDK-P1-05: Launch Read / Quote API

- Launch readiness/read-only quote surface.
- No participant hooks.

### SDK-P1-06: Launch Rule Provider

- Declarative launch blockers/rules after read/quote API is stable.

### SDK-P1-07: Launch Participant / Transfer Hook

- Only after holder transfer contracts and recovery tests are explicit.

## Exact Recommended Next PR Scope

`SDK-P1-04B` should do only:

- Add public copied SDK request/result DTOs for quote and consume.
- Add a narrow `IShuttleExternalCargoTransactionProvider`.
- Expose the provider through existing SDK host/provider discovery patterns.
- Implement loaded-normal-cargo quote by defName/query/count.
- Implement loaded-normal-cargo consume by defName/query/count with a staged internal plan and rollback-before-destroy.
- Exclude queued/assigned cargo, blocked cargo, refrigerated cargo, pawns, corpses, prisoners, medical patients, and any holder transfer participant cargo.
- Add source trace fields and bounded diagnostics in result objects.
- Add tests or validation notes for insufficient items, invalid defName, partial stack consume, active launch transfer rejection, cargo logistics unavailable, and rollback-on-take-failure if injectable.
- Update SDK API version only after source implementation is complete.

## Explicit Deferred List

- Durable reservations and reservation save/load policy.
- Deposit and item creation.
- Transfer normal cargo to map/world/container.
- Loaded-to-refrigerated transfer.
- Refrigerated-to-loaded transfer.
- Refrigerated consume/deposit.
- Queued/assigned cargo mutation.
- Blocked cargo mutation.
- Pawn/corpse/prisoner/medical/mech operations.
- Nutrition/medicine/ammo specialized helpers.
- Launch manifest participant or launch rule provider.
- Declarative UI.
- Combat/shield/weapon providers.
- Power/load-shedding service.
- Job/work/reservation provider.
- Assembly slot/module placement tag system.
- Public controller, command executor, cargo backend, or holder exposure.

## Touched Files

- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`: New docs-only audit and implementation plan.

No source files are intended to be edited by this PR.

## Migration / Save-Load Risk

No save/load risk for this PR. It adds only a plan document.

Future implementation risks:

- Durable reservations would need a save/load and cleanup policy.
- Deposit would need item creation and anti-duplication safeguards.
- Refrigerated cargo mutation would touch deep-saved cold cargo records.
- Holder/launch transfer changes would touch staging holders, manifests, recovery holders, and arrival/rollback behavior.

## Implementation Plan / Milestones

### Milestone 1: Audit Source Boundaries

- Action: Inspect cargo backend, snapshots, cargo read/query SDK, normal cargo adapter, refrigerated cargo, launch handoff, holder transfer state, commands, UI cargo actions, and resource broker operations.
- Verification: Source-of-truth and mutation audit tables in this plan.

### Milestone 2: Define API Boundary

- Action: Write safety principles, forbidden exposures, public API direction, and internal service split.
- Verification: Plan answers P1-04B scope questions directly.

### Milestone 3: Define Rollout And Validation

- Action: Document failure model, diagnostics model, staged roadmap, deferred items, and docs-only validation.
- Verification: Run docs-only checks and record results.

## Verification Commands

Docs-only validation:

```powershell
git diff --check
```

Searches to confirm this PR did not add source implementation:

```powershell
rg -n "IShuttleExternalCargoTransactionProvider|ShuttleExternalCargoTransaction|ShuttleExternalCargoConsume|ShuttleExternalCargoDeposit|ShuttleExternalCargoTransfer|ShuttleExternalCargoReservation" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n -i "consume.*api|deposit.*api|transfer.*api|reserve.*api|launch participant|launch rule provider|pawn service|declarative UI|combat provider|shield provider" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "ThingOwner|Pawn|Thing|Map|CompTransporter|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK
```

Build:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Build is intentionally skipped for this PR unless source files change, because this PR is docs-only and must not refresh the Release DLL.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Future P1-04B source validation should cover:

- Quote succeeds for loaded normal item cargo.
- Quote rejects queued cargo.
- Quote rejects blocked cargo.
- Quote rejects refrigerated cargo if mutation is requested.
- Consume succeeds for partial and full normal item stacks.
- Consume rejects invalid defName and invalid quantity.
- Consume rejects pawns, corpses, prisoners, and medical patients.
- Consume rejects active launch/holder transfer state.
- Consume rollback leaves no loss/duplication if a staged take fails.
- Save/load around existing cargo remains unchanged.

## Progress

- [x] Captured initial dirty worktree status.
- [x] Audited cargo backend, snapshot, resource broker, refrigerated cargo, launch, holder transfer, command, and UI action boundaries.
- [x] Created this docs-only boundary plan.
- [x] Run docs-only validation.
- [x] Record validation outcome.

## Surprises & Discoveries

- `ShuttleCargoResourceTransferExecutor` scans both regular transporter cargo and refrigerated cargo. P1-04B must not reuse it blindly for consume unless source-kind filtering is added.
- Existing immediate consume paths destroy cargo after take. They are useful as a pattern but should not be directly exposed to SDK callers.
- `ClearPendingLoadQueueOnly` intentionally avoids vanilla `CleanUpLoadingVars` because that can drop loaded contents. This confirms queued cargo mutation is too coupled to vanilla loading state for the first SDK transaction PR.
- `ShuttleCargoSnapshot` can carry transient `DisplayThing` values for UI. SDK transaction planning must never use those values as public handles.

## Decision Log

- Decision: This PR remains docs-only. Reason: cargo mutation crosses live holders, vanilla transporter queues, refrigerated cargo, and launch recovery.
- Decision: P1-04B should start with quote/dry-run plus loaded-normal consume, not a broad transaction API. Reason: loaded normal cargo has the smallest safe mutation surface.
- Decision: Do not add durable reserve in P1-04B. Reason: real reservations need a state owner, expiry, cleanup, conflict handling, and save/load policy.
- Decision: Exclude assigned/queued cargo, blocked cargo, refrigerated cargo, pawns, and corpses from first consume API. Reason: each category has extra ownership or policy semantics beyond plain item stacks.
- Decision: Split future implementation into small validator/gate/planner/executor/diagnostics classes. Reason: a super class would make cargo ownership and rollback rules harder to audit.

## Outcome / Handoff

- Current state: Plan drafted; no source files intentionally changed.
- Verification:
  - `git diff --check`: passed with no whitespace errors. Git reported existing LF/CRLF working-copy warnings on pre-existing dirty tracked files.
  - `git diff --no-index --check -- NUL plans\EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`: no whitespace errors for this untracked plan file; command returned non-zero because `--no-index` compares different files, with only the normal LF/CRLF warning.
  - Transaction implementation search: no matches for new transaction provider/types in `Source\API\SDK` or `Source\Runtime\Modules\External`.
  - Broad forbidden feature search: no matches for consume/deposit/transfer/reserve APIs, launch participant/rule provider, pawn service, declarative UI, combat provider, or shield provider in the SDK/external runtime source areas.
  - Live exposure search: no matches for exact live `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ShuttleController`, `IShuttleCommandExecutor`, or `CommandExecutor` type exposure in `Source\API\SDK`.
  - Build skipped intentionally because this PR is docs-only and no source files were intentionally changed.
- Next step: Use this plan as the source of truth for `SDK-P1-04B`.
