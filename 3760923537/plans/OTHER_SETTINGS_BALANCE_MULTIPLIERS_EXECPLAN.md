# Other Settings Balance Multipliers ExecPlan

## Purpose / Big Picture

Replace the absolute payload-lift Wd/kg option with a player-facing payload-capacity
multiplier, and reduce shuttle construction labor to one tenth of the current baseline
while adding a separate construction-work multiplier. Capacity is implemented through
inverse scaling of payload-related launch energy: a higher capacity multiplier lowers
per-mass lift and mass-distance costs, and the profile rebuild uses those same effective
costs when deriving the launch mass envelope. The final payload-lift charge remains
quantized to the same readable energy precision used by the UI. All new segment/module
construction and both starter-preset host modes must share one work tuning policy.

## Scope

- Migrate the global absolute payload-lift setting and the version-6 energy multiplier
  to a player-facing payload-capacity multiplier.
- Inversely scale payload lift and mass-distance energy from the authored profile
  baselines so a higher multiplier means more useful payload for the same stored energy.
- Rebuild the derived launch/cargo mass envelope after the setting changes and resync
  the vanilla transporter capacity for every loaded shuttle.
- Update main-page, cargo-page, load-dialog, SDK snapshot, and settings-summary reads
  through the rebuilt profile/effective quote rather than adding UI-only arithmetic.
- Quantize the final payload-lift charge to a readable Wd/kWd/MWd step; the effective
  multiplier may therefore be close to, but not exactly, the requested multiplier.
- Apply a fixed 0.1 baseline scale and a configurable multiplier to new segment/module
  construction and removal work.
- Apply the same work policy to From Scratch host construction and the complete basic
  starter preset, reducing its current 96000 base work to 9600 at 1x.
- Add compact multiplier controls to Other Settings without creating a broad settings UI class.
- Preserve existing active/queued assembly order work totals.
- Reject a construction-work multiplier change while a shuttle host blueprint/frame exists.

## Non-Goals

- No cargo item-holder, loading transaction, unloading transaction, rollback, or
  refrigerated-record ownership changes. Only the derived launch/cargo mass envelope
  and the existing transporter capacity override change.
- No changes to the authored energy baselines, structure-mass energy, flat distance
  energy, reserve energy, or battery capacity. Only payload-mass energy uses the
  inverse capacity multiplier.
