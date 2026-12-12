# External SDK P1 Cargo Deposit Foundation ExecPlan

## Purpose / Big Picture

Implement the first External SDK cargo deposit surface after the docs-only P1-04C-A boundary audit. This adds quote and immediate deposit for internally-created plain item stacks into normal loaded cargo only. The public API remains copied DTO based, and the implementation must not expose live cargo holders, controller/backend objects, or broad cargo mutation capabilities.

The developer-visible outcome is SDK API version `1.5.0` with feature keys for cargo deposit quote/deposit. The runtime outcome is a focused validator/state-gate/planner/factory/executor/diagnostics split that can create safe item stacks, add them to normal transporter holders, clean up on failure, and invalidate cargo caches on success.

## Scope

- Add `ShuttleExternalCargoDepositRequest`.
- Extend transaction kind/failure enum for quote/deposit.
- Add `TryQuoteDeposit` and `TryDeposit` to the existing cargo transaction provider interface.
- Add SDK facade convenience methods.
- Add feature keys and SDK info fields for deposit and deposit quote.
- Bump SDK API version from `1.4.0` to `1.5.0`.
- Implement internal deposit validator, planner, thing factory, executor, diagnostics/plan types.
- Update explicit `.csproj` compile includes.
- Update this ExecPlan with progress, verification, decisions, and outcome.
- Refresh `Assemblies/CeleTech_Shuttle.dll` after successful Release build.

## Non-Goals

- No cargo transfer API.
- No durable reserve API.
- No live external item handles.
- No caller-selected target region, target transporter, or cargo index.
- No partial deposit.
- No stuff support in first version.
- No quality support in first version.
- No pawn, corpse, minified, building, plant, filth, blueprint, frame, terrain, or special-init item deposit.
- No refrigerated cargo deposit.
- No queued/assigned cargo mutation.
- No blocked cargo mutation.
- No launch/holder transfer mutation.
- No public `Thing`, `Pawn`, `Map`, `ThingOwner`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, `IShuttleCommandExecutor`, cargo backend, or resource broker exposure.
- No UI, AutoWorkTable, combat, shield, weapon, power, job/work/reservation, pawn, medical, prisoner, mech, launch rule/participant, declarative UI, or assembly placement API.
- No broad cargo backend refactor.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_MINIMAL_CONSUME_EXECPLAN.md`
- This ExecPlan.

## Architecture Constraints

- Cargo truth remains behind controller/cargo backend boundaries.
- Public SDK DTOs contain only copied strings, numbers, booleans, enums, and SDK source DTOs.
- Internal deposit may use Verse/RimWorld live objects only inside internal runtime classes.
- Quote deposit must not create committed cargo, mutate holders, mutate `leftToLoad`, notify transporters, mutate refrigerated cargo, or invalidate caches.
- Deposit must create only after validation/state gate/planner success.
- Deposit must clean up loose created things and roll back/destroy previously added created stacks on failure.
- Deposit success invalidates cargo caches through the controller-level cargo invalidation path.
- Deposit must not use SDK read rows as write handles.
- Implementation must remain split into small classes rather than one cargo transaction super-class.

## Current Worktree Isolation Note

`git status --short` was recorded at the start of P1-04C. The worktree already had many pre-existing dirty/untracked SDK, Cargo UI, AutoWorkTable, runtime, plan, tool, binary, and source files. This PR must not revert them and must not edit unrelated dirty UI/AutoWorkTable/Cargo files.

Intended P1-04C changes are limited to:

- Public SDK transaction/facade/feature/info files.
- Existing external SDK transaction provider.
- New internal external SDK deposit classes.
- `Source/CMC_Shuttle_Extension.csproj` compile includes.
- This ExecPlan and the deposit boundary plan if it needs source-implementation outcome notes.
- `Assemblies/CeleTech_Shuttle.dll` from Release build.

## Touched Files

Expected:

- `Source/API/SDK/ShuttleExternalCargoTransactionModels.cs`: deposit request and transaction enum/failure extensions.
- `Source/API/SDK/ShuttleExternalSDKProviders.cs`: deposit quote/deposit provider methods.
- `Source/API/SDK/ShuttleExternalSDK.cs`: API version and convenience methods.
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`: deposit feature keys.
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`: deposit info flags.
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`: advertised features/info.
- `Source/Runtime/Modules/External/ExternalSDKCargoTransactionProvider.cs`: dispatch deposit quote/deposit.
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositRequestValidator.cs`: copied request validation.
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositPlanner.cs`: no-mutation destination/capacity/region planner.
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositThingFactory.cs`: safe item stack creation/cleanup.
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositExecutor.cs`: add/notify/rollback/cache invalidation.
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositPlan.cs`: internal deposit plan/target/created record models.
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositDiagnostics.cs`: bounded result/log helpers.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes.
- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_FOUNDATION_EXECPLAN.md`: implementation plan and outcome.
- `Assemblies/CeleTech_Shuttle.dll`: refreshed Release DLL after build.

## Migration / Save-Load Risk

No new Scribe fields, save labels, runtime buckets, or durable SDK transaction records are intended. Successful deposit commits new item stacks into existing vanilla transporter holders. Failed deposits must destroy loose created items and remove/destroy any created items already added to holders when rollback is required.

## Implementation Plan / Milestones

### Milestone 1: Public SDK Surface

- Add deposit request DTO and enum values.
- Add provider methods and SDK facade methods.
- Add feature keys/info and version bump.
- Verification: public SDK live type search finds no Verse/RimWorld exposure.

### Milestone 2: Internal Validation And Planning

- Add validator with source/string/count/def/stuff/quality/kind policy.
- Reuse consume state gate for base safety.
- Add planner for normal loaded transporters, active region/filter acceptance, mass/capacity, stack splitting, deterministic target selection, and no mutation.
- Verification: quote path creates no `Thing` and mutates no holders.

### Milestone 3: Factory And Executor

- Add factory that creates plain unspawned item stacks and destroys loose created things on cleanup.
- Add executor that creates/stages, adds to holders, notifies after successful add, rolls back/removes/destroys created things on failure, and invalidates caches only on success.
- Verification: mutation calls are confined to factory/executor.

### Milestone 4: Compile Includes And Validation

- Update `.csproj` compile includes.
- Run Release build, diff check, and targeted forbidden-scope searches.
- Record results and deferred items.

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
rg -n "ThingMaker\.MakeThing" Source\API\SDK Source\Runtime\Modules\External
```

