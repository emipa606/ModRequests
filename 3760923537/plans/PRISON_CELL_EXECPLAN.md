# Prison Cell ExecPlan

## Goal

Build the Prison Cell feature in staged layers, starting with static module/profile recognition and then adding the minimal runtime holder foundation.

## Scope

- Add the `prison-cell` module type.
- Add a lightweight `ShuttlePrisonCellModuleDef`.
- Add `PrisonCellProfile` and profile contribution/finalization wiring.
- Add one basic module Def, research gate, slot exposure, and translations.
- Add the P2 prisoner-cell occupancy holder, prisoner records, save/load reconciliation, and safe ejection primitives.
- Add P3 validator, guest-status service, operation service, carry/admit job, and command-handler seams for escorting prisoners into/out of the holder.
- Add the P4 read model and minimal Shuttle Control V2 Prison Cell page for viewing capacity, held prisoners, candidates/carriers, and dispatching P3 carry/eject commands.
- Add P5.1 manual feeding for held prisoners through the command/job/service boundary, using only loaded shuttle cargo food.
- Add P5.2 manual tending for held prisoners through the command/job/service boundary, using loaded shuttle cargo medicine when available and no-medicine tending as fallback.

## Out Of Scope

- P5.2 still excludes launch transfer, held prisoner ticking, surgery, recruit/resistance/convert/execute, vanilla warden behavior, prison room, prison bed, and prison break integration.

## Progress

- [x] P1 Def/Profile/Slot wiring implemented.
- [x] P2 occupancy holder and prisoner record foundation implemented.
- [x] P3 admission validator, guest-status service, carry job, eject command seam, and command handler implemented.
- [x] P3 hardening moved downed-hostile guest-status conversion out of command assignment and into the carry job immediately before pickup.
- [x] P4 Prison Cell read model, V2 page entry, minimal page panels, carry command button, and eject command button implemented.
- [x] P4 acceptance pass confirmed translations, page def/registry wiring, and no-installed read model empty states.
- [x] P4.1 adjusted the Prison Cell page body so held prisoners use the wider center panel and candidates use the narrower side panel.
- [x] P5.1 added command-backed manual feeding for held prisoners.
- [x] P5.1 hardening confirmed the feed JobDef/JobDriver seam and documented the held-prisoner `job.count` transport.
- [x] P5.2 added command-backed manual tending for held prisoners.
- [x] P5.2 uses the same held-prisoner `job.count` transport pattern as feeding and keeps tending mutation behind `ShuttlePrisonerTreatmentService`.
- [x] Build verified.
- [x] Content test verified.
- [x] P5.2 boundary review confirmed JobDef, job/service validator split, loaded-cargo medicine rollback, and no-medicine fallback.
- [x] P5.2 hardening confirmed Prison Cell feed/tend JobDefs, translations, and medicine consumption behavior.
- [x] P5.2 final hardening made Prison Cell loaded-cargo medicine allowance explicit in service and UI tooltip validation.
- [x] P5.2.1 polished the Prison Cell right-side action panel into operation modes with selected target and a single worker list.
- [x] P5.2.2 stretched the Prison Cell right-side action panel to the bottom of the page body while leaving the left/middle columns and shared message panel unchanged.
- [x] P6A added a shuttle-level minimal held-prisoner hunger runtime tick.
- [x] P6A hardening changed the hunger runtime cadence from tick modulo to transient elapsed-tick accounting.
- [x] P6B added an auto-feeding scheduler that assigns existing Prison Cell feed jobs when held prisoners fall below the hunger threshold.
- [x] P6B hardening decoupled needs and auto-feed cadence, clarified scheduler success semantics, and failed closed when a held prisoner record is missing.
- [x] P6B runtime hardening moved PrisonCell runtime cadence state from a static shared runtime to a per-controller instance and reset needs timing while no prisoners or transfer/recovery is active.
- [x] P7 implements Prison Cell launch transfer through the existing holder manifest/participant transaction.
- [x] P7 hardening confirmed prevalidation/operation guards/manifest classification and added a dedicated PrisonCell launch-transfer-unavailable fallback key.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after P5.2.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures after P5.2.
- P5.2 review reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P5.2 review reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P5.2 hardening reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P5.2 hardening reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P5.2 final hardening reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P5.2 final hardening reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P5.2.1 reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P5.2.1 reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P5.2.2 reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P5.2.2 reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P6A reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P6A reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P6A interval hardening reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P6A interval hardening reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P6B reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P6B reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P6B hardening reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P6B hardening reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P6B runtime hardening reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P6B runtime hardening reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P7 reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P7 reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.
- P7 hardening reran `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`; passed with 0 warnings and 0 errors.
- P7 hardening reran `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`; passed with 0 failures.

