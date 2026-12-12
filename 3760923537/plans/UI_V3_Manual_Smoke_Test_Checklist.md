# UI V3 Manual Smoke Test Checklist

Scope: V3-only smoke gate for fallback retirement. Do not test V2 fallback as a
supported product path. Do not mark any item Pass until it has been verified in
RimWorld.

Status key: `[x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked`

## 0. V3 entry / open-close

- Normal shuttle control entry opens V3. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Reopen/refocus behavior does not open V2. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Close and reopen V3. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Confirm no red errors in RimWorld log. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Confirm GUI color/font/anchor state is restored after opening/closing dialogs. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 1. Page navigation

- Main page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Cargo page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Crew page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Defense page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Medical page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- PrisonCell page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Processing page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- ExternalModules page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Settings page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Switch pages repeatedly without state corruption. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 2. Global actions / quick actions

- V3 Load Cargo opens from the control UI. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- V3 Queued Load opens from the control UI. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- V3 launch flow starts from the control UI. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Building quick load opens the V3 load cargo modal. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Building quick launch uses the V3 launch flow. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Building quick passenger unload uses the V3 unload flow. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 3. Main

- Select segment/module. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Install/replace/remove flow opens if safe for the test save. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Enable/disable module action works if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- No layout overlap or red errors. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 4. Cargo

- Cargo list, bay cards, category summary, and message panel draw. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Scroll works with many cargo stacks. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Load cargo modal opens and can execute a safe load/cancel path. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Queued load modal opens and can cancel/clear safely. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Direct stack unload works if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Quantity unload dialog opens and applies/cancels correctly. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Cargo bay config dialog opens and persists a safe setting change. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Cargo bay contents dialog opens and scrolls correctly. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 5. Crew

- Select loaded crew card. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Unload selected crew through V3 path. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Habitat eject all occupants if habitat exists. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Habitat joy config opens/saves through V3/Common path if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Mech charger eject works if occupant exists. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 6. Defense

- Select weapon. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Toggle hold fire/open fire. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Reload/cancel reload if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Ammo menu opens if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Forced target flow starts and applies/clears correctly. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Shield range/recharge settings work if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 7. Medical

- Select patient. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Admission dialog/path opens through V3/Common path. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Eject selected patient. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Treat/tend/surgery representative action works if safe. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Active procedure blocking behavior still works. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 8. PrisonCell

- Select candidate prisoner. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Select held prisoner. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Carry prisoner to cell if safe. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Eject held prisoner if safe. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Feed/tend prisoner actions show correct enabled/disabled state. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 9. Processing

- Select worktable. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Select/clear recipe. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Pause/resume processing. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Production policy dialog opens through V3/Common path if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 10. ExternalModules

- ExternalModules page opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Existing provider panel draws. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Details dialog opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Safe provider command executes if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 11. Settings

- Open Settings page. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Change a normal setting. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Change combat tuning setting if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Confirm there is no V2/V3 runtime toggle exposed after PR-FB-01. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 12. V2 absence gate

- No normal UI entry opens `Dialog_ShuttleControlV2`. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- No dev/debug gizmo opens V2. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- V3 open failure, if forced, logs/rejects and does not open V2. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## Result Summary

- Overall status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes: PR-FB-09 static closeout only; RimWorld manual smoke was not run in this session.
- RimWorld version / mod list:
- Save file / test colony:
- Tester: Not run
- Date: 2026-06-02
- Red errors observed:
- Follow-up PR required:
