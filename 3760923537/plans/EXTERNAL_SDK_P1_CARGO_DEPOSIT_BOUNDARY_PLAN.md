# External SDK P1 Cargo Deposit Boundary Plan

## Purpose / Big Picture

Create a docs-only safety plan for a future External SDK cargo deposit API. The current SDK cargo write surface supports only quote and immediate consume for loaded normal cargo. Deposit is riskier because it may create new `Thing` instances, choose a cargo destination, merge stacks, affect cargo mass/capacity, and must clean up safely if any add-to-holder step fails.

The outcome of this plan is a narrow implementation boundary for a future source PR named `SDK-P1-04C: Cargo Deposit Foundation`. This plan does not implement deposit and does not add any public API.

## Scope

- Audit current cargo deposit-like paths.
- Audit internal item creation patterns.
- Audit cargo admission, cargo region filtering, mass/capacity checks, destination selection, and rollback/recovery constraints.
- Define public API shape for a future deposit source PR without adding it now.
- Define required internal class split for a future source PR.
- Define failure model additions, validation strategy, manual test matrix, and exact recommended next PR scope.
- Add only this focused plan document.

## Non-Goals

- No C# source changes.
- No public deposit API.
- No `ShuttleExternalCargoDepositRequest`.
- No `TryDeposit` or `TryQuoteDeposit`.
- No `external.cargo.deposit` feature key.
- No item creation implementation.
- No cargo transfer API.
- No durable reserve API.
- No queued/assigned cargo mutation.
- No refrigerated cargo mutation.
- No blocked cargo mutation.
- No launch manifest participant.
- No launch rule provider.
- No pawn, medical, prisoner, mech, job, work, reservation, combat, shield, weapon, power, load-shedding, or declarative UI provider.
- No assembly slot/module placement tag system.
- No controller, command executor, cargo backend, `ThingOwner`, live `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, or `TransferableOneWay` exposure.
- No gameplay balance changes.
- No UI polish.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.
- No Release DLL refresh for this docs-only PR.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md`
- This ExecPlan.

## Architecture Constraints

- Cargo truth remains behind the controller/cargo backend boundary.
- Normal loaded cargo is stored in vanilla transporter holders and must be mutated only through internal planners/executors.
- Public SDK requests and results must contain copied values only.
- Public SDK code must not expose live RimWorld/Verse objects or internal controllers/backends.
- SDK read/query DTO rows are discovery data, not authoritative write handles.
- Deposit must not use queued `leftToLoad`, refrigerated records, launch staging, holder transfer staging, UI cargo rows, or runtime read snapshots as mutable transaction state.
- Deposit must not create runtime truth in `ShuttleProfile`.
- Deposit must not add durable save data in its first version.
- Future implementation must avoid a super class. Split validation, state gate, planning, thing creation, execution, rollback/cleanup, and diagnostics into small focused classes.

## Current Worktree Isolation Note

This docs-only PR starts from an already dirty worktree. The existing dirty SDK, Cargo UI, AutoWorkTable, runtime, plan, tool, binary, and source changes must not be reverted. The intended P1-04C-A change is only this plan document:

- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_BOUNDARY_PLAN.md`

`git status --short` captured at the start of this P1-04C-A audit:

```text
 M About/About.xml
 M Assemblies/CeleTech_Shuttle.dll
 M Source/API/Runtime/IShuttleExternalRuntimeStateStore.cs
 M Source/API/Runtime/NullShuttleExternalRuntimeStateStore.cs
 M Source/API/Runtime/ShuttleExternalHostReadModels.cs
 M Source/API/Runtime/ShuttleExternalOccupantReadModels.cs
 M Source/CMC_Shuttle_Extension.csproj
 M Source/Core/CompModularShuttleCore.cs
 M Source/Core/ShuttleController.Cargo.cs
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
?? Source/Runtime/Modules/External/ExternalSDKCargoConsumeExecutor.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoConsumePlan.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoConsumePlanner.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoQueryEvaluator.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoReadProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoReadSnapshotBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoRowBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoSummaryBuilder.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionDiagnostics.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionProvider.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionRequestValidator.cs
?? Source/Runtime/Modules/External/ExternalSDKCargoTransactionStateGate.cs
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
?? plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_PROFILE_EXPRESSION_FOUNDATION_EXECPLAN.md
?? plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md
?? tools/New-HandoffPackage.ps1
```

## Touched Files

- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_BOUNDARY_PLAN.md`: new docs-only boundary plan for future SDK cargo deposit work.

