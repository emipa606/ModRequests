# External SDK P1 Launch Rule Provider Read Snapshot Foundation

## Purpose / Big Picture

Implement the first read-only External SDK Launch Rule Provider surface. Third-party
providers can register copied rule checks that add warning/blocker issue rows and
bounded diagnostics to SDK Launch Read / Quote snapshots.

This is intentionally a read-snapshot foundation only. External rule blockers can affect
SDK readiness fields, but they are explicitly marked as SDK-evaluated and not enforced
by the actual launch validator.

## Scope

- Add public copied rule provider DTOs, interface, diagnostics, and registry.
- Add deterministic source-traced provider registration.
- Add small internal context builder, evaluator, sanitizer, diagnostic record, and issue
  mapper classes.
- Integrate external rule issue rows into SDK Launch Read / Quote only.
- Add explicit SDK-only enforcement markers to copied launch issue/readiness/read/quote
  data.
- Add `external.launch.rules` and `external.launch.rule_provider` feature keys.
- Bump SDK API version from `1.6.0` to `1.7.0`.
- Update the SDK usage guide with minimal launch rule provider guidance.
- Update explicit `.csproj` compile includes.
- Refresh `Assemblies/CeleTech_Shuttle.dll` after a successful Release build.

## Non-Goals

- No actual launch validation integration.
- No `PreLaunchValidate` reuse.
- No launch execute, confirm, targeter, participant, transfer hook, or arrival API.
- No destination-specific quote.
- No cargo handoff, holder transfer, refrigerated launch transfer, pawn/cargo/holder,
  energy, cooldown, skyfaller, world object, map, or arrival action mutation.
- No controller, command executor, cargo backend, runtime state store sink, power sink,
  or live game object exposure.
- No gameplay behavior changes.
- No UI polish.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.
- No save/load schema changes.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_BOUNDARY_PLAN.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_READ_QUOTE_FOUNDATION_EXECPLAN.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_BOUNDARY_PLAN.md`
- This ExecPlan.

## Architecture Constraints

- Public SDK surfaces expose copied DTOs only.
- Rule provider context must be built from already-copied launch read facts.
- Rule provider evaluation must not call launch execution, targeters, cargo/holder
  transfer, energy/cooldown mutation, or external runtime `PreLaunchValidate`.
- Providers are registered in a static source-traced registry and are not persisted.
- Provider order is deterministic by full provider key.
- Exceptions are converted to bounded diagnostics and do not mark runtime failed.
- Actual launch validator remains authoritative for gameplay execution.

## Touched Files

- `Source/API/SDK/ShuttleExternalLaunchRuleProviderModels.cs`: public provider,
  context, result, issue, diagnostics DTOs.
- `Source/API/SDK/ShuttleExternalLaunchRuleProviderRegistry.cs`: public deterministic
  registry and internal evaluation snapshot.
- `Source/API/SDK/ShuttleExternalLaunchModels.cs`: SDK-only rule diagnostics and copied
  enforcement markers in launch read/quote DTOs.
- `Source/API/SDK/ShuttleExternalSDK.cs`: SDK version bump.
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`: rule feature keys.
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`: feature discovery booleans.
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`: advertised features.
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadSnapshotBuilder.cs`: rule
  evaluation integration into SDK read snapshots.
- `Source/Runtime/Modules/External/ExternalSDKLaunchReadinessBuilder.cs`: external rule
  readiness counters.
- `Source/Runtime/Modules/External/ExternalSDKLaunchQuoteBuilder.cs`: quote carries rule
  diagnostics from the read snapshot.
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleContextBuilder.cs`: copied
  context construction.
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleEvaluator.cs`: deterministic
  provider evaluation.
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleEvaluation.cs`: internal
  evaluation aggregate.
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleEvaluationRecord.cs`: per-provider
  evaluation record.
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleIssueMapper.cs`: rule issue to
  launch issue mapping.
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleResultSanitizer.cs`: bounds,
  invalid result, and exception policy.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes.
- `Docs/ExternalSDK_P1_Usage_Guide.md`: public usage notes.
- `Assemblies/CeleTech_Shuttle.dll`: refreshed by Release build.

## Migration / Save-Load Risk

No save/load schema change is intended. The registry is static and non-persistent.
Rule provider diagnostics and issue rows are transient copied SDK data only. No Scribe
labels, persisted fields, Def names, runtime buckets, holder records, world object
payloads, skyfaller payloads, or migration behavior should change.

## Implementation Plan / Milestones

### Milestone 1: Public API And Registry

- Action: Add copied provider DTOs/interface/diagnostics and deterministic registry.
- Verification: Public SDK search confirms no forbidden live object/controller types.

### Milestone 2: Internal Evaluator Split

- Action: Add context builder, evaluator, sanitizer, record, aggregate, and mapper.
- Verification: Rule evaluator files contain no launch targeter/execution/mutation calls.

### Milestone 3: Launch Read / Quote Integration

- Action: Build a base launch read snapshot, evaluate providers, append rule issues,
  recompute SDK readiness, and carry diagnostics into quote results.
- Verification: Existing actual launch validator and targeter files are not edited.

### Milestone 4: Metadata, Docs, Build

- Action: Add feature keys, SDK info booleans, version bump, usage guide notes, compile
  includes, Release build, and validation searches.
- Verification: Build passes, `git diff --check` passes, and forbidden-scope searches
  are recorded.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

```powershell
rg -n "LegacyBridge|UI/V2|UI\.V2" Source
```

```powershell
rg -n "PreLaunchValidate|LaunchSucceeded|OnLaunchSucceeded" Source\Runtime\Modules\External Source\API\SDK
```

```powershell
rg -n "BeginTarget|WorldTargeter|Find.WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|TryConsumeStoredEnergy|CooldownEndTick\s*=|LastLaunchTick\s*=|CommitLaunchCargo|RollbackLaunchCargo|FinalizeLaunchCargo|TryExportColdCargo|TryRollbackExport|TryRestore|CreateLeavingSkyfaller|TransportersArrivalAction" Source\Runtime\Modules\External Source\API\SDK
```

```powershell
rg -n "external\.launch\.(participant|execute|targeting|transfer_hook)" Source\API\SDK Source\Runtime\Modules\External
```

```powershell
rg -n "using Verse|using RimWorld|\bThing\b|\bPawn\b|\bMap\b|\bWorldObject\b|\bCompTransporter\b|\bActiveTransporter\b|\bThingOwner\b|\bThingDef\b|\bTransportersArrivalAction\b|\bShuttleController\b|\bIShuttleCommandExecutor\b" Source\API\SDK
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Manual observation, if performed later, should cover a registered provider warning,
registered provider blocker, provider exception, duplicate registration rejection, and
confirmation that actual launch validation behavior is unchanged.

