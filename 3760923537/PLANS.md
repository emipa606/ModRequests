# PLANS.md

This file defines the repository ExecPlan format. An ExecPlan is the living design and execution record for complex Codex work.

ExecPlans live in `plans/*.md`. They must be concrete enough that a new Codex session can continue the task by reading the plan and the current repository.

## When An ExecPlan Is Required

Create or update an ExecPlan before work that:

- touches three or more files
- spans multiple subsystems or folders
- changes architecture boundaries
- changes save/load schema, migration behavior, or durable runtime state
- changes UI host rules, command routing, or read-model boundaries
- changes public third-party extension APIs
- touches holder transfer, cargo transfer, launch, rollback, or recovery
- requires staged implementation across multiple turns
- is expected to take more than 30 minutes

## Required ExecPlan Sections

Every active ExecPlan must include these sections.

### 1. Purpose / Big Picture

Explain the problem, the user-visible or developer-visible outcome, and why the task belongs in the current architecture.

### 2. Scope

List exactly what is in scope for this task.

### 3. Non-Goals

List what must not be changed. This section is mandatory for refactors, save/load work, holder transfer work, cargo work, launch work, UI boundary work, and third-party API work.

### 4. Source Of Truth / Context

Name the controlling docs and plans, such as:

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- relevant active `plans/*.md`

Do not use backup folders or historical plans as current specifications unless this section explicitly says so.

### 5. Architecture Constraints

Record the boundaries that must be preserved, especially:

- `AssemblyState` vs `ShuttleProfile` vs `RuntimeState`
- UI read-model/read-port and command-only writes
- bridge adapter-only responsibilities
- cargo backend/controller ownership
- holder transfer transaction and recovery ownership
- third-party API extension seams

### 6. Touched Files

List expected files and responsibilities. Update this section when actual touched files differ from the original plan.

Use exact paths, for example:

- `Source/Core/ShuttleController.cs`: reason for change
- `Source/CMC_Shuttle_Extension.csproj`: required explicit compile include update for new `.cs` files
- `Languages/...`: localization key changes, if allowed by scope

### 7. Migration / Save-Load Risk

State whether the task changes:

- Scribe labels
- persisted fields
- Def names or XML keys
- saved holder records
- runtime state buckets
- world object or skyfaller payload data
- migration behavior

If there is no save/load risk, say so explicitly. If there is risk, describe compatibility policy and required tests.

### 8. Implementation Plan / Milestones

Break the work into verifiable steps. Each milestone should have:

- target files
- intended behavior
- prohibited changes
- verification for that milestone

### 9. Verification Commands

List exact commands to run. Choose from these as appropriate:

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

If a command is not run, the ExecPlan and final response must state why.

### 10. Manual Test Matrix

This section is required when the task touches holder transfer, cargo, launch, arrival, rollback, recovery, save/load, or destruction behavior.

If the task does not touch these areas, say: `Not required for this task; no holder/cargo/launch behavior changed.`

Holder transfer test coverage should include:

- export from source holder
- rollback to original holder
- restore on arrival
- save/load while held
- failure injection if available
- destruction or emergency recovery path
- no occupant/item duplication or loss

Cargo test coverage should include:

- load cargo
- unload cargo
- withdraw from cargo
- deposit into cargo
- partial stack behavior
- mass/capacity limits
- refrigerated cargo path if touched
- rollback/recovery path if touched
- no item duplication or loss

Launch test coverage should include:

- launch validation success and failure
- launch with normal cargo
- launch with refrigerated cargo if touched
- launch with Habitat/MedicalBay/MechCharger occupants if touched
- launch failure rollback
- arrival restore
- save/load around launch or world object state if touched

### 11. Progress

Use checkboxes or dated bullets. Update this during the task, not only at the end.

### 12. Surprises & Discoveries

Record facts discovered during implementation that were not obvious in the initial plan.

### 13. Decision Log

Record important decisions and why they were made. This is required even when the decision is to avoid a tempting refactor.

### 14. Outcome / Handoff

Summarize:

- what changed
- what did not change
- verification results
- remaining risks
- next recommended step

## ExecPlan Maintenance Rules

- Keep the plan self-contained.
- Update the plan when the implementation diverges from it.
- Do not treat old backup plans as active source of truth.
- For new `.cs` files, include `Source/CMC_Shuttle_Extension.csproj` in touched files and update explicit compile includes.
- For docs-only tasks, state that source/build validation was intentionally not run if no source changed.
- For refactors, explicitly list behavior that must remain unchanged.
- For high-risk mutation paths, split planning-only, read-only extraction, planner extraction, executor extraction, and rollback/recovery phases.

## Minimal Template

````markdown
# <Task Name>

## Purpose / Big Picture

<What problem this solves and what outcome is expected.>

## Scope

- <In-scope item>

## Non-Goals

- <Explicitly prohibited change>

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `<active plan or domain doc>`

## Architecture Constraints

- <Boundary to preserve>

## Touched Files

- `path/to/file`: <reason>

## Migration / Save-Load Risk

<No save/load risk, or exact schema/migration risk.>

## Implementation Plan / Milestones

### Milestone 1

- Action:
- Verification:

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

## Manual Test Matrix

Not required for this task; no holder/cargo/launch behavior changed.

## Progress

- [ ] Milestone 1

## Surprises & Discoveries

- None yet.

## Decision Log

- None yet.

## Outcome / Handoff

- Current state:
- Verification:
- Next step:
````
