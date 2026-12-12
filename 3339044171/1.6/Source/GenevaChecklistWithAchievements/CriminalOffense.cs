using System.Collections.Generic;
using System.Linq;
using RimWorld;
using Verse;

namespace GenevaChecklist
{
	public class CriminalOffense: IExposable
	{
		public int TickCommitted;
		public WarCrimeDef CrimeCommited;
		public List<string> VictimNames;
		public List<int> VictimPawnIds;


		public CriminalOffense()
		{
			
		}
		
		public CriminalOffense(int tickCommitted, WarCrimeDef crimeCommited, List<string> victimNames, List<int> victimPawnIds)
		{
			TickCommitted = tickCommitted;
			CrimeCommited = crimeCommited;
			VictimNames = victimNames;
			VictimPawnIds = victimPawnIds;
		}

		public bool IsInvalid => CrimeCommited == null || VictimNames == null || VictimPawnIds == null;

		public void ExposeData()
		{
			Scribe_Values.Look(ref TickCommitted, "tickCommited");
			Scribe_Defs.Look(ref CrimeCommited, "crimeCommited");
			Scribe_Collections.Look(ref VictimNames, "victimNames");
			Scribe_Collections.Look(ref VictimPawnIds, "victimPawnIds");
		}
		
		public string FormatOffense()
		{
			return "THGC_OffenseFormat".Translate(CrimeCommited.label.CapitalizeFirst(), FormatVictims(),
				GenDate.DateReadoutStringAt(TickCommitted, Find.WorldGrid.LongLatOf(Find.CurrentMap.Tile)));
		}

		private string FormatVictims()
		{
			
			return VictimNames.Any() ? "THGC_VictimsFormat".Translate(string.Join(", ", VictimNames)) : "";
		}
	}
}