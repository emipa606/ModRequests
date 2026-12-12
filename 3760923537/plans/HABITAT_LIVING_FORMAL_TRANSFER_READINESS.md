# M6.2A.5.0: Formal Living Habitat Launch Transfer Readiness Audit

Status: documentation/design audit only. This document does not authorize formal blocker relaxation or gameplay code changes.

Date: 2026-05-01

Superseded note, 2026-05-01:

- M6.2A.5.1 has since formalized the sleep/dining Living Habitat launch gate and export path, so references below to the DevMode one-shot flag describe the pre-formalization audit state.
- M6.2A.6.1 has since added a narrow `TransportersArrivalAction_VisitSite` compatibility path for spawned Site / ClaimableSite targets when vanilla site menu generation cannot see colonists held in Living Habitat.

## Scope

This audit evaluates whether the M6.2A.4 DevMode one-shot Living Habitat launch transfer spike can be promoted into a normal launch path for:

- Habitat sleep occupants.
- Habitat dining occupants.
- Dining food paired with dining occupants.

Out of scope:

- Recreation Room / joy occupants.
- Medical Bay patients.
- Caravan or unsupported arrival modes.
- C# gameplay changes.
- XML gameplay changes.
- Launch validator changes.
- Export/restore behavior changes.

Current blockers remain authoritative until a later implementation milestone explicitly changes them.

## Files Reviewed

- `Source/Launch/ShuttleLaunchValidator.cs`
- `Source/Core/ShuttleController.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/Launch/ShuttleHolderLaunchTransferService.cs`
- `Source/World/ModularShuttleIncoming.cs`
- `Source/Comps/CompShuttleHabitatOccupancy.cs`
- `Source/Comps/CompShuttleHolderLaunchTransferState.cs`
- `Source/Comps/ShuttleHolderLaunchManifest.cs`
- `plans/HABITAT_LIVING_LAUNCH_TRANSFER_AUDIT.md`
- `plans/SHUTTLE_HOLDER_LAUNCH_TRANSFER_DESIGN.md`
- `plans/MEDICAL_BAY_MVP_EXECPLAN.md`

## Current DevMode Spike Versus Formal Path

Still DevMode / one-shot gated:

- `CompShuttleHolderLaunchTransferState.DevHabitatLivingRealLaunchSpikeEnabled` returns true only when `Prefs.DevMode` is true and the one-shot flag is set.
- `[DEV] Enable next Habitat living launch transfer spike` is the only player-facing way to set the one-shot flag.
- `ShuttleLaunchValidator.Validate(...)` bypasses the Habitat occupied blocker only when `DevHabitatLivingRealLaunchSpikeEnabled` is true and `ShuttleHolderLaunchTransferService.CanUseDevHabitatLivingRealLaunchSpike(...)` succeeds.
- `ShuttleController.AppendHabitatOccupancyReadinessIssue(...)` suppresses the Habitat occupied readiness issue only under the same DevMode one-shot condition.
- `ElectricShuttleLaunchService.ExecuteLaunch(...)` calls `TryExportDevHabitatLivingToLaunchHandoff(...)`, which no-ops unless the one-shot flag is active.
- `CompShuttleHabitatOccupancy.TryExportDevLivingForLaunch(...)` itself refuses to run when `Prefs.DevMode` is false.
- Local staging export/rollback/restore gizmos remain DevMode-only debug tools.

Dev / spike names still visible:

- Method/property names: `DevHabitatLivingRealLaunchSpikeEnabled`, `EnableDevHabitatLivingRealLaunchSpike`, `ClearDevHabitatLivingRealLaunchSpike`, `CanUseDevHabitatLivingRealLaunchSpike`, `TryExportDevHabitatLivingToLaunchHandoff`, `TryExportDevLivingForLaunch`, `TryRollbackDevLivingExport`, `TryRestoreDevLivingFromLaunchStaging`.
- Logs mention `M6.2A.2`, `M6.2A.3`, `M6.2A.4`, `DevMode`, and `spike`.
- Manifest notes currently include strings such as `M6.2A.2 DevMode Habitat sleep export spike` and `M6.2A.4 real launch staging`.
- DevMode gizmo labels are correctly marked `[DEV]` and can stay as debug tools.

Paths that can be reused:

