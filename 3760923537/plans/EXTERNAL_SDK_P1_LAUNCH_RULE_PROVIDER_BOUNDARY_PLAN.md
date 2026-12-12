# External SDK P1 Launch Rule Provider Boundary Plan

## Purpose / Big Picture

Create a docs-only safety boundary for a future External SDK Launch Rule Provider.
External SDK P1 now has read-only launch read/quote, but launch remains one of the
highest-risk areas in the mod because targeters, energy spending, cooldown writes, cargo
handoffs, holder transfer, refrigerated cargo export, skyfallers, world objects, arrival
actions, and rollback all converge at launch time.

The future rule provider should let third-party integrations contribute copied launch
warnings/blockers without becoming launch execution, target selection, transfer
participation, or a broad callback layer. This plan defines that boundary before any
source implementation.

## Scope

- Audit current launch validation and readiness topology.
- Audit the existing external runtime `PreLaunchValidate` callback.
- Define a future Launch Rule Provider purpose and participation policy.
- Define copied read-only context and result shapes.
- Compare registration/discovery options and recommend a conservative first design.
- Define exception, diagnostics, determinism, performance, feature-key, and safety
  policies.
- Recommend an exact next source PR scope.
- Run docs-only validation and targeted searches.

## Non-Goals

- No C# source changes.
- No public API additions.
- No feature key changes.
- No SDK version bump.
- No DLL refresh.
- No launch rule provider implementation.
- No launch participant implementation.
- No launch execute API.
- No targeter API.
- No destination-specific quote.
- No transfer hooks.
- No cargo, holder, pawn, or refrigerated mutation.
- No arrival hooks.
- No world object, map, or arrival action exposure.
- No controller or command executor exposure.
- No gameplay behavior changes.
- No UI polish.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.
- No build-required example project.
- No new test framework.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_FOUNDATION_EXECPLAN.md`
- This ExecPlan.

## Architecture Constraints

- `AssemblyState` stores installed topology and static configuration.
- `ShuttleProfile` is rebuildable derived capability data and must not store runtime
  truth.
- `RuntimeState` stores durable live values, cooldowns, module runtime buckets, and
  other save-loaded runtime truth.
- UI and SDK read paths must use copied read models/read ports.
- Writes must go through commands, runtime systems, or owned services, not third-party
  callbacks that receive internal state.
- Cargo truth remains behind the cargo backend/controller boundary.
- Holder transfer, launch cargo handoff, refrigerated launch export, rollback, restore,
  skyfaller, arrival action, and world object logic remain internal launch execution
  systems.
- Future rule provider design must use small interfaces and DTOs, not a super class or
  broad service locator.

## Touched Files

- `plans/EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_BOUNDARY_PLAN.md`: new docs-only boundary
  plan and safety audit.

No source files, project files, DLLs, Defs, Languages, UI, Cargo, AutoWorkTable, launch
execution, or release assets should be changed for this PR.

## Migration / Save-Load Risk

This PR is docs-only and changes no save/load behavior.

The future first rule provider implementation should not add persisted provider
instances, Scribe labels, runtime buckets, holder records, world object payload fields,
skyfaller payload fields, or migration behavior. Runtime diagnostics for rule
evaluation should be bounded, copied, and non-persistent unless a later plan explicitly
designs save/load behavior.

## Worktree Isolation Note

`git status --short` was recorded at the start of this task. The worktree already
contained pre-existing modified/untracked SDK, Cargo UI, AutoWorkTable, runtime, docs,
plan, tool, binary, and source files from earlier work, including the P1-05B/P1-05C
launch read/quote files. This plan must not revert those changes and must not edit
unrelated dirty files.

The intended docs-only change for P1-06A is limited to:

- `plans/EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_BOUNDARY_PLAN.md`

## Current Launch Validation Topology Audit

| Path | Entry point | Current purpose | Calls external code? | Mutates state? | Used by SDK read? | Used by actual launch? | Safe to extend? | Notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| SDK Launch Read / Quote | `ShuttleExternalSDK.TryGetLaunchReadSnapshot`, `TryQuoteLaunch`, `ExternalSDKLaunchReadProvider` | Builds copied destination-independent launch read/quote DTOs. | No third-party launch callbacks after P1-05C. | No launch/cargo/world mutation. Existing read helpers may repair missing buckets through `EnsureInitialized`. | Yes. | No. | Yes, only with copied read-only rule evaluation. | Uses `BuildAssemblyReadinessIssuesForExternalLaunchRead`, which skips external runtime prelaunch callbacks. |
| UI/read-model readiness | `ShuttleController.BuildAssemblyReadinessIssues` and `ShuttleControllerReadinessIssueBuilder` | Builds UI/launch checklist `ProfileBuildIssue` rows from profile, assembly, cargo, holder, refrigerated, environment, runtime, and module facts. | Yes, through full module runtime `PreLaunchValidate`, including external runtime adapter. | Mostly read-model work, but can repair runtime buckets, rebuild assembly indexes, append dev diagnostics, and external adapter can mark runtime failure on exception. | No after P1-05C. | Indirectly, launch execution input includes readiness issues and validator checks them again. | Not for SDK read rule providers without a separate no-side-effect path. | Good semantics reference, but not a pure third-party SDK read layer. |
| Actual map launch confirm validation | `ConfirmLaunchCommand` -> `ElectricShuttleLaunchService.ExecuteLaunch` -> `ShuttleLaunchValidator.Validate` | Final validation before spending energy, committing cargo, exporting holders, spawning skyfallers, and notifying launch success. | Yes, through module runtime `PreLaunchValidate`. | The validator is mostly read-like; `ExecuteLaunch` mutates energy, cooldown, cargo, holders, refrigerated cargo, skyfallers, world/arrival state, and callbacks. | No. | Yes. | High risk. Defer rule provider participation. | Destination, arrival action, world object, and map-specific checks live here. |
| World targeter hover/click validation | `BeginLaunchTargetingCommand` -> `ShuttleWorldTargetingService.BeginTargeting` -> `Find.WorldTargeter` | Opens world targeting, builds hover labels, validates destination, builds arrival options, and confirms launch through command executor. | It can call RimWorld/world object arrival option code. It does not call external runtime prelaunch. | Mutates UI targeter/window state; launch mutation happens only after `ConfirmLaunchCommand`. | No. | It feeds actual launch confirmation. | No for public rule provider in P1-06B. | Uses live `GlobalTargetInfo`, `WorldObject`, `TransportersArrivalAction`, and `FloatMenuOption`. |
| Caravan-held launch validation/execution | `ModularShuttleCaravanLaunchService.CreateLaunchGizmo`, `BeginTargeting`, `ValidateDestination`, `ExecuteLaunch` | Handles shuttle launch while the shuttle is held by a caravan. | No external runtime prelaunch path was found in current caravan launch service. | Validation reads; execute spends energy, writes cooldown, removes shuttle from inventory, creates `TravellingTransporters`, adds world object, and destroys caravan. | No. | Yes, for caravan-held shuttles. | High risk and separate from P1-06B. | P1-05C conservatively reports non-spawned SDK host state as `Unknown`. |
| External runtime prelaunch callback | `ShuttleModuleRuntimeCoordinator.PreLaunchValidate` -> `ShuttleRuntimeLaunchCallbackDispatcher` -> `ExternalShuttleModuleRuntimeSystemAdapter.PreLaunchValidate` | Lets module runtime systems block actual launch through a reason string. | Yes, calls third-party `IShuttleExternalModuleRuntimeSystem.PreLaunchValidate`. | Contract says read-only, but adapter may prepare state and marks external runtime execution failed if the callback throws. | No after P1-05C. | Yes. | Keep separate from rule provider. | Execution-adjacent, stateful failure policy. Do not reuse for SDK read snapshots. |
| External runtime launch success callback | `ElectricShuttleLaunchService.NotifyModuleRuntimeLaunchSucceeded` -> runtime dispatcher -> adapter `OnLaunchSucceeded` | Notifies module runtime systems after launch transaction success. | Yes. | Can mutate module-owned runtime state and marks runtime failure if callback throws. | No. | Yes, after successful launch. | Not relevant to rule provider. | This is lifecycle notification, not validation. |

## Existing External Runtime Prelaunch Callback Audit

The current callback is:

- Interface: `IShuttleExternalModuleRuntimeSystem.PreLaunchValidate(...)`.
- Public context: `ShuttleExternalLaunchValidationContext`.
- Context contents: `ShuttleExternalLaunchModuleInfo` and
  `IShuttleExternalRuntimeStateReader`.
- Implementation path:
  `ShuttleModuleRuntimeCoordinator.PreLaunchValidate` ->
  `ShuttleRuntimeLaunchCallbackDispatcher.PreLaunchValidate` ->
  `ExternalShuttleModuleRuntimeSystemAdapter.PreLaunchValidate`.

Important properties:

- The public validation context does not expose host, profile, cargo, power, target,
  world object, map, arrival action, controller, command executor, or state store sink.
- Third-party code receives a read-only runtime state reader, not the writable external
  runtime state store.
- The adapter can still mutate internal external runtime failure state if a callback
  throws by calling `MarkRuntimeExecutionFailed`.
- The adapter can block launch if the external runtime is disabled, failed, or cannot be
  prepared for the call.
- The actual map launch validator calls this path.
- The UI/read-model readiness path calls this path.
- P1-05C removed this path from SDK launch read snapshots because SDK read/quote must not
  trigger execution-adjacent third-party callbacks or mark runtime failure as a read side
  effect.

Decision: future Launch Rule Provider must remain separate from
`PreLaunchValidate`. `PreLaunchValidate` is an execution-adjacent callback with a
stateful failure policy. Rule provider evaluation needs a read-only copied context, a
bounded diagnostics policy, and an exception policy that does not mutate external runtime
failure state.

## Future Launch Rule Provider Purpose

The future Launch Rule Provider should narrowly allow third-party integrations to
contribute copied launch warnings/blockers to:

- SDK launch read/quote issue rows.
- SDK launch rule diagnostics.
- Potential future actual launch validation, only after a separate closeout.

It must not:

- execute launch;
- select targets;
- mutate cargo;
- mutate holders;
- mutate pawns;
- mutate energy or cooldown;
- create arrival actions;
- create world objects;
- create skyfallers;
- provide launch participant or transfer logic;
- provide targeter options;
- run command callbacks;
- receive controller, command executor, cargo backend, power sink, runtime state store
  sink, or live Verse/RimWorld objects.

## Rule Provider Participation Policy

Recommended staged policy: choose Option 1 for P1-06B.

### Option 1: Read-Snapshot Foundation

Rule providers contribute to SDK Launch Read / Quote issue rows and diagnostics only.
They do not participate in actual launch validation yet.

Pros:

- Keeps the first implementation read-only.
- Avoids changing gameplay behavior.
- Avoids launch execution, targeter, holder/cargo transfer, and rollback risk.
- Allows provider context/result/diagnostics to stabilize before enforcement.
- Matches the P1-05B/P1-05C launch read/quote safety boundary.

Cons:

- A provider blocker may make SDK `CanLaunchNow` or rule status conservative while the
  internal vanilla launch flow could still launch.
- Documentation must clearly say SDK rule blockers are not enforced by actual launch
  until a later implementation explicitly wires them in.

Recommendation:

- P1-06B should implement read-snapshot only rule evaluation.
- If rule results affect `CanLaunchNow`, expose a clear field indicating the issue is
  SDK-evaluated and not actual-launch-enforced.
- Actual launch validation participation should be deferred to P1-06C.

### Option 2: Validation Foundation

Rule providers participate in actual launch validation in the first implementation.

Risk:

- Requires deterministic exception/failure policy.
- Requires deciding fail-open versus fail-closed.
- Requires integration into map launch and possibly caravan launch.
- Could affect gameplay and rollback expectations.

Recommendation:

- Do not choose this route for P1-06B.
- Revisit only after the read-snapshot provider layer and diagnostics are stable.

## Future Rule Context Design

Potential future public type:

- `ShuttleExternalLaunchRuleContext`

The context should be copied and read-only. Candidate fields:

- `SdkVersion`
- `HostStableId`
- `ProfileRevision`
- `TicksGame`
- `HostStateKind`
- `ShuttleExternalLaunchReadinessSnapshot`
- `ShuttleExternalLaunchPayloadSnapshot`
- `ShuttleExternalLaunchCostSnapshot`
- `ShuttleExternalLaunchCooldownSnapshot`
- existing copied issue rows from core readiness
- provider source trace for the current evaluator if needed

Avoid recursion: if the context carries a launch read snapshot, it should be the base
snapshot before external launch rule provider rows are appended, or the type should name
that clearly, such as `BaseLaunchReadSnapshot`.

Do not include:

- `Thing`
- `Pawn`
- `Map`
- `WorldObject`
- `MapParent`
- `GlobalTargetInfo`
- `LocalTargetInfo`
- `TransportersArrivalAction`
- `CompTransporter`
- `ActiveTransporter`
- `ThingOwner`
- `ThingDef`
- `WorldObjectDef`
- `ShuttleController`
- `IShuttleCommandExecutor`
- runtime state store sink
- energy sink
- command callbacks
- cargo transaction provider
- cargo backend
- live cargo rows as write handles

## Future Rule Result Design

Potential future public types:

- `ShuttleExternalLaunchRuleResult`
- `ShuttleExternalLaunchRuleIssue`
- `ShuttleExternalLaunchRuleSeverity`
- `ShuttleExternalLaunchRuleEvaluationStatus`

Candidate fields:

- provider key
- owner package id
- local provider key
- rule key
- severity
- `BlocksLaunch`
- `EnforcedInActualLaunch` or equivalent explicit enforcement field
- message key
- fallback message
- source id
- reference id
- diagnostic code
- optional suggested action key string only
- evaluation status
- evaluation duration ticks if useful

No delegates, no actions, no UI navigation callbacks, no target callbacks, and no
command callbacks.

## Registration / Discovery Options

| Option | Determinism | Save/load risk | Ergonomics | Source attribution | Disable broken provider | Live object risk | Read snapshot fit | Assessment |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Global static registry | Good if sorted by full key. | Low if registrations are not saved. | Good for mod authors. | Good with owner/local key. | Possible through health/diagnostics and future config. | Low if providers are stateless. | Good. | Recommended first design. |
| Def-based registration | Good through Def load order, but requires XML/API bridge. | Low/medium because Def names become compatibility surface. | Mixed. | Good through Def/mod metadata. | Possible through patches/config. | Low. | Good, but more ceremony. | Consider later if authors need data-only rules. |
| Profile contributor style registry | Good. | Low. | Familiar inside current architecture. | Good. | Possible. | Low. | Good. | Useful pattern, but launch rules should remain a distinct registry, not profile build contribution. |
| External runtime module-owned provider | Tied to installed module instances. | Medium because runtime state/lifecycle exists. | Good for module-owned rules. | Good. | Existing runtime enable/failure controls exist. | Medium because it sits near runtime callbacks. | Risky for SDK read if it reuses runtime callback path. | Defer or wrap through a pure copied provider interface. |
| SDK host-discovered provider | Host-specific and flexible. | Low if not saved. | Harder for third parties to attach globally. | Mixed. | Host-specific. | Medium if host seams leak internals. | Mixed. | Not first choice. |
| Hybrid source-traced registry | Good if registry is primary and host only supplies copied context. | Low. | Good. | Good. | Good. | Low. | Good. | Recommended direction if module-owned providers are later needed. |

Recommended first design:

- Use an explicit global static registry similar to external runtime/profile contributor
  patterns.
- Registration key = normalized `ownerPackageId + "/" + localProviderKey`.
- First registration wins; duplicates are rejected and logged once.
- Provider instances are not saved.
- Provider metadata is copied into diagnostics and integration health.
- Providers must be stateless or reconstructible.
- Evaluation order is deterministic by full provider key.
- Providers must not retain live host/controller references.
- No broad service locator exposes internals.

## Exception And Failure Policy

Recommended P1-06B policy:

- SDK read/quote path catches provider exceptions per provider.
- One broken provider must not fail the entire launch read snapshot.
- The evaluator should add a bounded diagnostic warning/blocker issue such as
  `external-launch-rule-provider-exception`.
- Provider exception messages should be clamped.
- Provider failures should not mark `ExternalModuleRuntimeState` failed.
- Provider failures should not be saved.
- Diagnostics should be bounded and copied.
- Repeated provider exceptions should be counted in non-persistent diagnostics and
  surfaced in integration health or a dedicated launch rule diagnostics provider.

Actual launch validation policy:

- Defer actual launch integration to P1-06C.
- If implemented later, use explicit provider metadata to choose fail-closed behavior.
- Do not let provider exceptions crash launch UI, targeter, or execution.
- Do not call rule providers after energy/cooldown/cargo/holder mutation has started.

## Determinism / Performance / Caching Policy

Future evaluator constraints:

- Evaluate synchronously on the main gameplay thread.
- No async/background work.
- No world scanning.
- No cargo scanning outside supplied copied snapshots.
- No targeter access.
- No allocations of live game objects.
- No per-tick polling; evaluate only when a launch read/quote snapshot is requested or a
  bounded diagnostics snapshot is requested.
- Sort providers by full provider key for deterministic order.
- Suggested first caps:
  - max providers evaluated: 64
  - max issues per provider: 8
  - max total external rule issues: 128
  - max message length: 512
  - max key/source field length: 128
- Timeout policy is not reliable in single-threaded RimWorld gameplay. Prefer cheap
  synchronous rules, caps, diagnostics, and provider health warnings.
- Optional caching may be keyed by profile revision, ticks game, host stable id, cargo
  mass/count summary, cooldown fields, and provider registry revision. Do not cache live
  objects.

## Diagnostics / Health Policy

Future diagnostics should include copied bounded facts such as:

- registered provider count
- enabled provider count, if enablement exists
- evaluated provider count
- last evaluation status by provider
- exception count by provider
- issue count by provider
- failure summaries
- source summaries
- records truncated flag

Placement options:

- Integration health report: good for provider registration and coarse failure state.
- Launch read snapshot: good for current issue rows and a small evaluation summary.
- Dedicated launch rule diagnostics provider: good for dev/support records once the
  surface needs bounded recent history.

Recommendation:

- P1-06B should add minimal launch read issue rows and a small diagnostics summary.
- A dedicated `external.launch.rule_diagnostics` surface can be a follow-up if recent
  records or source summaries become useful.

## Feature Key Policy

Do not add feature keys in P1-06A.

Potential future keys:

- `external.launch.rules`
- `external.launch.rule_provider`
- `external.launch.rule_diagnostics`

Do not add keys for:

- `external.launch.participant`
- `external.launch.execute`
- `external.launch.targeting`
- `external.launch.transfer_hook`

## Security / Safety Constraints

Future Launch Rule Provider must not expose or allow:

- controller
- command executor
- live Verse/RimWorld objects
- cargo backend
- cargo transaction provider as mutation handle
- runtime state store sink
- power sink
- holder transfer APIs
- arrival action APIs
- targeter callbacks
- launch execute calls
- direct UI callbacks
- mutable global state that changes launch behavior unpredictably

## Relationship To Launch Participant

Rule provider and participant are separate concepts:

- Rule provider: read-only/evaluation-only; produces copied warning/blocker issues.
- Participant: future transfer/manifest/launch lifecycle participant; may need holder,
  cargo, pawn, refrigerated, rollback, restore, and arrival semantics.

Launch participant remains deferred until:

- rule provider boundary is stable;
- actual launch validation integration is audited;
- holder, cargo, pawn, and refrigerated transfer boundaries are explicitly designed;
- rollback and emergency recovery semantics are documented;
- save/load behavior for any participant-owned launch state is designed.

## Exact Recommended Next Source PR Scope

Recommended next PR:

`SDK-P1-06B: Launch Rule Provider Read-Snapshot Foundation`

Scope:

- Add public copied rule provider DTOs/interfaces.
- Add explicit source-traced provider registration.
- Add an internal evaluator split into small classes: registry, context builder, result
  sanitizer, evaluator, diagnostics recorder, and launch issue mapper.
- Evaluate providers into copied issue rows for SDK Launch Read / Quote only.
- Surface source/evaluation status in copied diagnostics.
- Add feature keys and SDK version bump only in the implementation PR.
- Update usage guide.
- Add compile includes if new C# files are added.

Non-scope for P1-06B:

- No actual launch validation integration.
- No launch execute/confirm API.
- No targeter API.
- No participant or transfer hook.
- No cargo/holder/pawn/refrigerated mutation.
- No world object/map/arrival action exposure.
- No controller, command executor, cargo backend, runtime state store sink, or power sink
  exposure.

Higher-risk follow-up:

`SDK-P1-06C: Launch Rule Provider Validation Participation Plan / Closeout`

Only consider actual launch validation after P1-06B proves the provider context,
diagnostics, performance, and exception policy are stable.

## Verification Commands

Docs-only validation:

```powershell
git diff --check
```

Search checks:

```powershell
rg -n "LaunchRuleProvider|IShuttleExternalLaunchRule|external\.launch\.rule|external\.launch\.rules" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "LaunchParticipant|external\.launch\.participant|external\.launch\.execute|external\.launch\.targeting" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "BeginTarget|WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|CommitLaunchCargo|RollbackLaunchCargo|HolderLaunchTransfer|TryExportColdCargo|CreateLeavingSkyfaller|TransportersArrivalAction" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "using Verse|using RimWorld|\bThing\b|\bPawn\b|\bMap\b|\bWorldObject\b|\bCompTransporter\b|\bActiveTransporter\b|\bThingOwner\b|\bThingDef\b|\bTransportersArrivalAction\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

