# HOTFIX-REFRIGERATED-CARGO-CUSTOM-CORPSE-FILTER

## Purpose / Big Picture

Fix the mismatch between the V3 refrigerated cargo config UI and refrigerated cargo admission. The UI lets players enable a custom refrigerated filter and explicitly allow animal corpses, but the module-level `allowCorpses=false` hard gate currently rejects corpses before that custom filter can take effect. The intended behavior is that refrigerated cargo still rejects corpses by default, while an explicit custom filter can opt a refrigerated module into accepting allowed corpses.

## Scope

- Add one shared refrigerated corpse admission policy.
- Allow `HasCustomAutoTransferFilter=true` plus a matching custom filter to override `allowCorpses=false` for refrigerated cargo admission.
- Apply the policy to Load Cargo cold routing, manual normal-to-cold transfer, and background auto-transfer.
- Keep existing capacity, module enabled, logistics, cooling, partial stack, holder transfer, and rollback behavior unchanged.

## Non-Goals

- Do not change normal cargo region filters.
- Do not make refrigerated modules accept corpses by default.
- Do not remove or rename `allowCorpses`.
- Do not add save/load fields, Scribe labels, Def names, or migration behavior.
- Do not change refrigerated holder transfer, launch transfer, rollback, arrival restore, destruction, or emergency recovery logic.
- Do not change External SDK cargo APIs.
- Do not redesign refrigerated cargo UI.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`

## Architecture Constraints

- Cargo truth stays behind the cargo backend/controller boundary.
- UI writes continue through existing commands.
- The module def remains the default policy source.
- The player's custom refrigerated filter is assembly configuration, not runtime cargo truth.
- This fix must not mutate holder transfer or launch transfer behavior.

## Touched Files

- `Source/Cargo/Refrigerated/ShuttleColdTransferMatcher.cs`: shared corpse admission policy and auto-transfer use.
- `Source/Cargo/Refrigerated/ShuttleColdTransferPreflightService.cs`: manual transfer preflight use.
- `Source/Cargo/Refrigerated/ShuttleCargoColdTransferService.cs`: pass effective module filter config into manual/load-routing preflight.
- `Source/Cargo/ShuttleCargoLoadAdmissionResolver.cs`: Load Cargo refrigerated routing use.
- `plans/HOTFIX_REFRIGERATED_CARGO_CUSTOM_CORPSE_FILTER_EXECPLAN.md`: execution record.
- `Assemblies/CeleTech_Shuttle.dll`: Release build output if validation succeeds.

## Migration / Save-Load Risk

No save/load risk. This task adds no Scribe labels, persisted fields, Def names, XML keys, runtime state buckets, holder records, world object payloads, skyfaller payloads, or migration behavior.

## Implementation Plan / Milestones

### Milestone 1: Shared Policy

- Action: add a shared helper that decides whether a corpse may enter refrigerated cargo.
- Intended behavior: `allowCorpses=true` permits corpses; otherwise only a custom filter that allows the corpse permits it.
- Prohibited changes: no XML default change and no new saved state.
- Verification: static review confirms all refrigerated corpse gates call the helper.

### Milestone 2: Load Routing And Auto-Transfer

- Action: use the shared policy in Load Cargo cold routing and background auto-transfer selection.
- Intended behavior: cold routing accepts a corpse only when the module allows corpses by def or the custom filter explicitly allows it.
- Prohibited changes: do not change regular cargo acceptance or mass/capacity checks.
- Verification: build succeeds and static grep shows no old `thing is Corpse && !moduleDef.allowCorpses` gates remain in the targeted paths.

### Milestone 3: Manual Transfer

- Action: pass the module's effective refrigerated filter config into normal-to-cold preflight.
- Intended behavior: manual transfer follows the same custom-filter override as cold routing and auto-transfer.
- Prohibited changes: do not change holder transfer mechanics or rollback paths.
- Verification: build succeeds; manual test should no longer produce `This refrigerated cargo module does not allow corpses` when the custom filter allows the corpse.

## Verification Commands

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
rg "does not allow corpses|thing is Corpse|allowCorpses" Source\Cargo Source\Commands Defs\ModularShuttle\Modules\Modules_RefrigeratedCargo.xml
```

## Manual Test Matrix

- Normal cargo rejects animal corpse, refrigerated custom filter allows animal corpse: Load Cargo should list/select it for cold routing.
- Normal cargo rejects animal corpse, refrigerated custom filter allows animal corpse: manual transfer from normal cargo to refrigerated cargo should succeed.
- Refrigerated custom filter disabled and `allowCorpses=false`: corpse should still be rejected.
- Refrigerated custom filter enabled but the corpse is not allowed by the filter: corpse should still be rejected.
- Non-corpse rottable item path remains unchanged.
- Refrigerated capacity, disabled module, missing logistics, partial stack policy, and active launch transfer blockers remain unchanged.

## Progress

- [x] 2026-06-15: Created ExecPlan for custom refrigerated corpse filter override.
- [x] 2026-06-15: Implemented shared corpse admission policy.
- [x] 2026-06-15: Applied policy to Load Cargo cold routing, manual transfer, and auto-transfer.
- [x] 2026-06-15: Ran build and static verification.

## Surprises & Discoveries

- Manual normal-to-cold transfer had to resolve the module's effective refrigerated filter config because it previously only saw the module def and therefore could not know about the player's explicit custom filter.

## Decision Log

- 2026-06-15: Keep `allowCorpses=false` as the default module policy; only an explicit custom refrigerated filter can override it.
- 2026-06-15: Do not apply the whole custom filter as a new manual-transfer acceptance filter; use it only to override the corpse gate so existing manual transfer semantics stay narrow.

## Outcome / Handoff

- Current state: implemented.
- Verification: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors; `git diff --check` passed with LF/CRLF warnings only; static `rg` confirmed the old targeted corpse hard-gates were replaced by the shared helper.
- Next step: in-game manual test with normal cargo rejecting an animal corpse while refrigerated custom filter allows it, covering Load Cargo cold routing and manual normal-to-cold transfer.
