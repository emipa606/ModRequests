using RimWorld;
using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using Verse;

namespace qheadpats
{	
	[DefOf]
	public static class QH_InteractionDefOf
	{
		public static InteractionDef QH_Headpat;

		static QH_InteractionDefOf()
		{
			DefOfHelper.EnsureInitializedInCtor(typeof(QH_InteractionDefOf));
		}
	}

	[DefOf]
	public static class QH_JobDefOf
	{
		public static JobDef QH_Headpat;

		static QH_JobDefOf()
		{
			DefOfHelper.EnsureInitializedInCtor(typeof(QH_JobDefOf));
		}
	}

	[DefOf]
	public static class QH_ThoughtDefOf
	{
		public static ThoughtDef QH_Headpatted_Positive;
		public static ThoughtDef QH_Headpatted_Negative_BadGene;
		public static ThoughtDef QH_Headpatted_Negative_TooOld;

		static QH_ThoughtDefOf()
		{
			DefOfHelper.EnsureInitializedInCtor(typeof(QH_ThoughtDefOf));
		}
	}

	[DefOf]
	public static class HeadpatsDefOf
	{
		public static KnownGenesDef QH_KnownGenes;

		static HeadpatsDefOf()
		{
			DefOfHelper.EnsureInitializedInCtor(typeof(HeadpatsDefOf));
		}
	}
}
