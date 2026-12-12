# Phase 56: ShuttleMedicalPageReadModelBuilder Split

## Scope

Split Medical page read-model assembly helpers while preserving gameplay,
controller/action-router APIs, XML, Defs, save keys, language XML credits, UI
drawing behavior, and read-model field semantics.

## Progress

- Kept `ShuttleMedicalPageReadModelBuilder` as the high-level `Build(...)`
  orchestration entry point.
- Extracted patient card, vitals, detail, surgery option, admission candidate,
  and active-procedure patient decoration logic to
  `ShuttleMedicalPatientCardReadModelBuilder`.
- Extracted medical bay install/power/status, active procedure state, derived
  bay state, and admission gating logic to
  `ShuttleMedicalStatusReadModelBuilder`.
- Extracted summary metric construction to
  `ShuttleMedicalSummaryMetricBuilder`.
- Extracted shared read-only labels, status keys, severity keys, fallback text,
  localization fallback, triage, and vital severity helpers to
  `ShuttleMedicalReadModelFormatter`.

## Verification

- Release build passed after the split:
  `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Final validation for this phase should also run:
  `git diff --check`

## Decision Log

- Medical runtime, treatment service, holder state, action routers, controller
  APIs, and UI drawers were not changed.
- Helper classes are internal and receive only read-model/page-model inputs.
- Existing `ShuttleMedicalPageReadModel` carrier types remain in place and were
  not made public.

## Outcome

- Patient ordering, detail/vitals ordering, metric ordering, status/severity
  keys, translated labels/tooltips, null fallbacks, active procedure display,
  medicine count/need semantics, and no-runtime-mutation behavior are intended
  to remain unchanged.
- Language XML credit files remain untouched by this phase.
