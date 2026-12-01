using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Reflection.Emit;
using HarmonyLib;
using RimWorld;
using Verse;

namespace SentientAnimals
{
    /*
    [HarmonyPatch(typeof(FloatMenuMakerMap), "AddDraftedOrders")]
    public static class FloatMenuMakerMap_Patch
    {
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var shouldSkip = AccessTools.Method(typeof(SentientUtility), "IsSentient");
            var codes = instructions.ToList();
            FieldInfo pawnField = null;
            var foundfield = false;
            foreach (var type in typeof(FloatMenuMakerMap).GetNestedTypes(AccessTools.all))
            {
                if(foundfield)
                {
                    break;
                }
                foreach (var fld in type.GetFields())
                {
                    var arr = fld.ToStringSafe().Split(' ');
                    if (arr[0] == "Verse.Pawn" && arr[1] == "pawn")
                    {
                        //Log.Message(pawnField.ToStringSafe());
                        pawnField = fld;
                        foundfield = true;
                        break;
                    }
                }
            }
            if(!foundfield)
            {
                Log.Error("[SentientAnimals] FloatMenuMakerMap:AddDraftedOrders Transpiler field named 'pawn' not found");
            }
            var skillsField = AccessTools.Field(typeof(Pawn), "skills");
            var constructionDefField = AccessTools.Field(typeof(SkillDefOf), "Construction");
            var skippedconstruction = false;
            var nullcheckadded = false;
            var eq = generator.DeclareLocal(typeof(Pawn_EquipmentTracker));
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                if (!skippedconstruction && codes[i].opcode == OpCodes.Ldloc_0 && codes[i + 1].LoadsField(pawnField) &&
                    codes[i + 2].LoadsField(skillsField)
                    && codes[i + 3].LoadsField(constructionDefField))
                {
                    skippedconstruction = true;
                    yield return new CodeInstruction(OpCodes.Ldloc_0).MoveLabelsFrom(codes[i]);
                    yield return new CodeInstruction(OpCodes.Ldfld, pawnField);
                    yield return new CodeInstruction(OpCodes.Call, shouldSkip);
                    yield return new CodeInstruction(OpCodes.Brtrue_S, codes[i + 6].operand);
                }
                yield return code;
                if (!nullcheckadded && i > 0 && code.OperandIs(AccessTools.Field("Verse.Pawn:equipment")))
                {
                    yield return new CodeInstruction(OpCodes.Stloc_S, eq);
                    yield return new CodeInstruction(OpCodes.Ldloc_S, eq);
                    yield return new CodeInstruction(OpCodes.Ldnull);
                    object label = null;
                    var index = i;
                    while (label == null || index > 50)//find the label
                    {
                        var futurecode = codes[index];
                        if (futurecode.opcode == OpCodes.Brfalse)
                        {
                            label = futurecode.operand;
                        }
                        index++;
                    }
                    if (label == null)
                    {
                        Log.Error("[SentientAnimals] FloatMenuMakerMap:AddDraftedOrders Transpiler cannot find label for null-check");
                    }
                    yield return new CodeInstruction(OpCodes.Beq_S, label);
                    yield return new CodeInstruction(OpCodes.Ldloc_S, eq);
                    nullcheckadded = true;
                }
            }
            if (!skippedconstruction || !nullcheckadded)
            {
                Log.Error("[SentientAnimals] FloatMenuMakerMap:AddDraftedOrders Transpiler failed");
            }
        }
    }
    */

};

