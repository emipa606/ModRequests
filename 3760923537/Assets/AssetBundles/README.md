# Platform Shader AssetBundles

Custom shader bundles are platform-specific. Runtime lookup uses:

```text
Assets/AssetBundles/windows/<bundle>
Assets/AssetBundles/macos/<bundle>
Assets/AssetBundles/linux/<bundle>
```

The Unity authoring projects may be synchronized to the local workspace
`D:\Document\Rimworld\Shader` with:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Sync-ShaderWorkspace.ps1
```

The synchronized projects intentionally omit Unity cache/output folders. Set
`CELETECH_SHUTTLE_MOD_ROOT` (the build helper does this automatically) so a
relocated project copies its output back into this mod rather than assuming
that the Unity project parent directory is the mod root.

Build all required macOS bundles with Unity 2022.3.35f1 plus Mac Build Support:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Build-MacOSShaderBundles.ps1 `
  -ShaderWorkspaceRoot "D:\Document\Rimworld\Shader" `
  -ModRoot "<absolute path to this mod>"
```

The helper discovers the standard Unity Hub location and this workstation's
`D:\Software\Unity 2022.3.35f1` installation. Other installations can pass
`-UnityPath` or set `CELETECH_UNITY_PATH`.

Bundle names are:

```text
surface_shield
shuttlepaint
shuttleflame
shuttlevapor
```

Windows may fall back to the legacy root files in this directory. macOS and
Linux never treat those legacy Windows-built files as compatible. If a
platform bundle is absent, the mod uses its built-in visual fallback or skips
the optional effect; gameplay state is unchanged.

Every platform bundle must have a sibling `<bundle>.metadata.json` containing
the bundle name, exact Unity `BuildTarget`, Unity version, expected material
assets, and SHA-256. Do not copy or rename one platform's artifact into another
platform directory.

## Surface Shield

Build `surface_shield` through the explicit platform entry in
`ShuttlePaintBundleProject`.

Expected runtime path:

```text
Assets/AssetBundles/<platform>/surface_shield
```

The bundle must contain a material asset named:

```text
CT_SurfaceShieldHullOverlay_Mat
```

That material must use shader:

```text
CeleTech/SurfaceShieldHullOverlay
```

The shader/material must expose:

```text
_HullTex
_SurfaceMaskTex
_NoiseTex
_ShieldStrength
_GameTick
_HitCount
_BaseAlpha
_EdgeGlowAlpha
_EdgeDetectScale
_EdgeSampleOffset
```

This README is not the bundle. `dotnet build` does not generate Unity
AssetBundles.

## Shuttle Paint AssetBundle

Copy the Unity-built `shuttlepaint` AssetBundle file into one of the supported
runtime locations.

Supported roots are retained, but each non-Windows platform requires its own
platform child directory. Windows checks platform files first and then the
legacy root files:

```text
1.6/AssetBundles/<platform>/shuttlepaint
AssetBundles/<platform>/shuttlepaint
Assets/AssetBundles/<platform>/shuttlepaint
```

The bundle must contain a material asset named:

```text
CT_ShuttlePaintOverlay
```

That material must use shader:

```text
Map/CMC_ShuttlePaint_RGBMask
```

The shader/material must expose:

```text
_MainTex
_PaintMaskTex
_PrimaryColor
_SecondaryColor
_AccentColor
_OverlayAlpha
_PreviewOpaque
_PreviewBackgroundColor
```
