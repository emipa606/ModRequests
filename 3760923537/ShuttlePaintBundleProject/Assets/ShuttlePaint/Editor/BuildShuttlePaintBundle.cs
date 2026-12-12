using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using UnityEditor;
using UnityEngine;

public static class BuildShuttlePaintBundle
{
    private const string BundleName = "shuttlepaint";
    private const string MaterialAssetPath = "Assets/ShuttlePaint/Materials/CT_ShuttlePaintOverlay.mat";
    private const string ShaderAssetPath = "Assets/ShuttlePaint/Shaders/CMC_ShuttlePaint_RGBMask.shader";

    [MenuItem("CeleTech/Build Shuttle Paint/Windows")]
    public static void Build()
    {
        BuildWindows();
    }

    public static void BuildWindows()
    {
        BuildForTarget(BuildTarget.StandaloneWindows64, "windows");
    }

    [MenuItem("CeleTech/Build Shuttle Paint/macOS")]
    public static void BuildMacOS()
    {
        BuildForTarget(BuildTarget.StandaloneOSX, "macos");
    }

    [MenuItem("CeleTech/Build Shuttle Paint/Linux")]
    public static void BuildLinux()
    {
        BuildForTarget(BuildTarget.StandaloneLinux64, "linux");
    }

    [MenuItem("CeleTech/Build Shuttle Paint/All Installed Platforms")]
    public static void BuildAll()
    {
        CeleTechBundleBuildUtility.BuildAllInstalled(BuildForTarget);
    }

    private static void BuildForTarget(BuildTarget target, string platformDirectory)
    {
        if (AssetDatabase.LoadAssetAtPath<Material>(MaterialAssetPath) == null)
        {
            throw new FileNotFoundException("Required shuttle paint material is missing.", MaterialAssetPath);
        }

        if (AssetDatabase.LoadAssetAtPath<Shader>(ShaderAssetPath) == null)
        {
            throw new FileNotFoundException("Required shuttle paint shader is missing.", ShaderAssetPath);
        }

        CeleTechBundleBuildUtility.BuildAndCopy(
            BundleName,
            target,
            platformDirectory,
            new[] { MaterialAssetPath, ShaderAssetPath },
            new[] { "CT_ShuttlePaintOverlay" });
    }
}

internal static class CeleTechBundleBuildUtility
{
    private const string OutputDirectory = "BuildOutput";
    private const string ModRootEnvironmentVariable = "CELETECH_SHUTTLE_MOD_ROOT";

    internal static void BuildAllInstalled(Action<BuildTarget, string> build)
    {
        BuildIfSupported(build, BuildTarget.StandaloneWindows64, "windows");
        BuildIfSupported(build, BuildTarget.StandaloneOSX, "macos");
        BuildIfSupported(build, BuildTarget.StandaloneLinux64, "linux");
    }

    internal static void BuildAndCopy(
        string bundleName,
        BuildTarget target,
        string platformDirectory,
        string[] assetPaths,
        string[] expectedAssets)
    {
        EnsureTargetSupported(target);
        string targetOutputDirectory = Path.Combine(OutputDirectory, platformDirectory);
        Directory.CreateDirectory(targetOutputDirectory);

        AssetBundleBuild build = new AssetBundleBuild();
        build.assetBundleName = bundleName;
        build.assetNames = assetPaths;
        AssetBundleManifest manifest = BuildPipeline.BuildAssetBundles(
            targetOutputDirectory,
            new[] { build },
            BuildAssetBundleOptions.ChunkBasedCompression,
            target);
        if (manifest == null)
        {
            throw new InvalidOperationException(
                "BuildPipeline.BuildAssetBundles returned null for " + target + ".");
        }

        string builtBundlePath = Path.GetFullPath(Path.Combine(targetOutputDirectory, bundleName));
        if (!File.Exists(builtBundlePath))
        {
            throw new FileNotFoundException("Expected AssetBundle was not produced.", builtBundlePath);
        }

        string modRoot = ResolveModRoot();
        string destinationDirectory = Path.Combine(
            modRoot,
            "Assets",
            "AssetBundles",
            platformDirectory);
        Directory.CreateDirectory(destinationDirectory);
        string destinationPath = Path.Combine(destinationDirectory, bundleName);
        File.Copy(builtBundlePath, destinationPath, true);
        WriteMetadata(destinationPath, bundleName, target, expectedAssets);

        Debug.Log(
            "Built AssetBundle '" + bundleName + "' with Unity " + Application.unityVersion +
            " target=" + target +
            " output=" + builtBundlePath +
            " copiedTo=" + destinationPath);
    }

