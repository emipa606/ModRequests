# Changelog

All notable changes to Butcher Spoiling First will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.4.1] - 2025-01-30

### Fixed
- Mod now runs silently: All debug log messages commented out to prevent console spam
- Added null-checks for `bill.recipe.ingredients` to prevent NullReferenceException
- Fixes issue where debug console would randomly open during butchering

### Technical Details
- All `Log.Message()` calls are now commented out (were causing console to open in dev mode)
- Null-safe ingredient filter checks in both `Postfix()` and `IsCachedCorpseValid()`
- Empty or null ingredient lists now default to allowing the corpse (relies on billFilter)

## [1.4.0] - 2025-12-06

### Added
- Frozen corpse handling: Prioritizes frozen corpses by age
- Dev mode logging for frozen corpse detection and scoring

### Changed
- Frozen corpses (TicksUntilRot > 1,000,000) are now sorted by time since death
- Older frozen corpses receive higher priority

### Technical Details
- FROZEN_THRESHOLD constant: 1,000,000 ticks (~16.7 days)
- Uses `corpse.timeOfDeath` to calculate age
- Scoring for frozen corpses: 100,000,000 - ticksSinceDeath
- Age-based sorting only applies among frozen corpses

## [1.3.1] - 2025-12-06

### Fixed
- Critical bug: Added cache validation to prevent issues with frozen or destroyed corpses
- Cache now validates that stored corpses are still spawned, not destroyed, not forbidden, within radius, and accessible
- Prevents "Sequence contains no elements" errors when cached corpse becomes invalid
- Automatically invalidates and removes stale cache entries when corpses are no longer available

### Changed
- All log messages and comments now in English for international compatibility
- Improved cache reliability for edge cases (frozen storage, corpse destruction, etc.)

### Technical Details
- Added `IsCachedCorpseValid()` method to validate cached corpses before use
- Validation checks: Spawned, not destroyed, not forbidden, radius, bill filters, can reach and reserve
- Invalid cache entries are automatically removed and trigger re-evaluation
- Prevents vanilla code from receiving invalid corpse references

## [1.3.0] - 2025-11-24

### Changed
- Redesigned performance optimization with timeout-based caching approach
- Evaluates corpse selection once per planning cycle (first call)
- Caches result for 10 seconds (600 ticks) to handle repeated vanilla calls during planning
- Provides "trigger-like" behavior within Harmony's reactive architecture

### Improved
- Further reduced CPU usage during planning phase
- More elegant solution than per-tick tracking
- Automatic cache expiration handles job completion naturally
- Maintains all previous optimizations (spoilage-first evaluation, early exits)

### Technical Details
- Replaced per-tick Dictionary with timeout-based cache: `Dictionary<(Pawn, Bill), (Thing corpse, int tick)>`
- Cache timeout: 600 ticks (10 seconds) - generous window for planning phase
- Periodic cleanup removes entries older than 1 minute (3600 ticks)
- Cache hit returns stored choice immediately without re-evaluation
- Cache miss or expiration triggers full corpse evaluation

### Performance Impact
- **Planning phase**: 1 full evaluation + cache hits for repeated calls
- **Cache hit**: Instant return, zero corpse scanning
- **Memory**: Minimal - only active planning jobs cached, auto-cleanup

## [1.2.3] - 2025-11-23

### Fixed
- Critical performance issue: Prevented redundant corpse searches during planning phase
- `TryFindBestBillIngredients` was being called multiple times per tick for the same job (3+ times!)
- Now uses job-based tracking to ensure each (Pawn, Bill) combination is only processed once per tick
- Drastically reduces CPU usage and log spam

### Technical Details
- Added `Dictionary<(Pawn, Bill), int>` to track processed jobs per tick
- Early exit if job was already processed in current tick
- Automatic cleanup of old entries every 5 seconds (300 ticks)
- Developer mode shows "BEREITS VERARBEITET" message for skipped redundant searches

### Performance Impact
- **Before**: 3+ corpse searches per tick for the same job
- **After**: 1 corpse search per tick per job
- **Result**: 66-75% reduction in unnecessary processing

## [1.2.2] - 2025-11-23

