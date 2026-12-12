# P2C Ammo Loader Module ExecPlan

## Progress

- [x] Confirm whether an ammo loader module already exists.
- [x] Add a minimal ammo-loader module type/def and weapon bay slot.
- [x] Add automatic ammo loading research gate.
- [x] Gate automatic reload on an enabled ammo loader module.
- [x] Improve weapon setting UI cache invalidation.
- [x] Record Phase 3 CIWS/PD fire-rate follow-up.

## Verification

- [x] XML parse smoke check for ammo-loader module, weapon bay segment, research, and related English/Chinese localization.
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Pending: RimWorld playtest for slot materialization, research gate, automatic priority, manual fallback, and UI response.

## Decision Log

- No existing ammo loader module was found. `LogisticsAutoFeed` is a weapon setting/source preference, not an installed reload actuator.
- The ammo loader is a support hardware module installed into an `ammo-loader` slot on weapon bay segments.
- Automatic reload semantics are: `AutoReload` permits the strategy, enabled ammo-loader hardware provides the actuator, and `LogisticsAutoFeed` selects the logistics/cargo source when eligible.
- Old saves should receive the appended weapon bay slot through a non-destructive module-slot sync that only adds missing slots from current segment defs.
- Current PD/CIWS tuning remains Phase 1 static tuning: 6mm scan/warmup/cooldown is 2/1/3 with `ammoPerShot=12`, 30mm is 4/2/8 with `ammoPerShot=10`. A later Phase 3 should compare this against Celestial Arsenal's high-rate weapon model instead of broad-changing cadence here.

## Outcome

- Implemented the minimal automatic ammo-loader hardware chain and UI dirtying fix. Release build passes; in-game RimWorld validation remains pending.
