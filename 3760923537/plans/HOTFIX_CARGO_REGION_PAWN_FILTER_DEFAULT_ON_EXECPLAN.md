# HOTFIX-CARGO-REGION-PAWN-FILTER-DEFAULT-ON

## Purpose / Big Picture

Hide the normal cargo bay pawn-category toggles (`Allow humans`, `Allow animals`, `Allow mechanoids`) and make those categories behave as always enabled. These options are confusing in the V3 cargo config panel and should not silently block pawn loading, especially after the controls are hidden.

## Scope

- Hide the normal cargo bay pawn-category option card in the V3 Cargo Bay Config dialog.
- Force normal cargo bay config action targets to treat human, animal, and mech pawn categories as allowed.
- Make normal cargo region pawn admission ignore old persisted `allowHumans`, `allowAnimals`, and `allowMechs` false values.
- Keep item `ThingFilter` editing unchanged.

## Non-Goals

- Do not change item filter behavior.
- Do not change refrigerated cargo auto-transfer filtering.
- Do not change load/unload/withdraw/deposit transaction behavior.
- Do not change holder transfer, launch transfer, rollback, recovery, or save/load schema.
- Do not remove existing persisted fields or Scribe labels.
- Do not change External SDK cargo APIs.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`

## Architecture Constraints

- UI writes continue through existing action/command services.
- Cargo truth stays behind the cargo region config/backend boundary.
- Existing save data remains readable; this task must not introduce migration labels or remove fields.
- Hidden controls must not leave old persisted false values as invisible behavior.

## Touched Files

- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigEditorDrawer.cs`: remove the visible normal bay pawn-category option card.
- `Source/UI/Common/Actions/Cargo/ShuttleCargoBayConfigActionTarget.cs`: normalize normal bay action targets/copies to all pawn categories allowed.
- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBayConfigV3.cs`: reset and dirty-check normal bay configs using all pawn categories allowed.
- `Source/UI/ShuttleControl/Actions/Cargo/ShuttleCargoBayUIActions.cs`: submit normal bay region config with all pawn categories allowed.
- `Source/AssemblyState/ShuttleCargoRegionConfigState.cs`: make normal cargo region pawn admission always allow pawns, ignoring old persisted false values.
- `plans/HOTFIX_CARGO_REGION_PAWN_FILTER_DEFAULT_ON_EXECPLAN.md`: execution record.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output if validation succeeds.

## Migration / Save-Load Risk

No schema migration risk. Existing `allowHumans`, `allowAnimals`, and `allowMechs` Scribe fields remain in place for compatibility, but normal cargo region pawn admission no longer uses false values to reject pawns.

## Implementation Plan / Milestones

### Milestone 1: Hide V3 Controls

- Action: remove the normal bay pawn filter card from the V3 config drawer.
- Verification: static grep confirms `DrawPawnFilterFlags` is no longer present or called.

### Milestone 2: Normalize UI Submit Values

- Action: ensure normal bay config action targets, resets, dirty checks, and submissions use all pawn categories allowed.
- Verification: build and static review confirm normal cargo region updates submit `true, true, true`.

### Milestone 3: Ignore Old Persisted False Values

- Action: make normal cargo region pawn admission always return true for pawns.
- Verification: static review confirms old persisted `AllowHumans`, `AllowAnimals`, and `AllowMechs` cannot invisibly reject pawns.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
rg "DrawPawnFilterFlags|CT_Shuttle_UI_AllowHumans|CT_Shuttle_UI_AllowAnimals|CT_Shuttle_UI_AllowMechanoids" Source\UI\ShuttleControl\Shared Source\UI\Common\Actions\Cargo
```

## Manual Test Matrix

Recommended in-game confirmation:

- Open a normal V3 Cargo bay config dialog and confirm the three pawn-category options are gone.
- Save an item filter change and confirm no error.
- Confirm humans, animals, and mechanoids remain loadable/assignable through normal cargo behavior.
- Open a refrigerated cargo config dialog and confirm its auto-transfer controls are unchanged.

## Progress

- [x] 2026-06-15: Created ExecPlan for hiding normal cargo bay pawn-category options.
- [x] 2026-06-15: Hid V3 normal bay pawn filter controls.
- [x] 2026-06-15: Normalized UI/action submission to all pawn categories allowed.
- [x] 2026-06-15: Made region pawn admission ignore old persisted false values.
- [x] 2026-06-15: Ran build and static verification.

## Surprises & Discoveries

- The three pawn-category toggles were only drawn by the normal bay config editor, but the underlying persisted fields could still affect cargo region pawn admission if left unchanged.

## Decision Log

- 2026-06-15: Treat this as more than UI hiding because old persisted false values would otherwise become invisible behavior.
- 2026-06-15: Keep the old Scribe fields and command constructor parameters for compatibility, but normalize normal cargo region behavior to all pawn categories allowed.

## Outcome / Handoff

- Current state: implemented. The V3 normal cargo bay config dialog no longer displays the human/animal/mechanoid category options.
- Behavior: normal cargo region pawn admission now allows any non-null pawn, so old persisted false values cannot silently block pawn loading after the UI is hidden.
- Behavior: normal cargo region snapshots and config submissions normalize the three pawn-category flags to `true`.
- Unchanged: item filter editing, refrigerated cargo auto-transfer filtering, cargo transfer transactions, holder/launch transfer, rollback/recovery, save/load schema, and External SDK cargo APIs.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- Verification: `git diff --check` passed; Git only reported existing LF-to-CRLF working-copy warnings.
- Verification: `rg "DrawPawnFilterFlags|CT_Shuttle_UI_AllowHumans|CT_Shuttle_UI_AllowAnimals|CT_Shuttle_UI_AllowMechanoids" Source\UI\ShuttleControl\Shared Source\UI\Common\Actions\Cargo` returned no matches.
- Next step: in-game confirmation by opening a normal cargo bay config dialog and checking that only name/item filter controls remain.
