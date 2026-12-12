# M6.2A.6: Arrival Action Compatibility Audit for Living Habitat Transfer

Status: documentation, DevMode diagnostics, and one narrow Site/ClaimableSite compatibility fix. This milestone still does not support settlement, caravan, contents-lost, space, or arbitrary modded arrival paths.

Date: 2026-05-01

## Scope

M6.2A.5.1 made Living Habitat sleep/dining launch transfer part of the normal launch path, but that transfer depends on a very specific arrival seam:

1. Holder contents are exported into the launch `ActiveTransporterInfo.innerContainer`.
2. The shuttle travels through world transporters and save/load.
3. A `CT_ModularShuttleIncoming` skyfaller lands.
4. `ModularShuttleIncoming.Impact()` calls holder restore before `base.Impact()`.
5. Restored sleep/dining pawns and dining food are removed from incoming/cargo staging before vanilla can spawn them as ordinary cargo.

This audit keeps unknown arrival actions fail-closed until they are proven to pass through that seam.

## DevMode Diagnostics

M6.2A.6 adds DevMode-only logging at two points:

- World target option selection in `ShuttleWorldTargetingService.GetArrivalOptions(...)`.
- Final launch validation in `ShuttleLaunchValidator.Validate(...)`.

The diagnostic line records:

- destination tile,
- world object def names on that tile,
- `arrivalAction.GetType().FullName`,
- `arrivalAction.ToString()`,
- expected incoming skyfaller def name (`CT_ModularShuttleIncoming`),
- whether the arrival action is currently whitelisted,
- whether `CanUseHabitatLivingLaunchTransfer(...)` returned true,
- failure reason,
- Habitat sleep/dining/joy/unknown counts,
- MedicalBay patient count,
- whether a holder-transfer manifest is active.

These logs are intentionally gated by `Prefs.DevMode` to avoid ordinary player log spam.

## Current Whitelist

Known safe for Living Habitat transfer:

- `RimWorld.Planet.TransportersArrivalAction_LandInSpecificCell` only when its private `landInShuttle` field is true.
- `RimWorld.Planet.TransportersArrivalAction_VisitSite` when it holds a spawned `Site`.

Rationale:

- This is the narrow action shape currently expected to use the shuttle landing path and `CT_ModularShuttleIncoming`.
- It should reach `ModularShuttleIncoming.Impact()` and therefore the pre-`base.Impact()` restore seam.
- The whitelist is deliberately implementation-shaped rather than destination-shaped. A destination is safe only if its selected arrival action uses the restore seam.
- Vanilla `Site.GetShuttleFloatMenuOptions(...)` may fail to create `VisitSite` options when all non-downed colonists are inside the shuttle-owned Habitat holder, because vanilla checks only the transporter holders. M6.2A.6.1 adds a transfer-aware `VisitSite` edge/center option for spawned non-space sites when Living Habitat transfer is valid and the Habitat holder contains a non-downed colonist.

## Current Blacklist / Fail-Closed Set

Known unsafe:

- `TransportersArrivalAction_FormCaravan`.
- Null arrival action / contents-lost fallback.

Unknown and therefore fail-closed for Habitat occupants:

- `TransportersArrivalAction_AttackSettlement`.
- `TransportersArrivalAction_VisitSettlement`.
- `TransportersArrivalAction_GiveGift`.
- `TransportersArrivalAction_GiveToCaravan`.
- `TransportersArrivalAction_Trade`.
- `TransportersArrivalAction_VisitSpace`.
- `TransportersArrivalAction_TransportShip`.
- Any modded or future `TransportersArrivalAction` not explicitly audited.

Unknown actions may still be fine for ordinary cargo-only launches, but they must not carry Living Habitat holder contents until proven.

## Failure Reasons

M6.2A.6 distinguishes these internal failure reasons:

- active holder transfer manifest,
- joy occupant unsupported,
- unknown Habitat occupant / orphan dining food / invalid record,
- unsupported arrival action,
- MedicalBay patient occupied,
- transfer service unavailable.

The regular UI may still use existing broad issue text in some places, but DevMode logs and final launch validation now make unsupported arrival action visible through `CT_Shuttle_Launch_Failed_HabitatTransferUnsupportedArrival`.

## Test Matrix

Map landing:

- Select a normal landing tile that produces `TransportersArrivalAction_LandInSpecificCell` with `landInShuttle=true`.
- Confirm DevMode logs show `supportedArrivalAction=True`.
- Sleep/dining transfer may proceed if Habitat state is valid.

Rescue quest / distant site:

- Select the quest/site target with Habitat sleep/dining occupants inside.
- Record the logged `arrivalActionType`.
- Keep the launch blocked unless the logged action is later proven to use `CT_ModularShuttleIncoming` and the restore seam.

Settlement:

- Select attack/visit/trade/gift settlement options.
- Record the logged action types.
- Keep Living Habitat transfer blocked for now.

Caravan / form caravan:

- Must remain blocked for Habitat occupants.
- There is no incoming skyfaller restore seam, so holder contents would risk becoming ordinary transporter contents or disappearing into caravan semantics.

Contents-lost fallback:

- Must remain blocked for Habitat occupants.
- Null arrival action cannot restore holder contents.

