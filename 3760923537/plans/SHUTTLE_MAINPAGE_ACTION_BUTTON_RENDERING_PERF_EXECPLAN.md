# Shuttle MainPage Action Button Rendering Performance

## Purpose / Big Picture

Optimize ShuttleControlMainPage IMGUI rendering by avoiding full text action button drawing for every module/segment row in the default resting state. Rows should show only a small expand icon by default; clicking it opens a compact icon action group for the current card.

## Scope

- Change MainPage module and segment row rendering strategy.
- Keep row/card informational content visible in the resting state.
- Add cached icon-only action entry points using the existing management icons.
- Use a single open action menu key so only one card menu is visible at a time.
- Add low-overhead MainPage action rendering counters for action buttons, disabled buttons, `ButtonInvisible`, and tooltip regions.
- Preserve active construction/removal cancel/worker controls.

## Non-Goals

- Do not change assembly command/action router behavior.
- Do not remove install/manage/replace/remove/enable/disable commands.
- Do not change Cargo, Crew, Defense, Medical, PrisonCell, Processing, or ExternalModules pages.
- Do not change save/load, launch, holder transfer, cargo transfer, runtime state, or profile state.
- Do not add LINQ, per-frame collections, delegates beyond existing button click delegates, or broad UI framework refactors.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- Existing Cargo Bay card hover-button pattern in `Source/UI/V2/CargoPage/ShuttleCargoBayListDrawer.cs`

## Architecture Constraints

- UI continues to read detached read models and route writes only through `ShuttleControlV2AssemblyActionRouter`.
- MainPage partials remain presentation-only; no business policy moves into drawing helpers.
- No save/load or runtime state changes.

## Touched Files

