# Shuttle Holder Launch Transfer Lifecycle Design

Status: M6.0 research/design only. This document does not authorize code changes or launch-blocker removal.

Date: 2026-05-01

Scope:

- Research the current modular shuttle launch, world travel, and incoming impact lifecycle.
- Design how shuttle-owned custom holders can travel safely without becoming ordinary cargo truth.
- Cover Habitat and Medical Bay holder contents separately.
- Keep current occupied-holder launch blockers until implementation and playtest prove transfer safety.

Related detailed audits:

- `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md`
- `plans/HABITAT_RECREATION_LAUNCH_TRANSFER_AUDIT.md`
- `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md`

Out of scope:

- No C# implementation.
- No XML or language changes.
- No launch behavior change.
- No Habitat behavior change.
- No Medical Bay behavior change.
- No conversion of Habitat occupants or Medical Bay patients into ordinary cargo as a permanent model.

## Current Launch Lifecycle

The current shuttle-owned launch path is:

1. UI/command builds a `ConfirmLaunchCommand`.
2. `ShuttleController.BuildLaunchExecutionInput(...)` rebuilds launch profile, runtime state, cargo snapshot, readiness issues, and arrival action at confirmation time.
3. `ElectricShuttleLaunchService.ExecuteLaunch(...)` validates, prepares launch transfer, spends stored shuttle energy, commits cargo handoff, spawns leaving skyfallers, finalizes committed cargo, and notifies module runtime launch success.
4. `LaunchCargoTransaction.PlanLaunchCargoHandoffs(...)` resolves the vanilla `CompTransporter` group through the cargo backend.
5. `LaunchCargoTransaction.TryCommitSingleHandoff(...)` creates an `ActiveTransporter`, creates a new `ActiveTransporterInfo`, moves `plan.SourceTransporter.GetDirectlyHeldThings()` into `activeTransporter.Contents.innerContainer`, then calls `activeTransporter.Contents.SetShuttle(plan.SourceTransporter.parent)` for the shuttle host.
6. `ActiveTransporterInfo.SetShuttle(...)` despawns the shuttle if spawned, adds/transfers the shuttle Thing into `ActiveTransporterInfo.innerContainer`, and stores the private shuttle reference.
7. `DefaultShuttleSkyfallerFactory.CreateLeavingSkyfaller(...)` wraps the `ActiveTransporter` in the modular leaving skyfaller.
8. `FlyShipLeaving.LeaveMap()` creates a `TravellingTransporters` world object, adds matching group `ActiveTransporterInfo` instances to it, sets `Contents = null` on the leaving skyfaller, and destroys the leaving skyfaller.
9. `TravellingTransporters.ExposeData()` deep-saves its `List<ActiveTransporterInfo> transporters`; each `ActiveTransporterInfo` deep-saves `innerContainer`, `sentTransporterDef`, the shuttle reference, and related transport state. During world travel `AddTransporter(..., justLeftTheMap: true)` passes top-level pawns in `ActiveTransporterInfo.innerContainer` through world-pawn handling and sets `savePawnsWithReferenceMode = true`.
10. Arrival action runs from `TravellingTransporters.DoArrivalAction()`. For map landing with `TransportersArrivalAction_LandInSpecificCell(..., landInShuttle: true)`, vanilla calls `TransportersArrivalActionUtility.DropShuttle(...)`.
11. `DropShuttle(...)` removes world-pawn status from top-level pawns, calls `transporter.RemoveShuttle()`, moves all remaining top-level `transporter.innerContainer` contents into the shuttle's `CompTransporter.innerContainer`, creates or reuses a `TransportShip`, and calls `transportShip.ArriveAt(...)`.
12. `ShipJob_Arrive.TryStart()` spawns the shuttle's `arrivingSkyfaller` with the shuttle Thing as its inner thing.
13. `ModularShuttleIncoming.Impact()` currently calls `NotifyControllerArrived(shuttle)` before `base.Impact()`.
14. `ShuttleIncoming.SpawnThings()` and `Skyfaller.Impact()` then place the shuttle on the map, clear/destroy remaining skyfaller contents, and destroy the incoming skyfaller.

Current custom holder gap:

- Launch cargo handoff only moves the current `CompTransporter.GetDirectlyHeldThings()` into `ActiveTransporterInfo`.
- Habitat and Medical Bay holders are independent `IThingHolder` comps on the shuttle. Their contents are not top-level transporter cargo, not included in arrival option holder lists, and not restored by vanilla `DropShuttle`.
- Vanilla world-pawn handling during `TravellingTransporters.AddTransporter(...)` and `RemovePawnsFromWorldPawns(...)` only scans top-level `ActiveTransporterInfo.innerContainer` pawns. It does not understand "this pawn is inside a shuttle module holder and should return there on arrival."
- This is why occupied-holder launch blockers exist. They fail closed until a holder-transfer policy exists.

## Where The Manifest Should Live

Recommended durable owner: a dedicated comp on the original shuttle host, for example `CompShuttleHolderLaunchTransferState`.

Reasoning:

- The original shuttle Thing is deliberately placed into `ActiveTransporterInfo.innerContainer` by `SetShuttle(...)`.
- `TravellingTransporters` deep-saves `ActiveTransporterInfo`, which deep-saves the shuttle Thing while in world travel.
- The same shuttle Thing is recovered by `DropShuttle(...)` and then placed into the incoming skyfaller, so a shuttle comp can survive the full launch/world/arrival chain.
- The comp can be owned by the shuttle, not by cargo, UI, profile, or a transient skyfaller.
- A shuttle comp can also participate in normal save/load reconciliation once the shuttle is spawned again.

Rejected locations:

- `ShuttleProfile`: derived, non-persisted capability snapshot. It must not store live pawns, holder records, or transfer state.
- Read models: UI projections only. They must not become ownership or launch-transfer truth.
- `ShuttleCargoSnapshot`: display-only cargo projection. It is rebuilt from cargo backend state and does not own Things.
- Original outgoing skyfaller: too transient. It is destroyed after `LeaveMap()` hands contents to `TravellingTransporters`.
- Incoming skyfaller: too late for world travel save/load and rollback; it only exists after arrival begins.
- `ActiveTransporterInfo` custom attached state: vanilla type cannot be extended safely without patching/subclassing arrival actions. It can carry exported Things, but not shuttle-specific manifest semantics by itself.
- World object comp alone: possible later, but it splits state away from the shuttle Thing and complicates restore when vanilla moves the shuttle out of the world object's transporter list.

Manifest storage model:

- Store stable manifest records on the shuttle comp.
- Store record snapshots and Thing IDs, plus optional references only when safe.
- Do not deep-save duplicate pawns in the manifest. The actual Things should travel in existing vanilla containers.
- Treat the manifest as the source of "where this exported Thing must return," not as a second Thing owner.

## Export Transaction Design

Export should happen after the vanilla `ActiveTransporterInfo` exists and before the shuttle is fully handed to the leaving skyfaller.

Recommended integration point:

- Extend launch transfer with a separate shuttle-holder transaction that runs inside `LaunchCargoTransaction.TryCommitSingleHandoff(...)` or a nearby launch service boundary.
- Sequence:
  1. Move vanilla transporter cargo into `activeTransporter.Contents.innerContainer`.
  2. Export shuttle-owned custom holders into the same `activeTransporter.Contents.innerContainer`.
  3. Write manifest onto the shuttle transfer-state comp.
  4. Call `activeTransporter.Contents.SetShuttle(shuttleHost)`.

Why export to `ActiveTransporterInfo.innerContainer`:

- Vanilla `TravellingTransporters.AddTransporter(...)` only handles top-level pawns in `ActiveTransporterInfo.innerContainer` for world-pawn save/reference behavior.
- `DropShuttle(...)` will later move the remaining top-level contents into the shuttle's `CompTransporter.innerContainer`, which gives the incoming shuttle a recoverable staging area before player-facing unload jobs run.
- This keeps exported holder contents visible to vanilla travel containers without declaring them permanently normal cargo.

Transaction responsibilities:

- Collect Habitat and Medical Bay exports independently.
- Snapshot enough record data to reconstruct each holder after arrival or rollback.
- Move real Things out of the custom holder into the active transporter top-level container.
- Mark live holder records as launch-exported or clear/suspend them so save/load reconciliation cannot delete record metadata while the Things are no longer held.
- Write all metadata to the shuttle transfer-state manifest.
- Roll back to the original holder if any later launch step fails before the world object owns the active transporter.

