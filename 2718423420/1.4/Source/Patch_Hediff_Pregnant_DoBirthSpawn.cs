using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Xml;
using RimWorld;
using Verse;
using HarmonyLib;
using System.Reflection;
using UnityEngine;
using Verse.AI.Group;
using RimWorld.Planet;

namespace OpossumFriends
{   
    [HarmonyPatch(typeof(Hediff_Pregnant), "DoBirthSpawn")]
    public static class MultiBirthPatch
    {
        public static void Postfix(Pawn mother, Pawn father)
        {
            CompTextureChanger comp = mother.TryGetComp<CompTextureChanger>();
            if (comp != null)
            {
                PawnGenerationRequest request = new PawnGenerationRequest(mother.kindDef, mother.Faction, PawnGenerationContext.NonPlayer, -1, true, false, false, true, false, 1f, false, true, false, true, false, false, false, false, false, developmentalStages:DevelopmentalStage.Newborn);
                Pawn pawn = null;
                for (int i = 1; i < comp.litterCount; i++)
                {
                    pawn = PawnGenerator.GeneratePawn(request);
                    if (PawnUtility.TrySpawnHatchedOrBornPawn(pawn, mother))
                    {
                        if (pawn.playerSettings != null && mother.playerSettings != null)
                        {
                            pawn.playerSettings.AreaRestriction = mother.playerSettings.AreaRestriction;
                        }
                        if (pawn.RaceProps.IsFlesh)
                        {
                            pawn.relations.AddDirectRelation(PawnRelationDefOf.Parent, mother);
                            if (father != null)
                            {
                                pawn.relations.AddDirectRelation(PawnRelationDefOf.Parent, father);
                            }
                        }
                        if (mother.Spawned)
                        {
                            Lord lord = mother.GetLord();
                            if (lord != null)
                            {
                                lord.AddPawn(pawn);
                            }
                        }
                    }
                    else
                    {
                        Find.WorldPawns.PassToWorld(pawn, PawnDiscardDecideMode.Discard);
                    }
                    TaleRecorder.RecordTale(TaleDefOf.GaveBirth, new object[]
                    {
                    mother,
                    pawn
                    });
                }
                comp.litterCount = Rand.RangeInclusive(1, 4);
            }
        }
    }
}
