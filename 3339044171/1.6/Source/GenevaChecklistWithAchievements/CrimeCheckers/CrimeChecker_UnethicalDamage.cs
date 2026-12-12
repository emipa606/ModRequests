using System.Collections.Generic;
using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_UnethicalDamage: CrimeChecker_AnyoneInjured
	{
		public List<DamageDef> unethicalDamageDefs;
		
		public override void PrePawnInjured(Pawn pawn, DamageInfo dInfo) { }

		public override void OnPawnInjured(Pawn pawn, DamageInfo dInfo)
		{
			if (unethicalDamageDefs.Contains(dInfo.Def))
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}