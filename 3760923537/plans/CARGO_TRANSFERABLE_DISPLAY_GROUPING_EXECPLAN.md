# Cargo Transferable-Style Display Grouping

## Purpose / Big Picture

The shuttle cargo page currently renders one card per physical `Thing` stack. Automated production deliberately preserves physical stack identity for cargo receipts, rollback, and refrigerated routing, so recipes completed in small batches can produce many visually duplicated rows. This task will adopt the useful part of RimWorld's `Transferable` model: compatible physical stacks remain separate in their holders but are represented by one UI row that retains every member identity. Eject and normal/refrigerated transfer actions must operate on the represented member set without UI code mutating holders directly.

## Scope

- Group physical cargo stacks within the same ordinary cargo bay or the same refrigerated module when vanilla `TransferableUtility.TransferAsOne(..., TransferAsOneMode.PodsOrCaravanPacking)` says they belong together.
- Preserve one lightweight member identity record per physical stack in the page read model and action target.
- Sum displayed count and mass for grouped rows while retaining a representative `Thing` for label, icon, sorting, and compatibility checks.
- Support eject-all and eject-by-count across grouped ordinary and refrigerated rows through command/backend paths.
- Support normal-to-refrigerated and refrigerated-to-normal quantity transfers across grouped rows through a command-owned grouped operation.
- Keep grouping and member-list construction page-driven; add no Tick polling or background scans.
- Add focused source-contract/content checks when practical.

## Non-Goals

