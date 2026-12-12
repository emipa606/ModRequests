# Assembly Construction Order ExecPlan

## Goal

Add future shuttle segment/module construction orders without changing the current assembly
semantics: internal shuttle power affects installed module runtime behavior, not construction
or installation eligibility.

## Current Correction

The first construction-order design must not treat shuttle internal power as a hard gate.
`BeginSegmentConstructionCommand`, `BeginModuleConstructionCommand`, and
`BeginModuleReplacementConstructionCommand` must not check:

- `InternalBusPowered`
- `StoredEnergyWd` sufficiency
- reactor online state
- grid export availability

## Hard Gates

Construction orders may fail only on assembly, safety, and resource concerns:

- target def exists
- `playerInstallable`
- research unlocked
- slot/segment/module compatibility
- cargo-sensitive guard
- active/recovery transfer guard
- required-slot/removal guard
- materials are available
- no other active assembly construction order exists

## Runtime Ownership

Construction order and progress state belongs in `ShuttleRuntimeState`, not
`ShuttleAssemblyState`.

Starting an order may reserve or consume materials. Completing an order must reuse the
existing command path:

- `InstallSegmentCommand`
- `InstallModuleCommand`
- `ReplaceModuleCommand`

DevMode completion and 99% helpers may accelerate an existing order only. They must not make
orders free or bypass final validation.

## Power Rules

Do not add `constructionEnergyCostWd` as a required field in the first version.

The first-version implementation removes `constructionEnergyCostWd` from segment/module defs.
Construction must not require, display, or consume shuttle stored energy.

Construction progress ticks by work only. An offline internal bus does not pause or fail an
active order. If power ever affects construction later, it should be an optional speed
modifier, not a hard gate.

Suggested UI note:

> 穿梭机断电会影响模块运行，但不影响建造施工。

## Progress

- 2026-05-07: Audited the current source tree. No construction-order command/system classes
  are present yet, no `constructionEnergyCostWd` field exists, and current
  install/replace command paths do not check shuttle internal power.
- 2026-05-07: Recorded the no-power-hard-gate rule in
  `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md` and added a source comment near the existing
  assembly command path so future construction-order work preserves the current semantics.
- 2026-05-07: Began implementation pass for runtime-owned segment/module construction
  orders. Existing instant install/replace commands remain the final completion path; normal
  V2 UI entry points will be rewired to begin construction orders.
- 2026-05-07: Added construction def fields to segment/module base defs with ConfigErrors
  validation, plus initial construction work/material values across current shuttle segment
  and module XML defs. `constructionEnergyCostWd` was removed from source and XML.
- 2026-05-07: Added runtime-owned assembly construction order state with staged ingredient
  ThingOwner, construction commands, command handler, map-resource broker, and
  `ShuttleAssemblyConstructionSystem`.
- 2026-05-07: Wired controller ticking and the V2 read model. Construction progress advances
  by work ticks only and completion re-enters the existing install/module replacement command
  path.
- 2026-05-07: Rewired the V2 assembly action router so normal install segment/install
  module/replace module UI begins construction orders instead of directly issuing instant
  install/replace commands. The selected segment assembly panel now shows active order target,
  material summary, progress, cancel, and DevMode 99%/complete controls.
- 2026-05-07: Corrected construction completion routing so `ShuttleController.BuildCommandContext`
  passes the controller as `IShuttleCommandExecutor`; final completion still executes
  `InstallSegmentCommand`, `InstallModuleCommand`, or `ReplaceModuleCommand` through the
  command dispatcher and existing assembly command handler.
- 2026-05-07: Corrected cancel failure handling. Staged ingredients are cleared only after
  `TryReturnToMap` succeeds; return failure records the failure and keeps the active order so
  the player can retry cancellation.
- 2026-05-07: Converted missing player-installable construction work/cost from hard errors to
  warnings, keeping development/free-test defs possible while warning production authors.
