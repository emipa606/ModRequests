using System.Collections.Generic;
using System.Linq;
using RimWorld;
using UnityEngine;
using Verse;

namespace GenevaChecklist
{
	public class MainTabWindow_WarCrimes: MainTabWindow
	{
		private static Dictionary<WarCrimeDef, List<CriminalOffense>> _offensesGroupedByCrime;
		private static bool[] _expandedStates;
		private Vector2 _scrollPosition = Vector2.zero;
		private float _lastTotalHeight;

		public override Vector2 RequestedTabSize => new Vector2(800f, 650f);

		public override MainTabWindowAnchor Anchor => MainTabWindowAnchor.Right;

		public static void Clear()
		{
			_offensesGroupedByCrime = null;
			_expandedStates = null;
		}
		
		public override void DoWindowContents(Rect inRect)
		{
			if (_offensesGroupedByCrime == null)
			{
				// Fetch and group offenses by WarCrimeDef
				List<CriminalOffense> rawOffenses = GameComponent_GenevaChecklistTracker.Instance.GetOffensesCommited();
				_offensesGroupedByCrime = rawOffenses
					.GroupBy(o => o.CrimeCommited)
					.OrderBy(g => g.Key.order)
					.ToDictionary(g => g.Key, g => g.ToList());
        
				_expandedStates = new bool[_offensesGroupedByCrime.Count];
			}
			
			
			Rect outRect = new Rect(inRect);
			Rect viewRect = new Rect(outRect.x, outRect.y, outRect.width - 26f, _lastTotalHeight);
			Widgets.BeginScrollView(outRect, ref _scrollPosition, viewRect);
			Rect rect = new Rect(viewRect.x, viewRect.y, viewRect.width, 999999f);
			
			
			
			// Set up the style and layout
			Listing_Standard listing = new Listing_Standard(inRect, () => _scrollPosition);
			listing.Begin(rect);
			
			// Summary Section
			List<CriminalOffense> offenses = GameComponent_GenevaChecklistTracker.Instance.GetOffensesCommited();
			int totalOffenses = offenses.Count;

			// Get total possible WarCrimeDefs
			int totalPossibleCrimes = DefDatabase<WarCrimeDef>.AllDefsListForReading.Count;
			
			
			// Display the summary
			listing.Label("THGC_TotalCrimes".Translate(totalOffenses));
			listing.Label("THGC_UniqueCrimes".Translate(GameComponent_GenevaChecklistTracker.Instance.uniqueCrimeCountThisGame, totalPossibleCrimes));
			listing.Gap(10); // Space before the offenses list

			// Iterate through each WarCrimeDef and its offenses
			int index = 0;
			string lastGenevaSection = "";
			foreach ((WarCrimeDef crimeDef, List<CriminalOffense> offensesInGroup) in _offensesGroupedByCrime)
			{
				if (crimeDef.genevaConventionLocation != lastGenevaSection)
				{
					lastGenevaSection = crimeDef.genevaConventionLocation;
					Text.Font = GameFont.Medium;
					listing.Label(crimeDef.genevaConventionLocation);
					Text.Font = GameFont.Small;
				}
				
				// Create a collapsible section for each crime type
				Rect headerRect = listing.GetRect(Text.LineHeight);

				//Description tooltip
				TooltipHandler.TipRegion(headerRect, crimeDef.description);
				
				if (Widgets.ButtonText(headerRect, "THGC_Infractions".Translate(crimeDef.label, offensesInGroup.Count)))
				{
					_expandedStates[index] = !_expandedStates[index];
				}

				// Expandable details
				if (_expandedStates[index])
				{
					listing.Gap(5);
					foreach (CriminalOffense offense in offensesInGroup)
					{
						// Display each offense detail
						Rect offenseRect = listing.GetRect(Text.LineHeight);
						Widgets.Label(offenseRect, offense.FormatOffense());
					}
				}

				listing.Gap(5);
				index++;
			}
			
			Widgets.EndScrollView();
			_lastTotalHeight = listing.CurHeight;
			listing.End();
		}
	}
}