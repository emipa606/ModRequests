# Stable Payload Assembly Mutation

## Purpose / Big Picture

The assembly mutation guard currently treats stable loaded cargo and boarded passengers the
same as an active loading queue. That makes safe assembly work unnecessarily rigid: a player
cannot install a new segment or install, replace, or remove a module merely because ordinary
cargo or a passenger is already aboard.

This task separates stable payload from in-progress cargo/passenger movement. Stable payload
may remain aboard for the approved assembly operations, while queued loading, held-passenger
boarding intent, active unloading, launch/arrival/recovery transfer, and target-module-owned
contents continue to block unsafe mutations.

## Scope

- Allow a new segment to be installed while ordinary cargo, refrigerated cargo, medical
  patients, or already-boarded passengers are stably held.
- Allow module installation, replacement, and removal while unrelated stable payload is held.
- Continue to block those operations while cargo or passengers are queued for loading, while
  held passengers still have boarding intent, or while the global cargo unload plan is active.
- Continue to block all relevant mutations during active launch, arrival, holder, or recovery
  transfer state.
- Preserve target-specific removal blockers for refrigerated cargo, Medical Bay patients,
  Mech Charger occupants, Habitat occupants, Prison Cell prisoners, reservations, and module
  runtime state.
- Keep segment replacement and segment removal on the existing stricter empty-payload rule.
- Add localized failure text for the new in-progress loading/unloading blocker.

## Non-Goals

- Do not move, eject, reroute, or rewrite any `ThingOwner` contents.
- Do not alter cargo loading, unloading, refrigerated routing, launch handoff, rollback,
  arrival restore, quarantine, emergency recovery, or destruction behavior.
- Do not relax removal of a target module that owns cargo, patients, occupants, prisoners, or
  charging mechs.
- Do not allow segment replacement or removal with stable payload in this pass.
- Do not change cargo-region filter persistence or deterministic display assignment.
- Do not change save/load fields, Scribe labels, Def names, runtime buckets, or migration.
- Do not add a broad manager/superclass or move unrelated mutation policy.
- Do not modify unrelated dirty worktree files.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `plans/ASSEMBLY_MUTATION_GUARD_EXECPLAN.md`

## Architecture Constraints

- `AssemblyState` remains the installed-topology truth.
- `ShuttleProfile` remains derived, rebuildable, and non-persisted.
- `RuntimeState` remains the durable source for loading intent and unloading progress.
- `ShuttleAssemblyMutationGuard` remains the authoritative entry point for topology safety.
- A bounded cargo-state gate may read cargo/runtime state but must never move cargo or mutate
  cargo backend, holder, assembly, or runtime state.
- Cargo truth stays behind `IShuttleCargoBackend` and existing runtime state read surfaces.
- Holder-specific guards and holder transfer transaction/recovery ownership remain unchanged.
- Construction completion continues to execute the normal final command so the same mutation
  rules are revalidated immediately before topology changes.

## Touched Files

- `plans/STABLE_PAYLOAD_ASSEMBLY_MUTATION_EXECPLAN.md`: active task record.
- `Source/Runtime/AssemblyMutation/ShuttleAssemblyCargoStateGate.cs`: bounded read-only gate
  distinguishing active load/unload state from stable payload.
- `Source/Runtime/AssemblyMutation/ShuttleAssemblyMutationGuard.cs`: apply the new policy at
  segment/module mutation entry points while preserving strict segment replacement/removal.
- `Source/CMC_Shuttle_Extension.csproj`: explicitly compile the new gate.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: active cargo-operation blocker text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: matching Chinese blocker text.
- `Assemblies/CeleTech_Shuttle.dll`: refreshed by Release build; this file was already dirty
  before this task, so the build output will include the accumulated current source state.

## Migration / Save-Load Risk

No save/load schema change is intended. No persisted field, Scribe label, Def name, holder
record, runtime state bucket, world object payload, or migration behavior changes. Existing
loading intent and unloading state are read only.

Stable payload remains in its existing holder. The change only decides whether an assembly
command may proceed.

## Implementation Plan / Milestones

### Milestone 1: Extract the bounded cargo-state decision

- Target files:
  - `Source/Runtime/AssemblyMutation/ShuttleAssemblyCargoStateGate.cs`
  - `Source/CMC_Shuttle_Extension.csproj`
- Intended behavior:
  - Fail closed when queued-loading state cannot be verified.
  - Detect vanilla transporter load queues, held-passenger boarding intent, and active global
    cargo unload state.
  - Build/read a cargo snapshot only for the strict stable-payload clearance path.
- Prohibited changes:
  - No cargo movement, holder access mutation, queue cancellation, or runtime state writes.
- Verification:
  - Source inspection confirms the gate has read-only methods and no command/backend mutation.

### Milestone 2: Apply the approved mutation matrix

- Target file:
  - `Source/Runtime/AssemblyMutation/ShuttleAssemblyMutationGuard.cs`
