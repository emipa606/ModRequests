# SDK-P1-06D: Launch Rule Provider Actual Validation Participation Boundary Plan

## 1. Purpose

Define whether and how external Launch Rule Providers may participate in actual launch validation in a future PR.

This plan is intentionally docs-only. It audits the current SDK Launch Rule Provider read-snapshot surface, the real launch validation and execution topology, and the risk boundaries around map launch, caravan-held launch, targeter hover, external runtime `PreLaunchValidate`, cargo handoff, holder transfer, refrigerated cargo transfer, energy consume, cooldown writes, skyfaller creation, and arrival actions.

The goal is to prevent the read-only SDK rule surface from accidentally becoming an execution participant, transfer hook, targeter API, or live object exposure.

## 2. Scope / Non-Goals

In scope:

- Audit the existing rule provider registration, evaluation, issue mapping, diagnostics, and SDK Launch Read / Quote integration.
- Audit actual launch validation paths where rule providers might theoretically participate.
- Compare participation models.
- Define fail-open / fail-closed policy choices.
- Define consistency and stale snapshot policy.
- Define a future confirm-time context boundary.
- Define map versus caravan launch policy.
- Define targeter hover / UI policy.
- Define relation to external runtime `PreLaunchValidate`.
- Define diagnostics and future feature key policy.
- Recommend the exact next PR.

Out of scope for this PR:

- No C# source changes.
- No public API additions.
- No feature key changes.
- No SDK version bump.
- No DLL refresh.
- No actual launch validation integration.
- No launch execute API.
- No targeter API.
- No destination-specific quote.
- No launch participant.
- No transfer hook.
- No cargo handoff mutation.
- No holder transfer mutation.
- No refrigerated launch transfer mutation.
- No pawn, cargo, holder, map, world object, or arrival action mutation.
- No energy consume.
- No cooldown write.
- No skyfaller creation.
- No arrival action creation.
- No command executor, controller, cargo backend, runtime state store sink, power sink, or live Verse/RimWorld object exposure.
- No gameplay behavior changes.
- No UI polish.
- No AutoWorkTable changes.
- No unrelated Cargo/UI edits.
- No save/load schema changes.

## 3. Worktree Isolation Note

`git status --short` was recorded before this audit. The worktree was already dirty with unrelated modified files and untracked SDK/Cargo/UI/AutoWorkTable/docs/plan files, including `Assemblies/CeleTech_Shuttle.dll`, `Source/API/SDK/`, several `Source/Runtime/Modules/External/ExternalSDK*` files, cargo UI files, and earlier SDK plans.

This PR's intended diff is limited to this new plan file:

- `plans/EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_VALIDATION_PARTICIPATION_BOUNDARY_PLAN.md`

Existing dirty files must not be reverted, cleaned, or edited as part of this docs-only boundary plan.

## 4. Current Read-Snapshot Rule Provider State

