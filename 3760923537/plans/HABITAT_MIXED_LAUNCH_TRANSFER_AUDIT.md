# M6.2C Habitat Mixed Occupant Launch Transfer Audit

Status: M6.2C audit/design plus implementation checkpoints. M6.2C.5 cleans the obsolete holder-transfer DevMode button surface after formal mixed stabilization. It does not change Habitat transfer semantics, MedicalBay blockers, arrival support, XML gameplay defs, localization, or any ordinary-cargo conversion of holder contents.

Date: 2026-05-02

## Scope

M6.2C covers formal mixed Habitat holder launch transfer for:

- Living Habitat sleep records.
- Living Habitat dining pawn records.
- Dining food paired with dining pawns.
- Recreation Room / Habitat joy records.
- Mixed holder states such as sleep + joy, dining + joy, and sleep + dining + joy.

Out of scope:

- MedicalBay patients. These remain M6.3.
- MedicalBay treatment, treatment reservations, or doctor jobs.
- Caravan arrival.
- Settlement trade/gift/visit/attack arrival.
- Space sites.
- Null / contents-lost arrival.
- Unknown or modded arrival actions.
- Any change to current M6.2A sleep/dining behavior.
- Any change to current M6.2B joy-only behavior.

## Current Stable Baseline

Currently formal-supported:

- Habitat empty launch.
- Sleep only.
- Dining only.
- Sleep + dining.
- Joy only.
- Sleep + joy.
- Dining + joy.
- Sleep + dining + joy.
- Ordinary map landing through `CT_ModularShuttleIncoming`.
- Site / ClaimableSite `TransportersArrivalAction_VisitSite` path when it routes through `DropShuttle -> CT_ModularShuttleIncoming -> ModularShuttleIncoming.Impact`.

Currently blocked:

- Unknown holder pawn.
- Orphan dining food.
- Invalid sleep, dining, or joy record.
- MedicalBay patient.
- Active holder-transfer manifest.
- Unsupported arrival action.

## Files Reviewed

- `Source/Comps/CompShuttleHabitatOccupancy.cs`
- `Source/Comps/ShuttleHabitatOccupantRecord.cs`
- `Source/Comps/ShuttleHabitatDiningOccupantRecord.cs`
- `Source/Comps/ShuttleHabitatJoyOccupantRecord.cs`
- `Source/Comps/ShuttleHolderLaunchManifest.cs`
- `Source/Launch/ShuttleHolderLaunchTransferService.cs`
- `Source/Launch/ShuttleLaunchValidator.cs`
- `Source/Core/ShuttleController.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/World/ModularShuttleIncoming.cs`
- `Source/Launch/ShuttleWorldTargetingService.cs`
- `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md`
- `plans/HABITAT_RECREATION_LAUNCH_TRANSFER_AUDIT.md`
- `plans/HABITAT_LIVING_ARRIVAL_ACTION_AUDIT.md`
- `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md`
- `plans/MEDICAL_BAY_MVP_EXECPLAN.md`

## Current Record Audit

### Sleep Record

Runtime type:

- `ShuttleHabitatOccupantRecord`

Persisted fields:

- `Pawn pawn`
- `int restStartTick`
- `int restedTicks`
- `bool isSleeping`

Manifest fields currently available:

- holder kind `HabitatSleep`
- activity kind `Sleep`
- record kind `HabitatSleepPawn`
- `ThingID`, `DefName`, `Label`
- `ActivityID`
- `OriginalRecordIndex`
- `RestStartTick`
- `RestedTicks`
- `IsSleeping`
- `ExportTick`
- `TransferPhase`
- `DebugNotes`

Current export entry point:

- `CompShuttleHabitatOccupancy.TryExportLivingForLaunch(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.TryExportHabitatLivingToLaunchHandoff(...)`

Current restore entry point:

- `CompShuttleHabitatOccupancy.TryRestoreLivingFromLaunchStaging(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.TryRestoreBeforeIncomingImpact(...)`

Current formal gate:

- `CompShuttleHabitatOccupancy.CanTransferLivingForLaunch(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.CanUseHabitatLivingLaunchTransfer(...)`

Restore needs:

- Find pawn by manifest `ThingID` in cargo/incoming staging.
- Verify pawn is not destroyed.
- Verify no conflicting live sleep/dining/joy record exists.
- Move pawn to `habitatHeldThings`.
- Rebuild `ShuttleHabitatOccupantRecord`.
- Remove manifest entry only after the whole restore succeeds.

### Dining Record

Runtime type:

- `ShuttleHabitatDiningOccupantRecord`

Persisted fields:

- `Pawn pawn`
- `Thing food`
- `int diningStartTick`
- `int chewTicksLeft`
- `int chewTicksTotal`
- `bool isDining`
- `bool finalized`

