# Cargo Quantity Unload

## Purpose / Big Picture

Enable the existing cargo `Qty` action to unload a player-entered count from a loaded cargo stack. The visible behavior is a small V2 quantity dialog that submits through the existing cargo action router and command chain.

## Scope

- Add a V2 quantity input dialog for loaded cargo stacks.
- Wire the main cargo stack `Qty` button to the dialog.
- Update the quantity tooltip text to describe the now-available behavior.
- Add the new `.cs` file to the explicit project compile list.
- Rename the visible quantity unload action to `Eject by Count` / `按量弹出`.
- Fix load-cargo available row count layout so large counts are not clipped.

## Non-Goals

- Do not directly mutate cargo backends, `ThingOwner`, transporter contents, or `innerContainer`.
- Do not change cargo loading, refrigerated transfer, launch, rollback, or holder transfer behavior.
- Do not change the existing full unload button behavior.
- Do not change command Scribe labels, Def names, save fields, or balance values.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`

## Architecture Constraints

- UI writes must go through command/action routers.
- Cargo truth remains behind the cargo backend/controller boundary.
- The quantity dialog must call `ShuttleControlV2CargoActionRouter.UnloadStack(stack, count)`.
- Existing unload command execution and cargo backend drop semantics remain the only mutation path.

## Touched Files

- `Source/UI/V2/CargoPage/Dialog_ShuttleUnloadQuantityV2.cs`: new quantity input dialog.
- `Source/UI/V2/CargoPage/ShuttleCargoBayListDrawer.cs`: wire `Qty` button to the dialog.
- `Source/UI/V2/Dialog_ShuttleCargoBayContentsV2.cs`: keep the cargo bay detail action on the same quantity dialog path.
- `Source/UI/V2/ShuttleControlV2CargoActionRouter.cs`: update quantity tooltip.
- `Source/UI/V2/LoadCargo/Dialog_ShuttleLoadCargoV2.Rendering.cs`: give load count text its own preserved row width.
- `Source/CMC_Shuttle_Extension.csproj`: include the new dialog file.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add the All button text key.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add the All button text key.

## Migration / Save-Load Risk

No save/load risk. This task adds no persisted fields, Scribe keys, Def names, XML schema, holder records, runtime buckets, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add the quantity dialog with digit-only input, clamping, All/Cancel/Unload buttons, and safe null handling.
- Verification: Build compiles.

### Milestone 2

- Action: Wire the main cargo stack count button to open the dialog and update tooltip text.
- Verification: Build compiles and `git diff --check` passes.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

- Load a stack of ordinary cargo.
- Click `Qty`, enter `1`, unload, confirm only one item drops.
- Click `Qty`, enter a number greater than the stack count, confirm it clamps to stack count.
- Click `Qty`, clear the input, unload, confirm it safely unloads one item.
- Click `Qty`, click All, unload, confirm the stack unloads through the same existing full unload path semantics.
- In the cargo bay detail dialog, click `Eject by Count`, enter a count, and confirm the same command path unloads only that count.
- Confirm the existing `X` full unload button still unloads the whole stack.
- Confirm refrigerated cargo transfer buttons are unchanged.
- Confirm no item duplication or loss.
- Open load cargo and confirm counts like `x0 / 1000`, `x100 / 1000`, and `x9999 / 12000` are visible in available rows.

## Progress

- [x] Add quantity dialog.
- [x] Wire main cargo `Qty` button.
- [x] Rename visible quantity action labels.
- [x] Fix load cargo count clipping.
- [x] Add maintenance comments for the quantity unload command boundary and load-count layout.
- [x] Centralize related cargo count labels and confirm/tooltip text in translation keys.
- [x] Validate build and diff.

## Surprises & Discoveries

- The cargo action router and backend already carried a `count` parameter through to `VanillaTransporterAdapter`; this task only needed to expose the existing path from the main cargo stack list.
- The Chinese Keyed file is sensitive to console encoding, so the new `All` label uses XML numeric entities to avoid introducing mojibake.
- The initial dialog count should be conservative. Defaulting to the full stack made the quantity action too close to the existing full unload button.
- The visible load count was clipped because the available-row text area used `rect.width - 320f`, leaving too little width once the right-side status and action buttons were reserved.
- Content validation still reports four pre-existing English duplicate launch keys outside this task; XML parsing itself passes.
- Global `%0`/`%1`/`%2`/`%3` searches returned no matches in source or keyed language XML; the project is already using `{0}`-style translation placeholders.

## Decision Log

- Use the existing `ShuttleControlV2CargoActionRouter.UnloadStack(stack, count)` command chain instead of accessing cargo containers from UI.
- Keep the existing `X` full unload behavior unchanged; only the `Qty` button now opens the quantity dialog.
- Add a small `CT_Shuttle_Cargo_Action_All` localization key rather than using `Unload all`, because the dialog button fills the input field and does not unload immediately.
- Default the quantity field to `1`, auto-focus that field on open, and only let Enter submit while the field is focused.
- Reject `CanUnloadStack(stack, count)` calls where `count` exceeds the stack snapshot count before creating a cargo unload command.
- Use new `CT_Shuttle_Cargo_Action_EjectByCount` / `CT_Shuttle_Cargo_Action_EjectByCountShort` keys instead of reusing the old `Qty` label.
- Keep load cargo count text in its own rect and only draw unit/total mass text when there is leftover width.
- Add comments only where they explain command-boundary safety, user-input edge cases, or the large-count layout constraint.
- Use `CT_Shuttle_Cargo_CountFormat`, `CT_Shuttle_Cargo_StackCountFormat`, and `CT_Shuttle_Cargo_StackMassFormat` for the related cargo UI counts instead of local `x... / ...` string assembly.

## Outcome / Handoff

- Current state: Implemented.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors after the text-format cleanup. `git diff --check` passed; Git reported existing LF/CRLF normalization warnings. `tools\Test-ShuttleModContent.ps1` passed XML/Def/texture/runtime asset checks but failed on four existing English duplicate launch keys.
- Handoff: Main cargo list `Count` / `按量` and the cargo bay detail `Eject by Count` / `按量弹出` action now open `Dialog_ShuttleUnloadQuantityV2`; submitting calls `cargoActions.UnloadStack(stack, count)` and then the existing `UnloadLoadedCargoEntryCommand` / cargo backend drop path. Load cargo available rows now reserve the count text separately from the optional mass text.