Build is intentionally skipped for this docs-only plan if no source files change.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Future P1-06B manual/static validation should cover:

- provider registration order and duplicate rejection
- provider exception converted to copied diagnostic issue
- provider issues appear in SDK launch read/quote only
- actual launch validation behavior unchanged
- no targeter opens during SDK read/quote
- no energy/cooldown/cargo/holder/runtime mutation during provider evaluation

## Progress

- [x] Recorded dirty worktree with `git status --short`.
- [x] Read P1-06A request.
- [x] Read controlling plan format and launch read/quote plans.
- [x] Audited current launch validation, targeter, execution, caravan, external runtime,
  SDK read/quote, registration, and diagnostics paths.
- [x] Created Launch Rule Provider boundary plan.
- [x] Run docs-only validation and update outcome.

## Surprises & Discoveries

- P1-05C already created the key separation needed for future rule providers: SDK
  launch read now avoids external runtime `PreLaunchValidate`, while internal UI/launch
  readiness still uses the full prelaunch path.
- Caravan-held launch has its own targeting/execution path and should not be assumed to
  share map-side validation or future rule-provider enforcement.
- Existing launch read/quote already has copied issue rows that can host a future
  read-only provider layer, but actual launch enforcement should remain deferred.

## Decision Log

- Decision: recommend P1-06B as read-snapshot only. Reason: this preserves the stable
  read-only foundation and avoids launch execution/rollback risk.
