using GenevaChecklist.CrimeCheckers.Parents;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_InjuredDownedPawn: CrimeChecker_AnyoneInjured
	{
		public override void PrePawnInjured(Pawn pawn, DamageInfo dInfo)
		{
			if (dInfo.IntendedTarget == pawn && pawn.Downed)
			{
				RegisterCrimeAsCommited();
			}
		}

		public override void OnPawnInjured(Pawn pawn, DamageInfo dInfo) { }
	}
}