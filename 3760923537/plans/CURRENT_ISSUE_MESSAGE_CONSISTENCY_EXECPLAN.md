# Current Issue Message Consistency

## Purpose / Big Picture

Make the Settings-page message area use the same shared issue presentation as the other shuttle pages, make English and Simplified Chinese issue text semantically equivalent, and distinguish resource states as depleted (available count 0), low (available count 1 through 9), and inaccessible (stock exists but no eligible stock can be obtained).

## Scope

- Replace the Settings-only legacy message renderer with the existing shared message panel composition.
- Preserve Settings-owned scroll/tab state and issue navigation behavior.
- Align the recently revised Chinese issue titles/details with matching English meanings.
- Rename the no-module patient/prisoner issues to “No medical bay” and “No prison cell”.
- Add a Medical Bay full issue when an installed bay has no free patient slots.
- Split pending-treatment medicine issues into depleted, low, and inaccessible states using mutually exclusive precedence.
- Keep resource thresholds explicit: depleted at 0; low at 1-9; no low-resource issue at 10 or more.
- Add separate general/Habitat food and Prisoner food depleted/low issues.
- Count Prisoner food whenever live prisoners are held, independent of current hunger, while respecting Prison Cell supply settings, the quality cap, and active refrigerated-source rules.
- Read food and medicine availability from the Cargo-owned cached supply projection; do not add a tick scanner, UI holder scan, or per-pawn `WillEat` stock scan.
- Remove the obsolete `SystemMessages` tracking/conversion/cache pipeline and the Settings-only message-panel wrapper after all still-useful notices are represented by current issues or launch diagnostics.
- Preserve the three operational Cargo dependency notices as focused current issues before deleting their legacy system-message builder.

## Non-Goals