No source files should be changed for this PR.

## Migration / Save-Load Risk

This PR is docs-only and changes no save/load behavior.

The future first deposit implementation should not add persisted SDK transaction state. A successful deposit should rely on vanilla transporter holder save data after committed items are added to normal loaded cargo. Failed deposits must leave no new save data, no unowned things, no map-spawned items, and no durable reserve/deposit tickets.

## Existing Deposit Path Audit

| Candidate path | File/class | Creates new Thing? | Moves existing Thing? | Destination owner | Uses `ThingOwner`? | Uses live `Thing`? | Respects mass/capacity? | Respects cargo filters? | Supports stuff/quality? | Supports rollback? | Safe as direct SDK backend? | Risk notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AutoWorkTable product creation | `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableProductFactory.cs` | Yes, via `ThingMaker.MakeThing(productDef)` | No | Module-owned `pendingProducts` | Yes | Yes | No cargo capacity check here | No cargo region filter here | No explicit stuff input; quality products are catalog-gated | Cleans up created products on failure | No | Creates recipe products only after recipe catalog validation. Not a generic SDK item factory. |
| AutoWorkTable pending product deposit | `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableProductDepositor.cs`, `ShuttleCargoResourceBroker.TryDepositFrom` | No | Yes, from module-owned pending products | First normal transporter holder resolved by broker | Yes | Yes | Broker checks total pending product mass against backend available mass | No cargo region filter in broker deposit path | Existing live things carry any stuff/quality they already have | Yes, broker rolls back deposited records and has emergency recovery | No | Closest existing deposit path, but it requires an internal source owner and live things. It chooses the first transporter, not a filtered cargo region. |
| AutoWorkTable staged ingredient recovery | `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableIngredientStager.cs`, `ShuttleCargoResourceBroker.TryDepositFrom` | No | Yes, from module-owned staged ingredients | First normal transporter holder resolved by broker | Yes | Yes | Broker checks total source mass | No cargo region filter in broker deposit path | Existing live things carry original stuff/quality | Yes | No | Recovery path for module-owned staged ingredients, not a public creation/deposit API. |
| Cargo resource broker deposit | `Source/Cargo/ShuttleCargoResourceBroker.cs` | No | Yes, from caller-owned `ThingOwner<Thing>` | First available normal transporter holder | Yes | Yes | Uses `ShuttleCargoResourcePreflightService.HasMassCapacityForDeposit` and backend available mass | No regular cargo region filter check | Existing live things only | Yes, `RollBackDepositedThings` and emergency recovery | No | Internal module service accepts `ThingOwner<Thing>` and live things. It is a reference for rollback and notify behavior only. |
| Cargo resource broker transfer/take-to-owner | `Source/Cargo/ShuttleCargoResourceBroker.cs` | No | Yes, cargo to module owner | Caller-provided owner | Yes | Yes | Consumption/transfer profile gates only; destination acceptance checked by owner | Not a deposit filter path | Existing live things only | Yes for staged transfer before final destroy | No | Useful rollback pattern, but direction is cargo-out rather than deposit-in. |
| Cold cargo transfer back to normal cargo | `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs` | No | Yes, refrigerated owner to normal transporter | Normal transporter holder with enough free mass | Yes | Yes | Checks per-transporter free mass in `TryResolveDepositDestination` | No normal cargo region filter check on transfer-back | Existing live things only | Yes to cold cargo when add fails | No | Crosses refrigerated state and is explicitly out of SDK P1-04C scope. Good reference for per-transporter capacity and notify behavior. |
| Vanilla load queue | `Source/Cargo/VanillaTransporterAdapter.cs`, `CargoTransferFilter.cs` | No | Queues existing map things for vanilla loading | `CompTransporter.leftToLoad`, later vanilla holders | Indirect | Yes | Validates selected mass and admission | Yes, `CargoTransferFilter` and `ShuttleCargoLoadAdmissionResolver` | Existing live things only | Queue can be cleared/canceled, not full transaction rollback | No | This mutates `leftToLoad`, hauling jobs, and lords. Forbidden for deposit. |
| Cargo load admission | `Source/Cargo/ShuttleCargoLoadAdmissionResolver.cs` | No | No | None | No ownership mutation | Yes for admission input | Computes cold availability and regular acceptance | Yes for normal region acceptance | Existing live things only | Not a mutation | No | Strong reference for region/filter policy. Future deposit needs a defName-based equivalent or temporary internal candidate thing. |
| Cargo snapshot/read model | `Source/Cargo/CargoSnapshotBuilder.cs`, external SDK cargo row builders | No | No | None | Reads owners internally | Yes internally, copied externally | Reports mass only | Reports blocked region index | Reports copied stuff/quality strings | Not a mutation | No | Read models are discovery only and must not become write handles. |
| Launch cargo handoff | `Source/Cargo/LaunchCargoTransaction.cs` | Creates active transporters, not cargo items | Moves loaded cargo for launch | Active/sent transporters and recovery holders | Yes | Yes | Launch preflight handles capacity separately | Not a deposit filter path | Existing live things only | Yes, with fatal recovery cases | No | Highest-risk launch ownership path. Deposit must be blocked while active. |
| Holder transfer emergency recovery | `Source/Comps/CompShuttleHolderLaunchTransferState.cs` | No | Yes, recovers live things | Preferred/fallback/recovery owners or map drop | Yes | Yes | Not a capacity planner | Not a cargo filter path | Existing live things only | Recovery-oriented | No | Useful only as internal fallback. SDK must not rely on it as normal control flow. |

