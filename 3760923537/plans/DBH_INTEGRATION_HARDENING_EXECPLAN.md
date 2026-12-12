# Dubs Bad Hygiene Integration Hardening

Status: 2026-08-01 corrective implementation and automated verification complete. In-game DBH,
hidden-pipe, and sticker/decal test cases remain open in the manual matrix.

## Purpose / Player Feedback

Revisit the full Dubs Bad Hygiene integration after player feedback and verify the complete
pipe, occupant, resource, and UI loop in a minimal RimWorld 1.6 test environment.

Known feedback to preserve:

- Steam Workshop comment: the shuttle hygiene module appears unable to connect to Dubs Bad
  Hygiene pipes. The current implementation has no DBH pipe overlay, so an invisible but valid
  adjacency rule can be mistaken for no connection.
- Prison Cell prisoners were reported unable to use the onboard toilet.
- Medical Bay patients were reported unable to use the onboard toilet.
- Prisoner servicing depends on DBH actually creating the prisoner's Bladder/Hygiene needs;
  this integration must not invent those needs when DBH's prisoner options are disabled.

Source page:

- `https://steamcommunity.com/sharedfiles/filedetails/comments/3760923537`

## Scope

- Refresh DBH's dirty pipe grid before connection lookup.
- Resolve DBH's unified hygiene plumbing network by the pipe type DBH actually assigns to
  `sewagePipeStuff` and `sewagePipeHidden`, then call the network's own water/sewage operations.
- Preserve a reflection-backed soft dependency and add precise connection diagnostics/player
  guidance without registering the shuttle as a DBH pipe building.
- Service existing DBH Hygiene and Bladder needs through DBH's own `clean(float)` and `dump()`
  methods when available, with a safe base-Need fallback for compatible versions.
- Keep Prison Cell pawns ticking while holder-contained, matching the established Habitat and
  Medical Bay holder behavior.
- Report missing prisoner/patient DBH needs as configuration/exemption information rather than
  claiming that no occupant needs service.
- Audit and bound the runtime cost of held-prisoner ticking, occupant service, and pipe-network
  pipe discovery. Remove avoidable repeated reflection/metadata work and add opt-in developer
  timing for the low-frequency DBH paths.
- Allow modular-shuttle landing over non-edifice infrastructure and decal-like overlays only
  when the underlying Thing is passable, does not explicitly block skyfallers, and will not be
  wiped by the shuttle Def's actual `GenSpawn` coexistence rules.

## Non-Goals

- Do not add DBH comps to the shuttle Def or register the shuttle into DBH's pipe topology.
- Do not hard-code DBH or a sticker mod's Def names into core landing policy.
- Do not create Hygiene/Bladder needs or change DBH global settings.
- Do not move, spawn, despawn, eject, or re-parent any occupant.
- Do not change cargo, launch transactions, holder-transfer, rollback, arrival payload, or
  recovery code. Only modular-shuttle landing-cell acceptance is in scope.
