using System;
using AchievementsExpanded;
using Verse;

namespace GenevaChecklist
{
	public class WarCrimeTracker: TrackerBase
	{
		public override string Key
		{
			get => nameof(WarCrimeTracker);
			set
			{
				
			}
		}	
		
		public WarCrimeTracker()
		{
		}

		public WarCrimeTracker(WarCrimeTracker reference)
			: base(reference)
		{
		}

		protected override string[] DebugText => new [] {""};
		
		
		public override Func<bool> AttachToLongTick => Trigger;

		public override bool Trigger()
		{
			return GameComponent_GenevaChecklistTracker.Instance.AllCrimesCommited;
		}
	}	
	

	public class NoWarCrimeTracker: TrackerBase
	{
		public override string Key
		{
			get => nameof(NoWarCrimeTracker);
			set
			{
				
			}
		}
		
		public NoWarCrimeTracker()
		{
		}

		public NoWarCrimeTracker(NoWarCrimeTracker reference)
			: base(reference)
		{
		}

		protected override string[] DebugText => new [] {""};
		
		
		public override Func<bool> AttachToLongTick => Trigger;

		public override bool Trigger()
		{
			return GenTicks.TicksGame >= 3600000 && GameComponent_GenevaChecklistTracker.Instance.NoCrimesCommited;
		}
	}
}