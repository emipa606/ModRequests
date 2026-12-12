# REL-02 Package Artifact And Clean Install Verification

## Purpose / Big Picture

Generate the actual player-facing release package from the current working tree and verify the generated artifact itself. This pass checks the zip contents, clean extracted mod root shape, package metadata, release contamination, and V2/Legacy forbidden references without changing gameplay, UI, balance, cargo, holder transfer, or launch behavior.

## Scope

- Rebuild the Release assembly.
- Generate the actual release zip with the existing release package script.
- Inspect the zip artifact, not only the source tree.
- Extract the zip into a clean temporary folder and verify RimWorld mod-root shape.
- Run package contamination validation against both the zip and extracted package.
- Record the artifact path, file counts, checks, and remaining watchpoints.

## Non-Goals

- No gameplay code changes.
- No UI layout or style changes.
- No balance/tuning changes.
- No launch, cargo, holder transfer, rollback, or recovery changes.
- No V2, LegacyBridge, fallback UI, manager, superclass, or global service work.
- No package script change unless the artifact verification fails.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `plans/REL_01_RELEASE_READINESS_PACKAGING_CLOSEOUT.md`
- User-provided PR scope: `REL-02: Package Artifact And Clean Install Verification`

## Architecture Constraints

- This pass is package/documentation verification only.
- No state-layer, command, UI, bridge, cargo, holder transfer, or launch boundaries are touched.
- Conditional Combat Extended content must stay under `1.6/CombatExtended` and be activated through `LoadFolders.xml`.

## Touched Files

- `plans/REL_02_PACKAGE_ARTIFACT_CLEAN_INSTALL_VERIFICATION.md`: artifact verification record.

Generated but ignored by git:

- `release/CeleTech Arsenal - Shuttle Extension.zip`: actual release artifact.
- `release/release-manifest.txt`: generated release manifest.

Pre-existing unrelated dirty files remained in the worktree and were not reverted or normalized.

## Migration / Save-Load Risk

No save/load risk. This pass did not change any source, Def, Scribe, runtime state, holder, cargo, or launch data. The Release rebuild regenerated the existing assembly output.

## Implementation Plan / Milestones

### Milestone 1

- Action: Run initial status and inspect release/test script capabilities.
- Verification: `git status --short`, script grep.

### Milestone 2

- Action: Rebuild Release and generate actual package artifact.
- Verification: Release Rebuild output and package command output.

### Milestone 3

- Action: Verify zip artifact includes and excludes.
- Verification: `tar -tf` include/exclude checks.

### Milestone 4

- Action: Extract zip to a clean temp folder and validate package root.
- Verification: extracted root checks and package XML parse.

### Milestone 5

- Action: Run content/release contamination validation and forbidden reference checks.
- Verification: validation commands in this plan.

## Verification Commands

```powershell
git status --short
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -c Release -t:Rebuild
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
tar -tf "release\CeleTech Arsenal - Shuttle Extension.zip"
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "C:\Users\16933\AppData\Local\Temp\CeleTech_Shuttle_REL02_clean_20260607_202509\CeleTech Arsenal - Shuttle Extension"
```

```powershell
git diff --check
```