## Progress

- [x] Recorded dirty worktree with `git status --short`.
- [x] Read P1-06B request and P1-06A boundary plan.
- [x] Created this ExecPlan.
- [x] Add public rule provider DTOs and registry.
- [x] Add internal evaluator split.
- [x] Integrate with SDK Launch Read / Quote.
- [x] Update feature metadata, usage guide, and compile includes.
- [x] Run validation and update outcome.

## Surprises & Discoveries

- The existing Launch Read builder already has a clean base point for rule evaluation:
  copied base issues, payload, cost, cooldown, and readiness can be built before
  external rule rows are appended.
- `Docs/ExternalSDK_P1_Usage_Guide.md` launch examples refer to
  `RequiredLaunchEnergyWd`, while the DTO field is `RequiredEnergyWd`.
- C# 7.3 rejected a conditional expression returning `null` on both branches in the
  launch rule text helper. The helper now returns `null` directly.

## Decision Log

- Decision: implement rule providers as read-snapshot-only in P1-06B. Reason: this
  preserves launch execution, holder transfer, cargo transfer, and rollback boundaries.
- Decision: do not reuse external runtime `PreLaunchValidate`. Reason: that callback is
  execution-adjacent and can mark runtime failure on exception.
- Decision: expose explicit SDK-only rule markers on copied launch DTOs. Reason:
  external rule blockers may affect SDK readiness, so consumers need to know they are
  not actual-launch-enforced.
- Decision: keep diagnostics embedded in Launch Read / Quote and do not add a separate
  `external.launch.rule_diagnostics` feature key. Reason: there is no dedicated
  diagnostics provider surface in this PR.
- Decision: keep `EnabledByDefault` as provider metadata only in SDK `1.7.0`. Reason:
  this PR does not add rule provider enable/disable configuration; registered providers
  are evaluated deterministically.

