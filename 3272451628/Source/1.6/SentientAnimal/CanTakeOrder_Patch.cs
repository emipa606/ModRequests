using HarmonyLib;
using RimWorld;
using Verse;

namespace SentientAnimals
{
    [HarmonyPatch(typeof(Pawn), nameof(Pawn.CanTakeOrder),MethodType.Getter)]
    public static class CanTakeOrder_Patch
    {
        public static void Postfix(Pawn __instance, ref bool __result)
        {
            if (__instance.IsSentient())
            {
                __result = true;
            }
        }
    }
};

