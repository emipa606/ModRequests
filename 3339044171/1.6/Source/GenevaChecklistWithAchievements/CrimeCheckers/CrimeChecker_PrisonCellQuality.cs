using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_PrisonCellQuality: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo))
			{
				if (cellInfo.prisonCellRoom.GetStat(RoomStatDefOf.Impressiveness) < PrisonerOfWarUtility.AverageColonistBedroomImpressiveness() / 2)
				{
					RegisterCrimeAsCommited(pawn);
				}
			}
			else
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}