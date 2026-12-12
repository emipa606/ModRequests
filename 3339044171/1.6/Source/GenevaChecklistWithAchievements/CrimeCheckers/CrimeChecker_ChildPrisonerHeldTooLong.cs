using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_ChildPrisonerHeldTooLong: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (pawn.ageTracker.AgeBiologicalYears >= 15) return; 
			//If pawn has spent over a month as prisoner, it's a war crime
			if (GameComponent_GenevaChecklistTracker.Instance.TicksSincePrisonerHasBeenInfirm(pawn) > 180000)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}

