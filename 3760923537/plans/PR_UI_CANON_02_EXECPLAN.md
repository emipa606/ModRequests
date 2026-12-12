# PR-UI-CANON-02: Canonical Folder And Namespace Rename

## Purpose / Big Picture

The V2 fallback and `Source/UI/V2` implementation have been deleted. The live
shuttle control UI is now canonical, but it still carried historical V3 folder
and namespace roots.

This PR performs the first narrow canonicalization batch:

- `Source/UI/V3` -> `Source/UI/ShuttleControl`
- `CeleTech.ShuttleExtension.ModularShuttle.UI.V3` ->
  `CeleTech.ShuttleExtension.ModularShuttle.UI.ShuttleControl`

Class names, method names, localization keys, XML Def names, serialized fields,
and user-visible text are intentionally unchanged.

## Scope

- Move the V3 UI folder to the canonical `Source/UI/ShuttleControl` folder.
- Replace C# namespace declarations and `using` directives from `.UI.V3` to
  `.UI.ShuttleControl`.
- Update explicit project compile includes from `UI\V3\...` to
  `UI\ShuttleControl\...`.
- Record validation and handoff for later class-name canonicalization batches.

## Non-Goals

- Do not rename `Dialog_ShuttleControlV3`.
- Do not rename `ShuttleControlV3Host`.
- Do not rename `ShuttleControlV3*` classes.
- Do not rename `V3MainPage`, `V3CargoPage`, `V3CrewPage`, `V3DefensePage`,
  `V3MedicalPage`, `V3PrisonCellPage`, `V3ProcessingPage`, `V3SettingsPage`,
  or `V3ExternalModulesPage`.
- Do not rename `V3*` drawers, models, caches, input providers, dialogs, modal
  launchers, or helpers.
- Do not rename `Open*V3` methods.
- Do not rename `UseV3ControlUI`.
- Do not change save/load semantics.
- Do not change runtime behavior.
- Do not change commands, command handlers, cargo backend, holder transfer,
  launch transfer, medical runtime, external module runtime, cache policy, page
  layout, style, localization keys, or user-visible text.
