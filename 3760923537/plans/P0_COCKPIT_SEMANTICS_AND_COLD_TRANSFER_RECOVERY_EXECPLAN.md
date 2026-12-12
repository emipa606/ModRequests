# P0 Cockpit Semantics And Cold Transfer Recovery ExecPlan

## Purpose / Big Picture

Fix two player-visible regressions without creating a second passenger holder
or broadening the shuttle controller. Pawns selected as ordinary crew must use
the shared vanilla transporter container as the cockpit backing store, while
all domain names, UI classifications, unload cleanup, and activity-completion
paths treat them as cockpit occupants rather than cargo. Refrigerated launch
transfer must also reach a terminal, ownership-proven state after arrival so a
failed pre-impact restore cannot leave the shuttle permanently blocked.

## Scope

- Preserve the existing shared `CompTransporter.innerContainer` backing store
  for ordinary cargo and cockpit passengers.
- Rename the held-passenger activity-completion seam from cargo transfer to
  cockpit transfer throughout the internal call chain.
- Present loaded ordinary colonists as cockpit occupants while continuing to
  present non-cockpit pawn cargo according to its actual crew/cargo category.
- Remove stale passenger boarding intent when a loaded passenger is manually
  or globally unloaded.
- Replace the hardcoded refrigerated-transfer stack count with a real
  diagnostic count.
- Reconcile quarantined refrigerated entries during the existing pre-impact
  restore pass and prove the recovered Thing has exactly one safe owner before
  terminalizing its entry.
- Finalize the general holder-transfer manifest only after refrigerated
  recovery and all other known incoming entries are terminal.
- Clarify refrigerated filter/status text when the module mapping or active
  configuration is unavailable.

## Non-Goals

- No separate cockpit `ThingOwner`, seat simulation, pilot job, or new cockpit
  save schema.
- No change to cockpit capacity, mass capacity, vanilla transporter ownership,
  or launch payload format.
- No redesign of Habitat, Medical Bay, Prison Cell, Mech Charger, caravan, or
  world-target arrival transactions.
- No blind clearing of holder manifests, staging holders, or emergency
  recovery holders.
- No direct UI mutation of cargo or runtime state.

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
- `plans/PASSENGER_BOARDING_INTENT_EXECPLAN.md`
- `plans/P0_MANIFEST_DEATH_AND_HABITAT_AI_FIX_EXECPLAN.md`
- `plans/SHUTTLE_HOLDER_TRANSFER_INCOMING_RESTORE_PHASE8_EXECPLAN.md`

## Architecture Constraints

- The shared vanilla transporter remains the sole backing owner for ordinary
  cargo and cockpit passengers. Cockpit is a domain classification, not a
  second holder.
- Passenger boarding intent remains durable runtime intent and never becomes
  the owner of a Pawn.
- UI reads cockpit classification from read models and writes only through
  existing unload commands.
- Cargo and passenger mutations remain behind `IShuttleCargoBackend` and its
  narrow internal passenger seam.
- Refrigerated recovery may only terminalize an entry after proving its Thing
  is in a refrigerated holder, ordinary transporter, map, or the intended
  recovery owner exactly once.
- Existing fail-closed behavior remains for missing or ambiguous ownership.
- No manifest or holder is cleared merely because impact completed.

## Touched Files

- `plans/P0_COCKPIT_SEMANTICS_AND_COLD_TRANSFER_RECOVERY_EXECPLAN.md`: active
  plan and verification record.
- `Source/Cargo/IShuttlePassengerBoardingBackend.cs`,
  `Source/Cargo/VanillaTransporterCargoBackend.cs`,
  `Source/Cargo/VanillaPassengerInternalTransferAdapter.cs`,
  `Source/Core/ShuttleController.Cargo.cs`,
  `Source/Core/CompModularShuttleCore.PassengerTransfer.cs`,
  `Source/Comps/Habitat/HabitatPassengerInternalTransfer.cs`, and
  `Source/Comps/MechCharger/MechChargerOccupancyEjectionService.cs`: cockpit
  semantics for activity-completion transfer.
