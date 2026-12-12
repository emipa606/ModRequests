using System.Linq;
using GenevaChecklist.CrimeCheckers.Parents;
using Verse;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_DampCell: CrimeChecker_DailyPrisonerCheck
	{
		public override void CheckPrisoner(Pawn pawn)
		{
			if (!DoesPrisonerHaveCell(pawn, out PrisonCellInfo cellInfo)) return;
			Map map = cellInfo.prisonCellRoom.Map;

			bool wet = cellInfo.prisonCellRoom.Cells.Select(cell => map.terrainGrid.TerrainAt(cell)).Any(terrain => terrain.IsWater || terrain.IsSoil);

			if (wet)
			{
				RegisterCrimeAsCommited(pawn);
			}
		}
	}
}