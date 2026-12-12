# Prison Cell Cargo Food Supply

## Purpose / Big Picture

Prisoners held inside a shuttle Prison Cell can currently consume food only from the ordinary loaded transporter. Food stored in the shuttle's active refrigerated cargo is invisible to the prisoner feeding path. This task adds a policy-controlled, transaction-safe cargo food supply path that can use ordinary cargo and active refrigerated cargo, defaults to a nutrient-paste quality cap, and exposes its configuration without turning the Prison Cell Feed page into a settings page.

The complete per-shuttle policy belongs under the shuttle Settings page. The Cargo page shows a read-only Logistics Core to Prison Cell connection and its current availability. The Prison Cell Feed page remains focused on feeding status and actions.

## Scope

- Add per-shuttle persisted Prison Cell supply policy:
  - allow or disallow cargo supplying prisoners;
  - allow or disallow refrigerated cargo as a source;
  - choose the maximum food-quality tier prisoners may receive.
- Extend `PrisonCellProfile` with module-declared cargo supply capabilities/defaults, following the profile/contributor pattern already used by Habitat without reusing `HabitatProfile`.
- Default new and migrated shuttles to cargo supply enabled, refrigerated supply enabled, and `MealAwful` as the maximum, so the default supplies nutrient paste only.
- Keep `MealAwful` as a fixed lower bound and select the lowest acceptable food no higher than the configured maximum; raw food and drugs remain excluded.
- Let all existing prisoner feeding entry points use both ordinary cargo and active refrigerated cargo through one narrow cargo-owned withdrawal transaction.
- Require the enabled Logistics Core item-consumption capability for automatic/manual cargo feeding and display that dependency on the Cargo page.
- Add a dedicated Prisoner Supply Policy dialog launched from the Settings page.
- Add a read-only Logistics Core to Prison Cell connection on the Cargo page.
- Add English and Simplified Chinese localization for new UI and status text.

## Non-Goals

