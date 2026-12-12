# HC1.2 V2 Metadata Style Cleanup ExecPlan

## Goal

Consolidate low-risk V2 UI hardcoding around theme colors and iconKey metadata
without changing gameplay, save fields, defNames, XML behavior, or layout flow.

## Constraints

- Do not rename defNames or Scribe keys.
- Do not change gameplay tuning or runtime behavior.
- Do not rewrite V2 page layout.
- Do not migrate broad `T(...)` calls in this batch.
- Keep icon registry resources unchanged.
- Run build and content validation after changes.

## Progress

- 2026-05-11: Started HC1.2 cleanup. Identified selection-dialog colors,
  settings card colors, V2 action-row colors, and duplicated module/segment
  iconKey inference in MainPage and AssemblyActionRouter as the low-risk targets.
- 2026-05-11: Added shared V2 icon key constants and metadata utility for
  module/segment icon inference.
- 2026-05-11: Routed MainPage and AssemblyActionRouter icon selection through
  the shared metadata utility.
- 2026-05-11: Moved reusable selection-dialog, settings-card, disabled button,
  status-badge, icon-fallback, and action-row colors into
  `ShuttleControlV2Style`.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 0 failures.
- Checked V2 iconKey string usage after cleanup; common page/router usages now
  route through shared constants/helper, while `ShuttleControlV2IconRegistry`
  retains the canonical resource mapping.

## Decision Log

- Icon keys should stay stable strings, but call sites should reference shared
  V2 metadata helpers/constants instead of repeating inference switches.
- Local one-off colors may remain when they are tied to a specific visualization
  detail rather than a reusable V2 theme token.
- The icon registry is allowed to retain literal case labels because it is the
  resource-binding table for those stable keys.
- Existing defName checks were moved, not renamed, to avoid changing install
  or display behavior.

## Outcome

- HC1.2 cleanup completed. No gameplay behavior, save fields, defName
  identities, or XML behavior were intentionally changed.
