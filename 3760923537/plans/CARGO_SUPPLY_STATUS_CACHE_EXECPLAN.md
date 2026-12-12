# Cargo Supply Status Cache

## Purpose / Big Picture

Food and medicine current-issue rows are presently gated by an already-active dining or
treatment demand. That makes an empty shuttle inventory invisible until a consumer has
already tried to use stock. The current Cargo broker also rebuilds its full copied inventory
snapshot after a 30-tick soft TTL even when Cargo did not change.

This task makes food and medicine issue classification inventory-driven while keeping the
read path allocation-light. Cargo owns a small derived supply snapshot built from the broker's
copied inventory snapshot. Known Cargo mutation/load events invalidate it; repeated UI and
runtime reads reuse it without a holder scan or a 30-tick rebuild. UI issue builders consume
only the copied supply projection.

## Scope

- Add a focused Cargo supply snapshot and builder for general food, regular-cargo medicine,
  food-quality/source buckets, and loaded humanlike occupant count.
- Cache the supply snapshot in the existing Cargo broker and invalidate it with the existing
  Cargo inventory mutation lifecycle.
- Replace the 30-tick full inventory snapshot soft TTL with explicit mutation invalidation.
- Make ordinary vanilla haul delivery invalidate Cargo inventory caches even when no
  refrigerated destination was planned.
- Detect refrigerated availability changes through a small registry projection revision so
  cooling activation/deactivation invalidates the copied inventory on the next read.
- Project the supply snapshot through the existing control read model.
- Make general food warnings relevant to aboard humanlike consumers, independent of current
  hunger or Habitat dining activity.
- Make Prison Cell food warnings relevant whenever live prisoners are held, independent of
  their current hunger, while respecting the configured maximum quality and refrigerated
  supply toggle.
- Make medicine depleted/insufficient warnings depend on stored regular-cargo medicine for
  an installed Medical Bay, independent of a currently untreated injury. Preserve the
  patient-specific inaccessible state when treatment is pending but stored medicine is
  rejected by patient medical-care settings.
- Update English and Simplified Chinese details to describe inventory-driven semantics.

## Non-Goals

- Do not change Cargo holder ownership, transfer, withdrawal, deposit, rollback, recovery,
  launch, arrival, mass, or capacity behavior.
- Do not persist supply caches, add Scribe labels, or add runtime-state buckets.
- Do not expose holders, transporters, Cargo backends, or live Cargo Things to UI.
- Do not add a universal Cargo superclass, broad manager, or module-facing resource API.
- Do not change actual Habitat/Prison Cell feeding selection or Medical treatment policy.
- Do not make the issue system scan Cargo holders, scan Cargo every tick, or scan every pawn
  against every food stack.
- Do not attempt a broad Cargo-page or Medical-page performance refactor in this milestone.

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
- `plans/CARGO_TRANSACTION_SYSTEM_EXECPLAN.md`
- `plans/CURRENT_ISSUE_MESSAGE_CONSISTENCY_EXECPLAN.md`
- `plans/PRISON_CELL_CARGO_FOOD_SUPPLY_EXECPLAN.md`

## Architecture Constraints

- Vanilla transporter holders and the refrigerated Cargo registry remain Cargo truth.
- The supply snapshot is rebuildable derived state, not `AssemblyState`, `ShuttleProfile`, or
  durable `RuntimeState` truth.
- The Cargo broker owns supply snapshot caching; the controller only composes and projects it.
- UI reads the copied snapshot through `ShuttleControlReadModel` and never reads a holder.
- Resource classification is isolated from transaction, UI presentation, and consumer policy.
- Refrigerated availability revision is transient and records projection changes only; it is
  not a second Cargo truth or save field.

## Touched Files