| Area | Current class/file | Current behavior | Enforced in actual launch? | Mutation risk | Notes |
| --- | --- | --- | --- | --- | --- |
| Public provider contract | `Source/API/SDK/ShuttleExternalLaunchRuleProviderModels.cs` | Third-party providers implement `IShuttleExternalLaunchRuleProvider`, return copied rule issues and diagnostics from `TryEvaluateLaunchRules`. | No | Low, if kept read-only | Context contains copied SDK DTOs, not live game objects. |
| Provider metadata | `ShuttleExternalLaunchRuleProviderInfo` | Owner package, local provider key, display/version/description, provider key composition. | No | Low | Registration rejects invalid info and duplicate keys. |
| Provider registry | `Source/API/SDK/ShuttleExternalLaunchRuleProviderRegistry.cs` | Static registry stores providers by stable provider key, snapshots in ordinal key order, increments internal revision on successful registration. | No | Medium only because third-party code is stored and later invoked | No controller/host/runtime references are exposed by the registry. |
| Evaluation | `Source/Runtime/Modules/External/ExternalSDKLaunchRuleEvaluator.cs` | Evaluates a bounded provider snapshot, catches exceptions, caps providers/issues/records, builds diagnostics. | No | Low to medium | Third-party code runs during SDK read/quote only; exceptions become diagnostic records. |
| Context build | `Source/Runtime/Modules/External/ExternalSDKLaunchRuleContextBuilder.cs` | Builds rule context from a base `ShuttleExternalLaunchReadSnapshot`. | No | Low | Destination-specific quote is not supported. |
| Result sanitizing | `Source/Runtime/Modules/External/ExternalSDKLaunchRuleResultSanitizer.cs` | Sanitizes provider results and exception records. | No | Low | Invalid/exception status does not mutate game state. |
| Issue mapping | `Source/Runtime/Modules/External/ExternalSDKLaunchRuleIssueMapper.cs` | Maps rule issues to `ShuttleExternalLaunchIssueSnapshot` with `SourceKind.ExternalLaunchRule`, `FromExternalLaunchRuleProvider=true`, `EnforcedInActualLaunch=false`, and `AffectsSdkReadinessOnly=true`. | No | Low | `SDK-P1-06C` separated external rule issues from module runtime blockers. |
| SDK Launch Read | `Source/Runtime/Modules/External/ExternalSDKLaunchReadSnapshotBuilder.cs` | Builds base launch read snapshot, evaluates rule providers, appends external rule issues, recomputes SDK readiness with rule diagnostics. | No | Low | External blockers can make SDK readiness conservative, but still advisory to real launch. |
| SDK Launch Quote | `Source/Runtime/Modules/External/ExternalSDKLaunchQuoteBuilder.cs` | Reuses launch read snapshot and exposes destination-independent quote/readiness/issues/diagnostics. | No | Low | Destination-specific quote remains deferred. |
| SDK readiness | `Source/Runtime/Modules/External/ExternalSDKLaunchReadinessBuilder.cs` | Counts blockers from combined issues, exposes external rule diagnostic counts and `ExternalRulesAffectSdkReadinessOnly`. | No | Low | External rule blockers affect SDK readiness rows but not real launch. |
| Feature discovery | `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs` | Current keys include `external.launch.rules` and `external.launch.rule_provider`. | No | Low | No actual validation feature key exists. |
| Actual launch validator | `Source/Launch/ShuttleLaunchValidator.cs` | Does not invoke Launch Rule Providers. | No | N/A | Actual launch uses built-in validation plus module runtime `PreLaunchValidate`. |

Current conclusion:

- The rule provider surface is a read-snapshot / advisory SDK surface.
- It deliberately does not affect actual launch validation.
- It deliberately does not call targeter, launch execution, cargo/holder transfer, energy consume, cooldown writes, skyfaller creation, arrival actions, or runtime failure marking.

## 5. Actual Launch Validation Topology Audit

