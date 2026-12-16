using HarmonyLib;
using RimWorld;
using System.Collections.Generic;
using System.Reflection;
using UnityEngine;
using Verse;

namespace UseMinifiedBuildings;

public class UseMinifiedBuildings : Mod
{
    public static UseMinifiedBuildingsSettings settings;

    private string settings_buffer_maxHaulDistance;

    public UseMinifiedBuildings(ModContentPack pack) : base(pack)
    {
        settings = GetSettings<UseMinifiedBuildingsSettings>();

        Harmony harmony = new Harmony("UseMinifiedBuildings");

        MethodInfo GenConstruct_PlaceBlueprintForBuild = AccessTools.Method(typeof(GenConstruct), nameof(GenConstruct.PlaceBlueprintForBuild));
        MethodInfo UseMinifiedBuildings_Patch_PlaceBlueprintForBuild = AccessTools.Method(typeof(Patch_PlaceBlueprintForBuild), "Prefix");
        harmony.Patch(GenConstruct_PlaceBlueprintForBuild, prefix: UseMinifiedBuildings_Patch_PlaceBlueprintForBuild);
    }

    public override string SettingsCategory()
    {
        return "Use Minified Buildings";
    }

    public override void DoSettingsWindowContents(Rect inRect)
    {
        Listing_Standard ls = new Listing_Standard();

        ls.Begin(inRect);

        if (ls.RadioButton("Mode 1: Closest item, regardless of quality", settings.haulingMode == 0)) settings.haulingMode = 0;
        if (ls.RadioButton("Mode 2: Best quality item, regardless of distance", settings.haulingMode == 1)) settings.haulingMode = 1;

        ls.Gap();

        if (settings_buffer_maxHaulDistance == null) settings_buffer_maxHaulDistance = settings.maxHaulDistance.ToString();
        ls.TextFieldNumericLabeled("Max hauling distance to deploy (0=infinite)", ref settings.maxHaulDistance, ref settings_buffer_maxHaulDistance, 0f, 500f);

        // Dropdown on MinifiedBuildings
        Rect dropdownRect = ls.GetRect(24f);
        Widgets.Label(dropdownRect.LeftHalf(), "Minimal quality fallback");

        if (Widgets.ButtonText(dropdownRect.RightHalf(), settings.minQualityToDeploy.ToString()))
        {
            List<FloatMenuOption> options = new List<FloatMenuOption>();

            // Loop through all existing QualityCategory enum values (handles mods adding more)
            foreach (QualityCategory quality in System.Enum.GetValues(typeof(QualityCategory)))
            {
                options.Add(new FloatMenuOption(quality.ToString(), () =>
                {
                    settings.minQualityToDeploy = quality;
                }));
            }

            Find.WindowStack.Add(new FloatMenu(options));
        }

        ls.Label("Notice: You can hold SHIFT key to disable UseMinifiedBuildings for your currently placed item.");
        ls.Label("Notice2: If you will hold ALT when placing items in Mode 2, then instead of your BEST quality you will place SECOND BEST, unless there is no second best quality...");

        ls.End();

        base.DoSettingsWindowContents(inRect);
    }
}
