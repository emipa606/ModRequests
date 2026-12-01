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
    public static class FloatMenuOptionProvider_WorkGivers_Patch
    {
        [HarmonyTargetMethod]
        public static MethodBase Method()
        {
            if (haulGeneral == null)
            {
                haulGeneral = DefDatabase<WorkGiverDef>.GetNamed("HaulGeneral");
            }
            return AccessTools.Method(typeof(FloatMenuOptionProvider_WorkGivers), "GetWorkGiverOption");
        }

        static WorkGiverDef haulGeneral;

        [HarmonyTranspiler]
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator ilg)
        {
            var codes = instructions.ToList();
            var patched = false;
            var label = ilg.DefineLabel();
            var pawnLoc = ilg.DeclareLocal(typeof(Pawn));
            /*
                    yield return new CodeInstruction(OpCodes.Ldarg_1);
                    yield return new CodeInstruction(OpCodes.Ldarg_2);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method(typeof(FloatMenuOptionProvider_WorkGivers_Patch), nameof(FloatMenuOptionProvider_WorkGivers_Patch.ShouldPass)));
                    yield return new CodeInstruction(OpCodes.Brfalse_S,label);
                    yield return new CodeInstruction(OpCodes.Ldnull);
                    yield return new CodeInstruction(OpCodes.Ret);
                    */
            for (var i=0;i<codes.Count;i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched &&
                    codes[i+1].operand is FieldInfo fld && fld.Name == "workSettings")
                {
                    yield return new CodeInstruction(OpCodes.Stloc_S,pawnLoc);
                    yield return new CodeInstruction(OpCodes.Ldloc_S,pawnLoc);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method(typeof(FloatMenuOptionProvider_WorkGivers_Patch), nameof(FloatMenuOptionProvider_WorkGivers_Patch.NotHavingWorkSetting)));
                    yield return codes[i + 4];
                    yield return new CodeInstruction(OpCodes.Ldloc_S, pawnLoc);
                    patched = true;
                }
                
                
            }
        }

        public static bool ShouldPass(Pawn pawn,WorkGiverDef giver)
        {
            return pawn.IsSentient() && giver == haulGeneral;
        }
        public static bool NotHavingWorkSetting(Pawn pawn)
        {
            return pawn.workSettings == null;
        }

        public static void Debug(Pawn pawn, WorkGiverDef giver)
        {
            if(pawn.IsSentient() && giver == haulGeneral)
            {
                Log.Message(pawn.workSettings == null);
                Log.Message(pawn.WorkTagIsDisabled(WorkTags.Hauling));
            }
        }
    }
}
;