- `Source/UI/V2/ShuttleControlMainPage.cs`: MainPage profiler begin/end wrapper.
- `Source/UI/V2/ShuttleControlV2ViewState.cs`: open MainPage action menu key.
- `Source/UI/V2/ShuttleControlV2PageMenuController.cs`: clear MainPage action menu on page changes.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Layout.cs`: shared icon action menu, icon-only button helper, and counters.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.IssuesAndTooltips.cs`: tooltip counter hook.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs`: global/selected module row button gating.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Segments.cs`: segment row button gating.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.Header.cs`: ButtonInvisible counter hook if touched.
- `Source/UI/V2/MainPage/ShuttleControlMainPage.ExternalRuntime.cs`: ButtonInvisible counter hook if touched.
- `Textures/UI/ShuttleControl/Actions/*.png`: copied action icons used by the MainPage card menu.

## Migration / Save-Load Risk

No save/load risk. This task changes transient IMGUI drawing only and introduces no persisted fields, Scribe labels, Def names, runtime buckets, holder records, or world-object payload data.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add MainPage helpers for icon-only buttons, compact card action menus, single open-menu state, and performance counters.
- Verification: Release build compiles.

### Milestone 2

- Action: Replace resting global/selected module row text buttons with a small expand icon and compact Setting/Power/Remove icon menu.
- Verification: Full action commands remain routed through existing `assemblyActions`.

### Milestone 3

- Action: Replace resting segment row text buttons with the same expand icon menu and gate Dev construction buttons without hiding active cancel/removal controls.
- Verification: Active construction/removal rows still expose necessary controls.

### Milestone 4

- Action: Run validation and record results.
- Verification: `git diff --check` and Release build.

### Milestone 5

- Action: Polish left segment cards with a larger slot icon tile, custom sci-fi card frame, refined active Expand button, and a floating action panel with connector styling.
- Verification: Release build compiles and the existing segment action router calls remain unchanged.

### Milestone 6

- Action: Refactor left segment cards into balanced visual/info columns, enlarge the segment icon tile, and replace the large enabled status box with a compact bottom-row state indicator.
- Verification: `git diff --check` and Release build.

### Milestone 7

- Action: Move the segment enabled/disabled indicator into the top-right control column below Expand, remove the extra square LED from the bottom row, and leave the bottom row as module-slot dots only.
- Verification: `git diff --check` and Release build.

### Milestone 8

- Action: Move MainPage action icon textures into a `[StaticConstructorOnStartup]` asset cache, centralize icon paths and action-menu dimensions, and shorten local action tooltip fallbacks.
- Verification: `git diff --check` and Release build.

### Milestone 9

- Action: Refactor left segment cards into a three-part Visual/Info/Action Rail layout, remove visible online/enabled status text, and make the segment Setting icon represent Replace while locked until a segment swap command exists.
- Verification: `git diff --check` and Release build.

### Milestone 10

- Action: Split segment descriptors into requirement/removal lines and lightly polish the visualization panel segment nodes with state-sensitive frames, dividers, and compact action badges.
- Verification: `git diff --check` and Release build.

### Milestone 11

- Action: Unify segment Action Rail control sizes, fix segment power toggle state selection after partial disable, unlock optional segment action affordances where removal policy allows, and remove the framed plus/button look from overview nodes.
- Verification: `git diff --check` and Release build.

### Milestone 12

- Action: Centralize segment action availability and segment status visuals so optional installed segments no longer inherit required-slot locking, and overview nodes show Empty/On/Off status with the same semantics as the left segment cards.
- Verification: `git diff --check` and Release build.

### Milestone 13

- Action: Remove the shuttle overview legend labels now that node status glyphs carry the state meaning directly.
- Verification: `git diff --check` and Release build.

### Milestone 14

- Action: Align the left segment card Action Rail group to the segment icon tile top while preserving Expand/status relative spacing and shared menu behavior.
- Verification: `git diff --check` and Release build.

### Milestone 15

- Action: Investigate segment-slot replacement support, remove module-row floating menus, restyle function module rows as state cards, and anchor segment action menus to the actual Expand button.
- Verification: `git diff --check` and Release build.

### Milestone 16

- Action: Polish function module rows with a horizontal Installed/Power/Expand rail, and refit the selected module replacement panel into large-icon visual/info/action columns with status indicators.
- Verification: `git diff --check` and Release build.

### Milestone 17

- Action: Remove non-clickable power status icons from module action areas and move module install/online/offline status into lightweight info-column text.
- Verification: `git diff --check` and Release build.

### Milestone 18

- Action: Revert the Milestone 17 module-row visual treatment after review; restore the Milestone 16 Installed/Power/Expand rail and selected-module status icon layout.
- Verification: `git diff --check` and Release build.

### Milestone 19

- Action: Polish only the selected module replacement rows by aligning their icon/text rhythm with segment slot cards, removing the standalone boxed power-state indicator, and adding a lower-right running/off marker.
- Verification: `git diff --check` and Release build.

### Milestone 20

- Action: Polish only the compact top message bar so System Messages, Launch Diagnostics, Dev, status summary, and Expand share one fixed item width and the tab buttons use the standard V2 button visual treatment.
- Verification: `git diff --check` and Release build.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3
- [x] Milestone 4
- [x] Milestone 5
- [x] Milestone 6
- [x] Milestone 7
- [x] Milestone 8
- [x] Milestone 9
- [x] Milestone 10
- [x] Milestone 11
- [x] Milestone 12
- [x] Milestone 13
- [x] Milestone 14
- [x] Milestone 15
- [x] Milestone 16
- [x] Milestone 17
- [x] Milestone 18
- [x] Milestone 19
- [x] Milestone 20

## Surprises & Discoveries

- MainPage already had many `Widgets.ButtonInvisible` calls outside action buttons, mostly for row/card selection and header icons. The profiler counters now cover those too so action-button reduction is visible separately from row-selection hit regions.
- Selected module rows do not currently have a persistent selected-module field, so clicking a module row sets the existing focused-module state briefly and keeps row actions visible through the established assembly focus window.
- Segment-slot replacement is not currently implemented as a real backend path. The codebase has segment install and remove commands, but no ReplaceSegment/SwapSegment command, router entry, selection flow, construction kind, or read-model can-replace surface.
- Module replacement is implemented through `OpenReplaceModuleMenu`, `BeginModuleReplacementConstructionCommand`, `ReplaceModuleCommand`, and `ShuttleAssemblyConstructionKind.ModuleReplacement`.

## Decision Log

- Keep active construction and removal controls visible because hiding cancel/assign-worker controls during active operations would be a functional regression.
- Use icon-only card actions for the resting path; no large `...` or text-placeholder action buttons remain in module/segment rows.
- Treat the power icon as the action that will be executed: enabled rows show PowerOff to disable, disabled rows show PowerOn to enable.
- Do not introduce new command routing or read-model state; row body clicks select/focus and reuse existing assembly action router calls.
- Segment visual polish stays in `ShuttleControlMainPage.Segments.cs` and shared icon-menu polish stays in `ShuttleControlMainPage.Layout.cs`; no other pages inherit the new frame unless explicitly migrated later.
- Segment cards now reserve the top-right expand action area outside the two-column body, so the visual column and info column can stay close to equal width.
- Segment enabled/disabled display is now a compact LED-style state indicator in the bottom status row, not a bordered status badge that reads like a button.
- Segment enabled/disabled display belongs to the top-right control column under Expand; the bottom row is reserved for module-slot dots so the card does not read as visually noisy.
- MainPage no longer owns static `Texture2D` icon fields. Action icons are loaded by `ShuttleControlActionIconAssets`, which is marked `[StaticConstructorOnStartup]`.
- Action icon paths and action-menu sizing live in small centralized contract/style classes so the page code no longer repeats asset paths or core menu dimensions.
- Local action fallback tooltips stay short, using labels such as `Expand`, `Close`, `Manage`, and `Empty`.
- Segment cards now use a three-part layout: the Action Rail is excluded from the equal-width calculation so the Visual and Info columns stay balanced.
- Segment status is icon-only in the Action Rail; no visible `Online`/enabled text is drawn, which avoids Chinese text clipping and visual clutter.
- Segment action menus treat the Setting icon as Replace. Because the existing assembly router has no segment swap/replace command, installed segment Replace remains visible but disabled instead of falling back to Manage/Select behavior.
- Segment descriptor text now comes from shared requirement/removal helpers based on the segment slot model flags, so left cards and visualization nodes do not each maintain their own `required / locked` presentation strings.
- Visualization segment nodes are still lightweight selection cards, but installed and empty/optional states now use different frame colors and title emphasis.
- Segment menu power action now chooses Enable whenever the segment has any disabled installed module; this avoids the old partial-disable trap where required modules kept the segment from becoming "fully disabled" and the menu kept showing Disable.
- Optional installed segment Replace uses the same eligibility gate as Remove for now, because there is still no true segment swap construction route. The UI no longer applies required/locked rules to optional slots by mistake, but the action remains a not-wired placeholder until backend support exists.
- Overview nodes use cyan/blue-gray card colors instead of green card bodies, and their right-side marker is a passive unframed glyph rather than a framed plus button.
- Segment action availability now has one MainPage helper for Replace, Remove, and Toggle. Optional installed segment affordances are based on slot editability instead of the lower-level remove command's module-empty guard, while actual Remove clicks still route through the existing router.
- Segment status visuals now use one resolver for left cards and overview nodes: empty slots draw an empty glyph, installed enabled segments draw PowerOn/On, and installed disabled or partially disabled segments draw PowerOff/Off.
- The overview legend is intentionally removed because its Installed/Empty/Optional labels duplicated the node glyph semantics and added visual noise.
- Segment cards can pass an explicit Expand rect to the shared action menu helper. Module rows keep the default placement, while segment cards align their Action Rail group to the icon tile.
- Function module rows no longer use card-level floating menus. Row body clicks now select/focus only; explicit icon buttons perform install/replace/toggle/remove actions.
- Installed function module row Setting icons now mean module replacement. Empty module rows keep a direct install icon entry so module installation is not lost while replacing the old floating-menu interaction.
- The shared segment action menu now positions itself from `expandRect.xMax - menuWidth`, clamped to the card bounds, so it visually tracks the Expand button instead of drifting from older card-edge assumptions.
- Function module rows now reserve a horizontal right rail for Installed, Power state, and Expand. The row body still only selects/focuses; the Expand menu owns replace/install, enable/disable, and remove actions.
- Selected module replacement rows now use a large left icon tile, a separate info column, and a right control column. The control row starts at the same top as the info text and includes a non-clickable power-state indicator.
- Compact module-row menus anchor to the left of the Expand button, while taller segment cards still open below the Expand button.
- Module action areas now contain operation buttons only. The previous non-clickable boxed power indicator was removed because it read like a clickable action.
- Module state now lives in the info column as a small dot plus short text: Empty, Installed/On, or Installed/Off.
- Milestone 17's module-row visual direction was reviewed and rejected. The working UI has been returned to the Milestone 16 arrangement while keeping the code changes scoped to module row drawing only.
- Selected module replacement rows now reuse the segment-card padding and column-gap rhythm for their icon/text layout. Their non-clickable boxed power indicator was removed from the action area, while the Replace/Power/Remove buttons remain true operations.
- Selected module replacement rows now show current run/off state as a tiny lower-right marker: solid green for running, red outline for off.
- The compact top message bar now uses one item-width rule for tabs, the status summary, and Expand. Summary text no longer changes the chip width; different message severities change color/content only.

## Outcome / Handoff

- Resting MainPage module/segment rows no longer draw large text action buttons or `...` placeholders. Each card/row draws one small Expand icon button.
- Opening a card menu shows compact Setting, PowerOn/PowerOff, and Remove icon buttons for that card only.
- Global function module rows now draw a state-tinted card, a compact install-state indicator, and one direct icon action. Installed rows open module replacement directly; empty rows open module installation directly.
- Selected segment module rows no longer open a FloatMenu from the row body. Installed rows expose direct Replace, Power, and Remove icon buttons; empty rows expose a direct install icon button.
- Global function module rows now show three right-rail elements: an Installed/Empty indicator, a passive Power status indicator, and an Expand button. The Expand menu exposes Replace or Install plus Power and Remove where applicable.
- The selected module replacement panel now gives the left module icon tile visual weight comparable to the text column, with Replace/Power/Remove aligned to the top of the info column and a separate status icon in the same control area.
- Global function module rows now show direct operation buttons on the right: replace/install, enable/disable, and remove. Status no longer uses a boxed icon in that area.
- Selected module replacement rows also use only true operation buttons on the right. Current module state is shown in the info column, not as a faux button.
- Reverted Milestone 17 outcome: function module rows again use the Installed indicator, passive Power status indicator, and Expand button rail; selected module rows again include the passive status icon in the right control area.
- Segment cards route Setting to select/inspect installed segments or install empty segments, Power to segment module enablement, and Remove to segment removal when supported.
- Segment cards now use a taller row, custom dark cyan frame, larger 58-66 px icon tile, brighter selected/menu-open borders, and a floating horizontal action panel with a small connector to the Expand button.
- Left segment cards now use a balanced visual/info split. The left icon tile is substantially larger and visually weighted against the right title/subtitle/module indicator column.
- The large bordered enabled status box has been removed from segment cards. Module dots and a compact online/off/partial/missing state indicator now share the bottom status row.
- The compact online/off/partial/missing indicator has moved below the Expand button and uses its own vertical space, preventing Chinese text clipping while keeping the control area visually grouped.
- The selected module replacement panel now keeps operation buttons visually distinct from state. Current module state is a small lower-right marker, not a faux power button.
- The compact message bar now has V2-styled tab buttons with hover/pressed feedback and a fixed-width status summary item aligned with the Expand button.
- The segment card bottom row now draws only module-slot dots. The standalone square LED/power/text cluster was removed from that row.
- Action icon textures now load from `UI/ShuttleControl/Actions/*` through `ShuttleControlActionIconAssets`, with `BaseContent.BadTex` as a safe missing-icon fallback.
- `ShuttleControlMainPage` no longer has static `Texture2D` fields, addressing RimWorld's StaticConstructorOnStartup warning for the page type.
- Left segment cards now split into Visual Column, Info Column, and Action Rail. The bottom row is module dots only, and the Action Rail shows Expand plus an icon-only status indicator.
- The Expand button uses a lighter low-alpha background, thin/corner cyan accents, and lower resting icon alpha so it reads less like a standard square button.
- Installed segment card menus show Replace as a disabled Setting icon with a short locked tooltip until a real segment replace route exists; Power and Remove keep routing through existing segment module enablement and removal actions.
- Segment cards now render descriptor lines as `Requirement` and `Removal` rows, so required/locked cards display as two clear lines instead of a combined phrase.
- The shuttle overview segment nodes now use a slimmer sci-fi frame, a title divider, two descriptor lines, and a compact `+` action badge while preserving existing node click selection and connector behavior.
- Segment Action Rail status icons now use the same outer size as the Expand button, keeping the rail visually aligned while the status control remains non-clickable.
- Segment power toggling can recover from a partial/disabled state: if any installed module is disabled, the menu shows PowerOn/Enable and routes to `SetSegmentModulesEnabled(..., true)`.
- Overview nodes no longer draw a bordered `+` pseudo-button. Installed nodes show a small passive module-dot glyph; empty/optional nodes show a faint unframed slot glyph.
- Optional installed segment cards now show enabled Replace/Remove affordances unless the slot itself is required, fixed, locked, empty, or already in removal. Replace remains a not-wired placeholder until a segment swap backend exists.
- Overview node status glyphs now share the same status semantics as the left Action Rail: Empty, On, and Off are visually distinct and tooltiped with short labels.
- The bottom legend row in the shuttle overview no longer renders; the obsolete legend helper was removed.
- The segment card Expand button now uses the icon tile top as its vertical anchor. The status icon keeps its existing offset below Expand, so the Action Rail moves as a single group.
- When a segment action menu is open, the row-selection invisible hit region shrinks away from the floating action panel so icon action clicks are not intercepted by the card body.
- Segment replacement remains deliberately unwired: the UI investigation found no real segment swap command path, so this pass does not add or fake one.
- Active removal rows still show progress, assign-worker, and cancel controls.
- Construction cancel remains visible; Dev construction buttons render only in DevMode while hovering the construction card, unless `AlwaysDrawConstructionDevButtons` is flipped for explicit debugging.
- MainPage action rendering counters now report action buttons, disabled buttons, `ButtonInvisible` calls, and tooltip regions when performance summaries are enabled.
