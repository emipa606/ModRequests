using Verse;

namespace GenevaChecklist
{
	public static class GenevaExtensions
	{
		public static bool IsEthicallyHumanNonColonist(this Pawn pawn)
		{
			if (!pawn.RaceProps.Humanlike) return false;
			if (pawn.HomeFaction?.IsPlayer ?? false) return false;
			if (pawn.RaceProps.IsMechanoid) return false;
			if (pawn.IsMutant) return false;
			return true;
		}
	}
}