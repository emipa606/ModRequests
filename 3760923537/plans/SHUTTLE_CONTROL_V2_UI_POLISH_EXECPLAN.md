# Shuttle Control V2 UI Polish ExecPlan

## Goal

Polish the Shuttle Control V2 interface without changing read-model,
command, runtime, or gameplay behavior.

## Current Task

Polish Shuttle Control V2 player-facing button feedback and visual consistency
without changing gameplay calculations or command behavior.

## Constraints

- UI-only changes.
- Do not change runtime logic, commands, read models, or gameplay behavior.
- Shared V2 UI elements should render consistently across pages.
- Build after changes.

## Progress

- 2026-05-06: Identified the clipped text cause in fixed-height summary metric
  tiles. Defense, Processing, and Medical pages each used a local copy of the
  same layout: a 16 px title rect and a 16 px value rect inside a compact card.
  If Chinese labels wrapped, the second line was clipped or overlapped the
  value row.
- 2026-05-06: Added shared single-line fitting and a shared metric tile drawer.
  Defense, Processing, and Medical summary rows now use the same renderer.
  Compact status cards also disable word wrap and fit labels to one line.
- 2026-05-06: Fixed shared system message rows. `DrawStatusBadge` was leaving
  `Text.Font` as `Small`, so the following message text was drawn into an
  18 px row with the wrong font and could clip Chinese text such as system
  status broadcasts. The row now restores text state and explicitly fits badge
  and message text as single-line Tiny labels.
- 2026-05-06: Further adjusted summary metric tiles after in-game feedback
  showed single-line Chinese text could still be vertically clipped. Defense,
  Processing, and Medical summary rows now use slightly smaller vertical
  padding, and the shared metric tile uses 20 px title/value rects with
  top-center anchoring instead of 16 px middle-centered labels.
- 2026-05-06: Fixed Surface Shield recharge-speed controls overflowing the
  shield control panel. The Defense page now gives the shield panel extra
  height only when the selected shield uses the Surface Shield recharge-speed
  control, and the recharge-speed card has enough vertical space for its
  buttons. The previous hardcoded `Apply speed`, `Reset`, preview, and reset
  tooltip strings were moved to keyed localization.
- 2026-05-06: Reclaimed vertical space in the selected-weapon control panel
  after the taller Surface Shield control reduced the lower panel height.
  Removed the dormant placeholder button from the visible layout and moved the
  fire-control placeholder into that second-row right slot.
- 2026-05-06: Fixed another batch of Chinese clipping in cargo and medical
  panels. Cargo logistics connection rows were only 36 px tall while drawing
  an icon, title, description, and status label; their text slots are now
  taller and the scroll stride matches the larger card. Medical patient cards
  no longer squeeze four vital rows into 52 px, and medical detail rows have
  larger title/status/summary text slots.
- 2026-05-07: Reworked the shared compact header status card renderer from an
  icon plus vertical meter into a full HUD frame progress card. The shared
  drawer now ignores the preserved icon/fill-color parameters, draws a dark
  complete track border, renders clockwise perimeter progress, and centers a
  fitted title plus percent label.
- 2026-05-07: Refined the compact header HUD frame meter. The frame now sits
  closer to the card edge, uses a lighter glow stack and a restrained max
  thickness, and draws both track and progress on a closed chamfered HUD path
  instead of a plain rectangular border.
- 2026-05-07: Replaced the header's separate CeleTech icon plus shuttle title
  text with the new transparent console logo wordmark. The header renderer now
  scans the logo texture's non-transparent pixel bounds, crops drawing to that
  content rect, and scales the visible content height to the existing brand
  row slot without changing header layout calculations. The Simplified Chinese
  stored-power compact status label was shortened from "蓄电量" to "电池" to
  avoid the problematic glyph.
- 2026-05-07: Enlarged the console logo rendering after in-game inspection by
  removing the old 48 px square-logo height cap and scaling the cropped
  wordmark against the whole brand row. HUD chamfer blocks now align to the
  same inside edges as the straight frame segments so cut corners meet the
  top/right/bottom/left lines cleanly.
