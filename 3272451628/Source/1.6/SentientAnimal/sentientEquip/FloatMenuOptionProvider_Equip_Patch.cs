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
    public static class FloatMenuOptionProvider_Equip_Patch
    {
        [HarmonyTargetMethod]
        public static MethodBase Method()
        {
            foreach(var method in AccessTools.GetDeclaredMethods(typeof(FloatMenuOptionProvider_Equip)))
            {
                if(method.Name == "GetSingleOptionFor")
                {
                    if(method.GetParameters().Length == 2
                        &&
                        method.GetParameters()[0].Name == "clickedThing")
                    {
                        return method;
                    }
                }
            }
            return null;
        }

        [HarmonyPostfix]
        public static void Postfix(Thing clickedThing, FloatMenuContext context,ref FloatMenuOption __result)
        {
            if(__result != null && 
                !SentientAnimalsMod.settings.enableSentientAnimalsCanEquipWeapons&&
                context.FirstSelectedPawn.IsSentient())
            {
                __result = null;
            }
        }
    }
}
;

