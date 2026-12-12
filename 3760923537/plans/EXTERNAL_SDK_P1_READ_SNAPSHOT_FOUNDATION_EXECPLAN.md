# External SDK P1 Read Snapshot Foundation

## Purpose / Big Picture

Start the P1 external SDK expansion with read-only discovery, high-level shuttle snapshots, and external integration health reporting. This milestone intentionally comes before write APIs so third-party mods can inspect capabilities and state without receiving mutable internal objects or new mutation privileges.

The expected outcome is a small public SDK-facing surface that can answer:

- Which SDK features are available.
- Which external integrations are registered.
- What high-level shuttle state can be read safely.
- Whether external runtimes are initialized, migrated, failed, or disabled.

## Scope

- Add public SDK discovery DTOs, feature key constants, and provider interfaces.
- Add read-only health report DTOs for existing runtime/command/panel/profile-contributor registrations and runtime state.
- Add high-level read snapshot DTOs for assembly, profile, runtime, power, cargo, and launch summaries.
- Add internal provider implementations that assemble snapshots from existing assembly/profile/runtime data where safely available.
- Expose provider access through a small API facade consistent with existing public API patterns.
- Keep all new DTOs free of live Verse references, `ThingOwner`, controllers, command executors, and mutable internal state.
- Update this ExecPlan with implementation and validation results.

## Non-Goals

- No cargo transaction, item consume/deposit/transfer API, or deep cargo query API.
- No launch/flight/arrival participant API or launch rule provider.
- No pawn, medical, prisoner, mech, job, or work service.
- No declarative UI system.
- No combat, shield, weapon, or power provider expansion.
- No generic capability/profile tag system.
- No installation/removal rule provider.
- No direct command executor exposure.
- No live `Pawn`, `Thing`, or `Map` properties in new stable snapshot DTOs.
- No `ThingOwner` exposure.
- No gameplay balance changes, UI polish, AutoWorkTable edits, or unrelated cargo/UI edits.
- No broad folder moves or namespace canonicalization.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
- `plans/EXTERNAL_RUNTIME_API_P0_SAFETY_HARDENING_EXECPLAN.md`
- User PR request: `SDK-P1-01: External SDK Discovery / Read Snapshot Foundation`

## Architecture Constraints