- 2026-05-07: Kept this version as controller-tick automatic construction progress. No Pawn
  JobDriver, WorkGiver, or RimWorld bill path was added.
- 2026-05-07: Fixed runtime load errors from construction material XML by replacing the invalid
  `AdvancedComponent` cost key with RimWorld's actual advanced component ThingDef,
  `ComponentSpacer`.
- 2026-05-07: Fixed malformed language XML closing tags left by earlier mojibake/copy damage so
  the Simplified Chinese/English language files parse as valid XML again.
- 2026-05-07: Added `StaticConstructorOnStartup` to the shuttle building and surface shield
  visual comp to silence the mod-owned static asset loading warnings shown during startup.
- 2026-05-07: Re-scanned language files with explicit UTF-8 reads. Restored tracked language
  files from Git using UTF-8 decoding and replaced corrupted untracked Simplified Chinese
  DefInjected files with their clean English counterparts as temporary fallback text, so the
  game no longer loads mojibake or malformed XML.
- 2026-05-07: Added missing keyed UI translations for header status cards/tooltips, research
  lock messages, and surface shield recharge controls in English and Simplified Chinese.
- 2026-05-07: Marked assembly construction debug accelerators as explicit `[DEV]` controls in
  the selected segment construction card, with orange/red tint and Chinese tooltips explaining
  that they only accelerate an existing order and do not waive materials or final validation.
- 2026-05-07: Added `ShuttleConstructionCostUtility` and routed construction begin paths through
  it so missing XML cost/work values fall back to non-free material costs and work ticks.
- 2026-05-07: Reauthored current segment/module construction costs as explicit
  `ThingDefCountClass` XML entries using valid RimWorld defNames such as `ComponentIndustrial`
  and `ComponentSpacer`.
- 2026-05-07: Performed construction-order closeout audit. All current shuttle segment/module
  XML defs now have authored construction costs/work ticks; fallback remains only a leak guard.
  Install/replace menus filter `playerInstallable=false`, and construction completion context
  receives the controller as command executor.
- 2026-05-07: Rewrote authored segment/module `constructionCostList` XML from nested
  `<li><thingDef>...</thingDef><count>...</count></li>` entries to RimWorld's native
  `ThingDefCountClass` key/value form such as `<ComponentIndustrial>4</ComponentIndustrial>`.
  This prevents DirectXml from concatenating defName/count text into invalid cross-references
  such as `ComponentIndustrial4`.
- 2026-05-07: Changed normal assembly construction start so it creates an order without
  immediately removing map materials. Active orders now persist a cloned `requiredCostList`,
  begin in `AwaitingMaterials`, and switch to `Working` only after staged ingredients satisfy
  the material requirements.
- 2026-05-07: Added shuttle assembly construction material progress utilities plus a hauling
  WorkGiver/JobDriver. Colonists now haul reachable spawned map items to the shuttle and stage
  them in `ShuttleAssemblyConstructionState.StagedIngredients`; cargo and other holders are not
  used as first-version material sources.
- 2026-05-07: Updated the V2 assembly construction card read model/UI to show material fill
  progress separately from construction work progress. Dev 99%/complete commands now reject
  orders whose required materials have not been staged.
- 2026-05-07: Follow-up hardened the construction hauling implementation. The WorkGiver now
  scans all spawned map things with `CompModularShuttleCore` instead of a fixed shuttle
  ThingDef, checks `CanReserveAndReach` on the shuttle interaction cell, limits first-pass
  material fillers to one pawn, and stages carried materials by transferring from the pawn
  carry tracker's inner container to `StagedIngredients`.
- 2026-05-07: Removed an incidental UTF-8 BOM from the touched V2 main page source file after
  the hauling follow-up, keeping the edited C# files as plain UTF-8 text.
- 2026-05-07: Tightened carried-material staging partial-transfer handling. A zero-item
  transfer remains a job failure, but any positive transfer is treated as successful staged
  material, refreshes material state, drops no-longer-needed carried leftovers, and emits a
  one-time warning if fewer items moved than requested.
