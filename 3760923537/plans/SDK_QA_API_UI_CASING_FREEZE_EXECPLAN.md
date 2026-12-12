# SDK QA API/UI Casing Freeze ExecPlan

## Goal

Normalize SDK-facing and owned UI naming from legacy mixed-case acronym spelling to `API` and `UI` without changing behavior.

## Scope

This plan does:

- Rename the SDK source directory from legacy `Source/Api` to `Source/API`.
- Rename SDK facade files/classes from legacy `*Api` to `*API`.
- Update SDK namespaces from legacy `.Api.*` to `.API.*`.
- Normalize external module UI read-model/read-port names to `UI`.
- Normalize older first-party V2 UI helper names to `UI` where they are owned by this mod.
- Update SDK samples and guidance docs.
- Add/retain code comments on the SDK public surface.

This plan does not:

- Change runtime, command, profile, or UI logic.
- Add new APIs, hooks, UI zones, or metrics.
- Rename external RimWorld-owned field names such as `uiIcon`, `uiOrder`, or `uiIconScale`.

## Progress

- 2026-05-14: Started SDK API/UI casing freeze.
- 2026-05-14: Renamed SDK source path and facade classes to `Source/API`, `ShuttleProfileAPI`, `ShuttleRuntimeAPI`, `ShuttleCommandAPI`, and `ShuttleUIAPI`.
- 2026-05-14: Normalized third-party external module UI read-model/read-port names to `ExternalModuleUI*`, `IShuttleExternalModuleUIReadPort`, and `ShuttleControlExternalModuleUILookup`.
- 2026-05-14: Updated SDK samples, SDK docs, XML guidance references, and csproj compile entries to the new `API`/`UI` casing.
- 2026-05-14: Updated Git-tracked legacy `Source/Api/Profile` paths to `Source/API/Profile` using case-stabilizing temporary moves.
- 2026-05-14: Normalized older owned V2 UI names such as `ShuttleControlV2UIRegistry`, `ShuttleControlV2UIDefs`, `ShuttleCargoCategoryUIDef`, `TransferableUIMetrics`, `MarkUICachesDirty`, and `GetUIAlpha`.

## Verification

- 2026-05-14: Ran `rg` scans for legacy `.Api.*`, `Shuttle*Api`, `ApiVersion`, and external-module `Ui` identifiers.
- 2026-05-14: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` succeeded with 0 warnings and 0 errors.
- 2026-05-14: `git ls-files` now reports the tracked profile SDK files under `Source/API/Profile`.
- 2026-05-14: Re-ran `rg` across Source/Defs/Docs/Samples for legacy owned `Api`/`Ui` casing; remaining lowercase `ui*` hits are RimWorld-owned fields (`uiIcon`, `uiOrder`, `uiIconScale`).
- 2026-05-14: Re-ran Release build after old V2 UI casing cleanup; build succeeded with 0 warnings and 0 errors.

## Decision Log

- 2026-05-14: Scope started with third-party SDK and external-module UI read model names, then expanded at user request to include older owned V2 UI helpers.
- 2026-05-14: Public version properties are now `APIVersion` to match the facade acronym casing.
- 2026-05-14: RimWorld-owned lowercase XML/property names remain unchanged because they are external contract names, not mod-owned API/UI identifiers.

## Outcome

- SDK v1 candidate and owned V2 UI helper naming now consistently use `API` and `UI` on public SDK namespaces, facade classes, samples, docs, external module UI read-model plumbing, and first-party V2 UI helper identifiers. Runtime/profile/command/UI behavior was not changed.
