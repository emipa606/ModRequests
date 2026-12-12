using System;
using System.Collections.Generic;
using System.Linq;
using System.Security.Policy;
using GenevaChecklist.CrimeCheckers;
using GenevaChecklist.CrimeCheckers.Parents;
using HarmonyLib;
using RimWorld;
using Verse;

namespace GenevaChecklist
{
	public class GameComponent_GenevaChecklistTracker: GameComponent
	{
		public GameComponent_GenevaChecklistTracker(Game game) { }
		
		//Lists of all crime parents segregated by checker class
		public readonly List<WarCrimeDef> DailyPrisonerDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> MonthlyPrisonerDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> InjuredAnyoneDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> InjuredPrisonerDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> InjuredInnocentDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> EventOccuredDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> AbilityCastDefs = new List<WarCrimeDef>();
		public readonly List<WarCrimeDef> OnRitualDefs = new List<WarCrimeDef>();
		
		
		
		private List<CriminalOffense> _offensesCommited = new List<CriminalOffense>();

		private List<CriminalOffense> _offensesCommitedInLastQuadrum = new List<CriminalOffense>();

		public Dictionary<int, int> PrisonerLastInfirmTick => _prisonerLastInfirmTick ??= new Dictionary<int, int>();
		private Dictionary<int, int> _prisonerLastInfirmTick;
		private int _uniqueCrimeCount;
		private int? _uniqueCrimeCountThisGame;
		public int uniqueCrimeCountThisGame => _uniqueCrimeCountThisGame ??= CalculateNumberOfUniqueCrimesCommited();

		private int CalculateNumberOfUniqueCrimesCommited()
		{
			int count = 0;
			List<string> defNamesChecked = new List<string>();
			foreach (CriminalOffense criminalOffense in _offensesCommited)
			{
				if (defNamesChecked.ContainsAny(s => s.Equals(criminalOffense.CrimeCommited.defName))) continue;
				defNamesChecked.Add(criminalOffense.CrimeCommited.defName);
				count++;
			}

			return count;
		}
		public void RegisterOffenseCommited(CriminalOffense offense)
		{
			_offensesCommited.Add(offense);
			_offensesCommitedInLastQuadrum.Add(offense);
			_uniqueCrimeCountThisGame = null;
			
			MainTabWindow_WarCrimes.Clear();
		}

		public bool AllCrimesCommited => uniqueCrimeCountThisGame >= _uniqueCrimeCount;
		public bool NoCrimesCommited => _offensesCommited.Empty();
		
		
		public List<CriminalOffense> GetOffensesCommited()
		{
			return _offensesCommited;
		}

		public bool HasVictimBeenRecentVictimOfCrime(Pawn pawn, WarCrimeDef crime)
		{
			int id = pawn.thingIDNumber;
			return _offensesCommitedInLastQuadrum.Any(offense =>
				offense.CrimeCommited == crime && offense.VictimPawnIds.Contains(id));
		}

		public override void ExposeData()
		{
			base.ExposeData();
			Scribe_Collections.Look(ref _offensesCommited, "offensesCommited", LookMode.Deep);
			Scribe_Collections.Look(ref _offensesCommitedInLastQuadrum, "offensesCommitedInLastQuadrum", LookMode.Deep);
			Scribe_Collections.Look(ref _prisonerLastInfirmTick, "prisonerLastInfirmTick");

			if (Scribe.mode == LoadSaveMode.LoadingVars)
			{
				if (_offensesCommited.Any(offense => offense == null))
				{
					Log.Error("Geneva Checklist has null criminal offenses loaded. Removing those.");
				}
				_offensesCommited.RemoveWhere(offense => offense == null);
				
				if (_offensesCommited.Any(offense => offense.IsInvalid))
				{
					Log.Error("Geneva Checklist has invalid criminal offenses loaded. Removing those.");
				}
				_offensesCommited.RemoveWhere(offense => offense.IsInvalid);
			}
		}

		public static GameComponent_GenevaChecklistTracker Instance => _instance ??=
			Current.Game.GetComponent<GameComponent_GenevaChecklistTracker>();

		private static GameComponent_GenevaChecklistTracker _instance;

		public override void StartedNewGame()
		{
			base.StartedNewGame();
			Initialize();
			MainTabWindow_WarCrimes.Clear();
		}

		public override void LoadedGame()
		{
			base.LoadedGame();
			Initialize();
			MainTabWindow_WarCrimes.Clear();
		}

		public void OnEventOccured(HistoryEventDef historyEventDef)
		{
			EventOccuredDefs.Do(def => def.GetCrimeChecker<CrimeChecker_EventOccured>().OnEventHappened(historyEventDef));
		}
		
