# External Modules Page Product UI Pass

## Progress
- Completed: aligned External Modules page with the Shuttle Control/processing-page visual language.
- Completed: moved detailed external runtime read-model construction behind page-open caching.
- Completed: localized External Modules player-facing labels and named the active layout constants.

## Verification
- Passed: `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Passed: post-localization cleanup build with 0 warnings and 0 errors.

## Decision Log
- External Modules remains an inspection/control surface only. Install, replace, and remove actions stay on the Shuttle main page.
- The page cache is owned by `ShuttleControlExternalModulesPage` and is released when the dialog leaves the page.
- The main page external badge now uses a lighter badge read model that skips external panel enumeration.
- The hardcode cleanup does not change runtime, command, read-model, or cache semantics.

## Outcome
- External Modules now draws a top visual header, horizontal summary strip, left selected-runtime detail/panel host, middle declared-runtime list, right full-height installed-host list, and bottom message panel.
