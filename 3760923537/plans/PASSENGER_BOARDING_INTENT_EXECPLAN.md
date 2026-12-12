# Passenger Boarding Intent For Module Occupants

## Purpose / Big Picture

When a player confirms a shuttle load plan, a pawn can already be inside a Habitat,
Recreation Room, Medical Bay, Prison Cell, or Mech Charger holder. That pawn is not a
vanilla sendable map pawn, so the current load dialog cannot select it. If the pawn
naturally finishes the module activity before the actual launch, it leaves the holder
and is no longer covered by the existing holder launch-transfer transaction.

The intended outcome is that currently held shuttle occupants appear in the passenger
selection and are selected by default. Confirming the load plan records a durable
passenger boarding intent. If an intended pawn naturally completes a supported Habitat
or Mech Charger activity, the completion path first asks the cargo boundary to transfer
the pawn directly from the module holder to the shuttle transporter holder. If that
transfer cannot safely begin, the existing map exit remains the fallback and the cargo
backend adds the spawned pawn to the vanilla transporter queue. If the pawn stays held
until launch, the existing holder transfer transaction remains authoritative.

## Scope

- Discover current occupants through read-only typed holder access.
- Add held occupants to the transient load-cargo passenger read model.
- Select those rows by default and explain their status through existing UI text helpers.
- Persist selected held-pawn boarding intent in `ShuttleRuntimeState`.
- Reconcile active intents at a paced cadence only while intents exist.
- Add newly spawned intended pawns to the vanilla load queue through
  `IShuttleCargoBackend`.
- Clear or replace the intent together with the player's queue-plan commands.
- Clear the intent only after a successful launch transaction.
- On natural Habitat recreation, sleep, dining, and Mech Charger completion, attempt a
  transactional holder-to-transporter transfer only for a pawn with active intent.
- Preserve the existing map exit plus paced vanilla boarding as the safe fallback when
  direct transfer is not applicable or capacity is unavailable.
- Add Simplified Chinese and English localization.

## Non-Goals

- Do not redirect manual eject, abort, discharge, prisoner release, or medical release.
- Do not add direct transfer to Medical Bay or Prison Cell in this milestone.
- Do not change holder export, rollback, restore, quarantine, arrival, or emergency
  recovery transactions.
- Do not move a held occupant when the load plan is confirmed or while its activity is
  still in progress.
- Do not make `ShuttleProfile` persistent or put live intent in `AssemblyState`.
- Do not let UI mutate runtime state, holder contents, or `CompTransporter.leftToLoad`.
- Do not rewrite launch selection, arrival actions, or vanilla transporter job drivers.
- Do not refactor unrelated cargo UI or the existing load-dialog cache.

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
- `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md`
- `plans/HABITAT_RECREATION_LAUNCH_TRANSFER_AUDIT.md`
- `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md`
- `plans/HOLDER_OCCUPANCY_LAUNCH_TRANSFER_CARRIER_PHASE30_EXECPLAN.md`

## Architecture Constraints

- Durable passenger intent belongs in a small `RuntimeState` bucket.
- The profile remains rebuildable and non-persisted.
- Holder membership is read only through typed comp query access.
- UI receives held-passenger metadata through the load-cargo read model and writes only
  through existing cargo commands.
- The cargo backend remains the only writer to vanilla transporter queues.
- The cargo backend remains the only writer to the transporter holder during natural
  completion transfer.
- Holder transfer remains authoritative for intended pawns still held at launch.
- A direct transfer must prove one final owner. A safely rejected or rolled-back attempt
  may use the existing map-exit fallback; an ambiguous owner state must stop completion.
- The reconciler must be paced and must return immediately when no intent exists.
- New responsibilities stay in focused classes rather than enlarging
  `ShuttleController`, `VanillaTransporterAdapter`, or the dialog into super classes.

## Touched Files

