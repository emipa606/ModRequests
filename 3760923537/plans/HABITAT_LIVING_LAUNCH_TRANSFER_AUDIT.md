# M6.2A Living Habitat Launch Transfer Audit

Status: M6.2A.0 audit/design only. This document does not authorize gameplay code, XML gameplay defs, launch behavior, or blocker changes.

Date: 2026-05-01

## Scope

M6.2A covers only Living Habitat transfer:

- Sleep occupants.
- Dining occupants.
- Dining food paired with dining occupants.
- Sleep/dining record snapshot and restore.
- Launch/world-travel/save-load/incoming-map-landing lifecycle design.

Out of scope:

- Recreation Room / joy occupants. These remain M6.2B.
- Mixed sleep/dining + joy occupants. These remain M6.2C and are audited in `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md`.
- Medical Bay patients. These remain M6.3.
- Staff/session holders.
- Caravan or non-shuttle landing arrival.
- Formal launch blocker relaxation.
- Any C#, XML gameplay, language, or runtime behavior change in this audit.

## Files Reviewed

- `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md`
- `plans/MEDICAL_BAY_MVP_EXECPLAN.md`
- `Source/Comps/CompShuttleHabitatOccupancy.cs`
- `Source/Comps/ShuttleHabitatOccupantRecord.cs`
- `Source/Comps/ShuttleHabitatDiningOccupantRecord.cs`
- `Source/Comps/ShuttleHabitatJoyOccupantRecord.cs`
- `Source/Core/ShuttleHabitatReadModelBuilder.cs`
- `Source/Runtime/Modules/Habitat/ShuttleHabitatRuntimeState.cs`
- `Source/Runtime/Modules/Habitat/ShuttleHabitatRuntimeSystem.cs`
- `Source/Launch/ShuttleLaunchValidator.cs`
- `Source/Core/ShuttleController.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/World/ModularShuttleIncoming.cs`
- `Source/Comps/CompShuttleHolderLaunchTransferState.cs`
- `Source/Launch/ShuttleHolderLaunchTransferService.cs`
- `Defs/Habitat/Shuttle_HabitatModuleDefs.xml`
- `Defs/ShuttleModules/ShuttleHabitatModules_Recreation.xml`

## Current Holder Structure

`CompShuttleHabitatOccupancy` currently owns one root holder:

- `ThingOwner<Thing> habitatHeldThings`

The root holder is shared by sleep, dining, and joy activities. It can contain:

- Sleeping pawns.
- Dining pawns.
- Dining food Things.
- Joy/recreation pawns.
- Unknown held pawns or orphan non-pawn Things in corrupted, partial, rollback, or legacy save paths.

Legacy holders are still present only for save migration:

- `ThingOwner<Pawn> sleepingPawns`
- `ThingOwner<Pawn> diningPawns`
- `ThingOwner<Thing> diningFood`

The active record lists are:

- `List<ShuttleHabitatOccupantRecord> sleepingOccupants`
- `List<ShuttleHabitatDiningOccupantRecord> diningOccupants`
- `List<ShuttleHabitatJoyOccupantRecord> joyOccupants`

Save/load:

- `PostExposeData()` deep-saves the root holder and legacy holders.
- The record lists are deep-saved, while their pawn/food fields are reference-scribed inside the record classes.
- `PostLoadInit` initializes holders, migrates legacy holders to the root, and reconciles sleep, dining, and joy records against contained Things.

Tick/reconcile:

- `CompTick()` runs sleep, dining, joy, and held-Thing ticks.
- Sleep reconcile removes sleep records whose pawn is missing from the holder.
- Dining reconcile removes or preserves invalid records depending on map availability. If a map exists, missing pawn/food paths attempt to drop/restore the surviving counterpart.
- Joy reconcile is separate and may drop joy pawns when a map is available.
- Unknown held pawns are dropped when a map is available; without a map they are preserved with DevMode diagnostics.
- Orphan non-pawn Things that are not dining-record food are treated as orphan dining food and dropped when a map is available; without a map they are preserved with DevMode diagnostics.

Current launch blockers:

- `ShuttleLaunchValidator` blocks launch when `CompShuttleHabitatOccupancy.HasAnyOccupants` is true.
- `ShuttleController` adds the same readiness issue when `HasAnyOccupants` is true.
- This means sleep, dining, and joy occupants all remain blocked today.

## Sleep Record Snapshot Requirements

`ShuttleHabitatOccupantRecord` currently stores:

- `Pawn pawn`
- `int restStartTick`
- `int restedTicks`
- `bool isSleeping`

The M6.2A manifest must snapshot at least:

- Holder kind: `HabitatSleep`.
- Pawn thing ID.
- Pawn defName.
- Pawn label / label short for diagnostics.
- `restStartTick`.
- `restedTicks`.
- `isSleeping`.
- Export tick.
- Transfer phase.
- Debug notes.

No separate admission mode field currently exists for sleep records. The record mode is implied by `HabitatSleep`.

