# M6.2B Recreation Room Launch Transfer Audit

Status: M6.2B.5.1 joy-only Site / ClaimableSite VisitSite compatibility polish. This document still does not authorize mixed sleep/dining/joy transfer, MedicalBay transfer, new arrival actions, or gameplay XML changes.

Date: 2026-05-01

## Scope

M6.2B covers only Recreation Room / Habitat joy occupants:

- `ShuttleHabitatJoyOccupantRecord`
- joy pawns currently held in `CompShuttleHabitatOccupancy.habitatHeldThings`
- Recreation Room module capability contributed through the existing Habitat profile plumbing

M6.2B does not cover:

- Living Habitat sleep records
- Living Habitat dining pawn/food records
- Mixed sleep/dining + joy transfer; this is M6.2C and is audited in `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md`
- Medical Bay patients
- Medical Bay staff or treatment sessions
- caravan arrival
- unsupported arrival actions
- conversion of holder contents into permanent cargo truth

M6.2A sleep/dining transfer is already the formal path for sleep and dining only. M6.2B.5 formalizes joy-only transfer; mixed sleep/dining + joy occupants still block launch until a later mixed transaction phase proves the combined lifecycle.

## M6.2A / M6.2B Boundary

M6.2A owns only Living Habitat transfer:

- sleep pawn records;
- dining pawn records;
- dining food records.

M6.2B owns only Recreation Room / joy transfer:

- joy pawn records;
- saved joy kind;
- joy progress and timing fields;
- joy restore/safe-eject policy.

The `HabitatJoy` manifest schema fields belong to M6.2B.1. They are not part of the M6.2A formal sleep/dining launch path, and M6.2A validator/export/restore code must continue to reject joy occupants until the M6.2B formal gate is implemented and verified.

## Files Reviewed

- `Source/Comps/CompShuttleHabitatOccupancy.cs`
- `Source/Comps/ShuttleHabitatJoyOccupantRecord.cs`
- `Source/Comps/ShuttleHolderLaunchManifest.cs`
- `Source/Launch/ShuttleHolderLaunchTransferService.cs`
- `Source/AI/Habitat/HabitatUtility.cs`
- `Source/AI/Habitat/JobDriver_HabitatJoy.cs`
- `Source/AI/Habitat/HabitatJoyThoughtUtility.cs`
- `Source/Core/ShuttleHabitatReadModelBuilder.cs`
- `Source/Profile/Sections/HabitatProfile.cs`
- `Defs/ShuttleModules/ShuttleHabitatModules_Recreation.xml`
- `Defs/Joy/JoyKinds_ShuttleHabitat.xml`
- `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md`
- `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md`

## Current Runtime Shape

`CompShuttleHabitatOccupancy` uses one shared holder:

- `ThingOwner<Thing> habitatHeldThings`

It tracks three independent record lists:

- `sleepingOccupants`
- `diningOccupants`
- `joyOccupants`

Joy occupants are stored as pawns in the same holder, but their records are not compatible with sleep or dining records. M6.2A sleep/dining validation correctly fails closed when `joyOccupants.Count > 0`; M6.2B.5 adds a separate joy-only formal gate instead of folding joy into the Living Habitat gate.

Recreation Room modules are currently implemented through `ShuttleHabitatModuleDef` and the Habitat profile contribution path, but the XML is joy-only:

- `habitatSupportsSleep=false`
- `habitatSupportsDining=false`
- `habitatSupportsJoy=true`

Available test modules:

- `CT_Shuttle_RecreationRoom_Decent`
- `CT_Shuttle_RecreationRoom_Comfortable`
- `CT_Shuttle_RecreationRoom_Impressive`
- `CT_Shuttle_RecreationRoom_VeryImpressive`

## Joy Record Fields

`ShuttleHabitatJoyOccupantRecord` persists:

- `pawn`
- `joyKind`
- `joyStartTick`
- `joyTicks`
- `joyGainRate`
- `maxJoyTicks`
- `isJoying`

Current public/internal read access exposes:

- `Pawn`
- `JoyKind`
- `JoyStartTick`
- `JoyTicks`
- `JoyGainRate`
- `MaxJoyTicks`
- `IsJoying`

