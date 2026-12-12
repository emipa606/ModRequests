using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using UnityEditor;
using UnityEngine;

public static class BuildShuttleVaporBundle
{
    private const string ModRootEnvironmentVariable = "CELETECH_SHUTTLE_MOD_ROOT";
    private const string BundleName = "shuttlevapor";
    private const string ShaderAssetPath = "Assets/ShuttleVapor/Shaders/CMC_ShuttleVapor.shader";
    private const string MaterialAssetPath = "Assets/ShuttleVapor/Materials/CT_ShuttleVapor.mat";

    [MenuItem("CeleTech/Build Shuttle Vapor/Windows")]
    public static void Build()
    {
        BuildWindows();
    }

    public static void BuildWindows()
    {
        BuildForTarget(BuildTarget.StandaloneWindows64, "windows");
    }

    [MenuItem("CeleTech/Build Shuttle Vapor/macOS")]
    public static void BuildMacOS()
    {
        BuildForTarget(BuildTarget.StandaloneOSX, "macos");
    }

    [MenuItem("CeleTech/Build Shuttle Vapor/Linux")]
    public static void BuildLinux()
    {
        BuildForTarget(BuildTarget.StandaloneLinux64, "linux");
    }

    [MenuItem("CeleTech/Build Shuttle Vapor/All Installed Platforms")]
    public static void BuildAll()
    {
        BuildIfSupported(BuildTarget.StandaloneWindows64, "windows");
        BuildIfSupported(BuildTarget.StandaloneOSX, "macos");
        BuildIfSupported(BuildTarget.StandaloneLinux64, "linux");
    }

    private static void BuildIfSupported(BuildTarget target, string platformDirectory)
    {
        if (!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Standalone, target))
        {
            Debug.LogWarning("Skipping uninstalled AssetBundle build target: " + target);
            return;
        }