```powershell
rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source
rg "Source\\UI\\V2|UI\\V2" Source\CMC_Shuttle_Extension.csproj
rg "Open.*V2|V2Modal|ToLegacyV2Page" Source
rg "ProfileDirtyReason|MarkProfileDirty" Source\UI
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Manual RimWorld smoke was not rerun by Codex. The maintainer had already run RC smoke before this artifact verification pass.

## Progress

- [x] Ran initial `git status --short` and confirmed many unrelated dirty files already existed.
- [x] Inspected `tools/New-ReleasePackage.ps1` and `tools/Test-ShuttleModContent.ps1`.
- [x] Confirmed `release/` and `.pdb` exclusions are covered by `.gitignore`.
- [x] Rebuilt Release assembly.
- [x] Generated actual release zip.
- [x] Verified required zip includes.
- [x] Verified forbidden zip entries had no matches.
- [x] Extracted zip to a clean temporary folder.
- [x] Verified clean extracted package root shape and file count.
- [x] Ran package XML parse against extracted package.
- [x] Ran source content validation plus release contamination checks against zip and extracted directory.
- [x] Ran `git diff --check` and forbidden V2/Legacy/profile dirty checks.

## Surprises & Discoveries

- `Compress-Archive` creates directory entries in the zip, so the release contamination validator scanned 320 zip entries while the package contains 296 files.
- The extracted package file count matches the release manifest file count: 296.
- `tools\Test-ShuttleModContent.ps1 -ReleasePath` validates source-root XML/Def/texture/keyed content and release contamination for the supplied zip/directory. It is not a full package-rooted XML/Def parser, so this pass also ran a direct XML parse over the extracted package.
- A concurrent ZipFile-based include check produced a false missing result while approval timed out; `tar -tf` verified the actual zip paths correctly.

## Decision Log

- Use the existing default `release/` output folder because it is the package script convention and is ignored by git.
- Do not modify `tools/New-ReleasePackage.ps1`; the generated artifact passed include/exclude and clean extraction checks.
- Keep the generated zip as an ignored local artifact for maintainer handoff, not as a tracked repository change.
- Do not rerun manual RimWorld smoke in Codex; rely on the maintainer-reported RC smoke for this packaging-only pass.

## Artifact Verification

- Build command: `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release -t:Rebuild`
- Build result: passed, 0 warnings, 0 errors.
- Package command: `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package`
- Artifact path: `release/CeleTech Arsenal - Shuttle Extension.zip`
- Manifest path: `release/release-manifest.txt`
- Release manifest file count: 296.
- Extracted package file count: 296.
- Release contamination zip entries scanned: 320.

Required includes verified in the zip:

- `CeleTech Arsenal - Shuttle Extension/About/About.xml`
- `CeleTech Arsenal - Shuttle Extension/LoadFolders.xml`
- `CeleTech Arsenal - Shuttle Extension/Assemblies/CeleTech_Shuttle.dll`
- `CeleTech Arsenal - Shuttle Extension/Defs/`
- `CeleTech Arsenal - Shuttle Extension/Languages/English/`
- `CeleTech Arsenal - Shuttle Extension/Languages/ChineseSimplified/`
- `CeleTech Arsenal - Shuttle Extension/1.6/CombatExtended/Defs/ShuttleWeaponProjectiles_CE.xml`
- `CeleTech Arsenal - Shuttle Extension/1.6/CombatExtended/Patches/ShuttleWeapons_CE.xml`
- `CeleTech Arsenal - Shuttle Extension/Textures/`
- `CeleTech Arsenal - Shuttle Extension/Sounds/`
- `CeleTech Arsenal - Shuttle Extension/Assets/`

Forbidden entries check:

- No matches for `.pdb`, `.mdb`, `Source.zip`, `Source/`, `Docs/`, `plans/`, `tools/`, `.git/`, `.vs/`, `.vscode/`, `bin/`, `obj/`, `.csproj`, `.sln`, or `.user`.

## Clean Install Verification

- Extract path: `C:\Users\16933\AppData\Local\Temp\CeleTech_Shuttle_REL02_clean_20260607_202509`
- Package root: `C:\Users\16933\AppData\Local\Temp\CeleTech_Shuttle_REL02_clean_20260607_202509\CeleTech Arsenal - Shuttle Extension`
- Required root entries found: `About`, `Assemblies`, `Defs`, `Languages`, `1.6`, `LoadFolders.xml`, `README.md`.
- Extracted file count: 296.
- Forbidden extracted file count: 0.
- Package XML parse: 152 XML files parsed, 0 failures.

## Metadata And Dependency Sanity

Packaged `About/About.xml`:

- Mod name: `CeleTech Arsenal - Shuttle Extension`
- Authors: `LongRange`, `ling neng guan tou` in UTF-8 package XML as Chinese characters.
- Supported version: `1.6`
- Package ID: `LongRange.CeleTech.ShuttleExtension`
- Mod version: `0.9.1`
- Dependencies: Odyssey and Harmony.
- Load after: RimWorld, Royalty, Biotech, Odyssey, Combat Extended, CeleTech Arsenal.

Packaged `LoadFolders.xml`:

- `v1.6` includes conditional `1.6/CombatExtended` when `CETeam.CombatExtended` is active.
- Root `/` content is loaded for 1.6.

Packaged metadata/README stale wording check:

- No matches for `V2`, `V3`, `Legacy`, `LegacyBridge`, `fallback`, `UI.V2`, or `ShuttleControlV2`.

## Validation Results

- `tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"`: passed, failures 0; release entries scanned 320.
- `tools\Test-ShuttleModContent.ps1 -ReleasePath "<clean extracted package root>"`: passed, failures 0; release entries scanned 296.
- `git diff --check`: passed with only existing CRLF normalization warnings.
- `rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source`: no matches.
- `rg "Source\\UI\\V2|UI\\V2" Source\CMC_Shuttle_Extension.csproj`: no matches.
- `rg "Open.*V2|V2Modal|ToLegacyV2Page" Source`: no matches.
- `rg "ProfileDirtyReason|MarkProfileDirty" Source\UI`: no matches.

## Outcome / Handoff

- Current state: package artifact verification complete.
- Package script fix: none required.
- Changed files for REL-02: this plan document only.
- Generated artifact: `release/CeleTech Arsenal - Shuttle Extension.zip`.
- Remaining risks: manual RimWorld smoke was not rerun by Codex; existing unrelated dirty worktree changes still need careful staging/review; `Test-ShuttleModContent.ps1` is not fully package-rooted for XML/Def/texture validation, though direct package XML parse and release contamination checks passed.
- Next step: maintainer can use the generated zip for release handoff, or regenerate it with the same package command after final staging.
