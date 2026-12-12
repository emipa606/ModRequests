# Power Statistics And Header Meter Polish ExecPlan

## Purpose / Big Picture

Correct shuttle UI statistics that currently mix static profile values, transient runtime
power surcharges, and planned cargo mass. The player-visible result is that current internal
draw includes idle plus active demand, reactor output reflects the live runtime, page-specific
power estimates use one explicit meaning, and the five-card header displays current shield and
loaded cargo values with a remaining-capacity cargo ring.

## Scope

- Project total current internal power demand from `PowerRuntimeState` into the shuttle control
  read model without substituting transient-only demand.
- Project live reactor generation separately from nominal profile generation.
- Remove the Dubs Bad Hygiene module's duplicate runtime 80 W contribution while retaining its
  authored 80 W idle profile draw.
- Display defense weapon maximum draw as standby plus maximum simultaneous firing surcharge.
- Display processing-module current draw according to enabled, paused, and active-production
  state.
- Make all common page headers aggregate all installed shields consistently.
- Display only current shield hit points and actual loaded cargo mass in header card values.
- Make the cargo header ring show remaining cargo-capacity ratio.

## Non-Goals

- Do not change power simulation, reactor balance, battery behavior, weapon firing, shield
  runtime, cargo capacity, cargo transfer, launch, arrival, rollback, or recovery behavior.
- Do not change durable state, save labels, runtime buckets, Def names, or external SDK APIs.
- Do not replace the current UI framework, add a broad base/super class, or bypass the existing
  read-model and builder boundaries.
- Do not change Bad Hygiene Lite's conditional 40 W runtime demand.
- Do not package a release in this task unless separately requested.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/UI_V3_READ_RUNTIME_BOUNDARY_EXECPLAN.md`
- `plans/POWER_DEMAND_HOT_PATH_HARDENING_EXECPLAN.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`

## Architecture Constraints

- Static nominal capacity remains in `ShuttleProfile`; current generation and demand remain in
  `RuntimeState` and cross into UI only through detached snapshots/read models.
- UI builders only format/read data and do not write runtime, assembly, cargo backend, or holder
  state.
- DBH contributes one static idle power value through its module Def. Its external runtime keeps
  hygiene behavior and mass contribution but no longer adds the same fixed value a second time.
- Existing focused builders remain responsible for their page projections. No new superclass or
  page-wide orchestration object is introduced.

## Touched Files

- `Source/Presentation/ShuttleControlReadModel.Core.cs`: expose explicit live power projection
  fields without breaking the existing total-demand field.
- `Source/Presentation/ShuttleControlReadModel.cs`: map total demand, transient demand, and live
  reactor output from `ShuttlePowerRuntimeSnapshot`.
- `Source/UI/Common/ShuttleUIMetricFormatter.cs`: select live reactor output and actual loaded cargo
  mass for common header formatting.
- `Source/UI/ShuttleControl/Shell/Chrome/ShuttlePageHeaderStatusSpecBuilder.cs`: current-only shield
  and cargo values plus remaining-capacity cargo ring.
- `Source/UI/ShuttleControl/Pages/Main/V3MainHeaderSpecBuilder.cs`: keep the Main page's parallel
  header projection consistent with the shared header.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseHeader.cs`: use aggregate shield statistics.