- 2026-05-07: Narrowed the four compact header status cards instead of reducing
  their height. The status group now caps each card's target width and stays
  adjacent to the action buttons, freeing more horizontal brand-row space for
  the cropped console logo. Verified the English header labels are already the
  short forms: Power, Shield, Payload, Battery.
- 2026-05-07: Filled the V2 module and segment localization gaps by ensuring
  concrete and base DefInjected paths carry Simplified Chinese labels and
  descriptions for shuttle modules and segments. Habitat module display names
  now stay terse as "栖居模块 I-IV" while capacity and comfort wording remains
  in the hover descriptions.
- 2026-05-07: Moved the shared header page-switch and launch button tooltips to
  keyed localization and updated every V2 page copy to use those keys, removing
  the remaining hardcoded English/half-English tooltip text in the header.
- 2026-05-07: Recalculated the header first-row spacing from the console logo's
  scanned visible pixel bounds. The compact status cards now start after the
  logo's actual rendered width plus a small fixed gap instead of being pushed
  against the right-side action buttons, reducing the large blank space between
  the logo and the first HUD status card.
- 2026-05-07: Reworked the header status-card display semantics. The "电力"
  card now uses current grid-export/output watts divided by total reactor
  generation watts, with a detailed tooltip showing output, total generation,
  and ratio. Shield, payload, and battery cards also use more explicit detailed
  tooltips.
- 2026-05-07: Added a V2 display-layer localization helper for module, segment,
  slot, status, and description fallbacks. Main-page module/segment display,
  module tooltips, message substitutions, cargo logistics labels, and defense
  weapon labels now pass through that helper so English def labels can be
  resolved to Chinese without changing def names or gameplay IDs.
- 2026-05-07: Adjusted the header first row again to match the desired compact
  relationship: the four HUD status cards are right-aligned close to the action
  buttons, while the logo draws larger inside the expanded brand area to consume
  the leftover space.
- 2026-05-07: Removed the remaining visible DevMode shuttle gizmos requested
  from the in-game command row: forced V2 system update roll, holder manifest
  dump, non-Habitat test manifest clear, and SetShuttle failure injection arm.
- 2026-05-11: Added the V2 Settings page shell with localized version,
  author, and credits summary; a left settings-placeholder column; a center
  shuttle-preview placeholder; and right-side changelog/quick-guide panels.
  The page is registered through the V2 page def/read-model path and does not
  add live settings, shade recolor state, or gameplay behavior.
- 2026-05-11: Removed the duplicate Settings header mini summary cards so
  version, authors, and credits appear only in the requested second summary
  row. Confirmed the package id used for metadata lookup matches About.xml.
- 2026-05-11: Restored the Settings page first header row to the standard V2
  shuttle header composition: five status cards plus the shared four action
  icon buttons. Version, authors, and credits remain confined to the second
  Settings summary row.
- 2026-05-11: Replaced the V2 module install/replace definition FloatMenus
  with a modal card-selection window. The router now builds structured module
  candidates with stable def id, localization keys where defined, icon key,
  compatibility/unlock/install status, and a command-preserving install
  callback. Existing construction-order commands remain the mutation path.
- 2026-05-11: Added keyed UI text and module name/description keys for the
  module selection dialog, including Auto Worktable, Auto Kitchen, Cargo
  Locker, Cargo Logistics Core, and Refrigerated Cargo.
- 2026-05-11: Replaced the V2 segment install FloatMenu with a modal
  card-selection window. The router now builds structured segment candidates
  with stable segment def id, DefInjected display fallback, segment-slot icon
  key, compatibility/unlock/construction status, and a command-preserving
  install callback.
- 2026-05-16: Polished the Settings page body so the center preview is a clean
  shuttle visual only, moved the configuration summary above the Settings
  action buttons as decorated HUD-style rows, changed combat cooldown editing
  to an RPM/fire-rate presentation while preserving the saved cooldown
  multiplier, and added a Dev-only setting gate for active time-cost log
  printing.
