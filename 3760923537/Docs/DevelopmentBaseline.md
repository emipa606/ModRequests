# Development Baseline

This document records the current internal development baseline for CeleTech Arsenal - Shuttle Extension.
It is documentation only and does not define save compatibility for old development builds.

## 1. Current Baseline Status

Baseline commit:

- `d13b828 Stabilize development baseline after cleanup`

Automated validation status at the cleanup baseline:

- Build validation: passing.
- Content validation: passing.
- Release validation: required before packaging or external handoff.
- Manual integration tests: still required for full confidence.

The current automated validation does not replace manual RimWorld testing. It verifies build output, XML/content shape, required runtime assets, localization key consistency, and release contamination checks when a release zip is supplied.

Current code-pass status on 2026-05-14:

- Completed: P1 runtime safety items, P2-A diagnostics/cache/log治理, P2-B partial split program, and P2-C transaction/selection/record-service follow-ups.
- Resolved in the P2-6/P3 cleanup pass: refrigerated auto-transfer interval semantics, duplicate Dev gizmo, AssemblyInfo encoding, external runtime UI hardcoded labels, and static cache cleanup.
- Current weapon reload scope: Combat Extended is not supported in this version; shuttle weapons use the main mod's ordinary ThingDef ammo, cargo classification, and shuttle-owned reload state only.
- NeedsVerification: release packaging scripts and release zip checks remain part of the packaging workflow, not this code cleanup pass.

## 2. Save Compatibility Policy

This mod is still in initial development.

Old development saves are intentionally unsupported. Compatibility-only migration code for early internal schemas should not be preserved unless there is a current testing need.

Current Habitat save structure:

- `habitatHeldThings` is the root holder truth.
- `sleepingOccupants` records sleeping occupants.
- `diningOccupants` records dining occupants.
- `joyOccupants` records joy occupants.
- Habitat holder state remains owned by `CompShuttleHabitatOccupancy`.

Removed legacy Habitat fields:

- `sleepingPawns`
- `diningPawns`
- `diningFood`

Removed legacy migration-only state:

- Legacy CargoRegion migration fields.
- Legacy WeaponRuntime migration fields.
- Legacy AutoWorkTable migration fields.

New saves should use the current schema directly. Old development saves may fail to load or lose obsolete state, by design.

## 3. Runtime Required Assets

Required runtime outputs/assets:

- `Assemblies/CeleTech_Shuttle.dll`
- `Assets/AssetBundles/surface_shield`

The Surface Shield AssetBundle is a runtime asset and must remain packaged. Missing or invalid bundles should fall back gracefully, but the packaged release should include the valid bundle.

## 4. Release Package Rules

Required folders in a runtime package:

- `About/`
- `Assemblies/`
- `Assets/`
- `Defs/`
- `Languages/`
- `Patches/`
- `Textures/`

Required runtime asset checks:

- `Assemblies/CeleTech_Shuttle.dll` must exist.
- `Assets/AssetBundles/surface_shield` must exist.

Forbidden release content:

- `Textures/**/Backup/`
- `Textures/**/Temp/`
- `Textures/**/Redraw/`
- Source art files such as `.psd`, `.xcf`, `.kra`, `.ase`, `.aseprite`, `.blend`, `.clip`
- Local build/cache/editor-only folders
- Development-only archives unless explicitly intended

Do not exclude normal runtime `.png` files under active texture paths. Do not exclude `About/Preview.png`.

## 5. Validation Commands

Build:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Create release package:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

Validate release zip:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

Run all four before an internal release handoff.

## 6. Manual Test Matrix

Smoke:

- Start RimWorld with the packaged release.
- Confirm no red errors on main menu.
- Start a new colony.
- Place shuttle core.
- Open shuttle UI.
- Save and reload.

Habitat:

- Pawn enters sleep.
- Save/reload while pawn is sleeping inside habitat.
- Launch and land with sleeping pawn.
- Test dining if supported.
- Save/reload while dining state is active.
- Launch and land while dining state is active.
- Test joy occupant if supported.
- Launch and land with joy occupant.
- Test mixed sleep/dining + joy if supported.
- Destroy shuttle on-map and confirm occupants/items eject safely.

MedicalBay:

- Put patient into MedicalBay.
- Save/reload.
- Launch and land.
- Test rollback/recovery DevMode path if available.
- Confirm no patient duplication or loss.

MechCharger:

- Enable Biotech.
- Put mech into charger.
- Save/reload.
- Launch and land.
- Test rollback/recovery DevMode path if available.
- Confirm no mech duplication or loss.

Combined holder transfer:

- Habitat + MedicalBay.
- Habitat + MechCharger.
- MedicalBay + MechCharger.
- Habitat + MedicalBay + MechCharger if supported.
- Confirm unsupported combinations show expected failure messages.

Cargo and refrigerated cargo:

- Load normal cargo.
- Launch and land.
- Load refrigerated cargo.
- Launch and land.
- Save/reload with refrigerated cargo.
- Confirm cargo count and mass are stable.

Surface Shield:

- Install/use Surface Shield module.
- Confirm normal visual loads without red errors.
- Temporarily remove or rename the bundle and confirm one clear warning plus graceful fallback.
- Confirm no repeated fallback log spam.

Reflection arrivals:

- Land-in-specific-cell arrival.
- Visit-site arrival.
- Confirm no warning spam.
- Optional failure simulation: temporarily break a reflected field name and confirm one warning plus graceful fallback.

Destruction/recovery:

- Destroy shuttle while empty.
- Destroy shuttle with habitat occupant.
- Destroy shuttle with medical patient.
- Destroy shuttle with mech charger occupant.
- Confirm no orphan holder contents.

## 7. DevMode Tools

Intentionally kept DevMode tools:

- Holder transfer manifest dump: inspect active holder transfer manifest state.
- Safe manifest clear: clear only safe DevTest-style manifests.
- Failure injection: arm selected launch/holder transfer failure paths.
- Assembly construction debug progress: set construction progress for testing after materials are ready.
- Assembly construction debug material fill: stage required construction materials without normal hauling.
- Habitat living export/rollback/restore tests: validate sleep/dining holder transfer paths.
- Habitat joy export/rollback/restore tests: validate joy holder transfer paths.
- Habitat mixed export/rollback/restore tests: validate mixed living + joy transfer paths.
- MedicalBay patient export/rollback/restore tests: validate patient holder transfer and recovery.
- MedicalBay real-launch rollback/restore tests: validate handoff rollback and incoming restore behavior.
- MechCharger export/rollback/restore tests: validate Biotech mech holder transfer behavior.
- Emergency recovery holders and diagnostics: inspect or recover contents from dangerous transfer failures.

Obsolete private Dev UI/menu wrappers removed:

- Unreachable private menu wrappers for adding Dev test things.
- Unreachable private clear-manifest wrappers.
- Unreachable private failure-injection wrappers.
- Unreachable private eject-dev-test-held-things wrappers.
- Unreachable private Habitat/MedicalBay wrapper methods that had no call sites.

The underlying service methods, state holders, staging holders, emergency recovery holders, and diagnostics remain.

## 8. Current Architectural Notes

Habitat:

- `habitatHeldThings` is the root holder truth.
- Saved records remain in `CompShuttleHabitatOccupancy`.
- Helper classes may format diagnostics or perform pure/count/placement utility work, but they do not own saved state.

Holder transfer:

- `ShuttleHolderLaunchTransferService` still owns core export, rollback, restore, quarantine, and recovery flows.
- `ShuttleHolderLaunchTransferTransaction` still coordinates participant validation/export/rollback order.
- Extracted helper utilities are pure, read-only, reflection support, classification, lookup, or status calculation helpers.
- Do not move core `ThingOwner` transfer logic without a dedicated test plan and the full manual matrix.

State boundaries:

- Assembly topology belongs in AssemblyState.
- Durable live runtime values belong in RuntimeState.
- Rebuildable derived capability snapshots belong in ShuttleProfile.
- UI should read through read models and write through commands.

## 9. Known Risks

- Long-running colony testing is still needed.
- Large modlist compatibility testing is still needed.
- Full packaged release testing is required before distribution.
- Holder transfer interactions remain high-risk and should not be heavily refactored casually.
- Core holder transfer transaction, restore, rollback, quarantine, and emergency recovery flows require the full manual matrix after any significant change.
- Reflection compatibility can break after RimWorld or Odyssey updates; missing reflected members should warn once and fall back gracefully.
