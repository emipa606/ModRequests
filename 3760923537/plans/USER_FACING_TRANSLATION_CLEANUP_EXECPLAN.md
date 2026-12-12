# User-Facing Translation Cleanup

## Purpose / Big Picture

Replace player-visible hardcoded failure and status messages with keyed translations, focusing on assembly construction/removal and nearby command/UI paths.

## Scope

- Replace hardcoded strings passed to command results, RimWorld messages, gizmo labels/descriptions, and obvious player-visible UI labels/tooltips.
- Add English and ChineseSimplified translation keys.
- Keep edits mechanical and avoid gameplay, VFX, balance, public API, or save/load changes.

## Non-Goals

- Do not refactor command or runtime systems.
- Do not change assembly mutation guard behavior except translated messages.
- Do not translate internal logs, comments, or DevMode-only diagnostics unless trivial.

## Source Of Truth / Context

- `AGENTS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`

## Implementation Plan

1. Grep for player-visible hardcoded string entry points.
2. Replace obvious assembly construction/removal literals with translation keys.
3. Fix nearby command/UI literals that are clearly player-visible and low risk.
4. Add matching EN/ZH keyed translations.
5. Run grep review, build, and content validation.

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

## Progress

- [x] ExecPlan created.
- [x] Grep player-visible hardcoded message entry points.
- [x] Replace scoped literals.
- [x] Add translations.
- [x] Validate.
- [x] Follow-up 3.2 verification pass completed.

## Surprises & Discoveries

- Assembly construction carried most of the remaining normal-play hardcoded command result text.
- External command adapters also returned plain English command failures; these are now keyed without changing the third-party command API.
- Some `[DEV]` construction/debug gizmo strings remain intentionally DevMode-only.
- The construction resource broker still had player-facing hardcoded material/refund failure reasons; these are now keyed.
- AutoWorkTable command routing forwards runtime service failure reasons directly, so the recipe selection/policy command path now returns translated reasons. Deeper production-loop status strings remain classified separately from command-result cleanup.

## Decision Log

- Keep this mechanical: no gameplay decisions, no new string manager.
- External command handler results from third-party handlers are still passed through as authored by the external handler.
- Do not expand this pass into a full AutoWorkTable runtime-status localization rewrite; only command-forwarded and nearby obvious player-facing strings were changed.

## Outcome / Handoff

- Current state: Implemented.
- Verification: `git diff --check`, Release build, and mod content validation all passed after the 3.2 follow-up.
