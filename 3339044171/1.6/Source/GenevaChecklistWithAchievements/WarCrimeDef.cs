using System;
using GenevaChecklist.CrimeCheckers;
using GenevaChecklist.CrimeCheckers.Parents;
using JetBrains.Annotations;
using Verse;

namespace GenevaChecklist
{
	public class WarCrimeDef: Def
	{
		public string genevaConventionLocation;

		public string pastTenseBrief;

		public int order;

		public CrimeChecker checker;

		public override void PostLoad()
		{
			base.PostLoad();
			checker.Crime = this;
		}

		[NotNull]
		public T GetCrimeChecker<T>() where T: CrimeChecker
		{
			return (checker as T)!;
		}
		
		[NotNull]
		public T GetCrimeCheckerInterface<T>() where T: class, ICrimeChecker
		{
			return (checker as T)!;
		}

		public bool IsType<T>() where T : CrimeChecker
		{
			return checker is T;
		}
		
		public bool ImplementsInterface<T>() where T : ICrimeChecker
		{
			return checker is T;
		}
	}
}