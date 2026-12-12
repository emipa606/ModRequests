using RimWorld;
using Verse;
using Verse.AI.Group;

namespace GenevaChecklist.CrimeCheckers.Parents
{
	public interface ICrimeChecker_OnRitualComplete: ICrimeChecker
	{
		public abstract void OnRitualToilComplete(PsychicRitual ritual, PsychicRitualToil toil);
	}
}