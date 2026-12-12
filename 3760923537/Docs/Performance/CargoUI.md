# Cargo UI Performance

## Purpose

This document describes the current V2 cargo UI behavior and the performance
rules that keep the cargo page usable when the shuttle is full.

## Current Behavior

The main cargo page is an overview-first surface. It reads
`ShuttleCargoPageReadModel` built from `ShuttleCargoSnapshot` and cargo read-port
projections. It should not walk transporter containers or refrigerated holders
directly.

Main cargo page behavior:

- Cargo bay cards show bay label, capacity, mass, stack counts, refrigerated
  status, filter summary, and warnings/status text.
- Stack-level action rows are not part of the normal overview path.
- `Details` and `Config` buttons are only drawn/activated while the mouse is
  hovering the bay card.
- Category/stat cards remain visible at all times, but only the hovered category
  card registers a `Widgets.ButtonInvisible` hit region and tooltip.
- Cargo page model caching uses stable revision/shape keys instead of relying on
  object reference equality.

The cargo bay detail dialog uses a selected-row pattern:

- The list rows only display cargo stacks and select the clicked row.
- Row selection is handled from the mouse event; it does not use
  `Widgets.ButtonInvisible`.
- Per-row transfer/unload buttons are not drawn.
- The bottom action bar provides fixed actions for the selected stack:
  unload all, unload quantity, and transfer to refrigerated/normal cargo.
- Disabled action buttons draw disabled visual state and may show hover tooltip,
  but they do not register `Widgets.ButtonInvisible`.

## Important Invariants

- UI reads cargo through snapshots/read models and writes through command/action
  routers.
- Do not add per-row action buttons to visible cargo stack rows without a fresh
  profiling pass.
- Tooltip text should only be constructed or requested while the relevant rect is
  hovered.
- Disabled and non-hover controls should not call `Widgets.ButtonInvisible`.
- `FitLabelText` uses a small cache and approximate truncation; do not restore
  multi-step per-repaint `Text.CalcSize` loops.
- Read model rebuilds should happen on first view, profile/cargo/config changes,
  or explicit invalidation, not every repaint.

## How To Test

1. Open a full cargo page without hovering any cargo bay.
   - Bay overviews should display.
   - Details/Config should not be accidentally clickable.
   - Cargo UI detailed profiler should show low `ButtonInvisible` counts.
2. Hover one cargo bay.
   - Details/Config should appear or become active.
   - Both buttons should work.
3. Open a full cargo bay detail dialog.
   - Rows should select cargo stacks.
   - Action button count should stay fixed rather than scaling with visible rows.
4. Test disabled actions.
   - Disabled buttons should not click.
   - Hover tooltip should still explain the disabled state.
5. Recheck the profiler with performance summaries off for real FPS testing.
