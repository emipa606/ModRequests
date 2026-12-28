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
    public class DamageWorker_AddInjuryNoEffect : DamageWorker_AddInjury
    {
        public override void ExplosionStart(Explosion explosion, List<IntVec3> cellsToAffect)
        {
            if (def.explosionHeatEnergyPerCell > float.Epsilon)
            {
                GenTemperature.PushHeat(explosion.Position, explosion.Map, def.explosionHeatEnergyPerCell * (float)cellsToAffect.Count);
            }
            if (explosion.doVisualEffects)
            {
                //FleckMaker.Static(explosion.Position, explosion.Map, FleckDefOf.ExplosionFlash, explosion.radius * 6f);
                if (explosion.Map == Find.CurrentMap)
                {
                    float magnitude = (explosion.Position.ToVector3Shifted() - Find.Camera.transform.position).magnitude;
                    Find.CameraDriver.shaker.DoShake(4f * explosion.radius * explosion.screenShakeFactor / magnitude);
                }
                ExplosionVisualEffectCenter(explosion);
            }
        }

        protected override void ExplosionVisualEffectCenter(Explosion explosion)
        {
            // for (int i = 0; i < 4; i++)
            // {
            //     FleckMaker.ThrowSmoke(explosion.Position.ToVector3Shifted() + Gen.RandomHorizontalVector(explosion.radius * 0.7f), explosion.Map, explosion.radius * 0.6f);
            // }
            if (def.explosionCenterFleck != null)
            {
                FleckMaker.Static(explosion.Position.ToVector3Shifted(), explosion.Map, def.explosionCenterFleck);
            }
            else if (def.explosionCenterMote != null)
            {
                MoteMaker.MakeStaticMote(explosion.Position.ToVector3Shifted(), explosion.Map, def.explosionCenterMote);
            }
            if (def.explosionCenterEffecter != null)
            {
                def.explosionCenterEffecter.Spawn(explosion.Position, explosion.Map, Vector3.zero);
            }
            if (def.explosionInteriorMote == null && def.explosionInteriorFleck == null && def.explosionInteriorEffecter == null)
            {
                return;
            }
            int num = Mathf.RoundToInt((float)Math.PI * explosion.radius * explosion.radius / 6f * def.explosionInteriorCellCountMultiplier);
            for (int j = 0; j < num; j++)
            {
                Vector3 vector = Gen.RandomHorizontalVector(explosion.radius * def.explosionInteriorCellDistanceMultiplier);
                if (def.explosionInteriorEffecter != null)
                {
                    Vector3 vect = explosion.Position.ToVector3Shifted() + vector;
                    def.explosionInteriorEffecter.Spawn(explosion.Position, vect.ToIntVec3(), explosion.Map);
                }
                else if (def.explosionInteriorFleck != null)
                {
                    FleckMaker.ThrowExplosionInterior(explosion.Position.ToVector3Shifted() + vector, explosion.Map, def.explosionInteriorFleck);
                }
                else
                {
                    MoteMaker.ThrowExplosionInteriorMote(explosion.Position.ToVector3Shifted() + vector, explosion.Map, def.explosionInteriorMote);
                }
            }
        }
    }

}