M6.2B.2 adds the narrow read-only `JoyStartTick` accessor and an internal full-state constructor so the DevMode rollback spike can rebuild joy records from manifest fields without reaching into private state.

## Joy Tick Semantics

`TickJoyOccupants()`:

- reconciles joy records to contained pawns;
- requires a powered joy-capable Habitat/Recreation profile through `TryGetJoyHabitat(...)`;
- aborts if the pawn is dead/destroyed, has no joy need, has no saved joy kind, or the current profile no longer supports that joy kind;
- applies joy gain each tick using `habitat.JoyGainFactor * record.JoyGainRate * 0.36f / 2500f`;
- increments `JoyTicks`;
- completes when joy need is effectively full or `JoyTicks >= MaxJoyTicks`;
- on completion, drops the pawn to the map and applies `CT_Shuttle_RecreationRoomEnjoyed` if `JoyTicks >= 600`.

M6.2B should treat flight as a transfer pause, not an automatic joy simulation phase. The simplest safe policy is:

- export snapshots `JoyTicks` and remaining record state;
- no joy is gained during flight;
- restore resumes normal joy ticking after landing if the Recreation Room capability is available;
- if restore cannot safely resume, safe-eject or end the joy session with diagnostics rather than silently converting the pawn to cargo.

## Entry And Admission

`JobDriver_HabitatJoy` performs the player/pawn path:

- reserves the shuttle host by joy slots;
- walks to the shuttle interaction cell;
- calls `CompShuttleHabitatOccupancy.TryEnterForJoy(...)`;
- the pawn is despawned and moved into `habitatHeldThings`;
- a `ShuttleHabitatJoyOccupantRecord` is added.

`HabitatUtility.CanUseHabitatForJoy(...)` requires:

- pawn and shuttle spawned on the same map;
- player shuttle;
- powered Habitat profile;
- `SupportsJoy`;
- positive joy slots;
- saved/selected joy kind support;
- free joy slot;
- reachability and reservation.

For launch transfer, spawned-map reachability is not relevant after export, but the powered Recreation Room/profile support still matters for whether a restored record can continue joy behavior.

## Manifest Extension Design

Future M6.2B manifest schema should add:

- holder kind: `HabitatJoy`
- activity kind: `Joy`
- record kind: `HabitatJoyPawn`

Suggested fields:

- `ThingID`
- `DefName`
- `Label`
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

This should remain separate from M6.2A sleep/dining fields. Joy entries should not reuse dining food fields or sleep rest fields.

## Export Design

M6.2B should use the same manifest-authoritative export model as M6.2A:

1. Preflight all joy records before moving anything.
2. Confirm every joy record has a held, alive, non-destroyed pawn.
3. Confirm every joy record has a valid `JoyKindDef`.
4. Confirm no duplicate pawn records.
5. Confirm holder pawns are all classified by sleep, dining, or joy records if the formal gate later supports mixed transfer.
6. Snapshot joy record fields into manifest.
7. Move joy pawns to the launch handoff container using non-merging transfer semantics.
8. Remove live joy records only after their pawns are successfully exported.
9. Roll back all moved joy pawns and rebuild joy records from the manifest if any export step fails.

Joy is simpler than dining because there is no paired food Thing, but it still must be all-or-nothing per manifest batch once mixed sleep/dining/joy transfer is allowed. A failed joy export must not leave sleep/dining records exported while joy records remain live unless the service can prove the whole batch is still internally consistent.

## Restore Design

Incoming restore should remain before `base.Impact()`.

Recommended restore phases:

1. Build a read-only restore plan from manifest entries and launch/incoming staging owners.
2. Validate every joy pawn exists, is not destroyed, and is not already restored.
3. Validate the arrival shuttle has a powered Recreation Room profile that supports the saved joy kind.
4. Apply only Thing moves back to `habitatHeldThings`, tracking original owners.
5. Commit `ShuttleHabitatJoyOccupantRecord` records only after every planned joy pawn is held again.
6. Mark joy entries `Restored`.
7. Remove joy entries from manifest only after the whole joy restore batch succeeds.

