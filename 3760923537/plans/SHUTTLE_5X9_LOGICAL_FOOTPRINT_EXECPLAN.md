# Shuttle 5x9 Logical Footprint With 7x9 Visuals

## Purpose / Big Picture

Reduce the landed Kun Peng shuttle's permanent logical footprint from 7x9 to 5x9 while
preserving the current 7x9 artwork, landing gear, turret anchors, surface-shield hull, shadow,
and launch/landing animation scale.

The intended player-visible outcome is a shuttle that consumes two fewer map cells across its
short axis without visually shrinking. Landing must still reserve enough space for the full
7x9 sprite, and surface-shield hit effects must remain attached to the visible hull rather than
the narrower logical footprint.

## Scope

- Change `CT_ModularShuttleHost` logical `size` from `(7,9)` to `(5,9)`.
- Preserve the host, landing gear, incoming/leaving skyfaller, shadow, and UI artwork draw
  sizes at `(7,9)`.
- Preserve incoming and leaving skyfaller logical sizes at `(7,9)` so vanilla roof, shadow,
  impact, and skyfaller behavior retain the current animation footprint.
- Make modular-shuttle landing-cell search, bounds checking, obstacle acceptance, and plant
  clearing reserve at least the graphic draw footprint rather than only `ThingDef.Size`.
- Make surface-shield directional impact placement use the visible hull draw dimensions,
  including the host's current rotation.
- Rebuild the Release DLL and run content and diff validation.

## Non-Goals

- Do not rescale or edit any PNG texture.
- Do not move turret mounts, landing gear, interaction cells, module slots, or UI artwork.
- Do not change the 7x9 skyfaller animation size, shadow size, VFX anchors, timing curves, or
  movement curves.
- Do not make the visual overhang physically block map cells after the shuttle has landed.
- Do not redesign RimWorld selection, click detection, projectile collision, pathing, or
  building overlap rules for sprite overhangs.
