# UI V3 Visual Parity Plan

Status: Prompt 3B Main header legacy silhouette correction complete
Date: 2026-06-02

This plan restores the visual style of the current V3 shuttle control UI using the old backup UI only as a visual reference.

Old visual reference:

`E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI`

Current targets:

- `Source/UI/V3`
- `Source/UI/Common`

This plan does not authorize behavior changes. It is scoped to presentation-layer parity only.

## Hard Rules

- The old UI is a visual reference only.
- Do not reintroduce `UI.V2`, `ShuttleControlV2*`, `Dialog_*V2`, `LegacyBridge`, fallback routing, V2 router logic, V2 page identity, or V2 view state.
- Do not restore `Source/UI/V2`.
- Do not create new `Compatibility`, `Fallback`, `Adapter`, `Bridge`, or `LegacyBridge` classes.
- Do not perform the future `Source/UI/V3 -> Source/UI/ShuttleControl` rename in these visual parity PRs.
- Do not change page logic, read models, actions, runtime systems, save/load, cargo backend, holder transfer, launch transfer, transporter behavior, or cache behavior.
- Do not hardcode new player-facing strings. Use localization keys.
- Do not hardcode texture paths in page drawing code. Icon/image references must be resolved from XML-configured keys/defs or an existing V3/Common icon service.
- Do not write super classes. Split visual work into small helpers with narrow responsibilities.
- Common visual helpers must be model-free. They may accept drawing inputs such as `Rect`, text, colors, texture/icon, tooltip, selected state, enabled state, severity, progress value, and callbacks. They must not accept shuttle read models, page models, actions, controllers, or runtime objects.
- Page-specific drawers may accept page models only within their page namespace.

## Audit Summary

The backup UI contains two useful categories:

- Old V2 visual implementation under `Backup/UI/V2`, including page drawers and shared visual drawers.
- Earlier V3/Common files under `Backup/UI/V3` and `Backup/UI/Common`, useful for comparison but not authoritative if they contain old fallback or LegacyBridge residue.

The current UI has the intended V3/Core architecture, but some visual polish has regressed toward sparse panel outlines. The highest-value visual patterns to restore are:

- Dark framed page chrome with consistent inner padding.
- Header command buttons with icon tiles, hover/disabled feedback, and consistent sizing.
- Summary/status cards with colored left rails, icon tiles, meter bars, and tooltip regions.
- Main page segment and module cards with icon tiles, status badges, selection states, action button layout, and scroll affordances.
- Visualization node cards and connector lines with stronger hierarchy and icon treatment.
- Message panels with compact row styling instead of debug-like box presentation.
- Repeated list/detail/action panels across Cargo, Crew, Medical, PrisonCell, Defense, Processing, ExternalModules, and Settings.

Image/icon parity is part of visual parity. Each visual PR must inventory all referenced icons/textures for the affected page, identify old hardcoded paths, and migrate usage to XML-configured icon keys or an existing V3/Common resolver without bringing back V2 registries.

## Old To Current Mapping

