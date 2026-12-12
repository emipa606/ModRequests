# PR-UI-BOUNDARY-01 Core-to-V3 Window Opening Boundary Cleanup

## Goal

Move V3 control-window and quick-action modal creation out of Core host classes.
Core may request shuttle UI entry points, but it must not directly reference or
instantiate V3 dialogs, V3 modal launchers, V3 cargo/crew UI actions, or V3 page
identity.

## Scope

- Move `IShuttleControlBootAnimationPort` to `Source/Presentation`.
- Move `ShuttleControlV3SystemUpdateUtility` to neutral
  `ShuttleControlSystemUpdateUtility` in `Source/Presentation`.
- Add root UI-owned `ShuttleControlUIOpener` for control-window and quick-action
  modal opening.
- Move `ShuttleQuickActionGizmoProvider` to root UI namespace.
- Keep runtime, command, cargo, launch, holder transfer, save/load, read-model,
  and UI layout behavior unchanged.

## Progress

- [x] Audited Core references to `UI.V3`, V3 dialogs, V3 modal launchers, V3
  cargo/crew actions, V3 page id, and V3 boot utility.
- [x] Moved boot animation port and system update utility to Presentation.
- [x] Added `ShuttleControlUIOpener` as the UI-owned opening facade.
- [x] Replaced Core window/modal construction with opener calls.
- [x] Moved quick-action gizmo provider from `UI.V3.Shell.Gizmos` to root UI.
- [x] Updated explicit `.csproj` compile includes.

## Decision Log

- `ShuttleControlUIOpener` is intentionally narrow. It owns only window/modal
  opening, existing-window lookup, closing, and failure reporting.
- Core still owns critical-damage rejection and controller/profile preparation
  before asking the UI layer to open a surface.
- The quick-action gizmo provider remains root UI-owned and may use the V3 icon
  registry internally until a later neutral icon cleanup.
- V3 page identity remains V3-owned; Core uses dedicated opener methods for
  main and cargo page entry instead of taking a page enum.

## Verification

- Core V3 concrete opening grep passed with zero hits:
  `Dialog_ShuttleControlV3`, V3 modal launchers, V3 cargo UI actions,
  `FindOpenControlDialogV3ForHost`, `OpenControlUIV3`, and
  `ReportV3ControlUIUnavailable` no longer appear under `Source/Core`.
- Core namespace grep passed with zero `UI.V3` hits under `Source/Core`.
- Core old-system-update grep passed with zero
  `ShuttleControlV3SystemUpdateUtility` hits under `Source/Core`.
- Project include grep passed with zero old V3 boot/gizmo compile include hits.
- Remaining V3 dialog/modal constructor hits are UI-owned only:
  `Source/UI/ShuttleControlUIOpener.cs`,
  `Source/UI/V3/Shell/Composition/ShuttleControlV3DialogComposition.cs`, and
  `Source/UI/V3/Shell/ModalLaunchers/ShuttleControlV3ModalComposition.cs`.
- `git diff --check` passed; it reported existing LF-to-CRLF working-copy
  warnings only.
- Release build passed with 0 warnings and 0 errors.
- Manual RimWorld smoke: not run / deferred.

## Outcome

PR-UI-BOUNDARY-01 is complete. Core now asks the root UI opener for control
window/page/modal entry points and no longer directly references V3 concrete
window, modal launcher, cargo action, crew unload launcher, or page-id types.
