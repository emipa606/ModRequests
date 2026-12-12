param(
    [switch]$Package,
    [string]$OutputDirectory = "release",
    [string]$PackageName = "CeleTech Arsenal - Shuttle Extension",
    [string]$ManifestPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$outputRoot = Join-Path $repoRoot $OutputDirectory
if ([string]::IsNullOrWhiteSpace($ManifestPath))
{
    $ManifestPath = Join-Path $outputRoot "release-manifest.txt"
}
elseif (-not [System.IO.Path]::IsPathRooted($ManifestPath))
{
    $ManifestPath = Join-Path $repoRoot $ManifestPath
}

$requiredAssemblies = @(
    "Assemblies/CeleTech_Shuttle.dll",
    "Assemblies/CeleTech_Shuttle_Integrations.dll",
    "Assemblies/CeleTech_Shuttle_ParticleLance.dll"
)
$requiredConditionalAssemblies = @(
    "1.6/CombatExtended/Assemblies/CeleTech_Shuttle_CombatExtended.dll"
)
$requiredConditionalRuntimeAssets = @(
    "1.6/CombatExtended/Defs/ShuttleWeaponRuntimeGuns_CE.xml"
)
$requiredSurfaceShieldBundle = "Assets/AssetBundles/surface_shield"
$shaderBundleNames = @(
    "surface_shield",
    "shuttlepaint",
    "shuttleflame",
    "shuttlevapor"
)
$requiredWindowsShaderAssets = @()
$requiredMacOSShaderAssets = @()
foreach ($bundleName in $shaderBundleNames)
{
    $requiredWindowsShaderAssets += "Assets/AssetBundles/windows/$bundleName"
    $requiredWindowsShaderAssets += "Assets/AssetBundles/windows/$bundleName.metadata.json"
    $requiredMacOSShaderAssets += "Assets/AssetBundles/macos/$bundleName"
    $requiredMacOSShaderAssets += "Assets/AssetBundles/macos/$bundleName.metadata.json"
}
$requiredRuntimeAssets = $requiredAssemblies +
    $requiredConditionalAssemblies +
    $requiredConditionalRuntimeAssets +
    @($requiredSurfaceShieldBundle) +
    $requiredWindowsShaderAssets +
    $requiredMacOSShaderAssets
$releaseRoots = @(
    "About",
    "LoadFolders.xml",
    "1.6",
    "Defs",
    "Languages",
    "Patches",
    "Textures",
    "Sounds",
    "Assets",
    "README.md"
) + $requiredAssemblies

$excludedReleasePathPatterns = @(
    "^\.git/",
    "^\.vscode/",
    "^\.VSCodeCounter/",
    "^Source/",
    "^Docs/",
    "^Backup/",
    "^Assets/.*\.md$",
    "^Textures/.*/Backup/",
    "^Textures/.*/Temp/",
    "^Textures/.*/Redraw/",
    "(^|/)bin/",
    "(^|/)obj/",
    "^RimWorld Source Code/",
    "^Decompiled/",
    "^DevReference/",
    "^_DevReference/",
    "^release/",
    "^tools/",
    "^1\.6/CombatExtended/Assemblies/CT_Shuttle_WeaponCE_RuntimeProbe\.dll$"
)

$excludedFilePatterns = @(
    "\.pdb$",
    "\.mdb$",
    "\.zip$",
    "\.m$",
    "\.psd$",
    "\.xcf$",
    "\.kra$",
    "\.ase$",
    "\.aseprite$",
    "\.blend$",
    "\.clip$",
    "\.csproj$",
    "\.sln$",
    "\.user$"
)

function Get-ReleaseRelativePath
{
    param([string]$FullName)

    $rootWithSeparator = $repoRoot.TrimEnd(
        [System.IO.Path]::DirectorySeparatorChar,
        [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar

    return $FullName.Substring($rootWithSeparator.Length).Replace("\", "/")
}

function Test-ReleaseFileAllowed
{
    param([string]$RelativePath)

    return [string]::IsNullOrEmpty((Get-ReleaseForbiddenReason $RelativePath))
}

function Get-ReleaseForbiddenReason
{
    param([string]$RelativePath)

    foreach ($pattern in $excludedReleasePathPatterns)
    {
        if ($RelativePath -match $pattern)
        {
            return "forbidden path pattern '$pattern'"
        }
    }

    foreach ($pattern in $excludedFilePatterns)
    {
        if ($RelativePath -match $pattern)
        {
            return "forbidden file pattern '$pattern'"
        }
    }

    if ($RelativePath -match "^Assemblies/")
    {
        if (-not ($requiredAssemblies -contains $RelativePath))
        {
            return "unexpected Assemblies file; only required runtime DLLs are allowed"
        }
    }

    return $null
}

function Assert-RequiredReleaseEntry
{
    param(
        [object[]]$Entries,
        [string]$RelativePath
    )

    if (-not ($Entries | Where-Object { $_.RelativePath -eq $RelativePath }))
    {
        throw "Release manifest did not include required runtime asset: $RelativePath"
    }
}

function Assert-StagedReleasePackage
{
    param([string]$PackageRoot)

    if (-not (Test-Path -LiteralPath $PackageRoot -PathType Container))
    {
        throw "Staged package root is missing: $PackageRoot"
    }

    $stagedFiles = @(Get-ChildItem -LiteralPath $PackageRoot -Recurse -File)
    foreach ($file in $stagedFiles)
    {
        $relativePath = $file.FullName.Substring(
            $PackageRoot.TrimEnd(
                [System.IO.Path]::DirectorySeparatorChar,
                [System.IO.Path]::AltDirectorySeparatorChar).Length + 1).Replace("\", "/")
        $forbiddenReason = Get-ReleaseForbiddenReason $relativePath
        if (-not [string]::IsNullOrEmpty($forbiddenReason))
        {
            throw "Forbidden file in staged release package: $relativePath ($forbiddenReason)"
        }
    }

    $requiredStagedPaths = $requiredRuntimeAssets

    foreach ($requiredPath in $requiredStagedPaths)
    {
        $absoluteRequiredPath = Join-Path $PackageRoot ($requiredPath.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $absoluteRequiredPath -PathType Leaf))
        {
            throw "Required runtime asset missing from staged release package: $requiredPath"
        }
    }
}

function Assert-ShaderBundleMetadata
{
    param(
        [string]$PlatformDirectory,
        [string]$ExpectedBuildTarget,
        [bool]$Required
    )

    $platformRoot = Join-Path $repoRoot ("Assets/AssetBundles/" + $PlatformDirectory)
    $existingCount = 0
    foreach ($bundleName in $shaderBundleNames)
    {
        foreach ($suffix in @("", ".metadata.json"))
        {
            if (Test-Path -LiteralPath (Join-Path $platformRoot ($bundleName + $suffix)) -PathType Leaf)
            {
                $existingCount++
            }
        }
    }

    $expectedCount = $shaderBundleNames.Count * 2
    if ($existingCount -eq 0 -and -not $Required)
    {
        Write-Warning ("Platform shader bundles not built and will use runtime fallback: " +
            $PlatformDirectory + " status=NOT_BUILT_IN_CURRENT_ENVIRONMENT")
        return
    }

    if ($existingCount -ne $expectedCount)
    {
        throw "Platform shader bundle set is incomplete: platform=$PlatformDirectory expectedFiles=$expectedCount actualFiles=$existingCount"
    }

    foreach ($bundleName in $shaderBundleNames)
    {
        $bundlePath = Join-Path $platformRoot $bundleName
        $metadataPath = $bundlePath + ".metadata.json"
        $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($metadata.bundle -ne $bundleName)
        {
            throw "Shader bundle metadata name mismatch: expected=$bundleName actual=$($metadata.bundle)"
        }

        if ($metadata.buildTarget -ne $ExpectedBuildTarget)
        {
            throw "Shader bundle metadata target mismatch: bundle=$bundleName expected=$ExpectedBuildTarget actual=$($metadata.buildTarget)"
        }

        if ($null -eq $metadata.expectedAssets -or @($metadata.expectedAssets).Count -eq 0)
        {
            throw "Shader bundle metadata expectedAssets is empty: bundle=$bundleName"
        }

        $actualHash = (Get-FileHash -LiteralPath $bundlePath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actualHash -ne ([string]$metadata.sha256).ToLowerInvariant())
        {
            throw "Shader bundle metadata hash mismatch: platform=$PlatformDirectory bundle=$bundleName"
        }
    }

    Write-Host "Validated platform shader bundles: platform=$PlatformDirectory files=$expectedCount"
}

function Copy-ReleaseFile
{
    param(
        [string]$SourcePath,
        [string]$RelativePath,
        [string]$StageRoot
    )

    $destination = Join-Path $StageRoot ($RelativePath.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
    $destinationDirectory = Split-Path -Parent $destination
    if (-not (Test-Path -LiteralPath $destinationDirectory))
    {
        New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null
    }

    Copy-Item -LiteralPath $SourcePath -Destination $destination -Force
}

foreach ($requiredAssembly in $requiredAssemblies)
{
    $requiredAssemblyPath = Join-Path $repoRoot ($requiredAssembly.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
    if (-not (Test-Path -LiteralPath $requiredAssemblyPath -PathType Leaf))
    {
        throw "Required release assembly is missing: $requiredAssembly"
    }
}

Assert-ShaderBundleMetadata -PlatformDirectory "windows" -ExpectedBuildTarget "StandaloneWindows64" -Required $true
Assert-ShaderBundleMetadata -PlatformDirectory "macos" -ExpectedBuildTarget "StandaloneOSX" -Required $true
Assert-ShaderBundleMetadata -PlatformDirectory "linux" -ExpectedBuildTarget "StandaloneLinux64" -Required $false

$unexpectedAssemblyDlls = @()
$assembliesRoot = Join-Path $repoRoot "Assemblies"
if (Test-Path -LiteralPath $assembliesRoot -PathType Container)
{
    $unexpectedAssemblyDlls = @(Get-ChildItem -LiteralPath $assembliesRoot -Recurse -File -Filter "*.dll" |
        Where-Object { -not ($requiredAssemblies -contains (Get-ReleaseRelativePath $_.FullName)) } |
        ForEach-Object { Get-ReleaseRelativePath $_.FullName })
}

if ($unexpectedAssemblyDlls.Count -gt 0)
{
    throw ("Unexpected active DLL(s) under Assemblies: " + ($unexpectedAssemblyDlls -join ", "))
}

$manifestEntries = New-Object System.Collections.Generic.List[object]
foreach ($root in $releaseRoots)
{
    $absoluteRoot = Join-Path $repoRoot ($root.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
    if (-not (Test-Path -LiteralPath $absoluteRoot))
    {
        continue
    }

    $items = @()
    if (Test-Path -LiteralPath $absoluteRoot -PathType Container)
    {
        $items = Get-ChildItem -LiteralPath $absoluteRoot -Recurse -File
    }
    else
    {
        $items = @(Get-Item -LiteralPath $absoluteRoot)
    }

    foreach ($item in $items)
    {
        $relativePath = Get-ReleaseRelativePath $item.FullName
        if (Test-ReleaseFileAllowed $relativePath)
        {
            $manifestEntries.Add([PSCustomObject]@{
                RelativePath = $relativePath
                FullName = $item.FullName
            })
        }
    }
}

$manifestEntries = $manifestEntries | Sort-Object RelativePath -Unique
foreach ($requiredAssembly in $requiredAssemblies)
{
    if (-not ($manifestEntries | Where-Object { $_.RelativePath -eq $requiredAssembly }))
    {
        throw "Release manifest did not include required assembly: $requiredAssembly"
    }
}
foreach ($requiredRuntimeAsset in $requiredRuntimeAssets)
{
    Assert-RequiredReleaseEntry -Entries $manifestEntries -RelativePath $requiredRuntimeAsset
}

if (-not (Test-Path -LiteralPath $outputRoot))
{
    New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
}

$manifestDirectory = Split-Path -Parent $ManifestPath
if (-not (Test-Path -LiteralPath $manifestDirectory))
{
    New-Item -ItemType Directory -Path $manifestDirectory -Force | Out-Null
}

$mode = if ($Package) { "package" } else { "dry-run" }
$manifestLines = New-Object System.Collections.Generic.List[string]
$manifestLines.Add("# CeleTech Arsenal - Shuttle Extension release manifest")
$manifestLines.Add("# Generated: " + (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK"))
$manifestLines.Add("# Mode: $mode")
$manifestLines.Add("# Required DLLs retained: " + (($requiredAssemblies + $requiredConditionalAssemblies) -join ", "))
$manifestLines.Add("# Exclusion rules are defined in tools/New-ReleasePackage.ps1")
$manifestLines.Add("")
foreach ($entry in $manifestEntries)
{
    $manifestLines.Add($entry.RelativePath)
}

Set-Content -LiteralPath $ManifestPath -Value $manifestLines -Encoding UTF8
Write-Host "Release manifest written: $ManifestPath"
Write-Host "Release file count: $($manifestEntries.Count)"

if ($Package)
{
    $stageRoot = Join-Path $outputRoot "_stage"
    $packageRoot = Join-Path $stageRoot $PackageName
    $resolvedOutputRoot = (Resolve-Path -LiteralPath $outputRoot).Path
    $stageParent = Split-Path -Parent $stageRoot
    if (-not ([string]::Equals($stageParent, $resolvedOutputRoot, [System.StringComparison]::OrdinalIgnoreCase)))
    {
        throw "Refusing to clean unexpected staging directory: $stageRoot"
    }

    if (Test-Path -LiteralPath $stageRoot)
    {
        Remove-Item -LiteralPath $stageRoot -Recurse -Force
    }

    New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null
    foreach ($entry in $manifestEntries)
    {
        Copy-ReleaseFile -SourcePath $entry.FullName -RelativePath $entry.RelativePath -StageRoot $packageRoot
    }

    Assert-StagedReleasePackage -PackageRoot $packageRoot

    $zipPath = Join-Path $outputRoot ($PackageName + ".zip")
    if (Test-Path -LiteralPath $zipPath)
    {
        Remove-Item -LiteralPath $zipPath -Force
    }

    Compress-Archive -LiteralPath $packageRoot -DestinationPath $zipPath -Force
    Remove-Item -LiteralPath $stageRoot -Recurse -Force
    Write-Host "Release package written: $zipPath"
}
else
{
    Write-Host "Dry run only. Re-run with -Package to create the zip."
}