If the Recreation Room is missing, unpowered, or no longer supports the saved joy kind, M6.2B should not silently keep the pawn hidden in a holder. Preferred failure policy:

- safe-eject the pawn near the incoming shuttle;
- end the joy session without applying the completion thought unless the normal minimum/complete semantics are explicitly satisfied;
- keep diagnostics in the manifest/log;
- avoid ordinary cargo spawn when possible.

## Mixed Sleep/Dining/Joy Policy

The first formal M6.2B implementation, M6.2B.5, supports joy-only transfer only.

Mixed sleep/dining + joy support remains a separate future stage. That support should be enabled only after restore planning can validate the whole mixed manifest before moving any Thing. The current M6.2A transactional restore is a good model: preflight first, move second, commit records last.

Until the mixed stage:

- joy-only occupants may launch through the formal M6.2B.5 gate;
- joy mixed with sleep/dining must continue to block launch;
- unknown holder pawns must continue to block launch;
- orphan dining food must continue to block launch;
- Medical Bay patients must continue to block launch.

## Reconcile Risks

The live reconcile paths can remove invalid records when holder contents are missing. During launch export, holder contents are intentionally absent. Therefore M6.2B should not rely on live joy records staying valid while pawns are in the launch container.

Recommended rule:

- once a joy pawn is exported, the manifest is authoritative;
- live joy records are removed after successful export;
- rollback/restore rebuilds live joy records from manifest fields;
- UI/read-model state is never the transfer source of truth.

## Failure Policy

Active manifest:

- fail closed before launch;
- do not export a second batch into an unresolved manifest.

Export cannot find joy pawn:

- fail before moving anything if detected during preflight;
- keep records live.

Export move failure:

- rollback moved pawns to `habitatHeldThings`;
- rebuild records from manifest if records were removed;
- keep manifest active only if rollback cannot complete.

Skyfaller spawn failure after export:

- rollback joy export before cargo rollback, matching the M6.2A ordering.

Save/load during flight:

- manifest and pawns in launch handoff must survive through the shuttle-owned transfer state;
- restore after load must not depend on `Prefs.DevMode`.

Incoming restore cannot find pawn:

- fail with thing ID, def, label, activity ID, and phase;
- do not clear manifest;
- do not spawn a partial joy record.

Recreation Room unavailable or unsupported joy kind:

- safe-eject or end session with diagnostics;
- do not hide pawn in a failed holder state.

Unsupported arrival/caravan:

- fail closed before launch if holder occupants require restore.

## Launch Gate Design

M6.2B.0 does not change launch validation.

Future formal gate should allow Habitat occupants only when all held occupants are classified and transferable:

- sleep records valid through M6.2A;
- dining pawn/food records valid through M6.2A;
- joy records valid through M6.2B;
- no unknown held pawn;
- no orphan food;
- no invalid joy kind;
- no active manifest;
- supported arrival action only;
- Medical Bay patient blocker still separate and active.

Readiness issues should distinguish:

- joy transfer unsupported or invalid;
- unsupported joy kind;
- Recreation Room unavailable for restore;
- active holder transfer manifest;
- Medical Bay occupied;
- unsupported arrival action.

## Playtest Checklist

Before mixed joy launch support:

- joy-only pawn launches, travels, save/loads, lands, and restores to joy record;
- mixed sleep + joy restores both records;
- mixed dining + joy restores dining food and joy pawn without ordinary cargo leakage;
- mixed sleep + dining + joy restores as a full batch;
- joy kind, `JoyTicks`, `JoyGainRate`, `MaxJoyTicks`, and `IsJoying` survive save/load;
- Recreation Room UI/read-model shows the restored joy occupant;
- completion still ejects and applies thought only when appropriate;
- missing/unpowered Recreation Room safe-ejects rather than hiding pawn;
- unsupported joy kind safe-ejects or ends session with diagnostics;
- active manifest blocks launch;
- Medical Bay patient still blocks launch;
- ordinary cargo remains unaffected;
- no pawn loss;
- no pawn duplication;
- no joy pawn spawns as ordinary cargo.

## Recommended M6.2B Route

### M6.2B.1: Manifest Extension Only

