# SDK-P1-07A: External SDK P1 Surface Closeout / Stability Audit

## 1. Purpose

Close out External SDK P1 as a stable SDK `1.7.0` surface. This audit records what
the SDK supports, what remains explicitly deferred, and whether the public API boundary
still follows the copied-DTO, optional-provider, no-live-reference architecture.

This document is a docs-only stability record. It does not add behavior, public API
members, feature keys, version changes, build outputs, or gameplay changes.

## 2. Scope / Non-Goals

In scope:

- Audit public SDK files and runtime SDK provider implementation.
- Record SDK `1.7.0` feature matrix.
- Record public API exposure boundary.
- Record host seam and optional provider pattern.
- Record cargo, launch, runtime, profile, and read snapshot stability.
- Record docs consistency and deferred roadmap.
- Record validation/search results.

Out of scope:

- No C# source changes.
- No public API additions.
- No feature key changes.
- No SDK version bump.
- No DLL refresh.
- No cargo behavior changes.
- No launch behavior changes.
- No actual launch validation integration.
- No destination-specific quote.
- No launch execute API, targeter API, participant, or transfer hook.
- No cargo transfer API, reserve API, refrigerated mutation, queued/assigned mutation,
  or blocked cargo mutation.
- No UI polish, AutoWorkTable changes, combat/shield/power/job services, save/load
  schema changes, or new test framework.

## 3. Worktree Isolation Note

`git status --short` was recorded before this audit. The worktree was already dirty
with pre-existing modified tracked files and untracked SDK/Cargo/UI/AutoWorkTable/docs
and plan files, including `Assemblies/CeleTech_Shuttle.dll`, `Source/API/SDK/`,
runtime SDK files, cargo UI files, earlier SDK plans, and docs files.

This PR's intended diff is limited to this new closeout file:

- `plans/EXTERNAL_SDK_P1_SURFACE_CLOSEOUT_STABILITY_AUDIT.md`

Existing dirty files are treated as pre-existing work and were not reverted or edited
for this closeout.

## 4. SDK Version And Feature Matrix

Version findings:

- `Source/API/SDK/ShuttleExternalSDK.cs` defines `APIVersion` as `new Version(1, 7, 0)`.
- `ExternalSDKInfoProvider` reports `ShuttleExternalSDK.APIVersion.ToString()`.
- `ShuttleExternalSDKFeatureKeys` contains implemented keys only.
- `ExternalSDKInfoProvider` includes current implemented feature keys.
- Deferred feature keys such as launch validation, launch execute, targeter,
  participant, transfer hook, destination-specific launch, cargo transfer, and cargo
  reserve are not present.

Version source note:

- `1.7.0`, `1.6.0`, `1.5.1`, `1.5.0`, `1.4.0`, `1.3.1`, `1.3.0`, and `1.2.0` are
  recorded in existing ExecPlans and usage guide.
- Early SDK discovery, integration health, read snapshot, runtime, command, panel,
  profile contributor, and unsafe compatibility surfaces predate the later P1 version
  splits and are treated as the `1.1.0` baseline or earlier.

