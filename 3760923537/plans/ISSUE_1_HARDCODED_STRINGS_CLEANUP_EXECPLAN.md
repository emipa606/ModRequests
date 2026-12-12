# Issue 1 Hardcoded Strings Cleanup

## Purpose / Big Picture

Close the remaining player-visible hardcoded strings identified by GitHub issue #1.
Cargo configuration text is already keyed; this pass finishes the remaining assembly
construction material summary, Medical Bay admission read model, and assembly
construction DevMode command messages without changing gameplay behavior.

## Scope

- Replace the construction material progress prefix, empty state, and list separator
  with keyed English and Simplified Chinese text.
- Replace Medical Bay admission candidate, carrier, admission reason, pawn kind,
  triage, and admission mode literals with keyed translations.
- Replace player-visible implementation placeholders in Medical Bay admission
  tooltips/reasons with player-facing wording.
- Remove the Medical Bay builder's two-language folder-name switch.
- Replace the three assembly construction DevMode guard messages with one keyed
  translation.
- Verify the previously migrated cargo configuration classes remain free of
  player-visible hardcoded text and retain complete English/Chinese key coverage.

## Non-Goals

- Do not change Medical Bay eligibility, admission, carrying, holder, job, treatment,
  or launch behavior.
- Do not change assembly construction work, material accounting, hauling, queueing,
  or debug behavior.
- Do not change UI layout, cargo behavior, holder transfer, launch, arrival,
  save/load, Def names, Scribe labels, or public extension APIs.
- Do not perform a repository-wide localization rewrite beyond issue #1.
- Do not add a new text manager or broad superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/05_CODEX_PROMPT_TEMPLATES.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/TEXT_KEY_01_EXECPLAN.md`
- GitHub issue #1 and its attached hardcoded-string list

## Architecture Constraints

- This is display-text-only work; no `AssemblyState`, `ShuttleProfile`, or
  `RuntimeState` ownership changes are allowed.
- Medical Bay read-model construction remains read-only.
- Commands continue to route through the existing command handler and construction
  system.
- Core/runtime/command code uses Verse keyed translation directly and does not gain
  a dependency on the UI-only `ShuttleUIText` helper.
- Existing translation keys are reused where their meaning matches; new keys are
  added only for missing admission/material/debug meanings.

## Touched Files

- `Source/Core/ShuttleMedicalBayReadModelBuilder.cs`: replace bilingual literals and
  remove manual English-language detection.
- `Source/Runtime/AssemblyConstruction/ShuttleConstructionMaterialUtility.cs`:
  localize the material progress summary.
- `Source/Commands/ShuttleAssemblyConstructionCommandHandler.cs`: localize the
  DevMode command guard.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add missing English keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add matching Simplified
  Chinese keys.
- `plans/ISSUE_1_HARDCODED_STRINGS_CLEANUP_EXECPLAN.md`: living execution record.

No new C# files are planned, so the old-style project compile includes do not change.

## Migration / Save-Load Risk

No save/load risk. This task changes no persisted field, Scribe label, Def name,
runtime bucket, holder record, world object, skyfaller payload, or migration path.

## Implementation Plan / Milestones

### Milestone 1: Key inventory and wording

- Reuse existing Medical Bay and crew keys where semantics match.
- Add focused admission, kind, triage, construction summary, and DevMode keys for
  missing meanings.
- Keep English and Simplified Chinese placeholders aligned.
- Verification: XML parse and key-coverage scan.

### Milestone 2: Source replacement

- Replace issue-listed literals with `Translate()` calls.
- Remove `T(string zh, string en)` and `IsEnglishLanguage()`.
- Preserve every branch, boolean result, mode key, and command target.
- Verification: targeted source grep and source diff review.

### Milestone 3: Validation and closeout

- Run whitespace validation, Release build, and content validation.
- Confirm all issue-listed classes are free of the reported hardcoded strings.
- Update this plan's Progress, Verification, Decision Log, and Outcome.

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

Targeted checks:

```powershell
rg -n -P "[\x{4e00}-\x{9fff}]" Source\Core\ShuttleMedicalBayReadModelBuilder.cs Source\Runtime\AssemblyConstruction\ShuttleConstructionMaterialUtility.cs Source\Commands\ShuttleAssemblyConstructionCommandHandler.cs
```

```powershell
rg -n "private string T|IsEnglishLanguage|\[DEV\]|材料：" Source\Core\ShuttleMedicalBayReadModelBuilder.cs Source\Runtime\AssemblyConstruction\ShuttleConstructionMaterialUtility.cs Source\Commands\ShuttleAssemblyConstructionCommandHandler.cs
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended visual smoke test in RimWorld:

- Open the assembly construction card with no materials and with multiple material
  types in both English and Simplified Chinese.
- Open Medical Bay admission candidate and carrier dialogs in both languages.
- Invoke the assembly construction debug commands with DevMode disabled and confirm
  the localized guard message.

## Progress

- [x] Audited issue #1 against the current seven listed classes.
- [x] Verified the cargo configuration group uses 57 keyed strings with complete
  English and Simplified Chinese coverage.
- [x] Read the controlling architecture, validation, and planning documents.
- [x] Added/reused translation keys.
- [x] Replaced remaining source literals.
- [x] Removed the Medical Bay builder's manual English/non-English language switch.
- [x] Ran targeted scans, Release build, and content validation.

## Verification

- `git diff --check`: passed; only repository line-ending conversion warnings were
  reported.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors; refreshed
  `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`:
  passed with 0 failures. Both English and Simplified Chinese contain 3389 unique
  keyed entries.
- Targeted source scan across all seven issue-listed classes: no Chinese source
  literals remain.
- Targeted legacy scan: no `T(zh, en)`, `IsEnglishLanguage`, old `[DEV]` literal,
  hardcoded `材料：`, or player-facing read-model/command implementation text remains
  in the three previously unresolved classes.
- Source-key coverage scan across the issue-listed classes plus the adjacent cargo
  filter drawer: 102 referenced keys checked; 0 missing in English and 0 missing in
  Simplified Chinese.
- XML separator check: English material separator preserves comma plus trailing
  space; Simplified Chinese preserves the full-width comma.

## Surprises & Discoveries

- The cargo configuration portion of issue #1 was already fully migrated.
- The Medical Bay UI layer already has several admission keys that the Core
  admission read-model builder does not reuse.
- The Medical Bay builder's fallback exposes internal implementation wording such
  as read-model/command details to players; this pass replaces those lines with
  player-facing explanations while preserving the unavailable state.
- Existing Medical Bay UI translations covered common actions and labels, but the
  Core builder still needed focused keys for admission reasons, visitor/ally kinds,
  critical/stable triage, and carrier explanations.

## Decision Log

- Use Verse `Translate()` in Core/runtime/command code instead of referencing the
  UI-only `ShuttleUIText` helper.
- Treat punctuation in the construction material list as localizable because the
  appropriate separator differs between English and Simplified Chinese.
- Preserve internal stable mode/kind keys such as `SelfEnter`, `NeedsCarry`, and
  `NotReceivable`; only their displayed labels are localized.
- Reuse existing crew and Medical Bay keys for prisoner/slave/colonist,
  human/mechanoid/animal, common modes, and common unavailable states rather than
  duplicating them.
- Replace internal architectural tooltip wording with player-facing action
  explanations; do not remove or loosen the underlying admission gates.

## Outcome / Handoff

- Current state: complete. All seven classes named by issue #1 now avoid the
  reported player-visible hardcoded strings.
- What changed: construction material summaries, Medical Bay admission read models,
  and assembly construction DevMode guards now use keyed translations; internal
  Medical Bay implementation wording was replaced with player-facing text.
- What did not change: gameplay branches, command routing, construction accounting,
  Medical Bay eligibility/carrying behavior, UI layout, save/load, holder, cargo,
  launch, and arrival behavior.
- Verification: whitespace, targeted localization scans, Release build, XML/content
  validation, duplicate-key validation, and bilingual key coverage all passed.
- Remaining risk: translated text wrapping and tooltip length still need in-game
  visual confirmation.
