# Mech Charger Biotech Gating ExecPlan

## Goal

Make shuttle mech charger content disappear safely when Biotech is disabled while preserving
existing behavior when Biotech is active.

## Scope

- Mech charger XML defs and patches.
- Small mech charger runtime guards only if an unguarded Biotech path is found.
- No module stat, research cost, balance, save-key, localization, release-script, cargo, power,
  launch, shield, medical, habitat, or unrelated module changes.

## Progress

- 2026-05-08: Started audit of mech charger XML and runtime guards.
- 2026-05-08: Identified active mech charger XML in `Defs/MechChargingBay`, the mech logistics
  research project, support/living segment `mech-charger` module-type entries, the shuttle host
  mech charger occupancy comp entry, and the mechanoid ThinkTree patch.
- 2026-05-08: Identified existing runtime guards in mech charger admission/job-giver code and a
  small missing early Biotech guard in `ShuttleMechChargerUtility` helper entry points.
- 2026-05-08: Added `MayRequire="Ludeon.RimWorld.Biotech"` to mech charger module defs, the
  mech charge job def, the mech logistics research project, the host mech charger occupancy
  comp entry, support/living segment `mech-charger` list entries, and both mechanoid ThinkTree
  patch operations.
- 2026-05-08: Added early `ModsConfig.BiotechActive` returns to
  `ShuttleMechChargerUtility.HasUsableVanillaMechCharger` and
  `FindBestAvailableShuttleMechCharger`.

## Verification

- 2026-05-08: XML parse check over touched mech charger defs, gated segment/host defs, research
  defs, and mech charger patch files passed.
- 2026-05-08: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 119 XML files parsed and 0 failures.
- 2026-05-08: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-08: Static XML scan confirmed direct mech charger module/job/research defs are
  Biotech-gated, support/living `mech-charger` entries are item-gated, and the mechanoid
  ThinkTree operations are operation-gated.
- 2026-05-08: Runtime guard scan found Biotech checks in mech charger admission validation,
  mech charger job-giver eligibility, and the shuttle mech charger utility helper entry points.

## Decision Log

- Gate mech charger module/job/research defs directly with `MayRequire="Ludeon.RimWorld.Biotech"`.
- Gate `mech-charger` entries embedded in otherwise non-Biotech segment defs at the specific
  list-item level.
- Gate the whole mechanoid ThinkTree patch operations, not just inserted nodes, so Biotech-off
  load does not evaluate mechanoid-only xpaths.
- Keep general mechanoid cargo/medical UI references ungated. They are not mech charger content,
  do not reference gated mech charger defs, and remain valid with normal RimWorld pawn race
  checks.

## Outcome

- Biotech-off loads should strip shuttle mech charger module/job/research defs, remove the
  player-visible `mech-charger` module type entries from normal segment defs, skip the mech
  charger host occupancy comp, and skip the mechanoid ThinkTree patch operations.
- Biotech-on loads keep existing mech charger content and runtime behavior, with an extra
  defensive runtime early-return in the mech charger helper utility.
