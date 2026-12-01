using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using System.Reflection.Emit;
using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Verse;
using Verse.AI;

namespace SentientAnimals
{

    [StaticConstructorOnStartup]
    public static class HarmonyPatches
    {
        public static readonly MethodInfo pawnToShowInfoAboutMethod;
        private static List<PawnKindDef> allAnimals;
        public static readonly bool AnimalWeaponsLoaded;

        static HarmonyPatches()
        {
            pawnToShowInfoAboutMethod = AccessTools.Method(typeof(ITab_Pawn_Character), "get_PawnToShowInfoAbout");
            AnimalWeaponsLoaded = ModLister.GetActiveModWithIdentifier("Udon.AnimalWeapon") != null;
            if (pawnToShowInfoAboutMethod == null)
            {
                Log.Warning(
                    "[SentientAnimals]: Failed to find PawnToShowInfoAbout-method. Will not be able to see if a pawn is droid or living.");
            }

            var harmony = new Harmony("SentientAnimals.Mod");
            harmony.PatchAll();
            foreach (var thingDef in DefDatabase<ThingDef>.AllDefs.Where(def => def.race?.Animal == true))
            {
                if (thingDef.recipes == null)
                {
                    thingDef.recipes = new List<RecipeDef>();
                }

                thingDef.recipes.Add(SA_DefOf.SA_MakeSentient);
            }
            harmony.Patch(AccessTools.Method(typeof(Building_Door), "PawnCanOpen"),
                    postfix: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.CanOpen_Postfix)));
            /*
            foreach (var subtype in typeof(Building).AllSubclassesNonAbstract())
            {
                var method = AccessTools.DeclaredMethod(subtype, "PawnCanOpen");
                if(method != null)
                {
                    Log.Message(subtype.ToStringSafe() + " " + method.ToStringSafe());
                    harmony.Patch(method,
                    postfix: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.CanOpen_Postfix)));
                }
            }
            */

