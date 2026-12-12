# Load Cargo V2 Performance ExecPlan

## Goal

Reduce stutter in the Shuttle Control V2 Load Cargo dialog without changing
cargo semantics, module values, save data, or segment configuration.

## Constraints

- Do not change module balance, segment XML, fire-control, weapon, shield, or
  reactor behavior.
- Keep cargo truth behind the existing cargo backend/controller boundary.
- Do not persist UI caches.
- Do not change loadable pawn/item filtering rules.
- Preserve selected transferables across an explicit refresh where possible.
- Validate with a Release build.

## Progress

- 2026-05-12: Investigated the dialog hot path. `OpenLoadCargoWindowV2`
  builds the load-cargo read model on dialog open, and `DoWindowContents`
  does not directly rebuild it every frame.
- 2026-05-12: Found the heavier per-frame path in
  `Dialog_ShuttleLoadCargoV2`: both available and selected scroll views draw
  every row every frame, including rows outside the visible viewport. Each row
  also computes labels, mass text, and tooltip strings.
- 2026-05-12: Found selection summary mass/count caches already exist, so the
  scoped optimization should focus on read-model refresh control, visible-row
  drawing, tooltip laziness, and selection-list caching.
- 2026-05-12: Added a transient controller/read-port cache for
  `ShuttleLoadCargoReadModel`, explicit force-refresh entry points, and cache
  invalidation through cargo/profile cache invalidation.
- 2026-05-12: Updated the Load Cargo dialog to draw only visible rows in both
  scroll views, defer row tooltip construction until hover, cache the selected
  row list, add a Refresh button, and preserve selected counts across refresh
  using stable transient keys.
- 2026-05-12: After in-game feedback that the first pass felt worse, removed
  the dialog's per-frame DevMode `Stopwatch`, changed window open back to the
  non-forced read-model path, stopped invalidating the read-model cache on
  normal dialog close, and added per-dialog row display caches for unit mass,
  max count, labels, type labels, and icon fallback text.
- 2026-05-12: Consolidated row display caches into `TransferableUIMetrics`,
  using `long`/`double` intermediate math for oversized stacks, added one-shot
  DevMode oversized-stack detection, and changed the row bulk button to a
  capacity-based Fit action.
- 2026-05-12: Rechecked the FPS-specific path after in-game feedback showed
  TPS/tick stayed healthy. Static UI trace confirmed
  `Dialog_ShuttleControlV2.DoWindowContents` still entered
  `DrawCurrentPageContents` behind the Load Cargo dialog, building the control,
  cargo, weapon bay, auto work table read models and shared messages before
  page dispatch.
- 2026-05-12: Added a Load Cargo child-modal suspension path to
  `Dialog_ShuttleControlV2`, using an `onClosed` callback from
  `Dialog_ShuttleLoadCargoV2` to restore the parent window. While suspended,
  the parent draws only a minimal backdrop and skips full page/read-model work.
- 2026-05-12: Cached Load Cargo static UI labels at dialog construction time,
  cached the current-load preview string per read model, and added compact icon
  mode for candidate lists above 300 transferables so large Stack XXL/Ogre
  Stack lists avoid per-row `Widgets.ThingIcon` drawing.
- 2026-05-12: Addressed the broader Shuttle Control V2 FPS drop. Replaced the
  unconditional per-draw `BuildControlReadModelSafe`,
  `BuildCargoSnapshotSafe`, `BuildWeaponBayReadModelSafe`, and
  `BuildAutoWorkTableReadModelSafe` sequence with page-scoped UI caches.
- 2026-05-12: Added `Dialog_ShuttleControlV2` UI cache intervals: control and
  shared message models refresh at most every 30 ticks, while cargo snapshot,
  weapon bay, and auto work table models refresh at most every 120 ticks unless
  marked dirty. Heavy refresh is restricted to Repaint or initial cache fill.