## Outcome / Handoff

Implemented SDK-P1-06B Launch Rule Provider Read-Snapshot Foundation.

What changed:

- Added public copied launch rule provider DTOs, interface, diagnostics, and registry.
- Added deterministic source-traced provider registration with duplicate rejection.
- Added small internal context builder, evaluator, sanitizer, record, aggregate, and
  issue mapper classes.
- Integrated provider evaluation into SDK Launch Read / Quote issue rows only.
- Added explicit copied markers:
  `FromExternalLaunchRuleProvider`, `EnforcedInActualLaunch`,
  `AffectsSdkReadinessOnly`, `ExternalRulesEvaluated`,
  `ExternalRuleIssueCount`, `ExternalRuleBlockerCount`, and
  `ExternalRulesAffectSdkReadinessOnly`.
- Added `external.launch.rules` and `external.launch.rule_provider`.
- Bumped External SDK API version to `1.7.0`.
- Updated usage guide with provider registration, diagnostics, and SDK-only enforcement
  notes.
- Refreshed `Assemblies/CeleTech_Shuttle.dll` through Release build.

What did not change:

- Actual launch validation, world targeter, launch execution, caravan launch, cargo
  handoff, holder transfer, refrigerated launch transfer, arrival, energy spending,
  cooldown writes, UI, AutoWorkTable, and save/load schema were not intentionally
  changed.
- No `external.launch.rule_diagnostics`, `external.launch.participant`,
  `external.launch.execute`, `external.launch.targeting`, or
  `external.launch.transfer_hook` feature key was added.

Verification:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- `git diff --check` passed. Git printed existing LF-to-CRLF normalization warnings for
  dirty worktree files, but no whitespace errors.
- `rg -n "LegacyBridge|UI/V2|UI\.V2" Source` returned no matches.
- `rg -n "external\.launch\.rule_diagnostics|external\.launch\.(participant|execute|targeting|transfer_hook)" Source\API\SDK Source\Runtime\Modules\External Docs\ExternalSDK_P1_Usage_Guide.md`
  returned no matches.
- Public SDK live-type exposure search over `Source\API\SDK` returned no matches.
- Focused forbidden launch/mutation search over `ExternalSDKLaunchRule*.cs` and
  `ShuttleExternalLaunchRule*.cs` returned no matches.
- Broad `PreLaunchValidate|LaunchSucceeded|OnLaunchSucceeded` search returned only the
  pre-existing `ExternalShuttleModuleRuntimeSystemAdapter.cs` callback path.
- Broad launch mutation/targeter/transfer search returned only the pre-existing
  `ExternalRuntimeContextFactory.cs:47` stored-energy delegate from the older External
  Runtime API.

Remaining risk:

- No in-game manual test was run in this pass.
- No test framework was introduced. Static/build validation is the closeout coverage for
  this PR.

Next step:

- A later boundary plan should be created before any actual launch validation
  participation or destination-specific rule behavior is considered.

## SDK-P1-06C: Launch Rule Provider Read-Snapshot Correctness Closeout

### Worktree Isolation

`git status --short` was recorded at the start of P1-06C. The worktree still contains
pre-existing SDK, Cargo UI, AutoWorkTable, runtime, docs, plan, tool, binary, and source
changes from earlier work. This closeout did not revert them and did not intentionally
edit unrelated Cargo/UI/AutoWorkTable files.

### Files Intentionally Changed