### Source-Of-Truth Answers

1. There is an internal deposit path: `ShuttleCargoResourceBroker.TryDepositFrom(ThingOwner<Thing> source, ...)`.
2. `ShuttleCargoResourceBroker` supports deposit from an existing internal owner, not from public copied request data.
3. Existing item creation is in `AutoWorkTableProductFactory` and is recipe/product driven, not generic SDK creation.
4. Existing deposit accepts existing live `Thing` instances from internal `ThingOwner<Thing>` sources.
5. Existing broker deposit does not currently enforce normal cargo region filters.
6. Existing broker deposit checks aggregate pending product mass against backend available mass. Cold transfer checks per-transporter free mass when moving cold cargo back to normal cargo.
7. Existing broker deposit chooses the first available transporter holder, not a cargo region, and not a deterministic region-aware target.
8. Existing generic product creation does not accept external stuff input.
9. Quality is gated at recipe catalog level for AutoWorkTable products; there is no generic quality setter path for deposit.
10. Stack merging is delegated to vanilla `ThingOwner.TryAdd`; there is no explicit SDK merge policy.
11. Minified things are not specially validated by broker deposit.
12. Broker deposit rejects only invalid/destroyed/null/empty things through `MatchesAvailableThing`; it does not specifically reject pawns/corpses/minified/buildings by item kind.
13. Broker deposit rolls back deposited records to the source and uses emergency recovery if needed.
14. Broker deposit does not intentionally interact with `leftToLoad`.
15. Broker deposit does not mutate refrigerated cargo. Cold transfer has separate deposit-like normal cargo add logic but is outside first SDK deposit scope.
16. Existing broker deposit can use holder transfer emergency recovery. Future SDK deposit should use the same state gate as consume and block while launch/holder transfer/recovery is active.

## Deposit API Safety Principles

1. Third-party SDK consumers must not receive `ThingDef`.
2. Third-party SDK consumers must not receive live `Thing`.
3. Third-party SDK consumers must not receive `ThingOwner`.
4. Third-party SDK consumers must not receive `CompTransporter`.
5. Third-party SDK consumers must not receive controller, backend, or command executor objects.
6. Public deposit requests must use copied primitive fields only: defName strings, stack count, optional stuff defName, optional quality string, and source trace.
7. Deposit must resolve `ThingDef` internally.
8. Deposit must reject arbitrary class names, reflection type names, and caller-provided constructors.
9. Deposit must reject pawn and corpse creation.
10. Deposit must reject minified buildings unless a dedicated future plan supports them.
11. Deposit must reject things requiring special initialization unless explicitly supported.
12. Deposit must validate stack count and stack limit before creation.
13. Deposit must validate stuff compatibility before creation.
14. Deposit must validate quality only for things that safely support quality.
15. Deposit must validate cargo region filters.
16. Deposit must validate mass and capacity before creating or committing cargo.
17. Deposit must not mutate `leftToLoad`.
18. Deposit must not mutate refrigerated cargo in the first version.
19. Deposit must not run during launch/holder transfer/recovery, critical damage restrictions, active module removal, unsafe local transfer, or unsafe runtime failure.
20. Deposit must have cleanup and rollback so failed deposit cannot duplicate or leak items.
21. Deposit success must invalidate cargo read/snapshot/resource caches.
22. Deposit results must include structured failure reasons and bounded diagnostics.

