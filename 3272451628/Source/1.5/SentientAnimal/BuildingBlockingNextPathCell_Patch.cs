using HarmonyLib;
using RimWorld;
using Verse;
using Verse.AI;

namespace SentientAnimals 
{
    [HarmonyPatch(typeof(Pawn_PathFollower), nameof(Pawn_PathFollower.BuildingBlockingNextPathCell))]
    public static class BuildingBlockingNextPathCell_Patch//為了讓pather tick能計算移動%進而讓動物在過柵欄時能正確draw通過中的樣子(tweener)
    {
        public static void Postfix(Pawn_PathFollower __instance,Pawn ___pawn, ref Building __result)
        {
            if(__result != null && __result.def.IsFence && ___pawn.RaceProps.Roamer)
            {
                if (___pawn.IsSentient())
                {
                    __result = null;
                }
            }
            
        }
    }
};