- `Source/API/SDK/ShuttleExternalLaunchModels.cs`
- `Source/Runtime/Modules/External/ExternalSDKLaunchRuleIssueMapper.cs`
- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md`
- `Assemblies/CeleTech_Shuttle.dll` after successful Release build

### Public API Boundary Result

Public rule provider DTOs remain copied primitive/safe SDK data only. The rule context
contains SDK version, host stable id, profile revision, ticks, host state enum, copied
readiness/payload/cost/cooldown snapshots, copied base issue rows, and destination quote
policy fields. It does not expose mutation providers, live game objects, cargo backends,
power sinks, runtime state store sinks, launch request/execution contexts, command
executors, or controllers.

Rule result and issue types contain copied strings, enums, booleans, and copied lists.
They do not contain delegates, actions, callbacks, UI navigation, or live references.

### Registry Correctness Result

`ShuttleExternalLaunchRuleProviderRegistry` rejects null providers, catches provider-info
exceptions, rejects invalid provider info, requires owner/local keys, builds full keys as
`owner/local`, rejects duplicate full keys, uses first-registration-wins behavior, stores
sanitized provider metadata, returns a copied read-only provider info list, sorts
evaluation snapshots by full provider key, increments revision only on successful
registration, and does not persist provider registrations.

The registry stores provider references and copied metadata only. It does not retain
host/controller objects.

### Provider Evaluation No-Mutation Result

Provider evaluation is called only from `ExternalSDKLaunchReadSnapshotBuilder`, which is
used by SDK Launch Read / Quote. It is not wired into map launch validation, caravan
launch validation, targeter hover validation, command handlers, or external runtime
`PreLaunchValidate`.

The rule evaluator/source files do not call launch targeters, launch execute/confirm,
energy consume, cooldown writes, cargo handoff, holder transfer, refrigerated transfer,
skyfaller creation, arrival action creation, map/world mutation, or runtime failure
marking.

### Exception / Failure Behavior Result

Provider exceptions are caught per provider and converted into bounded diagnostic
status/issues. One bad provider does not fail the whole launch read snapshot or quote
result unless the base launch snapshot itself is unavailable. Exception diagnostics expose
only exception type, not stack traces, and do not mark external runtime failed, persist
failure state, or disable the provider.

Null provider results become `InvalidResult` diagnostics. Unavailable provider results
become `Unavailable` diagnostics. A provider returning `false` is treated as unavailable
and does not throw.

### Sanitization / Caps Result

Owner, local provider, full provider, display name, version, description, rule key,
message key, message, source id, reference id, diagnostic code, suggested action key, and
diagnostic messages are clamped. Rule keys are required during sanitization. Null or
invalid issue rows are dropped or converted to bounded diagnostics.

Caps remain:

- Max providers evaluated: 64.
- Max issues per provider: 8.
- Max total external rule issues returned: 128.
- Max provider diagnostic records returned: 64.

Blocker severity always implies `BlocksLaunch == true`. Third-party issue constructors
cannot set `EnforcedInActualLaunch` to true or `AffectsSdkReadinessOnly` to false.

### Launch Read / Quote Integration Result

Rule issues are appended only to SDK Launch Read / Quote issue rows. They are not fed
into `ShuttleControllerReadinessIssueBuilder`, `ShuttleLaunchValidator`, command
handlers, targeters, external runtime prelaunch callbacks, cargo handoff, holder
transfer, refrigerated launch transfer, or actual launch execution.

Quote reuses the Launch Read snapshot issues and rule diagnostics. Destination-specific
quote remains deferred/unavailable.

### Readiness Semantics Result

External rule blockers can make SDK `CanOpenLaunchFlow` and `CanLaunchNow` conservative
inside the SDK snapshot, because they are part of the copied SDK issue list. They remain
explicitly SDK-only through:

- `FromExternalLaunchRuleProvider == true`
- `EnforcedInActualLaunch == false`
- `AffectsSdkReadinessOnly == true`
- `ExternalRulesAffectSdkReadinessOnly == true`

P1-06C found one misleading-semantics bug: external rule issues were mapped as
`ModuleRuntime` source rows, so external rule blockers also set
`Readiness.ModuleRuntimeBlocked == true`. The tiny fix adds
`ShuttleExternalLaunchIssueSourceKind.ExternalLaunchRule` and maps rule provider issues
to that source kind. External rule blockers still count as SDK blockers, but they no
longer masquerade as module runtime blockers.

### Diagnostics Result

Diagnostics include registered provider count, evaluated provider count, skipped
provider count, provider exception count, invalid result count, external rule issue
count, external rule blocker count, truncation status, and bounded per-provider records.
Diagnostics are copied DTOs only, non-persistent, and do not hold provider context,
host/controller references, stack traces, or live objects. No UI page was added.

### Feature / Version Result

SDK version remains `1.7.0`. Implemented feature keys remain:

- `external.launch.rules`
- `external.launch.rule_provider`

SDK info exposes:

- `ExternalLaunchRulesAvailable`
- `ExternalLaunchRuleProviderAvailable`

No `external.launch.rule_diagnostics`, `external.launch.participant`,
`external.launch.execute`, `external.launch.targeting`, or
`external.launch.transfer_hook` feature key exists.

### Tiny Fixes Made

- Added `ShuttleExternalLaunchIssueSourceKind.ExternalLaunchRule`.
- Changed `ExternalSDKLaunchRuleIssueMapper` to use `ExternalLaunchRule` instead of
  `ModuleRuntime`.
- Updated the usage guide to document `SourceKind == ExternalLaunchRule` for external
  rule issue rows.

### Validation

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors, refreshing `Assemblies/CeleTech_Shuttle.dll`.
- `git diff --check` passed. Git printed existing LF-to-CRLF normalization warnings for
  dirty worktree files, but no whitespace errors.
- `rg -n "LegacyBridge|UI/V2|UI\.V2" Source` returned no matches.
- Public SDK live-type exposure search over `Source\API\SDK` returned no matches.
- `rg -n "external\.launch\.(participant|execute|targeting|transfer_hook|rule_diagnostics)" Source\API\SDK Source\Runtime\Modules\External Docs\ExternalSDK_P1_Usage_Guide.md`
  returned no matches.
- Focused forbidden launch/mutation search over `ExternalSDKLaunchRule*.cs` and
  `ShuttleExternalLaunchRule*.cs` returned no matches.
- Broad `PreLaunchValidate|LaunchSucceeded|OnLaunchSucceeded` search returned only the
  pre-existing `ExternalShuttleModuleRuntimeSystemAdapter.cs` callback path.
- Broad launch mutation/targeter/transfer search returned only the pre-existing
  `ExternalRuntimeContextFactory.cs:47` stored-energy delegate from the older External
  Runtime API.
- Feature/version search confirmed SDK `1.7.0`, `external.launch.rules`,
  `external.launch.rule_provider`, `ExternalLaunchRulesAvailable`, and
  `ExternalLaunchRuleProviderAvailable`.

No in-game manual test was run, and no test framework was introduced.

### Explicit Deferred Work

- Actual launch validation integration.
- Destination-specific quote.
- Launch execute API.
- Targeter API.
- Launch participant.
- Transfer hook.
- Cargo, holder, pawn, and refrigerated mutation.
- Arrival hooks.
- World object, map, and arrival action exposure.
- UI/declarative UI.
- Combat, shield, power, and job services.

### Closeout Result

P1-06B is safe to treat as a stable read-snapshot-only launch rule provider foundation
after the P1-06C source-kind correction. External rule providers can affect SDK
readiness/quote issue rows only; actual launch validation remains unchanged and
authoritative.

## SDK-P1-06E: Launch Rule Provider Diagnostics / Health Closeout

### Worktree Isolation

`git status --short` was recorded at the start of P1-06E. The worktree was already
dirty with pre-existing SDK, Cargo UI, AutoWorkTable, runtime, docs, plan, tool,
binary, and source changes. This closeout did not revert them and did not
intentionally edit unrelated Cargo/UI/AutoWorkTable files.

### Docs-Only / Tiny Source Fix Decision

This closeout stayed docs-only. No source diagnostics fix was required:

- The launch rule diagnostics snapshot already has copied provider counts, status
  counts, truncation state, and per-provider diagnostic records.
- Provider issue rows already have enough provider/rule source trace through issue
  key, source id, reference id, and external rule flags.
- Provider exceptions and invalid results already become bounded diagnostics without
  failing the whole snapshot, marking runtime failed, persisting state, or logging
  stack traces from the rule evaluator.
- Integration health does not need a new public DTO surface for this closeout because
  Launch Read / Quote already expose the provider diagnostics where host-specific rule
  evaluation actually happens.

### Files Intentionally Changed

- `Docs/ExternalSDK_P1_Usage_Guide.md`
- `plans/EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md`

No C# source files were intentionally changed. `Assemblies/CeleTech_Shuttle.dll` was not
refreshed by this PR.

### Diagnostics Audit Result

`ShuttleExternalLaunchRuleDiagnosticsSnapshot` clearly reports:

- diagnostics availability;
- registered provider count;
- evaluated provider count;
- skipped provider count;
- provider exception count;
- invalid result count;
- external rule issue count;
- external rule blocker count;
- records truncated flag;
- whether external rules were evaluated;
- whether external rules affect SDK readiness only;
- copied per-provider diagnostic rows.

Per-provider records include provider key, owner package id, local provider key,
display name, status, issue count, blocker count, and a bounded message. This is enough
to answer "which provider broke?" and "which provider produced blockers?" without
exposing provider instances or live game objects.

### Registry Health Audit Result

`ShuttleExternalLaunchRuleProviderRegistry` remains suitable for the current
read-snapshot layer:

- null provider registration is rejected;
- provider info exceptions are caught and converted to bounded rejection reasons;
- null/missing owner/local provider info is rejected as invalid provider info;
- duplicate provider keys are rejected with first-registration-wins behavior;
- evaluation snapshots are sorted by full provider key;
- registry revision increments on successful registration only;
- registered provider info is returned through copied lists;
- registrations are static and non-persistent;
- the registry stores provider references and sanitized metadata only, not shuttle
  hosts, controllers, cargo backends, maps, world objects, or command executors.

Registry health should continue to surface through the existing
`GetRegisteredProviders()` and host-specific Launch Read / Quote rule diagnostics.

### Provider Evaluation Diagnostics Result

Provider evaluation remains bounded and non-mutating:

- Each valid evaluated provider produces a provider diagnostic row.
- Provider exceptions produce `Exception` status and bounded exception-type messages.
- Invalid result returns produce `InvalidResult` status and bounded messages.
- Unavailable results produce `Unavailable` status and bounded messages.
- Skipped providers are counted.
- Provider caps, issue caps, and provider-record caps feed `RecordsTruncated`.
- One provider failure does not fail the whole Launch Read / Quote snapshot.
- Provider exceptions do not call `PreLaunchValidate` and do not mark external runtime
  failed.
- Diagnostics are transient copied DTOs only and are not saved.

No extra source field was added for truncation because the existing
`RecordsTruncated` flag is sufficient for the current public surface. The usage guide
now explains how to interpret it.

### Source Trace Audit Result

External launch rule issue rows remain source-traceable:

- `IssueKey` is mapped as `external-rule/<providerKey>/<ruleKey>`.
- `SourceId` is mapped as `sdk-launch-rule:<providerKey>`.
- `ReferenceId` uses the provider-supplied reference id or falls back to rule key.
- `SourceKind == ExternalLaunchRule`.
- `FromExternalLaunchRuleProvider == true`.
- `EnforcedInActualLaunch == false`.
- `AffectsSdkReadinessOnly == true`.
- Message, message key, source id, reference id, diagnostic code, and suggested action
  key are copied bounded strings.

No provider instance, delegate, command executor, controller, or live RimWorld object is
exposed through source trace fields.

### Integration Health Decision

No integration health DTO fields were added in P1-06E.

Reasoning:

- Integration health is global/coarse and does not have a host-specific launch read
  context.
- Last evaluated count, last exception count, and last invalid count would require
  persistent or cached evaluation state, which is out of scope.
- Registered provider count is already available through the registry and through
  Launch Read / Quote diagnostics when a host is evaluated.
- Adding public fields would require a public DTO/version decision without enough
  benefit for this closeout.

The existing Launch Read / Quote `RuleDiagnostics` remains the preferred diagnostics
surface for launch rule providers.

### Usage Guide Clarity Result

`Docs/ExternalSDK_P1_Usage_Guide.md` now explicitly documents:

- `RuleDiagnostics` and mirrored external rule summary fields;
- per-provider diagnostic records and which copied fields identify the provider;
- provider exception and invalid-result counters as support diagnostics only;
- `RecordsTruncated` meaning incomplete support data;
- issue-row source attribution through copied strings;
- providers must be cheap, deterministic, and read-only;
- providers must not perform targeter, world/map, arrival, cargo transfer, holder
  transfer, energy, cooldown, or launch execution work.

The guide already stated that rule providers are SDK Launch Read / Quote only, not
actual launch validation, not `PreLaunchValidate`, not targeter/destination/world/map
support, and not participant/transfer hook support.

### Feature / Version Decision

SDK version remains `1.7.0`.

No new feature key was added:

- no `external.launch.rule_validation`;
- no `external.launch.rule_diagnostics`;
- no `external.launch.participant`;
- no `external.launch.execute`;
- no `external.launch.targeting`;
- no `external.launch.transfer_hook`.

Reason: no new public diagnostics provider, public DTO field, or behavior surface was
introduced. This closeout only clarified existing docs and recorded audit findings.

### No-Validation / No-Mutation Audit Result

The rule provider evaluator remains Launch Read / Quote only:

- not called by `ShuttleLaunchValidator`;
- not called by launch command handlers;
- not called by world targeter hover/click validation;
- not called by caravan-held launch;
- not called by external runtime `PreLaunchValidate`;
- no targeter, execute, energy, cooldown, cargo handoff, holder transfer,
  refrigerated launch transfer, skyfaller, or arrival calls in rule provider/evaluator
  source;
- no runtime failure marking from provider exceptions;
- no save/load or persistent diagnostics.

### Validation / Build Results

- `git diff --check` passed with exit code 0. Git printed existing LF-to-CRLF warnings
  for pre-existing dirty tracked files, but no whitespace errors.
- `rg -n "LegacyBridge|UI/V2|UI\\.V2" Source` returned no matches.
- `rg -n "PreLaunchValidate|LaunchSucceeded|OnLaunchSucceeded|MarkRuntimeExecutionFailed" Source\\Runtime\\Modules\\External Source\\API\\SDK`
  returned only pre-existing external runtime lifecycle/failure-marking paths in
  `ExternalModuleRuntimeState.cs` and `ExternalShuttleModuleRuntimeSystemAdapter.cs`.
- `rg -n "external\\.launch\\.(rule_validation|participant|execute|targeting|transfer_hook)" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  returned no matches.
- `rg -n "BeginTarget|WorldTargeter|Find.WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|TryConsumeStoredEnergy|CooldownEndTick\\s*=|LastLaunchTick\\s*=|CommitLaunchCargo|RollbackLaunchCargo|FinalizeLaunchCargo|TryExportColdCargo|TryRollbackExport|TryRestore|CreateLeavingSkyfaller|TransportersArrivalAction" Source\\Runtime\\Modules\\External Source\\API\\SDK`
  returned only the pre-existing `ExternalRuntimeContextFactory.cs:47` stored-energy
  delegate from the older External Runtime API.
