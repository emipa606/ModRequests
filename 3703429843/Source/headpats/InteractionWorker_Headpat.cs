using RimWorld;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using Verse;

namespace qheadpats
{
	public class InteractionWorker_Headpat : InteractionWorker
	{
		public override void Interacted(Pawn initiator, Pawn recipient, List<RulePackDef> extraSentencePacks, out string letterText, out string letterLabel, out LetterDef letterDef, out LookTargets lookTargets)
		{
			AddHeadpatThought(recipient);
			letterText = null;
			letterLabel = null;
			letterDef = null;
			lookTargets = null;
		}

		private void AddHeadpatThought(Pawn recipient)
		{
			if (recipient.NonHumanlikeOrWildMan())
			{
				//Log.ErrorOnce("Managed to get to AddHeadpatThought for non-human pawn " + recipient.Name + " (" + recipient.def.defName + "). How did this happen?", recipient.def.defNameHash ^ 69420);
				return;
			}

			if (recipient.Map is null || recipient.needs.mood is null) return;

			MapComp_HeadpatsTracker comp = recipient.Map.GetComponent<MapComp_HeadpatsTracker>();
			if (comp is null) return;

			ThoughtDef def;
			if ((recipient.genes?.GenesListForReading.ContainsAny(g => g.Active && comp.NoHeadpatGenes.Contains(g.def)) 
			                    ?? true)
			     && !recipient.def.HasModExtension<ModExtension_Pattable>())
				def = QH_ThoughtDefOf.QH_Headpatted_Negative_BadGene;

			else if (recipient.ageTracker.AgeBiologicalYears > 9
					 && (recipient.story.traits.HasTrait(TraitDefOf.Psychopath)
						 || comp.PattablePawns[recipient] <= 0))
				def = QH_ThoughtDefOf.QH_Headpatted_Negative_TooOld;

			else
				def = QH_ThoughtDefOf.QH_Headpatted_Positive;


			if (recipient.needs.mood.thoughts.memories.GetFirstMemoryOfDef(def) is Thought_Memory memory)
			{
				memory.SetForcedStage(Math.Min(memory.CurStageIndex + 1, memory.def.stages.Count() - 1));
				memory.Renew();
			}
			else
			{
				recipient.needs.mood.thoughts.memories.TryGainMemoryFast(def);
			}
		}
	}

}