| Old visual reference | Current target | Visual payload to migrate | Notes |
| --- | --- | --- | --- |
| `Backup/UI/V2/ShuttleControlV2Style.cs` | `Source/UI/Common/ShuttleUIStyle.cs` | Core colors, panel fills, accent colors, text colors, hover/disabled colors, badge alphas | Rename concepts to neutral Common style names. Do not keep V2 type names. |
| `Backup/UI/V2/ShuttleControlV2LayoutUtility.cs` | `Source/UI/Common/ShuttleUILayout.cs` plus small future helpers | Icon/text buttons, icon fallback, panel/card primitives, text fitting, meter helpers | Keep helpers model-free. Split if `ShuttleUILayout` grows too broad. |
| `Backup/UI/V2/ShuttleControlV2MeterDrawer.cs` | Future Common meter primitive, or narrow additions to `ShuttleUILayout.cs` | Compact status cards, meter bars, normalization, rail accents | Do not accept shuttle model objects. |
| `Backup/UI/V2/ShuttleControlV2HeaderStatusUtility.cs` | Current V3 page header model/formatter code | Tooltip wording and status summary format | Tooltip text must stay in page/read-model formatter layers, not Common drawing helpers. |
| `Backup/UI/V2/Common/ShuttleControlHeaderCommandButtonDrawer.cs` | `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs` plus Common button primitive | Header button layout, icon tile, hover/disabled visuals, tooltip handling | Button primitive can be Common; command ownership remains V3 shell. |
| `Backup/UI/V2/Common/ShuttleControlPageChromeDrawer.cs` | `Source/UI/V3/Shell/ShuttlePageFrame.cs`, `Source/UI/V3/Shell/ShuttlePageFrameLayout.cs` | Page frame, header/body/message spacing, consistent borders | V3 frame owns shell layout; Common only owns drawing primitives. |
| `Backup/UI/V2/Common/ShuttleControlStatusCardDrawer.cs` | Common status card primitive and V3 page headers | Colored status cards, label/value hierarchy, selected/disabled states | Must accept plain text/color/icon/progress inputs only. |
| `Backup/UI/V2/Common/ShuttleControlSummaryMetricRibbonDrawer.cs` | Common metric ribbon primitive and page header drawers | Metric ribbons, compact value blocks, severity color | Do not embed page-specific metric calculation in drawing code. |
| `Backup/UI/V2/Common/ShuttleControlMessagePanelHost.cs` | `Source/UI/V3/Shared/V3SharedMessagePanel.cs`, `V3SharedMessageRowDrawer.cs`, Main message panel | Message panel layout, row density, status strip, scroll handling | Keep message model shape V3-native. |
| `Backup/UI/V2/Common/ShuttleControlTooltipUtility.cs` | `Source/UI/Common/ShuttleUITooltip.cs` | Tooltip region behavior | Keep neutral. |
| `Backup/UI/V2/Common/ShuttleControlMetricFormatter.cs` | `Source/UI/Common/ShuttleUIMetricFormatter.cs` | Mass, capacity, power, percent formatting | Formatting only; no page state. |
| `Backup/UI/V2/Common/ShuttleControlLocalizationUtility.cs` | `Source/UI/Common/ShuttleUIText.cs` | Translation helper patterns | No hardcoded English/Chinese strings. |
| `Backup/UI/V2/ShuttleControlV2IconRegistry.cs` and old hardcoded texture paths | `Source/UI/V3/Shell/Icons/ShuttleControlV3IconRegistry.cs`, XML icon defs | Icon key coverage and visual parity | Do not restore V2 registry. Texture keys/paths should be XML-configured. |

## Main Page Mapping

| Old visual reference | Current target | Visual payload to migrate |
| --- | --- | --- |
| `Backup/UI/V2/MainPage/ShuttleControlMainPage.Header.cs` | `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs`, `V3MainSummaryPanel.cs`, `V3MainStatusPanel.cs` | Header spacing, shuttle name hierarchy, summary/status card layout, icon tiles, meter bars |
| `Backup/UI/V2/MainPage/ShuttleMainHeaderPanelDrawer.cs` | `V3MainHeaderPanel.cs`, Common status card primitive | Header panel chrome and card rhythm |
| `Backup/UI/V2/MainPage/ShuttleControlMainPage.Segments.cs` | `V3MainSegmentListPanel.cs`, `V3MainSegmentCardDrawer.cs` | Segment card layout, icon tile, status badge, action rail, selected/hover states |
| `Backup/UI/V2/MainPage/ShuttleMainSegmentListPanelDrawer.cs` | `V3MainSegmentListPanel.cs`, `V3MainSegmentCardDrawer.cs`, `V3MainIconTileDrawer.cs`, `V3MainSlotDotsDrawer.cs` | Segment list polish, scroll affordance, install/enable/disable controls, icon treatment |
| `Backup/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs` | `V3MainModuleGridPanel.cs`, `V3MainModuleCardDrawer.cs`, `V3MainSelectedModulePanel.cs` | Module cards, selected module list, replace/remove/enable buttons, status badges |
| `Backup/UI/V2/MainPage/ShuttleMainModuleGridPanelDrawer.cs` | `V3MainModuleGridPanel.cs`, `V3MainModuleCardDrawer.cs` | Module grid cards, category grouping, selected state, disabled/running styling |
| `Backup/UI/V2/MainPage/ShuttleMainSelectedModulePanelDrawer.cs` | `V3MainSelectedModulePanel.cs` | Selected module card layout and action stack |
| `Backup/UI/V2/MainPage/ShuttleMainVisualizationPanelDrawer.cs` | `V3MainVisualizationPanel.cs`, `V3MainFrameDrawer.cs`, `V3MainIconTileDrawer.cs` | Node card styling, connector lines, icon tiles, selected state, status rails |
| `Backup/UI/V2/MainPage/ShuttleMainBottomInfoPanelDrawer.cs` | `V3MainIssuePanel.cs`, `Source/UI/V3/Shared/V3SharedMessagePanel.cs` | System message panel layout and row styling |
| `Backup/UI/V2/MainPage/ShuttleMainExternalRuntimeBadgeDrawer.cs` | `V3MainExternalRuntimePanel.cs` | External runtime badges, status chips, compact visual grouping |
| `Backup/UI/V2/MainPage/ShuttleMainAssemblyConstructionTextResolver.cs` | `V3MainConstructionPanel.cs`, `V3MainText.cs` | Construction status wording only through localization/read model formatting |
| `Backup/UI/V2/MainPage/ShuttleMainLayoutUtility.cs` and `ShuttleMainLayoutResult.cs` | Existing V3 Main page layout classes/panels | Spatial proportions, panel gaps, scroll column sizing | Port proportions carefully; do not move page logic into layout utility. |

