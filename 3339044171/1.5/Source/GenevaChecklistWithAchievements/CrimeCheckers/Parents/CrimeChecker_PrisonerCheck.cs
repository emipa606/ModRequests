using System;
using System.Collections.Generic;
using System.Linq;
using JetBrains.Annotations;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers.Parents
{
	public abstract class CrimeChecker_PrisonerCheck: CrimeChecker
	{
		private static Dictionary<Pawn, PrisonCellInfo> prisonCells;

		public static void CleanPrisonCellList()
		{
			prisonCells = new Dictionary<Pawn, PrisonCellInfo>();
		}
		
		public abstract void CheckPrisoner(Pawn pawn);

		public void CheckAllPrisoners(IEnumerable<Pawn> prisoners)
		{
			foreach (Pawn prisoner in prisoners)
			{
				CheckPrisoner(prisoner);
			}
		}

		protected bool DoesPrisonerHaveCell(Pawn prisoner, out PrisonCellInfo cell)
		{
			if (prisonCells.TryGetValue(prisoner, out var prisonCell))
			{
				cell = prisonCell;
			}
			else
			{
				Room prisonCellRoom = RestUtility.FindBedFor(prisoner)?.GetRoom();

				if (prisonCellRoom != null)
				{
				
					List<Pawn> prisoners = new List<Pawn>();
					foreach (Thing containedThing in prisonCellRoom.ContainedAndAdjacentThings)
					{
						if (containedThing is Pawn pawn && pawn != prisoner && pawn.IsPrisoner && !prisoners.Contains(pawn))
							prisoners.Add(pawn);
					}

					cell = new PrisonCellInfo(prisonCellRoom, prisoners.ToList());
				}
				else
				{
					cell = null;
				}
				
				
				prisonCells[prisoner] = cell;
			}
			
			return cell != null;
		}
	}

	public abstract class CrimeChecker_DailyPrisonerCheck : CrimeChecker_PrisonerCheck
	{
		public override void RegisterCrimeAsCommited(IEnumerable<Pawn> victims)
		{
			
			Pawn[]  enumerable = victims as Pawn[] ?? victims.ToArray();
			if (enumerable.Length != 1)
			{
				Log.Error("Tried to register a crime against POWs as a group. These crimes should be registered only with one pawn at a time.");
				throw new Exception();
			}
			
			
			
			//Only do it if it hasn't been recently marked (in last month)
			if (GameComponent_GenevaChecklistTracker.Instance.HasVictimBeenRecentVictimOfCrime(enumerable[0], Crime)) return;
			base.RegisterCrimeAsCommited(enumerable);
		}
	}

	public abstract class CrimeChecker_MonthlyPrisonerCheck : CrimeChecker_PrisonerCheck
	{
		public override void RegisterCrimeAsCommited(IEnumerable<Pawn> victims)
		{
			Pawn[] enumerable = victims as Pawn[] ?? victims.ToArray();
			if (enumerable.Length != 1)
			{
				Log.Error("Tried to register a crime against POWs as a group. These crimes should be registered only with one pawn at a time.");
				throw new Exception();
			}
			base.RegisterCrimeAsCommited(enumerable);
		}
	}

	public class CrimeChecker_MonthlyPrisonerCheckAlwaysFail : CrimeChecker_MonthlyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			RegisterCrimeAsCommited(pawn);
		}
	}
	
	public class CrimeChecker_DailyPrisonerCheckAlwaysFail: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			RegisterCrimeAsCommited(pawn);
		}
	}
	
	public class CrimeChecker_DailyPrisonerCheckAlwaysFailOnChildren: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (pawn.ageTracker.AgeBiologicalYears < 15)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}

	public record PrisonCellInfo(Room prisonCellRoom, List<Pawn> cellmates);
	
}

namespace System.Runtime.CompilerServices
{
	internal static class IsExternalInit { }
}