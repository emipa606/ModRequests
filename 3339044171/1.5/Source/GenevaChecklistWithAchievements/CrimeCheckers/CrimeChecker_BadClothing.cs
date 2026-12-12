using System.Collections.Generic;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_BadClothing: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (PrisonerOfWarUtility.IsPawnImproperlyClothed(pawn))
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}