- 2026-05-16: Tightened the RPM tuning row so the UI draw path no longer writes
  back to `WeaponCooldownMultiplier` unless the player clicks +/- while the
  row is enabled. Removed the remaining center preview scan lines so the
  Settings preview keeps only corner HUD decoration around the shuttle image.
- 2026-05-16: Fixed the Settings left-column overflow by anchoring the three
  action buttons to the bottom of the inner panel, giving the configuration
  summary only the remaining space above them, and adding a dedicated scroll
  state for compact summary rendering.
- 2026-05-16: Reworked the Settings right column from effective-setting/help
  text into update and gameplay-guide card lists. Added keyed detail cards for
  one in-development update and seven guide topics, with a localized scrollable
  detail dialog for the card bodies.
- 2026-05-16: Added root control read-model page availability for Medical,
  Prison Cell, and Processing. Medical and Prison Cell use existing profile
  sections, while Processing is derived during the existing module-slot
  projection from production-type installed modules. The V2 page menu now
  filters unavailable optional pages, and the dialog redirects back to Main if
  a currently open optional page becomes unavailable.
- 2026-05-16: Added a small unavailable-page notification guard so repeated
  external attempts to reopen the same missing optional page do not spam the
  neutral return-to-main message. Documented the Processing def-name fallback
  as secondary to `moduleTypeID=production`.
- 2026-05-16: Replaced the touched V2 page-menu, suspended-load notice,
  assembly-construction status, and Defense-page weapon/shield summary text
  with keyed localization. Defense weapon cards now display concrete fire rate
  as RPM derived from effective cooldown ticks, while combat tuning settings
  again present the saved field as a cooldown multiplier.
- 2026-05-22: Added shared V2 accent button helpers for compact command buttons
  and action-row buttons. Weapon, shield, medical action, and surgery selector
  action buttons now use the shared hover, pressed, border, and inner-highlight
  rendering while preserving disabled-click reject messages and existing
  command behavior.
- 2026-05-22: Audited V2 button drawing paths across player-visible pages and
  dialogs. Removed the remaining V2 `Widgets.ButtonText` calls by moving load
  cargo, cargo details, queued load, medical admission, habitat recreation,
  auto worktable policy, info-card, settings, paint, performance, and combat
  tuning actions onto shared V2 button helpers. Remaining direct
  `ButtonInvisible` calls are list/card selection surfaces, icon header
  controls, swatches, tutorial/message click regions, or helper internals.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the system-message row fix with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after increasing metric tile text rects with 0 warnings and 0 errors.
- `Languages/English/Keyed/CeleTech_Shuttle.xml` and
  `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml` parsed successfully
  after adding Surface Shield recharge-control button keys.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the shield recharge-control layout and localization fix with
  0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after removing the visible dormant weapon button and moving fire
  control into its slot with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the cargo logistics and medical card text-height polish with
  0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after replacing the module install/replace FloatMenus with the V2
  card-selection dialog with 0 warnings and 0 errors.
- Static scan confirmed `OpenInstallModuleMenu` and `OpenReplaceModuleMenu`
  now open `Dialog_ShuttleModuleSelectionV2`; remaining FloatMenus in the
  assembly router are segment selection, module quick actions, and hull armor
  material selection.
