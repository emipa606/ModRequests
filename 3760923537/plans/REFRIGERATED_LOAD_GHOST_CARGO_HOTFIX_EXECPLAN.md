# Refrigerated Load Ghost Cargo Hotfix

## Purpose / Big Picture

Prevent food selected for refrigerated loading from becoming cargo that still counts toward mass and can be consumed, but is visible in neither a refrigerated bay nor an ordinary cargo bay. Newly delivered refrigerated cargo must be routed by the exact delivered quantity even when vanilla merges that delivery into an existing ordinary stack. Any ordinary cargo that matches no active cargo region must remain visible and recoverable through the cargo UI.

## Scope

- Separate load-delivery quantity routing from the refrigerated module's player-facing partial-stack transfer policy.
- Preserve the existing atomic take/add/rollback transaction owned by `ShuttleCargoColdTransferService`.
- Add a V3 cargo recovery bay for loaded non-pawn items whose display assignment is `CargoRegionIndex < 0`.
- Allow recovery-bay contents to be inspected, unloaded, or manually transferred through existing command/action boundaries.
- Reconcile eligible ordinary cargo once when refrigerated routing is enabled or its filter changes, and once after a planned load-delivery route fails.
- Keep that recovery event-driven; do not restore periodic ordinary-cargo scans.
- Validate build, content, diff hygiene, and the focused manual cargo matrix.

## Non-Goals

- No save migration or load-time whole-save rewrite. Existing stranded cargo may be relocated only by an explicit refrigerated-config event or a failed load-delivery recovery event.
- No Scribe label, persisted field, holder-record, or runtime-state schema changes.
- No rewrite of vanilla `CompTransporter`, `ThingOwner`, hauling, or launch transfer ownership.
- No change to manual refrigerated partial-stack policy.
- No change to refrigerated capacity, temperature, filters, launch staging, rollback, arrival, or food-consumption policy.
- No broad cargo UI redesign and no superclass abstraction.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/Cargo/CargoClassification.md`
- `plans/REFRIGERATED_CARGO_EXECPLAN.md`

## Architecture Constraints

- Cargo truth remains in ordinary transporter holders or refrigerated registry records behind the cargo backend/controller boundary.
- UI reads snapshots/read models and uses existing cargo commands/actions for writes.
- The load-delivery path may move only the count confirmed by vanilla's `INotifyHauledTo` callback.
- Load routing must retain the existing rollback to the source ordinary holder when the cold holder rejects the item.
- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` responsibilities remain unchanged.
- An unmatched cargo region is a display/configuration state, not permission to hide real holder contents.

## Touched Files

- `Source/Cargo/Refrigerated/ShuttleColdTransferPreflightService.cs`: add a load-routing-specific move validator that accepts the delivered delta while preserving manual partial-stack rules.
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: use the load-routing-specific validator only for `TryRouteLoadedCargoToCold`, and keep one-shot/legacy automatic movement inactive when cooling policy requires active cooling.
- `Source/Cargo/Refrigerated/ShuttleColdTransferQueryService.cs`: require a fallback-resolved merged stack to contain at least the delivered quantity.
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoEventReconciler.cs`: focused one-shot policy that delegates eligible ordinary-cargo movement to the existing cold-transfer service.
- `Source/Core/ShuttleControllerCargoFacade.cs`: request one one-shot reconciliation after a planned delivery route fails, before retiring that delivery intent.
- `Source/Commands/ShuttleRefrigeratedCargoCommandHandler.cs`: request one-shot reconciliation after enabling or changing an enabled refrigerated routing rule.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoBayUIActions.cs`: apply a changed filter before turning routing on, and turn routing off before applying a changed filter.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly compile the focused event reconciler.
- `tools/Test-ShuttleModContent.ps1`: protect event-only reconciliation, config ordering, and the disabled background scan with source contracts.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: project unmatched loaded items into a recovery bay.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoReadModelBuilder.cs`: include the recovery bay when blocked loaded stacks exist.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackListPanel.cs`: suppress the invalid configuration action for the recovery bay while retaining details/unload/transfer actions.
- `plans/REFRIGERATED_LOAD_GHOST_CARGO_HOTFIX_EXECPLAN.md`: living plan, verification, decisions, and outcome.

## Migration / Save-Load Risk

