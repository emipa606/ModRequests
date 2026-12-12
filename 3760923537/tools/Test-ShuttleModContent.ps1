param(
    [string]$ReleasePath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot "..")).Path
$failures = New-Object System.Collections.Generic.List[string]
$xmlFilesScanned = 0
$defIdentityFilesScanned = 0
$defIdentityNodesScanned = 0
$textureReferencesScanned = 0
$englishKeysScanned = 0
$chineseKeysScanned = 0
$shaderBundleNames = @(
    "surface_shield",
    "shuttlepaint",
    "shuttleflame",
    "shuttlevapor"
)
$requiredReleaseRuntimePaths = @(
    "Assemblies/CeleTech_Shuttle.dll",
    "Assemblies/CeleTech_Shuttle_Integrations.dll",
    "Assemblies/CeleTech_Shuttle_ParticleLance.dll",
    "1.6/CombatExtended/Assemblies/CeleTech_Shuttle_CombatExtended.dll",
    "1.6/CombatExtended/Defs/ShuttleWeaponRuntimeGuns_CE.xml",
    "Assets/AssetBundles/surface_shield"
)
foreach ($bundleName in $shaderBundleNames)
{
    $requiredReleaseRuntimePaths += "Assets/AssetBundles/windows/$bundleName"
    $requiredReleaseRuntimePaths += "Assets/AssetBundles/windows/$bundleName.metadata.json"
    $requiredReleaseRuntimePaths += "Assets/AssetBundles/macos/$bundleName"
    $requiredReleaseRuntimePaths += "Assets/AssetBundles/macos/$bundleName.metadata.json"
}

function Add-Failure
{
    param([string]$Message)

    $failures.Add($Message)
}

