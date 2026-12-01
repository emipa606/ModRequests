using System.Collections.Generic;
using System.Linq;
using System.Reflection.Emit;
using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Verse;

namespace SentientAnimals 
{

    [HarmonyPatch(typeof(CaravanExitMapUtility), nameof(CaravanExitMapUtility.ExitMapAndJoinOrCreateCaravan))]
    public static class ExitMapAndJoinOrCreateCaravan_Patch
    {
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var ShouldPass = AccessTools.Method(typeof(ExitMapAndJoinOrCreateCaravan_Patch), nameof(ExitMapAndJoinOrCreateCaravan_Patch.ShouldPass));
            var codes = instructions.ToList();
            var patched = false;
            var label = generator.DefineLabel();
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && i > 1 && codes[i + 1].OperandIs(AccessTools.Method(typeof(Pawn), "get_IsColonist")))//code = ldarg.0(pawn)
                {
                    yield return new CodeInstruction(OpCodes.Call, ShouldPass);
                    yield return new CodeInstruction(OpCodes.Brtrue_S, codes[i + 2].operand);
                    yield return new CodeInstruction(OpCodes.Ldarg_0) { labels = new List<Label> { label } } ;
                    patched = true;
                }
            }

            if (!patched)
            {
                Log.Error("[SentientAnimals] CaravanExitMapUtility:ExitMapAndJoinOrCreateCaravan Transpiler failed");
            }
        }

        public static bool ShouldPass(Pawn pawn)
        {
            return pawn.Faction == Faction.OfPlayerSilentFail && pawn.IsSentient();
        }
    }
};