## Page Mapping

| Page | Old visual reference | Current V3 target | Visual parity focus |
| --- | --- | --- | --- |
| Cargo | `Backup/UI/V2/CargoPage/ShuttleCargoPageHeaderDrawer.cs` | `Source/UI/V3/Pages/Cargo/V3CargoHeader.cs` | Header status cards, summary metrics, action button rhythm |
| Cargo | `ShuttleCargoBayListDrawer.cs`, `ShuttleCargoBayCardBuilder.cs` | `V3CargoLogisticsPanel.cs`, `V3CargoBayModelBuilder.cs`, cargo list/detail panels | Bay cards, capacity meters, cold/filter badges, selected state |
| Cargo | `ShuttleCargoStackListBuilder.cs`, `ShuttleCargoStackDetailDrawer.cs` | `V3CargoStackListPanel.cs`, `V3CargoStackDetailPanel.cs` | Stack row density, item icons, mass/count badges, detail panel hierarchy |
| Cargo | `ShuttleCargoLogisticsPanelDrawer.cs`, `ShuttleCargoActionPanelDrawer.cs` | `V3CargoLogisticsPanel.cs`, current cargo action launchers/dialogs | Logistics graph/links, action buttons, disabled feedback |
| Cargo dialogs | Old V2 load/unload/config/quantity dialogs as visual reference only | `Source/UI/V3/Shared/Dialog_ShuttleCargoLoadV3.cs`, `Dialog_ShuttleQueuedLoadV3.cs`, `Dialog_ShuttleCargoTransferV3.cs`, `Dialog_ShuttleCargoBayConfigV3.cs`, `Dialog_ShuttleCargoQuantityUnloadV3.cs` | Dialog chrome, rows, summary panes, buttons; no V2 dialog classes |
| Crew | `Backup/UI/V2/CrewPage/ShuttleCrewPageHeaderDrawer.cs` | `Source/UI/V3/Pages/Crew/V3CrewHeader.cs` | Header card/ribbon parity |
| Crew | `ShuttleCrewRosterListDrawer.cs`, `ShuttleCrewMemberDetailDrawer.cs`, `ShuttleCrewActionPanelDrawer.cs`, `ShuttleCrewVisuals.cs` | `V3CrewListPanel.cs`, `V3CrewDetailPanel.cs`, `V3CrewActionPanel.cs`, `V3CrewCardDrawer.cs`, `V3CrewPanelDrawer.cs`, `V3CrewVisuals.cs` | Pawn cards, status chips, health/need rows, action panel buttons |
| Crew unload | Old passenger unload selector/dialog path as visual reference only | `Source/UI/V3/Pages/Crew/Unload/Dialog_ShuttleCrewUnloadV3.cs`, `V3CrewUnloadCardDrawer.cs` | Unload card styling and batch controls |
| Medical | `Backup/UI/V2/MedicalPage/ShuttleMedicalPageHeaderDrawer.cs` | `Source/UI/V3/Pages/Medical/V3MedicalHeader.cs` | Header cards, medical status summary |
| Medical | `ShuttleMedicalPatientListDrawer.cs`, `ShuttleMedicalPatientDetailDrawer.cs`, `ShuttleMedicalBayStatusPanel.cs`, `ShuttleMedicalTreatmentActionPanel.cs` | `V3MedicalPatientListPanel.cs`, `V3MedicalDetailPanel.cs`, `V3MedicalAdmissionPanel.cs`, `V3MedicalActionPanel.cs`, `V3MedicalPanelDrawer.cs` | Patient cards, status panel, procedure rows, action buttons |
| Medical dialogs | Old medical admission/surgery selector visuals | `Source/UI/V3/Pages/Medical/Dialogs/Dialog_ShuttleMedicalAdmissionV3.cs`, `Dialog_ShuttleMedicalSurgerySelectorV3.cs` | Dialog row density, disabled reasons, material/status chips |
| PrisonCell | `Backup/UI/V2/PrisonCellPage/ShuttlePrisonCellPageHeaderDrawer.cs` | `Source/UI/V3/Pages/PrisonCell/V3PrisonCellHeader.cs` | Header status cards |
| PrisonCell | `ShuttlePrisonerRosterDrawer.cs`, `ShuttlePrisonCellActionPanelDrawer.cs`, `ShuttlePrisonCellStatusFormatter.cs` | `V3PrisonCellListPanel.cs`, `V3PrisonCellWorkerPanel.cs`, `V3PrisonCellActionPanel.cs`, `V3PrisonCellPanelDrawer.cs` | Prisoner cards, worker cards, action buttons, operation status |
| Defense | `Backup/UI/V2/DefensePage/ShuttleDefensePageHeaderDrawer.cs` | `Source/UI/V3/Pages/Defense/V3DefenseHeader.cs` | Header metrics and shield/weapon summary |
| Defense | `ShuttleDefenseShieldControlPanel.cs`, `ShuttleDefenseWeaponSectionDrawer.cs`, `ShuttleDefenseSelectedWeaponCommandPanel.cs`, `ShuttleDefenseStatusFormatter.cs` | `V3DefenseShieldPanel.cs`, `V3DefenseSystemPanel.cs`, `V3DefenseActionPanel.cs`, `V3DefensePanelDrawer.cs`, weapon builders/panels | Shield controls, weapon rows, selected weapon actions, ammo/status badges |
| Processing | `Backup/UI/V2/ProcessingPage/ShuttleProcessingPageHeaderDrawer.cs` | `Source/UI/V3/Pages/Processing/V3ProcessingHeader.cs` | Header metrics and status cards |
| Processing | `ShuttleProcessingWorkbenchListDrawer.cs`, `ShuttleProcessingRecipeQueueDrawer.cs`, `ShuttleProcessingActionPanelDrawer.cs` | `V3ProcessingWorkTablePanel.cs`, `V3ProcessingActionPanel.cs`, `V3ProcessingPanelDrawer.cs` | Workbench cards, recipe queue rows, policy/action buttons |
| ExternalModules | `Backup/UI/V2/ExternalModulesPage/ShuttleExternalModulesDeclarationColumnDrawer.cs`, `ShuttleExternalModulesInstalledColumnDrawer.cs`, `ShuttleExternalModulesSelectedColumnDrawer.cs` | `Source/UI/V3/Pages/ExternalModules/V3ExternalModulesListPanel.cs`, `V3ExternalModulesDetailPanel.cs`, `V3ExternalModulesPanelDrawer.cs` | Three-column structure, cards, selected details, provider panels |
| ExternalModules | `ShuttleExternalModuleCardDrawer.cs`, `ShuttleExternalModuleActionButtonDrawer.cs`, `ShuttleExternalModuleProviderPanelHost.cs` | `V3ExternalModuleDetailsSummaryDrawer.cs`, `V3ExternalModuleDetailsProviderDrawer.cs`, `V3ExternalModulesProviderPanelHost.cs`, `V3ExternalModulesProviderCommandStrip.cs` | Module cards, provider panel chrome, command strip buttons |
| Settings | `Backup/UI/V2/ShuttleControlSettingsPage.cs` | `Source/UI/V3/Pages/Settings/V3SettingsPage.cs`, `V3SettingsNavigationPanel.cs`, `V3SettingsSectionPanel.cs`, `V3SettingsRowDrawer.cs` | Navigation list, section panels, row density, toggles/sliders/buttons |
| Settings dialogs | `Dialog_ShuttlePerformanceSettings.cs`, `Dialog_ShuttleCombatTuningSettings.cs`, `Dialog_ShuttlePaintSettings.cs` | `Source/UI/V3/Pages/Settings/Dialogs/Dialog_ShuttlePerformanceSettingsV3.cs`, `Dialog_ShuttleCombatTuningSettingsV3.cs`, `Dialog_ShuttlePaintSettingsV3.cs` | Dialog chrome, row controls, preview panels |

