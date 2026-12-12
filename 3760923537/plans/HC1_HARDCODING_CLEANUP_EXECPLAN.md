# HC1 Hardcoding Cleanup ExecPlan

## Goal

Clean up the low-risk hardcoding findings from HC1 without changing gameplay,
save keys, defNames, runtime behavior, or broad UI structure.

## Constraints

- Keep the patch narrow.
- Do not rename defNames or Scribe keys.
- Do not migrate all V2 `T(...)` calls.
- Do not Def-tune gameplay constants in this batch.
- Run build and content validation after changes.

## Progress

- 2026-05-11: Started HC1.1 low-risk cleanup. Confirmed `About.xml` packageId
  is `LongRange.CeleTech.ShuttleExtension`; the code had a conflicting
  `ShuttleModConstants.PackageId` value.
- 2026-05-11: Unified package-id lookup through
  `ShuttleModConstants.PackageId`.
- 2026-05-11: Added `CT_Shuttle_UI_ActionUnavailableYet` and replaced the
  repeated unavailable-action literal in V2 UI pages.
- 2026-05-11: Filled the most visible ChineseSimplified DefInjected labels and
  descriptions used by module/segment selection surfaces.
- 2026-05-11: Marked the AutoWorkTable vanilla recipe defName allowlists as
  intentional whitelist constants.

## Verification

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1`
  passed with 0 failures.
- Checked that Source/About no longer contain the old packageId conflict and
  that the repeated unavailable-action literal no longer appears in `Source`.
- Parsed `Languages` and `Defs` XML successfully before build validation.

## Decision Log

- `About.xml` packageId is the source of truth for this cleanup batch.
- Package-id consumers should reference `ShuttleModConstants.PackageId`.
- ChineseSimplified DefInjected edits are display-text only; defName and XML
  behavior remain unchanged.
- The butcher and mechanoid disassembly recipe defNames remain hardcoded
  because they are intentional vanilla RecipeDef whitelist entries.

## Outcome

- HC1.1 low-risk cleanup completed. No gameplay behavior, save keys, or defName
  identities were intentionally changed.
