# Cargo Transaction System

## Purpose / Big Picture

Shuttle cargo is now consumed or produced by AutoWorkTable, weapons, Habitat dining,
Prison Cell feeding, Medical Bay treatment, and the public SDK. The repository already has
the module-facing `IShuttleCargoResourceBroker`, but Habitat, Medical Bay, Prison Cell, and
the SDK still maintain parallel holder mutation, notification, rollback, and cache lifecycle
paths.

This task establishes a Cargo-owned transaction system that centralizes stable item
revalidation, ordinary/refrigerated source selection, staged withdrawal, commit/rollback,
transporter notification, inventory invalidation, and mutation diagnostics. Domain systems
keep narrow adapters and their own policy. The result is shared transaction behavior, not a
single broad public interface or superclass.

## Scope

- Add focused Cargo transaction request/result/withdrawal types under `Source/Cargo`.
- Extend the existing Cargo resource broker through narrow capabilities rather than adding a
  second cargo owner or a general-purpose manager.
- Migrate Prison Cell and Habitat food withdrawal to the same Cargo-owned withdrawal
  lifecycle while preserving their different food-selection policies.
- Migrate loaded-cargo Medical Bay medicine and virtual-surgery ingredient withdrawal so
  Medical code no longer mutates transporter holders directly.
- Route SDK consume/deposit mutation through a Cargo-owned internal transaction port while
  preserving the existing public SDK DTOs, provider interface, failure enum, quote behavior,
  diagnostics, and source restrictions.
- Keep AutoWorkTable and weapon domain adapters intact; verify that they still use the Cargo
  broker rather than direct holders.
- Ensure every migrated successful mutation and rollback invalidates cargo inventory caches
  through the same Cargo-owned lifecycle.

## Non-Goals

- Do not create a universal Cargo superclass, public `ThingOwner` API, or broad third-party
  mutation surface.
- Do not change `IShuttleCargoBackend` public behavior for UI, loading, unloading, or launch.
- Do not change launch/arrival cargo handoff, holder export/restore, quarantine, emergency
  recovery, skyfaller payloads, or world-object payloads.
- Do not merge refrigerated auto-transfer or refrigerated launch-transfer transactions into
  ordinary resource transactions.
- Do not change AutoWorkTable production policy, work progress, staged holder persistence, or
  product generation.
- Do not change weapon ammo policy or Combat Extended support.
- Do not change Habitat dining records/holders, Prison Cell nutrition policy, Medical Bay
  treatment priority, or public SDK signatures/semantics.
- Do not persist transaction objects or `ShuttleProfile`.
- Do not let UI, domain services, SDK callers, or module code obtain cargo backend instances,
  transporter holders, refrigerated records, or recovery holders.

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
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
- `plans/PRISON_CELL_CARGO_FOOD_SUPPLY_EXECPLAN.md`
- `plans/HABITAT_EATING_INVENTORY_MVP_EXECPLAN.md`
- `plans/MEDICAL_BAY_CARGO_MEDICINE_DESIGN.md`
- `plans/EXTERNAL_SDK_P1_CARGO_TRANSACTION_BOUNDARY_PLAN.md`

## Architecture Constraints

- Cargo ownership remains in `IShuttleCargoBackend`, vanilla transporter holders, and the
  refrigerated cargo registry. Transaction services coordinate mutations but own no durable
  cargo truth.
- `ShuttleController` composes and caches Cargo services; it does not implement selection,
  transfer, rollback, food, medicine, production, or SDK business policy.
- `ShuttleProfile` supplies derived capability gates only. Current cargo, pending
  transactions, and holder ownership never enter the profile.
- Module-owned durable staging remains in module runtime state. Generic transaction handles
  are short-lived and are not a replacement for AutoWorkTable staged holders.
- Domain callers provide policy and interpret results. Cargo owns source resolution,
  revalidation, mutation, notification, rollback, and inventory invalidation.
- Public SDK callers continue using copied DTOs and bounded requests. No live Verse cargo
  object crosses the public API.
- Launch/holder-transfer systems remain separate transaction owners and remain fail-closed.
- Interfaces stay capability-focused. A facade may compose small readers/withdrawers/
  depositors, but no caller is forced to depend on unrelated operations.

## Touched Files

Expected files; update as implementation settles:

- `Source/Cargo/IShuttleCargoResourceBroker.cs`: add only narrow transaction capabilities.
- `Source/Cargo/ShuttleCargoResourceBroker.cs`: compose shared withdrawal/deposit lifecycle.
- `Source/Cargo/ShuttleCargoResourceTransferExecutor.cs`: support stable, scoped partial takes.
- `Source/Cargo/ShuttleCargoInventorySnapshot.cs`: carry copied stack identity/selection data
  needed by internal planners without exposing holders.
