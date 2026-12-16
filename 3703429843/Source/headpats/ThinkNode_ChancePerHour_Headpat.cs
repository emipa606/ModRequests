using RimWorld;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using Verse;
using Verse.AI;

namespace qheadpats
{
	public class ThinkNode_ChancePerHour_Headpat : ThinkNode_ChancePerHour
	{
		private const float MTB_HOURS = 5;

		protected override float MtbHours(Pawn pawn)
		{
			if (pawn.story.traits.HasTrait(TraitDefOf.Psychopath)
			    || (ModsConfig.AnomalyActive
			        && pawn.health.hediffSet.hediffs.ContainsAny
			           (h => h.def == HediffDefOf.Inhumanized))
			   )
				return -1;

			return MTB_HOURS;
		}
	}
}