| Path | Entry point | Input shape | Destination known? | Calls third-party code today? | Mutates state? | Mutation timing | Future rule provider participation? | Risks |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| SDK Launch Read | `ExternalSDKLaunchReadSnapshotBuilder.Build` | Controller-derived copied SDK snapshot | No destination-specific target | Yes, rule providers | No intended mutation | Read-only before any launch | Already participates as advisory/readiness-only | Third-party code may be slow or inconsistent; bounded/caught today. |
| SDK Launch Quote | `ExternalSDKLaunchQuoteBuilder.BuildResult` | Launch read snapshot and quote request | Destination-specific quote unsupported | Indirectly via read snapshot | No | Read-only | Already participates as advisory/readiness-only | Do not imply destination enforcement from this quote. |
| UI/read-model readiness | `ShuttleController.BuildAssemblyReadinessIssues`, SDK read path | Profile/readiness/cargo/read model inputs | No | Full normal readiness may include external runtime prelaunch path; SDK external launch read has a separate method to avoid external runtime prelaunch pollution | No intended mutation | Read-only | Keep rule providers advisory here | UI readiness can be stale versus confirm-time launch. |
| Map launch targeting open | `ShuttleLaunchCommandHandler.ExecuteBeginLaunchTargeting` -> `ShuttleWorldTargetingService.BeginTargeting` | `ShuttleLaunchTargetingContext` with host/read delegates/command executor | Origin known, destination selected later | No Launch Rule Providers | Opens targeter UI | Before launch confirm | Do not add provider evaluation in first enforcement PR | Targeter owns live `GlobalTargetInfo`, `WorldObject`, and arrival option generation. |
| Map targeter hover/click validation | `ShuttleWorldTargetingService.ValidateTargetForUI`, `ChooseWorldTarget`, `BuildTargetingLabel` | Live target, host, world object/arrival options, cargo snapshot, energy quote | Yes | No Launch Rule Providers | Hover does not mutate; click can open menu or dispatch confirm command | Before final confirm | Defer | Runs frequently; provider cost/exceptions could spam and frame hitch; destination-specific copied context is not designed. |
| Map launch confirm command | `ShuttleLaunchCommandHandler.ExecuteConfirmLaunch` | `ConfirmLaunchCommand` destination tile + arrival action | Yes | Indirectly through validator's module runtime `PreLaunchValidate`, not rule providers | No direct mutation before service execution | Immediately before execution | Safest future integration point if enforcement is ever added | Must be before any energy/cooldown/cargo/holder mutation and must use copied context only. |
| Map launch input rebuild | `ShuttleController.BuildLaunchExecutionInput` | Fresh profile, readiness issues, assembly snapshot, runtime state, cargo snapshot, quote | Yes | Normal readiness path may include runtime validation behavior depending on builder | No intended mutation | Confirmation time | Supports fresh re-evaluation policy | Confirms stale targeter/read snapshot cannot be trusted. |
| Map launch validation | `ShuttleLaunchValidator.Validate` | `ShuttleLaunchRequest` + `ShuttleFlightEnergyQuote` | Yes | Yes, module runtime `PreLaunchValidate` | No intended mutation | Runs before `ElectricShuttleLaunchService` mutation | Only narrow future enforcement point, if any | Validator currently touches live host/map/world/cargo/holder/rimworld objects internally; external providers must not receive these. |
| Map launch execution preflight | `ElectricShuttleLaunchService.ExecuteLaunch` after validator returns success | Request, quote, transfer transaction | Yes | No Launch Rule Providers | Prepares launch transfer, then mutates | After validation | Do not integrate rule providers here | Too close to cargo/holder/refrigerated transfer and rollback complexity. |
| Energy/cooldown mutation | `TryConsumeStoredEnergyWd`, `runtimeState.Launch.LastLaunchTick`, `CooldownEndTick` | Runtime state and quote | Yes | No | Yes | After validation and transfer preparation | Never call providers after this point for launch blocking | Provider failure after payment would require rollback policy. |
| Cargo/holder/refrigerated transfer | `TryCommitLaunchTransfer`, `TryExportColdCargoForLaunch`, `holderTransferTransaction.TryExportAll` | Live cargo backend, holder transfer transaction, refrigerated service | Yes | No Launch Rule Providers | Yes | After energy/cooldown mutation with rollback paths | No rule provider participation | High-risk data loss/rollback boundary. |
| Skyfaller/arrival | `SpawnPreparedLeavingSkyfallers`, arrival action use | Prepared skyfallers, payload, map/world | Yes | No Launch Rule Providers | Yes | Late execution | No rule provider participation | Must remain internal launch/bridge behavior. |
| Caravan-held launch readiness | `ModularShuttleCaravanLaunchService.CreateLaunchGizmo`, `ValidateLaunchReadiness` | Caravan + held shuttle | No | No Launch Rule Providers | No | Before caravan targeter | Defer | Separate non-spawned path. |
| Caravan-held targeter/destination | `BeginTargeting`, `ValidateDestination`, `BuildTargetingLabel` | Caravan, held shuttle, live world target | Yes | No Launch Rule Providers | Hover no; click can execute launch | Before caravan execution | Defer | Separate static service; not wired to map validator or SDK host state semantics. |
| Caravan-held execution | `ModularShuttleCaravanLaunchService.ExecuteLaunch` | Caravan, shuttle, destination, arrival action | Yes | No Launch Rule Providers | Yes: consumes energy, removes shuttle from inventory, loads pawns/items, creates travelling transporters, destroys caravan | After destination validation | Do not enforce without separate boundary | Distinct rollback and transfer model; SDK spawned-map assumptions do not hold. |
| External runtime `PreLaunchValidate` | `ShuttleModuleRuntimeCoordinator.PreLaunchValidate` -> `ShuttleRuntimeLaunchCallbackDispatcher` -> runtime systems | Detached launch assembly snapshot + module runtime state buckets | Not destination-specific | Yes, external runtime systems | May mark runtime failure on exception via external runtime adapter | During actual validator before launch mutation | Keep separate from rule providers | Lifecycle validation has different exception/failure semantics. |

