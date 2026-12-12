using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;
using Verse.AI.Group;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_MemoryAlteration: CrimeChecker_UsedAbility, ICrimeChecker_OnRitualComplete
	{
		public PsychicRitualRoleDef targetRole;
		
		public void OnRitualToilComplete(PsychicRitual ritual, PsychicRitualToil toil)
		{
			if (toil is not PsychicRitualToil_Brainwipe) return;
			Pawn target = ritual.assignments.FirstAssignedPawn(targetRole);
			if (target == null) return;
			if (!target.HomeFaction.IsPlayer)
			{
				RegisterCrimeAsCommited(target);
			}
		}
	}
}