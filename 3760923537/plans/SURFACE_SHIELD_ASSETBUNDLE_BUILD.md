# Surface Shield AssetBundle Build

## Purpose

Build the minimal Unity AssetBundle that lets
`CT_Shuttle_SurfaceShield_Mk1` use the hull-hugging Surface Shield overlay
shader at runtime.

The root shader remains the source of truth. The repository now contains a
reproducible Surface Shield build entry in `ShuttlePaintBundleProject`; it
synchronizes the current root shader into a generated Unity asset folder before
building an explicit target.

## Unity Project

Use a Unity version compatible with the current RimWorld release target. For
RimWorld 1.6, create or open a small Unity asset project that matches the
Unity version used by that RimWorld branch as closely as possible.

Import this shader source into the Unity project:

```text
Shaders/CT_SurfaceShieldHullOverlay.shader
```

The shader name inside the file is:

```text
CeleTech/SurfaceShieldHullOverlay
```

## Material

Create a material asset with this exact asset name:

```text
CT_SurfaceShieldHullOverlay_Mat
```

Set its shader to:

```text
CeleTech/SurfaceShieldHullOverlay
```

Recommended material defaults:

| Property | Suggested value |
| --- | --- |
| `_ShieldColor` | white-cyan / electric cyan, for example `(0.24, 0.88, 1.0, 1.0)` |
| `_SurfaceMaskTex` | leave unassigned or any placeholder; RimWorld sets it at runtime |
| `_AlphaThreshold` | `0.1` |
| `_BaseAlpha` | `0.04` |
| `_EdgeGlowAlpha` | `0.72` |
| `_EdgeDetectScale` | `16.0` |
| `_EdgeSampleOffset` | `8.0` |
| `_EdgePulseStrength` | `0.35` |

The material may keep the remaining shader defaults. The RimWorld comp sets
runtime properties such as `_HullTex`, `_SurfaceMaskTex`, `_NoiseTex`,
`_ShieldStrength`, `_GameTick`, `_Hit0` through `_Hit3`, `_BaseAlpha`,
`_EdgeGlowAlpha`, `_SweepAlpha`, `_LowShieldFlicker`, `_EdgeDetectScale`,
`_EdgeSampleOffset`, and `_EdgePulseStrength` through a
`MaterialPropertyBlock`.

Before building, confirm the material inspector shows shader:

```text
CeleTech/SurfaceShieldHullOverlay
```

## AssetBundle

Assign the material asset to this bundle name:

```text
surface_shield
```

Build the AssetBundle for an explicit target and copy the generated bundle and
metadata into the matching mod-relative platform directory:

```text
Assets/AssetBundles/windows/surface_shield
Assets/AssetBundles/macos/surface_shield
Assets/AssetBundles/linux/surface_shield
```

Create the `Assets/AssetBundles` directory if it does not exist. A README may
exist in that directory, but the game only loads the actual file named
`surface_shield`.

Do not use an absolute local path in XML. The loader resolves relative bundle
paths from the mod root by matching `About/About.xml` packageId:

```text
TOT.CeleTech.ShuttleExtension
```

## XML Wiring

`CT_Shuttle_SurfaceShield_Mk1` should use:

```xml
<surfaceShaderBundlePath>Assets/AssetBundles/surface_shield</surfaceShaderBundlePath>
<surfaceMaterialAssetName>CT_SurfaceShieldHullOverlay_Mat</surfaceMaterialAssetName>
```

If the AssetBundle or material has not been generated yet, RimWorld should keep
using the fallback Surface Shield visuals. Missing resources must not affect
Surface Shield damage absorption or other gameplay.

## In-Game Verification

After copying or replacing the bundle, enter the game and use these DevMode
gizmos on the shuttle:

```text
[DEV] Reset shield material loader cache
[DEV] Log hull edge shader state
```

Expected successful log fields:

```text
bundleExists=True
materialLoaded=True
materialShader=CeleTech/SurfaceShieldHullOverlay
hasHullTexProperty=True
hasSurfaceMaskTexProperty=True
hasShieldStrengthProperty=True
hasEdgeDetectScaleProperty=True
hasEdgeGlowAlphaProperty=True
hasHitCountProperty=True
```

If `bundleExists=False`, the bundle file is missing at the resolved path. If
`materialLoaded=False`, the bundle exists but failed to load or does not contain
`CT_SurfaceShieldHullOverlay_Mat`. If the material loads but any required
property is `False`, rebuild the bundle from the latest shader source.

## Unity Editor Build Entry

Use the checked-in editor class:

```text
ShuttlePaintBundleProject/Assets/ShuttlePaint/Editor/BuildSurfaceShieldBundle.cs
```

Batch methods are:

```text
BuildSurfaceShieldBundle.BuildWindows
BuildSurfaceShieldBundle.BuildMacOS
BuildSurfaceShieldBundle.BuildLinux
BuildSurfaceShieldBundle.BuildAll
```

## Current Status

Windows output has been rebuilt from the latest shader source with Unity
2022.3.35f1. macOS and Linux output still require their Unity platform support
modules and must not be synthesized from the Windows bundle. The bundle files
are not produced by `dotnet build`.

## Progress

- 2026-05-07: Hardened the Surface Shield AssetBundle loader path resolver. The
  loader now rejects blank paths, absolute paths, parent-directory traversal,
  and paths outside `Assets/AssetBundles/`, then resolves accepted paths through
  `Path.GetFullPath` against the mod root.
- 2026-05-07: Added one-time warning support to the shared shuttle logger and
  routed Surface Shield invalid path, missing bundle, mod-root, and
  AssetBundle reflection/load failures through one-time warning keys.
- 2026-05-07: Moved the mod package id and Surface Shield bundle path prefix
  into shared constants used by the loader.
- 2026-06-17: Added the dedicated `_SurfaceMaskTex` shader property contract.
  Runtime code sets this from `surfaceMaskTexturePath` with a hull-texture
  fallback.
- 2026-07-11: Added explicit Windows/macOS/Linux build entry points, platform
  output directories, SHA-256 metadata, and root-shader synchronization.

## Verification

- 2026-05-07: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-07: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 0 failures. The validation confirmed XML parsing, duplicate keyed
  translations, and required runtime assets including
  `Assets/AssetBundles/surface_shield`.
- 2026-05-07: Static review confirmed the loader uses `Path.IsPathRooted`,
  rejects `..`, enforces the `Assets/AssetBundles/` prefix, and verifies the
  full resolved path remains inside the mod root before any `File.Exists` or
  `File.ReadAllBytes` call can run.

## Decision Log

- Def-authored AssetBundle paths are treated as untrusted mod-relative input.
  Absolute paths and traversal are rejected even if they would otherwise point
  to a readable file.
- Surface Shield AssetBundle loading remains optional. Invalid or missing
  bundles fail gracefully and preserve the existing fallback visual behavior.
- AssetBundle path warnings are logged once per distinct failure key to avoid
  repeated draw/tick log spam.
- `_SurfaceMaskTex` is a runtime property, not an AssetBundle path. The module
  XML owns the texture path and the presentation comp pushes the loaded texture
  into the material property block.

## Outcome

- Valid XML paths such as `Assets/AssetBundles/surface_shield` still resolve
  from the mod root.
- Defs or patches can no longer make the Surface Shield loader read outside the
  mod directory through absolute paths or `..` traversal.
- Missing or invalid bundles now produce clear one-time warnings instead of
  repeated disk probes or silent unsafe fallback attempts.