- Add `HabitatJoy` / `Joy` / `HabitatJoyPawn` constants.
- Add joy fields to `ShuttleHolderLaunchManifestEntry`.
- Add `AddHabitatJoyEntry(...)`, `RemoveHabitatJoyEntries(...)`, and joy debug dump support.
- Do not export or restore real joy occupants.
- Keep joy occupant launch blocker active.

M6.2B.1 implementation note, 2026-05-01:

- `ShuttleHolderLaunchManifestConstants` now has `HabitatJoy`, `Joy`, and `HabitatJoyPawn` constants.
- `ShuttleHolderLaunchManifestEntry` can persist joy kind def/label, joy start tick, joy ticks, joy gain rate, max joy ticks, and the active joying flag.
- `AddHabitatJoyEntry(...)` and `RemoveHabitatJoyEntries()` started as schema helpers. M6.2B.2 first called them from DevMode local staging export/rollback, and M6.2B.5 later promoted them into the formal joy-only launch path.
- Debug dumps now include the joy fields for future spike diagnostics.
- M6.2B.1 itself did not read `CompShuttleHabitatOccupancy.joyOccupants`, move pawns, rebuild joy records, or relax launch blockers.

M6.2B.1 field check:

- pawn thing ID: `ThingID`
- pawn defName: `DefName`
- pawn label: `Label`
- joy kind defName: `JoyKindDefName`
- joy kind label: `JoyKindLabel`
- joy start tick: `JoyStartTick`
- joy progress ticks: `JoyTicks`
- joy gain rate: `JoyGainRate`
- max joy ticks: `MaxJoyTicks`
- active joying state: `IsJoying`
- activity ID: `ActivityID`
- phase: `TransferPhase`
- debug notes: `DebugNotes`

M6.2B.2 implementation note, 2026-05-01:

- Added DevMode-only Habitat joy local staging export and rollback.
- Export enumerates `joyOccupants` only, validates each joy pawn is still held in `habitatHeldThings`, validates a saved `JoyKindDef`, snapshots joy state via `AddHabitatJoyEntry(...)`, moves the pawn to the existing local staging holder, and removes the live joy record only after the move succeeds.
- Rollback moves staged joy pawns back to `habitatHeldThings`, rebuilds `ShuttleHabitatJoyOccupantRecord` from `JoyKindDefName`, `JoyStartTick`, `JoyTicks`, `JoyGainRate`, `MaxJoyTicks`, and `IsJoying`, then removes only `HabitatJoy` manifest entries after rollback succeeds.
- DevMode gizmos added: `[DEV] Export Habitat joy spike` and `[DEV] Rollback Habitat joy export`.
- The spike uses local staging only; it does not touch `ElectricShuttleLaunchService`, `ModularShuttleIncoming`, formal sleep/dining transfer, arrival support, or MedicalBay behavior.
- Joy occupants still block formal launch, and active manifests still block launch.

M6.2B.3 implementation note, 2026-05-01:

- Added DevMode-only Habitat joy local staging restore.
- Restore preflights every `HabitatJoy` entry before rebuilding records: pawn must exist in the local staging/holder search space, pawn must not be destroyed, saved `JoyKindDefName` must resolve, and the pawn must not already have sleep, dining, or joy live records.
- Restore moves staged joy pawns back to `habitatHeldThings`, verifies the local staging holder is empty, rebuilds `ShuttleHabitatJoyOccupantRecord` from `JoyKindDefName`, `JoyStartTick`, `JoyTicks`, `JoyGainRate`, `MaxJoyTicks`, and `IsJoying`, marks entries `Restored`, then removes only `HabitatJoy` entries.
- DevMode gizmo added: `[DEV] Restore Habitat joy from local staging`.
- Failure keeps the manifest active and leaves staging diagnostic state available; it does not clear `HabitatJoy` entries, safe-eject pawns, or use the real launch/incoming restore path.
- Joy occupants still block formal launch, active manifests still block launch, and sleep/dining M6.2A transfer remains unchanged.

M6.2B.4 implementation note, 2026-05-02:

- Added a DevMode-only one-shot real launch handoff spike for joy-only Habitat occupants.
- New DevMode gizmo: `[DEV] Enable next Habitat joy launch transfer spike`. The flag affects only the next launch attempt and is cleared on validation failure, preparation failure, commit/export failure, skyfaller failure, or launch success.
- Validator/readiness gate remains fail-closed by default: joy occupants still block ordinary launch unless DevMode is active, the one-shot flag is enabled, the Habitat holder is joy-only, all joy records are valid, no active manifest exists, and the selected arrival action uses the already-supported modular incoming restore seam.
- Export runs after cargo commit and before leaving skyfaller spawn, uses the real launch handoff `ActiveTransporterInfo.innerContainer`, snapshots `HabitatJoy` manifest entries, moves joy pawns out of `habitatHeldThings`, and removes live joy records only after moves succeed.
- Incoming restore runs before incoming `base.Impact()`, preflights every `HabitatJoy` entry, moves joy pawns back to `habitatHeldThings`, rebuilds `ShuttleHabitatJoyOccupantRecord`, marks entries `Restored`, and removes only `HabitatJoy` entries after success.
- The first spike is joy-only. Mixed sleep/dining + joy still fails closed and remains future M6.2B formal/mixed-transfer work.
- No MedicalBay patient transfer, new arrival action support, caravan/settlement/space/null/unknown arrival support, or ordinary joy launch path was added.

M6.2B.4.1 playtest checkpoint, 2026-05-02:

- Joy-only DevMode real launch handoff passed manual testing.
- Ordinary map landing passed.
- Save/load during flight passed.
- Incoming restore before `base.Impact()` passed.
- Joy pawn restored to the Habitat holder after world travel.
- Joy record restored the expected fields: `JoyKindDefName` / joy kind, `JoyStartTick`, `JoyTicks`, `JoyGainRate`, `MaxJoyTicks`, and `IsJoying`.
- `HabitatJoy` manifest entries were cleared after successful restore.
- Joy pawn did not spawn as ordinary cargo.
- Without the DevMode one-shot flag, a joy occupant still blocks ordinary launch.
- Joy + sleep/dining mixed state remains fail-closed in this first spike.
- MedicalBay patient blocker remains active.
- M6.2A sleep/dining formal transfer still works.

Current M6.2B.4.1 boundaries:

- M6.2B.4 remains a DevMode-only one-shot spike.
- Ordinary joy launch transfer is not formally enabled.
- Joy + sleep/dining mixed transfer is not supported.
- MedicalBay patient transfer is not supported.
- Caravan, settlement, space, null-arrival, contents-lost, and unknown/modded arrival actions remain unsupported.
- Active holder-transfer manifest still blocks launch.

Risk notes:

- Joy restore depends on the same shuttle-owned holder restore chain as Living Habitat transfer.
- Formal joy launch needs validator/readiness wording review before ordinary release.
- Mixed sleep/dining + joy needs its own dedicated transaction phase; do not fold it into M6.2B.5 opportunistically.
- Some failure fallback names/logs still mix living/joy terminology and should be cleaned in a later polish step.

M6.2B.5 implementation note, 2026-05-02:

- Formalized joy-only Habitat launch transfer as an ordinary launch path.
- Habitat empty launches remain normal.
- Habitat sleep/dining-only occupants continue to use the M6.2A formal Living Habitat transfer.
- Habitat joy-only occupants now launch without the DevMode one-shot flag and use the same real launch handoff and incoming restore path proven in M6.2B.4.
- Habitat joy + sleep/dining mixed state still fails closed and is not supported by M6.2B.5.
- Formal joy gate requires valid joy records, held joy pawns, valid joy kind, no unknown held pawn, no unsupported holder content, no active manifest, and a supported arrival action.
- Export runs after cargo commit and before leaving skyfaller spawn; rollback restores joy pawns and joy records if export or skyfaller creation fails.
- Incoming restore remains before incoming `base.Impact()` and rebuilds joy records from manifest fields.
- DevMode local staging tools and the one-shot launch spike gizmo remain available as diagnostics, but the formal joy-only path no longer depends on the one-shot flag.
- MedicalBay patients, active manifests, caravan/settlement/space/null/unknown arrivals, and new arrival actions remain blocked.