- Do not add thirst service or merge Bad Hygiene Lite with full DBH pipe behavior.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/Integrations/AdditionalModuleDocs/DBHIntegrationPlan.md`
- This ExecPlan

Inspected compatibility source:

- `Dubs-Bad-Hygiene-3.0.2436/1.6/Source/BadHygiene/BadHygiene/HygienePipeMapComp.cs`
- `Dubs-Bad-Hygiene-3.0.2436/1.6/Source/BadHygiene/BadHygiene/PlumbingNet.cs`
- `Dubs-Bad-Hygiene-3.0.2436/1.6/Source/BadHygiene/BadHygiene/CompPipe.cs`
- `Dubs-Bad-Hygiene-3.0.2436/1.6/Source/BadHygiene/BadHygiene/NeedsUtil.cs`
- `Dubs-Bad-Hygiene-3.0.2436/1.6/Source/BadHygiene/BadHygiene/Need_Hygiene.cs`
- `Dubs-Bad-Hygiene-3.0.2436/1.6/Source/BadHygiene/BadHygiene/Need_Bladder.cs`

## Current Baseline

- `DBHOccupantServicePolicy` explicitly permits `Habitat`, `MedicalPatient`, and `Prisoner`
  holder roles.
- Occupants are serviced in place through the public external occupant read API. They should
  not need to leave and re-enter the shuttle.
- `DBHModuleRuntime` only changes DBH needs that already exist on the pawn.
- `DBHPipeBridge` searches shuttle occupied/adjacent cells and uses reflected DBH
  `PlumbingNet.PullWater` / `PushSewage` calls.
- The 2026-07 independent-network change currently looks for refill through `PipeType.Water`,
  but the supported DBH package gives all hygiene plumbing a `CompPipe` with
  `<mode>Sewage</mode>`. This makes a valid plumbing network invisible to the refill lookup.
- RimWorld's shuttle landing helper rejects every Building except power conduits. DBH plumbing
  is authored as a standable, non-edifice Building with `canLandGravshipOn=true`, so the current
  rule rejects it before arrival despite it being safe to coexist with the landed host.
- Pipe connection and resource activity have status text and DevMode diagnostics, but there is
  no DBH pipe overlay on the shuttle footprint.
- The earlier implementation plan passed compilation/content validation, but its DBH in-game
  test matrix was not run. Therefore these reports remain verification debt.

## Required Investigation

1. Reproduce full-DBH pipe connection with a minimal load order and the exact supported DBH
   1.6 build. Test pipes under the shuttle footprint and on every adjacent edge/corner.
2. Verify the bridge resolves the correct `PlumbingNet`, clean water is actually deducted from
   DBH storage, sewage is accepted only by a working sewage facility, and save/load does not
   duplicate or erase liquid state.
3. Decide the player-facing connection UX. At minimum, provide an explicit placement hint and
   a clear connected/not-connected reason. Evaluate a DBH-compatible pipe overlay only if it
   can be implemented without registering the shuttle as a fake DBH building.
4. Test Habitat colonists, Prison Cell prisoners, and Medical Bay patients while holder-
   contained. Confirm no exit/re-entry is needed and no pawn is moved between holders.
5. For prisoners, test all combinations of DBH's prisoner Bladder/Hygiene settings. Missing
   needs must produce a clear configuration explanation rather than a false module failure.
6. Test empty water, insufficient water, full septic tank, disconnected pipe, connected pipe
   without drawable water, and connected pipe without a sewage outlet.
7. Test full DBH and Bad Hygiene Lite separately. Lite must remain abstract and must not expose
   pipe, water, sewage, or tank behavior.
8. Profile the service interval and pipe lookup before considering broader searches or visual
   overlays.

## Architecture Constraints

- Keep DBH as a soft/reflection-backed integration assembly.
- Do not create DBH needs, mutate DBH global settings, or classify unrelated cargo pawns as
  hygiene occupants.
- Do not move, spawn, despawn, eject, or re-parent Habitat, Medical Bay, or Prison Cell pawns.
- Keep water/sewage state in the integration runtime bucket; it is not cargo or profile truth.
- Keep pipe adaptation in the bridge and service policy/orchestration in focused runtime
  classes. Do not create a broad compatibility superclass.
- Any holder or launch-transfer change requires a separate holder-transfer ExecPlan.

## Touched Files

Expected implementation files:

- `Source/Integrations/Compatibility/DubsBadHygiene/DBHPipeBridge.cs`: unified hygiene-plumbing
  discovery, grid refresh, resource routing, and diagnostics.
- `Source/Integrations/Compatibility/DubsBadHygiene/DBHReflectionBridge.cs`: DBH need-method
  adaptation without a hard assembly dependency.
- `Source/Integrations/Compatibility/DubsBadHygiene/DBHModuleRuntime.cs`: role/missing-need
  service result handling.
- `Source/Comps/PrisonCell/CompShuttlePrisonCellOccupancy.Tick.cs`: focused held-prisoner tick
  behavior.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for the existing Prison Cell
  partial and the two new landing compatibility files.
- `Source/Integrations/Compatibility/DubsBadHygiene/DBHModuleUIDrawer.cs`: separate water/sewage
  connection display and connection guidance if required by the final patch.
- `Source/World/ModularShuttleLandingCompatibilityPolicy.cs`: focused classification of
  passable, non-wiped overlay Things that may safely remain beneath a landed shuttle.
- `Source/Patches/RoyalTitlePermitWorker_ModularShuttleLandingPatches.cs`: narrow Harmony postfix
  so vanilla's internal `DropShuttle` recheck uses the same modular-shuttle compatibility rule.
- `Source/World/ModularShuttleVisitSiteArrivalUtility.cs`: reuse the focused overlay policy in
  the existing crushable-plant landing path.
- `Languages/English/Keyed/CT_Shuttle_Integrations.xml`: English status/guidance text.
- `Languages/ChineseSimplified/Keyed/CT_Shuttle_Integrations.xml`: matching Chinese text.
- `Docs/Integrations/AdditionalModuleDocs/DBHIntegrationPlan.md`: document DBH's unified hygiene
  plumbing semantics.
- `Docs/04_TASK_BOARD.md`: final T11 state.
- This ExecPlan: progress, verification, decisions, and outcome.

## Migration / Save-Load Risk

No Scribe label, Def name, holder record, launch payload, or durable topology change is planned.
Existing runtime dictionary keys remain authoritative; new diagnostics should be derived or use
existing state keys where possible. The Prison Cell holder itself is unchanged; only contained
Pawn ticking is added. Save/load smoke testing is still required because holder-contained needs
are persisted by the Pawn.

## Implementation Plan / Milestones

### Milestone 1: Pipe topology correctness

- Refresh the DBH pipe grid through its public `RegenPipeGrids()` method before reading it.
- Locate the unified hygiene `PlumbingNet` through the `PipeType.Sewage` grid used by DBH's
  shipped plumbing Defs.
- Call both `PullWater` and `PushSewage` on that net, while reporting each operation's external
  resource/facility failure independently.

### Milestone 2: Holder occupant service correctness

- Tick held Prison Cell pawns without moving them.
- Prefer DBH `Need_Hygiene.clean(float)` / `Need_Bladder.dump()` so DBH's own activity markers
  remain coherent.
- Keep direct bounded Need mutation only as a compatibility fallback.
- Distinguish absent DBH needs from an occupant that simply does not need service yet.

### Milestone 3: Player-facing clarity

- Show water-draw and sewage-discharge availability separately even though they use one physical
  plumbing network.
- Explain that normal or hidden DBH plumbing may run beneath any shuttle occupied cell or
  immediately beside the hull.
- Keep developer reflection details out of normal player text.

### Milestone 4: Verification and handoff

- Run whitespace, Release build, and content validation.
- Review only task-owned diffs because the worktree contains unrelated ongoing cargo/worktable
  changes.
- Update this plan and T11 without claiming in-game verification that was not performed.

### Milestone 5: Performance audit and instrumentation

- Keep the required Prison Cell `ThingOwner.DoTick()` path O(held prisoners), with an empty-holder
  fast path and no map/world scan.
- Stop rebuilding immutable runtime labels/binding diagnostics on every 60-tick runtime callback.
- Resolve the DBH pipe map component once per plumbing lookup and suppress repeated grid
  regeneration requests within the same map tick.
- Time pipe-bridge work and occupant-service work only while developer mode is enabled. Keep
  normal-play timing overhead to one low-frequency branch and expose rolling average/peak/sample
  values in the DBH developer panel.

### Milestone 6: Correct supported DBH plumbing semantics and landing coexistence

- Treat DBH 3.0.2436's `PipeType.Sewage` network as its unified hygiene plumbing connection;
  do not invent a separate `PipeType.Water` requirement that its shipped plumbing Defs never
  create.
- Preserve the water/sewage operation results separately: a connected plumbing net can still
  have no drawable water or no unblocked sewage handler.
- Relax landing only for non-edifice/passable Things that do not explicitly block skyfallers
  and for which `GenSpawn.SpawningWipes(shuttleDef, thing.def, false)` is false.
- Patch only modular-shuttle landing reports so vanilla `DropShuttle` cannot relocate after the
  custom targeter accepted an overlay-safe cell.
- Do not despawn, destroy, move, or recreate third-party pipes/decals during landing.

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

Packaging is not required for this implementation pass unless the user asks for an internal
release handoff.

## Manual Test Matrix

- Build one DBH hygiene plumbing network with a working tank and confirm clean water refills.
- Add an unblocked sewage handler to that plumbing network and confirm sewage drains.
- Place a new pipe after the shuttle/module already exists and confirm the next check sees it.
- Test both `sewagePipeStuff` and `sewagePipeHidden` beneath the occupied footprint and in the
  immediately adjacent ring; confirm refill draws from a connected DBH water tower.
- Place normal/hidden DBH plumbing before landing; confirm the landing target is accepted, the
  pipe remains spawned after landing, and refill still works.
- Place a passable decal/sticker beneath the landing footprint; confirm it does not block or get
  destroyed. Confirm walls, doors, impassable buildings, pawns, skyfallers, and Things with
  `preventSkyfallersLandingOn` still reject the landing cell.
- Test no water tower, insufficient stored water, no sewage handler, and blocked sewage handler.
- Admit a prisoner with both DBH prisoner needs enabled; confirm needs tick and toilet/hygiene
  service occurs without leaving the holder.
- Disable each DBH prisoner need option in turn; confirm no need is created and the shuttle gives
  a configuration/exemption explanation without creating it.
- Admit colonist, guest/friendly, and downed patients to the Medical Bay; confirm existing needs
  are serviced in place and base-use policy affects player colonists only.
- Save/load with a prisoner and patient held; confirm no Pawn duplication/loss and need levels
  continue from the saved values.
- Smoke-test launch/arrival only to confirm this task did not alter holder transfer behavior.

## Progress

- [x] Read architecture/control documents and the existing DBH integration plan.
- [x] Inspect DBH 3.0.2436 pipe networks, need methods, and prisoner setting conditions.
- [x] Identify shared-network routing, dirty-grid lookup, and Prison Cell Pawn-tick gaps.
- [x] Implement Milestones 1-3.
- [x] Run automated verification and review task-owned diffs.
- [x] Record automated verification and the remaining manual-test status.
- [x] Complete the performance audit, low-frequency instrumentation, and post-change validation.
- [x] Reinspect the exact supported DBH 3.0.2436 plumbing Defs and pipe-grid source after the
  refill/landing reports.
- [x] Implement and validate Milestone 6.
- [ ] Complete the in-game DBH manual test matrix.

## Surprises & Discoveries

- Correction (2026-08-01): although DBH's enum contains both `Water` and `Sewage`, its shipped
  1.6 hygiene plumbing, fixtures, water towers, pumps, and sewage handlers all use
  `CompProperties_Pipe` with `<mode>Sewage</mode>`. That one `PlumbingNet` owns both
  `WaterTowers` and `Sewers`, and exposes both `PullWater` and `PushSewage`. Splitting lookup by
  enum value caused the reported refill regression.
- `HygienePipeMapComp.RegisterPipe` marks a grid dirty; `CompPipe.pipeNet` forces regeneration,
  but a reflection-only grid lookup did not. A newly laid pipe could therefore remain invisible
  to the shuttle lookup until another DBH path regenerated it.
- Habitat and Medical Bay explicitly call `ThingOwner.DoTick()` for contained pawns. Prison Cell
  did not, so held prisoners did not follow the same need-tick contract.
- DBH exposes public `clean(float)` and `dump()` need methods; the previous bridge changed
  `Need.CurLevel` directly and skipped DBH's recent-use markers.
- The previous normal UI inferred a connected state with the English-only expression
  `pipeBridgeMode.Contains("Connected")`; translated bridge-mode text could therefore appear
  disconnected even when the stored connection state was true.
- The external runtime callback runs every 60 ticks, while DBH occupant service and automatic
  pipe checks run every 600 ticks. Immutable translated labels and binding diagnostics were
  unnecessarily rebuilt on every 60-tick callback (1,000 times per in-game day per module).
- The shuttle footprint is 7x9: 63 occupied cells plus 36 immediately adjacent cells. With the
  configured radius of one, a disconnected unified-plumbing check is bounded at 99 authoritative
  `ZoneAt` reads every 600 ticks. The former ThingComp fallback could repeat the same cell walk
  when the authoritative DBH map component had already reported no connection.
- The Prison Cell capacity is eight. Its required holder tick is O(held prisoners), has a
  constant-time empty-holder return, and performs no map, world, Def, or pipe scan.
- DBH's normal and hidden plumbing inherit `isEdifice=false`, `passability=Standable`, and
  `canLandGravshipOn=true`. The blocker is RimWorld's shuttle-specific blanket Building check,
  not DBH's own placement intent.

## Decision Log

- 2026-07-22: Keep the shuttle outside DBH pipe topology. Adding `CompPipe` would make DBH treat
  the whole hull as a real pipe building and introduces spawn/despawn/launch cleanup risk.
- 2026-08-01: Supersede the 2026-07-22 independent-pipe-type decision. Use DBH's unified
  `PipeType.Sewage` hygiene plumbing connection for both operations, while keeping operation
  success/failure separate (`PullWater` can lack storage; `PushSewage` can lack a handler).
- 2026-07-22: Do not create missing prisoner or patient needs. Surface a DBH
  settings/exemptions explanation instead.
- 2026-07-22: Add Prison Cell Pawn ticking in a focused partial class rather than enlarging the
  occupancy owner class.
- 2026-07-22: Drive player-facing network status from the stored water/sewage booleans, never
  by searching translated display text.
- 2026-07-22: Keep DBH performance metrics fixed-size and session-only. Take timestamps only in
  developer mode and only for the 600-tick pipe/service paths; do not add persisted metric keys,
  per-module dictionaries, or normal-play logging.
- 2026-07-22: When DBH's authoritative `HygienePipeMapComp` path is available, do not repeat a
  disconnected lookup by scanning every ThingComp. Retain ThingComp lookup only as a version-
  compatibility fallback when the map-component path is unavailable.
- 2026-08-01: Landing compatibility is Def-behavior based, not mod-name based. Only preserve
  overlay Things that are passable, non-edifice, do not explicitly block skyfallers, and are
  not wiped by the shuttle's spawn coexistence rules.

## Acceptance Matrix

- Adjacent valid DBH pipe: connection is understandable in UI and refill/drain work.
- Normal or hidden DBH plumbing under the footprint: landing is accepted, the pipe is preserved,
  and the same plumbing net is visible to refill/drain lookup.
- Passable non-edifice decal-like Building: accepted only when the landed shuttle will not wipe
  it; entities, edifices, impassable Buildings, and explicit skyfaller blockers remain blocked.
- Invalid or disconnected pipe: precise non-connection reason, no invented water/sewage loss.
- Habitat occupant: receives service when eligible and permitted by base-use settings.
- Prison Cell prisoner with DBH prisoner needs enabled: receives toilet/hygiene service in
  place.
- Prison Cell prisoner with either DBH prisoner need disabled: the missing need remains absent
  and the UI explains the DBH setting dependency.
- Medical Bay patient: receives service in place, including while downed when the need exists.
- Save/load and launch/arrival smoke tests: no occupant or liquid duplication/loss.
- DBH missing or incompatible: integration fails closed with readable diagnostics.

## Verification

- `git diff --check`: passed; the command reported only existing LF-to-CRLF conversion
  warnings in the dirty working tree.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release
  -p:Platform=AnyCPU`: passed with 0 warnings and 0 errors. Both runtime assemblies were
  produced.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: passed; 168 XML
  files parsed, English/Chinese key counts match at 3286 each, and no validation failure was
  reported.