Rollback before launch leaves the map:

- Move each exported Thing back from `ActiveTransporterInfo.innerContainer` or `CompTransporter.innerContainer` to its original holder.
- Rebuild original Habitat/Medical Bay record lists from the manifest.
- Clear the manifest only after all Things and records are restored.
- If a Thing is missing during rollback, log an error with manifest ID and do not silently clear the record.
- If a holder no longer exists during rollback while the map is still available, safe-eject/drop the Thing near the shuttle instead of deleting it.

Preventing holder reconciliation from clearing records:

- Do not rely on normal live records while exported Things are absent from the holder.
- Either:
  - clear live records after manifest capture and let restore reconstruct them, or
  - add a narrow "launch transfer in progress" state that makes reconciliation preserve exported records.
- The simpler first implementation should make the manifest authoritative during export and reconstruct records on restore/rollback.

## Restore Transaction Design

Restore should run before vanilla or shuttle jobs can unload exported holder contents as ordinary cargo/passengers.

Recommended restore point:

- `ModularShuttleIncoming.Impact()` before `base.Impact()` is the safest first hook.
- At this point the incoming skyfaller still contains the shuttle Thing, the shuttle can access its `CompTransporter.innerContainer`, and the player-facing unload job has not ticked.
- The current `NotifyControllerArrived(shuttle)` call happens before `base.Impact()`. A future implementation should restore first, call `base.Impact()` to spawn the shuttle, then notify the controller after the shuttle is on the map if that ordering is validated. At minimum, restore must occur before any read-model/arrival code observes exported holder state as empty or as cargo.

Where to find exported Things on arrival:

- For shuttle map landing through `DropShuttle(...)`, exported holder Things are expected in the recovered shuttle's `CompTransporter.innerContainer`, because `DropShuttle(...)` transfers all remaining top-level active transporter contents into the shuttle transporter before spawning the incoming skyfaller.
- For alternate arrival actions, exported Things may remain in `ActiveTransporterInfo.innerContainer`, be moved to a caravan, or be destroyed/lost by vanilla fallback. The first implementation should restrict or block unsupported arrival actions when a holder manifest is present.

Restore steps:

1. Read shuttle transfer-state manifest.
2. For each manifest entry, find the real Thing by thing ID in:
   - shuttle `CompTransporter.innerContainer`,
   - incoming skyfaller contents if needed,
   - any explicitly tracked active transporter container if a future custom arrival action exposes it.
3. Remove the Thing from the staging container.
4. Add it back to the correct Habitat or Medical Bay holder.
5. Reconstruct the corresponding record snapshot.
6. Clear treatment reservations or other in-flight session state that must not survive.
7. Verify each restored Thing is held by the expected holder and not also present in cargo.
8. Clear manifest entries only after successful restore.

Avoiding double-spawn:

- Exported holder Things must be removed from `CompTransporter.innerContainer` before `ShipJob_Unload` can process them.
- Exported holder Things must not remain in skyfaller `innerContainer` when `base.Impact()` runs, or `Skyfaller.SpawnThings()` can place them on the map and `Skyfaller.Impact()` can clear remaining contents.
- Restore must assert that each manifest Thing has exactly one owner after restore.

Holder missing fallback:

- If the target holder no longer exists, is disabled, or has zero capacity after arrival, safe-eject/drop the Thing near the shuttle after it is spawned.
- Keep a manifest error entry or DevMode log so the player/developer sees that restore degraded to eject.
- Medical Bay patients should not be silently converted to Habitat or cargo.
- Habitat occupants should not be silently converted to Medical Bay or cargo.

Thing missing fallback:

- Log an error with holder type, record type, thing ID, label, and manifest version.
- Do not silently clear the record until the player/developer has a diagnostic path.
- If a reference exists but the Thing is destroyed, mark the manifest entry resolved as destroyed only after logging and cleaning records deliberately.

## Habitat / Recreation Holder Transfer Design

Current code shape:

- Root `habitatHeldThings` holder.
- Sleeping records.
- Dining records.
- Dining food Things held in the same root holder.
- Joy records.
- Save/load reconciliation that removes invalid records when held Things are missing, unless no map is available in some paths.

Design boundary:

- The current implementation uses `CompShuttleHabitatOccupancy` and `ShuttleHabitatModuleDef` for sleep, dining, and joy holder state.
- Recreation Room modules are separate gameplay content even though they currently reuse the Habitat def/profile plumbing for joy capability.
- `Defs/ShuttleModules/ShuttleHabitatModules_Recreation.xml` defines `CT_Shuttle_RecreationRoom_*` modules with `habitatSupportsSleep=false`, `habitatSupportsDining=false`, and `habitatSupportsJoy=true`.
- M6.2A must handle only Living Habitat sleep/dining state.
- Recreation Room joy occupants must be handled by a separate M6.2B plan/spike.
- Medical Bay patients remain separate and are not part of either M6.2A or M6.2B.

M6.2A Living Habitat manifest entries should be separate by activity:

- Sleep occupant:
  - pawn thing ID,
  - pawn label,
  - original record mode,
  - admission/start tick,
  - any rest-related tick values currently stored.
- Dining occupant:
  - pawn thing ID,
  - food thing ID,
  - food def/label/count snapshot,
  - chew ticks / dining start tick,
  - current dining record values.
- Orphan held dining food/unknown held pawn:
  - keep explicit manifest entries rather than letting restore guess, but M6.2A should fail closed if an unknown held pawn cannot be classified as sleep or dining.

M6.2B Recreation Room manifest entries should be separate from M6.2A:

- Joy occupant:
  - pawn thing ID,
  - joy kind defName,
  - joy start tick,
  - joy ticks,
  - joy gain/max tick values.
- Recreation Room module availability and joy-kind support must be checked independently from sleep/dining Habitat availability.

Living Habitat export rules:

- Export all Things needed by the records together. Dining pawn and dining food must not be split.
- During export, manifest becomes the record source. Live Habitat records should be suspended/cleared or reconciliation must be aware of exported entries.
- On rollback/restore, rebuild records only after all required Things are back in `habitatHeldThings`.
- If dining food is missing on restore, restore/eject the pawn and log the missing food. Do not create replacement food.
- If pawn is missing but food exists, return/drop food using existing Habitat food recovery patterns.
- Do not export `joyOccupants` in M6.2A. A joy occupant should keep blocking launch until the Recreation Room transfer path is implemented.

After Living Habitat restore:

- `CompShuttleHabitatOccupancy.CompTick()` should resume normal `TickSleepingOccupants`, `TickDiningOccupants`, and `TickHeldThings`.
- `TickJoyOccupants` is out of scope for M6.2A and belongs to M6.2B.
- Habitat UI should rebuild from the holder/records.
- Any preserved elapsed-time semantics need a design choice: either time-in-flight counts through saved game ticks, or record start ticks are reset/adjusted on restore. First implementation should keep record fields unchanged and document that full in-flight rest/dining progression is not simulated unless explicitly added.

## Medical Bay Transfer Design

Medical Bay state currently includes:

- Root `medicalHeldThings` holder.
- Patient records.
- Treatment reservations.
- Passive comfort ticking while the shuttle is spawned.
- Doctor-assisted Tend jobs that target the shuttle interaction cell while the patient remains held.
- A launch blocker while any patient is held.

Medical Bay manifest entries should include:

- patient pawn thing ID,
- patient label,
- admission mode,
- admission tick,
- last known medevac reason/severity labels,
- was-downed-on-admission flag,
- any future patient state fields added to `ShuttleMedicalPatientRecord`.

Medical Bay export rules:

- Active treatment sessions must block launch. A patient with an active treatment reservation or a doctor Tend job in progress should not export.
- Before export, clear treatment reservations deliberately. Reservations reference spawned doctors and map jobs, and they should not survive world travel.
- Do not export doctors through the patient holder.
- Do not mix Medical Bay patient records with Habitat records.
- Patient health should continue only according to normal RimWorld world/held pawn semantics for top-level active transporter pawns. Medical Bay passive comfort and treatment ticks should not run while the shuttle is unspawned/world-traveling unless a later plan implements in-flight ticking.

Restore rules:

