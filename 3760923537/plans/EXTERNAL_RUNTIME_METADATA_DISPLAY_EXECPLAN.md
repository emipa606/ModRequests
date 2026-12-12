# External Runtime Metadata Display ExecPlan

## Goal

Show declared external runtimes with registration-level player-facing metadata
instead of raw runtime keys, and provide useful unbound diagnostics for any
third-party runtime.

## Scope

- Keep the development-stage `RegisterRuntimeSystem` metadata signature.
- Store runtime label and description keys in the external runtime registration.
- Use translated registration metadata in the Declared Runtimes UI.
- Scan module defs for declared runtime keys to explain unbound registrations.
- Update public samples to the breaking registration signature.
- Add matching English and ChineseSimplified keyed text.

This does not change gameplay, DBH behavior, launch rules, holder ownership, or
save/load state.

## Progress

- 2026-05-17: Started metadata display pass for declared external runtimes.
- 2026-05-17: Confirmed the main API already uses the development-stage
  metadata registration signature and removed remaining sample/docs usage of
  the old three-argument registration call.
- 2026-05-17: Hardened registration label/description translation fallback and
  added DevMode one-shot warnings when metadata keys are omitted.
- 2026-05-17: Updated the Declared Runtimes UI to use translated registration
  label/description, localized binding status/reason lines, and DevMode
  tooltip details for full keys, metadata keys, schema, declaring modules, and
  matched module instances.
- 2026-05-17: Added matching English and ChineseSimplified keyed text for
  binding diagnostics and the runtime skeleton sample.
- 2026-05-17: Extended declared runtime diagnostics to compare registry
  declarations against the current shuttle read model's installed module slots,
  so the UI can distinguish "module not installed" from "declaring module
  installed but no runtime host model was generated."
- 2026-05-17: Confirmed the external runtime UI read model builder scans
  `assemblyState.Modules` for all installed modules with
  `ShuttleRuntimeSystemDefExtension`; it is not limited to support/external
  module types.
- 2026-05-17: Renamed ordinary External Modules page text away from "runtime"
  terminology toward module/integration wording while keeping raw runtime keys
  in DevMode details/tooltips.
- 2026-05-17: Replaced the embedded read-only provider panel with an
  `Dialog_ShuttleExternalModuleDetails` popup that hosts the provider panel in a
  larger scrollable window and keeps DevMode details out of the main page.
- 2026-05-17: Added an unbound research-required reason for declared modules
  whose declaring module defs are present but still locked by research.
- 2026-05-17: Adjusted module display-name resolution so ordinary module names
  keep the installed module def `LabelCap` before falling back to module-type
  labels. This prevents a concrete third-party module from being displayed as a
  generic type such as Habitat.
- 2026-05-17: Added `ExternalRuntimeMetadataResolver` as the shared display
  metadata boundary for third-party module labels and runtime
  label/description keys, then routed declared runtime rows, installed/current
  module rows, and main-page badges through it.
- 2026-05-17: Documented the third-party display metadata integration path:
  module def, DefInjected labels, runtime system extension, metadata-bearing
  runtime registration, and optional panel provider.

## Verification

- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-17: Parsed English and ChineseSimplified keyed XML and compared key
  names; both contain 1893 keys with no missing keys on either side.
- 2026-05-17: Compiled `Samples/ThirdPartyRuntimeSkeleton/*.cs` with the dotnet
  SDK Roslyn compiler against the built shuttle DLL, RimWorld, Unity, and
  netstandard references; temporary validation DLL was removed afterward.
- 2026-05-17: Compiled `Samples/ThirdPartyProfileOnly/*.cs` with the same
  reference set; temporary validation DLL was removed afterward.
- 2026-05-17: Static scan found no `HygieneSupport`,
  `dbh-hygiene-suite-runtime`, or DBH runtime source in this workspace.
- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after installed-module declared runtime diagnostics with 0 warnings
  and 0 errors.
- 2026-05-17: Parsed English and ChineseSimplified keyed XML after adding the
  no-runtime-host reason; both contain 1894 keys with no missing keys.
- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the External Modules UI text/popup pass with 0 warnings and
  0 errors.
- 2026-05-17: Parsed English and ChineseSimplified keyed XML with
  `Get-Content -Raw -Encoding UTF8`; both contain 1903 keys.
- 2026-05-17: Rebuilt after module display-name resolution changes; Release
  build passed with 0 warnings and 0 errors.
- 2026-05-17: Rebuilt after metadata resolver/doc updates; Release build
  passed with 0 warnings and 0 errors.
- 2026-05-17: `git diff --check` on the metadata resolver/doc touched files
  reported only existing CRLF normalization warnings and no whitespace errors.

## Decision Log

- 2026-05-17: This API is still development-stage, so the runtime registration
  call may remain breaking and does not need a legacy overload.
- 2026-05-17: `FullRuntimeKey` remains the runtime identity. Runtime
  label/description keys are UI metadata only and are never used for binding.
- 2026-05-17: Unbound diagnosis is generic: exact module def declarations
  produce the "install module" reason, local-key-only matches produce the key
  mismatch reason, and malformed declaring module install targets produce the
  config mismatch reason.
- 2026-05-17: Main-module UI keeps using `moduleDef.LabelCap` for declaring
  module labels. Add-on DefInjected translations remain the source of localized
  third-party module names; the main module does not hardcode DBH labels.
- 2026-05-17: The provider's drawing implementation remains unchanged. The main
  page now changes only the host surface: provider panels render in a dedicated
  popup with scroll and command strip support.
- 2026-05-17: Main module UI should not replace an installed module's concrete
  label with a slot/module-type display name. If a third-party module still
  shows English under Chinese, the remaining issue is its add-on DefInjected
  label path/content rather than main-module type fallback.
- 2026-05-17: Display metadata belongs to a narrow resolver/read-model
  boundary. Third-party modules provide DefInjected labels and registration
  keys; they do not patch main-module UI surfaces.

## Outcome

- Declared runtime rows now prefer registration-level translated labels and
  descriptions, with raw full keys limited to DevMode tooltip/details.
- Third-party add-ons should pass their integration def's `runtimeLabelKey` and
  `runtimeDescriptionKey` into `ShuttleRuntimeAPI.RegisterRuntimeSystem`.
- If a runtime is declared by a module def and that module is installed on the
  current shuttle but no external runtime host model is produced, the ordinary
  UI now reports that specific condition and DevMode tooltip lists the
  installed declaring module instances and skip reason.
- Ordinary External Modules UI now uses labels such as Current Module,
  Third-party Modules, Installed Third-party Modules, Open details, and Module
  Details. Full runtime identity remains visible only in DevMode-oriented
  tooltip/details.
- Declared runtime rows, installed third-party module rows, current-module
  details, and main-page badges now share the same metadata resolution rules:
  module names from `moduleDef.LabelCap`, runtime names/descriptions from
  registration metadata keys, and raw runtime identity only for DevMode.