M6.2B.5.1 Site / ClaimableSite VisitSite compatibility note, 2026-05-02:

- Joy-only Habitat / Recreation Room transfer now uses the same safe Site / ClaimableSite `VisitSite` fallback as M6.2A sleep/dining.
- The fallback still delegates menu construction to vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` with a transfer-aware holder list containing ordinary transporter holders plus `CompShuttleHabitatOccupancy`.
- The eligibility check is now shared across supported Habitat holder transfers: sleep/dining remains accepted by the M6.2A gate, joy-only is accepted by the M6.2B.5 gate, and mixed sleep/dining + joy remains fail-closed.
- DevMode diagnostics now report `transferMode=sleep-dining` or `transferMode=joy-only` when world target options are selected or rejected.
- This does not add a new arrival class. Caravan, settlement, space, null/contents-lost, unknown/modded arrival, mixed sleep/dining + joy, and MedicalBay patient transfer remain unsupported.

M6.2C.0 mixed-transfer audit note, 2026-05-02:

- Mixed sleep/dining + joy is now documented as a separate transaction milestone in `plans/HABITAT_MIXED_LAUNCH_TRANSFER_AUDIT.md`.
- The audit concludes that formal mixed support must not call the living restore path and the joy restore path as two separate commits. It needs one read-only mixed restore plan, one move phase, one record commit phase, and one manifest cleanup phase.
- M6.2B remains responsible for joy-only behavior until the mixed transaction is implemented and verified.

### M6.2B.2: DevMode Local Staging Joy Export/Rollback Spike

- Export joy records to local staging only.
- Roll back joy records from local staging.
- Prove rollback and record reconstruction.
- Do not connect formal launch handoff.
- Keep formal launch blocker active.

### M6.2B.3: DevMode Local Staging Joy Restore Spike

- Restore joy records from local staging only.
- Prove restore and record reconstruction as a distinct operation from rollback.
- Do not connect formal launch handoff.
- Do not connect incoming impact restore.
- Keep formal launch blocker active.

### M6.2B.4: Real Launch Handoff Joy Spike

- Use real launch handoff after cargo commit and before leaving skyfaller spawn.
- Restore before incoming `base.Impact()`.
- Keep this DevMode-gated and one-shot until mixed restore is proven.
- First implementation is joy-only; sleep/dining + joy mixed transfer remains blocked.
- Do not relax formal blocker yet.

### M6.2B.5: Formal Joy-only Gate

- Formalize joy-only Habitat launch transfer first.
- Reuse the validated M6.2B.4 real launch handoff and incoming restore path.
- Keep mixed sleep/dining + joy unsupported.
- Keep Medical Bay and unsupported arrival blockers active.
- Keep active manifest blocker active.
- Keep DevMode one-shot tools as diagnostics.

### M6.2B.5.1: Joy-only Site / ClaimableSite VisitSite Polish

- Reuse the M6.2A.6.1 vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)` fallback.
- Allow joy-only Habitat holder transfer to participate in the transfer-aware holder list.
- Preserve sleep/dining behavior and keep mixed sleep/dining + joy blocked.
- Keep Medical Bay and unsupported arrival blockers active.
- Do not add hand-written edge/center actions or new arrival classes.

### Future Mixed Joy Stage

- Extend formal transfer gate to classify sleep/dining/joy together.
- Restore mixed sleep/dining/joy in one preflighted transaction.
- Allow mixed joy occupants only for supported arrival actions.
- Keep Medical Bay and unsupported arrival blockers active.

### M6.2B.6: Cleanup / Regression Checkpoint

- Clean Dev/spike naming only after formal path is stable.
- Add playtest checklist coverage.
- Record known unsupported categories.

## Decision

M6.2B.1 through M6.2B.5.1 are complete through DevMode local staging export, rollback, restore, a joy-only real launch handoff spike, a manual playtest checkpoint, formal joy-only launch gate, and joy-only Site / ClaimableSite `VisitSite` compatibility. The remaining major Habitat holder launch transfer gap is mixed sleep/dining + joy, which needs a separate transaction phase and should not be treated as already solved by M6.2B.5.1.