- Do not change save schema, holder ownership, cargo transfer, launch transaction, arrival
  recovery, or world-target compatibility logic.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`

## Architecture Constraints

- Logical occupation remains a ThingDef concern. Visual scale remains a graphic/comp/skyfaller
  concern.
- Landing safety may read static graphic metadata, but it must not mutate shuttle state or
  take ownership of arrival/holder transactions.
- Landing clearance must be derived from existing Def metadata and must not introduce a
  second hard-coded 7x9 constant in C#.
- Surface-shield runtime state remains unchanged. Only the visual impact position projection
  may use graphic dimensions.
- Existing Flight VFX draw-size resolution and animation rendering paths are performance
  sensitive and must not be refactored for this change.
- Existing uncommitted arrival, Medical Bay, and target-option fixes must be preserved.

## Touched Files

- `Defs/Buildings/Buildings_ShuttleCore.xml`: change only the landed host logical size.
- `Source/World/ModularShuttleVisitSiteArrivalUtility.cs`: derive landing clearance from the
  larger of logical footprint and graphic draw size.
- `Source/Runtime/Modules/Shield/Surface/ShuttleSurfaceShieldRuntimeService.cs`: project
  directional shield impacts against the rotated visible hull dimensions.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output loaded by RimWorld.
- `plans/SHUTTLE_5X9_LOGICAL_FOOTPRINT_EXECPLAN.md`: execution record, verification,
  decisions, and handoff.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, XML keys, assembly/runtime state, or holder
records change. RimWorld saves the shuttle Def, position, and rotation rather than an
instance-specific copy of `ThingDef.Size`, so an existing landed shuttle should register with
the new 5x9 footprint after loading.

Both the old and new short-axis sizes are odd, so the shuttle's draw center should not acquire
a half-cell offset. Existing blueprints, frames, landed shuttles, and in-flight shuttles still
require manual verification because their map registration and transition states are owned by
RimWorld.

## Implementation Plan / Milestones

### Milestone 1: Split landed logical and visual footprint

- Change only `CT_ModularShuttleHost.size` to `(5,9)`.
- Confirm all host and skyfaller `drawSize`, skyfaller `size`, landing gear `drawSize`, and
  skyfaller `shadowSize` remain `(7,9)`.

### Milestone 2: Preserve full visual landing clearance

- Add a focused private resolver to `ModularShuttleVisitSiteArrivalUtility`.
- Resolve each clearance axis as the maximum of logical Def size and a positive graphic draw
  size rounded outward to full cells.
- Use that resolved size in landing acceptance, in-bounds fallback, and plant clearing.
- Preserve vanilla `ShuttleCanLandHere` acceptance for the 5x9 logical building, but require
  the full visual footprint to pass the modular shuttle's safety checks before accepting it.

### Milestone 3: Align surface-shield impacts

- Resolve visible hull dimensions from live graphic draw size, then Def graphic metadata, then
  logical Def size.
- Rotate the dimensions into world axes when the current graphic mesh requires it.
- Use those dimensions only for directional impact-point projection.

### Milestone 4: Validation and handoff

- Run whitespace, Release build, and content validation.
- Review the focused diff to confirm no animation scale, timing, or VFX code changed.
- Record automated results and the required in-game matrix.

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

Release packaging is not required for this local test build.

## Verification

- `git diff --check`: passed. Git reported only the repository's normal LF-to-CRLF
  working-copy warnings; no whitespace errors were found.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors. The build updated
  `Assemblies/CeleTech_Shuttle.dll`.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed with
  0 failures. XML parsing, Def identities, texture references, localization keys, required
  runtime assets, and Windows/macOS shader bundle metadata all passed.
- Release package creation and release-zip validation were not run because this is a local
  in-game test build.
- RimWorld in-game testing remains pending.

## Manual Test Matrix

- Build a new shuttle in all four rotations; confirm its occupied cells are 5x9 or 9x5 while
  the sprite remains the current size and stays centered.
- Load a save containing an existing landed shuttle; confirm map registration, selection,
  interaction cell, loading jobs, and module commands still work.
- Load a save containing a shuttle blueprint or construction frame; confirm construction can
  complete without stale 7x9 occupancy.
- Launch and land in all four rotations; confirm body, landing gear, turrets, shadow, flames,
  airflow, vapor, and deployment layers retain their current alignment.
- Attempt to land near walls, trees, roofs, and the map edge; confirm the full 7x9 visible
  footprint remains in bounds and is not allowed to overlap blocking structures.
- Fire at an active surface shield from both long-axis and short-axis directions; confirm hit
  effects appear on the visible hull boundary.
- Place structures in the two side rows freed by the 5x9 landed footprint; confirm the known
  visual-overhang tradeoff is acceptable and does not prevent shuttle interaction.

These scenarios require RimWorld and are not automated by the repository validation scripts.

## Progress

- [x] Current Def, landing, animation, VFX, turret, landing-gear, and shield size sources
  audited.
- [x] Milestone 1: 5x9 landed logical footprint implemented.
- [x] Milestone 2: 7x9 visual landing clearance implemented.
- [x] Milestone 3: surface-shield impact alignment implemented.
- [x] Milestone 4: automated validation completed.
- [ ] In-game manual matrix completed by the user.

## Surprises & Discoveries

- The Flight VFX resolver already prefers `Graphic.drawSize`, so retaining the skyfaller's
  7x9 graphic size preserves its anchor mapping without a VFX refactor.
- Turret mounts and landing gear use explicit artwork-relative offsets and draw sizes, so they
  should remain aligned when only logical occupation changes.
- Visit-site landing safety currently uses `shuttleDef.Size`, while the surface-shield impact
  projection has a separate logical-size fallback. Both need a narrow adjustment to avoid
  visible regressions.
- The existing landing target report returned immediately when vanilla accepted the logical
  footprint. With a smaller logical footprint, that early return would have bypassed the full
  sprite clearance check, so acceptance now requires both vanilla logical validity and modular
  visual safety.

## Decision Log

- Keep incoming/leaving skyfaller logical size at 7x9. The smaller footprint applies only
  after landing; animation-stage collision and roof behavior should remain unchanged.
- Derive landing clearance from graphic metadata rather than a C# 7x9 constant.
- Do not alter Flight VFX or turret rendering because both already use visual-space data and
  would gain no benefit from the footprint change.
- Accept that landed sprite overhang cells remain non-blocking. Giving them physical collision
  would recreate the original 7x9 map footprint and defeat the requested space reduction.

## Outcome / Handoff

- `CT_ModularShuttleHost` now occupies 5x9 cells when landed, while its body, landing gear,
  incoming/leaving skyfallers, shadows, turret anchors, and Flight VFX retain their existing
  7x9 visual-space definitions.
- Landing-cell search, targeting feedback, bounds fallback, and crushable-plant clearing now
  derive a clearance footprint from the larger of logical size and graphic draw size. For the
  current Kun Peng this preserves a 7x9 landing safety area without a C# size constant.
- Surface-shield directional hit positions now project against the current rotated graphic
  size, preventing the short-axis hit effect from moving inward with the 5x9 logical footprint.
- Unchanged: save schema, module topology, interaction-cell offset, cargo and holder state,
  launch transaction, arrival recovery, animation curves, VFX code, textures, and skyfaller
  Def sizes.
- Verification: Release build, content validation, and diff hygiene passed.
- Remaining risk: RimWorld must confirm existing-save registration, blueprint/frame behavior,
  four rotations, visual overhang tolerance, near-obstacle landing, and shield-hit alignment.