No save schema changes are planned. Existing saves are not scanned or rewritten. Because the recovery bay is a read-model projection, already-stranded ordinary cargo may become visible when its snapshot is rebuilt, but this is incidental recovery rather than migration. Holder serialization and launch manifests remain unchanged.

## Implementation Plan / Milestones

### Milestone 1: Correct load-delivery quantity semantics

- Add a focused validator for cold load routing that validates thing/category/corpse/count without applying the manual `allowPartialStackTransfer` restriction.
- Keep manual normal-to-cold transfers on the existing strict validator.
- Keep capacity check, take, transporter notification, cold add, and rollback order unchanged.
- Verification: static call-site audit and Release build.

### Milestone 2: Expose unmatched ordinary cargo

- Add a read-only recovery bay only when loaded, non-pawn cargo has `CargoRegionIndex < 0`.
- Reuse existing stack action targets so unloading and manual cold transfer still use commands/services.
- Do not present a cargo-region configuration button for the synthetic recovery bay.
- Verification: inspect projection keys and action routing; manual UI test.

### Milestone 3: Validate and hand off

- Run diff hygiene, Release build, and content validation.
- Update this plan with discoveries, decisions, verification, and outcome.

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

Automated results:

- `git diff --check`: passed; only repository-wide LF-to-CRLF notices were reported.
- Release build: passed with 0 warnings and 0 errors; runtime DLLs were updated.
- Content validation: passed with 0 failures across XML, Def identities, localization keys, textures, and required runtime assets.
- 2026-07-19 compatibility-hardening follow-up: Release build again passed
  with 0 warnings/errors; content validation passed with 167 XML files, 3050
  English/Chinese keys, and 0 failures; focused static audit confirmed the old
  def/stuff-only fallback is absent.
- In-game manual matrix: not run in this environment.

## Manual Test Matrix

- Load a new food stack accepted only by refrigerated routing into an empty ordinary transporter; confirm it appears in refrigerated cargo and ordinary cargo does not retain it.
- Preload an ordinary stack of the same food, then load more of that food for cold routing so vanilla merges the delivery; confirm exactly the delivered count moves cold and no stack becomes hidden.
- Place two same-def/stuff stacks with different stack compatibility metadata
  (for example different quality or ingredient composition) in ordinary cargo,
  then deliver a matching cold-routed stack; confirm only a vanilla-compatible
  stack is used as the merged source.
- Load food in multiple hauling trips; confirm each delivered delta routes cold without duplication or loss.
- Fill or disable the refrigerated destination between load planning and delivery; confirm the delivered item remains in ordinary cargo and appears in the recovery bay if no ordinary region accepts it.
- Open the recovery bay details and unload the stranded stack; confirm it returns to the map and mass decreases once.
- From the recovery bay, manually transfer an entire eligible stack to cold cargo; confirm source removal, cold addition, mass conservation, and no duplication.
- Confirm ordinary manual partial cold transfer remains blocked when the module def disallows partial transfers.
- Confirm cold capacity limits remain enforced and failed cold add rolls back to ordinary cargo.
- Save/load with ordinary and refrigerated cargo; confirm holder ownership and counts persist. No migration of old stranded items is required.
- With eligible meat already visible in the recovery bay, change/apply the enabled cold filter and verify the existing stack moves without unloading it first.
- Repeat a delivery that previously failed after a modded stack merge; verify the failed exact route triggers one live-holder reconciliation and the item does not remain unassigned.
- Leave the shuttle idle with the cargo page closed and confirm no periodic ordinary-cargo scan or movement occurs.
- Launch with normal and refrigerated cargo, land, and confirm launch staging/arrival restore behavior is unchanged.
- Destroy/recover the shuttle with cargo using the existing recovery path; confirm this hotfix adds no new holder owner and causes no item loss or duplication.

## Progress

- [x] Root cause and affected boundaries identified.
- [x] ExecPlan created before cargo-transfer edits.
- [x] Milestone 1 implemented.
- [x] Milestone 2 implemented.
- [x] Milestone 3 automated verification completed.
- [x] 2026-07-19 follow-up: replaced def/stuff-only merged-stack fallback
  matching with vanilla-equivalent stack compatibility checks for ordinary
  `Thing`/`ThingWithComps` cargo.
