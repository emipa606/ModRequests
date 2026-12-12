# Module Install Optional Slot Eligibility ExecPlan

## Goal

Allow optional wildcard module slots, especially living-segment optional slots,
to offer any player-installable module that supports the current segment type
without requiring a concrete module-slot type match.

## Scope

- Adjust module install compatibility used by commands/UI.
- Keep required/concrete slots strict.
- Keep gameplay values and DBH behavior untouched.
- Add DevMode-only filtered candidate diagnostics in the install selector.

## Progress

- 2026-05-17: Started investigation of module install candidate filtering.
- 2026-05-17: Confirmed living segment module slots are `slotTypeID=optional`
  and the install menu delegates compatibility to the core
  `IShuttleModuleInstallEligibilityReadPort`.
- 2026-05-17: Updated install mutation compatibility so non-required optional
  module slots are treated as wildcard slots after segment-level compatibility
  passes.
- 2026-05-17: Mirrored the optional wildcard rule in assembly readiness
  validation so UI/commands/readiness stay aligned.
- 2026-05-17: Made `ShuttleModuleBaseDef` lazily rebuild module type and
  installable type caches from raw XML fields, which keeps third-party defs
  safe even if cached enum fields have not been initialized yet.
- 2026-05-17: Added DevMode-only filtered entries to the module install
  selector, with reasons for research lock, segment mismatch, slot mismatch,
  locked slot, and disabled/non-player-installable defs.
- 2026-05-17: Tightened optional wildcard eligibility so optional slots still
  require explicit `installableSegmentTypes` support for the current segment and
  still respect the current segment def's `installableModuleTypes` whitelist.
- 2026-05-17: Made segment module-type matching one-way for this install path:
  a segment may declare `optional` as a wildcard, but a module with
  `moduleTypeID=optional` no longer matches every segment whitelist entry.
- 2026-05-17: Tightened the install selector so candidates that are rejected by
  request gating, occupied/locked slots, or active construction orders are
  hidden in ordinary UI and only emitted as disabled diagnostic entries in
  DevMode.
- 2026-05-17: Added a final display filter inside
  `Dialog_ShuttleModuleSelectionV2`: outside DevMode, the popup renders only
  candidates that are installable, unlocked, compatible, and available.
- 2026-05-17: Located the remaining pollution path: DevMode rejected module
  candidates were still added to the same picker list by
  `AddDevFilteredModuleCandidate`, and the dialog filter explicitly allowed all
  candidates when `Prefs.DevMode` was true. Removed that default DevMode mixing.

## Verification

- 2026-05-17: Confirmed `CT_Shuttle_LivingSegment` has
  `segmentTypeID=living` and all six module slots use `slotTypeID=optional`.
- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- 2026-05-17: `git diff --check` passed for the touched files.
- 2026-05-17: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after tightening optional wildcard filtering with 0 warnings and
  0 errors.
- 2026-05-17: Rebuilt after candidate-list tightening; Release build passed
  with 0 warnings and 0 errors.
- 2026-05-17: Rebuilt after the dialog-level candidate display filter; Release
  build passed with 0 warnings and 0 errors. English and ChineseSimplified
  keyed XML both parse with 1903 keys.
- 2026-05-17: Rebuilt after separating rejected candidates from the ordinary
  picker path; Release build passed with 0 warnings and 0 errors. `git diff
  --check` passed for the touched files.

## Decision Log

- 2026-05-17: The rule should be generic. Optional wildcard slots are identified
  by non-required module slots with `SlotType == Optional`; no DBH defName or
  module-specific exception is allowed.
- 2026-05-17: Segment compatibility remains authoritative for optional wildcard
  slots. Concrete module slots continue to require a compatible
  `installableModuleSlotTypes` entry.
- 2026-05-17: Optional wildcard slots skip only concrete slot-type matching.
  They do not skip player-installable, research, segment type, segment
  installable module type, lock, occupancy, or construction-order checks.
- 2026-05-17: Ordinary install menus should show only actionable install
  candidates. Rejected candidates remain useful for debugging, but only under
  DevMode diagnostics.
- 2026-05-17: The dialog has a defensive filter in addition to the router
  filtering. This keeps ordinary UI clean even if a future caller accidentally
  passes rejected candidates into the popup.
- 2026-05-17: DevMode diagnostics must not share the ordinary candidate list.
  The old disabled-card path is now treated as a TODO for a separate debug
  surface rather than something the module picker displays by default.

## Outcome

- Living-segment optional module slots should now list modules that declare
  support for the living segment and whose module type is allowed by the living
  segment def, including habitat-type add-on modules such as a DBH hygiene
  suite, without weakening cockpit/engine/cargo-style concrete slot checks.
