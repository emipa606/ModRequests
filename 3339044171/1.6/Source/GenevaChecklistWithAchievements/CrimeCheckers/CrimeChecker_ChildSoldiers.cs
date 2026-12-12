using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_ChildSoldiers: CrimeChecker_AnyoneInjured
	{
		public override void PrePawnInjured(Pawn pawn, DamageInfo dInfo)
		{
			if (dInfo.Instigator is not Pawn attacker) return;
			if (!attacker.IsEthicallyHumanNonColonist()) return;
			if (attacker.ageTracker.AgeBiologicalYears < 15)
			{
				RegisterCrimeAsCommited(attacker);
			}
		}

		public override void OnPawnInjured(Pawn pawn, DamageInfo dInfo)
		{
		}
	}
}