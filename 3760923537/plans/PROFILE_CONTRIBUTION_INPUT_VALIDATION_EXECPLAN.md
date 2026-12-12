# Profile Contribution Input Validation ExecPlan

## Goal

Harden ShuttleProfile contribution input validation so installed segment contributions go
through the same defensive accumulator sink path as module contributions.

## Scope

- Profile accumulator contribution sink.
- Segment and module profile contributor runners.
- No gameplay balance changes.
- No XML def value changes.
- No save key changes.
- No localization changes.
- No release script changes.

## Progress

- 2026-05-07: Added internal defensive segment contribution methods on
  `ShuttleProfileAccumulatorContributionSink` for segment mass and cargo-region count.
- 2026-05-07: Replaced segment runner direct accumulator writes for `SegmentMass` and
  `CargoRegionCount` with sink calls.
- 2026-05-07: Moved built-in cockpit/stabilizer capability marking from direct module-runner
  accumulator writes into sink methods, keeping accumulator mutation centralized.
- 2026-05-07: Extended profile contribution diagnostics to carry contribution scope/reference
  so segment-origin invalid values are attached to segment scope instead of always module scope.

## Verification

- 2026-05-07: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-07: `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 119 XML files parsed and 0 failures.
- 2026-05-07: Static scan found no remaining `SegmentMass +=`, no `CargoRegionCount++`, and
  no direct `context.Accumulator` field writes. Remaining accumulator field writes are inside
  `ShuttleProfileAccumulatorContributionSink`.

## Decision Log

- 2026-05-07: Keep public module contribution interfaces stable. Segment contribution methods
  are internal sink APIs used by profile runners rather than new third-party extension surface.
- 2026-05-07: Reuse existing non-negative finite/int/uint helper paths and profile issue
  reporting instead of adding log warnings, avoiding repeated log spam during profile rebuilds.
- 2026-05-07: Do not rewrite the existing module-readiness plan in this pass because that
  historical file contains invalid UTF-8 bytes. This scoped plan records the current work
  without changing unrelated plan encoding.

## Outcome

- Segment-level profile contributions now pass through defensive validation before changing
  `ShuttleProfileAccumulator`.
- Valid segment defs preserve existing profile behavior.
- Invalid or extreme segment mass/count inputs are rejected or clamped before they can corrupt
  derived profile state.