## Decision Log

- Prison Cell is modeled as a static module capability first. Pawn containment starts in P2 as a minimal holder foundation only.
- The first prison-cell slot is exposed on the Living Segment only.
- `prisonerSlots` must be positive at the Def layer. A zero-capacity Prison Cell is treated as invalid content instead of an installed-but-useless module.
- P2 stores live contained pawns in `prisonCellHeldThings` and keeps metadata in `ShuttlePrisonerRecord`; it deliberately does not mutate `pawn.guest`, start jobs, feed, tend, or run vanilla prison logic.
- Prison Cell capacity is read from the rebuildable `PrisonCellProfile`; the holder fails closed when no profile/capacity is available.
- P2 exposes only spawned-pawn admission as `TryAdmitSpawnedPrisonerForInternalUse`; P3 carried-pawn admission needs a separate carryTracker/inner-container transfer path.
- Prison Cell destroy recovery first drops prisoners to `previousMap`; if no map exists, it tries `CompShuttleHolderLaunchTransferState.EmergencyRecoveryThings` and leaves records/holder intact with an error when recovery cannot be confirmed.
- P3 centralizes prisoner status mutation in `ShuttlePrisonerGuestStatusService`; holder comps and job drivers do not call `pawn.guest` mutation APIs.
- Downed hostile pawns are converted to vanilla prisoner status before the carry job starts, avoiding a required `CapturedBy` call after the pawn has entered a carry holder.
- Carried admission uses `TryAdmitCarriedPrisonerForInternalUse`, which transfers from `carryTracker` to `prisonCellHeldThings`; the spawned-only admission seam remains separate.
- Command assignment no longer calls `CapturedBy`; it only validates job availability and checks `TryTakeOrderedJob`. `JobDriver_CarryPrisonerToShuttleCell` prepares guest status while the pawn is still spawned, directly before `StartCarryThing`.
- Existing prisoners whose `HostFaction` is another faction are rejected. Existing prisoners with a missing `HostFaction` are repaired to the resolved player host only during the spawned prepare/admit path; carried final admission requires an already prepared player prisoner.
- P4 keeps Prison Cell UI inside the existing Shuttle Control V2 page content area. It adds a page entry but does not move or resize the shared header, visualization, Summary, or message-panel framework.
- The P4 read model uses `PrisonCellAdmissionValidator` only for read-only candidate/carrier eligibility. It does not mutate holders, jobs, or guest status.
- P4 UI buttons dispatch `CarryPrisonerToShuttleCellCommand` and `EjectShuttlePrisonerCommand` through the existing command executor; the page never edits holder contents directly.
- When no Prison Cell is installed, the P4 read model returns empty prisoner/candidate/carrier lists and a not-installed reason instead of showing map-side carrier choices.
- The Prison Cell module remains optional: the Living Segment exposes a non-required, non-locked `prison-cell` module slot, and no readiness or launch rule requires installing it.
- P5.1 feeding does not call vanilla warden feeding and does not spawn or job the held prisoner. A colonist feeder walks to the shuttle interaction cell, then `ShuttlePrisonerFeedingService` consumes loaded transporter cargo food and increases the held prisoner's `Need_Food`.
- Prison Cell feeding uses a dedicated cargo-food adapter that scans only loaded shuttle transporter contents. It does not pull from map stockpiles or pending load queues.
- `JobDriver_FeedShuttlePrisoner` stores the held prisoner thingID in `job.count`, because the prisoner is inside `prisonCellHeldThings` and cannot be used as a spawned job target.
- P5.2 tending reuses the Medical Bay loaded-cargo medicine withdrawal path instead of scanning map stockpiles or doctor inventory.
- P5.2 supports no-medicine tending when no loaded cargo medicine is available. Loaded cargo medicine is preferred when available and is passed to `TendUtility.DoTend`; the withdrawal handle commits or rolls back based on the post-tend result.
- `JobDriver_TendShuttlePrisoner` stores the held prisoner thingID in `job.count`, because the prisoner is inside `prisonCellHeldThings` and cannot be used as a spawned job target.
- P5.2 review keeps tending limited to basic tend only: no surgery, no operation bills, no vanilla doctor workgiver, no patient spawning, and no map-stockpile medicine withdrawal.
- Prison Cell tending uses a dedicated allowance fallback for held prisoners with missing `playerSettings`: loaded cargo medicine is allowed when no med-care policy exists; when `playerSettings` exists, vanilla med-care permission is still honored.
- Prison Cell loaded-cargo medicine tending now consumes the withdrawn medicine if `TendUtility.DoTend` succeeds but leaves that medicine alive, preventing a free medicine tend while still avoiding pre-tend double consumption.
- The Prison Cell treatment service and tooltip validator both pass `allowMedicineWhenPatientSettingsMissing: true` to loaded-cargo medicine availability, keeping UI and service behavior aligned.
- Prison Cell feed/tend JobDefs were confirmed in `Defs/Jobs/JobDefs_PrisonCell.xml` with the expected PrisonCell JobDriver classes.
- P5.2.1 keeps the existing Prison Cell read model and command router boundaries. The right action panel now switches between Carry, Feed, Tend, and Eject modes and only renders the worker list required by the selected operation.
- Held prisoner selection is UI view state only; it does not mutate holders, records, guest state, health, needs, cargo, or jobs.
- P5.2.2 keeps the shared message panel attached to the left/middle content area only. The right action panel now uses full body height and its existing internal bottom-anchored button/hint layout gives extra height to the worker list.
- P6A uses a shuttle-level `ShuttlePrisonerRuntimeSystem` called once from `ShuttleController.Tick()`, not a per-module runtime system, so multiple Prison Cell modules cannot tick the same holder more than once.
- P6A advances only `pawn.needs.food.CurLevel` for valid held humanlike prisoners using vanilla `Need_Food.FoodFallPerTick * elapsedTicks`. It does not call `ThingOwner.DoTick()`, tick jobs, tick guest state, run warden behavior, or apply starvation hediffs.
- `ShuttlePrisonerRuntimeSystem.lastNeedsTick` is transient and unsaved. Tick rollback/non-advancing tick values reset the cadence and skip food mutation for that call.
- P6B defaults auto feeding on without UI. It scans from the shuttle-level prisoner runtime, checks existing feed jobs by JobDef and held prisoner thingID in `job.count`, and assigns feeding through `ShuttlePrisonerFeedingService.TryAssignFeedPrisonerJob`.
- P6B stores scheduler cooldown metadata on `ShuttlePrisonerRecord`: last attempt, success, failure, and failure reason. These fields are scheduler metadata only, not food truth.
- P6B does not directly consume food, mutate prisoner food, call `WardenFeedUtility`, use vanilla warden jobs, or pull map stockpiles.
- P6B hardening keeps the profile/host/occupancy gate shared, but `MaybeTickNeeds` and `ShuttlePrisonerAutoFeedingService.Tick` now run as independent cadence layers. Auto-feed receives each valid runtime tick and applies its own `lastAutoFeedCheckTick`.
- P6B auto-feed `success` metadata means the scheduler successfully assigned a feed job. It does not mean the prisoner has eaten; actual feeding remains recorded by the existing feed service after the job completes.
- If auto-feed cannot find a `ShuttlePrisonerRecord` for a held pawn, it returns without assigning a job or creating new record state.
- PrisonCell runtime cadence state is per `ShuttleController`, not static shared state, so multiple shuttles do not share `lastNeedsTick` or auto-feed check timing.
- P6B needs ticking resets its transient baseline when there is no PrisonCell occupancy, no held prisoners, or holder launch transfer/recovery is active, preventing later prisoners from being charged elapsed hunger from skipped periods.
- P7 will use existing holder launch transfer architecture rather than ejecting prisoners or rewriting launch transaction flow. Prison Cell export will run as its own participant after existing Habitat/MedicalBay/MechCharger participants so existing participant concurrency checks do not need new combinatorial branches.
- P7 adds `PrisonCellPrisoner` manifest entries sourced from `prisonCellHeldThings`. Entries preserve admission metadata, guest host/original faction references, interaction mode, feed/tend metadata, and auto-feed scheduler metadata.
- P7 restores prisoners before incoming impact from shuttle cargo staging or the incoming skyfaller container back into `CompShuttlePrisonCellOccupancy.prisonCellHeldThings`; it does not drop prisoners to the map on normal landing and does not mutate guest status.
- P7 uses emergency recovery quarantine only for failed rollback/restore recovery. Fatal unresolved PrisonCell manifest pawns hold incoming impact instead of allowing vanilla impact to treat them as ordinary cargo.
- Carry, eject, feed, tend, auto-feed, and the minimal PrisonCell hunger runtime fail closed while holder transfer manifest/recovery is active. P6A hunger ticking also naturally skips exported prisoners because they are no longer in `prisonCellHeldThings`.
- P7 uses launch validation plus holder-transfer transaction preflight for occupied Prison Cells. Static assembly readiness issues are not used for this dynamic holder-content state; the transaction/validator failure path is the readiness surface for launch.

