# Presentation Refactor Phase Summary

## Completed Phases

- Phase 57 split `ShuttleControlReadModel` carrier types into focused presentation DTO files:
  - `ShuttleControlReadModel.Core.cs`
  - `ShuttleControlReadModel.Slots.cs`
  - `ShuttleControlReadModel.Messages.cs`
  - `ShuttleControlReadModel.Status.cs`
- Phase 58 split `ShuttleControlReadModelBuilder` helper logic into focused read-model builders:
  - `ShuttleControlSlotReadModelBuilder`
  - `ShuttleControlRemovalReadModelBuilder`
  - `ShuttleControlHullReadModelBuilder`
  - `ShuttleControlLaunchStatusReadModelBuilder`
  - `ShuttleControlAssemblyConstructionReadModelBuilder`
  - `ShuttleControlChecklistReadModelBuilder`

## Current Line Counts

- `ShuttleControlReadModel.cs`: 642
- `ShuttleControlReadModel.Core.cs`: 91
- `ShuttleControlReadModel.Slots.cs`: 58
- `ShuttleControlReadModel.Messages.cs`: 58
- `ShuttleControlReadModel.Status.cs`: 54
- `ShuttleControlSlotReadModelBuilder.cs`: 211
- `ShuttleControlRemovalReadModelBuilder.cs`: 105
- `ShuttleControlHullReadModelBuilder.cs`: 134
- `ShuttleControlLaunchStatusReadModelBuilder.cs`: 55
- `ShuttleControlAssemblyConstructionReadModelBuilder.cs`: 65
- `ShuttleControlChecklistReadModelBuilder.cs`: 466

## Include Audit

Phase 57 and Phase 58 presentation files are explicitly included in `Source/CMC_Shuttle_Extension.csproj` exactly once.

## Behavior Preservation

- DTO API names, access modifiers, fields, properties, constructors, and defaults are unchanged.
- No Scribe fields or ThingOwner persistence were moved or changed.
- Runtime, controller, action router, and UI behavior are unchanged.
- XML, Def, and save keys are unchanged.
- Language credit XML changes are intentionally outside this refactor summary.

## Remaining Large-File Hotspots

- `Source/Cargo/ShuttleCargoResourceBroker.cs`: 1729
- `Source/Medical/MedicalBayTreatmentService.cs`: 1581
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: 1415
- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`: 1382
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`: 1372
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`: 1289
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`: 1244
- `Source/Launch/ElectricShuttleLaunchService.cs`: 1232

## Next Candidates

- `ShuttleCargoResourceBroker`
- `ShuttleCargoColdTransferService`
- `MedicalBayTreatmentService`
- `ShuttleModuleRemovalService`
- `ElectricShuttleLaunchService`