Manifest fields currently available:

- holder kind `HabitatDiningPawn`
- holder kind `HabitatDiningFood`
- activity kind `Dining`
- record kind `HabitatDiningPawn`
- record kind `HabitatDiningFood`
- shared `ActivityID`
- pawn `ThingID`, `DefName`, `Label`
- food `ThingID`, `DefName`, `Label`
- `FoodThingID`
- `FoodDefName`
- `FoodLabel`
- `FoodStackCount`
- `DiningStartTick`
- `ChewTicksLeft`
- `ChewTicksTotal`
- `IsDining`
- `Finalized`
- `ExportTick`
- `TransferPhase`
- `DebugNotes`

Current export entry point:

- `CompShuttleHabitatOccupancy.TryExportLivingForLaunch(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.TryExportHabitatLivingToLaunchHandoff(...)`

Current restore entry point:

- `CompShuttleHabitatOccupancy.TryRestoreLivingFromLaunchStaging(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.TryRestoreBeforeIncomingImpact(...)`

Current formal gate:

- `CompShuttleHabitatOccupancy.CanTransferLivingForLaunch(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.CanUseHabitatLivingLaunchTransfer(...)`

Dining food transaction requirements:

- Each dining activity must have exactly one pawn entry and one food entry.
- Pawn and food must move together or not at all.
- Food stack allocation must be planned before any record is rebuilt.
- If a food stack was merged during launch/incoming staging, restore may split a real stack only after the full batch has preflighted successfully.
- If food cannot be found or allocated, no dining record should be committed.
- Dining food must not remain ordinary cargo after successful holder restore.

### Joy Record

Runtime type:

- `ShuttleHabitatJoyOccupantRecord`

Persisted fields:

- `Pawn pawn`
- `JoyKindDef joyKind`
- `int joyStartTick`
- `int joyTicks`
- `float joyGainRate`
- `int maxJoyTicks`
- `bool isJoying`

Manifest fields currently available:

- holder kind `HabitatJoy`
- activity kind `Joy`
- record kind `HabitatJoyPawn`
- `ThingID`, `DefName`, `Label`
- `ActivityID`
- `OriginalRecordIndex`
- `JoyKindDefName`
- `JoyKindLabel`
- `JoyStartTick`
- `JoyTicks`
- `JoyGainRate`
- `MaxJoyTicks`
- `IsJoying`
- `ExportTick`
- `TransferPhase`
- `DebugNotes`

Current export entry point:

- `CompShuttleHabitatOccupancy.TryExportJoyForLaunch(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.TryExportHabitatJoyToLaunchHandoff(...)`

Current restore entry point:

- `CompShuttleHabitatOccupancy.TryRestoreJoyFromLaunchStaging(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.TryRestoreBeforeIncomingImpact(...)`

Current formal gate:

- `CompShuttleHabitatOccupancy.CanTransferJoyOnlyForLaunch(...)`
- service wrapper: `ShuttleHolderLaunchTransferService.CanUseHabitatJoyLaunchTransfer(...)`

Restore needs:

- Find pawn by manifest `ThingID`.
- Resolve `JoyKindDefName`.
- Verify no conflicting live sleep/dining/joy record exists.
- Move pawn to `habitatHeldThings`.
- Rebuild `ShuttleHabitatJoyOccupantRecord`.
- Remove manifest entry only after the whole restore succeeds.

## Current Split Path Limitation

The launch service currently chooses exactly one holder transfer path:

- if joy occupants are present, it calls the formal joy path;
- otherwise, it calls the formal living sleep/dining path.

This keeps joy-only and sleep/dining-only states safe, but it intentionally blocks mixed sleep/dining + joy. It also means future mixed support cannot be implemented by simply turning on both existing paths without a new transaction boundary.

## Mixed Risk Analysis

Do not simply call:

- `TryRestoreLivingFromLaunchStaging(...)`
- then `TryRestoreJoyFromLaunchStaging(...)`

or the reverse.

Risks:

- Sleep restore may succeed and commit sleep records, then joy restore may fail. The holder ends with a partial record set and an active manifest.
- Joy restore may succeed and clear joy entries, then dining restore may fail because a dining food Thing is missing or ambiguous.
- Dining pawn could move back before its food allocation fails, creating the appearance that the pawn survived while the dining activity is broken.
- Dining food may be split from an incoming stack for one activity, then a later joy or sleep move may fail, requiring a rollback that can now involve split stacks.
- A pawn could appear in multiple record categories across sleep/dining/joy if a corrupted manifest or stale live record exists.
- Live record conflict could be detected only after one subsystem has already committed its records.
- A manifest/Thing mismatch after save/load could leave some entries restored and others still in staging.
- If a partial restore leaves holder manifest Things in `CompTransporter.innerContainer`, `base.Impact()` or later unload paths can treat them as ordinary cargo.
- If one subsystem clears its manifest entries independently, failure diagnostics lose the full mixed context.