- `Source/UI/ShuttleControl/Pages/Defense/V3DefenseWeaponModelBuilder.cs`: sum standby and firing
  surcharge for maximum weapon draw.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingWorkbenchModelBuilder.cs`: project current
  workbench power from module and runtime read models.
- `Source/Integrations/Compatibility/DubsBadHygiene/DBHModuleRuntime.cs`: stop duplicate fixed power
  demand contribution.
- `Source/Integrations/Compatibility/DubsBadHygiene/DBHModuleUIDrawer.cs`: display the module DTO's
  authored idle draw instead of a second integration-specific power value.
- `Source/Integrations/Compatibility/DubsBadHygiene/CT_Shuttle_DBHIntegrationDef.cs`: remove the
  redundant DBH-only fixed-power field.
- `Defs/Integrations/DubsBadHygiene/CT_Shuttle_DBH_Integration.xml`: remove the redundant authored
  fixed-power value; the module Def remains authoritative.
- `plans/POWER_STATISTICS_AND_HEADER_METER_POLISH_EXECPLAN.md`: living execution record.

## Migration / Save-Load Risk

No save/load schema changes. No Scribe labels, persisted fields, Def names, XML keys, holder
records, runtime buckets, world objects, or skyfaller payloads change. Added read-model fields are
transient projections only.

## Implementation Plan / Milestones

### Milestone 1: Correct power projection and duplicate demand

- Map `LastInternalDemandWatts` as the current total demand, retain transient demand as a separate
  diagnostic field, and expose live reactor output with an explicit snapshot-presence flag.
- Remove DBH's duplicate runtime fixed-demand addition; keep `idlePowerDrawWatts=80` authoritative.
- Verification: source inspection, Release build of core and integration projects.

### Milestone 2: Correct page-specific power estimates

- Defense maximum weapon demand is standby plus maximum firing surcharge.
- Processing current demand is 0 when disabled, idle when enabled/paused, and idle plus active
  surcharge while active production is running.
- Verification: focused code inspection and Release build.

### Milestone 3: Polish common header statistics

- Use live reactor output for the power card while keeping nominal generation as its scale.
- Use the same live reactor output in Main's reactor ribbon metric.
- Use aggregate shield current/max for the ring and current-only shield text.
- Use actual loaded mass for cargo text and invert the ring to remaining-capacity ratio.
- Prefer the cargo snapshot's effective capacity so refrigerated capacity is reflected in the
  header and cargo diagnostics.
- Keep cargo capacity and shield maximum available in tooltips for context.
- Verification: compare Main and shared header builders and run content validation.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
dotnet build Source\Integrations\CT_Shuttle_Integrations.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

No cargo transfer, holder, launch, arrival, rollback, or recovery behavior changes. Focused UI
tests are still required:

- Empty cargo: numeric value is `0kg`; cargo ring is full when positive capacity exists.
- Partially loaded cargo: numeric value equals actual onboard mass and excludes queued/planned
  cargo; ring shows the remaining-capacity fraction.
- Full cargo: numeric value equals actual onboard mass and cargo ring is empty.
- Multiple shield modules: every page header shows the aggregated current value; ring shows
  aggregate current/max.
- Reactor on/off: power header follows current runtime output, including a real zero while offline.
- Idle modules plus DBH: Main internal draw includes every idle draw and DBH contributes 80 W once.
- Weapon idle/firing: Defense maximum draw equals standby plus maximum firing surcharge.
- Processing disabled/idle/paused/active: displayed current draw follows the intended state table.
- Open Main, Cargo, Defense, Crew, Medical, Processing, Prison Cell, External Modules, and Settings
  pages and confirm the five header cards remain visually aligned.

## Progress

- [x] 2026-08-09: Audited current power runtime, snapshots, read-model projection, common/Main
  headers, defense metrics, processing metrics, and DBH integration demand.
- [x] 2026-08-09: Milestone 1 completed; total and transient demand now have distinct read-model
  projections, live reactor output is explicit, and DBH fixed power has one authoritative source.
- [x] 2026-08-09: Milestone 2 completed; Defense reports standby plus firing surcharge and
  Processing mirrors the runtime enabled/paused/active demand table.
- [x] 2026-08-09: Milestone 3 completed; common/Main header values and rings use the requested
  current shield, actual loaded cargo, and remaining cargo-capacity semantics.
- [x] 2026-08-09: Automated verification passed.
- [ ] Manual RimWorld UI verification.

## Surprises & Discoveries

- `PowerSystem` already records the correct idle-plus-transient total in
  `LastInternalDemandWatts`; the UI read model was mapping the transient-only sibling instead.
- Full DBH currently authors 80 W in both its module Def and external runtime demand hook, so the
  simulation can count 160 W even though the Main page previously exposed only the transient 80 W.
- Header cargo values prefer `TotalPlannedMassKg`, which makes queued cargo look already loaded.
- The common cargo-capacity helper preferred base profile capacity over the snapshot's effective
  capacity, hiding enabled refrigerated capacity from headers and diagnostics.
- The Defense header alone selects a preferred shield while every other page aggregates shields.

## Decision Log

- 2026-08-09: Keep `ActiveInternalDemandWatts` for source compatibility but correct its value to
  total current internal demand; add a separately named transient field instead of renaming a
  public read-model field during a dirty weapon-work branch.
- 2026-08-09: Keep DBH's module Def idle power as the authoritative fixed draw because static
  installed-module demand belongs in the typed Power profile. The DBH panel reads the detached
  module DTO's idle power, so the integration Def no longer owns a duplicate value.
- 2026-08-09: Define the cargo outer ring as usable remaining capacity. With positive capacity,
  empty is 100 percent and full is 0 percent; with no capacity, the ring is 0 percent.
- 2026-08-09: Shield text shows current hit points only, while its outer ring continues to show
  current strength. This differs from cargo because a shield's current value is itself the
  remaining defensive resource.
- 2026-08-09: Processing display derives current requested draw from the same state predicates as
  `AutoWorkTableRuntimeSystem`: disabled 0 W, enabled idle draw, paused idle draw, and active idle
  plus active surcharge. No UI access to the runtime bucket was added.

## Verification

- Passed: `git diff --check` (line-ending normalization warnings only; no whitespace errors).
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors. The configured build also compiled integration, CE, and standalone
  particle-lance projects and refreshed their runtime assemblies.
- Passed: `dotnet build Source\Integrations\CT_Shuttle_Integrations.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  with 0 warnings and 0 errors.
- Passed: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; 177 XML files,
  205 texture references, and 3,475 keys per language validated with 0 failures.
- Confirmed: no new C# file, superclass, Scribe field, cargo mutation, holder transfer, launch,
  weapon firing, or shield runtime change was introduced.
- Not run: release package creation/zip validation because this task did not request a package.
- Pending: the focused RimWorld UI matrix above.

## Outcome / Handoff

- Current state: implementation and automated validation are complete. The Main and common header
  builders now agree on all five status-card meanings, and DBH's 80 W is counted once.
- Unchanged: save data, gameplay cargo operations, holder/launch paths, weapon firing/runtime,
  shield runtime, and third-party API contracts.
- Remaining risk: visual behavior and state transitions still need the focused in-game test matrix,
  especially empty/full cargo ring direction, multiple shields, reactor off, and active processing.
- Next step: perform the focused RimWorld UI tests on the freshly built assemblies.