Site / ClaimableSite:

- A spawned non-space `Site` may now receive explicit edge/center `TransportersArrivalAction_VisitSite` options when vanilla returns no site shuttle option only because the colonists are held in Living Habitat.
- The added options still run through final launch validation, holder manifest export, world travel/save-load, `CT_ModularShuttleIncoming`, and pre-`base.Impact()` restore.
- This is not a settlement/caravan/general-world-object unlock. Null arrival remains blocked.

M6.2A.6.1 safe VisitSite polish:

- The transfer-aware Site / ClaimableSite fallback now delegates option construction back to vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)`.
- It supplies a transfer-aware holder list containing the normal resolved transporter holders plus `CompShuttleHabitatOccupancy`, so vanilla `CanVisit(...)`, click-time revalidation, labels, and confirmation behavior are reused instead of hand-building edge/center options.
- Final supported-arrival validation also rejects `VisitSite` if the site is no longer spawned, is space-generated, or is blocked by enter cooldown.
- This does not change the supported scope: joy occupants, MedicalBay patients, caravan, settlement, space, null/contents-lost, and arbitrary modded arrivals remain blocked.

Joy / Recreation Room:

- Must remain blocked.
- M6.2A supports Living Habitat sleep/dining only.

MedicalBay:

- Must remain blocked.
- MedicalBay patient transfer is M6.3 territory.

## M6.2A.6.1 Playtest Checkpoint

Current implementation:

- Site / ClaimableSite fallback uses vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)`.
- The fallback holder list contains normal transporter holders plus `CompShuttleHabitatOccupancy`, so vanilla `CanVisit(...)` can see non-downed colonists held in Living Habitat sleep/dining records.
- The mod no longer hand-builds edge/center `VisitSite` actions for this fallback.
- Joy / Recreation Room occupants are not transferred and still block launch.
- MedicalBay patient launch blocking is unchanged.

Hand-tested Site / ClaimableSite results:

- Sleeping colonists can launch to a ClaimableSite through the safe `VisitSite` option.
- Dining occupant + dining food can launch to a ClaimableSite and restore through the Habitat holder path.
- Mixed sleep + dining occupants can launch to a ClaimableSite.
- Save/load during world travel preserves the holder-transfer manifest and restores on arrival.
- Restored pawns return to the Habitat holder state rather than being treated as ordinary cargo.
- Dining food was not duplicated and was not lost in the tested ClaimableSite path.

Still forbidden:

- Joy / Recreation Room occupant transfer.
- MedicalBay patient transfer.
- Caravan arrival.
- Settlement trade/gift/visit/attack arrival.
- Space site arrival.
- `arrivalAction=null` / contents-lost fallback.
- Modded or unknown arrival actions that have not been audited against the modular incoming restore seam.

## M6.2A.5.2 Naming And Failure Policy Polish

This checkpoint keeps the Site / ClaimableSite arrival set unchanged and does not add any new arrival action support.

## M6.2B.5.1 Joy-only Cross-reference

M6.2B.5.1 extends the same safe `VisitSite` fallback to joy-only Habitat / Recreation Room transfer:

- It still calls vanilla `TransportersArrivalAction_VisitSite.GetFloatMenuOptions(...)`.
- It still uses ordinary transporter holders plus `CompShuttleHabitatOccupancy` as the transfer-aware holder list.
- It does not add a new arrival class or revive hand-written edge/center action construction.
- It accepts `transferMode=joy-only` only after the formal M6.2B.5 joy gate passes.
- Mixed sleep/dining + joy, MedicalBay patient transfer, caravan, settlement, space, null/contents-lost, and unknown/modded arrival paths remain forbidden.

Formal path polish:

- Formal sleep/dining launch transfer logs and manifest debug notes now avoid DevMode/spike wording.
- Dev local staging export/restore tools remain explicitly debug-only.
- Restore failure diagnostics continue to include manifest entry details such as thing ID, def name, label, `ActivityID`, phase, and debug notes through manifest dump output.
- Formal restore failure attempts visible safe eject near the incoming shuttle before falling back to local debug staging quarantine.
- If restore cannot find required manifest Things, the manifest remains active instead of being silently cleared.

Readiness / launch reason polish:

- Joy occupants use the Recreation Room unsupported issue/failure path and remain blocked.
- Invalid Living Habitat state, such as unknown holder pawns, orphan dining food, or invalid records, uses a distinct invalid-state issue/failure path.
- Unsupported arrival actions continue to use the unsupported-arrival issue/failure path.
- Active manifests and MedicalBay patients keep their existing dedicated blockers.

## Next Recommendation

Use M6.2A.6 DevMode logs to collect real arrival action types for settlement, special site, space, and modded targets. Promote a new action only in a later milestone after confirming it:

- creates or uses `CT_ModularShuttleIncoming`,
- reaches `ModularShuttleIncoming.Impact()`,
- preserves the shuttle `CompTransporter` staging container until restore,
- allows pre-`base.Impact()` removal of manifest Things,
- does not convert holder contents into caravan contents or lost cargo.

Until then, unknown arrival actions remain fail-closed for Living Habitat sleep/dining occupants.

Near-term sequence:

- M6.2B.2: Joy local staging export spike, still without formal joy blocker relaxation.
