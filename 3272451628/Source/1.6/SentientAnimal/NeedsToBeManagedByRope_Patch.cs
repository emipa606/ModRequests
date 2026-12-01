using HarmonyLib;
using Verse;
using RimWorld.Planet;

namespace SentientAnimals

{
    [HarmonyPatch(typeof(AnimalPenUtility), "NeedsToBeManagedByRope")]
    public class NeedsToBeManagedByRope_Patch
    {
        public static void Postfix(Pawn pawn, ref bool __result)
        {
            if (__result == true)
            {
                if(pawn.IsSentient())
                {
                    __result = false;
                }                
            }
        }
    }

};