- Restore patient pawns to `medicalHeldThings`.
- Rebuild patient records from manifest.
- Keep treatment reservations empty.
- If the Medical Bay module is missing/unpowered/full after arrival, safe-eject the patient rather than silently cargo-converting or deleting them.
- If restore fails and a map is available, eject/drop the patient near the shuttle with a clear log/message path.

When the launch blocker can be cancelled:

- Only after M6.3 or later proves Medical Bay patient transfer through launch, world travel, save/load, incoming impact, restore fallback, and failure rollback.
- The blocker should remain active for:
  - active treatment sessions,
  - unsupported arrival actions,
  - missing transfer-state comp,
  - manifest version mismatch,
  - failed prelaunch export validation.

## Failure Paths

Cargo commit failure:

- Holder export transaction must roll back before energy/runtime launch success is finalized.
- Restore all exported Things and records to original holders.
- If rollback cannot find a Thing, log error and fail launch.

Skyfaller creation/spawn failure:

- Existing launch service already rolls back runtime and committed cargo. Holder export must hook into the same rollback path.
- Move exported Things out of active transporter or transporter cargo staging and back to holders.
- Clear manifest only after rollback succeeds.

Save/load during outgoing skyfaller:

- Outgoing skyfaller deep-saves its `innerContainer`, which contains `ActiveTransporter`.
- `ActiveTransporter` deep-saves `ActiveTransporterInfo`.
- The shuttle comp manifest must survive because the shuttle Thing is inside `ActiveTransporterInfo.innerContainer`.
- Exported top-level pawns should be handled by `ActiveTransporterInfo.savePawnsWithReferenceMode` only after the world object owns the transporter. A dev spike must verify outgoing-skyfaller save/load before allowing live play.

Save/load during world travel:

- `TravellingTransporters` deep-saves transporters and resets each `ActiveTransporterInfo.parent` on post-load.
- Shuttle transfer manifest on the shuttle comp should survive inside the saved transporter contents.
- Top-level exported pawns should survive through world-pawn reference mode.

Arrival holder missing:

- Do not recreate missing modules silently.
- Eject/drop the Thing if a map is available.
- Leave a diagnostic manifest/log entry.
- Continue blocking future launch if unresolved entries remain.

Manifest exists but Thing missing:

- Treat as data loss risk.
- Log error with full manifest diagnostics.
- Do not silently clear unless the Thing is confirmed destroyed and the record cleanup is deliberate.

Thing exists but record missing:

- Reconstruct from minimal manifest data if possible.
- If no matching record data exists, restore the Thing to a safe holder only if the holder can classify it as "Recovered"; otherwise eject/drop.
- Log the mismatch.

Holder restore succeeded but base impact tries to spawn:

- This must be prevented by removing restored Things from all staging containers before `base.Impact()` and before transport-ship unload jobs.
- Add assertions in DevMode after restore.

Shuttle destroyed:

- If destroyed on-map, use existing holder safe-eject/drop behavior for held Things and cargo-staged exported Things.
- If destroyed with no map, preserve manifest and contained Things where possible and log an error. A later implementation may need a world-object fallback or explicit loss policy; do not silently delete pawns.

Unsupported arrival action:

- First implementation should either block those arrival actions when a holder manifest would be exported or implement a custom action wrapper that restores before vanilla action consumes transporter contents.
- `FormCaravan` is especially risky because it removes top-level pawns and gives the shuttle to caravan inventory. Do not allow it with custom holder occupants until a separate caravan restore policy exists.

## Minimal Implementation Route

### M6.1: Dev-only dummy holder transfer spike

Goal:

- Prove the manifest/export/restore lifecycle without enabling player-facing launch of Habitat or Medical Bay occupants.

Suggested scope:

- Add transfer-state comp and a minimal manifest type.
- Export a controlled test Thing or DevMode-only selected holder occupant to top-level `ActiveTransporterInfo.innerContainer`.
- Restore before incoming impact.
- Keep normal blockers active outside DevMode spike.

Acceptance:

- Launch, world travel, save/load during travel, and map landing preserve the test Thing.
- Restore removes the test Thing from cargo staging before unload.
- Rollback on skyfaller creation failure returns the Thing.
- No ordinary gameplay launch blocker is removed.

Forbidden:

- No regular Habitat/MedicalBay transfer.
- No player-facing launch permission.
- No cargo conversion semantics.

Implementation note, 2026-05-01:

- Added `CompShuttleHolderLaunchTransferState` to the shuttle host as a shuttle-owned state comp for M6.1 only.
- The comp owns a DevMode-only `devTestHeldThings` dummy holder and a minimal manifest; it does not participate in ordinary cargo UI, Habitat records, Medical Bay patient records, or treatment reservations.
- Added `ShuttleHolderLaunchManifest` / `ShuttleHolderLaunchManifestEntry` with version, holder kind, thing ID, def name, label, source holder, export tick, transfer phase, and debug notes.
- Added `ShuttleHolderLaunchTransferService` for DevTest-only export, rollback, restore, clear, and dump behavior.
- Export is wired after cargo commit succeeds and before leaving skyfaller spawn. It moves only DevTest holder contents into the shuttle handoff `ActiveTransporterInfo.innerContainer`.
- If export fails, the service attempts to roll the dummy contents back to `devTestHeldThings` before cargo rollback. If leaving skyfaller spawn fails later, holder rollback runs before existing cargo rollback.
- Restore is wired in `ModularShuttleIncoming.Impact()` before `base.Impact()`. The service first searches the recovered shuttle `CompTransporter.GetDirectlyHeldThings()` cargo staging container, then the incoming skyfaller inner container, and moves matching manifest Things back into `devTestHeldThings`.
- Restore clears the manifest only after all entries are restored. Missing Things or failed restores are logged with manifest diagnostics and are not silently cleared.
- DevMode gizmos allow adding ordinary map item Things to the dummy holder, dumping the manifest, clearing the manifest, and ejecting dummy holder contents.
- Habitat and Medical Bay occupied launch blockers remain active. M6.1 does not transfer real Habitat occupants, Medical Bay patients, Habitat records, Medical Bay patient records, or treatment/session state.
- Unsupported arrival modes such as caravan arrival remain out of scope. M6.1 validates only the map-landing shuttle lifecycle.
- Verification: XML parse passes for active `Defs` and `Languages` and Release build passes with 0 warnings and 0 errors.

M6.1.1 wiring / safety polish note, 2026-05-01:

- Confirmed `CompProperties_ShuttleHolderLaunchTransferState` is wired directly in `Defs/ModularShuttle/Shuttle_HostThingDefs.xml` on `CT_ModularShuttleHost`, so DevMode selection of the actual shuttle host exposes the M6.1 dummy holder gizmos.
- `ModularShuttleIncoming.Shuttle` now scans the incoming skyfaller `innerContainer` for a `ThingWithComps` with `CompModularShuttleCore` before falling back to index zero. This keeps the lookup aligned with the real shuttle host rather than relying only on container ordering.
- M6.1 restore failure remains non-blocking for `base.Impact()`: the spike logs manifest diagnostics in DevMode and ordinary landing continues. This avoids broad incoming-impact behavior changes, but means failed DevTest restore may still let vanilla landing/unload behavior handle whatever remains in staging. Formal Habitat/MedicalBay transfer must revisit this before blockers are relaxed.
- The DevMode clear-manifest gizmo text now explicitly says it clears only the manifest and does not move or recover Things; clearing during an exported test can prevent automatic restore.
- M6.1.1 still handles only the DevTest holder. It does not transfer Habitat occupants, Medical Bay patients, Habitat records, Medical Bay records, or treatment reservations, and it does not relax occupied-holder launch blockers.

M6.1.2 checkpoint, 2026-05-01:

- In-game hand testing confirmed ordinary item Things such as packaged survival meals and pistols can be added to the DevTest dummy holder and ejected back to the map.
- In-game hand testing confirmed DevTest holder items survive normal shuttle launch and map landing, then can be ejected from the dummy holder after arrival.
- In-game hand testing confirmed DevTest holder items also survive save/load while the shuttle is in world travel, then restore to the dummy holder after landing.
- No tested DevTest item was observed to disappear, duplicate, remain as ordinary cargo, or be spawned by incoming impact before dummy-holder restore.
- This checkpoint validates only the M6.1 dummy item container lifecycle. It still does not validate pawn/world-pawn handling, Habitat record reconstruction, Medical Bay patient record reconstruction, treatment-session handling, caravan arrival, or formal blocker relaxation.
- M6.2 should build on this by auditing Living Habitat and Recreation Room records separately; it should not assume joy occupants, Medical Bay patients, or other pawn holder categories are safe just because DevTest items are safe.

