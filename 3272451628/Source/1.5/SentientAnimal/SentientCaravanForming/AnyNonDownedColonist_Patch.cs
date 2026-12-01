using System.Reflection.Emit;
using System.Linq;
using System.Collections.Generic;
using HarmonyLib;
using RimWorld;
using RimWorld.Planet;

using Verse;
using Verse.AI;

namespace SentientAnimals 
{
    [HarmonyPatch(typeof(TransportPodsArrivalActionUtility), nameof(TransportPodsArrivalActionUtility.AnyNonDownedColonist))]
    public static class AnyNonDownedColonist_Patch
    {
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var IsSentient = AccessTools.Method(typeof(SentientUtility), "IsSentient");
            var codes = instructions.ToList();
            var patched = false;
            var label = generator.DefineLabel();
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && i > 0 && code.OperandIs(AccessTools.Method("Verse.Pawn:get_IsColonist")))//code = ldarg.0(pawn)
                {
                    yield return new CodeInstruction(OpCodes.Brtrue_S, label);
                    codes[i + 2].labels.Add(label);
                    yield return new CodeInstruction(OpCodes.Ldsfld, AccessTools.Field(typeof(SentientAnimalsMod), nameof(SentientAnimalsMod.settings)));
                    yield return new CodeInstruction(OpCodes.Ldfld, AccessTools.Field(typeof(SentientAnimalsSettings), nameof(SentientAnimalsSettings.enableHumanlikeOrderForSentient)));
                    yield return codes[i + 1];//brfalse
                    yield return new CodeInstruction(OpCodes.Ldloc_3);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method("Verse.Pawn:get_Faction"));
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method("RimWorld.Faction:get_IsPlayer"));
                    yield return codes[i + 1];//brfalse
                    yield return new CodeInstruction(OpCodes.Ldloc_3);
                    yield return new CodeInstruction(OpCodes.Call, IsSentient);
                    patched = true;
                }
            }
            if (!patched)
            {
                Log.Error("[SentientAnimals] TransportPodsArrivalActionUtility:AnyNonDownedColonist Transpiler failed");
            }
        }
    }

};