| Feature key | Introduced | Public type/provider | Behavior | Read/write | Mutation scope | Stability | Deferred caveats |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `external.sdk.discovery` | `1.1.0` baseline | `ShuttleExternalSDK`, `ShuttleExternalSDKInfo` | Version, mod version, compatibility, feature keys | Read-only | None | Stable | Feature checks still required per host. |
| `external.integration.health` | `1.1.0` baseline | `IShuttleExternalIntegrationHealthProvider`, `ShuttleExternalIntegrationHealthReport` | Registration/runtime/panel/command/profile health | Read-only | None | Stable | No persistent history. |
| `external.read_snapshots` | `1.1.0` baseline | `IShuttleExternalReadSnapshotProvider`, `ShuttleExternalReadSnapshot` | Broad copied host/profile/runtime/power/cargo/launch summary | Read-only | None | Stable | Snapshot can become stale immediately. |
| `external.runtime` | P0/P1 baseline | External Runtime API | Runtime lifecycle integration for external module runtime systems | Write-capable within owned runtime contract | Owned external runtime bucket only | Stable with P0 hardening | Not part of copied P1 SDK DTO surface. |
| `external.runtime.state` | P0/P1 baseline | External Runtime API state reader/store | Owned external runtime state values | Write-capable within owned keys | Owned runtime state only | Stable with P0 hardening | Reserved keys blocked. |
| `external.runtime.state.try_store` | P0/P1 baseline | Runtime state try-store API | Result-returning state writes | Write-capable within owned keys | Owned runtime state only | Stable | Reserved/main-mod keys rejected. |
| `external.runtime.state.try_store.reasons` | P0/P1 baseline | Runtime state try-store with reasons | Rejection reason reporting | Write-capable within owned keys | Owned runtime state only | Stable | No core state write access. |
| `external.runtime.migration` | P0/P1 baseline | External runtime migration callback/state schema | Runtime state schema migration | Write-capable within owned state | Owned runtime state only | Stable | Future schema handling must preserve state safety. |
| `external.runtime.diagnostics` | P0/P1 baseline | External runtime diagnostics | Runtime failure/health diagnostics | Read-only diagnostics | None | Stable | Separate from launch rule diagnostics. |
| `external.commands` | P0/P1 baseline | External command registry | External module command registration | Command-capable through approved command path | Command-owned behavior only | Stable legacy/module authoring surface | Not broad controller/backend access. |
| `external.panels` | P0/P1 baseline | External panel registry | External module panel registration | UI/panel extension | Panel UI only | Stable legacy/module authoring surface | No main layout rewrite. |
| `external.profile_contributors` | P0/P1 baseline | Profile contributor registry | External profile contribution registration | Profile build contribution | Derived profile facts only | Stable | No runtime truth or cargo/launch writes. |
| `external.profile.capabilities` | `1.2.0` | `ShuttleExternalProfileCapabilitySnapshot` | Copied capability rows | Read-only DTO | None | Stable | Data-only. |
| `external.profile.metrics` | `1.2.0` | `ShuttleExternalProfileMetricSnapshot` | Copied metric rows | Read-only DTO | None | Stable | Data-only. |
| `external.profile.requirements` | `1.2.0` | `ShuttleExternalProfileRequirementSnapshot` | Copied requirement rows | Read-only DTO | None | Stable | Requirements do not become launch/cargo APIs. |
| `external.profile.contribution_sources` | `1.2.0` | `ShuttleExternalProfileContributionSourceSnapshot` | Source trace for profile expressions | Read-only DTO | None | Stable | No live contributor object exposed. |
| `external.cargo.read` | `1.3.0` | `IShuttleExternalCargoReadProvider`, `ShuttleExternalCargoReadSnapshot` | Copied cargo rows and summary | Read-only | None | Stable | Includes loaded/assigned/blocked/refrigerated/queued read facts only. |
| `external.cargo.query` | `1.3.0`; truncation semantics `1.3.1` | `ShuttleExternalCargoQuery`, `ShuttleExternalCargoQueryResult` | Filter copied cargo rows | Read-only | None | Stable | Respect truncation/completeness flags. |
| `external.cargo.transaction` | `1.4.0` | `IShuttleExternalCargoTransactionProvider` | Cargo transaction provider discovery | Write-capable via quote/consume/deposit methods | Normal loaded cargo only | Stable within P1 scope | No transfer/reserve/refrigerated/queued/blocked mutation. |
| `external.cargo.consume` | `1.4.0` | `TryConsume`, `ShuttleExternalCargoConsumeRequest` | Consume normal loaded cargo | Write-capable | Normal loaded cargo only | Stable | Excludes pawn/corpse/refrigerated/queued/assigned/blocked cargo. |
| `external.cargo.consume.quote` | `1.4.0` | `TryQuoteConsume` | Dry-run consume quote | Read-only | None | Stable | Quote can become stale. |
| `external.cargo.deposit` | `1.5.0` | `TryDeposit`, `ShuttleExternalCargoDepositRequest` | Create plain item stacks and deposit into normal loaded cargo | Write-capable | Normal loaded cargo only | Stable within first-version limits | No stuff/quality/partial/living/thing handle support. |
| `external.cargo.deposit.quote` | `1.5.0` | `TryQuoteDeposit` | Dry-run deposit quote | Read-only | None | Stable | Quote can become stale. |
| `external.cargo.transaction.diagnostics` | `1.5.1` | `IShuttleExternalCargoTransactionDiagnosticsProvider` | Bounded recent transaction diagnostics | Read-only diagnostics | None | Stable | Non-persistent support data. |
| `external.launch.read` | `1.6.0` | `IShuttleExternalLaunchReadProvider`, `ShuttleExternalLaunchReadSnapshot` | Copied launch readiness/payload/cost/cooldown/issues | Read-only | None | Stable | Not a launch command or targeter API. |
| `external.launch.quote` | `1.6.0` | `TryQuoteLaunch`, `ShuttleExternalLaunchQuoteResult` | Destination-independent launch quote | Read-only | None | Stable | Destination-specific quote deferred. |
| `external.launch.readiness` | `1.6.0` | `ShuttleExternalLaunchReadinessSnapshot` | Copied readiness fields | Read-only | None | Stable | Snapshot can be stale; actual launch remains authoritative. |
| `external.launch.issues` | `1.6.0` | `ShuttleExternalLaunchIssueSnapshot` | Copied launch issue rows | Read-only | None | Stable | No actual launch enforcement by SDK. |
| `external.launch.rules` | `1.7.0` | External rule issue rows in Launch Read / Quote | Advisory SDK rule rows | Read-only effect on SDK snapshot | None | Stable advisory layer | Actual launch validation deferred. |
| `external.launch.rule_provider` | `1.7.0` | `IShuttleExternalLaunchRuleProvider`, registry | Register read-only rule providers | Read-only evaluation | None | Stable advisory layer | No provider enable/disable config in `1.7.0`. |
| `external.unsafe_live_references_compat` | Legacy/P0 compatibility | Unsafe compatibility discovery | Compatibility signal for legacy surfaces | Compatibility only | N/A | Legacy/compat | Not the recommended P1 SDK path. |