- Post-performance-change Release build: passed with 0 warnings and 0 errors.
- Developer performance panel: implemented but no live samples can be collected in the command-
  line validation environment. In game, developer mode exposes pipe-bridge and occupant-service
  average/peak/sample counts at the bottom of the DBH module panel; the existing external-module
  detail continues to show total runtime average/peak cost.
- Manual in-game DBH test matrix: not run in this implementation environment; remains required
  before closing the player reports.
- 2026-08-01 main Release build with integration chaining disabled: passed with 0 warnings and
  0 errors; updated `Assemblies/CeleTech_Shuttle.dll`.
- 2026-08-01 integration Release build with isolated validation intermediates: passed with
  0 warnings and 0 errors; updated `Assemblies/CeleTech_Shuttle_Integrations.dll`.
- 2026-08-01 content validation: passed; 168 XML files parsed, 3397 English keys, 3397
  ChineseSimplified keys, and 0 failures.
- 2026-08-01 `git diff --check`: passed with line-ending conversion warnings only.
- Source audit confirmed that supported DBH ordinary/hidden plumbing is standable,
  non-edifice, gravship-overlappable, and uses `<mode>Sewage</mode>`; no active shipped hygiene
  ThingDef uses `<mode>Water</mode>`.

## Outcome

The bridge now follows the supported DBH package's actual topology: one `PipeType.Sewage`
hygiene `PlumbingNet` supplies both `PullWater` and `PushSewage`. Water availability and sewage
handler availability remain separate operation results, but players are no longer told to build
a nonexistent second hygiene pipe type. Normal and hidden plumbing are checked beneath every
occupied shuttle cell and in the adjacent ring after DBH's dirty grid is refreshed.

Modular-shuttle landing now permits a third-party Building to remain under the footprint only
when it is non-edifice, passable, does not explicitly block skyfallers, and the final shuttle Def
will not wipe it according to `GenSpawn.SpawningWipes`. A narrow Harmony postfix applies this to
the vanilla `DropShuttle` recheck, preventing relocation after the custom targeter accepts a safe
pipe/decal cell. The policy contains no DBH or sticker Def-name list and performs no temporary
despawn/move/recreation.

No holder transfer, cargo transaction, launch payload, Scribe label, Def identity, or runtime-
state schema changed. Automated checks are green. The remaining work is the documented in-game
DBH refill/drain, pipe preservation, decal preservation, save/load, and launch/arrival smoke
matrix.