- Decision: do not reuse external runtime `PreLaunchValidate` for rule provider
  evaluation. Reason: it is execution-adjacent and can mark runtime failure on exception.
- Decision: recommend explicit source-traced registry with deterministic sorted
  evaluation. Reason: it matches existing external registry patterns while avoiding
  saved provider instances and live object retention.
- Decision: defer launch participant design. Reason: participant semantics require
  transfer, rollback, restore, holder, cargo, pawn, refrigerated, and save/load planning.

## Outcome / Handoff

Completed docs-only P1-06A boundary plan.

What changed:

- Added this focused Launch Rule Provider boundary plan.
- No C# source files were intentionally changed.
- No public API was added.
- No feature key was added.
- No SDK version bump was made.
- No DLL was refreshed for this docs-only task.

Topology audit conclusion:

- SDK Launch Read / Quote is the safe first integration point for future launch rule
  provider rows.
- UI/read-model readiness and actual launch validation remain useful semantic references
  but are not pure SDK read paths because they can call module runtime prelaunch
  validation.
- World targeter and caravan-held launch paths remain separate high-risk launch flows.
- External runtime `PreLaunchValidate` must remain separate from future rule provider
  evaluation.

Recommended P1-06B:

- `SDK-P1-06B: Launch Rule Provider Read-Snapshot Foundation`
- Add a copied read-only rule provider layer for SDK Launch Read / Quote issue rows and
  diagnostics only.