- UI and third-party API must read through read-only DTOs/providers and must not expose core state owners.
- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` remain separate. Snapshots may summarize them but must not persist or mutate them.
- Runtime health may report failure flags and last failure data, but must not expose runtime system instances.
- Cargo remains behind its backend/controller boundary. P1 snapshots may expose aggregate numbers only when already available safely.
- Launch transfer, holder transfer, rollback, recovery, and transaction behavior are out of scope.
- New public DTOs should use strings, numbers, booleans, enums, and safe lists only.

## Worktree Isolation Note

- `git status --short` at start showed pre-existing dirty files in `About/`, cargo/UI performance files, AutoWorkTable, handoff tools/docs, prior plans, and External Runtime P0 files.
- This task must not revert or edit unrelated dirty files.
- Intended source diff should stay in `Source/API/SDK`, narrowly necessary existing API/External files, `Source/CMC_Shuttle_Extension.csproj`, this ExecPlan, and normal build output.

## Proposed Files

- `Source/API/SDK/ShuttleExternalSDKFeatureKeys.cs`
- `Source/API/SDK/ShuttleExternalSDKInfo.cs`
- `Source/API/SDK/ShuttleExternalSDKHealthModels.cs`
- `Source/API/SDK/ShuttleExternalSDKSnapshotModels.cs`
- `Source/API/SDK/ShuttleExternalSDKProviders.cs`
- `Source/API/SDK/ShuttleExternalSDKCollections.cs`
- `Source/API/SDK/ShuttleExternalSDK.cs`
- `Source/Runtime/Modules/External/ExternalSDKInfoProvider.cs`
- `Source/Runtime/Modules/External/ExternalSDKHealthProvider.cs`
- `Source/Runtime/Modules/External/ExternalSDKHealthReportBuilder.cs`
- `Source/Runtime/Modules/External/ExternalSDKReadSnapshotProvider.cs`
- `Source/Runtime/Modules/External/ExternalSDKReadSnapshotBuilder.cs`
- `Source/CMC_Shuttle_Extension.csproj` for explicit compile includes.

## Implementation Plan / Milestones

### Milestone 1: Audit Existing Access Patterns

- Action: Read existing public API facades, registries, external runtime state, command/panel/profile registries, and safe read model sources.
- Verification: Identify a stable provider access path that does not expose controllers or mutation services.

### Milestone 2: Public DTOs and Feature Keys

- Action: Add SDK info, feature key constants, health snapshots, read snapshot DTOs, and provider interfaces.
- Verification: New public models contain no `Pawn`, `Thing`, `Map`, `ThingOwner`, controller, command executor, or mutable internal state properties.

### Milestone 3: Internal Providers

- Action: Wire SDK info and health reports from existing registries and runtime state. Build read snapshots from safe host, assembly/profile/runtime summaries where available.
- Verification: Missing data becomes unavailable/unknown fields instead of throwing or reaching across boundaries.

### Milestone 4: Facade Access

- Action: Expose provider access through a small SDK facade consistent with existing `ShuttleRuntimeAPI`, `ShuttleCommandAPI`, and `ShuttleUIAPI` patterns.
- Verification: Third-party code can discover SDK info and construct/request snapshots without internal controller exposure.

### Milestone 5: Validation and Closeout

- Action: Run build, diff hygiene, and forbidden-scope searches. Update this ExecPlan.
- Verification: Release build passes and grep checks show no forbidden P1/P2 API expansion.

## Manual / Static Test Matrix

- SDK info reports stable feature keys and does not advertise forbidden write features.
- Health report includes runtime migration/runtime failure fields where runtime state exists.
- Snapshot DTOs contain no live Verse references.
- Snapshot provider returns soft unavailable sections when inputs are missing.
- No new tests should be added unless an existing suitable unit test pattern is found.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
git diff --check
```

Search checks:

```powershell
rg "LegacyBridge" Source
rg "UI/V2|UI\.V2" Source
rg "cargo transaction|item consume|item deposit|item transfer|launch participant|launch rule provider|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system" Source\API Source\Runtime\Modules\External
rg -n "ThingOwner|Pawn|Thing|Map|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK
```

## Progress

- [x] Created ExecPlan.
- [x] Audited existing API and registry patterns.
- [x] Added public SDK discovery/read snapshot DTOs and provider interfaces.
- [x] Added internal provider implementations.
- [x] Exposed safe provider access.
- [x] Ran validation.

## Surprises & Discoveries

- To keep `Source/API/SDK` free of live Verse type names and controller types, read snapshot access is exposed through `IShuttleExternalSDKHost`, implemented by `CompModularShuttleCore`, instead of a facade method that accepts a live RimWorld object.
- Full launch readiness validation can invoke broader rule/callback paths, so the P1 read snapshot uses high-level known inputs only: profile issues, cooldown, and stored launch energy. It does not execute third-party launch rules.
- Profile contributor discovery needed a key-only registry snapshot method. The new API returns contributor keys only, not contributor instances.
- Existing test coverage does not include a suitable small unit-test harness for this SDK surface, so validation for this milestone is build plus static boundary searches.

## Decision Log