- 2026-05-12: Cached `ShuttleCargoPageReadModel` inside
  `ShuttleControlCargoPage` for the active control model/cargo snapshot/read
  port tuple, so the cargo page no longer rebuilds/sorts page rows on every
  IMGUI event.
- 2026-05-12: Added visible-row drawing for cargo bay stack lists and item
  stats, plus compact cargo list mode above 180 visible cargo stacks that uses
  text fallbacks instead of `Widgets.ThingIcon` and lighter row backgrounds.
- 2026-05-12: Routed successful V2 cargo page commands through a small dirty
  callback so unload/transfer/filter operations invalidate the parent UI cache
  without widening cargo backend responsibilities.
- 2026-05-12: Added CargoPage performance bisection switches for icons,
  overview-only bay drawing, forced compact list drawing, and stack tooltip
  suppression. They are source-level static flags, not saved state, and default
  to disabled.
- 2026-05-12: Added visible bay-row drawing in `DrawCargoBayPanel`, cached
  ordered category summaries by cargo page model reference, and moved
  high-frequency CargoPage tooltip string construction behind hover checks.
- 2026-05-12: Scanned `Textures` for large assets. The scan flagged 219 files
  over 1024 px or 1 MB, with 201 over 1 MB, 4 over 2048 px, and none over
  4 MB. Top offenders are duplicated 1254x1254 module/icon PNGs around
  2.5-2.7 MB.
- 2026-05-12: Audited the Begin Load Cargo command path after testing showed
  selected items appearing as loaded cargo too early. The command handler still
  calls `CargoBackend.BeginLoading`, and the vanilla adapter writes only to
  `CompTransporter.leftToLoad` before calling `TransporterUtility.InitiateLoading`.
- 2026-05-12: Hardened the command/queue boundary by copying selected
  `TransferableOneWay` instances in `BeginLoadCargoCommand` and copying again
  before `CompTransporter.AddToTheToLoadList`, so window close/selection clear
  cannot mutate the pending load queue.
- 2026-05-12: Moved Shuttle V2 CargoPage performance bisection flags into
  `ShuttleControlV2PerfToggles`, a single developer-only source file with all
  toggles in one place.
- 2026-05-12: Compared the local RimWorld storage/loading UI shape by
  reflection. `ITab_Storage` is built around `ThingFilterUI.UIState` and
  storage settings, while `Dialog_LoadTransporters` uses a separate
  `TransferableOneWayWidget` dialog with cached transferables and a single
  scroll list.
- 2026-05-12: Changed CargoPage defaults to a vanilla-style overview:
  `UseVanillaStyleCargoOverview=true`, `DisableCargoIcons=true`,
  `ForceCompactCargoListMode=true`, and
  `DisableCargoStackTooltips=true`.
- 2026-05-12: Added `Dialog_ShuttleCargoBayContentsV2` for per-bay details.
  The main CargoPage now draws bay summaries by default and opens the detailed
  item list only on demand.
- 2026-05-12: Added meter-specific FPS bisection switches and changed default
  compact status meters to low-detail drawing. The old HUD frame path remains
  available behind source toggles, but the default path avoids chamfer progress
  segments, multi-layer fills, and meter borders.
- 2026-05-12: Refined low-detail meters into a matte/glow-lite style. Linear
  meters now draw only during Repaint and use a static background color, a
  floored fill rect, an optional one-pixel top highlight, and an optional
  border.
- 2026-05-12: Restored normal Shuttle V2 display defaults after performance
  bisection: inline cargo bay details, stack buttons, cargo/load icons, header
  icons, and stack tooltips are visible by default again.
- 2026-05-12: Fixed Load Cargo regular capacity fallback. The dialog now
  derives regular available mass from `MassCapacityKg - ExistingMassUsageKg`
  when the regular-specific field is zero, and only uses legacy total
  available mass when the snapshot lacks regular capacity fields.
- 2026-05-12: Sanitized Load Cargo row labels so pawns use short pawn labels
  and rich-text tags are stripped before display.
