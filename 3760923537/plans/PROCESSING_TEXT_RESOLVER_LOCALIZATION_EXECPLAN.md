# Processing Text Resolver Localization

## Purpose / Big Picture

The Processing page still shows English in Chinese UI because display text is resolved in several places: Processing page builders, read models, runtime summaries, and Def labels. This task centralizes Processing page display text in a lightweight resolver, removes hard-coded English fallbacks, and fixes Processing-specific Chinese DefInjected labels that currently keep recipe/module/product names in English.

## Scope

- Add a small Processing display text resolver for workbench, recipe, status, production mode, availability, and known fallback summary text.
- Route Processing page model builders through that resolver.
- Replace the hard-coded read-model fallback `Cargo inventory unavailable` with a translation key result.
- Fix Processing-related Chinese DefInjected labels for shuttle ammo ThingDefs and shuttle ammo RecipeDefs.
- Update explicit compile includes for new `.cs` files.

## Non-Goals

- Do not change runtime state buckets, Scribe labels, cargo transfer, holder transfer, launch, rollback, or recovery behavior.
- Do not change command routing or let UI mutate runtime/cargo internals.
- Do not redesign the Processing page layout in this task.
- Do not introduce a broad shared localization superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Current Processing V3 source under `Source/UI/ShuttleControl/Pages/Processing/`

## Architecture Constraints

- UI continues to read through read models and write through command/action interfaces only.
- Resolver is presentation-only; it must not own runtime policy or mutate state.
- Def lookup must stay narrow and direct; no per-frame DefDatabase scans or broad file parsing.
- Save/load structure and runtime truth remain unchanged.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingDisplayTextResolver.cs`: new lightweight resolver.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingText.cs`: delegate Processing summaries to resolver.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingMetricModelBuilder.cs`: use resolver for metric fallback/status values.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingBillModelBuilder.cs`: use resolver for recipe labels, status labels, ingredient labels, and policy progress text.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingRecipeModelBuilder.cs`: use resolver for labels, availability, products, ingredient text, and translated tooltip fragments.
- `Source/UI/ShuttleControl/Pages/Processing/V3ProcessingWorkbenchModelBuilder.cs`: use resolver for module/workbench labels, mode/status labels, and summaries.
- `Source/Presentation/ShuttleAutoWorkTableReadModelBuilder.cs`: remove hard-coded English fallback.
- `Languages/ChineseSimplified/DefInjected/RecipeDef/CeleTech_Shuttle_Ammo.xml`: localize shuttle ammo recipe labels/job strings.
- `Languages/ChineseSimplified/DefInjected/ThingDef/CeleTech_Shuttle.xml`: localize shuttle ammo ThingDefs used by Processing product summaries.
- `Source/CMC_Shuttle_Extension.csproj`: add explicit compile include.

## Migration / Save-Load Risk

No save/load risk. This task changes display text resolution and language XML only. It does not add or rename persisted fields, Def names, Scribe labels, runtime state buckets, holder records, world objects, or skyfaller payload data.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add `V3ProcessingDisplayTextResolver` with direct Def lookups and status/key mapping.
- Verification: Build compiles; no broad runtime dependencies added.

### Milestone 2

- Action: Replace scattered Processing builder label/status methods with resolver calls.
- Verification: `rg` confirms the hard-coded English fallback is gone and key Processing builders use resolver paths.

### Milestone 3

- Action: Fix Processing-specific Chinese DefInjected labels and ensure English keys remain intact.
- Verification: XML remains well-formed by content validation or build-adjacent checks.

### Milestone 4

- Action: Update csproj and run validation.
- Verification: `git diff --check` and Release build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Audited Processing page text sources.
- [x] Added resolver.
- [x] Routed Processing builders through resolver.
- [x] Fixed Processing Chinese DefInjected text for shuttle ammo recipes/products.
- [x] Ran validation.

## Surprises & Discoveries

- `ShuttleAutoWorkTableReadModelBuilder` contains a direct English fallback: `Cargo inventory unavailable`.
- Shuttle ammo recipe Chinese DefInjected text is still English, so Processing recipe cards can show English recipe names.
- PowerShell `Get-Content` renders some UTF-8 Chinese DefInjected files as mojibake when they lack a BOM, even when XML validation and Git diff show the file is otherwise valid. `ShuttleAutoWorkTableModuleDef/CeleTech_Shuttle.xml` had no actual content diff in this task.

## Decision Log

- Keep the resolver Processing-scoped instead of adding a shared superclass. The current problem is page-specific text normalization, not a new cross-page architecture.
- Resolve Def labels through direct `DefDatabase.GetNamedSilentFail` calls only; no scans or per-frame file parsing.
- Preserve optional reason/summary fields as `null` in the UI model until display time; converting them to `-` too early would suppress fallback copy.

## Outcome / Handoff

- Current state: Processing page display text now flows through `V3ProcessingDisplayTextResolver` for recipe/module/workbench labels, status labels, production modes, availability labels, product summaries, and known runtime fallback strings.
- Verification: `git diff --check`, Release build, and `tools\Test-ShuttleModContent.ps1` all passed.
- Next step: Manual in-game Chinese-language smoke test of the Processing page with an auto worktable module and shuttle ammo recipes installed.