- Start P1 with read/discovery only. Write APIs and deep domain-specific APIs remain deferred.
- Public DTOs use strings, numbers, booleans, and read-only lists only. They do not expose `Pawn`, `Thing`, `Map`, `ThingOwner`, controller instances, command executors, runtime systems, or cargo holders.
- `ShuttleExternalSDK.GetIntegrationHealthReport()` is global and registration-oriented. Host-specific snapshot calls add runtime state health where a shuttle controller/runtime state exists.
- Cargo in P1 is aggregate-only: mass, capacity, stack/unit counts, and refrigerated summary where already available. Item rows and cargo mutation/query APIs remain deferred.
- Disabled panel status and runtime exception counts are represented as unknown when the current internals do not expose a stable read-only source.

## Outcome / Handoff

- Current state: implemented.
- Public API added under `Source/API/SDK`:
  - `ShuttleExternalSDK`
  - `ShuttleExternalSDKFeatureKeys`
  - `ShuttleExternalSDKInfo`
  - `ShuttleExternalIntegrationHealthReport`
  - `ShuttleExternalRuntimeHealthSnapshot`
  - `ShuttleExternalCommandRegistrationSnapshot`
  - `ShuttleExternalPanelRegistrationSnapshot`
  - `ShuttleExternalProfileContributorSnapshot`
  - `ShuttleExternalReadSnapshot`
  - host/assembly/module/profile/runtime/power/cargo/launch snapshot DTOs
  - `IShuttleExternalSDKInfoProvider`
  - `IShuttleExternalIntegrationHealthProvider`
  - `IShuttleExternalReadSnapshotProvider`
  - `IShuttleExternalSDKHost`
- Internal providers added under `Source/Runtime/Modules/External`:
  - `ExternalSDKInfoProvider`
  - `ExternalSDKHealthProvider`
  - `ExternalSDKHealthReportBuilder`
  - `ExternalSDKReadSnapshotProvider`
  - `ExternalSDKReadSnapshotBuilder`
- Existing narrow changes:
  - `CompModularShuttleCore` implements `IShuttleExternalSDKHost` and exposes read snapshot provider access without exposing the controller.
  - `ShuttleProfileContributorRegistry` and `ShuttleProfileContributorResolver` expose internal key-only snapshots for health reporting.
  - `Source/CMC_Shuttle_Extension.csproj` includes the new SDK/provider files.
- Populated sections:
  - SDK version/mod version/compatibility and feature keys.
  - External runtime, command, panel, and profile contributor registration health.
  - Host identity and cell summary from the existing external host read port.
  - Assembly/module summary with module IDs, labels, slot location, enabled/constructed/removal state, and external runtime keys.
  - Profile summary with revision, mass, range, power, cargo/crew/medical/prison/mech/defense counts, and issue counts.
  - Runtime health summary with enabled/failure/migration flags where runtime state exists.
  - Power, cargo aggregate, and high-level launch readiness summaries.
- Deferred/unavailable by design:
  - Cargo transactions, deep item queries, and live holder access.
  - Full launch rule providers, launch participants, and callback-driven readiness.
  - Pawn/medical/prisoner/mech services.
  - Declarative UI, combat/shield/weapon/power provider expansion, and generic capability tags.
  - Panel disabled status and runtime exception counts until stable read-only sources exist.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `git diff --check -- Source\API\SDK Source\Runtime\Modules\External Source\Core\CompModularShuttleCore.cs Source\CMC_Shuttle_Extension.csproj Source\Profile\Extensions\ShuttleProfileContributorRegistry.cs Source\Extensions\ShuttleProfileContributorResolver.cs` passed with exit code 0. Git reported line-ending normalization warnings only.
  - `rg -n "LegacyBridge" Source` returned no matches.
  - `rg -n "UI/V2|UI\.V2" Source` returned no matches.
  - `rg -n "cargo transaction|item consume|item deposit|item transfer|launch participant|launch rule provider|flight plan API|pawn service|declarative UI|combat provider|shield provider|capability tag system" Source\API Source\Runtime\Modules\External` returned no matches.
  - `rg -n "ThingOwner|Pawn|Thing|Map|ShuttleController|IShuttleCommandExecutor|CommandExecutor" Source\API\SDK` returned no matches.