The same warning applies to export:

- Do not call `TryExportLivingForLaunch(...)` and then `TryExportJoyForLaunch(...)` as separate commits.
- If living export succeeds and joy export fails, rollback must know about both categories and must restore every live record consistently.
- If joy export succeeds and living export later fails, joy cannot remain exported while the launch is aborted.

## Unified Mixed Restore Plan

Recommended new type:

- `HabitatMixedRestorePlan`

Suggested child plan entries:

- `SleepRestorePlanEntry`
- `DiningRestorePlanEntry`
- `JoyRestorePlanEntry`
- `MovedThingTransactionEntry`
- `SplitFoodAllocationEntry`

The plan-building phase must be read-only:

- no Thing moves;
- no `ThingOwner.TryAddOrTransfer(...)`;
- no food split;
- no live record creation;
- no manifest cleanup;
- no entry phase mutation except possibly diagnostics after a final failure decision.

Preflight must validate:

- Every sleep pawn exists in a recognized source owner.
- Every dining pawn exists in a recognized source owner.
- Every dining activity has exactly one pawn entry and one food entry.
- Every dining food entry can be allocated with enough stack count.
- Every joy pawn exists in a recognized source owner.
- Every saved `JoyKindDefName` resolves to a `JoyKindDef`.
- No orphan dining food entry exists.
- No duplicate `ActivityID` exists within the same activity kind.
- No duplicate pawn `ThingID` exists across sleep, dining, and joy entries.
- No duplicate food allocation consumes the same stack beyond available count.
- No live sleep/dining/joy record already references a planned pawn.
- `habitatHeldThings` does not already contain unsupported extra pawns or orphan food.
- Each source owner is known for rollback diagnostics.
- Manifest version is supported.
- Arrival action is supported before restore/export can be attempted.

## Unified Transaction Design

Formal mixed restore must use one transaction with four phases.

### Phase 1: Preflight

- Build `HabitatMixedRestorePlan`.
- Validate all sleep, dining, and joy entries together.
- Validate all dining food allocations together.
- Validate all live-record conflicts together.
- Fail before moving anything if any category is invalid.

### Phase 2: ApplyMoves

- Move sleep pawns to `habitatHeldThings`.
- Move dining pawns to `habitatHeldThings`.
- Move dining food or allocated food splits to `habitatHeldThings`.
- Move joy pawns to `habitatHeldThings`.
- Track original owner for every moved Thing.
- Track split food allocation source stack/owner.
- Do not create records.
- Do not remove manifest entries.

### Phase 3: CommitRecords

Only after every move succeeds:

- create `ShuttleHabitatOccupantRecord` for sleep entries;
- create `ShuttleHabitatDiningOccupantRecord` for dining entries;
- create `ShuttleHabitatJoyOccupantRecord` for joy entries;
- mark all entries `Restored`;
- update debug notes with the mixed transaction result.

Partial record commit is forbidden. A sleep record should not be committed if a later joy record cannot be committed. A joy record should not be committed if any dining food allocation failed.

### Phase 4: CleanupManifest

Only after all records commit successfully:

- remove `HabitatSleep`, `HabitatDiningPawn`, `HabitatDiningFood`, and `HabitatJoy` entries from the manifest as one mixed cleanup;
- if the manifest is otherwise empty, clear the transfer state;
- if DevTest or future holder entries remain, preserve them.

Sleep/dining and joy entries must not be cleared independently in a mixed restore.

## Rollback And Failure Policy

Move failure:

- Move already moved Things back to their original owner.
- Roll back split dining food to its source owner or merge-compatible source stack if safe.
- Do not create any sleep/dining/joy records.
- Do not clear mixed manifest entries.

Food split failure:

- Treat as preflight/apply failure depending on timing.
- Return split food to original owner.
- If a source stack was changed, restore the stack count or keep a real split Thing with clear ownership.
- Log the activity ID and source owner.

Rollback failure:

- Safe-eject the affected Thing near the incoming shuttle if a map/fallback cell exists.
- Mark the corresponding manifest entry `Failed`.
- Preserve enough diagnostic data to identify the Thing, record kind, activity ID, source owner, and phase.

Safe-eject failure:

- Quarantine the Thing in an explicit diagnostic holder only if visible safe-eject is unavailable.
- Keep the active manifest.
- Do not report the holder transfer as fully restored.

Manifest cleanup after failure:

- If a required Thing cannot be found, keep the manifest active. Do not silently clear.
- If every failed Thing has been visibly safe-ejected and no hidden owner still exists, a later explicit recovery tool may allow manifest cleanup, but it must write persistent diagnostics first.
- Default formal restore should preserve manifest entries on unresolved failure.

