# Shuttle Segment/Module Localization ExecPlan

## Goal

Make shuttle segment and module names/descriptions localization-ready and
surface module function descriptions in Shuttle Control V2 without changing
runtime, command, or gameplay behavior.

## Constraints

- Defs provide static fallback labels/descriptions only.
- UI must not hardcode segment/module display names.
- UI reads labels/descriptions through read models/snapshots.
- No runtime, command, save, or gameplay changes.
- Build after changes.

## Progress

- 2026-05-06: Started segment/module localization polish. Identified that
  Shuttle Control MainPage already receives Def labels, but descriptions were
  not projected and empty slot labels fell back to cleaned raw type IDs.
- 2026-05-06: Added segment/module descriptions to detached assembly snapshots
  and Shuttle Control read models.
- 2026-05-06: Updated MainPage segment/module tooltips to read localized
  labels/descriptions from the read model, with type-catalog translation only
  as a fallback for empty slots.
- 2026-05-06: Added static fallback `<description>` text to module/segment Defs
  that were missing it.
- 2026-05-06: Added English and Simplified Chinese DefInjected label/description
  files for base shuttle module/segment defs and the concrete module/segment
  Def classes used by the current shuttle modules.

## Verification

- XML parse check passed for English/Simplified Chinese DefInjected files.
- 2026-05-06: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.

## Decision Log

- Def `label`/`description` are the correct source for module and segment
  display text. DefInjected files provide language-specific text.
- Descriptions should flow through snapshots/read models so UI stays detached
  from live assembly state and Def lookup.
- Because RimWorld DefInjected lookup is sensitive to Def class names, labels
  and descriptions are provided both for the base shuttle Def folders and for
  the concrete module/segment Def folders.

## Outcome

- Segment/module labels and descriptions now have Def/DefInjected sources and
  are projected through snapshots/read models into Shuttle Control V2 tooltips.
  Empty slot type names use localized type catalog labels instead of cleaned raw
  IDs.