Current topology conclusion:

- If actual Launch Rule Provider enforcement is ever implemented, the only low-risk candidate is map launch final confirmation validation before any mutation.
- It must not be added to targeter hover, execution preflight after validator success, cargo/holder transfer, refrigerated transfer, skyfaller creation, or caravan-held launch in the first implementation.

## 6. Participation Model Comparison

| Option | Model | Benefit | Risk | Exception policy | Map launch coverage | Caravan launch coverage | Targeter coverage | Consistency with SDK read snapshot | Complexity | Recommendation |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0 | No actual validation participation | Keeps current behavior stable; preserves advisory SDK semantics | SDK blockers may surprise integrators because real launch can still proceed | Current SDK diagnostics only; provider exceptions never block actual launch | None | None | None | Snapshot remains advisory only | Low | Acceptable baseline, but should be documented clearly. |
| 1 | SDK-visible advisory only plus UI/targeter display | Better visibility without blocking gameplay | Display can imply enforcement and can become stale/noisy | Fail-open diagnostics only | None | None | Possible display only | Must show "readiness-only" / stale caveat | Medium | Defer until UI has a real product need. |
| 2 | Actual launch pre-confirm validation participation | External blockers can prevent real launch at the safest point | Third-party code can break launches if fail-closed; stale SDK snapshot problem; needs clear diagnostics | First version should fail-open on provider exceptions; only successful blocker issues may block | Spawned map confirm only | None initially | None initially | Must re-evaluate fresh at confirm time | Medium | Viable later, but not the next PR unless implementation is explicitly requested. |
| 3 | Actual validation plus targeter hover display | Earlier feedback while selecting destination | Frequent hover calls, performance hitches, exception spam, live world/arrival object temptation | Must be cached/bounded/fail-open | Map confirm plus advisory targeter | None initially | Yes | Hover/advisory can be stale; confirm must still re-evaluate | High | Do not do first. |
| 4 | Full execution lifecycle / participant model | Enables transfer/execution lifecycle participation | Very high: cargo/holder/rollback/arrival/pawn mutation semantics, save/load and data loss risk | Needs a separate participant exception/rollback policy | Not a rule provider anymore | Separate design required | Separate design required | Not comparable to read snapshot | Very high | Do not do under Launch Rule Provider; requires a separate participant boundary plan. |

Recommended model now:

- Do not implement actual validation participation in this PR.
- Prefer the next PR as diagnostics/health closeout for the existing read-snapshot rule provider surface.
- If enforcement is requested later, use a narrow Option 2 only: spawned map final confirm validation, destination-independent copied context, before any mutation, fail-open on provider exceptions, and no targeter/caravan participation.

## 7. Fail-Open / Fail-Closed Policy

Policy choices:

| Policy | Behavior | Benefit | Risk | Fit for first enforcement |
| --- | --- | --- | --- | --- |
| Fail-open | Provider exception does not block actual launch; diagnostic warning is recorded/exposed | Protects player saves and gameplay from third-party bugs | A broken safety provider may fail to block launch | Best first policy |
| Fail-closed | Provider exception blocks actual launch | Stronger for strict safety/security semantics | Third-party bug can soft-lock launch | Too risky without explicit opt-in |
| Provider-declared enforcement mode | Provider metadata declares advisory/blocking/fail policy | Flexible and explicit | Requires public API additions and versioning | Future only |
| Global setting | Player/mod setting controls enforcement | User control | Requires settings/UI/localization/test plan | Future only |

Recommended first enforcement policy, if enforcement is ever added:

- A provider's blocker issue may block actual launch only when evaluation succeeds and the sanitized issue is valid.
- Provider exceptions must not crash launch.
- Provider exceptions should fail-open and create a visible diagnostic issue/record for the first enforcement PR.
- Provider exceptions must not mark external runtime failed.
- Provider failure state should not be persisted in the first enforcement PR.
- Fail-closed behavior should require a later explicit public API/setting design.

## 8. Consistency / Staleness Policy

Observed consistency problem:

- SDK Launch Read snapshot may be built at tick N.
- Actual launch confirm validation happens later at tick M.
- Cargo, energy, cooldown, module profile, host state, provider registry, and provider logic may have changed between N and M.
- Targeter hover can run repeatedly and then final confirm runs later.
- `ShuttleController.BuildLaunchExecutionInput` already rebuilds profile, readiness issues, assembly snapshot, runtime state, cargo snapshot, and quote at confirmation time because state may change after targeting opens.

Policy:

- Actual validation must re-evaluate rule providers at final confirmation time using fresh copied context.
- Actual validation must not trust or reuse stale SDK Launch Read snapshots for blocking decisions.
- A confirm-time evaluation may compare profile revision, provider registry revision, and read snapshot tick for diagnostics, but comparison is not required for a first narrow enforcement implementation.
- Provider evaluation should be documented as expected to be idempotent and deterministic for the same copied context.
- Any UI/read snapshot result remains advisory until final confirmation.
- If future UI surfaces show rule-provider blockers, they must indicate that final launch confirmation revalidates.

## 9. Context Design For Actual Validation

The current `ShuttleExternalLaunchRuleContext` is sufficient only for destination-independent, read-snapshot style rules.

Confirm-time questions:

1. Does confirm-time validation need destination information?
2. If destination information is needed, can it be represented as primitive copied fields only?
3. Should destination-specific rule providers wait until destination-specific quote exists?
4. Should first actual validation only enforce destination-independent rules?
5. Should rule context include evaluation phase or enforcement mode?

Recommendation:

- First actual validation participation, if ever implemented, should remain destination-independent.
- Use copied context only.
- Do not expose `WorldObject`, `Map`, `GlobalTargetInfo`, `TransportersArrivalAction`, `Caravan`, `ThingWithComps`, controller, command executor, cargo backend, runtime state store sink, power sink, or live Verse/RimWorld objects.
- Do not include arrival action objects or targeter objects in the provider context.
- Do not add destination-specific provider behavior until destination-specific quote has its own boundary plan and primitive copied destination DTO.
- If enforcement is later added, consider a separate copied context field such as evaluation phase only after a public API versioning plan exists.

## 10. Map vs Caravan Launch Policy

Map launch path:

- Command path: `ShuttleLaunchCommandHandler.ExecuteConfirmLaunch`.
- Input rebuild: `ShuttleController.BuildLaunchExecutionInput`.
- Validation: `ShuttleLaunchValidator.Validate`.
- Execution: `ElectricShuttleLaunchService.ExecuteLaunch`.
- Mutation after validation: energy consume, cooldown write, cargo handoff commit, refrigerated cargo export, holder export, skyfaller creation, module runtime launch success.

Caravan-held launch path:

- Static service: `ModularShuttleCaravanLaunchService`.
- Readiness/destination validation: `ValidateLaunchReadiness`, `ValidateDestination`, `ValidateStateForLaunch`.
- Execution: consumes runtime energy, writes cooldown, removes shuttle from caravan inventory, loads caravan pawns/items, creates `TravellingTransporters`, destroys caravan.
- It does not share `ShuttleLaunchValidator`.
- It does not currently share the SDK spawned-map host semantics.

Policy:

- If actual rule enforcement is later implemented, start with spawned map final confirm validation only.
- Do not enforce external Launch Rule Providers for caravan-held launch until caravan launch has its own explicit boundary plan.
- Non-spawned or unknown SDK host state should remain conservative/read-only in SDK snapshots.

## 11. Targeter Hover / UI Policy

Targeter hover and click validation:

- Runs through `ShuttleWorldTargetingService.ValidateTargetForUI`, `BuildTargetingLabel`, and `ChooseWorldTarget`.
- Uses live `GlobalTargetInfo`, live `WorldObject`, `Find.WorldTargeter`, `FloatMenuOption`, and `TransportersArrivalAction` generation.
- Hover labels can run frequently.
- Click validation repeats hover validation, then final confirm validation runs again.

Risks of adding provider evaluation to targeter hover:

- Third-party code may be expensive and reduce frame rate.
- Exceptions could spam diagnostics or logs.
- Destination-specific live object exposure pressure would increase.
- Hover/advisory result can still be stale before final confirm.
- It blurs read-only SDK provider semantics with targeter/arrival API semantics.