- 2026-05-12: Fixed CargoPage main bay cards to be summary-first by default.
  Main-page item rows are no longer controlled by the normal performance
  overview toggle; concrete stack rows are reached through the per-bay details
  dialog.
- 2026-05-12: Improved the low-detail meter visual style. The shared linear
  meter now uses a neon matte track, subtle track sheen, solid fill, fill
  highlight, and bottom shade while remaining Repaint-only and texture-free.

## Decision Log

- 2026-05-12: Use a short-lived controller/read-port cache for
  `ShuttleLoadCargoReadModel`, with explicit force refresh only for the manual
  Refresh button or command-driven summary refresh. Opening the dialog should
  prefer the cached read model.
- 2026-05-12: Virtualize the dialog scroll views instead of changing cargo
  backend filtering. This leaves loadable object rules untouched and avoids
  drawing off-screen rows.
- 2026-05-12: Clear transient `TransferableOneWay.CountToTransfer` values on
  normal dialog close rather than invalidating the whole read-model cache.
- 2026-05-12: Detect Stack XXL/Ogre Stack style behavior from data only
  (`stackCount > stackLimit`) with no third-party API dependency.
- 2026-05-12: Treat Load Cargo as a modal child for FPS purposes. The parent
  control panel remains open but must not keep rebuilding its full page model
  or repainting cards behind the child dialog.
- 2026-05-12: Cache static localized labels for the lifetime of a Load Cargo
  dialog. Runtime language changes can be picked up by reopening the dialog.
- 2026-05-12: Keep oversized-list icon degradation UI-only: compact mode uses
  `ThingDef.uiIcon`/fallback text and does not affect cargo selection or load
  semantics.
- 2026-05-12: Cache read models at the V2 window layer instead of moving more
  cache state into cargo backends. This keeps the fix scoped to FPS/IMGUI
  behavior and avoids cargo semantic changes.
- 2026-05-12: Keep non-loading pages on cached cargo/weapon data. Loading is
  the only page allowed to perform the timed heavy cargo snapshot refresh.
- 2026-05-12: Do not add enabled runtime profiler logging for this pass; the
  implemented cache boundaries are static and DevMode should remain quiet.
- 2026-05-12: Use centralized source-level performance switches so quick
  manual bisection requires editing one file and rebuilding.
- 2026-05-12: Keep overview-only and icon-disable tests entirely within
  CargoPage drawing. They do not change cargo data, cargo commands, or load
  semantics.
- 2026-05-12: Keep Begin Load Cargo on the vanilla pending-queue path. UI
  transferables are treated as command intent and are not allowed to remain
  shared with `CompTransporter.leftToLoad`.
- 2026-05-12: Centralize performance switches as C# constants with non-constant
  accessors. Developers still flip one source file and rebuild, while callers
  avoid unreachable-code warnings.
- 2026-05-12: Follow the vanilla storage UI cost model for the main cargo page:
  show settings/status/capacity summaries by default, and move full stack row
  rendering to a focused details dialog.
- 2026-05-12: Keep the details dialog UI-only. Its unload and cold-transfer
  buttons call `ShuttleControlV2CargoActionRouter`, preserving the existing
  command boundary and cargo semantics.
- 2026-05-12: Treat header status meters and cargo bay capacity meters as
  independent bisection targets. Low-detail meters should use only simple
  solid rectangles and no textures, gradients, animations, or per-frame style
  allocation.
- 2026-05-12: Preserve visible meters by default rather than removing them.
  Header status cards keep their compact text hierarchy while delegating the
  actual progress strip to the shared low-detail linear meter path.
- 2026-05-12: Keep performance toggles available but ship the current working
  defaults as normal UI. Low-detail meters remain enabled because they preserve
  the UI while reducing repaint cost.
- 2026-05-12: Treat `Dialog_ShuttleCargoBayContentsV2` as the normal entry
  point for concrete bay contents. A separate developer-only debug switch may
  expose the old inline rows, but player-facing defaults must keep main bay
  cards summary-only.
