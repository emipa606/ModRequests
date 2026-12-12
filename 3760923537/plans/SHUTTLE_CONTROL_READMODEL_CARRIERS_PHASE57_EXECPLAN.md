# Phase 57: ShuttleControlReadModel Carrier Type Split

## Scope

Split DTO/read-model carrier type definitions out of
`Source/Presentation/ShuttleControlReadModel.cs` while preserving type names,
namespace, access modifiers, fields, properties, default values, constructors,
controller/read-model builder behavior, UI behavior, runtime/backend behavior,
XML, Defs, and save keys.

## Progress

- Moved the main `ShuttleControlReadModel` carrier to
  `ShuttleControlReadModel.Core.cs`.
- Moved segment/module slot carriers to `ShuttleControlReadModel.Slots.cs`.
- Moved issue/system message/launch checklist/developer diagnostic carriers to
  `ShuttleControlReadModel.Messages.cs`.
- Moved assembly construction/page availability/hull carriers to
  `ShuttleControlReadModel.Status.cs`.
- Kept `ShuttleControlReadModel.cs` with
  `ShuttleControlDisplayNameResolver` and `ShuttleControlReadModelBuilder`.

## Verification

- No `Scribe`, `PostExposeData`, `ExposeData`, or `IExposable` usage exists in
  the `ShuttleControlReadModel*.cs` files.
- Release build passed after the split:
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Final validation for this phase should also run:
  `git diff --check`

## Decision Log

- Runtime/read-model builder logic was not moved in this phase; only carrier
  type definitions were moved.
- Existing public type names and namespace remain unchanged.
- The original `ShuttleControlReadModel.cs` include is retained because it still
  contains resolver and builder logic.

## Outcome

- DTO field names, default values, list initialization semantics, and access
  modifiers are intended to remain unchanged.
- No runtime/controller/UI behavior, XML, Def, save key, Scribe, or persistence
  behavior was changed.