### Improved
- Major performance optimization: Spoilage time is now checked BEFORE expensive pathfinding operations
- Algorithm now uses early-exit strategy: Only corpses with better spoilage time undergo expensive filters
- Significantly reduces CPU usage when many corpses are present on the map
- Developer mode now shows performance statistics (how many corpses were skipped)

### Technical Details
- Old approach: Check all filters for all corpses → Then find best by spoilage
- New approach: Check spoilage first → Only run expensive filters if spoilage is better than current best
- Minimizes `CanReserveAndReach` calls (pathfinding is expensive)
- Performance tracking with `skippedDueToSpoilage` counter

## [1.2.0] - 2025-11-23

### Added
- Developer mode logging for debugging corpse selection process
- Detailed logging shows all filter checks for each corpse:
  - Forbidden status
  - Radius check with actual distance vs allowed distance
  - Bill filter allows status
  - Recipe ingredients filter status
  - Can reserve and reach status
- Spoilage analysis showing time until rot for each available corpse
- Final selection decision logging (whether mod switches to a different corpse)
- All logging is conditional on RimWorld developer mode being active

### Technical Details
- Logging uses `Prefs.DevMode` to check if developer mode is active
- Logs appear in RimWorld's standard log with `[Butcher Spoiling First]` prefix
- Helps debug issues with corpse selection and filter behavior

## [1.1.2] - 2025-11-12

### Improved
- Optimized radius check performance by moving it before expensive pathfinding operations
- Radius check now executes early, avoiding unnecessary CanReserveAndReach calls for distant corpses
- Reduces CPU usage when many corpses are present on the map

## [1.1.1] - 2025-11-12

### Fixed
- Now respects bill "ingredient search radius" setting
- Corpses outside the configured radius are no longer considered
- Uses squared distance calculation for performance (matching vanilla behavior)

## [1.1.0] - 2025-11-12

### Changed
- Complete architecture redesign inspired by "Eat Spoiling Food First"
- Removed complex caching system in favor of simple job-state checking
- Pawns now stick to their chosen corpse for the entire job (no mid-job changes)
- Checks `pawn.CurJob` to determine if selection should be modified
- Cleaner, more maintainable code with fewer potential bugs

### Improved
- Better performance - no Dictionary lookups
- More predictable pawn behavior
- Reduced mod complexity

## [1.0.2] - 2025-11-12

### Fixed
- Critical bug: Fixed infinite loop where pawns get stuck "Standing" when cached corpse becomes unavailable
- Cache validation now fully checks if corpse is still accessible, reachable, and allowed before using it
- Prevents issues with "do forever" bills when no valid corpses remain

## [1.0.1] - 2025-11-11

### Fixed
- Critical bug: Mod now properly respects bill ingredient filters (e.g., no longer butchers human corpses when excluded from bill)
- Added proper checks for `bill.ingredientFilter.Allows()` and recipe ingredient filters
- Ensures only corpses that match the bill's allowed ingredients are considered

## [1.0.0] - 2025-11-10

### Added
- Initial release of Butcher Spoiling First
- Intelligent corpse prioritization based on spoilage time
- Performance-optimized caching system (1-second cache per colonist)
- Temperature-aware spoilage calculations
- Support for RimWorld 1.6
- Harmony integration for seamless vanilla compatibility

### Technical Details
- Patches `WorkGiver_DoBill.TryFindBestBillIngredients` method
- Uses `CompRottable.TicksUntilRotAtCurrentTemp` for accurate spoilage prediction
- Implements per-pawn caching with automatic expiry
- Minimal performance impact through smart algorithm design

---

## Template for Future Updates

### [Unreleased]
#### Added
- New features go here

#### Changed
- Changes to existing functionality

#### Fixed
- Bug fixes

#### Removed
- Removed features

---

## Version Numbering Guide

**MAJOR.MINOR.PATCH**
- **MAJOR**: Incompatible API changes or major game updates
- **MINOR**: New features in a backwards-compatible manner
- **PATCH**: Bug fixes and small improvements

Examples:
- 1.0.0 → 1.0.1: Bug fix
- 1.0.0 → 1.1.0: New feature added
- 1.0.0 → 2.0.0: Breaking change or RimWorld major version update
