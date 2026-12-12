using System;
using System.Collections.Generic;
using CeleTech.ShuttleExtension.ModularShuttle.Rendering.CustomShaders;

namespace CeleTech.ShuttleExtension.ShaderCompatibilityTests
{
    internal static class Program
    {
        private static int assertions;

        private static int Main()
        {
            try
            {
                TestMaterialValidator();
                TestPlatformResolver();
                Console.WriteLine("PASS shader compatibility focused tests. assertions=" + assertions);
                return 0;
            }
            catch (Exception exception)
            {
                Console.Error.WriteLine("FAIL shader compatibility focused tests: " + exception.Message);
                return 1;
            }
        }

        private static void TestMaterialValidator()
        {
            CustomShaderMaterialContract contract = new CustomShaderMaterialContract(
                "Expected/Shader",
                new[] { "_MainTex", "_Strength" },
                true);

            AssertReason(
                new FakeMaterialProbe(false, false, false, false, null, null),
                contract,
                CustomShaderMaterialValidationReason.MaterialNull);
            AssertReason(
                new FakeMaterialProbe(true, true, true, true, "Expected/Shader", AllProperties()),
                contract,
                CustomShaderMaterialValidationReason.BadMaterial);
            AssertReason(
                new FakeMaterialProbe(true, false, false, false, null, AllProperties()),
                contract,
                CustomShaderMaterialValidationReason.ShaderNull);
            AssertReason(
                new FakeMaterialProbe(true, false, true, false, "Expected/Shader", AllProperties()),
                contract,
                CustomShaderMaterialValidationReason.ShaderUnsupported);
            AssertReason(
                new FakeMaterialProbe(true, false, true, true, "Wrong/Shader", AllProperties()),
                contract,
                CustomShaderMaterialValidationReason.UnexpectedShader);
            AssertReason(
                new FakeMaterialProbe(
                    true,
                    false,
                    true,
                    true,
                    "Expected/Shader",
                    new HashSet<string>(StringComparer.Ordinal) { "_MainTex" }),
                contract,
                CustomShaderMaterialValidationReason.MissingProperty);

            CustomShaderMaterialValidationResult valid =
                ShuttleCustomShaderMaterialValidator.Validate(
                    new FakeMaterialProbe(
                        true,
                        false,
                        true,
                        true,
                        "Expected/Shader",
                        AllProperties()),
                    contract);
            Assert(valid.IsValid, "Expected a fully valid material probe.");
            AssertEqual(CustomShaderMaterialValidationReason.Valid, valid.ReasonCode, "valid reason");
            Assert(
                ShuttleCustomShaderDrawGate.AllowsCustomRendering(valid),
                "Valid material should enter the custom draw path.");
            Assert(
                !ShuttleCustomShaderDrawGate.AllowsCustomRendering(
                    new CustomShaderMaterialValidationResult(
                        false,
                        CustomShaderMaterialValidationReason.ShaderUnsupported,
                        null)),
                "Invalid material must not enter the custom draw path.");
        }

