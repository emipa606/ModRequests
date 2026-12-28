using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using Verse;
using Verse.Sound;
using RimWorld;
using UnityEngine;

namespace EquipmentEx
{
    public class Verb_SectorExplosion : Verb
    {
        private List<IntVec3> tmpCells = new List<IntVec3>();

        public VerbProperties_SectorExplosion PorpsEx => verbProps as VerbProperties_SectorExplosion;
        protected override int ShotsPerBurst => verbProps.burstShotCount;



        public override void DrawHighlight(LocalTargetInfo target)
        {
            base.DrawHighlight(target);
            GenDraw.DrawFieldEdges(AffectedCells(target));
        }

        protected override bool TryCastShot()
        {
            if (currentTarget.HasThing && currentTarget.Thing.Map != caster.Map)
            {
                return false;
            }
            if (EquipmentSource != null)
            {
                CompChangeableProjectile comp = EquipmentSource.GetComp<CompChangeableProjectile>();
                if (comp != null)
                {
                    comp.Notify_ProjectileLaunched();
                }
                CompApparelReloadable comp2 = EquipmentSource.GetComp<CompApparelReloadable>();
                if (comp2 != null)
                {
                    comp2.UsedOnce();
                }
            }

            ThrowFlame();

            return true;
        }

        public override void WarmupComplete()
        {
            base.WarmupComplete();
        }

        public override bool Available()
        {
            if (!base.Available())
            {
                return false;
            }
            if (CasterIsPawn)
            {
                Pawn casterPawn = CasterPawn;
                if (casterPawn.Faction != Faction.OfPlayer && casterPawn.mindState.MeleeThreatStillThreat && casterPawn.mindState.meleeThreat.Position.AdjacentTo8WayOrInside(casterPawn.Position))
                {
                    return false;
                }
            }
            return true;
        }

        private List<IntVec3> AffectedCells(LocalTargetInfo target)
        {
            tmpCells.Clear();
            Vector3 vector = caster.Position.ToVector3Shifted().Yto0();
            IntVec3 intVec = target.Cell.ClampInsideMap(caster.Map);
            if (caster.Position == intVec)
            {
                return tmpCells;
            }

            if (intVec.DistanceTo(caster.Position) > verbProps.range)
            {
                return tmpCells;
            }

            float lengthHorizontal = (intVec - caster.Position).LengthHorizontal;
            float num = (float)(intVec.x - caster.Position.x) / lengthHorizontal;
            float num2 = (float)(intVec.z - caster.Position.z) / lengthHorizontal;
            intVec.x = Mathf.RoundToInt((float)caster.Position.x + num * verbProps.range);
            intVec.z = Mathf.RoundToInt((float)caster.Position.z + num2 * verbProps.range);
            float target2 = Vector3.SignedAngle(intVec.ToVector3Shifted().Yto0() - vector, Vector3.right, Vector3.up);
            float angle = 24;
            if (PorpsEx != null)
            {
                angle = PorpsEx.angle;
            }

            angle = angle / 2;

            int num6 = GenRadial.NumCellsInRadius(verbProps.range);
            for (int i = 0; i < num6; i++)
            {
                IntVec3 intVec2 = caster.Position + GenRadial.RadialPattern[i];
                if (CanUseCell(intVec2) && Mathf.Abs(Mathf.DeltaAngle(Vector3.SignedAngle(intVec2.ToVector3Shifted().Yto0() - vector, Vector3.right, Vector3.up), target2)) <= angle)
                {
                    tmpCells.Add(intVec2);
                }
            }

            List<IntVec3> list = GenSight.BresenhamCellsBetween(caster.Position, intVec);
            for (int j = 0; j < list.Count; j++)
            {
                IntVec3 intVec3 = list[j];
                if (!tmpCells.Contains(intVec3) && CanUseCell(intVec3))
                {
                    tmpCells.Add(intVec3);
                }
            }

            return tmpCells;
            bool CanUseCell(IntVec3 c)
            {
                if (!c.InBounds(caster.Map))
                {
                    return false;
                }

                if (c == caster.Position)
                {
                    return false;
                }

                if (c.Filled(caster.Map))
                {
                    return false;
                }

                if (!c.InHorDistOf(caster.Position, verbProps.range))
                {
                    return false;
                }

                return GenSight.LineOfSight(caster.Position, c, caster.Map, skipFirstCell: true);
            }
        }

        private void ThrowFlame()
        {
            IntVec3 position = caster.Position;

            float angle = Mathf.Atan2((float)(-(float)(currentTarget.Cell.z - position.z)), (float)(currentTarget.Cell.x - position.x)) * 57.29578f;
            

            //FloatRange value = new FloatRange(angle - 12f, angle + 12f);
            //GenExplosion.DoExplosion(position, caster.MapHeld, verbProps.range, DamageDefOf.Flame, CasterPawn, 3, -1f, null, null, null, null, verbProps.spawnDef, 0.05f, 1, null, false, null, 0f, 1, 1f, false, null, null, new FloatRange?(value), false, 0.6f, 0f, false, null, 1f);
            if (PorpsEx != null)
            {
                float angleStart = angle - (PorpsEx.angle/2);
                float angleEnd = angle + (PorpsEx.angle/2);
                ExplosionUtility.DoSectorExplosion(position, caster.MapHeld, verbProps.range, PorpsEx.damageDef, PorpsEx.damageAmount, CasterPawn, verbProps.spawnDef, angleStart, angleEnd, PorpsEx.doEffect);
            }
            else
            {
                float angleStart = angle - 12;
                float angleEnd = angle + 12;
                ExplosionUtility.DoSectorExplosion(position, caster.MapHeld, verbProps.range, DamageDefOf.Flame, 3, CasterPawn, verbProps.spawnDef, angleStart, angleEnd);
            }


            if (verbProps.sprayEffecterDef != null)
            {
                AddEffecterToMaintain(verbProps.sprayEffecterDef.Spawn(caster.Position, currentTarget.Cell, caster.Map, 1f), caster.Position, currentTarget.Cell, 14, caster.Map);
            }

            lastShotTick = Find.TickManager.TicksGame;
        }
    }
}
