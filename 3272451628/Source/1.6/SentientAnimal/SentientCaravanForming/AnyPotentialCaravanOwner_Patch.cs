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
    //Replace by IsOwner()
    /*
    [HarmonyPatch(typeof(TransportersArrivalActionUtility), nameof(TransportersArrivalActionUtility.AnyPotentialCaravanOwner))]
    public static class AnyPotentialCaravanOwner_Patch
    {
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var IsSentient = AccessTools.Method(typeof(SentientUtility), "IsSentient");
            var codes = instructions.ToList();
            var patched = false;
            var label = generator.DefineLabel();
            var skiplabel = generator.DefineLabel();
            var labledcodeindex = 0;
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && i > 0 && code.opcode == OpCodes.Brfalse_S && codes[i+ 1].opcode == OpCodes.Ldloc_3)//code = ldarg.0(pawn)
                {
                    yield return new CodeInstruction(OpCodes.Ldloc_3);
                    yield return new CodeInstruction(OpCodes.Call, IsSentient);
                    yield return new CodeInstruction(OpCodes.Brfalse_S, skiplabel);
                    codes[i + 1].labels.Add(skiplabel);
                    yield return new CodeInstruction(OpCodes.Ldsfld, AccessTools.Field(typeof(SentientAnimalsMod), nameof(SentientAnimalsMod.settings)));
                    yield return new CodeInstruction(OpCodes.Ldfld, AccessTools.Field(typeof(SentientAnimalsSettings), nameof(SentientAnimalsSettings.enableHumanlikeOrderForSentient)));
                    yield return new CodeInstruction(OpCodes.Brfalse_S, skiplabel);
                    yield return new CodeInstruction(OpCodes.Ldloc_3);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method("Verse.Pawn:get_Faction"));
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method("RimWorld.Faction:get_IsPlayer"));
                    yield return new CodeInstruction(OpCodes.Brtrue_S, label);
                    var index = i;
                    while(true)
                    {
                        var futurecode = codes[index];
                        if(futurecode.opcode == OpCodes.Ldc_I4_1)
                        {
                            labledcodeindex = index;
                            codes[index].labels.Add(label);
                            break;
                        }
                        index++;
                    }
                    patched = true;
                }
            }
            if (!patched || !codes[labledcodeindex].labels.Contains(label))
            {
                Log.Error("[SentientAnimals] TransportersArrivalActionUtility:AnyPotentialCaravanOwner Transpiler failed");
            }
        }
    }
    */

};

