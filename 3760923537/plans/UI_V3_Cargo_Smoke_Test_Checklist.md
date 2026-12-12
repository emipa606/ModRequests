# UI V3 Cargo Smoke Test Checklist

Scope: Cargo-focused V3-only smoke gate. Do not test V2 fallback as a supported
path. Do not mark any item Pass until it has been executed in RimWorld.

Status key: `[x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked`

## 0. Cargo page open / regression

- Open shuttle control UI through the normal V3 entry. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Open Cargo page. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Switch away and back to Cargo page. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Confirm no red errors in RimWorld log. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Confirm cargo list, bay cards, category summary, and message panel draw. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Confirm scroll works with many cargo stacks. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 1. Load cargo modal

- Open V3 Load Cargo modal from Cargo/global command bar. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Candidate list builds. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Search/filter/category controls work if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Select cargo/passengers and adjust amount/count if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- BeginLoadCargo works or rejects safely. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Failure keeps dialog open where expected. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Clear queued load works. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 2. Queued load modal

- Open V3 Queued Load modal. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Queued entries display. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Cancel a single queued entry. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Clear entire queued load. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Loaded pawns remain loaded when clearing pending queue. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Scroll and row labels remain stable. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 3. Inline cargo actions

- Direct stack unload works when available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Disabled direct unload state and tooltip are correct. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Quantity unload dialog opens. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Quantity input, All, Cancel, and Confirm controls do not overlap. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Selected quantity unload works or rejects safely. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Transfer to normal loaded cargo works if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 4. Refrigerated transfer

- Main inline refrigerated transfer button opens FloatMenu. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Option labels/order match expected behavior. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Disabled refrigerated bay options appear correctly. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Valid refrigerated bay transfer executes. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- No row layout or selection corruption. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 5. Cargo bay config

- Open normal cargo bay config. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Apply normal cargo region settings. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Reopen and confirm persisted state. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Open refrigerated cargo bay config. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Apply refrigerated label / auto-transfer / filter settings if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Unsaved-change close path behaves correctly. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- ThingFilter UI retains state while editing. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 6. Cargo bay contents dialog

- Open cargo bay contents dialog. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Stack list displays. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Direct unload works if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Quantity unload works if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Refrigerated transfer button works from contents dialog if available. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Dialog closes or refreshes through the expected V3 success path. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- No scroll/layout corruption. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 7. Quick action cargo path

- Building quick load opens V3 Load Cargo modal. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Quick load candidate list and selection behave like the Cargo page modal. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Quick load does not construct or open `Dialog_ShuttleControlV2`. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 8. Non-Cargo regression

- Main page opens after Cargo actions. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- ExternalModules page opens after Cargo actions. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Defense page opens after Cargo actions. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Medical page opens after Cargo actions. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- No red errors after leaving Cargo. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## 9. V2 absence gate

- Normal Cargo UI path does not open V2. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Cargo quick action path does not open V2. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- Cargo error/reject path does not fall back to V2. Status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:

## Result Summary

- Overall status: [x] Not run / [ ] Pass / [ ] Fail / [ ] Blocked. Notes:
- RimWorld version / mod list:
- Save file / test colony:
- Tester:
- Date:
- Red errors observed:
- Follow-up PR required:
