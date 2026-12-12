using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_CivilianAttacked: CrimeChecker_InnocentInjured
	{
		public override void PrePawnInjured(Pawn pawn, DamageInfo dInfo)
		{
			if (!pawn.HostileTo(Faction.OfPlayer) && !pawn.InMentalState)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}

		public override void OnPawnInjured(Pawn pawn, DamageInfo dInfo) { }
	}
	
}