## Icon And Image Migration Rules

Each visual parity PR must include an icon/image sub-audit for its page:

1. List old icon keys and texture paths used by the reference drawer(s).
2. List current V3 icon keys and XML defs for the same visuals.
3. Add missing icon keys to XML/def configuration only when needed.
4. Resolve icons through the V3/Common icon service or page icon key resolver.
5. Do not call the old V2 icon registry.
6. Do not place hardcoded texture paths inside page drawer logic.
7. Keep icon key selection separate from drawing code. Page-specific resolvers may map model/category/status data to neutral icon keys; Common primitives only draw a supplied `Texture2D` or fallback text.

Current candidates:

- `Source/UI/V3/Shell/Icons/ShuttleControlV3IconRegistry.cs`
- `Source/UI/V3/Shell/Icons/ShuttleControlV3IconService.cs`
- `Source/UI/V3/Pages/Main/V3MainIconKeyResolver.cs`
- XML icon definitions under `Defs/ModularShuttle/UI/`

## Common Primitive Boundaries

Allowed Common visual primitive examples:

- Panel frame drawer
- Card frame drawer
- Status card drawer
- Metric ribbon drawer
- Meter/progress bar drawer
- Icon tile drawer
- Icon text button drawer
- Badge/chip drawer
- Section header drawer
- Message row drawer
- Scroll list row chrome drawer