Policy:

- Do not integrate external Launch Rule Provider evaluation into targeter hover in the first actual validation implementation.
- If UI display is needed later, prefer cached bounded diagnostics or destination-independent advisory warnings only.
- Final confirm validation must always re-evaluate if providers ever become enforceable.

## 12. Relation To `PreLaunchValidate`

`PreLaunchValidate` remains a separate external runtime lifecycle validation path.

Current behavior:

- `ShuttleLaunchValidator.Validate` calls `ShuttleModuleRuntimeCoordinator.PreLaunchValidate`.
- The coordinator dispatches to module runtime systems via `ShuttleRuntimeLaunchCallbackDispatcher`.
- `ExternalShuttleModuleRuntimeSystemAdapter.PreLaunchValidate` calls external runtime system lifecycle validation.
- External runtime exceptions can mark the external runtime state failed through `MarkRuntimeExecutionFailed`.

Policy:

- Launch Rule Provider must remain separate SDK rule evaluation.
- Do not call `PreLaunchValidate` from rule provider evaluation.
- Do not call Launch Rule Providers through `ExternalShuttleModuleRuntimeSystemAdapter`.
- Do not mark external runtime failed on Launch Rule Provider exception.
- Do not merge rule provider exception policy with external runtime lifecycle exception policy.
- Do not let external rule blockers set `ModuleRuntimeBlocked`; keep `ExternalLaunchRule` source separation.

## 13. Diagnostics / Health Policy

Future diagnostics if actual validation is added:

- Provider evaluated during SDK Launch Read.
- Provider evaluated during actual confirm validation.
- Provider exception during actual confirm validation.
- Provider invalid result during actual confirm validation.
- Provider blocker enforced count.
- Provider blocker advisory-only count.
- Last actual validation evaluation tick.
- Launch blocked by external rule count.
- Whether actual enforcement is enabled by feature key/settings.
- Whether evaluation records were truncated.

Recommended next diagnostics closeout before enforcement:

- Keep diagnostics non-persistent.
- Add health/readability around provider registry/evaluation if needed.
- Clearly report that current rules affect SDK readiness only.
- Do not add gameplay behavior or actual launch blocking in the diagnostics closeout.

## 14. Feature Key Policy

Current feature keys:

- `external.launch.rules`
- `external.launch.rule_provider`

These should continue to mean read-snapshot/advisory rule provider support unless a future version explicitly says otherwise.

Potential future keys:

- `external.launch.rule_validation`
- `external.launch.rule_validation.advisory`
- `external.launch.rule_validation.enforced`

Do not add these keys in this docs-only PR.

Do not add the following under Launch Rule Provider scope:

- `external.launch.participant`
- `external.launch.execute`
- `external.launch.targeting`
- `external.launch.transfer_hook`

Recommendation:

- Use a new feature key for actual validation participation if it is ever implemented.
- Do not silently change the meaning of `external.launch.rules`.
- Do not imply transfer/participant/execution lifecycle semantics through rule provider feature keys.

## 15. Safety Constraints

Actual validation participation, if later implemented, must:

1. Evaluate before energy consume, cooldown write, cargo handoff commit, refrigerated export, holder export, skyfaller creation, arrival action execution, and map/world mutation.
2. Use copied context only.
3. Catch provider exceptions.
4. Fail-open on provider exceptions for the first enforcement PR.
5. Avoid external runtime failure marking.
6. Avoid targeter, world object, map, arrival action, command executor, controller, cargo backend, runtime state store sink, and power sink exposure.
7. Avoid participant/transfer hook semantics.
8. Avoid cargo, holder, pawn, transporter, refrigerated cargo, map, world, or arrival mutation.
9. Preserve deterministic provider ordering and bounded evaluation caps.
10. Re-evaluate at final confirmation time instead of trusting stale SDK read snapshots.
11. Keep caravan-held launch out of scope until a separate plan exists.
12. Keep targeter hover out of scope until a separate UI/performance plan exists.

## 16. Exact Recommended Next PR

Recommended next PR:

`SDK-P1-06E: Launch Rule Provider Diagnostics / Health Closeout`

Rationale:

