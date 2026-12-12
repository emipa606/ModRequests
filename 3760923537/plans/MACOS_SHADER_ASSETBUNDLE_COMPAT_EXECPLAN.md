# macOS Shader And AssetBundle Compatibility

## Purpose / Big Picture

A macOS player reported that the shuttle becomes a pink rectangle after
installing upgrades. The highest-confidence code path is the Surface Shield
hull overlay: installing and enabling a Surface Shield makes the visual comp
load a custom material and draw it across the full hull mesh, but the current
loader and draw gate do not reject an unsupported shader. Unity renders an
unsupported/error shader as magenta. This task prevents invalid custom
materials from reaching custom draw calls, selects AssetBundles by runtime
platform, makes bundle production explicit, and preserves safe visual
fallbacks without changing shield or flight gameplay.

## Scope

- Audit Surface Shield, paint, flame, and vapor custom shader paths.
- Add one shared, testable custom-material validator.
- Gate Surface Shield both before successful material caching and immediately
  before the custom hull `Graphics.DrawMesh` call.
- Apply equivalent validation to paint, flame, and vapor material caches.
- Add a shared Windows/macOS/Linux AssetBundle candidate resolver.
- Keep legacy root-bundle fallback on Windows only.
- Add low-cardinality, one-time platform/material diagnostics.
- Add explicit multi-platform Unity bundle build entry points and metadata.
- Update content/release validation and add focused automated tests.

## Non-Goals

- Do not change Surface Shield damage absorption, capacity, recharge, broken
  state, cooldowns, balance, module selection, or runtime state.
- Do not change assembly/profile contributions, `AssemblyState`,
  `ShuttleProfile`, `RuntimeState`, Scribe fields, or migration behavior.
- Do not change paint configuration data.
- Do not change flame/vapor gameplay state, launch, flight, landing, holder,
  cargo, arrival, rollback, or recovery behavior.
