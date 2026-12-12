# Boot Hint Static Text

## Purpose / Big Picture

Replace the first-use shuttle control boot animation's old rotating tutorial tips with one fixed, localized performance hint. The hint should remain readable, use only a mild alpha pulse when effects are enabled, and stay static when performance-oriented visual settings are active.

## Scope

- Replace the first-boot bottom tutorial-tip cycling logic with one fixed translated hint.
- Add English and Simplified Chinese keyed translations for the new hint.
- Preserve the existing boot backdrop, logo, title, self-check steps, progress bar, and system update step animation.
- Keep old tutorial tip translation keys in place for compatibility with language files.

## Non-Goals

- Do not change the independent tutorial overlay system or its content.
- Do not change settings page behavior or persisted settings.
- Do not change cargo, holder transfer, launch, rollback, recovery, save/load, bridges, commands, or read-model boundaries.
- Do not remove old translation keys just because the first-boot hint no longer uses them.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`

## Architecture Constraints

- This is UI rendering and localization only.
- UI must not write `AssemblyState`, `ShuttleProfile`, `RuntimeState`, cargo backends, holder internals, or bridge state.
- No profile rebuild, runtime state, save/load, launch transaction, or third-party API behavior may change.

## Touched Files

- `Source/UI/V2/ShuttleControlV2AnimationUtility.cs`: replace first-boot bottom rotating tip rendering with a fixed localized hint and subdued alpha pulse.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add English hint key.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add Simplified Chinese hint key.
- `plans/BOOT_HINT_STATIC_EXECPLAN.md`: execution record for this task.

## Migration / Save-Load Risk

No save/load risk. The task does not add or rename Scribe labels, persisted fields, Def names, saved holder records, runtime state buckets, world object data, or skyfaller payload data. It adds a non-persisted UI translation key only.

## Implementation Plan / Milestones

1. Locate old tip cycling:
   - Target: `ShuttleControlV2AnimationUtility.cs`.
   - Behavior: confirm `FirstBootTipKeys`, `FirstBootTipDurations`, and `GetFirstBootTipKey` are the rotating tutorial-tip path.
   - Verification: targeted search.
2. Replace bottom hint rendering:
   - Target: `ShuttleControlV2AnimationUtility.cs`.
   - Behavior: draw `CT_ShuttleControlV2_BootHint_DisableExtraEffects` in the existing bottom tip area, allow up to two lines, and pulse alpha between about `0.72` and `1.00` only when related effects are enabled.
   - Prohibited: changing independent tutorials, self-check steps, settings logic, or boot flow structure.
   - Verification: compile.
3. Add localization:
   - Targets: English and Simplified Chinese keyed XML.
   - Behavior: add the requested translations without deleting old first-boot tip keys.
   - Verification: content validation if feasible, plus build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation is optional for this UI-only localization change; run if the build or diff suggests XML issues.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [completed] Located the old first-boot rotating tutorial tip implementation in `ShuttleControlV2AnimationUtility.cs`.
- [completed] Replaced rotating tip logic with a fixed translated boot hint.
- [completed] Added English and Simplified Chinese translations.
- [completed] `git diff --check` passed with only existing line-ending warnings.
- [completed] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- [completed] `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.

## Surprises & Discoveries

- The old bottom first-boot text is implemented as `FirstBootTipKeys`, `FirstBootTipDurations`, and `GetFirstBootTipKey`; the independent tutorial overlay lives under `Source/UI/V2/Tutorial` and is not involved.
- The power-saving preset disables window animations and system update animations while lowering visual quality, so the hint pulse should be gated by effective visual settings instead of running unconditionally.

## Decision Log

- Keep the old first-boot tutorial tip translation keys in place. Removing them is unnecessary and could disturb existing language packs.
- Treat `Minimal` and `Performance` visual quality as low-effect modes for this hint, so it renders statically when players choose reduced visual overhead.
- Do not change the existing animation bypass policy. This task only changes the bottom hint rendering when the boot/self-check view is drawn.

## Outcome / Handoff

The first-boot bottom tutorial-tip cycling path now draws one translated boot hint from `CT_ShuttleControlV2_BootHint_DisableExtraEffects`. The old three first-boot tutorial tip keys remain in the language files but are no longer used by this boot hint area. The hint uses a subtle alpha pulse from about `0.72` to `1.00` when visual effects are enabled, and falls back to a static alpha when window animations, system update animations, or low visual quality modes indicate reduced effects.

No tutorial overlay, settings page logic, save/load, cargo, holder transfer, launch, bridge, command, or runtime-state behavior changed. Verification passed via diff check, Release build, and content validation.
