# Cargo Partial Quantity ExecPlan

## Goal

Add quantity-aware load, queued-cancel, and loaded-unload operations for shuttle cargo while keeping cargo truth behind the existing command/backend boundary.

## Scope

- Cargo commands and command handler.
- Vanilla transporter cargo backend/adapter.
- Pending load destination bookkeeping for refrigerated auto-transfer plans.
- V2 load cargo, queued load, and cargo bay contents UI.
- Cargo quantity localization keys.

Out of scope:

- DBH Additional Module and Hygiene Suite behavior.
- Launch, shield, weapon, surface shield, pawn holder, and unrelated gameplay systems.
- Cargo mass balance changes.

## Progress

- Read-only scan completed: load selection already uses `TransferableOneWay.CountToTransfer`; queued cancel and loaded unload are whole-entry only.
- Added count to cargo cancel/unload commands and backend methods.
- Added partial queued cancel with pending refrigerated destination consumption.
- Added quantity controls to V2 load cargo rows, queued-load rows, and loaded cargo unload menu.
- Added English and ChineseSimplified quantity keys.
- Reworked quantity controls to use RimWorld-style modifier steps: click 1, Ctrl 10, Shift 100, Ctrl+Shift 1000.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Decision Log

- Reuse `ThingOwner.TryDrop(..., count, ...)` for partial unload so vanilla holder semantics perform the split/drop.
- Keep pawn cargo whole-only: pawn entries can be canceled/unloaded as one pawn, but not partially.
- Synchronize refrigerated pending destination records by consuming the canceled count instead of removing every matching record.

## Outcome

- Cargo can now load by selected count, cancel queued item stacks by 1/10/all, and unload loaded item stacks by 1/10/all through the command/backend boundary.
- Quantity UI now uses shared modifier-step behavior for load adjustment, partial queued cancel, and partial loaded unload.
