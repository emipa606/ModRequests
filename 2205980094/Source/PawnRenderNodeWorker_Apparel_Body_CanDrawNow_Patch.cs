using HarmonyLib;
using Verse;

namespace StandaloneHotSpring
{
    [HarmonyPatch(typeof(PawnRenderNodeWorker_Apparel_Body), "CanDrawNow")]
    public static class PawnRenderNodeWorker_Apparel_Body_CanDrawNow_Patch
    {
        public static void Postfix(PawnRenderNode node, PawnDrawParms parms, ref bool __result)
        {
            if (node.tree.pawn.IsBathingNow() && parms.Portrait is false)
            {
                __result = false;
            }
        }
    }
    /* public class HediffCompProperties_HealTendableWoundsFast : HediffCompProperties // This section of code was modeled after Luciferium's model of occuring every X ticks. It was replaced in favor of the far simpler, less performance intensive use of <naturalHealingFactor> introduced by Royalty.
    {
        // 
        public HediffCompProperties_HealTendableWoundsFast()
        {
            this.compClass = typeof(HediffComp_HealTendableWoundsFast);
        }
    }
    public class HediffComp_HealTendableWoundsFast : HediffComp
    {

        public HediffCompProperties_HealTendableWoundsFast Props
        {
            get
            {
                return (HediffCompProperties_HealTendableWoundsFast)this.props;
            }
        }
        private void ResetTicksToHeal()
        {
            this.ticksToHeal = 2500; // 2500 ticks/hour, 60000 ticks/day
        }

        public override void CompPostTick(ref float severityAdjustment)
        {
            this.ticksToHeal--;
            if (this.ticksToHeal <= 0)
            {
                this.TryHealRandomTendableWound();
                this.ResetTicksToHeal();
            }
        }

        private void TryHealRandomTendableWound()
        {
            Hediff hediff;
            if (!(from hd in base.Pawn.health.hediffSet.hediffs
                  where hd.def.tendable && hd is Hediff_Injury
                  select hd).TryRandomElement(out hediff))
            {
                return;
            }
            float nextHediffSeverity = hediff.Severity - 0.6f;
            if (nextHediffSeverity < 0f)
            {
                nextHediffSeverity = 0f;
            }
            hediff.Severity = nextHediffSeverity;
        
        }
        private int ticksToHeal;
    }
    */
}