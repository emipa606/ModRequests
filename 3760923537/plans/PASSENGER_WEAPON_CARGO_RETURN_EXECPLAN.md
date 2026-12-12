# Passenger Weapon Cargo Return ExecPlan

## Purpose

Fix returned trade stock and mission loot appearing in passenger inventories after a modular shuttle lands. The same symptom occurs when:

- unsold caravan weapons are carried back to the colony; and
- captured weapons are loaded for a mission-map return flight.

The durable policy for this plan is narrow: an equipped primary weapon remains pawn equipment, while any unequipped weapon still inside a boarding pawn's inventory becomes top-level shuttle cargo before world travel. Arrival can then unload pawns without carrying shuttle-owned weapon stock out in their personal inventories.

## Evidence and Root Cause

- The supplied `E:\BaiduNetdiskDownload\Player.log` contains no item-transfer exception for this symptom.
- The log's modular-shuttle tick exception is a separate Dubs Bad Hygiene `CompPipe.pipeNet` null reference while a held fixture ticks.
- Vanilla `CaravanShuttleUtility.LoadCaravanItemsIntoContainer` moves only `Pawn_InventoryTracker.FirstUnloadableThing`; inventory-stock/drug/food keep policies can leave items nested in pawn inventories.
- Vanilla `TransportersArrivalActionUtility.DropShuttle` transfers the active transporter contents into the shuttle transporter and queues a `PawnsOnly` unload job. Any weapon still nested in a pawn inventory therefore leaves the shuttle with that pawn, while top-level weapons remain in shuttle cargo.
- Map-origin and caravan-origin launches use different launch implementations, so both require the same focused normalization seam.

## Scope

- Add one focused passenger-inventory-to-cargo transfer component.
- Select only non-destroyed weapon Things in a boarding pawn's inventory.
- Do not touch `Pawn_EquipmentTracker`; equipped primary weapons remain equipped.
- Move selected weapon Things into the same flight transporter's top-level `ThingOwner`.
- Pre-collect and preflight transfer candidates before mutation.
- Roll back already-moved weapons to their original pawn inventories if a transfer fails.
- Run the transfer after map launch cargo commit and before holder export.
- Run the transfer for caravan launch before vanilla remaining-item collection and before pawns leave the caravan.
- Preserve Thing identity, quality, hit points, biocoding, comps, stack count, and modded weapon state.

## Non-Goals

- Do not change equipped weapons, apparel, drugs, food, medicine, or non-weapon inventory.
- Do not change trade pricing, trade settlement, caravan ownership, or caravan inventory UI.
- Do not redesign launch cargo handoffs, arrival unloading, holder manifests, or generic pawn loadouts.
- Do not patch `Pawn_InventoryTracker.FirstUnloadableThing` globally.
- Do not add a superclass, broad lifecycle callback, or UI mutation path.
- Do not fold this work into the weapon firing/runtime reconstruction.

## Architecture Boundaries

- The transfer operates only inside an already-authorized launch transaction.
- Map-origin transfer uses committed `ShuttleLaunchCargoHandoff` active owners; failure returns through the existing cargo rollback path.
- Caravan-origin transfer occurs before caravan/pawn destruction or world-object creation.
- The focused component never edits `AssemblyState`, `ShuttleProfile`, weapon runtime state, or UI state.
- Thing ownership is changed only with `ThingOwner.TryTransferToContainer` and verified postconditions.
- No Thing is cloned, destroyed, spawned, equipped, or recreated.

## Expected Touched Files

- `plans/PASSENGER_WEAPON_CARGO_RETURN_EXECPLAN.md`
- `Source/Launch/ShuttlePassengerWeaponCargoTransfer.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/Launch/Caravan/ModularShuttleCaravanLaunchService.cs`
- `Source/CMC_Shuttle_Extension.csproj`
- `Docs/TECH_DEBT.md`

## Save and Migration Strategy

- No new persisted state or Scribe field is required.
- Transfer completes synchronously before world travel is created.
- Existing saves and in-flight shuttles retain their current contents unchanged.
- The fix applies to newly confirmed launches after the updated assembly is loaded.

## Milestones

### Milestone 1: Focused transfer transaction

- Collect boarding pawns from the flight owner without recursively treating other holder contents as candidates.
- Collect each pawn-inventory weapon with its original owner and Thing identity.
- Transfer each whole Thing to top-level flight cargo and verify source/destination ownership.
- On failure, restore every previously moved Thing to its original pawn inventory in reverse order.
- Report fatal rollback failure instead of silently continuing.

### Milestone 2: Map and caravan launch integration

- Normalize each committed map-launch active transporter before holder export.
- On normalization failure, invoke the existing committed-cargo rollback path and abort launch.
- Normalize caravan passenger weapons before vanilla unloadable-item collection and pawn transfer.
- Leave primary equipment untouched in both paths.

