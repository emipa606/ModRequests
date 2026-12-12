# CE Ammunition Cargo Visibility

## Purpose / Big Picture

Combat Extended ammunition can exist in a map stockpile while remaining absent from the shuttle
load-cargo list. Shuttle cargo-region filters currently persist the concrete set of definitions that
was storable when the filter was created. CE ammunition starts hidden and is enabled later by CE's
ammo injector, so an otherwise default "allow all items" filter can miss every CE `AmmoDef`.

Preserve the player's filter intent: refresh filters that still mean "allow all items" against the
current Def database, while leaving genuinely customized filters unchanged.

## Scope

- Persist whether each normal cargo-region item filter represents the default allow-all intent.
- Infer that intent for old saves, tolerating only the known late-enabled CE ammunition gap.
- Refresh default filters from the current storable Def set after load.
- Classify future command-submitted filters as default or customized.
- Clarify that the CE reload probe uses a temporary external CE weapon candidate and does not
  describe the installed shuttle's 6mm/40mm ammunition.

## Non-Goals

- Do not bypass a customized cargo-region filter.
- Do not move cargo, edit transporter holders, alter load/unload transactions, or change capacity.
- Do not add a compile-time CE reference to `CeleTech_Shuttle.dll`.
- Do not map the shuttle's 6mm/40mm weapons to 7.62x51mm ammunition.
- Do not convert the installed 6mm/40mm weapons to the CE backend in this plan.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`

## Architecture Constraints

- Cargo-region filter intent remains durable `AssemblyState`; cargo items remain owned by the cargo
  backend/transporter.
- UI submits detached filter intent through `UpdateCargoRegionSettingsCommand`; it does not mutate
  `AssemblyState` directly.
- CE detection is a narrow string/type-metadata compatibility check. The main assembly must retain
  zero static references to CE.
- No holder or cargo transaction is opened by migration or filter evaluation.

## Touched Files

- `Source/AssemblyState/ShuttleCargoRegionConfigState.cs`: persist and apply item-filter intent.
- `Source/AssemblyState/ShuttleCargoThingFilterIntentPolicy.cs`: classify default/custom filters and
  recognize only the late-enabled CE-ammunition migration exception.
- `Source/Commands/ShuttleCargoCommandHandler.cs`: apply filters through the intent-owning state API.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadDebugActions.cs`: make the
  temporary external candidate explicit in the development-only prompt.
- `Source/CMC_Shuttle_Extension.csproj`: compile the focused filter-intent policy.
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`: correct the interpretation and link this prerequisite.

## Migration / Save-Load Risk

Adds `itemFilterUsesDefaultAllowAll` and `itemFilterIntentInitialized` Scribe labels to each normal
cargo-region setting. Old saves infer intent once. A filter is considered the legacy default only if
it matches the current default for all ordinary Defs and differs solely because late-enabled CE ammo
is absent. Customized filters fail that comparison and remain byte-for-byte allowance-equivalent.

No Def name, holder record, runtime bucket, world object, or skyfaller payload changes.

## Implementation Plan / Milestones

### Milestone 1: Intent classification and migration

- Add the focused policy and durable intent fields.
- Refresh only confirmed default filters after load.
- Verification: old default filters gain CE ammo; old custom filters remain custom; no CE assembly
  reference is introduced.

### Milestone 2: Command path and probe wording

- Route command filter replacement through the state-owned intent method.
- Describe the probe candidate as temporary/external and explicitly say it is not installed 6mm or
  40mm armament.
- Verification: command/UI boundaries remain unchanged and Release builds succeed.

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

- Load `test1.rws`; an unchanged normal cargo bay lists a spawned CE ammunition stack.
- Set one bay to a custom filter that excludes CE ammunition; the stack remains absent from that bay.
- Use the cargo filter's allow-all action, save/load, and confirm CE ammunition remains visible.
- Queue a partial CE-ammo stack, load it, unload it, and confirm exact counts with no duplication.
- Confirm normal shuttle 6mm/40mm ammunition remains visible and loadable.
- Confirm mass limits and refrigerated cargo routing are unchanged; this change does not redirect CE
  ammunition into refrigerated storage.

## Progress

- [x] Root cause established from code, CE Defs, and `test1.rws` filter snapshots.
- [x] Milestone 1 implemented and automated validation passed; live old-save/custom-filter checks
  remain.
- [x] Milestone 2 implemented and the development probe was rebuilt/deployed; live wording and cargo
  actions remain.

## Surprises & Discoveries

- CE declares ammunition hidden/destroy-on-drop in `AmmoBase`, then its injector enables it later.
- The reload probe's selected `CE_MechanoidMinigun` and 7.62x51mm ammunition are a temporary generic
  CE candidate, not the shuttle's installed weapon or authored ammunition.

## Decision Log

- Preserve semantic allow-all intent instead of hard-allowing CE ammunition through every filter.
- Keep the installed 6mm/40mm CE conversion out of this cargo migration so neither caliber nor
  magazine authority is guessed.

## Outcome / Handoff

Default cargo filters now persist semantic allow-all intent. Old filters are inferred once, with a
narrow tolerance for CE ammunition that was not storable when the snapshot was created; confirmed
defaults are rebuilt from the current Def database. Custom filters are preserved and future command
edits update the intent through `AssemblyState` rather than UI mutation.

The main and probe Release builds pass with 0 warnings/0 errors. Content validation reports 0
failures, `git diff --check` reports line-ending warnings only, and the 391-file release manifest
contains no runtime probe. Built/deployed probe hashes match at
`4119DB4FFD2BCF1A78F2BBFD94556245BA62C9C26921FD386F3FCA64B7EBE1DF`. Main assembly metadata has no
Combat Extended assembly reference. Manual `test1.rws` migration/custom-filter and exact cargo
count checks remain.