- `Source/Cargo/ShuttleCargoSupplySnapshot.cs`: small copied supply projection.
- `Source/Cargo/ShuttleCargoSupplySnapshotBuilder.cs`: classify copied inventory entries.
- `Source/Cargo/IShuttleCargoSupplyReadPort.cs`: issue-oriented aggregate read capability.
- `Source/Cargo/ShuttleCargoResourceBroker.cs`: supply cache and event-driven inventory cache.
- `Source/Comps/CompShuttleRefrigeratedCargoRegistry.cs`: transient projection revision.
- `Source/Core/ShuttleController.Cargo.cs`: internal read projection method.
- `Source/Core/ShuttleControllerCargoFacade.cs`: ordinary haul invalidation coverage.
- `Source/Core/ShuttleControllerUIPort.cs`: attach supply projection to the control model.
- `Source/Presentation/ShuttleControlReadModel.Core.cs`: internal copied supply field.
- `Source/UI/Common/Issues/ShuttleFoodSupplyIssueAnalyzer.cs`: inventory-driven food counts.
- `Source/UI/Common/Issues/ShuttleCurrentFoodSupplyIssuesBuilder.cs`: general food rows.
- `Source/UI/Common/Issues/ShuttleCurrentMedicalIssuesBuilder.cs`: inventory-driven medicine rows.
- `Source/UI/Common/Issues/ShuttleCurrentPrisonIssuesBuilder.cs`: prisoner stock rows.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: matching English details.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: matching Chinese details.
- `Source/CMC_Shuttle_Extension.csproj`: explicit includes for new source files.
- `plans/CARGO_SUPPLY_STATUS_CACHE_EXECPLAN.md`: living implementation record.
- `plans/CARGO_TRANSACTION_SYSTEM_EXECPLAN.md`: cache lifecycle follow-up.
- `plans/CURRENT_ISSUE_MESSAGE_CONSISTENCY_EXECPLAN.md`: stock-trigger correction.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, XML keys, holder records, runtime bucket IDs,
world objects, or skyfaller payloads change. Supply and refrigerated projection revisions are
transient and rebuild after load. Old development saves require no migration for this task.

## Implementation Plan / Milestones

### Milestone 1: Focused supply projection

- Add the immutable-by-convention supply snapshot and pure builder.
- Build it from the broker's copied inventory snapshot, not directly from holders.
- Cache by source snapshot identity and invalidate with Cargo inventory mutation.
- Verification: static search confirms the builder contains no `ThingOwner` or transporter
  access.

### Milestone 2: Event-driven invalidation coverage

- Remove the 30-tick full inventory snapshot expiry.
- Invalidate on ordinary haul delivery as well as existing transaction/command paths.
- Track refrigerated cooling/record projection changes with a transient revision checked by
  the broker.
- Verification: unchanged reads reuse one inventory and one supply snapshot; mutation and
  cold-availability changes rebuild on the next read.

### Milestone 3: Inventory-driven issue classification

- Project the supply snapshot onto the control read model.
- Replace hunger/dining/treatment relevance gates with onboard consumer/module relevance.
- Count Prison Cell food by quality/source policy without per-pawn `WillEat` scans.
- Update bilingual issue details.
- Verification: 0, 1-9, and 10+ classifications are mutually exclusive.

### Milestone 4: Verification and handoff

- Run Release build, content validation, diff hygiene, and focused static searches.
- Update this plan and the two related active plans with results and remaining manual risk.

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

Focused checks:

```powershell
rg -n "InventorySnapshotSoftTtlTicks|WillEat|NeedsFeeding|CountPendingMedicalTreatment" Source\Cargo Source\UI\Common\Issues
```

```powershell
rg -n "ThingOwner|CompTransporter|GetDirectlyHeldThings" Source\Cargo\ShuttleCargoSupplySnapshot*.cs
```

## Manual Test Matrix

- Empty ordinary cargo with a cockpit humanlike occupant: food depleted appears without a
  prior dining attempt.
- 1-9 and 10+ general food: insufficient appears only for 1-9.
- Habitat occupant with no current hunger: stock classification still follows inventory.
- Prisoner above the feeding threshold: Prisoner food stock classification still appears.
- Prisoner quality cap at nutrient paste/simple/fine/lavish: only allowed tiers count.
- Prison refrigerated supply disabled/enabled and cooling inactive/active: counts follow the
  effective source policy.
- Installed Medical Bay with no patients: 0/1-9/10+ medicine follows inventory.
- Pending patient whose medical-care setting rejects all stored medicine: inaccessible takes
  precedence over insufficient.
- Ordinary hauling, ordinary unload, transaction withdrawal/deposit, commit, rollback, cold
  transfer, and cold unload update the issue counts on the next read.
- Cooling power loss/recovery updates active refrigerated food without a periodic full Cargo
  scan.
- Save/load rebuilds supply counts from holders with no duplication or loss.
- Launch/arrival and transaction rollback behavior remain unchanged.

