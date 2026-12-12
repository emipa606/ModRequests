# Weapon Reload State Machine

## Purpose

This document records the current shuttle-owned weapon reload behavior. It is
not a Combat Extended compatibility spec; the main assembly does not reference
CE types.

## Current Behavior

Each weapon module with an ammo extension owns a `ShuttleWeaponAmmoState`.
Important fields are:

- `LoadedAmmoCount`: rounds currently loaded in the shuttle magazine.
- `MagazineCapacity`: current magazine capacity after tuning.
- `ReloadRequested`: a reload request is pending.
- `ReloadInProgress`: reload work is currently ticking.
- `ManualReloadJobActive`: a pawn/manual reload job is reserved or active.
- `ReloadRequestKind`: durable pending request kind.
- `ActiveReloadRequestKind`: durable kind that started the current reload.
- `ReloadExecutorKind`: durable single executor owner (`AutomaticLoader` or `Pawn`).
- `ManualReloadPawnThingID` / `ManualReloadJobLoadID`: durable identity used to
  reconcile a Pawn claim after interruption or save/load.
- `nextAutomaticReloadCheckTick`: runtime-only automatic retry throttle.

Reload request kinds:

- `Manual`: player/manual command. Its first automatic-source attempt is
  immediate; source-unavailable rechecks are throttled while a Pawn Job may
  still claim the request.
- `RequiredForFire`: loaded ammo is below `ammoPerShot`; the weapon cannot fire
  until enough ammo is loaded.
- `AutoTopOff`: the weapon can fire but the magazine is not full.

Partial reload is supported:

- Available ammo does not need to fill the entire magazine gap.
- Reload count is `min(neededToFullMagazine, availableAmmo)`.
- A reload completes successfully when consumed ammo is greater than zero.
- `LoadedAmmoCount >= ammoPerShot` remains the fire permission rule.

Automatic reload behavior:

- Required-for-fire requests may remain pending, but failed cargo/source checks
  schedule a retry cooldown so cargo is not queried every weapon tick.
- Auto-top-off is exclusive to an enabled ammo-loader module and a weapon whose
  per-weapon automatic reload option is enabled. It is requested when loaded
  ammo is at or below the global combat-setting threshold (default 20 ammo
  units), while the weapon still has enough ammo for one fire cycle.
- A successful burst performs the threshold check immediately. An idle
  60-tick fallback check covers settings changes and already-low magazines
  without scanning profile modules on every idle weapon tick.
- Auto-top-off is low priority and must not block cooldown fast paths when the
  weapon can already fire. A queued top-off waits until the active Verb burst
  has ended before automatic reload work starts.
- While an automatic request is retry-throttled, cannot fire, and has no active
  warmup/burst/cooldown/reload work, the weapon tick may return before the full
  targeting/fire pipeline.
- Reload power is admitted during the power-demand pass. Reload work advances
  only when that same tick's demand was admitted. If demand would leave the
  internal bus unpowered, the reload pauses and retries power admission at a
  bounded cadence instead of continuously holding the bus offline.
- Hold Fire and `FireControlMode.Offline` stop firing but do not stop an active
  reload. A disabled module or unavailable reload power may still pause work.

Manual reload behavior:

- A player reload command means "fill the magazine" and has higher continuation
  priority than `RequiredForFire` and `AutoTopOff`. Automatic requests cannot
  downgrade an existing Manual request.
- If a player command arrives while an automatic-loader or Pawn trip is active,
  that trip keeps its executor, claim, quoted source and active request kind.
  The Manual request is retained as the pending intent and is applied only at
  the completion boundary. A partial completion then queues another bounded
  trip; a full completion clears the intent.
- Pawn claim acquisition snapshots the then-pending request into
  `ActiveReloadRequestKind`, just as automatic-loader start already does. That
  snapshot survives save/load and is released with the exact Pawn/Job claim;
  later promotion changes only the pending continuation.
- A manual reload requests a full magazine. When one Pawn carry cannot supply
  the remaining amount, the completed Job releases its exact claim and leaves
  the manual request pending so a new bounded Job can quote, reserve, and carry
  the next batch. The current Job never loops and reservations do not span trips.
- Without an enabled automatic ammo loader, a manual request remains a Pawn-owned request. It does
  not report the missing loader as its blocker or attempt to turn map ammunition into an automatic
  cargo transfer.
- Invalid manual requests clear immediately. A request blocked only because the
  shuttle cargo/automatic source is empty or unavailable remains visible to the
  Pawn WorkGiver and throttles automatic-source rechecks.
- WorkGiver availability checks do not acquire a claim. The Job acquires its
  claim only after its cleanup action has been registered, and the claim is
  bound to the current Pawn and Job load ID.
- The WorkGiver asks the reload authority for a detached plan containing the
  selected compatible ammo `ThingDef`, needed count, and work ticks. It then
  finds a reachable, reservable, non-forbidden map stack; map search never runs
  from the weapon tick pipeline.
- The WorkGiver belongs to the Hauling work type because its admission path is a map-stack delivery;
  colonists do not need Crafting work enabled merely to notice the request.