- `rg -n "using Verse|using RimWorld|\\bThing\\b|\\bPawn\\b|\\bMap\\b|\\bWorldObject\\b|\\bCompTransporter\\b|\\bActiveTransporter\\b|\\bThingOwner\\b|\\bThingDef\\b|\\bTransportersArrivalAction\\b|\\bShuttleController\\b|\\bIShuttleCommandExecutor\\b" Source\\API\\SDK`
  returned no matches.
- Focused rule-provider/evaluator forbidden-call search with `rg --glob
  "ExternalSDKLaunchRule*.cs" --glob "ShuttleExternalLaunchRule*.cs"` returned no
  matches.
- `Select-String -Path "Docs\\ExternalSDK_P1_Usage_Guide.md",
  "plans\\EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md"
  -Pattern "[ \\t]$"` returned no trailing whitespace matches.
- `git diff --no-index --check -- NUL "Docs\\ExternalSDK_P1_Usage_Guide.md"` and
  `git diff --no-index --check -- NUL
  "plans\\EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md"`
  reported no whitespace errors for the untracked target files. Exit code 1 is expected
  for `--no-index` differences; output only included LF-to-CRLF warnings.

Build skipped. This was docs-only and no source or DLL changes were made by P1-06E.

No in-game manual test was run, and no new test framework was introduced.

### Explicit Deferred Work

- Actual launch validation integration.
- Destination-specific quote.
- Launch execute API.
- Targeter API.
- Launch participant.
- Transfer hook.
- Cargo, holder, pawn, and refrigerated mutation.
- Arrival hooks.
- World object, map, and arrival action exposure.
- UI/declarative UI.
- Combat, shield, power, and job services.
- Persistent diagnostics.

### Closeout Result

Launch Rule Provider diagnostics are sufficient for the current read-snapshot layer.
The surface remains SDK Launch Read / Quote only, with clear copied diagnostics and
provider attribution. No actual launch validation, targeter, execute, participant,
transfer hook, runtime failure marking, persistent diagnostics, public diagnostics
feature key, SDK version bump, or live object exposure was added.