## 5. Public API Boundary Audit

Public SDK files under `Source/API/SDK` were audited for forbidden live object types.

Expected boundary:

- Public SDK uses copied DTOs, primitive values, SDK enums, strings, and copied
  read-only lists.
- Public SDK does not use `Verse` or `RimWorld`.
- Public SDK does not expose controller, command executor, cargo backend, holder
  transfer manifests, refrigerated cargo records, launch request/execution/targeting
  objects, runtime state store sink, or power sink.

Result:

- No public stable SDK live type leak was found.
- Public cargo transaction requests use def names and copied source metadata, not
  `ThingDef`, `Thing`, `ThingOwner`, or live item handles.
- Public launch read/quote/rule provider DTOs use copied snapshots and primitive
  fields, not `Map`, `WorldObject`, `TransportersArrivalAction`, targeter objects, or
  launch execution objects.
- Public profile expression snapshots are copied source/capability/metric/requirement
  rows only.

## 6. Host Seam Audit

`CompModularShuttleCore` implements the P1 optional host seams and returns provider
objects without exposing its internal `ShuttleController` through the public API.

| Host seam | Purpose | Provider returned | Read/write | Risk |
| --- | --- | --- | --- | --- |
| `IShuttleExternalSDKHost` | Broad read snapshot access | `IShuttleExternalReadSnapshotProvider` | Read-only | Low |
| `IShuttleExternalSDKCargoHost` | Cargo read/query access | `IShuttleExternalCargoReadProvider` | Read-only | Low |
| `IShuttleExternalSDKCargoTransactionHost` | Cargo quote/consume/deposit access | `IShuttleExternalCargoTransactionProvider` | Write-capable | Medium |
| `IShuttleExternalSDKCargoTransactionDiagnosticsHost` | Cargo transaction diagnostics | `IShuttleExternalCargoTransactionDiagnosticsProvider` | Read-only | Low |
| `IShuttleExternalSDKLaunchReadHost` | Launch read/quote access | `IShuttleExternalLaunchReadProvider` | Read-only | Low |

Host seam conclusions:

- The required base seam remains minimal.
- Optional seams gate capability-specific providers.
- Facade methods on `ShuttleExternalSDK` perform optional host casts and provider null
  checks.
- Public host seams do not expose controller/backend/command executor.
- Provider acquisition can fail per host or state, so callers must handle `false`.

## 7. Cargo P1 Stability Audit

Supported cargo surfaces:

- Cargo read snapshot with loaded, assigned-to-load, blocked, refrigerated, and queued
  copied rows.
- Cargo query over copied rows.
- Truncation/completeness fields including source/returned row counts, row truncation,
  query result truncation, and summary completeness.
- Quote/consume for normal loaded cargo.
- Quote/deposit for internally created plain item stacks into normal loaded cargo.
- Bounded non-persistent cargo transaction diagnostics.
- State gates for unavailable host/controller/runtime, runtime failure, launch transfer
  active, holder transfer active, and related blocked states.

Write scope:

- `TryConsume` and `TryDeposit` are the only P1 SDK write-capable cargo operations.
- They are constrained to normal loaded cargo paths.
- Quote methods are dry-run/read-only and can become stale before execution.

Deferred cargo features:

