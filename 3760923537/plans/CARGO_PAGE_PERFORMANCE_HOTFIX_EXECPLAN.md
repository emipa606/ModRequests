# Cargo Page Performance Hotfix

## Purpose / Big Picture

The V3 cargo page has severe frame drops compared with the V2 cargo UI. This hotfix reduces UI draw-time and read-model preparation work while keeping cargo runtime truth and transfer behavior unchanged.

## Scope

- Make the cargo page projection key lightweight enough for repeated IMGUI draws.
- Cache cargo bay item counts inside the cargo bay list panel.
- Avoid preparing pawn presence snapshots for pages that do not consume them.
- Cache shared current issue and launch diagnostic lists by read-model/cargo revision.
- Cache cargo region read models by cargo/profile revision.
- Virtualize the cargo logistics connection list.
- Cache repeated single-line label fitting and hover-gate tooltip registration.
- Move cargo bay display-only summaries out of per-frame draw and into the page projection.
- Add finer cargo BodyDraw profiler sections for the next in-game capture.

## Non-Goals

- Do not change cargo backend ownership, cargo transfer, holder transfer, launch, rollback, recovery, save/load, or runtime state persistence.
- Do not change player-facing cargo semantics, capacity rules, filters, refrigeration behavior, or logistics commands.
- Do not reintroduce V2 UI code. The user-requested summary layout rollback stays inside the native V3 cargo page.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- V2 UI reference path supplied by the user: `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\UI`

## Architecture Constraints

- UI reads through read models/read ports and writes through commands only.
- Cargo truth remains behind the cargo backend/controller boundary.
- `AssemblyState`, `ShuttleProfile`, and `RuntimeState` remain separate.
- Profile rebuilds, holder transfer, launch transaction, rollback, and recovery behavior are untouched.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`: remove deep cargo/module/filter scans from the per-draw projection key.
- `Source/UI/Common/ShuttleUILayout.cs`: cache fitted single-line label calculations used heavily by V3 cargo draw.
- `Source/UI/Common/ShuttleUITooltip.cs`: skip tooltip registration unless the mouse is over the target rect.
- `Source/UI/Common/Diagnostics/ShuttleUIProfileSection.cs`: add cargo body sub-section profiler buckets.
- `Source/UI/Common/Diagnostics/ShuttleUIProfiler.cs`: name the new cargo body sub-section profiler buckets.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: precompute cargo bay display summaries and tooltip text during projection build.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoReadModel.cs`: carry precomputed cargo bay display summaries.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoHeader.cs`: cache ordered category summaries, hover-gate category click/tooltip handling, and draw the cargo category summary row in the header summary ribbon like V2.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoPage.cs`: profile stack list, logistics, detail, and message sub-panels separately; remove the duplicate body-level category summary row so the left cargo overview starts like V2.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackListPanel.cs`: cache cargo bay item totals for the active cargo page model.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoStackDetailPanel.cs`: honor compact/no-icon cargo settings for stat rows and lazily build row tooltips.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoText.cs`: expose lazy tooltip helpers for cargo page draw code.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsPanel.cs`: draw only visible logistics connection rows.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsConnectionBuilder.cs`: pre-resolve logistics row icon keys during projection build.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoLogisticsModelBuilder.cs`: precompute logistics header labels/descriptions during projection build.
- `Source/UI/ShuttleControl/Shell/ShuttleUIReadModelHub.cs`: cache issue/diagnostic and cargo-region read models; skip pawn presence snapshots for pages that do not consume them.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output.

## Migration / Save-Load Risk

No save/load risk. This task does not change Scribe labels, persisted fields, Def names, runtime buckets, holder records, world objects, skyfaller payloads, or migration behavior.

## Implementation Plan / Milestones

- [x] Compare the V3 cargo page hot paths with the V2 cargo page cache shape.
- [x] Remove deep per-draw projection-key scans.
- [x] Cache repeated cargo bay item count work.
- [x] Reduce shell-level read-model work on the cargo page.
- [x] Virtualize logistics connection drawing.
- [x] Reduce per-frame Cargo.BodyDraw costs from label measuring, tooltip registration, and repeated display-string construction.
- [x] Add finer BodyDraw profiler buckets for the next user capture.
- [x] Restore the cargo summary section to the V2-style header summary ribbon without reusing V2 UI code.
- [x] Run whitespace and Release build validation.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Content validation and packaging are not required for this UI-only performance hotfix unless preparing a release package.

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

Recommended in-game smoke checks:

- Open the V3 cargo page on a shuttle with many cargo stacks and cargo bays.
- Scroll cargo bay cards, cargo stats, logistics connections, and bottom messages.
- Open bay config/details from the cargo page and confirm visible data still updates after applying changes.
- Toggle to Crew/Medical pages and confirm pawn status cards still populate there.