### Milestone 3: Verification and handoff

- Run Release build, content validation, and `git diff --check`.
- Verify the component remains focused and no direct UI/core-state write is introduced.
- Update this plan, technical-debt status, and the manual test handoff.

## Manual Test Matrix

1. Put several ranged and melee weapons into a caravan, sell only some, return by modular shuttle, and verify all unsold unequipped weapons remain in shuttle cargo after pawns disembark.
2. Repeat with weapons of different quality, hit points, biocoding, comps, and modded definitions; verify identity/state is preserved.
3. Land on a mission map, load captured weapons, return home, and verify they remain shuttle cargo.
4. Give a boarding pawn an equipped primary weapon plus additional inventory weapons; verify the primary remains equipped and inventory weapons become shuttle cargo.
5. Repeat with multiple pawns and weapons distributed across multiple inventories; verify no loss, duplication, or reassignment.
6. Save/load on the origin map, in flight, and after landing; verify counts and Thing identities remain stable.
7. Force a launch failure after map cargo commit and verify weapons return to safe shuttle/pawn ownership without loss or duplication.
8. Verify a caravan launch blocked before mutation leaves the caravan, pawns, shuttle, and weapon owners unchanged.
9. Regression: food, medicine, drugs, apparel, non-weapon trade goods, occupants, refrigerated cargo, Auto Kitchen staged items, and holder manifests retain existing behavior.
10. If Combat Extended or a sidearm/loadout mod is active, verify only inventory weapons move; equipped primary equipment is untouched.

## Verification

Planned commands:

```powershell
git diff --check
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

Results on 2026-08-08:

- `git diff --check`: passed; only existing working-tree line-ending warnings were reported.
- Release build: passed with 0 warnings and 0 errors; all four configured assemblies built.
- Content validation: passed, 177 XML files parsed, 201 texture references scanned, 0 failures.
- RimWorld manual scenarios remain pending.

## Progress

- [x] Read the supplied Player.log and separated the Dubs Bad Hygiene held-fixture tick exception from the weapon-ownership symptom.
- [x] Decompiled the relevant RimWorld 1.6 caravan load and shuttle drop methods.
- [x] Confirmed that arrival unload mode is `PawnsOnly`; top-level cargo stays aboard while pawn-nested inventory leaves with the pawn.
- [x] Implement the focused transfer transaction.
- [x] Integrate map-origin and caravan-origin launch paths.
- [x] Complete automated verification and manual handoff.

## Surprises and Discoveries

- The reported symptom is not caused by the arrival job assigning weapons. Arrival preserves the ownership shape it receives: top-level cargo stays aboard, nested pawn inventory leaves with the pawn.
- Caravan loading intentionally respects vanilla pawn inventory keep policies, which is valid for ordinary caravans but conflicts with the modular shuttle's cargo ownership expectation for unequipped weapons.
- The supplied log's only direct modular shuttle exception is sanitation integration ticking a Dubs Bad Hygiene fixture with no pipe net; it does not identify the weapon transfer path.
- A successful caravan transfer keeps a rollback receipt until the travelling world object is created; a later exception can return the specifically normalized weapons to their original pawn inventories.

## Decision Log

- 2026-08-08: Treat unequipped inventory weapons as shuttle cargo during modular-shuttle flight. Reason: this matches both reported workflows and preserves the only unambiguous personal weapon owner, `Pawn_EquipmentTracker`.
- 2026-08-08: Normalize before arrival rather than patching arrival unload. Reason: arrival already has correct `PawnsOnly` semantics for top-level cargo, and launch is where ownership intent can be made explicit and rolled back.
- 2026-08-08: Do not patch vanilla `FirstUnloadableThing`. Reason: a global patch would alter ordinary caravans and unrelated pawn inventory policies.
- 2026-08-08: Preserve a narrow caravan rollback receipt for normalized weapons. Reason: this avoids adding a new item-loss path if later vanilla world-flight construction throws.
- 2026-08-08: Reuse the existing localized cargo-handoff failure message and keep transfer diagnostics internal. Reason: this does not add a new product-facing concept or translation surface.

## Outcome

Implemented one focused ownership-normalization transaction and connected it to both modular-shuttle launch paths. It selects only `ThingDef.IsWeapon` Things directly held by boarding pawn inventories, transfers whole Things without cloning or recreation, verifies ownership postconditions, and rolls back partial work on failure. Equipped weapons remain outside the transaction because they belong to `Pawn_EquipmentTracker`.

Map-origin launch runs normalization against each committed active transporter before refrigerated and holder exports; failure follows the existing energy and cargo rollback path. Caravan-origin launch runs normalization before vanilla unloadable-item collection and pawn transfer, retaining a receipt for exception rollback. No persisted fields, save migration, UI writes, profile changes, or weapon-runtime changes were introduced. Automated verification passed; the manual matrix above remains the acceptance gate.
