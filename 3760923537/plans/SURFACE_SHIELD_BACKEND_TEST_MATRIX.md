# Surface Shield Backend Test Matrix

This matrix covers the Phase 8 test-balance Surface Shield module. It is a
manual validation guide, not final balance approval.

## A. XML / Def Load

- Start the game with no XML ConfigErrors.
- Confirm `CT_Shuttle_SurfaceShield_Mk1` appears in the shuttle module list.
- Confirm the module can install only into legal shield slots on weapon
  segments.
- Confirm the existing vanilla interceptor shield module remains available.

## B. Runtime Init

- Install `CT_Shuttle_SurfaceShield_Mk1`.
- Confirm the generic shield radius runtime bucket exists.
- Confirm the surface shield runtime bucket exists.
- Confirm initial HP is `maxHitPoints * initialHitPointsPercent`: `600 * 0.5`
  equals 300 HP.
- Save and reload; confirm current HP is preserved.
- Remove and reinstall the module; confirm the new module instance does not
  incorrectly reuse the old module instance HP.

## C. UI

- Open the V2 Defense page.
- Confirm the main shield display shows the SurfaceShield backend.
- Confirm current HP, max HP, and percentage are correct.
- Confirm these status states can display when forced by conditions:
  `Full`, `Recharging`, `Broken`, `NoEnergy`, `Offline`, `Disabled`, and
  `Missing`.
- Confirm the radius slider still sends `SetShuttleShieldRadiusCommand`.
- Install vanilla shield and Surface Shield together; confirm the primary
  display is SurfaceShield and the two live HP pools are not merged.

## D. Damage Absorption

- With Surface Shield HP above 50, use `[DEV] Test surface shield damage 50`.
  Expected: fully absorbed, HP decreases, no hull damage is applied by this
  service-only test.
- With Surface Shield HP below 50, use the same DevMode test.
  Expected: partial absorption, remaining damage is reported, and the shield
  enters broken state.
- Disable the module.
  Expected: no absorption.
- Turn the internal bus offline.
  Expected: no absorption.
- Test during `brokenUntilTick`.
  Expected: no absorption.
- Remove or invalidate the runtime state.
  Expected: no absorption and no error spam.
- Test a zero multiplier configuration.
  Expected: fully absorbed with no HP loss.

## E. Real Damage Path

- Use a real attack or DevMode real-damage test to go through
  `Building_ModularShuttle.PreApplyDamage`.
- With enough shield HP, confirm full absorption prevents hull HP loss.
- With insufficient shield HP, confirm hull receives only the remaining damage.
- Confirm that if `base.PreApplyDamage` already absorbed the hit, Surface Shield
  does not spend HP again.

## F. Recharge

- After a hit, confirm no recharge happens during `rechargeDelayAfterHitTicks`.
- After breaking, confirm no recharge happens during `brokenDowntimeTicks`.
- With insufficient stored shuttle energy, confirm no HP recovery and UI shows
  `NoEnergy`.
- Use `[DEV] Fill shuttle batteries`; confirm HP recovers by interval.
- Turn the internal bus offline; confirm UI shows `Offline`, not `NoEnergy`.

## G. Visual

- Confirm full absorption triggers a visual pulse notification.
- Confirm partial absorption triggers a visual pulse notification.
- Confirm a break event produces the larger break pulse.
- Temporarily remove the visual comp if needed; confirm gameplay absorption
  still works.
- Leave shader bundle/material paths empty; confirm no red errors and no
  gameplay effect.
- When a future AssetBundle exists, test ripple rendering separately.

## H. Regression

- Confirm the vanilla interceptor shield keeps its old behavior.
- Confirm shuttles without Surface Shield are unaffected.
- Save and reload without errors.
- Launch and arrive with a Surface Shield installed; confirm runtime HP is
  preserved and transient visual pulses are cleared.