- 2026-05-12: Keep meter polish inside the shared drawer. Header and cargo bay
  meters should share the same simple solid-rectangle style instead of
  reintroducing the old chamfer/segmented path.

## Verification

- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after the parent-window suspension,
  static-label cache, current-load-preview cache, and compact icon mode changes.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after the Shuttle Control V2 page-lazy
  UI caches, cargo-page model cache, visible-row cargo lists, and compact cargo
  list mode.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after the CargoPage bisection switches,
  overview-only path, bay-row virtualization, ordered-summary cache, and hover
  tooltip changes.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after isolating Begin Load Cargo
  transferables from UI state and centralizing Shuttle V2 performance toggles.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after adding the vanilla-style
  CargoPage overview and per-bay contents dialog.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after adding low-detail meter toggles
  and CargoPage meter/card bisection paths.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after making matte/glow-lite meters
  Repaint-only.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after restoring normal display
  defaults and fixing Load Cargo regular capacity fallback.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after forcing CargoPage main bay
  cards back to summary-only details-entry behavior.
- 2026-05-12: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  succeeded with 0 warnings and 0 errors after the neon matte/glow-lite meter
  polish.

## Outcome

- Load Cargo no longer draws off-screen candidate/selected rows every UI
  frame. Read-model rebuilds are explicit or short-cycle cached, DevMode UI
  frame profiling is removed, and row-level display data is cached for the
  lifetime of the dialog/read model. Oversized stack counts are clamped safely
  for UI selection while preserving vanilla `TransferableOneWay` semantics.
- Follow-up FPS pass keeps cargo semantics unchanged and moves the remaining
  optimization to IMGUI repaint work: the parent V2 control panel now pauses
  full redraw while Load Cargo is open, static UI text/current cargo preview are
  cached inside the dialog, and large candidate lists use compact icon drawing.
- Broader Shuttle Control V2 pass now avoids unconditional per-frame read-model
  construction. Main/Crew/Medical/Prison/Settings pages reuse cached cargo and
  weapon data, Defense refreshes weapon data on its heavy interval, Loading
  refreshes cargo snapshot on its heavy interval, Processing refreshes the auto
  work table model only on demand, and the cargo page draws only visible cargo
  rows.
- CargoPage now has explicit source toggles for isolating icon, item-list,
  compact-card, and tooltip costs. Default behavior remains functionally
  unchanged except for safer hover-only tooltip construction and drawing only
  visible bay/item/stat rows.
- Begin Load Cargo now preserves vanilla transporter loading semantics more
  defensively: selections are copied into command intent and into the pending
  load queue, while already-loaded cargo transfer/unload commands remain
  untouched.
- Shuttle V2 performance toggles now live in one file,
  `Source/UI/V2/ShuttleControlV2PerfToggles.cs`. Vanilla-style overview,
  compact rows, icon disabling, and stack tooltip suppression are enabled by
  default for the current FPS-stability pass.
- CargoPage now defaults to a low-cost, vanilla-style overview. It no longer
  expands every bay's stack list on the main page, and detailed item rows are
  drawn only in a single-bay dialog with visible-row virtualization, compact
  rows, fallback category letters, and hover-only tooltips.
- Meter drawing now has explicit bisection switches. Header compact status
  cards default to low-detail solid-rect meters, cargo bay meters can be
  independently disabled, and CargoPage has a flat-card test switch for
  separating meter cost from card/background cost.
- The default meter style keeps progress bars visible while avoiding the
  previous high-cost HUD frame path on Repaint-heavy UI pages.
- Normal display is restored by default while keeping the low-detail meter
  optimization. The Load Cargo dialog should no longer mark regular cargo or
  pawns overweight solely because refrigerated capacity is present.
- CargoPage main bay cards now show summaries, meters, config, and Details by
  default. Specific stack rows and cargo actions live in the per-bay details
  dialog instead of the main page.
- Top status and cargo bay meters remain visible by default, but now use the
  brighter low-cost neon matte style rather than the barely visible dark line.
