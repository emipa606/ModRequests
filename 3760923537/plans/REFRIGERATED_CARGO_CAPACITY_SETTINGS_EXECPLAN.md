# Refrigerated Cargo Capacity Settings

## Purpose / Big Picture

Replace the refrigerated cargo module's fixed, per-module 600 kg gameplay limit with a player-configurable whole-shuttle policy. Players may either let refrigerated cargo consume the shuttle's ordinary cargo capacity, or reserve one independent refrigerated pool sized as a percentage of the shuttle's base cargo capacity. Independent mode defaults to 20 percent.

## Scope

- Add global mod settings for shared-versus-independent refrigerated capacity and the independent capacity ratio.
- Add matching controls to the existing Other Settings dialog with bilingual labels and validation.
- Apply one whole-shuttle refrigerated pool across load admission, direct cold transfers, cargo read models, capacity display, and launch readiness.
- Preserve refrigerated holder ownership, item mass, cooling behavior, save/load contents, and flight-energy mass accounting.
- Keep existing over-capacity cargo intact after a setting change while preventing further over-capacity deposits and blocking launch until the capacity issue is resolved.

## Non-Goals

- Do not mutate, migrate, merge, or redistribute any `ThingOwner` contents.
- Do not make refrigerated cargo physically massless or exempt it from flight energy consumption.
- Do not change cooling, spoilage, power draw, launch export, rollback, arrival restore, destruction recovery, or module-removal safety.
- Do not add capacity once per installed refrigerated module; all enabled refrigerated modules share one shuttle-wide pool.
- Do not replace the cargo backend or let UI write cargo/runtime/holder state directly.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/GLOBAL_CARGO_LOADING_UNLOADING_POLISH_EXECPLAN.md` for the current load/unload UI baseline only

## Architecture Constraints

- Settings are global configuration; they must not become profile or runtime truth.
- Capacity calculations are read-only policy over settings, `ShuttleProfile`, and refrigerated registry snapshots.
- Cargo ownership remains behind the cargo backend and refrigerated registry/controller boundaries.
- UI reads transient read models and only writes mod settings through the existing settings dialog apply flow.
- Holder transfer, launch transaction, rollback, arrival, and recovery implementations remain unchanged.

## Touched Files

- `Source/Settings/ShuttleOtherSettings.cs`: persist and sanitize the two new settings.
- `Source/Settings/CeleTechShuttleModSettings.cs`: settings schema/version compatibility.
- `Source/UI/ShuttleControl/Pages/Settings/Dialogs/Dialog_ShuttleOtherSettingsV3.cs`: working-copy/apply flow and responsive setting cards.
- `Source/UI/ShuttleControl/Pages/Settings/Controls/ShuttleOtherSettingsControlDrawer.cs`: percentage control and disabled presentation.
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoCapacityPolicy.cs`: centralized read-only capacity policy.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the new policy class.
- `Source/Cargo/ShuttleCargoLoadAdmissionResolver.cs`: shuttle-wide cold capacity and reservations.
- `Source/Cargo/Refrigerated/ShuttleColdTransferPreflightService.cs`: direct-transfer admission against the shared pool.
- Relevant refrigerated transfer callers: pass the profile/registry capacity context without changing transfer ownership.
- `Source/Cargo/LoadCargoReadModelBuilder.cs`, `Source/Cargo/ShuttleLoadCargoReadModel.cs`, `Source/Core/ShuttleControllerCargoReadModelFacade.cs`: expose shared/independent availability correctly.
- `Source/Cargo/VanillaTransporterAdapter.cs`, `Source/UI/ShuttleControl/Shared/V3CargoLoadSelectionModel.cs`: authoritative and preview load-capacity validation.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadText.cs`: display effective current mass and capacity in the loading dialog.
- `Source/Snapshots/ShuttleCargoSnapshot.cs`, `Source/Core/ShuttleControllerCargoFacade.cs`, `Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`: effective capacity snapshots and display invalidation.
- `Source/Launch/ShuttleLaunchValidator.cs`, `Source/Core/ShuttleControllerReadinessIssueBuilder.cs`: mode-aware launch/readiness checks.
- `Source/Flight/DefaultShuttleFlightEnergyCalculator.cs`: use mode-aware capacity validation while retaining physical cold mass in energy calculations.
- `Source/Launch/Caravan/ModularShuttleCaravanUtility.cs`: retain effective capacity in caravan launch snapshots.
- `Source/Runtime/Modules/External/ExternalSDKLaunchPayloadSnapshotBuilder.cs`, `Source/Runtime/Modules/External/ExternalSDKReadSnapshotBuilder.cs`: report effective capacity and correct over-capacity state to read-only SDK consumers.
- `Source/Presentation/ShuttleSettingsReadModelBuilder.cs`: include the refrigerated capacity mode in the settings summary.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoReadModel.cs`, `V3CargoCapacitySummaryBuilder.cs`, `V3CargoReadModelBuilder.cs`, `V3CargoBayModelBuilder.cs`, `V3CargoStackListPanel.cs`: show the one shuttle-wide refrigerated pool once above the bay cards while retaining per-bay stored mass.
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigDialogDrawer.cs`, `V3CargoBayConfigEditorDrawer.cs`, `V3CargoBayConfigDialogChrome.cs`, `Dialog_ShuttleCargoBayConfigV3.cs`: replace player-visible inline bilingual strings and clarify local stored mass versus shuttle-wide capacity.
- Refrigerated cargo, cargo locker, logistics core, battery, and power-regulator Def descriptions plus matching DefInjected translations: explain actual storage, routing, payload, and power roles.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`, `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: bilingual controls and failure messages.

## Migration / Save-Load Risk

Two new fields are added to global mod settings with safe defaults: independent refrigerated capacity and a 20 percent ratio. No game-save scribe labels, Def names, runtime buckets, holder records, world objects, or skyfaller payloads change. Existing saved `coldCargoMassCapacityKg` values remain readable as legacy module metadata but are no longer the player-facing gameplay cap. Existing contents are never deleted or moved when settings change.

## Implementation Plan / Milestones

### Milestone 1: Settings and policy

- Add defaults, persistence, sanitization, a mode toggle, and a percentage control.
- Add the centralized shuttle-wide capacity policy without mutating holders.
- Verification: compile and inspect settings defaults/apply/reset behavior.

### Milestone 2: Load and transfer admission

- Replace per-module cold mass gating with one shared pool.
- In shared mode, make regular and refrigerated destinations consume the same remaining base capacity.
- In independent mode, keep base cargo capacity and the ratio-sized cold pool separate.
- Verification: static call-site review plus build.

### Milestone 3: Snapshot, UI, readiness, and launch

- Report effective total capacity and cold-pool capacity consistently.
- Update readiness and launch validation without changing launch transaction code.
- Add bilingual text and projection invalidation.
- Verification: build, content validation, diff hygiene, and manual matrix handoff.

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

- Independent mode defaults to 20%; one or multiple cold modules expose only one 20% pool.
- Independent mode accepts cold cargo up to the ratio pool while ordinary cargo remains limited by base capacity.
- Shared mode counts ordinary and cold cargo together against base capacity.
- Change the ratio below already stored cold mass: contents remain intact, further cold loading is blocked, and launch reports over-capacity.
- Switch shared/independent mode with existing normal and cold cargo: no item is moved, duplicated, or lost.
- Load full stacks and partial stacks into refrigerated cargo; rejected remainder stays in its original holder/map position.
- Withdraw/unload cold cargo after either setting change.
- Save/load with cold cargo in both modes; stored contents and selected global settings remain consistent.
- Launch success within capacity and launch rejection above either applicable pool.
- Launch failure rollback, arrival restore, and destruction/emergency recovery retain all refrigerated items.
- Verify flight energy still includes refrigerated cargo physical mass.

## Progress

- [x] 2026-07-22: Confirmed current fixed 600 kg limit is module metadata and is independently enforced in load/transfer paths.
- [x] 2026-07-22: Defined one shuttle-wide pool and independent-mode default of 20 percent.
- [x] 2026-07-22: Milestone 1 completed: settings, migration defaults, responsive controls, and centralized read-only policy.
- [x] 2026-07-22: Milestone 2 completed: load admission, pending reservations, batch selection, authoritative load validation, and direct cold-transfer preflight use one whole-shuttle pool.
- [x] 2026-07-22: Milestone 3 completed: cargo snapshots, load/cargo display, flight quote, launch/readiness, caravan snapshots, SDK summaries, and bilingual text use the same policy.
- [x] 2026-07-24: Clarified battery, regulator, cargo locker, cargo logistics, and refrigerated cargo descriptions in Defs and both supported languages.
- [x] 2026-07-24: Reworked cargo-page presentation so the shuttle-wide refrigerated rule appears once above the bay list and each refrigerated card reports only its own stored mass.
- [x] 2026-07-24: Removed inline bilingual player text from the cargo-bay configuration path and localized two additional player-visible fallback messages found during the hardcoded-text audit.

## Surprises & Discoveries

- The current implementation applies both a per-refrigerated-module 600 kg limit and the ordinary launch-wide cargo capacity check, so the behavior is governed by two different capacity concepts.
- Flight-energy quoting and external SDK launch snapshots duplicated the old base-capacity check outside `ShuttleLaunchValidator`; both also needed to consume the centralized policy or independent cold capacity would still be rejected late in the launch flow.
- Refrigerated bay cards were rendering the shared shuttle-wide capacity as though every bay owned that full amount. The action target still needs the effective capacity for authoritative transfer validation, so display semantics had to be separated without changing command inputs.
- The cargo-bay configuration dialog used a language switch helper with inline Chinese and English strings. This bypassed keyed localization and made text auditing harder.

## Decision Log

- 2026-07-22: Independent capacity is calculated once from the shuttle's base cargo capacity, not once per refrigerated module. This prevents module-count-based capacity multiplication and matches the requested percentage-of-total model.
- 2026-07-22: Independent capacity is an additional admission pool, but refrigerated item mass remains real mass for energy and all physical cargo snapshots.
- 2026-07-22: Existing over-capacity contents are preserved. The system blocks new deposits and launch rather than mutating player cargo.
- 2026-07-22: The legacy 600 kg Def/record value remains serialized for compatibility but no longer controls gameplay admission or the player-facing refrigerated capacity display.
- 2026-07-22: Flight energy continues to use the full physical mass of refrigerated cargo in both modes; only capacity partitioning changes.
- 2026-07-24: Keep refrigerated bay `CapacityKg` in the UI action target because transfer preflight consumes it, but do not render it as a per-bay limit. Render one policy summary from the already-cached cargo projection instead.
- 2026-07-24: Keep technical diagnostics, stable identifiers, cache keys, and compatibility sentinels as code literals. Player-visible prose must use keyed localization; broader medical and refrigerated-transfer failure text requires its own bounded cleanup rather than a risky incidental rewrite.

## Outcome / Handoff

- Current state: implementation complete. Independent mode defaults to one cold pool equal to 20 percent of base cargo capacity; shared mode counts ordinary and refrigerated cargo together against base capacity.
- Verification: On 2026-07-24, Release/AnyCPU build passed with 0 warnings and 0 errors; content validation passed with 3327 English and 3327 ChineseSimplified keys and 0 failures. Diff hygiene was rerun after the final edits.
- Manual verification: the in-game matrix above remains to be run because RimWorld was not launched in this environment.
- Next step: in-game smoke test the two modes, ratio changes with existing cargo, multiple cold bays, partial stacks, and launch failure messaging.
