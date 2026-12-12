# External SDK P1 Profile Expression Foundation

## Purpose / Big Picture

Add a narrow read/profile-expression foundation for third-party profile contributors. The goal is for contributors to declare source-traced external capabilities, custom metrics, and requirements that become visible through SDK read snapshots without receiving mutation access to assembly, runtime, cargo, launch, UI, pawn, or controller internals.

This follows the existing architecture: core capabilities stay typed, profile remains rebuildable and non-persisted, and third-party extension facts flow through small public sinks into read-only snapshot DTOs.

## Scope

- Add public SDK-facing model types for external profile capabilities, metrics, requirements, source rows, and a grouping snapshot.
- Add a small optional contributor-facing expression sink exposed from `ShuttleProfileContributionContext`.
- Add focused internal records and a collector for profile-expression rows during profile build.
- Attach the collected immutable profile-expression snapshot to `ShuttleProfile`.
- Extend SDK read snapshots with external profile expression rows and counts.
- Add feature discovery keys for implemented external profile expression surfaces.
- Update explicit compile includes.

## Non-Goals

- No cargo transaction API.
- No cargo item query API beyond existing summary snapshots.
- No consume/deposit/transfer item API.
- No launch/flight/arrival hook expansion.
- No launch rule provider or launch participant.
- No pawn, medical, prisoner, mech, job, work, or reservation service.
- No declarative UI system.
- No combat, shield, weapon, or power provider expansion.
- No installation/removal rule provider.
- No module slot tag, assembly capability tag, placement tag, or construction compatibility system.
- No direct command executor, controller, runtime state, `ThingOwner`, `Pawn`, `Thing`, or `Map` exposure.
- No gameplay balance changes, UI polish, AutoWorkTable changes, unrelated cargo/UI edits, or folder-wide namespace canonicalization.
- No large refactor of profile builder architecture and no new super-class that owns unrelated profile logic.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/EXTERNAL_SDK_P1_READ_SNAPSHOT_FOUNDATION_EXECPLAN.md`
- User PR request: `SDK-P1-02: External Profile Capability / Custom Metric Foundation`

## Architecture Constraints

- `ShuttleProfile` may summarize derived profile facts but remains rebuildable and non-persisted.
- New profile expression rows are data-only and must not enforce launch/install behavior in this PR.
- Third-party contributors must use read-only input views and public sinks only.
- Core cargo, launch, holder transfer, UI, command, and runtime mutation boundaries remain unchanged.
- Keep classes narrow: public DTOs hold values, the public sink declares rows, the internal collector validates/stores rows, the SDK builder only maps profile data into snapshot DTOs.

## Touched Files

- `Source/API/SDK/ShuttleExternalProfileExpressionModels.cs`: public SDK DTOs and enums.
- `Source/Profile/Extensions/IShuttleExternalProfileExpressionSink.cs`: optional contributor-facing sink.
- `Source/Profile/Extensions/ShuttleProfileContributionContext.cs`: expose optional expression sink without changing contributor method signatures.
- `Source/Profile/ExternalExpressions/*.cs`: internal records, source record, collector, and null sink.
- `Source/Profile/ShuttleProfileBuildContext.cs`: add collector field.
- `Source/Profile/ShuttleModuleProfileContributorRunner.cs`: set source while invoking each contributor.
- `Source/Profile/ShuttleProfileFinalizer.cs`: attach collected expression snapshot to final profile.
- `Source/Core/ShuttleProfile.cs`: store read-only external expression snapshot.
- `Source/API/SDK/ShuttleExternalSDKSnapshotModels.cs`: include external profile expression snapshot and counts.
- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`: add implemented feature keys.
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`: expose implemented booleans.
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`: report implemented feature keys.
- `Source/Runtime/Modules/External/ExternalSDKReadSnapshotBuilder.cs`: map profile expression snapshot into SDK read snapshot.
- `Source/CMC_Shuttle_Extension.csproj`: include new `.cs` files.

## Migration / Save-Load Risk

No save/load risk. The new records live only in rebuildable `ShuttleProfile` and SDK read snapshots. No Scribe labels, persisted fields, Def names, runtime state buckets, holder records, world payloads, or migration behavior are changed.

## Implementation Plan / Milestones

### Milestone 1: Public Models and Sink

- Action: Add SDK-facing enums/DTOs and an optional profile expression sink.
- Verification: Public DTOs use only strings, numbers, booleans, enums, and read-only lists.

### Milestone 2: Internal Collector

- Action: Add small internal record/source/collector types with string sanitization, numeric validation, count bounds, and source tracing.
- Verification: Invalid keys, oversized strings, NaN, and Infinity are rejected softly and recorded as profile warnings.

### Milestone 3: Profile Build Integration

- Action: Add collector to build context, expose sink through contribution context, set source per contributor, and attach snapshot to `ShuttleProfile`.
- Verification: Existing `IShuttleProfileContributor.Contribute(...)` signature remains unchanged.

### Milestone 4: SDK Snapshot and Discovery

- Action: Extend profile snapshot rows/counts and SDK feature keys/info.
- Verification: Snapshot exposes rows without internal profile objects or live Verse references.

### Milestone 5: Validation and Closeout

- Action: Run build, diff hygiene, and forbidden-scope searches. Update this ExecPlan.
- Verification: Release build passes and searches show no forbidden API expansion.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

Search checks:

```powershell
rg -n "LegacyBridge" Source
rg -n "UI/V2|UI\.V2" Source
rg -n "cargo transaction|item consume|item deposit|item transfer|launch participant|launch rule provider|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system|slot tag|placement tag" Source\API Source\Profile Source\Runtime\Modules\External
rg -n "ThingOwner|Pawn|Thing|Map|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Created ExecPlan.
- [x] Added public models and optional sink.
- [x] Added internal collector and source tracing.
- [x] Integrated profile build and SDK snapshots.
- [x] Ran validation.

## Surprises & Discoveries

- `ShuttleProfileContributionContext` is the cleanest compatibility point. Adding `ExternalExpressions` keeps existing `IShuttleProfileContributor.Contribute(...)` implementations source-compatible and avoids expanding the existing profile contribution sink.
- `ShuttleProfileAccumulatorContributionSink` is already large, so this PR deliberately did not add profile-expression methods to it. New logic lives in focused `Profile/ExternalExpressions` classes.
- The P1 SDK files from the previous milestone are still untracked in the current worktree, so `git diff --stat` does not show all SDK file changes until those files are added to the index. `git ls-files --others --exclude-standard` confirms the new SDK/profile-expression files.
- No suitable local unit-test harness was found for this public SDK surface. Validation is build plus static boundary searches.

## Decision Log

- Use `ShuttleProfileContributionContext.ExternalExpressions` rather than adding methods to `IShuttleProfileContributor` or turning the existing contribution sink into a larger multi-domain surface.
- Keep external profile requirements data-only in this PR. Requirement rows may declare severity and `BlocksLaunch`/`BlocksInstallation`, but they do not add new launch/install enforcement or launch rule callbacks.
- Store external expression rows on rebuildable `ShuttleProfile` as `ShuttleExternalProfileExtensionSnapshot`. This preserves the existing save/load rule that profile is derived and not persisted.
- Keep duplicate keys as source rows. This avoids hidden first-wins behavior and leaves aggregation semantics explicit in the row data for later consumers.
- Split expression behavior into public DTOs, public sink, source record, rules, collector, null sink, and sink adapter to avoid a new super-class.

## Outcome / Handoff

- Current state: implemented.
- Public API/model types added:
  - `ShuttleExternalProfileValueKind`
  - `ShuttleExternalProfileRequirementSeverity`
  - `ShuttleExternalProfileAggregationMode`
  - `ShuttleExternalProfileContributionSourceSnapshot`
  - `ShuttleExternalProfileCapabilitySnapshot`
  - `ShuttleExternalProfileMetricSnapshot`
  - `ShuttleExternalProfileRequirementSnapshot`
  - `ShuttleExternalProfileExtensionSnapshot`
  - `IShuttleExternalProfileExpressionSink`
- New contributor-facing methods:
  - `TryAddCapability(...)`
  - `TryAddBooleanCapability(...)`
  - `TryAddTextCapability(...)`
  - `TryAddMetric(...)`
  - `TryAddTextMetric(...)`
  - `TryAddRequirement(...)`
- New internal profile-expression types:
  - `ShuttleExternalProfileExpressionSource`
  - `ShuttleExternalProfileExpressionRules`
  - `ShuttleExternalProfileExpressionCollector`
  - `ShuttleExternalProfileExpressionSink`
  - `NullShuttleExternalProfileExpressionSink`
- Compatibility preservation:
  - `IShuttleProfileContributor` is unchanged.
  - Existing contributors can ignore `context.ExternalExpressions`.
  - New contributors can use `context.ExternalExpressions` without receiving mutable profile, assembly, runtime, cargo, launch, UI, or controller objects.
- Sanitization:
  - Required owner/local keys are trimmed, non-empty, bounded, and cannot contain `/`.
  - Owner package IDs without `.` emit one warning per owner.
  - NaN/Infinity numeric values are rejected.
  - Oversized optional label/tooltip/unit/text/message fields are bounded; very large text input is rejected.
  - Per-source and per-profile row counts are capped.
  - Rejections are soft: methods return `false`, set `rejectionReason`, and add profile warnings where a sink exists.
- Snapshot exposure:
  - `ShuttleProfile.ExternalExpressions` stores the derived read-only snapshot.
  - `ShuttleExternalProfileSnapshot.ExternalProfileExtensions` exposes capability, metric, and requirement rows.
  - Profile snapshot also exposes `ExternalCapabilityCount`, `ExternalMetricCount`, `ExternalRequirementCount`, `ExternalRequirementWarningCount`, `ExternalRequirementErrorCount`, and `ExternalRequirementBlockerCount`.
- New SDK feature keys:
  - `external.profile.capabilities`
  - `external.profile.metrics`
  - `external.profile.requirements`
  - `external.profile.contribution_sources`
- SDK version:
  - `ShuttleExternalSDK.APIVersion` moved from `1.1.0` to `1.2.0`.
- Deferred:
  - Assembly slot/module capability placement tags.
  - Cargo read/query and cargo transaction APIs.
  - Launch rule/participant APIs.
  - Pawn, medical, prisoner, mech, job, work, and reservation services.
  - Declarative UI.
  - Combat, shield, weapon, and power provider expansion.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check -- ...` on this PR's relevant paths passed with exit code 0. Git reported line-ending normalization warnings only.
  - `rg -n "LegacyBridge" Source` returned no matches.
  - `rg -n "UI/V2|UI\.V2" Source` returned no matches.
  - `rg -n "cargo transaction|item consume|item deposit|item transfer|launch participant|launch rule provider|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system|slot tag|placement tag" Source\API Source\Profile Source\Runtime\Modules\External` returned no matches.
  - `rg -n "ThingOwner|Pawn|Thing|Map|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK` returned no matches.
  - No write APIs were added.