- Cargo transfer API.
- Durable reserve API.
- Refrigerated cargo mutation.
- Queued/assigned cargo mutation.
- Blocked cargo mutation.
- Live item handles.
- Target region selection.
- Stuff/quality/hit points/comp state/arbitrary item metadata support.
- Pawn/corpse/minified/living cargo mutation.

Cargo conclusion:

Cargo P1 is stable with a narrow write surface and explicit diagnostics. Runtime
implementation necessarily uses live `Thing`/`ThingOwner` internally, but those types do
not cross the public SDK boundary.

## 8. Launch P1 Stability Audit

Supported launch surfaces:

- Launch read snapshot.
- Destination-independent launch quote.
- Copied readiness, payload, cost, cooldown, and issue rows.
- Deferred result for destination-specific quote requests.
- Launch Rule Provider read-snapshot/advisory rows.
- Launch Rule Provider diagnostics.

Confirmed launch boundaries:

- No actual launch validation integration.
- No SDK reuse of external runtime `PreLaunchValidate` for launch read/rule provider.
- No launch execute API.
- No targeter API.
- No participant or transfer hook.
- No energy consume or cooldown write.
- No cargo, holder, or refrigerated launch transfer mutation.
- No world/map/arrival action exposure.
- External rule issues use `ExternalLaunchRule` source kind and do not set
  `ModuleRuntimeBlocked`.
- External rule rows are marked `FromExternalLaunchRuleProvider == true`,
  `EnforcedInActualLaunch == false`, and `AffectsSdkReadinessOnly == true`.

Launch conclusion:

Launch P1 is a read-only/advisory SDK layer. Actual launch validation and execution
remain internal and authoritative.

## 9. Runtime / Profile / Read Snapshot Audit

Runtime API:

- P0 safety hardening established owned runtime state buckets, reserved key rejection,
  migration safety, and runtime failure diagnostics.
- Public P1 SDK read snapshots do not expose writable runtime state sinks.
- External runtime lifecycle surfaces remain separate from copied SDK read/quote
  surfaces.

Profile expressions:

- External profile contribution support provides copied capability, metric,
  requirement, and source trace rows.
- Profile expression rows are data-only profile facts.
- They do not grant cargo mutation, launch mutation, UI layout control, pawn services,
  combat/shield control, power load shedding, job control, or reservation rights.

Read snapshots:

- Broad read snapshots are copied DTOs and can become stale immediately.
- Host, assembly, profile, runtime, power, cargo, launch summary, and integration
  health data are read-only snapshots.

## 10. Documentation Consistency Audit

`Docs/ExternalSDK_P1_Usage_Guide.md` was checked for:

- current SDK version `1.7.0`;
- feature discovery pattern;
- optional provider pattern;
- cargo read/query truncation semantics;
- cargo consume/deposit safety rules;
- cargo transaction diagnostics usage;
- destination-independent launch read/quote limitation;
- launch rule provider SDK-only/advisory semantics;
- explicit note that rule providers are not actual launch blockers;
- deferred feature list.

Result:

- Usage guide is consistent with the current SDK `1.7.0` surface.
- No usage guide change is required for this docs-only closeout.

## 11. No-Mutation / No-Forbidden-Surface Audit

No new or unexpected public/API implementation path was found for:

- `LegacyBridge`;
- `UI/V2` or `UI.V2`;
- launch execute API;
- launch targeter API;
- actual launch validation integration;
- launch participant;
- transfer hook;
- destination-specific quote implementation;
- cargo transfer API;
- durable reserve API;
- refrigerated mutation API;
- queued/assigned mutation API;
- blocked cargo mutation API;
- public live object exposure.

Expected existing implementation details:

- Runtime external/cargo implementation files use live Verse/RimWorld types internally
  to adapt to game state.
- These live types are not exposed through `Source/API/SDK`.
- `ExternalRuntimeContextFactory` has the pre-existing external runtime stored-energy
  delegate from the older external runtime surface; it is not part of Launch Rule
  Provider or P1 launch read/quote execution.

## 12. Deferred Roadmap

Low-to-medium risk future work:

- `SDK-P1-07B: External SDK Usage Guide / Changelog Polish`.
- SDK examples or sample third-party integration snippets.
- SDK health report polish.
- Additional diagnostics documentation.
- Stable API changelog.

Medium risk future work:

- `SDK-P1-08A: Destination-Specific Launch Quote Boundary Plan`.
- Cargo reserve boundary plan.
- Cargo transfer boundary plan.
- Launch Rule Provider actual validation participation plan or implementation, if
  explicitly requested and kept to spawned-map confirm-time prevalidation.

