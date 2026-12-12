# MECH_CHARGING_BAY_PHASE2_EXECPLAN

## Purpose / Big Picture

Add no-Harmony automatic fallback use of shuttle mech charging bays for
colony-controlled mechs that are low on energy and cannot find a usable normal
mech charger on the current map.

## Scope

This plan does:

- Add a custom `JobGiver_GetEnergy` subclass for shuttle fallback charging.
- Add a small shuttle charger finder utility.
- Insert the job giver into the mechanoid ThinkTree with XML patch operations.
- Preserve vanilla mech charger priority and behavior.

This plan does not:

- Add Harmony patches.
- Replace or remove vanilla mech charger ThinkTree nodes.
- Add launch transfer for held charging mechs.
- Change Phase 1 holder charging behavior.

## Architecture Constraints

- The shuttle charger remains a custom holder/job flow, not a vanilla
  `Building_MechCharger`.
- The finder reads shuttle profile/comp availability and delegates safety checks
  to `MechChargerAdmissionValidator`.
- The job giver explicitly checks normal charger availability before searching
  shuttle hosts.

## Progress

- [x] Add fallback job giver.
- [x] Add finder utility.
- [x] Patch mechanoid ThinkTree after vanilla charger nodes.
- [x] Update csproj compile includes.
- [x] Add V2 CrewPage read-model display for shuttle charging mechs.
- [x] Run Release build.

## Verification

- XML parse check passed for `Patches/Shuttle_MechChargerThinkTreePatches.xml`.
- The vanilla mechanoid ThinkTree xpath matched one Work node and one Recharge node.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- Follow-up visibility build passed with the same command, 0 warnings and
  0 errors.

## Decision Log

- The fallback priority is `9.49f`, just below vanilla mech charger priority
  `9.5f`.
- Work and Recharge mode nodes both get the fallback after
  `JobGiver_GetEnergy_Charger`; the existing "keep charging" node is left alone.
- Charging mech visibility is exposed through `ShuttleMechChargerReadModel` so
  V2 pages still read through the controller/read-model boundary instead of the
  UI touching the holder comp directly.

## Outcome

- Phase 2 is implemented. Colony-controlled mechs now get a no-Harmony shuttle
  charger fallback in Work and Recharge modes after vanilla charger checks. Normal
  mech chargers remain the preferred path.
- V2 CrewPage now shows mechs held by the shuttle charging bay as charging
  mechanoid passenger cards with energy percentage.