- `CompShuttleHabitatOccupancy.CanExportDevLivingForLaunch(...)` and its internal validation already implement most of the formal supported-state predicate: sleep/dining only, dining pawn plus food, no joy occupants, no unknown held pawns, and no orphan dining food.
- Manifest schema and `ActivityID` pairing are suitable for formal sleep/dining transfer.
- Export timing in `ElectricShuttleLaunchService` is correct: after cargo commit and before leaving skyfaller spawn.
- Rollback ordering after leaving-skyfaller failure is correct: Habitat living export rollback runs before DevTest/cargo/runtime rollback.
- Incoming restore timing is correct: `ModularShuttleIncoming.Impact()` calls holder restore before `base.Impact()`.
- Incoming restore is already manifest-driven rather than DevMode-gated after M6.2A.4.1.
- Non-merging transfers added in M6.2A.4.2 are required for formal stackable dining food.

Paths that should not be formalized as-is:

- Formal validation cannot depend on `DevHabitatLivingRealLaunchSpikeEnabled` or `Prefs.DevMode`.
- Formal export cannot call a method that refuses to run outside DevMode.
- Formal readiness cannot display an occupied-Habitat error for fully transferable sleep/dining state.
- Formal restore failure policy is still too soft: M6.2A.4 logs/quarantines where possible, but `base.Impact()` still continues. Formal transfer needs an explicit policy for preventing manifest Things from ordinary cargo spawn on failure.
- Local staging export/rollback/restore is a debug tool, not a formal travel path.

## Formal Validator Gate Design

Normal launch should evaluate Habitat occupancy as follows:

- Habitat empty: allow, assuming all other launch checks pass.
- Habitat contains only sleep occupants with valid sleep records and held pawns: allow transfer.
- Habitat contains only dining occupants with valid dining pawn plus dining food records: allow transfer.
- Habitat contains mixed valid sleep and dining activities: allow transfer.
- Joy occupant: fail closed.
- Unknown held pawn: fail closed.
- Held pawn with no supported sleep/dining record: fail closed.
- Orphan dining food: fail closed.
- Dining record missing pawn or food: fail closed.
- Active holder-transfer manifest: fail closed.
- Missing `CompShuttleHolderLaunchTransferState`: fail closed when Habitat contains occupants that require transfer.
- Missing `CompShuttleHabitatOccupancy`: fail closed when readiness/validation expected Habitat transfer state.
- Transfer service unavailable or prevalidation throws: fail closed.
- Unsupported arrival mode, including caravan arrival: fail closed.
- Medical Bay patient: fail closed, unchanged.

Recommended formal predicate:

- Extract or rename `CanExportDevLivingForLaunch(...)` to a non-Dev `CanTransferHabitatLivingForLaunch(...)`.
- Keep the same strict sleep/dining validation.
- Add an explicit supported-arrival check before allowing the occupied Habitat blocker to relax.
- Keep active manifest blocking before Habitat transfer evaluation.

## Readiness Issue Design

`ShuttleController.BuildAssemblyReadinessIssues()` must match `ShuttleLaunchValidator.Validate(...)`.

Formal readiness behavior:

- Transferable sleep/dining occupants should not emit the current `habitat-occupied` error.
- Joy occupants should emit a Habitat occupied/unsupported error.
- Unknown holder pawn should emit a Habitat transfer unsupported error.
- Orphan dining food or invalid dining pair should emit a Habitat transfer invalid error.
- Active manifest should continue to emit `holder-transfer-manifest-active`.
- Medical Bay patients should continue to emit `medical-bay-occupied`.
- Transfer service missing/unavailable should emit a fail-closed error rather than a warning.

Possible later text keys:

- `CT_Shuttle_Issue_HabitatTransferUnsupported`
- `CT_Shuttle_Issue_HabitatJoyOccupied`
- `CT_Shuttle_Issue_HabitatTransferInvalidDining`
- `CT_Shuttle_Issue_HabitatLivingWillTransfer`

Design choice:

- A transferable sleep/dining state may optionally show an info/warning line like "Living Habitat occupants will remain in Habitat during launch transfer." It must not be an error and should not block launch.

## Export Formalization Design

Recommended formal shape:

- Extract `TryExportDevLivingForLaunch(...)` into a non-Dev helper, for example `TryExportLivingForLaunch(...)`.
- Keep the DevMode local staging and one-shot methods as wrappers around debug-only entry points.
- Rename `TryExportDevHabitatLivingToLaunchHandoff(...)` or add a formal sibling `TryExportHabitatLivingToLaunchHandoff(...)`.
- Call the formal export automatically when the formal validator has allowed transferable Living Habitat occupants.
- Keep export at the current safe point: after cargo commit and before leaving skyfaller spawn.
- Keep manifest-authoritative export: snapshot record data, move Things to the real launch `ActiveTransporterInfo.innerContainer`, then remove live sleep/dining records.
- Keep non-merging transfer for every manifest Thing.

