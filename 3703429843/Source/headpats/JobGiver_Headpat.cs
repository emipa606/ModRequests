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
	public class JobGiver_Headpat : ThinkNode_JobGiver
	{
		private const float MAX_HEADPAT_DISTANCE = 40f;

		protected override Job TryGiveJob(Pawn pawn)
		{
			if (pawn.Faction != Find.FactionManager.OfPlayer) return null;
			if (pawn.Map is null) return null;

			MapComp_HeadpatsTracker tracker = pawn.Map.GetComponent<MapComp_HeadpatsTracker>();
			if (tracker is null) return null;

			if (pawn?.genes is Pawn_GeneTracker genes)
				if (genes.GenesListForReading.ContainsAny(g => 
				                                          g.Active 
				                                          && tracker.NoHeadpatGenes.Contains(g.def)))
					return null;

			Pawn pawnToHeadpat = null;
			foreach (Pawn patee in pawn.Map.GetComponent<MapComp_HeadpatsTracker>().PattablePawns.Keys.InRandomOrder())
				if (patee != pawn && patee.Position.InHorDistOf(pawn.Position, MAX_HEADPAT_DISTANCE) && patee.GetRoom() == pawn.GetRoom() && !patee.Position.IsForbidden(pawn) && patee.CanCasuallyInteractNow())
				{
					pawnToHeadpat = patee;
					break;
				}
			if (pawnToHeadpat is null) return null;

			Job job = JobMaker.MakeJob(QH_JobDefOf.QH_Headpat, pawnToHeadpat);
			job.locomotionUrgency = LocomotionUrgency.Sprint;
			job.expiryInterval = 3000;
			return job;
		}
	}

}
