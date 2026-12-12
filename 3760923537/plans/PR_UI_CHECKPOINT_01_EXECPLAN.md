# PR-UI-CHECKPOINT-01: Stabilize Current UI Migration Worktree Before Canonical Rename

## Purpose / Big Picture

The V2 fallback has been removed, the current control UI is the live V3 UI,
and PR-UI-CANON-01 showed that canonical naming is a large mechanical rename.
This checkpoint records the current UI migration baseline before any canonical
rename is attempted.

This PR does not rename V3 folders, namespaces, files, or classes. Its purpose
is to prove that the current worktree is tracked, buildable, and safe to use as
the baseline for PR-UI-CANON-02.

## Scope

- Inspect and record the current git worktree state.
- Classify the current checkpoint into intended source changes, plan/doc
  changes, generated artifacts, intentional deletions, and untracked handling.
- Confirm build-required source files are tracked.
- Run static checks for V2/LegacyBridge and UI/ProfileDirtyReason regressions.
- Record validation results and the handoff boundary for PR-UI-CANON-02.

## Non-Goals

- Do not move `Source/UI/V3`.
- Do not replace `.UI.V3`.
- Do not rename `Dialog_ShuttleControlV3`.
- Do not rename `V3*Page`, `ShuttleControlV3*`, `V3*Drawer`, `V3*Cache`,
  `V3*InputProvider`, modal launcher types, or any other V3 identifiers.
- Do not change runtime behavior.
- Do not change save/load behavior.
- Do not change command handlers.
- Do not change Cargo, holder transfer, launch transfer, medical runtime, or
  external module runtime.