## Forbidden Exposures

Future public SDK deposit APIs must not expose:

- `ThingOwner`, `ThingOwner<Thing>`, `IThingHolder`, or module-owned holders.
- Live `Thing`, `Pawn`, `Corpse`, `Map`, `CompTransporter`, `ActiveTransporter`, `TransferableOneWay`, or `ThingFilter`.
- `ThingDef`, `RecipeDef`, `StuffCategoryDef`, arbitrary `System.Type`, or class/constructor names.
- `ShuttleController`, `CompModularShuttleCore.Controller`, `IShuttleCommandExecutor`, command handlers, command context, cargo backend instances, resource brokers, cold cargo services, launch transaction services, or holder transfer state.
- Raw transporter indices, raw loaded indices, raw queue indices, or snapshot `DisplayThing` references as authoritative write targets.
- Refrigerated records, launch manifests, staging holders, recovery holders, or runtime state buckets.

## Proposed Public API Shape For Future Source PR

Design target only. Do not add this in P1-04C-A.

```csharp
public sealed class ShuttleExternalCargoDepositRequest
{
    public ShuttleExternalCargoTransactionSource Source { get; private set; }
    public string ItemDefName { get; private set; }
    public int Count { get; private set; }
    public string StuffDefName { get; private set; }
    public string Quality { get; private set; }
    public float MaxMassKg { get; private set; }
    public bool RequireExactCount { get; private set; }
    public bool AllowMerge { get; private set; }
}
```

Recommended provider additions for future `SDK-P1-04C`:

- Extend `ShuttleExternalCargoTransactionKind` with `QuoteDeposit` and `Deposit`.
- Add `TryQuoteDeposit(ShuttleExternalCargoDepositRequest request, out ShuttleExternalCargoTransactionResult result)`.
- Add `TryDeposit(ShuttleExternalCargoDepositRequest request, out ShuttleExternalCargoTransactionResult result)`.
- Reuse `ShuttleExternalCargoTransactionResult` if the existing count/mass/source fields remain sufficient.
- Extend `ShuttleExternalCargoTransactionFailureReason` with deposit-specific values listed below.

First-version field decisions:

1. `ItemDefName` must be required.
2. `Count` must be required and bounded.
3. `Source` must be required and sanitized the same way consume does.
4. `StuffDefName` should be deferred by default unless the future PR proves a safe `ThingMaker.MakeThing(thingDef, stuffDef)` compatibility check.
5. `Quality` should be deferred by default unless the future PR proves a safe `CompQuality` setter and validation path.
6. Target region selection should be deferred. The internal planner should choose a valid normal cargo region/transporter.
7. Partial deposit should be rejected first. Require exact count.
8. Vanilla holder stack merging may be allowed as an internal effect of `ThingOwner.TryAdd`, but public API should not promise merge targeting.

## Recommended First Implementation Scope

Recommended next source PR:

`SDK-P1-04C: Cargo Deposit Foundation`

Scope:

- Normal loaded cargo only.
- Internally created plain item stacks from `ThingDef.defName` only.
- Copied public request/result DTOs only.
- Quote/dry-run and immediate deposit.
- Require exact count.
- No caller-selected target region in the first version.
- Internal planner chooses a legal normal cargo destination.
- Respect cargo mass capacity, current cargo usage, queued mass reservation policy, and cargo region filters.
- Stage creation and add operations with cleanup on failure.
- Notify transporter only after a successful holder add.
- Invalidate cargo caches only after successful deposit.

Out of first source PR:

- Existing external live item handles.
- Caller-supplied `Thing`, `ThingDef`, `ThingOwner`, or `CompTransporter`.
- Pawns, corpses, minified things, buildings, plants, filth, blueprints, frames, and special initialization objects.
- Stuffed items unless the source PR proves safe compatibility.
- Quality items unless the source PR proves safe quality assignment.
- Hit point customization, market value customization, material coloration, ingredients, comp state, rottable state, ideology/royalty metadata, and arbitrary comp initialization.
- Refrigerated deposit.
- Queue deposit.
- Blocked cargo deposit.
- Launch/holder transfer interaction.
- Durable deposit tickets, reservations, or retry queues.

