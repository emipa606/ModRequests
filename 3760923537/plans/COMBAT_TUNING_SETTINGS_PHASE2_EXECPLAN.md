# Combat Tuning Settings Phase 2 ExecPlan

## Goal

Add a global combat tuning settings layer for CeleTech Shuttle systems without changing Defs, DefDatabase entries, shuttle topology, module slot counts, or default release balance.

## Scope

- Add ModSettings-backed combat tuning data with neutral defaults.
- Add sanitizer and effective resolver helpers.
- Add a dedicated combat tuning dialog opened from the existing shuttle settings page.
- Apply tuning only at clear profile/runtime read points.
- Keep projectile damage and armor penetration tuning out of scope for this pass.

## Progress

- [x] Reviewed architecture guardrails and current Phase 1 settings infrastructure.
- [x] Mapped shield, hull, fire control, and weapon runtime/profile code paths.
- [x] Add combat tuning settings, sanitizer, and effective resolver.
- [x] Add combat tuning dialog and settings page entry.
- [x] Wire safe profile/runtime tuning points.
- [x] Add English and Simplified Chinese localization keys.
- [x] Add new files to the old csproj.
- [x] Build and summarize verification.
- [x] Split visual/performance and combat tuning setting-change callbacks.
- [x] Reuse current-controller profile dirtying for combat tuning changes.
- [x] Clarify shield backend coverage in combat tuning help text.
- [x] Add per-row tooltip coverage notes for Surface Shield-only damage intake multipliers.
- [x] Lower Surface Shield runtime tick interval from 60 to 15 so sub-60 recharge intervals can be observed.
- [x] Add explicit Surface Shield versus vanilla interceptor shield scope text for advanced shield tuning.
- [x] Add an automatic-loader top-off count threshold with default 20; keep it active independently of the advanced multiplier toggle.
- [x] Re-audit shield recharge/radius ownership: global multipliers remain in combat tuning while per-shuttle selected radius/recharge speed remain runtime settings.

## Verification

- Passed: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Confirmed: new combat tuning settings and dialog files are included in `Source/CMC_Shuttle_Extension.csproj`.
- Confirmed: English and Simplified Chinese keyed XML load successfully via `XmlDocument.Load`.
- Re-passed after callback/profile dirty fix: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Re-passed after shield tooltip clarification: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Confirmed: combat tuning csproj entries remain present.
- Confirmed: projectile damage/AP tuning was not added; only existing DefDatabase read lookups remain in unrelated profile/reload code paths.
- Re-passed after Surface Shield tick interval and scope text changes: `dotnet build Source/CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
- Confirmed: English and Simplified Chinese keyed XML load successfully after adding `CT_Shuttle_CombatTuning_Help_ShieldSurfaceScope`.
- Re-passed after adding the automatic-loader top-off threshold: Release build completed with 0 warnings/0 errors; content validation passed 168 XML files, 19 required assets, and 3399 English/Chinese keys with 0 failures.
- Confirmed by source audit: shield recharge rate/interval/energy and radius multipliers remain consumed by Surface Shield runtime/service and projectile-interceptor read/config paths; per-shuttle runtime setpoints retain their existing Scribe ownership.

## Decision Log

- Combat tuning is global ModSettings for this phase, not per-shuttle save data.
- Advanced combat tuning defaults off, so effective combat values resolve to neutral balance until explicitly enabled.
- Projectile damage and armor penetration are not exposed because a safe, direct runtime application point is outside this phase.
- Vanilla interceptor shield damage-taken and EMP-damage multipliers are not force-wired because the vanilla `CompProjectileInterceptor` damage path does not expose a narrow multiplier hook.
- Combat tuning changes mark the current shuttle controller profile dirty with `ProfileDirtyReason.CombatTuningChanged`; visual/performance settings still only dirty UI caches.
- Surface Shield damage-taken sliders remain visible because they are connected there; UI help/tooltip now documents that vanilla interceptor damage intake is not connected in this phase.
- Surface Shield runtime system now ticks every 15 ticks while retaining its own recharge interval gate, improving responsiveness for low recharge interval multipliers without changing coordinator behavior.
- Automatic-loader top-off is a global gameplay threshold rather than a balance multiplier, so its configured value remains effective while advanced combat multipliers are disabled.
- Global shield recharge/radius multipliers and per-shuttle shield setpoints are not duplicates: the former tune authored balance globally; the latter preserve each installed shield's operator selection and save semantics.

## Outcome

Implemented the Phase 2 combat tuning layer with neutral defaults, finite clamping, a dedicated combat tuning window, settings-page entry, profile/runtime tuning hooks, current-controller profile invalidation for combat changes, localization, and Release build verification.
