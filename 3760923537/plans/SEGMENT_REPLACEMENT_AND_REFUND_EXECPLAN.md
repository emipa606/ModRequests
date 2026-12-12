# Segment Replacement And Refund

## Purpose / Big Picture

Allow shuttle assembly to be iterated without punishing players for development-time or balance-time segment/module changes. Module and segment removal should return the full construction cost, module replacement should refund the replaced module, and players should be able to replace an installed non-fixed segment after emptying all of its module slots.

This stays within the existing assembly architecture: UI requests commands, command handlers validate through guards, construction/removal systems own pawn work orders, and `AssemblyState` remains the source of installed topology.

## Scope

- Change removal refunds for modules and segments from partial to 100%.
- Add segment replacement construction flow for installed, non-fixed/non-locked compatible segment slots.
- Require every module slot in the target segment to be empty before segment replacement can start or complete.
- Refund the replaced module/segment at 100% during replacement completion.
- Add/update UI actions and localization needed for segment replacement.
- Remove the mechanical "only structural mass applies" wording from disabled-module issue text.

## Non-Goals

- Do not change cargo loading, cargo rollback, holder transfer, launch, arrival, destruction, or emergency recovery semantics.
- Do not allow replacing fixed or locked segment slots.
- Do not implicitly remove child modules during segment replacement.
- Do not change saved field names, Scribe labels, def names, or migration behavior.
- Do not change the actual disabled-module mass rule; only adjust the displayed text.

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`

## Architecture Constraints

- `AssemblyState` stores installed segments/modules and slot topology only.
- `ShuttleProfile` remains derived and non-persistent.
- `RuntimeState` owns construction/removal orders and live runtime buckets.
- UI writes go through command interfaces only.
- Cargo backend and holder transfer paths must not be bypassed or rewritten.
- Segment replacement must validate at request time and completion time because assembly state may change while construction work is active.

## Touched Files

- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`: add segment replacement mutation/validation.
- `Source/Runtime/AssemblyMutation/ShuttleAssemblyMutationGuard.cs`: add segment replacement guard with empty-module and cargo/transfer checks.
- `Source/Commands/ShuttleAssemblyCommands.cs`: add replace-segment and begin-segment-replacement commands.
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`: handle replace-segment final mutation.
- `Source/Commands/ShuttleAssemblyConstructionCommandHandler.cs`: route segment replacement construction.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionKind.cs`: add segment replacement order kind.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionOrder.cs`: persist existing kind enum value only; no new fields expected.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyConstructionSystem.cs`: begin/complete segment replacement and refund old target.
- `Source/Runtime/AssemblyConstruction/ShuttleAssemblyRefundUtility.cs`: shared 100% refund utility for module/segment costs.
- `Source/Runtime/AssemblyRemoval/ShuttleModuleRemovalService.cs`: use full refund utility for removal.
- `Source/CMC_Shuttle_Extension.csproj`: include new `.cs` file.
- `Source/UI/Common/Actions/Main/IShuttleMainSegmentInstallUIActions.cs`: expose segment replacement actions.
- `Source/UI/Common/Actions/Main/ShuttleMainInstallPolicy.cs`: add segment replacement UI policy.
- `Source/UI/Common/Actions/Main/ShuttleMainInstallText.cs`: add segment replacement tooltip text.
- `Source/UI/ShuttleControl/Actions/Main/ShuttleMainSegmentInstallUIActions.cs`: open replacement candidates and dispatch replacement construction.
- `Source/UI/ShuttleControl/Pages/Main/V3MainSegmentCardDrawer.cs`: show replace/manage action for installed segments.
- `Source/UI/ShuttleControl/Pages/Main/V3MainSegmentInstallCandidateBuilder.cs`: support replacement candidate filtering.
- `Source/UI/ShuttleControl/Pages/Main/Dialog_ShuttleMainSegmentInstallV3.cs`: support replacement title/button text.
- `Languages/English/Keyed/CeleTech_Shuttle.xml`: add/update UI and issue text.
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`: add/update UI and issue text.

## Migration / Save-Load Risk

No new persisted fields or Scribe labels are planned. `ShuttleAssemblyConstructionKind` gains a new enum value; active construction orders from older saves keep their existing enum values. Saves made with an active segment replacement order will require this new code to load that active order meaningfully, which is acceptable for the current development branch.

## Implementation Plan / Milestones

### Milestone 1

- Action: Add 100% refund utility and route removal refunds through it.
- Verification: Build compiles; removed modules/segments still prepare refunds before mutation.

### Milestone 2

- Action: Add command, guard, mutation, and construction-system support for segment replacement.
- Verification: Build compiles; replacement refuses occupied child module slots, fixed/locked slots, cargo/transfer blockers, incompatible defs, and research-locked defs.

### Milestone 3

- Action: Add UI entry, candidate filtering, and localization for segment replacement.
- Verification: Build compiles; installed replaceable segment shows a manage/replace action; empty segment keeps install behavior.

### Milestone 4

- Action: Remove disabled-module mass wording from localization.
- Verification: Search confirms old wording is gone.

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

No holder/cargo/launch behavior is changed, but assembly mutation is cargo-sensitive. Recommended in-game checks:

- Remove an empty optional segment and confirm full construction materials are returned.
- Remove a module and confirm full construction materials are returned.
- Replace an installed module and confirm the old module's full construction materials are returned.
- Try replacing a segment with any child module still installed; confirm rejection.
- Replace an empty optional segment with a compatible segment and confirm old segment materials are returned.
- Try replacement during active construction/removal and confirm rejection.
- Try replacement with loaded or queued cargo and confirm existing cargo-sensitive rejection remains.

## Progress

- [x] Initial investigation of current construction, removal, and UI paths.
- [x] Milestone 1
- [x] Milestone 2
- [x] Milestone 3
- [x] Milestone 4

## Surprises & Discoveries

- Module/segment removal already prepares refund Things before mutating assembly state, but uses a 50% constant.
- Module replacement currently directly swaps the old module at construction completion and does not refund old materials.
- The default required cockpit/power/cargo segment slots are fixed, so the new replacement UI primarily applies to optional segment slots.
- Replacement completion needs to settle the active order after the final mutation succeeds. Leaving the order failed at that point could cause a retry to refund the newly installed part.

## Decision Log

- Use construction orders for segment replacement rather than instant UI mutation, matching module replacement and preserving pawn-work flow.
- Do not treat segment replacement as segment removal; fixed/locked slots stay protected and modules must be removed first.
- Keep the disabled-module mass rule unchanged and only remove the overly mechanical wording.
- Full refunds are centralized in `ShuttleAssemblyRefundUtility` so removal and replacement use the same cost source.
- Replacement refunds are calculated before the final swap and returned after the new construction materials are consumed. If the normal map return fails after the final mutation, the system tries a direct per-thing placement fallback and still clears the completed order.

## Outcome / Handoff

- Current state: implemented.
- Verification:
  - `git diff --check` passed; only existing LF/CRLF warnings were reported.
  - `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
  - `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures.
  - Search confirmed the old disabled-module mass wording is gone from `Languages` and `Source`.
- Remaining risks: needs in-game confirmation that optional segment replacement presents the expected action in the V3 main UI and that returned materials land near the shuttle in ordinary maps.