Failure logs must include:

- `thingID`
- `defName`
- `label`
- `ActivityID`
- `RecordKind`
- `HolderKind`
- `TransferPhase`
- source owner label or owner role
- whether the Thing was found/destroyed
- whether it was moved/split/safe-ejected/quarantined

## Unified Mixed Export Design

Mixed export also needs a single transaction.

Do not simply call living export and joy export separately.

Recommended export phases:

1. Preflight all live sleep, dining, and joy records.
2. Validate holder contents match exactly the supported record set.
3. Validate no duplicate pawn across live records.
4. Validate every dining pawn has a held food Thing.
5. Snapshot all records into one manifest batch.
6. Move all Things to the launch handoff container:
   - sleep pawns;
   - dining pawns;
   - dining food;
   - joy pawns.
7. Remove live records only after each associated Thing move succeeds.
8. If any move fails, roll back every moved Thing and every live record across all categories.
9. Mark entries `InFlight` only after the entire batch is consistent.

Dining remains all-or-nothing per activity:

- if pawn moves but food fails, rollback pawn;
- if food moves but pawn fails, rollback food;
- never leave dining food as ordinary cargo.

Joy is independent per pawn but not independent from the batch:

- a failed joy move must rollback living exports if they were part of the same mixed launch;
- a failed dining move must rollback joy exports if they were already moved.

## Validator And Readiness Design

Current formal support:

- sleep only;
- dining only;
- sleep + dining;
- joy only.

Future M6.2C support:

- sleep + joy;
- dining + joy;
- sleep + dining + joy.

Continue fail-closed for:

- unknown holder pawn;
- orphan dining food;
- invalid sleep record;
- invalid dining record;
- invalid joy record;
- duplicate pawn across records;
- duplicate activity ID;
- MedicalBay patient;
- active manifest;
- unsupported arrival action;
- missing transfer-state comp;
- manifest version mismatch;
- transfer service unavailable.

Recommended formal gate:

- `CanTransferMixedHabitatForLaunch(out string failureReason)`
- `CanUseHabitatMixedLaunchTransfer(shuttleHost, arrivalAction, out string failureReason)`
- `NeedsHabitatMixedLaunchTransfer(shuttleHost)`

Decision rule:

- If holder has sleep/dining but no joy, existing M6.2A path may remain.
- If holder has joy but no sleep/dining, existing M6.2B path may remain.
- If holder has both living and joy, M6.2C mixed gate must be used.
- Do not let `NeedsHabitatJoyLaunchTransfer(...)` automatically route mixed states into joy-only export.

Readiness should match validator behavior:

- no Habitat occupied error for supported mixed states after M6.2C formalization;
- explicit error for mixed invalid state;
- explicit error for unsupported arrival;
- MedicalBay occupied remains a separate error;
- active manifest remains a separate error.

## Arrival Action Compatibility

M6.2C should not add new arrival classes.

Supported arrivals remain:

- ordinary map landing through `CT_ModularShuttleIncoming`;
- Site / ClaimableSite `TransportersArrivalAction_VisitSite` when it routes through `DropShuttle -> CT_ModularShuttleIncoming -> ModularShuttleIncoming.Impact`.

Still forbidden:

- `TransportersArrivalAction_FormCaravan`;
- settlement trade/gift/visit/attack;
- space site;
- null / contents-lost fallback;
- unknown or modded arrival actions;
- any path that bypasses `TryRestoreBeforeIncomingImpact(...)`.

World-targeting fallback:

- Keep using vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)`.
- Do not hand-write edge/center arrival actions.
- The transfer-aware holder list may continue to include ordinary transporter holders plus `CompShuttleHabitatOccupancy`.
- Mixed prevalidation must run before adding fallback options.

## Recommended Implementation Route

### M6.2C.1: Manifest / Read-only Mixed Plan Helper

Modification range:

- Add mixed plan data structures and read-only builder helpers.
- Add duplicate/activity/pawn/source-owner validation.
- Add diagnostics and DevMode dump helpers.
- No export, restore, validator relaxation, or incoming impact changes.

Acceptance:

- A mixed manifest can be classified into sleep, dining, and joy plan entries.
- Preflight detects duplicate pawn, duplicate activity, orphan food, missing joy kind, and live record conflicts.
- No Thing moves occur.

Forbidden:

- No gameplay launch behavior change.
- No blocker relaxation.
- No MedicalBay transfer.

Hand-test focus:

- Dev dump of a synthetic or existing manifest.
- Confirm bad manifests fail with precise diagnostics.

## M6.2C.1 Implementation Checkpoint

M6.2C.1 adds the first code-only building block for the future mixed transaction:

- `CompShuttleHabitatOccupancy.TryBuildHabitatMixedRestorePlan(...)`
- `HabitatMixedRestorePlan`
- `HabitatMixedSleepRestorePlanEntry`
- `HabitatMixedDiningRestorePlanEntry`
- `HabitatMixedJoyRestorePlanEntry`
- `HabitatMixedFoodAllocation`
- `HabitatMixedSourceOwnerRef`

The helper is intentionally read-only. It reads the manifest and the supplied staging owners, classifies sleep, dining, dining food, and joy entries, records source-owner labels for diagnostics, and can dump the resulting plan for debug review. It does not move any `Thing`, does not split dining food stacks, does not create sleep/dining/joy records, does not clear manifest entries, and does not change `TransferPhase` or debug notes.

Preflight rules implemented:

- Sleep entries require a non-null `ActivityID`, an existing non-destroyed pawn, a known source owner, no duplicate `ActivityID`, no duplicate pawn thing ID, and no conflicting live sleep/dining/joy record.
- Dining pawn and food entries are paired by `ActivityID`; missing pawn entries, missing food entries, duplicate pawn activity IDs, duplicate food activity IDs, and orphan food entries fail the plan.
- Dining food allocation is planned across the whole batch with a reserved stack-count table, so one stack cannot be over-allocated by multiple dining activities.
- Joy entries require a non-null `ActivityID`, an existing non-destroyed pawn, a valid `JoyKindDef`, a known source owner, no duplicate activity ID, no duplicate pawn thing ID, and no conflicting live record.
- Planned pawn IDs are tracked across sleep, dining, and joy so a pawn cannot appear in more than one restored activity.
- Existing `habitatHeldThings` content is checked for unsupported extra pawns or unsupported non-pawn Things before the plan succeeds.

No production path calls this helper yet. Existing formal sleep/dining restore, joy-only restore, launch validation, export selection, incoming impact restore, arrival action support, MedicalBay blocking, active-manifest blocking, and mixed launch blocking remain unchanged. M6.2C.2 should use this helper as the preflight layer for a DevMode local staging mixed export/restore spike.

### M6.2C.2: DevMode Local Staging Mixed Export / Restore Spike

Modification range:

- DevMode-only mixed export to local staging.
- DevMode-only mixed restore from local staging.
- DevMode rollback for the whole mixed batch.

Acceptance:

- sleep + joy local staging round-trip restores both records.
- dining + joy local staging round-trip restores pawn, food, and joy record.
- sleep + dining + joy local staging round-trip restores all records.
- Any failure keeps manifest diagnostic state.

Forbidden:

- No real launch handoff.
- No incoming restore.
- No formal gate.
- No new arrival support.

Hand-test focus:

- local staging export;
- local staging restore;
- rollback after partial staging failure;
- record fields preserved.

## M6.2C.2 Implementation Checkpoint

M6.2C.2 adds the first DevMode-only mixed sleep/dining/joy local staging transaction:

- `[DEV] Export Habitat mixed spike`
- `[DEV] Rollback Habitat mixed export`
- `[DEV] Restore Habitat mixed from local staging`

Export rules implemented:

- Requires `Prefs.DevMode`.
- Requires no active manifest before export.
- Requires the local staging holder to be empty.
- Requires a true mixed state: at least one sleep or dining record, at least one joy record, no unknown held pawn, no orphan/unsupported holder content, and valid sleep/dining/joy records.
- Snapshots sleep records with `AddHabitatSleepEntry(...)`.
- Snapshots dining pawn and dining food records with shared `ActivityID` through `AddHabitatDiningPawnEntry(...)` and `AddHabitatDiningFoodEntry(...)`.
- Snapshots joy records through `AddHabitatJoyEntry(...)`.
- Moves sleep pawns, dining pawns, dining food, and joy pawns to the local staging holder.
- Removes live sleep/dining/joy records only after the whole snapshot/move batch succeeds.
- Rolls back exported Things and records if any export step fails.

Restore rules implemented:

- Requires `Prefs.DevMode`.
- Uses `TryBuildHabitatMixedRestorePlan(...)` as the read-only preflight layer.
- Preflights the whole mixed manifest before moving anything.
- For the local staging spike, rejects dining food allocations that would require splitting, because local staging export should preserve exact dining food Things.
- Applies moves first: sleep pawns, dining pawns, dining food, and joy pawns return to `habitatHeldThings`.
- Does not create records during the move phase.
- Commits sleep, dining, and joy records only after every move succeeds.
- Removes `HabitatSleep`, `HabitatDiningPawn`, `HabitatDiningFood`, and `HabitatJoy` manifest entries only after full commit succeeds.
- On failure, rolls moved Things back to local staging, does not create partial records, and does not clear the manifest.

Rollback rules implemented:

- DevMode rollback can recover a local staging mixed export without running the restore transaction.
- It moves staged or already-held sleep/dining/joy Things back to `habitatHeldThings`, rebuilds missing live records from manifest entries, and clears mixed manifest entries only after success.
- Dining pawn and dining food remain all-or-nothing by `ActivityID`.

Safety polish after first hand test:

- M6.2A living-only local rollback/restore now refuses a manifest that also contains `HabitatJoy`.
- M6.2B joy-only local rollback/restore now refuses a manifest that also contains `HabitatSleep`, `HabitatDiningPawn`, or `HabitatDiningFood`.
- Mixed manifests must be recovered with the M6.2C.2 mixed restore or mixed rollback buttons so a legacy one-category DevMode tool cannot partially process a mixed manifest.

Boundaries:

- No real launch handoff.
- No incoming restore.
- No formal mixed validator/readiness relaxation.
- No new arrival action support.
- No MedicalBay patient transfer.
- No change to existing M6.2A sleep/dining formal transfer.
- No change to existing M6.2B joy-only formal transfer.
- Mixed sleep/dining + joy launch remains unsupported and fail-closed.

## M6.2C.2.1 Playtest Checkpoint

Manual testing confirmed the M6.2C.2 DevMode local staging mixed transaction baseline:

- `sleep + joy` mixed local export to staging and restore from staging passed.
- `dining + joy` mixed local export to staging and restore from staging passed.
- `sleep + dining + joy` mixed local export to staging and restore from staging passed.
- Local staging rollback is available as the recovery path for exported mixed manifests.
- Dining food was preserved; no food loss or duplication was observed.
- Sleep, dining, and joy live records were rebuilt after restore.
- The local staging holder was empty after successful restore.
- Mixed manifest entries were cleaned after successful restore.
- Ordinary mixed launch remains blocked.
- Active manifest remains a launch blocker.
- MedicalBay patients remain launch blockers.
- Existing M6.2A sleep/dining formal launch transfer still works.
- Existing M6.2B joy-only formal launch transfer still works.

Safety baseline:

- A mixed manifest must be closed with `[DEV] Restore Habitat mixed from local staging` or `[DEV] Rollback Habitat mixed export`.
- The older M6.2A living-only Dev restore/rollback must not process mixed manifests.
- The older M6.2B joy-only Dev restore/rollback must not process mixed manifests.
- Mixed local staging is still a DevMode spike only.
- No real launch handoff is connected yet.
- No incoming restore is connected yet.
- No formal mixed launch gate is enabled yet.
- No MedicalBay transfer is included.
- No new arrival action is supported.

Recommended next stage:

- M6.2C.3 should add a DevMode-only, one-shot Habitat mixed real launch handoff spike.
- The spike should export mixed contents into the real launch `ActiveTransporterInfo.innerContainer`, survive world travel and save/load, and restore through one unified mixed restore transaction before incoming `base.Impact()`.
- M6.2C.3 should still not formalize ordinary mixed launch.

### M6.2C.3: DevMode Real Launch Mixed Handoff Spike

Modification range:

- DevMode one-shot mixed real launch export.
- Incoming pre-`base.Impact()` mixed restore.
- Save/load during world travel.

Acceptance:

- sleep + joy survives launch/save-load/landing.
- dining + joy survives launch/save-load/landing.
- sleep + dining + joy survives launch/save-load/landing.
- No holder contents spawn as ordinary cargo.
- Failure keeps visible diagnostics.

Forbidden:

- No ordinary mixed launch yet.
- No MedicalBay transfer.
- No new arrival classes.

Hand-test focus:

- ordinary map landing;
- ClaimableSite `VisitSite`;
- save/load in flight;
- forced restore failure diagnostics.

## M6.2C.3 Implementation Checkpoint

M6.2C.3 adds a DevMode-only one-shot real launch handoff spike for mixed Habitat holders:

- New DevMode gizmo: `[DEV] Enable next Habitat mixed launch transfer spike`.
- New persisted one-shot flag on `CompShuttleHolderLaunchTransferState`: `devHabitatMixedRealLaunchSpikeEnabled`.
- Launch validation allows mixed sleep/dining + joy only when `Prefs.DevMode` is active, the one-shot flag is enabled, the holder state passes mixed prevalidation, the arrival action is supported, there is no active manifest, and MedicalBay has no patient.
- Without the flag, mixed sleep/dining + joy remains blocked.

Export handoff:

- Mixed export runs after cargo commit and before leaving skyfaller spawn.
- Destination is the committed launch `ActiveTransporterInfo.innerContainer`, not the local staging holder.
- Export snapshots sleep, dining pawn, dining food, and joy records into one manifest batch.
- Export moves sleep pawns, dining pawns, dining food, and joy pawns together.
- Live sleep/dining/joy records are removed only after the full move batch succeeds.
- Export failure rolls back the mixed batch and keeps diagnostics.
- Leaving skyfaller failure rolls back mixed export before cargo/runtime rollback.

Incoming restore:

- `TryRestoreBeforeIncomingImpact(...)` now detects manifests that contain both Habitat living and Habitat joy entries and routes them through unified mixed restore.
- Mixed restore uses `TryBuildHabitatMixedRestorePlan(...)` for read-only preflight.
- It applies all moves before creating any sleep/dining/joy record.
- It commits all records together and removes mixed manifest entries only after success.
- It does not separately call living restore and joy restore for mixed manifests.
- Dining food allocation can recover merged/stacked food through the same transaction boundary, including split rollback on failure.

Boundaries:

- M6.2C.3 is still DevMode-only.
- Ordinary mixed launch is not formalized.
- No MedicalBay patient transfer.
- No new arrival action support.
- Supported arrivals remain ordinary modular shuttle landing and Site / ClaimableSite `VisitSite` paths that reach `CT_ModularShuttleIncoming`.
- Existing M6.2A sleep/dining formal transfer and M6.2B joy-only formal transfer remain unchanged.

## M6.2C.3.1 Playtest Checkpoint

Manual testing confirms the M6.2C.3 DevMode-only real launch handoff spike is a viable lifecycle baseline:

- Without `[DEV] Enable next Habitat mixed launch transfer spike`, mixed sleep/dining + joy launch remains blocked.
- With the one-shot DevMode flag, mixed Habitat contents can be exported into the real launch `ActiveTransporterInfo.innerContainer`.
- `sleep + joy` mixed occupants can launch, travel through the real world-flight container chain, and restore to the Habitat holder.
- `dining + joy` mixed occupants can launch and restore, with dining food preserved.
- `sleep + dining + joy` mixed occupants can launch and restore through the unified mixed restore transaction.
- Save/load during flight remains compatible with the manifest and holder restore chain.
- Site / ClaimableSite `VisitSite` can use the same supported incoming restore path when the DevMode flag is active.
- Incoming restore happens before `base.Impact()` and does not let mixed holder contents become ordinary cargo.
- Restored records include sleep, dining, dining food, and joy state; successful restore clears mixed manifest entries.

Safety baseline:

- Mixed manifests must continue to restore through the unified mixed transaction, not separate living-only plus joy-only restore calls.
- The one-shot flag remains DevMode-only and is cleared after a launch attempt.
- Ordinary mixed launch remains blocked until M6.2C.4.
- MedicalBay patients, active manifests, unsupported arrivals, caravan/settlement/space/null/unknown paths, and new arrival classes remain blocked.
- Existing M6.2A sleep/dining formal transfer and M6.2B joy-only formal transfer remain the production paths for non-mixed holders.

Next recommended stage:

- M6.2C.4 should formalize mixed Habitat launch transfer by removing the DevMode one-shot requirement for valid mixed states only.
- M6.2C.4 should keep the supported arrival set unchanged.
- M6.2C.4 should keep MedicalBay patient transfer out of scope.
- M6.2C.4 should retain active-manifest fail-closed behavior and the unified mixed restore transaction.

### M6.2C.4: Formal Mixed Gate

Modification range:

- Formal mixed validator/readiness gate.
- Formal mixed export selection in launch service.
- Formal mixed restore/rollback path.
- Documentation updates.

Acceptance:

- sleep + joy launches without Dev flag.
- dining + joy launches without Dev flag.
- sleep + dining + joy launches without Dev flag.
- supported arrivals match M6.2A/M6.2B supported set.
- invalid holder states still block.

Forbidden:

- No MedicalBay patient transfer.
- No caravan/settlement/space/null/unknown arrival.
- No incoming impact rewrite.
- No ordinary cargo conversion.

Hand-test focus:

- all mixed combinations;
- ClaimableSite;
- active manifest blocker;
- MedicalBay patient blocker;
- no duplication/loss.

## M6.2C.4 Implementation Checkpoint

M6.2C.4 promotes the tested mixed Habitat holder lifecycle from DevMode one-shot spike to ordinary launch behavior:

- `sleep + joy`, `dining + joy`, and `sleep + dining + joy` are now formally eligible for Habitat holder launch transfer.
- Formal mixed validation no longer requires `Prefs.DevMode` or `[DEV] Enable next Habitat mixed launch transfer spike`.
- Mixed prevalidation still requires a true mixed state, valid sleep/dining/joy records, held pawns/food, no unknown holder pawn, no orphan dining food, no active manifest, and a supported arrival action.
- MedicalBay patients remain blocked by the independent MedicalBay blocker.
- Active holder-transfer manifests remain fail-closed before any new launch.

Formal export path:

- `ElectricShuttleLaunchService` now selects mixed export first when `NeedsHabitatMixedLaunchTransfer(...)` is true.
- Mixed export runs after cargo commit and groupID validation, before leaving skyfaller spawn.
- Destination remains the real committed launch `ActiveTransporterInfo.innerContainer`.
- Mixed export snapshots sleep, dining pawn, dining food, and joy records into one manifest batch.
- Mixed export moves sleep pawns, dining pawns, dining food, and joy pawns together and removes live records only after the batch succeeds.
- Export failure rolls back the mixed batch as one group.

Rollback / restore:

- Skyfaller-spawn failure rolls back mixed export before DevTest rollback and cargo/runtime rollback.
- Incoming mixed manifests continue to restore before `base.Impact()`.
- If a manifest contains both Habitat living and Habitat joy entries, restore must use unified mixed restore and must not call living restore plus joy restore separately.
- Unified mixed restore preflights all entries, applies all moves, commits all records together, and clears mixed manifest entries only after success.
- Restore failure keeps diagnostics and does not silently clear manifest entries.

Arrival support remains unchanged:

- Supported: ordinary modular shuttle landing through `CT_ModularShuttleIncoming`.
- Supported: Site / ClaimableSite `VisitSite` path through `DropShuttle -> CT_ModularShuttleIncoming`.
- Blocked: caravan, settlement trade/gift/visit/attack, space site, null / contents-lost arrival, unknown or modded arrival actions.

Dev tools:

- M6.2C.5 removes the obsolete local staging export/restore/rollback gizmos and one-shot real launch spike gizmos from the visible DevMode surface.
- `Dump holder transfer manifest` remains visible for diagnostics.
- `[DEV DANGER] Clear non-Habitat test manifest only` remains visible, but refuses any Habitat living or joy manifest entries and never moves, restores, recovers, or ejects Things.
- The underlying helper methods remain in code for emergency diagnostics and old-save recovery, but normal testing should use formal launch paths.

### M6.2C.5: Playtest Checkpoint / Cleanup

Modification range:

- Documentation checkpoint.
- Naming/log polish.
- Checklist updates.
- Diagnostics-only DevMode surface cleanup.

Acceptance:

- Manual test results are recorded.
- Unsupported categories remain explicit.
- Obsolete holder-transfer staging and one-shot spike gizmos are no longer visible.
- Manifest dump remains available.
- Clear-manifest action is restricted to non-Habitat test entries and clearly states that it does not move Things.
- Next MedicalBay transfer stage is clearly separate.

Forbidden:

- No new gameplay capability.
- No MedicalBay transfer.
- No new arrival support.

## M6.2C.5 Implementation Checkpoint

M6.2C.5 removes the completed spike controls from the DevMode gizmo surface:

Removed / hidden:

- `[DEV] Add holder transfer test item`
- `[DEV] Eject holder transfer test items`
- `[DEV] Export Habitat living spike`
- `[DEV] Rollback Habitat living export`
- `[DEV] Restore Habitat living from local staging`
- `[DEV] Export Habitat joy spike`
- `[DEV] Rollback Habitat joy export`
- `[DEV] Restore Habitat joy from local staging`
- `[DEV] Export Habitat mixed spike`
- `[DEV] Rollback Habitat mixed export`
- `[DEV] Restore Habitat mixed from local staging`
- `[DEV] Enable next Habitat joy launch transfer spike`
- `[DEV] Enable next Habitat mixed launch transfer spike`

Retained:

- `[DEV] Dump holder transfer manifest`
- `[DEV DANGER] Clear non-Habitat test manifest only`

Clear-manifest safety:

- The retained clear button refuses manifests containing `HabitatSleep`, `HabitatDiningPawn`, `HabitatDiningFood`, or `HabitatJoy`.
- It only clears non-Habitat test manifest entries.
- It explicitly does not move, restore, recover, or eject any Thing.
- Formal Habitat sleep/dining, joy-only, and mixed launch transfer paths are unchanged.

Implementation note:

- The underlying DevMode helper methods were intentionally kept in code for emergency diagnostics and old-save recovery.
- Only the player-facing DevMode gizmos were removed.

Hand-test focus:

- regression of sleep/dining-only;
- regression of joy-only;
- all mixed combinations;
- save/load during flight;
- ClaimableSite;
- failure diagnostics.

## Decision

M6.2C should proceed only after this audit because mixed support is a transaction problem, not a switch in the validator. The future implementation should build one mixed export/restore transaction that preflights sleep, dining, and joy together, moves Things together, commits records together, and cleans manifest entries together. Existing M6.2A and M6.2B paths should remain stable for non-mixed states until the mixed path proves itself through local staging, real launch handoff, and formal gate stages.