- Do not disable Surface Shield gameplay when custom visuals are unavailable.
- Do not rename a Windows bundle and claim it is a macOS bundle.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/SURFACE_SHIELD_BACKEND_EXECPLAN.md`
- `plans/SURFACE_SHIELD_MASK_VISUAL_FIX_EXECPLAN.md`
- `plans/SURFACE_SHIELD_ASSETBUNDLE_BUILD.md`
- `plans/SHUTTLE_PAINT_MAP_TRICOLOR_OVERLAY_EXECPLAN.md`
- `plans/SHUTTLE_FLIGHT_VFX_DEBUG_ANCHORS_EXECPLAN.md`

## Architecture Constraints

- Custom rendering remains presentation-only.
- Runtime snapshots may carry static visual resource names, but rendering
  failures cannot mutate shield/runtime truth.
- Platform resolution returns candidate paths only and contains no
  shield/paint/flame/vapor business behavior.
- Fallbacks use RimWorld/Unity built-in materials and do not depend on the
  failed custom shader.
- Diagnostics are one-time or low-frequency and never run per-frame profilers.
- Existing dirty-worktree changes outside rendering/build/package files belong
  to the user and must be preserved.

## Root Cause Audit

### CONFIRMED_FROM_CODE

- `CT_Shuttle_SurfaceShield_I` through `_IV` (and the Mk1 compatibility Def)
  all reference `Assets/AssetBundles/surface_shield` and
  `CT_SurfaceShieldHullOverlay_Mat`.
- The runtime service selects an enabled Surface Shield module, builds a
  detached visual snapshot, and exposes its bundle/material paths and online
  status. The presentation comp requests the idle overlay once the selected
  shield is online and not broken; hit pulses can also request drawing.
- `ShuttleSurfaceShieldVisualAssetLoader` currently verifies path, bundle load,
  and non-null material only before adding the material to its success cache.
- `DrawHullMaskedShieldOverlay` currently checks material/config/host, hull
  texture, and mesh, but not `material.shader`, `shader.isSupported`, shader
  identity, or required properties before `Graphics.DrawMesh`.
- `SurfaceShieldFallbackRenderer` uses `ShaderDatabase.Transparent` materials
  and can operate independently of the custom Surface Shield shader. It safely
  returns when fallback material, texture, or mesh is unavailable.
- Paint already checks non-null shader, `shader.isSupported`, expected shader
  name, and required properties. It does not yet share the common validator.
- Flame and vapor check material presence/properties but do not check the
  expected shader name or `shader.isSupported`.
- Paint, flame, and vapor Unity build scripts hard-code
  `BuildTarget.StandaloneWindows64`.
- Surface Shield has shader source and build notes but no dedicated,
  reproducible Unity project/build entry in the repository.
- Shield, paint, flame, and vapor loaders currently include legacy root bundle
  candidates without checking runtime platform, so macOS/Linux can attempt the
  Windows-built files.

### HIGH_CONFIDENCE_HYPOTHESIS

- Installing/enabling Surface Shield is the reported upgrade trigger. A
  Windows-built bundle material can load far enough on macOS to expose an
  unsupported/error shader, and drawing it over the full hull mesh produces
  the reported pink rectangle.
- Flame/vapor have the same compatibility gap but would normally affect flight
  effects rather than turn the landed shuttle body into a rectangle.
- Paint is a less likely trigger because its material cache already rejects
  unsupported shaders before map drawing.

### RUNTIME_NOT_VERIFIED

- The reporter's exact installed upgrade and `Player.log` are not available.
- The current environment has not run RimWorld on macOS/Metal or Apple silicon.
- Until actual platform bundles are built, inspected, and tested, shader
  compilation success on Metal/OpenGLCore cannot be claimed.

## Touched Files

- `plans/MACOS_SHADER_ASSETBUNDLE_COMPAT_EXECPLAN.md`: active execution record.
- `Source/Rendering/CustomShaders/*`: shared validator, contracts, diagnostics,
  and platform bundle candidate resolution.
- `Source/Comps/ShuttleSurfaceShieldVisualAssetLoader.cs`: platform selection,
  pre-cache validation, and failure caching.
- `Source/Comps/ShieldVisual/CompModularShuttleSurfaceShieldVisual.Draw.cs`:
  final draw gate.
- `Source/Rendering/Paint/*`: shared validation and platform candidates.
- `Source/Rendering/FlightVfx/*`: flame validation/platform candidates.
- `Source/Rendering/FlightVfx/Vapor/*`: vapor validation/platform candidates.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes only.
- `ShuttlePaintBundleProject/Assets/ShuttlePaint/Editor/*`: explicit platform
  builds for paint and the reproducible Surface Shield build entry.
- `ShuttleFlameBundleProject/Assets/ShuttleFlame/Editor/*`: explicit platform
  builds.
- `ShuttleVaporBundleProject/Assets/ShuttleVapor/Editor/*`: explicit platform
  builds.
- `Assets/AssetBundles/README.md`: platform layout and metadata contract.
- `tools/ShaderCompatibilityTests/*`: dependency-free focused test harness.
- `tools/Sync-ShaderWorkspace.ps1`: cache-free synchronization into the local
  `D:\Document\Rimworld\Shader` authoring workspace.
- `tools/Build-MacOSShaderBundles.ps1`: serialized Unity batch build and
  metadata/hash verification for all four macOS bundles.
- `tools/Test-ShuttleModContent.ps1`: platform bundle/metadata validation.
- `tools/New-ReleasePackage.ps1`: required platform artifact validation.

Update this list if implementation differs.

## Migration / Save-Load Risk

No save/load risk. This task does not change Scribe labels, persisted fields,
Def names, XML gameplay values, runtime state buckets, holder records,
skyfaller/world-object payloads, or migration behavior. The existing Surface
Shield visual bundle path remains the authored legacy/base path and is expanded
into platform candidates only inside the presentation loader.

## Platform Directory Design

Preferred runtime files:

```text
Assets/AssetBundles/windows/<bundle>
Assets/AssetBundles/macos/<bundle>
Assets/AssetBundles/linux/<bundle>
```

The same platform child-directory rule applies to existing optional
`1.6/AssetBundles` and `AssetBundles` roots. Candidate policy:

- Windows: platform child first, then existing legacy root file.
- macOS: macOS child only; never assume a legacy root bundle is compatible.
- Linux: Linux child only; never assume a legacy root bundle is compatible.
- Unknown/editor platforms: no custom bundle candidates.

Covered bundle names are `surface_shield`, `shuttlepaint`, `shuttleflame`, and
`shuttlevapor`.

## Fallback Rules

- Invalid Surface Shield material: cache a stable failure, skip custom draw,
  and continue to existing built-in Transparent fallback idle/pulse rendering.
- Invalid paint material: skip the custom overlay/preview and retain existing
  base texture behavior.
- Invalid flame material: use the existing procedural placeholder flame.
- Invalid vapor material: safely skip the custom vapor layer.
- Missing/corrupt/platform-incompatible bundle follows the same visual-only
  fallback behavior and never changes gameplay state.

## Diagnostics

One-time diagnostics identify:

- `Application.platform`
- `SystemInfo.graphicsDeviceType`
- `SystemInfo.graphicsDeviceName`
- `SystemInfo.graphicsShaderLevel`
- `Application.unityVersion`
- visual path (`surface-shield`, `paint`, `flame`, `vapor`)
- selected relative bundle candidate
- bundle load success/failure
- material asset and shader names
- `shader.isSupported`
- stable validation reason code
- custom-rendering or fallback outcome

Reason codes remain low-cardinality: `valid`, `material-null`, `bad-material`,
`shader-null`, `shader-unsupported`, `unexpected-shader`, and
`missing-property`.

## Implementation Plan / Milestones

### Milestone 1: Shared Validation And Hotfix

- Add an injectable material probe seam and a shared validator.
- Add Surface Shield pre-cache and pre-draw gates.
- Integrate paint without changing its valid behavior.
- Add equivalent flame/vapor gates.
- Verification: focused validator tests, source build, and static custom draw
  review.

### Milestone 2: Platform Bundle Resolution

- Add pure platform candidate generation and existence selection.
- Map Unity runtime platforms to Windows/macOS/Linux.
- Route all four loaders through it while preserving existing path hardening.
- Verification: focused platform resolver tests including Windows-only legacy
  fallback.

### Milestone 3: Reproducible Bundle Builds

- Replace active-target/Windows-only build entry points with explicit Windows,
  macOS, optional Linux, and all-platform methods.
- Emit each artifact into the matching platform directory.
- Generate sidecar metadata with bundle, target, Unity version, expected
  assets, and SHA-256.
- Add a reproducible Surface Shield build entry using the root shader source.
- Never synthesize missing platform output by copying another platform.

### Milestone 4: Release Validation And Documentation

- Require Windows/macOS platform bundles and metadata for release handoff.
- Validate names, targets, hashes, expected assets, and package contents.
- Confirm Unity project cache/output folders remain excluded.
- Update AssetBundle/build documentation.

### Milestone 5: Verification And Handoff

- Run focused tests, build, content validation, release dry-run/package/zip
  validation, and static searches.
- Record actual bundle build results and hashes without claiming unavailable
  platform tests.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet run --project tools\ShaderCompatibilityTests\ShaderCompatibilityTests.csproj
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

Unity batch-mode build commands will be recorded after installed platform
modules are discovered.

## Automated Test Coverage

- Validator: null material, `BaseContent.BadMat` equivalent, null shader,
  unsupported shader, unexpected name, missing required property, valid input.
- Platform resolver: Windows/macOS/Linux/unknown, platform file present/missing,
  Windows legacy fallback, and macOS/Linux legacy rejection.
- Static integration checks: Surface Shield has both cache and draw gates;
  flame/vapor cannot cache invalid custom materials; all bundle loaders use the
  shared resolver.

## Manual Test Matrix

- [ ] No Surface Shield installed.
- [ ] Surface Shield I installed.
- [ ] Surface Shield II installed.
- [ ] Surface Shield III installed.
- [ ] Surface Shield IV installed.
- [ ] Shield online/offline.
- [ ] Shield receives a hit.
- [ ] Shield breaks.
- [ ] Shield recharges and recovers.
- [ ] Shield removed.
- [ ] Save and reload with installed shield.
- [ ] macOS bundle present.
- [ ] macOS bundle missing.
- [ ] macOS bundle corrupt.
- [ ] Paint enabled, disabled, and all three colors changed.
- [ ] Launch flame.
- [ ] Landing flame.
- [ ] Vapor rendering.
- [ ] Windows visuals have no regression.
- [ ] macOS no longer displays a pink shuttle rectangle.
- [ ] Linux missing-bundle path safely falls back.

No holder/cargo/launch behavior is changed; flight tests above validate only
visual overlays and must not be interpreted as launch transaction tests.

## Release Acceptance Criteria

- Unsupported/null/unexpected custom shader never reaches its custom
  `Graphics.DrawMesh` path.
- Invalid Surface Shield material enters the existing fallback.
- Failed materials are not cached as success; load/log attempts are bounded.
- Paint valid behavior is preserved.
- Flame/vapor invalid materials safely fall back or skip.
- Windows can use platform output and legacy root fallback.
- macOS/Linux never default to legacy Windows bundles.
- Gameplay and save/load state are unchanged.
- Build, focused tests, content validation, and release validation pass for
  artifacts actually produced.
- No macOS artifact or runtime verification is fabricated.

## Progress

- [x] 2026-07-11: Read task attachment, repository rules, architecture docs,
  relevant rendering plans, project file, and package/validation scripts.
- [x] 2026-07-11: Completed the initial code/resource root-cause audit.
- [x] 2026-07-11: Milestone 1 shared validation and fail-safe custom draw gates
  completed for Surface Shield, paint, flame, and vapor.
- [x] 2026-07-11: Milestone 2 runtime platform resolution completed; macOS and
  Linux do not attempt legacy Windows bundles.
- [x] 2026-07-11: Milestone 3 explicit Windows/macOS/Linux build entry points,
  sidecar metadata, and a reproducible Surface Shield builder completed.
- [x] 2026-07-11: Synchronized the three cache-free Unity authoring projects
  into `D:\Document\Rimworld\Shader` without deleting the repository copies.
- [x] 2026-07-11: Installed the official signed Unity 2022.3.35f1 Mac Build
  Support (Mono) module into the existing local Editor.
- [x] 2026-07-11: Built and validated all four `StandaloneOSX` bundles:
  `surface_shield`, `shuttlepaint`, `shuttleflame`, and `shuttlevapor`.
- [x] 2026-07-11: Milestone 4 content and release validation now require the
  complete macOS bundle/metadata set.
- [x] 2026-07-11: Milestone 5 automated verification and release zip handoff
  completed.
- [ ] Real macOS/Metal runtime verification by a player remains pending.

## Surprises & Discoveries

- The working tree already contains extensive unrelated user changes. This
  task must use narrow patches and targeted diffs, especially for the already
  modified main `.csproj` and generated DLL.
- Paint already contains the strongest material validation of the four paths;
  the shared validator should preserve rather than redesign it.
- Surface Shield fallback is already independent of the custom bundle and is
  suitable for the compatibility hotfix.
- Unity 2022.3.35f1 was installed outside the Hub at
  `D:\Software\Unity 2022.3.35f1`; only Windows support was initially present.
- The first batch attempt launched four GUI-subsystem Unity processes without
  waiting, causing the two Paint-project methods to contend for one project.
  The build helper now uses `Start-Process -Wait` and runs all builds strictly
  serially.

## Decision Log

- Keep the XML Surface Shield bundle path as a base/legacy path and derive the
  platform child candidate in presentation code. This avoids gameplay Def or
  save migration changes.
- Validate both after bundle material load and immediately before custom draw.
  The duplicated gate is deliberate defense in depth; validation logic itself
  remains shared.
- Keep custom bundle compatibility fail-closed on unknown platforms.
- Treat Linux as a supported path contract even if a Linux bundle cannot be
  built in the current Unity installation.
- Relocated Unity projects resolve their mod output through
  `CELETECH_SHUTTLE_MOD_ROOT`; the historical project-parent fallback remains
  for repository-local builds.
- Keep repository Unity projects until the relocated copies have produced a
  verified release. Synchronizing to D: is non-destructive and excludes
  `Library`, `Temp`, `Logs`, `obj`, `BuildOutput`, and `UserSettings`.
- macOS bundle files and metadata are release-required. A test release cannot
  silently ship Windows-only custom shaders.

## Verification

- PASS: Unity 2022.3.35f1 compiled all four AssetBundles for
  `BuildTarget.StandaloneOSX`; build logs contain no shader compilation error.
- PASS: focused compatibility executable, 31 assertions.
- PASS: Release build, 0 warnings and 0 errors.
- PASS: `git diff --check` (line-ending warnings only; no whitespace error).
- PASS: content validation, 167 XML files, 193 texture references, 0 failures.
- PASS: Windows shader files/metadata validated: 8.
- PASS: macOS shader files/metadata validated: 8.
- PASS: release dry-run, 371 files.
- PASS: release zip validation, 398 entries and all 19 required runtime paths.
- NOT RUN: RimWorld on macOS/Metal or Apple silicon.

## Outcome / Handoff

- Current state: runtime material validation, platform selection, relocated
  build workflow, OSX artifacts, release requirements, and package validation
  are complete.
- Release package:
  `release/CeleTech Arsenal - Shuttle Extension.zip`.
- OSX SHA-256 values are recorded in
  `Assets/AssetBundles/macos/*.metadata.json` and validated before packaging.
- Remaining risk: the reporter trigger and Metal runtime output still need a
  real macOS player test and `Player.log`. Unsupported/corrupt materials now
  fail to safe built-in visual fallbacks instead of reaching the custom draw.