## Manual Test Matrix

No automated SDK test framework is currently known. Manual in-game validation should cover:

- Quote deposit succeeds for plain accepted item with enough normal cargo capacity.
- Quote deposit mutates no cargo.
- Deposit succeeds for a plain item stack under stack limit.
- Deposit succeeds for a count split into multiple stacks.
- Deposit rejects unknown defName.
- Deposit rejects non-item/pawn/corpse/building/minified/plant/filth categories.
- Deposit rejects stuff and quality in first version.
- Deposit rejects no active cargo region.
- Deposit rejects cargo filter mismatch.
- Deposit rejects insufficient capacity and max mass.
- Deposit rejects active launch/holder transfer.
- Deposit cleanup leaves no loose item after add failure injection.
- Success invalidates cargo caches and later cargo read/query sees the new cargo.

## Progress

- [x] Read P1-04C request and P1-04C-A boundary plan.
- [x] Recorded dirty worktree status.
- [x] Implement public SDK deposit surface.
- [x] Implement internal deposit validation/planning/factory/executor/diagnostics.
- [x] Update compile includes.
- [x] Run build and search validation.
- [x] Record outcome.

## Surprises & Discoveries

- `ThingFilter` can be checked by `ThingDef`, so quote deposit does not need temporary `ThingMaker.MakeThing` objects for cargo region filter admission.
- `ThingOwner.TryAdd(thing, false)` keeps created stacks unmerged, which preserves exact rollback by object reference. `AllowMerge` is therefore accepted only as a future/hint field and not used for first-version merge behavior.
- Existing backend `GetAvailableMass` and transporter `MassUsage` provide the conservative queued-mass reservation behavior required by this PR. The planner additionally subtracts external runtime mass before accepting deposit capacity.

## Decision Log

- Decision: Defer stuff and quality support for P1-04C unless a very small safe path is proven while implementing. Reason: the boundary plan calls out both as high-risk item initialization fields.
- Decision: Keep stuff and quality deferred. Reason: the safe first version rejects `MadeFromStuff`, caller `StuffDefName`, `CompQuality`, and caller `Quality` rather than adding partial initialization semantics.
- Decision: Keep the existing `ShuttleExternalSDKInfo` constructor and add a new overload with deposit flags. Reason: avoids unnecessary public constructor source breakage for callers that construct info DTOs.
- Decision: Use a separate deposit diagnostics class rather than expanding consume diagnostics into a generic transaction diagnostics class. Reason: keeps the implementation split focused and avoids a transaction super-class.
- Decision: Quote deposit uses `ThingDef`/`ThingFilter` checks and mass estimates without creating temporary things. Reason: quote must be no-mutation and should avoid cleanup-sensitive temporary objects.

