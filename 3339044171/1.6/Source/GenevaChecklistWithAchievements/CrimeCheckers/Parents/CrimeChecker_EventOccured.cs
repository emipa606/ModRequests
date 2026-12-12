using RimWorld;

namespace GenevaChecklist.CrimeCheckers.Parents
{
	public class CrimeChecker_EventOccured: CrimeChecker
	{
		public HistoryEventDef eventDef;

		public void OnEventHappened(HistoryEventDef historyEvent)
		{
			if (historyEvent == eventDef)
			{
				RegisterCrimeAsCommited();
			}
		}
	}
}