using System.Reflection.Emit;
using System.Linq;
using System.Collections.Generic;
using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Verse;
using Verse.AI;
using System.Reflection;

namespace SentientAnimals 
{
    //[HarmonyPatch(typeof(FormCaravanComp), nameof(FormCaravanComp.CanFormOrReformCaravanNow),MethodType.Getter)]
    public static class CanFormOrReformCaravanNow_Patch
    {
        public static IEnumerable<CodeInstruction> Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var codes = instructions.ToList();
            var patched = false;
            var mappawns = generator.DeclareLocal(typeof(MapPawns));
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && i > 0 && code.OperandIs(AccessTools.Field("Verse.Map:mapPawns")))//code = ldarg.0(pawn)
                {
                    yield return new CodeInstruction(OpCodes.Dup);
                    yield return new CodeInstruction(OpCodes.Stloc_S, mappawns);
                    
                }
                if (!patched && i > 0 && code.operand is MethodInfo method && method.Name == "get_Count")
                {
                    yield return codes[i + 1];//brtrue
                    yield return new CodeInstruction(OpCodes.Ldloc_S,mappawns);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method(typeof(CanFormOrReformCaravanNow_Patch),nameof(CanFormOrReformCaravanNow_Patch.MapHasSentientAnimalOfColony)));
                    patched = true;
                }
            }
            if (!patched)
            {
                Log.Error("[SentientAnimals] FormCaravanComp:CanFormOrReformCaravanNow Transpiler failed");
            }
        }

        public static bool MapHasSentientAnimalOfColony(MapPawns mapPawns)
        {
            if(SentientAnimalsMod.settings.enableHumanlikeOrderForSentient)
            {
                var plist = mapPawns.PawnsInFaction(Faction.OfPlayerSilentFail);
                if (!plist.NullOrEmpty())
                {
                    foreach (var pawn in plist)
                    {
                        if (pawn.Spawned && !pawn.DeadOrDowned && pawn.IsSentient())
                        {
                            return true;
                        }
                    }
                }
            }
            return false;
        }
    }
};

