using System.Collections.Generic;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers.Parents
{
	public class CrimeChecker_UsedAbility: CrimeChecker
	{
		public List<string> illegalAbilityDefNames;

		public virtual void OnCastAbility(string abilityDefName, Pawn target)
		{
			if (illegalAbilityDefNames.Contains(abilityDefName))
			{
				RegisterCrimeAsCommited(target);
			}
		}
	}
}