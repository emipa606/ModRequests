using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_ReligiousDeprivation: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo))
			{
				if (pawn.ideo.Ideo.GetPrecept(PreceptDefOf.IdeoBuilding) is Precept_Building altarPrecept)
				{
					if (cellInfo.prisonCellRoom.ContainedThings(altarPrecept.ThingDef).Any(containedThing => containedThing.StyleSourcePrecept == altarPrecept))
					{
						return;
					}
				}
			}
			
			RegisterCrimeAsCommited(pawn);
		}
	}
}