- XML parsing with `XmlDocument.Load` passed for all 127 XML files under
  `Languages` and `Defs` after adding the module selection keys.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the HUD frame compact status card change with 0 warnings and
  0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the chamfered HUD frame refinement with 0 warnings and 0 errors.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml` parsed successfully
  after changing the stored-power header label to "电池".
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the console logo header replacement with 0 warnings and
  0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after enlarging the header logo and inside-aligning chamfer blocks
  with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after narrowing the compact header status cards with 0 warnings and
  0 errors.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`,
  `Languages/English/Keyed/CeleTech_Shuttle.xml`,
  `Languages/ChineseSimplified/DefInjected/ShuttleModuleBaseDef/CeleTech_Shuttle.xml`,
  and `Languages/ChineseSimplified/DefInjected/ShuttleHabitatModuleDef/CeleTech_Shuttle.xml`
  parsed successfully after the V2 Chinese text coverage pass.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the V2 Chinese text coverage pass with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after recalculating the header first-row spacing with 0 warnings and
  0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the header status semantic, V2 localization-helper, and compact
  header layout pass with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after removing the visible DevMode shuttle gizmos with 0 warnings and
  0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after adding the Settings page shell with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed after adding the Settings page shell.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Settings summary de-duplication with 0 warnings and 0
  errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed after the Settings summary de-duplication.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after restoring the Settings header status cards with 0 warnings and
  0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed after restoring the Settings header status cards.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after replacing the segment install FloatMenu with the V2
  card-selection dialog with 0 warnings and 0 errors.
- XML parsing with `XmlDocument.Load` passed for all 127 XML files under
  `Languages` and `Defs` after adding the segment selection keys.
- Static scan confirmed `OpenInstallSegmentMenu` now opens
  `Dialog_ShuttleSegmentSelectionV2`; remaining FloatMenus in the assembly
  router are module quick actions and hull armor material selection.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the V2 accent-button consistency pass with 0 warnings and
  0 errors.
- `git diff --check` passed after the V2 accent-button consistency pass; Git
  reported existing line-ending warnings only.
- `rg -n "Widgets\.ButtonText" Source\UI\V2` returned no matches after the
  broader V2 button migration.
- `git diff --check` passed after the broader V2 button migration; Git
  reported existing line-ending warnings only.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the broader V2 button migration with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Settings preview/log polish, RPM combat-tuning UI, and
  Dev-only time-cost logging gate with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the RPM draw-path writeback fix and preview decoration reduction
  with 0 warnings and 0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Settings left-column overflow fix with 0 warnings and
  0 errors.
- `XmlDocument.Load` passed for the English and Simplified Chinese keyed
  localization files after adding update and gameplay-guide card bodies.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the Settings right-column info-card refactor with 0 warnings and
  0 errors.
- `XmlDocument.Load` passed for the English and Simplified Chinese keyed
  localization files after adding the unavailable-page message key.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after optional-page availability filtering with 0 warnings and
  0 errors.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the unavailable-page notification guard with 0 warnings and
  0 errors.
- `XmlDocument.Load` passed for the English and Simplified Chinese keyed
  localization files after the fire-rate/cooldown wording and keyed text
  polish.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed after the fire-rate/cooldown wording and keyed text polish with
  0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed after replacing the segment install FloatMenu with the V2
  card-selection dialog.

## Decision Log

- Compact metric cards should not auto-wrap labels because the card height is
  too small for a two-line title plus a value row.
- Prefer full label, then short label, then a single-line ellipsis fallback.
  Full text remains available through each card's existing tooltip.
- Keep the fix in shared V2 drawing helpers so pages stay visually consistent.
- Message-panel rows should preserve and restore global IMGUI text state. A
  small badge helper must not leak `Text.Font`, `Text.Anchor`, or word-wrap
  settings into the subsequent message body.
- For compact summary metrics, 16 px text rects are too tight for RimWorld's
  Chinese glyph rendering even when text is single-line. Use taller text rects
  and reduce tile padding before changing page logic.
- Surface Shield recharge-speed UI needs more vertical room than the old
  range-control UI. Keep the right-side panel dynamic by shield control type
  instead of forcing the taller layout on vanilla/range shields.
- The selected-weapon panel should stay within two rows of action buttons while
  the right-side shield panel is tall. Dormant remains unimplemented and should
  not reserve visible layout space.
- Chinese Tiny labels need at least about 18 px of vertical drawing space in
  these IMGUI panels. Avoid row layouts that derive text rows below that height,
  especially compact multi-line cards such as logistics rows and patient vitals.