- `Source/Cargo/ShuttlePassengerBoardingIntentState.cs`: durable, reference-based intent bucket.
- `Source/Cargo/ShuttleHeldPassengerQuery.cs`: read-only typed holder occupant discovery.
- `Source/Cargo/ShuttlePassengerBoardingIntentSystem.cs`: paced intent reconciliation.
- `Source/Cargo/ShuttlePassengerBoardingSelection.cs`: split held intent from passengers
  that vanilla can board immediately.
- `Source/Cargo/IShuttlePassengerBoardingBackend.cs`: internal-only queue mutation/query seam.
- `Source/Cargo/VanillaPassengerBoardingQueueAdapter.cs`: isolated vanilla queue and Lord
  integration for naturally exited intended passengers.
- `Source/Cargo/ShuttlePassengerInternalTransferResult.cs`: explicit transferred,
  fallback-safe, and unsafe result states.
- `Source/Cargo/VanillaPassengerInternalTransferAdapter.cs`: capacity-aware,
  postcondition-checked holder-to-transporter transaction and rollback.
- `Source/Cargo/ShuttleLoadCargoReadModel.cs`: transient held-passenger identity metadata.
- `Source/Cargo/LoadCargoReadModelBuilder.cs`: augment passenger rows and default selection.
- `Source/Cargo/VanillaTransporterCargoBackend.cs`: delegate the new seam to the adapter.
- `Source/Commands/ShuttleCargoCommandHandler.cs`: split held selections from ordinary
  queue selections and commit/clear runtime intent.
- `Source/Core/ShuttleRuntimeState.cs`: own and persist the new runtime bucket.
- `Source/Core/ShuttleControllerTickPipeline.cs`: invoke the paced reconciler.
- `Source/Core/ShuttleControllerCargoFacade.cs`: include durable intent in the existing
  queued-plan read result.
- `Source/Core/ShuttleController.Cargo.cs` and `Source/Core/CompModularShuttleCore.cs`:
  narrow module-facing command gateway that checks intent before invoking the backend.
- `Source/Comps/Habitat/*`: invoke the gateway only from recreation, sleep, and dining
  natural-completion paths.
- `Source/Comps/CompShuttleMechChargerOccupancy.cs` and
  `Source/Comps/MechCharger/MechChargerOccupancyEjectionService.cs`: distinguish charge
  completion from manual ejection and clean the record after a successful transfer.
- `Source/Launch/ShuttleLaunchValidator.cs`: fail closed when an intended passenger is
  neither held nor loaded/queued.
- `Source/Launch/ElectricShuttleLaunchService.cs`: clear intent after launch finalization succeeds.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectionModel.cs`: expose held-row status to text helpers.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadText.cs`: status and tooltip text through the
  established localization helper.
