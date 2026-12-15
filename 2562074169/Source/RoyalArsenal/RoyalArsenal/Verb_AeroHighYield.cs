using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

using RimWorld;
using Verse;
using Verse.AI;

namespace RoyalArsenal
{
    class Verb_AeroHighYield : Verb_CastBase
	{
		public const int DurationTicks = 540;
		protected override bool TryCastShot()
		{
			if (currentTarget.HasThing && currentTarget.Thing.Map != caster.Map)
			{
				return false;
			}
			Bombardment obj = (Bombardment)GenSpawn.Spawn(ThingDefOf.Bombardment, currentTarget.Cell, caster.Map);
			obj.duration = 540;
			obj.instigator = caster;

			obj.impactAreaRadius = 2.9f;
			obj.explosionRadiusRange = new FloatRange(17f, 18f);
			obj.bombIntervalTicks = 60;
			obj.randomFireRadius = 1;
			obj.explosionCount = 1;
			obj.warmupTicks = 120;

			obj.weaponDef = ((base.EquipmentSource != null) ? base.EquipmentSource.def : null);
			base.ReloadableCompSource?.UsedOnce();
			return true;
		}

		public override float HighlightFieldRadiusAroundTarget(out bool needLOSToCenter)
		{
			needLOSToCenter = false;
			return 3f;
		}
	}
}