- The current read-snapshot provider surface is structurally safe and advisory.
- Actual enforcement is possible only through a narrow map-confirm validation design, but it still needs diagnostics and policy clarity first.
- Provider exceptions, stale snapshots, and targeter/caravan separation should be observable before any launch-blocking behavior ships.
- Jumping to a participant or transfer hook model would cross into cargo/holder/rollback/arrival mutation territory and should be treated as a separate high-risk project.

Alternative future PR only if enforcement is explicitly requested:

`SDK-P1-06E: Launch Rule Provider Actual Validation Foundation`

Required limits for that alternative:

- Spawned map final confirm validation only.
- Destination-independent copied context only.
- Fresh provider evaluation at confirm time.
- Evaluate before any mutation.
- Successful provider blocker issues may block.
- Provider exceptions fail-open with diagnostics.
- No targeter hover integration.
- No caravan-held launch integration.
- No destination-specific quote.
- No participant, transfer hook, command executor, controller, live object, cargo backend, or power sink exposure.
- New feature key required; do not change `external.launch.rules` semantics silently.

Do not choose `SDK-P1-07A: Launch Participant Boundary Plan` unless the user explicitly wants transfer/participant planning next. That path is much higher risk and is not a Launch Rule Provider extension.

## 17. Validation Results

Docs-only validation run:

- `git diff --check`
  - Result: passed with exit code 0.
  - Notes: PowerShell/Git reported existing LF-to-CRLF warnings for many pre-existing dirty tracked files. No whitespace errors were reported.
- `git diff --no-index --check -- NUL "plans\\EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_VALIDATION_PARTICIPATION_BOUNDARY_PLAN.md"`
  - Result: no whitespace errors for this new untracked plan file.
  - Notes: exit code 1 is expected for `--no-index` because the compared files differ; output only reported LF-to-CRLF warning for the new plan file.
- `Select-String -Path "plans\\EXTERNAL_SDK_P1_LAUNCH_RULE_PROVIDER_VALIDATION_PARTICIPATION_BOUNDARY_PLAN.md" -Pattern "[ \\t]$"`
  - Result: no trailing whitespace matches.
- `rg -n "external\\.launch\\.rule_validation|external\\.launch\\.participant|external\\.launch\\.execute|external\\.launch\\.targeting|external\\.launch\\.transfer_hook" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  - Result: no matches.
  - Meaning: no new source feature key, participant, execute, targeting, or transfer-hook surface was found.
- `rg -n "LaunchRuleProvider.*Validate|Validate.*LaunchRuleProvider|PreLaunchValidate.*LaunchRule|LaunchRule.*PreLaunchValidate" Source`
  - Result: no matches.
  - Meaning: no source integration between Launch Rule Provider and actual launch validation / `PreLaunchValidate` was found.
- `rg -n "BeginTarget|WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|CommitLaunchCargo|RollbackLaunchCargo|HolderLaunchTransfer|TryExportColdCargo|CreateLeavingSkyfaller|TransportersArrivalAction" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  - Result: existing matches only:
    - `Source\\Runtime\\Modules\\External\\ExternalRuntimeContextFactory.cs:47` exposes the already-existing external runtime stored-energy delegate.
    - `Source\\Runtime\\Modules\\External\\ExternalSDKCargoTransactionStateGate.cs:49-50` checks the already-existing holder transfer state gate for cargo transactions.
  - Meaning: no Launch Rule Provider targeter, launch execution, cargo launch handoff, rollback, refrigerated launch export, skyfaller, or arrival action integration was found.

Build policy:

- Skip build if this PR remains docs-only and no source files are changed by this task.
- If any source file changes accidentally, revert or justify the source change and run:
  `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

Build result:

- Build skipped. This PR only added a docs/plan file and made no source or DLL changes.

## 18. Deferred Work

Deferred:

- Actual launch validation enforcement.
- Destination-specific launch quote.
- Destination-specific rule provider context.
- Targeter hover/provider display.
- Caravan-held launch provider participation.
- Provider-declared enforcement mode.
- Global enforcement setting.
- Public API additions.
- SDK version bump.
- Feature key additions.
- Persistent diagnostics.
- Launch participant model.
- Transfer hook model.
- Cargo/holder/refrigerated transfer integration.
- Launch execute API.
- Live world/map/arrival object exposure.
