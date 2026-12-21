using System.Collections.Generic;
using System.Linq;
using RimWorld;
using Verse;
using Verse.AI;

namespace StandaloneHotSpring
{
    internal class JobDriver_bathStandaloneHotSpring : JobDriver
    {


        public StandaloneHotSpringBath bath
        {
            get
            {
                return this.job.GetTarget(TargetIndex.A).Thing as StandaloneHotSpringBath;
            }
        }

        public static IntVec3 GetBedSleepingSlotPosFor(Pawn pawn, StandaloneHotSpringBath hotSpring)
        {
            for (int i = 0; i < hotSpring.seatCount; i++)
            {
                bool flag = hotSpring.GetCurOccupant(i) == pawn;
                if (flag)
                {
                    return hotSpring.GetSleepingSlotPos(i);
                }
            }
            for (int j = 0; j < hotSpring.seatCount; j++)
            {
                bool flag2 = hotSpring.GetCurOccupant(j) == null;
                if (flag2)
                {
                    return hotSpring.GetSleepingSlotPos(j);
                }
            }
            return hotSpring.GetSleepingSlotPos(0);
        }


        public override bool TryMakePreToilReservations(bool errorOnFailed)
        {
            return this.pawn.Reserve(this.job.targetA, this.job, this.job.def.joyMaxParticipants, 0, null, true);
        }

        public static Toil GotoHotSpring(TargetIndex bedIndex)
        {
            Toil gotoBed = new Toil();
            gotoBed.initAction = delegate ()
            {
                Pawn actor = gotoBed.actor;
                StandaloneHotSpringBath hotSpring = (StandaloneHotSpringBath)actor.CurJob.GetTarget(bedIndex).Thing;
                IntVec3 bedSleepingSlotPosFor = JobDriver_bathStandaloneHotSpring.GetBedSleepingSlotPosFor(actor, hotSpring);
                bool flag = actor.Position == bedSleepingSlotPosFor;
                if (flag)
                {
                    actor.jobs.curDriver.ReadyForNextToil();
                }
                else
                {
                    actor.pather.StartPath(JobDriver_bathStandaloneHotSpring.GetBedSleepingSlotPosFor(actor, hotSpring), PathEndMode.OnCell);
                }
            };
            gotoBed.tickAction = delegate ()
            {
                Pawn actor = gotoBed.actor;
                StandaloneHotSpringBath hotSpringBath = (StandaloneHotSpringBath)actor.CurJob.GetTarget(bedIndex).Thing;
                Pawn curOccupantAt = hotSpringBath.GetCurOccupantAt(actor.pather.Destination.Cell);
                bool flag = curOccupantAt != null && curOccupantAt != actor;
                if (flag)
                {
                    actor.pather.StartPath(JobDriver_bathStandaloneHotSpring.GetBedSleepingSlotPosFor(actor, hotSpringBath), PathEndMode.OnCell);
                }
            };
            gotoBed.defaultCompleteMode = ToilCompleteMode.PatherArrival;
            gotoBed.FailOnDespawnedOrNull(bedIndex);
            gotoBed.FailOn(() => ((StandaloneHotSpringBath)gotoBed.actor.CurJob.GetTarget(bedIndex).Thing).IsBurning());
            return gotoBed;
        }

        protected override IEnumerable<Toil> MakeNewToils()
        {
            yield return new Toil().FailOnDestroyedNullOrForbidden(TargetIndex.A);
            yield return Toils_Reserve.Reserve(TargetIndex.A, 6, 0, null);
            yield return Toils_Goto.GotoThing(TargetIndex.A, PathEndMode.Touch);
            Toil getInBath = JobDriver_bathStandaloneHotSpring.GotoHotSpring(TargetIndex.A);
            yield return getInBath;
            this.takebath = new Toil();
            this.takebath.defaultDuration = 3000;
            this.takebath.defaultCompleteMode = ToilCompleteMode.Delay;
            this.takebath.FailOnDestroyedNullOrForbidden(TargetIndex.A);
            this.takebath.initAction = delegate ()
            {
                this.pawn.Drawer.renderer.SetAllGraphicsDirty();
                base.Map.mapDrawer.MapMeshDirty(this.bath.Position, MapMeshFlagDefOf.Buildings);
                bool flag = this.pawn.health.hediffSet.HasHediff(StandaloneHotSpringDefOfs.BathedInStandaloneHotspring, false);
                if (flag)
                {
                    this.pawn.health.RemoveHediff(this.pawn.health.hediffSet.GetFirstHediffOfDef(StandaloneHotSpringDefOfs.BathedInStandaloneHotspring, false));
                }
                this.pawn.health.AddHediff(StandaloneHotSpringDefOfs.IntheStandaloneHotSpring, null, null, null);
                this.takebath.actor.pather.StopDead();
                this.pawn.jobs.posture = PawnPosture.LayingOnGroundFaceUp;
            };
            int tickCounter = 0;
            this.takebath.tickAction = delegate ()
            {
                Pawn actor = this.takebath.actor;
                Job curJob = actor.CurJob;
                JobDriver curDriver = actor.jobs.curDriver;
                actor.GainComfortFromCellIfPossible(1, false);
                float restEffectiveness = (this.job.targetA.Thing == null || !this.job.targetA.Thing.def.statBases.StatListContains(StatDefOf.BedRestEffectiveness)) ? 1f : this.job.targetA.Thing.GetStatValue(StatDefOf.BedRestEffectiveness, true);
                if (actor != null)
                {
                    Pawn_NeedsTracker needs = actor.needs;
                    if (needs != null)
                    {
                        Need_Rest rest = needs.rest;
                        if (rest != null)
                        {
                            rest.TickResting(restEffectiveness);
                        }
                    }
                }
                bool flag = actor.IsHashIntervalTick(100) && !actor.Position.Fogged(actor.Map);
                if (flag)
                {
                    bool asleep = curDriver.asleep;
                    if (asleep)
                    {
                        FleckMaker.ThrowMetaIcon(actor.Position, actor.Map, FleckDefOf.SleepZ);
                    }
                    bool flag2 = actor.health.hediffSet.GetNaturallyHealingInjuredParts().Any<BodyPartRecord>();
                    if (flag2)
                    {
                        FleckMaker.ThrowMetaIcon(actor.Position, actor.Map, FleckDefOf.HealingCross);
                    }
                }
                bool flag3 = !this.pawn.IsPrisoner;
                if (flag3)
                {
                    float num = 1f;
                    num *= this.bath.GetStatValue(StatDefOf.JoyGainFactor, true);
                    Pawn_NeedsTracker needs2 = this.pawn.needs;
                    if (needs2 != null)
                    {
                        Need_Joy joy = needs2.joy;
                        if (joy != null)
                        {
                            joy.GainJoy(num * curJob.def.joyGainRate * 0.36f / 2500f, curJob.def.joyKind);
                        }
                    }
                }

            };
            this.takebath.AddFinishAction(delegate
            {
                bool flag = this.pawn.health.hediffSet.HasHediff(StandaloneHotSpringDefOfs.IntheStandaloneHotSpring, false);
                if (flag)
                {
                    this.pawn.health.RemoveHediff(this.pawn.health.hediffSet.GetFirstHediffOfDef(StandaloneHotSpringDefOfs.IntheStandaloneHotSpring, false));
                }
                this.pawn.Drawer.renderer.SetAllGraphicsDirty();
                this.pawn.health.AddHediff(StandaloneHotSpringDefOfs.BathedInStandaloneHotspring, null, null, null);

            });
            yield return this.takebath;
            yield break;
        }

        public Toil CurrentToil => CurToil;
        public Toil takebath;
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