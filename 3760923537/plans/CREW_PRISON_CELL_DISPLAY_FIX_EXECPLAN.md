# Crew Prison Cell Display Fix ExecPlan

## Purpose / Big Picture

Fix the Crew page so its Brig status and roster reflect the existing Prison Cell read model. An installed Prison Cell must show aggregate occupancy/capacity, held prisoners must appear as Prison Cell cards, and prisoners loaded in ordinary cargo must remain identified with their actual cargo holder rather than being presented as Brig occupants.

## Scope

- Replace the hard-coded Crew header Brig `Not installed` chip with values derived from `ShuttleControlReadModel.PrisonCell`.
- Map `ShuttlePawnPresenceKind.PrisonCellOccupant` into a dedicated Crew card source.
- Include held Prison Cell occupants in the legacy read-model fallback path.
- Keep prisoner identity separate from holder/compartment identity for cargo-loaded pawns.
- Add synchronized English and Simplified Chinese display/tooltip text where existing keys are insufficient.
- Validate null, absent, empty, partially occupied, full, and aggregate multi-module capacity display through static checks and build validation.

## Non-Goals

- No guest or visitor Medical Bay admission changes.
- No compartment reassignment or holder-to-holder transfer work.
- No Prison Cell admission, eject, feed, tend, holder, launch, rollback, or restore behavior changes.
- No new Crew-page Prison Cell command or action routing.
- No AssemblyState, RuntimeState, profile contribution, save schema, Def, module capacity, or balance changes.
- No refactor of unrelated Crew page UI or Prison Cell page UI.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/SHUTTLE_CREW_PAGE_PHASE50_EXECPLAN.md`
- `plans/SHUTTLE_CREW_PAGE_PHASE50B_EXECPLAN.md`
- `plans/SHUTTLE_PRISON_CELL_PAGE_PHASE51_EXECPLAN.md`

## Architecture Constraints

- Crew UI reads only from `ShuttleControlReadModel`, pawn-presence snapshots, and dynamic-status snapshots.
- UI code must not scan or mutate holders, topology, profile, runtime state, or RimWorld pawn guest state.
- Prison Cell occupancy remains owned by the existing Prison Cell backend and read-model builder.
- A dedicated source kind is display identity only and must fail closed in existing Crew remove/unload command routing.
- Cargo-loaded prisoner status may affect pawn classification/activity, but never determines holder/compartment identity.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Crew/V3CrewHeader.cs`: derive Brig status chip from the Prison Cell read model.
- `Source/UI/ShuttleControl/Pages/Crew/V3CrewReadModel.cs`: add the dedicated Prison Cell card source kind.
- `Source/UI/ShuttleControl/Pages/Crew/V3CrewReadModelBuilder.cs`: map and fallback-build held prisoner cards with existing de-duplication.
- `Source/UI/ShuttleControl/Pages/Crew/V3CrewCardModelBuilder.cs`: construct Prison Cell occupant cards and keep cargo compartment identity accurate.
- `Source/UI/ShuttleControl/Pages/Crew/V3CrewClassificationFormatter.cs`: provide the Prison Cell compartment fallback.
- `Source/UI/ShuttleControl/Pages/Crew/V3CrewVisuals.cs`: give Prison Cell compartment badges an explicit visual classification.
- `Source/UI/ShuttleControl/Pages/Crew/V3CrewActionPanel.cs`: provide an accurate fail-closed tooltip for Prison Cell cards.
- `Source/UI/ShuttleControl/Shell/ShuttleUIReadModelHub.cs`: include Prison Cell occupants in Crew dynamic status snapshots.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: Crew Brig display tooltips.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: synchronized Crew Brig display tooltips.

No new C# source file is planned, so the old-style project compile list does not need to change.

## Migration / Save-Load Risk

No save/load risk. This task changes no Scribe label, persisted field, Def name, XML Def, holder record, runtime bucket, world object payload, skyfaller payload, or migration behavior. Localization keys are presentation-only.

## Implementation Plan / Milestones

### Milestone 1: Header truth

- Action: read `HasPrisonCell`, `PrisonerCount`, `PrisonerSlots`, and `FreePrisonerSlots`; display `Not installed` or `count / capacity`, with explicit installed/occupied/full tooltips and colors.
- Prohibited: topology/profile inspection from UI or backend changes.
- Verification: source assertions for absent, installed, partial, full, aggregate capacity, and null guards.

### Milestone 2: Prison Cell roster cards

- Action: add a dedicated source kind and card builder for `ShuttleHeldPrisonerReadModel`; connect presence and fallback paths; retain shared pawn de-duplication.
- Prohibited: new eject/admit/transfer commands and holder reads.
- Verification: source assertions for presence mapping, fallback mapping, source-kind separation, and fail-closed action routing.

### Milestone 3: Cargo prisoner holder accuracy

- Action: keep prisoner identity/activity but always label ordinary loaded cargo with the cargo/cockpit holder presentation used by the existing cargo source.
- Prohibited: infer Brig occupancy from `Pawn.IsPrisonerOfColony`.
- Verification: source assertion and build validation.