function Get-RepoRelativePath
{
    param([string]$FullName)

    $rootWithSeparator = $repoRoot.TrimEnd(
        [System.IO.Path]::DirectorySeparatorChar,
        [System.IO.Path]::AltDirectorySeparatorChar) + [System.IO.Path]::DirectorySeparatorChar

    if ($FullName.StartsWith($rootWithSeparator, [System.StringComparison]::OrdinalIgnoreCase))
    {
        return $FullName.Substring($rootWithSeparator.Length).Replace("\", "/")
    }

    return $FullName.Replace("\", "/")
}

function Get-ChildXmlFiles
{
    param([string[]]$RelativeRoots)

    $files = @()
    foreach ($relativeRoot in $RelativeRoots)
    {
        $root = Join-Path $repoRoot $relativeRoot
        if (-not (Test-Path -LiteralPath $root))
        {
            Add-Failure "XML root is missing: $relativeRoot"
            continue
        }

        $files += Get-ChildItem -LiteralPath $root -Recurse -File -Filter "*.xml"
    }

    return @($files | Sort-Object FullName -Unique)
}

function Test-XmlParse
{
    Write-Host "== XML Parse Validation =="

    $xmlRoots = @("About", "Defs", "Patches", "Languages", "1.6")
    $xmlFiles = Get-ChildXmlFiles $xmlRoots
    foreach ($file in $xmlFiles)
    {
        try
        {
            $document = New-Object System.Xml.XmlDocument
            $document.PreserveWhitespace = $true
            $document.Load($file.FullName)
            $script:xmlFilesScanned++
        }
        catch
        {
            Add-Failure ("XML parse failed: " + (Get-RepoRelativePath $file.FullName) + " :: " + $_.Exception.Message)
        }
    }

    if ($failures.Count -eq 0)
    {
        Write-Host "PASS XML files parsed: $xmlFilesScanned"
    }
    else
    {
        Write-Host "FAIL XML parse validation completed with failures."
    }
}

function Test-KeyedDuplicates
{
    param(
        [string]$LanguageName,
        [string]$RelativeRoot
    )

    Write-Host "== $LanguageName Keyed Duplicate Validation =="

    $root = Join-Path $repoRoot $RelativeRoot
    if (-not (Test-Path -LiteralPath $root))
    {
        Add-Failure "$LanguageName Keyed root is missing: $RelativeRoot"
        Write-Host "FAIL $LanguageName Keyed root missing."
        return
    }

    $seen = @{}
    $duplicateCount = 0
    $files = @(Get-ChildItem -LiteralPath $root -Recurse -File -Filter "*.xml" | Sort-Object FullName)
    foreach ($file in $files)
    {
        try
        {
            $document = New-Object System.Xml.XmlDocument
            $document.Load($file.FullName)
        }
        catch
        {
            Add-Failure ("$LanguageName Keyed XML parse failed: " + (Get-RepoRelativePath $file.FullName) + " :: " + $_.Exception.Message)
            continue
        }

        if ($document.DocumentElement -eq $null)
        {
            continue
        }

        foreach ($node in $document.DocumentElement.ChildNodes)
        {
            if ($node.NodeType -ne [System.Xml.XmlNodeType]::Element)
            {
                continue
            }

            if ($LanguageName -eq "English")
            {
                $script:englishKeysScanned++
            }
            elseif ($LanguageName -eq "ChineseSimplified")
            {
                $script:chineseKeysScanned++
            }

            $key = $node.Name
            $relativePath = Get-RepoRelativePath $file.FullName
            if ($seen.ContainsKey($key))
            {
                $duplicateCount++
                Add-Failure ("$LanguageName duplicate keyed translation: $key first=" + $seen[$key] + " duplicate=" + $relativePath)
            }
            else
            {
                $seen[$key] = $relativePath
            }
        }
    }

    if ($duplicateCount -eq 0)
    {
        Write-Host "PASS $LanguageName keys scanned: $($seen.Count)"
    }
    else
    {
        Write-Host "FAIL $LanguageName duplicate keys found: $duplicateCount"
    }
}

function Get-DirectChildElementText
{
    param(
        [System.Xml.XmlElement]$Element,
        [string]$ChildName
    )

    foreach ($child in $Element.ChildNodes)
    {
        if ($child.NodeType -ne [System.Xml.XmlNodeType]::Element)
        {
            continue
        }

        if ($child.Name -eq $ChildName)
        {
            return $child.InnerText.Trim()
        }
    }

    return $null
}

function Test-DefIdentityConsistency
{
    Write-Host "== Def Identity Validation =="

    $defsRoot = Join-Path $repoRoot "Defs"
    if (-not (Test-Path -LiteralPath $defsRoot))
    {
        Add-Failure "Defs root is missing."
        Write-Host "FAIL Defs root missing."
        return
    }

    $files = @(Get-ChildItem -LiteralPath $defsRoot -Recurse -File -Filter "*.xml" | Sort-Object FullName)
    $defNamesByType = @{}
    $defNameValues = @{}
    $abstractNames = @{}
    $duplicateConcreteDefNameCount = 0
    $duplicateAbstractNameCount = 0
    $missingIdentityCount = 0
    $invalidThingDefNameCount = 0
    $mayRequireNodeCount = 0
    $parentNameNodeCount = 0

    foreach ($file in $files)
    {
        try
        {
            $document = New-Object System.Xml.XmlDocument
            $document.PreserveWhitespace = $true
            $document.Load($file.FullName)
            $script:defIdentityFilesScanned++
        }
        catch
        {
            Add-Failure ("Def identity XML parse failed: " + (Get-RepoRelativePath $file.FullName) + " :: " + $_.Exception.Message)
            continue
        }

        if ($document.DocumentElement -eq $null -or $document.DocumentElement.Name -ne "Defs")
        {
            continue
        }

        foreach ($node in $document.DocumentElement.ChildNodes)
        {
            if ($node.NodeType -ne [System.Xml.XmlNodeType]::Element)
            {
                continue
            }

            $script:defIdentityNodesScanned++
            $relativePath = Get-RepoRelativePath $file.FullName
            $nodeType = $node.Name
            $defName = Get-DirectChildElementText -Element $node -ChildName "defName"
            $abstractName = $node.GetAttribute("Name")
            $parentName = $node.GetAttribute("ParentName")
            $mayRequire = $node.GetAttribute("MayRequire")

            if (-not [string]::IsNullOrWhiteSpace($parentName))
            {
                $parentNameNodeCount++
            }

            if (-not [string]::IsNullOrWhiteSpace($mayRequire))
            {
                $mayRequireNodeCount++
            }

            if (-not [string]::IsNullOrWhiteSpace($defName))
            {
                if ($nodeType -eq "ThingDef" -and $defName -match "[0-9]$")
                {
                    $invalidThingDefNameCount++
                    Add-Failure ("ThingDef defName must not end with a numerical digit: defName=" + $defName + " file=" + $relativePath)
                }

                $typeScopedKey = $nodeType + "|" + $defName
                if ($defNamesByType.ContainsKey($typeScopedKey))
                {
                    $duplicateConcreteDefNameCount++
                    Add-Failure ("Duplicate concrete defName within Def type: type=" + $nodeType + " defName=" + $defName + " first=" + $defNamesByType[$typeScopedKey] + " duplicate=" + $relativePath)
                }
                else
                {
                    $defNamesByType[$typeScopedKey] = $relativePath
                }

                if ($defNameValues.ContainsKey($defName))
                {
                    $defNameValues[$defName] = $defNameValues[$defName] + 1
                }
                else
                {
                    $defNameValues[$defName] = 1
                }

                continue
            }

            if (-not [string]::IsNullOrWhiteSpace($abstractName))
            {
                $abstractKey = $nodeType + "|" + $abstractName
                if ($abstractNames.ContainsKey($abstractKey))
                {
                    $duplicateAbstractNameCount++
                    Add-Failure ("Duplicate abstract Name within Def type: type=" + $nodeType + " Name=" + $abstractName + " first=" + $abstractNames[$abstractKey] + " duplicate=" + $relativePath)
                }
                else
                {
                    $abstractNames[$abstractKey] = $relativePath
                }

                continue
            }

            $missingIdentityCount++
            Add-Failure ("Def-like node is missing defName or abstract Name: type=" + $nodeType + " file=" + $relativePath)
        }
    }

    $rawDuplicateDefNameValueCount = @($defNameValues.GetEnumerator() | Where-Object { $_.Value -gt 1 }).Count
    Write-Host "Defs XML files scanned: $defIdentityFilesScanned"
    Write-Host "Def-like nodes found: $defIdentityNodesScanned"
    Write-Host "Concrete defName identities scanned: $($defNamesByType.Count)"
    Write-Host "Abstract Name identities scanned: $($abstractNames.Count)"
    Write-Host "ParentName nodes found: $parentNameNodeCount"
    Write-Host "MayRequire nodes found: $mayRequireNodeCount"
    Write-Host "Cross-type duplicate defName values observed: $rawDuplicateDefNameValueCount"
    Write-Host "ThingDef defNames ending in a numerical digit: $invalidThingDefNameCount"

    if ($duplicateConcreteDefNameCount -eq 0 -and
        $duplicateAbstractNameCount -eq 0 -and
        $missingIdentityCount -eq 0 -and
        $invalidThingDefNameCount -eq 0)
    {
        Write-Host "PASS Def identity validation completed successfully."
    }
    else
    {
        Write-Host "FAIL Def identity validation found duplicate, missing, or invalid identities."
    }
}

function Test-RequiredRuntimeAssets
{
    Write-Host "== Required Runtime Asset Validation =="

    $requiredAssets = $requiredReleaseRuntimePaths

    $missingCount = 0
    foreach ($asset in $requiredAssets)
    {
        $absolutePath = Join-Path $repoRoot ($asset.Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        if (-not (Test-Path -LiteralPath $absolutePath -PathType Leaf))
        {
            $missingCount++
            Add-Failure "Required runtime asset is missing: $asset"
        }
    }

    if ($missingCount -eq 0)
    {
        Write-Host "PASS required runtime assets found: $($requiredAssets.Count)"
    }
    else
    {
        Write-Host "FAIL required runtime assets missing: $missingCount"
    }
}

function Test-ConditionalAssemblyReferences
{
    Write-Host "== Conditional Assembly Reference Validation =="

    $failureCountBefore = $failures.Count
    $mainAssemblyPath = Join-Path $repoRoot "Assemblies/CeleTech_Shuttle.dll"
    $particleLanceAssemblyPath = Join-Path $repoRoot "Assemblies/CeleTech_Shuttle_ParticleLance.dll"
    $ceAssemblyPath = Join-Path $repoRoot "1.6/CombatExtended/Assemblies/CeleTech_Shuttle_CombatExtended.dll"

    try
    {
        $loadFoldersPath = Join-Path $repoRoot "LoadFolders.xml"
        [xml]$loadFolders = Get-Content -LiteralPath $loadFoldersPath -Raw -Encoding UTF8
        $loadFolderEntries = @($loadFolders.loadFolders."v1.6".li)
        $baseFolderIndex = -1
        $ceFolderIndex = -1
        for ($index = 0; $index -lt $loadFolderEntries.Count; $index++)
        {
            $entry = $loadFolderEntries[$index]
            $folder = if ($entry -is [System.Xml.XmlElement])
            {
                $entry.InnerText
            }
            else
            {
                [string]$entry
            }
            if ($folder -eq "/")
            {
                $baseFolderIndex = $index
            }
            elseif ($folder -eq "1.6/CombatExtended")
            {
                $ceFolderIndex = $index
            }
        }

        if (@($loadFolderEntries | Where-Object {
                $value = if ($_ -is [System.Xml.XmlElement]) { $_.InnerText } else { [string]$_ }
                $value -eq "1.6/CelestialArsenal"
            }).Count -gt 0)
        {
            Add-Failure "The standalone particle lance must not use a Celestial conditional load folder."
        }

        if ($baseFolderIndex -lt 0 -or $ceFolderIndex -lt 0 -or $baseFolderIndex -ge $ceFolderIndex)
        {
            Add-Failure "LoadFolders.xml must load base '/' before the CE conditional folder."
        }

        $mainAssembly = [System.Reflection.Assembly]::ReflectionOnlyLoadFrom($mainAssemblyPath)
        $mainReferences = @($mainAssembly.GetReferencedAssemblies() | ForEach-Object { $_.Name })
        if ($mainReferences -contains "CombatExtended")
        {
            Add-Failure "Main shuttle assembly must not reference CombatExtended."
        }

        if ($mainReferences -contains "TOT_DLL_test")
        {
            Add-Failure "Main shuttle assembly must not reference Celestial Arsenal."
        }

        $particleLanceAssembly = [System.Reflection.Assembly]::ReflectionOnlyLoadFrom($particleLanceAssemblyPath)
        $particleLanceReferences = @($particleLanceAssembly.GetReferencedAssemblies() | ForEach-Object { $_.Name })
        if (-not ($particleLanceReferences -contains "CeleTech_Shuttle"))
        {
            Add-Failure "Standalone particle-lance assembly does not reference CeleTech_Shuttle."
        }

        if ($particleLanceReferences -contains "TOT_DLL_test")
        {
            Add-Failure "Standalone particle-lance assembly must not reference Celestial Arsenal."
        }

        $ceAssembly = [System.Reflection.Assembly]::ReflectionOnlyLoadFrom($ceAssemblyPath)
        $ceReferences = @($ceAssembly.GetReferencedAssemblies() | ForEach-Object { $_.Name })
        if (-not ($ceReferences -contains "CeleTech_Shuttle"))
        {
            Add-Failure "Conditional CE assembly does not reference CeleTech_Shuttle."
        }

        if (-not ($ceReferences -contains "CombatExtended"))
        {
            Add-Failure "Conditional CE assembly does not reference CombatExtended."
        }
    }
    catch
    {
        Add-Failure ("Conditional assembly reference inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS particle lance is standalone; base loads before CE and third-party references are isolated."
    }
    else
    {
        Write-Host "FAIL conditional assembly reference validation."
    }
}

function Test-CeRuntimeGunVerbContract
{
    Write-Host "== CE Runtime Gun Verb Contract Validation =="

    $failureCountBefore = $failures.Count
    $runtimeGunDefsPath = Join-Path $repoRoot "1.6/CombatExtended/Defs/ShuttleWeaponRuntimeGuns_CE.xml"
    $expectedVerbClass = "CeleTech.ShuttleExtension.Compatibility.CombatExtended.CeWeaponMuzzleVerb"
    $runtimeGunDefNames = @(
        "CT_Shuttle_CE_RuntimeGun_6mmPointDefense",
        "CT_Shuttle_CE_RuntimeGun_40mmCIWS"
    )

    try
    {
        $document = New-Object System.Xml.XmlDocument
        $document.Load($runtimeGunDefsPath)
        foreach ($defName in $runtimeGunDefNames)
        {
            $verbClassNode = $document.SelectSingleNode(
                "/Defs/ThingDef[defName='$defName']/verbs/li/verbClass")
            $actualVerbClass = if ($verbClassNode -ne $null)
            {
                $verbClassNode.InnerText.Trim()
            }
            else
            {
                $null
            }

            if ($actualVerbClass -ne $expectedVerbClass)
            {
                Add-Failure ("CE runtime gun must author the persistent shuttle muzzle Verb: def=" +
                    $defName + " expected=" + $expectedVerbClass + " actual=" +
                    $(if ($actualVerbClass -ne $null) { $actualVerbClass } else { "<missing>" }))
            }
        }
    }
    catch
    {
        Add-Failure ("CE runtime gun Verb contract inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS both CE runtime guns persist the authored shuttle muzzle Verb type."
    }
    else
    {
        Write-Host "FAIL CE runtime gun Verb contract validation."
    }
}

function Test-CeWeaponCutoverSourceContracts
{
    Write-Host "== CE Weapon Cutover Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $lifecyclePath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponBackendLifecycleDriver.cs"
    $compatibilityPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponCompatibilityEvaluator.cs"
    $reloadPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponReloadDriver.cs"
    $authorityReportPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponBackendAuthorityReportWriter.cs"
    $ceAmmoCommandPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponAmmoCommandDriver.cs"
    $coreAmmoCommandPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/CoreWeaponAmmoCommandDriver.cs"
    $gizmoPath = Join-Path $repoRoot "Source/UI/FireControl/Gizmo_ShuttleFireControl.cs"
    $gizmoActionsPath = Join-Path $repoRoot "Source/UI/FireControl/ShuttleFireControlGizmoActions.cs"
    $gizmoButtonDrawerPath = Join-Path $repoRoot "Source/UI/FireControl/ShuttleFireControlGizmoButtonDrawer.cs"
    $gizmoTargetBuilderPath = Join-Path $repoRoot "Source/UI/FireControl/ShuttleFireControlGizmoActionTargetBuilder.cs"
    $groupActionsPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Actions/Defense/ShuttleDefenseWeaponGroupUIActions.cs"
    $readModelBuilderPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseReadModelBuilder.cs"
    $autoLoaderProjectionPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseAutoLoaderProjection.cs"
    $defenseTextPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseText.cs"
    $settingsMenuPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponSettingsMenu.cs"
    $cardActionPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponCardActionDrawer.cs"
    $uiPaths = @(
        "Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponCardText.cs",
        "Source/UI/ShuttleControl/Pages/Defense/V3DefenseActionPanel.cs",
        "Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponSettingsMenu.cs"
    )

    try
    {
        $lifecycleSource = Get-Content -LiteralPath $lifecyclePath -Raw -Encoding UTF8
        if ($lifecycleSource -notmatch "CoreMagazineDriver" -or
            $lifecycleSource -notmatch "sourceMagazine\.GetOrCreate" -or
            $lifecycleSource -match "ShuttleWeaponReloadService")
        {
            Add-Failure "CE lifecycle must initialize the migration source without depending on the Legacy reload service."
        }

        $compatibilitySource = Get-Content -LiteralPath $compatibilityPath -Raw -Encoding UTF8
        if ($compatibilitySource -notmatch "AuthoredFailure" -or
            $compatibilitySource -notmatch "ShuttleWeaponCompatibilityReport\.Rejected")
        {
            Add-Failure "Authored CE weapon compatibility failures must block lower-priority Legacy fallback."
        }

        $reloadSource = Get-Content -LiteralPath $reloadPath -Raw -Encoding UTF8
        if ($reloadSource -notmatch "HasEnabledAmmoLoader" -or
            $reloadSource -notmatch "CargoResourceBroker")
        {
            Add-Failure "CE automatic reload must require an ammo-loader actuator and use the cargo transaction boundary."
        }

        $authorityReportSource = Get-Content -LiteralPath $authorityReportPath -Raw -Encoding UTF8
        if ($authorityReportSource -notmatch "legacyRuntimeActive" -or
            $authorityReportSource -notmatch "cutoverInvariant")
        {
            Add-Failure "CE backend diagnostics must report the Legacy-execution and cutover invariants."
        }

        foreach ($uiRelativePath in $uiPaths)
        {
            $uiSource = Get-Content -LiteralPath (Join-Path $repoRoot $uiRelativePath) -Raw -Encoding UTF8
            if ($uiSource -match "CT_Shuttle_WeaponAmmo_CEControlsAmmo")
            {
                Add-Failure "Defense ammo UI must not hide backend-routed CE reload state: $uiRelativePath"
            }
        }

        foreach ($cancelPath in @($ceAmmoCommandPath, $coreAmmoCommandPath))
        {
            $cancelSource = Get-Content -LiteralPath $cancelPath -Raw -Encoding UTF8
            if ($cancelSource -notmatch "TryCancelReload" -or
                $cancelSource -notmatch "SetAutoReloadEnabled\(false\)")
            {
                Add-Failure "Reload cancellation must disable automatic refill before clearing the request: $(Get-RepoRelativePath $cancelPath)"
            }
        }

        $gizmoSource = Get-Content -LiteralPath $gizmoPath -Raw -Encoding UTF8
        $gizmoTargetBuilderSource = Get-Content -LiteralPath $gizmoTargetBuilderPath -Raw -Encoding UTF8
        if ($gizmoSource -notmatch "GroupCancelReload" -or
            $gizmoSource -notmatch "CancelReloadAll" -or
            $gizmoTargetBuilderSource -notmatch "CanCancelReload = weapon\.CanCancelReload" -or
            $gizmoTargetBuilderSource -notmatch "MagazineCapacity = weapon\.MagazineCapacity")
        {
            Add-Failure "The map fire-control panel must toggle active Reload into Cancel and carry exact ammo/cancel state."
        }

        $groupActionsSource = Get-Content -LiteralPath $groupActionsPath -Raw -Encoding UTF8
        if ($groupActionsSource -notmatch "CancelShuttleWeaponReloadCommand" -or
            $groupActionsSource -notmatch "CT_Shuttle_Defense_GroupReloadResultFormat" -or
            $groupActionsSource -notmatch "CT_Shuttle_WeaponAmmo_AllFull" -or
            $groupActionsSource -match 'string\.Join\(", "' -or
            $groupActionsSource -match 'reloadSummary \+= " "')
        {
            Add-Failure "Group reload actions must support cancellation and localized requested/full feedback."
        }

        $settingsMenuSource = Get-Content -LiteralPath $settingsMenuPath -Raw -Encoding UTF8
        $cardActionSource = Get-Content -LiteralPath $cardActionPath -Raw -Encoding UTF8
        if ($settingsMenuSource -match "AddManualReloadOption" -or
            $settingsMenuSource -match "AddLogisticsAutoFeedOption" -or
            $settingsMenuSource -match 'label \+ " - "' -or
            $settingsMenuSource -match 'option\.Label \+ " \("' -or
            $cardActionSource -notmatch "settingsMenu\.Open\(context, weapon\)")
        {
            Add-Failure "Adaptive reload UX must expose only one automatic-reload policy through the compact-card Settings menu."
        }

        $readModelBuilderSource = Get-Content -LiteralPath $readModelBuilderPath -Raw -Encoding UTF8
        $autoLoaderProjectionSource = Get-Content -LiteralPath $autoLoaderProjectionPath -Raw -Encoding UTF8
        $defenseTextSource = Get-Content -LiteralPath $defenseTextPath -Raw -Encoding UTF8
        if ($autoLoaderProjectionSource -notmatch "ShuttleModuleType\.AmmoLoader" -or
            ($readModelBuilderSource + $autoLoaderProjectionSource) -match 'Contains\("(ammo|loader|feed|autoloader)"\)' -or
            $defenseTextSource -notmatch "CT_Shuttle_WeaponAmmo_AutoReloadColonist" -or
            $defenseTextSource -notmatch "CT_Shuttle_WeaponAmmo_AutoReloadLoaderColonist")
        {
            Add-Failure "Automatic-reload executor text must use typed ammo-loader detection and localized actor labels."
        }

        $gizmoActionsSource = Get-Content -LiteralPath $gizmoActionsPath -Raw -Encoding UTF8
        $gizmoButtonDrawerSource = Get-Content -LiteralPath $gizmoButtonDrawerPath -Raw -Encoding UTF8
        if ($gizmoActionsSource -match 'label \+ " - "' -or
            $gizmoButtonDrawerSource -match '"DisabledCommand"\.Translate\(\) \+ ": "')
        {
            Add-Failure "Recent fire-control menu and disabled-command player text must use localized formatting."
        }
    }
    catch
    {
        Add-Failure ("CE weapon cutover source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS CE cutover is fail-closed, backend-routed and visible through adaptive Defense/map reload UI."
    }
    else
    {
        Write-Host "FAIL CE weapon cutover source contract validation."
    }
}

function Test-NativeWeaponSourceContracts
{
    Write-Host "== Native Weapon Production Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $nativeRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/Backends/Native"
    $factoryPath = Join-Path $nativeRoot "NativeVerbWeaponBackendFactory.cs"
    $compatibilityPath = Join-Path $nativeRoot "NativeVerbWeaponCompatibilityEvaluator.cs"
    $muzzleInstallerPath = Join-Path $nativeRoot "NativeVerbMuzzleInstaller.cs"
    $hostPath = Join-Path $nativeRoot "NativeVerbWeaponHost.cs"
    $firePath = Join-Path $nativeRoot "NativeVerbWeaponFireDriver.cs"
    $burstPath = Join-Path $nativeRoot "NativeVerbWeaponBurstStarter.cs"
    $tickDriverPath = Join-Path $nativeRoot "NativeVerbWeaponTickDriver.cs"
    $registryPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendRegistry.cs"
    $contractsPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendContracts.cs"
    $bindingPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendBinding.cs"
    $tickReloadPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponTickReloadController.cs"
    $tickFastPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponTickFastPathPolicy.cs"
    $scanSchedulerPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponTargetScanScheduler.cs"
    $cycleControllerPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponCycleController.cs"
    $debugPath = Join-Path $nativeRoot "NativeVerbWeaponBackendDebugActions.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        $requiredNativeFiles = @(
            "NativeVerbWeaponBackendDebugActions.cs",
            "NativeVerbWeaponBackendFactory.cs",
            "NativeVerbWeaponBurstStarter.cs",
            "NativeVerbWeaponChannelDriver.cs",
            "NativeVerbWeaponCompatibilityEvaluator.cs",
            "NativeVerbWeaponFireDriver.cs",
            "NativeVerbWeaponForcedTargetEvaluator.cs",
            "NativeVerbWeaponHost.cs",
            "NativeVerbWeaponLifecycleDriver.cs",
            "NativeVerbMuzzleInstaller.cs",
            "NativeVerbWeaponPowerDemandDriver.cs",
            "NativeVerbWeaponTickDriver.cs"
        )
        foreach ($fileName in $requiredNativeFiles)
        {
            $path = Join-Path $nativeRoot $fileName
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "Native production source file is missing: $fileName"
            }
        }

        $factorySource = Get-Content -LiteralPath $factoryPath -Raw -Encoding UTF8
        if ($factorySource -match "native-cutover-pending" -or
            $factorySource -notmatch "return this\.compatibilityEvaluator\.Evaluate\(context\)" -or
            $factorySource -notmatch "new ShuttleWeaponBackendBinding" -or
            $factorySource -notmatch "report\.IsSupported \? this\.binding : null" -or
            $factorySource -match "ShuttleWeaponBurstExecutor|ShuttleWeaponVerbBinder|LegacyWeaponTickDriver|LegacyWeaponPowerDemandDriver")
        {
            Add-Failure "M3-B Native factory must expose compatibility-gated production selection and a complete binding."
        }

        $registrySource = Get-Content -LiteralPath $registryPath -Raw -Encoding UTF8
        if ($registrySource -notmatch "Register\(new NativeVerbWeaponBackendFactory\(\)\)")
        {
            Add-Failure "The shared backend Registry must include the production Native factory."
        }

        $compatibilitySource = Get-Content -LiteralPath $compatibilityPath -Raw -Encoding UTF8
        if ($compatibilitySource -notmatch "stateful-comp-adapter-required" -or
            $compatibilitySource -notmatch "verbs\.Count != 1" -or
            $compatibilitySource -notmatch "native-definition-ready" -or
            $compatibilitySource -notmatch "verbClass == typeof\(Verb_Shoot\)" -or
            $compatibilitySource -match "typeof\(Verb_Shoot\)\.IsAssignableFrom" -or
            $compatibilitySource -match "ThingMaker" -or
            $compatibilitySource -match "CombatExtended|Celestial")
        {
            Add-Failure "Native readiness must be definition-only, single-Verb and fail closed for unknown Comps."
        }

        $muzzleInstallerSource = Get-Content -LiteralPath $muzzleInstallerPath -Raw -Encoding UTF8
        if ($muzzleInstallerSource -notmatch "original\.GetType\(\) != typeof\(Verb_Shoot\)" -or
            $muzzleInstallerSource -notmatch "new Verb_ShuttleMuzzleShoot\(\)" -or
            $muzzleInstallerSource -notmatch "muzzleVerb\.verbProps = original\.verbProps" -or
            $muzzleInstallerSource -match "verbProps\.verbClass\s*=" -or
            (Get-Content -LiteralPath $muzzleInstallerPath).Count -gt 120)
        {
            Add-Failure "Native base-Verb muzzle installation must be exact, Def-neutral and size-capped."
        }

        $hostSource = Get-Content -LiteralPath $hostPath -Raw -Encoding UTF8
        $verbTrackerTickCount = ([regex]::Matches($hostSource, "\.VerbsTick\(\)")).Count
        if ($verbTrackerTickCount -ne 1 -or
            $hostSource -match "ThingWithComps\.Tick|\.CompTick\(")
        {
            Add-Failure "Native hidden-gun lifecycle must expose exactly one VerbTracker tick and no blanket Thing/Comp tick."
        }

        $fireSource = Get-Content -LiteralPath $firePath -Raw -Encoding UTF8
        if ($fireSource -notmatch "TryStartReservedCast" -or
            $fireSource -match "AmmoForRuntimeOnly|Reload|CargoResourceBroker|ThingOwner")
        {
            Add-Failure "Native fire must require caller reservation and must not own magazine/reload/cargo mutation."
        }

        $burstSource = Get-Content -LiteralPath $burstPath -Raw -Encoding UTF8
        if ($burstSource -notmatch "coreMagazine\.TryReserveFireCycle" -or
            $burstSource -notmatch "TryStartReservedCast" -or
            $burstSource -notmatch "coreMagazine\.TryRestoreFireCycleReservation" -or
            $burstSource -match "AddLoadedAmmo" -or
            $burstSource -match "CargoResourceBroker|ThingOwner")
        {
            Add-Failure "Native burst coordination must reserve/refund through the core magazine seam without owning cargo."
        }

        $tickDriverSource = Get-Content -LiteralPath $tickDriverPath -Raw -Encoding UTF8
        $tickReloadSource = Get-Content -LiteralPath $tickReloadPath -Raw -Encoding UTF8
        $cycleControllerSource = Get-Content -LiteralPath $cycleControllerPath -Raw -Encoding UTF8
        if ($tickDriverSource -notmatch "this\.cycleHost\.TickVerbs\(context\)" -or
            $tickDriverSource -notmatch "this\.cycleController\.Advance" -or
            $tickReloadSource -notmatch "ShuttleWeaponAutomaticReloadExecutor" -or
            $cycleControllerSource -notmatch "IShuttleWeaponBurstStarter")
        {
            Add-Failure "Native tick must coordinate focused reload/cycle collaborators through selected host and burst seams."
        }

        $contractsSource = Get-Content -LiteralPath $contractsPath -Raw -Encoding UTF8
        if ($contractsSource -notmatch "interface IShuttleWeaponFireDriver" -or
            $contractsSource -notmatch "interface IShuttleWeaponChannelDriver" -or
            $contractsSource -notmatch "interface IShuttleWeaponCycleHost" -or
            $contractsSource -notmatch "interface IShuttleWeaponBurstStarter" -or
            $contractsSource -notmatch "TryStartReservedCast")
        {
            Add-Failure "Shared backend contracts must expose focused fire and stable-channel facets."
        }

        $bindingSource = Get-Content -LiteralPath $bindingPath -Raw -Encoding UTF8
        if ($bindingSource -notmatch "IShuttleWeaponFireDriver fireDriver" -or
            $bindingSource -notmatch "IShuttleWeaponChannelDriver channelDriver" -or
            $bindingSource -notmatch "this\.FireDriver = fireDriver" -or
            $bindingSource -notmatch "this\.ChannelDriver = channelDriver")
        {
            Add-Failure "The production backend binding must carry the Native fire and stable-channel facets."
        }

        $debugSource = Get-Content -LiteralPath $debugPath -Raw -Encoding UTF8
        if ($debugSource -match "productionSelection=false" -or
            $debugSource -notmatch "legacyRuntimeActive" -or
            $debugSource -notmatch "cutoverInvariant")
        {
            Add-Failure "Native diagnostics must report production resolution and actual selected-shuttle cutover state."
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        foreach ($fileName in $requiredNativeFiles)
        {
            if ($projectSource -notmatch [regex]::Escape("Backends\Native\" + $fileName))
            {
                Add-Failure "Main project is missing Native compile include: $fileName"
            }
        }
    }
    catch
    {
        Add-Failure ("Native production source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS Native production selection/cycle/host/fire/channel source contracts are present."
    }
    else
    {
        Write-Host "FAIL Native weapon production source contract validation."
    }
}

function Test-CelestialWeaponM6SourceContracts
{
    Write-Host "== Standalone Particle-Lance M6 Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $root = Join-Path $repoRoot "Source/Compatibility/CelestialArsenal/Production"
    $factoryPath = Join-Path $root "CelestialSustainLaserBackendFactory.cs"
    $evaluatorPath = Join-Path $root "CelestialSustainLaserCompatibilityEvaluator.cs"
    $verbPath = Join-Path $root "Verb_ShuttleCelestialSustainLaser.cs"
    $hostPath = Join-Path $root "CelestialSustainLaserHost.cs"
    $bindingCachePath = Join-Path $root "CelestialSustainLaserBindingCache.cs"
    $tickDriverPath = Join-Path $root "CelestialSustainLaserTickDriver.cs"
    $tickDiagnosticsPath = Join-Path $root "CelestialSustainLaserTickDiagnostics.cs"
    $beamEffectsPath = Join-Path $root "CelestialSustainLaserBeamEffects.cs"
    $sustainDebugPath = Join-Path $root "CelestialSustainLaserDebugAction.cs"
    $runtimeDebugPath = Join-Path $root "CelestialSustainLaserRuntimeDebugAction.cs"
    $registrarPath = Join-Path $root "CelestialWeaponBackendRegistrar.cs"
    $dataCompPath = Join-Path $root "ShuttleSustainLaserDataComp.cs"
    $projectPath = Join-Path $root "CT_Shuttle_ParticleLance.csproj"
    $defPath = Join-Path $repoRoot "Defs/ModularShuttle/Modules/Modules_ParticleLance.xml"
    $mainAssemblyInfoPath = Join-Path $repoRoot "Source/Properties/AssemblyInfo.cs"

    try
    {
        $requiredFiles = @(
            "AssemblyInfo.cs",
            "CelestialSustainLaserBackendFactory.cs",
            "CelestialSustainLaserCompatibilityEvaluator.cs",
            "CelestialSustainLaserBeamEffects.cs",
            "CelestialSustainLaserBindingCache.cs",
            "CelestialSustainLaserDamageApplier.cs",
            "CelestialSustainLaserHost.cs",
            "CelestialSustainLaserRetargetController.cs",
            "CelestialSustainLaserTickDriver.cs",
            "CelestialSustainLaserTickDiagnostics.cs",
            "CelestialSustainLaserDebugAction.cs",
            "CelestialSustainLaserRuntimeDebugAction.cs",
            "CelestialWeaponBackendRegistrar.cs",
            "ShuttleSustainLaserDataComp.cs",
            "CT_Shuttle_ParticleLance.csproj",
            "Verb_ShuttleCelestialSustainLaser.cs"
        )
        foreach ($fileName in $requiredFiles)
        {
            if (-not (Test-Path -LiteralPath (Join-Path $root $fileName) -PathType Leaf))
            {
                Add-Failure "Standalone particle-lance source file is missing: $fileName"
            }
        }

        $factorySource = Get-Content -LiteralPath $factoryPath -Raw -Encoding UTF8
        $evaluatorSource = Get-Content -LiteralPath $evaluatorPath -Raw -Encoding UTF8
        if ($factorySource -notmatch "CelestialSustainLaserCompatibilityEvaluator" -or
            $factorySource -notmatch "new ShuttleWeaponBackendBinding" -or
            $factorySource -notmatch "return report != null && report.IsSupported" -or
            (Get-Content -LiteralPath $factoryPath).Count -gt 130 -or
            $evaluatorSource -notmatch "typeof\(Verb_ShuttleCelestialSustainLaser\)" -or
            $evaluatorSource -notmatch "typeof\(CompShuttleSustainLaserData\)" -or
            $evaluatorSource -notmatch "typeof\(CompForbiddable\)" -or
            $evaluatorSource -notmatch "typeof\(CompStyleable\)" -or
            $evaluatorSource -notmatch "forbiddableCount != 1" -or
            $evaluatorSource -notmatch "styleableCount != 1" -or
            $evaluatorSource -notmatch "MatchesExactDefinitionShape" -or
            $evaluatorSource -match "CompShuttleSustainLaserHeat" -or
            $evaluatorSource -notmatch "ShuttleWeaponCompatibilityReport\.Supported" -or
            $evaluatorSource -match "TOT_DLL_test|Verb_Laser_Sustain|Building_CMCTurretGun|Harmony|Thing\.DrawPos" -or
            (Get-Content -LiteralPath $evaluatorPath).Count -gt 190)
        {
            Add-Failure "Particle-lance admission must accept only its exact resolved BaseWeapon/passive Comp shape and remain fail-closed and size-capped."
        }

        $verbSource = Get-Content -LiteralPath $verbPath -Raw -Encoding UTF8
        $hostSource = Get-Content -LiteralPath $hostPath -Raw -Encoding UTF8
        $bindingCacheSource = Get-Content -LiteralPath $bindingCachePath -Raw -Encoding UTF8
        $tickDriverSource = Get-Content -LiteralPath $tickDriverPath -Raw -Encoding UTF8
        $tickDiagnosticsSource = Get-Content -LiteralPath $tickDiagnosticsPath -Raw -Encoding UTF8
        $beamEffectsSource = Get-Content -LiteralPath $beamEffectsPath -Raw -Encoding UTF8
        if ($verbSource -notmatch "IShuttleMuzzleVerb" -or
            $verbSource -notmatch "IShuttleWeaponValidationMuzzle" -or
            $verbSource -notmatch "CelestialSustainLaserBeamEffects" -or
            $verbSource -notmatch "CelestialSustainLaserRetargetController" -or
            $verbSource -notmatch "CelestialSustainLaserShotExecutor" -or
            $verbSource -match "caster\.DrawPos|Building_CMCTurretGun|Harmony" -or
            $verbSource -match "Overheat|CompShuttleSustainLaserHeat" -or
            (Get-Content -LiteralPath $verbPath).Count -gt 300 -or
            $hostSource -notmatch "VerbsTick\(\)" -or
            $hostSource -match "CoolHeat|CompShuttleSustainLaserHeat" -or
            (Get-Content -LiteralPath $hostPath).Count -gt 190)
        {
            Add-Failure "Particle-lance Verb/host must use exact muzzle, one Verb tick and no unreachable heat chain."
        }

        if ($hostSource -notmatch "CelestialSustainLaserBindingCache" -or
            $hostSource -notmatch "TryEnsureReady" -or
            $bindingCacheSource -notmatch "ConditionalWeakTable<ShuttleWeaponRuntimeState, Binding>" -or
            $bindingCacheSource -notmatch "ReferenceEquals\(binding\.Verb\.castCompleteCallback, binding\.CompletionCallback\)" -or
            (Get-Content -LiteralPath $bindingCachePath).Count -gt 170 -or
            ([regex]::Matches($tickDriverSource, "this\.host\.TickVerbs\(context\)").Count -ne 1) -or
            $tickDriverSource -notmatch "if \(verb\.state == VerbState\.Bursting\)" -or
            $tickDriverSource -notmatch "CelestialSustainLaserTickDiagnostics\.Create" -or
            $tickDiagnosticsSource -notmatch "SampleInterval = 30" -or
            $tickDiagnosticsSource -notmatch "ShuttleWeaponRuntimeProfiler\.MaybeLog" -or
            (Get-Content -LiteralPath $tickDiagnosticsPath).Count -gt 100)
        {
            Add-Failure "Particle-lance hot path must use focused weak binding cache, active-burst-only Verb tick and sampled diagnostics."
        }

        if ([regex]::Matches($beamEffectsSource, "MoteMaker\.MakeInteractionOverlay").Count -ne 2 -or
            [regex]::Matches($beamEffectsSource, "this\.MaintainMotes\(\)").Count -ne 2 -or
            $beamEffectsSource -match "Mote_BeamRepeaterLaser|new\s+Mote" -or
            (Get-Content -LiteralPath $beamEffectsPath).Count -gt 190)
        {
            Add-Failure "Particle-lance effects must own exactly one maintained outer/core beam pair without per-tick Mote allocation."
        }

        $sustainDebugSource = Get-Content -LiteralPath $sustainDebugPath -Raw -Encoding UTF8
        $runtimeDebugSource = Get-Content -LiteralPath $runtimeDebugPath -Raw -Encoding UTF8
        if ($sustainDebugSource -notmatch "report standalone definition" -or
            $sustainDebugSource -notmatch "moduleLoaded=" -or
            $sustainDebugSource -notmatch "ready=" -or
            $sustainDebugSource -notmatch "MatchesExactDefinitionShape" -or
            $runtimeDebugSource -notmatch "report selected shuttle runtime" -or
            $runtimeDebugSource -notmatch "MatchesExactDefinitionShape" -or
            $runtimeDebugSource -notmatch "muzzleCell=" -or
            $runtimeDebugSource -notmatch "muzzleDraw=" -or
            $runtimeDebugSource -notmatch "pulse=left/total/next/last/interval=" -or
            $runtimeDebugSource -notmatch "beamActive=" -or
            $runtimeDebugSource -notmatch "power=idle/firing=" -or
            $runtimeDebugSource -notmatch "impactChance=" -or
            $sustainDebugSource -match "CT_Shuttle_Module_CelestialParticleLance" -or
            $runtimeDebugSource -match "CT_Shuttle_Module_CelestialParticleLance" -or
            (Get-Content -LiteralPath $sustainDebugPath).Count -gt 130 -or
            (Get-Content -LiteralPath $runtimeDebugPath).Count -gt 160)
        {
            Add-Failure "Particle-lance definition/runtime reports must remain separate and size-capped."
        }

        $registrarSource = Get-Content -LiteralPath $registrarPath -Raw -Encoding UTF8
        if ($registrarSource -notmatch "ShuttleWeaponBackendRegistry\.Shared\.Register" -or
            $registrarSource -match "NativeVerbWeaponBackendFactory|TOT_DLL_test|Verb_Laser_Sustain")
        {
            Add-Failure "Particle-lance registrar must register only the standalone typed backend."
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        if ($projectSource -notmatch '<Reference Include="CeleTech_Shuttle">' -or
            $projectSource -notmatch '<AssemblyName>CeleTech_Shuttle_ParticleLance</AssemblyName>' -or
            $projectSource -notmatch '\$\(ShuttleModDir\)\\Assemblies\\' -or
            $projectSource -match 'TOT_DLL_test|CelestialArsenalDir|1\.6\\CelestialArsenal\\Assemblies' -or
            $projectSource -notmatch 'ShuttleSustainLaserDataComp.cs' -or
            $projectSource -notmatch 'CelestialSustainLaserBindingCache.cs' -or
            $projectSource -notmatch 'CelestialSustainLaserTickDiagnostics.cs' -or
            $projectSource -match 'ShuttleSustainLaserHeatComp.cs' -or
            $projectSource -notmatch 'Verb_ShuttleCelestialSustainLaser.cs')
        {
            Add-Failure "Particle-lance project must reference only the main/game assemblies and emit to the base assembly folder."
        }

        $defSource = Get-Content -LiteralPath $defPath -Raw -Encoding UTF8
        if ($defSource -notmatch "<defName>CT_Shuttle_Weapon_HPJ_L01Emitter</defName>" -or
            $defSource -notmatch "<weaponDef>CT_Shuttle_Weapon_HPJ_L01Emitter</weaponDef>" -or
            $defSource -match "CT_Shuttle_Weapon_HPJ_L01</(?:defName|weaponDef)>" -or
            $defSource -notmatch "CT_Shuttle_Module_CelestialParticleLance" -or
            $defSource -notmatch "Verb_ShuttleCelestialSustainLaser" -or
            $defSource -notmatch "CompProperties_ShuttleSustainLaserData" -or
            $defSource -match "CompProperties_ShuttleSustainLaserHeat" -or
            $defSource -notmatch "<range>28\.9</range>" -or
            $defSource -notmatch "<burstShotCount>360</burstShotCount>" -or
            $defSource -notmatch "<ticksBetweenBurstShots>2</ticksBetweenBurstShots>" -or
            $defSource -notmatch "<DamageDef>Beam</DamageDef>" -or
            $defSource -notmatch "<DamageNum>6</DamageNum>" -or
            $defSource -notmatch "<DamageArmorPenetration>1\.2</DamageArmorPenetration>" -or
            $defSource -notmatch "<ImpactFleckChancePerDamagePulse>0\.4</ImpactFleckChancePerDamagePulse>" -or
            $defSource -notmatch "<defName>CT_Mote_ShuttleParticleLanceBeam</defName>" -or
            ([regex]::Matches($defSource, "<LaserLine_MoteDef(?:_Core)?>CT_Mote_ShuttleParticleLanceBeam</LaserLine_MoteDef(?:_Core)?>").Count -ne 2) -or
            $defSource -notmatch "<needsMaintenance>true</needsMaintenance>" -or
            $defSource -notmatch "<solidTime>999999</solidTime>" -or
            $defSource -notmatch "<idlePowerDrawWatts>2000</idlePowerDrawWatts>" -or
            $defSource -notmatch "<firingPowerDrawWatts>0</firingPowerDrawWatts>" -or
            $defSource -notmatch "<warmupTicks>2</warmupTicks>" -or
            $defSource -notmatch "<cooldownTicks>112</cooldownTicks>" -or
            $defSource -notmatch "<maxAmmo>0</maxAmmo>" -or
            $defSource -match "maxHeat|heatPerBurstShot|coolPerTick|overheatBackswingTicks|IfSecondDamage|DamageDef_B|IfCanScatter|ifPeriodicEffect|ifPeriodicLine|StartPositionOffset_Range" -or
            $defSource -match "TOT_DLL_test|CMC_DEWII|CMC_Laser|InfernoBeamPlus|Things/Buildings/CMC_" -or
            $defSource -match "ShuttleWeaponModuleAmmoExtension")
        {
            Add-Failure "Standalone HPJ-L01 Def must use shuttle-owned Comps/resources, exact origin and no magazine."
        }

        $dataCompSource = Get-Content -LiteralPath $dataCompPath -Raw -Encoding UTF8
        if ($dataCompSource -notmatch "CompProperties_ShuttleSustainLaserData" -or
            $dataCompSource -notmatch "CompShuttleSustainLaserData" -or
            $dataCompSource -notmatch "ImpactFleckChancePerDamagePulse" -or
            $dataCompSource -match "IfSecondDamage|DamageDef_B|IfCanScatter|ifPeriodicEffect|ifPeriodicLine|StartPositionOffset_Range" -or
            $dataCompSource -match "TOT_DLL_test" -or
            (Get-Content -LiteralPath $dataCompPath).Count -gt 100 -or
            (Test-Path -LiteralPath (Join-Path $root "ShuttleSustainLaserHeatComp.cs") -PathType Leaf))
        {
            Add-Failure "Particle-lance data Comp must expose only the HPJ-L01 damage/visual surface; the heat Comp must be absent."
        }

        $mainAssemblyInfo = Get-Content -LiteralPath $mainAssemblyInfoPath -Raw -Encoding UTF8
        if ($mainAssemblyInfo -notmatch 'InternalsVisibleTo\("CeleTech_Shuttle_ParticleLance"\)')
        {
            Add-Failure "Main assembly must grant internal backend access to the named particle-lance assembly."
        }
    }
    catch
    {
        Add-Failure ("Standalone particle-lance source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS HPJ-L01 is base content with shuttle-owned Comps and a typed split backend."
    }
    else
    {
        Write-Host "FAIL standalone particle-lance M6 source contract validation."
    }
}

function Test-RuntimeTickDispatchPerformanceContracts
{
    Write-Host "== Runtime Tick Dispatch Performance Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $contextPath = Join-Path $repoRoot "Source/Runtime/Modules/ShuttleModuleRuntimeContext.cs"
    $planPath = Join-Path $repoRoot "Source/Runtime/Modules/ShuttleRuntimeTickDispatchPlan.cs"
    $dispatcherPath = Join-Path $repoRoot "Source/Runtime/Modules/ShuttleRuntimeTickDispatcher.cs"
    $dispatchDiagnosticsPath = Join-Path $repoRoot "Source/Runtime/Modules/ShuttleRuntimeTickDispatchDiagnostics.cs"
    $supportPath = Join-Path $repoRoot "Source/Runtime/Modules/ShuttleRuntimeDispatchSupport.cs"
    $dispatchMetricsPath = Join-Path $repoRoot "Source/Core/ShuttleRuntimeTickDispatchMetricsStore.cs"
    $controllerProfilerPath = Join-Path $repoRoot "Source/Core/ShuttleControllerTickProfiler.cs"
    $facadeDiagnosticsPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponFacadeTickDiagnostics.cs"
    $weaponRuntimePath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeSystem.cs"
    $weaponProfilerPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeProfiler.cs"
    $targetCandidateSourcePath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponAttackTargetCandidateSource.cs"
    $targetCachePath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponAutomaticTargetScanCache.cs"
    $targetSelectorPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponTargetSelector.cs"
    $targetingServicePath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/ShuttleWeaponTargetingService.cs"
    $nativeFactoryPath = Join-Path $repoRoot "Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponBackendFactory.cs"
    $ceCompositionPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponFiringComposition.cs"
    $particleFactoryPath = Join-Path $repoRoot "Source/Compatibility/CelestialArsenal/Production/CelestialSustainLaserBackendFactory.cs"
    $particleModuleDefPath = Join-Path $repoRoot "Defs/ModularShuttle/Modules/Modules_ParticleLance.xml"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        $contextSource = Get-Content -LiteralPath $contextPath -Raw -Encoding UTF8
        $planSource = Get-Content -LiteralPath $planPath -Raw -Encoding UTF8
        $dispatcherSource = Get-Content -LiteralPath $dispatcherPath -Raw -Encoding UTF8
        $dispatchDiagnosticsSource = Get-Content -LiteralPath $dispatchDiagnosticsPath -Raw -Encoding UTF8
        $supportSource = Get-Content -LiteralPath $supportPath -Raw -Encoding UTF8
        $dispatchMetricsSource = Get-Content -LiteralPath $dispatchMetricsPath -Raw -Encoding UTF8
        $controllerProfilerSource = Get-Content -LiteralPath $controllerProfilerPath -Raw -Encoding UTF8
        $facadeDiagnosticsSource = Get-Content -LiteralPath $facadeDiagnosticsPath -Raw -Encoding UTF8
        $weaponRuntimeSource = Get-Content -LiteralPath $weaponRuntimePath -Raw -Encoding UTF8
        $weaponProfilerSource = Get-Content -LiteralPath $weaponProfilerPath -Raw -Encoding UTF8
        $targetCandidateSource = Get-Content -LiteralPath $targetCandidateSourcePath -Raw -Encoding UTF8
        $targetCacheSource = Get-Content -LiteralPath $targetCachePath -Raw -Encoding UTF8
        $targetSelectorSource = Get-Content -LiteralPath $targetSelectorPath -Raw -Encoding UTF8
        $targetingServiceSource = Get-Content -LiteralPath $targetingServicePath -Raw -Encoding UTF8
        $nativeFactorySource = Get-Content -LiteralPath $nativeFactoryPath -Raw -Encoding UTF8
        $ceCompositionSource = Get-Content -LiteralPath $ceCompositionPath -Raw -Encoding UTF8
        $particleFactorySource = Get-Content -LiteralPath $particleFactoryPath -Raw -Encoding UTF8
        $particleModuleDefSource = Get-Content -LiteralPath $particleModuleDefPath -Raw -Encoding UTF8
        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8

        if ($contextSource -notmatch "RefreshTickFrame" -or
            $contextSource -notmatch "this\.StoredEnergySink = currentStoredEnergySink" -or
            $contextSource -notmatch "this\.CargoResourceBroker = currentCargoResourceBroker" -or
            $contextSource -notmatch "this\.InternalBusPowered = currentRuntimeState")
        {
            Add-Failure "Cached Tick contexts must refresh all mutable frame inputs without changing binding identity."
        }

        if ($planSource -notmatch "cachedTickContext" -or
            $planSource -notmatch "AcquireTickContext" -or
            $planSource -notmatch "this\.cachedTickContext\.RefreshTickFrame" -or
            $planSource -notmatch "RuntimeSystemProfileKey" -or
            $planSource -notmatch "ShuttleRuntimeSystemKeyUtility\.Normalize")
        {
            Add-Failure "Each revision-gated Tick binding must own its cached context and normalized profiling key."
        }

        if ($dispatcherSource -notmatch "binding\.AcquireTickContext" -or
            $dispatcherSource -notmatch "this\.support\.TryRunRuntimeTick" -or
            $dispatcherSource -match "\(\) => system\.Tick\(context\)")
        {
            Add-Failure "The Tick hot path must acquire its binding context and dispatch directly without a capturing lambda."
        }

        if ($dispatcherSource -notmatch "StablePlanBindingValidationIntervalTicks = 500" -or
            $dispatcherSource -notmatch "validateBindingsThisTick &&" -or
            $dispatcherSource -notmatch "ShouldRunStablePlanBindingValidation\(ticksGame\)")
        {
            Add-Failure "Stable Tick plans must use revision invalidation plus the proven 500-Tick recovery validation cadence."
        }

        if ($dispatcherSource -notmatch "Stopwatch\.GetTimestamp\(\) - runtimeSystemTickStart" -or
            $dispatcherSource -notmatch "binding\.RuntimeSystemProfileKey" -or
            $dispatcherSource -notmatch "RecordRuntimeSystemTick\(" -or
            $dispatcherSource -match "RecordRuntimeSystemTick\(system")
        {
            Add-Failure "Runtime-system timing must stop at direct dispatch and aggregate under the binding-cached key."
        }

        if ($dispatchDiagnosticsSource -notmatch "internal struct ShuttleRuntimeTickDispatchDiagnostics" -or
            $dispatchDiagnosticsSource -notmatch "SampleInterval = 30" -or
            $dispatchDiagnosticsSource -notmatch "RecordBinding" -or
            $dispatchDiagnosticsSource -notmatch "RecordContext" -or
            $dispatchDiagnosticsSource -notmatch "RecordRuntimeSystem" -or
            $dispatchDiagnosticsSource -notmatch "ResidualMs" -or
            (Get-Content -LiteralPath $dispatchDiagnosticsPath).Count -gt 200 -or
            $dispatchMetricsSource -notmatch "internal sealed class ShuttleRuntimeTickDispatchMetricsStore" -or
            $dispatchMetricsSource -notmatch "binding validation / scheduling" -or
            $dispatchMetricsSource -notmatch "residual / profiling overhead" -or
            (Get-Content -LiteralPath $dispatchMetricsPath).Count -gt 150)
        {
            Add-Failure "Broad Tick dispatch attribution must remain sampled and split across focused diagnostic/store types."
        }

        if ($controllerProfilerSource -notmatch "MaxControllerSectionsToLog = 24" -or
            $controllerProfilerSource -notmatch "ShuttleRuntimeTickDispatchMetricsStore" -or
            $controllerProfilerSource -notmatch "ConvertElapsedStopwatchTicks\(elapsedStopwatchTicks\)" -or
            $projectSource -notmatch "Core\\ShuttleRuntimeTickDispatchMetricsStore.cs" -or
            $projectSource -notmatch "Runtime\\Modules\\ShuttleRuntimeTickDispatchDiagnostics.cs")
        {
            Add-Failure "Controller profiling must consume corrected elapsed ticks, show all sections, and compile focused dispatcher diagnostics."
        }

        if ($supportSource -notmatch "internal void TryRunRuntimeTick" -or
            $supportSource -notmatch "system\.Tick\(context\)" -or
            $supportSource -notmatch 'LogRuntimeActionFailure\(system, module, "tick", exception\)')
        {
            Add-Failure "Direct Tick dispatch must retain the focused per-module exception boundary."
        }

        if ($facadeDiagnosticsSource -notmatch "internal struct ShuttleWeaponFacadeTickDiagnostics" -or
            $facadeDiagnosticsSource -notmatch "SampleInterval = 30" -or
            $facadeDiagnosticsSource -notmatch "RuntimeHelpers\.GetHashCode\(state\)" -or
            $facadeDiagnosticsSource -notmatch "context\.ModuleInstanceID" -or
            (Get-Content -LiteralPath $facadeDiagnosticsPath).Count -gt 120 -or
            $weaponRuntimeSource -notmatch "ShuttleWeaponFacadeTickDiagnostics\.Create" -or
            $weaponRuntimeSource -notmatch "diagnostics\.CompleteBindingAndStartDriver" -or
            $weaponProfilerSource -notmatch "SectionFacadeBinding" -or
            $weaponProfilerSource -notmatch "SectionFacadeBackendDriver" -or
            $projectSource -notmatch "Runtime\\Modules\\Weapon\\ShuttleWeaponFacadeTickDiagnostics.cs")
        {
            Add-Failure "Weapon facade attribution must remain a small per-instance staggered diagnostic compiled by the main project."
        }

        if ($targetCacheSource -notmatch "internal sealed class ShuttleWeaponAutomaticTargetScanCache" -or
            $targetCacheSource -notmatch "ConditionalWeakTable<ThingWithComps, HostEntry>" -or
            $targetCacheSource -notmatch "ScanEpoch" -or
            $targetCacheSource -notmatch "HostPosition" -or
            $targetCacheSource -notmatch "FireControlMode" -or
            $targetCacheSource -notmatch "TargetPriority" -or
            $targetCacheSource -notmatch "ProfileRevision" -or
            $targetCacheSource -match "Scribe" -or
            (Get-Content -LiteralPath $targetCachePath).Count -gt 180 -or
            $projectSource -notmatch "Runtime\\Modules\\Weapon\\ShuttleWeaponAutomaticTargetScanCache.cs")
        {
            Add-Failure "Automatic target sharing must remain a small runtime-only weak per-host scan-epoch cache with an equivalence key."
        }

        if ($targetCandidateSource -notmatch "internal sealed class ShuttleWeaponAttackTargetCandidateSource" -or
            $targetCandidateSource -notmatch "CandidateFreshnessTicks = 15" -or
            $targetCandidateSource -notmatch "ConditionalWeakTable<ThingWithComps, HostEntry>" -or
            $targetCandidateSource -notmatch "StateHashOfGroup\(ThingRequestGroup\.AttackTarget\)" -or
            $targetCandidateSource -notmatch "attackTargetsCache\.GetPotentialTargetsFor" -or
            $targetCandidateSource -notmatch "IReadOnlyList<Thing> GetCandidates" -or
            $targetCandidateSource -match "Scribe" -or
            (Get-Content -LiteralPath $targetCandidateSourcePath).Count -gt 190 -or
            $targetSelectorSource -notmatch "targetCandidateSource\.GetCandidates" -or
            $targetSelectorSource -match "AllPawnsSpawned" -or
            $targetSelectorSource -match "ThingRequestGroup\.BuildingArtificial" -or
            $nativeFactorySource -notmatch "ShuttleWeaponAttackTargetCandidateSource\.Shared" -or
            $ceCompositionSource -notmatch "ShuttleWeaponAttackTargetCandidateSource\.Shared" -or
            $particleFactorySource -notmatch "ShuttleWeaponAttackTargetCandidateSource\.Shared" -or
            $projectSource -notmatch "Runtime\\Modules\\Weapon\\ShuttleWeaponAttackTargetCandidateSource.cs")
        {
            Add-Failure "Ordinary weapon scans must share one demand-driven weak hostile-candidate snapshot across Native, CE, and Particle Lance backends."
        }

        if ($targetSelectorSource -notmatch "automaticTargetScanCache\.TryGet" -or
            $targetSelectorSource -notmatch "automaticTargetScanCache\.Store" -or
            $weaponProfilerSource -notmatch "SectionAutomaticTargetScan" -or
            $weaponProfilerSource -notmatch "SectionAutomaticTargetCacheHit" -or
            $particleFactorySource -notmatch "new ShuttleWeaponAutomaticTargetScanCache\(\)" -or
            $targetingServiceSource -notmatch "!this\.EvaluateSelectedTarget" -or
            $particleModuleDefSource -notmatch "<scanIntervalTicks>5</scanIntervalTicks>")
        {
            Add-Failure "Particle Lance target scans must retain five-Tick cadence, opt into sharing, emit exact timings, and revalidate reused targets."
        }
    }
    catch
    {
        Add-Failure ("Runtime Tick dispatch source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS stable Tick plans and weapon scans use focused revision/cache optimizations with direct attribution."
    }
    else
    {
        Write-Host "FAIL runtime Tick dispatch performance source contract validation."
    }
}

function Test-PerformanceAndOrderingUiContracts
{
    Write-Host "== Performance And Ordering UI Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $performanceSettingsPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttlePerformanceSettingsV3.cs"
    $gameplaySettingsPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttleOtherSettingsV3.cs"
    $rootSettingsPath = Join-Path $repoRoot "Source/Settings/CeleTechShuttleModSettings.cs"
    $performanceOverviewPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Performance/V3PerformanceOverviewDrawer.cs"
    $performancePagePath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Performance/V3PerformancePage.cs"
    $performanceMetricsPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Performance/V3PerformanceMetricsDrawer.cs"
    $releaseNotesBuilderPath = Join-Path $repoRoot "Source/Presentation/ShuttleSettingsReadModelBuilder.cs"
    $aboutPath = Join-Path $repoRoot "About/About.xml"
    $chineseKeyedPath = Join-Path $repoRoot "Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml"
    $englishKeyedPath = Join-Path $repoRoot "Languages/English/Keyed/CeleTech_Shuttle.xml"
    $recipeCatalogPath = Join-Path $repoRoot "Source/Runtime/Modules/AutoWorkTable/AutoWorkTableRecipeCatalog.cs"
    $cargoSorterPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Cargo/V3CargoVanillaDefaultSorter.cs"
    $cargoStackBuilderPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackModelBuilder.cs"
    $cargoBayBuilderPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        $performanceSettingsSource = Get-Content -LiteralPath $performanceSettingsPath -Raw -Encoding UTF8
        $gameplaySettingsSource = Get-Content -LiteralPath $gameplaySettingsPath -Raw -Encoding UTF8
        $rootSettingsSource = Get-Content -LiteralPath $rootSettingsPath -Raw -Encoding UTF8
        $performanceOverviewSource = Get-Content -LiteralPath $performanceOverviewPath -Raw -Encoding UTF8
        $performancePageSource = Get-Content -LiteralPath $performancePagePath -Raw -Encoding UTF8
        $performanceMetricsSource = Get-Content -LiteralPath $performanceMetricsPath -Raw -Encoding UTF8
        $releaseNotesBuilderSource = Get-Content -LiteralPath $releaseNotesBuilderPath -Raw -Encoding UTF8
        $aboutSource = Get-Content -LiteralPath $aboutPath -Raw -Encoding UTF8
        $chineseKeyedSource = Get-Content -LiteralPath $chineseKeyedPath -Raw -Encoding UTF8
        $englishKeyedSource = Get-Content -LiteralPath $englishKeyedPath -Raw -Encoding UTF8
        $recipeCatalogSource = Get-Content -LiteralPath $recipeCatalogPath -Raw -Encoding UTF8
        $cargoSorterSource = Get-Content -LiteralPath $cargoSorterPath -Raw -Encoding UTF8
        $cargoStackBuilderSource = Get-Content -LiteralPath $cargoStackBuilderPath -Raw -Encoding UTF8
        $cargoBayBuilderSource = Get-Content -LiteralPath $cargoBayBuilderPath -Raw -Encoding UTF8
        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8

        if ($performanceSettingsSource -match "ShowPerformanceDashboard" -or
            $gameplaySettingsSource -notmatch "showPerformanceDashboard" -or
            $gameplaySettingsSource -notmatch "root\.ShowPerformanceDashboard = this\.showPerformanceDashboard" -or
            $rootSettingsSource -notmatch "DefaultShowPerformanceDashboard = true" -or
            $performanceOverviewSource -notmatch "CT_Shuttle_Performance_DisableNotice" -or
            $performanceOverviewSource -notmatch "ShuttleUIStyle\.BlueStatusColor" -or
            $performanceOverviewSource -notmatch "ShuttleUIStyle\.YellowStatusColor")
        {
            Add-Failure "Performance page visibility must default on, remain Gameplay-owned, and show page-only sampling plus disable guidance in distinct colors."
        }

        if ($performancePageSource -notmatch "CT_Shuttle_Performance_SampleStatusFormat" -or
            $performancePageSource -match 'ActiveTickSamples\s*\+\s*" Tick"' -or
            $performanceMetricsSource -notmatch "CT_Shuttle_Performance_ControllerSystem" -or
            $performanceMetricsSource -match 'DrawCell\(columns\.System,\s*"Controller"\)')
        {
            Add-Failure "Performance-page status and controller labels must use keyed localization rather than hard-coded display fragments."
        }

        $requiredPerformanceKeys = @(
            "CT_Shuttle_Performance_ControllerSystem",
            "CT_Shuttle_Performance_SampleStatusFormat")
        foreach ($requiredKey in $requiredPerformanceKeys)
        {
            $keyTag = "<" + $requiredKey + ">"
            if (-not $chineseKeyedSource.Contains($keyTag) -or
                -not $englishKeyedSource.Contains($keyTag))
            {
                Add-Failure "Performance translation key is missing in English or ChineseSimplified: $requiredKey"
            }
        }

        $requiredReleaseKeys = @(
            "CT_Shuttle_ReleaseNotes_Section_Experience_Title",
            "CT_Shuttle_ReleaseNotes_Experience_01",
            "CT_Shuttle_ReleaseNotes_Experience_02",
            "CT_Shuttle_ReleaseNotes_Experience_03",
            "CT_Shuttle_ReleaseNotes_Section_Performance_Title",
            "CT_Shuttle_ReleaseNotes_Performance_01",
            "CT_Shuttle_ReleaseNotes_Performance_02",
            "CT_Shuttle_ReleaseNotes_Section_Weapons_Title",
            "CT_Shuttle_ReleaseNotes_Weapons_01",
            "CT_Shuttle_ReleaseNotes_Weapons_02",
            "CT_Shuttle_ReleaseNotes_Section_Stability_Title",
            "CT_Shuttle_ReleaseNotes_Stability_01",
            "CT_Shuttle_ReleaseNotes_Stability_02")
        foreach ($requiredKey in $requiredReleaseKeys)
        {
            if (-not $releaseNotesBuilderSource.Contains('"' + $requiredKey + '"'))
            {
                Add-Failure "The concise 0.9.4 release-note read model is missing key: $requiredKey"
            }

            $keyTag = "<" + $requiredKey + ">"
            if (-not $chineseKeyedSource.Contains($keyTag) -or
                -not $englishKeyedSource.Contains($keyTag))
            {
                Add-Failure "Release-note translation key is missing in English or ChineseSimplified: $requiredKey"
            }
        }

        if ($aboutSource -notmatch '<modVersion>0\.9\.4</modVersion>' -or
            $releaseNotesBuilderSource -match "CT_Shuttle_ReleaseNotes_Section_Main_Title")
        {
            Add-Failure "The published metadata and active release-note read model must describe the concise 0.9.4 announcement."
        }

        $runtimeReleaseText = $aboutSource + $chineseKeyedSource + $englishKeyedSource +
            $performancePageSource + $performanceMetricsSource
        if ($runtimeReleaseText -match '%u[0-9A-Fa-f]{4}' -or
            $runtimeReleaseText -match '\\u[0-9A-Fa-f]{4}' -or
            $runtimeReleaseText.Contains([char]0xFFFD))
        {
            Add-Failure "Runtime release text must use literal UTF-8 rather than %uXXXX, \\uXXXX, or replacement characters."
        }

        if ($recipeCatalogSource -notmatch "sourceBenchDef\.AllRecipes" -or
            $recipeCatalogSource -match "entries\.Sort\(this\.CompareEntries\)" -or
            $recipeCatalogSource -match "sourceBenchDefs\.Sort\(this\.CompareThingDefNames\)")
        {
            Add-Failure "Kitchen and worktable Add order choices must preserve authored source-bench order and each vanilla bench's AllRecipes order."
        }

        if ($cargoSorterSource -notmatch "internal sealed class V3CargoVanillaDefaultSorter" -or
            $cargoSorterSource -notmatch "VanillaSortThingCategory" -or
            $cargoSorterSource -notmatch "VanillaSortListPriority" -or
            $cargoSorterSource -notmatch "VanillaSortMarketValue" -or
            $cargoStackBuilderSource -notmatch "TransferableUIUtility\.DefaultListOrderPriority" -or
            $cargoBayBuilderSource -notmatch "this\.defaultSorter\.Sort\(bay\.Items\)" -or
            $projectSource -notmatch "UI\\ShuttleControl\\Pages\\Cargo\\V3CargoVanillaDefaultSorter.cs")
        {
            Add-Failure "Cargo card ordering must use focused precomputed vanilla transporter sort keys without touching cargo truth."
        }
    }
    catch
    {
        Add-Failure ("Performance/order UI source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS performance localization, concise 0.9.4 notes, vanilla recipe-choice order, and cargo default ordering validated."
    }
    else
    {
        Write-Host "FAIL performance/order UI source contract validation."
    }
}

function Test-DraftedBoardingSourceContracts
{
    Write-Host "== Drafted Boarding Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $boardingPath = Join-Path $repoRoot "Source/Cargo/ShuttleCockpitBoardingFloatMenuUtility.cs"

    try
    {
        $boardingSource = Get-Content -LiteralPath $boardingPath -Raw -Encoding UTF8
        $commandToken = "controller.Execute(new BeginLoadCargoCommand("
        $dispatchToken = "AssignDraftedBoardingJobs(host, queueablePawns);"
        $commandIndex = $boardingSource.IndexOf($commandToken, [System.StringComparison]::Ordinal)
        $dispatchIndex = $boardingSource.IndexOf($dispatchToken, [System.StringComparison]::Ordinal)

        if ($commandIndex -lt 0 -or
            $dispatchIndex -le $commandIndex -or
            $boardingSource -notmatch "result != null && result\.Success" -or
            $boardingSource -notmatch "!pawn\.Drafted" -or
            $boardingSource -notmatch "JobMaker\.MakeJob\(JobDefOf\.EnterTransporter, host\)" -or
            $boardingSource -notmatch "TryTakeOrderedJob\(job, JobTag\.Misc, false\)" -or
            $boardingSource -match "Drafted\s*=\s*false")
        {
            Add-Failure "Drafted cockpit boarding must pass the cargo command first, then issue vanilla's player-ordered EnterTransporter job without auto-undrafting."
        }
    }
    catch
    {
        Add-Failure ("Drafted boarding source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS drafted right-click boarding preserves cargo admission and restores vanilla ordered-job behavior."
    }
    else
    {
        Write-Host "FAIL drafted boarding source contract validation."
    }
}

function Test-RefrigeratedCargoEventReconciliationContracts
{
    Write-Host "== Refrigerated Cargo Event Reconciliation Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $reconcilerPath = Join-Path $repoRoot "Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoEventReconciler.cs"
    $transferServicePath = Join-Path $repoRoot "Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs"
    $facadePath = Join-Path $repoRoot "Source/Core/ShuttleControllerCargoFacade.cs"
    $handlerPath = Join-Path $repoRoot "Source/Commands/ShuttleRefrigeratedCargoCommandHandler.cs"
    $uiActionsPath = Join-Path $repoRoot "Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoBayUIActions.cs"
    $runtimePath = Join-Path $repoRoot "Source/Runtime/Modules/RefrigeratedCargo/RefrigeratedCargoRuntimeSystem.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        $reconcilerSource = Get-Content -LiteralPath $reconcilerPath -Raw -Encoding UTF8
        $transferServiceSource = Get-Content -LiteralPath $transferServicePath -Raw -Encoding UTF8
        $facadeSource = Get-Content -LiteralPath $facadePath -Raw -Encoding UTF8
        $handlerSource = Get-Content -LiteralPath $handlerPath -Raw -Encoding UTF8
        $uiActionsSource = Get-Content -LiteralPath $uiActionsPath -Raw -Encoding UTF8
        $runtimeSource = Get-Content -LiteralPath $runtimePath -Raw -Encoding UTF8
        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8

        if ($reconcilerSource -notmatch "internal static class ShuttleRefrigeratedCargoEventReconciler" -or
            $reconcilerSource -notmatch "TryAutoTransferLoadedCargoToCold" -or
            $reconcilerSource -notmatch "int\.MaxValue" -or
            $reconcilerSource -match "ThingOwner|\.Take\(|\.TryAdd\(|Scribe|void Tick\(" -or
            (Get-Content -LiteralPath $reconcilerPath).Count -gt 100 -or
            $transferServiceSource -notmatch "moduleDef\.autoTransferOnlyWhenCoolingActive" -or
            $transferServiceSource -notmatch "!record\.CoolingActive" -or
            $projectSource -notmatch "Cargo\\Refrigerated\\ShuttleRefrigeratedCargoEventReconciler.cs")
        {
            Add-Failure "Refrigerated recovery must remain a small event-only policy that delegates all holder scanning and mutation to the existing cold-transfer service."
        }

        if ($facadeSource -notmatch "ShuttleRefrigeratedCargoEventReconciler\.TryReconcile" -or
            $facadeSource -notmatch '"load-routing-recovery"' -or
            ([regex]::Matches($handlerSource, "TryReconcileEligibleOrdinaryCargo\(")).Count -lt 4 -or
            $handlerSource -notmatch '"cold-routing-enabled"' -or
            $handlerSource -notmatch '"cold-routing-filter-updated"' -or
            $handlerSource -notmatch '"cold-routing-filter-cleared"')
        {
            Add-Failure "Failed load routing plus enabled/filter configuration events must request one-shot ordinary-to-cold reconciliation."
        }

        $disableIndex = $uiActionsSource.IndexOf(
            "if (autoTransferChanged && !config.AutoTransferEnabled)",
            [System.StringComparison]::Ordinal)
        $filterIndex = $uiActionsSource.IndexOf(
            "bool originalCustom =",
            [System.StringComparison]::Ordinal)
        $enableIndex = $uiActionsSource.IndexOf(
            "if (autoTransferChanged && config.AutoTransferEnabled)",
            [System.StringComparison]::Ordinal)
        if ($disableIndex -lt 0 -or
            $filterIndex -le $disableIndex -or
            $enableIndex -le $filterIndex -or
            $runtimeSource -notmatch "private bool ShouldRunBackgroundAutoTransfer\(\)\s*\{\s*return false;")
        {
            Add-Failure "Cold config Apply must disable before filter edits, enable after filter edits, and keep periodic background transfer disabled."
        }
    }
    catch
    {
        Add-Failure ("Refrigerated event reconciliation source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS refrigerated cargo retries are event-driven, correctly ordered, and retain zero idle scanning."
    }
    else
    {
        Write-Host "FAIL refrigerated cargo event reconciliation source contract validation."
    }
}

function Test-ShaderBundleMetadata
{
    param(
        [string]$PlatformDirectory,
        [string]$ExpectedBuildTarget,
        [bool]$Required
    )

    $platformRoot = Join-Path $repoRoot ("Assets/AssetBundles/" + $PlatformDirectory)
    $expectedFileCount = $shaderBundleNames.Count * 2
    $existingFileCount = 0
    foreach ($bundleName in $shaderBundleNames)
    {
        foreach ($suffix in @("", ".metadata.json"))
        {
            if (Test-Path -LiteralPath (Join-Path $platformRoot ($bundleName + $suffix)) -PathType Leaf)
            {
                $existingFileCount++
            }
        }
    }

    if ($existingFileCount -eq 0 -and -not $Required)
    {
        Write-Host ("INFO " + $PlatformDirectory + " shader bundles: NOT_BUILT_IN_CURRENT_ENVIRONMENT")
        return
    }

    if ($existingFileCount -ne $expectedFileCount)
    {
        Add-Failure ("Platform shader bundle set is incomplete: platform=" + $PlatformDirectory +
            " expectedFiles=" + $expectedFileCount + " actualFiles=" + $existingFileCount)
        return
    }

    $failureCountBefore = $failures.Count
    foreach ($bundleName in $shaderBundleNames)
    {
        $bundlePath = Join-Path $platformRoot $bundleName
        $metadataPath = $bundlePath + ".metadata.json"
        try
        {
            $metadata = Get-Content -LiteralPath $metadataPath -Raw -Encoding UTF8 | ConvertFrom-Json
        }
        catch
        {
            Add-Failure ("Shader bundle metadata is invalid JSON: " +
                (Get-RepoRelativePath $metadataPath) + " :: " + $_.Exception.Message)
            continue
        }

        if ($metadata.bundle -ne $bundleName)
        {
            Add-Failure ("Shader bundle metadata name mismatch: platform=" + $PlatformDirectory +
                " expected=" + $bundleName + " actual=" + $metadata.bundle)
        }

        if ($metadata.buildTarget -ne $ExpectedBuildTarget)
        {
            Add-Failure ("Shader bundle metadata target mismatch: bundle=" + $bundleName +
                " expected=" + $ExpectedBuildTarget + " actual=" + $metadata.buildTarget)
        }

        if ([string]::IsNullOrWhiteSpace([string]$metadata.unityVersion))
        {
            Add-Failure ("Shader bundle metadata Unity version is missing: " + $bundleName)
        }

        if ($null -eq $metadata.expectedAssets -or @($metadata.expectedAssets).Count -eq 0)
        {
            Add-Failure ("Shader bundle metadata expectedAssets is empty: " + $bundleName)
        }

        $actualHash = (Get-FileHash -LiteralPath $bundlePath -Algorithm SHA256).Hash.ToLowerInvariant()
        $metadataHash = ([string]$metadata.sha256).ToLowerInvariant()
        if ($actualHash -ne $metadataHash)
        {
            Add-Failure ("Shader bundle metadata hash mismatch: platform=" + $PlatformDirectory +
                " bundle=" + $bundleName)
        }
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host ("PASS " + $PlatformDirectory + " shader bundle files and metadata validated: " +
            $expectedFileCount)
    }
    else
    {
        Write-Host ("FAIL " + $PlatformDirectory + " shader bundle metadata validation.")
    }
}

function Test-WeaponAmmoSupplySourceContracts
{
    Write-Host "== Weapon Ammo Supply Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $interfacePath = Join-Path $weaponRoot "IShuttleWeaponAmmoSupply.cs"
    $cargoPath = Join-Path $weaponRoot "ShuttleWeaponCargoAmmoSupply.cs"
    $logisticsPath = Join-Path $weaponRoot "ShuttleWeaponLogisticsAmmoSupply.cs"
    $pawnPath = Join-Path $weaponRoot "ShuttleWeaponPawnCarriedAmmoSupply.cs"
    $resolverPath = Join-Path $weaponRoot "ShuttleWeaponAmmoSupplyResolver.cs"
    $committerPath = Join-Path $weaponRoot "ShuttleWeaponAmmoTransferCommitter.cs"
    $resultPath = Join-Path $weaponRoot "ShuttleWeaponAmmoTransferResult.cs"
    $reloadOrchestrationPaths = @(
        (Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadEligibility.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadExecutor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponManualReloadHandler.cs"),
        (Join-Path $weaponRoot "CoreWeaponAmmoReadDriver.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadCompletionTransaction.cs")
    )
    $completionPath = Join-Path $weaponRoot "ShuttleWeaponReloadCompletionTransaction.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        $requiredPaths = @(
            $interfacePath,
            $cargoPath,
            $logisticsPath,
            $pawnPath,
            $resolverPath,
            $committerPath,
            $resultPath
        )
        foreach ($path in $requiredPaths)
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M4-C1 ammunition boundary source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        $obsoletePaths = @(
            (Join-Path $weaponRoot "IShuttleAmmoSource.cs"),
            (Join-Path $weaponRoot "ShuttleCargoAmmoSource.cs"),
            (Join-Path $weaponRoot "ShuttleLogisticsAmmoSource.cs"),
            (Join-Path $weaponRoot "ShuttlePawnCarriedAmmoSource.cs")
        )
        foreach ($path in $obsoletePaths)
        {
            if (Test-Path -LiteralPath $path)
            {
                Add-Failure "Obsolete weapon-aware ammo source remains: $(Get-RepoRelativePath $path)"
            }
        }

        $interfaceSource = Get-Content -LiteralPath $interfacePath -Raw -Encoding UTF8
        if ($interfaceSource -notmatch "interface IShuttleWeaponAmmoSupply" -or
            $interfaceSource -notmatch "ThingDef ammoThingDef" -or
            $interfaceSource -match "ShuttleWeaponAmmoDef|ShuttleWeaponModuleDef")
        {
            Add-Failure "The ammunition supply contract must use ThingDef and remain weapon-Def-neutral."
        }

        foreach ($adapterPath in @($cargoPath, $logisticsPath, $pawnPath))
        {
            $adapterSource = Get-Content -LiteralPath $adapterPath -Raw -Encoding UTF8
            if ($adapterSource -notmatch "IShuttleWeaponAmmoSupply" -or
                $adapterSource -match "ShuttleWeaponAmmoDef|ShuttleWeaponModuleDef")
            {
                Add-Failure "Ammo supply adapter must remain weapon-Def-neutral: $(Get-RepoRelativePath $adapterPath)"
            }
        }

        $cargoSource = Get-Content -LiteralPath $cargoPath -Raw -Encoding UTF8
        if ($cargoSource -notmatch "IShuttleCargoResourceBroker" -or
            $cargoSource -notmatch "TryConsumeImmediatelyAndDestroy" -or
            $cargoSource -match "ThingOwner|innerContainer|CompTransporter")
        {
            Add-Failure "Cargo ammo supply must stay behind the broker and outside holder/transporter internals."
        }

        $resolverSource = Get-Content -LiteralPath $resolverPath -Raw -Encoding UTF8
        if ($resolverSource -notmatch "new ShuttleWeaponCargoAmmoSupply" -or
            $resolverSource -notmatch "new ShuttleWeaponLogisticsAmmoSupply" -or
            $resolverSource -notmatch "new ShuttleWeaponPawnCarriedAmmoSupply" -or
            $resolverSource -match "TryConsume\(")
        {
            Add-Failure "Ammo supply resolver must only select cargo/logistics adapters and never consume."
        }

        $committerSource = Get-Content -LiteralPath $committerPath -Raw -Encoding UTF8
        if ($committerSource -notmatch "CoreMagazineDriver magazineDriver" -or
            $committerSource -notmatch "magazineDriver\.TryLoadExact" -or
            $committerSource -notmatch "supply\.TryConsume" -or
            $committerSource -notmatch "magazineDriver\.TryRollbackLoadedExact" -or
            $committerSource -match "CargoResourceBroker|ThingOwner|ReloadRequestKind")
        {
            Add-Failure "Ammo transfer committer must pair exact magazine/source deltas without owning cargo or reload policy."
        }

        $reloadSource = ""
        foreach ($path in $reloadOrchestrationPaths)
        {
            $reloadSource += Get-Content -LiteralPath $path -Raw -Encoding UTF8
        }
        if ($reloadSource -notmatch "ammoSupplyResolver\.Resolve" -or
            ($reloadSource -notmatch "ammoTransferCommitter\.Commit" -and
                $reloadSource -notmatch "transferCommitter\.Commit") -or
            $reloadSource -match "new ShuttleWeaponCargoAmmoSupply|new ShuttleWeaponLogisticsAmmoSupply|new ShuttleWeaponPawnCarriedAmmoSupply")
        {
            Add-Failure "Reload orchestration must delegate source selection and paired transfer mutation."
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        foreach ($requiredName in @(
            "IShuttleWeaponAmmoSupply.cs",
            "ShuttleWeaponCargoAmmoSupply.cs",
            "ShuttleWeaponLogisticsAmmoSupply.cs",
            "ShuttleWeaponPawnCarriedAmmoSupply.cs",
            "ShuttleWeaponAmmoSupplyResolver.cs",
            "ShuttleWeaponAmmoTransferCommitter.cs",
            "ShuttleWeaponAmmoTransferResult.cs"))
        {
            if ($projectSource -notmatch [regex]::Escape($requiredName))
            {
                Add-Failure "Main project is missing M4-C1 compile include: $requiredName"
            }
        }
    }
    catch
    {
        Add-Failure ("Weapon ammo supply source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS weapon ammo supplies are ThingDef-neutral and transfer mutation is centralized."
    }
    else
    {
        Write-Host "FAIL weapon ammo supply source contract validation."
    }
}

function Test-CoreMagazineSourceContracts
{
    Write-Host "== Core Magazine Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $catalogPath = Join-Path $weaponRoot "ShuttleWeaponAmmoDefinitionCatalog.cs"
    $magazinePath = Join-Path $weaponRoot "CoreMagazineDriver.cs"
    $initializerPath = Join-Path $weaponRoot "ShuttleWeaponAmmoStateInitializer.cs"
    $statePath = Join-Path $weaponRoot "ShuttleWeaponAmmoState.cs"
    $committerPath = Join-Path $weaponRoot "ShuttleWeaponAmmoTransferCommitter.cs"
    $completionTransactionPath = Join-Path $weaponRoot "ShuttleWeaponReloadCompletionTransaction.cs"
    $nativeBurstPath = Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponBurstStarter.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        foreach ($path in @(
            $catalogPath,
            $magazinePath,
            $initializerPath,
            $statePath,
            $committerPath,
            $completionTransactionPath,
            $nativeBurstPath))
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M4-C2 core-magazine source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        $catalogSource = Get-Content -LiteralPath $catalogPath -Raw -Encoding UTF8
        $catalogLineCount = @(Get-Content -LiteralPath $catalogPath).Count
        if ($catalogSource -notmatch "sealed class ShuttleWeaponAmmoDefinitionCatalog" -or
            $catalogSource -notmatch "GetSelectedAmmo" -or
            $catalogSource -notmatch "GetOptions" -or
            $catalogSource -match "ShuttleWeaponAmmoState|ChangeSelectedAmmo|TryAddLoadedAmmo|TryConsumeLoadedAmmo|ShuttleModuleRuntimeContext" -or
            $catalogLineCount -gt 160)
        {
            Add-Failure "Ammo definition catalog must remain a small, read-only Def lookup boundary."
        }

        $magazineSource = Get-Content -LiteralPath $magazinePath -Raw -Encoding UTF8
        $magazineLineCount = @(Get-Content -LiteralPath $magazinePath).Count
        if ($magazineSource -notmatch "sealed class CoreMagazineDriver" -or
            $magazineSource -notmatch "TryReserveFireCycle" -or
            $magazineSource -notmatch "TryRestoreFireCycleReservation" -or
            $magazineSource -notmatch "TryLoadExact" -or
            $magazineSource -notmatch "TryRollbackLoadedExact" -or
            $magazineSource -match "IShuttleWeaponAmmoSupply|ShuttleWeaponAmmoSupplyResolver|IShuttleCargoResourceBroker|ThingOwner|ShuttleWeaponReloadRequestKind|ShuttleModuleRuntimeContext|LocalTargetInfo" -or
            $magazineLineCount -gt 220)
        {
            Add-Failure "CoreMagazineDriver must remain a small core-magazine-only mutation boundary."
        }

        $committerSource = Get-Content -LiteralPath $committerPath -Raw -Encoding UTF8
        if ($committerSource -notmatch "CoreMagazineDriver magazineDriver" -or
            $committerSource -notmatch "magazineDriver\.TryLoadExact" -or
            $committerSource -notmatch "magazineDriver\.TryRollbackLoadedExact" -or
            $committerSource -match "magazine\.TryAddLoadedAmmoExact|magazine\.TryConsumeLoadedAmmo")
        {
            Add-Failure "Ammo transfer commit must route every core-magazine delta through CoreMagazineDriver."
        }

        $completionTransactionSource =
            Get-Content -LiteralPath $completionTransactionPath -Raw -Encoding UTF8
        if ($completionTransactionSource -match "internal\s+.*\s+(GetAmmoExtension|HasAmmoSystem|GetOrCreateAmmoState|GetSelectedAmmoDef|TrySelectAmmo|GetAmmoPerShot|CanFireLoadedAmmoFast|TryConsumeAmmoForShot|GetAmmoOptions)\s*\(" -or
            $completionTransactionSource -match "\.ChangeSelectedAmmoAndClearMagazine|\.TryAddLoadedAmmoExact|\.TryConsumeLoadedAmmo|\.AddLoadedAmmo\(")
        {
            Add-Failure "Reload completion must not expose or reimplement core-magazine transactions."
        }

        foreach ($burstPath in @($nativeBurstPath))
        {
            $burstSource = Get-Content -LiteralPath $burstPath -Raw -Encoding UTF8
            if ($burstSource -notmatch "coreMagazine\.TryReserveFireCycle" -or
                $burstSource -notmatch "coreMagazine\.TryRestoreFireCycleReservation" -or
                $burstSource -match "reloadService\.TryConsumeAmmoForShot|\.AddLoadedAmmo\(")
            {
                Add-Failure "Fire-cycle reservation must use CoreMagazineDriver: $(Get-RepoRelativePath $burstPath)"
            }
        }

        $allowedMagazineMutationPaths = @(
            $magazinePath,
            $initializerPath,
            $statePath
        )
        $mutationPattern = "\.ChangeSelectedAmmoAndClearMagazine|\.TryAddLoadedAmmoExact|\.TryConsumeLoadedAmmo|\.AddLoadedAmmo\(|\.SetLoadedAmmoCount"
        $weaponSources = @(Get-ChildItem -LiteralPath $weaponRoot -Recurse -File -Filter "*.cs")
        foreach ($sourceFile in $weaponSources)
        {
            if ($allowedMagazineMutationPaths -contains $sourceFile.FullName)
            {
                continue
            }

            $source = Get-Content -LiteralPath $sourceFile.FullName -Raw -Encoding UTF8
            if ($source -match $mutationPattern)
            {
                Add-Failure "Core magazine mutation escaped its focused boundary: $(Get-RepoRelativePath $sourceFile.FullName)"
            }
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        foreach ($requiredName in @(
            "ShuttleWeaponAmmoDefinitionCatalog.cs",
            "CoreMagazineDriver.cs"))
        {
            if ($projectSource -notmatch [regex]::Escape($requiredName))
            {
                Add-Failure "Main project is missing M4-C2 compile include: $requiredName"
            }
        }
    }
    catch
    {
        Add-Failure ("Core magazine source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS core magazine mutations are isolated behind two small focused components."
    }
    else
    {
        Write-Host "FAIL core magazine source contract validation."
    }
}

function Test-WeaponReloadPolicySourceContracts
{
    Write-Host "== Weapon Reload Policy Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $policyPath = Join-Path $weaponRoot "ShuttleWeaponReloadPolicy.cs"
    $coordinatorPath = Join-Path $weaponRoot "ShuttleWeaponReloadCoordinator.cs"
    $reloadCoordinationPaths = @(
        (Join-Path $weaponRoot "ShuttleWeaponReloadRequestProcessor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadCompletionOrchestrator.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadExecutor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponManualReloadHandler.cs")
    )
    $profilerPath = Join-Path $weaponRoot "ShuttleWeaponRuntimeProfiler.cs"
    $reloadBlockerMetricsPath = Join-Path $weaponRoot "ShuttleWeaponReloadBlockerMetricsStore.cs"
    $ceCargoPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponCargoReloadTransaction.cs"
    $ceManualPath = Join-Path $repoRoot "Source/Compatibility/CombatExtended/Production/CeWeaponManualReloadDriver.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        foreach ($path in @(
            $policyPath,
            $profilerPath,
            $reloadBlockerMetricsPath,
            $ceCargoPath,
            $ceManualPath,
            $projectPath))
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M4-C3 reload-policy source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        foreach ($obsoleteName in @(
            "ShuttleWeaponAutomaticTopOffPolicy.cs",
            "ShuttleWeaponReloadRequestPolicy.cs"))
        {
            $obsoletePath = Join-Path $weaponRoot $obsoleteName
            if (Test-Path -LiteralPath $obsoletePath)
            {
                Add-Failure "Obsolete scattered reload policy remains: $obsoleteName"
            }
        }

        $policySource = Get-Content -LiteralPath $policyPath -Raw -Encoding UTF8
        $policyCode = $policySource -replace "(?s)/\*.*?\*/", ""
        $policyCode = $policyCode -replace "(?m)//.*$", ""
        $policyLineCount = @(Get-Content -LiteralPath $policyPath).Count
        $requiredPolicyMethods = @(
            "ShouldReplacePending",
            "ResolveContinuation",
            "ResolveEffectiveRequestKind",
            "ResolveCompletionRequestKind",
            "IsAutomaticRequest",
            "ResolveFailureAction",
            "GetAutomaticRetryDelayTicks",
            "ShouldRequestAutomaticTopOff",
            "ResolvePartialReloadAction"
        )
        if ($policySource -notmatch "internal static class ShuttleWeaponReloadPolicy" -or
            $policyLineCount -gt 220 -or
            $policyCode -match "ShuttleWeaponAmmoState|ShuttleModuleRuntimeContext|CoreMagazineDriver|IShuttleWeaponAmmoSupply|IShuttleCargoResourceBroker|ThingOwner|LocalTargetInfo|\bPawn\b|\bJob\b|\bVerb\b|\bScribe\b|List<|Dictionary<" -or
            $policyCode -match "\.Set[A-Z][A-Za-z0-9_]*\s*\(|\.Clear[A-Z][A-Za-z0-9_]*\s*\(|\.Schedule[A-Z][A-Za-z0-9_]*\s*\(|\.TryConsume|\.TryAdd|\.ChangeSelected")
        {
            Add-Failure "ShuttleWeaponReloadPolicy must remain a <=220-line pure scalar/enum decision boundary."
        }
        foreach ($methodName in $requiredPolicyMethods)
        {
            if ($policySource -notmatch ([regex]::Escape($methodName) + "\s*\("))
            {
                Add-Failure "Reload policy is missing decision method: $methodName"
            }
        }

        $reloadCoordinationSource = ""
        foreach ($path in $reloadCoordinationPaths)
        {
            $reloadCoordinationSource += Get-Content -LiteralPath $path -Raw -Encoding UTF8
        }
        if (Test-Path -LiteralPath $coordinatorPath -PathType Leaf)
        {
            $reloadCoordinationSource += Get-Content -LiteralPath $coordinatorPath -Raw -Encoding UTF8
        }
        foreach ($methodName in $requiredPolicyMethods)
        {
            if ($methodName -eq "ResolveContinuation")
            {
                continue
            }

            if ($reloadCoordinationSource -notmatch ("ShuttleWeaponReloadPolicy\." + [regex]::Escape($methodName)))
            {
                Add-Failure "Reload coordination does not delegate policy decision: $methodName"
            }
        }
        if ($reloadCoordinationSource -match "ShuttleWeaponAutomaticTopOffPolicy|ShuttleWeaponReloadRequestPolicy|IsImmediateManualReloadFailure|GetAutomaticReloadRetryDelayTicks|IsAutomaticReloadRequest|GetCompletionReloadRequestKind")
        {
            Add-Failure "Reload coordination still contains or references a superseded pure policy rule."
        }

        $profilerSource =
            (Get-Content -LiteralPath $profilerPath -Raw -Encoding UTF8) +
            (Get-Content -LiteralPath $reloadBlockerMetricsPath -Raw -Encoding UTF8)
        if ($profilerSource -notmatch "ShuttleWeaponReloadPolicy\.IsAutomaticRequest" -or
            $profilerSource -match "IsAutomaticReloadRequestKind")
        {
            Add-Failure "Reload diagnostics must share the centralized automatic-request policy."
        }

        foreach ($cePath in @($ceCargoPath, $ceManualPath))
        {
            $ceSource = Get-Content -LiteralPath $cePath -Raw -Encoding UTF8
            if ($ceSource -notmatch "ShuttleWeaponReloadPolicy\.ResolveContinuation" -or
                $ceSource -match "ShuttleWeaponReloadRequestPolicy")
            {
                Add-Failure "CE reload continuation must share the pure reload policy: $(Get-RepoRelativePath $cePath)"
            }
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        if ($projectSource -notmatch "ShuttleWeaponReloadPolicy\.cs" -or
            $projectSource -match "ShuttleWeaponAutomaticTopOffPolicy\.cs|ShuttleWeaponReloadRequestPolicy\.cs")
        {
            Add-Failure "Main project reload-policy compile includes are stale."
        }
    }
    catch
    {
        Add-Failure ("Weapon reload policy source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS reload decisions are centralized in one small pure policy."
    }
    else
    {
        Write-Host "FAIL weapon reload policy source contract validation."
    }
}

function Test-WeaponReloadCoordinatorSourceContracts
{
    Write-Host "== Weapon Reload Coordinator Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $coordinatorPath = Join-Path $weaponRoot "ShuttleWeaponReloadCoordinator.cs"
    $reloadTransitionPaths = @(
        (Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadExecutor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadRequestProcessor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadCompletionOrchestrator.cs")
    )
    $commandPath = Join-Path $weaponRoot "CoreWeaponAmmoCommandDriver.cs"
    $nativeFactoryPath = Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponBackendFactory.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        foreach ($path in @(
            $coordinatorPath,
            $commandPath,
            $nativeFactoryPath,
            $projectPath))
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M4-C4 reload-coordinator source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        $coordinatorSource = Get-Content -LiteralPath $coordinatorPath -Raw -Encoding UTF8
        $coordinatorCode = $coordinatorSource -replace "(?s)/\*.*?\*/", ""
        $coordinatorCode = $coordinatorCode -replace "(?m)//.*$", ""
        $coordinatorLineCount = @(Get-Content -LiteralPath $coordinatorPath).Count
        $requiredCoordinatorMethods = @(
            "TryRequest",
            "QueueRequest",
            "Cancel",
            "ClearRequest",
            "ScheduleRetry",
            "ResolveAndRememberEffectiveRequestKind",
            "ResolveAndRememberCompletionRequestKind",
            "TryStartAutomatic",
            "AdvanceProgress",
            "ApplyFailure",
            "ScheduleAutomaticFailureRetry"
        )
        if ($coordinatorSource -notmatch "internal sealed class ShuttleWeaponReloadCoordinator" -or
            $coordinatorLineCount -gt 260 -or
            $coordinatorCode -match "ShuttleWeaponModuleDef|ShuttleModuleRuntimeContext|ShuttleWeaponAmmoDefinitionCatalog|CoreMagazineDriver|IShuttleWeaponAmmoSupply|IShuttleCargoResourceBroker|ShuttleWeaponReloadPowerCoordinator|ThingOwner|LocalTargetInfo|ThingDef|\bPawn\b|\bJob\b|\bVerb\b|\bScribe\b|List<|Dictionary<" -or
            $coordinatorCode -match "\.Translate\s*\(|new\s+ShuttleWeaponReloadService|new\s+CoreMagazineDriver|new\s+ShuttleWeaponAmmoDefinitionCatalog")
        {
            Add-Failure "ShuttleWeaponReloadCoordinator must remain a <=260-line state/scalar transition boundary."
        }
        foreach ($methodName in $requiredCoordinatorMethods)
        {
            if ($coordinatorSource -notmatch ([regex]::Escape($methodName) + "\s*\("))
            {
                Add-Failure "Reload coordinator is missing focused transition method: $methodName"
            }
        }

        $escapedTransitionPattern = "\.(RequestReload|CancelReload|ClearReloadRequest|SetReloadRequestKindForRuntimeOnly|TryStartAutomaticReload|AddReloadWork|ScheduleAutomaticReloadRetry)\s*\("
        $reloadSource = ""
        foreach ($path in $reloadTransitionPaths)
        {
            $reloadSource += Get-Content -LiteralPath $path -Raw -Encoding UTF8
        }
        if ($reloadSource -match $escapedTransitionPattern -or
            $reloadSource -match "internal\s+bool\s+(RequestReload|CancelReload)\s*\(")
        {
            Add-Failure "Common reload request/progress mutations escaped the coordinator into orchestration."
        }
        foreach ($methodName in @(
            "ResolveAndRememberEffectiveRequestKind",
            "ResolveAndRememberCompletionRequestKind",
            "TryStartAutomatic",
            "AdvanceProgress",
            "ApplyFailure",
            "ScheduleAutomaticFailureRetry"))
        {
            if ($reloadSource -notmatch ("reloadCoordinator\." + [regex]::Escape($methodName)))
            {
                Add-Failure "Reload orchestration does not delegate coordinator transition: $methodName"
            }
        }

        $commandSource = Get-Content -LiteralPath $commandPath -Raw -Encoding UTF8
        if ($commandSource -match "ShuttleWeaponReloadService" -or
            $commandSource -notmatch "reloadCoordinator\.TryRequest" -or
            $commandSource -notmatch "reloadCoordinator\.Cancel" -or
            $commandSource -match $escapedTransitionPattern)
        {
            Add-Failure "Core ammo commands must use the coordinator directly and not the old reload service."
        }

        foreach ($factoryPath in @($nativeFactoryPath))
        {
            $factorySource = Get-Content -LiteralPath $factoryPath -Raw -Encoding UTF8
            if ($factorySource -notmatch "new\s+ShuttleWeaponReloadCoordinator\s*\(" -or
                ([regex]::Matches($factorySource, "reloadCoordinator")).Count -lt 3)
            {
                Add-Failure "Backend composition must share one reload coordinator: $(Get-RepoRelativePath $factoryPath)"
            }
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        if ($projectSource -notmatch "ShuttleWeaponReloadCoordinator\.cs")
        {
            Add-Failure "Main project is missing the M4-C4 reload coordinator compile include."
        }
    }
    catch
    {
        Add-Failure ("Weapon reload coordinator source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS reload request/progress mutations are isolated behind a size-capped coordinator."
    }
    else
    {
        Write-Host "FAIL weapon reload coordinator source contract validation."
    }
}

function Test-WeaponReloadCompletionSourceContracts
{
    Write-Host "== Weapon Reload Completion Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $transactionPath = Join-Path $weaponRoot "ShuttleWeaponReloadCompletionTransaction.cs"
    $resultPath = Join-Path $weaponRoot "ShuttleWeaponReloadCompletionResult.cs"
    $completionCallerPaths = @(
        (Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadEligibility.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadExecutor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadCompletionOrchestrator.cs")
    )
    $nativeFactoryPath = Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponBackendFactory.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        foreach ($path in @(
            $transactionPath,
            $resultPath,
            $nativeFactoryPath,
            $projectPath))
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M4-C5 reload-completion source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        $transactionSource = Get-Content -LiteralPath $transactionPath -Raw -Encoding UTF8
        $transactionCode = $transactionSource -replace "(?s)/\*.*?\*/", ""
        $transactionCode = $transactionCode -replace "(?m)//.*$", ""
        $transactionLineCount = @(Get-Content -LiteralPath $transactionPath).Count
        if ($transactionSource -notmatch "internal sealed class ShuttleWeaponReloadCompletionTransaction" -or
            $transactionLineCount -gt 190 -or
            $transactionCode -notmatch "transferCommitter\.Commit\s*\(" -or
            $transactionCode -notmatch "\.FinishReload\s*\(" -or
            $transactionCode -notmatch "\.FailReload\s*\(" -or
            $transactionCode -match "ShuttleModuleRuntimeContext|ShuttleProfile|ShuttleWeaponReloadPowerCoordinator|ShuttleWeaponReloadCoordinator|ShuttleWeaponReloadPolicy|ShuttleWeaponAmmoSupplyResolver|ShuttleWeaponCargoAmmoSupply|ShuttleWeaponLogisticsAmmoSupply|ShuttleWeaponPawnCarriedAmmoSupply|IShuttleCargoResourceBroker|ThingOwner|LocalTargetInfo|ShuttleWeaponRuntimeProfiler|ShuttleWeaponReloadBaselineRecorder|CombatExtended|CompAmmoUser|\bPawn\b|\bJob\b|\bVerb\b|\bScribe\b|List<|Dictionary<" -or
            $transactionCode -match "ResolveContinuation|Schedule[A-Z][A-Za-z0-9_]*\s*\(|RecordReloadCompletion|RecordCompletion")
        {
            Add-Failure "ShuttleWeaponReloadCompletionTransaction must remain a <=190-line core quote/commit/final-state boundary."
        }
        foreach ($methodName in @("GetLoadableCount", "Complete"))
        {
            if ($transactionSource -notmatch ([regex]::Escape($methodName) + "\s*\("))
            {
                Add-Failure "Reload completion transaction is missing focused method: $methodName"
            }
        }

        $resultSource = Get-Content -LiteralPath $resultPath -Raw -Encoding UTF8
        $resultCode = $resultSource -replace "(?s)/\*.*?\*/", ""
        $resultCode = $resultCode -replace "(?m)//.*$", ""
        $resultLineCount = @(Get-Content -LiteralPath $resultPath).Count
        if ($resultSource -notmatch "internal sealed class ShuttleWeaponReloadCompletionResult" -or
            $resultLineCount -gt 130 -or
            $resultCode -match "ShuttleWeaponAmmoState|CoreMagazineDriver|IShuttleWeaponAmmoSupply|ShuttleWeaponAmmoTransferCommitter|ShuttleModuleRuntimeContext|ShuttleWeaponReloadCoordinator|ShuttleWeaponReloadPolicy|IShuttleCargoResourceBroker|ThingOwner|\bPawn\b|\bJob\b|\bVerb\b|\bScribe\b|List<|Dictionary<" -or
            $resultCode -match "\.Set[A-Z][A-Za-z0-9_]*\s*\(|\.Clear[A-Z][A-Za-z0-9_]*\s*\(|\.Schedule[A-Z][A-Za-z0-9_]*\s*\(|\.FinishReload\s*\(|\.FailReload\s*\(|\.Commit\s*\(")
        {
            Add-Failure "ShuttleWeaponReloadCompletionResult must remain a <=130-line detached outcome."
        }

        $reloadSource = ""
        foreach ($path in $completionCallerPaths)
        {
            $reloadSource += Get-Content -LiteralPath $path -Raw -Encoding UTF8
        }
        if ($reloadSource -notmatch "(reloadCompletionTransaction|completionTransaction)\.GetLoadableCount" -or
            $reloadSource -notmatch "(reloadCompletionTransaction|completionTransaction)\.Complete" -or
            $reloadSource -match "ammoTransferCommitter|GetReloadLoadableCount|\.FinishReload\s*\(|\.FailReload\s*\(")
        {
            Add-Failure "Reload callers must delegate core quote/commit/final state to the completion transaction."
        }

        foreach ($factoryPath in @($nativeFactoryPath))
        {
            $factorySource = Get-Content -LiteralPath $factoryPath -Raw -Encoding UTF8
            if ($factorySource -notmatch "new\s+ShuttleWeaponReloadCompletionTransaction\s*\(" -or
                $factorySource -notmatch "new\s+ShuttleWeaponAmmoTransferCommitter\s*\(" -or
                ([regex]::Matches($factorySource, "reloadCompletionTransaction")).Count -lt 2)
            {
                Add-Failure "Backend composition must inject one focused reload completion transaction: $(Get-RepoRelativePath $factoryPath)"
            }
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        foreach ($requiredName in @(
            "ShuttleWeaponReloadCompletionResult.cs",
            "ShuttleWeaponReloadCompletionTransaction.cs"))
        {
            if ($projectSource -notmatch [regex]::Escape($requiredName))
            {
                Add-Failure "Main project is missing M4-C5 compile include: $requiredName"
            }
        }
    }
    catch
    {
        Add-Failure ("Weapon reload completion source inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS core reload completion is isolated behind a size-capped synchronous transaction."
    }
    else
    {
        Write-Host "FAIL weapon reload completion source contract validation."
    }
}

function Test-WeaponReloadServiceDecompositionSourceContracts
{
    Write-Host "== Weapon Reload Service Decomposition Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $oldServicePath = Join-Path $weaponRoot "ShuttleWeaponReloadService.cs"
    $loaderPath = Join-Path $weaponRoot "ShuttleWeaponAmmoLoaderAvailability.cs"
    $eligibilityPath = Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadEligibility.cs"
    $executorPath = Join-Path $weaponRoot "ShuttleWeaponAutomaticReloadExecutor.cs"
    $requestPath = Join-Path $weaponRoot "ShuttleWeaponReloadRequestProcessor.cs"
    $aftermathPath = Join-Path $weaponRoot "ShuttleWeaponReloadCompletionOrchestrator.cs"
    $manualPath = Join-Path $weaponRoot "ShuttleWeaponManualReloadHandler.cs"
    $tickReloadPath = Join-Path $weaponRoot "ShuttleWeaponTickReloadController.cs"
    $nativeBurstPath = Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponBurstStarter.cs"
    $manualAdapterPath = Join-Path $weaponRoot "CoreWeaponManualReloadDriver.cs"
    $readAdapterPath = Join-Path $weaponRoot "CoreWeaponAmmoReadDriver.cs"
    $nativeFactoryPath = Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponBackendFactory.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"

    try
    {
        $focusedPaths = @(
            $loaderPath,
            $eligibilityPath,
            $executorPath,
            $requestPath,
            $aftermathPath,
            $manualPath)
        foreach ($path in $focusedPaths + @(
            $tickReloadPath,
            $nativeBurstPath,
            $manualAdapterPath,
            $readAdapterPath,
            $nativeFactoryPath,
            $projectPath))
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M4-C6 reload decomposition source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        if (Test-Path -LiteralPath $oldServicePath)
        {
            Add-Failure "The monolithic ShuttleWeaponReloadService source still exists."
        }

        $sourceReferences = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot "Source") -Recurse -File -Filter "*.cs" |
            Select-String -Pattern "ShuttleWeaponReloadService")
        if ($sourceReferences.Count -gt 0)
        {
            Add-Failure "Source still references the deleted ShuttleWeaponReloadService."
        }

        $caps = @{
            "ShuttleWeaponAmmoLoaderAvailability.cs" = 80
            "ShuttleWeaponAutomaticReloadEligibility.cs" = 150
            "ShuttleWeaponAutomaticReloadExecutor.cs" = 220
            "ShuttleWeaponReloadRequestProcessor.cs" = 260
            "ShuttleWeaponReloadCompletionOrchestrator.cs" = 250
            "ShuttleWeaponManualReloadHandler.cs" = 220
        }
        foreach ($path in $focusedPaths)
        {
            $source = Get-Content -LiteralPath $path -Raw -Encoding UTF8
            $lineCount = @(Get-Content -LiteralPath $path).Count
            $sourceName = Split-Path -Leaf $path
            if ($source -notmatch "internal sealed class" -or $lineCount -gt $caps[$sourceName])
            {
                Add-Failure "Reload replacement exceeds its sealed size cap: $(Get-RepoRelativePath $path) lines=$lineCount cap=$($caps[$sourceName])"
            }
        }

        $loaderSource = Get-Content -LiteralPath $loaderPath -Raw -Encoding UTF8
        $loaderCode = $loaderSource -replace "(?s)/\*.*?\*/", ""
        $loaderCode = $loaderCode -replace "(?m)//.*$", ""
        if ($loaderCode -match "ShuttleWeaponAmmoState|CoreMagazineDriver|IShuttleWeaponAmmoSupply|ShuttleWeaponReloadCoordinator|ShuttleWeaponReloadPolicy|ShuttleWeaponReloadPowerCoordinator|\bPawn\b|\bJob\b|\.Set[A-Z]|\.Schedule[A-Z]|\.Commit\s*\(")
        {
            Add-Failure "Ammo-loader availability absorbed reload state, supply or execution behavior."
        }

        $eligibilitySource = Get-Content -LiteralPath $eligibilityPath -Raw -Encoding UTF8
        $eligibilityCode = $eligibilitySource -replace "(?s)/\*.*?\*/", ""
        $eligibilityCode = $eligibilityCode -replace "(?m)//.*$", ""
        if ($eligibilityCode -match "ShuttleWeaponReloadCoordinator|ShuttleWeaponReloadPowerCoordinator|ShuttleWeaponReloadCompletionOrchestrator|\bPawn\s+[A-Za-z_]|\bJob\s+[A-Za-z_]|ShuttleWeaponRuntimeProfiler|\.Set[A-Z][A-Za-z0-9_]*\s*\(|\.Clear[A-Z][A-Za-z0-9_]*\s*\(|\.Schedule[A-Z][A-Za-z0-9_]*\s*\(|\.FinishReload\s*\(|\.FailReload\s*\(|\.Commit\s*\(")
        {
            Add-Failure "Automatic reload eligibility must remain read-only admission logic."
        }

        $executorSource = Get-Content -LiteralPath $executorPath -Raw -Encoding UTF8
        $executorCode = $executorSource -replace "(?s)/\*.*?\*/", ""
        $executorCode = $executorCode -replace "(?m)//.*$", ""
        if ($executorCode -match "ShuttleWeaponAmmoLoaderAvailability|ShuttleWeaponAutomaticReloadEligibility|ShuttleWeaponReloadRequestProcessor|\bPawn\s+[A-Za-z_]|\bJob\s+[A-Za-z_]|TryMarkManualReloadJobActive|ShouldRequestAutomaticTopOff|\.Commit\s*\(")
        {
            Add-Failure "Automatic reload executor absorbed admission, request routing, Pawn Job or commit behavior."
        }

        $requestSource = Get-Content -LiteralPath $requestPath -Raw -Encoding UTF8
        $requestCode = $requestSource -replace "(?s)/\*.*?\*/", ""
        $requestCode = $requestCode -replace "(?m)//.*$", ""
        if ($requestCode -match "IShuttleWeaponAmmoSupply|ShuttleWeaponAmmoSupplyResolver|ShuttleWeaponReloadPowerCoordinator|ShuttleWeaponReloadCompletionTransaction|ShuttleWeaponReloadCompletionOrchestrator|\bPawn\s+[A-Za-z_]|\bJob\s+[A-Za-z_]|\.FinishReload\s*\(|\.FailReload\s*\(|\.Commit\s*\(")
        {
            Add-Failure "Reload request processor absorbed supply, progress, completion or Pawn Job behavior."
        }

        $aftermathSource = Get-Content -LiteralPath $aftermathPath -Raw -Encoding UTF8
        $aftermathCode = $aftermathSource -replace "(?s)/\*.*?\*/", ""
        $aftermathCode = $aftermathCode -replace "(?m)//.*$", ""
        if ($aftermathCode -match "ShuttleWeaponAmmoSupplyResolver|ShuttleWeaponReloadPowerCoordinator|ShuttleWeaponAmmoLoaderAvailability|ShuttleWeaponAutomaticReloadEligibility|ShuttleWeaponAutomaticReloadExecutor|ShuttleWeaponReloadRequestProcessor|\bPawn\b|\bJob\b|LocalTargetInfo|ThingOwner|\bScribe\b")
        {
            Add-Failure "Reload completion aftermath absorbed source selection, automatic execution, Pawn Job or unrelated runtime behavior."
        }

        $manualSource = Get-Content -LiteralPath $manualPath -Raw -Encoding UTF8
        $manualCode = $manualSource -replace "(?s)/\*.*?\*/", ""
        $manualCode = $manualCode -replace "(?m)//.*$", ""
        if ($manualCode -match "ShuttleWeaponReloadPowerCoordinator|ShuttleWeaponAutomaticReloadExecutor|ShuttleWeaponReloadRequestProcessor|AdvanceProgress|TryStartAutomatic|ShouldRequestAutomaticTopOff|LocalTargetInfo|\bVerb\b|\bScribe\b")
        {
            Add-Failure "Manual reload handler absorbed automatic progress, request routing or firing behavior."
        }

        $tickSource = Get-Content -LiteralPath $tickReloadPath -Raw -Encoding UTF8
        if ($tickSource -notmatch "ShuttleWeaponAutomaticReloadExecutor" -or
            $tickSource -notmatch "ShuttleWeaponReloadRequestProcessor" -or
            $tickSource -match "ShuttleWeaponManualReloadHandler|ShuttleWeaponReloadCompletionTransaction|ShuttleWeaponAmmoSupplyResolver")
        {
            Add-Failure "Weapon tick reload controller must use only automatic reload execution/request facets."
        }

        foreach ($burstPath in @($nativeBurstPath))
        {
            $burstSource = Get-Content -LiteralPath $burstPath -Raw -Encoding UTF8
            if ($burstSource -notmatch "ShuttleWeaponReloadRequestProcessor" -or
                $burstSource -match "ShuttleWeaponAutomaticReloadExecutor|ShuttleWeaponManualReloadHandler|ShuttleWeaponReloadCompletionOrchestrator")
            {
                Add-Failure "Burst caller must depend only on reload request routing: $(Get-RepoRelativePath $burstPath)"
            }
        }

        $manualAdapterSource = Get-Content -LiteralPath $manualAdapterPath -Raw -Encoding UTF8
        if ($manualAdapterSource -notmatch "ShuttleWeaponManualReloadHandler" -or
            $manualAdapterSource -match "ShuttleWeaponAutomaticReloadExecutor|ShuttleWeaponReloadRequestProcessor")
        {
            Add-Failure "Manual backend adapter must depend only on the core manual handler."
        }

        $readAdapterSource = Get-Content -LiteralPath $readAdapterPath -Raw -Encoding UTF8
        if ($readAdapterSource -notmatch "ShuttleWeaponAmmoSupplyResolver" -or
            $readAdapterSource -match "ShuttleWeaponReloadCoordinator|ShuttleWeaponReloadCompletionTransaction|\.Set[A-Z][A-Za-z0-9_]*\s*\(")
        {
            Add-Failure "Ammo read projection must remain read-only and count through the neutral supply resolver."
        }

        foreach ($factoryPath in @($nativeFactoryPath))
        {
            $factorySource = Get-Content -LiteralPath $factoryPath -Raw -Encoding UTF8
            foreach ($typeName in @(
                "ShuttleWeaponAmmoLoaderAvailability",
                "ShuttleWeaponAutomaticReloadEligibility",
                "ShuttleWeaponAutomaticReloadExecutor",
                "ShuttleWeaponReloadRequestProcessor",
                "ShuttleWeaponReloadCompletionOrchestrator",
                "ShuttleWeaponManualReloadHandler"))
            {
                if ($factorySource -notmatch ("new\s+" + [regex]::Escape($typeName) + "\s*\("))
                {
                    Add-Failure "Backend composition is missing focused reload component ${typeName}: $(Get-RepoRelativePath $factoryPath)"
                }
            }
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        if ($projectSource -match "ShuttleWeaponReloadService\.cs")
        {
            Add-Failure "Main project still compiles the deleted ShuttleWeaponReloadService."
        }
        foreach ($path in $focusedPaths)
        {
            $requiredName = Split-Path -Leaf $path
            if ($projectSource -notmatch [regex]::Escape($requiredName))
            {
                Add-Failure "Main project is missing M4-C6 compile include: $requiredName"
            }
        }
    }
    catch
    {
        Add-Failure ("Weapon reload service decomposition inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS the monolithic reload service is deleted and replaced by capped focused components."
    }
    else
    {
        Write-Host "FAIL weapon reload service decomposition source contract validation."
    }
}

function Test-LegacyWeaponRuntimeRemovalSourceContracts
{
    Write-Host "== Legacy Weapon Runtime Removal Source Contract Validation =="

    $failureCountBefore = $failures.Count
    $weaponRoot = Join-Path $repoRoot "Source/Runtime/Modules/Weapon"
    $registryPath = Join-Path $weaponRoot "Backends/ShuttleWeaponBackendRegistry.cs"
    $statePath = Join-Path $weaponRoot "ShuttleWeaponRuntimeState.cs"
    $nativeFactoryPath = Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponBackendFactory.cs"
    $projectPath = Join-Path $repoRoot "Source/CMC_Shuttle_Extension.csproj"
    $coreAdapterPaths = @(
        (Join-Path $weaponRoot "CoreWeaponAmmoReadDriver.cs"),
        (Join-Path $weaponRoot "CoreWeaponAmmoCommandDriver.cs"),
        (Join-Path $weaponRoot "CoreWeaponManualReloadDriver.cs")
    )
    $tickComponentPaths = @(
        (Join-Path $weaponRoot "Backends/Native/NativeVerbWeaponTickDriver.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponTickDiagnostics.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponTickReloadController.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponTickFastPathPolicy.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponTargetScanScheduler.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponCycleStateTransitions.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponCycleController.cs")
    )
    $metricPaths = @(
        (Join-Path $weaponRoot "ShuttleWeaponRuntimeProfiler.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponSectionMetricsStore.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponCycleMetricsStore.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadStateMetricsStore.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadBlockerMetricsStore.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponReloadCompletionMetricsStore.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponMetricsLogCoordinator.cs")
    )
    $defenseProjectionPaths = @(
        (Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseReadModelBuilder.cs"),
        (Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseAutoLoaderProjection.cs"),
        (Join-Path $repoRoot "Source/UI/ShuttleControl/Pages/Defense/V3DefenseStatusBuilder.cs")
    )
    $obsoletePaths = @(
        (Join-Path $weaponRoot "Backends/Legacy"),
        (Join-Path $weaponRoot "ShuttleWeaponVerbBinder.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponBurstExecutor.cs"),
        (Join-Path $weaponRoot "ShuttleWeaponTickPipeline.cs")
    )

    try
    {
        foreach ($path in $obsoletePaths)
        {
            if (Test-Path -LiteralPath $path)
            {
                Add-Failure "Obsolete Legacy weapon runtime source remains: $(Get-RepoRelativePath $path)"
            }
        }

        foreach ($path in $coreAdapterPaths + $tickComponentPaths + $metricPaths + $defenseProjectionPaths + @($registryPath, $statePath, $nativeFactoryPath, $projectPath))
        {
            if (-not (Test-Path -LiteralPath $path -PathType Leaf))
            {
                Add-Failure "M5-A weapon source is missing: $(Get-RepoRelativePath $path)"
            }
        }

        $legacyTypePattern = "LegacyWeaponBackendFactory|LegacyWeaponLifecycleDriver|LegacyWeaponTickDriver|LegacyWeaponPowerDemandDriver|LegacyWeaponForcedTargetEvaluator|LegacyWeaponAmmoReadDriver|LegacyWeaponAmmoCommandDriver|LegacyWeaponManualReloadDriver|ShuttleWeaponVerbBinder|ShuttleWeaponBurstExecutor"
        $legacyReferences = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot "Source") -Recurse -File -Filter "*.cs" |
            Select-String -Pattern $legacyTypePattern)
        if ($legacyReferences.Count -gt 0)
        {
            Add-Failure "Executable source still references deleted Legacy weapon runtime types."
        }

        $registrySource = Get-Content -LiteralPath $registryPath -Raw -Encoding UTF8
        if ($registrySource -notmatch "Register\(new NativeVerbWeaponBackendFactory\(\)\)" -or
            $registrySource -match "LegacyWeapon|Register\(.*legacy")
        {
            Add-Failure "The default weapon Registry must register Native without a Legacy fallback."
        }

        $stateSource = Get-Content -LiteralPath $statePath -Raw -Encoding UTF8
        if ($stateSource -notmatch 'internal const string CoreMagazineAuthorityId = "legacy"' -or
            $stateSource -notmatch "magazineAuthorityBackendId")
        {
            Add-Failure "Old saves must retain the backend-neutral core-magazine authority discriminator."
        }

        $adapterExpectations = @{
            "CoreWeaponAmmoReadDriver.cs" = "CoreWeaponAmmoReadDriver"
            "CoreWeaponAmmoCommandDriver.cs" = "CoreWeaponAmmoCommandDriver"
            "CoreWeaponManualReloadDriver.cs" = "CoreWeaponManualReloadDriver"
        }
        foreach ($path in $coreAdapterPaths)
        {
            $source = Get-Content -LiteralPath $path -Raw -Encoding UTF8
            $lineCount = @(Get-Content -LiteralPath $path).Count
            $fileName = Split-Path -Leaf $path
            if ($source -notmatch ("internal sealed class " + $adapterExpectations[$fileName]) -or
                $source -match "LegacyWeapon" -or
                $lineCount -gt 220)
            {
                Add-Failure "Core ammo adapter must remain sealed, neutral and <=220 lines: $fileName"
            }
        }

        $tickCaps = @{
            "NativeVerbWeaponTickDriver.cs" = 220
            "ShuttleWeaponTickDiagnostics.cs" = 180
            "ShuttleWeaponTickReloadController.cs" = 160
            "ShuttleWeaponTickFastPathPolicy.cs" = 170
            "ShuttleWeaponTargetScanScheduler.cs" = 200
            "ShuttleWeaponCycleStateTransitions.cs" = 50
            "ShuttleWeaponCycleController.cs" = 160
        }
        foreach ($path in $tickComponentPaths)
        {
            $source = Get-Content -LiteralPath $path -Raw -Encoding UTF8
            $fileName = Split-Path -Leaf $path
            $lineCount = @(Get-Content -LiteralPath $path).Count
            if ($lineCount -gt $tickCaps[$fileName] -or
                $source -match "ShuttleWeaponTickPipeline")
            {
                Add-Failure "Tick replacement exceeds its cap or references the old pipeline: $fileName lines=$lineCount cap=$($tickCaps[$fileName])"
            }
        }

        $tickDriverSource = Get-Content -LiteralPath $tickComponentPaths[0] -Raw -Encoding UTF8
        if ($tickDriverSource -notmatch "ShuttleWeaponTickReloadController" -or
            $tickDriverSource -notmatch "ShuttleWeaponTickFastPathPolicy" -or
            $tickDriverSource -notmatch "ShuttleWeaponTargetScanScheduler" -or
            $tickDriverSource -notmatch "ShuttleWeaponCycleController" -or
            $tickDriverSource -match "CoreMagazineDriver|ShuttleWeaponTargetingService|ShuttleWeaponReloadRequestProcessor")
        {
            Add-Failure "Native tick driver must remain a small coordinator over focused collaborators."
        }

        $diagnosticsSource = Get-Content -LiteralPath $tickComponentPaths[1] -Raw -Encoding UTF8
        if ($diagnosticsSource -match "\.Set[A-Z]|TryProcess|TryStart|TickVerbs|CoreMagazineDriver")
        {
            Add-Failure "Tick diagnostics must observe only and never own gameplay behavior."
        }

        $tickReloadSource = Get-Content -LiteralPath $tickComponentPaths[2] -Raw -Encoding UTF8
        if ($tickReloadSource -match "ShuttleWeaponTargetingService|IShuttleWeaponBurstStarter|TickVerbs|LocalTargetInfo")
        {
            Add-Failure "Tick reload controller absorbed targeting, burst or hidden-Verb lifecycle behavior."
        }

        $fastPathSource = Get-Content -LiteralPath $tickComponentPaths[3] -Raw -Encoding UTF8
        if ($fastPathSource -match "\.Set[A-Z]|TryProcess|TryStart|ShuttleWeaponTargetingService|IShuttleWeaponBurstStarter")
        {
            Add-Failure "Tick fast-path policy must remain read-only and free of targeting/fire execution."
        }

        $metricCaps = @{
            "ShuttleWeaponRuntimeProfiler.cs" = 180
            "ShuttleWeaponSectionMetricsStore.cs" = 180
            "ShuttleWeaponCycleMetricsStore.cs" = 260
            "ShuttleWeaponReloadStateMetricsStore.cs" = 150
            "ShuttleWeaponReloadBlockerMetricsStore.cs" = 260
            "ShuttleWeaponReloadCompletionMetricsStore.cs" = 110
            "ShuttleWeaponMetricsLogCoordinator.cs" = 80
        }
        foreach ($path in $metricPaths)
        {
            $fileName = Split-Path -Leaf $path
            $lineCount = @(Get-Content -LiteralPath $path).Count
            if ($lineCount -gt $metricCaps[$fileName])
            {
                Add-Failure "Weapon metric component exceeds its focused size cap: $fileName lines=$lineCount cap=$($metricCaps[$fileName])"
            }
        }

        $profilerFacadeSource = Get-Content -LiteralPath $metricPaths[0] -Raw -Encoding UTF8
        if ($profilerFacadeSource -notmatch "ShuttleWeaponSectionMetricsStore" -or
            $profilerFacadeSource -notmatch "ShuttleWeaponCycleMetricsStore" -or
            $profilerFacadeSource -notmatch "ShuttleWeaponReloadStateMetricsStore" -or
            $profilerFacadeSource -notmatch "ShuttleWeaponReloadCompletionMetricsStore" -or
            $profilerFacadeSource -match "Dictionary<|totalWeaponTicks|blockerNoAmmoSystemTicks|completedReloads")
        {
            Add-Failure "Runtime profiler must remain a small stable facade over focused metric stores."
        }
        $metricSource = ""
        foreach ($path in $metricPaths)
        {
            $metricSource += Get-Content -LiteralPath $path -Raw -Encoding UTF8
        }
        foreach ($summaryName in @(
            "weapon runtime Tick profile",
            "weapon cooldown fast-path profile",
            "weapon idle scan profile",
            "weapon reload state profile",
            "weapon reload blocker profile",
            "weapon reload completion profile"))
        {
            if ($metricSource -notmatch [regex]::Escape($summaryName))
            {
                Add-Failure "Profiler split lost an established summary contract: $summaryName"
            }
        }

        $defenseBuilderSource = Get-Content -LiteralPath $defenseProjectionPaths[0] -Raw -Encoding UTF8
        if (@(Get-Content -LiteralPath $defenseProjectionPaths[0]).Count -gt 80 -or
            $defenseBuilderSource -notmatch "V3DefenseAutoLoaderProjection" -or
            $defenseBuilderSource -notmatch "V3DefenseStatusBuilder" -or
            $defenseBuilderSource -match "ShuttleModuleType\.AmmoLoader|StatusCritical|StatusBroken")
        {
            Add-Failure "Defense read-model builder must remain a thin aggregate over loader/status projections."
        }
        if (@(Get-Content -LiteralPath $defenseProjectionPaths[1]).Count -gt 110 -or
            @(Get-Content -LiteralPath $defenseProjectionPaths[2]).Count -gt 130)
        {
            Add-Failure "Defense loader/status projections exceed their focused size caps."
        }

        $nativeFactorySource = Get-Content -LiteralPath $nativeFactoryPath -Raw -Encoding UTF8
        foreach ($typeName in $adapterExpectations.Values)
        {
            if ($nativeFactorySource -notmatch ("new\s+" + [regex]::Escape($typeName) + "\s*\("))
            {
                Add-Failure "Native composition is missing backend-neutral adapter: $typeName"
            }
        }
        foreach ($typeName in @(
            "ShuttleWeaponTickReloadController",
            "ShuttleWeaponTickFastPathPolicy",
            "ShuttleWeaponTargetScanScheduler",
            "ShuttleWeaponCycleController",
            "NativeVerbWeaponTickDriver"))
        {
            if ($nativeFactorySource -notmatch ("new\s+" + [regex]::Escape($typeName) + "\s*\("))
            {
                Add-Failure "Native composition is missing focused tick component: $typeName"
            }
        }

        $projectSource = Get-Content -LiteralPath $projectPath -Raw -Encoding UTF8
        if ($projectSource -match "Backends\\Legacy|LegacyWeapon|ShuttleWeaponVerbBinder\.cs|ShuttleWeaponBurstExecutor\.cs|ShuttleWeaponTickPipeline\.cs")
        {
            Add-Failure "Main project still compiles an obsolete Legacy weapon execution source."
        }
        foreach ($path in $coreAdapterPaths)
        {
            $fileName = Split-Path -Leaf $path
            if ($projectSource -notmatch [regex]::Escape($fileName))
            {
                Add-Failure "Main project is missing backend-neutral adapter include: $fileName"
            }
        }
        foreach ($path in $tickComponentPaths)
        {
            $fileName = Split-Path -Leaf $path
            if ($projectSource -notmatch [regex]::Escape($fileName))
            {
                Add-Failure "Main project is missing focused tick include: $fileName"
            }
        }
        foreach ($path in $metricPaths + $defenseProjectionPaths)
        {
            $fileName = Split-Path -Leaf $path
            if ($projectSource -notmatch [regex]::Escape($fileName))
            {
                Add-Failure "Main project is missing M5-C focused include: $fileName"
            }
        }
    }
    catch
    {
        Add-Failure ("Legacy weapon runtime removal inspection failed: " + $_.Exception.Message)
    }

    if ($failures.Count -eq $failureCountBefore)
    {
        Write-Host "PASS Legacy execution and mega runtime classes are absent; save compatibility is retained."
    }
    else
    {
        Write-Host "FAIL Legacy weapon runtime removal source contract validation."
    }
}

function Test-PlatformShaderBundles
{
    Write-Host "== Platform Shader AssetBundle Validation =="
    Test-ShaderBundleMetadata -PlatformDirectory "windows" -ExpectedBuildTarget "StandaloneWindows64" -Required $true
    Test-ShaderBundleMetadata -PlatformDirectory "macos" -ExpectedBuildTarget "StandaloneOSX" -Required $true
    Test-ShaderBundleMetadata -PlatformDirectory "linux" -ExpectedBuildTarget "StandaloneLinux64" -Required $false
}

function Test-TextureResourceReferences
{
    Write-Host "== Texture Resource Reference Validation =="

    $referenceRoots = @("Defs", "Patches", "Source", "Languages", "About")
    $forbiddenReferencePattern = "(^|[\\/])(Backup|Temp|Redraw)([\\/]|$)"
    $referenceFiles = @()
    foreach ($relativeRoot in $referenceRoots)
    {
        $root = Join-Path $repoRoot $relativeRoot
        if (Test-Path -LiteralPath $root)
        {
            $referenceFiles += Get-ChildItem -LiteralPath $root -Recurse -File |
                Where-Object { $_.Extension -in @(".xml", ".cs", ".txt", ".md") }
        }
    }

    $forbiddenReferenceCount = 0
    foreach ($file in @($referenceFiles | Sort-Object FullName -Unique))
    {
        $relativePath = Get-RepoRelativePath $file.FullName
        $lineNumber = 0
        foreach ($line in [System.IO.File]::ReadLines($file.FullName))
        {
            $lineNumber++
            if ($line -match $forbiddenReferencePattern)
            {
                $forbiddenReferenceCount++
                Add-Failure ("Runtime text reference to forbidden texture/resource folder: " + $relativePath + ":" + $lineNumber)
            }
        }
    }

    $textureXmlFiles = @(Get-ChildItem -LiteralPath (Join-Path $repoRoot "Defs") -Recurse -File -Filter "*.xml" | Sort-Object FullName)
    $missingTextureReferenceCount = 0
    foreach ($file in $textureXmlFiles)
    {
        try
        {
            $document = New-Object System.Xml.XmlDocument
            $document.Load($file.FullName)
        }
        catch
        {
            continue
        }

        $textureNodes = $document.SelectNodes("//*[local-name()='texPath' or local-name()='graphicPath' or local-name()='iconPath' or local-name()='uiIconPath' or local-name()='texturePath']")
        foreach ($node in $textureNodes)
        {
            if ($node -eq $null -or [string]::IsNullOrWhiteSpace($node.InnerText))
            {
                continue
            }

            $script:textureReferencesScanned++
            $texturePath = $node.InnerText.Trim().Replace("\", "/")
            if ($texturePath -match $forbiddenReferencePattern)
            {
                $forbiddenReferenceCount++
                Add-Failure ("Texture XML path points to forbidden folder: " + (Get-RepoRelativePath $file.FullName) + " :: " + $texturePath)
                continue
            }

            if ((Test-IsModOwnedTexturePath $texturePath) -and
                -not (Test-RimWorldTexturePathExists $texturePath))
            {
                $missingTextureReferenceCount++
                Add-Failure ("Texture XML path did not resolve to a PNG under Textures/: " + (Get-RepoRelativePath $file.FullName) + " :: " + $texturePath)
            }
        }
    }

    if ($forbiddenReferenceCount -eq 0 -and $missingTextureReferenceCount -eq 0)
    {
        Write-Host "PASS texture references scanned: $textureReferencesScanned"
    }
    else
    {
        Write-Host "FAIL texture reference issues found: forbidden=$forbiddenReferenceCount missing=$missingTextureReferenceCount"
    }
}

function Test-IsModOwnedTexturePath
{
    param([string]$TexturePath)

    if ([string]::IsNullOrWhiteSpace($TexturePath))
    {
        return $false
    }

    $normalized = $TexturePath.Trim().Replace("\", "/")
    if ($normalized.StartsWith("Textures/", [System.StringComparison]::OrdinalIgnoreCase))
    {
        $normalized = $normalized.Substring("Textures/".Length)
    }

    return $normalized.StartsWith("Icon/", [System.StringComparison]::OrdinalIgnoreCase) -or
        $normalized.StartsWith("Things/Building/ModularShuttle/", [System.StringComparison]::OrdinalIgnoreCase) -or
        $normalized.StartsWith("World/WorldObjects/Expanding/ModularShuttle/", [System.StringComparison]::OrdinalIgnoreCase)
}

function Test-RimWorldTexturePathExists
{
    param([string]$TexturePath)

    if ([string]::IsNullOrWhiteSpace($TexturePath))
    {
        return $true
    }

    $normalized = $TexturePath.Trim().Replace("\", "/")
    if ($normalized.StartsWith("Textures/", [System.StringComparison]::OrdinalIgnoreCase))
    {
        $normalized = $normalized.Substring("Textures/".Length)
    }

    $relativeNoExtension = $normalized
    if ($relativeNoExtension.EndsWith(".png", [System.StringComparison]::OrdinalIgnoreCase))
    {
        $relativeNoExtension = $relativeNoExtension.Substring(0, $relativeNoExtension.Length - 4)
    }

    $texturesRoot = Join-Path $repoRoot "Textures"
    $directPath = Join-Path $texturesRoot (($relativeNoExtension + ".png").Replace("/", [System.IO.Path]::DirectorySeparatorChar))
    if (Test-Path -LiteralPath $directPath -PathType Leaf)
    {
        return $true
    }

    foreach ($suffix in @("_north", "_east", "_south", "_west"))
    {
        $directionalPath = Join-Path $texturesRoot (($relativeNoExtension + $suffix + ".png").Replace("/", [System.IO.Path]::DirectorySeparatorChar))
        if (Test-Path -LiteralPath $directionalPath -PathType Leaf)
        {
            return $true
        }
    }

    return $false
}

function Get-ReleaseForbiddenReason
{
    param([string]$RelativePath)

    $path = $RelativePath.Replace("\", "/")
    $pathPatterns = @(
        "(^|/)\.git(/|$)",
        "(^|/)\.vscode(/|$)",
        "(^|/)\.VSCodeCounter(/|$)",
        "(^|/)Source(/|$)",
        "(^|/)release(/|$)",
        "(^|/)tools(/|$)",
        "(^|/)Docs(/|$)",
        "(^|/)Backup(/|$)",
        "(^|/)Textures/.*/Backup(/|$)",
        "(^|/)Textures/.*/Temp(/|$)",
        "(^|/)Textures/.*/Redraw(/|$)",
        "(^|/)bin(/|$)",
        "(^|/)obj(/|$)",
        "^1\.6/CombatExtended/Assemblies/CT_Shuttle_WeaponCE_RuntimeProbe\.dll$"
    )

    foreach ($pattern in $pathPatterns)
    {
        if ($path -match $pattern)
        {
            return "forbidden path pattern '$pattern'"
        }
    }

    $filePatterns = @(
        "\.pdb$",
        "\.mdb$",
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

    foreach ($pattern in $filePatterns)
    {
        if ($path -match $pattern)
        {
            return "forbidden file pattern '$pattern'"
        }
    }

    return $null
}

function Test-ReleaseContaminationDirectory
{
    param([string]$DirectoryPath)

    $files = @(Get-ChildItem -LiteralPath $DirectoryPath -Recurse -File -Force)
    foreach ($file in $files)
    {
        $relativePath = $file.FullName.Substring(
            $DirectoryPath.TrimEnd(
                [System.IO.Path]::DirectorySeparatorChar,
                [System.IO.Path]::AltDirectorySeparatorChar).Length + 1).Replace("\", "/")
        $reason = Get-ReleaseForbiddenReason $relativePath
        if (-not [string]::IsNullOrEmpty($reason))
        {
            Add-Failure "Forbidden release file: $relativePath ($reason)"
        }
    }

    return $files.Count
}

function Test-ReleaseContaminationZip
{
    param([string]$ZipPath)

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
    try
    {
        foreach ($entry in $zip.Entries)
        {
            if ([string]::IsNullOrEmpty($entry.Name))
            {
                continue
            }

            $relativePath = $entry.FullName.Replace("\", "/")
            $reason = Get-ReleaseForbiddenReason $relativePath
            if (-not [string]::IsNullOrEmpty($reason))
            {
                Add-Failure "Forbidden release zip entry: $relativePath ($reason)"
            }
        }

        return $zip.Entries.Count
    }
    finally
    {
        $zip.Dispose()
    }
}

function Test-ReleaseContamination
{
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path))
    {
        Write-Host "== Release Contamination Validation =="
        Write-Host "PASS skipped; no ReleasePath parameter was provided."
        return
    }

    Write-Host "== Release Contamination Validation =="

    $resolvedPath = $Path
    if (-not [System.IO.Path]::IsPathRooted($resolvedPath))
    {
        $resolvedPath = Join-Path $repoRoot $resolvedPath
    }

    if (-not (Test-Path -LiteralPath $resolvedPath))
    {
        Add-Failure "ReleasePath does not exist: $Path"
        Write-Host "FAIL release path missing."
        return
    }

    $failureCountBefore = $failures.Count
    $entryCount = 0
    if (Test-Path -LiteralPath $resolvedPath -PathType Container)
    {
        $entryCount = Test-ReleaseContaminationDirectory $resolvedPath
    }
    else
    {
        if (-not ($resolvedPath -match "\.zip$"))
        {
            Add-Failure "ReleasePath must be a directory or .zip file: $Path"
            Write-Host "FAIL unsupported release path."
            return
        }

        $entryCount = Test-ReleaseContaminationZip $resolvedPath
    }

    $newFailures = $failures.Count - $failureCountBefore
    if ($newFailures -eq 0)
    {
        Write-Host "PASS release entries scanned: $entryCount"
    }
    else
    {
        Write-Host "FAIL release contamination entries found: $newFailures"
    }
}

function Test-ReleaseRequiredRuntimeEntries
{
    param([string]$Path)

    if ([string]::IsNullOrWhiteSpace($Path))
    {
        return
    }

    Write-Host "== Release Required Runtime Entry Validation =="
    $resolvedPath = $Path
    if (-not [System.IO.Path]::IsPathRooted($resolvedPath))
    {
        $resolvedPath = Join-Path $repoRoot $resolvedPath
    }

    if (-not (Test-Path -LiteralPath $resolvedPath))
    {
        return
    }

    $entries = @()
    if (Test-Path -LiteralPath $resolvedPath -PathType Container)
    {
        $entries = @(Get-ChildItem -LiteralPath $resolvedPath -Recurse -File | ForEach-Object {
            $_.FullName.Substring(
                $resolvedPath.TrimEnd(
                    [System.IO.Path]::DirectorySeparatorChar,
                    [System.IO.Path]::AltDirectorySeparatorChar).Length + 1).Replace("\", "/")
        })
    }
    elseif ($resolvedPath -match "\.zip$")
    {
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $zip = [System.IO.Compression.ZipFile]::OpenRead($resolvedPath)
        try
        {
            $entries = @($zip.Entries | Where-Object { -not [string]::IsNullOrEmpty($_.Name) } |
                ForEach-Object { $_.FullName.Replace("\", "/") })
        }
        finally
        {
            $zip.Dispose()
        }
    }

    $missingCount = 0
    foreach ($requiredPath in $requiredReleaseRuntimePaths)
    {
        $found = @($entries | Where-Object {
            $_ -eq $requiredPath -or $_.EndsWith("/" + $requiredPath, [System.StringComparison]::OrdinalIgnoreCase)
        }).Count -gt 0
        if (-not $found)
        {
            $missingCount++
            Add-Failure "Release package is missing required runtime entry: $requiredPath"
        }
    }

    if ($missingCount -eq 0)
    {
        Write-Host "PASS release required runtime entries found: $($requiredReleaseRuntimePaths.Count)"
    }
    else
    {
        Write-Host "FAIL release required runtime entries missing: $missingCount"
    }
}

Test-XmlParse
Test-DefIdentityConsistency
Test-TextureResourceReferences
Test-KeyedDuplicates -LanguageName "English" -RelativeRoot "Languages/English/Keyed"
Test-KeyedDuplicates -LanguageName "ChineseSimplified" -RelativeRoot "Languages/ChineseSimplified/Keyed"
Test-RequiredRuntimeAssets
Test-ConditionalAssemblyReferences
Test-CeRuntimeGunVerbContract
Test-CeWeaponCutoverSourceContracts
Test-NativeWeaponSourceContracts
Test-CelestialWeaponM6SourceContracts
Test-RuntimeTickDispatchPerformanceContracts
Test-PerformanceAndOrderingUiContracts
Test-DraftedBoardingSourceContracts
Test-RefrigeratedCargoEventReconciliationContracts
Test-WeaponAmmoSupplySourceContracts
Test-CoreMagazineSourceContracts
Test-WeaponReloadPolicySourceContracts
Test-WeaponReloadCoordinatorSourceContracts
Test-WeaponReloadCompletionSourceContracts
Test-WeaponReloadServiceDecompositionSourceContracts
Test-LegacyWeaponRuntimeRemovalSourceContracts
Test-PlatformShaderBundles
Test-ReleaseContamination -Path $ReleasePath
Test-ReleaseRequiredRuntimeEntries -Path $ReleasePath

Write-Host "== Summary =="
Write-Host "XML files scanned: $xmlFilesScanned"
Write-Host "Defs XML files scanned for identity: $defIdentityFilesScanned"
Write-Host "Def-like nodes scanned: $defIdentityNodesScanned"
Write-Host "Texture references scanned: $textureReferencesScanned"
Write-Host "English keyed keys scanned: $englishKeysScanned"
Write-Host "ChineseSimplified keyed keys scanned: $chineseKeysScanned"
Write-Host "Failures: $($failures.Count)"

if ($failures.Count -gt 0)
{
    Write-Host "== Failures =="
    foreach ($failure in $failures)
    {
        Write-Host "FAIL $failure"
    }

    exit 1
}

Write-Host "PASS Shuttle mod content validation completed successfully."
exit 0