            harmony.Patch(AccessTools.Method(typeof(Pawn_PathFollower), "TryEnterNextPathCell"),
                transpiler: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.TryEnterNextPathCell_Transpiler)));
            
            var method = GetDrafterGizmoMethods();
            if(method != null)
            {
                harmony.Patch(method,
                transpiler: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.GetGizmos_Transpiler)));
            }
            else
            {
                Log.Error("[SentientAnimals] Pawn_DraftController:GetGizmos Transpiler cannot find Drafter Gizmo Method");
            }
            /*
            harmony.Patch(AccessTools.Method(typeof(ITab_Pawn_Gear), "FillTab"),
                transpiler: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.FillTab_Transpiler)));
            */
            harmony.Patch(AccessTools.Method(typeof(ITab_Pawn_Gear), "ShouldShowEquipment"),
                postfix : new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.ShouldShowEquipment_Postfix)));

            harmony.Patch(AccessTools.Method(typeof(MapPawns), "IsValidColonyPawn"),
                postfix: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.IsValidColonyPawn_Postfix)));

            var reformmethod = GetReformGizmoMethods();
            if (reformmethod != null)
            {
                harmony.Patch(reformmethod,
                transpiler: new HarmonyMethod(typeof(SentientAnimals.HarmonyPatches), nameof(HarmonyPatches.GetReformGizmos_Transpiler)));
            }
            else
            {
                Log.Error("[SentientAnimals] FormCaravanComp:GetGizmos Transpiler cannot find Gizmo Method");
            }
            /*
            var assembly = Assembly.Load("MVCF, Version=2.0.0.1, Culture=neutral, PublicKeyToken=null");
            if(assembly != null)
            {
                Log.Message("[SentientAnimals] Load MVCF");
            }
            else
            {
                Log.Message("[SentientAnimals] Cannot Load MVCF");
            }
            */
        }

        public static List<PawnKindDef> AllAnimals
        {
            get
            {
                if (allAnimals == null || allAnimals.Count == 0)
                {
                    allAnimals = (from animal in DefDatabase<PawnKindDef>.AllDefsListForReading
                                  where animal.RaceProps?.Animal == true
                                  orderby animal.label
                                  select animal).ToList();
                }

                return allAnimals;
            }
            set => allAnimals = value;
        }


        public static void VerifyAnimalWeapon(ThingWithComps animal, bool enabled)
        {
            var weaponCompType = AccessTools.TypeByName("AMW_Comp_EquipMeleeWeapon");
            var compsField = AccessTools.Field(typeof(ThingWithComps), "comps");
            var allComps = (List<ThingComp>)compsField.GetValue(animal);

            if (enabled)
            {
                if (allComps == null)
                {
                    allComps = new List<ThingComp>();
                }

                if (allComps.Any(comp => comp?.props?.compClass == weaponCompType))
                {
                    return;
                }

                var thingComp = (ThingComp)Activator.CreateInstance(weaponCompType);
                thingComp.parent = animal;
                allComps.Add(thingComp);
                compsField.SetValue(animal, allComps);

                thingComp.Initialize(thingComp.props);
                return;
            }

            if (!allComps.Any(comp => comp?.props?.compClass == weaponCompType))
            {
                return;
            }

            for (var i = 0; i < allComps.Count; i++)
            {
                if (allComps[i].props.compClass == weaponCompType)
                {
                    allComps.RemoveAt(i);
                }
            }

            compsField.SetValue(animal, allComps);
        }

        public static void CanOpen_Postfix(object __instance, Pawn p,ref bool __result)
        {
            if(__result == false && p.RaceProps.Roamer && p.Faction == Faction.OfPlayerSilentFail && __instance != null && __instance is Building_Door door)
            {
                if(!door.def.building.roamerCanOpen && (!p.roping.IsRopedByPawn || !door.PawnCanOpen(p.roping.RopedByPawn)))
                {
                    if (p.IsSentient())
                    {
                        __result = true;
                    }
                }
                
            }
        }

        public static IEnumerable<CodeInstruction> TryEnterNextPathCell_Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var IsSentient = AccessTools.Method(typeof(SentientUtility), "IsSentient");
            var codes = instructions.ToList();
            var label = generator.DefineLabel();
            var doorpatched = false;
            var fencepatched = false;
            var labeladded = false;
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                if (fencepatched && !labeladded && codes[i + 2].opcode == OpCodes.Stloc_1 && codes[i - 1].opcode == OpCodes.Ret)
                {
                    code.labels.Add(label);
                    labeladded = true;
                }
                yield return code;
                if(!doorpatched && i > 0 && codes[i - 1].opcode == OpCodes.Ret)//code = Ldarg_0(this)
                {
                    yield return new CodeInstruction(OpCodes.Ldfld,AccessTools.Field(typeof(Pawn_PathFollower), "pawn"));
                    yield return new CodeInstruction(OpCodes.Call, IsSentient);
                    yield return new CodeInstruction(OpCodes.Brtrue_S, label);
                    yield return new CodeInstruction(OpCodes.Ldarg_0);
                    doorpatched = true;
                }
                if (doorpatched && !fencepatched && i > 0 && codes[i - 1].opcode == OpCodes.Ret && codes[i - 2].OperandIs(AccessTools.Method("Verse.AI.Pawn_PathFollower:MakeBashBlockerJob")))//code = Ldarg_0(this)
                {
                    yield return new CodeInstruction(OpCodes.Ldfld, AccessTools.Field(typeof(Pawn_PathFollower), "pawn"));
                    yield return new CodeInstruction(OpCodes.Call, IsSentient);
                    yield return new CodeInstruction(OpCodes.Brtrue_S, label);
                    yield return new CodeInstruction(OpCodes.Ldarg_0);
                    fencepatched = true;
                }
            }
            if (!doorpatched || !fencepatched || !labeladded)
            {
                Log.Error("[SentientAnimals] Pawn_PathFollower:TryEnterNextPathCell Transpiler failed");
            }
        }

        private static readonly CodeMatch[] CodeMatch_DrafterControllerGizmo = new CodeMatch[]
        {
            new CodeMatch(OpCodes.Ldfld, AccessTools.Field("RimWorld.Pawn_DraftController:pawn")),
            new CodeMatch(OpCodes.Ldfld, AccessTools.Field("Verse.Pawn:equipment"))
        };

        public static MethodBase GetDrafterGizmoMethods()
        {
            foreach(var type in typeof(Pawn_DraftController).GetNestedTypes(AccessTools.all))
            {
                if(type.IsNestedPrivate)
                {
                    //Log.Message(type.ToStringSafe());
                    foreach (var method in type.GetMethods(AccessTools.all))
                    {
                        if (method == null)
                        {
                            continue;
                        }
                        var instructions = PatchProcessor.GetCurrentInstructions(method);
                        var matched = new CodeMatcher(instructions).MatchStartForward(CodeMatch_DrafterControllerGizmo).IsValid;
                        if (matched)
                        {
                            return method;
                        }
                    }
                }
            }
            return null;
        }

        public static IEnumerable<CodeInstruction> GetGizmos_Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var codes = instructions.ToList();
            var label = generator.DefineLabel();
            var patched = false;
            var labeladded = false;
            var eq = generator.DeclareLocal(typeof(Pawn_EquipmentTracker));
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                if (patched && !labeladded && code.opcode == OpCodes.Ldc_I4_0 && codes[i + 1].opcode == OpCodes.Ret)
                {
                    code.labels.Add(label);
                    labeladded = true;
                }
                yield return code;
                if (!patched && i > 0 && code.OperandIs(AccessTools.Field("Verse.Pawn:equipment")))
                {
                    yield return new CodeInstruction(OpCodes.Stloc_S, eq);
                    yield return new CodeInstruction(OpCodes.Ldloc_S, eq);
                    yield return new CodeInstruction(OpCodes.Ldnull);
                    yield return new CodeInstruction(OpCodes.Beq_S,label);
                    yield return new CodeInstruction(OpCodes.Ldloc_S, eq);
                    patched = true;
                }
            }
            if (!patched ||  !labeladded)
            {
                Log.Error("[SentientAnimals] Pawn_DraftController:GetGizmos Transpiler failed");
            }
        }
        /*
        public static IEnumerable<CodeInstruction> FillTab_Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var IsSentient = AccessTools.Method(typeof(SentientUtility), "IsSentient");
            var codes = instructions.ToList();
            var patched = false;
            var gotlabel = false;
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                object label = null;
                if (!gotlabel && i > 0 && code.opcode == OpCodes.Brfalse && codes[i-1].OperandIs(AccessTools.Method("RimWorld.ITab_Pawn_Gear:ShouldShowEquipment")))
                {
                    label = code.operand;
                    gotlabel = true;
                }
                yield return code;
                if (!patched && i > 0 && codes[i - 1].opcode == OpCodes.Ret)//code = Ldarg_0(this)
                {
                    yield return new CodeInstruction(OpCodes.Ldfld, AccessTools.Field(typeof(Pawn_PathFollower), "pawn"));
                    yield return new CodeInstruction(OpCodes.Call, IsSentient);
                    yield return new CodeInstruction(OpCodes.Brtrue_S, label);
                    yield return new CodeInstruction(OpCodes.Ldarg_0);
                    patched = true;
                }
            }
            if (!patched || !gotlabel)
            {
                Log.Error("[SentientAnimals] Pawn_PathFollower:TryEnterNextPathCell Transpiler failed");
            }
        }
        */

        public static void ShouldShowEquipment_Postfix(Pawn p,ref bool __result)
        {
            if(__result = true && !p.RaceProps.Humanlike && p.equipment != null && p.IsSentient())
            {
                if(!p.equipment.HasAnything())
                {
                    __result = false;
                }
            }
        }

        public static void IsValidColonyPawn_Postfix(Pawn pawn, ref bool __result)//防止讀檔時地圖內只剩該動物時判定失蹤。
        {
            if (__result == false && !pawn.DeadOrDowned && pawn.Faction == Faction.OfPlayerSilentFail)
            {
                if(pawn.IsSentient())
                {
                    //Log.Message(pawn.ToStringSafe());
                    __result = true;
                }
            }
        }

        private static readonly CodeMatch[] CodeMatch_ReformGizmo = new CodeMatch[]
        {
            new CodeMatch(OpCodes.Ldfld, AccessTools.Field("Verse.Map:mapPawns")),
        };

        public static MethodBase GetReformGizmoMethods()
        {
            foreach (var type in typeof(FormCaravanComp).GetNestedTypes(AccessTools.all))
            {
                if (type.IsNestedPrivate)
                {
                    //Log.Message(type.ToStringSafe());
                    foreach (var method in type.GetMethods(AccessTools.all))
                    {
                        if (method == null)
                        {
                            continue;
                        }
                        var instructions = PatchProcessor.GetCurrentInstructions(method);
                        var matched = new CodeMatcher(instructions).MatchStartForward(CodeMatch_ReformGizmo).IsValid;
                        if (matched)
                        {
                            return method;
                        }
                    }
                }
            }
            return null;
        }

        public static IEnumerable<CodeInstruction> GetReformGizmos_Transpiler(IEnumerable<CodeInstruction> instructions, ILGenerator generator)
        {
            var codes = instructions.ToList();
            var patched = false;
            var mappawns = generator.DeclareLocal(typeof(MapPawns));
            var label = generator.DefineLabel();
            var labelindex = 0;
            for (var i = 0; i < codes.Count; i++)
            {
                var code = codes[i];
                yield return code;
                if (!patched && i > 0 && code.OperandIs(AccessTools.Field("Verse.Map:mapPawns")))//code = ldarg.0(pawn)
                {
                    yield return new CodeInstruction(OpCodes.Dup);
                    yield return new CodeInstruction(OpCodes.Stloc_S, mappawns);

                }
                if (!patched && i > 0 && code.OperandIs(AccessTools.Method("Verse.MapPawns:get_FreeColonistsSpawnedCount")))
                {
                    var index = i;
                    while(true)
                    {
                        var futurecode = codes[index];
                        if(futurecode.opcode == OpCodes.Newobj)
                        {
                            labelindex = index;
                            codes[index].labels.Add(label);
                            break;
                        }
                        index++;
                    }
                    yield return new CodeInstruction(OpCodes.Brtrue, label);
                    yield return new CodeInstruction(OpCodes.Ldloc_S, mappawns);
                    yield return new CodeInstruction(OpCodes.Call, AccessTools.Method(typeof(CanFormOrReformCaravanNow_Patch), nameof(CanFormOrReformCaravanNow_Patch.MapHasSentientAnimalOfColony)));
                    patched = true;
                }
            }
            if (!patched || !codes[labelindex].labels.Contains(label))
            {
                Log.Error("[SentientAnimals] FormCaravanComp:GetGizmos Transpiler failed");
            }
        }

    }
};

