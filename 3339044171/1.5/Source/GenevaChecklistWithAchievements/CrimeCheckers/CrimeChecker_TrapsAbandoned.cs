using System.Collections.Generic;
using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using RimWorld.Planet;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_TrapsAbandoned: CrimeChecker
	{
		public void OnMapAbandoned(Map map)
		{
			//Log.Message(map.listerBuildings.AllBuildingsColonistOfClass<Building_Trap>().Count());
			if (map.listerBuildings.AllBuildingsColonistOfClass<Building_Trap>().Any())
			{
				RegisterCrimeAsCommited();
			}
		}
	}
}