- The Job reserves the shuttle and ammo stack, claims the exact ammo/module
  pair, carries up to the requested count, works at the shuttle, and completes
  through `ShuttlePawnCarriedAmmoSource`.
- Pawn completion consumes only the compatible carried stack. It does not
  withdraw from shuttle cargo. Interruption, stale plans, or failed completion
  drop any carried remainder back onto the map.

## Important Invariants

- `ReloadRequestKind`, `ActiveReloadRequestKind`, and `ReloadExecutorKind` are
  saved. Old saves that lack a request kind still use magazine-state inference
  as a compatibility fallback.
- Exactly one reload executor may own a weapon. Automatic reload cannot start
  while a valid Pawn claim exists, and Pawn completion must present the same
  Pawn and Job identity that acquired the claim.
- Saved Pawn claims are reconciled against the map's active Pawn job. Missing,
  stale, or pre-fix identity data is released instead of blocking future work.
- Reload-in-progress always ticks before retry early return decisions.
- Reload progression and request processing happen before the fire-control hard
  stop so fire-control modes do not own the reload lifecycle.
- Warmup, bursting, and cooldown progression are not skipped by automatic retry
  throttling.
- Final firing still goes through existing operate, prepare/reload, target
  validation, and `BeginBurst` checks.
- Cargo broker behavior is not owned by the reload state machine.
- The map-haul source does not stage ammo in a new holder and does not modify
  cargo, transporter, launch, or holder-transfer ownership.

Module removal and replacement:

- Loaded core-magazine ammunition is quoted before the weapon runtime record is
  deleted and joins the assembly operation's existing refund list.
- The weapon runtime contribution is read-only. Assembly removal/replacement
  still owns Thing creation, durable pending refunds, cargo deposit or map
  placement, and failure handling.
- Only committed `LoadedAmmoCount` is returned. Ammunition currently carried by
  a reload Pawn remains Pawn-owned and follows the Job's interruption/drop path.
- A positive loaded count without a resolvable matching ammo `ThingDef` blocks
  replacement/removal instead of silently deleting the rounds.
- A future CE backend must quote from its sole magazine facet; it must not mirror
  CE live ammunition into `ShuttleWeaponAmmoState` for this refund path.

## How To Test

With Development mode and `[DEV] Detailed performance breakdown logs` enabled,
filter the log for `WeaponReloadBaseline`. Each completed trip reports the module,
weapon, request/executor, source, ammunition, loaded before/after/capacity, committed
count, remaining source count, and whether a follow-up request was retained. Filter
for `WeaponRefundBaseline` to confirm the loaded-ammunition quote made before a
weapon module is replaced or removed. Both recorders are inert when detailed
diagnostics are disabled.

1. Magazine 100, loaded 0, cargo ammo 20.
   - Auto reload should complete with 20 loaded.
2. Magazine 100, loaded 0, cargo ammo 150.
   - Auto reload should eventually fill to 100.
3. Magazine 100, loaded 80, cargo ammo 10.
   - Auto reload should complete with 90 loaded.
4. `ammoPerShot = 5`, loaded 0, cargo ammo 3.
   - Reload should load 3 but still cannot fire.
   - Adding 2 more rounds later should allow required-for-fire reload to reach 5.
5. No matching ammo.
   - Automatic retry throttle should prevent every-tick full pipeline work.
6. Manual reload with too little ammo.
   - The available batch should commit and the request should remain pending for
     more compatible map ammo; canceling the request should stop further Jobs.
7. Manual reload with compatible ammo split across two or more stockpile stacks
   and no shuttle cargo ammo.
   - Pawn should reserve the stack, carry it to the shuttle, consume exactly the
     loaded amount, then take newly quoted Jobs until the magazine is full.
   - A Pawn with Hauling enabled and Crafting disabled should still take the Job.
   - The pending request should not report `Ammo loader unavailable` while it is waiting for a Pawn.
8. Interrupt the Pawn after pickup and before completion.
   - The claim should release, carried ammo should be dropped, and loaded ammo
     should not increase.
9. Set automatic-loader top-off threshold to 20, with loaded ammo at 20.
   - An enabled ammo loader should queue top-off; without an ammo loader, no
     `AutoTopOff` request or Pawn top-off Job should be created.
10. Replace a loaded 6mm or 40mm module.
   - The exact selected-ammo loaded count should be returned with the replacement
     refunds, and the new module should start with its own new magazine state.
11. Remove a loaded weapon module.
   - Loaded ammunition should join the durable pending-refund holder before the
     runtime record is deleted, then use the existing cargo-first/map-drop return.
12. Start `RequiredForFire`, then press the direct reload or Reload All command
    before its first trip completes.
   - The active executor and claim should remain unchanged.
   - A partial first completion should retain `nextRequest=Manual`, and bounded
     follow-up trips should continue until full without another player click.
13. Repeat test 12 with an automatic loader, a Pawn reload Job, save/load during
    the first trip, cancellation, and a mixed 6mm/40mm Reload All command.
   - No duplicate executor, double consumption, resurrected cancellation or
     automatic downgrade of the Manual request should occur.