## Rejected And Deferred Item Kinds

First version should reject:

- Unknown `ThingDef` defNames.
- Abstract, generated, or special-purpose defs that cannot safely be made into ordinary item cargo.
- Any `ThingDef` whose category is not `ThingCategory.Item`.
- Pawn defs.
- Corpse defs and corpse-like cargo.
- `MinifiedThing` and minified buildings.
- Buildings, plants, filth, blueprints, frames, and terrain.
- Things with `stackLimit <= 0`.
- Things with `MadeFromStuff` when no safe stuff policy is implemented.
- Things with `CompQuality` when no safe quality policy is implemented.
- Things requiring special map spawn, faction assignment, ownership, minification, or post-make initialization.
- Excessive count or excessive total mass.
- Malicious huge strings or spoofed source fields beyond the existing bounded source trace.

## Deposit Source Options

### Option 1: Create A New Thing Internally And Add Directly To Loaded Cargo

Pros:

- Simple copied public API.
- No public live object handles.
- Matches the expected modder use case: "deposit item def X count Y into this shuttle."

Risks:

- Must reject unsupported `ThingDef` kinds.
- Must validate stuff, quality, stack limits, mass, capacity, and cargo filters before commit.
- Must destroy any created thing that is not committed.
- Must avoid map spawning and accidental duplication.

Recommendation: use this option for `SDK-P1-04C`, but only for plain safe item stacks.

### Option 2: Use Existing `ShuttleCargoResourceBroker.TryDepositFrom`

Pros:

- Already moves live things into normal cargo.
- Already has rollback and emergency recovery patterns.
- Already invalidates broker inventory cache and notifies transporters.

Risks:

- Requires an internal source `ThingOwner<Thing>` and live `Thing` instances.
- Does not currently enforce cargo region filters.
- Chooses first transporter destination.
- Its input model is not compatible with public copied SDK DTOs.

Recommendation: reuse rollback/notify ideas, not the method as the direct SDK backend.

### Option 3: Require Caller To Provide Existing Internal Source Item

Pros:

- Avoids item creation.

Risks:

- Cannot expose safely to third-party SDK without live `Thing` or `ThingOwner`.
- Would blur public SDK and internal state ownership.

Recommendation: reject for public SDK.

### Option 4: Credit-Like Virtual Resources Only

Pros:

- Very safe and simple.

Risks:

- Not real cargo.
- Inconsistent with cargo read/query DTOs and vanilla transporter save semantics.

Recommendation: reject for cargo deposit API. Consider only for a separate virtual resource API if ever needed.

## Capacity, Filter, And Region Policy

- Deposit must compute created stack mass before creation/commit using the same mass utility used by cargo read/consume where possible.
- Deposit must check total cargo capacity against current normal loaded mass, queued mass if the queue reserves capacity, cold cargo mass if profile capacity is global, medical/external runtime cargo mass, and the requested deposit mass.
- The future source PR must decide explicitly whether queued cargo reserves capacity for deposit. Recommended first policy: queued mass should count as reserved capacity so deposit cannot push a queued load into impossible mass.
- Deposit must require at least one active normal cargo region.
- Deposit must reject if no active cargo region accepts the generated item.
- Deposit must not create blocked cargo.
- Deposit should not allow caller-selected target region first. The internal planner should choose a stable legal region/transporter.
- Destination selection should be deterministic. Recommended order: legal normal cargo region by stable region policy, then transporter with enough free mass, then stable transporter order.
- The planner must not use SDK cargo read rows as write handles.
- Planner quote must do no mutation: no `ThingMaker.MakeThing`, no `TryAdd`, no `Notify_ThingAdded`, no cache invalidation.
- Immediate deposit should create only after planner success.

## Stuff And Quality Policy

First-version recommendation:

