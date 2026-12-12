using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;
using Verse.AI.Group;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_AgeAlteration: CrimeChecker_UsedAbility, ICrimeChecker_OnRitualComplete
	{
		public PsychicRitualRoleDef targetRole;
		
		public void OnRitualToilComplete(PsychicRitual ritual, PsychicRitualToil toil)
		{
			if (toil is not PsychicRitualToil_Chronophagy) return;
			Pawn target = ritual?.assignments?.FirstAssignedPawn(targetRole);
			if (target == null) return;
			if (!(target.HomeFaction?.IsPlayer ?? false))
			{
				RegisterCrimeAsCommited(target);
			}
		}
	}
}