- Do not physically merge `ThingOwner` stacks or change existing `TryAdd(..., false)` transaction identity semantics.
- Do not merge stacks across cargo bays, transporters assigned to different displayed bays, or refrigerated modules.
- Do not group items merely by `defName`; vanilla stack/transfer compatibility remains authoritative.
- Do not change cargo capacity, mass accounting, filters, automatic refrigerated routing, launch manifests, save data, Scribe labels, or recovery holders.
- Do not let the UI mutate transporter or refrigerated holder contents directly.
- Do not introduce a monolithic cargo/UI class or any recurring background work.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/REFRIGERATED_LOAD_GHOST_CARGO_HOTFIX_EXECPLAN.md`
- RimWorld source reference: `RimWorld/Dialog_LoadTransporters.cs`, `RimWorld/TransferableUtility.cs`, and `Verse/ThingOwner.cs`

## Architecture Constraints

- Cargo truth remains in the ordinary cargo backend and refrigerated cargo service.
- UI reads grouped rows through read models and requests mutations through commands only.
- Group member records are non-persisted page/action data; they are never runtime truth.
- Commands carry snapshot identities; backends re-resolve live holder contents by location plus `ThingIDNumber` and reject stale or incompatible targets.
- Multi-member operations resolve and validate all requested members before the first mutation where the existing backend supports that pattern.
- Existing rollback/recovery and `TryAdd(..., false)` behavior is preserved.

## Touched Files

- `plans/CARGO_TRANSFERABLE_DISPLAY_GROUPING_EXECPLAN.md`: living implementation and verification record.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoReadModel.cs`: grouped row member data.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackModelBuilder.cs`: create physical member-backed row models.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: vanilla-compatible grouping within each bay.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoActionTargetFactory.cs`: copy grouped member identities into action targets.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoSelection.cs`: stable selection identity for grouped rows.
- `Source/UI/Common/Actions/Cargo/ShuttleCargoStackActionTarget.cs`: action-layer member identities.
- `Source/UI/Common/Actions/Cargo/ShuttleCargoStackMemberActionUtility.cs`: validate aggregate members and slice a requested display quantity across physical stacks.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoStackUnloadUIActions.cs`: build grouped unload commands.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoBayUnloadUIActions.cs`: flatten grouped rows for whole-bay unload.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoBayUnloadPolicy.cs`: retain physical-stack counts and validate aggregate identities.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoStackTransferUIActions.cs`: dispatch grouped transfer commands.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoTransferIdentityPolicy.cs`: validate grouped identities.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoTransferPolicy.cs`: require every represented source identity before confirming a transfer.
- `Source/Commands/ShuttleCargoCommands.cs`: reuse existing multi-target unload command data.
- `Source/Commands/ShuttleRefrigeratedCargoCommands.cs`: grouped normal/cold transfer command data.
- `Source/Commands/ShuttleRefrigeratedCargoCommandHandler.cs`: command-owned grouped transfer orchestration.
- `Source/Cargo/VanillaTransporterAdapter.cs`: honor per-member counts in pre-resolved multi-target unload.
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: honor per-member counts in pre-resolved refrigerated unload.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: grouped-transfer partial-completion feedback.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: grouped-transfer partial-completion feedback.
- `Source/CMC_Shuttle_Extension.csproj`: compile includes for the two focused helper files.

The list will be updated if implementation proves that fewer or additional files are needed.

## Migration / Save-Load Risk

No persisted schema is changed. There are no new Scribe labels, Def names, saved holder records, runtime buckets, world-object payload fields, or migration steps. Group rows and member identities exist only in non-persisted UI/read-model/command objects. Existing saves retain their separate physical stacks and should display them grouped after opening the cargo page.

## Implementation Plan / Milestones

### Milestone 1: Vanilla-compatible grouped read model

- Add small physical-member records to the cargo card model.
- Group only within one displayed bay using `TransferableUtility.TransferAsOne` with `PodsOrCaravanPacking` semantics.
- Keep representative display/sort fields and aggregate count/mass.
- Preserve one row for incompatible fine meals, different food kinds, rot states, qualities, or other `CanStackWith` differences.
- Verification: build, diff review, and page-model source inspection.

### Milestone 2: Group-aware eject commands

- Convert an aggregate row and requested quantity into deterministic per-member requests.
- Reuse the existing ordinary/refrigerated multi-target unload boundaries.
- Update those boundaries to validate and honor requested per-member counts rather than silently ejecting whole physical stacks.
- Prohibited: UI loops that directly call holder methods; physical holder merging.
- Verification: build plus manual whole-row and partial-quantity eject matrix.

### Milestone 3: Group-aware normal/refrigerated transfers

- Carry deterministic member slices in the transfer command target.
- Execute grouped movement inside one command handler operation using the existing cold transfer service per member.
- Report partial completion explicitly if a later member becomes stale or fails; do not silently claim full success.
- Keep all existing per-member preflight, capacity, rollback, and recovery behavior.
- Verification: build plus manual bidirectional normal/cold transfer matrix.

### Milestone 4: Verification and handoff

- Review all changed paths against cargo/UI boundaries.
- Run repository validation commands.
- Update Progress, Surprises & Discoveries, Decision Log, and Outcome / Handoff.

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

- Ordinary cargo: several compatible `x1` fine-meal stacks display as one row with correct total count and mass.
- Compatibility: fine meals or other items rejected by vanilla `TransferAsOne/CanStackWith` remain separate rows.
- Scope: identical items in different ordinary bays or different refrigerated modules remain separate rows.
- Eject all, ordinary: one grouped row ejects every represented physical stack without loss or duplication.
- Eject quantity, ordinary: quantities smaller than, equal to, and spanning multiple members eject exactly the requested count.
- Eject all/quantity, refrigerated: same coverage through the cold holder path.
- Transfer normal to refrigerated: partial and full grouped quantities move exactly once and respect destination capacity/filter/cooling rules.
- Transfer refrigerated to normal: partial and full grouped quantities move exactly once and respect normal cargo capacity.
- Stale page: mutate cargo after opening the page, then attempt a grouped action; the command either resolves the intended `ThingID`s or rejects safely and refreshes, never substitutes unrelated items by label.
- Save/load: separate physical stacks survive save/load and regroup only when the page read model is rebuilt.
- Launch/arrival: normal and refrigerated cargo counts remain unchanged through launch and arrival; grouping has no persisted or payload representation.
- Failure/recovery: force a destination rejection where practical and confirm existing per-member rollback/recovery prevents loss or duplication; any partial grouped result is reported accurately.

## Progress

- [x] 2026-08-25: Diagnosed physical no-merge and per-Thing UI row behavior against vanilla source.
- [x] 2026-08-25: Created dedicated cargo/UI boundary ExecPlan before implementation.
- [x] 2026-08-25: Milestone 1 completed; compatible physical stacks now form one page row while retaining member identities.
- [x] 2026-08-25: Milestone 2 completed; row and bay eject paths flatten requested quantities into pre-resolved member targets.
- [x] 2026-08-25: Milestone 3 completed; normal/refrigerated transfers use a single grouped command when a quantity spans members.
- [x] 2026-08-25: Milestone 4 automated verification completed; in-game manual matrix remains for user testing.

## Surprises & Discoveries

- Existing ordinary and refrigerated bay-unload paths already pre-resolve a list of `ThingID` targets before mutation, but currently ignore each target's requested count and eject the full physical stack.
- Existing single-row normal/cold transfer commands carry only one physical identity, so grouped transfer requires a command-level member list rather than a display-only count sum.
- Sequential grouped normal/cold movement can become partially complete if live cargo changes after the page snapshot. Returning an explicit partial-success result is necessary so the page refreshes instead of retaining stale member identities.

## Decision Log

- 2026-08-25: Preserve physical stacks and transaction identities; group only in the non-persisted page/action model.
- 2026-08-25: Use vanilla `TransferAsOne(..., PodsOrCaravanPacking)` semantics rather than a custom `defName` key.
- 2026-08-25: Store member snapshot identities at page-build time and re-resolve by `ThingID` in the backend; never search by label at click time.
- 2026-08-25: Keep grouping page-driven with no Tick or background cache.
- 2026-08-25: Reuse the existing single-stack transfer command when a selection touches one physical member; allocate grouped command entries only on a click that spans multiple members.
- 2026-08-25: Prevalidate every grouped command entry structurally before mutation. If a later live preflight fails after earlier members moved, report partial completion as success-with-warning so the UI refreshes and never presents stale identities as current.

## Outcome / Handoff

- Current state: implementation complete. Grouping is scoped to one displayed bay/module, follows vanilla `TransferAsOne(..., PodsOrCaravanPacking)`, and does not merge holder stacks or add background work.
- Verification: Release build passed with 0 warnings and 0 errors; `git diff --check` reported no whitespace errors; `tools/Test-ShuttleModContent.ps1` passed with 0 failures and 177 XML files parsed.
- Manual verification: the in-game matrix above was not executable in this environment and remains the release test focus, especially fine-meal `x1` rows, partial grouped eject, bidirectional cold transfer, stale-page rejection, and save/launch round trips.
- Remaining risk: command-time live changes can produce an explicitly reported partial normal/cold transfer; each completed member still uses the existing rollback/recovery transaction.
