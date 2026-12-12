# MECH_CHARGING_BAY_PHASE1_EXECPLAN

## Purpose / Big Picture

Add the first vertical slice for a shuttle mech charging bay without reusing
vanilla `Building_MechCharger` state. This phase introduces the module definition,
derived profile capability, holder comp, and a custom charging job that targets the
shuttle host.

## Scope

This plan does:

- Add a typed shuttle mech charger module def and four XML tiers.
- Add profile support for mech charger capacity and charge speed.
- Add a shuttle host holder comp for charging mechs.
- Add a custom job def and job driver for entering the shuttle charger holder.
- Charge held mechs from the holder comp without setting vanilla `currentCharger`
  or running full pawn ticking while contained.

This plan does not:

- Add launch-transfer support for held charging mechs.
- Add V2 UI polish or read models.
- Add ThinkTree / automatic job giver integration.
- Use `JobDefOf.MechCharge`, `Building_MechCharger`, or toxic waste comps.

## Architecture Constraints

- AssemblyState stores installed topology only.
- ShuttleProfile stores derived static charging capability only.
- Holder contents and charging progress stay in the shuttle occupancy comp.
- The charging job targets the shuttle host, not a vanilla mech charger.
- UI and gameplay commands are not changed in this phase.

## Progress

- [x] Define module def/profile capability.
- [x] Add holder comp with save/load, reservation, charging tick, and safe ejection.
- [x] Add custom JobDef/JobDriver.
- [x] Add XML/translation/csproj wiring.
- [x] Run Release build.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.

## Decision Log

- Phase 1 intentionally does not patch mech ThinkTrees. The job can be used by a
  future job giver or debug/manual entry point after the holder behavior is proven.
- The comp does not set `Need_MechEnergy.currentCharger`; it directly charges held
  mechs using the vanilla per-tick baseline.
- Held charging mechs are not `DoTick`ed while contained. This avoids vanilla
  mech energy need drain competing with the shuttle charger comp.
- The custom job ends successfully after the mech enters the holder. Charging,
  completion checks, and full-charge ejection are owned by the holder comp.
- Launch transfer is intentionally deferred. Held charging mechs are saved in the
  shuttle comp, but this phase does not add them to launch manifests.
- Mech charger modules are installed in support/living segment module slots and
  expose only capacity and charge-rate profile data.

## Outcome

- Phase 1 is implemented. The project now has mech charger module defs, profile
  aggregation, a shuttle holder comp, reservation/admission validation, a custom
  shuttle charging job, XML defs, translations, and build wiring. Release build
  succeeds.