- Do not change UI layout, style, localization, or page behavior.
- Do not restore V2 fallback or LegacyBridge.
- Do not perform a broad refactor.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/PR_UI_CANON_01_EXECPLAN.md`
- User prompt: `PR-UI-CHECKPOINT-01: Stabilize Current UI Migration Worktree Before Canonical Rename`

## Architecture Constraints

- UI reads through read models/read ports and writes through commands.
- Core must not directly instantiate V3 control windows or quick-action modals.
- `ProfileDirtyReason` remains a Core diagnostic detail and must not leak into
  UI code.
- V2 fallback and `Source/UI/V2` remain retired.
- The current V3 naming is temporary until a dedicated canonical rename PR.

## Touched Files

- `plans/PR_UI_CHECKPOINT_01_EXECPLAN.md`: checkpoint record and validation
  handoff.

No C# source, XML, localization, project, runtime, or asset files are modified
by this checkpoint PR.

## Migration / Save-Load Risk

No save/load behavior is changed by this checkpoint PR.

The current baseline still retains any existing inert Scribe compatibility
fields such as `UseV3ControlUI`; this checkpoint does not remove or rename
serialized labels.

## Worktree State Classification

Checkpoint commit inspected:

```text
1e5af79 before employ V3
```

Initial status for this checkpoint:

```text
git status --porcelain=v1 -uall
```

Result: clean worktree; no modified, added, deleted, or untracked files before
this checkpoint document was created.

Last checkpoint diff summary:

```text
547 files changed, 32450 insertions(+), 67639 deletions(-)
```

Classification:

- Intended source changes:
  - V3-only control UI source remains under `Source/UI/V3`.
  - Common chrome, issue, display text, read-model, and shared UI support lives
    under `Source/UI/Common`.
  - UI boundary opener and quick-action gizmo provider live under root
    `Source/UI`.
  - neutral Presentation ports/utilities now own UI-facing boot/profile
    invalidation boundaries.
- Intended plan/doc changes:
  - UI fallback retirement, visual parity, issue parity, tutorial restore,
    boundary cleanup, and canonical audit plans are tracked.
- Generated build artifacts:
  - `Assemblies/CeleTech_Shuttle.dll` is tracked and was updated by the
    current checkpoint baseline.
  - ignored build outputs such as `Source/bin`, `Source/obj`, Unity project
    build/cache folders, and `.pdb` files remain ignored and are not part of
    this checkpoint.
- Stale/unwanted files:
  - none present as untracked files at checkpoint start.
- Deleted files from prior migration:
  - `Source/UI/V2` files are intentionally deleted.
  - `Source/UI/V3/LegacyBridge` files are intentionally deleted.
  - `Defs/ModularShuttle/UI/UI_ShuttleControlV2.xml` is intentionally deleted.
  - `V3MainStatusPanel.cs` is intentionally deleted because the active status
    card path is the shared header status drawer path.
- Untracked files required for build:
  - none. Build-required `.cs` files are tracked by git and included through
    `Source/CMC_Shuttle_Extension.csproj`.

Current directory check:

- `Source/UI` contains `Common`, `External`, and `V3`.
- `Source/UI/V2` is not present.
- `Source/UI/ShuttleControl` is not present yet; this is intentional until
  PR-UI-CANON-02.

Project include check:

```powershell
rg -n "Source\\UI\\V2|UI\\V2" Source/CMC_Shuttle_Extension.csproj
```

Result: 0 hits.

## Implementation Plan / Milestones

### Milestone 1: Worktree Audit

- Action:
  - Inspect git status and last checkpoint diff summary.
  - Confirm no untracked build-required source files remain.
- Verification:
  - `git status --porcelain=v1 -uall` was clean before this plan file.

### Milestone 2: Static Regression Checks

- Action:
  - Run build, diff check, V2/LegacyBridge grep, and UI/ProfileDirtyReason
    boundary grep.
- Verification:
  - Results recorded below.

### Milestone 3: Canonical Rename Handoff

- Action:
  - Record that canonical rename is deferred.
  - Keep the first future rename batch narrow.
- Verification:
  - No V3 folder, namespace, or class rename is performed by this PR.

## Verification Commands

Executed:

```powershell
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
```

Result:

```text
0 warnings
0 errors
```

Executed:

```powershell
git diff --check
```

Result: pass.

Executed:

```powershell
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
```

Result: 0 hits.

Executed:

```powershell
rg -n "ProfileDirtyReason" Source/UI
```

Result: 0 hits.

Executed:

```powershell
rg -n "MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
```

Result: 0 hits.

Additional check:

```powershell
rg -n "Source\\UI\\V2|UI\\V2" Source/CMC_Shuttle_Extension.csproj
```

Result: 0 hits.

## Manual Test Matrix

Manual RimWorld smoke was not run for this checkpoint PR.

Previous user-reported manual testing exists in the conversation history, but
this checkpoint records no new manual smoke claim.

## Progress

- [x] Worktree status inspected.
- [x] Checkpoint commit and diff summary recorded.
- [x] Build-required untracked source check recorded.
- [x] V2/LegacyBridge regression grep run.
- [x] UI/ProfileDirtyReason boundary grep run.
- [x] Release build run.
- [x] `git diff --check` run.
- [x] Canonical rename deferred to PR-UI-CANON-02.

## Surprises & Discoveries

- The worktree was already clean at the start of this checkpoint, meaning the
  broad UI migration/style/boundary work had already been captured in
  `1e5af79 before employ V3`.
- The canonical rename surface remains intentionally untouched and still lives
  under `Source/UI/V3` with `.UI.V3` namespaces.
- Generic ignored build/cache directories remain ignored and do not affect the
  checkpoint.

## Decision Log

- 2026-06-06: Kept PR-UI-CHECKPOINT-01 as documentation/static validation only.
  Reason: the user explicitly wants a stable baseline before canonical rename,
  not another UI or runtime change.
- 2026-06-06: Deferred all canonical naming changes to PR-UI-CANON-02.
  Recommended first batch: move `Source/UI/V3` to `Source/UI/ShuttleControl`
  and replace namespace root `.UI.V3` with `.UI.ShuttleControl` without class
  renames.

## Outcome / Handoff

- Current state:
  - Worktree baseline is clean and buildable.
  - V2 fallback and LegacyBridge remain deleted.
  - UI no longer references `ProfileDirtyReason` or `MarkProfileDirty`.
  - Canonical V3 naming remains temporary.
- Verification:
  - Release build passed with 0 warnings and 0 errors.
  - `git diff --check` passed.
  - Required V2/LegacyBridge/ProfileDirtyReason greps returned 0 hits.
- Remaining risks:
  - `Source/UI/V3` and `.UI.V3` still span the live control UI.
  - Many live class names still include `V3`; this is intentional until later
    canonical rename batches.
- Recommended next step:
  - PR-UI-CANON-02, batch 1 only:
    - `Source/UI/V3` -> `Source/UI/ShuttleControl`
    - `CeleTech.ShuttleExtension.ModularShuttle.UI.V3` ->
      `CeleTech.ShuttleExtension.ModularShuttle.UI.ShuttleControl`
    - update `.csproj` compile includes and `using` directives
    - do not rename `V3*` classes in that first batch.
