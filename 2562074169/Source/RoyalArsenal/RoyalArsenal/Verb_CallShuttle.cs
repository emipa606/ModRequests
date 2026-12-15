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
    class Verb_CallShuttle : Verb_CastBase
    {
		public const int DurationTicks = 540;
		protected override bool TryCastShot()
		{
			if (currentTarget.HasThing && currentTarget.Thing.Map != caster.Map)
			{
				return false;
			}
			Thing thing = ThingMaker.MakeThing(ThingDefOf.Shuttle);
			thing.TryGetComp<CompShuttle>().permitShuttle = true;
			TransportShip transportShip = TransportShipMaker.MakeTransportShip(TransportShipDefOf.Ship_Shuttle, null, thing);
			transportShip.ArriveAt(currentTarget.Cell, caster.Map.Parent);
			transportShip.AddJobs(ShipJobDefOf.WaitForever, ShipJobDefOf.Unload, ShipJobDefOf.FlyAway);
			base.ReloadableCompSource?.UsedOnce();
			return true;
		}
    }
}