High risk future work:

- Launch participant.
- Transfer hook.
- Cargo/holder/pawn/refrigerated launch transfer extension.
- Targeter extension.
- Launch execute API.
- Live world/map/arrival integration.

Recommendation:

- Do not implement high-risk items without their own boundary plan and explicit test
  matrix.
- Do not jump directly to participant implementation.

## 13. Recommended Next PR Options

Option 1: `SDK-P1-07B: External SDK Usage Guide / Changelog Polish`

- Docs-only.
- Best if preparing for release or third-party handoff.

Option 2: `SDK-P1-08A: Destination-Specific Launch Quote Boundary Plan`

- Docs-only.
- Medium risk.
- Choose only if destination quote is now needed.

Option 3: `SDK-P1-09A: Cargo Reserve Boundary Plan`

- Docs-only.
- Medium risk.
- Useful before transfer/participant.

Option 4: `SDK-P2-01A: Launch Participant Boundary Plan`

- Docs-only.
- High risk.
- Choose only if explicitly needed.

Expected recommendation:

- Prefer Option 1 for SDK handoff/release readiness.
- Otherwise choose a boundary plan for the next desired feature.

## 14. Validation Results

Docs-only validation run:

- `git diff --check`
  - Result: passed with exit code 0.
  - Notes: Git printed existing LF-to-CRLF warnings for pre-existing dirty tracked
    files, but no whitespace errors.
- `Select-String -Path "plans\\EXTERNAL_SDK_P1_SURFACE_CLOSEOUT_STABILITY_AUDIT.md"
  -Pattern "[ \\t]$"`
  - Result: no trailing whitespace matches.
- `git diff --no-index --check -- NUL
  "plans\\EXTERNAL_SDK_P1_SURFACE_CLOSEOUT_STABILITY_AUDIT.md"`
  - Result: no whitespace errors for the new untracked closeout file.
  - Notes: exit code 1 is expected for `--no-index` differences; output only reported
    LF-to-CRLF warning for the new file.
- `rg -n "using Verse|using RimWorld|\\bThing\\b|\\bPawn\\b|\\bMap\\b|\\bWorldObject\\b|\\bCompTransporter\\b|\\bActiveTransporter\\b|\\bThingOwner\\b|\\bThingDef\\b|\\bTransportersArrivalAction\\b|\\bShuttleController\\b|\\bIShuttleCommandExecutor\\b" Source\\API\\SDK`
  - Result: no matches.
  - Meaning: public stable SDK files do not expose these live RimWorld/Verse or
    internal controller/command types.
- `rg -n "external\\.launch\\.(rule_validation|participant|execute|targeting|transfer_hook)|external\\.cargo\\.(transfer|reserve)|external\\.launch\\.destination" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  - Result: no matches.
  - Meaning: no forbidden deferred feature keys are currently advertised or
    implemented in SDK/runtime external code.
- `rg -n "BeginTarget|WorldTargeter|ExecuteLaunch|TryLaunch|ConfirmLaunch|ConsumeStoredEnergy|CommitLaunchCargo|RollbackLaunchCargo|HolderLaunchTransfer|TryExportColdCargo|CreateLeavingSkyfaller|TransportersArrivalAction" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  - Result: existing matches only:
    - `Source\\Runtime\\Modules\\External\\ExternalRuntimeContextFactory.cs:47` for the
      pre-existing external runtime stored-energy delegate.
    - `Source\\Runtime\\Modules\\External\\ExternalSDKCargoTransactionStateGate.cs:49-50`
      for the existing holder transfer state gate check.
  - Meaning: no SDK public launch execute/targeter/arrival/transfer surface was found.
- `rg -n "LegacyBridge|UI\\.V2|UI/V2|Source\\\\UI\\\\V2" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  - Result: no matches.
- `rg -n "destination-specific|DestinationSpecific\\s*=\\s*true|DestinationQuoteSupported\\s*=\\s*true|external\\.launch\\.destination|DestinationQuotePolicy" Source\\API\\SDK Source\\Runtime\\Modules\\External`
  - Result: matches were limited to copied destination quote policy fields and
    `ExternalSDKLaunchQuoteBuilder`'s explicit `"destination-specific launch quote is deferred"` path.
  - Meaning: no destination-specific quote implementation was found.

## 15. Build Result

Build skipped. This PR only added the docs/plan closeout file and made no source or DLL
changes.
