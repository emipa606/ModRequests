param(
    [string]$OutputDirectory = "release",
    [string]$PackageName,
    [string]$ManifestPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$outputRoot = Join-Path $repoRoot $OutputDirectory
if ([string]::IsNullOrWhiteSpace($PackageName))
{
    $PackageName = "CeleTech_Shuttle_MKII_current_source_handoff_" + (Get-Date).ToString("yyyyMMdd")
}

if ([string]::IsNullOrWhiteSpace($ManifestPath))
{
    $ManifestPath = Join-Path $outputRoot "handoff-manifest.txt"
}
elseif (-not [System.IO.Path]::IsPathRooted($ManifestPath))
{
    $ManifestPath = Join-Path $repoRoot $ManifestPath
}

$handoffRoots = @(
    ".gitignore",
    "AGENTS.md",
    "PLANS.md",
    "README.md",
    "LoadFolders.xml",
    "About",
    "1.6",
    "Assemblies",
    "Assets",
    "Defs",
    "Docs",
    "Languages",
    "Patches",
    "Samples",
    "Shaders",
    "ShuttleFlameBundleProject",
    "ShuttlePaintBundleProject",
    "ShuttleVaporBundleProject",
    "Sounds",
    "Source",
    "Textures",
    "plans",
    "tools"
)

$excludedPathPatterns = @(
    "^\.git/",
    "^\.vscode/",
    "^\.VSCodeCounter/",
    "^\.vs/",
    "^Source/\.vs/",
    "^release/",
    "^Backup/",
    "^Docs/Backup/",
    "^RimWorld Source Code/",
    "^Decompiled/",
    "^DevReference/",
    "^_DevReference/",
    "(^|/)bin/",
    "(^|/)obj/",
    "(^|/)__pycache__/",
    "(^|/)BuildOutput/",
    "(^|/)Library/",
    "(^|/)Logs/",
    "(^|/)Temp/",
    "(^|/)UserSettings/"
)

$excludedFilePatterns = @(
    "\.pdb$",
    "\.mdb$",
    "\.zip$",
    "\.suo$",
    "\.vsidx$"
)

function Get-HandoffRelativePath
{
    param([string]$FullName)

    $rootWithSeparator = $repoRoot.TrimEnd(
        [System.IO.Path]::DirectorySeparatorChar,
        [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar

    return $FullName.Substring($rootWithSeparator.Length).Replace("\", "/")
}

function Get-HandoffForbiddenReason
{
    param([string]$RelativePath)

    foreach ($pattern in $excludedPathPatterns)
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

    return $null
}

function Copy-HandoffFile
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

$entries = New-Object System.Collections.Generic.List[object]
foreach ($root in $handoffRoots)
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
        $relativePath = Get-HandoffRelativePath $item.FullName
        $forbiddenReason = Get-HandoffForbiddenReason $relativePath
        if ([string]::IsNullOrEmpty($forbiddenReason))
        {
            $entries.Add([PSCustomObject]@{
                RelativePath = $relativePath
                FullName = $item.FullName
            })
        }
    }
}

$entries = $entries | Sort-Object RelativePath -Unique

if (-not ($entries | Where-Object { $_.RelativePath -eq "Assemblies/CeleTech_Shuttle.dll" }))
{
    throw "Handoff package did not include required runtime DLL: Assemblies/CeleTech_Shuttle.dll"
}

if (-not ($entries | Where-Object { $_.RelativePath -eq "Docs/HANDOFF_CURRENT_VERSION.md" }))
{
    throw "Handoff package did not include Docs/HANDOFF_CURRENT_VERSION.md"
}

if (-not (Test-Path -LiteralPath $outputRoot))
{
    New-Item -ItemType Directory -Path $outputRoot -Force | Out-Null
}

$stageRoot = Join-Path $outputRoot "_handoff_stage"
$packageRoot = Join-Path $stageRoot $PackageName
$zipPath = Join-Path $outputRoot ($PackageName + ".zip")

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

if (Test-Path -LiteralPath $zipPath)
{
    Remove-Item -LiteralPath $zipPath -Force
}

New-Item -ItemType Directory -Path $packageRoot -Force | Out-Null
foreach ($entry in $entries)
{
    Copy-HandoffFile -SourcePath $entry.FullName -RelativePath $entry.RelativePath -StageRoot $packageRoot
}

$manifestLines = New-Object System.Collections.Generic.List[string]
$manifestLines.Add("# CeleTech Arsenal - Shuttle Extension source handoff manifest")
$manifestLines.Add("# Generated: " + (Get-Date).ToString("yyyy-MM-ddTHH:mm:ssK"))
$manifestLines.Add("# Package: $PackageName")
$manifestLines.Add("# Exclusion rules are defined in tools/New-HandoffPackage.ps1")
$manifestLines.Add("")
foreach ($entry in $entries)
{
    $manifestLines.Add($entry.RelativePath)
}

$manifestDirectory = Split-Path -Parent $ManifestPath
if (-not (Test-Path -LiteralPath $manifestDirectory))
{
    New-Item -ItemType Directory -Path $manifestDirectory -Force | Out-Null
}

Set-Content -LiteralPath $ManifestPath -Value $manifestLines -Encoding UTF8
Set-Content -LiteralPath (Join-Path $packageRoot "_HANDOFF_PACKAGE_MANIFEST.txt") -Value $manifestLines -Encoding UTF8

Compress-Archive -LiteralPath $packageRoot -DestinationPath $zipPath -Force
Remove-Item -LiteralPath $stageRoot -Recurse -Force

Write-Host "Handoff manifest written: $ManifestPath"
Write-Host "Handoff file count: $($entries.Count)"
Write-Host "Handoff package written: $zipPath"
