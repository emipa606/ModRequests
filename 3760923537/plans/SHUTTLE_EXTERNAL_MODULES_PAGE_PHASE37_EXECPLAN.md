# Phase 37 External Modules Page Cache Builder ExecPlan

## Goal

Extract `ShuttleControlExternalModulesPage` cache/declaration view assembly and binding diagnostics into a focused cache builder without changing drawing, provider panel hosting, command execution, controller APIs, read-model APIs, gameplay, XML, Defs, or save keys.

## Scope

- Move external runtime page cache construction.
- Move page cache key and control fingerprint calculation.
- Move runtime summary construction.
- Move segment label lookup construction.
- Move declaration view assembly and binding diagnostics.
- Keep UI drawing/layout, provider panel host, selection, click handling, and command execution in the page.

## Progress

- [x] Scanned page cache/declaration logic and external runtime registry dependencies.
- [x] Added `ShuttleExternalModulesPageCacheBuilder`.
- [x] Wire page cache orchestration to builder.
- [x] Move transient cache/declaration carriers to shared UI namespace.
- [x] Verify project include.
- [x] Run Release build.

## Verification

- [x] `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`

## Decision Log

- Provider panel host and command execution stay in `ShuttleControlExternalModulesPage` to preserve callback and action routing behavior.
- Cache/declaration carrier types are transient UI models; sharing them at internal namespace scope is acceptable because no gameplay or durable state is moved.

## Outcome

- Extracted page cache refresh/key/fingerprint construction into `ShuttleExternalModulesPageCacheBuilder`.
- Extracted runtime summary, segment labels, declaration view assembly, and binding diagnostics into the cache builder.
- Kept drawing/layout, provider panel host, selection, and command execution in `ShuttleControlExternalModulesPage`.
- Moved transient cache/declaration carriers to internal UI namespace scope so the page and builder can share them; no gameplay or durable state moved.
- Release build passed with 0 warnings and 0 errors.