- Compact header status cards should stay behind the shared
  `DrawCompactStatusCard` entry point so all pages keep their current
  header layout, tooltip ownership, and caller contracts while the visual
  treatment changes.
- Header HUD meter value emphasis should come primarily from perimeter length
  and glow intensity. Thickness increases only slightly so full values stay
  bright without becoming visually heavy.
- The console logo asset has large transparent padding, so header drawing
  should use scanned alpha bounds and UV cropping instead of drawing the full
  texture into a fitted rect.
- Cropped wordmark height should be constrained by the full brand row and
  available width, not the old square icon size. Chamfer approximations should
  be aligned to the frame interior so diagonal blocks share endpoints with the
  straight border segments.
- Header status cards should not consume all horizontal space between the logo
  and action buttons. A capped status-card width keeps labels readable while
  giving the logo more room to scale.
- Module and segment names should come from DefInjected labels/descriptions
  whenever possible. UI code should only own shared control tooltips such as
  header commands, keeping gameplay state and command paths untouched.
- Habitat labels should avoid front-loaded density/capacity descriptors in the
  visible list. Put those details in the description tooltip so the main module
  rows stay compact and consistent.
- Header spacing should be based on the logo's visible alpha bounds rather than
  a broad brand reserve. The status cards should sit near the rendered wordmark,
  while any extra horizontal slack can remain between the status group and the
  right-side action buttons.
- The top "电力" card should describe exportable power, not abstract stored
  charge or raw generation alone. Use existing read-model fields only:
  `GridExportWatts / ReactorGenerationWatts`, clamped safely for display.
- V2 display text should have a UI-layer fallback map for known shuttle def
  names, type ids, and common English labels/descriptions. This keeps player
  text localized even if a DefInjected path misses, without changing def names
  or business state.
- The final header row composition should keep action buttons fixed on the
  right, align the status group just to their left, and let the logo scale up in
  the remaining left-side brand area.
- Dev diagnostic/recovery helpers can remain in code, but the requested
  hazardous or noisy gizmos should not be exposed in the player command row.
- Settings-page player text should be localized through keyed translations and
  read-model rows. The first version should remain a shell: no real setting
  toggles, no persisted shade color, and no external markdown ingestion.
- The Settings page should use the second header row for mod identity summary
  instead of repeating the same values in the compact top HUD cards.
- Settings should keep the same first-row shuttle status-card/header-action
  composition as the other V2 pages; mod identity belongs in the second row.
- Module install/replace selection should be a UI-shell change only. The
  candidate window may improve browsing, descriptions, icons, and disabled
  states, but actual install/replacement must still enter the existing
  construction-order commands and final assembly mutation validation.
- Module candidate display can use keyed names/descriptions for known current
  modules and fall back to DefInjected labels/descriptions for broader
  installable defs. Stable def names remain the install ids for save and
  command compatibility.
- Segment install selection should stay a UI-only wrapper over the existing
  segment construction command. Candidate cards may expose locked,
  incompatible, and construction-blocked states, but available segment clicks
  must still call `BeginSegmentConstructionCommand`.
- Segment candidate display should use stable segment def names as ids and
  DefInjected label/description fallback for visible text, avoiding new
  save/runtime identifiers or assembly mutation paths.
- Settings-page configuration summaries should live in the left navigation
  column so the center panel can remain a focused shuttle visual and future
  paint/presentation surface.
- Global combat cooldown tuning should be presented as inverse RPM/fire-rate
  multiplier in the UI (`RPM = 1 / cooldownMultiplier`) without changing the
  saved field or runtime resolver semantics.
- Active timing log output should require both RimWorld Dev Mode and a
  dedicated persisted Dev switch; `EnableUIProfiler` remains separate from
  explicit log printing.
- UI rows that present derived values must not normalize or rewrite persisted
  settings during ordinary draw calls; derived RPM only writes its inverse
  cooldown multiplier after explicit player interaction.
