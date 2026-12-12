# Fire Control W0 ExecPlan

## Goal

Add the fire-control hardware/profile layer for shuttle weapon bays.

## Scope

- Add a dedicated fire-control module type and fire-control radar module def.
- Add a whole-shuttle FireControlProfile derived from installed/enabled fire-control radar modules.
- Add a fire-control slot to the weapon bay segment.
- Reuse the existing `CT_Shuttle_FireControlRadarNetwork` research gate.
- Do not change weapon runtime behavior, weapon UI button behavior, commands, target selection, ammo, launch, Hull, MedicalBay, or Cargo systems.

## Progress

- [x] Inspect current weapon UI button and command/runtime boundaries.
- [x] Inspect module type catalog, weapon bay segment slots, profile accumulator/finalizer, and csproj conventions.
- [x] Add fire-control module/profile C# types.
- [x] Add fire-control radar XML and translations.
- [x] Build validation.
- [x] Content validation.
- [x] Re-audit W0 and restore Hull max HP aggregation to include base Hull HP.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`

## Decision Log

- Fire control is modeled as dedicated hardware, not as a generic scanner module.
- The existing UI "Fire control" button will later mean per-weapon fire-control link state, but W0 leaves it as a placeholder.
- Fire-control capability is a whole-shuttle profile section shared by all weapons.
- Weapon bay slot XML follows the current schema: module slot IDs are generated at runtime, so W0 appends a `fire-control` slot without a literal `slotID` field.

## Outcome

W0 is complete. The mod now has a dedicated `fire-control` module/slot type, a basic
fire-control radar module gated by `CT_Shuttle_FireControlRadarNetwork`, and a
whole-shuttle `FireControlProfile` section. Weapon runtime behavior and the existing
Defense V2 fire-control placeholder button were intentionally left unchanged.
The W0 review also fixed an accidental Hull profile regression so max Hull HP is again
`BaseHullHitPoints + HullHitPointsBonus`.
