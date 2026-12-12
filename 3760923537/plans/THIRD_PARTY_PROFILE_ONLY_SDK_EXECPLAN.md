# Third-Party Profile-Only SDK ExecPlan

## Goal

Publish the first narrow third-party API surface for static shuttle profile contributions.
Third-party mods can register a side-effect-free `IShuttleProfileContributor` in C# and
bind module XML to that contributor through stable namespaced keys.

## Scope

This plan does:

- Add a public `ShuttleProfileAPI` facade under `Source/API/Profile`.
- Keep contributor registration explicit and keyed by `package.id/local-key`.
- Support legacy single `contributorKey` XML and new ordered `contributorKeys`.
- Add read-only module and segment contribution views for third-party contributors.
- Keep profile build resilient when keys are missing or contributors throw.
- Add a minimal third-party sample.

This plan does not:

- Add runtime system APIs.
- Expose shuttle runtime state, command dispatch, controller, launch lifecycle, ticks, or UI zones.
- Save third-party contributor objects or runtime data.
- Add external dependencies.

## Progress

- 2026-05-13: Started profile-only SDK cutover from the existing internal contributor resolver/registry.
- 2026-05-13: Added `ShuttleProfileAPI.RegisterProfileContributor(ownerPackageId, localContributorKey, contributor)` as the public facade.
- 2026-05-13: Added detached read-only `ShuttleModuleContributionView` and `ShuttleSegmentContributionView` and exposed them on `ShuttleProfileContributionContext`.
- 2026-05-13: Made the old resolver/registry internal implementation details and routed registration through the facade.
- 2026-05-13: Extended `ShuttleProfileContributorDefExtension` to merge legacy `contributorKey` with ordered `contributorKeys`.
- 2026-05-13: Updated module profile contribution execution to run resolved XML contributors in stable order, warn on missing keys, catch contributor exceptions, and continue profile building.
- 2026-05-13: Added `Samples/ThirdPartyProfileOnly` with C#, XML, and README examples.
- 2026-05-13: Follow-up narrowed `ShuttleProfileContributionContext.ModuleDef` and `ParentSegmentDef` to internal and made context constructors internal, leaving third-party authors on `ModuleView` / `ParentSegmentView`.
- 2026-05-13: Documented that registered XML contributor keys replace built-in profile contributors in this first stage.

## Verification

- 2026-05-13: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-13: Static scan found no public `ShuttleProfileContributorResolver`, public registry constructor, or public `ShuttleProfileContributionContext.Module` / `ParentSegment` accessors.
- 2026-05-13: Follow-up `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-13: Static scan of `ShuttleProfileContributionContext` shows public contribution inputs are limited to `ModuleView`, `ParentSegmentView`, `Contributions`, and `Issues`; live module/segment and defs are internal.
- 2026-05-13: Old-style csproj includes all three `Source/API/Profile` files and does not include the `Samples/ThirdPartyProfileOnly` files.

## Decision Log

- 2026-05-13: Treat the earlier module-readiness "do not publish third-party API" note as a historical development-phase constraint. This plan is the current source of truth for the first profile-only third-party API stage.
- 2026-05-13: Keep the API deliberately profile-only. Runtime systems, commands, UI zones, launch lifecycle hooks, and external state remain future work.
- 2026-05-13: Preserve old XML `contributorKey` while adding `contributorKeys`. Explicit registered XML contributors still replace built-in contributor behavior for that module; if explicit keys are requested but none resolve, built-in fallback remains available as before.
- 2026-05-13: Make live `ShuttleModule` and `ShuttleSegment` access internal on the contribution context instead of obsolete public API, because the SDK has not been published and the new public contract should be read-only from day one.
- 2026-05-13: A registered XML `contributorKey` replaces the built-in profile contributor. Third-party modules that need battery/cargo/reactor-style built-in behavior must add those profile contributions explicitly in their contributor. A future append-built-in option is possible, but not part of this phase.

## Outcome

- Profile-only third-party contributor registration is now available through `ShuttleProfileAPI`.
- Third-party contributors can read detached module/segment facts through `ModuleView` and `ParentSegmentView`.
- Missing XML keys, duplicate registrations, invalid registration input, non-namespaced keys, and contributor exceptions are logged without aborting the profile build.
- Runtime systems, commands, UI zones, launch lifecycle hooks, and third-party save/runtime state remain out of scope for later phases.