- `Source/Cargo/ShuttleCargoResourceQueryService.cs`: populate copied stack transaction data.
- `Source/Cargo/Transactions/*.cs`: focused request/result, withdrawal, and SDK-neutral
  transaction helpers.
- `Source/Cargo/Food/*.cs`: use the common withdrawal lifecycle and retain food policy only.
- `Source/Cargo/Habitat/*.cs`: adapt Habitat to common food withdrawal without changing
  dining-holder ownership.
- `Source/Medical/*.cs`: retain medicine selection/treatment contract while delegating cargo
  mutation to Cargo.
- `Source/Prisoners/ShuttlePrisonerCargoFoodSource.cs`: consume through the common withdrawal.
- `Source/Runtime/Modules/External/ExternalSDKCargo*.cs`: map SDK requests/results to the
  Cargo-owned internal port; remove direct holder mutation.
- `Source/Core/ShuttleController.Cargo.cs`: compose narrow transaction adapters.
- `Source/Core/ShuttleControllerCargoCache.cs`: cache/invalidate transaction service if needed.
- `Source/Core/CompModularShuttleCore.cs`: inject the internal SDK transaction port if needed.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly include new source files.
- `plans/PRISON_CELL_CARGO_FOOD_SUPPLY_EXECPLAN.md`: record migration of the uncommitted
  Prison Cell path to the shared Cargo transaction foundation.
- `plans/CARGO_TRANSACTION_SYSTEM_EXECPLAN.md`: living progress, decisions, verification,
  and handoff.
- `Assemblies/CeleTech_Shuttle.dll`: Release output loaded by RimWorld.

## Migration / Save-Load Risk

No Scribe labels, persisted fields, Def names, XML keys, runtime bucket identifiers, saved
holder records, world-object payloads, or skyfaller payloads are intentionally changed.
Transaction handles are transient and must never be scribed.

The principal save/load risk is behavioral: AutoWorkTable staged owners, Habitat dining
holders, Medical Bay/Prison Cell occupants, ordinary cargo, and refrigerated cargo must
remain reachable and unchanged across saves. Migration must preserve the existing rule that
long-running production owns durable staged ingredients/products in RuntimeState rather than
in a transient Cargo transaction.

## Implementation Plan / Milestones

### Milestone 1: Transaction foundation and stable source identity

- Target: Cargo broker/query/transfer helpers and new transaction models.
- Action: add copied stable source identity, scoped partial withdrawal, transaction result,
  commit/release/consume/rollback lifecycle, notification, and cache invalidation.
- Prohibited: no domain migration, public SDK change, save schema change, or launch path edit.
- Verification: Release build; static search confirms transaction types do not persist or
  expose backend/holder state publicly.

### Milestone 2: Shared food withdrawal

- Target: Cargo Food, Habitat, Prison Cell, controller composition.
- Action: keep Habitat preferred-food policy and Prison Cell minimum-tier policy separate,
  but execute both through the same exact-source withdrawal lifecycle.
- Prohibited: no shared Habitat/Prisoner superclass, no dining record/holder schema change,
  no prisoner profile/policy change.
- Verification: ordinary/refrigerated, partial stack, destination rejection, consume commit,
  ownership-release commit, rollback, and cache invalidation paths.

### Milestone 3: Medical cargo supply migration

- Target: Medical medicine supply, surgery ingredient selection, and treatment integration.
- Action: preserve doctor-inventory-first policy and medicine selection while moving loaded
  cargo medicine and surgery-ingredient take/rollback into Cargo transaction services.
- Prohibited: no treatment mode, Tend quality, surgery outcome/recipe, stabilization, job, or
  UI changes.
- Verification: exactly one medicine is staged; successful Tend commits; failed Tend returns
  to original cargo or existing safe fallback without duplication; virtual surgery preserves
  ingredient counts, selection order, consumption, and failure recovery.

### Milestone 4: SDK transaction adapter migration

- Target: SDK internal planner/executor/provider and Cargo transaction adapter.
- Action: keep public request/result contracts and quote rules, but remove direct
  `ThingOwner.Take/TryAdd` mutation from `Runtime/Modules/External` and execute through Cargo.
- Prohibited: no refrigerated SDK mutation, pawn/corpse support, pending queue access, public
  signature change, or broader SDK authorization.