Restore must rebuild the sleep record only after the pawn is back in `habitatHeldThings`. If the pawn cannot be found or restored, do not silently clear the manifest; log the failure and safe-eject/drop only if a map-safe fallback is available.

## Dining Record Snapshot Requirements

`ShuttleHabitatDiningOccupantRecord` currently stores:

- `Pawn pawn`
- `Thing food`
- `int diningStartTick`
- `int chewTicksLeft`
- `int chewTicksTotal`
- `bool isDining`
- `bool finalized`

The M6.2A manifest must snapshot a grouped dining activity with at least:

- Holder kind: `HabitatDining`.
- Activity/group ID shared by the pawn entry and food entry.
- Dining pawn thing ID.
- Dining pawn defName.
- Dining pawn label / label short for diagnostics.
- Dining food thing ID.
- Dining food defName.
- Dining food label / label short for diagnostics.
- Dining food stackCount.
- `diningStartTick`.
- `chewTicksLeft`.
- `chewTicksTotal`.
- `isDining`.
- `finalized`.
- Export tick.
- Transfer phase.
- Debug notes.

Dining restore must add both pawn and food back to `habitatHeldThings` before rebuilding the dining record. Rebuilding a dining record with only one side present is unsafe and should fail closed.

## Dining Food Transaction Risk

Dining food is a real independent `Thing` once admitted into the Habitat holder.

Inventory-food path:

- `TryTakeDiningFoodFromInventory(...)` calls `pawn.inventory.innerContainer.Take(inventoryFood, takeCount)`.
- `takeCount` defaults to at least one and is capped by the source stack.
- The returned `Thing` may be a split-off stack whose `stackCount` is greater than one if the job requested more than one.
- The taken food is added to `habitatHeldThings` before the dining pawn is admitted.

Cargo-food path:

- Cargo withdrawal places a real food `Thing` in the Habitat root holder before `TryEnterForDiningFromCargoWithdrawal(...)` commits the dining record.
- The withdrawal has its own commit/rollback boundary before the pawn is considered dining.

Transaction requirements:

- Dining pawn and dining food must export as one atomic activity.
- If either pawn or food cannot move into `ActiveTransporterInfo.innerContainer`, both must roll back to the Habitat holder or an existing safe fallback.
- If later leaving-skyfaller spawn fails, both must roll back together before cargo rollback.
- On restore, both must be found before the dining record is rebuilt.
- If pawn restores but food is missing, do not invent replacement food.
- If food restores but pawn is missing, return/drop food using existing Habitat food recovery patterns.
- If both cannot return to the holder after arrival, safe-eject/drop together where possible and keep diagnostics.
- Food must not remain in transporter cargo staging after restore, or it can become ordinary cargo/unloadable food.
- Food must not be duplicated by keeping one copy in the holder and one copy in cargo staging.

Recommended implementation shape:

- Add a dining transfer group record in the manifest.
- Move food first or reserve both entries before moving either; if the second move fails, roll back the first.
- Only mark the dining group `InFlight` after both pawn and food are in the travel container.
- Only mark `Restored` after both are back in `habitatHeldThings` and the dining record is rebuilt.

## Joy Occupant Exclusion Rules

M6.2A must not transfer joy occupants.

Rules:

- If `joyOccupants` has any valid record, launch remains blocked.
- If a held pawn is classified only by a joy record, launch remains blocked.
- If a held pawn is not classified as sleep or dining, launch fails closed.
- If holder contents include an unsupported record type, launch fails closed.
- M6.2A transfer code must not snapshot `ShuttleHabitatJoyOccupantRecord`.
- M6.2A restore code must not create joy records.

Reasoning:

- Recreation Room is separate gameplay content even though current code stores joy records in `CompShuttleHabitatOccupancy`.
- Joy records carry joy kind, gain rate, max ticks, and joy progress semantics that are not sleep/dining semantics.
- Recreation module availability and supported joy kind checks need a separate M6.2B restore policy.

## Export-Aware Reconcile Design

Risk:

- Export removes pawns/food from `habitatHeldThings`.
- Current sleep reconcile removes a sleep record whenever the pawn is not held.
- Current dining reconcile treats missing pawn/food as invalid and may drop/restore the surviving side when a map is available.
- Current unknown-held-pawn/orphan-food reconcile is map-sensitive and can mutate holder state.
- UI/read-model state is not durable and must not be used to preserve launch-transfer state.

Option A: Manifest authoritative during export.

- Snapshot sleep/dining records into the shuttle-owned transfer manifest.
- Move Things out of `habitatHeldThings`.
- Remove or suspend the corresponding live sleep/dining records after export succeeds.
- Rebuild records from the manifest on restore or rollback.

Pros:

- Minimal changes to existing record classes.
- Avoids teaching every reconcile path about exported/transferring records.
- Keeps launch-transfer truth in one shuttle-owned manifest.
- Makes rollback/restore explicit.

Cons:

- Restore must be complete and carefully tested before any blocker relaxation.
- During flight, live Habitat holder/read-model will not be the source of truth.