- 2026-05-08: Began pawn-driven construction-work phase. The goal is to stop controller tick
  from advancing `WorkDone` and instead let a Construction WorkGiver/JobDriver call a narrow
  controller/system work-entry point while preserving the existing final install/replace
  command path.
- 2026-05-08: Added `CT_Shuttle_ConstructAssemblyOrder` JobDef/WorkGiverDef plus
  `WorkGiver_ConstructShuttleAssemblyOrder`, `JobDriver_ConstructShuttleAssemblyOrder`, and
  `ShuttleAssemblyConstructionWorkUtility`. The WorkGiver scans all spawned shuttle hosts with
  `CompModularShuttleCore`, reserves one constructor, and assigns Construction work only when
  materials are staged and the active order is `Working`.
- 2026-05-08: Added `ShuttleController.AddAssemblyConstructionWorkFromPawn` and
  `ShuttleAssemblyConstructionSystem.AddConstructionWork`. Pawn jobs now advance work through
  this narrow controller/system entry point, and completion still calls `TryComplete` and the
  existing final install/replace command path.
- 2026-05-08: Changed assembly construction tick so it only refreshes material readiness.
  `Working` orders no longer gain construction work from controller tick.
- 2026-05-08: Updated the V2 read model status label for `Working` assembly construction
  orders to "waiting for construction" / `等待施工`.
- 2026-05-08: Added `ShuttleAssemblyConstructionSkillUtility` and routed construction job work
  speed through it. Shuttle construction now uses a bounded Construction skill curve plus a
  mild `ConstructionSpeed` stat multiplier, remains single-pawn, and grants small Construction
  XP only after work is successfully applied.
- 2026-05-08: Added a construction-card tooltip noting that shuttle assembly construction
  speed is affected by the worker's Construction skill. No current worker display or formula UI
  was added.

## Verification

- `rg "BeginSegmentConstruction|BeginModuleConstruction|BeginModuleReplacement|constructionEnergyCostWd" Source Docs plans`
- `rg "InternalBusPowered|StoredEnergyWd|GridExport|Reactor" Source\\Commands Source\\AssemblyState Source\\Runtime -n`
- `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- 2026-05-07: grep confirmed no construction-order command/system classes exist in source yet
  and no source `constructionEnergyCostWd` field exists. The only matches are this plan and
  the design invariant document.
- 2026-05-07: grep over `Source\\Commands` and `Source\\AssemblyState` found no internal
  power hard gates for install/replace construction-adjacent paths. Power references remain in
  runtime module/power systems where they govern installed module operation.
- 2026-05-07: Release build passed with 0 warnings and 0 errors.
- 2026-05-07: `rg "new InstallSegmentCommand|new InstallModuleCommand|new ReplaceModuleCommand" Source\\UI\\V2 -n`
  returned no matches, confirming normal V2 UI no longer emits instant install/replace
  commands.
- 2026-05-07: `rg "constructionEnergyCostWd|InternalBusPowered|StoredEnergyWd|GridExport|ReactorOperational" Source\\Runtime\\AssemblyConstruction Source\\Commands\\ShuttleAssemblyConstructionCommandHandler.cs Source\\UI\\V2\\ShuttleControlV2AssemblyActionRouter.cs -n`
  returned no matches, confirming construction begin/tick/UI paths do not hard-gate on shuttle
  power or consume stored energy.
- 2026-05-07: `rg "constructionEnergyCostWd" Source Defs -n` returned no matches, confirming
  the unused construction energy field is absent from code and authored defs.
- 2026-05-07: XML parse check over `Defs/**/*.xml` passed.
- 2026-05-07: grep over shuttle segment/module def XML confirmed all current segment/module
  defs have construction cost fields.
- 2026-05-07: `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the construction-order implementation with 0 warnings and 0 errors.
- 2026-05-07: `rg "AdvancedComponent" Defs Source Languages Docs -n` returned no matches.
- 2026-05-07: XML parse checks over `Defs/**/*.xml` and `Languages/**/*.xml` both passed.
- 2026-05-07: Release build passed again after the startup-log cleanup with 0 warnings and
  0 errors.
