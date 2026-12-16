using RimWorld;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using Verse;

namespace qheadpats
{
    public class MapComp_HeadpatsTracker : MapComponent
    {
        public MapComp_HeadpatsTracker(Map map) : base(map) {}

		public HashSet<GeneDef> HeadpatGenes = new HashSet<GeneDef>();
		public HashSet<GeneDef> NoHeadpatGenes = new HashSet<GeneDef>();

		public Dictionary<Pawn, int> PattablePawns = new Dictionary<Pawn, int>();

		public override void FinalizeInit()
		{
			HeadpatGenes = HeadpatsDefOf.QH_KnownGenes.pattable.ToHashSet();
			NoHeadpatGenes = HeadpatsDefOf.QH_KnownGenes.doesNotLikeIt.ToHashSet();
			
			bool anthrosonaeActive = ModLister.GetActiveModWithIdentifier("atk.anthrosonae") != null;
			if (anthrosonaeActive) //remove if i ever autopatch anything more than anthrosonae
			foreach (GeneDef d in DefDatabase<GeneDef>.AllDefs)
			{
				//anthrosonae autopatcher
				if (anthrosonaeActive && d.defName.StartsWith("ATK_"))
					HeadpatGenes.Add(d);
			}

			FindThePattableOnes();
			
			/*
			StringBuilder sb = new StringBuilder();
			sb.Append("Headpats genes: ");
			foreach (GeneDef d in HeadpatGenes)
				sb.Append(d.label + ", ");
			Log.Message(sb.ToString());

			sb = new StringBuilder();
			sb.Append("No like headpats genes: ");
			foreach (GeneDef d in NoHeadpatGenes)
				sb.Append(d.label + ", ");
			Log.Message(sb.ToString());
			*/
		}

		public override void MapComponentTick()
		{
			if (Find.TickManager.TicksGame % 30000 != 0) //every 30k ticks recheck (twice per day)
				return;

			FindThePattableOnes();
		}

		private void FindThePattableOnes()
		{
			foreach (Pawn p in map.mapPawns.AllHumanlike)
			{
				if (p is null || !p.IsPlayerControlled) continue;

				int count = 0;

				if (p.def.HasModExtension<ModExtension_Pattable>())
				{
					count = 3;
				}
				else
				{
					foreach (Gene g in p.genes.GenesListForReading)
					{
						if (!g.Active) continue;

						if (HeadpatGenes.Contains(g.def))
							count++;
					}
				}

				if (PattablePawns.ContainsKey(p))
				{
					if (count == 0 && p.ageTracker.AgeBiologicalYears > 14)
						PattablePawns.Remove(p);
				}
				else if (count > 0)
					PattablePawns.Add(p, count);
				else if (p.ageTracker.AgeBiologicalYears <= 14)
					PattablePawns.Add(p, 0);
			}

			
			/*
			StringBuilder sb = new StringBuilder();
			sb.Append("The pattable ones: ");
			foreach (Pawn p in PattablePawns.Keys)
				sb.Append(p.Name + ", ");
			Log.Message(sb.ToString());
			*/
		}
    }

	/* old autopatcher (disabled because it turns out there's a lot of ears and tails out there that don't fit)
	RegexOptions opt = RegexOptions.IgnoreCase;
	Regex FurRegex = new Regex("(?:^|[^a-z])(fur(?:|ry|skin)|feather(?:|s|y|skin))(?:$|[^a-z])", opt);
	Regex TailRegex = new Regex("(?:^|[^a-z])(tail)(?:$|[^a-z])", opt);
	Regex EarRegex = new Regex("(?:^|[^a-z])(ear)(?:|s)(?:$|[^a-z])", opt);
	foreach (GeneDef d in DefDatabase<GeneDef>.AllDefs)
	{
		if (d is null || HeadpatGenes.Contains(d)) continue;

		if (d.exclusionTags?.Contains("Tail") ?? false
			|| FurRegex.IsMatch(d.defName)
			|| TailRegex.IsMatch(d.defName)
			|| EarRegex.IsMatch(d.defName)
			) 
			{ HeadpatGenes.Add(d); }
	}
	*/

}
