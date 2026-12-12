# Phase 30 Holder Occupancy Launch Transfer Carrier Cleanup ExecPlan

## Goal

Move launch transfer transient carrier types for MechCharger and PrisonCell into their corresponding launch transfer adapters, keeping durable holder state files focused on persisted records and runtime facade behavior.

## Scope

- Move MechChargerLaunchTransferPlan into MechChargerLaunchTransferAdapter.
- Move MechChargerReturnPlan into MechChargerLaunchTransferAdapter.
- Move PrisonCellPrisonerLaunchTransferPlan into PrisonCellLaunchTransferAdapter.
- Move PrisonCellPrisonerReturnPlan into PrisonCellLaunchTransferAdapter.
- Confirm MedicalBay launch transfer carrier types already live inside MedicalBayLaunchTransferAdapter.

## Out Of Scope

- Launch transfer transaction behavior.
- Runtime admission, ejection, reconcile, or tick services.
- Scribe fields, ThingOwner fields, record list fields, XML, Def, or save keys.
- Holder transfer handlers, Habitat, UI, Controller, Weapon, or Shield changes.

## Progress

- Moved MechCharger launch/return transient plan carriers into MechChargerLaunchTransferAdapter as private sealed classes.
- Moved PrisonCell launch/return transient plan carriers into PrisonCellLaunchTransferAdapter as private sealed classes.
- Left MedicalBay carrier types unchanged because they were already private sealed classes inside MedicalBayLaunchTransferAdapter.

## Smoke Checklist

- MechCharger launch export plan field values unchanged.
- MechCharger return plan field values unchanged.
- PrisonCell prisoner launch export plan field values unchanged.
- PrisonCell prisoner return plan field values unchanged.
- Constructor argument order unchanged.
- Export plan order unchanged.
- Restore return plan order unchanged.
- Manifest entry field values unchanged.
- failureReason / notice / Log text unchanged.
- Rollback behavior unchanged.
- TransferPhase and DebugNotes values unchanged.
- Scribe and ThingOwner persistence untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Kept all moved carrier types private sealed because only the corresponding adapter uses them.
- Added RimWorld using to PrisonCellLaunchTransferAdapter for Faction and PrisonerInteractionModeDef carrier fields.
- Did not change any transaction method bodies beyond type containment.

## Outcome

- Phase 30 carrier cleanup is complete. Release build passes with 0 warnings and 0 errors.
