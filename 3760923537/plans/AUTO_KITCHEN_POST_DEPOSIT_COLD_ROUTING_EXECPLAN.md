# Auto Kitchen Post-Deposit Cold Routing

## Purpose / Big Picture

Auto Kitchen is an AutoWorkTable variant. Its ingredients already move through the Cargo
broker into durable staged runtime holders, and completed products already move atomically
from `pendingProducts` into ordinary loaded cargo. Refrigerated cargo, however, now routes
only at vanilla haul delivery time because the periodic ordinary-cargo background scan is
disabled. Internally produced meals never receive a load-destination record or haul-delivery
notification, so they remain in ordinary cargo even when a powered refrigerated module is
configured to prefer them.

This milestone adds event-driven post-deposit cold routing. A successful owner-to-cargo
deposit returns copied identities for only the deposited stacks. A focused Cargo router then
offers those stacks to eligible refrigerated modules through the existing cold-transfer
service. It does not restore periodic full-cargo scans and does not let AutoWorkTable access
transporters, refrigerated records, AssemblyState, or holders.

## Scope

- Add a transient Cargo deposit receipt containing copied ordinary-cargo stack identities.
- Preserve the existing `TryDepositFrom` API and add a narrow receipt-producing overload.
- Add a focused post-deposit cold router under `Source/Cargo/Refrigerated`.
- Compose/cache the router in `ShuttleController` and inject it into module runtime contexts.
- Let AutoWorkTable request post-deposit routing only after its pending products have been
  committed safely to ordinary cargo.
- Respect installed/enabled refrigerated modules, effective per-module routing enablement and
  filter, active cooling requirement, logistics transfer capability, capacity, whole/partial
  stack rules, active launch-transfer guards, and existing cold-transfer rollback.
- Treat no eligible destination as a successful ordinary-cargo fallback.

## Non-Goals

- Do not re-enable the periodic normal-cargo background scan.
- Do not make AutoWorkTable or Auto Kitchen mutate cold holders or inspect AssemblyState.
- Do not route staged ingredients or pending products directly into refrigerated holders.
- Do not change recipe selection, product creation, production policy, progress, or save data.
- Do not persist deposit receipts or add a retry queue in this milestone.
- Do not change load-plan routing, manual cold transfer, launch/arrival manifests, restore,
  quarantine, or emergency holder recovery.
- Do not create a universal transaction superclass or enlarge module-facing APIs with live
  Verse holder/backend references.

## Architecture Constraints

- AutoWorkTable `stagedIngredients` and `pendingProducts` remain durable RuntimeState truth.
- Deposit receipt data is transient and copied: transporter index, Thing ID, Def name, count.
- Ordinary cargo remains the committed fallback. Cold routing occurs only after ordinary
  deposit succeeds and cannot make production completion fail.
- The router is Cargo-owned and receives AssemblyState/profile/backend dependencies only from
  Controller composition.
- The router selects policy; `IShuttleCargoColdTransferService` remains the mutation and
  rollback owner for ordinary-to-cold movement.
- `ShuttleModuleRuntimeContext` exposes only the narrow router interface.
- No profile/runtime/save schema changes are required.

## Expected Touched Files

- `Source/Cargo/IShuttleCargoResourceBroker.cs`
- `Source/Cargo/ShuttleCargoResourceBroker.cs`
- `Source/Cargo/Transactions/ShuttleCargoDepositReceipt.cs`
- `Source/Cargo/Refrigerated/IShuttleCargoPostDepositRouter.cs`
- `Source/Cargo/Refrigerated/ShuttleCargoPostDepositColdRouter.cs`
- `Source/Cargo/Refrigerated/ShuttleColdTransferQueryService.cs`
- `Source/Core/ShuttleController.cs`
- `Source/Core/ShuttleController.Cargo.cs`
- `Source/Core/ShuttleControllerCargoCache.cs`
- `Source/Core/ShuttleControllerTickPipeline.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeContext.cs`
- `Source/Runtime/Modules/ShuttleRuntimeDispatchSupport.cs`
- `Source/Runtime/Modules/ShuttleRuntimeTickDispatcher.cs`
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`
- `Source/Runtime/Modules/AutoWorkTable/AutoWorkTableProductDepositor.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `plans/AUTO_KITCHEN_POST_DEPOSIT_COLD_ROUTING_EXECPLAN.md`

## Implementation Plan

### Milestone 1: Receipt-producing ordinary deposit

- Add copied receipt types and a receipt-producing `TryDepositFrom` overload.
- Preserve the existing overload by delegating and discarding the receipt.
- Build receipt entries only after a Thing is confirmed in ordinary cargo.
- Return no receipt on rollback/failure.

### Milestone 2: Focused post-deposit cold router

- Resolve each receipt identity against live ordinary cargo immediately before routing.
- Enumerate enabled refrigerated modules deterministically in assembly order.
- Apply effective enable/filter/cooling/capacity policy before mutation.
- Invoke existing exact ordinary-to-cold transfer; no eligible destination is not an error.
- Stop and report only a hard transfer/recovery failure.

