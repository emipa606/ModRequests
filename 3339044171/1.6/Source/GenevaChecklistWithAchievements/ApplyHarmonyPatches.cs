using System;
using System.Collections.Generic;
using System.Linq;
using System.Reflection;
using GenevaChecklist.CrimeCheckers;
using GenevaChecklist.CrimeCheckers.Parents;
using HarmonyLib;
using RimWorld;
using RimWorld.Planet;
using Verse;
using Verse.AI.Group;

namespace GenevaChecklist
{
	[StaticConstructorOnStartup]
	public class ApplyHarmonyPatches
	{
		static ApplyHarmonyPatches()
		{
			Harmony harmony = new Harmony("thatHitmann.GenevaChecklist");
			
			//Surgical violations
			harmony.Patch(AccessTools.Method(typeof(RecipeWorker), "ReportViolation"),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostReportedViolation)));

			//Dealing damage
			harmony.Patch(AccessTools.Method(typeof(Pawn), nameof(Pawn.PostApplyDamage)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostPawnDamaged)));
			harmony.Patch(AccessTools.Method(typeof(Pawn), nameof(Pawn.PreApplyDamage)),
					postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostPrePawnDamaged)));
			
			
			//Cremation or destruction of corpses
			harmony.Patch(AccessTools.Method(typeof(Corpse), nameof(Corpse.PostCorpseDestroy)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostPostCorpseDestroyed)));
			
			
			//Prisoner return
			harmony.Patch(AccessTools.Method(typeof(GuestUtility), nameof(GuestUtility.IsSellingToSlavery)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostSoldToSlavery)));
			harmony.Patch(AccessTools.Method(typeof(GenGuest), nameof(GenGuest.PrisonerRelease)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostPrisonerRelease)));
			harmony.Patch(AccessTools.Method(typeof(TransportersArrivalAction_GiveGift), nameof(TransportersArrivalAction_GiveGift.Arrived)),
				prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PrePrisonerGiftedByAir)));
			harmony.Patch(AccessTools.Method(typeof(Toils_Interpersonal), nameof(Toils_Interpersonal.ReduceWill)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostReduceWill)));
			harmony.Patch(AccessTools.Method(typeof(GenGuest), nameof(GenGuest.TryEnslavePrisoner)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostTryEnslavePrisoner)));
			
			
			harmony.Patch(AccessTools.Method(typeof(HistoryEventsManager), nameof(HistoryEventsManager.RecordEvent)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostEventRecorded)));
			
			
			harmony.Patch(AccessTools.FirstMethod(typeof(InteractionWorker_RecruitAttempt), info => info.GetParameters().Length == 6 && info.Name == nameof(InteractionWorker_RecruitAttempt.DoRecruit)),
				prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PreRecruited)));


			harmony.Patch(AccessTools.Method(typeof(CompDissolutionEffect_Goodwill),
					nameof(CompDissolutionEffect_Goodwill.DoDissolutionEffectMap)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostDoDissolutionEffectMap)));

			harmony.Patch(AccessTools.Method(typeof(CompDissolutionEffect_Goodwill),
					nameof(CompDissolutionEffect_Goodwill.DoDissolutionEffectWorld)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostAddWorldDissolutionEvent)));

			harmony.Patch(
				AccessTools.Method(typeof(Ability), "ApplyEffects", new[]
				{
					typeof(IEnumerable<CompAbilityEffect>),
					typeof(LocalTargetInfo),
					typeof(LocalTargetInfo)
				}), prefix: new HarmonyMethod(
					typeof(ApplyHarmonyPatches), nameof(PreApplyAbilityEffects)));
			
			if (ModLister.GetActiveModWithIdentifier("VanillaExpanded.VPsycastsE", true) != null)
			{
				//If Vanilla Psycasts expanded is active we need a new patch
				harmony.Patch(AccessTools.Method(Type.GetType("VEF.Abilities.Ability, VEF"), "Cast", new[] {typeof(GlobalTargetInfo[])}),
					prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PreVanillaExpandedAbilityCast)));
			}
			

			harmony.Patch(AccessTools.Method(typeof(MapParent), nameof(MapParent.Notify_MyMapRemoved)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostNotifyMapRemoved)));
			
			harmony.Patch(AccessTools.Method(typeof(Building_Trap), nameof(Building_Trap.SpawnSetup)),
				postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostTrapSpawned)));


			//harmony.Patch(AccessTools.Method(typeof(RitualOutcomeEffectWorker_Trial), nameof(RitualOutcomeEffectWorker_Trial.Apply)),
			//	postfix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PostTrial)));
			
			
			
			harmony.Patch(AccessTools.Method(typeof(PsychicRitualToil), nameof(PsychicRitualToil.Start)),
				prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PrePsychicRitualComplete)));
			
			//TODO check this while updating. Ludeon's broken ass psychic ritual toils don't call base.Start() on some toils
			harmony.Patch(AccessTools.Method(typeof(PsychicRitualToil_Chronophagy), nameof(PsychicRitualToil_Chronophagy.Start)),
				prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PrePsychicRitualComplete)));
			harmony.Patch(AccessTools.Method(typeof(PsychicRitualToil_Philophagy), nameof(PsychicRitualToil_Philophagy.Start)),
				prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PrePsychicRitualCompleteButForPhilophagyBecauseThatOneIsDifferentForSomeReason)));
			harmony.Patch(AccessTools.Method(typeof(PsychicRitualToil_Psychophagy), nameof(PsychicRitualToil_Psychophagy.Start)),
				prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(PrePsychicRitualComplete)));

			//Ushanka's biological warfare
			if (ModLister.GetActiveModWithIdentifier("Ushanka.BiologicalWarfare", true) != null)
			{
				harmony.Patch(AccessTools.Method(Type.GetType("USH_BW.CompGasVent, BiologicalWarfare"), "DamageGoodwill"),
					prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(GasVentWarCrime)));
				harmony.Patch(AccessTools.Method(Type.GetType("USH_BW.CompVirusReplicator, BiologicalWarfare"), "DamageGoodwill"),
					prefix: new HarmonyMethod(typeof(ApplyHarmonyPatches), nameof(VirusReplicatorWarCrime)));
			}
		}
		private static void GasVentWarCrime(ThingWithComps ___parent, Pawn caster, IntVec3 cell)
		{
			if (!caster.Faction.IsPlayer) return;
			IEnumerable<Thing> things = cell.GetThingList(___parent.Map);
			foreach (Thing thing in things)
			{
				if (thing is not Pawn pawn) continue;
				if ((pawn.Faction?.IsPlayer ?? false) || !pawn.RaceProps.Humanlike) continue;
				THGC_DefsOf.BiologicalWarfare.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(pawn);
			}
		}
		private static void VirusReplicatorWarCrime(Pawn caster, Pawn damaged)
		{
			if (!caster.Faction.IsPlayer) return;
			if ((damaged.Faction?.IsPlayer ?? false) || !damaged.RaceProps.Humanlike) return;
			THGC_DefsOf.PrisonerExperimentation.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(damaged);
		}
		
		private static bool PreVanillaExpandedAbilityCast(GlobalTargetInfo[] targets, Def ___def, Pawn ___pawn)
		{
			if (!___pawn.Faction.IsPlayer) return true;
			if (!targets.Any()) return true;
			Pawn target = targets[0].Pawn;
			if (target == null) return true;
			if (!target.IsEthicallyHumanNonColonist()) return true;
			foreach (WarCrimeDef instanceAbilityCastDef in GameComponent_GenevaChecklistTracker.Instance.AbilityCastDefs)
			{
				instanceAbilityCastDef.GetCrimeChecker<CrimeChecker_UsedAbility>().OnCastAbility(___def.defName, target);
			}
			return true;
		}

		private static bool PreApplyAbilityEffects(
			Ability __instance,
			IEnumerable<CompAbilityEffect> effects,
			LocalTargetInfo target,
			LocalTargetInfo dest)
		{
			if (!(__instance.pawn?.Faction?.IsPlayer ?? false)) return true;
			if (target.Pawn == null) return true;
			if (!target.Pawn.IsEthicallyHumanNonColonist()) return true;
			
			foreach (WarCrimeDef instanceAbilityCastDef in GameComponent_GenevaChecklistTracker.Instance.AbilityCastDefs)
			{
				instanceAbilityCastDef.GetCrimeChecker<CrimeChecker_UsedAbility>().OnCastAbility(__instance.def.defName, target.Pawn);
			}

			return true;
		}
		
		private static bool PrePsychicRitualCompleteButForPhilophagyBecauseThatOneIsDifferentForSomeReason(
			PsychicRitualToil __instance, PsychicRitual psychicRitual, PsychicRitualGraph graph)
		{
			return PrePsychicRitualComplete(__instance, psychicRitual, graph);
		}
		
		private static bool PrePsychicRitualComplete(PsychicRitualToil __instance, PsychicRitual psychicRitual, PsychicRitualGraph parent)
		{
			foreach (WarCrimeDef instanceOnRitualDef in GameComponent_GenevaChecklistTracker.Instance.OnRitualDefs)
			{
				instanceOnRitualDef.GetCrimeCheckerInterface<ICrimeChecker_OnRitualComplete>().OnRitualToilComplete(psychicRitual, __instance);
			}

			return true;
		}
		
		private static void PostTrapSpawned(Building_Trap __instance, Map map, bool respawningAfterLoad)
		{
			if (respawningAfterLoad) return;
			if (!__instance.Faction.IsPlayer) return;
			THGC_DefsOf.UnlabeledTraps.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited();
		}
		
		private static void PostNotifyMapRemoved(Map map)
		{
			THGC_DefsOf.AbandonedTraps.GetCrimeChecker<CrimeChecker_TrapsAbandoned>().OnMapAbandoned(map);
		}
		
		private static void PostDoDissolutionEffectMap(ref CompDissolutionEffect_Goodwill __instance, int amount)
		{
			if (!__instance.parent.Spawned || __instance.parent.Map.IsPlayerHome) return;
			THGC_DefsOf.EnvironmentalDestruction.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited();	
		}
		
		private static void PostAddWorldDissolutionEvent(ref CompDissolutionEffect_Goodwill __instance, int amount, PlanetTile tileId)
		{
			if (PollutionUtility.IsExecutingPollutionIgnoredQuest()) return;
			THGC_DefsOf.EnvironmentalDestruction.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited();	
		}


		private static bool PreRecruited(Pawn recruiter, Pawn recruitee, ref string letterLabel, ref string letter, bool useAudiovisualEffects = true, bool sendLetter = true)
		{
			if (recruiter.Faction.IsPlayer && recruitee.IsEthicallyHumanNonColonist() && !recruitee.IsWildMan())
			{
				THGC_DefsOf.Recruitment.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(recruitee);	
			}

			return true;
		}

		
		
		private static void PostEventRecorded(HistoryEvent historyEvent, bool canApplySelfTookThoughts = true)
		{
			GameComponent_GenevaChecklistTracker.Instance.OnEventOccured(historyEvent.def);
		}

		private static void PostReduceWill(Pawn pawn, Pawn talkee)
		{
			if (pawn.Faction.IsPlayer)
			{
				THGC_DefsOf.Enslavement.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(talkee);
			}
		}

		private static void PostTryEnslavePrisoner(Pawn warden, Pawn prisoner)
		{
			if (warden.Faction.IsPlayer)
			{
				THGC_DefsOf.Enslavement.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(prisoner);
			}
		}
		
		private static void OnPrisonerEnslaved(Pawn prisoner)
		{
			THGC_DefsOf.Enslavement.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(prisoner);
		}

		private static void OnPrisonerReleased(Pawn prisoner, bool gracefullyReleased)
		{
			if (PrisonerOfWarUtility.IsPawnHungry(prisoner))
			{
				THGC_DefsOf.ReleasePrisonerHungry.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(prisoner);
			}
			if (PrisonerOfWarUtility.IsPawnImproperlyClothed(prisoner))
			{
				THGC_DefsOf.ReleasePrisonerNude.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(prisoner);
			}
			if (PrisonerOfWarUtility.IsPawnSick(prisoner))
			{
				THGC_DefsOf.ReleasePrisonerSick.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(prisoner);
			}
			if (!gracefullyReleased)
			{
				THGC_DefsOf.Deportation.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(prisoner);
			}
		}

		private static void PostSoldToSlavery(Pawn slave, Faction slaveOwner)
		{
			if (slave.IsEthicallyHumanNonColonist())
			{
				OnPrisonerEnslaved(slave);
			}
		}
		
		private static void PostPrisonerRelease(Pawn p)
		{
			if (p.IsWildMan()) OnPrisonerReleased(p, true);
			else if (p.HomeFaction is { IsPlayer: true }) OnPrisonerReleased(p, true);
			else OnPrisonerReleased(p, false);
		}

		private static bool PrePrisonerGiftedByAir(Settlement ___settlement, List<ActiveTransporterInfo> transporters, PlanetTile tile)
		{
			foreach (var thing in transporters.SelectMany(variable => variable.innerContainer))
			{
				if (thing is not Pawn prisoner) continue;
				if (!prisoner.IsEthicallyHumanNonColonist()) continue;
				OnPrisonerReleased(prisoner, prisoner.HomeFaction == ___settlement.Faction);
				if (prisoner.HomeFaction != ___settlement.Faction) OnPrisonerEnslaved(prisoner);
			}

			return true;
		}

		private static void PostPostCorpseDestroyed(Pawn pawn, bool discarded = false)
		{ 
			if (discarded) return;
			if (!pawn.IsEthicallyHumanNonColonist()) return;
			THGC_DefsOf.NonvenerationOfDead.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(pawn);
		}

		private static void PostReportedViolation(Pawn pawn, Pawn billDoer, Faction factionToInform, int goodwillImpact, HistoryEventDef overrideEventDef = null)
		{
			if (billDoer.Faction.IsPlayer && pawn.IsPrisonerOfColony)
			{
				THGC_DefsOf.PrisonerViolence.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(pawn);
			}
		}

		private static void PostPawnDamaged(ref Pawn __instance, DamageInfo dinfo, float totalDamageDealt)
		{
			//If it's a human
			if (!__instance.IsEthicallyHumanNonColonist()) return;
			//If it's the player having done
			if (dinfo.Instigator?.Faction != Faction.OfPlayer) return;
			
			//Anyone injured
			foreach (WarCrimeDef instanceInjuredPawnDef in GameComponent_GenevaChecklistTracker.Instance.InjuredAnyoneDefs)
			{
				instanceInjuredPawnDef.GetCrimeChecker<CrimeChecker_AnyoneInjured>().OnPawnInjured(__instance, dinfo);
			}

			if (__instance.IsPrisoner)
			{
				//Only prisoners injured
				foreach (WarCrimeDef instanceInjuredPawnDef in GameComponent_GenevaChecklistTracker.Instance.InjuredPrisonerDefs)
				{
					instanceInjuredPawnDef.GetCrimeChecker<CrimeChecker_PrisonerInjured>().OnPawnInjured(__instance, dinfo);
				}
				
				THGC_DefsOf.PrisonerViolence.GetCrimeChecker<CrimeChecker>().RegisterCrimeAsCommited(__instance);
			}
			else
			{
				//Only innocents injured
				foreach (WarCrimeDef instanceInjuredPawnDef in GameComponent_GenevaChecklistTracker.Instance.InjuredInnocentDefs)
				{
					instanceInjuredPawnDef.GetCrimeChecker<CrimeChecker_InnocentInjured>().OnPawnInjured(__instance, dinfo);
				}
			}
			
		}
		
		
		private static void PostPrePawnDamaged(ref Pawn __instance, ref DamageInfo dinfo, ref bool absorbed)
		{
			//If it's a human
			if (!__instance.IsEthicallyHumanNonColonist()) return;
			//If it's the player having done
			if (dinfo.Instigator?.Faction != Faction.OfPlayer) return;
			
			//Anyone injured
			foreach (WarCrimeDef instanceInjuredPawnDef in GameComponent_GenevaChecklistTracker.Instance.InjuredAnyoneDefs)
			{
				instanceInjuredPawnDef.GetCrimeChecker<CrimeChecker_AnyoneInjured>().PrePawnInjured(__instance, dinfo);
			}

			if (__instance.IsPrisoner)
			{
				//Only prisoners injured
				foreach (WarCrimeDef instanceInjuredPawnDef in GameComponent_GenevaChecklistTracker.Instance.InjuredPrisonerDefs)
				{
					instanceInjuredPawnDef.GetCrimeChecker<CrimeChecker_PrisonerInjured>().PrePawnInjured(__instance, dinfo);
				}
			}
			else
			{
				//Only innocents injured
				foreach (WarCrimeDef instanceInjuredPawnDef in GameComponent_GenevaChecklistTracker.Instance.InjuredInnocentDefs)
				{
					instanceInjuredPawnDef.GetCrimeChecker<CrimeChecker_InnocentInjured>().PrePawnInjured(__instance, dinfo);
				}
			}
			
		}
	}
}