### M6.2A.0: Living Habitat / Recreation boundary audit

Goal:

- Freeze the design boundary before exporting real pawns: Living Habitat sleep/dining transfer is not the same feature as Recreation Room joy transfer.

Audit result, 2026-05-01:

- `CompShuttleHabitatOccupancy` currently owns one root `habitatHeldThings` holder and three record lists: `sleepingOccupants`, `diningOccupants`, and `joyOccupants`.
- `ShuttleHabitatOccupantRecord` stores sleep state: pawn reference, rest start tick, rested ticks, and sleeping flag.
- `ShuttleHabitatDiningOccupantRecord` stores dining state: pawn reference, food reference, dining start tick, chew ticks left/total, dining flag, and finalized flag.
- `ShuttleHabitatJoyOccupantRecord` stores Recreation Room state: pawn reference, joy kind, joy start tick, joy ticks, joy gain rate, max joy ticks, and joying flag.
- The current launch readiness and launch validation blocker uses `CompShuttleHabitatOccupancy.HasAnyOccupants`, so sleep, dining, and joy occupants all still block launch together.
- Existing installable Recreation Room XML is joy-only: `CT_Shuttle_RecreationRoom_*` modules set sleep/dining support false and joy support true.
- M6.2A must not export or restore `joyOccupants`; they remain blocked until M6.2B.
- M6.2A must fail closed if the holder contains an unclassified pawn, a joy-only pawn, or dining records whose food cannot be exported together with the pawn.
- Installable sleep/dining Living Habitat XML exists in `Defs/Habitat/Shuttle_HabitatModuleDefs.xml`, so M6.2A can be playtested with `CT_Shuttle_Habitat_I` through `CT_Shuttle_Habitat_IV` without adding new module XML.
- The detailed M6.2A.0 audit is recorded in `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md`.

Forbidden:

- No C# behavior change in this audit.
- No XML module change in this audit.
- No launch blocker relaxation.
- No Recreation Room transfer.
- No Medical Bay transfer.
- Verification: XML parse passes for active `Defs` and `Languages`, and Release build passes with 0 warnings and 0 errors.

### M6.2A: Living Habitat-only transfer

Goal:

- Allow Living Habitat sleep/dining occupants to launch only through a proven holder-transfer policy.

Scope:

- Snapshot sleep and dining records only.
- Export sleep pawns, dining pawns, and related dining food.
- Restore Living Habitat holder and sleep/dining records on map landing.
- Block unsupported arrival actions.
- Keep Recreation Room joy occupants blocking launch.

Acceptance:

- Sleeping and dining occupants survive launch/world/save-load/arrival.
- Dining food is restored or safely dropped with diagnostics.
- Habitat UI and sleep/dining ticks resume after landing.
- Rollback restores original holder state.
- Joy occupants are not exported and still block launch.

Forbidden:

- No Recreation Room joy transfer.
- No Medical Bay patient transfer.
- No staff holder.
- No permanent cargo conversion.

M6.2A.1 manifest extension note, 2026-05-01:

- The shuttle holder launch manifest schema can now represent Living Habitat sleep and dining records without moving real Habitat contents.
- Added holder kinds `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood`.
- Added activity kinds `Sleep` and `Dining`, with activity IDs used to pair dining pawn and dining food entries for later transactional restore.
- Added Scribed fields for sleep state (`restStartTick`, `restedTicks`, `isSleeping`) and dining state (`foodThingID`, food def/label/count, `diningStartTick`, `chewTicksLeft`, `chewTicksTotal`, `isDining`, `finalized`).
- Added primitive-field manifest helpers for future Living Habitat export code. They do not depend on Habitat record types and are not currently connected to launch, export, restore, UI, or blockers.
- M6.2A.1 does not transfer real Habitat occupants, does not modify `CompShuttleHabitatOccupancy`, does not relax `HasAnyOccupants`, and does not support Recreation Room joy or Medical Bay patients.
- Verification: XML parse passes for active `Defs` and `Languages`, and Release build passes with 0 warnings and 0 errors.

M6.2A.2 DevMode export spike note, 2026-05-01:

- `CompShuttleHabitatOccupancy` now owns narrow DevMode-only helpers that validate Living Habitat state, snapshot sleep/dining records into manifest entries, and move sleep pawns plus dining pawn/food pairs into a private `ActiveTransporterInfo.innerContainer` staging holder owned by `CompShuttleHolderLaunchTransferState`.
- That staging holder is local to the M6.2A.2 spike: `CompShuttleHolderLaunchTransferState.devHabitatLivingActiveTransporter.innerContainer`. It is not the formal cargo-commit/leaving-skyfaller launch handoff `ActiveTransporterInfo`; the real handoff path is handled separately by the later M6.2A.4 spike.
- The test entry point is explicit DevMode gizmos on the shuttle: `[DEV] Export Habitat living spike` and `[DEV] Rollback Habitat living export`. This gives an export/rollback seam without changing production launch validation.
- Export is manifest-authoritative: live sleep/dining records are removed only after their associated Things move successfully; rollback reconstructs records from manifest fields and clears the manifest only after all Habitat living entries return.
- Dining uses `ActivityID` as the transaction key. The dining pawn and dining food must both move or rollback together; partial failure marks both entries failed and attempts rollback.
- Joy occupants, unknown held pawns, invalid records, and orphan dining food fail closed. Recreation Room joy transfer remains M6.2B, and Medical Bay patients remain M6.3.
- M6.2A.2 does not implement incoming restore. `ModularShuttleIncoming` continues to restore only M6.1 DevTest entries; Habitat living entries are ignored there until the later real launch handoff / incoming restore phase.
- Formal Habitat/Medical Bay launch blockers remain active. The spike is not a player-facing holder transfer policy and should be rolled back before normal play.
- Verification: XML parse passes for active `Defs` and `Languages`, and Release build passes with 0 warnings and 0 errors.

M6.2A.2.1 safety polish note, 2026-05-01:

- Any active shuttle holder-transfer manifest now blocks launch readiness and explicit launch validation through `CT_Shuttle_Issue_HolderTransferManifestActive` / `CT_Shuttle_Launch_Failed_HolderTransferManifestActive`. This prevents accidental normal launch after a DevMode local staging export empties the live Habitat holder.
- Habitat living export refuses to start unless the local staging holder is empty, so old staged Things cannot mix with a new manifest/export transaction.
- The default DevMode `Clear holder transfer manifest only` action refuses manifests containing `HabitatSleep`, `HabitatDiningPawn`, or `HabitatDiningFood` entries. Habitat living exports must use rollback so staged Things and live records stay paired.
- These guards do not implement incoming restore, do not relax Habitat or Medical Bay blockers, do not support joy occupants, and do not make M6.2A.2 a formal launch transfer policy.

M6.2A.3 DevMode restore spike note, 2026-05-01:

- Added `[DEV] Restore Habitat living from local staging`, which restores only from `CompShuttleHolderLaunchTransferState.devHabitatLivingActiveTransporter.innerContainer`.
- Sleep restore finds the pawn by manifest thing ID, returns it to `CompShuttleHabitatOccupancy.habitatHeldThings`, and rebuilds `ShuttleHabitatOccupantRecord` with `restStartTick`, `restedTicks`, and `isSleeping`.
- Dining restore groups `HabitatDiningPawn` and `HabitatDiningFood` by `ActivityID`; pawn and food must both exist and restore together before `ShuttleHabitatDiningOccupantRecord` is rebuilt. A missing side fails the group and does not clear manifest.
- Successful restore requires the local staging holder to be empty afterward, then removes only Habitat living manifest entries. DevTest entries, if present, are preserved.
- Failure marks relevant entries failed, logs thing ID / label / `ActivityID` diagnostics, and leaves manifest active so the launch guard remains in force.
- M6.2A.3 is still a local staging restore spike only. It does not modify `ElectricShuttleLaunchService`, does not connect `ModularShuttleIncoming.Impact()`, does not relax Habitat or Medical Bay blockers, does not support joy occupants, and does not support caravan arrival.

M6.2A.4 DevMode real launch handoff spike note, 2026-05-01:

- Added `[DEV] Enable next Habitat living launch transfer spike`, a one-shot DevMode permission on the shuttle holder-transfer comp. The flag is cleared after the next launch attempt succeeds or fails.
- Launch validation still blocks normal Habitat occupants. With the one-shot flag active, validation skips the Habitat occupied blocker only when `CompShuttleHabitatOccupancy` prevalidates all holder contents as supported sleep/dining records. Joy occupants, unknown pawns, orphan dining food, invalid records, active manifests, and Medical Bay patients still block launch.
- `ElectricShuttleLaunchService` exports Habitat living entries after cargo commit and before leaving skyfaller spawn, using the real committed shuttle handoff `ActiveTransporterInfo.innerContainer`. The local staging holder is not used for this export.
- If Habitat living export fails, the service rolls back the Habitat transaction and any DevTest export before cargo/runtime rollback. If leaving skyfaller spawn later fails, Habitat living export is rolled back before cargo rollback.
- `ModularShuttleIncoming.Impact()` continues to call the holder-transfer service before `base.Impact()`. The service now restores both DevTest entries and Habitat living entries; Habitat living restore reads from shuttle cargo staging and incoming skyfaller contents, rebuilds sleep/dining records, and removes restored Things before vanilla impact can spawn them as ordinary cargo.
- Dining restore remains all-or-nothing by `ActivityID`: pawn and food must both restore before the dining record is rebuilt. Missing pawn or food marks the group failed and does not clear manifest.
- On incoming restore failure, the service leaves manifest active and attempts to quarantine found Habitat living manifest Things into the local staging holder to avoid ordinary cargo spawn. This is still a DevMode spike and not a final failure policy.
- No formal blocker relaxation, joy transfer, Medical Bay patient transfer, Medical Bay treatment change, caravan arrival support, or permanent cargo conversion was added.

M6.2A.4.1 restore safety polish note, 2026-05-01:

- Incoming Habitat living restore is now manifest-driven, not gated by `Prefs.DevMode`. DevMode still gates only the one-shot action that starts the M6.2A.4 real launch handoff spike.
- This keeps save/load safe if the player enables the spike, launches with a Habitat living manifest in flight, then disables DevMode before landing. Restore still runs before `base.Impact()` so exported sleep pawns and dining pawn/food pairs are not treated as ordinary cargo solely because DevMode is off.
- Restore failure continues to keep manifest entries active and log entry diagnostics, including thing ID, `ActivityID`, and transfer phase. The M6.2A.4 behavior where `base.Impact()` continues after the restore service returns remains unchanged for this polish pass.
- No formal Habitat blocker relaxation, joy transfer, Medical Bay patient transfer, caravan arrival support, or permanent cargo conversion was added.

M6.2A.4.2 dining food identity polish note, 2026-05-01:

- Habitat living launch transfer must preserve manifest Thing identity. Sleep/dining export and restore now use non-merging `ThingOwner` transfers for manifest Things so stackable dining food cannot merge into ordinary cargo stacks and disappear under the saved `thingID`.
- Incoming restore can recover a single unambiguous matching dining food stack by def/count if an older manifest was exported before the no-merge guard and the original food Thing was merged. Ambiguous matches still fail closed and keep manifest diagnostics.
- This is still spike safety work only: no formal blocker relaxation, joy transfer, Medical Bay patient transfer, caravan arrival support, or permanent cargo conversion was added.

M6.2A.4.3 playtest checkpoint note, 2026-05-01:

- Hand testing confirmed the formal safety gate still blocks Habitat occupants when the DevMode one-shot flag is not enabled.
- With `[DEV] Enable next Habitat living launch transfer spike` enabled, a shuttle carrying one sleeping Habitat pawn and one dining Habitat pawn plus packaged survival meal exported to the real launch `ActiveTransporterInfo.innerContainer` with three manifest entries: `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood`.
- After world travel, save/load, and landing, the tester observed no lost Habitat pawns and no cargo loss. Ordinary cargo/animal arrival behavior remained intact in that scenario, but Recreation Room joy occupants, Medical Bay patients, caravan arrival, and formal blocker relaxation remain outside this checkpoint.
- The checkpoint supports advancing toward the next design/implementation decision, but M6.2A remains a DevMode spike until a formal blocker-relaxation milestone is explicitly implemented and verified.

M6.2A.5.0 formal readiness audit note, 2026-05-01:

- Added `plans/HABITAT_LIVING_FORMAL_TRANSFER_READINESS.md` as the design audit for promoting the M6.2A.4 one-shot spike to a normal Living Habitat sleep/dining launch path.
- The audit concludes that the real launch lifecycle shape is promising: export after cargo commit and before leaving skyfaller spawn, manifest persisted on the shuttle comp, restore before incoming `base.Impact()`, and rollback before cargo rollback are still the recommended formal positions.
- The current spike cannot be formalized as-is because validator/readiness/export still depend on `DevHabitatLivingRealLaunchSpikeEnabled`, `Prefs.DevMode`, and Dev/spike methods or log notes.
- Superseded status: M6.2A.5.1 has since removed that dependency from the formal sleep/dining launch path; the one-shot flag discussion remains historical context for the audit.
- Formalization should extract non-Dev sleep/dining transfer validation and export helpers, keep local staging DevMode tools as debug aids, and keep joy occupants, unknown holder contents, active manifests, unsupported arrival modes, and Medical Bay patients fail-closed.
- The audit recommends M6.2A.5.1 as a narrow formal gate plus automatic formal export trigger. A validator-only change is explicitly unsafe because it would allow occupied Habitat launches without moving occupants into the holder-transfer lifecycle.
- Restore failure policy remains the largest formalization risk: before blocker relaxation is fully safe, unresolved manifest Things must not be left in ordinary cargo staging where `base.Impact()` or unload paths can treat them as normal cargo.

M6.2A.5.1 formal gate/export extraction note, 2026-05-01:

- Living Habitat sleep/dining launch transfer is now a formal launch path rather than a DevMode one-shot path.
- `CompShuttleHabitatOccupancy` exposes non-Dev `CanTransferLivingForLaunch(...)` and `TryExportLivingForLaunch(...)` helpers. The existing DevMode local staging tools remain debug-only.
- `ShuttleLaunchValidator` and `ShuttleController` readiness now suppress the Habitat occupied blocker only when formal Living Habitat transfer prevalidation accepts the holder state.
- `ElectricShuttleLaunchService` calls the formal Habitat living export after cargo commit and before leaving skyfaller spawn; if skyfaller spawn fails, Habitat living rollback runs before DevTest and cargo rollback.
- Formal Living Habitat transfer still supports only sleep occupants and dining pawn/food pairs. Joy occupants, unknown held pawns, orphan dining food, invalid records, active manifests, null/contents-lost arrival, caravan arrival, and Medical Bay patients remain blocked.
- Incoming restore remains before `base.Impact()` and remains manifest-driven rather than DevMode-gated. No incoming impact rewrite or broad Dev/spike naming cleanup was done in this milestone.

M6.2A.5.1.1 dining food restore allocation note, 2026-05-01:

- A playtest with several dining pawns eating identical packaged survival meals showed that one dining food `ThingID` can disappear while another same-def food stack remains in launch/incoming staging.
- Restore now allocates all Habitat dining food manifest entries as a batch before rebuilding dining records. Exact `ThingID` matches are assigned first; stacks with more items than the manifest count are split; missing exact IDs are recovered first from those remaining exact-split stacks. If no exact-split remainder exists, restore falls back to the older unique matching def/count stack rule.
- This is a recovery policy for stack identity loss during the formal sleep/dining transfer path. It does not expand support to Recreation Room joy, Medical Bay patients, caravan arrival, unsupported holder contents, or permanent cargo conversion.
- If a dining food split is allocated but restore later fails before that activity is restored, the split item is returned to its staging source where possible and the manifest remains diagnostic rather than silently cleared.

M6.2A.5.1.2 mixed sleep/dining restore safety note, 2026-05-01:

- A mixed sleep+dining manifest must not restore sleep first and only then discover that dining cannot restore. Incoming restore now preflights sleep pawn lookup, dining pawn lookup, and dining food allocation before moving any sleep pawn or rebuilding any record.
- This keeps mixed manifests closer to an all-or-nothing restore transaction. If a later holder add still fails, split dining food allocations that have not been restored are rolled back to staging where possible.
- Formal restore failure no longer sends found Habitat living Things directly to invisible Dev staging as the first fallback. It now safe-ejects found unresolved manifest Things near the incoming shuttle when a map/fallback cell is available, then falls back to Dev staging only if safe-eject is unavailable.
- Manifest diagnostics still remain on failure; this is not support for joy occupants, Medical Bay patients, unsupported arrivals, or permanent cargo conversion.