Common primitives may accept:

- `Rect`
- label/value/secondary text
- color/accent/severity
- icon texture or fallback text
- tooltip string
- progress value
- selected/hovered/enabled/disabled state
- simple callbacks for button clicks when appropriate

Common primitives must not accept:

- `ShuttleController`
- page model/read model types
- action interfaces
- runtime state
- cargo backend objects
- holder or launch transfer objects
- V2 types

Page-specific V3 helpers may translate page models into primitive draw calls, but must remain small and page-owned.

## Recommended PR Sequence

### PR-VIS-01: Common visual primitives

Scope:

- Add or adjust small Common/V3 visual primitives for panel frames, card frames, icon tiles, status cards, meters, badge chips, command buttons, and message rows.
- Use old V2 shared drawers as visual reference only.
- Keep helpers model-free.
- Inventory shared icon/image needs and XML configuration gaps.

Old references:

- `Backup/UI/V2/ShuttleControlV2Style.cs`
- `Backup/UI/V2/ShuttleControlV2LayoutUtility.cs`
- `Backup/UI/V2/ShuttleControlV2MeterDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlHeaderCommandButtonDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlStatusCardDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlSummaryMetricRibbonDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlMessagePanelHost.cs`

Current targets:

- `Source/UI/Common/ShuttleUIStyle.cs`
- `Source/UI/Common/ShuttleUILayout.cs`
- `Source/UI/Common/ShuttleUITooltip.cs`
- Possible new small Common visual files, each with one narrow responsibility.

### PR-VIS-02: Global command bar visual parity

