# Performance Regression Checklist

## Purpose

Use this checklist after cargo UI, weapon reload, power demand, or profiler
changes. It focuses on behavior that previously caused FPS or tick regressions.

## Cargo UI

- Full cargo main page:
  - Read model cache hits should dominate on a stable page.
  - `readModelBuilder.Build` should not run every repaint.
  - Text.CalcSize calls should stay low after label cache warmup.
- Full cargo detail dialog:
  - Stack rows select cargo only.
  - Action buttons stay in the bottom action bar.
  - Action button count does not scale with visible rows.
- Hover-only controls:
  - Non-hover bay cards do not register Details/Config hit regions.
  - Non-hover category cards do not register hit regions or tooltips.
- Disabled controls:
  - Disabled buttons do not call `Widgets.ButtonInvisible`.
  - Hover tooltip still explains why the action is disabled.
- Cargo actions:
  - unload all
  - unload quantity
  - transfer to refrigerated
  - transfer back to normal cargo

## Weapon Reload

- Full reload fills the magazine when enough ammo exists.
- Partial reload succeeds when cargo has less than the missing magazine count.
- Auto-top-off continues partial reload chains when cargo still has ammo.
- Required-for-fire retries until `LoadedAmmoCount >= ammoPerShot`.
- Manual reload executes immediately and is not blocked by automatic retry
  cooldown.
- No-ammo automatic retry throttle:
  - cargo/source is not queried every weapon tick,
  - full pipeline ticks drop while retry is throttled,
  - adding ammo later resumes automatic reload.

## Power Demand

- Stable shuttle:
  - dispatch plan is reused,
  - binding validation calls are low,
  - no invalid bindings are reported.
- Install/remove/disable/enable modules:
  - plan rebuild or validation catches the change,
  - power demand values remain correct.
- Active demand scenarios:
  - weapon reload/firing demand,
  - surface shield active demand,
  - refrigerated cargo demand,
  - auto-worktable active demand,
  - external runtime demand if present.

## Logging

- All logging/profiling off:
  - no `[CeleTech Shuttle] PerfSummary...` logs.
- Basic diagnostics only:
  - low-frequency diagnostics may appear,
  - no profiler summaries.
- Performance summaries:
  - summary logs are throttled.
- Detailed breakdowns:
  - detailed logs are throttled and used only briefly.
- Real FPS/tick test:
  - all performance summaries and detailed breakdowns are off.

## How To Record Results

Capture:

- mod settings state for diagnostic/profiler gates,
- average FPS or tick cost window,
- cargo stack count and loaded mass,
- number and type of weapon modules,
- whether ammo exists in cargo,
- active power-demand modules.