### M6.2B: Recreation Room transfer

Goal:

- Allow Recreation Room joy occupants to launch only after a separate joy-record transfer policy is proven.

Scope:

- Snapshot `ShuttleHabitatJoyOccupantRecord` data.
- Export joy pawns without sleep/dining records.
- Restore joy records only if the arrival shuttle still has powered Recreation Room capability and supports the saved joy kind.
- Otherwise safe-eject or end the joy session with diagnostics.

Acceptance:

- Joy occupants survive launch/world/save-load/arrival.
- Joy kind, joy ticks, gain rate, and max ticks are restored or safely ended.
- Recreation Room UI/read-model state remains consistent.
- Living Habitat sleep/dining and Medical Bay patients are not affected.

Forbidden:

- No sleep/dining transfer in M6.2B.
- No Medical Bay patient transfer.
- No permanent cargo conversion.
- No launch blocker relaxation for unrelated holder categories.

M6.2B.0 audit note, 2026-05-01:

- Added `plans/HABITAT_RECREATION_LAUNCH_TRANSFER_AUDIT.md` as the Recreation Room / joy occupant boundary audit.
- Current joy state is stored in `ShuttleHabitatJoyOccupantRecord`: pawn, joy kind, joy start tick, joy ticks, joy gain rate, max joy ticks, and joying flag.
- Joy occupants share `CompShuttleHabitatOccupancy.habitatHeldThings` with sleep/dining, but `joyOccupants` are a separate record list and must not be treated as M6.2A sleep/dining records.
- M6.2B should use manifest-authoritative export, with future `HabitatJoy` / `Joy` / `HabitatJoyPawn` manifest entries, and should rebuild joy records only after restore moves succeed.
- Joy flight behavior should be a transfer pause for the first implementation: no automatic joy gain during world travel, and normal joy ticking resumes only after a safe restore.
- If the arrival shuttle lacks powered Recreation Room support or the saved joy kind is no longer supported, the future restore path should safe-eject or end the joy session with diagnostics rather than hiding the pawn or letting it spawn as ordinary cargo.
- M6.2B.0 makes no code changes and keeps joy occupants blocked until a dedicated M6.2B implementation proves manifest, local staging, real handoff, mixed restore, and regression coverage.

M6.2B.1 manifest schema note, 2026-05-01:

- The shuttle holder manifest can now express a future Recreation Room joy entry with holder kind `HabitatJoy`, activity kind `Joy`, and record kind `HabitatJoyPawn`.
- Joy manifest entries persist joy kind def/label, joy start tick, joy ticks, joy gain rate, max joy ticks, and whether the pawn was actively joying.
- `AddHabitatJoyEntry(...)` and `RemoveHabitatJoyEntries()` are data helpers only. M6.2B.1 did not connect Habitat joy export, incoming restore, launch validation, readiness issues, or ordinary UI.
- Joy occupants remain blocked by the current formal launch gate until M6.2B.2+ proves local staging, real handoff, restore, and mixed sleep/dining/joy behavior.
- Boundary cleanup: `HabitatJoy` fields belong to M6.2B.1, not M6.2A. M6.2A remains limited to `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood` entries.

M6.2B.2 local staging export/rollback note, 2026-05-01:

- Added a DevMode-only joy local staging spike. It snapshots `ShuttleHabitatJoyOccupantRecord` fields into `HabitatJoy` manifest entries, moves joy pawns from `habitatHeldThings` to the existing local staging holder, and removes live joy records only after successful moves.
- Rollback moves staged joy pawns back to `habitatHeldThings`, rebuilds joy records from manifest fields, and removes only `HabitatJoy` entries after success.
- The spike adds `[DEV] Export Habitat joy spike` and `[DEV] Rollback Habitat joy export` gizmos. It does not connect real launch handoff, incoming restore, formal validation/readiness relaxation, arrival action support, MedicalBay behavior, or ordinary UI.
- Joy occupants still block formal launch; active holder-transfer manifests still block launch.

M6.2B.3 local staging restore note, 2026-05-01:

- Added a DevMode-only joy local staging restore path. It reads `HabitatJoy` manifest entries, finds staged joy pawns, resolves saved `JoyKindDefName`, moves pawns back to `habitatHeldThings`, and rebuilds `ShuttleHabitatJoyOccupantRecord` from joy start tick, progress ticks, gain rate, max ticks, and active state.
- Restore is preflighted before record commit: missing/destroyed pawns, missing joy defs, duplicate activity/pawn entries, or conflicting live sleep/dining/joy records fail without clearing the manifest.
- The spike adds `[DEV] Restore Habitat joy from local staging`. It remains local staging only and does not connect real launch handoff, incoming impact restore, formal validation/readiness relaxation, arrival action support, MedicalBay behavior, or ordinary UI.
- Joy occupants still block formal launch; active holder-transfer manifests still block launch.

M6.2B.4 real launch handoff spike note, 2026-05-02:

- Added a DevMode-only, one-shot joy launch transfer flag and gizmo: `[DEV] Enable next Habitat joy launch transfer spike`.
- The spike is joy-only. It refuses mixed sleep/dining + joy occupants, unknown holder pawns, orphan holder contents, active manifests, unsupported arrival actions, and MedicalBay patients.
- Export uses the real launch handoff after cargo commit and before leaving skyfaller spawn. It writes `HabitatJoy` entries, moves joy pawns from `habitatHeldThings` into the committed handoff `ActiveTransporterInfo.innerContainer`, and removes live joy records only after successful moves.
- Incoming restore is manifest-driven and runs before incoming `base.Impact()`. It preflights all `HabitatJoy` entries, moves pawns back into the Habitat holder, rebuilds joy records from manifest fields, and clears `HabitatJoy` entries only after success.
- The one-shot flag is cleared after every launch attempt outcome. Formal joy launch remains blocked unless the DevMode flag is explicitly enabled for that attempt.
- No new arrival action support, no caravan/settlement/space/null/unknown arrival support, no MedicalBay transfer, and no sleep/dining semantic changes were added.

M6.2B.4.1 playtest checkpoint, 2026-05-02:

- Joy-only DevMode real launch handoff passed manual testing through ordinary map landing, world travel save/load, incoming pre-`base.Impact()` restore, and post-landing Habitat-holder recovery.
- Restored joy records retained joy kind, joy start tick, joy ticks, joy gain rate, max joy ticks, and active joying state.
- `HabitatJoy` manifest entries cleared after successful restore, and the joy pawn did not spawn as ordinary cargo.
- Without the DevMode one-shot flag, joy occupants still block ordinary launch.
- Joy + sleep/dining mixed transfer remains unsupported and fail-closed.
- MedicalBay patient blocker, active manifest blocker, and M6.2A sleep/dining formal transfer remain intact.

M6.2B.5 formal joy-only gate note, 2026-05-02:

- Joy-only Habitat launch transfer is now a normal launch path and no longer depends on the DevMode one-shot flag.
- The formal gate allows only valid joy records whose pawns are held in `habitatHeldThings`, with valid saved joy kind, no sleep/dining records, no unknown held pawn, no orphan/unsupported holder content, no active manifest, and a supported arrival action.
- Export reuses the proven M6.2B.4 handoff point: after cargo commit and before leaving skyfaller spawn. It writes `HabitatJoy` manifest entries, moves joy pawns into the committed `ActiveTransporterInfo.innerContainer`, and removes live joy records only after successful moves.
- Rollback restores exported joy pawns and joy records before DevTest/cargo rollback if export or leaving skyfaller creation fails.
- Incoming restore remains manifest-driven before incoming `base.Impact()` and rebuilds joy records from joy kind, start tick, progress ticks, gain rate, max ticks, and active state.
- Mixed sleep/dining + joy remains unsupported and fail-closed. MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and new arrival actions remain blocked.
- DevMode local staging tools and the one-shot joy launch flag remain diagnostic aids only; the formal joy-only path does not require them.

M6.2B.5.1 Site / ClaimableSite joy-only compatibility note, 2026-05-02:

- Joy-only Habitat / Recreation Room transfer now aligns with the M6.2A.6.1 safe Site / ClaimableSite `VisitSite` path.
- The world targeter still uses vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)`; no hand-written edge/center arrival actions were reintroduced.
- The fallback holder list remains ordinary transporter holders plus `CompShuttleHabitatOccupancy`, but the prevalidation now accepts either `transferMode=sleep-dining` or `transferMode=joy-only`.
- Mixed sleep/dining + joy continues to fail closed through the joy-only gate. MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and arbitrary new arrival classes remain blocked.
- DevMode arrival diagnostics now include the transfer mode so failed ClaimableSite attempts can distinguish sleep/dining acceptance, joy-only acceptance, mixed rejection, unsupported arrival, and active-manifest cases.

### M6.2C: Mixed Living + Recreation transfer

Goal:

- Support Habitat holder states that contain both Living Habitat sleep/dining records and Recreation Room joy records.

Design source:

- `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md`

Core rule:

- Mixed support must be one transaction. It must preflight all sleep pawns, dining pawns, dining food allocations, joy pawns, joy kinds, duplicate pawns, duplicate activities, live-record conflicts, and source owners before moving any Thing.

Restore shape:

1. Build `HabitatMixedRestorePlan` read-only.
2. Move sleep pawns, dining pawns, dining food, and joy pawns back to `habitatHeldThings` without creating records.
3. Commit sleep, dining, and joy records only after every move succeeds.
4. Remove mixed manifest entries only after all records commit.

Export shape:

1. Snapshot all live sleep/dining/joy records.
2. Move all related Things into the launch handoff.
3. Remove live records only after their associated Things move.
4. Roll back the whole mixed batch if any category fails.

Boundaries:

- Do not simply call living export/restore and joy export/restore independently for mixed holders.
- Do not add new arrival action support.
- Do not transfer MedicalBay patients.
- Do not let dining food or joy pawns become ordinary cargo.
- Keep active manifest and unsupported arrival blockers.

M6.2C.1 read-only helper note, 2026-05-02:

- `CompShuttleHabitatOccupancy` now has a read-only `TryBuildHabitatMixedRestorePlan(...)` helper for future mixed restore work.
- The helper builds sleep, dining, joy, dining-food allocation, and source-owner diagnostic plan entries from a manifest plus staging holders.
- It preflights duplicate activity IDs, duplicate pawn IDs across sleep/dining/joy, missing sleep/dining/joy pawns, missing or invalid joy kinds, orphan dining food, missing dining food pairings, over-allocated food stacks, live-record conflicts, unsupported current holder pawns, and unsupported current holder non-pawn contents.
- It does not move Things, split food, create records, clear manifest entries, change manifest phase/debug fields, alter validator behavior, alter launch export, or run from incoming impact.
- Mixed sleep/dining + joy launch remains unsupported and fail-closed until a later DevMode staging spike and real launch spike prove the full transaction.

M6.2C.2 DevMode local staging spike note, 2026-05-02:

- Added DevMode-only mixed local staging export, rollback, and restore gizmos for sleep/dining/joy holders.
- The spike reuses the private `DevHabitatLivingExportContainer` as local staging; it does not use the real launch `ActiveTransporterInfo`, does not alter incoming impact restore, and does not relax the mixed launch blocker.
- Export requires an empty staging holder and no active manifest, snapshots all sleep/dining/joy records, moves all related Things to staging, and removes live records only after the full batch succeeds.
- Restore uses the read-only mixed plan helper, then performs a move-only apply phase, then commits sleep/dining/joy records together, and only then clears mixed manifest entries.
- Failure keeps the manifest active and avoids partial record creation; rollback can rebuild the local live records from the manifest.
- After initial playtest, the older living-only and joy-only DevMode local restore/rollback tools now refuse mixed manifests. A manifest containing both living and joy entries must be recovered through the M6.2C.2 mixed restore or mixed rollback path.
- Existing M6.2A sleep/dining formal transfer, M6.2B joy-only formal transfer, MedicalBay blockers, active-manifest blockers, and arrival-action support remain unchanged.

M6.2C.2.1 playtest checkpoint, 2026-05-02:

- Manual testing passed for `sleep + joy`, `dining + joy`, and `sleep + dining + joy` through DevMode local staging export and restore.
- Dining food was not observed lost or duplicated, sleep/dining/joy records were restored, local staging was empty after restore, and mixed manifest entries were cleaned after success.
- Mixed ordinary launch remains blocked, active manifests still block launch, MedicalBay patients still block launch, and existing sleep/dining plus joy-only formal transfers remain the stable production paths.
- The next step should be M6.2C.3: a DevMode-only real launch handoff spike using the real launch `ActiveTransporterInfo`, world travel/save-load, and unified mixed restore before incoming `base.Impact()`.

M6.2C.3 DevMode real launch handoff spike note, 2026-05-02:

- Added a one-shot DevMode mixed launch flag and gizmo: `[DEV] Enable next Habitat mixed launch transfer spike`.
- The spike allows mixed sleep/dining + joy validation only for the flagged DevMode launch attempt. Without the flag, ordinary mixed launch remains blocked.
- Export runs after cargo commit and before leaving skyfaller spawn, using the real committed `ActiveTransporterInfo.innerContainer`.
- Incoming restore runs before incoming `base.Impact()` and uses the unified mixed restore transaction rather than separate living and joy restore calls.
- Mixed restore preflights all sleep, dining, dining food, and joy entries, moves all Things first, commits all records together, and clears mixed manifest entries only after success.
- The spike does not add MedicalBay transfer, new arrival action support, caravan/settlement/space/null/unknown arrival support, or formal mixed launch support.
- M6.2A sleep/dining formal transfer and M6.2B joy-only formal transfer remain unchanged.

M6.2C.3.1 playtest checkpoint, 2026-05-02:

- Manual testing confirms the DevMode one-shot mixed real launch spike can round-trip mixed Habitat contents through real launch handoff, world travel/save-load, incoming pre-`base.Impact()` restore, and back into the Habitat holder.
- Covered mixed states include `sleep + joy`, `dining + joy`, and `sleep + dining + joy`.
- Dining food was not observed lost or duplicated, joy records restored, sleep/dining records restored, and successful restores cleaned mixed manifest entries.
- The supported arrival set remains unchanged: ordinary modular shuttle landing and Site / ClaimableSite `VisitSite` paths that reach `CT_ModularShuttleIncoming`.
- Ordinary mixed launch is still blocked without the DevMode one-shot flag. MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and new arrival classes remain blocked.
- Next recommended stage is M6.2C.4: formal mixed gate using the same unified mixed transaction and the same supported-arrival set.

M6.2C.4 formal mixed gate note, 2026-05-02:

- Mixed sleep/dining + joy Habitat transfer is now a formal launch path for the same supported arrival set as M6.2A/M6.2B: ordinary modular shuttle landing and Site / ClaimableSite `VisitSite`.
- Formal validation no longer depends on DevMode or the one-shot mixed spike flag. The Dev flag remains as diagnostics only.
- Launch export selects mixed transfer before joy-only or living-only transfer, so mixed holders are not split into separate living and joy export batches.
- Mixed export still uses the real committed `ActiveTransporterInfo.innerContainer` after cargo commit and before leaving skyfaller spawn.
- Incoming mixed restore still runs before `base.Impact()` and uses the unified mixed restore transaction. It must not call living restore and joy restore independently for a mixed manifest.
- MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and arbitrary new arrival actions remain blocked.

M6.2C.5 DevMode surface cleanup note, 2026-05-02:

- After formal sleep/dining, joy-only, and mixed Habitat transfer stabilization, obsolete holder-transfer spike gizmos were removed from `CompShuttleHolderLaunchTransferState.CompGetGizmosExtra()`.
- Removed visible buttons include Habitat living/joy/mixed local staging export, rollback, restore, and joy/mixed one-shot real launch spike toggles. The older DevTest add/eject buttons are also hidden from the visible surface.
- `[DEV] Dump holder transfer manifest` remains visible for diagnostics.
- `[DEV DANGER] Clear non-Habitat test manifest only` remains visible but refuses Habitat sleep/dining/joy manifest entries and explicitly does not move, restore, recover, or eject Things.
- Bottom helper methods remain in code for diagnostics/old-save recovery, but formal gameplay paths are unchanged.

### M6.2A.5.2: Formal Living Habitat Restore Transaction

M6.2A.5.2 changes the formal incoming Living Habitat restore from an interleaved restore into a transaction and polishes the formal sleep/dining transfer naming/failure policy:

1. Build a read-only plan from manifest entries and launch/incoming staging owners.
2. Validate every sleep pawn, dining pawn, dining food allocation, duplicate/orphan `ActivityID`, conflicting live record, and required food stack count before moving any Thing.
3. Apply only Thing moves back to `habitatHeldThings`, tracking each original owner and any split dining food.
4. Commit sleep/dining records and remove Habitat living manifest entries only after all moves succeed.

Failure policy:

- If any apply move fails, already moved Things are returned to their original owners.
- Split dining food is rolled back to its source stack/container or safe-ejected.
- If owner rollback fails, the formal path prefers visible safe-eject near the incoming shuttle.
- If safe-eject also fails, the manifest remains active for diagnosis rather than being silently cleared.
- Dining pawn and food remain all-or-nothing by `ActivityID`; partial record commit is forbidden.
- If required manifest Things cannot be found, the manifest remains active so a later diagnostic/recovery path can still see thing ID, def name, label, `ActivityID`, phase, and debug notes.
- If found unresolved Things are safe-ejected to the arrival map after restore failure, they are removed from incoming/cargo staging instead of being silently lost or hidden.

Naming / message policy:

- Formal sleep/dining export and restore notes no longer describe the production path as a DevMode spike.
- Dev local staging export/restore remains clearly named as debug tooling.
- Readiness and final launch failure distinguish joy unsupported, invalid Habitat transfer state, unsupported arrival action, active holder-transfer manifest, and MedicalBay occupied cases.

Scope boundaries remain unchanged:

- No joy/Recreation Room transfer.
- No Medical Bay patient transfer.
- No caravan arrival support.
- No conversion of Habitat contents into permanent cargo truth.
- No Habitat sleep/dining gameplay tick changes.

### Launch GroupID Safety

M6.2A formal Living Habitat transfer depends on a valid vanilla launch group even when the shuttle's ordinary `CompTransporter` cargo container is otherwise empty. When all pawns are in shuttle-owned Habitat holders, vanilla loading may never have initialized `CompTransporter.groupID`, leaving it at `-1`.

Safety rule:

- Launch cargo handoff planning must ensure every resolved transporter uses a valid group ID before holder export can run.
- If no valid group ID exists, the cargo backend should allocate one through vanilla `Find.UniqueIDsManager.GetNextTransporterGroupID()` and write it to the resolved transporters.
- Launch service must fail before holder export and before `FlyShipLeaving` creation if any committed handoff still has `GroupID < 0`.
- A `groupID = -1` leaving skyfaller must never be spawned; recovery after `FlyShipLeaving.LeaveMap()` is too late.

This is a cargo/launch-layer invariant. It does not change Habitat restore, Medical Bay, joy transfer, active manifest blocking, or caravan support.

### Arrival Action Compatibility

M6 holder transfer is arrival-seam-sensitive. A launch with exported holder contents is safe only if the selected `TransportersArrivalAction` reaches the modular incoming shuttle restore path:

- `CT_ModularShuttleIncoming`,
- `ModularShuttleIncoming.Impact()`,
- `ShuttleHolderLaunchTransferService.TryRestoreBeforeIncomingImpact(...)`,
- restore before `base.Impact()`.

M6.2A.6 keeps the formal Living Habitat whitelist narrow:

- Supported: `TransportersArrivalAction_LandInSpecificCell` with `landInShuttle=true`.
- Supported: `TransportersArrivalAction_VisitSite` with a spawned `Site`, because vanilla `VisitSite.Arrived(...)` generates/gets the destination map and routes shuttle arrivals through `TransportersArrivalActionUtility.DropShuttle(...)`, `TransportShip.ArriveAt(...)`, and the modular incoming skyfaller restore seam.
- Unsupported: caravan formation, null/contents-lost arrival, settlement/trade/gift/space/special/modded arrival action until audited.

M6.2A.6.1 adds a narrow world-targeting compatibility option for Site / ClaimableSite targets. When vanilla site shuttle options are absent because all non-downed colonists are in Living Habitat rather than the `CompTransporter` holders, the shuttle targeter may add edge/center `VisitSite` options if Living Habitat transfer prevalidation passes and the site is spawned, non-space, and not entry-cooldown blocked. This does not make null arrival safe and does not unlock caravan, settlement, joy, or Medical Bay transfer.

M6.2A.6.1 safe VisitSite polish keeps the same narrow scope but delegates fallback Site / ClaimableSite menu construction to vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` with a transfer-aware holder list. That list contains the normal resolved transporter holders plus `CompShuttleHabitatOccupancy`, allowing vanilla `CanVisit(...)` to see non-downed sleep/dining colonists held in the Habitat while preserving vanilla click-time validation, cooldown messaging, and confirmation behavior. M6.2B.5.1 extends that same fallback to joy-only Recreation Room occupants after formal joy-only transfer prevalidation. Final supported-arrival validation rejects a `VisitSite` action if the site is no longer spawned, is a space site, or is entry-cooldown blocked. Mixed sleep/dining + joy, Medical Bay patients, caravan, settlement, space, null/contents-lost, and arbitrary modded arrivals remain blocked.