- [x] 2026-08-25 follow-up root cause: confirmed config commands only changed durable filters and the failed delivery path retired its pending destination without any event-driven retry; with the periodic scan disabled, recovery-bay cargo therefore had no automatic path into cold storage.
- [x] Added bounded event-triggered reconciliation without restoring Tick scanning.
- [x] Validated config command ordering, Release build, content contracts, package, and release zip.
- [ ] Focused in-game manual matrix completed.

## Surprises & Discoveries

- Vanilla notifies `INotifyHauledTo` with the original carried-thing reference and the actual transferred count after container insertion. When insertion merges into an existing stack, load routing must operate on a count smaller than the resolved destination stack even though this is not a player-requested partial transfer.
- A fully absorbed carried stack is already `Destroyed` when `INotifyHauledTo`
  runs. Calling `candidate.CanStackWith(deliveredThing)` directly therefore
  fails before vanilla can evaluate Quality, Ingredients, and other
  `ThingComp.AllowStackWith` policies.
- The snapshot already counts unmatched stacks through `BlockedStackCount`, but the V3 bay builder omits every loaded item with `CargoRegionIndex < 0` whenever normal cargo regions exist.
- The no-region V3 fallback bay already displays all ordinary cargo, so the synthetic recovery bay must only be added when at least one normal region exists; otherwise rows and category totals would be duplicated.
- Disabling the old periodic scan removed the only broad retry path. Filter edits and failed delivery routing currently leave already-owned ordinary cargo untouched, so the recovery bay is visible but automatic policy is not eventually applied.

## Decision Log

- Treat `allowPartialStackTransfer` as a manual/automatic stack-selection rule, not a prohibition against extracting the exact delta that vanilla just delivered and merged.
- Require fallback resolution of a merged vanilla stack to find a candidate with at least the delivered count, preventing a smaller unrelated same-def stack from causing a false routing rejection.
- When the delivered reference has been destroyed by full absorption, reproduce
  vanilla `Thing`/`ThingWithComps` Def, Stuff, Relic, and destination-comp stack
  policies while ignoring only the expected source-destroyed flag. Fail closed
  for custom Thing subclasses that override `CanStackWith`; their additional
  semantics cannot be safely reconstructed after absorption.
- Add a synthetic recovery projection rather than moving unmatched items into a new holder. This preserves cargo truth and existing command boundaries.
- 2026-08-25: Supersede the earlier no-relocation decision after the user reported persistent recovery-bay cargo. Reconcile only on relevant player/config and failed-delivery events, using the existing holder transaction service. Reason: this repairs existing ordinary cargo without a permanent Tick scan, new holder, or save migration.
- 2026-08-25: When enabling routing and changing its filter in one Apply action, save the filter first; when disabling, turn routing off first. Reason: an event-driven reconciliation must never run briefly under the stale filter.

## Outcome / Handoff

- Current state: load-delivery routing accepts the exact delivered delta after vanilla stack merging; unmatched ordinary cargo is projected into a command-backed recovery bay.
- Event-recovery follow-up: enabling or changing an enabled cold-routing rule now performs one immediate reconciliation of eligible ordinary cargo. A failed exact load-delivery route performs the same one-shot reconciliation before its pending intent is retired. Both paths delegate to the existing atomic transfer service and respect active-cooling policy.
- Follow-up hardening: merged-stack fallback no longer treats every same-def/stuff
  stack as interchangeable; quality, ingredients, and other vanilla component
  compatibility now participate before any ordinary cargo is taken.
- What did not change: no holder, Scribe, runtime-state, launch, arrival, manual partial-stack, temperature, filter, or capacity schema/policy changes.
- Verification: `git diff --check` passed (line-ending warnings only); Release build passed with 0 warnings and 0 errors; content validation passed with 0 failures.
- 2026-08-25 verification: event-reconciliation source contracts passed; Release build passed with 0 warnings and 0 errors; content validation and release-zip validation passed with 177 XML files, 3,521 keys per supported language, 429 archive entries, all 22 required runtime entries, and 0 failures. The package manifest contains 401 runtime files.
- Remaining risk: the focused in-game hauling/merge/rollback and event-reconciliation matrix has not been run in this environment.
- Next step: first test an existing recovery-bay meat stack by editing/applying its enabled cold filter, then repeat the previously failing eject/reload case and verify idle play performs no background cargo scan.
