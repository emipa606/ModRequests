using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using RimWorld;
using Verse;
using HarmonyLib;
using System.Reflection;

namespace RoyalArsenal
{
    [StaticConstructorOnStartup]
    static class Setup
    {
        static Setup()
        {
            new Harmony("RoyalArsenal.Mod").PatchAll(Assembly.GetExecutingAssembly());
        }

        public static bool IsCloaked(Pawn pawn)
        {
            List<Hediff> hediffs = pawn.health.hediffSet.hediffs;
            for (int i = 0; i < hediffs.Count; i++)
            {
                if (hediffs[i].TryGetComp<HediffComp_CloakingField>() != null)
                {
                    return true;
                }
            }
            return false;
        }

    }
}
