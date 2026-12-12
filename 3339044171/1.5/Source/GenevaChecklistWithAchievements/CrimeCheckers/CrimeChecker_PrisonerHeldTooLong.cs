using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_PrisonerHeldTooLong: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			//If pawn has spent over a month as prisoner, it's a war crime
			if (GameComponent_GenevaChecklistTracker.Instance.TicksSincePrisonerHasBeenInfirm(pawn) > 900000)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}