- Settings left-column buttons should reserve their own bottom-aligned block;
  configuration summaries may scroll or compact, but must never push buttons
  outside the panel frame.
- Settings right-column long-form content should be represented as read-model
  card keys and localized detail dialogs. The right side should not duplicate
  effective setting summaries that already live in the left summary or
  dedicated settings dialogs.
- Optional page visibility belongs in the root control read model, not in the
  page-menu draw logic. Reuse existing profile sections where they already
  exist; for Processing, derive the flag while projecting already-copied module
  slots so the UI does not walk live assembly state.
- The unavailable-page redirect should notify once per missing page incident,
  not once per draw or per accidental repeated external page assignment.
- Concrete weapon status pages can display fire rate as RPM because they have a
  weapon-specific effective cooldown. Global combat tuning should keep the
  explicit `WeaponCooldownMultiplier` wording so players do not confuse a
  global multiplier with a specific weapon's absolute RPM.
- Keyed localization should replace page-menu/status/read-model strings in the
  touched V2 code paths. Larger legacy dialogs that still use local `T(...)`
  helpers remain outside this small polish pass.
- Player action buttons should converge on shared V2 helpers even in modal
  configuration flows. Direct `ButtonInvisible` remains acceptable for
  full-row selection, icon-only header commands with existing hover/tooltip,
  color swatches, and other controls where the visual surface is not a
  rectangular action button.
- Settings-specific button tinting can keep its selected/danger/transparent
  color semantics, but the actual hover, pressed, border, tooltip, and text
  state cleanup should come from the shared V2 button core.

## Outcome

- Summary metric tiles no longer rely on page-local fixed 16 px wrapped labels.
- Defense, Processing, and Medical summary rows share the same compact metric
  tile behavior.
- Top compact status cards also avoid wrapped/clipped titles.
- System message rows now keep status badge and broadcast text within their
  fixed-height row across every V2 page that uses the shared message panel.
- Summary metric cards now have more vertical room for Chinese title/value
  glyphs while keeping the same shared look across Defense, Processing, and
  Medical pages.
- Surface Shield recharge-speed buttons stay inside the shield control panel,
  and their visible text now comes from localization keys.
- The selected-weapon control panel now shows hold fire, force attack, clear
  target, and fire control in two rows; the dormant placeholder no longer
  consumes visible space.
- Cargo logistics rows and medical patient/detail cards now reserve enough
  height for Chinese glyphs instead of relying on 14-16 px text rectangles.
- Top compact status cards now render as dark HUD frame meters with a complete
  rectangular track, clockwise perimeter progress, and centered title/percent
  text. Existing page calls, tooltips, data calculations, and layouts are
  unchanged.
- The same compact status cards now use a closed chamfered frame, tighter
  2.0-4.5 px core progress thickness, smaller glow layers, and a frame rect
  contracted by 4 px to better fill the available card height.
- Header branding now uses `Textures/Icon/Console/Logo_transparent.png` as a
  cropped wordmark in place of the old separate icon/title pair. The battery
  status card label now reads "电池" in Simplified Chinese.
- The header wordmark is visibly larger in the first row, and HUD card cut
  corners now sit flush with the straight frame lines.
- The four compact header status cards are narrower and right-aligned near the
  action buttons, leaving more first-row space for the console logo.
- V2 module/segment labels and hover descriptions now have Simplified Chinese
  coverage through DefInjected localization, including terse Habitat display
  names and Chinese segment names.
- Page-switch and launch header button hover text now uses keyed Chinese
  localization across every V2 page.
- The first-row logo-to-status-card gap is now a fixed small visual gap derived
  from the logo's actual rendered size, so the brand and HUD cards read as one
  coordinated header row.
- The top "电力" HUD card now displays exportable-power ratio with a detailed
  output/generation tooltip, and other header status cards have clearer Chinese
  detail tooltips.
- Module, segment, slot, status, and description text on the V2 main display
  now has Chinese display-layer fallback mapping for the common shuttle
  modules and segments visible to players.
