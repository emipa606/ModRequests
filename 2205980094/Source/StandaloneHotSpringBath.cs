using System.Collections.Generic;
using RimWorld;
using Verse;
using Verse.AI;

namespace StandaloneHotSpring
{
    public class StandaloneHotSpringBath : Building // <-- Verse.Building (using Verse)
    {
        public IntVec3 GetSleepingSlotPos(int index)
        {
            CellRect cellRect = GenAdj.OccupiedRect(base.Position, base.Rotation, this.def.size);
            IntVec3 result;
            switch (index)
            {
                case 0:
                    result = new IntVec3(cellRect.minX + 5, base.Position.y, cellRect.minZ + 1);
                    break;
                case 1:
                    result = new IntVec3(cellRect.minX + 4, base.Position.y, cellRect.minZ + 1);
                    break;
                case 2:
                    result = new IntVec3(cellRect.minX + 3, base.Position.y, cellRect.minZ + 1);
                    break;
                case 3:
                    result = new IntVec3(cellRect.minX + 5, base.Position.y, cellRect.minZ + 2);
                    break;
                case 4:
                    result = new IntVec3(cellRect.minX + 4, base.Position.y, cellRect.minZ + 2);
                    break;
                case 5:
                    result = new IntVec3(cellRect.minX + 3, base.Position.y, cellRect.minZ + 2);
                    break;
                default:
                    result = new IntVec3(cellRect.minX + 3, base.Position.y, cellRect.minZ + 1);
                    break;
            }
            return result;
        }

        public Pawn GetCurOccupantAt(IntVec3 pos)
        {
            for (int i = 0; i < this.seatCount; i++)
            {
                bool flag = this.GetSleepingSlotPos(i) == pos;
                if (flag)
                {
                    return this.GetCurOccupant(i);
                }
            }
            return null;
        }
        public Pawn GetCurOccupant(int slotIndex)
        {
            bool flag = !base.Spawned;
            Pawn result;
            if (flag)
            {
                result = null;
            }
            else
            {
                IntVec3 sleepingSlotPos = this.GetSleepingSlotPos(slotIndex);
                List<Thing> list = base.Map.thingGrid.ThingsListAt(sleepingSlotPos);
                for (int i = 0; i < list.Count; i++)
                {
                    Pawn pawn = list[i] as Pawn;
                    bool flag2 = pawn != null && pawn.CurJob != null && pawn.jobs.posture == PawnPosture.LayingOnGroundFaceUp;
                    if (flag2)
                    {
                        return pawn;
                    }
                }
                result = null;
            }
            return result;
        }

        public override IEnumerable<FloatMenuOption> GetFloatMenuOptions(Pawn myPawn)
        {

            bool flag = myPawn.RaceProps.Humanlike && !myPawn.Drafted && base.Faction == Faction.OfPlayer && RestUtility.CanUseBedEver(myPawn, this.def);
            if (flag)
            {
                yield return FloatMenuUtility.DecoratePrioritizedTask(new FloatMenuOption("UseHotSpring".Translate(), delegate ()
                {
                    bool flag2 = myPawn.CanReserveAndReach(this, PathEndMode.ClosestTouch, Danger.Deadly, 6, 0, null, false);
                    if (flag2)
                    {
                        Job job = JobMaker.MakeJob(StandaloneHotSpringDefOfs.BathStandaloneHotSpring, this);
                        myPawn.jobs.TryTakeOrderedJob(job, JobTag.Misc);
                        myPawn.mindState.ResetLastDisturbanceTick();
                    }
                }, MenuOptionPriority.Default, null, null, 0f, null, null), null, this, "ReservedBy");
            }
            yield break;
        }

        public int seatCount = 6;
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