- Defer stuffed deposit unless the source PR implements and tests `ThingDef.MadeFromStuff` plus `ThingMaker.MakeThing(itemDef, stuffDef)` compatibility.
- Reject stuff defName when the target item is not made from stuff.
- Reject missing stuff defName when the target item requires stuff, unless the source PR defines a safe default.
- Defer quality deposit unless the source PR implements and tests safe `CompQuality` assignment.
- Reject quality input when the item does not have `CompQuality`.
- Reject invalid quality strings.
- Do not expose or accept hit points in the first version.
- Do not expose or accept ingredients, color, style, faction, ideology, biocoding, rottable age, minified contents, or arbitrary comp data.

## Rollback And Cleanup Policy

- Quote must not create or add any things.
- Executor should create things only after validation/state gate/planner success.
- Creation should produce loose, unspawned `Thing` instances held in an internal created list until committed.
- If creation of any stack fails, destroy already created loose things.
- If adding a created thing to the destination holder fails, destroy that created thing and roll back any previously added created records by taking them back out of the destination and destroying them.
- If rollback cannot remove a previously added created thing, return `CleanupFailed` or `RollbackFailed` and log bounded internal diagnostics.
- Do not map-spawn fallback deposit items.
- Do not leave unowned created things.
- Do not leave a partial successful deposit when `RequireExactCount` is true.
- Notify `CompTransporter.Notify_ThingAdded` only after a holder add succeeds.
- If rollback removes a deposited thing from a transporter, call `Notify_ThingRemoved`.
- On success, invalidate cargo inventory/read-model/external mass/AutoWorkTable cargo caches through the same controller invalidation point used by consume.
- On expected caller failures, return structured failures without log spam.

## Failure Model Additions

The current `ShuttleExternalCargoTransactionFailureReason` is enough for consume but should be extended for deposit. Recommended additions for `SDK-P1-04C`:

- `DepositUnsupported`
- `InvalidStuff`
- `InvalidQuality`
- `UnsupportedThingDef`
- `UnsupportedStuff`
- `UnsupportedQuality`
- `StackLimitExceeded`
- `InsufficientCargoCapacity`
- `CargoFilterRejected`
- `ThingCreationFailed`
- `DepositTargetUnavailable`
- `DepositAddFailed`
- `CleanupFailed`

Existing values to reuse:

- `InvalidRequest`
- `InvalidSource`
- `InvalidDef`
- `InvalidQuantity`
- `CargoUnavailable`
- `HostUnavailable`
- `RuntimeBlocked`
- `LaunchTransferActive`
- `CargoTransferActive`
- `InternalError`
- `PartialApplyRejected`
- `RollbackFailed`

## Internal Implementation Split For Future PR

Recommended small classes:

- `ExternalSDKCargoDepositRequestValidator`
  - Validate source trace.
  - Normalize and bound strings.
  - Resolve item defName internally.
  - Validate count, stack limit, max mass, stuff policy, quality policy, and unsupported item kinds.
- `ExternalSDKCargoDepositStateGate`
  - Reuse the same base gates as consume.
  - Block missing/destroyed/unmapped host, critical damage, active holder/launch transfer or recovery, active local holder transfer, active module removal, and unsafe runtime failure.
- `ExternalSDKCargoDepositPlanner`
  - Resolve normal cargo transporters.
  - Check cargo profile and active regions.
  - Check cargo region acceptance.
  - Check mass/capacity including queued mass policy.
  - Choose a deterministic destination.
  - Split requested count into stack-sized planned stacks.
  - Do no mutation.
- `ExternalSDKCargoDepositThingFactory`
  - Create safe item stacks internally.
  - Apply optional stuff/quality only if supported by the source PR.
  - Reject arbitrary type/class creation.
  - Destroy loose created things on factory failure.
- `ExternalSDKCargoDepositExecutor`
  - Create/stage things.
  - Add to target holder.
  - Notify transporter after successful add.
  - Roll back/destroy created records if any later step fails.
  - Invalidate caches on success only.
- `ExternalSDKCargoDepositDiagnostics`
  - Build structured results.
  - Sanitize and copy source trace.
  - Bound messages/diagnostics.
  - Log only internal rollback/cleanup failures.

Recommended internal plan types:

- `ExternalSDKCargoDepositPlan`
- `ExternalSDKCargoDepositTarget`
- `ExternalSDKCargoCreatedRecord`
- `ExternalSDKCargoValidatedDepositRequest`

## Future Validation Approach

Source PR validation should include:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

Targeted searches:

```powershell
rg -n "leftToLoad|AddToTheToLoadList|CleanUpLoadingVars" Source\Runtime\Modules\External -g "ExternalSDKCargo*.cs"
```

