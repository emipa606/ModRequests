# MODULE_REPLACE_COMMAND

## Purpose / Big Picture

Required module slots must not become empty, but players still need to swap fixed-role modules
such as cockpit and reactor modules when better compatible defs exist.

This task adds a command-level module replacement path. The UI requests replacement through a
command, command handlers coordinate runtime lifecycle and profile rebuild, and the assembly
mutation controller performs only the atomic assembly-state swap.

## Scope

This task does:
- Add `ReplaceModuleCommand`.
- Wire replacement through `ShuttleAssemblyCommandHandler`.
- Allow `ShuttleAssemblyMutationController.ReplaceModule` on required module slots while keeping
  direct remove blocked.
- Add a Replace UI action for occupied module slots.
- Preserve runtime removal guard and install/remove notifications.

This task does not:
- Add segment replacement.
- Add workbench/job-driven installation.
- Change cargo truth.
- Change runtime state schema.
- Persist `ShuttleProfile`.

## Architecture constraints

- UI writes only through commands.
- `ShuttleAssemblyMutationController` mutates assembly topology only.
- Runtime lifecycle stays in command/controller seams, not in the mutation controller.
- Required slots may be replaced but must not be removed to empty.
- Locked slots cannot be removed or replaced.
- Cargo loaded or queued still blocks assembly mutation.

## Files and components

- `Source/Commands/ShuttleAssemblyCommands.cs`: declare `ReplaceModuleCommand`.
- `Source/Commands/ShuttleAssemblyCommandHandler.cs`: validate cargo/runtime guard and dispatch
  replace lifecycle.
- `Source/AssemblyState/ShuttleAssemblyMutationController.cs`: permit required-slot replacement.
- `Source/UI/Dialog_ShuttleControl.cs`: expose Replace on occupied module slots and send command.
- `plans/MODULE_REPLACE_COMMAND_EXECPLAN.md`: this plan and verification record.

## Milestones

### M1 - Command and Mutation

Add command and handler path. Replace required module slots atomically without allowing remove.

### M2 - UI Wiring

Show Replace for occupied, unlocked module slots. Required slots keep Remove unavailable.

### M3 - Verification

Run grep checks and Release build.

## Verification

- `rg "ReplaceModuleCommand|ReplaceModule\\(" Source/Commands Source/AssemblyState Source/UI`
- `rg "slot.IsLocked \\|\\| slot.IsRequired|Cannot remove module" Source/AssemblyState/ShuttleAssemblyMutationController.cs`
- `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Progress

- [x] M1 - Command and Mutation
- [x] M2 - UI Wiring
- [x] M3 - Verification

## Surprises & Discoveries

- `ShuttleAssemblyMutationController.ReplaceModule` already existed, but command/UI wiring was
  missing and required slots were still rejected.
- Release build passed after wiring command, mutation, and UI replacement.

## Decision Log

- Replacement is command-level, not remove-plus-install from UI, so required slots never pass
  through an empty player-visible topology.
- Replacement uses the old module's runtime removal guard before mutation, then notifies old
  removal and new installation after successful profile reconcile.
- Required module slots still reject direct `RemoveModule`, but `ReplaceModule` allows them when
  the replacement def is compatible and the slot is not locked.

## Outcome / Handoff

- Current state: complete. Occupied, unlocked module slots expose Replace in the control dialog.
  Required occupied slots keep Remove disabled but can replace compatible modules.
- Verification run:
  - `rg "ReplaceModuleCommand|ReplaceModule\\(" Source\\Commands Source\\AssemblyState Source\\UI`
  - `rg "slot\\.IsLocked \\|\\| slot\\.IsRequired|Cannot remove module|Cannot replace module" Source\\AssemblyState\\ShuttleAssemblyMutationController.cs Source\\UI\\Dialog_ShuttleControl.cs`
  - `rg "CanRequestModuleReplace|CanRequestModuleRemove|OpenReplaceModuleMenu" Source\\UI\\Dialog_ShuttleControl.cs`
  - `rg "Scribe_.*ShuttleProfile|Scribe_.*profile|Scribe_Deep\\.Look\\(ref this\\.profile" Source\\Core Source\\AssemblyState Source\\Profile`
  - `dotnet build Source\\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Manual smoke still recommended: replace cockpit, reactor, battery, and scanner modules in-game,
  including a queued/loaded cargo blocked case.
