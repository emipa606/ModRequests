# Changelog

All notable changes to "Cook Spoiling First" will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [0.3.0] - 2026-02-10

### Added
- **Mod Settings**: New settings menu accessible via Options → Mod Settings → "Cook Spoiling First"
- **Home Zone Restriction**: New setting "Restrict ingredient search to home zone" (default: enabled)
  - When enabled, pawns will only search for spoiling ingredients within the home zone
  - Prevents pawns from walking across the entire map to fetch a soon-to-expire ingredient
  - If no ingredients are found in the home zone, vanilla selection (entire map) is used as fallback
  - Can be toggled off to restore previous behavior (search entire map)

## [0.2.0] - 2026-01-05

### Fixed
- Fixed ingredient quantity calculation that caused only 1-2 ingredients to be used regardless of meal count
- Mod now correctly analyzes the vanilla ingredient selection to determine required quantities
- Previously used `GetBaseCount()` which returned per-meal values (e.g., 0.5) that were incorrectly cast to int (0)
- Now properly sums ingredient counts from the `chosen` list to handle multiple meals correctly

### Technical Changes
- Changed ingredient quantity detection to analyze `currentChosen` list instead of calculating from recipe base counts
- Maintains correct ingredient ratios for all batch cooking operations

## [0.1.1] - 2025-11-26

### Fixed
- Mod now correctly respects recipe requirements for each ingredient type
- Previously, the mod would mix ingredients incorrectly (e.g., using 10x vegetables instead of 5x meat + 5x vegetables)
- Now processes each IngredientCount separately to maintain proper recipe ratios

### Technical Changes
- Rewrote ingredient selection logic to process each recipe ingredient requirement independently
- Each IngredientCount is now handled separately with spoilage-based prioritization within its category

## [0.1.0] - 2025-11-26

### Added
- Initial beta release
- Spoilage-based ingredient prioritization for cooking bills
- Support for all cooking stations (Campfire, Fueled Stove, Electric Stove)
- Timeout-based caching (10 seconds) to reduce CPU impact during planning phase
- Developer mode logging for debugging and understanding ingredient selection
- Automatic cache cleanup to prevent memory buildup
- Single-pass ingredient scanning to avoid duplicates
- Exclusion of already rotting/dessicated items

### Technical Details
- Harmony patch on `WorkGiver_DoBill.TryFindBestBillIngredients` (Postfix)
- Cache timeout: 600 ticks (10 seconds)
- Cache cleanup interval: 600 ticks
- Maximum cache age: 3600 ticks (1 minute)
- Respects all vanilla filters: Forbidden items, bill filters, radius, pathfinding, reservations

### Known Limitations
- Does not affect Nutrient Paste Dispensers (different mechanism, planned for future update)
