# Low-Risk Helper Split Phase 1 ExecPlan

## Goal

Move obvious repeated Shuttle Control V2 UI helper code and low-risk Surface
Shield visual helper code into focused helper classes without changing gameplay,
runtime state ownership, command routing, save keys, XML, shader behavior, or
visual tuning.

## Scope

This plan does:

- Add shared `Source/UI/V2/Common` helpers for formatting, localization,
  tooltip, panel chrome, and header status-card drawing.
- Delegate repeated helper bodies in `ShuttleControlCargoPage`,
  `ShuttleControlDefensePage`, `ShuttleControlExternalModulesPage`, and
  `ShuttleControlMedicalPage` to those helpers.
- Add `Source/Comps/ShieldVisual` helper classes for diagnostics, DevMode
  gizmo construction, hull geometry, mesh/material cache access, and hull alpha
  mask logic.
- Keep RimWorld lifecycle methods on `CompModularShuttleSurfaceShieldVisual`.

This plan does not:

- Refactor Habitat launch transfer, `ShuttleHolderLaunchTransferService`,
  `ShuttleController`, WeaponRuntime, cargo backends, or gameplay logic.
- Change public XML def names, translation keys, save keys, shader names,
  material property names, or visual tuning defaults.
- Rebalance shields, power, cargo, medical, weapons, or launch.

## Progress

- 2026-05-19: Started Phase 1 low-risk helper split.
- 2026-05-19: Added Shuttle Control V2 common formatter, localization,
  tooltip, page chrome, and status-card helpers. Delegated repeated helper
  bodies in Cargo, Defense, External Modules, and Medical pages while keeping
  the page draw flow intact.
- 2026-05-19: Added Surface Shield visual helper classes for mesh cache,
  material cache, hull alpha mask, hull geometry, active diagnostics/logging,
  and dev gizmo delegation. Kept RimWorld lifecycle methods on the ThingComp.
- 2026-05-19: Updated the old-style project file compile list for the new
  helper source files.
- 2026-05-19: Removed Surface Shield visual-only DevMode test/preview helpers,
  preview state fields, shader debug mode writes, forced idle/low-HP/break/sweep
  preview paths, and screenshot/material-cache QA hooks. Kept normal runtime
  hit pulses, fallback drawing, mesh/material/mask/geometry helpers, and
  diagnostics logs.
- 2026-05-19: Replaced the core Surface Shield fill gizmo with a single visual
  provider DevMode restore gizmo that calls the existing
  `CompModularShuttleCore -> ShuttleController -> ShuttleSurfaceShieldRuntimeService`
  fill path.
- 2026-05-19: Split Shuttle Control status-card shield modes into explicit
  aggregate semantics: any MaxHitPoints aggregation, header utility aggregation,
  and preferred Surface Shield selection.
- 2026-05-19: Final cleanup confirmed the old Surface Shield visual DevGizmos
  partial and compile include are gone, marked high-visibility XML fields as
  legacy ignored, and aligned status-card shield tooltip hit points with the
  selected shield aggregation mode.

## Verification

- 2026-05-19: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors. The Release build refreshed
  `Assemblies/CeleTech_Shuttle.dll`.
- 2026-05-19: Scope check confirmed changed source files are limited to
  Shuttle Control V2 pages/common helpers, Surface Shield visual partials/helpers,
  and the project file. No Habitat launch transfer, ShuttleController,
  ShuttleHolderLaunchTransferService, or WeaponRuntime source files were edited.
- 2026-05-19: Re-ran the same Release build after dev/test cleanup and status-card
  mode rename; build passed with 0 warnings and 0 errors.
- 2026-05-19: Verified deleted Surface Shield visual QA/preview method and field
  names no longer appear under `Source/Comps/ShieldVisual`.
- 2026-05-19: Verified the old DevGizmos filename and deleted visual QA method
  names no longer appear in source/project files, confirmed the visual dev gizmo
  provider only exposes `DEV: Restore Surface Shield`, and rebuilt Release with
  0 warnings and 0 errors.

## Decision Log

- Prefer delegation wrappers in the existing page/comp classes where that keeps
  call sites stable and makes the diff easy to review.
- Keep shared UI helpers narrow: only move repeated formatting, localization,
  tooltip, panel chrome, and generic status-card drawing. Leave page-specific
  business decisions in the pages.
- Use nested internal Surface Shield helper classes under the existing partial
  ThingComp to avoid widening many visual fields.
- `HullAlphaMaskCache` is internal only so split hull-mask/geometry helpers can
  share the same transient alpha cache without making it part of the public API.
- `SurfaceShieldVisualDevGizmoProvider` currently yields no additional gizmos,
  preserving the existing player/developer-visible behavior.
- Leave the large uncalled dev state-dump diagnostic methods on the diagnostics
  partial for now; moving those wholesale would enlarge this low-risk split
  without adding active runtime delegation.
- Remove the uncalled dev state-dump diagnostic methods during the dev/test
  cleanup because they depended on deleted preview state and had no remaining
  non-dev runtime call sites.
- Keep XML compatibility fields such as `devHighVisibilityMode` and
  `devHighVisibilityMultiplier` on the comp properties for now because this
  task explicitly avoids XML changes; the runtime visual branch that consumed
  them was removed with the DevMode high-visibility preview path.
- Move the only Surface Shield restore gizmo to the visual provider and make
  `CompModularShuttleCore.FillActiveSurfaceShieldForDev` internal so the visual
  provider can reuse the existing safe controller/runtime service path without
  writing visual-only fields.
- Keep `devHighVisibilityMode` and `devHighVisibilityMultiplier` as ignored
  legacy C# fields because existing XML still declares them; do not restore any
  high-visibility runtime branch.
- Make the status-card shield tooltip mode-aware by sharing the same current/max
  helper used to compute the shield meter value.

## Outcome

- Phase 1 low-risk helper split is complete. Runtime behavior was preserved by
  delegating through existing wrapper methods and avoiding gameplay, launch,
  controller, weapon, save-key, XML, shader, and tuning changes.
- Follow-up cleanup is complete. Surface Shield visual DevMode surface is now
  limited to restore/recharge through the existing debug runtime path, and
  status-card shield aggregation semantics are explicit at call sites.
- Final cleanup is complete. The old visual test partial is removed from disk
  and the project file, legacy XML knobs are documented as ignored, and the
  shared status-card shield tooltip now matches its selected aggregation mode.