- Verification: quote remains read-only; consume/deposit revalidate; partial/exact/mass/filter
  behavior and failure mapping remain stable; external runtime code no longer mutates cargo
  holders.

### Milestone 5: Existing adapters and final verification

- Target: AutoWorkTable, weapon, full diff, documentation.
- Action: verify unchanged broker adapters, run automated validation, update this plan and the
  Prison Cell plan, and record remaining manual tests.
- Prohibited: no opportunistic UI, launch, save, or unrelated cleanup.
- Verification: commands below plus the manual matrix.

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

Static boundary checks:

```powershell
rg -n "GetDirectlyHeldThings|ThingOwner|CompTransporter|\.Take\(|\.TryAdd\(" Source\Runtime\Modules\External Source\Medical Source\Prisoners
```

```powershell
rg -n "CargoResourceBroker" Source\Runtime\Modules\AutoWorkTable Source\Runtime\Modules\Weapon
```

## Manual Test Matrix

- Normal cargo withdrawal: exact and partial stack; correct count and notification.
- Refrigerated withdrawal: active record accepted; inactive record excluded.
- Multiple source tie: domain policy chooses the same source/tier/potency as before.
- Destination rejection: source is restored and no item is duplicated or lost.
- Consume commit: only the staged count is destroyed after domain success.
- Ownership-release commit: Habitat dining holder retains the real food Thing.
- Rollback after domain failure: exact source first, then existing recovery/fallback policy.
- Deposit: one stack, multiple stacks, stack-limit split, mass capacity, filter rejection, and
  destination rejection.
- SDK quote: no cargo mutation; affected counts/mass match current behavior.
- SDK consume: exact count, allowed partial, max mass, category/stuff/quality filters, blocked
  cargo, pawn/corpse exclusion, and ordinary-only source.
- SDK deposit: stuff/quality validation, capacity, filter, stack limit, and cleanup failure.
- AutoWorkTable: ingredient staging, save/reload during production, failed-production recovery,
  and product deposit.
- Weapon: ammo count/read, reload, insufficient ammo, and refrigerated ammo if supported.
- Habitat: cargo dining success, save/reload while dining, failure rollback, and eject.
- Prison Cell: manual/automatic feeding from normal and refrigerated cargo, policy disabled,
  minimum tier, and failed nutrition rollback.
- Medical: doctor inventory priority, loaded cargo fallback, exactly one medicine per Tend
  round, virtual-surgery ingredient withdrawal, failed treatment/surgery rollback, and patient
  remaining held.
- Launch/arrival regression: normal and refrigerated cargo, Habitat dining occupant/food,
  Medical Bay patient, and Prison Cell occupant launch/arrival behavior unchanged.
- No duplication/loss: reconcile all ordinary, refrigerated, staged, dining, treatment, and
  recovery holders before/after success, failure, save/load, launch, and arrival.

## Progress

- [x] 2026-07-10: Audited AutoWorkTable, weapon, SDK, Habitat, Prison Cell, and Medical cargo
  paths and confirmed parallel holder mutation implementations.
- [x] 2026-07-10: Read architecture, acceptance, baseline, design invariant, technical-debt,
  module gate, Cargo broker, SDK boundary, Habitat, Medical, and active Prison Cell plans.
- [x] 2026-07-10: Milestone 1 completed; stable stack identity, exact withdrawal handles,
  access policy, source rollback/recovery, batch loose deposit, notifications, and cache
  invalidation are Cargo-owned.
- [x] 2026-07-10: Milestone 2 completed; Habitat and Prison Cell retain separate food policy
  adapters while sharing the Cargo food selector and exact withdrawal lifecycle.
- [x] 2026-07-10: Milestone 3 completed; loaded medicine and virtual-surgery ingredients use
  copied ordinary-cargo stack identities and Cargo-owned mutation/rollback.
- [x] 2026-07-10: Milestone 4 completed; public SDK DTOs are unchanged, consume/deposit
  planners use copied Cargo stack/capacity snapshots, and executors no longer receive or
  mutate cargo holders.
- [x] 2026-07-10: Milestone 5 automated validation and boundary audit completed; interactive
  rollback/save-load/launch regression tests remain for the test build.
- [x] 2026-07-11: Follow-up supply-cache integration removed the broker's 30-tick full
  inventory expiry, added ordinary-haul invalidation coverage, and derived issue counts from
  the cached copied inventory without changing transaction mutation/rollback behavior.

## Surprises & Discoveries

- `IShuttleCargoResourceBroker` already scans both ordinary and active refrigerated cargo and
  has rollback-safe staged operations, making it the correct kernel to extend rather than
  replacing it.