M6.2A.6.1 playtest checkpoint confirmed the intended narrow path: sleeping colonists, dining occupant + dining food, and mixed sleep/dining occupants can travel to a ClaimableSite, survive world travel save/load, restore to the Habitat holder, and keep dining food from being duplicated or lost. The implementation still does not support joy transfer, MedicalBay patient transfer, caravan arrival, settlement trade/gift/visit/attack, space site arrival, null/contents-lost arrival, or unknown modded arrival actions. Follow-up work should first polish formal naming and restore failure policy, then move to M6.2B.2 Joy local staging export spike.

DevMode diagnostics record the selected arrival action type/string, target tile/world object defs, supported-action result, Habitat sleep/dining/joy/unknown counts, MedicalBay patient count, active-manifest state, and Living Habitat transfer failure reason. Diagnostics remain an audit seam; only the specifically audited `VisitSite` site path is unlocked here, while caravan, settlement, space, and modded arrivals remain fail-closed.

### M6.3: MedicalBay-only transfer

Goal:

- Replace the Medical Bay occupied launch blocker only when patients can travel safely.

Scope:

- Snapshot patient records.
- Require no active treatment reservation/session before export.
- Clear treatment reservations on export.
- Restore patients and patient records on arrival.
- Safe-eject if Medical Bay module is absent or unavailable after arrival.

Acceptance:

- Patients survive launch/world/save-load/arrival and remain Medical Bay patients.
- Treatment reservations do not survive flight.
- Health read-model rebuilds correctly after arrival.
- Active treatment jobs block launch.
- Rollback/eject failure paths do not delete patients.

Forbidden:

- No treatment behavior change.
- No passive stabilization.
- No cargo conversion.
- No Habitat record mixing.

### M6.4: Staff/session holder, if needed later

Goal:

- Support future doctor/staff-in-holder treatment sessions only if the lighter doctor-at-interaction-cell model is no longer enough.

Scope:

- Separate staff holder from Medical Bay patient holder.
- Session manifest for doctor, patient, medicine mode, wait state, and reservation.
- Launch remains blocked while sessions are active until staff transfer is separately proven.

Acceptance:

- Doctor and patient holders are independent.
- Save/load and interruption recover both pawns.
- No patient/staff record mixing.

Forbidden:

- No implicit automatic treatment.
- No staff launch transfer without a dedicated spike.

## Decision Summary

- Keep occupied Habitat/Medical Bay launch blockers until transfer-safe implementations pass hand tests.
- Use a shuttle-owned manifest comp as durable transfer truth.
- Use vanilla `ActiveTransporterInfo.innerContainer` only as a travel/staging container, not as permanent cargo truth for Habitat or Medical Bay state.
- Restore before incoming impact/unload can treat exported holder contents as normal cargo or spawned Things.
- Block unsupported arrival modes for the first implementation.
- Implement Habitat and Medical Bay transfer separately.
- Medical Bay active treatment sessions block launch.
- Treatment reservations are not carried across flight.
- Do not put transfer state in profile, read models, cargo snapshots, or abstract cargo brokers.