## Progress

- [x] 2026-07-11: Audited current issue gates, Cargo inventory cache lifetime, transaction
  invalidation callbacks, ordinary haul notification, and refrigerated reconciliation.
- [x] 2026-07-11: Milestone 1 completed; Cargo owns a copied food/medicine/source-tier
  projection cached by source inventory object identity.
- [x] 2026-07-11: Milestone 2 completed; the 30-tick inventory TTL was removed, ordinary haul
  delivery now invalidates inventory, and refrigerated cooling/record changes expose a small
  transient projection revision.
- [x] 2026-07-11: Milestone 3 completed; food and medicine issues use inventory/module/occupant
  relevance instead of hunger, dining, or untreated-injury gates.
- [x] 2026-07-11: Milestone 4 automated verification completed; interactive RimWorld tests
  remain for the test build.
- [x] 2026-07-11: Generated and validated the maintainer source handoff package and player
  release package after the user requested packaging.

## Surprises & Discoveries

- The broker's existing invalidation callback is cheap, but the next read performs a complete
  copied inventory rebuild; the 30-tick soft TTL therefore forces repeated rebuilds without
  Cargo mutations.
- Ordinary haul notification currently returns before invalidation when no refrigerated
  destination is pending, leaving the soft TTL to discover normal newly loaded Cargo.
- The Medical control read model already obtains the broker inventory snapshot frequently;
  the supply projection can reuse that copied object rather than adding another holder scan.
- A separate `IShuttleCargoSupplyReadPort` keeps issue-oriented aggregate reads off the
  module-facing resource broker interface.

## Decision Log

- 2026-07-11: Use invalidation plus a rebuildable copied projection, not a persisted or purely
  incremental ledger. Reason: rollback, stack merge/split, recovery, and external mutation
  paths make a permanent delta ledger prone to drift.
- 2026-07-11: Remove demand-state gates from stock warnings. Hunger/injury remains relevant to
  operational feeding/treatment issues, not to inventory depletion classification.
- 2026-07-11: Keep actual per-pawn food/medicine eligibility in domain operations. The stock
  cache classifies resource inventory and policy tiers only.
- 2026-07-11: Do not place supply reads on `IShuttleCargoResourceBroker`. The concrete broker
  implements a separate one-method internal port so module transaction dependencies do not
  grow with UI diagnostics.
- 2026-07-11: Treat an installed Medical Bay or Prison Cell as medicine-consumer relevance.
  Medical-only installations navigate to Medical; Prison-only installations navigate to the
  Prison Cell page.

## Outcome / Handoff

- Current state: implementation is complete in the working tree. Supply status is derived
  once per Cargo inventory object and stock issues no longer depend on active hunger/dining or
  treatment demand.
- Performance result: unchanged Cargo reuses the same full inventory and small supply
  snapshot indefinitely; known mutation/load events invalidate them. There is no new tick
  scanner, holder scan, or per-pawn food-stack cross product, and the former 30-tick full
  inventory rebuild was removed.
- Boundary result: the cache is transient Cargo-owned derived state, UI receives only a copied
  internal read projection, and no superclass, persisted ledger, or holder API was added.
- Verification: Release build passed with 0 warnings/0 errors; content validation passed 167
  XML files and 2,989 keyed entries per supported language; `git diff --check` passed with
  repository line-ending conversion notices only. Static search found no holder/transporter
  access in the supply snapshot builder and no remaining 30-tick inventory TTL symbols.
- Manual verification: not run because this environment does not host an interactive RimWorld
  session. The matrix above remains required, especially cooling transitions, ordinary haul,
  rollback, save/load, and cockpit-occupant warning behavior.
- Remaining risk: third-party code that mutates transporter holders without the Cargo
  transaction/command/haul notification boundary can leave the cache stale until another
  known Cargo mutation or lifecycle rebuild. Such direct mutation is outside the supported
  Cargo boundary and should be adapted through the transaction API.
- Next step: run the manual matrix in a test save before committing or distributing the
  generated packages.
- Packaging: generated `release/CeleTech_Shuttle_MKII_current_source_handoff_20260711.zip`
  and `release/CeleTech Arsenal - Shuttle Extension.zip`. Player-package content validation
  passed, and the handoff archive contains the new supply sources with no forbidden cache,
  build-output, release, debug-symbol, or nested-archive entries.