- No rescaling of already-created assembly construction/removal orders.
- No changes to ConstructionSpeed, Global Work Speed, XP, or pawn work formulas.
- No assembly topology, holder transfer, launch transaction, rollback, or arrival changes.
- No broad combat/performance settings refactor.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/ASSEMBLY_CONSTRUCTION_QUEUE_ENROUTE_EXECPLAN.md`
- `plans/STARTER_PRESET_ONBOARDING_EXECPLAN.md`

## Architecture Constraints

- The multipliers are global player settings, not AssemblyState, ShuttleProfile, or RuntimeState truth.
- ShuttleProfile continues to expose the authored payload-lift baseline; the flight calculator
  applies settings without persisting derived costs.
- Assembly orders snapshot effective work when created; settings never rewrite runtime orders.
- Starter-preset work adaptation remains a focused vanilla stat-read patch for the shuttle host.
- UI edits a working copy and commits through the existing settings boundary.
- No cargo backend or holder mutation is introduced.

## Touched Files

- `Source/Settings/ShuttleOtherSettings.cs`: capacity multiplier fields, limits, defaults, and legacy energy reads.
- `Source/Settings/CeleTechShuttleModSettings.cs`: settings schema v7 and inverse migration from older energy settings.
- `Source/Flight/ShuttlePayloadCapacityPolicy.cs`: capacity multiplier and inverse payload-energy policy.
- `Source/Flight/ShuttlePayloadLiftEnergyPolicy.cs`: display-aligned final lift-charge quantization.
- `Source/Flight/DefaultShuttleFlightEnergyCalculator.cs`: use the payload policy.
- `Source/Profile/ShuttleProfileFinalizer.cs`: derive the launch mass envelope from the
  same effective per-mass energy costs used by launch quotes.
- `Source/Core/ProfileDirtyReason.cs`: distinguish payload-capacity setting invalidation.
- `Source/Core/ShuttleProfileSettingsInvalidationService.cs`: invalidate every loaded
  shuttle profile after the global capacity setting changes.
- `Source/Core/ShuttleControllerUIPort.cs`, `Source/Presentation/IShuttleProfileInvalidationPort.cs`,
  and `Source/UI/ShuttleControl/Shell/ShuttleControlHost.cs`: route global profile
  invalidation through the existing UI port boundary.
- `Source/UI/Common/ShuttleUIMetricFormatter.cs`: display the adaptive sub-10-Wd precision actually charged.
- `Source/Runtime/Modules/External/ExternalSDKLaunchQuoteBuilder.cs`: report nominal effective per-kg cost consistently.
- `Source/Runtime/AssemblyConstruction/ShuttleConstructionWorkTuning.cs`: one-tenth baseline and player multiplier.
- `Source/Runtime/AssemblyConstruction/ShuttleConstructionCostUtility.cs`: effective/base work accessors.
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`: apply the same policy to newly started removals.
- `Source/Onboarding/ShuttleStarterPresetBuildPolicy.cs`: aggregate raw package work, then tune once.
- `Source/Onboarding/ShuttleHostConstructionProjectGuard.cs`: shared host blueprint/frame transition guard.
- `Source/Onboarding/ShuttleStarterPresetGameComponent.cs`: use the generalized guard name.
- `Source/Patches/BuildableDef_ShuttleStarterPresetPatches.cs`: tune host work in both preset modes.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/ShuttleOtherSettingsControlDrawer.cs`: compact multiplier control.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttleOtherSettingsV3.cs`: working-copy fields and guarded apply.
- `Source/Presentation/ShuttleSettingsReadModelBuilder.cs`: multiplier summary.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English labels and help.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Chinese labels and help.
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`: construction-work policy invariant.
- `plans/STARTER_PRESET_ONBOARDING_EXECPLAN.md`: update effective host/preset work values.
- `Source/CMC_Shuttle_Extension.csproj`: explicit includes for focused policy classes.

## Migration / Save-Load Risk

Global mod settings schema advances from 6 to 7. Version-6 settings convert the old
energy multiplier to capacity with `1 / oldMultiplier`; old `0x` energy cost migrates
to the maximum supported capacity multiplier. Version-5 and older settings first derive
their legacy energy multiplier from `PayloadLiftEnergyPerKgWd / 0.05` and then perform
the same inverse conversion. Construction work multiplier defaults to 1x. New settings
write only the `PayloadCapacityMultiplier` label. No game-save Scribe label, Def
identity, holder record, runtime state bucket, world object, or skyfaller payload changes.

Existing assembly construction and removal records retain their persisted work totals.
Vanilla shuttle frames dynamically read WorkToBuild; settings application blocks multiplier
changes while a host blueprint/frame is present so a project cannot change mid-build.

## Implementation Plan / Milestones

### Milestone 1 — Settings and Payload Policy

- Action: add schema migration, target multiplier settings, calculation policy, and SDK consistency.
- Prohibited: changing cargo mass/capacity or distance energy formulas. This original
  restriction was superseded only by the user-requested Milestone 4 capacity semantics.
- Verification: focused search shows no live absolute-setting reads; calculator tests by arithmetic examples.

### Milestone 2 — Unified Work Tuning

- Action: add the 0.1 baseline scale and configurable multiplier, preserve raw access for preset aggregation,
  and apply once to host/preset WorkToBuild.
- Prohibited: rewriting active/queued order totals or pawn speed formulas.
- Verification: default effective values equal old values / 10; complete preset equals 9600 at 1x.

### Milestone 3 — Compact UI and Guarded Apply

- Action: replace the Wd/kg card with payload multiplier, add work multiplier, update summary/localization,
  and reject work-setting changes while a host blueprint/frame exists.
- Prohibited: direct runtime/assembly mutation.
- Verification: build, XML/content validation, diff hygiene, and static working-copy review.

### Milestone 4 — Capacity Semantics And Display Reconciliation

- Action: rename the user-facing setting to payload capacity, inversely scale both
  payload-related energy terms, rebuild the profile-derived capacity, invalidate all
  loaded shuttle profiles, and migrate version-6 energy settings.
- Prohibited: moving cargo, changing holder ownership, rewriting loaded stacks, or
  duplicating capacity arithmetic in UI panels.
- Verification: capacity and launch quote use identical effective costs; main/cargo/load
  reads update after Apply; build/content/diff checks pass.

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

- Set payload capacity to 0.1x, 0.5x, 1x, 2x, and 10x; compare main header, cargo page,
  load dialog, transporter capacity, launch quote, and charged energy.
- Verify higher capacity never increases payload-related energy and lower capacity never
  decreases it; 1x remains byte-for-byte equivalent to the authored baseline formula.
- Lower capacity below already-loaded mass: cargo remains intact, further loading and
  launch are blocked normally, and no item is deleted or moved.
- Create new segment/module orders at 0.5x, 1x, 2x, and 10x; verify stored totals are stable afterward.
- Change work multiplier with existing active/queued assembly orders; old orders retain their totals and new orders use the new value.
- Attempt work multiplier change with a host blueprint and with a host frame; application is rejected before other settings commit.
- From Scratch host uses 3600 work at 1x.
- Complete Basic host uses 9600 work at 1x and still installs the authored package once.
- Save/reload global settings and verify migrated/default multipliers.

No holder/cargo transfer matrix is required; only cargo mass is read for energy quoting and no cargo contents move.

## Progress

- [x] Audited current absolute payload setting, profile baseline, flight formula, work Defs, order snapshots, and starter aggregation.
- [x] Implement settings migration and payload multiplier policy.
- [x] Implement unified one-tenth work policy and preset integration.
- [x] Implement compact settings UI and localization.
- [x] Run verification and finish handoff.
- [x] Polish multiplier labels, tooltips, validation messages, and summary copy
  in English and Simplified Chinese without changing the setting semantics.
- [x] Rework the setting as payload-capacity semantics and reconcile every displayed
  and enforced capacity through the rebuilt profile.

## Surprises & Discoveries

- The profile already carries an authored payload-lift Wd/kg value, but the current calculator ignores it and replaces it with the global absolute setting.
- Assembly orders persist `workTotal`, so existing orders naturally remain stable if tuning is applied only during order creation.
- Vanilla `Frame.WorkToBuild` reads the patched stat dynamically, requiring a settings-time blueprint/frame guard.
- The shared energy formatter previously rounded every sub-1000-Wd value to a whole
  Wd. Adaptive 0.01/0.1-Wd payload charges therefore also required matching display
  precision below 10 Wd.
- The previous energy multiplier was applied only when the final launch quote was
  built. `ShuttleProfileFinalizer` still derived cargo capacity from authored costs,
  so every profile-backed capacity display and the transporter override remained stale.
- The load-dialog read model reads `CompTransporter.massCapacityOverride`; marking
  only the profile dirty is insufficient while the game is paused. Settings apply now
  asks each loaded controller to rebuild and reconcile immediately.

## Decision Log

- Interpret the value as a target multiplier over the current shuttle payload
  capacity, not another absolute Wd/kg value.
- Quantize only the final payload-lift charge, not cargo mass or the profile baseline.
  Use 0.01/0.1/1 Wd steps at small scales and the existing 0.1 kWd/MWd display
  steps at large scales so the result remains both close and readable.
- Keep authored work numbers as source balance units and apply one centralized 0.1 baseline scale, avoiding dozens of duplicated XML edits and ensuring third-party shuttle Defs use the same policy.
- Apply the construction-work multiplier to the complete host aggregate once, preventing double multiplication of included preset parts.
- Keep existing active/queued construction and removal totals unchanged; only newly
  created orders capture the new effective work.
- Generalize the starter-mode transition guard instead of creating a second duplicate
  blueprint/frame scanner for the work multiplier.
- Explain multiplier behavior through its visible gameplay effect first; keep
  rounding, old-baseline, and queued-order details in concise follow-up sentences.
- Supersede the version-6 energy-multiplier interpretation. The player-facing value is
  payload capacity; internal per-mass energy costs use its inverse so larger numbers
  consistently mean better carrying capability.
- Keep structure-mass energy at the authored value and inverse-scale only payload lift
  and payload mass-distance energy. This makes profile-derived payload capacity scale
  exactly with 0.1/0.5/1/2/10x before the final readable-charge quantization, without
  granting an unintended empty-shuttle range bonus.
- Rebuild and externally reconcile every loaded shuttle on Apply. This updates the
  main page, cargo page, load dialog, SDK quote, and vanilla transporter capacity from
  one profile result without adding UI-specific capacity arithmetic.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed: 168 XML files, 385 Def-like nodes, 193 texture references, 3072 keyed
  entries in each supported language, and 0 failures.
- `git diff --check` passed with repository line-ending conversion notices only.
- Focused Def/preset aggregation confirmed authored work 96000 and effective default
  work 9600: cockpit segment 1200, pilot module 800, power segment 1400, compact
  reactor 1200, battery 500, cargo segment 900, plus host 3600.
- Focused payload examples at 1234 kg and authored 0.05 Wd/kg produced: target 0.5x
  -> 31 Wd / effective 0.5024x; target 1x -> 62 Wd / effective 1.0049x; target
  2x -> 123 Wd / effective 1.9935x. A 50000 kg, 1x example remained exactly 2500 Wd.
- Static scan found no live absolute payload-setting reads or obsolete payload-cost
  localization keys. Remaining `PayloadLiftEnergyPerKgWd` references are the authored
  profile/SDK field and the explicit v5 migration label.
- Capacity arithmetic with unchanged structure cost produced exact ratios at
  0.1/0.5/1/2/10x; the sample baseline 9386.91 kg became 938.69, 4693.46,
  9386.91, 18773.82, and 93869.11 kg respectively.
- Final Release build after capacity reconciliation passed with 0 warnings and 0
  errors. A transient locked integration intermediate was cleared by shutting down
  the MSBuild/C# build servers, after which the single-node rebuild passed.
- In-game manual execution remains required because RimWorld was not launched here.

## Outcome / Handoff

- Current state: both multiplier settings, migration, calculation policies, compact UI,
  host-project guard, preset integration, capacity semantics, and loaded-shuttle
  display/transporter reconciliation are implemented.
- Verification: build, content validation, diff hygiene, focused aggregation, and
  payload arithmetic checks passed.
- Remaining risk: in-game UI fit, settings-file migration, frame guard messaging,
  and actual launch energy deduction still need the manual matrix above.
- Copy polish: both languages now use shorter labels and more natural descriptions;
  XML/content validation passed with no failures.
- Next step: run the listed in-game cases before release packaging.