```powershell
rg -n "CompShuttleRefrigeratedCargoRegistry|RefrigeratedCargoRecord|TryTransferLoadedCargoToCold|TryTransferColdCargoToLoaded|RefrigeratedCargoLaunch" Source\Runtime\Modules\External -g "ExternalSDKCargo*.cs"
```

```powershell
rg -n "using Verse|using RimWorld|\bThingOwner\b|\bThing\b|\bPawn\b|\bMap\b|\bCompTransporter\b|\bThingDef\b|\bThingFilter\b|\bTransferableOneWay\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

```powershell
rg -n "IShuttleExternal.*Launch.*Provider|LaunchRuleProvider|LaunchParticipant|PawnService|DeclarativeUI|CombatProvider|ShieldProvider|PowerLoad|LoadShedding|JobProvider|WorkProvider" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "TryReserve|CargoReservation|ReserveCargo|ReservationRequest|DurableReserve|TryTransferCargo|ShuttleExternalCargoTransfer" Source\API\SDK Source\Runtime\Modules\External
```

## Manual Test Matrix For Future Source PR

- Quote deposit succeeds for a plain item accepted by a cargo region with enough capacity.
- Quote deposit performs no mutation and no cache invalidation.
- Deposit succeeds for a plain stack under stack limit.
- Deposit succeeds for a request that must be split into multiple stacks.
- Deposit rejects unknown defName.
- Deposit rejects count <= 0 and excessive count.
- Deposit rejects unsupported category: pawn, corpse, building, plant, filth, minified, non-item.
- Deposit rejects item with unsupported stuff/quality requirements if those are deferred.
- Deposit rejects no active cargo regions.
- Deposit rejects cargo region filter mismatch.
- Deposit rejects insufficient total capacity.
- Deposit rejects insufficient per-destination capacity if destination-specific capacity is used.
- Deposit rejects active launch/holder transfer/recovery state.
- Deposit rejects active local holder transfer state.
- Deposit rejects critical damage and active module removal.
- Deposit cleanup leaves no unowned or map-spawned thing after factory/add failure injection.
- Deposit rollback removes and destroys any previously added created stacks after mid-transaction failure injection.
- Success survives save/load because committed items live in vanilla transporter holder.
- No item duplication or loss across failure, rollback, save/load, and repeated calls.

## Validation Commands For This Docs-Only PR

```powershell
git diff --check
```

Search checks:

```powershell
rg -n "ShuttleExternalCargoDepositRequest|TryDeposit|TryQuoteDeposit|external\.cargo\.deposit|ThingMaker\.MakeThing" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "TryReserve|CargoReservation|ReserveCargo|ReservationRequest|DurableReserve|TryTransferCargo|ShuttleExternalCargoTransfer" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "IShuttleExternal.*Launch.*Provider|LaunchRuleProvider|LaunchParticipant|PawnService|DeclarativeUI|CombatProvider|ShieldProvider|PowerLoad|LoadShedding|JobProvider|WorkProvider" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "using Verse|using RimWorld|\bThingOwner\b|\bThing\b|\bPawn\b|\bMap\b|\bCompTransporter\b|\bThingDef\b|\bThingFilter\b|\bTransferableOneWay\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

Build is intentionally skipped for this docs-only PR unless a source file is accidentally changed.

## Exact Recommended Next Source PR Scope

PR name:

`SDK-P1-04C: Cargo Deposit Foundation`

Prompt scope:

```text
Implement External SDK cargo deposit foundation from plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_BOUNDARY_PLAN.md.

Add only quote/deposit for internally-created plain item stacks by ThingDef.defName into normal loaded cargo.
Do not expose Thing, ThingDef, ThingOwner, CompTransporter, controller, command executor, cargo backend, or live SDK write handles.
Use copied public DTOs only.
Require exact count.
No partial deposit.
No caller-selected target region.
No deposit of pawn/corpse/minified/building/plant/filth/non-item/special-init things.
Defer stuff and quality unless the implementation proves a safe validation and assignment path in small dedicated classes.
Respect cargo region filters, active cargo region count, current cargo mass/capacity, and queued capacity reservation policy.
Do not mutate leftToLoad, refrigerated cargo, launch manifests, holder transfer state, UI, AutoWorkTable, combat, shield, weapon, power, job/work/reservation, or assembly placement.
Use a focused validator/state gate/planner/factory/executor/diagnostics split.
Quote must not create or mutate anything.
Deposit must create/stage/add with cleanup and rollback, notify transporters correctly, invalidate caches only on success, and return structured bounded diagnostics.
Update csproj compile includes and run Release build, git diff --check, and targeted forbidden-scope searches.
```

