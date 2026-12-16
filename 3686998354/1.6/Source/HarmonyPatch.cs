using RimWorld;
using System.Linq;
using UnityEngine;
using Verse;

namespace UseMinifiedBuildings;

// Intercept building blueprints and replace with install blueprints if there are minified options available
public class Patch_PlaceBlueprintForBuild
{
    static bool Prefix(BuildableDef sourceDef, ref IntVec3 center, ref Map map, ref Rot4 rotation, ref Faction faction, ref ThingDef stuff, Precept_ThingStyle styleSource, ThingStyleDef styleDef, ref Blueprint_Build __result)
    {
        // If NPC faction tried to place blueprint, then don't intervene with out patch
        if (faction?.IsPlayer != true) return true;

        // If we don't want to use mod, then don't patch.
        if (Input.GetKey(KeyCode.LeftShift) || Input.GetKey(KeyCode.RightShift)) return true;

        // We will try to get best minified thing that is both closest and of a suitable quality
        var toInstall = GetBestCandidate(sourceDef, center, map, faction, stuff);

        // If we didn't found one, then don't bother.
        if (toInstall == null) return true;

        // Else, throw a installation blueprint.
        GenConstruct.PlaceBlueprintForInstall(toInstall, center, map, rotation, faction);

        // Rimworld 1.3 uses the result to set faction style for new buildings, but the style should already be set since it's an existing building.
        // Might miss style update if the player uninstalls unclaimed buildings, we will have to see when we can test with Ideology
        __result = CreateFakeBlueprintBuild(sourceDef, faction, stuff);
        return false;
    }

    private static Blueprint_Build CreateFakeBlueprintBuild(BuildableDef sourceDef, Faction faction, ThingDef stuff)
    {
        var blueprintBuild = (Blueprint_Build)ThingMaker.MakeThing(sourceDef.blueprintDef);
        blueprintBuild.SetFactionDirect(faction);
        blueprintBuild.stuffToUse = stuff;
        return blueprintBuild;
    }

    private static MinifiedThing GetBestCandidate(BuildableDef sourceDef, IntVec3 center, Map map, Faction faction, ThingDef stuff)
    {
        // We want to find all minified buildings that match next requirements:
        // 1. Minified item is one that we want to build
        // 2. Minified item material matches one we ordered
        // 3. Minified item is not forbidden
        // 4. Minified item have no order to install it elsewhere
        // 5. Either minified building doesn't have quality, or its quality exceeding or equal to what we want.
        // 6. It is within distance of reach (not too far)
        var matches = map.listerThings.ThingsOfDef(ThingDefOf.MinifiedThing).OfType<MinifiedThing>()
            .Where(m =>
                   m.InnerThing.def == sourceDef
                && m.InnerThing.Stuff == stuff
                && !m.IsForbidden(faction)
                && InstallBlueprintUtility.ExistingBlueprintFor(m) == null
                && (!m.TryGetQuality(out QualityCategory qc) || qc >= UseMinifiedBuildings.settings.minQualityToDeploy)
                && !UseMinifiedBuildings.settings.IsTooFar(IntVec3Utility.ManhattanDistanceFlat(center, m.Position)))
            .ToList();

        // Of all items, we have two modes to consider
        MinifiedThing best = null;
        // Mode 1: Closest Distance, regardless of quality
        if (UseMinifiedBuildings.settings.haulingMode == 0)
        {
            best = matches
                   .OrderBy(t => IntVec3Utility.ManhattanDistanceFlat(center, t.Position))
                   .FirstOrDefault();
        }
        // Mode 2: Best quality, regardless of distance
        if (UseMinifiedBuildings.settings.haulingMode == 1)
        {
            var groupedByQuality = matches
                                   .GroupBy(t => t.TryGetQuality(out QualityCategory qc) ? qc : QualityCategory.Awful)
                                   .OrderByDescending(g => g.Key)
                                   .ToList();

            var targetGroup = (groupedByQuality.Count > 1 && (Input.GetKey(KeyCode.LeftAlt) || Input.GetKey(KeyCode.RightAlt))) ? groupedByQuality[1] : groupedByQuality.FirstOrDefault();

            if (targetGroup != null)
            {
                best = targetGroup
                       .OrderBy(t => IntVec3Utility.ManhattanDistanceFlat(center, t.Position))
                       .FirstOrDefault();
            }
        }

        // Return NULL if no items found, or best item else.
        return best;
    }
}