        private static void TestPlatformResolver()
        {
            string[] legacy =
            {
                "1.6/AssetBundles/shuttlepaint",
                "AssetBundles/shuttlepaint",
                "Assets/AssetBundles/shuttlepaint"
            };

            string[] windows = ShuttlePlatformAssetBundlePathResolver.GetCandidateRelativePaths(
                ShuttleAssetBundlePlatform.Windows,
                legacy);
            AssertEqual(6, windows.Length, "Windows candidate count");
            AssertEqual(
                "1.6/AssetBundles/windows/shuttlepaint",
                windows[0],
                "Windows platform candidate first");
            AssertEqual(
                "1.6/AssetBundles/shuttlepaint",
                windows[3],
                "Windows legacy fallback retained");

            string[] macos = ShuttlePlatformAssetBundlePathResolver.GetCandidateRelativePaths(
                ShuttleAssetBundlePlatform.MacOS,
                legacy);
            AssertEqual(3, macos.Length, "macOS candidate count");
            AssertEqual(
                "1.6/AssetBundles/macos/shuttlepaint",
                macos[0],
                "macOS platform candidate");
            Assert(!Contains(macos, legacy[0]), "macOS must not include legacy Windows fallback.");

            string[] linux = ShuttlePlatformAssetBundlePathResolver.GetCandidateRelativePaths(
                ShuttleAssetBundlePlatform.Linux,
                legacy);
            AssertEqual(3, linux.Length, "Linux candidate count");
            Assert(!Contains(linux, legacy[0]), "Linux must not include legacy Windows fallback.");

            string[] unknown = ShuttlePlatformAssetBundlePathResolver.GetCandidateRelativePaths(
                ShuttleAssetBundlePlatform.Unknown,
                legacy);
            AssertEqual(0, unknown.Length, "Unknown platform candidates");

            HashSet<string> existingWindows = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
            {
                legacy[0]
            };
            ShuttleAssetBundlePathSelection windowsLegacy =
                ShuttlePlatformAssetBundlePathResolver.SelectFirstExisting(
                    ShuttleAssetBundlePlatform.Windows,
                    legacy,
                    existingWindows.Contains);
            Assert(windowsLegacy.Found, "Windows should select an existing legacy bundle.");
            AssertEqual(legacy[0], windowsLegacy.SelectedRelativePath, "Windows legacy selection");

            ShuttleAssetBundlePathSelection macRejectsLegacy =
                ShuttlePlatformAssetBundlePathResolver.SelectFirstExisting(
                    ShuttleAssetBundlePlatform.MacOS,
                    legacy,
                    existingWindows.Contains);
            Assert(!macRejectsLegacy.Found, "macOS must reject a legacy-only bundle.");

            HashSet<string> existingMac = new HashSet<string>(StringComparer.OrdinalIgnoreCase)
            {
                "Assets/AssetBundles/macos/shuttlepaint"
            };
            ShuttleAssetBundlePathSelection macSelection =
                ShuttlePlatformAssetBundlePathResolver.SelectFirstExisting(
                    ShuttleAssetBundlePlatform.MacOS,
                    legacy,
                    existingMac.Contains);
            Assert(macSelection.Found, "macOS should select its platform bundle.");
            AssertEqual(
                "Assets/AssetBundles/macos/shuttlepaint",
                macSelection.SelectedRelativePath,
                "macOS platform selection");

            ShuttleAssetBundlePathSelection missing =
                ShuttlePlatformAssetBundlePathResolver.SelectFirstExisting(
                    ShuttleAssetBundlePlatform.Linux,
                    legacy,
                    delegate { return false; });
            Assert(!missing.Found, "Missing platform bundle should return not found.");
        }

        private static HashSet<string> AllProperties()
        {
            return new HashSet<string>(StringComparer.Ordinal)
            {
                "_MainTex",
                "_Strength"
            };
        }

        private static void AssertReason(
            FakeMaterialProbe probe,
            CustomShaderMaterialContract contract,
            string expectedReason)
        {
            CustomShaderMaterialValidationResult result =
                ShuttleCustomShaderMaterialValidator.Validate(probe, contract);
            Assert(!result.IsValid, "Expected invalid result for " + expectedReason + ".");
            AssertEqual(expectedReason, result.ReasonCode, expectedReason + " reason");
        }

        private static bool Contains(string[] values, string value)
        {
            for (int i = 0; i < values.Length; i++)
            {
                if (string.Equals(values[i], value, StringComparison.OrdinalIgnoreCase))
                {
                    return true;
                }
            }

            return false;
        }

        private static void Assert(bool condition, string message)
        {
            assertions++;
            if (!condition)
            {
                throw new InvalidOperationException(message);
            }
        }

        private static void AssertEqual<T>(T expected, T actual, string label)
        {
            assertions++;
            if (!EqualityComparer<T>.Default.Equals(expected, actual))
            {
                throw new InvalidOperationException(
                    label + ": expected=" + expected + " actual=" + actual);
            }
        }

        private struct FakeMaterialProbe : ICustomShaderMaterialProbe
        {
            private readonly HashSet<string> properties;

            internal FakeMaterialProbe(
                bool materialExists,
                bool isBadMaterial,
                bool shaderExists,
                bool shaderSupported,
                string shaderName,
                HashSet<string> properties)
            {
                this.MaterialExists = materialExists;
                this.IsBadMaterial = isBadMaterial;
                this.ShaderExists = shaderExists;
                this.ShaderSupported = shaderSupported;
                this.ShaderName = shaderName;
                this.properties = properties;
            }

            public bool MaterialExists { get; private set; }

            public bool IsBadMaterial { get; private set; }

            public bool ShaderExists { get; private set; }

            public bool ShaderSupported { get; private set; }

            public string ShaderName { get; private set; }

            public bool HasProperty(string propertyName)
            {
                return this.properties != null && this.properties.Contains(propertyName);
            }
        }
    }
}