- 2026-05-07: UTF-8 XML parse check over all `Languages/**/*.xml` passed with 0 bad files.
- 2026-05-07: Byte scan over all language XML found 0 non-UTF-8 files and 0 UTF-8 BOM files.
- 2026-05-07: Mojibake-pattern scan over `Languages\\ChineseSimplified` returned no matches.
- 2026-05-07: Release build passed after language encoding cleanup with 0 warnings and
  0 errors.
- 2026-05-07: Source translate-key audit against English/Simplified Chinese keyed XML reported
  0 missing keys.
- 2026-05-07: Language XML parse and UTF-8 no-BOM scans still passed after adding the missing
  UI keys, and release build passed with 0 warnings and 0 errors.
- 2026-05-07: `rg "DebugSetAssemblyConstructionProgressCommand|DebugCompleteAssemblyConstructionCommand|DebugSetAssemblyConstructionProgress99|DebugCompleteAssemblyConstruction|\\[DEV\\] 99%|\\[DEV\\]" Source -n`
  confirmed the construction debug buttons are only drawn from the DevMode construction card,
  routed through `ShuttleControlV2AssemblyActionRouter`, and guarded again by
  `ShuttleAssemblyConstructionCommandHandler`.
- 2026-05-07: XML scans confirmed `Defs/**/*.xml` and `Languages/**/*.xml` parse cleanly.
- 2026-05-07: Player-installable shuttle segment/module def scan reported 0 missing or invalid
  construction cost/work entries.
- 2026-05-07: Cost XML scan found no `AdvancedComponent`, blank counts, or malformed
  `thingDef` values.
- 2026-05-07: Release build passed after Dev-button and construction-cost fallback changes with
  0 warnings and 0 errors.
- 2026-05-07: Segment/module def audit listed every `ShuttleSegmentBaseDef`/
  `ShuttleModuleBaseDef` XML entry with `constructionCostList` and `constructionWorkTicks`.
  Invalid-cost scan returned 0 issues and only allowed vanilla defNames were used:
  `Steel`, `Plasteel`, `ComponentIndustrial`, `ComponentSpacer`, and `Uranium`.
- 2026-05-07: `OpenInstallSegmentMenu`, `OpenInstallModuleMenu`, and
  `OpenReplaceModuleMenu` were checked. Candidate defs pass through installability helpers
  that reject `playerInstallable=false` before the menu option is shown.
- 2026-05-07: `ShuttleController.BuildCommandContext` was checked and passes `this` as
  `IShuttleCommandExecutor`; `ExecuteFinalCommand` therefore routes completed construction
  through the controller command dispatcher instead of hitting `ExecutorUnavailable`.
- 2026-05-07: Final release build passed with 0 warnings and 0 errors.
- 2026-05-07: Rechecked all `Defs/**/*.xml`; XML parse passed, UTF-8 BOM scan found no BOM
  files, and grep found no residual nested `thingDef`/`count` cost entries, no
  `ComponentIndustrial[0-9]`/`ComponentSpacer[0-9]` strings, and no `AdvancedComponent`.
- 2026-05-07: `tools\Test-ShuttleModContent.ps1` passed: 117 XML files parsed, English and
  Simplified Chinese keyed duplicate scans passed, required runtime assets were present, and
  total failures were 0.
- 2026-05-07: Release build passed after the `ThingDefCountClass` XML shape repair with
  0 warnings and 0 errors.
- 2026-05-07: Release build passed after the hauling-material construction stage changes with
  0 warnings and 0 errors.
