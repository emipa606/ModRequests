using HarmonyLib;
using RimWorld;
using Verse;
using Verse.AI;

namespace SentientAnimals 
{
    [HarmonyPatch(typeof(Building_Door), nameof(Building_Door.CanPhysicallyPass))]
    public static class CanPhysicallyPass_Patch
    {
        public static void Postfix(Building_Door __instance,Pawn p, ref bool __result)
        {
            if(__result == false && p.RaceProps.Roamer)
            {
                if (p.IsSentient())
                {
                    if(!__instance.FreePassage && !__instance.PawnCanOpen(p))
                    {
                        __result = true;
                    }
                }
            }
            
        }
    }
};