Rollback policy:

- If export prevalidation fails, do not start launch.
- If any sleep pawn export fails, rollback all exported sleep entries and restore records.
- If any dining pawn or food export fails, rollback the whole dining pair and any earlier activities.
- If leaving skyfaller creation/spawn fails, rollback Habitat living export before cargo rollback.
- Clear Habitat living manifest entries only after rollback succeeds.
- If rollback fails, keep manifest diagnostics active and do not report launch success.

Debug tooling:

- Keep local staging export/rollback/restore as DevMode-only tools for reproducing record/manifest issues.
- The debug tools must remain clearly labeled `[DEV]` and must not be required for ordinary launch.

## Restore Formalization Design

Formal restore should keep the current timing:

- Run in `ModularShuttleIncoming.Impact()` before `base.Impact()`.
- Locate manifest Things in shuttle cargo staging first, then incoming skyfaller staging.
- Move sleep pawns and dining pawn/food pairs back to `habitatHeldThings`.
- Rebuild records only after real Things are held.
- Remove restored Things from staging so vanilla impact/unload paths cannot treat them as ordinary cargo.
- Clear Habitat living manifest entries only after all entries restore or are deliberately resolved by a safe fallback.

Restore failure policy must be stronger than the spike:

- Do not silently clear failed entries.
- Dining is all-or-nothing by `ActivityID`.
- If one side of a dining pair is missing, do not rebuild the record.
- If a found manifest Thing cannot be restored to the holder, quarantine it or safe-eject it before `base.Impact()` can spawn it as ordinary cargo.
- If the Habitat comp is missing but a map-safe fallback exists, safe-eject sleep pawns and dining pair Things near the shuttle and keep diagnostics.
- If no safe fallback exists, keep manifest active and prefer quarantine over ordinary cargo spawn.
- Save/load during flight should continue to rely on the shuttle-owned comp manifest.

Open design point before formalization:

- M6.2A.4 currently lets `base.Impact()` continue after restore failure. Formal transfer should either guarantee all manifest Things are removed/quarantined before continuing, or introduce a narrow failure path that prevents ordinary cargo spawn for unresolved manifest Things.

## Failure Policy Matrix

| Scenario | Policy | Continue `base.Impact()`? | Clear manifest? | Required diagnostics |
| --- | --- | --- | --- | --- |
| Active manifest before launch | Fail closed. | Not applicable. | No. | Manifest version, entry count, phase summary. |
| Export cannot find sleep pawn | Fail launch, rollback any exported entries. | Not applicable. | Only if rollback fully succeeds. | Pawn thingID, label, record index, phase. |
| Export cannot find dining food | Fail launch, rollback pawn/food group and earlier exports. | Not applicable. | Only if rollback fully succeeds. | `ActivityID`, pawn thingID, food thingID, food def/count. |
| Export succeeds, leaving skyfaller spawn fails | Roll back Habitat living before cargo rollback. | Not applicable. | Only if rollback fully succeeds. | Spawn failure reason plus manifest dump. |
| Save/load during flight | Manifest persists on shuttle comp; restore on incoming impact. | Yes, after restore succeeds or unresolved Things are quarantined/resolved. | Only after restore/resolution succeeds. | Manifest version and all entry phases. |
| Incoming restore cannot find sleep pawn | Fail restore for that entry; quarantine any found related Things; prevent ordinary cargo spawn if possible. | Only if unresolved manifest Things are not left in ordinary cargo staging. | No. | ThingID, label, holder kind, searched containers. |
| Incoming restore cannot find dining pawn or food | Fail whole dining group. Do not rebuild partial record. | Only if unresolved/found group Things are quarantined or safely ejected. | No. | `ActivityID`, pawn/food thingIDs, found/destroyed flags, def/count. |
| Habitat holder/comp unavailable on arrival | Safe-eject/drop if map-safe; otherwise quarantine and keep manifest. | Only after real Things are removed from ordinary staging. | Only if every Thing is resolved. | Shuttle thingID, missing comp, entry list. |
| `base.Impact()` could spawn manifest Thing as cargo | Remove, restore, quarantine, or safe-eject manifest Things before impact. | No if unresolved manifest Things remain in ordinary staging. | No until resolved. | ThingID, owner/container before impact. |
| Manifest/Thing mismatch | Fail closed. Allow unambiguous dining-food def/count fallback only for legacy merged food. | Only after mismatch is resolved/quarantined. | No. | ThingID, defName, label, expected count, actual candidates. |
| Caravan or unsupported arrival | Block before launch for occupied Habitat transfer. | Not applicable. | No. | Arrival action type, destination, holder summary. |