        BuildForTarget(target, platformDirectory);
    }

    private static void BuildForTarget(BuildTarget target, string platformDirectory)
    {
        EnsureTargetSupported(target);
        EnsureMaterialAsset();

        string outputDirectory = Path.Combine("BuildOutput", platformDirectory);
        Directory.CreateDirectory(outputDirectory);
        AssetBundleBuild build = new AssetBundleBuild();
        build.assetBundleName = BundleName;
        build.assetNames = new[] { ShaderAssetPath, MaterialAssetPath };
        AssetBundleManifest manifest = BuildPipeline.BuildAssetBundles(
            outputDirectory,
            new[] { build },
            BuildAssetBundleOptions.ChunkBasedCompression,
            target);
        if (manifest == null)
        {
            throw new InvalidOperationException(
                "BuildPipeline.BuildAssetBundles returned null for " + target + ".");
        }

        string builtBundlePath = Path.GetFullPath(Path.Combine(outputDirectory, BundleName));
        if (!File.Exists(builtBundlePath))
        {
            throw new FileNotFoundException("Expected shuttle vapor bundle was not produced.", builtBundlePath);
        }

        string targetPath = ResolveRimWorldModBundlePath(platformDirectory);
        Directory.CreateDirectory(Path.GetDirectoryName(targetPath));
        File.Copy(builtBundlePath, targetPath, true);
        WriteMetadata(targetPath, target, new[] { "CT_ShuttleVapor" });

        Debug.Log(
            "Built shuttle vapor AssetBundle with Unity " + Application.unityVersion +
            " target=" + target +
            " output=" + builtBundlePath +
            " copiedTo=" + targetPath);
    }

    private static void EnsureTargetSupported(BuildTarget target)
    {
        if (!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Standalone, target))
        {
            throw new InvalidOperationException(
                "Unity platform module is not installed for AssetBundle target " + target + ".");
        }
    }

    private static void EnsureMaterialAsset()
    {
        Shader shader = AssetDatabase.LoadAssetAtPath<Shader>(ShaderAssetPath);
        if (shader == null)
        {
            throw new FileNotFoundException("Required shuttle vapor shader is missing.", ShaderAssetPath);
        }

        Material material = AssetDatabase.LoadAssetAtPath<Material>(MaterialAssetPath);
        if (material == null)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(MaterialAssetPath));
            material = new Material(shader);
            material.name = Path.GetFileNameWithoutExtension(MaterialAssetPath);
            AssetDatabase.CreateAsset(material, MaterialAssetPath);
        }

        material.shader = shader;
        material.SetColor("_Color", new Color(0.88f, 0.96f, 1.00f, 1f));
        material.SetFloat("_Alpha", 0.55f);
        material.SetFloat("_WidthStart", 0.04f);
        material.SetFloat("_WidthPeak", 0.14f);
        material.SetFloat("_WidthEnd", 0.025f);
        material.SetFloat("_PeakPos", 0.25f);
        material.SetFloat("_EdgeFeather", 0.035f);
        material.SetFloat("_RootFade", 0.035f);
        material.SetFloat("_TailFadeStart", 0.90f);
        material.SetFloat("_CenterPower", 1.10f);
        material.SetFloat("_NoiseScaleX", 6.5f);
        material.SetFloat("_NoiseScaleY", 1.8f);
        material.SetFloat("_NoiseStrengthFront", 0.04f);
        material.SetFloat("_NoiseStrengthTail", 0.35f);
        material.SetFloat("_TailNoiseStart", 0.62f);
        material.SetFloat("_FlowSpeed", 0.20f);
        material.SetFloat("_Dissolve", 0.08f);
        material.SetFloat("_TailBreakup", 0.35f);
        material.SetFloat("_CurlAmp", 0.006f);
        material.SetFloat("_CurlFreq", 2.0f);
        material.SetFloat("_MotionMultiplier", 1f);
        material.SetFloat("_DetailLayer", 0f);
        EditorUtility.SetDirty(material);
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();
    }

    private static string ResolveRimWorldModBundlePath(string platformDirectory)
    {
        string modRoot = ResolveModRoot();
        return Path.GetFullPath(Path.Combine(
            modRoot,
            "Assets",
            "AssetBundles",
            platformDirectory,
            BundleName));
    }

    private static string ResolveModRoot()
    {
        string configuredRoot = Environment.GetEnvironmentVariable(ModRootEnvironmentVariable);
        string resolvedRoot;
        if (!string.IsNullOrWhiteSpace(configuredRoot))
        {
            resolvedRoot = Path.GetFullPath(configuredRoot.Trim().Trim('"'));
        }
        else
        {
            DirectoryInfo projectRoot = new DirectoryInfo(Path.GetDirectoryName(Application.dataPath));
            DirectoryInfo parent = projectRoot.Parent;
            if (parent == null)
            {
                throw new InvalidOperationException(
                    "Could not resolve RimWorld mod root. Set " +
                    ModRootEnvironmentVariable +
                    " before building relocated shader projects.");
            }

            resolvedRoot = parent.FullName;
        }

        if (!Directory.Exists(Path.Combine(resolvedRoot, "About")) ||
            !Directory.Exists(Path.Combine(resolvedRoot, "Assets")))
        {
            throw new DirectoryNotFoundException(
                "Configured CeleTech Shuttle mod root is invalid: " + resolvedRoot);
        }

        return resolvedRoot;
    }

    private static void WriteMetadata(
        string bundlePath,
        BuildTarget target,
        string[] expectedAssets)
    {
        string hash;
        using (SHA256 sha = SHA256.Create())
        using (FileStream stream = File.OpenRead(bundlePath))
        {
            byte[] bytes = sha.ComputeHash(stream);
            StringBuilder builder = new StringBuilder(bytes.Length * 2);
            for (int i = 0; i < bytes.Length; i++)
            {
                builder.Append(bytes[i].ToString("x2"));
            }

            hash = builder.ToString();
        }

        string json = "{\n" +
            "  \"bundle\": \"" + BundleName + "\",\n" +
            "  \"buildTarget\": \"" + target + "\",\n" +
            "  \"unityVersion\": \"" + Application.unityVersion + "\",\n" +
            "  \"expectedAssets\": [\"" + string.Join("\", \"", expectedAssets) + "\"],\n" +
            "  \"sha256\": \"" + hash + "\"\n" +
            "}\n";
        File.WriteAllText(bundlePath + ".metadata.json", json, new UTF8Encoding(false));
    }
}
