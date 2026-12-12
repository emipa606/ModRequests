# Tester Feedback UX And Shield Investigation

## Purpose / Big Picture

Address tester feedback for modular shuttle UX text clarity, construction progress display, and shield battery-drain behavior. Cargo text and progress display are small user-facing fixes. Shield Phase 1 investigation is complete, and Phase 2 implements the confirmed surface-shield first-initialization fix.

## Scope

- Clarify Cargo Locker player-facing text: cargo lockers organize cargo regions and do not increase launch payload/mass capacity.
- Clarify Cargo Logistics Core player-facing text: logistics core routes items for supported systems and does not store cargo or add capacity.
- Change active assembly construction progress percentage text to use floor display and avoid showing 100% before actual completion.
- Verify quick launch/load/unload gizmo architecture has no regression by grep/review only.
- Investigate shield initial-install battery drain root cause and propose a minimal fix.
- Update English and ChineseSimplified translations.

## Non-Goals

- Do not change gameplay cargo capacity or logistics behavior.
- Do not change assembly mutation guard or save/load integrity behavior.
- Do not change passenger unload architecture or quick action design.
- Do not change VFX, balance, launch logic, holder transfer, cargo backend internals, or third-party public API.
- Do not change legacy / vanilla interceptor shield behavior in this phase.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User task requirements for tester feedback.

## Architecture Constraints

- `AssemblyState` remains installed topology truth.
- `ShuttleProfile` remains derived capability truth and is not persisted.
- `RuntimeState` owns live dynamic state such as stored energy and shield HP.
- UI/gizmos only collect intent and use existing command/service/UI flows.
- Modules declare contributions/capabilities; they do not directly mutate final shuttle state.

## Touched Files

- `Languages/English/Keyed/CeleTech_Shuttle.xml`: cargo/logistics guide and module text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: cargo/logistics guide and module text.
- `Languages/English/DefInjected/...`: module description text if present.
- `Languages/ChineseSimplified/DefInjected/...`: module description text if present.
- `Defs/ModularShuttle/Modules/Modules_ShuttleCoreMixed.xml`: fallback module descriptions if needed.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs`: construction percentage display.
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeState.cs`: surface shield first HP initialization.
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeSystem.cs`: surface shield capacity reconciliation call site.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, runtime buckets, holder records, or save migration behavior should change in this task.

## Progress

- [x] ExecPlan created.
- [x] Cargo/logistics text locations reviewed.
- [x] Cargo/logistics text updated.
- [x] Construction progress display updated.
- [x] Quick action regression grep reviewed.
- [x] Shield Phase 1 investigation completed.
- [x] Shield Phase 2 first-initialization full HP grant implemented.
- [x] Validation completed.

## Verification

Planned:

```powershell
git diff --check
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Completed:

- `rg -n "&#(x[0-9A-Fa-f]+|[0-9]+);" Languages\ChineseSimplified` returned no matches.
- `git diff --check` passed.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed.
- Phase 2 rerun: `git diff --check`, `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`, and `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` all passed.

## Decision Log

- Shield item is explicitly split into investigation and implementation. This plan records Phase 1 findings only until the user confirms implementation.
- Quick actions were verified by source review only: `ShuttleQuickActionGizmoProvider` still opens callback-driven UI flows, `Building_ModularShuttle.GetGizmos()` passes core callbacks, and `OpenQuickPassengerUnloadDialog()` opens the existing selector through `ShuttlePassengerUnloadDialogLauncher`.
- Shield Phase 1 found the observed one-time drain is consistent with surface shield runtime initialization at `initialHitPointsPercent` followed by normal recharge spending stored energy to fill the remaining capacity. No shield runtime code was changed in this phase.
- Shield Phase 2 changed only the surface shield runtime initialization path. A new module runtime instance now starts at current effective max HP without calling stored-energy consumption; later reconciliation preserves absolute HP and clamps down on capacity decrease.

## Outcome

Cargo locker and logistics-core player-facing text now distinguishes organization/routing from payload mass capacity. Active assembly construction percent labels use floor display and do not show 100% before actual completion. Quick actions were verified without behavioral changes. Surface shield first initialization now grants full HP once per module runtime instance without spending stored energy; normal recharge after damage still uses the existing energy-consuming tick path.
