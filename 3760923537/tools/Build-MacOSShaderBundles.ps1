[CmdletBinding()]
param(
    [string]$UnityPath,
    [string]$ShaderWorkspaceRoot = "D:\Document\Rimworld\Shader",
    [string]$ModRoot
)

$ErrorActionPreference = "Stop"
$expectedUnityVersion = "2022.3.35f1"
$bundleNames = @(
    "surface_shield",
    "shuttlepaint",
    "shuttleflame",
    "shuttlevapor"
)

if ([string]::IsNullOrWhiteSpace($ModRoot))
{
    $candidateRepoRoot = Split-Path -Parent $PSScriptRoot
    if (Test-Path -LiteralPath (Join-Path $candidateRepoRoot "About") -PathType Container)
    {
        $ModRoot = $candidateRepoRoot
    }
    else
    {
        throw "ModRoot is required when this script is run outside the mod repository."
    }
}

if ([string]::IsNullOrWhiteSpace($UnityPath))
{
    $unityCandidates = @(
        $env:CELETECH_UNITY_PATH,
        (Join-Path ${env:ProgramFiles} "Unity\Hub\Editor\$expectedUnityVersion\Editor\Unity.exe"),
        "D:\Software\Unity $expectedUnityVersion\Editor\Unity.exe"
    )
    $UnityPath = $unityCandidates |
        Where-Object {
            -not [string]::IsNullOrWhiteSpace($_) -and
            (Test-Path -LiteralPath $_ -PathType Leaf)
        } |
        Select-Object -First 1
}

if (-not (Test-Path -LiteralPath $UnityPath -PathType Leaf))
{
    throw "Unity $expectedUnityVersion was not found: $UnityPath"
}

$projectVersionFiles = @(
    "ShuttlePaintBundleProject\ProjectSettings\ProjectVersion.txt",
    "ShuttleFlameBundleProject\ProjectSettings\ProjectVersion.txt",
    "ShuttleVaporBundleProject\ProjectSettings\ProjectVersion.txt"
)
foreach ($relativeVersionFile in $projectVersionFiles)
{
    $versionFile = Join-Path $ShaderWorkspaceRoot $relativeVersionFile
    if (-not (Test-Path -LiteralPath $versionFile -PathType Leaf))
    {
        throw "Relocated Unity project is incomplete: $versionFile"
    }

    $versionText = Get-Content -LiteralPath $versionFile -Raw
    if ($versionText -notmatch [regex]::Escape($expectedUnityVersion))
    {
        throw "Unexpected Unity project version in $versionFile; expected $expectedUnityVersion"
    }
}

$env:CELETECH_SHUTTLE_MOD_ROOT = [System.IO.Path]::GetFullPath($ModRoot)
$logRoot = Join-Path $ShaderWorkspaceRoot "BuildLogs"
New-Item -ItemType Directory -Path $logRoot -Force | Out-Null

function Invoke-ShaderBundleBuild
{
    param(
        [string]$ProjectName,
        [string]$ExecuteMethod,
        [string]$LogName
    )

    $projectPath = Join-Path $ShaderWorkspaceRoot $ProjectName
    $logPath = Join-Path $logRoot $LogName
    Write-Host "Building macOS shader bundle: method=$ExecuteMethod project=$projectPath"
    $argumentString = '-batchmode -quit -projectPath "{0}" -executeMethod "{1}" -logFile "{2}"' -f `
        $projectPath,
        $ExecuteMethod,
        $logPath
    $process = Start-Process `
        -FilePath $UnityPath `
        -ArgumentList $argumentString `
        -Wait `
        -PassThru `
        -WindowStyle Hidden
    if ($process.ExitCode -ne 0)
    {
        throw "Unity AssetBundle build failed: method=$ExecuteMethod exitCode=$($process.ExitCode) log=$logPath"
    }
}

Invoke-ShaderBundleBuild `
    -ProjectName "ShuttlePaintBundleProject" `
    -ExecuteMethod "BuildShuttlePaintBundle.BuildMacOS" `
    -LogName "shuttlepaint-macos.log"
Invoke-ShaderBundleBuild `
    -ProjectName "ShuttlePaintBundleProject" `
    -ExecuteMethod "BuildSurfaceShieldBundle.BuildMacOS" `
    -LogName "surface-shield-macos.log"
Invoke-ShaderBundleBuild `
    -ProjectName "ShuttleFlameBundleProject" `
    -ExecuteMethod "BuildShuttleFlameBundle.BuildMacOS" `
    -LogName "shuttleflame-macos.log"
Invoke-ShaderBundleBuild `
    -ProjectName "ShuttleVaporBundleProject" `
    -ExecuteMethod "BuildShuttleVaporBundle.BuildMacOS" `
    -LogName "shuttlevapor-macos.log"

$macOSBundleRoot = Join-Path $env:CELETECH_SHUTTLE_MOD_ROOT "Assets\AssetBundles\macos"
foreach ($bundleName in $bundleNames)
{
    $bundlePath = Join-Path $macOSBundleRoot $bundleName
    $metadataPath = $bundlePath + ".metadata.json"
    if (-not (Test-Path -LiteralPath $bundlePath -PathType Leaf) -or
        -not (Test-Path -LiteralPath $metadataPath -PathType Leaf))
    {
        throw "macOS shader bundle output is incomplete: $bundleName"
    }

    $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($metadata.bundle -ne $bundleName -or $metadata.buildTarget -ne "StandaloneOSX")
    {
        throw "macOS shader bundle metadata is invalid: $metadataPath"
    }

    $actualHash = (Get-FileHash -LiteralPath $bundlePath -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne ([string]$metadata.sha256).ToLowerInvariant())
    {
        throw "macOS shader bundle hash mismatch: $bundleName"
    }
}

Write-Host "PASS all macOS shader bundles built and validated: $($bundleNames.Count)"