- Intended behavior:
  - New segment installation requires no active transfer or cargo operation, but does not
    require an empty stable payload.
  - Module install/replace/remove requires no active transfer or cargo operation.
  - Target-owned content and runtime removal guards remain authoritative.
  - Segment replacement/removal still require no active transfer, no cargo operation, and no
    stable payload.
- Prohibited changes:
  - No changes to assembly mutation execution, holder-specific checks, or construction order
    completion routing.
- Verification:
  - Search and diff review confirm every mutation entry point uses the intended rule.

### Milestone 3: Localize and validate

- Target files:
  - `Languages/English/Keyed/CeleTech_Shuttle.xml`
  - `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`
  - `Assemblies/CeleTech_Shuttle.dll`
- Intended behavior:
  - Player-facing active loading/unloading rejection is explicit in both languages.
- Prohibited changes:
  - No unrelated localization cleanup or packaging.
- Verification:
  - Diff hygiene, Release build, and content validation pass.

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

Required in-game checks because this changes assembly blockers around cargo and occupants:

- Load ordinary cargo completely; install a non-cargo module.
- Load ordinary cargo completely; install and then remove a normal cargo-locker module.
- Board a colonist completely into the vanilla transporter; install a module and a new segment.
- Keep refrigerated cargo in one refrigerated module; install another module/new segment.
- Attempt to remove the refrigerated module that actually owns cold cargo; confirm it remains
  blocked.
- Put a pawn/mech/prisoner in Habitat, Medical Bay, Mech Charger, or Prison Cell; confirm the
  owning module still cannot be removed or replaced.
- Start a normal cargo loading queue; confirm module mutation and new-segment installation are
  blocked until the queue is completed or canceled.
- Create held-passenger boarding intent; confirm mutation is blocked until intent clears.
- Start the global unload plan; confirm mutation is blocked until unloading completes/cancels.
- Start construction while stable payload is aboard, then start a loading/unloading operation
  before completion; confirm final command revalidation blocks completion safely.
- With stable payload aboard, confirm segment replacement and segment removal remain blocked.
- Save/reload with stable ordinary/refrigerated payload after an allowed module installation;
  confirm counts and holders are unchanged.
- Confirm no cargo/Pawn duplication or loss in all cases.

## Progress

- [x] Read controlling architecture, review, baseline, invariant, and prior mutation-guard docs.
- [x] Audit current mutation, cargo queue, passenger intent, unloading, and final construction
  validation paths.
- [x] Add the bounded cargo-state gate.
- [x] Apply the approved mutation matrix.
- [x] Add localized blocker text.
- [x] Run automated verification.
- [x] Record final outcome and remaining manual checks.

## Surprises & Discoveries

- The existing global cargo snapshot counts already-boarded pawns as loaded stacks, which is
  why a stable passenger currently blocks cargo-sensitive module changes.
- Held passengers have durable `PassengerBoardingIntents` that are not equivalent to the
  vanilla transporter `leftToLoad` queue and therefore require an explicit check.
- Held-passenger intent records remain until launch succeeds, even after the Pawn has entered
  the transporter. The gate therefore resolves each intent through
  `IShuttlePassengerBoardingBackend.ContainsPassenger` and treats an already-boarded Pawn as
  stable instead of blocking on `HasAny` alone.
- The global unload plan already has durable `RuntimeState.CargoUnload.IsActive`; module
  removal checks it in a command handler, but installation does not currently share that gate.
- Segment replacement already requires the old segment to have no installed modules.

## Decision Log

- Stable payload is not a global mutation blocker.
- Any pending cargo/passenger loading intent or active global unloading blocks all approved
  topology mutations in this first pass; the optional non-cargo-module exception is deferred.
- New segment installation is relaxed, but segment replacement/removal remains strict.
- Target-owned holders and module runtime `CanRemove` remain the final authority for removal.
- A small read-only collaborator is used so the already-large authoritative mutation guard
  does not become a broader cargo/runtime manager.
- Passenger intent is pending only while its Pawn has not entered the transporter. Retained
  intent metadata for an already-boarded Pawn does not turn stable occupancy back into an
  active operation.

## Outcome / Handoff

- Current state: Implemented. Stable payload no longer blocks module install/replace/remove or
  installation of a new segment. Queued loading, unresolved held-passenger boarding intent,
  active global unloading, and active/recovery holder transfer continue to block. Segment
  replacement/removal remains on the strict empty-payload path. Target-specific refrigerated,
  Medical Bay, Mech Charger, Habitat, Prison Cell, reservation, and runtime removal guards are
  unchanged.
- Verification:
  - `git diff --check` passed; only existing CRLF conversion warnings were reported.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
    passed with 0 warnings and 0 errors and refreshed `Assemblies/CeleTech_Shuttle.dll`.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with
    0 failures.
- Remaining risk: The manual RimWorld matrix above was not run in this environment. In-game
  testing is still required for construction completion timing, cargo-region reassignment,
  already-boarded held-passenger intent, and holder/cargo preservation.
- Next step: Run the focused in-game matrix, especially stable passenger versus unresolved
  boarding intent and target-owned cold/occupant module removal.
