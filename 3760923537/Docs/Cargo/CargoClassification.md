# Cargo Classification

## Purpose

Cargo classification is a display/statistics concern for the V2 cargo page. It
does not control loading, unloading, transfer eligibility, cargo filters, or
save/load ownership.

## Current Behavior

Classification runs while `ShuttleCargoPageReadModelBuilder` builds a cargo page
read model. It does not run every repaint.

Current priority is:

1. Corpse thing or corpse category/defName.
2. Pawn -> `Items`.
3. Exact item overrides.
4. Food from ingestible nutrition.
5. Apparel comp/category.
6. Hard weapon marker: `equipmentType != None`.
7. Building or minified building.
8. Chunk category/defName.
9. Raw resources.
10. Soft weapon markers: `IsRangedWeapon`, `IsMeleeWeapon`, `weaponTags`.
11. Manufactured resources.
12. Plant.
13. `Items` fallback.

The weapon rule is intentionally split. `equipmentType` is authoritative and
wins early. Softer weapon markers are checked after raw resources so resource
defs with broad or modded weapon-like metadata can still classify as resources.

Raw resource evidence:

- parent category chain contains `ResourcesRaw`, `PlantMatter`, `StoneBlocks`,
  `Leathers`, `Wools`, or `Textiles`
- exact raw override defNames such as `WoodLog`, `Steel`, `Plasteel`,
  `Uranium`, `Jade`, `Gold`, `Silver`, `Chemfuel`, and common textiles
- conservative ore tokens such as `Ore`, `Ore_`, `RawOre`, `_Ore_`, and
  suffix/prefix token variants

The classifier does not use broad `contains("ore")`; names such as `Core`,
`PowerCore`, or `Storage` must not become raw resources because of that string.

Manufactured evidence:

- parent category chain contains `ResourcesManufactured`, `Manufactured`,
  `Medicine`, `Drugs`, or `Artifacts`
- exact manufactured override defNames such as `ComponentIndustrial`,
  `ComponentSpacer`, and medicines
- narrow fallback tokens for component/medicine/drug/artifact/advanced

## Diagnostics

With DevMode and basic diagnostics enabled, the builder logs category diagnostics
once per session:

- fixed samples such as `WoodLog`, `Steel`, `ComponentIndustrial`,
  `Gun_Autopistol`, and `ChunkGranite`
- up to 30 distinct defNames from the current cargo snapshot

Each entry prints final category, match reason, detail, `ThingDef.category`,
equipment type, ranged/melee flags, weaponTags count, and direct/parent category
chains.

If a modded def is misclassified, prefer:

1. inspect the diagnostic `reason` and category chain,
2. add an exact override when needed,
3. avoid broad string contains rules.

## Important Invariants

- Cargo classification is not cargo truth.
- UI filters and cargo admission must not depend on this stats category.
- Do not add per-repaint classification work.
- Do not broaden string fallbacks without a diagnostic reason from a real def.

## How To Test

1. Load or refrigerate sample cargo.
2. Open the cargo page with DevMode and basic diagnostics enabled.
3. Confirm:
   - `WoodLog` -> `RawResources`
   - `Steel` -> `RawResources`
   - `ComponentIndustrial` -> `Manufactured`
   - `SimpleMeal` -> `Food`
   - gun/melee weapon -> `Weapons`
   - apparel -> `Apparel`
   - stone chunk -> `Chunks`
4. If the UI still shows an old category, close/reopen the control dialog or
   trigger a cargo mutation so the cargo page read model rebuilds.
