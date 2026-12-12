# Phase 58: ShuttleControlReadModelBuilder Helper Split

## Goal

Split `ShuttleControlReadModelBuilder` helper logic into focused presentation-layer builders without changing gameplay, DTO shape, controller APIs, UI behavior, XML/Def/save keys, or language credits.

## Progress

- Added slot/page availability builder:
  - `Source/Presentation/ShuttleControlSlotReadModelBuilder.cs`
- Added removal status builder:
  - `Source/Presentation/ShuttleControlRemovalReadModelBuilder.cs`
- Added hull status builder:
  - `Source/Presentation/ShuttleControlHullReadModelBuilder.cs`
- Added launch cooldown builder:
  - `Source/Presentation/ShuttleControlLaunchStatusReadModelBuilder.cs`
- Added assembly construction builder:
  - `Source/Presentation/ShuttleControlAssemblyConstructionReadModelBuilder.cs`
- Added issue/checklist/diagnostics builder:
  - `Source/Presentation/ShuttleControlChecklistReadModelBuilder.cs`
- Kept `ShuttleControlDisplayNameResolver` in `ShuttleControlReadModel.cs`.
- Kept `ShuttleControlReadModelBuilder.Build(...)` as orchestration over unchanged read-model assignments and helper calls.

## Decision Log

- Page availability stayed with the slot builder because segment/module slot DTO construction is where availability flags are applied.
- `ShuttleControlDisplayNameResolver` was not moved in this phase to avoid mixing resolver ownership changes into the builder split.
- DTO carrier types, access modifiers, defaults, constructors, and field/property names were not changed.
- Runtime state is still read only for presentation data; no gameplay state moved.

## Verification

- Confirm new presentation helper files are explicitly included in `Source/CMC_Shuttle_Extension.csproj`.
- Confirm no duplicate compile includes for the new files.
- Run `git diff --check`.
- Run `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.

## Outcome

- `git diff --check` passed.
- Release build passed with 0 warnings and 0 errors.
