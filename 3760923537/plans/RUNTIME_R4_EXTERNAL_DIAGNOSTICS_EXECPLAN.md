# Runtime R4 External Diagnostics ExecPlan

## Goal

Add diagnostics and a development/test harness for the third-party runtime API without
adding command APIs, UI zones, or public internal runtime interfaces.

## Scope

This plan does:

- Expand the third-party runtime sample to cover the full public runtime lifecycle.
- Add internal diagnostics for registrations, XML bindings, composite runtime counts,
  dispatch fingerprints, and external state envelopes.
- Emit diagnostics only under RimWorld DevMode.
- Fix launch DTO fallback from `ModuleDef` to `moduleDef.defName` when the launch record
  lacks `ModuleDefName`.

This plan does not:

- Add command APIs.
- Add UI zones.
- Expose `IShuttleModuleRuntimeSystem` or `IShuttleModuleRuntimeState`.
- Allow launch contexts to write state.

## Progress

- 2026-05-14: Started R4 diagnostics/test harness pass after R3b launch hooks.
- 2026-05-14: Added `ExternalRuntimeDiagnostics` with registration, binding, and state dump helpers.
- 2026-05-14: Wired DevMode-only composite summary logging from the runtime registry refresh path.
- 2026-05-14: Wired DevMode-only binding/state diagnostics from runtime sync dispatch fingerprint changes.
- 2026-05-14: Added DevMode-only one-shot warnings for XML runtime keys that have no registered external runtime.
- 2026-05-14: Expanded the runtime skeleton sample to cover registration, map/launch applicability, initialize, migrate, reconcile, power demand, tick, removal validation, launch validation, launch success, and lifecycle hooks.
- 2026-05-14: Updated the sample README with R3a/R3b behavior and manual verification scenarios.
- 2026-05-14: Fixed launch DTO defName fallback when `ModuleDefName` is empty but `ModuleDef` is present.
- 2026-05-14: R4b added `WarnMissingRegisteredBindingsIfDevMode` and calls it after runtime sync so newly installed modules with missing runtime keys warn even when the dispatch fingerprint did not change.
- 2026-05-14: R4b tightened the sample runtime around `scanCount`, `nextScanTick`, `installed`, and `launchNotified`, including timed scan energy consumption and read-only launch success behavior.
- 2026-05-14: R4b added `Docs/ThirdPartyRuntimeTestingChecklist.md` covering baseline, binding, map-side runtime, launch runtime, save/load, missing third-party mods, and failure isolation.

## Verification

- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- 2026-05-14: Re-ran the same build after adding missing-registration diagnostics; it passed with 0 warnings and 0 errors.
- 2026-05-14: R4b build after sample/checklist/missing-key call-site updates passed with 0 warnings and 0 errors.
- 2026-05-14: Static scan confirmed `ExternalRuntimeDiagnostics` is compiled, DevMode diagnostic hooks are wired, and the sample overrides the full public runtime lifecycle.

## Decision Log

- 2026-05-14: Diagnostics are internal and DevMode-gated to avoid log spam in normal play.
- 2026-05-14: Diagnostics return plain dump strings and use existing registry/runtime state readers; they do not mutate assembly, profile, or runtime truth.
- 2026-05-14: Missing XML-registered runtime keys are reported by the binding dump instead of adding command or UI surfaces.
- 2026-05-14: The sample uses only public `API.Runtime` types and the key-value state store.
- 2026-05-14: The missing-key warning entry stays internal and DevMode-only; it is called every runtime sync but emits once per module/key.

## Outcome

- R4 diagnostics and sample harness are implemented.
- Runtime diagnostics remain internal and DevMode-only.
- No command/UI APIs or public internal runtime interfaces were added.
