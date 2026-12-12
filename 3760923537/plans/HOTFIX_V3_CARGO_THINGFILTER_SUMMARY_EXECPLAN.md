# HOTFIX-V3-CARGO-THINGFILTER-SUMMARY

## Purpose / Big Picture

Fix the confirmed V3 Cargo page freeze path where building the cargo bay display model calls `ThingFilter.Summary`. In a large mod environment this summary construction can become extremely expensive or hang during Cargo page open/refresh. The expected result is that the normal V3 Cargo page uses lightweight localized summary text while preserving existing cargo state, filters, commands, and configuration dialogs.

## Scope

- Remove `ThingFilter.Summary` from the V3 Cargo bay display-model open/projection path.
- Use lightweight localized summaries for normal cargo and refrigerated cargo filter status.
- Restore the diagnostic summary/copy flags to default-off values.
- Keep the already-added diagnostic switches available for future local bisecting.
- Build and run static checks for the UI-only change.

## Non-Goals

- Do not change cargo backend behavior.
- Do not change cargo region admission, load, unload, withdraw, deposit, rollback, recovery, or holder transfer behavior.
- Do not change `CargoTransferFilter.cs`.
- Do not change `TransporterUtility.AllSendableItems` or candidate scan semantics.
- Do not change save/load, Scribe labels, persisted cargo state, or migration behavior.
- Do not change External SDK cargo APIs or ASF compatibility.
- Do not redesign the V3 Cargo layout or configuration dialogs.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/DIAGNOSTIC_V3_CARGO_OPEN_PATH_BISECT_EXECPLAN.md`

## Architecture Constraints

- UI reads continue through existing read models and snapshots.
- UI writes continue through existing action/command services.
- Cargo truth stays behind the cargo backend/controller boundary.
- The fix must not mutate `AssemblyState`, `ShuttleProfile`, `RuntimeState`, transporter holders, or durable cargo state.
- Existing filter copies used for configuration dialogs remain display/action model data only.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: replace `ThingFilter.Summary` display text with lightweight localized summaries.
- `Source/UI/ShuttleControl/Diagnostics/ShuttleCargoOpenPathDiagnosticFlags.cs`: restore diagnostic flags to default-off values.
- `plans/HOTFIX_V3_CARGO_THINGFILTER_SUMMARY_EXECPLAN.md`: execution record for this repair.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output if validation succeeds.

## Migration / Save-Load Risk

No save/load risk. This task adds no Scribe labels, persisted fields, Def names, XML keys, holder records, runtime state buckets, world object data, skyfaller payload data, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1: Lightweight Cargo Filter Summaries

- Action: replace V3 Cargo bay `ThingFilter.Summary` reads with localized summary keys.
- Intended behavior: normal bays show a cheap configured/unavailable label; refrigerated bays show default/custom based on the existing snapshot flag.
- Prohibited changes: no backend filter matching, cargo admission, or command changes.
- Verification: static search confirms `V3CargoBayModelBuilder` no longer reads `filter.Summary`.

### Milestone 2: Diagnostic Flag Reset

- Action: set all V3 Cargo open-path diagnostic flags back to `false`.
- Intended behavior: normal Release build no longer depends on a diagnostic bypass.
- Prohibited changes: no settings UI or persisted diagnostic state.
- Verification: static search confirms no diagnostic flag is left `true`.

### Milestone 3: Build And Static Validation

- Action: run Release build, whitespace check, and scoped static greps.
- Intended behavior: code compiles and no cargo backend/holder/save-load paths were touched by the repair.
- Verification: record command results below.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
rg "filter\.Summary|\.Summary" Source\UI\ShuttleControl\Pages\Cargo\V3CargoBayModelBuilder.cs
```

```powershell
rg "CargoPageSkeletonOnly = true|CargoPageSkipBayFilterSummaryAndCopy = true|CargoPageSkipBayFilterSummary = true|CargoPageSkipBayFilterCopy = true|LoadCargoUseStubReadModel = true|LoadCargoSkipSummaryPanel = true" Source\UI\ShuttleControl\Diagnostics\ShuttleCargoOpenPathDiagnosticFlags.cs
```

```powershell
rg "TransporterUtility\.AllSendableItems|CargoTransferFilter" Source\UI
```

```powershell
rg "Scribe_|Scribe\." Source\UI\ShuttleControl
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended in-game confirmation:

- Open the V3 Cargo page in the large-mod environment with all diagnostic flags false.
- Confirm the page opens without freezing.
- Open normal bay config and refrigerated bay config, if present, to confirm filters are still editable.
- Confirm Load Cargo still opens, using the previously passing test path.

## Progress

- [x] 2026-06-15: Created repair ExecPlan after diagnostic bisect confirmed `ThingFilter.Summary` as the freeze trigger.
- [x] 2026-06-15: Replaced V3 Cargo bay `ThingFilter.Summary` usage with lightweight localized summaries.
- [x] 2026-06-15: Restored diagnostic flags to default-off values.
- [x] 2026-06-15: Ran Release build and static verification.

## Surprises & Discoveries

- Normal cargo region read models do not carry a custom/default filter marker; refrigerated cargo snapshots already carry `HasCustomAutoTransferFilter`.
- The scoped diff includes earlier uncommitted V3 Cargo performance changes in the same file, so the repair was verified against current working tree content rather than assuming a clean baseline.

## Decision Log

- 2026-06-15: Keep the repair UI-only because the passing summary-skip diagnostic isolated the freeze to display summary generation, not cargo truth or transfer behavior.
- 2026-06-15: Avoid adding a new persisted custom/default marker for normal cargo regions; this fix should not introduce save/load or state migration risk.
- 2026-06-15: Keep `CopyAllowancesFrom` in the display/action model for now because the in-game bisect showed copy-only skip still froze when `ThingFilter.Summary` remained active, while summary-only skip passed with copying enabled.

## Outcome / Handoff

- Current state: implemented. V3 Cargo bay display models no longer read `ThingFilter.Summary`; normal cargo bays now show a lightweight configured/unavailable summary, and refrigerated bays show default/custom using the existing snapshot flag.
- Diagnostic state: all `ShuttleCargoOpenPathDiagnosticFlags` values are back to `false`.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Verification: `git diff --check` passed; Git only reported existing LF-to-CRLF working-copy warnings.
- Verification: `rg "filter\.Summary|\.Summary" Source\UI\ShuttleControl\Pages\Cargo\V3CargoBayModelBuilder.cs` returned no matches.
- Verification: `rg "CargoPageSkeletonOnly = true|CargoPageSkipBayFilterSummaryAndCopy = true|CargoPageSkipBayFilterSummary = true|CargoPageSkipBayFilterCopy = true|LoadCargoUseStubReadModel = true|LoadCargoSkipSummaryPanel = true" Source\UI\ShuttleControl\Diagnostics\ShuttleCargoOpenPathDiagnosticFlags.cs` returned no matches.
- Verification: `rg "TransporterUtility\.AllSendableItems|CargoTransferFilter" Source\UI` returned no matches.
- Verification: `rg "Scribe_|Scribe\." Source\UI\ShuttleControl` returned no matches.
- Explicitly not changed: cargo backend, cargo transfer rules, holder/launch transfer, save/load, External SDK cargo, and Load Cargo candidate scanning.
- Next step: in-game confirmation with all diagnostic flags false.
