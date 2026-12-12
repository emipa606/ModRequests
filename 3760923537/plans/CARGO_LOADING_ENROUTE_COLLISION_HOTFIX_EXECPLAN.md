# Cargo Loading Enroute Collision Hotfix ExecPlan

## Purpose / Big Picture

Restore vanilla transporter loading for the modular shuttle after the shuttle host began implementing `IHaulEnroute` for assembly-construction multi-hauling. RimWorld's shared `JobDriver_HaulToContainer` caps the final deposit by the destination's enroute space. The shuttle currently reports only active construction-material demand, so ordinary transporter cargo is capped to zero and pawns repeatedly accept and finish `HaulToTransporter` without depositing anything.

## Scope

- Keep native `IHaulEnroute` accounting for assembly-construction multi-hauling.
- Include positive vanilla transporter `leftToLoad` demand when the shuttle host reports enroute space for a `ThingDef`.
- Preserve the vanilla `HaulToTransporter` job, transporter holder, load-list subtraction, reservations, and loading Lord flow.
- Make the cargo filter button use an unmistakable enabled accent color.

## Non-Goals

- Do not directly move cargo, rewrite `ThingOwner` transfer, or bypass `CompTransporter`.
- Do not change cargo admission, mass capacity, refrigerated destination routing, queue cancellation, launch, rollback, recovery, or save/load.
- Do not remove assembly-construction multi-hauling.
- Do not add a shared UI or cargo superclass.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/ASSEMBLY_CONSTRUCTION_QUEUE_ENROUTE_EXECPLAN.md`
- `plans/LOAD_CARGO_CATEGORY_FILTER_EXECPLAN.md`
- RimWorld 1.6 reference source: `JobDriver_HaulToTransporter`, `JobDriver_HaulToContainer`, `Toils_Haul.DepositHauledThingInContainer`, `EnrouteUtility`, and `CompTransporter`.

## Architecture Constraints

- `CompTransporter.leftToLoad` remains vanilla pending-load truth and is read only by a focused cargo-side adapter.
- The host's `IHaulEnroute` method only reports combined demand; it does not mutate construction or cargo state.
- Assembly construction remains the owner of construction enroute registration and staged ingredients.
- Vanilla transporter loading remains the owner of cargo job assignment, holder insertion, and queue subtraction.

## Touched Files

- `Source/Cargo/ShuttleTransporterEnrouteCapacityReader.cs`: read positive pending transporter demand for one `ThingDef` without mutating the queue.
- `Source/Core/Building_ModularShuttle.cs`: combine construction and transporter demand for the shared native `IHaulEnroute` destination.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionEnrouteUtility.cs`: keep construction job demand isolated from the cargo portion of the shared host capacity.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailablePanel.cs`: use the enabled accent treatment for the filter button.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly compile the new focused reader.
- `plans/CARGO_LOADING_ENROUTE_COLLISION_HOTFIX_EXECPLAN.md`: execution record and regression matrix.

## Migration / Save-Load Risk

None. No Scribe labels, Def names, holders, queues, runtime buckets, topology, or persisted settings change. Existing pending transporter queues and construction orders retain their current serialized shape.

## Implementation Plan / Milestones

### Milestone 1: Isolate the shared-destination collision

- Confirm the vanilla deposit path caps transfers through `IHaulEnroute.GetSpaceRemainingWithEnroute`.
- Confirm the shuttle host reports zero for ordinary cargo when no matching construction material is required.

### Milestone 2: Add transporter demand to the adapter

- Add a focused read-only helper that totals positive `leftToLoad` entries represented by the requested `ThingDef`.
- Saturating-add construction and transporter demand in `Building_ModularShuttle.SpaceRemainingFor`.
- Keep construction work-giver and reservation queries on construction-only demand so a same-def cargo manifest cannot inflate construction hauling.

### Milestone 3: UI state clarity and verification

- Change the filter button border/text treatment to the normal enabled accent.
- Run diff hygiene, Release build, content validation, and static boundary checks.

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

## Manual Test Matrix

- Queue one ordinary item stack with no active construction order; one pawn loads it and the queue reaches zero.
- Queue split stacks of the same def; the selected aggregate count loads exactly once with no loss or duplication.
- Queue the same def for several haulers; jobs remain stable and the total loaded count does not exceed the manifest.
- Queue a pawn and confirm boarding still completes.
- Queue refrigerated-eligible food and confirm vanilla insertion subtracts the load list before post-deposit cold routing.
- Run assembly material delivery and cargo loading concurrently with different defs; both complete.
- Run assembly material delivery and cargo loading concurrently with the same def; neither path starves, over-delivers, loses, or duplicates items.
- Draft or interrupt one cargo hauler; another pawn can resume the remaining manifest.
- Cancel the load queue while cargo is enroute; no stale loading loop remains.
- Save/load with a pending load queue and with loaded cargo; state remains intact.
- Hover/click the filter button in both languages; it reads as enabled and opens the existing menu.

## Progress

- [x] 2026-07-20: Reproduced the control-flow cause from the vanilla reference source and current shuttle adapter.
- [x] 2026-07-20: Added read-only transporter manifest demand to the shared host enroute capacity.
- [x] 2026-07-20: Polished filter enabled-state contrast with the normal dialog accent.
- [x] 2026-07-20: Ran automated build, content, diff, and static boundary validation.

## Surprises & Discoveries

- `JobDriver_HaulToTransporter` overrides reservation setup, but its inherited final deposit still calls the destination's `IHaulEnroute` capacity check.
- The custom construction JobDriver does not use vanilla container deposit; it registers native enroute counts explicitly and stages into its own holder. The collision therefore occurs only because both systems share the shuttle `Thing` as destination identity.
- No exception is expected in `Player.log`: transferring zero items is a valid branch in the vanilla toil, so the job can end and be reassigned without an error.
- Once transporter demand participates in the public host capacity, construction queries cannot call the combined extension method: otherwise a pending same-def cargo manifest would make construction haulers collect excess material. Construction now subtracts native enroute counts from construction-only demand directly.

## Decision Log

- Keep `IHaulEnroute` on the shuttle host because removing it would regress the requested native multi-hauler construction behavior.
- Report the sum of active construction demand and pending transporter demand. Construction enroute reservations are already subtracted by `EnrouteUtility`; vanilla transporter jobs separately prevent over-assignment through `LoadTransportersJobUtility.initialCount` accounting.
- Keep custom construction demand calculations separate from the combined host adapter. This preserves exact active-order requirements while the combined value exists only for vanilla shared-container deposit compatibility.
- Read queue demand through a small cargo-side helper and leave raw holder mutation behind the existing cargo/transporter boundary.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`: PASS, 0 warnings and 0 errors; refreshed both runtime assemblies.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`: PASS, 168 XML files, 3121 keyed entries per supported language, and 0 failures.
- `git diff --check`: PASS; only repository line-ending conversion notices were emitted.
- Static boundary scan: PASS. The new reader accesses `leftToLoad` read-only and contains no `ThingOwner`, `innerContainer`, transfer, add-to-load-list, or transporter notification mutation.
- `Player.log` scan: no loading exception. This matches the vanilla zero-transfer branch that causes reassignment without logging an error.
- Manual in-game matrix: not run in this environment. Multi-hauler, same-def construction/loading concurrency, refrigerated routing, pawn boarding, and queue cancel/save-load remain the required gameplay checks.

## Outcome / Handoff

- The shuttle host now reports both active construction demand and positive vanilla transporter-manifest demand through its native `IHaulEnroute` adapter.
- Ordinary cargo is no longer capped to a zero-item deposit merely because no construction order requests the same def.
- Assembly multi-hauling remains enabled, construction staging remains in its dedicated holder, and transporter loading remains fully vanilla-owned.
- The Filter button now uses the same bright enabled accent as the adjacent category-load action instead of the muted border color.
- Automated validation is complete. The first in-game smoke should start with one ordinary stack, then two simultaneous haulers, then refrigerated food and concurrent same-def construction material.
