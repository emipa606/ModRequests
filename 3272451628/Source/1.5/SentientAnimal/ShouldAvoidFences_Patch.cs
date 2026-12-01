using HarmonyLib;
using RimWorld;
using Verse;

namespace SentientAnimals
{
    [HarmonyPatch(typeof(Pawn), "ShouldAvoidFences",MethodType.Getter)]
    public static class ShouldAvoidFences_Patch
    {
        private static void Postfix(Pawn __instance,ref bool __result)
        {
            if(__instance.def.race.FenceBlocked && __result == true)
            {
                if(__instance.IsSentient())
                {
                    __result = false;
                }
            }
        }
    }
};

