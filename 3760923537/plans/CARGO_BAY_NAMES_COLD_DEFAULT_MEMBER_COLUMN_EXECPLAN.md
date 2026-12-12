# Cargo Bay Names, Refrigerated Defaults, And Member Column Polish

## Purpose / Big Picture

Make cargo-related names follow the active RimWorld language through the existing unified display-name resolver, make newly configured refrigerated cargo start with an explicit empty automatic-transfer filter, and make the passenger table describe pawn type rather than claim that the same text is a cargo bay.

## Scope

- Route ordinary and refrigerated cargo-bay display names through `ShuttleAssemblyDisplayTextResolver`.
- Preserve player-authored cargo-bay names while treating generated default names as language-dependent UI text.
- Recognize legacy saved Chinese and English generated ordinary-bay names.
- Default new/fallback refrigerated auto-transfer configuration to `use custom filter` with all items disallowed.
- Localize load-dialog destination labels and use a `Type` column on the passenger tab.
- Keep cargo ownership, loading, transfer, capacity, and rollback behavior unchanged.

## Non-Goals

- Do not change cargo holder ownership or move any item.
- Do not change transporter queue, Enroute, launch, rollback, or arrival behavior.
- Do not redesign the cargo configuration window.
- Do not translate player-authored custom names.
- Do not introduce a second display-name framework or a large coordinator class.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `plans/LOAD_CARGO_UI_DENSITY_BATCH_POLISH_EXECPLAN.md`
- `plans/HOTFIX_REFRIGERATED_CARGO_CUSTOM_CORPSE_FILTER_EXECPLAN.md`

## Architecture Constraints

- Cargo truth remains behind the cargo backend/controller boundary.
- `AssemblyState` stores only durable player configuration; translated defaults are presentation concerns.
- UI continues to read snapshots/read models and write through commands.
- `ShuttleAssemblyDisplayTextResolver` remains the single UI entry for installed Def and cargo-bay display names.
- Refrigerated filter defaults alter admission policy only; no holder transfer path is changed.

## Touched Files

- `Source/AssemblyState/ShuttleCargoRegionConfigState.cs`: distinguish generated default labels from custom labels and migrate legacy generated names.
- `Source/Snapshots/ShuttleCargoRegionSettingsSnapshot.cs`: expose whether an ordinary bay label is custom.
- `Source/Core/ShuttleCargoRegionSettingsSnapshotBuilder.cs`: project raw label configuration without baking a translation.
- `Source/Presentation/ShuttleCargoRegionReadModel.cs`: carry custom-label identity into UI.
- `Source/Snapshots/ShuttleCargoSnapshot.cs`: expose whether a refrigerated module label is custom.
- `Source/Core/ShuttleControllerCargoFacade.cs`: preserve custom-label identity in refrigerated snapshots.
- `Source/UI/Common/ShuttleAssemblyDisplayTextResolver.cs`: add focused cargo-bay name methods to the existing unified entry.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoBayModelBuilder.cs`: consume unified cargo-bay names.
- `Source/UI/ShuttleControl/Pages/Cargo/V3CargoProjectionKeyBuilder.cs`: invalidate the cached cargo projection when the active language changes.
- `Source/AssemblyState/ShuttleRefrigeratedCargoConfigState.cs`: initialize new refrigerated configs with an explicit empty filter.
- `Source/Cargo/Refrigerated/ShuttleRefrigeratedCargoAutoTransferConfig.cs`: provide the same empty-filter default when no durable config exists.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadAvailablePanel.cs`: choose `Bay` or `Type` by active tab.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadText.cs`: localize destination text and keep passenger row content aligned with `Type`.
- `Source/UI/ShuttleControl/Shared/V3CargoLoadSearchFilter.cs`: search the localized destination text shown to the player.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: Chinese table/destination strings.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: English table/destination strings.

## Migration / Save-Load Risk

Adds two booleans to ordinary cargo-region configuration: whether the label is custom and whether that classification has been initialized. Existing labels matching the former generated forms `Cargo Bay N` or `货舱 N` migrate to a language-dependent default. Other non-empty labels migrate as custom and remain unchanged. No Scribe labels are removed or renamed. Refrigerated saved configurations remain authoritative; only newly created configurations and missing-config fallback use the new empty custom filter.

## Implementation Plan / Milestones

### Milestone 1: Unified names

- Action: stop persisting translated ordinary defaults, carry custom-label identity, and resolve both ordinary and refrigerated names in the existing UI resolver.
- Prohibited: do not localize player custom labels.
- Verification: build and inspect the label projection chain.

### Milestone 2: Refrigerated default

- Action: create an enabled custom ThingFilter with `SetDisallowAll` for new/missing refrigerated configuration.
- Prohibited: do not overwrite an existing saved custom or Def-backed filter.
- Verification: inspect snapshot flags/filter and run content validation.

### Milestone 3: Load-table semantics

- Action: localize destination text; show `Type` for passengers and `Bay` for cargo; pawn rows show pawn type only.
- Prohibited: do not change selection/admission behavior.
- Verification: build and use the manual UI matrix below.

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

- New shuttle, ordinary cargo bay: Chinese shows `货舱 N`; English shows `Cargo Bay N` after language/restart refresh.
- Existing save with generated Chinese or English bay label: changing language changes the displayed default.
- Custom ordinary/refrigerated bay name: language change leaves the custom name unchanged.
- New refrigerated cargo module: automatic transfer is enabled, custom filter is enabled, and no item category is allowed.
- Existing refrigerated cargo module with a saved filter: saved enable/filter state is unchanged.
- Passenger tab: column reads `类型/Type` and rows show colonist, animal, or mech type.
- Cargo tab: column reads `舱位/Bay` and destinations are localized.
- Loading/unloading smoke test: selection, queue creation, load completion, and unloading remain unchanged; no item duplication or loss.

## Progress

- [x] Investigated the existing unified naming entry and bypasses.
- [x] Milestone 1 complete.
- [x] Milestone 2 complete.
- [x] Milestone 3 complete.
- [x] Automated verification complete.

## Surprises & Discoveries

- Ordinary generated bay names were translated before persistence, so a language change could not distinguish a default name from a player-authored one.
- Refrigerated snapshots did not expose whether their label came from player configuration or a Def fallback.
- The passenger table's `Bay` cells actually contained pawn type labels, not an assigned holder or compartment.
- The cargo-page projection cache did not include active language, so the new resolver also required a language-aware cache key.

## Decision Log

- 2026-07-20: Extend `ShuttleAssemblyDisplayTextResolver` instead of adding a cargo-only naming framework.
- 2026-07-20: Preserve explicit saved refrigerated filters; apply the new disallow-all rule only to new or missing configurations.
- 2026-07-20: Rename the passenger column to `Type` because the current model has no truthful assigned-bay value for those rows.
- 2026-07-20: Keep existing saved refrigerated filters authoritative. New modules and missing-config fallback receive the new empty custom filter; explicitly cleared legacy filters are not silently overwritten.

## Outcome / Handoff

Implemented unified ordinary/refrigerated bay naming, legacy generated-name classification, language-aware cargo-page cache invalidation, the new refrigerated empty-filter default, localized load destinations, and passenger `Type` semantics. Release build completed with 0 warnings and 0 errors. Content validation completed with 0 failures, and `git diff --check` reported no whitespace errors. The in-game manual matrix remains for playtesting because this environment did not launch RimWorld.
