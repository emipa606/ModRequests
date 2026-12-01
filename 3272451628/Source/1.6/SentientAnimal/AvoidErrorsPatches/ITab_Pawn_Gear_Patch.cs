using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Reflection.Emit;
using HarmonyLib;
using RimWorld;
using UnityEngine;
using Verse;

namespace SentientAnimals
{
    [HarmonyPatch]
    public static class ITab_Pawn_Gear_Patch
    {
        [HarmonyTargetMethod]
        public static MethodBase Method()
        {
            return AccessTools.Method(typeof(ITab_Pawn_Gear), "FillTab");
        }

        [HarmonyTranspiler]
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator ilg)
        {
            var codes = instructions.ToList();
            var patched = false;
            var label = ilg.DefineLabel();
            for(var i=0;i<codes.Count;i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && codes[i+4].operand is FieldInfo fld&& fld.Name == "apparel")
                {
                    yield return new CodeInstruction(OpCodes.Ldarg_0);
                    yield return new CodeInstruction(OpCodes.Ldarg_0);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method(typeof(ITab_Pawn_Gear), "get_SelPawnForGear"));
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method(typeof(ITab_Pawn_Gear), "ShouldShowApparel"));
                    yield return new CodeInstruction(OpCodes.Brfalse_S,label);
                    var j = i;
                    while(true)
                    {
                        j++;
                        if (codes[j - 2].opcode == OpCodes.Call && codes[j - 1].opcode == OpCodes.Callvirt && codes[j].opcode == OpCodes.Ldsfld)
                        {
                            codes[j].labels.Add(label);
                            break;
                        }
                    }
                    patched = true;
                }
                
                
            }
        }

        /*
        [HarmonyPrefix]
        public static void Prefix(ITab_Pawn_Gear __instance, List<Thing> ___workingEquipmentList)
        {
            var getter = AccessTools.Method(typeof(ITab_Pawn_Gear), "get_SelPawnForGear");
            var pawn = getter.Invoke(__instance,null) as Pawn;
            Log.Message("___SelPawnForGear.apparel == null");
            Log.Message(pawn.apparel == null);
            Log.Message("___SelPawnForGear.equipment == null");
            Log.Message(pawn.equipment == null);
        }
        */
    }
}
;

