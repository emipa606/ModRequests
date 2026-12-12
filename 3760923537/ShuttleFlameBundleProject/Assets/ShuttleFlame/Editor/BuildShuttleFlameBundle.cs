using System;
using System.IO;
using System.Security.Cryptography;
using System.Text;
using UnityEditor;
using UnityEngine;

public static class BuildShuttleFlameBundle
{
    private const string ModRootEnvironmentVariable = "CELETECH_SHUTTLE_MOD_ROOT";
    private const string BundleName = "shuttleflame";
    private const string ShaderAssetPath = "Assets/ShuttleFlame/Shaders/CMC_ShuttleFlame.shader";
    private const string GlowMaterialAssetPath = "Assets/ShuttleFlame/Materials/CT_ShuttleFlameGlow.mat";
    private const string CoreMaterialAssetPath = "Assets/ShuttleFlame/Materials/CT_ShuttleFlameCore.mat";

    [MenuItem("CeleTech/Build Shuttle Flame/Windows")]
    public static void Build()
    {
        BuildWindows();
    }

    public static void BuildWindows()
    {
        BuildForTarget(BuildTarget.StandaloneWindows64, "windows");
    }

    [MenuItem("CeleTech/Build Shuttle Flame/macOS")]
    public static void BuildMacOS()
    {
        BuildForTarget(BuildTarget.StandaloneOSX, "macos");
    }

    [MenuItem("CeleTech/Build Shuttle Flame/Linux")]
    public static void BuildLinux()
    {
        BuildForTarget(BuildTarget.StandaloneLinux64, "linux");
    }

    [MenuItem("CeleTech/Build Shuttle Flame/All Installed Platforms")]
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
        EnsureMaterialAssets();

        string outputDirectory = Path.Combine("BuildOutput", platformDirectory);
        Directory.CreateDirectory(outputDirectory);
        AssetBundleBuild build = new AssetBundleBuild();
        build.assetBundleName = BundleName;
        build.assetNames = new[]
        {
            ShaderAssetPath,
            GlowMaterialAssetPath,
            CoreMaterialAssetPath
        };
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
            throw new FileNotFoundException("Expected shuttle flame bundle was not produced.", builtBundlePath);
        }

        string targetPath = ResolveRimWorldModBundlePath(platformDirectory);
        Directory.CreateDirectory(Path.GetDirectoryName(targetPath));
        File.Copy(builtBundlePath, targetPath, true);
        WriteMetadata(
            targetPath,
            target,
            new[] { "CT_ShuttleFlameGlow", "CT_ShuttleFlameCore" });

        Debug.Log(
            "Built shuttle flame AssetBundle with Unity " + Application.unityVersion +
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

    private static void EnsureMaterialAssets()
    {
        Shader shader = AssetDatabase.LoadAssetAtPath<Shader>(ShaderAssetPath);
        if (shader == null)
        {
            throw new FileNotFoundException("Required shuttle flame shader is missing.", ShaderAssetPath);
        }

        EnsureMaterialAsset(GlowMaterialAssetPath, shader, Color.white);
        EnsureMaterialAsset(CoreMaterialAssetPath, shader, Color.white);
        AssetDatabase.SaveAssets();
        AssetDatabase.Refresh();
    }

    private static void EnsureMaterialAsset(string assetPath, Shader shader, Color tint)
    {
        Material material = AssetDatabase.LoadAssetAtPath<Material>(assetPath);
        if (material == null)
        {
            Directory.CreateDirectory(Path.GetDirectoryName(assetPath));
            material = new Material(shader);
            material.name = Path.GetFileNameWithoutExtension(assetPath);
            AssetDatabase.CreateAsset(material, assetPath);
        }

        material.shader = shader;
        material.SetColor("_Color", tint);
        EditorUtility.SetDirty(material);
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