Option B: Add exported/transferring state to live records.

- Add an exported state to sleep/dining records.
- Keep records live while their Things are absent from the holder.
- Teach reconcile/tick/read-model paths to skip exported records.

Pros:

- Records remain in the same lists.
- Could simplify some UI continuity later.

Cons:

- Wider code changes across reconcile, ticks, read model, eject, destroy, save/load, and possible future record types.
- Higher risk of accidentally ticking or displaying absent pawns.
- Harder to reason about during launch failure rollback.

Recommendation:

- Use Option A for M6.2A.
- The manifest becomes authoritative from successful export until restore/rollback.
- Existing live records should be cleared or deliberately removed only after their Things are safely in the transfer container.
- Restore/rollback must rebuild live records after Things are back in `habitatHeldThings`.
- Do not rely on UI/read-model snapshots.

## Manifest Extension Design

M6.1 manifest already proves a shuttle-owned comp can survive launch/world/save-load/arrival. M6.2A should extend it without using profile, read-model, or cargo snapshot state.

Add holder kinds:

- `HabitatSleep`
- `HabitatDiningPawn`
- `HabitatDiningFood`

Recommended grouping:

- Add an `activityID` or `recordID` string/int to associate paired entries.
- Sleep can be one activity with one pawn entry.
- Dining should be one activity with two entries: pawn and food.

Sleep entry fields:

- manifestVersion
- holderKind = `HabitatSleep`
- activityKind = `Sleep`
- activityID
- thingID
- defName
- label
- sourceHolder
- restStartTick
- restedTicks
- isSleeping
- exportTick
- transferPhase
- debugNotes

Dining pawn entry fields:

- holderKind = `HabitatDiningPawn`
- activityKind = `Dining`
- activityID
- thingID
- defName
- label
- sourceHolder
- diningStartTick
- chewTicksLeft
- chewTicksTotal
- isDining
- finalized
- pairedFoodThingID
- exportTick
- transferPhase
- debugNotes

Dining food entry fields:

- holderKind = `HabitatDiningFood`
- activityKind = `Dining`
- activityID
- thingID
- defName
- label
- stackCount
- sourceHolder
- pairedPawnThingID
- exportTick
- transferPhase
- debugNotes

Validation:

- Each dining activity must have exactly one pawn entry and one food entry.
- Entry thing IDs must be unique across the manifest.
- A sleep pawn cannot also appear in a dining or joy record.
- A dining food entry cannot be a pawn.
- Manifest version mismatch must fail closed.

## Restore Before Impact Design

Restore should reuse the M6.1 timing:

- Run in `ModularShuttleIncoming.Impact()` before `base.Impact()`.
- Search the recovered shuttle `CompTransporter.GetDirectlyHeldThings()` first.
- Search the incoming skyfaller `innerContainer` second.
- Remove restored Things from staging containers before vanilla impact/unload paths can spawn or unload them as ordinary cargo.

Sleep restore:

1. Find the sleep pawn by thing ID.
2. Add/transfer the pawn to `CompShuttleHabitatOccupancy` root holder.
3. Rebuild `ShuttleHabitatOccupantRecord` from manifest fields.
4. Verify the pawn is held and no longer in cargo staging.

Dining restore:

1. For each dining activity, find both pawn and food by thing ID.
2. If either is missing, do not rebuild the dining record.
3. Add/transfer both to `habitatHeldThings`.
4. Rebuild `ShuttleHabitatDiningOccupantRecord` from manifest fields.
5. Verify both are held and neither remains in cargo staging.

Failure handling:

- If the Habitat occupancy comp is missing, do not silently convert the pawn/food to cargo.
- If a map and fallback cell are available, safe-eject/drop the affected Thing near the shuttle/impact cell.
- If the shuttle is not yet spawned and safe-eject cannot run, leave manifest diagnostics and avoid silent clear.
- If a record cannot be rebuilt, restore/drop the real Things safely and keep diagnostic information.
- Only clear manifest entries after all Things in that activity are resolved.

Base impact protection:

- A restored pawn/food must be removed from `CompTransporter.innerContainer` or incoming skyfaller `innerContainer`.
- DevMode assertions should verify no restored thing remains in staging.
- If restore fails before `base.Impact()`, M6.2A should not relax blockers until the failure policy is stronger than the M6.1 dev-only non-blocking behavior.

## Launch Blocker Relaxation Conditions

M6.2A.0 does not relax any blocker.

M6.2A.1/M6.2A.2/M6.2A.3 local staging spike stages should not relax formal blockers either.

M6.2A.5 may consider formal sleep/dining blocker relaxation only if:

- Transfer state comp exists on the shuttle.
- No active holder manifest is stale or failed.
- All held pawns are classified as supported Living Habitat sleep or dining occupants.
- No joy occupants are held.
- No unknown held pawns are present.
- All dining records have both pawn and food present.
- Export prevalidation passes.
- Arrival action is supported map landing.
- Restore before impact is implemented for sleep/dining.
- Rollback succeeds in launch failure paths.

