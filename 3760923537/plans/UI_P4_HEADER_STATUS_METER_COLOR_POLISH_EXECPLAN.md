# UI-P4 Header Status Meter Color Polish ExecPlan

## Goal

Polish the V2 header status meter colors for Power, Shield, and Armor without
changing ratio calculations, tooltips, layout, runtime behavior, save fields, or
gameplay.

## Constraints

- Only change UI fill/accent colors and style constants.
- Do not change power, shield, armor, cargo, or battery ratio calculations.
- Do not change header layout, action buttons, body panels, runtime systems, or
  gameplay.
- Keep Settings header colors consistent with the other V2 pages.

## Progress

- 2026-05-11: Added dedicated header meter colors to `ShuttleControlV2Style`.
- 2026-05-11: Updated compact HUD frame meters to use the supplied fill color
  instead of a fixed cyan accent.
- 2026-05-11: Applied Power, Shield, Armor, and StoredPower header meter colors
  consistently across V2 pages that draw the five top status cards.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 0 failures.
- Confirmed all V2 pages that draw the five header status cards use the new
  Power, Shield, and Armor meter colors consistently, including Settings.

## Decision Log

- StoredPower/Battery uses the same dedicated power meter color for consistency
  with the top header's power family.
- Cargo remains on the existing yellow status color because UI-P4 only requested
  Power, Shield, and Armor changes.
- `DrawCompactStatusCard` now passes its existing `fillColor` parameter into
  the HUD-frame renderer; this fixes the previous fixed-cyan rendering path
  without changing ratio calculations or layout.

## Outcome

- UI-P4 header status meter color polish completed. No ratio calculations,
  tooltips, layout rules, runtime behavior, save fields, or gameplay were
  intentionally changed.
