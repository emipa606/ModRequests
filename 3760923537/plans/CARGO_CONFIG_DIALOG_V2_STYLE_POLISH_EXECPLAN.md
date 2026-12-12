# Cargo Config Dialog V2 Style Polish

## Purpose / Big Picture

Adapt the V3 cargo bay config dialog to the V2 visual pattern while keeping the current V3 command/read-model boundary. The user-visible outcome is a cargo config window that matches the V2 framed panel style without turning the dialog class into a large all-purpose UI class.

## Scope

- Restyle `Dialog_ShuttleCargoBayConfigV3` to use V2-like title, basic info, filter summary, editor, and footer button sections.
- Extract reusable drawing helpers for the V2-style cargo config chrome.
- Keep cargo config apply/reset behavior inside the dialog and command actions.
- Check for avoidable per-frame UI overhead.
- Align the cargo logistics panel's visual density and icons with the V2 reference and the current main page frameless icon/module-row style.

## Non-Goals

- No cargo backend changes.
- No cargo transfer, holder transfer, launch, rollback, or recovery changes.
- No save/load schema changes.
- No broad cargo page redesign beyond the config dialog.
- No command routing changes.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Historical V2 reference: commit `65e74ff`, `Source/UI/V2/Dialog_ShuttleCargoBayConfigV2.cs`, used only for visual reference.

## Architecture Constraints

- UI writes must continue through `IShuttleCargoBayUIActions` and command targets.
- Cargo truth stays behind the cargo backend/controller boundary.
- The dialog may edit only local working copies until Apply.
- Runtime/profile/assembly state boundaries are untouched.

## Touched Files

- `Source/UI/ShuttleControl/Shared/Dialog_ShuttleCargoBayConfigV3.cs`: dialog layout, working copy, apply/reset flow.
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigDialogChrome.cs`: extracted V2-style drawing helpers and feedback button wrapper.
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigDialogDrawer.cs`: title, basic info, filter summary, layout, and footer button drawing.
- `Source/UI/ShuttleControl/Shared/V3CargoBayConfigEditorDrawer.cs`: normal/refrigerated config editor controls and local working-copy edits.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsPanel.cs`: V2/main-page-style logistics panel rows and frameless icons.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoPanelDrawer.cs`: cargo-local frameless icon drawing helper mirroring the main page helper.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile include for the helper.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output.

## Migration / Save-Load Risk

No save/load risk. No Scribe labels, persisted fields, Def names, runtime state buckets, holder records, or world payload data are changed.

## Implementation Plan / Milestones

1. Restyle the dialog using existing V3 dialog style primitives.
   - Verification: Release build compiles.
2. Extract pure drawing helpers to keep the dialog class focused.
   - Verification: class responsibilities are separated and no cargo command flow changes.
3. Review per-frame overhead.
   - Verification: avoid LINQ, database scans, reflection, and repeated command checks in draw paths.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -c Release
```

Content validation is not required for this UI-only C# dialog change.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Compared current V3 dialog with the V2 visual reference.
- [x] Applied first-pass V2-style layout to the V3 dialog.
- [x] Extract chrome/drawing helper to avoid a large dialog class.
- [x] Split editor drawing from the top-level dialog drawer.
- [x] Run verification after extraction.
- [x] Compared `3ab8862 after_bug_fixed` logistics panel implementations.
- [x] Adjusted cargo logistics rows and icons toward the V2 no-frame reference.
- [x] Rechecked the user's screenshot against the main page module-row style.
- [x] Aligned cargo logistics header/connection icon sizes and row chrome with the main page frameless icon/module-row pattern.

## Surprises & Discoveries

- The current V3 dialog used explicit Apply behavior, while the V2 tooltip text implied close-to-save behavior. This task keeps the safer explicit Apply behavior.
- The first restyle pass left too much drawing code in `Dialog_ShuttleCargoBayConfigV3`; it was split into drawer/helper classes to avoid a large window class.
- New source files use ASCII-safe `\u` string escapes for Chinese fallback labels.
- Commit `3ab8862` contains both V2 and V3 logistics panels. The V3 file still used framed `panel.DrawIcon`; the no-frame visual memory matches the V2 cargo logistics drawer in that commit.
- The user's latest screenshot matches the main page frameless icon path more closely than the older V3 cargo `DrawIcon` path. The main helper draws existing textures in white at `1.08f` scale and uses fallback/status color only when the icon texture is missing.

## Decision Log

- Use the historical V2 file only as visual reference, not as an implementation entry point.
- Keep the dialog's behavior explicit Apply/Reset/Close to avoid silently changing save semantics.
- Keep command/action state in the dialog; extracted drawers only mutate the local working copy.
- Keep draw-path checks cheap: no LINQ, reflection, `DefDatabase` scans, or filter-equivalence scans during ordinary repaint.
- Add a cargo-local frameless icon helper mirroring the main page behavior instead of introducing a new shared superclass or creating cross-page coupling.
- Keep logistics connection row chrome close to the main page module row: dark installed/missing backgrounds, left status rail, hover-sensitive border, and frameless icons.

## Outcome / Handoff

Implemented. The V3 cargo bay config dialog now uses the V2-style framed title, basic info panel, filter summary panel, editor panel, and footer buttons. The window class is limited to lifecycle, working-copy reset, and apply/close behavior; drawing is split across focused drawer/chrome helpers. The cargo logistics panel was also adjusted to match the user's screenshot and main page style: larger frameless header/row icons, no separate power/plus symbol column, and main-page-like module-row chrome.

Verification:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -c Release` passed with 0 warnings and 0 errors.
- `git diff --check` passed; Git reported only LF-to-CRLF working-copy warnings.

Remaining risk: visual fit still needs in-game inspection at the target UI scale, especially the vanilla `ThingFilterUI` area.
