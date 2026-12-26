using System;
using System.Collections.Generic;
using System.Linq;
using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Vehicles;
using Vehicles.World;
using Verse;

namespace LandOnOutposts
{
    [StaticConstructorOnStartup]
    public static class LandOnOutpostsMod
    {
        public static Type OutpostType;

        static LandOnOutpostsMod()
        {
            OutpostType = AccessTools.TypeByName("Outposts.Outpost");
            if (OutpostType == null)
            {
                Log.Error("[LandOnOutposts] Could not find Outposts.Outpost type. " +
                          "Is Vanilla Outposts Expanded loaded?");
                return;
            }

            var harmony = new Harmony("rocket.landonoutposts");
            harmony.PatchAll();
            Log.Message("[LandOnOutposts] All patches applied successfully.");
        }

        public static bool IsPlayerOutpost(WorldObject wo)
        {
            return OutpostType != null
                && OutpostType.IsInstanceOfType(wo)
                && wo.Faction == Faction.OfPlayer;
        }

        public static bool TileHasPlayerOutpost(int tile)
        {
            return Find.WorldObjects.ObjectsAt(tile).Any(IsPlayerOutpost);
        }
    }

    [HarmonyPatch(typeof(LaunchProtocol), nameof(LaunchProtocol.GetArrivalOptions))]
    public static class Patch_LaunchProtocol_GetArrivalOptions
    {
        static void Postfix(LaunchProtocol __instance,
                           ref IEnumerable<ArrivalOption> __result,
                           GlobalTargetInfo target)
        {
            if (!target.IsValid || target.Tile < 0)
                return;

            if (!LandOnOutpostsMod.TileHasPlayerOutpost(target.Tile))
                return;

            // Materialize to check if any options were already provided
            var resultList = __result?.ToList() ?? new List<ArrivalOption>();

            // If there are already valid options, don't interfere
            if (resultList.Count > 0)
            {
                __result = resultList;
                return;
            }

            // Use VF's built-in ArrivalAction_LandToCaravan this is the
            // same action used for "FormCaravanHere" on empty tiles.
            // It calls AerialVehicleInFlight.SwitchToCaravan() which
            // properly creates a VehicleCaravan via CaravanHelper.
            var arrivalAction = new ArrivalAction_LandToCaravan(__instance.Vehicle);
            resultList.Add(new ArrivalOption("Land at outpost", arrivalAction));
            __result = resultList;
        }
    }
}