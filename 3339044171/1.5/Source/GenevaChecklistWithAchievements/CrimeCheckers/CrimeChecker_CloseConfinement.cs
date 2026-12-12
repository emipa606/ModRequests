using System.Collections.Generic;
using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_CloseConfinement: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (!DoesPrisonerHaveCell(pawn, out PrisonCellInfo prisonCellInfo)) return;
			
			List<Pawn> prisoners = pawn.Map.mapPawns.PrisonersOfColony
				.Where(pawn1 => pawn1 != pawn && pawn1.gender == pawn.gender).ToList();
			//If there are no prisonmates of the same gender
			if (!prisoners.Any()) return;
			//And they are alone
			if (!prisonCellInfo.cellmates.Any())
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}