- `Source/Commands/ShuttleCargoCommandHandler.cs` and
  `Source/Runtime/CargoUnloading/ShuttleCargoUnloadSystem.cs`: revoke durable
  boarding intent after successful unload.
- `Source/UI/Common/ReadModels/Pawns/ShuttleCockpitPresenceClassifier.cs`,
  pawn presence/read-model files, crew page builders, and
  `Source/CMC_Shuttle_Extension.csproj`: allocation-light cockpit
  classification over the shared transporter holder.
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoLaunchTransferService.cs`
  and `Source/Comps/CompShuttleHolderLaunchTransferState.cs`: retry quarantined
  staged/emergency ownership, decouple ownership recovery from cooling
  activation, and report real transfer stack counts.
- `Source/Snapshots/ShuttleCargoSnapshot.cs`,
  `Source/Core/ShuttleControllerCargoFacade.cs`, and
  `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: distinguish
  unresolved, disabled, and configured cold-module filter states.
- English and Simplified Chinese keyed language files: cockpit, cold-filter,
  and active-transfer text.
- `Assemblies/CeleTech_Shuttle.dll`: rebuilt runtime assembly.

## Migration / Save-Load Risk

No new persisted field, Scribe label, Def schema, or holder is planned.
Existing passenger intent and refrigerated manifest records keep their current
representation. Save/load remains in the manual matrix because the fix changes
when existing persisted transfer records are terminalized.

## Implementation Plan / Milestones

### Milestone 1: Cockpit semantic boundary

- Rename internal held-passenger transfer methods and documentation from cargo
  to cockpit.
- Classify loaded ordinary colonists as cockpit occupants in the crew read
  model while retaining their transporter indices for existing unload
  commands.
- Remove stale boarding intent after successful single, bay, and global
  unloads.

### Milestone 2: Refrigerated arrival recovery

- Expose a real unresolved/staged count for launch blockers.
- Retry nonterminal and quarantined refrigerated entries during the existing
  pre-impact transaction.
- Prefer the matching refrigerated holder, then ordinary transporter, then the
  ordinary impact owner; also recover Things previously secured in the
  emergency holder.
- Clear the refrigerated transfer state only when entries are terminal and
  staging is empty.
- Let the already-existing holder restore immediately re-run its known-kind
  manifest finalization guard after refrigerated recovery clears.

### Milestone 3: Status text and diagnostics

- Replace the hardcoded zero in refrigerated transfer diagnostics.
- Distinguish disabled module/filter configuration from an unresolved module
  snapshot in the cargo bay read model.
- Keep all player-facing text localized in English and Simplified Chinese.

### Milestone 4: Automated verification and handoff

- Run diff hygiene, Release build, and content validation.
- Record the automated results and remaining in-game test matrix.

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

- Select a Pawn already sleeping, dining, recreating, or charging for launch;
  let the activity finish naturally and verify the Pawn appears in the
  cockpit, not as cargo.
- Load an ordinary colonist through the normal load plan and verify the crew
  page reports cockpit while cargo capacity/mass remains correct.
- Manually unload that Pawn, allow it to finish a later onboard activity, and
  verify it returns to the map instead of being silently transferred back to
  the cockpit.
- Repeat unload through a whole-bay action and global quick unload.
- Clear or cancel a queued passenger and verify no stale cockpit intent
  remains.
- Launch, abort, save/load, arrive, and relaunch with cockpit passengers plus
  Habitat, Medical Bay, Prison Cell, and Mech Charger occupants; verify no
  duplication or loss.
- Launch and arrive with refrigerated cargo under normal conditions; verify
  cold cargo returns to the refrigerated holder and both manifests clear.
- Force refrigerated pre-impact restore failure; verify post-impact recovery
  selects refrigerated holder, ordinary cargo, or a safe map drop, then clears
  only terminal records.
- Reproduce mining-site unload-all, reload-all, second-launch flow; verify no
  “internal payload transfer incomplete” or false “0 stacks” blocker remains.
