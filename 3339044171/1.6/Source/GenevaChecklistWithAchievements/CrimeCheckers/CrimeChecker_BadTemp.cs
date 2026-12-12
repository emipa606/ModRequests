using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_BadTemp: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			var temp = DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo) ? cellInfo.prisonCellRoom.Temperature : pawn.Map.mapTemperature.OutdoorTemp;
			if (!pawn.ComfortableTemperatureRange().Includes(temp))
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}