- Habitat and Medical paths notify vanilla transporters but do not explicitly invalidate the
  broker inventory snapshot; the new Prison Cell path added its own invalidation callback.
- The SDK public DTO boundary is safe, but its internal planners instantiate a separate
  `VanillaTransporterCargoBackend` and its executors mutate live holders directly.
- The working tree already contains the completed but uncommitted Prison Cell cargo-food
  feature and Cargo-page localization fix; this task must preserve and migrate those edits.
- The first implementation pass placed exact withdrawal and loose deposit mechanics directly
  in the already-large broker. That was corrected before handoff: the broker now delegates to
  focused access-policy, exact-withdrawal, and loose-deposit services.
- Medical Bay virtual surgery had a second direct ordinary-cargo mutation path separate from
  loaded medicine. It was migrated as part of the Medical milestone so the remaining Medical
  holder operation is only doctor-inventory recovery, not cargo truth mutation.
- The 30-tick inventory soft TTL rebuilt copied stack dictionaries and references even when
  Cargo was unchanged. Normal haul delivery lacked invalidation when no cold destination was
  pending, explaining why the TTL had been masking stale-cache behavior.

## Decision Log

- 2026-07-10: Extend the existing Cargo broker/transaction helpers instead of introducing a
  competing Cargo manager. Reason: cargo truth and most safe staged semantics already live
  there.
- 2026-07-10: Unify transaction lifecycle, not domain interfaces. Habitat, Prison Cell,
  Medical, weapon, AutoWorkTable, and SDK retain narrow adapters and independent policy.
- 2026-07-10: Keep launch/arrival holder transactions and refrigerated launch transfer out of
  scope. They own persisted manifests/recovery and require a separate full transfer matrix.
- 2026-07-10: Preserve public SDK signatures and failure enums. The SDK migration is an
  internal adapter replacement only.
- 2026-07-10: Give SDK deposit planning copied ordinary-transporter index/capacity snapshots;
  do not let the internal SDK planner instantiate the cargo backend or retain transporter and
  holder references.
- 2026-07-10: Preserve AutoWorkTable durable staged holders; transient transaction handles are
  not save/load truth.
- 2026-07-10: Do not grow `ShuttleCargoResourceBroker` into a transaction superclass. It is a
  facade over focused `ShuttleCargoAccessPolicy`, exact-withdrawal, and loose-deposit services;
  food and Medical selection stay in domain-specific collaborators.
- 2026-07-10: Treat AutoWorkTable staged ingredient/product holders as module-owned durable
  runtime truth, not as Cargo-holder bypasses. Existing staging/deposit adapters remain intact.
- 2026-07-10: Leave external launch occupant handoff and all launch/arrival holder mutations
  outside this milestone even though static searches find them; those paths are governed by
  the dedicated holder-transfer boundary and manual matrix.
- 2026-07-11: Replace the 30-tick fallback with explicit known-mutation invalidation. Keep the
  issue-oriented supply read on a separate narrow internal port rather than growing the
  module-facing resource broker interface.

## Outcome / Handoff

- Current state: implementation is complete in the working tree. Habitat, Prison Cell,
  Medical medicine, Medical surgery ingredients, and SDK consume/deposit now mutate cargo
  through the Cargo-owned transaction lifecycle. AutoWorkTable and weapon keep their existing
  broker adapters.
- Boundary result: no new superclass or public holder API was introduced. The broker added
  narrow facade methods only; transaction mechanics live in small internal collaborators,
  SDK planning receives copied Cargo snapshots, and public SDK signatures/failure enums are
  unchanged.
- Verification: Release build passed with 0 warnings/0 errors; content validation passed 167
  XML files and 2,996 keys per supported language with 0 failures; `git diff --check` passed
  with only repository line-ending conversion notices. Static audit found no direct cargo
  holder mutation in the migrated domain/SDK executors.
- Not changed: launch/arrival transfers, occupant handoff, refrigerated launch manifests,
  AutoWorkTable persistent staging, weapon policy, UI layout, or save schema.
- Remaining risk: interactive RimWorld tests are still required for forced destination
  rejection, emergency recovery, save/load during Habitat dining/production, SDK failure
  mapping, and launch/arrival regression. Automated checks cannot prove `ThingOwner` recovery.
- Next step: run the manual matrix in a test save before committing or packaging.
- Follow-up: `plans/CARGO_SUPPLY_STATUS_CACHE_EXECPLAN.md` records the event-driven inventory
  cache and stock-issue projection. Cargo transaction ownership and rollback semantics remain
  unchanged.