- 2026-05-07: `tools\Test-ShuttleModContent.ps1` passed after adding the construction hauling
  JobDef/WorkGiverDef. The scan parsed 119 XML files and reported 0 failures.
- 2026-05-07: Static scan confirmed `ShuttleAssemblyConstructionSystem.TryStartOrder` no longer
  calls `ShuttleConstructionResourceBroker.CanAfford` or `TryTakeToOwner`. Those broker methods
  remain available but are not used by the normal begin-construction path.
- 2026-05-07: Follow-up release build passed after the hauling construction corrections with
  0 warnings and 0 errors.
- 2026-05-07: Follow-up `tools\Test-ShuttleModContent.ps1` passed with 119 XML files parsed and
  0 failures.
- 2026-05-07: Static scan confirmed the hauling WorkGiver/utility no longer references
  `CT_ModularShuttleHost` or a `ShuttleHostThingDefName` constant, uses map-wide
  `CompModularShuttleCore` detection, and transfers carried material through
  `ThingOwner.TryTransferToContainer`.
- 2026-05-07: Re-ran release build after removing the incidental BOM; build passed with
  0 warnings and 0 errors.
- 2026-05-07: Re-ran `tools\Test-ShuttleModContent.ps1`; 119 XML files parsed, English and
  Simplified Chinese keyed scans passed, required runtime assets were present, and failures
  remained 0.
- 2026-05-07: Release build passed after the partial-transfer staging fix with 0 warnings and
  0 errors.
- 2026-05-08: Release build passed after pawn-driven construction work changes with
  0 warnings and 0 errors.
- 2026-05-08: `tools\Test-ShuttleModContent.ps1` passed with 119 XML files parsed and
  0 failures after adding the construction JobDef/WorkGiverDef.
- 2026-05-08: Static scan confirmed `AddWork` is no longer called from
  `ShuttleAssemblyConstructionSystem.Tick`; the remaining construction work mutation is inside
  `AddConstructionWork`.
- 2026-05-08: Release build passed after the Construction skill speed/XP changes with
  0 warnings and 0 errors.
- 2026-05-08: `tools\Test-ShuttleModContent.ps1` passed again with 119 XML files parsed and
  0 failures.
- 2026-05-08: Static scan confirmed `MaxShuttleConstructors` remains 1, work speed is routed
  through `ShuttleAssemblyConstructionSkillUtility.GetConstructionWorkSpeed`, and XP is granted
  through `LearnConstructionWork` after successful pawn work.

## Decision Log

- Construction is assembly work and should remain independent from the internal power bus.
- Runtime module systems may continue to use `InternalBusPowered` or stored energy for their
  own operation, such as shields, medical admission, habitats, mech charging, and launch.
- Completion should reuse existing commands rather than duplicating install/replace rules in
  the construction system.
- The command context should carry the owning controller as the final command executor. This
  keeps construction completion on the normal command-dispatch path instead of executing
  assembly mutations directly.
- The first resource broker consumes same-map player-accessible spawned item stacks and stages
  them in runtime construction state. Shuttle cargo is intentionally not a first-version
  construction resource source.
- `constructionEnergyCostWd` was removed from first-version defs. Future power-sensitive
  construction should be designed separately as an optional speed modifier, not a hard gate.
- Language repair should use explicit UTF-8 decoding/encoding. PowerShell default text reads on
  UTF-8 no-BOM Chinese XML can display or rewrite valid Chinese as mojibake.
- Missing construction XML must not mean free construction. Player-installable defs use authored
  costs when present and fallback material/work costs otherwise.
- UI menus should hide non-player-installable segment/module defs even though begin commands also
  reject them. This keeps unavailable compatibility/internal defs out of normal player choices.
- `ThingDefCountClass` material lists should use RimWorld's key/value XML form in authored defs,
  not nested `thingDef`/`count` child nodes, because the latter can still parse as XML while
  producing invalid DirectXml cross-reference names during RimWorld def loading.