## Dev Naming Cleanup Checklist

Methods/properties to rename or wrap for formal path:

- `DevHabitatLivingRealLaunchSpikeEnabled`
- `EnableDevHabitatLivingRealLaunchSpike`
- `ClearDevHabitatLivingRealLaunchSpike`
- `CanUseDevHabitatLivingRealLaunchSpike`
- `TryExportDevHabitatLivingToLaunchHandoff`
- `TryExportDevLivingForLaunch`
- `CanExportDevLivingForLaunch`
- `TryRollbackDevLivingExport`
- `TryRestoreDevLivingFromLaunchStaging`

Logs/notes to clean for formal path:

- `M6.2A.2 DevMode Habitat sleep export spike`
- `M6.2A.2 DevMode Habitat dining pawn export spike`
- `M6.2A.2 DevMode Habitat dining food export spike`
- `M6.2A.4 DevMode Habitat living launch transfer spike allowed`
- `M6.2A.4 Habitat living exported to real launch handoff`
- Restore notes that say `Dev` when the path is manifest-driven.

Docs to update later:

- Keep existing milestone notes as history.
- Add new formal M6.2A.5 notes that no longer describe the normal path as a spike.

Debug tools that can remain:

- `[DEV] Export Habitat living spike`
- `[DEV] Rollback Habitat living export`
- `[DEV] Restore Habitat living from local staging`
- `[DEV] Dump holder transfer manifest`
- `[DEV] Clear holder transfer manifest only`

These should remain debug-only and must not be required for normal launch.

## Playtest Checklist For Formalization

- Habitat empty launch still works.
- One sleeping pawn launches, travels, save-loads, lands, and restores to Habitat sleep holder/record.
- One dining pawn plus food launches, travels, save-loads, lands, and restores to Habitat dining holder/record.
- Mixed sleep plus dining transfer restores all activities.
- Dining food does not spawn as ordinary cargo.
- Stackable dining food keeps identity or is recovered only by an unambiguous fallback.
- Joy occupant still blocks launch.
- Unknown held pawn still blocks launch.
- Orphan dining food still blocks launch.
- Medical Bay patient still blocks launch.
- Active manifest still blocks launch.
- Pending cargo/load queue remains unaffected.
- Ordinary cargo remains unaffected.
- Cargo animals/passengers are not confused with Living Habitat occupants.
- Save/load during world travel does not lose manifest entries.
- Restore failure logs are diagnostic enough to identify `ActivityID`, thing IDs, def names, and phases.
- No pawn/food duplication.
- No pawn/food loss.
- Unsupported caravan/non-map arrival is blocked before launch.

## Recommendation

Proceed to M6.2A.5.1, but do not make it a broad cleanup.

Recommended M6.2A.5.1 scope:

- Add the formal validator/readiness gate for transferable sleep/dining.
- Extract formal non-Dev validation/export helpers needed by that gate.
- Keep export timing and rollback ordering unchanged.
- Keep Medical Bay patient blockers unchanged.
- Keep joy occupants blocked.
- Keep local staging DevMode tools as debug aids.

M6.2A.5.1 should include the minimal export trigger needed to make the gate safe. A validator-only change would be unsafe because it could allow occupied Habitat launches without exporting those occupants.

Defer to M6.2A.5.2:

- Broad Dev/spike naming cleanup.
- Final restore failure hardening beyond the minimum required to prevent ordinary cargo spawn.
- New player-facing info/warning text polish.
- Extended manual failure-injection tests.

Do not relax the blocker if any of these remain true:

- Formal export still depends on `Prefs.DevMode`.
- Transfer state comp is missing from the shuttle host.
- Restore may leave unresolved manifest Things in ordinary cargo staging before `base.Impact()`.
- Unsupported arrival actions are not blocked.
- Joy occupants or unknown holder contents are present.
- Medical Bay patients are present.
- Active or failed manifests are unresolved.

## M6.2A.5.1 Implementation Note

Status: implemented as a narrow formal gate/export extraction milestone.

Implemented formal behavior:

- `CompShuttleHabitatOccupancy.CanTransferLivingForLaunch(...)` is the non-Dev read-only predicate for supported Living Habitat transfer state.
- `CompShuttleHabitatOccupancy.TryExportLivingForLaunch(...)` is the non-Dev export helper for sleep/dining launch transfer.
- The DevMode local staging helpers remain available and wrap the same core export logic where practical.
- `ShuttleHolderLaunchTransferService.CanUseHabitatLivingLaunchTransfer(...)` is the formal launch gate. It fails closed on active manifest, missing transfer-state comp when transfer is needed, joy occupants, unknown held pawns, orphan dining food, invalid records, and unsupported arrival actions.
- `ShuttleHolderLaunchTransferService.TryExportHabitatLivingToLaunchHandoff(...)` exports supported Habitat sleep/dining contents into the committed launch handoff automatically after cargo commit and before leaving skyfaller spawn.
- `ShuttleLaunchValidator` now allows Habitat occupants only through this formal sleep/dining transfer gate. It no longer depends on the DevMode one-shot flag for normal sleep/dining transfer.
- `ShuttleController` readiness now suppresses the Habitat occupied error only when the same formal gate accepts the current holder state.
- `ElectricShuttleLaunchService` calls the formal export path and keeps rollback ordering: Habitat living rollback happens before DevTest/cargo rollback when leaving skyfaller spawn fails.
- Incoming restore remains before `base.Impact()` and remains manifest-driven rather than DevMode-gated.

Still intentionally unchanged:

- Recreation Room / joy occupants are not transferred.
- Medical Bay patients are not transferred and still block launch.
- Active holder-transfer manifests still block launch.
- `null` arrival and `TransportersArrivalAction_FormCaravan` remain unsupported for Living Habitat transfer.
- Dev local staging export/rollback/restore tools remain debug-only.
- Broad Dev/spike naming cleanup is deferred to M6.2A.5.2.
- Incoming impact flow was not rewritten.

Manual test focus after M6.2A.5.1:

- Launch with sleep/dining occupants without clicking any `[DEV]` enable action.
- Confirm joy and Medical Bay still block.
- Confirm save/load during travel still restores.
- Confirm dining food does not spawn as ordinary cargo or duplicate.

## M6.2A.5.1.1 Restore Allocation Note

Status: implemented as narrow restore safety polish after a multi-diner packaged-survival-meal failure.

Change:

- Dining restore no longer resolves each food entry in isolation.
- Restore builds a batch allocation for all dining food entries tied to dining pawn `ActivityID`s.
- Exact food `ThingID` matches are preferred.
- If an exact stack has more items than the manifest count, restore splits the needed count so the remaining stack can still satisfy another merged food entry or remain cargo.
- If an exact food `ThingID` is missing, restore first allocates from remaining exact-split stacks created during the same batch. If none exist, it can still use the older unique matching def/count stack fallback.
- Split allocations are returned to staging on restore failure where possible.

Boundaries unchanged:

- Joy occupants remain blocked.
- Medical Bay patients remain blocked.
- Unsupported arrival/caravan remains blocked.
- Ordinary cargo is not holder truth.
- Manifest entries are still cleared only after successful restore.

## M6.2A.5.1.2 Mixed Restore Transaction Note

Status: implemented as narrow restore safety polish after mixed sleep+dining playtest loss.

Change:

- Launch restore preflights all sleep pawn allocations before moving sleep pawns.
- Launch restore preflights all dining food allocations and all dining pawn allocations before moving sleep or dining Things.
- Local staging restore uses the same preflight ordering for consistency.
- If restore fails after dining food has been split for allocation, unrestored split food is returned to staging where possible.
- If formal incoming restore fails, found unresolved Habitat living manifest Things are safe-ejected near the incoming shuttle when possible before falling back to the Dev staging quarantine holder.

Boundaries unchanged:

- Sleep/dining are still the only supported Living Habitat transfer categories.
- Joy occupants remain blocked.
- Medical Bay patients remain blocked.
- Unsupported arrival/caravan remains blocked.
- Manifest diagnostics are not silently cleared on failure.

## Verification

- XML parse check passed for active `Defs` and `Languages`: 56 files parsed.
- `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- M6.2A.5.0 was a documentation-only audit.
- M6.2A.5.1 implementation validation passed XML parse for active `Defs` and `Languages`: 56 files parsed.
- M6.2A.5.1 implementation validation passed `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- M6.2A.5.1.1 validation passed UTF-8 XML parse for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed.
- M6.2A.5.1.1 validation passed `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
- M6.2A.5.1.2 validation passed UTF-8 XML parse for `Defs`, `Languages`, `Patches`, and `About`: 58 files parsed.
- M6.2A.5.1.2 validation passed `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` with 0 warnings and 0 errors.
