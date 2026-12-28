using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using Verse;
using RimWorld;

namespace EquipmentEx
{
    public static class ExplosionUtility
    {
        public static void DoSectorExplosion(IntVec3 position, Map map, float range, DamageDef damageDef, int damageAmount, Pawn instigator, ThingDef postSpawnDef, float angleStart, float angleEnd, bool doEffect = true)
        {
            GenExplosion.DoExplosion(
                center: position,
                map: map,
                radius: range,
                damType: damageDef,
                doSoundEffects: false,
                instigator: instigator,

                damAmount: damageAmount,

                postExplosionSpawnThingDef: postSpawnDef,
                affectedAngle: new FloatRange(angleStart, angleEnd),

                doVisualEffects: doEffect,
                propagationSpeed: 0.6f);

            if (angleEnd > 180)
            {
                angleEnd -= 360;
                angleStart = -180;
                GenExplosion.DoExplosion(
                    center: position,
                    map: map,
                    radius: range,
                    damType: damageDef,
                    doSoundEffects: false,
                    instigator: instigator,
                    damAmount: damageAmount,
                    postExplosionSpawnThingDef: postSpawnDef,
                    affectedAngle: new FloatRange(angleStart, angleEnd),
                    doVisualEffects: doEffect,
                    propagationSpeed: 0.6f);
            }

            if (angleStart < -180)
            {
                angleStart += 360;
                angleEnd = 180;
                GenExplosion.DoExplosion(
                    center: position,
                    map: map,
                    radius: range,
                    damType: damageDef,
                    doSoundEffects: false,
                    instigator: instigator,
                    damAmount: damageAmount,
                    postExplosionSpawnThingDef: postSpawnDef,
                    affectedAngle: new FloatRange(angleStart, angleEnd),
                    doVisualEffects: doEffect,
                    propagationSpeed: 0.6f);
            }
        }
    }
}