- Do not integrate with actual launch validation until a later closeout.

Validation:

- `git diff --check` passed. Git reported existing LF-to-CRLF normalization warnings for
  dirty worktree files, but no whitespace errors.
- `rg -n "LaunchRuleProvider|IShuttleExternalLaunchRule|external\.launch\.rule|external\.launch\.rules" Source\API\SDK Source\Runtime\Modules\External`
  returned no matches.
- `rg -n "LaunchParticipant|external\.launch\.participant|external\.launch\.execute|external\.launch\.targeting" Source\API\SDK Source\Runtime\Modules\External`
  returned no matches.
- `rg -n "BeginTarget|WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|CommitLaunchCargo|RollbackLaunchCargo|HolderLaunchTransfer|TryExportColdCargo|CreateLeavingSkyfaller|TransportersArrivalAction" Source\API\SDK Source\Runtime\Modules\External`
  returned only pre-existing non-P1-06A source hits:
  - `Source\Runtime\Modules\External\ExternalRuntimeContextFactory.cs:47`
    (`TryConsumeStoredEnergyWd`, older external runtime API delegate).
  - `Source\Runtime\Modules\External\ExternalSDKCargoTransactionStateGate.cs:49-50`
    (`CompShuttleHolderLaunchTransferState`, cargo transaction state gate read).
- `rg -n "using Verse|using RimWorld|\bThing\b|\bPawn\b|\bMap\b|\bWorldObject\b|\bCompTransporter\b|\bActiveTransporter\b|\bThingOwner\b|\bThingDef\b|\bTransportersArrivalAction\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK`
  returned no matches.

Build skipped: this PR is docs-only and no source files were changed for P1-06A.