## Progress

- [x] Read P1-04C-A request.
- [x] Recorded current dirty worktree status.
- [x] Audited existing resource broker deposit path.
- [x] Audited AutoWorkTable item creation and pending product deposit paths.
- [x] Audited cargo admission, region filter, mass/capacity, and cold transfer destination patterns.
- [x] Wrote docs-only deposit boundary plan.
- [x] Run docs-only diff/search validation.
- [x] Record final validation and outcome.

## Surprises & Discoveries

- `ShuttleCargoResourceBroker.TryDepositFrom` already provides internal deposit and rollback behavior, but it accepts an internal source `ThingOwner<Thing>` and live `Thing` instances. It is not a public SDK backend.
- Existing broker deposit validates aggregate mass but does not apply normal cargo region filters. Future SDK deposit must add a region-aware planner.
- Existing AutoWorkTable creation uses `ThingMaker.MakeThing(productDef)` only for recipe/catalog products and gates pawn/building/non-item/stuff/quality products before creation. That pattern supports a conservative SDK factory, but it should not be reused as a generic public creation service.
- Cold transfer back to normal cargo has a per-transporter mass-capacity destination resolver. It is useful as a reference but remains outside first SDK deposit scope.

## Decision Log

- Decision: Recommend internally-created plain item stacks for `SDK-P1-04C`. Reason: it preserves a copied public API and avoids exposing live objects.
- Decision: Do not recommend direct reuse of `TryDepositFrom` as the public SDK backend. Reason: it requires live `ThingOwner<Thing>` input and does not enforce cargo region filters.
- Decision: Defer target region selection. Reason: caller-selected write targets create stale-index and policy bypass risk.
- Decision: Defer stuff and quality by default. Reason: both need explicit compatibility and assignment rules before third-party callers can request them safely.
- Decision: Treat queued mass as reserved capacity in the recommended first version. Reason: deposit should not make already-queued cargo impossible to load.

## Outcome / Handoff

- Current state: P1-04C-A is a docs-only boundary plan. No source behavior changed and no public deposit API exists.
- Verification:
  - `git diff --check`: passed with no whitespace errors. Git reported LF/CRLF warnings on existing dirty tracked files.
  - `rg -n "ShuttleExternalCargoDepositRequest|TryDeposit|TryQuoteDeposit|external\.cargo\.deposit|ThingMaker\.MakeThing" Source\API\SDK Source\Runtime\Modules\External`: no matches.
  - `rg -n "TryReserve|CargoReservation|ReserveCargo|ReservationRequest|DurableReserve|TryTransferCargo|ShuttleExternalCargoTransfer" Source\API\SDK Source\Runtime\Modules\External`: no matches.
  - `rg -n "IShuttleExternal.*Launch.*Provider|LaunchRuleProvider|LaunchParticipant|PawnService|DeclarativeUI|CombatProvider|ShieldProvider|PowerLoad|LoadShedding|JobProvider|WorkProvider" Source\API\SDK Source\Runtime\Modules\External`: no matches.
  - Public SDK live type search: no `using Verse`, `using RimWorld`, `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, or `IShuttleCommandExecutor` matches in `Source\API\SDK`.
  - Build skipped intentionally because this PR is docs-only and no source files were changed.
- Recommended next step: implement `SDK-P1-04C: Cargo Deposit Foundation` using the exact narrow scope above.
- Highest-risk future points: safe `ThingDef` allowlist/rejection policy, mass/capacity calculation with queued mass, cargo region filtering before creation, stack split/merge semantics, and cleanup if holder add fails after one or more created stacks have been committed.
- Explicitly deferred: transfer API, durable reserve API, refrigerated deposit, queued deposit, blocked cargo deposit, live item handles, target region selection, stuff, quality, hit points, minified/building/pawn/corpse/special item support, launch/rule/pawn/medical/prisoner/mech/UI/combat/shield/weapon/power/job/work services, and assembly placement tags.
