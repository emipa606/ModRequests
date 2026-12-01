using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Verse;
using Verse.AI;

namespace SentientAnimals 
{
    [HarmonyPatch(typeof(CaravanExitMapUtility), nameof(CaravanExitMapUtility.CanExitMapAndJoinOrCreateCaravanNow))]
    public static class CanExitMapAndJoinOrCreateCaravanNow_Patch
    {
        public static void Postfix(Pawn pawn, ref bool __result)
        {
            if(__result == false)
            {
                if (!pawn.RaceProps.Humanlike && pawn.Faction == Faction.OfPlayerSilentFail && pawn.IsSentient())
                {
                    __result = true;
                }
            }
            
        }
    }

};

