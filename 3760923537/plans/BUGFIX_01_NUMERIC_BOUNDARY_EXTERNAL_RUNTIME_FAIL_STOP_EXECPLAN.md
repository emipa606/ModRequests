# BUGFIX-01 Numeric Boundary Hardening And External Runtime Fail-Stop

## Purpose / Big Picture

Fix high-risk static review findings where corrupted Defs, arithmetic overflow, or broken third-party external runtime callbacks can propagate invalid numeric values or repeat exceptions. The work is intentionally narrow and keeps the existing AssemblyState/Profile/Runtime/Commands boundaries intact.

## Scope

- Harden final derived shuttle profile numeric values against NaN, Infinity, overflow, and absurd corrupted Def values.
- Prevent segment-local module complexity budget bypass through int overflow.
- Persist a backward-compatible external runtime execution failure flag and skip failed external runtime callbacks.
- Clamp external power demand and mass contribution totals.
- Add a command dispatcher last-resort exception guard.

## Non-Goals

- No gameplay balance changes for normal existing Def values.
- No UI layout, style, page, localization, tutorial, cargo, holder transfer, launch, save ownership, or feature behavior changes.
- No manager, super-class, broad service, command rewrite, profile rewrite, runtime rewrite, or public API rename.
- No XML Def tuning value changes.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User-provided BUGFIX-01 pasted request.

## Architecture Constraints

- `ShuttleProfile` remains rebuildable derived data and is not persisted.
- `AssemblyState` remains the install-topology source of truth.
- `RuntimeState` owns durable runtime state buckets; the new external runtime failure flag belongs in the external runtime state bucket.
- UI still writes through commands only.
- Third-party runtime code stays behind adapter boundaries and cannot directly mutate core state.

## Touched Files

- `Source/Profile/ShuttleProfileFinalizer.cs`: final numeric safety and load-range arithmetic hardening.
- `Source/Profile/ShuttleProfileTuning.cs`: generous config ingestion clamps for corrupted Def values.
- `Source/Defs/ShuttleProfileTuningDef.cs`: generous bad-Def upper-bound validation.
- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`: long/saturating complexity budget arithmetic.
- `Source/Defs/ShuttleModuleBaseDef.cs`: absurd complexity cost validation.
- `Source/Defs/ShuttleSegmentBaseDef.cs`: absurd max complexity validation.
- `Source/API/Runtime/ShuttleExternalPowerDemandContext.cs`: saturating external power total.
- `Source/Runtime/Modules/ShuttleRuntimeMassContributionCollector.cs`: saturating mass contribution records and total.
- `Source/Runtime/Modules/External/ExternalModuleRuntimeState.cs`: persisted execution failure flag and failure helpers.
- `Source/Runtime/Modules/External/ExternalShuttleModuleRuntimeSystemAdapter.cs`: callback fail-stop handling.
- `Source/Commands/ShuttleCommandDispatcher.cs`: last-resort command handler guard.
- `Assemblies/CeleTech_Shuttle.dll`: updated by Release build output.

## Migration / Save-Load Risk

Adds one persisted boolean Scribe label to `ExternalModuleRuntimeState`: `runtimeExecutionFailed`, defaulting to `false`. Old saves load safely because missing values use the default. No holder, cargo, launch payload, world object, or profile persistence changes.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add local numeric helpers and generous corruption guards in profile/tuning/complexity code.
- Verification: Build and grep for removed unsafe complexity patterns.

### Milestone 2

- Action: Add external runtime execution failure state and mark it when third-party callbacks throw.
- Verification: Build; inspect callbacks for future-call skip behavior.

### Milestone 3

- Action: Clamp external power/mass totals and add command dispatcher exception guard.
- Verification: Build and static grep checks.

## Verification Commands

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -c Release
```

```powershell
git diff --check
```

```powershell
rg "int projectedComplexity = currentComplexity \+ moduleDef.moduleComplexityCost" Source
```

```powershell
rg "complexity \+= module.ModuleDef.moduleComplexityCost" Source
```

```powershell
rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch transfer behavior changed.

## Progress

- [x] Ran `git status --short`.
- [x] Inspected requested source files before editing.
- [x] Milestone 1: numeric and complexity hardening.
- [x] Milestone 2: external runtime execution fail-stop.
- [x] Milestone 3: external contribution clamps and command guard.
- [x] Verification commands.
- [x] BUGFIX-01R closeout review: numeric/fail-stop static review and narrow finalizer consistency fix.

## Surprises & Discoveries

- Existing external runtime state already fail-stops initialization and migration failures, but execution callbacks were not consistently written back as runtime failures.
- Existing complexity budget logic uses direct `int` addition in both projection and installed complexity accumulation.
- `Source/UI` files and localization XML files were already modified in the working tree before this BUGFIX-01 pass; this pass did not edit UI files, language files, or Def XML tuning values.
- BUGFIX-01R found `ShuttleProfileFinalizer` computed a sanitized `energyStorageCapacityWd` but still passed the accumulator's raw value into reserve, power, and flight profile construction. Existing contribution sinks already clamp the accumulator, but finalizer now consistently uses its local sanitized value as the final boundary.

## Decision Log

- Use local helpers inside existing classes instead of introducing a manager/service.
- Use generous corruption/bad-Def bounds only; current normal XML tuning values remain unchanged.
- Persist only a boolean execution failure flag, sharing the existing failure message/tick fields.
- Keep command dispatcher failure text local to the last-resort guard instead of adding localization keys, because the user explicitly prohibited localization text changes.
- Keep the BUGFIX-01R correction local to `ShuttleProfileFinalizer`; no new manager, service, superclass, or broad helper abstraction was introduced.

## Outcome / Handoff

- Current state: BUGFIX-01 implemented and BUGFIX-01R closeout reviewed.
- Changed: final profile numeric safety, Def bad-value guards, module complexity overflow protection, external runtime execution fail-stop, external power/mass saturating totals, and command dispatcher last-resort guard.
- BUGFIX-01R changed: final profile reserve/power/flight battery capacity paths now use the sanitized finalizer-local capacity value.
- Unchanged: UI layout/style, XML Def tuning values, cargo/holder/launch transfer behavior, public API type names, and broad runtime/profile/command architecture.
- Verification:
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release`: passed, 0 warnings, 0 errors.
  - `git diff --check`: passed; only LF-to-CRLF working-copy warnings were reported.
  - `rg "int projectedComplexity = currentComplexity \+ moduleDef.moduleComplexityCost" Source`: no matches.
  - `rg "complexity \+= module.ModuleDef.moduleComplexityCost" Source`: no matches.
  - `rg "UI\.V2|LegacyBridge|ShuttleControlV2|Dialog_.*V2" Source`: no matches.
  - `git diff --name-only -- Defs`: no output; Def XML tuning values were not changed.
- Manual RimWorld smoke: not run.
- Remaining risk: behavior under intentionally corrupted third-party runtime Defs and save states was statically hardened and build-validated, but not manually exercised in-game.