## Outcome / Handoff

- Current state: Implemented `SDK-P1-04C` cargo deposit foundation.
- Public SDK additions:
  - `ShuttleExternalCargoDepositRequest`.
  - `IShuttleExternalCargoTransactionProvider.TryQuoteDeposit`.
  - `IShuttleExternalCargoTransactionProvider.TryDeposit`.
  - `ShuttleExternalSDK.TryQuoteCargoDeposit`.
  - `ShuttleExternalSDK.TryDepositCargo`.
  - `ShuttleExternalCargoTransactionKind.QuoteDeposit` and `Deposit`.
  - Deposit-specific failure reasons.
  - Feature keys `external.cargo.deposit` and `external.cargo.deposit.quote`.
  - SDK API version `1.5.0`.
- Internal split added:
  - `ExternalSDKCargoDepositRequestValidator`
  - `ExternalSDKCargoDepositPlanner`
  - `ExternalSDKCargoDepositThingFactory`
  - `ExternalSDKCargoDepositExecutor`
  - `ExternalSDKCargoDepositDiagnostics`
  - `ExternalSDKCargoDepositPlan`, `ExternalSDKCargoDepositTarget`, `ExternalSDKCargoCreatedRecord`, and `ExternalSDKCargoValidatedDepositRequest`
- ThingDef policy: first version accepts ordinary `ThingCategory.Item` defs with positive stack limit only, and rejects pawn/corpse/minified classes, made-from-stuff defs, quality-comp defs, non-item categories, invalid counts, unknown defs, and unsupported stuff/quality fields.
- Capacity/filter/region behavior: planner requires normal transporters, active normal cargo regions, a region filter that accepts the item def, regular cargo capacity after queued mass and external runtime mass are accounted for, optional `MaxMassKg`, and deterministic stack-to-transporter target selection.
- Quote behavior: validates, state-gates, plans, estimates stack count/mass, and returns success/failure without `ThingMaker`, holder mutation, transporter notification, refrigerated mutation, `leftToLoad` mutation, or cache invalidation.
- Deposit behavior: validates, state-gates, plans, creates unspawned plain item stacks internally, adds them to planned normal cargo holders with merge disabled, notifies transporters after successful add, verifies exact affected count, and invalidates cargo caches only on success.
- Rollback/cleanup behavior: if add or postcondition fails, loose created items are destroyed; previously added created stacks are taken back out of the destination holder, transporter removal is notified, and removed stacks are destroyed. Cleanup failure returns `CleanupFailed`, logs bounded diagnostics, and invalidates cargo caches.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors. This refreshed `Assemblies/CeleTech_Shuttle.dll`.
  - `git diff --check`: passed with no whitespace errors. Git reported LF/CRLF warnings on pre-existing dirty tracked files.
  - `rg -n "LegacyBridge|UI/V2|UI\.V2" Source`: no matches.
  - Transfer/reserve API search in `Source\API\SDK` and `Source\Runtime\Modules\External`: no matches.
  - Queue mutation search in `ExternalSDKCargo*.cs`: no `leftToLoad`, `AddToTheToLoadList`, or `CleanUpLoadingVars` matches.
  - Refrigerated mutation search in `ExternalSDKCargo*.cs`: no refrigerated registry/record/transfer/launch mutation matches.
  - Public SDK live type search: no `using Verse`, `using RimWorld`, `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, or `IShuttleCommandExecutor` matches.
  - Launch/rule/pawn/UI/combat/shield/power/job provider search: no matches.
  - Public controller/backend/command executor exposure search: no matches.
  - `ThingMaker.MakeThing` search in SDK/external modules: one expected match in `ExternalSDKCargoDepositThingFactory` only.
- Deferred remains unchanged: transfer API, durable reserve API, refrigerated deposit, queued deposit, blocked cargo deposit, live item handles, target region selection, stuff, quality, hit points, minified/building/pawn/corpse/special item support, launch/rule/pawn/medical/prisoner/mech/UI/combat/shield/weapon/power/job/work services, and assembly placement tags.

## SDK-P1-04C-A: Cargo Deposit Correctness Closeout

### Worktree Isolation

`git status --short` was recorded before this closeout. The worktree still contains the pre-existing dirty/untracked SDK, Cargo UI, AutoWorkTable, runtime, plan, tool, binary, and source files called out above. This closeout did not revert or edit unrelated dirty Cargo/UI/AutoWorkTable files.

Files intentionally changed by this closeout:

- `Source/Runtime/Modules/External/ExternalSDKCargoDepositRequestValidator.cs`
- `Source/Runtime/Modules/External/ExternalSDKCargoDepositExecutor.cs`
- `plans/EXTERNAL_SDK_P1_CARGO_DEPOSIT_FOUNDATION_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll` after successful Release build

### Audit Results

Public API boundary:

- `ShuttleExternalCargoDepositRequest` exposes only copied SDK-safe values: source DTO, strings, count, mass limit, and booleans.
- Public SDK provider/facade exposes only quote/consume/deposit surfaces currently intended.
- No public `Thing`, `Pawn`, `Map`, `ThingOwner`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, cargo backend, or command executor exposure was found.
- No transfer, durable reserve, refrigerated, launch, pawn, UI, combat, shield, power, job, or work provider API was added.

Quote no-mutation:

- `TryQuoteDeposit` validates, state-gates, plans, and returns a structured dry-run result.
- Quote path does not call `ThingMaker.MakeThing`, `TryAdd`, `Notify_ThingAdded`, `Notify_ThingRemoved`, cache invalidation, `leftToLoad`, or refrigerated cargo mutation.
- Planner uses `ThingDef` plus `ThingFilter.Allows(ThingDef)` and mass estimates, so quote creates no temporary loose item.

Validator / `ThingDef` policy:

- Validator requires source trace, bounds strings, requires and resolves `ItemDefName` internally, rejects unknown defs, invalid count, invalid `MaxMassKg`, non-exact requests, stuff input, quality input, non-item categories, pawn/corpse/minified classes, made-from-stuff defs, quality-comp defs, and non-positive stack limit.
- Validator accepts no arbitrary type names, constructors, class names, live object handles, or special creation metadata.
- Tiny fix: non-exact deposit requests now return `InvalidRequest` instead of `PartialApplyRejected`, because this is a request validation failure rather than an execution-time partial-apply failure.

Planner capacity/filter/region:

- Planner resolves normal cargo transporters only, requires active cargo regions, checks region filters before creation, chooses destinations deterministically by transporter order, splits by stack limit, and performs no mutation.
- Planner does not inspect or mutate `leftToLoad`, refrigerated cargo, launch staging, holder transfer staging, blocked cargo, or SDK read rows as write handles.
- Capacity checks use backend available mass, subtract external runtime mass, and then check per-transporter `MassCapacity - MassUsage - reservedMass`; vanilla `MassUsage` remains the queued/loaded mass reservation source used by existing cargo capacity paths.

Factory creation/cleanup:

- Factory only runs after validated plan success.
- `ThingMaker.MakeThing` is confined to `ExternalSDKCargoDepositThingFactory`.
- Factory creates unspawned plain item stacks, sets stack count from planner targets, never map-spawns, never assigns faction/owner/arbitrary comp data, and supports no stuff or quality.
- Factory destroys already-created loose things on mid-list creation failure.

Executor add/rollback/cleanup:

- Executor creates all planned stacks, adds only to normal loaded cargo destination holders, notifies `Notify_ThingAdded` only after successful holder add, and invalidates cargo caches on success.
- If a target becomes unavailable or add fails, it destroys remaining loose created things and rolls back previously added records.
- Rollback takes created records back out of the destination holder, calls `Notify_ThingRemoved` for removed cargo, and destroys removed stacks.
- Cleanup failure invalidates cargo caches and returns `CleanupFailed`; full-cleanup expected failures do not dirty caches.

`TryAdd(..., false)` non-merge:

- Tiny fix: executor now documents the non-merge assumption and verifies immediately after `TryAdd(thing, false)` that the destination holder still contains the exact created stack object.
- If identity is not preserved, the executor fails closed, destroys uncommitted created stacks, rolls back earlier additions, and returns `PartialApplyRejected` or `CleanupFailed`.

Transporter notification:

- Quote path calls no transporter notify.
- Deposit calls `Notify_ThingAdded` after holder add and post-add identity verification.
- Rollback calls `Notify_ThingRemoved` after taking a created stack back out of the holder.
- Loose unadded cleanup does not notify transporters.

Cache invalidation:

- Success invalidates cargo inventory/snapshot caches through `controller.InvalidateCargoInventorySnapshotCaches()`.
- Cleanup failure also invalidates caches because holder state may have changed.
- Quote, validation failures, planning failures, and fully cleaned expected executor failures do not invalidate caches.

Diagnostics / result:

- Deposit diagnostics sanitize/copy raw request source and item def on validation/exception failures, reuse validated copied source on later failures/success, bound messages to 512 chars, and log only internal cleanup/partial/internal failures through bounded logs.
- Result fields remain meaningful for availability, success, dry-run, kind, failure reason, message, requested/matched/affected counts, stack count, mass, item def, source, tick, and diagnostics.
- Results expose no internal targets, holders, transporters, `ThingDef`, or live things.

### Progress

- [x] Read closeout request and deposit boundary/foundation plans.
- [x] Re-recorded current dirty worktree status.
- [x] Audited public API boundary, quote path, validator, planner, factory, executor, transporter notify, cache invalidation, diagnostics, and forbidden scope.
- [x] Applied tiny correctness fixes only.
- [x] Ran Release build, diff check, and targeted forbidden-scope searches.
- [x] Recorded closeout outcome.

### Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: passed, 0 warnings, 0 errors. This refreshed `Assemblies/CeleTech_Shuttle.dll`.
- `git diff --check`: passed with no whitespace errors. Git reported LF/CRLF warnings on pre-existing dirty tracked files.
- `rg -n "LegacyBridge|UI/V2|UI\.V2" Source`: no matches.
- Transfer/reserve API search in `Source\API\SDK` and `Source\Runtime\Modules\External`: no matches.
- Queue mutation search in `ExternalSDKCargo*.cs`: no `leftToLoad`, `AddToTheToLoadList`, or `CleanUpLoadingVars` matches.
- Refrigerated mutation search in `ExternalSDKCargo*.cs`: no refrigerated registry/record/transfer/launch mutation matches.
- Public SDK live type search: no `using Verse`, `using RimWorld`, `ThingOwner`, `Thing`, `Pawn`, `Map`, `CompTransporter`, `ThingDef`, `ThingFilter`, `TransferableOneWay`, `ShuttleController`, or `IShuttleCommandExecutor` matches.
- Launch/rule/pawn/UI/combat/shield/power/job provider search: no matches.
- Public controller/backend/command executor exposure search: no matches.
- `ThingMaker.MakeThing` search in SDK/external modules: one expected match in `ExternalSDKCargoDepositThingFactory` only.
- Deposit mutation locality search: `TryAdd`, `Notify_ThingAdded`, `Notify_ThingRemoved`, and cache invalidation appear only in the internal deposit executor; `ThingMaker.MakeThing` appears only in the internal deposit factory.
- No automated SDK test framework pattern was introduced. Static validation and manual test coverage remain recorded in this ExecPlan.

### Decision Log

- Decision: Keep `RequireExactCount=false` as a rejected first-version request. Reason: P1-04C deposit supports exact count only; partial deposit belongs to a future policy PR.
- Decision: Return `InvalidRequest` for non-exact deposit requests. Reason: the request is invalid before execution, so `PartialApplyRejected` was unnecessarily execution-flavored.
- Decision: Add an executor post-add identity check instead of implementing merge support. Reason: rollback currently relies on exact created object identity, and broad stack merge support is outside this closeout.
- Decision: Keep all stuff, quality, target-region, live-handle, queued, blocked, refrigerated, transfer, and durable reserve surfaces deferred. Reason: this closeout is safety hardening only.

### Outcome

- Current state: `SDK-P1-04C` cargo deposit foundation is audited and minimally corrected.
- Deposit remains limited to internally-created plain item stacks into normal loaded cargo.
- Public SDK boundary remains copied DTO based with no live Verse/RimWorld or controller/backend exposure.
- Quote remains no-mutation.
- Deposit execution now fails closed if holder add semantics do not preserve the created stack identity needed for rollback.
- P1-04C is stable enough to proceed toward later diagnostics/transfer planning, while the following remain explicitly deferred: transfer API, durable reserve API, refrigerated deposit, queued deposit, blocked cargo deposit, live item handles, target region selection, stuff, quality, hit points, minified/building/pawn/corpse/special item support, launch/rule/pawn/medical/prisoner/mech/UI/combat/shield/weapon/power/job/work services, and assembly placement tags.
