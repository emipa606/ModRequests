# Hull Profile Static ExecPlan

## Goal

Add a static whole-shuttle HullProfile derived from profile tuning and installed hull plating modules.
Add durable whole-shuttle runtime hull integrity state synchronized from the static HullProfile max HP.

## Scope

- Def/Profile/Contributor/Finalizer for static profile.
- RuntimeState hull bucket and profile-to-runtime max HP reconciliation.
- No damage handling.
- No UI changes.
- No launch validation changes.
- No XML content changes in this phase.

## Progress

- [x] Inspect existing module type, profile sink, accumulator, contributor, finalizer, and tuning patterns.
- [x] Add armor module type and hull plating module def.
- [x] Add HullProfile section and accumulator/sink support.
- [x] Add HullProfileContributor and finalizer integration.
- [x] Build validation.
- [x] Fix first armor module damage multiplier aggregation so weakness multipliers above 1 are preserved.
- [x] Add ShuttleHullRuntimeState.
- [x] Add ShuttleHullIntegrityService.
- [x] Persist hull state under ShuttleRuntimeState save version 3.
- [x] Reconcile runtime hull max HP during profile sync after power sync and before module runtime reconcile.
- [x] Add ShuttleHullDamageResult for whole-shuttle hull damage outcomes.
- [x] Add IShuttleHullIntegrityPort and route CompModularShuttleCore to ShuttleController.
- [x] Apply incoming damage after Surface Shield and before vanilla Building HP.
- [x] Preserve partial damage pass-through by writing remaining damage back to DamageInfo.
- [x] Add DevMode Fill shuttle hull gizmo.
- [x] Confirm launch validation does not block on low Hull integrity.
- [x] Add ShuttleControlReadModel Hull projection.
- [x] Show whole-shuttle Hull integrity on the Defense V2 page.
- [x] Add English and Chinese Keyed Hull UI text.
- [x] Audit Hull profile/runtime/damage/UI/launch closure.
- [x] Add missing Armor module type display translation key.
- [x] H6A: Persist selected HullPlating stuff defName through module instance config and construction order plumbing.
- [x] H6B: Add Metallic stuff validation/fallback utility for HullPlating armor materials.
- [x] H6B: Add materialized HullPlating construction cost support through selected stuff.
- [x] H6B: Add Hull armor material resolver and route HullProfileContributor through it.
- [x] H6C: Add Shuttle Control V2 HullPlating material selection menu for install and replacement orders.
- [x] H6C: Add English/Chinese material selection keyed text.
- [x] H7A: Add Hull repair service for missing HP, repair batch HP, primary material resolution, repair cost, and incremental runtime repair.
- [x] H7A: Add DevMode incremental Hull repair gizmo.
- [x] H7B: Add manual right-click pawn Job for shuttle Hull repair.
- [x] H7B: Route repair Job through ShuttleController repair service instead of direct runtime mutation.
- [x] H7B: Change pawn Hull repair to repair the full missing Hull HP in one Job.
- [x] H7B: Scale repair Job work ticks by missing HP batches.
- [x] H7C: Build full Hull repair plans with cost lists and cost summaries.
- [x] H7C: Check reachable map materials before enabling manual Hull repair.
- [x] H7C: Consume reachable map materials before applying pawn Hull repair.
- [x] H7C correction: Replace remote material consumption with a visible material staging/haul step.
- [x] H7C correction: Consume only repair materials staged near the shuttle.
- [x] H7D: Show Hull repair cost/work estimates in the right-click repair option.
- [x] H7D: Show Hull repair cost/work estimates in the Defense page and header armor tooltips.
- [x] H7D: Move Hull repair material staging radius into profile tuning.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
- PASS: Re-run build after Hull damage flow wiring.
- PASS: Re-run content validation after Hull damage flow wiring.
- PASS: Re-run build after DevMode Fill shuttle hull gizmo.
- PASS: Re-run content validation after DevMode Fill shuttle hull gizmo.
- PASS: Build after Defense page Hull integrity display.
- PASS: Content validation after Defense page Hull integrity display.
- PASS: Build after Hull closure audit.
- PASS: Content validation after Hull closure audit.
- PASS: Build after H6A selected stuff data plumbing.
- PASS: Content validation after H6A selected stuff data plumbing.
- PASS: Build after H6B materialized Hull armor resolver/cost support.
- PASS: Content validation after H6B materialized Hull armor resolver/cost support.
- PASS: Build after H6C HullPlating material selection UI.
- PASS: Content validation after H6C HullPlating material selection UI.
- PASS: Build after H7A Hull repair service and DevMode incremental repair gizmo.
- PASS: Content validation after H7A Hull repair service and DevMode incremental repair gizmo.
- PASS: Build after H7B manual Hull repair Job.
- PASS: Content validation after H7B manual Hull repair Job.
- PASS: Build after H7B full-missing-HP repair Job timing update.
- PASS: Content validation after H7B full-missing-HP repair Job timing update.
- PASS: Build after H7C map material consumption for pawn Hull repair.
- PASS: Content validation after H7C map material consumption for pawn Hull repair.
- PASS: Build after H7C staged material haul correction.
- PASS: Content validation after H7C staged material haul correction.
- PASS: Build after H7D repair plan display and staging-radius tuning.
- PASS: Content validation after H7D repair plan display and staging-radius tuning.