### Milestone 4: Localization and release-level validation

- Action: synchronize English and Simplified Chinese keys, update this plan, and run repository validations.
- Verification: XML/content validation, Release build, and diff hygiene.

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

Targeted static assertions will additionally verify that:

- the header no longer hard-codes the Brig as unavailable;
- the Prison Cell source kind is mapped from pawn presence and fallback read models;
- cargo activity no longer changes cargo compartment identity to Brig;
- Prison Cell cards are not treated as loaded cargo or habitat cards by Crew unload selection/action routing;
- English and Simplified Chinese localization keys remain synchronized.

## Manual Test Matrix

No holder/cargo/launch behavior is changed, but RimWorld Dev Mode presentation checks are recommended:

- No Prison Cell module: Crew header shows `Not installed`; no Brig cards.
- One module, empty: header shows `0 / 8`.
- One module, partial: header shows `3 / 8`; exactly three held prisoner cards.
- One module, full: header shows `8 / 8` and full-state presentation.
- Multiple modules: aggregate capacity such as `5 / 16` is shown.
- Save and reload with prisoners held: the same aggregate status/cards reappear without duplicates.
- Module replacement/removal under existing backend guards: Crew reflects the resulting read model.
- A prisoner in ordinary cargo: identity remains Prisoner, compartment remains cargo/cockpit, never Brig.
- A Prison Cell occupant also present in another candidate/read-model role: only one Crew card appears.
- Colonist cargo, Habitat occupant, Medical patient, and charging mech cards remain unchanged.
- Unknown or incomplete presence records are ignored safely.
- Prison Cell card details show available needs/health information and do not expose a false unload action.
- Null/missing Prison Cell read model fails safely to `Not installed`.
- Full/empty/partial tooltips match the displayed values.
- Open/close/reopen Crew after an occupancy change: status and cards refresh from the existing read-model lifecycle.

RimWorld cannot be assumed runnable in this environment; manual results must not be reported unless actually performed.

## Progress

- [x] Re-audited the Def/profile/read-model/pawn-presence/Crew UI data path.
- [x] Confirmed the Crew header hard-code, missing presence mapping, and cargo-prisoner compartment inference.
- [x] Implemented header truth.
- [x] Implemented Prison Cell roster cards and source-kind handling.
- [x] Corrected cargo prisoner compartment presentation.
- [x] Synchronized localization.
- [x] Ran static assertions, Release build, content validation, and diff hygiene.

## Surprises & Discoveries

- The backend and `ShuttlePrisonCellReadModelBuilder` already expose correct aggregate installation, capacity, count, and free-slot values; no cache or migration change is required for this display fix.
- `ShuttlePawnPresenceBuilder` already emits `PrisonCellOccupant`, but the Crew builder currently drops that kind.
- Cargo card activity logic currently uses prisoner status to rewrite the compartment to Brig even though the source snapshot is ordinary cargo.
- Pawn presence records are ordered Cargo, Habitat, Medical, Mech Charger, then Prison Cell; Crew de-duplication preserves the first actual occupant source it can render. Prison Cell occupant records precede Prison Cell candidate/worker roles.

## Decision Log

- Use a dedicated `PrisonCell` card source kind so holder identity remains explicit and existing action routing fails closed.
- Do not wire Prison Cell eject into the Crew page; the requested scope is display-only and the Prison Cell page remains the command surface.
- Use the existing aggregate Prison Cell read model instead of inspecting module instances or holders in the Crew UI.
- Keep existing Prison Cell eject/admit actions on the Prison Cell page. Crew cards fail closed and explain where ejection is available.

## Verification

- PASS: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` completed with 0 warnings and 0 errors after final source changes; `Assemblies/CeleTech_Shuttle.dll` was refreshed.
- PASS: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` parsed 167 XML files, found no duplicate English or Simplified Chinese keyed entries, validated required Windows/macOS shader bundles, and completed with 0 failures.
- PASS: targeted static assertions verified all four Prison Cell header fields, null/absence guards, presence/fallback card mapping, dedicated source identity, Cargo compartment identity, fail-closed Crew action and batch-unload routing, and the six new English/Chinese keys.
- PASS: `git diff --check` reported no whitespace errors. Existing line-ending conversion warnings in the dirty worktree remain informational.
- NOT RUN: RimWorld/Unity runtime UI scenarios. This environment was not used to launch the game, so the manual matrix remains player/Dev Mode verification.

## Outcome / Handoff

The Crew page now reads aggregate Prison Cell installation/capacity/occupancy truth, shows held prisoners as dedicated Brig cards, and keeps ordinary Cargo prisoners in the Loaded cargo compartment. Existing Prison Cell backend, commands, holder transfer, launch/restore, profile contribution, save/load, and module balance remain unchanged. Release build and static/content validations pass; the remaining risk is runtime layout/refresh behavior, which requires RimWorld Dev Mode or player testing.