- Do not change medical admission, treatment, Cargo withdrawal, holder ownership, launch, rollback, or save/load behavior.
- Do not add persistent state or modify `AssemblyState`, `ShuttleProfile`, or `RuntimeState`.
- Do not merge every historical `SystemMessages` notice into current issues.
- Do not remove the unified `V3SharedMessagePanel`; remove only the legacy system-message source/adapter pipeline and page-specific wrapper.
- Do not introduce a shared page superclass or grow a controller class.
- Do not change prisoner hunger thresholds, `WillIngestStackCountOf`, or nutrition application. The related Prison Cell plan owns the correction from a minimum threshold to a maximum food-quality cap.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/UI_V3_BOUNDARY_REFACTOR_EXECPLAN.md`

## Architecture Constraints

- UI continues to consume read-only issue/read models and does not mutate medical or Cargo truth.
- Medical issue classification uses already projected counts and capacity only.
- Shared presentation remains a composed service; no page inheritance hierarchy is added.
- Current issues remain current-state diagnostics; resolved tracked messages remain outside the normal current-issue tab.

## Touched Files

- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsMessagePanel.cs`: compose the shared message panel.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsSectionPanel.cs`: pass the shared draw context.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsPageState.cs`: own shared panel state.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsRowDrawer.cs`: remove the obsolete Settings-only message-row renderer if unused.
- `Source/UI/ShuttleControl/Shell/Messages/ShuttleIssueNavigationHandler.cs`: include Settings panel state in navigation/collapse handling.
- `Source/UI/Common/Issues/ShuttleCurrentMedicalIssuesBuilder.cs`: add full/depleted/low/inaccessible mutually exclusive issues.
- `Source/UI/Common/Issues/ShuttleCurrentFoodSupplyIssuesBuilder.cs`: emit general/Habitat food depleted and low issues.
- `Source/UI/Common/Issues/ShuttleFoodSupplyIssueAnalyzer.cs`: cached read-only food counting over copied Cargo and Prisoner read models.
- `Source/UI/Common/Issues/ShuttleCurrentIssuesReadModelBuilder.cs`: compose the focused food issue builder.
- `Source/UI/Common/Issues/ShuttleCurrentPrisonIssuesBuilder.cs`: emit Prisoner-specific food stock issues and avoid duplicate generic feeding rows when depletion is the cause.
- `Source/UI/Common/Issues/ShuttleCurrentCargoDependencyIssuesBuilder.cs`: preserve actionable Habitat, refrigerated auto-transfer, and worktable logistics dependencies as current issues.
- `Source/UI/ShuttleControl/Pages/Settings/V3SettingsSectionPanel.cs`: compose the unified shared panel directly.
- `Source/UI/ShuttleControl/Pages/Main/V3MainPage.cs`: compose the unified panel directly after removing its forwarding-only wrapper.
- Legacy system-message builders, tracker, cache, row cache, presentation model, and dead shared-row plumbing: remove after migration.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly include the new focused issue files.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: matching English issue text and new keys.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: approved Chinese issue text and new keys.
- `plans/CURRENT_ISSUE_MESSAGE_CONSISTENCY_EXECPLAN.md`: implementation record.

## Migration / Save-Load Risk

The issue rows themselves add no persisted state. The related Prison Cell policy correction renames the development Scribe label from `minimumFoodPreferability` to `maximumFoodPreferability` and reads the old label for compatibility. Holder records, runtime buckets, world objects, and skyfaller payloads remain unchanged.

## Implementation Plan / Milestones

### Milestone 1: Shared Settings presentation

- Replace Settings-only row drawing with `V3SharedMessagePanel` composition.
- Add Settings state/navigation coverage without a superclass.
- Verify all registered pages now use the same message presentation.

### Milestone 2: Medical issue states and bilingual copy

- Add Medical Bay full when `HasMedicalBay`, capacity is positive, and free slots are zero.
- For pending treatment, classify medicine in this order: inaccessible when physical stock exists but allowed stock is zero; depleted when physical stock is zero; low when allowed stock is 1-9.
- Update both languages for all approved recent issue wording.

### Milestone 3: Verification and review

- Build Release, validate content, run diff hygiene, and inspect static trigger precedence.

### Milestone 4: Event-cached food issues

- Count general food from ordinary loaded cargo and active refrigerated cargo when a
  humanlike occupant is aboard, independent of current hunger or Habitat dining state.
- Count Prisoner food separately using the existing supply policy whenever live prisoners are
  held, independent of the automatic-feeding hunger threshold.
- Emit depleted at 0 and low at 1-9, with bilingual text.
- Reuse the Cargo-owned supply snapshot so repeated UI draws do not rescan stacks.

### Milestone 5: Legacy system-message removal

- Migrate actionable Cargo dependency notices into focused current issues.
- Make Settings compose `V3SharedMessagePanel` directly and remove its obsolete wrapper.
- Remove `SystemMessages`, its historical tracker/builders/cache, shared-row conversion cache, and unused page-input/count plumbing.
- Keep developer diagnostics and launch diagnostics on their typed read models.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

## Manual Test Matrix

Not required for holder/cargo/launch behavior because no mutation path changes. UI/manual checks remain required:

- Settings message panel matches Main/Cargo styling, tabs, severity colors, expansion, and navigation.
- No medical bay with held patients shows “No medical bay”, not “Medical bay full”.
- Installed bay with zero free slots shows “Medical bay full”.
- Pending treatment with 0 total stored medicine shows “Stored medicine depleted”.
- Pending treatment with physical medicine but 0 patient-allowed medicine shows “Stored medicine inaccessible”.
- Pending treatment with 1-9 allowed medicine shows “Stored medicine low”.
- Pending treatment with 10 or more allowed medicine shows no medicine stock issue.
- English and Simplified Chinese convey the same state for every changed row.
- General/Habitat food: 0 shows depleted; 1-9 shows low; 10+ shows neither.
- Prisoner food: ineligible tiers, disallowed refrigerated sources, inactive cold cargo, drugs, and food rejected by `WillEat` are excluded.
- Prisoner food issues appear whenever live prisoners are held, even above the existing automatic-feeding threshold.
- Repeated draws with unchanged Cargo reuse the same supply snapshot and read only aggregate counts.

## Progress

- [x] 2026-07-11: Diagnosed the Settings-only legacy renderer and split message sources.
- [x] 2026-07-11: Confirmed Medical Bay read models expose capacity, free slots, total loaded medicine, and patient-allowed medicine counts.
- [x] 2026-07-11: Replaced the Settings-only message rows with the composed shared panel and added Settings-owned tab/navigation state.
- [x] 2026-07-11: Added mutually exclusive Medical Bay full and medicine depleted/low/inaccessible current issues.
- [x] 2026-07-11: Synchronized English and Simplified Chinese meanings for the recently revised Prison, Medical, Defense, Refrigeration, and Assembly issue text.
- [x] 2026-07-11: Release build, content validation, static search, and diff hygiene completed successfully.
- [x] 2026-07-11: Added cached general and Prisoner food stock issues using the copied Cargo snapshot.
- [x] 2026-07-11: Re-ran Release build, content validation, key parity, static legacy-name search, and diff hygiene after food issue integration.
- [x] 2026-07-11: Migrated Habitat food, refrigerated auto-transfer, and auto-worktable logistics dependencies into typed current issues.
- [x] 2026-07-11: Removed the legacy `SystemMessages` model, tracker, builders, timed cache, row-conversion cache, dead page-input/count plumbing, and Settings-specific panel wrapper.
- [x] 2026-07-11: Renamed tutorial/current-tab terminology from system messages to current issues and removed obsolete localization keys.
- [x] 2026-07-11: Release build and content validation passed after legacy removal.
- [x] 2026-07-11: Removed the remaining `V3MainIssuePanel` thin wrapper, composed the unified panel directly on Main, and deleted 17 bilingual keys left behind by the retired panel/history UI.
- [x] 2026-07-11: Replaced demand-gated food/medicine classification with the Cargo-owned
  event-invalidated supply projection. Cockpit/loaded humanlike occupants now make general
  food stock relevant; live prisoners make policy-capped food relevant; installed Medical
  Bay or Prison Cell treatment capability makes medicine stock relevant.

## Surprises & Discoveries

- The existing key named `MedicalBayMedicineLow` is triggered only when allowed medicine is zero, so its name does not match its current behavior.
- `LoadedCargoMedicineTotalCount` and `LoadedCargoMedicineAllowedCount` already provide the two dimensions needed to distinguish depleted stock from inaccessible stock without exposing Cargo holders.
- The old Settings renderer was the only remaining direct player-facing reader of `ControlModel.SystemMessages`; removing it also removed the only use of its bespoke message-row drawing methods.
- Prisoner feeding has no fixed maximum item-count setting: need begins below 80% food, manual feeding stops at 95%, and actual item count is bounded by `WillIngestStackCountOf` plus `NutritionWanted`.
- The reported Prisoner limit means maximum food quality, not item count. The former implementation modeled it as a minimum threshold and therefore allowed progressively better fallback food in the wrong direction.
- The earlier food analyzer still required active hunger/dining and crossed every relevant
  pawn against every food stack. This prevented an empty inventory from becoming relevant and
  was unnecessary for stock classification.
- The legacy system-message pipeline still rebuilt and historically tracked messages even though normal panels consumed typed current issues. Its converted shared rows survived only as an unused input count and as extra rows in developer diagnostics.

## Decision Log

- 2026-07-11: Treat stock states as mutually exclusive: inaccessible when stock exists but eligible count is zero; depleted when total stock is zero; low when eligible count is 1-9.
- 2026-07-11: Use projected read-model counts only; do not query or mutate Cargo holders from issue builders.
- 2026-07-11: Add Settings to shared panel state handling instead of introducing a Settings-specific derivative or superclass.
- 2026-07-11: Use `cargoSnapshot.HasTransporter` as the current read-side access gate; when no transporter projection is available, report medicine as inaccessible rather than depleted.
- 2026-07-11: Show Medical Bay full only for an installed bay with positive capacity and zero free slots; the no-bay issue remains distinct.
- 2026-07-11: Interpret the Prisoner-specific warning against the existing need threshold and actual eligibility policy, not against all nutrition-giving cargo and not as a new feeding cap.
- 2026-07-11: Supersede the copied `ShuttleCargoSnapshot` stack analyzer with the Cargo-owned
  supply snapshot. UI issue builders read aggregate counts only; no issue builder may inspect
  a `ThingOwner`, create a periodic runtime scanner, or use `WillEat` to classify stock.
- 2026-07-11: Prisoner issue eligibility uses the same fixed `MealAwful` lower bound and configured maximum-quality cap as actual Cargo withdrawal.
- 2026-07-11: Keep `V3SharedMessagePanel` as the unified presentation component; remove the obsolete system-message source/adapter pipeline rather than creating another Settings panel.
- 2026-07-11: Preserve operational Cargo dependency information as focused current issues before deleting the legacy Cargo system-message builder.
- 2026-07-11: Developer diagnostics now show only `ShuttleDeveloperDiagnosticModel`; resolved-message history is intentionally removed instead of being maintained as a hidden second diagnostic model.
- 2026-07-11: Treat page-local wrappers that only forward to `V3SharedMessagePanel` as removable legacy structure; Main and Settings now compose the unified panel directly.

## Outcome / Handoff

- Current state: Settings directly composes the same typed current-issue/launch-diagnostic panel used by the other registered pages. The old system-message history and conversion pipeline has been removed. Medical issues distinguish no bay, full bay, stored medicine inaccessible, depleted, and insufficient; general/Habitat and Prisoner food issues distinguish depleted from insufficient and reuse cached Cargo snapshots; actionable Cargo logistics dependencies are typed current issues.
- Resource definitions: depleted means total stored medicine is 0; insufficient means obtainable medicine is 1-9; inaccessible means the Cargo source is unavailable or physical medicine exists but none is allowed by patient medical-care settings.
- Localization: English and Simplified Chinese both contain 2,989 unique keyed entries and express matching meanings for all changed rows.
- Verification: Release build passed with 0 warnings and 0 errors; content validation passed 167 XML files with 0 failures; static search found no legacy `SystemMessages` model/source references; `git diff --check` passed with repository line-ending conversion notices only.
- Manual verification: not run because this environment does not host an interactive RimWorld session. The UI/status matrix above remains required before release.
- Not changed: medical admission/treatment execution, Cargo withdrawal, holders, launch, save/load, runtime state, and controller responsibilities.
- Follow-up: food and medicine issue relevance is now inventory-driven. The implementation is
  recorded and verified in `plans/CARGO_SUPPLY_STATUS_CACHE_EXECPLAN.md`; actual feeding and
  treatment eligibility behavior remains unchanged.
