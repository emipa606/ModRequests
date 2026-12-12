# Damage Classification Infrastructure Refactor

## Purpose / Big Picture

Centralize shuttle damage classification, defense UI labels/tooltips, and small UI style constants that are currently scattered across hull armor, surface shield, and combat tuning UI code. The expected outcome is maintainable taxonomy infrastructure for the later shield/armor settings structure correction without changing gameplay, balance, save/load data, or UI behavior.

## Scope

- Add a shared shuttle damage classification utility and result type.
- Migrate hull damage multiplier selection to the shared classification result.
- Migrate surface shield damage gating and damage multiplier selection to the shared classification result.
- Add shared UI text/tooltips/status/color/metric helper infrastructure where it directly removes existing duplication.
- Add setting descriptor infrastructure for combat tuning rows so labels/tooltips/ranges are no longer hand-coded in the dialog.
- Keep current player-visible behavior and tuning values unchanged.
- Keep existing localization keys and save keys unchanged.

## Non-Goals

- No gameplay balance changes.
- No shield interception, recharge, hull formula, weapon, cargo, launch, holder transfer, or rollback behavior changes.
- No save/load field renames, Scribe key changes, DefName changes, or XML schema changes.
- No broad UI redesign or layout rewrite.
- No third-party API expansion.
- No cleanup of unrelated non-damage `defName` comparisons.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`

## Architecture Constraints

- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` boundaries remain unchanged.
- Damage taxonomy is not persisted and does not enter save/load data.
- Runtime systems remain owners of their runtime state buckets.
- UI continues to read through read models and issue commands/services for writes.
- Vanilla-specific damage logic is isolated inside the classification utility.
- Bridges remain adapter-only and are not touched.
- Cargo, holder transfer, launch, rollback, restore, and recovery logic are not touched.

## Touched Files

- `Source/Runtime/Damage/ShuttleDamageCategory.cs`: new system-level category enum.
- `Source/Runtime/Damage/ShuttleDamageClassification.cs`: new classification result value.
- `Source/Runtime/Damage/DamageClassificationUtility.cs`: new centralized classifier and dev formatter.
- `Source/Runtime/Modules/Hull/ShuttleHullIntegrityService.cs`: use shared classifier for hull multiplier selection.
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeService.cs`: use shared classifier for surface shield gating/multipliers/results.
- `Source/UI/V2/ShuttleUiText.cs`: shared status/category key helpers.
- `Source/UI/V2/ShuttleDefenseTooltips.cs`: shared defense tooltip composition.
- `Source/UI/V2/ShuttleUiColors.cs`: shared aliases for defense/UI color semantics.
- `Source/UI/V2/ShuttleUiMetrics.cs`: shared UI metric constants for touched controls.
- `Source/UI/V2/DefensePage/ShuttleDefenseStatusFormatter.cs`: use shared UI constants and helpers.
- `Source/UI/V2/ShuttleDefensePageReadModelBuilder.cs`: use shared tooltip/status helpers where behavior is unchanged.
- `Source/UI/V2/Dialog_ShuttleCombatTuningSettings.cs`: use combat setting descriptors and shared metrics.
- `Source/UI/V2/CombatTuning/DefenseSettingDefinition.cs`: setting row descriptor.
- `Source/UI/V2/CombatTuning/CombatTuningCategoryDefinition.cs`: category descriptor.
- `Source/UI/V2/CombatTuning/CombatTuningSettingDefinitions.cs`: descriptor catalog for current combat tuning rows.
- `Source/UI/V2/ShuttleControlV2LayoutUtility.cs`: use shared button hover/border constants.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new `.cs` files.
- `plans/DAMAGE_CLASSIFICATION_INFRASTRUCTURE_EXECPLAN.md`: living execution record.

## Migration / Save-Load Risk

No save/load risk is intended. New damage category enum and classification structs are transient runtime/UI infrastructure only. Existing `ShuttleCombatTuningSettings` fields and Scribe labels remain unchanged. Existing XML Def names and localization keys remain unchanged.

## Implementation Plan / Milestones

### Milestone 1: Shared Damage Classification

- Action: Add enum, classification struct, classifier, and dev formatter.
- Behavior: Match current effective behavior as closely as possible, except remove the misleading `Melee` fallback by representing fallback as `Direct`.
- Verification: `rg` confirms `DamageDefOf` and `armorCategory` are no longer used in hull/surface shield services.

### Milestone 2: Runtime Service Migration

- Action: Migrate hull multiplier selection and surface shield damage gating/multiplier selection.
- Behavior: EMP remains highest priority; explosion remains hull explosion; Sharp/Blunt/Heat remain hull categories; surface shield uses existing def booleans with projectile/direct mapping preserving old melee fallback behavior through the existing melee absorption flag.
- Verification: build and targeted code inspection.

### Milestone 3: UI Text/Tooltip/Metric Infrastructure

- Action: Add small UI text, tooltip, color, and metrics helpers. Migrate defense status/tooltip duplication and combat setting rows.
- Behavior: Existing localization keys, tooltip text, dimensions, min/max/step values, and visual colors remain unchanged.
- Verification: build and `git diff --check`.

### Milestone 4: Project Includes and Documentation

- Action: Update `.csproj` explicit compile includes and this ExecPlan.
- Behavior: No runtime behavior change.
- Verification: `git diff --check` and release build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation is not required for this source-only refactor unless build output or localization/XML files change unexpectedly.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Initial audit completed.
- [x] Shared damage classification added.
- [x] Hull and surface shield migrated.
- [x] UI text/tooltip/metric/settings descriptors added and adopted.
- [x] Project includes updated.
- [x] Validation run.

## Surprises & Discoveries

- Damage taxonomy is concentrated in two runtime services: hull and surface shield.
- Surface shield currently uses `Melee` as the fallback category for every non-EMP, non-fire, non-explosive, non-ranged damage. The refactor must preserve behavior while removing that semantic leak from callers.
- Several non-damage `defName` comparisons exist for recipes, ammo, module install matching, medicine categories, and arrival host lookup. They are outside this damage taxonomy scope.
- The working tree already had unrelated user changes before this task; those changes must be preserved.
- Release build accepts `public readonly struct ShuttleDamageClassification` with the current compiler.
- `absorbsMeleeDamage` remains as an existing XML/config compatibility field, but callers now reach it through `SurfaceCategory.Direct` rather than a `Melee` fallback string.

## Decision Log

- Keep vanilla-specific damage checks inside `DamageClassificationUtility` rather than exposing `DamageDefOf`, `isExplosive`, `isRanged`, or `armorCategory` to services/UI.
- Keep combat tuning save fields and localization keys unchanged; use descriptors only to centralize UI metadata.
- Do not introduce localization key churn in this pass because the existing keys are already present and player-visible behavior must remain stable.
- Preserve surface shield's old fallback absorption behavior by mapping `Direct` to the existing melee absorption XML flag while removing `Melee` from the classification vocabulary.
- Keep `DamageDefOf`, `isExplosive`, `isRanged`, `armorCategory`, and damage `defName` inspection inside `DamageClassificationUtility`; searches confirmed hull/surface services no longer contain those direct checks.

## Outcome / Handoff

- Current state: shared damage classification infrastructure and focused UI descriptor/tooltip/style helpers are implemented.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors. `git diff --check` passed; it emitted existing line-ending warnings only.
- Next step: a later settings-structure correction can move combat tuning persistence/UI grouping behind stronger domain descriptors without changing current Scribe labels.