- Normal player construction should follow a RimWorld-like order flow: create order first, wait
  for hauled materials, then advance work. `StagedIngredients` now means delivered/fill-loaded
  materials only.
- Dev construction progress helpers must not generate materials or bypass material fill. They
  are restricted to orders whose required material list is already satisfied.
- Shuttle construction material hauling should discover shuttle hosts through the core comp
  boundary rather than a single host ThingDef so future shuttle host defs can participate
  without code changes.
- First-pass hauling uses one material filler reservation slot to avoid obvious duplicate
  hauling waste until a stronger multi-pawn reservation model exists.
- Partial material transfers from the pawn carry container should preserve the successful
  staged amount rather than failing the job after state has already changed.
- Controller tick remains responsible for cheap material-readiness refresh only. Construction
  progress belongs to pawn Construction jobs once materials are staged.
- First-pass pawn construction uses a single shuttle reservation slot, matching the material
  fill MVP's conservative one-pawn concurrency until a stronger multi-worker reservation model
  exists.
- JobDriver construction work reports elapsed work to the controller/system boundary. It must
  not mutate AssemblyState, destroy staged materials, or execute install/replace commands
  directly.
- Shuttle assembly construction speed should be skill-sensitive but not punitive. Low
  Construction skill makes work slower; it does not block work, add failure chance, damage
  materials, or change final install validation.

## Outcome

- Current code needed no behavioral removal because construction-order classes are not present
  yet and existing install/replace paths do not check shuttle power.
- Segment/module construction orders are now implemented as runtime state and normal V2 UI
  install/replace actions create orders instead of changing AssemblyState immediately.
- Final topology mutation remains centralized through the existing install/replace command
  path, so research, compatibility, cargo guards, runtime removal guards, profile dirtying, and
  module install/remove notifications stay shared.
- The correction pass removed construction energy cost, preserved staged materials on failed
  cancel returns, and verified the release build after routing final commands through the
  controller executor.
- Startup red errors caused by construction costs now use valid ThingDefs, and the language XML
  damaged closing tags have been repaired.
- Language XML is now valid UTF-8 no-BOM and parses cleanly. New Simplified Chinese DefInjected
  files that lacked a clean Chinese source temporarily use readable English fallback content
  instead of corrupted text.
- UI keyed translations referenced by current source now resolve in the language files, covering
  the missing header/research/surface-shield keys found by audit.
- Dev construction accelerators are visibly labeled `[DEV]`, hidden outside DevMode, and still
  protected by router and command-handler DevMode checks.
- Segment/module construction now has authored material/work costs plus code fallback protection,
  so normal construction orders cannot become free merely because XML omitted cost fields.
- Construction material defs now load through RimWorld's native `ThingDefCountClass` XML shape,
  eliminating the `ComponentIndustrial4`-style cross-reference errors without changing the
  material values or rewriting files with an unsafe text encoding.
- Starting segment/module construction no longer instantly consumes map materials. Colonists fill
  the active order through hauling jobs, material progress survives save/load through the staged
  ingredient owner plus persisted required costs, and final install/replace completion still uses
  the existing command path before staged materials are destroyed.
- The material-fill WorkGiver is no longer tied to the current Kun Peng host def and now stages
  carried items through the pawn carry container, preserving excess carried material by dropping
  it near the shuttle when it is no longer needed.
- Partial positive carry-container transfers now complete as successful fill work, so staged
  material state and job result no longer disagree.
- Assembly construction progress is now pawn-driven. Materials still use the existing hauling
  fill job; staged-material completion moves the order to `Working`, and a Construction job now
  advances `WorkDone` until the existing completion path installs/replaces the segment/module
  and consumes staged ingredients.
- Pawn construction work now clearly depends on the worker's Construction skill level and awards
  a small amount of Construction XP, while preserving single-worker construction and the
  existing material/final-install flows.
- Closeout audit confirmed no current segment/module relies on fallback for official authored
  construction cost, and construction completion has a valid final command executor.