    internal static string ResolveModRoot()
    {
        string configuredRoot = Environment.GetEnvironmentVariable(ModRootEnvironmentVariable);
        if (!string.IsNullOrWhiteSpace(configuredRoot))
        {
            string resolvedConfiguredRoot = Path.GetFullPath(
                configuredRoot.Trim().Trim('"'));
            ValidateModRoot(resolvedConfiguredRoot, ModRootEnvironmentVariable);
            return resolvedConfiguredRoot;
        }

        DirectoryInfo projectRoot = new DirectoryInfo(Path.GetDirectoryName(Application.dataPath));
        DirectoryInfo modRoot = projectRoot.Parent;
        if (modRoot == null)
        {
            throw new InvalidOperationException(
                "Could not resolve RimWorld mod root. Set " +
                ModRootEnvironmentVariable +
                " before building relocated shader projects.");
        }

        ValidateModRoot(modRoot.FullName, "Unity project parent fallback");
        return modRoot.FullName;
    }

    private static void ValidateModRoot(string modRoot, string source)
    {
        if (string.IsNullOrEmpty(modRoot) ||
            !Directory.Exists(Path.Combine(modRoot, "About")) ||
            !Directory.Exists(Path.Combine(modRoot, "Assets")))
        {
            throw new DirectoryNotFoundException(
                "Configured CeleTech Shuttle mod root is invalid. source=" + source +
                " path=" + (modRoot ?? "null"));
        }
    }

    private static void BuildIfSupported(
        Action<BuildTarget, string> build,
        BuildTarget target,
        string platformDirectory)
    {
        if (!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Standalone, target))
        {
            Debug.LogWarning("Skipping uninstalled AssetBundle build target: " + target);
            return;
        }

        build(target, platformDirectory);
    }

    private static void EnsureTargetSupported(BuildTarget target)
    {
        if (!BuildPipeline.IsBuildTargetSupported(BuildTargetGroup.Standalone, target))
        {
            throw new InvalidOperationException(
                "Unity platform module is not installed for AssetBundle target " + target + ".");
        }
    }

    private static void WriteMetadata(
        string bundlePath,
        string bundleName,
        BuildTarget target,
        string[] expectedAssets)
    {
        string hash;
        using (SHA256 sha = SHA256.Create())
        using (FileStream stream = File.OpenRead(bundlePath))
        {
            byte[] bytes = sha.ComputeHash(stream);
            StringBuilder hashBuilder = new StringBuilder(bytes.Length * 2);
            for (int i = 0; i < bytes.Length; i++)
            {
                hashBuilder.Append(bytes[i].ToString("x2"));
            }

            hash = hashBuilder.ToString();
        }

        StringBuilder assetsJson = new StringBuilder();
        for (int i = 0; i < expectedAssets.Length; i++)
        {
            if (i > 0)
            {
                assetsJson.Append(", ");
            }

            assetsJson.Append('"').Append(expectedAssets[i].Replace("\"", "\\\"")).Append('"');
        }

        string json = "{\n" +
            "  \"bundle\": \"" + bundleName + "\",\n" +
            "  \"buildTarget\": \"" + target + "\",\n" +
            "  \"unityVersion\": \"" + Application.unityVersion + "\",\n" +
            "  \"expectedAssets\": [" + assetsJson + "],\n" +
            "  \"sha256\": \"" + hash + "\"\n" +
            "}\n";
        File.WriteAllText(bundlePath + ".metadata.json", json, new UTF8Encoding(false));
    }
}
