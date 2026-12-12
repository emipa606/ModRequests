[CmdletBinding()]
param(
    [string]$DestinationRoot = "D:\Document\Rimworld\Shader"
)

$ErrorActionPreference = "Stop"
$repoRoot = Split-Path -Parent $PSScriptRoot
$projectNames = @(
    "ShuttlePaintBundleProject",
    "ShuttleFlameBundleProject",
    "ShuttleVaporBundleProject"
)
$sourceDirectories = @(
    "Assets",
    "Packages",
    "ProjectSettings"
)

New-Item -ItemType Directory -Path $DestinationRoot -Force | Out-Null

foreach ($projectName in $projectNames)
{
    $sourceProject = Join-Path $repoRoot $projectName
    $destinationProject = Join-Path $DestinationRoot $projectName
    if (-not (Test-Path -LiteralPath $sourceProject -PathType Container))
    {
        throw "Shader Unity project is missing: $sourceProject"
    }

    New-Item -ItemType Directory -Path $destinationProject -Force | Out-Null
    foreach ($sourceDirectoryName in $sourceDirectories)
    {
        $sourceDirectory = Join-Path $sourceProject $sourceDirectoryName
        if (-not (Test-Path -LiteralPath $sourceDirectory -PathType Container))
        {
            throw "Required Unity project source directory is missing: $sourceDirectory"
        }

        Copy-Item -LiteralPath $sourceDirectory -Destination $destinationProject -Recurse -Force
    }
}

$sharedShadersDestination = Join-Path $DestinationRoot "SharedShaders"
New-Item -ItemType Directory -Path $sharedShadersDestination -Force | Out-Null
Get-ChildItem -LiteralPath (Join-Path $repoRoot "Shaders") -File |
    Copy-Item -Destination $sharedShadersDestination -Force

Copy-Item -LiteralPath (Join-Path $PSScriptRoot "Build-MacOSShaderBundles.ps1") `
    -Destination (Join-Path $DestinationRoot "Build-MacOSShaderBundles.ps1") `
    -Force

Write-Host "Shader workspace synchronized: $DestinationRoot"
Write-Host "Unity cache/output folders were intentionally not copied."

