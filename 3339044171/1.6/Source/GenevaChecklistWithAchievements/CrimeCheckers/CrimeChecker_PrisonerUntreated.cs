using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_PrisonerUntreated: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (!Enumerable.Any(pawn.health.hediffSet.hediffs, hediff => hediff.TendableNow() && hediff.ageTicks > 30000)) return;
			RegisterCrimeAsCommited(pawn);
		}
	}
}