using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_UnisexCells: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (pawn.gender != Gender.Female) return;
			if (!DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo)) return;
			if (cellInfo.cellmates.ContainsAny(pawn1 => pawn1.gender == Gender.Male))
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}