- Save/load with an active refrigerated transfer and repeat arrival/relaunch.

## Progress

- [x] Root-cause and architecture audit completed.
- [x] Milestone 1: cockpit semantic boundary.
- [x] Milestone 2: refrigerated arrival recovery.
- [x] Milestone 3: status text and diagnostics.
- [x] Milestone 4: automated verification and handoff.
- [x] Follow-up: shortened the total-crew tooltip and audited remaining
  player-visible hardcoded strings.

## Surprises & Discoveries

- The current “cockpit” is already intentionally backed by the ordinary
  transporter holder. The defect is semantic leakage and stale intent, not a
  missing physical cockpit container.
- Loaded cargo Pawns are currently counted as cockpit crew in the header but
  their card source remains `CargoLoaded`, creating contradictory UI meaning.
- Refrigerated quarantine can survive impact with no post-impact finalizer,
  while the general holder manifest deliberately waits for refrigerated state
  to clear.
- The source-confirmed common quarantine path did not require a new post-impact
  hook: restore incorrectly required cooling to be active before the shuttle
  was fully landed. Ownership recovery and cooling readiness are separate
  concerns.
- Existing quarantined entries can be retried safely from either refrigerated
  staging or the saved emergency recovery holder inside the current incoming
  transaction.
- The repository-wide follow-up found no Simplified Chinese literals embedded
  in runtime C# source. Remaining localization debt is English-first:
  refrigerated preflight/query/transfer failure reasons are forwarded directly
  through `ShuttleRefrigeratedCargoCommandHandler`, two normal-play incoming
  recovery messages are hardcoded, and the command-dispatch exception fallback
  is hardcoded. Additional holder/arrival and construction debug strings are
  DevMode-only diagnostics.
- The refrigerated launch blocker currently prints a literal zero instead of
  inspecting the persisted manifest or staging holder.

## Decision Log

- Keep one shared vanilla transporter owner and separate cockpit from cargo at
  the domain/read-model/text layer, per user clarification.
- Do not add a cockpit comp, holder-transfer participant, or save migration.
- Treat successful unload as revocation of the Pawn's durable boarding intent.
- Recover cold cargo only through ownership-proven fallbacks; never solve the
  launch blocker by clearing unresolved records.
- Do not add a new post-impact lifecycle hook. Reuse the existing pre-impact
  transaction, restore into the matching cold holder even while cooling is
  temporarily inactive, and let the existing holder-manifest finalizer run in
  its established order.
- Use a tiny cockpit presence classifier and a flag in the cached Pawn
  presence model; avoid per-card holder scans and reflection so the existing UI
  performance model remains intact.
- Keep this follow-up as an audit rather than silently expanding the completed
  holder/cargo recovery patch into a broad localization rewrite. Internal log
  and manifest-debug strings should remain diagnostic; normal-play command,
  launch, and message surfaces should be migrated in a dedicated localization
  pass.

## Outcome / Handoff

- Current state: implementation complete. Ordinary living colonists in the
  shared transporter are presented as cockpit occupants, module activity
  completion transfers to cockpit semantics, and successful unload revokes
  stale boarding intent. Refrigerated arrival retries quarantined staging and
  emergency ownership without requiring cooling to be active at the
  pre-impact instant; terminal records clear through the existing guarded
  finalization order.
- Verification: `git diff --check` passed with line-ending notices only.
  Release build passed with 0 warnings and 0 errors. Content validation passed:
  168 XML files, 384 concrete Def identities, 193 texture references, 3392
  English keys, 3392 Simplified Chinese keys, all required runtime assets, and
  0 failures.
- Follow-up wording verification: content validation still passes with 3392
  English and 3392 Simplified Chinese keyed entries; `git diff --check` still
  passes with line-ending notices only.
- Not run: the manual game matrix. Automated validation cannot reproduce
  vanilla transporter Lords, world travel, incoming skyfaller ownership, or
  post-landing power activation.
- Remaining risk: an ownership state that is genuinely missing or ambiguous
  still remains fail-closed by design and requires a full game log for further
  diagnosis.
