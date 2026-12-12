using System;
using System.Collections.Generic;
using System.Linq;
using RimWorld;
using Verse;

namespace GenevaChecklist.CrimeCheckers.Parents
{
	public class CrimeChecker
	{
		public WarCrimeDef Crime;

		public void RegisterCrimeAsCommited()
		{
			RegisterCrimeAsCommited(new Pawn[]{});
		}

		public void RegisterCrimeAsCommited(Pawn victim)
		{
			RegisterCrimeAsCommited(new  []{victim});
		}

		public virtual void RegisterCrimeAsCommited(IEnumerable<Pawn> victims)
		{
			Pawn[] victimsArray = victims as Pawn[] ?? victims.ToArray();
			

			string alert = "THGC_CrimeCommited".Translate(Crime.genevaConventionLocation, Crime.label);
			
			
			switch (GenevaChecklistMod.settings.AlertSetting)
			{
				case AlertSetting.Bad:
					Messages.Message(alert, new LookTargets(victimsArray), MessageTypeDefOf.NegativeEvent);
					break;
				case AlertSetting.Good:
					Messages.Message(alert, new LookTargets(victimsArray), MessageTypeDefOf.PositiveEvent);
					break;
				case AlertSetting.None:
					break;
				case AlertSetting.BadLetter:
					Find.LetterStack.ReceiveLetter("THGC_WarCrime".Translate(), alert, LetterDefOf.NegativeEvent);
					break;
				case AlertSetting.GoodLetter:
					Find.LetterStack.ReceiveLetter("THGC_WarCrime".Translate(), alert, LetterDefOf.PositiveEvent);
					break;
				default:
					throw new ArgumentOutOfRangeException();
			}
			
			GameComponent_GenevaChecklistTracker.Instance.RegisterOffenseCommited(new CriminalOffense(
				Find.TickManager.TicksGame,
				Crime,
				victimsArray.Select(pawn => pawn.Name.ToStringFull).ToList(),
				victimsArray.Select(pawn => pawn.thingIDNumber).ToList()
				));
		}
	}
}