## Decision Log

- Hull is a single whole-shuttle profile section, not per-region armor.
- Damage multipliers use the best installed value, defined as the smallest positive multiplier.
- Flat damage reduction uses the maximum installed value.
- Base hull HP exists even without armor modules via profile tuning.
- The first installed armor module seeds the five damage multipliers directly after sanitization; later armor modules compare with min-positive selection.
- Hull runtime stores one whole-shuttle current HP value. It does not inspect damage types or profile armor multipliers yet.
- Old saves missing `hull` are repaired by `ShuttleRuntimeState.EnsureInitialized()` and reconciled from the next profile sync.
- Hull damage is resolved after Surface Shield. If Surface Shield fully absorbs an incoming hit, Hull is not called.
- Hull uses whole-shuttle armor math only: EMP uses EMP multiplier, explosive damage uses explosion multiplier, Sharp/Blunt/Heat use their armor category multipliers, and unknown damage uses 1x.
- RimWorld 1.6 exposes `DamageArmorCategoryDefOf.Sharp`, but Blunt/Heat are matched by armor category defName for compile compatibility.
- Low Hull integrity is intentionally not a launch blocker. Damaged shuttles may still emergency-launch; Hull is a protection/damage/repair target, not a launch hard gate.
- Defense V2 reads Hull only through `ShuttleControlReadModel.Hull`; the page does not inspect runtime state directly.
- Armor module type display uses `CT_Shuttle_Type_Module_Armor`; missing English/Chinese Keyed entries were added during closure audit.
- HullPlating is materialized by a selected `ThingDef` stuff name saved on the installed `ShuttleModule` instance config under `hullStuffDefName`.
- Valid HullPlating stuff is any `ThingDef` with `IsStuff`, non-null `stuffProps`, and `StuffCategoryDefOf.Metallic`; concrete metal defNames are not hardcoded.
- Steel is only a fallback when no selected stuff is supplied or an invalid selected stuff is encountered.
- H6B applies material effects to Hull profile HP and damage multipliers, but leaves material mass factor as a TODO for a later MassProfile pass.
- H6C keeps normal module install/replace on the existing direct command path; only HullPlating opens a second material selection menu.
- H6C material options are sourced from `ShuttleHullArmorStuffUtility.GetAvailableHullArmorStuffs()` so UI does not duplicate stuff filtering rules.
- H7A repair cost estimates use the most common installed HullPlating material as primary repair stuff, with Steel as the fallback through the existing hull armor stuff resolver.
- H7A DevMode repair applies incremental runtime Hull HP only and intentionally does not consume materials; material costs are prepared for a later pawn/job repair phase.
- H7B exposes Hull repair as a manual right-click Job only; no automatic WorkGiver is added.
- H7B does not consume repair materials yet. `ShuttleHullRepairService.BuildRepairCost` is ready for H7C map material consumption.
- H7B pawn repair now plans one full repair from current missing Hull HP. Work duration is `ceil(missingHP / 50) * 600` ticks, while completion still recalculates the remaining missing HP before applying repair.
- H7C material consumption must use the full planned repair HP instead of a fixed 50 HP batch.
- H7C prechecks spawned, unforbidden, pawn-reachable map item stacks before enabling the manual repair option. Shuttle cargo is intentionally not used for Hull repair materials in this phase.
- H7C repair jobs haul required materials to the shuttle interaction cell/nearby cells before repair work begins. If the job is interrupted, staged materials remain on the map and can be reused.
- H7C completion consumes only required materials staged within a small radius near the shuttle. It no longer deletes materials from arbitrary map locations at repair completion.
- If staged materials disappear before completion, repair fails with a staged-material message and Hull HP is not repaired.
- H7C cost balance remains `ceil(repairHP / 50) * (20 primary stuff + 1 ComponentIndustrial)`.
- H7D exposes the same full-repair plan in the right-click option and Hull tooltips: cost summary plus scaled work ticks.
- Hull repair staging radius is profile tuning data (`hullRepairMaterialStagingRadius`), defaulting to 3 cells and clamped to a practical range before it reaches repair staging checks.
- H7D intentionally does not add map labels, markers, visual overlays, or staged-material ownership tags.

## Outcome

Implemented static whole-shuttle HullProfile support, durable whole-shuttle hull runtime max-HP synchronization, whole-shuttle Hull HP damage absorption between Surface Shield and vanilla Building HP, first-pass materialized HullPlating profile/cost support, Shuttle Control V2 install-time HullPlating material selection, H7A repair service/DevMode incremental repair, H7B/H7C manual pawn repair Job that repairs all currently missing Hull HP in one scaled-duration job after hauling and consuming staged materials near the shuttle, and H7D repair-plan UX/tuning polish, without launch validation blocks, automatic repair WorkGivers, cargo material consumption, remote material deletion, staged-material visual markers, or regional armor changes.