- The header status group is again tight to the right-side action buttons, and
  the logo is drawn larger in the expanded brand area to reduce visible empty
  space.
- The four requested DevMode command-row buttons are no longer emitted as
  gizmos.
- The Settings page now appears in the V2 page switcher. It keeps the header
  and shared message panel framing, shows version/authors/credits in the top
  summary area, and presents settings placeholders, a shuttle-preview
  placeholder, and localized changelog/guide content without gameplay changes.
- Settings summary content is no longer duplicated in top mini cards; the
  second summary row remains the single visible source for version, authors,
  and credits.
- Settings first-row header status cards and action icons now match the
  standard V2 pages, while the body shell and second-row mod summary are
  unchanged.
- Module install and replace actions now open a V2 modal card selector instead
  of a module-definition FloatMenu. Cards show icon, localized module text,
  status, and an install button; locked, already installed, incompatible, and
  construction-blocked choices are disabled.
- Existing module installation, replacement, construction progress, hull
  material selection, cancellation, and final mutation behavior remain routed
  through the pre-existing command/construction paths.
- Segment install now opens a V2 modal card selector instead of a segment
  definition FloatMenu. Cards show segment icon, localized segment text via
  DefInjected fallback, status, and an install button; locked, incompatible,
  and construction-blocked choices are disabled.
- Existing default segment install, segment construction progress, cancellation,
  and final assembly mutation behavior remain routed through the pre-existing
  command/construction paths.
- Settings page center preview is now a clean, enlarged shuttle image with
  subtle HUD decoration only. Appearance/performance summary text moved out of
  the center panel.
- Settings page left column now shows three decorated configuration rows above
  the performance, combat tuning, and paint buttons.
- Combat tuning now exposes weapon fire rate as `Weapon RPM` in the UI, while
  continuing to store and apply `WeaponCooldownMultiplier`.
- Load-cargo read-model slow-build logging and the shuttle tick profiler now
  stay silent unless Dev Mode is active and `[DEV] Time-cost logging` is
  enabled.
- The RPM row now only changes `WeaponCooldownMultiplier` on enabled +/- clicks,
  and the Settings center preview no longer draws horizontal decoration lines.
- Settings left-column action buttons now stay inside the panel at reduced
  42 px height, while the configuration log above them scrolls when vertical
  space is tight and uses a shorter "Immediate" apply summary.
- Settings right column now shows an "Updates" card list above a "Gameplay
  guide" card list. Clicking each card opens `Dialog_ShuttleInfoCardDetail`,
  whose title/body text comes from keyed English and Simplified Chinese
  localization.
- Medical, Prison Cell, and Processing page entries now appear only when the
  current root read model says the corresponding module capability is present.
  If one of those pages becomes invalid while open, Shuttle Control returns to
  the Main page and shows a localized neutral message instead of leaving the
  user on an empty/invalid page.
- Repeated attempts to force the same unavailable optional page no longer
  repeatedly emit the return-to-main message until that page becomes available
  again.
- The Defense page now shows `Fire rate: {0} RPM` for weapon cards and selected
  weapon detail, using `3600 / effectiveCooldownTicks` for display only.
- The combat tuning dialog again shows `Weapon cooldown multiplier` with the
  existing multiplier field, tooltip, sanitizer, and runtime semantics intact.
- Page-menu labels, the suspended load-cargo notice, assembly construction
  status labels, and the touched Defense summary/tooltip text now resolve from
  English and Simplified Chinese keyed XML.
- V2 player-facing action buttons in cargo loading, cargo bay details, queued
  loading, medical admission, habitat recreation config, auto worktable policy,
  settings dialogs, and info-card dialogs now share V2 hover, pressed, border,
  disabled, tooltip, and top-highlight behavior.
- V2 no longer has direct `Widgets.ButtonText` calls. Remaining direct
  `ButtonInvisible` calls are intentionally scoped to row/card selection,
  icon command surfaces, swatches, placeholder page switching, tutorial or
  message click regions, and the shared helper internals.