Still blocked after M6.2A.5:

- Any joy occupant.
- Any Medical Bay patient.
- Unknown holder contents.
- Unsupported arrival actions.
- Manifest version mismatch.
- Missing transfer service or transfer-state comp.
- Failed export prevalidation.
- Active/failed unresolved manifest.

## Living Habitat XML Check

Installable Living Habitat module XML exists:

- `Defs/Habitat/Shuttle_HabitatModuleDefs.xml`

Defs found:

- `CT_Shuttle_Habitat_I`
  - `habitatSupportsSleep=true`
  - `habitatSupportsDining=true`
  - `habitatSleepSlots=1`
  - `habitatDiningSlots=1`
  - inventory food allowed
  - cargo food withdrawal disabled
- `CT_Shuttle_Habitat_II`
  - sleep/dining slots 2/2
  - cargo food withdrawal enabled
- `CT_Shuttle_Habitat_III`
  - sleep/dining slots 2/2
  - cargo food withdrawal enabled
- `CT_Shuttle_Habitat_IV`
  - sleep/dining slots 3/3
  - cargo food withdrawal enabled

Recreation Room XML is separate:

- `Defs/ShuttleModules/ShuttleHabitatModules_Recreation.xml`
- `CT_Shuttle_RecreationRoom_*` defs set sleep/dining support false and joy support true.

Conclusion:

- M6.2A has real Living Habitat module defs available for playtest.
- No XML should be added by M6.2A.0.
- Future M6.2A implementation can test with `CT_Shuttle_Habitat_I` through `CT_Shuttle_Habitat_IV`.

## Recommended M6.2A Route

### M6.2A.1: Manifest Extension Only

Modification range:

- Manifest data structures.
- Transfer-state comp save/load for new manifest fields.
- Debug dump output.
- No export/restore behavior yet.

Implementation note, 2026-05-01:

- `ShuttleHolderLaunchManifestConstants` now defines Living Habitat holder kinds: `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood`.
- It also defines activity kinds `Sleep` and `Dining`, plus record kinds for DevTest, sleep pawn, dining pawn, and dining food entries.
- `ShuttleHolderLaunchManifestEntry` now has Scribed fields for activity kind, activity ID, record kind, optional original record index, sleep snapshot fields, and dining/food snapshot fields.
- Post-load sanitization keeps legacy DevTest entries valid and gives new fields sane defaults.
- `DumpForDebug()` includes the new fields when they are relevant to a sleep/dining manifest entry.
- `ShuttleHolderLaunchManifest` now has primitive-field helpers for adding sleep, dining pawn, and dining food entries, plus lookup helpers by activity ID and holder kind.
- These helpers do not read `CompShuttleHabitatOccupancy`, do not move Things, do not clear records, and do not participate in launch validation.

Acceptance:

- Manifest can represent sleep and dining activity groups.
- Save/load preserves manifest fields in an isolated dev/test setup.
- No live Habitat records are modified.
- Existing M6.1 DevTest item transfer still works.

Rollback requirements:

- No real rollback behavior yet; manifest clear/dump must remain diagnostic only.

Forbidden:

- No real Habitat occupant export.
- No blocker relaxation.
- No Recreation Room joy transfer.
- No Medical Bay transfer.

### M6.2A.2: DevMode-Only Export Spike

Modification range:

- DevMode-only export prevalidation for sleep/dining records.
- DevMode-only export of sleep pawns and dining pawn/food pairs to the active transporter container.
- Rollback to `habitatHeldThings` and rebuilt sleep/dining records if export or later leaving-skyfaller creation fails.

Acceptance:

- Export refuses if any joy occupant is present.
- Export refuses unknown held pawns.
- Export refuses dining records missing pawn or food.
- Dining pawn/food export atomically.
- Rollback restores holder contents and sleep/dining records.

Rollback requirements:

- Roll back every exported sleep pawn.
- Roll back every dining pawn and food pair together.
- Do not clear manifest unless rollback succeeds.

Forbidden:

- No formal blocker relaxation.
- No ordinary UI path.
- No Recreation Room joy transfer.
- No Medical Bay transfer.

### M6.2A.3: DevMode Local Staging Restore Spike

Modification range:

- Restore sleep/dining manifest entries from `CompShuttleHolderLaunchTransferState.devHabitatLivingActiveTransporter.innerContainer`.
- Rebuild live sleep/dining records from manifest fields.
- Remove only Habitat living manifest entries after success.

Acceptance:

- Sleep occupant round-trips from Habitat holder to local staging and back.
- Dining pawn and dining food round-trip from Habitat holder to local staging and back as one `ActivityID` transaction.
- Local staging is empty after success.
- Habitat panel/read-model rebuilds from restored holder/records.

Rollback requirements:

- If restore fails, log detailed manifest diagnostics and keep manifest active.
- Do not auto-drop on normal local-staging restore failure.
- Do not silently clear failed entries.

Forbidden:

- No official launch handoff.
- No incoming impact restore.
- No formal blocker relaxation.
- No joy transfer.
- No Medical Bay transfer.
- No unsupported arrival action support.

### M6.2A.4: DevMode Launch Handoff And Incoming Restore Spike

Modification range:

- Connect sleep/dining export to the real launch handoff `ActiveTransporterInfo` behind DevMode-only gates.
- Restore sleep/dining manifest entries before incoming `base.Impact()`.
- Add DevMode assertions that restored Things no longer exist in cargo staging.

Acceptance:

- Sleep occupant survives launch, world travel, save/load, and landing.
- Dining pawn and dining food survive launch, world travel, save/load, and landing.
- Restored pawn/food do not spawn as ordinary cargo on impact.
- Habitat panel/read-model rebuilds from restored holder/records.

Rollback requirements:

- If restore fails before impact, log detailed manifest diagnostics.
- Safe-eject/drop only when a map-safe fallback exists.
- Do not silently clear failed entries.

Forbidden:

- No formal blocker relaxation.
- No joy transfer.
- No Medical Bay transfer.
- No unsupported arrival action support.

### M6.2A.5: Formal Sleep/Dining Blocker Relaxation

Modification range:

- Launch validation/readiness changes for sleep/dining only.
- Export prevalidation integrated into launch validation.
- Formal export/restore path enabled for Living Habitat sleep/dining.

Acceptance:

- Sleep/dining occupants no longer block launch when the transfer service can handle them.
- Joy occupants still block launch.
- Medical Bay patients still block launch.
- Unsupported arrival actions still block launch.
- Launch failure rollback restores sleep/dining state.
- Save/load during world travel restores sleep/dining state on landing.

Rollback requirements:

- Any export or leaving-skyfaller failure restores all exported sleep/dining contents and records.
- Failed rollback keeps diagnostics and does not report launch success.

Forbidden:

- No Recreation Room joy transfer.
- No Medical Bay transfer.
- No cargo conversion semantics.
- No caravan arrival support.
- No ordinary cargo unload of exported holder contents.

### M6.2A.5.0: Formal Transfer Readiness Audit

Modification range:

- Documentation and design audit only.
- No C# behavior changes.
- No XML gameplay changes.
- No launch blocker relaxation.

Audit result:

- Detailed findings are recorded in `plans/HABITAT_LIVING_FORMAL_TRANSFER_READINESS.md`.
- The M6.2A.4 real launch spike proves the correct broad lifecycle, but it is not directly formal because validation/export still depends on `DevHabitatLivingRealLaunchSpikeEnabled`, `Prefs.DevMode`, and methods/logs that are explicitly named as Dev/spike paths.
- The formal path can reuse the existing sleep/dining prevalidation, manifest schema, `ActivityID` dining pairing, non-merging manifest Thing transfers, launch export timing, rollback ordering, and manifest-driven incoming restore timing.
- The formal path must extract non-Dev validation/export helpers before any blocker relaxation.
- Formal restore must keep running before `base.Impact()` and must not leave unresolved Habitat manifest Things in ordinary cargo staging.
- Joy occupants, unknown held pawns, orphan dining food, active manifests, unsupported arrival modes, and Medical Bay patients must still fail closed.

Recommendation:

- Proceed to M6.2A.5.1 only as a narrow formal gate/export extraction milestone.
- M6.2A.5.1 must not be validator-only; allowing launch without an automatic formal export trigger would be unsafe.
- Broad Dev/spike naming cleanup, new polish text, and deeper restore failure policy hardening can be deferred to M6.2A.5.2 after the minimal formal path exists.

### M6.2A.5.1: Formal Gate And Export Extraction

Modification range:

- Formal Living Habitat sleep/dining launch gate.
- Formal non-Dev sleep/dining export helper.
- Launch validator/readiness alignment.
- Launch service export wiring after cargo commit and before leaving skyfaller spawn.
- Documentation updates.

Implemented behavior:

- Habitat empty launches normally.
- Habitat sleep/dining occupants can launch without the `[DEV] Enable next Habitat living launch transfer spike` action when the holder contains only supported sleep/dining state.
- Dining pawn and dining food remain paired by `ActivityID` and export as one activity transaction.
- Formal export uses the same manifest-authoritative model: snapshot records, move real Things into the launch handoff, then remove live records.
- `null` arrival and caravan arrival are blocked when Living Habitat transfer is needed.
- Joy occupants, unknown held pawns, orphan dining food, invalid records, active manifests, and Medical Bay patients remain blocked.
- DevMode local staging tools remain debug-only and were not removed.

Forbidden still in force:

- No Recreation Room / joy transfer.
- No Medical Bay patient transfer.
- No caravan arrival support.
- No cargo snapshot holder truth.
- No incoming impact rewrite.
- No broad Dev/spike naming cleanup.

### M6.2A.5.2: Formal Restore Transaction Polish

Modification range:

- Formal incoming Living Habitat sleep/dining restore transaction only.
- Naming, logs, readiness reasons, and failure-policy polish for the same formal sleep/dining path.
- No launch gate expansion.
- No joy/Recreation Room transfer.
- No Medical Bay patient transfer.
- No caravan arrival support.

Implemented restore shape:

- Incoming restore now builds a read-only `HabitatLivingRestorePlan` before moving any Thing.
- The plan validates all sleep pawns, dining pawns, paired dining food allocations, duplicate `ActivityID` cases, orphan food entries, conflicting live records, and sufficient food stack counts.
- Apply then moves sleep pawns, dining pawns, and dining food into `habitatHeldThings` without creating records.
- Dining food split from a larger stack is tracked as part of the transaction and rolled back if a later move fails.
- Only after all moves succeed does commit recreate `ShuttleHabitatOccupantRecord` and `ShuttleHabitatDiningOccupantRecord`, mark entries restored, and remove Habitat living manifest entries.
- If apply fails, moved Things are returned to their original owner; if that fails, the formal path safe-ejects them near the incoming shuttle. If that also fails, the manifest remains active for diagnosis.

Boundaries:

- Dining remains all-or-nothing by `ActivityID`; the pawn and food are not partially committed.
- Food is not allowed to become ordinary cargo as a successful Habitat restore state.
- Dev local staging tools remain debug tools, but formal restore failure no longer treats hidden Dev staging as the default destination.
- Formal launch/export/restore debug notes no longer present the production sleep/dining path as a DevMode spike.
- Restore failure diagnostics keep manifest entries active when required Things are missing, and found unresolved Things prefer visible safe eject before debug staging quarantine.
- Readiness and final launch failure now distinguish joy unsupported, invalid Habitat transfer state, unsupported arrival, active manifest, and MedicalBay occupied cases.

### M6.2A.5.1.1: Launch GroupID Safety Fix

Observed issue:

- A launch with all colonists inside Living Habitat sleep holders exposed a vanilla launch-layer error: `Drop pod left the map, but its group ID is -1`.
- This is not a Habitat restore transaction failure. The leaving skyfaller was being created with an invalid transporter group ID before world travel could be established.

Fix design:

- The cargo launch planning layer now ensures the resolved `CompTransporter` group has a valid vanilla transporter group ID before any launch handoff plan is returned.
- If the resolved transporters have no valid group ID, the backend uses `Find.UniqueIDsManager.GetNextTransporterGroupID()` and writes the new ID back to every resolved transporter in the launch group.
- `ElectricShuttleLaunchService` validates committed handoff group IDs immediately after cargo commit and before DevTest/Living Habitat holder export. Invalid group IDs fail launch and trigger existing rollback instead of spawning a leaving skyfaller.
- `SpawnPreparedLeavingSkyfallers(...)` also refuses any handoff with `GroupID < 0` as a second safety gate.

Boundary:

- Habitat sleep/dining transfer semantics are unchanged.
- Joy occupants and Medical Bay patients remain unsupported and blocked.
- Active holder-transfer manifests still block launch.
- This is a cargo/launch-layer safety fix, not a holder restore policy change.

### M6.2A.6: Arrival Action Compatibility Audit

M6.2A.6 adds a documentation and DevMode-diagnostic layer for Living Habitat transfer arrival modes. M6.2A.6.1 then adds a narrow Site / ClaimableSite compatibility path; settlements, caravans, contents-lost fallback, space/special/modded arrivals, joy occupants, and MedicalBay patients remain unsupported.

Current whitelist:

- `TransportersArrivalAction_LandInSpecificCell` with `landInShuttle=true`, because this is the currently confirmed shape expected to create the modular incoming shuttle path and reach `ModularShuttleIncoming.Impact()` before `base.Impact()`.

Current fail-closed set after M6.2A.6.1:

- `TransportersArrivalAction_FormCaravan`.
- Null / contents-lost arrival.
- Settlement/trade/gift/space/modded arrival action types until DevMode logs prove they use the same incoming restore seam.

Diagnostics:

- World-target option selection and final launch validation now log destination tile, world object defs, arrival action type/string, expected incoming skyfaller def, supported-action result, Living Habitat transfer result, failure reason, Habitat sleep/dining/joy/unknown counts, MedicalBay patient count, and active-manifest state while `Prefs.DevMode` is enabled.

Boundary:

- Unsupported arrival actions should be investigated from logs first. Do not relax them until a later milestone confirms they route through `CT_ModularShuttleIncoming` and the manifest restore runs before vanilla impact/unload can treat holder contents as ordinary cargo.

M6.2B.1 boundary note:

- The shared shuttle holder manifest now contains `HabitatJoy` schema fields for the future Recreation Room transfer path.
- Those fields are not part of M6.2A. M6.2A remains sleep/dining/dining-food only, and its formal gate must keep joy occupants fail-closed until M6.2B implements and verifies joy export/restore.

M6.2C.0 mixed-transfer audit note, 2026-05-02:

- `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md` records why M6.2A sleep/dining restore and M6.2B joy restore must not simply be called independently for mixed holders.
- Future mixed transfer needs one unified preflight/move/commit/manifest-cleanup transaction across sleep, dining pawn, dining food, and joy entries.
- M6.2A remains the formal path for sleep/dining-only holders; it should not absorb joy-specific state or become the mixed transaction by accident.

### M6.2A.6.1: Site / ClaimableSite VisitSite Compatibility

Observed issue:

- A ClaimableSite target logged `arrivalActionType=null` even though the target should be a vanilla site visit.
- Vanilla site option generation checks `TransportersArrivalActionUtility.AnyNonDownedColonist(...)` against the resolved transporter holders. If all colonists are inside Living Habitat sleep/dining holders, the vanilla site menu sees no non-downed colonist and returns no `TransportersArrivalAction_VisitSite` option.
- The shuttle targeter then exposed the null / contents-lost fallback, which Living Habitat transfer correctly blocks.

Compatibility fix:

- `ShuttleWorldTargetingService` now adds edge/center `TransportersArrivalAction_VisitSite` options for spawned non-space `Site` targets when:
  - vanilla did not add a site shuttle option,
  - Living Habitat transfer prevalidation succeeds,
  - the Habitat holder contains a non-downed colonist by the same vanilla utility check,
  - the target is not a space site.
- Safe VisitSite polish now delegates the fallback option construction to vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` with a transfer-aware holder list containing normal transporter holders plus `CompShuttleHabitatOccupancy`. This keeps vanilla click-time `CanVisit(...)` revalidation, cooldown rejection messages, labels, and confirmation behavior instead of hand-building edge/center menu items.
- `ShuttleHolderLaunchTransferService.IsSupportedHabitatLivingArrivalAction(...)` now accepts `TransportersArrivalAction_VisitSite` only when its private site reference resolves to a spawned `Site`.

Boundary:

- This is a narrow Site / ClaimableSite fix, not a general world-object unlock.
- Null / contents-lost arrival remains blocked.
- Caravan, settlement, space, joy/Recreation Room, MedicalBay, and unsupported modded arrival paths remain blocked.
- The added site options still run through final launch validation, formal Habitat export, world travel/save-load, incoming restore before `base.Impact()`, and manifest cleanup.

M6.2A.6.1 playtest checkpoint:

- Current implementation uses vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` for Site / ClaimableSite fallback option construction.
- The holder list passed to vanilla option generation contains the normal resolved transporter holders plus `CompShuttleHabitatOccupancy`.
- The fallback no longer hand-writes edge/center arrival actions.
- Hand testing covered sleeping colonists to ClaimableSite, dining occupant + food to ClaimableSite, mixed sleep + dining to ClaimableSite, save/load during flight, restore to the Habitat holder, and dining food not being duplicated or lost.
- Joy occupants, MedicalBay patients, caravan arrival, settlement trade/gift/visit/attack, space sites, `arrivalAction=null`, and modded unknown arrival actions remain forbidden for Living Habitat transfer.
- Recommended next steps are M6.2A.5.2 naming cleanup / restore failure policy polish, then M6.2B.2 Joy local staging export spike.
- M6.2A.5.2 naming/failure-policy polish is now recorded; the next holder-transfer implementation step should be M6.2B.2 Joy local staging export spike.

## Verification

