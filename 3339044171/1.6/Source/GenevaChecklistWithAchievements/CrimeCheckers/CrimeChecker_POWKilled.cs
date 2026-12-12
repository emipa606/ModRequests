using GenevaChecklist.CrimeCheckers.Parents;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_POWKilled : CrimeChecker_PrisonerInjured
	{
		public override void PrePawnInjured(Pawn pawn, DamageInfo dInfo) { }

		public override void OnPawnInjured(Pawn pawn, DamageInfo dInfo)
		{
			if (pawn.Dead) RegisterCrimeAsCommited(pawn);
		}
	}
}