## Progress

- [x] Identified V3 per-draw deep scans in cargo projection key construction.
- [x] Identified shell-level pawn presence and diagnostics preparation happening on the cargo page.
- [x] Implemented focused UI/read-model caching and list virtualization.
- [x] Verified Release build succeeds.
- [x] User reported the fix recovered roughly 200 FPS, but V3 still drops more than the older V2 UI in the same scenario.
- [x] User provided V3 UI profiler output. Stable windows showed `Cargo.BodyDraw` around 60-73 ms per 120 game ticks, `Hub.FillContext` around 27 ms, `Source.ControlModel` around 12 ms, and `Cargo.ProjectionBuild` around 11 ms across 3-4 projection misses.
- [x] Compared V2 cargo draw patterns again and found V2 gates more tooltip/button work on hover and has performance toggles for compact/no-icon cargo rendering.
- [x] Implemented a second UI-only pass for hover-gated tooltips, cached label fitting, cached cargo bay display summaries, compact stat icons, and finer cargo body profiler sections.
- [x] Re-verified Release build succeeds after the second UI pass.
- [x] User provided the follow-up cargo body sub-section profile. In normal windows, `Cargo.BodyDraw` averaged about 0.44-0.46 ms/draw, down from the earlier roughly 0.64-0.70 ms/draw. The remaining largest sub-section is `Cargo.StackListDraw` at about 0.15 ms/draw, followed by `Cargo.LogisticsDraw` at about 0.063 ms/draw and `Cargo.MessagePanelDraw` at about 0.054 ms/draw.
- [x] Implemented a third UI-only display-model pass to precompute cargo bay count/mass display strings, filter display text, header tooltip text, logistics row icon keys, and logistics header labels.
- [x] Re-verified Release build succeeds after the third display-model pass.
- [x] User clarified that the requested rollback concerns the cargo summary section, not the button/global command area.
- [x] Corrected the mistaken interpretation: kept Cargo on the integrated header path, moved the cargo category summary row back into the header summary ribbon like V2, and removed the body-level duplicate summary strip.
- [x] Re-verified Release build succeeds after the summary layout rollback.

## Surprises & Discoveries

- V3 cargo projection had regressed beyond V2 by hashing full item/module/filter details every draw.
- `ShuttleUIReadModelHub` prepared pawn presence snapshots even when the current page did not use them.
- The cargo logistics panel used a scroll view but still drew every connection row.
- The follow-up runtime profile attachment did not include V3 cargo UI profiler output; it showed Tick/runtime costs instead. The largest runtime peak was AutoWorkTable, not weapon runtime.
- The later V3 UI profile showed the remaining steady-state cost is primarily IMGUI draw work, not cargo runtime. `Cargo.BodyDraw` dominates; projection misses are visible but much smaller than draw cost.
- V2 avoids some repeated V3 draw work by only registering some tooltips and invisible buttons while hovered.
- The new sub-section profile shows the first few summary windows can accumulate thousands of draws when game ticks advance slowly relative to UI draws. For apples-to-apples comparisons, normalize by the section `count`; the steady-state `Cargo.BodyDraw avgMs` is the useful metric.

## Decision Log

- Kept the fix in UI/read-model cache boundaries to avoid cargo transfer or runtime behavior risk.
- Used page-scoped skipping for pawn presence because only Crew and Medical consume the snapshot in current V3 code.
- Cached diagnostics by read-model references plus profile/cargo revision rather than adding new durable state.
- Kept tooltip hover gating in shared UI helpers because it preserves tooltip behavior while avoiding registration work for non-hovered rows.
- Cached label fitting globally in `ShuttleUILayout` with a bounded cache instead of adding page-specific truncation state to every cargo row.
- Added cargo BodyDraw sub-section profiler buckets rather than guessing which panel remains hot after the draw-cache pass.
- After sub-section profiling, kept the next pass focused on stack-list/logistics display-model precomputation because those are the largest remaining named draw buckets and do not affect cargo truth or commands.
- Per the user's clarification, Cargo remains an `IShuttleIntegratedHeaderPageV3`; only the summary ribbon placement changed to match V2.

## Outcome / Handoff

The cargo page now avoids several V3-only per-draw costs and keeps the hotfix out of cargo backend, launch, holder transfer, and save/load paths. User testing showed a large improvement but not full V2 parity. Follow-up UI profiles confirmed `Cargo.BodyDraw` was the largest remaining cost, with `Cargo.StackListDraw` now the main named sub-bucket. The latest user-directed pass restores the V2-style summary placement by drawing the cargo category summary in the header summary ribbon and removing the duplicate body strip. The next useful user log should compare steady-state `avgMs` for `Cargo.BodyDraw`, `Cargo.StackListDraw`, `Cargo.LogisticsDraw`, and `Cargo.MessagePanelDraw`.
