# 05_CODEX_PROMPT_TEMPLATES

Use these prompts to route Codex sessions toward the current source of truth.
Do not use historical plans as the default task entry point.

Historical/reference-only material:
- `Source/Backup`
- `Docs/Backup`
- `plans/PHASE1_EXECPLAN.md`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

## Template A: Load Current Context

Please read the current control documents first, then reply only with:
"context loaded + the task boundary I am ready to execute".

Required files:
- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- the active `plans/*.md` named by the task

Notes:
- `inputs/` is raw material, not final specification.
- If raw material conflicts with `Docs/`, `AGENTS.md`, or the active plan, follow the latter.
- Do not treat `plans/PHASE1_EXECPLAN.md` or `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md` as the current implementation entry point.

---

## Template B: Execute A Gate Task

Please execute the current module-readiness Gate task:

`plans/MODULE_READINESS_HARDENING_EXECPLAN.md`

Requirements:
- read `AGENTS.md`, `PLANS.md`, `Docs/01_ARCHITECTURE.md`, `Docs/02_DECISIONS.md`, `Docs/04_TASK_BOARD.md`, `Docs/06_ACCEPTANCE_CHECKLIST.md`, and the Gate ExecPlan first
- work only inside the milestone named by the user
- do not start shield, weapon, workbench, or broad third-party API implementation while the Gate is incomplete
- keep controller/profile/runtime/UI/bridge responsibilities separated
- update the Gate plan's Progress, Verification, Decision Log, and Outcome sections
- list touched files and explain why the change belongs to the selected Gate milestone
- if validation cannot run, state the reason directly

---

## Template C: Execute One Hardening Milestone

Continue `plans/MODULE_READINESS_HARDENING_EXECPLAN.md` and execute only the next incomplete hardening milestone:

<milestone name or "next incomplete">

Requirements:
- inspect current progress before editing
- do not repeat already completed milestones
- do not broaden into module feature work
- keep runtime truth out of `ShuttleProfile`
- keep UI writes command-only and UI reads read-model/read-port based
- update the ExecPlan with concrete progress and verification notes before finishing
- output the milestone name, touched files, verification result, and any remaining risk

---

## Template D: Review Only, No Code Changes

Please review the current branch strictly against:
- `AGENTS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- the active `plans/*.md` for this task

Do not modify code, XML, or documentation unless I explicitly ask for a follow-up patch.

Focus on:
- Assembly/Profile/Runtime boundary violations
- module code directly mutating core state
- UI directly writing durable state or backend internals
- bridge code becoming business orchestration
- stale historical plans or backup code being used as active implementation input
- missing save/load safety notes when durable runtime state changes

Output format:
1. Blocking issues
2. Non-blocking issues
3. Documentation drift
4. Minimal fix recommendation

---

## Template E: Module Development Task

Please prepare or execute the following module-development task:

<describe the module task>

Before implementation:
- read `AGENTS.md`
- confirm `plans/MODULE_READINESS_HARDENING_EXECPLAN.md` is complete if this is shield, weapon, workbench, or third-party API work
- read `Docs/01_ARCHITECTURE.md`, `Docs/02_DECISIONS.md`, `Docs/04_TASK_BOARD.md`, and `Docs/06_ACCEPTANCE_CHECKLIST.md`
- read or create the specific active ExecPlan for this module task

Rules:
- profile-only built-in modules may proceed only after the Gate passes
- runtime-bearing modules must store live values in runtime state, not profile or UI state
- modules must participate through provider/contributor/facet/command/service boundaries
- third-party-style capabilities must use explicit registry or extension seams, not tag-driven core if/else logic
- UI must read through read models/ports and write through commands
- update the active ExecPlan's Progress, Verification, Decision Log, and Outcome sections

Final response must include:
- active milestone
- touched files
- why the change matches the active plan
- verification performed or why it could not run
