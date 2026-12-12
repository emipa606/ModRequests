using Verse;

namespace GenevaChecklist.CrimeCheckers.Parents
{
	public abstract class CrimeChecker_InjuredPawn: CrimeChecker
	{
		public abstract void PrePawnInjured(Pawn pawn, DamageInfo dInfo);
		public abstract void OnPawnInjured(Pawn pawn, DamageInfo dInfo);
	}
}