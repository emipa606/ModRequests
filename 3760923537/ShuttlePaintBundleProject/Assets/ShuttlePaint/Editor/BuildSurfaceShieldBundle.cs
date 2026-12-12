using System;
using System.IO;
using UnityEditor;
using UnityEngine;

public static class BuildSurfaceShieldBundle
{
    private const string BundleName = "surface_shield";
    private const string SourceShaderRelativePath = "Shaders/CT_SurfaceShieldHullOverlay.shader";
    private const string GeneratedShaderAssetPath =
        "Assets/GeneratedSurfaceShield/Shaders/CT_SurfaceShieldHullOverlay.shader";
    private const string GeneratedMaterialAssetPath =
        "Assets/GeneratedSurfaceShield/Materials/CT_SurfaceShieldHullOverlay_Mat.mat";

    [MenuItem("CeleTech/Build Surface Shield/Windows")]
    public static void Build()
    {
        BuildWindows();
    }

    public static void BuildWindows()
    {
        BuildForTarget(BuildTarget.StandaloneWindows64, "windows");
    }

    [MenuItem("CeleTech/Build Surface Shield/macOS")]
    public static void BuildMacOS()
    {
        BuildForTarget(BuildTarget.StandaloneOSX, "macos");
    }

    [MenuItem("CeleTech/Build Surface Shield/Linux")]
    public static void BuildLinux()
    {
        BuildForTarget(BuildTarget.StandaloneLinux64, "linux");
    }

    [MenuItem("CeleTech/Build Surface Shield/All Installed Platforms")]
    public static void BuildAll()
    {
        CeleTechBundleBuildUtility.BuildAllInstalled(BuildForTarget);
    }

    private static void BuildForTarget(BuildTarget target, string platformDirectory)
    {
        SynchronizeShaderSource();
        Shader shader = AssetDatabase.LoadAssetAtPath<Shader>(GeneratedShaderAssetPath);
        if (shader == null)
        {
            throw new FileNotFoundException(
                "Generated Surface Shield shader could not be imported.",
                GeneratedShaderAssetPath);
        }

        Material material = AssetDatabase.LoadAssetAtPath<Material>(GeneratedMaterialAssetPath);
        if (material == null)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(GeneratedMaterialAssetPath));
            material = new Material(shader);
            material.name = "CT_SurfaceShieldHullOverlay_Mat";
            AssetDatabase.CreateAsset(material, GeneratedMaterialAssetPath);
        }

        material.shader = shader;
        EditorUtility.SetDirty(material);
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);

        CeleTechBundleBuildUtility.BuildAndCopy(
            BundleName,
            target,
            platformDirectory,
            new[] { GeneratedShaderAssetPath, GeneratedMaterialAssetPath },
            new[] { "CT_SurfaceShieldHullOverlay_Mat" });
    }

    private static void SynchronizeShaderSource()
    {
        string modRoot = CeleTechBundleBuildUtility.ResolveModRoot();
        string sourcePath = Path.Combine(
            modRoot,
            SourceShaderRelativePath.Replace('/', Path.DirectorySeparatorChar));
        if (!File.Exists(sourcePath))
        {
            throw new FileNotFoundException("Surface Shield source shader is missing.", sourcePath);
        }

        string generatedPhysicalPath = Path.Combine(
            Path.GetDirectoryName(Application.dataPath),
            GeneratedShaderAssetPath.Replace('/', Path.DirectorySeparatorChar));
        Directory.CreateDirectory(Path.GetDirectoryName(generatedPhysicalPath));
        File.Copy(sourcePath, generatedPhysicalPath, true);
        AssetDatabase.Refresh(ImportAssetOptions.ForceSynchronousImport);
    }
}
