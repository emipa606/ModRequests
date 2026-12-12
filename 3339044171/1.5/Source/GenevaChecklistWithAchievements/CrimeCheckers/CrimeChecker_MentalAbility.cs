using System.Collections.Generic;
using GenevaChecklist.CrimeCheckers.Parents;
using RimWorld;
using Verse;
using Verse.AI.Group;

namespace GenevaChecklist.CrimeCheckers
{
	public class CrimeChecker_MentalAbility: CrimeChecker_UsedAbility, ICrimeChecker_OnRitualComplete
	{
		public PsychicRitualRoleDef philophagyRole;
		public PsychicRitualRoleDef psychophagyRole;
		public List<string> slaveAbilityDefNames;
		
		public override void OnCastAbility(string abilityDefName, Pawn target)
		{
			base.OnCastAbility(abilityDefName, target);
			if (slaveAbilityDefNames.Contains(abilityDefName))
			{
				THGC_DefsOf.Enslavement.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(target);
			}
		}

		public void OnRitualToilComplete(PsychicRitual ritual, PsychicRitualToil toil)
		{
			switch (toil)
			{
				case PsychicRitualToil_Philophagy:
				{
					Pawn target = ritual.assignments.FirstAssignedPawn(philophagyRole);
					if (target == null) return;
					if (!target.HomeFaction.IsPlayer)
					{
						RegisterCrimeAsCommited(target);
					}

					break;
				}
				case PsychicRitualToil_Psychophagy:
				{
					Pawn target = ritual.assignments.FirstAssignedPawn(psychophagyRole);
					if (target == null) return;
					if (!target.HomeFaction.IsPlayer)
					{
						RegisterCrimeAsCommited(target);
					}

					break;
				}
			}
		}
	}
}