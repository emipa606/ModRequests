# Assembly State Slot Topology ExecPlan

## Scope

Land the first assembly-topology pass for the current `Source/` rewrite:

- make install capacity come from def-declared slot topology
- keep `ShuttleAssemblyState` as the only assembly truth
- add a bootstrapper for slot materialization
- add a mutation controller for legal install/remove operations

Out of scope:

- profile aggregation
- runtime systems
- cargo truth
- launch/world travel
- UI logic

## Decisions

- Shuttle-level segment capacity is defined by layout slot defs, not by a `maxSegmentCount` field.
- Segment-level module capacity is defined by explicit module slot defs, not by a guessed count.
- `ShuttleAssemblyState` stores materialized slots and installed instances only.
- `ShuttleAssemblyState` owns its core collections, allocators, and dirty flags behind a controlled API instead of exposing raw mutable fields.
- Segment/module instances and concrete slot records are also exposed through readonly views plus narrow mutation helpers instead of raw public state.
- Defs keep string type IDs for XML authoring, while code-level compatibility checks go through a canonical `ShuttleAssemblyType` enum and centralized compatibility helpers.
- Slot and def records now cache parsed enum types so logic can compare enum values while UI/debug surfaces still read normalized string IDs.
- Final runtime slot IDs are generated when shuttle/segment topology is materialized, then persisted in `AssemblyState`; defs keep only slot template metadata.
- Segment compatibility and module compatibility are separate type systems:
  - segment slots and segment defs use segment types
  - module slots and module defs use module types
  - `optional` remains a slot-side wildcard
  - `unknown` is reserved for segment/module defs so bad authoring can be warned explicitly
- Module slots are materialized only when a concrete segment is installed.
- Mutation logic changes only `ShuttleAssemblyState` and assembly dirty flags.

## Progress

- [completed] Def-ize slot topology for shuttle segments and modules
- [completed] Add `ShuttleAssemblyBootstrapper`
- [completed] Add `ShuttleAssemblyMutationController`
- [completed] Tighten `ShuttleAssemblyState` so it no longer owns slot materialization rules
- [completed] Tighten `ShuttleAssemblyState` field ownership behind readonly views and controlled mutators
- [completed] Tighten segment/module/slot records behind readonly properties and narrow mutation seams
- [completed] Centralize assembly type compatibility so `optional` behaves as a wildcard instead of a strict literal match
- [completed] Cache parsed enum types on slot/def records so logic no longer depends on raw string comparison
- [completed] Generate runtime slot IDs during topology materialization instead of persisting final slot IDs on defs
- [completed] Split segment/module compatibility catalogs and add explicit unknown warnings for non-slot types

## Validation

- Not run yet. This pass is structure-first.
