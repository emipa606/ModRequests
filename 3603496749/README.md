# Butcher Spoiling First

A RimWorld 1.6 mod that intelligently prioritizes butchering corpses based on spoilage time, minimizing waste of meat and leather.

## Features

- **Smart Prioritization**: Always butchers the corpse closest to spoiling first
- **Performance Optimized**: Uses intelligent caching to minimize performance impact
- **Vanilla-Friendly**: Works seamlessly with existing butcher bills
- **Save Compatible**: Can be added or removed anytime
- **Temperature Aware**: Considers current storage conditions

## Requirements

- RimWorld 1.6
- [Harmony](https://steamcommunity.com/workshop/filedetails/?id=2009463077)

## Installation

### Steam Workshop (Recommended)
1. Subscribe on Steam Workshop
2. Enable in RimWorld mod menu
3. Ensure Harmony loads before this mod

### Manual Installation
1. Download the latest release
2. Extract to `RimWorld/Mods/` folder
3. Enable in RimWorld mod menu

## How It Works

When a colonist searches for a corpse to butcher, the mod:
1. Scans all reachable corpses
2. Calculates remaining time until rot for each
3. Selects the one closest to spoiling
4. Caches the decision for 1 second (performance optimization)

## Compatibility

- **Compatible with all mods** - No known conflicts
- **Save game safe** - Can be enabled/disabled anytime
- **Load Order**: After Harmony

## Version History

### 1.3.0 (November 2025)
- **Architecture Redesign**: Timeout-based caching for optimal planning phase performance
- Evaluates corpse selection once per planning cycle, caches result for 10 seconds
- Provides "trigger-like" behavior within Harmony's reactive architecture
- Further reduced CPU usage with instant cache hits (zero corpse scanning)
- Automatic cache expiration handles job completion naturally
- **Result**: Most elegant and performant solution yet

### 1.2.3 (November 2025)
- **Critical Fix**: Eliminated redundant corpse searches during planning phase
- Prevented multiple searches per tick for the same job (was happening 3+ times!)
- Job-based tracking ensures each (Pawn, Bill) is processed only once per tick
- **Result**: 66-75% reduction in unnecessary processing and log spam

### 1.2.2 (November 2025)
- Performance optimization: Spoilage time now checked BEFORE expensive pathfinding
- Early-exit strategy: Only corpses with better spoilage undergo expensive filters
- Significantly reduces CPU usage when many corpses are present
- Developer mode shows performance statistics (skipped corpses count)

### 1.2.0 (November 2025)
- Added: Developer mode logging for debugging corpse selection
- Detailed logs show all filter checks and spoilage analysis
- Helps troubleshoot issues with corpse selection behavior

### 1.1.2 (November 2025)
- Improved: Optimized radius check for better performance
- Radius check now runs before expensive pathfinding operations

### 1.1.1 (November 2025)
- Fixed: Now respects bill ingredient search radius setting
- Corpses outside configured radius are properly excluded

### 1.1.0 (November 2025)
- Complete architecture redesign inspired by "Eat Spoiling Food First"
- Simplified code - removed complex caching system
- Pawns stick to chosen corpse for entire job (no mid-job changes)
- Better performance and more predictable behavior

### 1.0.2 (November 2025)
- Fixed critical bug: Pawns no longer get stuck in infinite loop when cached corpse becomes unavailable
- Improved cache validation to prevent "Standing" stuck behavior

### 1.0.1 (November 2025)
- Fixed critical bug: Mod now properly respects bill ingredient filters
- No longer butchers excluded corpse types (e.g., human corpses when forbidden)

### 1.0.0 (November 2025)
- Initial release
- Core spoilage prioritization system
- Performance optimization with caching
- RimWorld 1.6 support

## Credits

**Author**: Dogard (Guido Gallenkamp)
**Development**: Built with assistance from Claude Code (Anthropic)

## License

This mod is provided as-is for the RimWorld community.

## Support

For bug reports, suggestions, or feedback:
- Steam Workshop comments
- GitHub issues (if repository is created)

## Technical Details

**Mod ID**: `dogard.butcherspoilingfirst`
**Harmony ID**: `dogard.butcherspoilingfirst`
**Target Framework**: .NET Framework 4.8
**RimWorld Version**: 1.6

---

*Keep your colonists fed and your resources maximized!*
