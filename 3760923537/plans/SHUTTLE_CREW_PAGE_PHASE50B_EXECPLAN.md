# Phase 50B ShuttleControlCrewPage Data Builder Split ExecPlan

## Goal

Split Crew page data assembly and card model construction into a focused read-only builder while preserving gameplay behavior, runtime state, UI drawing behavior, controller/action router APIs, XML, Defs, and save keys.

## Scope

- Extract `ShuttleControlCrewPage` crew page data assembly into `ShuttleCrewPageDataBuilder`.
- Keep source ordering and pawn thingID deduplication unchanged.
- Keep crew card model values, labels, colors, notes, fallback icons, appearance tooltips, and need percentages unchanged.
- Keep remove/eject action routing and page drawing orchestration in `ShuttleControlCrewPage`.

## Progress

- [x] Scanned Crew page, CrewPage drawers, cargo snapshot inputs, and read-model inputs.
- [x] Added `ShuttleCrewPageDataBuilder`.
- [x] Wired `ShuttleControlCrewPage.Draw` to the data builder.
- [x] Added project include.
- [x] Ran `git diff --check`.
- [x] Ran Release build.

## Verification

- [x] `git diff --check`
- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- `CrewPageData`, `CrewCardModel`, `CrewGroupKind`, and `CrewCardSourceKind` remain nested on `ShuttleControlCrewPage` with internal access for existing drawers/action glue; no gameplay or durable state moved.
- Action routing stays in `ShuttleControlCrewPage`; the new builder only reads existing read models and snapshots.
- UI drawing helpers from Phase 50 are unchanged except for consuming the same carrier models built by the new data builder.

## Outcome

- Crew page data assembly now lives in `ShuttleCrewPageDataBuilder`.
- `ShuttleControlCrewPage` retains Draw/DrawBody orchestration, message drawing, remove/eject routing, and carrier type ownership.
- Runtime/controller/action router behavior, XML/Def/save keys, and UI drawing behavior were left unchanged.
