# Cook Spoiling First

A RimWorld 1.6 mod that prioritizes cooking ingredients based on spoilage time to reduce food waste.

## Description

Instead of using ingredients based on proximity or random selection, colonists will now choose ingredients that are closest to spoiling first. This prevents fresh food from being used when older ingredients are available, reducing waste from spoilage.

## Features

- **Spoilage-Based Selection**: Prioritizes ingredients with the shortest remaining spoilage time
- **Home Zone Restriction**: Optionally restricts ingredient search to the home zone (enabled by default)
- **Works with All Cooking Stations**: Campfire, Fueled Stove, and Electric Stove
- **Timeout-Based Caching**: Uses 10-second caching to reduce CPU impact during job planning
- **Mod Settings**: Configurable via Options → Mod Settings → "Cook Spoiling First"

## Compatibility

- **RimWorld Version**: 1.6
- **Required Mods**: Harmony
- **Conflicts**: None known

## Installation

1. Subscribe to the mod on Steam Workshop, or
2. Download and extract to your RimWorld Mods folder
3. Enable "Cook Spoiling First" in the mod list
4. Ensure Harmony is loaded before this mod

## How It Works

The mod patches the ingredient selection logic for cooking bills. When a colonist is planning a cooking job:

1. All valid ingredients are evaluated for their spoilage time
2. Ingredients are sorted by how soon they will spoil
3. The fastest-spoiling ingredients are selected first
4. Results are cached for 10 seconds to improve performance during planning phases

## Future Plans

- Potential support for Nutrient Paste Dispenser hopper refilling
- Additional cooking-related optimizations

## Technical Details

- Patches: `WorkGiver_DoBill.TryFindBestBillIngredients` (Postfix)
- Caching Strategy: 10-second timeout with periodic cleanup
- Package ID: `dogard.cookspoilingfirst`

## Credits

**Author**: Dogard
**Version**: 0.3.0
**License**: All rights reserved

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for version history.
