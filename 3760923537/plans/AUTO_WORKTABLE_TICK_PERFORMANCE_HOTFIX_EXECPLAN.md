# AutoWorkTable Tick Performance Hotfix

## Purpose / Big Picture

The supplied runtime profile shows the remaining non-UI spike is in `celetech.shuttle/auto-worktable`, with a peak near 4.4 ms. The hotfix reduces avoidable cargo inventory scans during AutoWorkTable recipe checks, especially when a module has no runnable work.

## Scope

- Delay cargo availability snapshot construction until a recipe check actually needs cargo data.
- Preserve current production, staging, deposit, recovery, and scheduling semantics.
- Keep the change limited to AutoWorkTable runtime check ordering.

## Non-Goals

- Do not change cargo transfer, holder transfer, rollback, launch, save/load, or staged ingredient ownership.
- Do not change recipe outputs, ingredient selection, production policy, or cargo capacity behavior.
- Do not change AutoWorkTable persisted runtime fields.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Runtime profile attachment supplied by the user.

## Architecture Constraints

- Cargo truth stays behind `IShuttleCargoResourceBroker`.
- AutoWorkTable staged ingredients and pending products remain module-owned runtime state.
- UI/read-model changes are out of scope for this hotfix.
- Save/load structure must remain unchanged.

## Touched Files

- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableCycleRunner.cs`: delay cargo availability scans until after cheap selection, recipe, and policy checks.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output after validation.

## Migration / Save-Load Risk

No save/load risk. This task does not change Scribe labels, persisted fields, Def names, holder records, runtime buckets, world objects, skyfaller payloads, or migration behavior.

## Implementation Plan / Milestones

- [x] Inspect supplied tick profile and identify AutoWorkTable as the peak source.
- [x] Reorder recipe-cycle checks so cargo snapshots are built only when needed.
- [x] Run whitespace and Release build validation.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended smoke checks:

- AutoWorkTable with no selected recipe stays in waiting-for-selection without cargo scanning spikes.
- Completed one-shot/repeat-count AutoWorkTable remains completed.
- AutoWorkTable with valid ingredients still stages ingredients and starts production.
- AutoWorkTable with missing ingredients still reports waiting-for-ingredients.

## Progress

- [x] Profile reviewed: weapon runtime is cheap; AutoWorkTable has the largest runtime peak.
- [x] `AutoWorkTableCycleRunner.TryStartNextProductionCycle` now delays cargo availability snapshot construction until after cheap selection, recipe, and production-policy checks.
- [x] `git diff --check` completed with only existing LF/CRLF warnings.
- [x] Release build succeeded with 0 warnings and 0 errors.

## Surprises & Discoveries

- AutoWorkTable was constructing cargo availability before checking no-selection, invalid recipe, and completed policy cases.
- The attachment did not include V3 cargo UI profiler output; it showed Tick/runtime profiling. Weapon runtime average cost was low, while AutoWorkTable had the largest runtime peak.

## Decision Log

- Keep this as a check-order optimization instead of stretching cargo broker TTL, because TTL changes would increase stale inventory risk.
- Preserve auto-pick behavior by still constructing availability before `TryAutoPickFirstCraftableRecipe`.

## Outcome / Handoff

Implemented and verified. AutoWorkTable recipe checks avoid cargo availability scans when selection/recipe/policy gates already prove no production cycle can start. No save/load, holder, launch, rollback, or cargo transfer behavior was changed.
