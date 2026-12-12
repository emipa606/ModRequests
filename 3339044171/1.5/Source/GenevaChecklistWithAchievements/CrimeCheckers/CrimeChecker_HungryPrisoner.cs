using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using RimWorld.Planet;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_HungryPrisoner: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (PrisonerOfWarUtility.IsPawnHungry(pawn))
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}