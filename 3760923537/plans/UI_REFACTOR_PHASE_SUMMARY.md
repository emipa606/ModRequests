# UI Refactor Phase Summary

## Scope

This document summarizes the post-split UI refactor state through Phase 54. The work in these phases focused on UI/read-model structure and compile hygiene only.

## Completed Phases

- Phase 40: Split Defense page header, weapon, and status drawers.
- Phase 41: Split Defense selected weapon command panel.
- Phase 42: Split Defense shield control panel.
- Phase 43A: Cleaned stale Defense page helpers.
- Phase 44: Split Medical page header, patient list, and patient detail drawers.
- Phase 47: Split Medical treatment action panel.
- Phase 48: Split Medical Bay status panel.
- Phase 49: Split Cargo page UI drawers.
- Phase 50: Split Crew page UI drawers.
- Phase 50B: Split Crew page data builder.
- Phase 51: Split PrisonCell page UI drawers.
- Phase 52: Split Processing page UI drawers.
- Phase 53: Split Processing page read-model builder.
- Phase 54: Post-UI split audit, include check, and summary documentation.

## Page Structure After Split

- Cargo page:
  - `ShuttleControlCargoPage.cs` keeps orchestration and routing.
  - `CargoPage/*` owns header, bay list, stack detail, logistics, action, status, category, and stack helpers.
- External Modules page:
  - `ShuttleControlExternalModulesPage.cs` keeps orchestration, selection, command execution, and cache field ownership.
  - `ExternalModulesPage/*` owns drawers, cache/declaration building, column drawers, and provider panel host.
- Defense page:
  - `ShuttleControlDefensePage.cs` keeps orchestration, message drawing, and selected weapon fallback.
  - `DefensePage/*` owns header, weapon section, selected weapon command panel, shield control panel, and formatting.
- Medical page:
  - `ShuttleControlMedicalPage.cs` keeps orchestration, message drawing, and selected patient lookup.
  - `MedicalPage/*` owns header, patient list/detail, treatment action panel, bay status panel, and formatting.
- Crew page:
  - `ShuttleControlCrewPage.cs` keeps orchestration and remove/eject action routing.
  - `CrewPage/*` owns header, roster, action panel, status formatting, and crew page data assembly.
- PrisonCell page:
  - `ShuttleControlPrisonCellPage.cs` keeps orchestration and action routing.
  - `PrisonCellPage/*` owns header, roster, action panel, and status formatting.
- Processing page:
  - `ShuttleControlProcessingPage.cs` keeps orchestration, selected workbench sync, tutorial target registration, and message drawing.
  - `ProcessingPage/*` owns UI drawers, action buttons, status formatting, and read-model helper builders.

## Current UI Page Line Counts

- `Source/UI/V2/ShuttleControlCargoPage.cs`: 889
- `Source/UI/V2/ShuttleControlExternalModulesPage.cs`: 404
- `Source/UI/V2/ShuttleControlDefensePage.cs`: 178
- `Source/UI/V2/ShuttleControlMedicalPage.cs`: 196
- `Source/UI/V2/ShuttleControlCrewPage.cs`: 404
- `Source/UI/V2/ShuttleControlPrisonCellPage.cs`: 163
- `Source/UI/V2/ShuttleControlProcessingPage.cs`: 161

## Current Hotspot Summary

### Files At Or Above 1500 Lines

- `Source/Presentation/ShuttleControlReadModel.cs`: 2215
- `Source/Cargo/ShuttleCargoResourceBroker.cs`: 1959
- `Source/Medical/MedicalBayTreatmentService.cs`: 1773
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: 1616
- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`: 1598
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`: 1573

### Files From 1200 To 1499 Lines

- `Source/UI/V2/ShuttleControlV2MessageBuilder.cs`: 1494
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`: 1430
- `Source/UI/V2/Dialog_ShuttleControlV2.cs`: 1408
- `Source/Launch/ElectricShuttleLaunchService.cs`: 1382
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.FallbackDraw.cs`: 1305
- `Source/Comps/CompShuttleHolderLaunchTransferState.cs`: 1290
- `Source/UI/V2/ShuttleMedicalPageReadModelBuilder.cs`: 1261
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRuntimeSystem.cs`: 1244
- `Source/UI/V2/Tutorial/ShuttleControlTutorialLibrary.cs`: 1206

### Files From 1000 To 1199 Lines

- `Source/UI/V2/ShuttleControlSettingsPage.cs`: 1159
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`: 1145
- `Source/Comps/CompShuttleMechChargerOccupancy.cs`: 1141
- `Source/Comps/ShuttleHolderLaunchManifest.cs`: 1135
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`: 1122
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs`: 1118
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.DevTests.cs`: 1101
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`: 1100
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`: 1061
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`: 1060
- `Source/Comps/MedicalBay/MedicalBayLaunchTransferAdapter.cs`: 1047
- `Source/Launch/HolderTransfer/ShuttleHolderLaunchTransferService.Recovery.cs`: 1043
- `Source/Core/ShuttleMedicalBayReadModelBuilder.cs`: 1021
- `Source/Medical/MedicalBayProcedureService.cs`: 1020

### Files From 800 To 999 Lines

- `Source/UI/V2/Dialog_ShuttleCargoBayConfigV2.cs`: 990
- `Source/Core/ShuttlePrisonCellReadModelBuilder.cs`: 950
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeService.cs`: 942
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableIngredientResolver.cs`: 926
- `Source/UI/V2/ProcessingPage/ShuttleProcessingReadModelFormatter.cs`: 909
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Segments.cs`: 897
- `Source/Comps/Habitat/LaunchTransfer/HabitatDevLivingLocalRestoreService.cs`: 894
- `Source/UI/V2/ShuttleControlCargoPage.cs`: 889
- `Source/Comps/PrisonCell/PrisonCellLaunchTransferAdapter.cs`: 874
- `Source/UI/V2/LoadCargo/LoadCargoSelectionModel.cs`: 872
- `Source/Core/ShuttleControllerTickProfiler.cs`: 872
- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`: 849
- `Source/UI/V2/DefensePage/ShuttleDefenseSelectedWeaponCommandPanel.cs`: 847
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs`: 834
- `Source/UI/V2/CargoPage/ShuttleCargoLogisticsReadModelBuilder.cs`: 812
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeProfiler.cs`: 800

## Include Check

All helper files under these UI page directories have exactly one `Compile Include` entry in `Source/CMC_Shuttle_Extension.csproj`:

- `CargoPage`
- `ExternalModulesPage`
- `DefensePage`
- `MedicalPage`
- `CrewPage`
- `PrisonCellPage`
- `ProcessingPage`

No duplicate `Compile Include` entries were found.

## Invariants Confirmed

- XML/Def/save keys unchanged by this audit phase.
- Gameplay/runtime behavior unchanged.
- Controller/action router APIs unchanged.
- Cargo snapshot/cache/runtime unchanged.
- Holder transfer API unchanged.
- Existing unrelated language credits diffs were left untouched.

## Next Candidates

- `Source/Presentation/ShuttleControlReadModel.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/Medical/MedicalBayTreatmentService.cs`
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`
- `Source/UI/V2/ShuttleControlV2AssemblyActionRouter.cs`
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`

## Verification

- Passed: `git diff --check`.
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`.