		private void Initialize()
		{
			_instance = null;
			
			foreach (WarCrimeDef warCrimeDef in DefDatabase<WarCrimeDef>.AllDefs)
			{
				//Classes
				if (warCrimeDef.IsType<CrimeChecker_DailyPrisonerCheck>()) DailyPrisonerDefs.Add(warCrimeDef);
				else if (warCrimeDef.IsType<CrimeChecker_MonthlyPrisonerCheck>()) MonthlyPrisonerDefs.Add(warCrimeDef);
				else if (warCrimeDef.IsType<CrimeChecker_AnyoneInjured>()) InjuredAnyoneDefs.Add(warCrimeDef);
				else if (warCrimeDef.IsType<CrimeChecker_PrisonerInjured>()) InjuredPrisonerDefs.Add(warCrimeDef);
				else if (warCrimeDef.IsType<CrimeChecker_InnocentInjured>()) InjuredInnocentDefs.Add(warCrimeDef);
				else if (warCrimeDef.IsType<CrimeChecker_EventOccured>()) EventOccuredDefs.Add(warCrimeDef);
				else if (warCrimeDef.IsType<CrimeChecker_UsedAbility>()) AbilityCastDefs.Add(warCrimeDef);
				
				//Interfaces
				if (warCrimeDef.ImplementsInterface<ICrimeChecker_OnRitualComplete>()) OnRitualDefs.Add(warCrimeDef);

				//Track how many crimes are being implemented
				_uniqueCrimeCount++;
			}
		}

		public int TicksSincePrisonerHasBeenInfirm(Pawn prisoner)
		{
			if (PrisonerLastInfirmTick.ContainsKey(prisoner.thingIDNumber))
			{
				return Find.TickManager.TicksGame - PrisonerLastInfirmTick[prisoner.thingIDNumber];
			}

			return (int)prisoner.records.GetValue(RecordDefOf.TimeAsPrisoner);
		}

		public override void GameComponentTick()
		{
			base.GameComponentTick();

			int ticksNow = Find.TickManager.TicksGame - 1;

			//Twice daily
			if (ticksNow % 30000 == 0)
			{
				List<Pawn> prisonersOfWar = PawnsFinder.AllMaps_PrisonersOfColony.Where(pawn => pawn.HomeFaction != Faction.OfPlayer && !PrisonBreakUtility.IsPrisonBreaking(pawn)).ToList();
				
				foreach (var prisoner in prisonersOfWar.Where(PrisonerOfWarUtility.IsPawnInfirm))
				{
					PrisonerLastInfirmTick[prisoner.thingIDNumber] = ticksNow;
				}
				
				//Daily
				if (ticksNow % 60000 == 0)
				{
					//Clear prison cells dictionary
					CrimeChecker_PrisonerCheck.CleanPrisonCellList();
					
					//Prune recent offenses commited
					_offensesCommitedInLastQuadrum.RemoveWhere(offense => offense.TickCommitted < ticksNow - 900000);
					
					//Daily prisoner crimes
					DailyPrisonerDefs.Do(def => def.GetCrimeChecker<CrimeChecker_DailyPrisonerCheck>().CheckAllPrisoners(prisonersOfWar));
					
					//Monthly
					if (ticksNow % 900000 == 0)
					{
						//Usage of banned symbols
						THGC_DefsOf.DesignatedSymbols?.GetCrimeChecker<CrimeChecker_UsingSymbol>().CheckHasBeenCommited();

					
						//Monthly prisoner crimes
						MonthlyPrisonerDefs.Do(def => def.GetCrimeChecker<CrimeChecker_MonthlyPrisonerCheck>().CheckAllPrisoners(prisonersOfWar));

						
						//Depriving children of education
						foreach (var colonist in PawnsFinder.AllMaps_FreeColonists.Where(colonist => colonist.needs.learning is {CurLevelPercentage: < 0.1f}))
						{
							THGC_DefsOf.ChildNoEducation.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(colonist);
						}
						
						
						
						//Yearly
						if (ticksNow % 3600000 == 0)
						{
						}
					}
				}
			}
		}

		/*private static void GiveHumanitarianAchievement()
		{
			//"AchievementsExpanded.GenericTracker, AchievementsExpanded"
			//"AchievementsExpanded.AchievementDef, AchievementsExpanded"
			//"AchievementsExpanded.AchievementPointManager, AchievementsExpanded"
			//Current.Game.GetComponent<AchievementPointManager>().;
			
			
			//GenDefDatabase.GetDef(Type.GetType("AchievementsExpanded.AchievementDef, AchievementsExpanded"), "THGC_Humanitarian")
		}

		private static void GiveEmpireOfEvilAchievement()
		{
			BirthsTracker
			//"THGC_EmpireOfEvil"
			Current.Game.GetComponent<AchievementPointManager>();
			
			MultipleBuildingTracker
			
			//
			//(new AchievementDef().tracker as GenericTracker).TriggeredCount++;
			//AchievementDef
		}*/
		
		
	}
}