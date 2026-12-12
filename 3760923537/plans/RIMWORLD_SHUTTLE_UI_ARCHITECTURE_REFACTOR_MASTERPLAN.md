# RimWorld Shuttle UI Architecture Refactor Masterplan

> Active masterplan reset: 2026-06-02.
> The previous masterplan accumulated historical PR handoffs for a conservative
> `V3 + V2 fallback` migration. That route is no longer active. This file now
> points Codex and reviewers to the V3-only fallback-retirement plan.

## Current decision

```text
V3 is the only target shuttle control UI.
V2 fallback is scheduled for deletion.
LegacyBridge is scheduled for deletion.
No new fallback/compatibility/adapter layers are allowed.
Source/UI/V3 and V3* names remain temporary until V2 fallback and LegacyBridge
are deleted.
```

The active plan is:

```text
plans/UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md
```

When this masterplan conflicts with any old handoff, progress note, smoke note,
or historical V2 plan, follow `UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md`.

## Active PR order

```text
PR-FB-00  Plan reset and guardrails
PR-FB-01  Make V3 the only control UI entry
PR-FB-02  Convert quick actions to V3-only
PR-FB-03  Retire V2 page identity and V2 view-state sync
PR-FB-04  Neutralize V2-era shared services
PR-FB-05  Replace remaining V2 dialogs with V3/Common dialogs
PR-FB-06  Retire tutorial target/overlay LegacyBridge debt
PR-FB-07  V3-only static closeout and V2 deletion readiness audit
PR-FB-08  Delete Source/UI/V2
PR-FB-09  V3-only smoke and closeout
PR-FB-10  Post-retirement neutral rename to Source/UI/ShuttleControl
```

Current implementation status:

```text
PR-FB-01  Complete
PR-FB-02  Complete: quick load, quick launch, and quick passenger unload route through V3 paths
PR-FB-03  Complete: V3 page identity, page menu, and shell state are V3-native
PR-FB-04  Complete: V3 normal-path shared services moved to V3 shell ownership
PR-FB-05  Complete: remaining V2-backed dialog launchers replaced with V3-owned dialogs
PR-FB-06  Complete: tutorial target service moved to V3 shell ownership; target registration deferred
PR-FB-07  Complete: V2 deletion readiness audit passed; trivial stale V2 localization/def-name residue cleaned
PR-FB-08  Complete: Source/UI/V2 deleted and all 254 UI\V2 csproj compile includes removed
PR-FB-09  Static complete: V3-only static closeout passed; RimWorld manual smoke NOT RUN
PR-FB-09-FIX-A  Static/build complete: V3 Main visual polish repaired from latest backup reference, followed up against 3ab8862 after_bug_fixed, and then adjusted with the external Backup/UI V2 visual reference; RimWorld visual validation NOT RUN
PR-FB-10  Future naming cleanup only; not current scope
```

Remaining debt after PR-FB-09 static closeout:

```text
Tutorial target registration is intentionally disabled/deferred until a V3 tutorial renderer owns target consumption.
Manual V3-only RimWorld smoke remains required; no smoke pass is claimed.
V3 Main visual validation and screenshot capture remain required after PR-FB-09-FIX-A, including the 3ab8862 icon/layout follow-up and the external Backup/UI style parity pass; no in-game visual pass is claimed.
UseV3ControlUI remains only as an inert deprecated Scribe read in settings compatibility and must not affect routing.
PR-FB-10: post-retirement neutral naming cleanup.
```

PR-FB-07 inventory:

```text
Source/UI/V2 file count: 254
Source/CMC_Shuttle_Extension.csproj UI\V2 compile include count: 254
V2 files missing compile includes: 0
V2 compile includes missing files: 0
Outside Source/UI/V2 C# references to UI.V2/ShuttleControlV2/Dialog_*V2/V2 page-state/modal/open paths: 0
Outside Source/UI/V2 C# hits for UseV3ControlUI: 2, both the deprecated load-only Scribe compatibility read in Source/Settings/CeleTechShuttleModSettings.cs
Non-code stale V2 UI localization for boot/update, V2 dev open, and V2/V3 control UI selection was removed in PR-FB-07.
Source/Defs/ShuttleControlV2UIDefs.cs was renamed to Source/Defs/ShuttleControlUIDefs.cs; contained types were already neutral.
```

PR-FB-08 deletion result:

```text
Deleted Source/UI/V2 file count: 254
Removed Source/CMC_Shuttle_Extension.csproj UI\V2 compile include count: 254
Source/UI/V2 directory exists: no
UI\V2 compile includes remain: no
C# V2 UI references remain: no
```

## Non-negotiable acceptance direction

Every implementation PR must reduce at least one of these metrics and must not
increase any of them:

```text
Source/UI/V2 C# files
Source/UI/V3/LegacyBridge C# files
UI\\V2 compile includes in Source/CMC_Shuttle_Extension.csproj
UI.V2 references under Source/UI/V3
Dialog_ShuttleControlV2 / ShuttleControlV2Page / ShuttleControlV2ModalLauncher call sites
UseV3ControlUI routing call sites
```

Do not accept PRs that only make compatibility cleaner while leaving V2 fallback
as a supported product path.

## Post-retirement naming

Do not rename V3 during fallback-retirement PRs. After V2 fallback,
`Source/UI/V2`, and `Source/UI/V3/LegacyBridge` are deleted and the V3-only
control UI has passed visual/smoke validation, run a dedicated naming PR:

```text
Source/UI/V3 -> Source/UI/ShuttleControl
V3* class names -> ShuttleControl* class names
```

## Global closeout target

```bash
test ! -d Source/UI/V3/LegacyBridge
test ! -d Source/UI/V2
rg -n "UI\\V2" Source/CMC_Shuttle_Extension.csproj
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|V2.*Adapter|LegacyBridge|ShuttleLegacy|Compatibility|ToLegacyV2Page|UseV3ControlUI" Source -g "*.cs"
```

Expected final result: no active source hits and no V2 UI compile includes.

## Historical note

Old records describing `UseV3ControlUI default false`, `V2 fallback regression`,
`LegacyBridge compatibility composition`, `V2 adapters`, or `OpenControlUIV2`
are historical context only. They are not instructions for future work.
