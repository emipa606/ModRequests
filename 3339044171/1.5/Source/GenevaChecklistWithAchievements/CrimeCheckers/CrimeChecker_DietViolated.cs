using System.Collections.Generic;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;
using Verse.AI;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_DietViolated: CrimeChecker_DailyPrisonerCheck
	{
		private readonly List<Thought> _thoughtsInt = new List<Thought>();
		
		public override void CheckPrisoner(Pawn pawn)
		{
			
			_thoughtsInt.Clear();
			pawn.needs.mood.thoughts.GetAllMoodThoughts(_thoughtsInt);

			bool violated = false;
			
			foreach (Thought thought in _thoughtsInt)
			{
				if (thought is not Thought_FoodEaten thoughtFoodEaten) continue;
				
				if (thought.MoodOffset() >= 0) continue;
				//We do not need to obey cannibalistic thoughts
				if (thoughtFoodEaten.def == THGC_DefsOf.AteNonCannibalFood_Horrible) continue;
				violated = true;
				break;
			}

			if (violated)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}