- `Source/UI/ShuttleControl/Shared/V3QueuedLoadPanel.cs`: allow an intent-only plan to be cleared.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoLoadV3.cs`: pass the existing queued-plan
  read delegate to the queue panel.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for new C# files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English strings.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Simplified Chinese strings.

## Migration / Save-Load Risk

This adds one deep-scribed `ShuttlePassengerBoardingIntentState` bucket to
`ShuttleRuntimeState` and increments its schema version. Each selected pawn is stored as
a Verse reference plus stable display identity for diagnostics. Older saves receive an
empty bucket. Missing, duplicate, destroyed, or dead references are sanitized without
moving any holder or cargo contents. No Def names, holder records, world objects,
skyfaller payloads, or launch manifests change.

The direct-transfer extension adds no persisted fields and does not change the runtime
schema. It consumes the existing boarding intent and existing holders only.

## Implementation Plan / Milestones

### Milestone 1: Read model and durable intent

- Action: Add the small state bucket and read-only held-occupant query.
- Action: Add held occupants to passenger rows, selected by default, with read-model identity metadata.
- Prohibited: no queue or holder mutation during read-model construction.
- Verification: build and inspect that read-model caching remains controller-owned.

### Milestone 2: Command and cargo backend routing

- Action: At load-plan confirmation, separate currently held selected pawns from ordinary
  passenger transferables.
- Action: Commit intent only after the ordinary backend operation succeeds, or directly
  when the plan contains held occupants only.
- Action: Clear/replace intent with the existing queue-plan commands.
- Prohibited: command handler may not write `leftToLoad`.
- Verification: inspect all writes to `leftToLoad` and confirm they remain in the adapter.

### Milestone 3: Paced boarding reconciliation

- Action: While intent exists, periodically check whether an intended pawn has naturally
  left its holder.
- Action: Ask the backend to idempotently queue a valid spawned pawn and create/reuse the
  vanilla loading group.
- Prohibited: no forced module ejection and no per-tick map-wide scan.
- Verification: code inspection plus game test with a Recreation Room occupant.

### Milestone 4: Launch cleanup and UI text

- Action: Clear intent only after cargo finalization and launch success are established.
- Action: Display the held/default-included status through `V3CargoLoadText` and localization.
- Prohibited: no changes to holder launch-transfer participant logic.
- Verification: build, content validation, manual launch/arrival matrix.

### Milestone 5: Natural-completion internal transfer

- Action: Add a narrow controller command that accepts the module's source holder and
  checks the existing passenger intent before asking the cargo backend to move anything.
- Action: Add a focused vanilla adapter that checks current ownership and available
  transporter mass, commits with `TryAddOrTransfer`, verifies the destination
  postcondition, and rolls back to the source holder on a failed commit.
- Action: Route only Habitat recreation, sleep, dining, and Mech Charger natural
  completion through the command.
- Action: On a transferred result, finish needs/thought/record cleanup without spawning
  the pawn. On a fallback-safe result, execute the existing map exit unchanged. On an
  unsafe result, retain the module record and holder ownership and log the failure.
- Prohibited: no immediate transfer at plan confirmation, no UI holder mutation, no
  public cargo API expansion, and no change to manual eject/release semantics.
- Verification: build, content validation, diff/ownership audit, then the expanded
  in-game matrix below.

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

- Recreation Room pawn is visible and selected by default in the load plan.
- Deselecting that pawn omits it from the new intent.
- Selected Recreation Room pawn naturally finishes recreation, uses internal transfer
  when capacity is available, and never appears on the map.
- With insufficient capacity, the same Recreation Room pawn follows the existing map
  exit, receives a normal boarding job when possible, and launch remains blocked until
  loading finishes.
- Habitat sleep and dining completion use internal transfer for intended occupants;
  their rest/meal completion effects and dining food cleanup still occur exactly once.
- Mech Charger completion uses internal transfer for an intended mech; manual mech eject
  still places the mech on the map.
- Manual Habitat eject and aborted recreation/sleep/dining still place the pawn on the
  map even when boarding intent exists.
- A transfer rejection keeps the pawn in the module holder until the existing map-drop
  fallback commits; no pawn is duplicated or left ownerless.
- Selected Recreation Room pawn remains held through launch and is transferred/restored
  by the existing holder transaction.
- Mixed ordinary passengers, cargo, and held occupants preserve all selections.
- Habitat sleeping/dining, Medical Bay patient, Prison Cell prisoner, and Mech Charger
  occupant follow the same default-inclusion rule without forced exit.
- Replacing the load queue replaces the intent; clearing the queue clears the intent.
- Save/load while an intended pawn is held retains the intent.
- Save/load after the pawn exits and is queued retains normal vanilla loading behavior.
- Launch failure rollback leaves the intent available for another attempt.
- Successful launch clears the source intent and does not requeue the pawn after arrival.
- Normal cargo, refrigerated cargo, holder export/rollback, and arrival restore show no
  occupant or item duplication/loss.
- Destroyed/dead/missing intended pawn does not cause a null-reference exception or move
  unrelated occupants.

## Progress

- [x] Audited load-cargo candidate discovery, command routing, transporter queue writes,
  holder occupant read seams, launch validation, and launch finalization.
- [x] Defined the non-invasive intent architecture and performance cadence.
- [x] Implemented durable state and held-occupant read projection.
- [x] Implemented command/backend reconciliation.
- [x] Added launch-success cleanup, launch fail-closed validation, and UI text.
- [x] Ran build, content validation, and whitespace validation.
- [x] Evaluated natural completion exits and defined the internal-transfer transaction
  and fallback boundary.
- [x] Implemented direct internal transfer for supported natural-completion paths.
- [x] Ran build, content validation, and ownership/diff audit for direct transfer.
- [ ] Complete the manual in-game test matrix.

## Surprises & Discoveries

- The existing holder launch-transfer transaction already correctly carries pawns that
  remain held at actual launch. The gap is only the period after a natural holder exit.
- Directly adding a currently held pawn to `leftToLoad` would make
  `ShuttleLaunchValidator` reject launch as incomplete, even though holder transfer could
  safely carry that pawn.
- The load-cargo read model already has a paced controller cache; held-row augmentation
  can stay inside the existing build without adding a new UI scan.
- An intent-only plan has no vanilla queue snapshot rows. The existing clear action therefore
  needed the queued-plan read delegate in addition to snapshot row counts.
- Habitat already distinguishes natural sleep completion with `completedRest`; recreation
  and dining have separate completion/abort paths. Mech charging needs an explicit
  completion entry point because its existing ejection method is also used by player
  commands.

## Decision Log

- Use a durable runtime intent instead of changing module exit behavior. Natural activity
  completion is intended gameplay.
- Do not use vanilla `leftToLoad` as the intent while a pawn is held. It would conflict
  with launch readiness and duplicate holder-transfer responsibility.
- Reconcile at a paced cadence only while intent exists, then use vanilla transporter
  jobs after the pawn becomes spawned.
- Clear intent after successful launch finalization, not before, so failed launch
  transactions retain the player's plan.
- Keep the public `IShuttleCargoBackend` contract unchanged. The new idempotent passenger
  queue operations use an internal `IShuttlePassengerBoardingBackend` implemented only by
  the current vanilla-backed cargo backend.
- Keep the already-large `VanillaTransporterAdapter` unchanged for this feature. The new
  queue/Lord behavior lives in `VanillaPassengerBoardingQueueAdapter` instead of adding
  another responsibility to that class.
- Direct transfer occurs only at natural activity completion, never at load-plan
  confirmation, so selecting a pawn does not interrupt recreation, sleep, dining, or
  charging.
- Treat capacity or precondition rejection as fallback-safe. Treat any post-move state
  where neither source nor destination ownership can be proven as unsafe and stop the
  module completion instead of attempting a second move.

## Outcome / Handoff

The boarding-intent and direct internal-transfer implementation are complete and ready
for in-game verification.

- Held built-in module occupants are added to the passenger list and selected by default.
- Confirming the plan persists only the held-passenger intent; it does not move the pawn.
- On natural Habitat recreation, sleep, dining, and Mech Charger completion, an intended
  passenger transfers directly from the module holder to the transporter holder when
  ownership and planned mass capacity are valid.
- Capacity/precondition rejection preserves the existing map exit; the 60-tick paced
  system then asks the cargo backend to queue the spawned pawn through vanilla loading.
- Manual ejection and activity-abort paths still place the pawn on the map.
- Launch blocks if an intended pawn is no longer held and has not reached the
  loaded/queued state.
- Queue replacement, queue clearing, individual intended-pawn cancellation, and successful
  launch update the intent consistently.
- Existing launch holder export, rollback, restore, and arrival code was not changed.
- The transfer transaction is isolated behind the internal passenger backend and uses
  explicit transferred, fallback-safe, and unsafe-owner results.

Verification:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed: 168 XML files parsed, 3332 English keys and 3332 Simplified Chinese keys checked,
  0 failures.
- `git diff --check` passed; the command reported only repository-wide LF-to-CRLF notices
  from the existing working tree.

Remaining risk:

- RimWorld job/Lord behavior and holder save/load timing require the manual game matrix
  above. No automated gameplay test was added, per the user's direction that this behavior
  must be verified in game.
