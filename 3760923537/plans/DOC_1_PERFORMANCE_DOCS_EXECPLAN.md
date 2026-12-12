# DOC-1 Performance Documentation Cleanup ExecPlan

## Purpose

Update developer documentation and code comments so they describe the current
post-optimization shuttle behavior. This is a documentation-only pass.

## Scope

- Cargo UI performance and interaction notes.
- Weapon reload state machine notes.
- Power demand dispatch/profiling notes.
- Profiling/logging gates and testing guidance.
- Cargo classification diagnostics and rules.
- Obvious stale source comments.

## Progress

- [x] Scanned existing docs and source comments for stale cargo UI, reload,
      power demand, profiler, and runtime-key wording.
- [x] Added/updated performance and regression documentation.
- [x] Updated stale comments without changing behavior.
- [x] Ran Release build validation.

## Verification

- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  - 0 warnings
  - 0 errors

## Decision Log

- Write new durable docs in English to match the most legible existing technical
  docs and avoid touching mojibake historical files unnecessarily.
- Preserve historical docs where useful; prefer adding current-behavior notes
  over rewriting old phase plans.
- Keep DOC-1 source edits limited to comments/XML summaries. Gameplay, UI,
  reload, power demand, and profiler sampling logic were not changed.
- Update runtime-system examples to the current `packageId/local-key` key shape
  without rewriting historical tutorial structure.

## Outcome

Completed. The documentation now describes the current cargo UI contract,
weapon partial reload/request lifecycle, power demand dispatch path, profiler
logging gates, cargo classification rules, and regression checklist.