Scope:

- Restore top command button style, icon tile treatment, sizing, hover/disabled states, and page-switch button presentation.
- Keep routing and command execution unchanged.

Old references:

- `Backup/UI/V2/Common/ShuttleControlHeaderCommandButtonDrawer.cs`
- Page header drawers that call command buttons.

Current targets:

- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs`
- Common icon text button primitive from PR-VIS-01.

### PR-VIS-03: Main header and summary

Scope:

- Restore Main page title/header spacing, summary metric cards, compact status cards, icon tiles, meters, and tooltips.
- Inventory Main header icons and move missing path/key data into XML configuration.

Old references:

- `Backup/UI/V2/MainPage/ShuttleControlMainPage.Header.cs`
- `Backup/UI/V2/MainPage/ShuttleMainHeaderPanelDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlStatusCardDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlSummaryMetricRibbonDrawer.cs`

Current targets:

- `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainSummaryPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainStatusPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainIconKeyResolver.cs`

### PR-VIS-04: Main segment and module cards

Scope:

- Restore segment card list, module grid, selected module panel, action button stack, status chips, icon tiles, slot dots, and selected/hover/disabled states.
- Restore visualization node card styling and connector line hierarchy.
- Inventory all Main segment/module icons and make missing mappings XML-configured.

Old references:

- `Backup/UI/V2/MainPage/ShuttleControlMainPage.Segments.cs`
- `Backup/UI/V2/MainPage/ShuttleControlMainPage.Modules.cs`
- `Backup/UI/V2/MainPage/ShuttleMainSegmentListPanelDrawer.cs`
- `Backup/UI/V2/MainPage/ShuttleMainModuleGridPanelDrawer.cs`
- `Backup/UI/V2/MainPage/ShuttleMainSelectedModulePanelDrawer.cs`
- `Backup/UI/V2/MainPage/ShuttleMainVisualizationPanelDrawer.cs`

Current targets:

- `Source/UI/V3/Pages/Main/V3MainSegmentListPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainSegmentCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleGridPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainModuleCardDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSelectedModulePanel.cs`
- `Source/UI/V3/Pages/Main/V3MainVisualizationPanel.cs`
- `Source/UI/V3/Pages/Main/V3MainFrameDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainIconTileDrawer.cs`
- `Source/UI/V3/Pages/Main/V3MainSlotDotsDrawer.cs`

### PR-VIS-05: Main message panel

Scope:

- Restore system message panel row density, status rail, text hierarchy, scrolling, and empty-state presentation.
- Keep message source/read model unchanged.

Old references:

- `Backup/UI/V2/MainPage/ShuttleMainBottomInfoPanelDrawer.cs`
- `Backup/UI/V2/Common/ShuttleControlMessagePanelHost.cs`

Current targets:

- `Source/UI/V3/Pages/Main/V3MainIssuePanel.cs`
- `Source/UI/V3/Shared/V3SharedMessagePanel.cs`
- `Source/UI/V3/Shared/V3SharedMessageRowDrawer.cs`
- `Source/UI/V3/Shared/V3SharedMessageSummaryDrawer.cs`

### PR-VIS-06: Cargo page

Scope:

- Restore Cargo header, bay cards, stack list/detail, logistics panel, and action panel visual parity.
- Include cargo dialog visual parity only for cargo page-owned presentation, not backend behavior.
- Inventory cargo icons/images and XML-configure missing mappings.

Current targets:

- `Source/UI/V3/Pages/Cargo/*`
- `Source/UI/V3/Shared/Dialog_ShuttleCargo*V3.cs`
- `Source/UI/V3/Shared/V3Cargo*`

### PR-VIS-07: Crew page

Scope:

- Restore Crew header, roster cards, detail panel, action panel, health/need issue rows, and unload dialog visual parity.
- Inventory pawn/status/role icons and XML-configure missing mappings where applicable.

Current targets:

- `Source/UI/V3/Pages/Crew/*`
- `Source/UI/V3/Pages/Crew/Unload/*`
- `Source/UI/V3/Pages/Crew/Dialogs/*`

### PR-VIS-08: Medical page

Scope:

- Restore Medical header, patient list, patient detail, admission panel, action panel, procedure status, admission dialog, and surgery selector visual parity.
- Do not change medical runtime, admission commands, surgery action behavior, or cargo medicine handling.

Current targets:

- `Source/UI/V3/Pages/Medical/*`
- `Source/UI/V3/Pages/Medical/Dialogs/*`

### PR-VIS-09: PrisonCell page

Scope:

- Restore PrisonCell header, prisoner roster cards, worker panels, action panel, status chips, and operation feedback visuals.
- Do not change prisoner occupancy, feeding, tending, carrying, ejection, or launch transfer behavior.

Current targets:

- `Source/UI/V3/Pages/PrisonCell/*`

### PR-VIS-10: Defense page

Scope:

- Restore Defense header, shield control panel, weapon sections, selected weapon command panel, ammo/status badges, and targeting/action button visuals.
- Do not change shield runtime, weapon runtime, targeting, ammo logistics, or combat tuning behavior.

Current targets:

- `Source/UI/V3/Pages/Defense/*`

### PR-VIS-11: Processing page

Scope:

- Restore Processing header, worktable cards, recipe queue rows, production policy button/dialog visuals, and action panel polish.
- Do not change workbench runtime, bills, recipes, or production policy behavior.

Current targets:

- `Source/UI/V3/Pages/Processing/*`
- `Source/UI/V3/Pages/Processing/Dialogs/*`

### PR-VIS-12: ExternalModules page

Scope:

- Restore ExternalModules column layout, module cards, selected detail panel, provider panel chrome, and provider command strip.
- Do not change external module provider/runtime API behavior.

Current targets:

- `Source/UI/V3/Pages/ExternalModules/*`
- `Source/UI/V3/Shell/ModelProviders/ExternalModules/*`

### PR-VIS-13: Settings page

Scope:

- Restore Settings navigation, section panels, rows, toggles/sliders/buttons, preview panels, and performance/combat/paint dialog visuals.
- Do not restore any V2/V3 UI mode selection row.
- Do not change persisted settings semantics except through existing settings UI behavior.

Current targets:

- `Source/UI/V3/Pages/Settings/*`
- `Source/UI/V3/Pages/Settings/Dialogs/*`

## Validation For Each Visual PR

Static checks:

```powershell
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|LegacyBridge|Compatibility|Fallback|Adapter|Bridge" Source/UI/V3 Source/UI/Common Source/Core -g "*.cs"
rg -n "Source\\UI\\V2|UI\\V2" Source/CMC_Shuttle_Extension.csproj
git diff --check
```

Expected:

- No V2 UI references.
- No LegacyBridge/Compatibility/Fallback/Adapter classes.
- No `Source/UI/V2` project includes.
- Any incidental word hits must be classified as non-architecture comments or unrelated domain text before merge.

Build:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Build is required for any PR that changes C# source. For this Prompt 0 document-only step, Release build is optional and may be skipped because no C# source is changed.

Manual validation for visual PRs:

- Open the affected page in RimWorld.
- Capture before/after screenshots.
- Compare against the old backup visual reference.
- Confirm no red errors in the RimWorld dev log during the affected page navigation.
- Do not claim full manual smoke unless the full checklist was actually run.

## Prompt 0 Acceptance

- Create `plans/UI_V3_VISUAL_PARITY_PLAN.md`.
- Do not modify C# source.
- Run `git diff --check`.
- Release build may be skipped with the explicit note that this step is docs-only.

## Prompt 1 Outcome

Completed on 2026-06-02.

Scope completed:

- Added neutral visual tokens to `Source/UI/Common/ShuttleUIStyle.cs` for column card colors, header command button color, time/settings/info/icon fallback colors, action row states, and shared visual metrics.
- Added `Source/UI/Common/ShuttleUIPanelChrome.cs` for model-free panel title, compact title, inner rect, empty message, and centered empty message drawing.
- Added `Source/UI/Common/ShuttleUIActionButtonDrawer.cs` for model-free normal, primary, danger, accent, tinted, action-row, and accent action-row buttons.
- Added `Source/UI/Common/ShuttleUIHeaderCommandButtonDrawer.cs` for model-free square/icon header command buttons.
- Added `Source/UI/Common/ShuttleUIStatusBadgeDrawer.cs` for model-free status badges and square indicators.
- Updated `Source/CMC_Shuttle_Extension.csproj` with explicit compile includes for the new Common visual helper files.

Behavior note:

- Prompt 1 intentionally did not wire these helpers into page code. Page behavior, read models, actions, runtime, save/load, cargo backend, holder transfer, and launch transfer were not changed.

## Prompt 2 Outcome

Completed on 2026-06-02.

Scope completed:

- Updated `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs` to use the neutral `ShuttleUIHeaderCommandButtonDrawer` square/icon command button primitive.
- Converted the global Load Cargo, Task Queue, Page Switch, and Launch command visuals from wide icon/text buttons to compact header-style icon buttons.
- Preserved the existing V3 icon service lookups: `load_cargo`, `task_queue`, `view_switch`, and `launch`.
- Preserved existing localized tooltips and action callbacks.
- Added a localized-label fallback initial for missing icons without introducing old V2 icon registries or hardcoded texture paths.

Behavior note:

- Prompt 2 did not change launch/load/queued-load logic, modal launchers, action services, page routing, read models, runtime, save/load, cargo backend, holder transfer, or launch transfer.

## Prompt 3 Outcome

Completed on 2026-06-02.

Scope completed:

- Updated `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs` to use a taller old-UI-like status row, a compact summary row, clearer title spacing, and subtle blue title accent lines.
- Updated `Source/UI/V3/Pages/Main/V3MainStatusPanel.cs` so Main status cards use the old header meter palette tokens from `ShuttleUIStyle` for power, shield, cargo, battery, and armor.
- Updated `Source/UI/V3/Pages/Main/V3MainSummaryPanel.cs` spacing to match the status card rhythm.
- Updated `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs` so header status/summary cards have tighter old-UI-like text positioning and small Common `ShuttleUIStatusBadgeDrawer` square indicators.

Behavior note:

- Prompt 3 did not modify segment card, module card, selected module panel, issue panel, read model, action, runtime, save/load, cargo backend, holder transfer, or launch transfer code.
- Prompt 3 did not introduce a Main mega renderer; each touched class still owns only its existing header/status/summary/panel drawing responsibility.

## Prompt 3B Outcome

Completed on 2026-06-02.

Source of the visual regression:

- `Source/UI/V3/Shell/ShuttlePageFrame.cs` reserved a standalone global command bar strip before drawing every page.
- `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs` painted that entire strip as a header background, leaving an empty black band with only four command icons on the right.
- Main then drew its own header underneath, producing the incorrect three-layer silhouette.

Scope completed:

- Updated `Source/UI/V3/Shell/ShuttlePageFrame.cs` so Main no longer reserves the standalone global command bar strip.
- Kept the standalone global command bar for non-Main pages.
- Updated `Source/UI/V3/Shell/Chrome/ShuttleGlobalCommandBar.cs` with a small `DrawCommandTiles` path that draws only the existing four icon commands into a caller-supplied rect.
- Updated `Source/UI/V3/Pages/Main/V3MainPage.cs` to use a compact Main-specific header height instead of the shared full header height.
- Updated `Source/UI/V3/Pages/Main/V3MainHeaderPanel.cs` to draw a compact old-UI-like header band: left brand/title plaque, middle compact metric chips, right command icon tiles, and a lower telemetry row.
- Updated `Source/UI/V3/Pages/Main/V3MainPanelDrawer.cs` card text positioning so compact chips and telemetry cells fit the shorter header.

Behavior note:

- Prompt 3B preserved existing load cargo, queued load, page switch, and launch actions.
- Prompt 3B did not modify segment card, module card, selected module panel, issue panel, read model, action service, modal launcher, runtime, save/load, cargo backend, holder transfer, or launch transfer code.
- Prompt 3B did not introduce a Main mega renderer; shell chrome, header layout, and card primitive responsibilities remain separated.

Next recommended step:

`PROMPT 4 - Main Segment / Module Card Visual Parity`
