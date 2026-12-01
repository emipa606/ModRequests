using System.Collections.Generic;
using System.Linq;
using System.Reflection.Emit;
using HarmonyLib;
using RimWorld;
using Verse;

namespace SentientAnimals {
    /*
    [HarmonyPatch(typeof(FloatMenuMakerMap), nameof(FloatMenuMakerMap.ChoicesAtFor))]
    public static class ChoicesAtFor_Patch
    {
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator ilg)
        {
            var IsSentient = AccessTools.Method(typeof(SentientUtility), nameof(SentientUtility.IsSentient));
            var codes = instructions.ToList();
            var label = ilg.DefineLabel();
            var settingofflabel = ilg.DefineLabel();
            var patched = false;
            var humanlikeorderindex = 0;
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && i > 1 && codes[i + 1].opcode == OpCodes.Callvirt  && codes[i + 1].OperandIs(AccessTools.Method(typeof(Pawn), "get_RaceProps")))//code = Ldarg_1(pawn)
                {
                    patched = true;
                    yield return new CodeInstruction(OpCodes.Pop);
                    yield return new CodeInstruction(OpCodes.Ldsfld,AccessTools.Field(typeof(SentientAnimalsMod),nameof(SentientAnimalsMod.settings)));
                    yield return new CodeInstruction(OpCodes.Ldfld, AccessTools.Field(typeof(SentientAnimalsSettings), nameof(SentientAnimalsSettings.enableHumanlikeOrderForSentient)));
                    yield return new CodeInstruction(OpCodes.Brfalse_S, settingofflabel);
                    yield return new CodeInstruction(OpCodes.Ldarg_1);
                    yield return new CodeInstruction(OpCodes.Call, IsSentient);
                    yield return new CodeInstruction(OpCodes.Brtrue_S, label);
                    var index = i;
                    while(true)
                    {
                        var futurecode = codes[index];
                        if(futurecode.opcode == OpCodes.Ldarg_0)
                        {
                            codes[index].labels.Add(label);
                            humanlikeorderindex = index;
                            break;
                        }
                        index++;
                    }
                    var newcode = new CodeInstruction(OpCodes.Ldarg_1);
                    newcode.labels.Add(settingofflabel);
                    yield return newcode;
                }
            }
            if (!patched|| !codes[humanlikeorderindex].labels.Contains(label))
            {
                Log.Error("[SentientAnimals] FloatMenuMakerMap:ChoicesAtFor Transpiler failed");
            }
        }
    }
    */

};

