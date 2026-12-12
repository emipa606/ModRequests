# AGENTS.md

## Repository Purpose

This repository is a RimWorld modular shuttle mod. The goal is a maintainable shuttle architecture, not a one-pass pile of features.

## Source Of Truth

For shuttle architecture, segments, modules, runtime systems, UI, commands, extension work, and validation, read and follow:

1. `Docs/00_PROJECT_CONTEXT.md`
2. `Docs/01_ARCHITECTURE.md`
3. `Docs/02_DECISIONS.md`
4. `Docs/03_IMPLEMENTATION_PHASES.md`
5. `Docs/04_TASK_BOARD.md`
6. `Docs/05_CODEX_PROMPT_TEMPLATES.md`
7. `Docs/06_ACCEPTANCE_CHECKLIST.md`
8. `Docs/07_CODE_REVIEW.md`
9. `Docs/DevelopmentBaseline.md`
10. `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
11. `Docs/TECH_DEBT.md`
12. The active `plans/*.md` ExecPlan named by the task

Raw inputs are not final specification. If raw material conflicts with `Docs/`, `AGENTS.md`, `PLANS.md`, or the active ExecPlan, follow the latter.

## Historical Reference Only

Do not use these as current specifications or implementation entry points unless the active ExecPlan explicitly says so:

- `Source/Backup`
- `Docs/Backup`
- historical plans such as `plans/PHASE1_EXECPLAN.md`
- historical plans such as `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

## Active Plan Gates

For electric shuttle cutover work, `plans/ELECTRIC_SHUTTLE_CUTOVER_EXECPLAN.md` remains the source of truth.

Before starting large shield, weapon, workbench, production, or broad third-party API work, complete and verify:

- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`

For Medical Bay work, read:

- `plans/MEDICAL_BAY_MVP_EXECPLAN.md`

Only do work that belongs to the active milestone named by the user or the active ExecPlan.

## Architecture Boundaries

Keep the three state layers separate:

- `AssemblyState`: installed topology and static per-instance configuration.
- `ShuttleProfile`: rebuildable, derived, non-persisted capability snapshot.
- `RuntimeState`: durable live values, cooldowns, progress, current runtime state, and runtime system buckets.

Core architecture rules:

- Profile is rebuildable and not saved.
- Save/Load persists assembly/runtime truth, not derived profile.
- `ShuttleController` coordinates commands, profile rebuilds, runtime systems, read models, and bridges.
- Runtime systems accept profile input and own their runtime state buckets.
- Modules participate through providers, contributors, validators, runtime parts, UI providers, services, commands, or owned runtime buckets.
- Cargo is a core first-class object, not a generic tag/callback capability.
- UI reads through read models/read ports and writes through commands.
- Bridges only adapt to external RimWorld systems; bridges must not become business orchestration or state owners.

## No-Go Rules

### Assembly / Profile / Runtime

- Do not put runtime truth into `ShuttleProfile`.
- Do not put installation topology into `RuntimeState`.
- Do not persist `ShuttleProfile`.
- Do not let modules directly mutate core state fields.
- Do not use ordinary tick, current power, current shield, current cargo, or weapon cooldown changes as profile rebuild triggers.

### UI / Commands

- Do not let UI directly write `AssemblyState`, `RuntimeState`, cargo backend internals, holder internals, or external runtime internals.
- Do not let module UI freely rewrite the main window layout.
- Third-party or module UI must use fixed host zones, read models, read ports, commands, or public services.

### Bridges

- Do not put business policy, transaction ownership, rollback policy, or feature orchestration into bridge classes.
- Bridge classes should adapt shuttle profile/runtime state to RimWorld systems such as transporters, launch, power net, skyfallers, or reflection boundaries.

### Holder Transfer / Launch

- Do not casually move or rewrite core `ThingOwner` transfer, rollback, restore, quarantine, emergency recovery, or launch handoff logic.
- Any holder/cargo/launch transfer change needs a dedicated ExecPlan and a manual test matrix.
- Holder transfer work must preserve occupants/items across export, rollback, restore, save/load, launch failure, arrival, and destruction.
- Do not remove occupied launch blockers without a designed holder transfer policy.

### Cargo

- Cargo truth stays behind the cargo backend/controller boundary.
- Do not let UI or unrelated services mutate transporter contents directly.
- Do not bypass cargo transaction, rollback, capacity, mass, refrigerated-cargo, or cache lifecycle semantics.
- Cargo-sensitive module removal must remain guarded when cargo is present.

### Third-Party API

- Third-party extensions cannot directly write core state.
- Extension APIs should be based on declaration, contribution, commands, services, read-only views, registered runtime parts, and owned state buckets.
- Do not turn core power/shield/cargo/weapon/flight behavior into broad tag-driven `if/else` logic.
- Unknown capabilities may use registries and extension seams; known core capabilities should remain typed.

## C# And Project Constraints

This mod targets RimWorld/Verse on .NET Framework 4.7.2 through the existing `Source/CMC_Shuttle_Extension.csproj`.

Use syntax compatible with the current project and compiler. Avoid modern C# features that may not compile in this project, including:

- nullable reference type annotations and `#nullable`
- file-scoped namespaces
- top-level statements
- records
- `init` setters
- target-typed `new`
- switch expressions
- `using` declarations
- global usings
- collection expressions
- primary constructors
- advanced pattern combinators unless the project already proves support

Keep namespaces block-scoped. Prefer the repository's existing style over introducing new language features.

The project uses old-style explicit compile includes. When adding, renaming, or moving any `.cs` file:

- inspect `Source/CMC_Shuttle_Extension.csproj`
- add the new `<Compile Include="..." />`
- remove obsolete includes when a file is intentionally removed
- ensure no duplicate compile include is created

## Validation Commands

Use the smallest validation that fits the change, and state clearly when a validation was not run.

Whitespace/diff hygiene:

```powershell
git diff --check
```

Build validation:

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

Release builds update `Assemblies/CeleTech_Shuttle.dll`, which RimWorld loads.

Content validation:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Release dry-run manifest:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1
```

Create release package:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

Validate release zip:

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

For internal release handoff, run build, content validation, package creation, and release zip validation unless the active plan explicitly narrows the scope.

## ExecPlan Discipline

Create or update an ExecPlan before complex work that:

- touches three or more files
- changes architecture boundaries
- changes save/load structure or migration risk
- changes UI host rules
- changes third-party extension APIs
- touches holder transfer, cargo transfer, launch, rollback, or recovery
- is expected to take more than 30 minutes

At the end of every task, update the active ExecPlan sections:

- `Progress`
- `Verification`
- `Decision Log`
- `Outcome`

Follow `PLANS.md` for the required ExecPlan format.

## Release And Packaging Hygiene

- Required runtime outputs/assets include `Assemblies/CeleTech_Shuttle.dll` and `Assets/AssetBundles/surface_shield`.
- Runtime packages should include normal RimWorld mod folders such as `About/`, `Assemblies/`, `Assets/`, `Defs/`, `Languages/`, `Patches/`, and `Textures/`.
- Release packages must not include `Source/.vs`, `Source/bin`, `Source/obj`, `Source/Backup`, backup zips, `.pdb`, `.mdb`, or source art files unless explicitly intended.
- Do not exclude normal runtime `.png` files or `About/Preview.png`.

## Review Checklist

Review against:

- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- the active ExecPlan

Prioritize issues that break state boundaries, extension boundaries, UI/command boundaries, cargo backend boundaries, holder transfer safety, save/load safety, launch transaction safety, or bridge responsibilities.

Known non-bugs:

- Empty module slots after shuttle construction are intentional. Modules are player-installed; required slots block launch readiness, not construction.
- `Optional`/default slot-type fallback is intentional permissive behavior unless product design explicitly changes.
- Assembly construction does not require internal shuttle power in the current baseline.
