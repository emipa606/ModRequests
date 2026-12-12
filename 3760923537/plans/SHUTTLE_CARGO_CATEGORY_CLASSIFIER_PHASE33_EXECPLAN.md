# Phase 33 Cargo Category Classifier Split ExecPlan

## Goal

Move cargo category classification and Dev diagnostics out of ShuttleCargoPageReadModelBuilder while preserving category assignment, diagnostics text, and cargo read-model field semantics.

## Scope

- Extract cargo category classification rules.
- Extract cargo category matching reasons used by diagnostics.
- Extract DevMode cargo category diagnostics logging.
- Keep cargo bay construction, refrigerated bay construction, stack stats, status formatting, and logistics builder unchanged.

## Out Of Scope

- Cargo snapshot/cache/controller logic.
- Cargo read-model field semantics.
- Cargo bay construction or refrigerated cargo bay construction.
- Stack stats helper, status formatter, or logistics builder changes.
- Holder occupancy, launch transfer, weapon, shield, medical runtime, XML, Def, or save key changes.

## Progress

- Added ShuttleCargoCategoryClassifier for cargo category resolution and matching helpers.
- Added ShuttleCargoCategoryDiagnostics for fixed and snapshot Dev diagnostics logging.
- Updated ShuttleCargoPageReadModelBuilder to delegate category assignment and diagnostics logging.
- Added the new helper files to explicit project compile includes.

## Smoke Checklist

- Category assignment order unchanged.
- Override array values unchanged.
- Raw resource matching unchanged.
- Manufactured matching unchanged.
- Weapon matching priority unchanged.
- Corpse and pawn handling unchanged.
- Food/apparel/building/chunk/plant handling unchanged.
- Fallback category unchanged.
- Dev diagnostics gate unchanged: Prefs.DevMode and ShuttleDiagnosticGate.ShouldLogBasicDiagnostics.
- Fixed sample diagnostics list unchanged.
- Snapshot diagnostics max count unchanged.
- Diagnostics message text/format unchanged.
- Thing category parent depth guard unchanged.
- Cargo stack card fields unchanged.
- ItemStats/category summary behavior unchanged.
- Cargo snapshot/cache/controller logic untouched.
- Holder occupancy/launch transfer/weapon/shield/medical runtime untouched.

## Verification

- Passed: dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU.

## Decision Log

- Kept classifier and diagnostics as separate internal helpers so diagnostics logging does not enlarge the classifier class.
- Exposed only the classifier methods diagnostics needs for resolved ThingDef and reason/detail reporting.

## Outcome

- Phase 33 Cargo category classifier and diagnostics split is complete. Release build passes with 0 warnings and 0 errors.