## Outcome

- The shuttle system now recognizes `prison-cell` modules and derives `PrisonCellProfile` from installed modules.
- The shuttle host now has a Prison Cell occupancy comp that can admit/eject pawns through internal atomics, reconcile saved records with the holder, and attempt safe ejection on destruction.
- Prison Cell operations now have a minimal command/service/job layer for assigning a colonist to carry an existing prisoner or downed hostile humanlike pawn into the shuttle prison holder, plus a command seam for ejecting held prisoners.
- P3 command/job hardening now avoids prisoner guest-status half-commit before job assignment and blocks non-player-host prisoners from entering shuttle Prison Cells.
- The V2 control panel now has a Prison Cell page that displays installed status, capacity/free slots, held prisoner cards, map-side prisoner candidates, carrier selection, and command-backed carry/eject actions.
- Held prisoner cards now expose a Feed action. Feeders are selected in the existing Prison Cell page action panel, and feeding is routed through `FeedShuttlePrisonerCommand`, `JobDriver_FeedShuttlePrisoner`, and `ShuttlePrisonerFeedingService`.
- Held prisoner cards now expose a Tend action. Doctors are selected in the existing Prison Cell page action panel, and tending is routed through `TendShuttlePrisonerCommand`, `JobDriver_TendShuttlePrisoner`, and `ShuttlePrisonerTreatmentService`.
- P5.2 review found no required code changes beyond documentation of the verification pass.
- P5.2 final hardening aligned the explicit loaded-cargo medicine fallback flag for Prison Cell held prisoners and reconfirmed Feed/Tend content wiring.
- P5.2.1 reduced right-panel clutter without adding gameplay: held prisoner cards are selectable information cards, and Carry/Feed/Tend/Eject still route through the existing action router and commands.
- P5.2.2 removed the unused lower-right blank space by stretching only the Prison Cell action panel; no gameplay or command behavior changed.
- P6A gives P6B auto feeding a real hunger signal without implementing P7 starvation/health runtime.
- P6B provides automatic feed-job assignment only. Actual food consumption and prisoner food restoration remain in the existing feed job/service path.
- P6B hardening keeps needs ticking and auto-feed scheduling independent while preserving the same command/job/service boundary.
- P6B runtime hardening keeps auto-feed behavior unchanged while preventing cross-shuttle cadence sharing and no-prisoner/transfer-period hunger catch-up.
- P7 lets occupied Prison Cells launch through the holder transfer transaction and restore prisoners to the Prison Cell holder on arrival, without adding release, recruit, convert, prison break, surgery, or full pawn ticking behavior.