### Milestone 3: Runtime context and AutoWorkTable integration

- Cache/compose the router at Controller level.
- Pass it through the existing runtime coordinator/context narrow-service chain.
- After successful pending-product deposit, request routing and keep production successful if
  routing is unavailable or no cold destination accepts the product.

### Milestone 4: Verification and handoff

- Run Release build, content validation, `git diff --check`, and static boundary searches.
- Record automated results and remaining in-game test matrix.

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

- Kitchen meal with one powered/eligible cold module routes immediately after production.
- Multiple product stacks route without stale loaded-index failures.
- Custom filter rejection leaves product safely in ordinary cargo.
- Routing disabled leaves product in ordinary cargo.
- Cooling inactive leaves product in ordinary cargo.
- First cold module full and second eligible module available selects the second.
- All cold modules full leave product in ordinary cargo.
- Logistics item transfer unavailable leaves product in ordinary cargo.
- Active refrigerated launch transfer prevents post-deposit movement.
- Cold holder add failure rolls back the exact product to ordinary cargo without duplication.
- Non-rottable AutoWorkTable products stay in ordinary cargo under the default filter.
- Save/load during active production and pending-product recovery remains unchanged.
- No idle/background ordinary-cargo scan resumes.

## Progress

- [x] 2026-07-10: Confirmed Auto Kitchen uses the AutoWorkTable Cargo broker, durable staged
  ingredients, durable pending products, and ordinary `TryDepositFrom` output commit.
- [x] 2026-07-10: Confirmed the defect: refrigerated runtime exits with `load-routing` because
  `ShouldRunBackgroundAutoTransfer()` is always false, while internal production never raises
  the haul-delivery cold-routing event.
- [x] 2026-07-10: Milestone 1 completed; owner-to-cargo deposit preserves its existing API and
  can additionally return copied ordinary-cargo stack identities after full commit.
- [x] 2026-07-10: Milestone 2 completed; the focused router resolves receipt identities fresh,
  selects eligible cold modules in assembly order, and delegates exact movement/rollback to
  the existing cold-transfer service.
- [x] 2026-07-10: Milestone 3 completed; Controller caches the router, RuntimeContext exposes
  only its narrow interface, and AutoWorkTable invokes it after pending products clear.
- [x] 2026-07-10: Milestone 4 automated validation completed; interactive RimWorld matrix
  remains for the test build.

## Decision Log

- 2026-07-10: Use event-driven receipt routing instead of restoring the periodic full-cargo
  scan. Reason: cost scales with newly produced stacks, not total cargo and cold-module count
  on every interval.
- 2026-07-10: Commit to ordinary cargo before cold routing. Reason: production output remains
  safe and recoverable even when cold policy/capacity/power changes.
- 2026-07-10: Keep routing policy in a Cargo/Refrigerated collaborator and mutation in the
  existing cold-transfer service. AutoWorkTable remains unaware of holders and module topology.
- 2026-07-10: Apply the effective existing refrigerated enable/filter policy to internal
  production output. Default configuration therefore routes rottable kitchen/butchery output,
  while ordinary fabrication products remain in normal cargo unless a custom filter admits them.
- 2026-07-10: Do not treat no destination, disabled routing, inactive cooling, insufficient
  capacity, unavailable logistics transfer, or active launch transfer as production failure.
  These are ordinary-cargo fallback states.
- 2026-07-10: A hard exact-transfer/recovery failure is logged but does not reopen the already
  committed AutoWorkTable production transaction.

## Outcome / Handoff

- Current state: implementation is complete in the working tree. Auto Kitchen and other
  AutoWorkTable variants first commit products to ordinary cargo, then route only newly
  deposited eligible stacks to configured refrigerated modules. The old periodic full-cargo
  scan remains disabled.
- Boundary result: receipt objects contain no Thing/holder/backend references; AutoWorkTable
  sees only `IShuttleCargoPostDepositRouter`; the router selects policy but performs no holder
  mutation; existing cold-transfer code remains mutation/rollback owner. No superclass or
  save schema was added.
- Verification: Release build passed with 0 warnings/0 errors; content validation passed 167
  XML files and 2,996 keys per supported language with 0 failures; `git diff --check` passed
  with only repository line-ending conversion notices. Static search confirms the new router
  contains no `ThingOwner.Take/TryAdd` mutations and background auto-transfer remains false.
- Manual verification: not run because this environment does not host an interactive RimWorld
  session. The matrix above remains required, especially multiple output stacks, second-module
  capacity fallback, cooling/filter rejection, and forced cold-holder rollback.
- Remaining limitation: this milestone intentionally has no persistent retry queue. A product
  that cannot route at its production event remains in ordinary cargo until manually moved;
  later cooling/capacity recovery does not trigger a background rescan.