- Do not reintroduce V2, LegacyBridge, Compatibility, or fallback architecture.
- Do not add a mega composition/root service.
- Do not rewrite historical migration docs.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/PR_UI_CHECKPOINT_01_EXECPLAN.md`
- `plans/PR_UI_CANON_01_EXECPLAN.md`
- User prompt: `PR-UI-CANON-02: Canonical Folder And Namespace Rename`

## Architecture Constraints

- This is mechanical naming cleanup only.
- UI still reads through read models/read ports and writes through commands.
- Core still must not directly instantiate control windows or quick-action V3
  modal types.
- No holder/cargo/launch/save-load/runtime behavior may change.
- V2 fallback remains retired.

## Touched Files

- `Source/UI/ShuttleControl/**`: moved from `Source/UI/V3/**`; namespace root
  replaced only.
- `Source/UI/ShuttleControl/Dialog_ShuttleControlV3.cs`: moved only; class name
  intentionally unchanged.
- `Source/UI/ShuttleControl/Actions/**`: moved only; class names intentionally
  unchanged.
- `Source/UI/ShuttleControl/Pages/**`: moved only; class names intentionally
  unchanged.
- `Source/UI/ShuttleControl/Shared/**`: moved only; class names intentionally
  unchanged.
- `Source/UI/ShuttleControl/Shell/**`: moved only; class names intentionally
  unchanged.
- `Source/UI/ShuttleControl/State/**`: moved only; class names intentionally
  unchanged.
- `Source/UI/ShuttleControl/**.cs`: namespace declarations/usings changed from
  `.UI.V3` to `.UI.ShuttleControl`.
- `Source/UI/ShuttleControlUIOpener.cs`: using directives updated to the new
  namespace root.
- `Source/UI/ShuttleQuickActionGizmoProvider.cs`: using directive updated to
  the new namespace root.
- `Source/CMC_Shuttle_Extension.csproj`: compile includes changed from
  `UI\V3\...` to `UI\ShuttleControl\...`.
- `plans/PR_UI_CANON_02_EXECPLAN.md`: this record.

Pre-existing staged file:

- `plans/PR_UI_CHECKPOINT_01_EXECPLAN.md`: already staged before this PR began.

## Migration / Save-Load Risk

No save/load behavior is changed.

This PR does not rename Scribe labels, persisted fields, XML Def names,
localization keys, or `UseV3ControlUI`.

## Implementation Plan / Milestones

### Milestone 1: Starting State

- Action:
  - Run `git status --short`.
- Result:
  - Starting status had only the staged checkpoint plan:
    `A  plans/PR_UI_CHECKPOINT_01_EXECPLAN.md`.

### Milestone 2: Folder Move

- Action:
  - Move `Source/UI/V3` to `Source/UI/ShuttleControl`.
- Notes:
  - Whole-directory `git mv Source/UI/V3 Source/UI/ShuttleControl` failed with
    Windows `Permission denied`.
  - The move was completed safely by creating the target folder and using
    `git mv` for V3 child directories/files.
  - `Source/UI/V3` was left empty and then removed.

### Milestone 3: Namespace And Project Include Replacement

- Action:
  - Replace C# namespace root:
    `CeleTech.ShuttleExtension.ModularShuttle.UI.V3` ->
    `CeleTech.ShuttleExtension.ModularShuttle.UI.ShuttleControl`.
  - Replace project compile include root:
    `UI\V3\` -> `UI\ShuttleControl\`.
- Prohibited:
  - No class, method, field, XML key, localization key, or user-facing text
    rename.

### Milestone 4: Validation

- Action:
  - Run required path, grep, diff, and build checks.
- Result:
  - Final validation passed; details recorded below.

## Verification Commands

To run:

```powershell
Test-Path Source/UI/V3
```

Tool note: the `Test-Path` invocation itself repeatedly failed in the sandbox
with `windows sandbox: spawn setup refresh`. Equivalent path validation was run
with:

```powershell
Get-ChildItem Source/UI -Directory
```

Result:

```text
Common
External
ShuttleControl
```

`Source/UI/V3` is absent and `Source/UI/ShuttleControl` is present.

```powershell
Test-Path Source/UI/ShuttleControl
```

Same sandbox note as above; verified by directory enumeration.

```powershell
rg -n "CeleTech\.ShuttleExtension\.ModularShuttle\.UI\.V3" Source -g "*.cs"
```

Result: 0 hits.

```powershell
rg -n "UI\\V3\\" Source/CMC_Shuttle_Extension.csproj
```

Result: 0 hits.

```powershell
rg -n "UI\.V2|Source[\\/]+UI[\\/]+V2|Dialog_.*V2|ShuttleControlV2|LegacyBridge" Source
```

Result: 0 hits.

```powershell
rg -n "ProfileDirtyReason" Source/UI
```

Result: 0 hits.

```powershell
rg -n "MarkProfileDirty\(ProfileDirtyReason|MarkProfileDirty\(" Source/UI
```

Result: 0 hits.

```powershell
dotnet build Source/CMC_Shuttle_Extension.csproj -c Release
```

Result:

```text
0 warnings
0 errors
```

```powershell
git diff --check
```

Result: pass. Git emitted LF-to-CRLF working-copy warnings for the mechanically
touched files, but no whitespace errors.

Additional check:

```powershell
rg -n "UI\\ShuttleControl\\" Source/CMC_Shuttle_Extension.csproj
```

Result: project compile includes now point at `UI\ShuttleControl\...`.

## Manual Test Matrix

Manual RimWorld smoke was not run for this mechanical rename PR.

Recommended smoke before merging/continuing:

- Main control UI opens.
- Page switch menu works.
- Cargo load dialog opens.
- Quick unload dialog opens.
- Launch targeting opens.
- Settings page opens and combat tuning still invalidates through the
  Presentation profile invalidation port.
- Tutorial overlay still renders if triggered.

## Progress

- [x] Starting status inspected.
- [x] `Source/UI/V3` moved to `Source/UI/ShuttleControl`.
- [x] C# namespace root replaced.
- [x] `.csproj` compile include paths updated.
- [x] Class/method/user-visible renames explicitly deferred.
- [x] Validation run.

## Surprises & Discoveries

- Whole-directory `git mv` failed with Windows `Permission denied`, even when
  retried with elevated permissions. Moving child directories/files with
  `git mv` succeeded and preserved Git rename tracking.

## Decision Log

- 2026-06-06: Kept this PR to folder and namespace root only. Reason: class
  renames remain a much larger review surface and were explicitly deferred by
  the prompt.
- 2026-06-06: Did not update historical plan/docs that mention `Source/UI/V3`.
  Reason: the prompt restricts this PR to live source references plus the
  current plan/closeout.

## Outcome / Handoff

- Current state:
  - `Source/UI/ShuttleControl` is the canonical folder for the live control UI.
  - Live C# namespaces now use `.UI.ShuttleControl`.
  - Project compile includes now use `UI\ShuttleControl\...`.
  - V3 class/type names remain by design for later PR batches.
- Verification:
  - Release build passed with 0 warnings and 0 errors.
  - `git diff --check` passed with LF/CRLF working-copy warnings only.
  - Old `.UI.V3` namespace root grep returned 0 hits.
  - Old `UI\V3\` project include grep returned 0 hits.
  - V2/LegacyBridge/ProfileDirtyReason UI regression greps returned 0 hits.
- Remaining risk:
  - Class/type names still contain `V3` by design.
  - Manual RimWorld smoke has not been run for this mechanical rename PR.
- Recommended next step:
  - After validation, a later PR can start the second batch of shell class
    renames, such as `Dialog_ShuttleControlV3 -> Dialog_ShuttleControl`, if the
    user wants to proceed.
