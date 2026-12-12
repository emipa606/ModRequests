using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_NoBed: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (!DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo))
			{
				RegisterCrimeAsCommited(pawn);
				
				return;
			}

			if (RestUtility.FindBedFor(pawn).def == ThingDefOf.SleepingSpot)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}