- XML parse check passed for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- This audit changed documentation only. It did not change C#, XML gameplay defs, language files, launch logic, Habitat records, Recreation Room behavior, Medical Bay behavior, or occupied-holder launch blockers.
- M6.2A.1 manifest extension verification also passed XML parse for 56 files and Release build with 0 warnings and 0 errors. M6.2A.1 changed manifest data structures only and still does not export or restore real Habitat occupants.
- M6.2A.2 adds a DevMode-only export spike. `CompShuttleHabitatOccupancy` can snapshot active sleep records and dining pawn/food pairs into the holder-transfer manifest, move those Things into a private `ActiveTransporterInfo.innerContainer` staging holder, and roll them back to `habitatHeldThings` while rebuilding sleep/dining records from manifest fields.
- The M6.2A.2 staging holder is `CompShuttleHolderLaunchTransferState.devHabitatLivingActiveTransporter.innerContainer`. This is a local DevMode staging container, not the formal launch handoff `ActiveTransporterInfo` used by cargo commit/leaving skyfaller creation.
- M6.2A.2 explicitly refuses joy records, unknown held pawns, invalid sleep records, invalid dining records, and orphan dining food. Dining pawn and dining food share an `ActivityID` and export/rollback as one transaction.
- M6.2A.2 does not implement incoming restore, does not relax the formal Habitat `HasAnyOccupants` launch blocker, does not transfer Recreation Room joy occupants, and does not touch Medical Bay patients.
- M6.2A.2.1 adds a fail-closed launch/readiness guard while any holder-transfer manifest is active, requires the local Habitat living staging holder to be empty before export, and makes the default DevMode clear-manifest action refuse Habitat living entries. Habitat living entries must be rolled back instead of cleared.
- M6.2A.3 adds a DevMode-only restore spike from the same local staging holder. It restores `HabitatSleep`, `HabitatDiningPawn`, and `HabitatDiningFood` entries from `devHabitatLivingActiveTransporter.innerContainer` back to `habitatHeldThings`, rebuilds sleep/dining records from manifest fields, and removes only Habitat living manifest entries after success.
- M6.2A.3 still does not connect to formal launch handoff or `ModularShuttleIncoming.Impact()`. True launch travel and incoming restore remain deferred to M6.2A.4+ after local staging restore is hand-tested.
- M6.2A.4 adds a DevMode-only real launch handoff spike. A one-shot shuttle gizmo enables the next launch attempt to allow supported Living Habitat sleep/dining occupants through validation, export them into the real committed launch `ActiveTransporterInfo.innerContainer`, preserve the manifest through world travel/save-load, and restore them before incoming `base.Impact()`.
- M6.2A.4 still does not relax normal Habitat blockers without the one-shot DevMode flag. Joy occupants, unknown records, unsupported holder contents, active manifests, and Medical Bay patients continue to fail closed.
- M6.2A.4 incoming restore removes restored sleep pawns and dining pawn/food pairs from cargo/incoming staging before vanilla impact can spawn them as ordinary cargo. If restore fails, found Habitat manifest Things are quarantined back to local staging where possible, manifest remains active, and launch guard remains active after landing.
- M6.2A.4.1 makes incoming Habitat living restore manifest-driven rather than DevMode-gated. DevMode is still required to start the one-shot real launch handoff spike, but once a Habitat living manifest exists during flight, incoming restore must attempt recovery even if DevMode is disabled after save/load. Restore failure still logs manifest diagnostics and does not silently clear entries.
- M6.2A.4.2 keeps Habitat living transfer Things identity-preserving by disabling stack merging for sleep/dining export, dining food restore, and Habitat holder return. This specifically protects stackable dining food such as packaged survival meals from merging into ordinary cargo stacks and losing the manifest `thingID`. Restore also has a conservative fallback that can recover an unambiguous matching food stack by def/count for manifests created before the no-merge guard.
- M6.2A.4.3 playtest checkpoint: user hand testing confirmed normal launch remains blocked when Habitat has occupants and the DevMode one-shot flag is not enabled; enabling `[DEV] Enable next Habitat living launch transfer spike` allowed a shuttle with a sleeping pawn and a dining pawn/food pair to launch; the real launch handoff manifest contained one `HabitatSleep` entry and one paired `HabitatDiningPawn` / `HabitatDiningFood` activity; after world travel/save-load/landing, no pawn loss or cargo loss was observed. Ordinary cargo/animal arrival behavior was observed as intact but is not part of the Living Habitat transfer support contract.
- M6.2A.5.0 formal readiness audit added `plans/HABITAT_LIVING_FORMAL_TRANSFER_READINESS.md`. It is documentation-only and keeps the current Habitat blocker, Medical Bay blocker, joy exclusion, export/restore code, launch validator, incoming impact flow, and XML gameplay defs unchanged.
- M6.2A.5.1 formalizes the sleep/dining-only Living Habitat transfer gate and export path. XML parse passes for active `Defs` and `Languages` with 56 files parsed, and Release build passes with 0 warnings and 0 errors.
- M6.2A.5.1.1 restore polish handles multiple simultaneous dining pawns eating the same stackable food def. Incoming restore now allocates dining food entries as a batch: exact food Thing IDs are reserved first, exact stacks larger than the manifest count are split, and missing food IDs first recover from those remaining exact-split stacks; only if no such stack exists does restore fall back to the older unique matching def/count stack rule. This covers vanilla/arrival stack identity loss without treating joy occupants, Medical Bay patients, or ordinary cargo as supported holder state.
- M6.2A.5.1.2 restore transaction polish handles mixed sleep and dining manifests as one preflighted batch. Incoming restore now validates all sleep pawns, dining pawns, and dining food allocations before moving any sleep pawn back into the Habitat holder. If restore still fails, unresolved manifest Things found in launch/incoming staging are safe-ejected near the incoming shuttle before falling back to Dev staging quarantine, so the formal failure path should not make pawns disappear into an invisible debug holder.
- M6.2A.5.2 turns the formal incoming restore into a three-phase transaction: read-only plan, move-only apply, and final record commit. This specifically prevents mixed sleep/dining restores from creating sleep records before dining food has been fully validated and moved.
- M6.2A.5.2 validation passed UTF-8 XML parse for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2A.5.1.1 Launch GroupID safety fix validation passed UTF-8 XML parse for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors.
- M6.2A.6 validation passed UTF-8 XML parse for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed. Release build passed with 0 warnings and 0 errors. M6.2A.6 adds DevMode arrival-action diagnostics, a narrow supported-arrival predicate, localized unsupported-arrival launch failure text, and `plans/HABITAT_LIVING_ARRIVAL_ACTION_AUDIT.md`. It does not formally support new arrival actions.
