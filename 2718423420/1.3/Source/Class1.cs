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
    [StaticConstructorOnStartup]
    public static class OpossumFriends
    {
        static OpossumFriends()
        {
            Harmony harmony = new Harmony("com.OpossumFriends.patch");
            harmony.PatchAll();
        }
    }
   
    [HarmonyPatch(typeof(Hediff_Pregnant), "DoBirthSpawn")]
    public static class MultiBirthPatch
    {
        public static void Postfix(Pawn mother, Pawn father)
        {
            CompTextureChanger comp = mother.TryGetComp<CompTextureChanger>();
            if (comp != null)
            {
                PawnGenerationRequest request = new PawnGenerationRequest(mother.kindDef, mother.Faction, PawnGenerationContext.NonPlayer, -1, false, true, false, false, true, false, 1f, false, true, true, true, false, false, false, false, 0f, 0f, null, 1f, null, null, null, null, null, null, null, null, null, null, null, null, null, false, false, false);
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
   
    public class CompProperties_TextureChanger : CompProperties
    {   
        public CompProperties_TextureChanger()
        {   
            this.compClass = typeof(CompTextureChanger);
        }
        public float severity = 0;
    }

    public class CompTextureChanger : ThingComp
    {
        public CompProperties_TextureChanger Props
        {
            get {return (CompProperties_TextureChanger)this.props;}
        }

        public override void CompTick()
        {
            Pawn pawn = this.parent as Pawn;

            if(pawn_renderer == null)
            {
                Pawn_DrawTracker pawn_DrawTracker = (Pawn_DrawTracker)typeof(Pawn).GetField("drawer", BindingFlags.Instance | BindingFlags.NonPublic).GetValue(pawn);
                if (pawn_DrawTracker != null)
                {
                    this.pawn_renderer = pawn_DrawTracker.renderer;
                }
            }
            base.CompTick();
        }
        public override void CompTickRare()
        {
            Hediff hediff = (this.parent as Pawn).health.hediffSet.GetFirstHediffOfDef(HediffDefOf.Pregnant);
            if (hediff?.Severity >= Props.severity)
            {
                litterCount = litterCount == 0 ? Rand.RangeInclusive(1, 4) : litterCount;
                ChangeGraphics(PathUtil(litterCount));
            }
            else
            {
                litterCount = Rand.RangeInclusive(1, 4);
                ChangeGraphics(PathUtil(0));
            }
            base.CompTickRare();
        }
        public string PathUtil(int number) 
        {
            string path = (this.parent as Pawn).ageTracker.CurKindLifeStage.bodyGraphicData.texPath;
            switch (number)
            {
                case 1:
                    return path + "One";
                case 2:
                    return path + "Two";
                case 3:
                    return path + "Three";
                case 4:
                    return path + "Four";
                default:
                    return path;
            }
        }

        public void ChangeGraphics(string texPath)
        {
            Vector2 vector = (this.parent as Pawn).ageTracker.CurKindLifeStage.bodyGraphicData.drawSize;
            LongEventHandler.ExecuteWhenFinished(delegate
            {
                if (this.pawn_renderer != null)
                {
                    try
                    {
                        Graphic_Multi nakedGraphic = (Graphic_Multi)GraphicDatabase.Get<Graphic_Multi>(texPath, ShaderDatabase.Cutout, vector, Color.white);
                        this.pawn_renderer.graphics.ResolveAllGraphics();
                        this.pawn_renderer.graphics.nakedGraphic = nakedGraphic;
                        (this.pawn_renderer.graphics.nakedGraphic.data = new GraphicData()).shadowData = (this.parent as Pawn).ageTracker.CurKindLifeStage.bodyGraphicData.shadowData;
                    }
                    catch (NullReferenceException)
                    {
                    }
                }
            });
            textureDirty = false;
            return;
        }
        public override void PostExposeData()
        {
            Scribe_Values.Look<int>(ref litterCount, "litterCount", 0, false);
        }

        public bool textureDirty = true;
        public PawnRenderer pawn_renderer = null;
        public int litterCount = 0;
    }
}
