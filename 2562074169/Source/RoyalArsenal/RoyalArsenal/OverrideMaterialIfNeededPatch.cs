using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using HarmonyLib;
using Verse;
using RimWorld;
using UnityEngine;

namespace RoyalArsenal
{
    [HarmonyPatch(typeof(PawnRenderer), "OverrideMaterialIfNeeded")]
    class OverrideMaterialIfNeededPatch
    {
        [HarmonyPrefix]
        static bool Prefix(PawnRenderer __instance, ref Material __result, ref Material original, ref Pawn ___pawn, ref PawnRenderFlags flags)
        {
            // OverrideMaterialIfNeeded should make no changes to the material if it is a blank image
            if (original == BaseContent.ClearMat)
            {
                __result = original;
                return false;
            }

            // if pawn is cloaked by ransuer armor, use the cloaking material
            if (!flags.FlagSet(PawnRenderFlags.Portrait) && Setup.IsCloaked(___pawn))
            {
                Material baseMat = CloakingMatPool.GetCloakedMat(original);
                __result = __instance.flasher.GetDamagedMat(baseMat);
                return false;
            }
            return true;
        }
    }
}
