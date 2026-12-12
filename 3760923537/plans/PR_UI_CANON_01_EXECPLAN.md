# PR-UI-CANON-01: Make Shuttle Control UI Canonical

## Purpose / Big Picture

The V2 fallback has been deleted and the current shuttle control UI under
`Source/UI/V3` is now the canonical control UI. This plan records the audit for
removing historical V3 naming from live UI code.

The initial pass is audit-only. The required Phase A grep showed a very large
rename surface across nearly the whole UI tree, including many untracked and
modified files from the ongoing UI migration. Per the PR prompt, broad
canonicalization is deferred until the current worktree is stabilized.

## Scope

- Audit live V3 folder, namespace, type, method, and project-file residue.
- Classify rename targets into safe, retained, and suspicious buckets.
- Record the safe canonicalization strategy for a later mechanical PR.
- Do not perform the broad rename in this pass.

## Non-Goals

- Do not change runtime behavior.
- Do not change save/load semantics or serialized field names.
- Do not rename `UseV3ControlUI`.
- Do not change commands, cargo backend, holder transfer, launch transfer,
  medical runtime, external module runtime, cache policy, page layout, style,
  localization keys, or user-visible text.
- Do not reintroduce V2, LegacyBridge, Compatibility, or fallback concepts.
- Do not add a broad registry, service locator, or mega composition class.
- Do not rewrite historical plan entries.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- User prompt: `PR-UI-CANON-01: Make Shuttle Control UI Canonical`
- Previous boundary work:
  - `PR-UI-BOUNDARY-01`
  - `PR-UI-BOUNDARY-02`

## Architecture Constraints

- UI reads through read models/read ports and writes through commands.
- Core must not directly instantiate shuttle control UI windows.
- UI naming cleanup must remain mechanical and must not alter command behavior.
- `UseV3ControlUI` is retained as inert Scribe compatibility unless separately
  proven safe to remove.
- No holder, cargo, launch, rollback, recovery, save/load, runtime bucket, or
  medical runtime behavior may change.

## Touched Files

- `plans/PR_UI_CANON_01_EXECPLAN.md`: audit record and handoff plan.

No source files are intentionally modified by this audit-only pass.

## Migration / Save-Load Risk

No save/load behavior was changed in this audit-only pass.

The future canonicalization PR must explicitly avoid:

- Scribe labels.
- XML Def names.
- Localization keys.
- Deprecated serialized compatibility fields such as `UseV3ControlUI`.
- Any runtime state buckets or holder/cargo/launch records.

## Implementation Plan / Milestones

### Milestone 1: Phase A Audit

- Action:
  - Run the required grep commands for `.UI.V3`, `V3*`, and V2/Legacy/Fallback
    residue.
  - Classify the surface.
- Verification:
  - Record findings below.

### Milestone 2: Stop Gate

- Action:
  - Stop before broad mechanical rename if the audit surface is unexpectedly
    huge or risky.
- Verification:
  - This plan records the stop decision.

### Future Milestone 3: Safe Mechanical Canonicalization

- Action:
  - Move `Source/UI/V3` to `Source/UI/ShuttleControl`.
  - Replace namespace root `.UI.V3` with `.UI.ShuttleControl`.
  - Rename live canonical classes in a scripted, reviewed batch.
  - Update explicit `.csproj` compile includes.
- Verification:
  - Run the full validation matrix from the prompt.

## Phase A Audit Results

Required command:

```powershell
rg -n "UI\.V3|Source[\\/]+UI[\\/]+V3|\\UI\\V3|/UI/V3" Source
```

Result:

- Many hits across live UI files and namespaces.
- The tool output reported 664 lines.
- Hits include:
  - `Source/UI/V3/State/*`
  - `Source/UI/V3/Shell/*`
  - `Source/UI/V3/Pages/*`
  - `Source/UI/V3/Shared/*`
  - namespaces and `using` directives.

Classification:

- Must rename later:
  - `Source/UI/V3/...` folder path.
  - `.UI.V3` namespace root.
  - Live page, shell, shared, modal, tutorial, paint, icon, boot, and state
    namespaces.
- Suspicious / needs scripted PR:
  - Project file includes and untracked files must be moved together.
  - Dialog class names may appear in reflection-like window stack searches.

Required command:

```powershell
rg -n "\bV3[A-Z_][A-Za-z0-9_]*|[A-Za-z0-9_]+V3[A-Za-z0-9_]*|Dialog_ShuttleControlV3|Open[A-Za-z0-9_]*V3" Source
```

Result:

- Very large surface across live UI code and `Source/CMC_Shuttle_Extension.csproj`.
- The tool output reported 4,462 lines.
- Hits include:
  - `Dialog_ShuttleControlV3`
  - `ShuttleControlV3Host`
  - `ShuttleControlV3*Composition`
  - `ShuttleControlV3*Service`
  - `Shuttle*V3ModalLauncher`
  - page types such as `V3MainPage`, `V3CargoPage`, `V3CrewPage`,
    `V3DefensePage`, `V3MedicalPage`, `V3PrisonCellPage`,
    `V3ProcessingPage`, `V3SettingsPage`, and `V3ExternalModulesPage`
  - many model, drawer, cache, input, state, dialog, and helper types.

Classification:

- Must rename later:
  - Live canonical UI implementation classes and files.
  - Page input providers, page models, state, drawers, dialogs, modal launchers,
    shared dialog helpers, tutorial classes, paint/icon/research/boot services.
- Must keep:
  - Deprecated serialized compatibility field `UseV3ControlUI`, if present.
- Suspicious / defer:
  - Any method/class used by external modules or window stack lookup.
  - Dialog names if referenced by saved prefs, debug tooling, or window lookup.
  - Any XML, Def, or localization key containing V3.

Required command:

```powershell
rg -n "V2|LegacyBridge|Compatibility|Fallback" Source/UI Source/Core Source/Presentation
```

Result:

- Mixed hits.
- Important categories:
  - `Fallback` has many legitimate non-architecture uses such as fallback text,
    fallback icon backgrounds, cache fallback intervals, and fallback labels.
  - Live V3 residue includes comments and names such as
    `IShuttleControlPageV3`, `Dialog_*V3`, and `ShuttleV3Dialog*`.
  - Deleted V2 files still appear in `git status` as tracked deletions, but the
    live source grep for V2/Legacy architecture remains a validation target for
    the future PR.

Classification:

- Must rename later:
  - Live `V3*` UI identifiers.
- Must keep:
  - Generic `Fallback` terms that are not fallback architecture.
  - `UseV3ControlUI` deprecated serialized compatibility field.
- Suspicious:
  - Comments that mention V2 migration history should only be updated if they
    describe current architecture incorrectly.

## Stop Decision

Broad canonicalization is deferred in this pass.

Reasons:

- The second required grep produced over four thousand lines of live `V3`
  naming.
- The current worktree already contains many modified, added, deleted, and
  untracked UI files from prior V3/V2 migration and style work.
- A safe canonicalization requires synchronized file moves, namespace changes,
  class renames, constructor renames, `.csproj` include updates, and validation
  across nearly the entire UI tree.
- Performing that rename on top of the current dirty worktree would make review
  and rollback difficult.

## Verification Commands

Executed for this audit:

```powershell
rg -n "UI\.V3|Source[\\/]+UI[\\/]+V3|\\UI\\V3|/UI/V3" Source
```

```powershell
rg -n "\bV3[A-Z_][A-Za-z0-9_]*|[A-Za-z0-9_]+V3[A-Za-z0-9_]*|Dialog_ShuttleControlV3|Open[A-Za-z0-9_]*V3" Source
```

```powershell
rg -n "V2|LegacyBridge|Compatibility|Fallback" Source/UI Source/Core Source/Presentation
```

To run in the future canonicalization PR:

```powershell
Test-Path Source/UI/V3
```

```powershell
rg -n "UI\.V3|Source[\\/]+UI[\\/]+V3|\\UI\\V3|/UI/V3" Source Source/CMC_Shuttle_Extension.csproj
```

```powershell
rg -n "Dialog_ShuttleControlV3|ShuttleControlV3|V3MainPage|V3CargoPage|V3CrewPage|V3DefensePage|V3MedicalPage|V3PrisonCellPage|V3ProcessingPage|V3SettingsPage|V3ExternalModulesPage|V3SharedMessagePanel" Source
```

```powershell
rg -n "\bV3[A-Z_][A-Za-z0-9_]*|[A-Za-z0-9_]+V3[A-Za-z0-9_]*|Open[A-Za-z0-9_]*V3" Source
```

```powershell
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
```

```powershell
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
```

```powershell
git diff --check
```

## Manual Test Matrix

Not required for this audit-only pass; no holder/cargo/launch behavior changed.

Future canonicalization PR should record:

- Main control UI opens.
- All pages are reachable.
- Page switch menu works.
- Cargo load dialog opens.
- Queued-load dialog opens.
- Quick unload dialog opens.
- Launch targeting opens.
- Settings page opens and combat tuning still invalidates via
  `MarkCombatTuningSettingsChanged`.
- Boot/system update animation still works.
- ExternalModules page opens.
- No V2/fallback path appears.

## Progress

- [x] Phase A audit grep commands run.
- [x] Rename surface classified.
- [x] Stop decision recorded due broad/risky rename surface.
- [ ] Future mechanical canonicalization PR.

## Surprises & Discoveries

- The current UI tree still contains extensive `V3*` naming across pages,
  shared dialogs, modal launchers, shell composition, boot, paint, tutorial,
  icons, state, and the project file.
- Generic `Fallback` grep has many benign hits unrelated to retired V2 fallback
  routing.
- Current worktree has many modified/untracked files, making broad rename risky
  without first stabilizing a checkpoint.

## Decision Log

- 2026-06-06: Stopped after Phase A audit instead of performing broad rename.
  Reason: required grep showed thousands of live V3 naming hits and the working
  tree is already heavily dirty. A later scripted rename PR should start from a
  stable checkpoint.

## Outcome / Handoff

- Current state:
  - Audit-only PR record created.
  - No canonical rename performed in this pass.
- Verification:
  - Required audit grep commands were run.
  - Build not run for this plan-only stop; no source edits were made for
    canonicalization in this pass.
- Remaining risk:
  - Live canonical UI still resides under `Source/UI/V3`.
  - Live UI namespace still uses `.UI.V3`.
  - Many live classes still carry `V3` names.
- Recommended next step:
  - Commit or otherwise stabilize the current migration/style worktree.
  - Then run a dedicated scripted mechanical rename PR from a clean baseline.
