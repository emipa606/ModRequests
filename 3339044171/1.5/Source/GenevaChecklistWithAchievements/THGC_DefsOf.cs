using RimWorld;

namespace GenevaChecklist
{
	[DefOf]
	public static class THGC_DefsOf
	{
		[MayRequireIdeology]
		public static WarCrimeDef DesignatedSymbols;
		//Ushanka's only
		[MayRequire("Ushanka.BiologicalWarfare")]
		public static WarCrimeDef PrisonerExperimentation;
		public static WarCrimeDef PrisonerViolence;
		public static WarCrimeDef NonvenerationOfDead;
		public static WarCrimeDef ReleasePrisonerSick;
		public static WarCrimeDef ReleasePrisonerNude;
		public static WarCrimeDef ReleasePrisonerHungry;
		public static WarCrimeDef Deportation;
		public static WarCrimeDef Recruitment;
		public static WarCrimeDef EnvironmentalDestruction;
		[MayRequireAnyOf("Ludeon.RimWorld.Ideology, VanillaExpanded.VPsycastsE")]
		public static WarCrimeDef Enslavement;
		public static WarCrimeDef AbandonedTraps;
		public static WarCrimeDef UnlabeledTraps;
		public static WarCrimeDef ChildNoEducation;
		//Ushanka's only
		[MayRequire("Ushanka.BiologicalWarfare")]
		public static WarCrimeDef BiologicalWarfare;
		
		
		public static ThoughtGroupDef BadClothingThoughts;

		[MayRequireIdeology]
		public static ThoughtDef AteNonCannibalFood_Horrible;
	}
}