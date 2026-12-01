using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Verse;

namespace SentientAnimals
{
    [HarmonyPatch(typeof(CaravanUtility), "IsOwner")]
    public static class IsOwner_Patch
    {
        public static void Postfix(Pawn pawn, Faction caravanFaction,ref bool __result)
        {
            if(__result == false && SentientAnimalsMod.settings.enableHumanlikeOrderForSentient && pawn != null &&  pawn.IsSentient())
            {
                if(pawn.Faction == caravanFaction)
                {
                    __result = true;
                }
            }
        }
    }

};