- Do not place policy controls on the Prison Cell Feed page.
- Do not add map stockpile, pawn inventory, caravan, or external container food sources.
- Do not change vanilla warden AI, prisoner hunger generation, starvation damage, or RimWorld ingestion jobs.
- Do not change launch, arrival, skyfaller, holder export/restore, quarantine, rollback, or emergency recovery behavior.
- Do not rewrite the refrigerated cargo registry, cargo backend, core transporter holder, or generic cargo transaction system.
- Do not make UI code mutate `AssemblyState`, `RuntimeState`, `ThingOwner`, transporter contents, or refrigerated records directly.
- Do not persist derived `ShuttleProfile` data or put live feeding/cargo truth in the profile.
- Do not move business orchestration into bridges or grow `ShuttleController` into a feature implementation class.
- Do not refactor Habitat feeding in this milestone; only reuse its architectural layering as a pattern.
- Do not create global mod settings for a policy that is specific to an individual shuttle.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/PRISON_CELL_EXECPLAN.md` as historical domain context only; this plan controls the new refrigerated supply integration.

## Architecture Constraints

- The per-shuttle policy is persisted static configuration in `AssemblyState`.
- `PrisonCellProfile` remains rebuildable and non-persisted; it describes installed module capability/default policy, not current cargo or hunger.
- Existing feeding cooldowns and durable live feeding records remain in `RuntimeState`.
- Cargo/holder inspection and exact-source withdrawal/rollback stay inside a narrow Cargo-layer service.
- Prisoner code may request and commit a food withdrawal but must not directly mutate refrigerated registry records or transporter holders.
- UI reads through read models and writes only by commands routed through the controller command executor.
- The Cargo connection is presentation of an existing capability dependency; it does not own or mutate the policy.
- `ShuttleController` may compose the narrow service and route commands, but it must not absorb source selection, nutrition, rollback, or UI policy logic.
- Refrigerated food is eligible only while its registered cooling state is active.
- A withdrawal is committed only after nutrition is applied. A failure returns the exact stack to its original source, with transporter notifications where required, and must not duplicate or lose items.

## Touched Files

Actual touched files:

- `Source/AssemblyState/ShuttleAssemblyState.cs`: persist, initialize, and version the new per-shuttle policy.
- `Source/AssemblyState/ShuttlePrisonCellSupplyConfigState.cs`: own and sanitize the three static policy values.
- `Source/Defs/ShuttlePrisonCellModuleDef.cs`: declare food-supply capabilities and the module maximum tier.
- `Source/Profile/Sections/PrisonCellProfile.cs`: expose supported and effective supply capability.
- `Source/Profile/Contributors/PrisonCellProfileContributor.cs`: contribute module policy.
- `Source/Profile/Extensions/IShuttleProfileContributionSink.cs`: extend the narrow Prison Cell contribution facet.
- `Source/Profile/ShuttleProfileAccumulator.cs`: hold build-only Prison Cell supply contributions.
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`: sanitize/aggregate supply contributions.
- `Source/Profile/ShuttleProfileBuildContext.cs`: carry the Assembly policy through the profile build only.
- `Source/Profile/ShuttleProfileBuilder.cs`: provide the Assembly policy to the build context.
- `Source/Profile/ShuttleProfileFinalizer.cs`: derive the effective per-shuttle policy.
- `Source/Cargo/Food/ShuttleCargoFoodCandidateSelector.cs`: scan and rank ordinary/active refrigerated food without mutation.
- `Source/Cargo/Food/ShuttleCargoFoodWithdrawalSource.cs`: apply power/logistics gates and begin exact-source withdrawal.
- `Source/Cargo/Food/ShuttleCargoFoodWithdrawal.cs`: commit consumption or rollback/recover the exact withdrawn stack.
- `Source/Prisoners/ShuttlePrisonerCargoFoodSource.cs`: apply prisoner nutrition over the Cargo transaction.
- `Source/Prisoners/ShuttlePrisonerFoodSourceResolver.cs`: resolve the controller-composed source for validators/jobs.
- `Source/Prisoners/PrisonCellFeedingValidator.cs`: use the composed source and return policy/logistics failure reasons.
- `Source/Prisoners/ShuttlePrisonerFeedingService.cs`: consume through the composed source.
- `Source/Prisoners/ShuttlePrisonerAutoFeedingService.cs`: invalidate stale `NoFood` cooldown when food becomes available.
- `Source/Core/ShuttleController.Cargo.cs`: compose the focused Cargo/Prisoner services and cache invalidation callback.
- `Source/Commands/PrisonCell/SetShuttlePrisonCellSupplyPolicyCommand.cs`: carry policy intent from UI.
- `Source/Commands/PrisonCell/ShuttlePrisonCellCommandHandler.cs`: validate and apply the policy to AssemblyState.
- `Source/Presentation/ShuttlePrisonCellReadModel.cs`: expose configured/effective policy read-only.
- `Source/Core/ShuttlePrisonCellReadModelBuilder.cs`: project policy into the read model.
- `Source/Core/ShuttleController.ReadModels.cs`: provide policy state to the read-model builder.
- `Source/UI/ShuttleControl/Pages/PrisonCell/V3PrisonCellStatusModelBuilder.cs`: preserve policy fields in the V3 copy.
- `Source/UI/Common/ShuttleFoodPreferabilityText.cs`: format supported food tiers.
- `Source/UI/Common/Actions/Settings/IShuttleSettingsUIActions.cs`: add the settings dialog action.
- `Source/UI/Common/Actions/Settings/ShuttleSettingsChangeKind.cs`: identify Prison Supply invalidation.
- `Source/UI/ShuttleControl/Actions/Settings/ShuttleSettingsUIActions.cs`: route the settings action.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttlePrisonSupplySettingsV3.cs`: edit policy through the command executor.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/ShuttleSettingsDialogLauncher.cs`: launch the policy dialog.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsNavigationPanel.cs`: add the Settings-page entry.
- `Source/UI/ShuttleControl/Shell/Composition/ShuttleControlActionComposition.cs`: compose the dialog action with the command executor.
- `Source/UI/ShuttleControl/Shell/Composition/ShuttleControlV3DialogLauncherInterfaces.cs`: extend the narrow launcher port.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoModuleLookup.cs`: expose powered item-consumption state.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsModuleStateBuilder.cs`: build Prison Cell connection state.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsEndpointBuilder.cs`: add the read-only Logistics Core to Prison Cell endpoint.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsConnectionBuilder.cs`: format policy/power/capability status labels.
- `Source/CMC_Shuttle_Extension.csproj`: include all new C# files explicitly.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English policy, failure, and connection text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Simplified Chinese policy, failure, and connection text.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `plans/PRISON_CELL_CARGO_FOOD_SUPPLY_EXECPLAN.md`: living implementation and verification record.

## Migration / Save-Load Risk

This task adds one new Scribe object label under `ShuttleAssemblyState` for the Prison Cell supply policy and may increment the assembly-state save version. Existing saves will load a missing/null policy and initialize the compatibility default: cargo supply enabled, refrigerated supply enabled, maximum `MealAwful`. Development saves using the former `minimumFoodPreferability` label are read as the new maximum value; new saves write only `maximumFoodPreferability`.

No Def names, existing XML keys, runtime bucket identifiers, holder record formats, world object payload formats, or skyfaller payload formats will be changed. Existing ordinary and refrigerated holder records are not migrated or rewritten. Save/load testing must verify both the new policy values and unchanged cargo stack ownership.

## Implementation Plan / Milestones

### Milestone 1: Static policy and profile

- Target: Assembly state, Prison Cell Def/profile/contributor/finalizer, compile includes.
- Action: add safe defaults, persistence, module capability/default aggregation, and effective-policy helpers without placing runtime truth in the profile.
- Prohibited: no cargo or UI mutation; no persisted profile.
- Verification: compile the affected project and inspect Scribe defaults for old-save compatibility.

### Milestone 2: Cargo-owned withdrawal transaction

- Target: narrow Cargo food query/withdrawal classes and Prisoner food source integration.
- Action: query ordinary and active refrigerated sources, rank lowest acceptable tier first, withdraw the exact ingestion count, notify ordinary transporters, commit only after nutrition, and rollback to the exact source on failure.
- Prohibited: no launch/holder export changes; no direct refrigerated mutation from Prisoner code; no broad generic broker rewrite.
- Verification: build plus the manual withdrawal/partial-stack/rollback matrix below.

### Milestone 3: Command and read-model boundary

- Target: policy command, Prison Cell command handler, read models/builders.
- Action: expose current/effective policy read-only and mutate it only through a command that marks the correct profile/read-model dirty state.
- Prohibited: no direct state writes from UI.
- Verification: compile and inspect all UI call sites for command-only writes.

### Milestone 4: Settings dialog and Cargo connection

- Target: V3 Settings UI, dialog composition, Cargo endpoint/read-only connection, localization.
- Action: add a Settings entry for the full policy and a Cargo-page connection showing Logistics Core to Prison Cell status. Keep Feed free of settings controls.
- Prohibited: Cargo page must not become policy owner; Feed page layout remains unchanged.
- Verification: build, content validation, and manual UI inspection at supported resolutions.

### Milestone 5: Final verification and handoff

- Target: all touched files and this ExecPlan.
- Action: run validation, review architecture boundaries and diff hygiene, record actual files/results/risks.
- Verification: all commands below and the applicable manual matrix.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

- Ordinary cargo only: a hungry prisoner can be fed and exactly the required count leaves the transporter.
- Active refrigerated cargo only: a hungry prisoner can be fed and exactly the required count leaves the registered refrigerated holder.
- Inactive refrigerated cargo only: food is not offered or consumed.
- Both sources, equal tier: ordinary cargo wins the tie so the legacy/perishable source is consumed first.
- Multiple acceptable tiers within the cap: the lowest acceptable available tier is chosen.
- Above the configured maximum, below `MealAwful`, raw food, drugs, or food rejected by `WillEat`: not selected.
- Partial stack: only the ingestion count is removed; the source stack remains valid and registered.
- Injected nutrition/commit failure: the removed stack returns to the exact original holder and transporter notifications/caches remain consistent.
- Recovery fallback, if exact-source return cannot be completed: item remains recoverable and is neither duplicated nor silently destroyed.
- Policy disabled: manual and automatic cargo feeding are unavailable; Cargo page shows the disabled connection.
- Refrigerated source disabled: ordinary food remains available and refrigerated food is ignored.
- Logistics Core missing/disabled/unpowered or lacking item consumption: feeding is unavailable and Cargo page explains the disconnected state.
- Add food after a `NoFood` automatic-feeding failure: the next periodic scan detects availability without waiting for a stale long failure cooldown.
- Save/load: enabled flags and maximum tier round-trip, legacy `minimumFoodPreferability` test saves migrate to the same enum value, old saves receive defaults, ordinary/refrigerated stacks remain unchanged.
- UI: Settings dialog applies through a command; Cargo page is read-only; Feed page contains no new setting controls.
- Launch/arrival regression smoke test: ordinary and refrigerated cargo still launch/arrive using existing paths; this task introduces no payload or holder-transfer changes.
- No duplication/loss: stack totals before and after success, rollback, save/load, and the launch smoke test reconcile exactly except for food intentionally consumed.

## Progress

- [x] 2026-07-10: Confirmed the existing prisoner source scans only ordinary transporter cargo and the Habitat path already demonstrates ordinary plus active refrigerated read layering.
- [x] 2026-07-10: Agreed UI ownership: full policy in Settings, read-only Logistics Core to Prison Cell connection in Cargo, no policy controls in Feed.
- [x] 2026-07-10: Milestone 1 completed; static policy, save defaults, Def contribution, and derived profile compile cleanly.
- [x] 2026-07-10: Milestone 2 completed; ordinary/active-refrigerated selection and exact-source commit/rollback are Cargo-owned.
- [x] 2026-07-10: Milestone 3 completed; policy changes are command-only and read models expose configured/effective values.
- [x] 2026-07-10: Milestone 4 completed; Settings owns policy editing, Cargo shows the Logistics Core connection, Feed is unchanged.
- [x] 2026-07-10: Milestone 5 automated verification and architecture review completed; in-game manual matrix remains for the user/test build.
- [x] 2026-07-11: Corrected the setting to a maximum food-quality cap across Assembly config, Def/profile contribution, actual Cargo selection, read models, Settings/Cargo UI, and legacy development-save migration. Release build and content validation passed.
- [x] 2026-07-11: Simplified Chinese copy aligned with the mod glossary: supply “策略” became “设置”, Prison Cell became “囚犯牢房”, refrigerated supply now states its destination, and the `MealAwful` button is shown as “营养膏”; content validation passed.

## Surprises & Discoveries

- The original Prison Cell feeding milestone explicitly limited its source to loaded transporter cargo. The refrigerated-cargo omission is a later integration gap rather than a damaged holder path.
- Automatic feeding records a long `NoFood` failure cooldown, so simply adding a refrigerated source would still delay recovery after food is newly loaded unless availability invalidates that stale failure.
- The first post-split Release build hit a transient access-denied lock in `Source/Integrations/obj/Release`; an immediate rerun passed with 0 warnings and 0 errors, so no source or project change was needed.
- Successful prisoner feeding occurs inside the feed job after the original command returns. Cargo inventory caches therefore require an explicit callback from the Cargo transaction rather than relying on command-completion invalidation.

## Decision Log

- 2026-07-10: Store policy per shuttle in `AssemblyState`, not in global mod settings, because two shuttles may have different prisoner supply policies.
- 2026-07-10: Use `FoodPreferability` thresholds for mod compatibility instead of hardcoded meal Def names.
- 2026-07-10: Initially implemented the setting as a minimum threshold.
- 2026-07-11: Corrected the product meaning to a quality maximum. `MealAwful` remains the fixed lower bound and default maximum, so the default permits nutrient paste only; selecting a higher maximum progressively permits Simple, Fine, and Lavish food.
- 2026-07-10: Keep source mutation/rollback in a narrow Cargo service; Prisoner services own prisoner eligibility/nutrition and the controller only composes them.
- 2026-07-10: Show the Logistics Core dependency in Cargo but keep all policy mutation in Settings.
- 2026-07-10: Do not refactor Habitat feeding during this milestone; architectural imitation does not require sharing a broad superclass.
- 2026-07-10: Require the Logistics Core `SupportsItemConsumption` capability, not item transfer, because prisoner feeding consumes cargo rather than moving it to another persistent destination.
- 2026-07-10: Prefer ordinary cargo when two candidates have the same food tier; this preserves the legacy source and avoids leaving perishable food outside refrigeration unnecessarily.
- 2026-07-10: Split candidate selection, withdrawal gating, transaction rollback, and prisoner nutrition into focused classes instead of adding a shared Habitat/Prisoner superclass.
- 2026-07-10: Invalidate cargo inventory caches at withdrawal and at commit/rollback because the feed job completes after the UI command lifecycle.
- 2026-07-10: The later Cargo transaction milestone migrated Prison Cell and Habitat onto the
  same exact-withdrawal lifecycle while keeping their selectors/policies separate; no shared
  superclass or Prisoner-facing holder API was introduced.
- 2026-07-11: Keep `FoodPreferability` enum identities unchanged, but migrate the development save label from `minimumFoodPreferability` to `maximumFoodPreferability` because the setting controls a quality cap.
- 2026-07-11: Use the established “囚犯牢房” translation rather than the newly introduced “囚犯仓”; retain “冷藏货舱” for refrigerated cargo and keep the four fixed-width tier buttons unchanged.

## Outcome / Handoff

- Current state: implementation is complete in the working tree. Settings owns the per-shuttle maximum food-quality policy, all existing prisoner feeding paths can use eligible ordinary and active refrigerated cargo, Cargo displays the Logistics Core to Prison Cell connection, and source mutation delegates to the shared Cargo transaction lifecycle.
- Not changed: Prison Cell Feed layout, Habitat feeding, launch/arrival payloads, holder export/restore, world objects, runtime bucket schemas, and global mod settings.
- Verification: final Release build passed with 0 warnings/0 errors; after the 2026-07-11 copy edit, content validation again passed 167 XML files and 2,996 keys per supported language with 0 failures; `git diff --check` passed with only repository line-ending conversion notices.
- Manual verification: not run because this environment does not host an interactive RimWorld game session. The matrix above remains required before release, especially refrigerated withdrawal, rollback/recovery, save/load, and Cargo/Settings visual inspection.
- Remaining risk: RimWorld integration behavior and visual layout require the manual matrix; automated validation cannot inject a failed `ThingOwner` return or confirm on-map UI rendering.
- Next step: run the manual matrix in a test save before committing or packaging this change.
