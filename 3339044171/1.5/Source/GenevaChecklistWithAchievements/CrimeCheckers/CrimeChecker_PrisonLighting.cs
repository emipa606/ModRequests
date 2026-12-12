using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_PrisonLighting: CrimeChecker_DailyPrisonerCheck
	{
		public float minAverageLightingToSatisfy;
		
		public override void CheckPrisoner(Pawn pawn)
		{
			if (!DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo)) return;
			float lightingAverage = cellInfo.prisonCellRoom.Cells.Average(cell => cellInfo.prisonCellRoom.Map.glowGrid.GroundGlowAt(cell));
			if (lightingAverage < minAverageLightingToSatisfy)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}