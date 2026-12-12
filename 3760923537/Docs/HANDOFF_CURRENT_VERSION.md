# Current Version Handoff

Generated: 2026-08-24

This document describes how to hand off the current working-tree snapshot of
`CeleTech Arsenal - Shuttle Extension MKII` to another maintainer. It is meant
for source maintenance, not only player installation.

## Snapshot

- Mod name: `CeleTech Arsenal - Shuttle Extension`
- Package ID: `LongRange.CeleTech.ShuttleExtension`
- Current mod version in `About/About.xml`: `0.9.4`
- Supported RimWorld version: `1.6`
- Last committed base: `2b58168 Optimize idle shuttle tick paths`
- Current package includes the complete working tree, including the uncommitted Cargo
  transaction, refrigerated routing, Prison Cell supply, current-issue, localization, and
  Cargo supply-cache changes recorded by the active ExecPlans.

## What To Package

For maintainer handoff, include the active mod source and runtime assets:

- `About/`
- `LoadFolders.xml`
- `1.6/`
- `Assemblies/CeleTech_Shuttle.dll`
- `Assets/`
- `Defs/`
- `Languages/`
- `Patches/`
- `Samples/`
- `Shaders/`
- `ShuttleFlameBundleProject/`
- `ShuttlePaintBundleProject/`
- `ShuttleVaporBundleProject/`
- `Sounds/`
- `Source/`
- `Textures/`
- `Docs/`
- `plans/`
- `tools/`
- `.gitignore`
- `AGENTS.md`
- `PLANS.md`
- `README.md`

Do not include local or generated noise:

- `.git/`
- `.vscode/`
- `.VSCodeCounter/`
- `.vs/`
- `Source/.vs/`
- `Source/bin/`
- `Source/obj/`
- Unity generated folders such as `Library/`, `Logs/`, `Temp/`, `Obj/`,
  `BuildOutput/`, and `UserSettings/`
- `release/`
- old zip files such as `Source.zip`
- debug symbols such as `.pdb` and `.mdb`

The normal player release package is different. `tools/New-ReleasePackage.ps1`
intentionally excludes `Source/`, `Docs/`, `plans/`, and `tools/`, so use that
script only when creating a player install zip.

Create the maintainer source handoff package with:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-HandoffPackage.ps1
```

By default, this writes:

- `release/CeleTech_Shuttle_MKII_current_source_handoff_yyyyMMdd.zip`
- `release/handoff-manifest.txt`

## Directory Map

- `About/`: RimWorld mod metadata, preview image, package ID, dependencies,
  supported versions, version number, and load-order metadata.
- `LoadFolders.xml`: RimWorld version routing. Current routing loads
  `1.6/CombatExtended` only when Combat Extended is active, then loads the
  root mod folder.
- `1.6/`: version-specific compatibility content. Current content is Combat
  Extended support.
- `Assemblies/`: compiled mod assembly loaded by RimWorld. The runtime DLL is
  `Assemblies/CeleTech_Shuttle.dll`. The handoff package should not include
  `.pdb` files unless debug symbols are intentionally shared.
- `Assets/AssetBundles/`: shipped Unity asset bundles. Current required runtime
  bundles include `surface_shield`, `shuttleflame`, `shuttlepaint`, and
  `shuttlevapor`.
- `Defs/`: RimWorld XML definitions for buildings, jobs, modules, runtime
  systems, research, sounds, world objects, and transport ships.
- `Languages/`: English and Simplified Chinese translations.
- `Patches/`: XML patches and optional integration patches.
- `Textures/`: runtime textures and UI art. Source art files should stay out of
  player release zips, but are useful in a maintainer source handoff.
- `Sounds/`: runtime audio assets.
- `Source/`: C# source and `Source/CMC_Shuttle_Extension.csproj`.
- `Shaders/`: shader source used by visual and asset-bundle work.
- `ShuttleFlameBundleProject/`, `ShuttlePaintBundleProject/`,
  `ShuttleVaporBundleProject/`: Unity projects for rebuilding asset bundles.
  Keep Unity-generated cache/output folders excluded.
- `Docs/`: architecture, decisions, review checklists, authoring guides, and
  performance notes. New maintainers should start here.
- `plans/`: ExecPlans and implementation history. Active feature work should
  follow the relevant plan.
- `Samples/`: sample third-party profile/runtime/UI extension code.
- `tools/`: release and content validation scripts.

## Maintainer Setup

1. Extract the handoff zip into the RimWorld Mods directory, for example:

   ```powershell
   E:\SteamLibrary\steamapps\common\RimWorld\Mods\CeleTech Arsenal - Shuttle Extension MKII
   ```

2. Make sure the folder root directly contains `About/`, `Defs/`, `Source/`,
   and `LoadFolders.xml`.

3. Enable dependencies in RimWorld:

   - Harmony (`brrainz.harmony`)
   - Odyssey (`Ludeon.RimWorld.Odyssey`)

4. Optional integrations:

   - Combat Extended loads through `LoadFolders.xml` when
     `CETeam.CombatExtended` is active.
   - CeleTech Arsenal integration is optional and controlled by conditional
     patches/load order metadata.

5. Build the DLL after source changes:

   ```powershell
   dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
   ```

   The project outputs directly to `Assemblies/`, which is what RimWorld loads.

6. Run the smallest suitable validation:

   ```powershell
   git diff --check
   dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
   powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
   ```

## Settings And Files Maintainers Commonly Change

- `About/About.xml`: update `modVersion`, dependency metadata, load order, and
  incompatibility metadata.
- `Source/CMC_Shuttle_Extension.csproj`: this is an old-style project with
  explicit `<Compile Include="..." />` entries. Add new `.cs` files here or the
  build will not compile them.
- `LoadFolders.xml`: update when adding RimWorld-version-specific folders or
  optional mod-specific load folders.
- `Defs/`: add or adjust gameplay XML definitions.
- `Languages/`: add matching translation keys when user-facing text changes.
- `Patches/` and `1.6/CombatExtended/`: update optional compatibility.
- `Assets/AssetBundles/`: replace shipped bundle files only after rebuilding
  and testing the matching Unity bundle project.
- `tools/New-ReleasePackage.ps1`: update only when player release package
  inclusion/exclusion rules change.
- `Docs/` and `plans/`: update architecture notes and ExecPlans for complex or
  risky work.

## Architecture Notes For New Maintainers

Follow `AGENTS.md` and the architecture docs before changing core behavior.
The most important boundary is the split between:

- `AssemblyState`: installed topology and static per-instance configuration.
- `ShuttleProfile`: rebuildable, derived, non-persisted capability snapshot.
- `RuntimeState`: durable live values, cooldowns, progress, and runtime system
  buckets.

UI should read through read models/read ports and write through commands.
Cargo, holders, launch transfer, rollback, restore, and recovery code are
high-risk areas and should not be casually rewritten without a dedicated plan
and manual test matrix.

## Creating A Player Install Package

After validating the source tree, create a normal player release zip with:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

Validate the resulting release zip with:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

## GitHub Handoff Option

If this snapshot becomes a GitHub repository, initialize or connect Git after
extracting the package, then commit the snapshot. Do not commit generated local
caches, release zips, `Source/bin`, `Source/obj`, Unity cache folders, `.pdb`,
or `.mdb` files.
