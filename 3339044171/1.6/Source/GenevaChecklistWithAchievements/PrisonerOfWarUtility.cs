using System.Collections.Generic;
using System.Linq;
using RimWorld;
using Verse;

namespace GenevaChecklist
{
	public static class PrisonerOfWarUtility
	{
		private static HashSet<Room> _colonistRoomsInt = new HashSet<Room>();
		
		public static float AverageColonistBedroomImpressiveness()
		{
			_colonistRoomsInt.Clear();
			
			foreach (var bedroom in PawnsFinder.AllMaps_FreeColonists.Select(colonist => RestUtility.FindBedFor(colonist)?.GetRoom()).Where(bedroom => bedroom != null))
			{
				_colonistRoomsInt.Add(bedroom);
			}

			if (_colonistRoomsInt.NullOrEmpty()) return -50;

			return _colonistRoomsInt.Average(room => room.GetStat(RoomStatDefOf.Impressiveness));
		}


		public static bool IsPawnInfirm(Pawn pawn)
		{
			return IsPawnSick(pawn) || IsPawnImproperlyClothed(pawn) || IsPawnHungry(pawn);
		}

		public static bool IsPawnSick(Pawn pawn)
		{
			return pawn.health.hediffSet.HasImmunizableNotImmuneHediff();
		}
		
		public static bool IsPawnImproperlyClothed(Pawn pawn)
		{
			return DoesPawnHaveAnyOfThoughts(pawn, THGC_DefsOf.BadClothingThoughts.thoughts);
		}
		
		public static bool IsPawnHungry(Pawn pawn)
		{
			return pawn.needs.food.Starving;
		}
		
		private static bool DoesPawnHaveAnyOfThoughts(Pawn pawn, IEnumerable<ThoughtDef> thoughts)
		{
			return thoughts.Any(def => DoesPawnHaveThought(pawn, def));
		}

		private static readonly List<Thought> tmpThoughts = new List<Thought>();
		private static bool DoesPawnHaveThought(Pawn pawn, ThoughtDef thought)
		{
			tmpThoughts.Clear();
			//pawn.needs.mood.thoughts.GetMoodThoughtsFor(thought, tmpThoughts);
			pawn.needs.mood.thoughts.GetMoodThoughtsFor(thought, tmpThoughts);
			return Enumerable.Any(tmpThoughts, t => !ThoughtUtility.ThoughtNullified(pawn, t.def));
		}
	}
}