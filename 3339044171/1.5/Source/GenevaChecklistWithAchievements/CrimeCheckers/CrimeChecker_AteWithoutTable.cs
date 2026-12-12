using System.Collections.Generic;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_AteWithoutTable: CrimeChecker_DailyPrisonerCheck
	{
		private readonly List<Thought> _thoughtsInt = new List<Thought>();
		
		public override void CheckPrisoner(Pawn pawn)
		{
			_thoughtsInt.Clear();
			pawn.needs.mood.thoughts.GetAllMoodThoughts(_thoughtsInt);

			if (_thoughtsInt.Any(thought => thought.def == ThoughtDefOf.AteWithoutTable))
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}