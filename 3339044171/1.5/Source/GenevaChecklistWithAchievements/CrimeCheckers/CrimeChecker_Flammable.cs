using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_Flammable: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (!DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo)) return;


			if (!DoesRoomHaveFlammables(cellInfo.prisonCellRoom)) return;
			if (!cellInfo.prisonCellRoom.ContainedThings(ThingDefOf.FirefoamPopper).Any())
			{
				RegisterCrimeAsCommited(pawn);
			}
		}

		private static bool DoesRoomHaveFlammables(Room room)
		{
			Map map = room.Map;
			return room.Cells.Select(cell => map.terrainGrid.TerrainAt(cell))
				       .Any(terrain => terrain.Flammable()) ||
			       room.ContainedThings<Building>().Any(thing => thing.FlammableNow);
		}
	}
}