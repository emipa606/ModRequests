# Weapon System Backend Rebuild ExecPlan

Status: In progress; the installed 6mm/40mm CE backend and the non-CE Native production cutover are
accepted. M4-C1 through M4-C6 complete the focused core magazine/reload decomposition, and the user-
run non-CE empty/partial/full cargo plus Pawn conservation matrix passes. Milestone 4 is closed.
Milestone 5 source removal/decomposition is implemented. Its fresh non-CE selection, complete burst,
Pawn reload and split-profiler gates pass; non-CE save/load/automatic top-off and the CE matrix remain.
M6-B HPJ-L01 sustained-laser source is now a standalone shuttle-owned implementation.
Celestial Arsenal is reference material only: the module, runtime assembly, Defs, focused data Comp,
visuals and sound load without `TOT.CeleTech.MKIII` or `TOT_DLL_test`. Its unreachable inherited
heat chain is removed and its fixed enabled demand is 2 kW. Release/content gates pass; live exact-
muzzle/cadence/power/save-load and reduced-Mote visual evidence remains. The hidden gun Def is now
`CT_Shuttle_Weapon_HPJ_L01Emitter`; this avoids RimWorld 1.6's ThingDef-name trailing-digit rejection
without changing the module identity or player-facing HPJ-L01 label.

## Purpose / Big Picture

重做穿梭机武器运行时，使已有 6mm 点防御武器和 40mm CIWS 保持原有内容设计、数值、视觉、声音和弹药定义，但改用职责清晰的新实现；同时为原版 Verb、天工铸造标准武器、天工特殊武器和 Combat Extended 提供可诊断、可替换的内部后端接入层。

本计划解决四类现有问题：

- 手动攻击命令与运行时目标验证使用不同规则，合法目标可能先被接受、随后被静默清除。
- 隐藏 gun 只 tick Verb，没有明确的 Comp 生命周期、宿主、模式和热量契约。
- 弹药、装填请求、自动重试、Pawn Job、货舱消耗和诊断集中在一个大型服务中。
- 现有 CE 路径只反射启动 CE 投射物，不具备 CE Verb、弹匣、射击模式和装填权威的完整兼容性。

完成后的结构是“核心运行系统 + 小能力接口 + 后端注册表”。Backend Registry 是内部实现选择器，不是公开的第三方万能 API。武器与护盾不共享运行时后端；护盾 CE 适配另立 ExecPlan。

## Scope

- 建立内部 `ShuttleWeaponBackendRegistry` 和小型 backend facets。
- 保留 `ShuttleWeaponRuntimeSystem` 作为框架 runtime-system facade。
- 让现有武器转入新 Native backend，保持已有武器设计不变。
- 统一手动目标、当前目标、自动目标和 UI 可用性判断。
- 明确 hidden gun 的 caster、Verb、Comp 生命周期、枪口和保存/恢复规则。
- 明确每把武器只有一个弹匣/射击消耗权威。
- 拆分自动装填、手动装填 Job、货舱供弹和 UI projection 职责。
- 增加 backend compatibility report，拒绝静默回退和半兼容运行。
- 支持通过普通 Native backend 接入天工铸造的标准 Verb 武器。
- 为天工持续激光、特殊射击模式和 CE 建立可选 typed compat assembly 的实施路径。
- 保留 UI read-model / command-only write 边界，并减少常用武器操作层级。
- 在同一个 ExecPlan 内移除临时 `LegacyWeaponBackend` 运行时路径。

## Non-Goals

- 不改变现有 6mm 点防御和 40mm CIWS 的名称、DefName、描述、图标、模型、角色、射程、伤害、投射物、弹药、弹匣容量、装填时间、射击声音或视觉挂点。
- 不把已有 Bug 当作需要保留的设计行为；Bug 修复必须记录实际旧行为和预期设计行为。
- 不把天工 `Building_CMCTurretGun`、Gizmo、Pawn 背包/装备 Job、MapComponent 或 GameComponent 搬入穿梭机核心。
- 不让主 `CeleTech_Shuttle.dll` 硬引用 Combat Extended 或天工铸造程序集。
- 不把武器和护盾塞进同一个 backend/interface。
- 不改写 `AssemblyState` 拓扑，不持久化 `ShuttleProfile`。
- 不让 UI、Verb、backend 或 compat assembly 直接修改 cargo holder/transporter internals。
- 不修改 holder transfer、launch handoff、arrival、rollback 或 recovery 所有权。
- 不在本计划第一阶段发布广泛第三方 SDK；注册表首先只供本 Mod 和同包 compat assembly 使用。
- 不引入通用 tag-driven weapon behavior 或按 DefName 堆叠的核心 `if/else`。
- 不为了减少文件数量建立新的 `WeaponManager`、`CombatManager`、万能 base class 或 service locator。

## Source Of Truth / Context

- `AGENTS.md`
- `PLANS.md`
- `Docs/00_PROJECT_CONTEXT.md`
- `Docs/01_ARCHITECTURE.md`
- `Docs/02_DECISIONS.md`
- `Docs/03_IMPLEMENTATION_PHASES.md`
- `Docs/04_TASK_BOARD.md`
- `Docs/06_ACCEPTANCE_CHECKLIST.md`
- `Docs/07_CODE_REVIEW.md`
- `Docs/DevelopmentBaseline.md`
- `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
- `Docs/TECH_DEBT.md`
- `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
- `plans/P2C_RELOAD_AND_CE_COMPAT_DESIGN.md`（研究输入；本计划覆盖其旧的 CE 范围决定）
- `plans/WEAPON_RUNTIME_SYSTEM_SPLIT_PHASE2_EXECPLAN.md`（已完成的机械拆分类历史记录）
- `plans/WEAPON_CE_COMPAT_EXECPLAN.md`（现有 soft projectile compatibility 历史记录）
- `plans/SHUTTLE_CE_WEAPON_COMPATIBILITY_EXECPLAN.md`（现有 CE XML projectile compatibility 历史记录）
- `plans/INSTALLED_SHUTTLE_CE_WEAPONS_EXECPLAN.md`（已安装 6mm/40mm 的分阶段 CE 弹药与 backend 切换）

Read-only external references:

- RimWorld 1.6 decompiled source under `_ModDevReference/RimWorld Source Code/Assembly.CSharp/Assembly-CSharp`.
- Celestial Arsenal main source under `_ModDevReference/.../[DPC]Celestial_Arsenal/Solution/TOT_DLL_test`.
- Celestial Arsenal CE source under `_ModDevReference/.../[DPC]Celestial_Arsenal/Solution/CeleTechXCE_DLL`.
- Installed Combat Extended source/API matching the active CE version.

`MODULE_READINESS_HARDENING_EXECPLAN.md` is complete, including its manual gate, so weapon work is allowed.

## Architecture Constraints

- `AssemblyState` only owns installed module topology and static per-instance configuration.
- `ShuttleProfile` only exposes rebuildable weapon capability summaries; it never stores loaded ammo, target, heat, cooldown, reload progress or backend instance.
- `RuntimeState` owns fire-control settings, targets, cycle state and non-CE magazine/reload state.
- Hidden gun/CE Comp/native Comp state is backend runtime state nested under the weapon runtime bucket; it is not cargo or topology.
- `ShuttleController` and the module runtime coordinator remain orchestration roots.
- UI reads detached read models/snapshots and writes through commands.
- Cargo item truth remains behind `IShuttleCargoResourceBroker` or a narrower broker-backed supply port.
- Main assembly contains only Verse/RimWorld-aware generic backend contracts and native implementation.
- CE/TOT typed code lives in conditionally loaded assemblies and registers through the internal backend seam.
- No backend may call another backend as a fallback. Registry chooses exactly one supported backend.
- A weapon has exactly one authority for each live value: cycle, loaded ammo, selected ammo, heat and active fire mode.
- Muzzle validation and committed shot launch must use the same `ShuttleWeaponMuzzleResolver` input.

## Touched Files

The installed 6mm/40mm CE cutover now has a dedicated staged plan at
`plans/INSTALLED_SHUTTLE_CE_WEAPONS_EXECPLAN.md`. Its first milestone changes only the CE-active
ammo Def shape and adds authored CE ammo sets; it does not register a production backend or transfer
magazine authority.

Current Milestone 2C-C through 2C-F files:

- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadSession.cs`: persist only
  development reload-probe state and the detached source-grant count.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadSnapshot.cs`: compare CE
  magazine plus staged-grant state across save/load.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadSessionRunner.cs`: create,
  release and boundedly rebind the reload probe; it owns no staging or commit policy.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadStaging.cs`: stage/cancel
  insufficient or exact grants without mutating the CE magazine.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeMagazineCommitter.cs`: validate,
  apply, verify and roll back the one authoritative CE magazine mutation.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadOperation.cs` and
  `CeRuntimeProbeReloadReportWriter.cs`: detached operation evidence and log formatting only.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeReloadDebugActions.cs`: DevMode
  selection and explicit test actions only.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeMuzzleSource.cs` and
  `CeRuntimeProbeMuzzleSourceSelector.cs`: exact transient source value, bounded manual capture and
  source/target preview only.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeMuzzleVerb.cs` and
  `CeRuntimeProbeMuzzleVerbInstaller.cs`: exact-stock transient typed Verb replacement and CE
  ballistic-source injection only.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeMuzzleObservation.cs`,
  `CeRuntimeProbeMuzzleSession.cs`, `CeRuntimeProbeMuzzleSessionRunner.cs` and
  `CeRuntimeProbeMuzzleReportWriter.cs`: isolated observation, lifecycle and evidence formatting.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeMuzzleDebugActions.cs`: DevMode
  host/candidate/source/target selection only.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponMuzzleIntegrationPort.cs`: main-assembly read-only
  enumeration and exact existing-resolver access for an installed weapon; no CE types or mutation.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeResolvedMuzzleAdapter.cs` and
  `CeRuntimeProbeResolvedMuzzleDebugActions.cs`: development-only conversion from the main read
  port to the typed CE probe and targeter/menu orchestration.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponCargoCommitIntegrationPort.cs`: synchronous exact
  cargo withdrawal, callback ordering and commit/rollback orchestration only.
- `ShuttleWeaponCargoCommitResult.cs`, `ShuttleWeaponCargoCommitCallbackInvoker.cs` and
  `ShuttleWeaponCargoWithdrawalRecovery.cs`: detached transaction evidence, callback containment
  and existing recovery-chain application respectively.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeCargoMagazineMutation.cs`:
  validate, snapshot, mutate and restore only the authoritative CE magazine.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeCargoReloadAdapter.cs`: explicit
  development action adapter and cross-authority delta verification; no persistence or tick work.
- `Source/Properties/AssemblyInfo.cs`: friend access for the ignored development probe only.
- `LoadFolders.xml`: audited but unchanged unless the cold assembly-load gate proves a direct
  method-body-only dependency unsafe.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeGameComponent.cs`: host one fire
  or reload test session and delegate actions/lifecycle.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CT_Shuttle_WeaponCE_RuntimeProbe.csproj`:
  explicit compile includes; deployment and reference boundaries remain unchanged.
- `Docs/Weapon/CEWeaponTypedFeasibility.md`: exact CE reload-source findings and manual test order.
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`: current scope, progress, evidence and decisions.
- `Source/Compatibility/CombatExtended/RuntimeProbe/CeRuntimeProbeCandidateResolver.cs`,
  `CeRuntimeProbeReloadDebugActions.cs`, `CeRuntimeProbeReloadReportWriter.cs` and
  `CeRuntimeProbeCargoReloadAdapter.cs`: expose the exact resolved CE ammo authority, ammo set and
  cargo ThingDef required by the pending real-cargo conservation test; no gameplay mutation or
  production registration.

## Anti-Superclass Rules

These are implementation gates, not style suggestions:

- One class may own only one of: backend selection, host lifecycle, firing, target selection, target validation, reload policy, ammo transfer, command routing, read projection, persistence or UI drawing.
- Facades may delegate but must not contain domain rules. `ShuttleWeaponRuntimeSystem`, `ShuttleRuntimeWeaponCommandService` and `ShuttleWeaponBayReadModelBuilder` are allowed only as thin framework/entry facades.
- Registry classes do not tick, fire, reload, translate UI text or mutate runtime state.
- Backend bindings contain facet references and metadata only; they contain no gameplay orchestration.
- State classes expose/load values and basic sanitization only. Retry policy, target policy and reload transitions do not belong in state classes.
- Backend-specific code may depend on shared contracts; shared core code must not branch on CE/TOT concrete types.
- Prefer composition over a backend inheritance tree. No common `WeaponBackendBase` unless implementation proves a small invariant-only base is necessary and the Decision Log is updated first.
- Any new behavior class approaching roughly 300 lines or more than one responsibility requires a split review before additional behavior is added. Passive Scribe DTO boilerplate is reviewed by responsibility rather than raw line count.
- No newly introduced class may combine fire control, reload and UI projection.
- No `switch (backendId)` outside registry/factory composition.

## Dependency Direction

```text
UI pages/actions
    -> detached weapon read model + weapon commands
Commands
    -> weapon command facade
    -> control command service / ammo command service / reload-job service
Runtime system
    -> backend registry -> one backend binding
    -> backend lifecycle facet
    -> reload coordinator -> magazine facet + ammo supply
    -> fire-control controller -> engagement evaluator + target selector
    -> fire facet
Native backend
    -> Verse Verb/ThingComp + shared muzzle resolver
Optional CE/TOT assemblies
    -> internal backend contracts + their typed external APIs
```

Forbidden reverse dependencies:

- UI -> runtime state/backend/hidden gun.
- backend -> UI/read-model builder/controller internals.
- target selector -> reload service/cargo.
- magazine driver -> target selection/fire-control mode.
- compat assembly -> direct `AssemblyState`/`ShuttleRuntimeState` field mutation.
- main assembly -> CE/TOT types.

## Class Responsibility Plan

### A. Framework Facades And Persistent State

| Class | Responsibility | Must not do |
|---|---|---|
| `ShuttleWeaponRuntimeSystem` | Implement runtime-system framework hooks; resolve binding; call lifecycle, reload and fire-control stages in documented order; collect reported power demand. | Scan targets, inspect CE/TOT types, manipulate cargo, build UI text, implement reload rules. |
| `ShuttleWeaponRuntimeState` | Persist one module's common hidden gun reference, fire-control settings, targets and cycle fields; hold runtime-only binding cache. | Select backend, search targets, decide reload retry, translate errors. |
| `ShuttleWeaponAmmoState` | Preserve current Scribe labels and non-CE magazine/reload values; basic range sanitization only. | Query cargo, choose auto/manual policy, start Jobs, call Verb. |
| `ShuttleWeaponStateCompatibilityReader` | Read/sanitize current state versions and perform explicitly versioned one-time mappings if a later backend changes authority. | Tick, dual-write, silently choose a backend. |
| `ShuttleWeaponStatusReader` | Produce a detached backend-neutral status snapshot from common state and selected facets. | Mutate state or build localized UI layout. |

Decision: the existing Scribe roots are not split merely to make files smaller. Behavior is extracted from them; save structure changes only when a real new durable value requires it.

### B. Backend Selection And Small Facets

| Class/interface | Responsibility | Must not do |
|---|---|---|
| `ShuttleWeaponBackendRegistry` | Register factories, evaluate probes, apply deterministic priority and return one binding or one explicit unsupported report. | Instantiate hidden guns itself, tick, fire, reload, cache localized text. |
| `IShuttleWeaponBackendFactory` | Probe one backend family and create its binding when supported. | Modify module/runtime state during `Probe`. |
| `ShuttleWeaponBackendProbeContext` | Immutable input: module Def, gun Def, active environment and available saved gun. | Resolve policy or mutate anything. |
| `ShuttleWeaponCompatibilityReport` | Structured status: supported/adapted/unsupported, backend ID and reason codes. | Contain translated UI strings or side effects. |
| `ShuttleWeaponBackendBinding` | Immutable aggregate of backend ID and supported facet references. | Become a service locator for unrelated shuttle systems or contain tick logic. |
| `IShuttleWeaponLifecycleDriver` | Ensure/rebind backend host; tick only the lifecycle explicitly owned by that backend; release transient bindings. | Target selection, cargo/reload policy, UI. |
| `IShuttleWeaponFireDriver` | Expose fire availability/busy state and start one fire cycle through the backend's native execution path. | Select automatic targets or consume cargo reserves. |
| `IShuttleWeaponChannelDriver` | Enumerate stable logical channel IDs, read/select the active channel and expose its attack parameters. | Store channel choice in Profile or assume Verb array indices are stable IDs. |
| `IShuttleWeaponMagazineDriver` | Be the sole loaded/selected-ammo authority for this binding; quote and commit magazine changes; expose a snapshot. | Decide when auto reload happens or reach into cargo. |
| `IShuttleWeaponHeatReader` | Optional heat/capacity snapshot for heat-bearing weapons. | Own generic firing or UI drawing. |
| `ShuttleWeaponActionResult` | Structured success/failure code and diagnostic arguments shared by command/runtime/read paths. | Translate itself or log repeatedly. |

Facet interfaces remain internal. Optional same-package assemblies receive access through a narrowly scoped friend-assembly mechanism; this plan does not declare them stable public SDK.

### C. Native Verb Backend

| Class | Responsibility | Must not do |
|---|---|---|
| `NativeVerbWeaponBackendFactory` | Accept standard Verse Verb guns and the existing shuttle muzzle Verb when their required Comp set is supported; compose native facets. | Accept unknown Comp lifecycle silently. |
| `NativeVerbWeaponLifecycleDriver` | Create/reuse hidden gun, bind caster/callback, tick VerbTracker and only explicitly supported native lifecycle. | Blindly call every `ThingComp.CompTick()`. |
| `NativeVerbWeaponFireDriver` | Inject resolved muzzle when supported and delegate actual cast start to the selected native Verb. | Reimplement CE projectile launch or automatic target selection. |
| `NativeVerbWeaponChannelDriver` | Map supported native Verbs/modes to stable channel IDs; existing single-Verb weapons expose `primary`. | Persist raw Verb indices. |
| `CoreMagazineDriver` | Use `ShuttleWeaponAmmoState` as the only magazine authority for non-CE weapons and perform deterministic quote/commit operations. | Query/consume cargo or schedule reload. |
| `ShuttleWeaponCyclePolicy` | Preserve the explicitly characterized host-level warmup/cooldown/power semantics for existing weapons. | Start Verb, scan targets or own saved state. |
| `ShuttleWeaponMuzzleResolver` | Retain shared visible-muzzle source calculation for validation and committed shots. | Choose targets or mutate visuals. |

The standard backend rejects a gun that contains an unknown stateful Comp requiring tick/holder semantics. Such a gun reports `SupportedWithAdapterRequired`; it is not allowed to “mostly work”.

### D. Fire Control And Targeting

| Class/interface | Responsibility | Must not do |
|---|---|---|
| `ShuttleWeaponFireControlController` | Advance current/forced/automatic target state and request a fire cycle from `IShuttleWeaponFireDriver`. | Enumerate map targets itself, reload, inspect concrete backend classes. |
| `ShuttleWeaponFireControlPolicy` | Pure mode/radar/hold-fire/automatic-permission rules. | Line-of-sight tracing, scoring, state mutation. |
| `ShuttleWeaponEngagementEvaluator` | Compose fire-control mode, target identity, automatic radius and ballistic checks into one structured result for command/runtime use. | Search the map, clear targets, translate text or start firing. |
| `ShuttleWeaponTargetValidator` | Validate map presence, fog, target life/spawn state, hostility and location-target eligibility. | Resolve muzzle geometry, scan candidates or mutate state. |
| `ShuttleWeaponBallisticTargetValidator` | Validate muzzle-relative max/min range, LOS, roofs and the selected Verb's `CanHitTargetFrom`. | Decide hostility, target priority or fire-control mode. |
| `ShuttleWeaponTargetRangePolicy` | Compute point-defense and no-radar automatic range caps. | Validate target identity/LOS or select candidates. |
| `ShuttleWeaponTargetSelector` | Ask registered target sources for candidates, filter through evaluator and choose by scorer. | Mutate weapon state or call Verb. |
| `IShuttleWeaponTargetSource` | Enumerate one target domain for a supplied map/context. | Score, fire or modify core state. |
| `ShuttleHostileThingTargetSource` | Enumerate hostile pawns and supported hostile attack buildings. | Include incoming projectiles or CE types. |
| `ShuttleVanillaProjectileThreatSource` | Enumerate eligible incoming vanilla projectile threats when point-defense support is enabled. | Reference CE projectile types. |
| `ShuttleWeaponTargetScorer` | Pure candidate scoring and current-target hysteresis. | Map scanning or state mutation. |
| `ShuttleEngagementResult` | Structured allowed/blocked code with range/LOS/hostility details. | Clear targets or translate messages. |

The manual target command must call the same evaluator before state mutation. Runtime may invalidate a formerly valid target only with a stored/readable reason; it may not silently clear it.

### E. Ammo And Reload

| Class/interface | Responsibility | Must not do |
|---|---|---|
| `ShuttleWeaponReloadCoordinator` | Advance one reload request/progress state machine and invoke supply/magazine commit at completion. | Discover map targets, start Pawn Jobs, inspect CE/TOT concrete types. |
| `ShuttleWeaponReloadPolicy` | Pure decisions for required-for-fire, manual, automatic top-off, retry delay and cancellation semantics. | Consume cargo or mutate a magazine directly. |
| `IShuttleWeaponAmmoSupply` | Count/quote/consume a requested `ThingDef` amount through an owning resource boundary. | Know shuttle weapon Defs, magazine capacity or retry policy. |
| `ShuttleCargoAmmoSupply` | Adapt `IShuttleCargoResourceBroker` to the narrow ammo-supply contract. | Access transporter/ThingOwner internals. |
| `ShuttleLogisticsAmmoSupply` | Apply logistics capability eligibility, then delegate to cargo supply. | Duplicate cargo truth or own magazine state. |
| `ShuttleWeaponAmmoSupplyResolver` | Select cargo vs. logistics supply for an explicit reload request. | Consume items or retain state across ticks. |
| `ShuttleWeaponAmmoTransferCommitter` | Validate quoted load amount, consume through the chosen supply and commit exactly that amount to the magazine; report partial/failure explicitly. | Decide retry/auto policy or hide a partial commit. |
| `ShuttleWeaponManualReloadJobService` | Claim, verify, complete and release Pawn reload work for one module. | Implement automatic reload or UI drawing. |

No long-lived dual authority is permitted. Under CE, `CompAmmoUser` owns loaded count and selected ammo; `ShuttleWeaponAmmoState.LoadedAmmoCount` is not updated as a mirror. Core auto-reload preferences may remain common state, but live CE magazine values are always read from the CE facet.

### F. Commands And Read Models

| Class | Responsibility | Must not do |
|---|---|---|
| `ShuttleWeaponCommandHandler` | Map command types to the runtime command facade and convert `ShuttleWeaponActionResult` to command results. | Inspect hidden gun, ammo state or target map rules. |
| `ShuttleRuntimeWeaponCommandService` | Thin weapon-command facade retained for `ShuttleModuleRuntimeCoordinator`; delegate to focused services. | Contain target validation, reload transitions or Job selection. |
| `ShuttleWeaponCommandContextResolver` | Resolve current installed module/runtime context and reject stale module references. | Execute a command. |
| `ShuttleWeaponControlCommandService` | Apply hold-fire, fire-control, target and channel commands after evaluator/backend checks. | Reload or build UI projections. |
| `ShuttleWeaponAmmoCommandService` | Apply ammo selection, reload/cancel and auto-reload settings through magazine/reload facets. | Claim Pawn Jobs or query UI state. |
| `ShuttleWeaponBayReadModelBuilder` | Thin aggregate that combines weapon and shield projections for the existing Defense read port. | Read runtime state/backend internals directly or contain shield/weapon business rules. |
| `ShuttleWeaponControlProjectionBuilder` | Map detached weapon status into weapon control read models and localized labels. | Mutate state or query cargo. |
| `ShuttleWeaponAmmoProjectionBuilder` | Map magazine/reload snapshots and supply counts into ammo read models. | Execute reload or cache cargo truth independently. |
| `ShuttleShieldStatusReadModelBuilder` | Own the shield-only code mechanically extracted from the current mixed builder. | Gain weapon/backend behavior. |

Existing V3 Defense UI classes continue to consume read models and action interfaces. UI simplification reuses those seams; it does not receive backend references.

### G. Diagnostics And Profiling

| Class | Responsibility | Must not do |
|---|---|---|
| `ShuttleWeaponMetricsStore` | Own counters/timing aggregates and reset/snapshot behavior. | Decide gameplay policy or translate UI. |
| `ShuttleWeaponTickProfiler` | Measure named tick sections and record into the store. | Contain fast-path gameplay conditions. |
| `ShuttleWeaponDiagnosticRecorder` | Record structured compatibility, target-clear and reload-failure reasons with throttling. | Change results or retry policy. |

The current 800-line static profiler is split only after metric equivalence is pinned. Profiling must observe behavior, never own the behavior it measures.

### H. Optional Celestial Arsenal And CE Assemblies

| Class | Responsibility | Must not do |
|---|---|---|
| `CelestialWeaponBackendRegistrar` | Register only typed Celestial special backends when TOT is active. | Register standard guns that Native backend already supports. |
| `CelestialSustainLaserBackendFactory` | Probe sustain-laser Verb/Comp requirements and compose laser-specific lifecycle/fire/heat facets. | Copy the whole Celestial turret building. |
| `CelestialSustainLaserLifecycleDriver` | Tick/restore only the proven laser heat/beam lifecycle required by the hidden gun. | Scan targets, draw UI or mutate shuttle core state. |
| `CelestialSpecialChannelDriver` | Adapt proven secondary/switch-fire modes to stable channel IDs. | Mutate PrimaryVerb properties unless the adapter owns and restores all affected caches safely. |
| `CEWeaponBackendRegistrar` | Register CE backend only from the conditionally loaded CE assembly. | Run without CE or patch main assembly types. |
| `CEWeaponBackendFactory` | Probe `Verb_ShootCE`, `CompAmmoUser`, fire modes and holder requirements; create a binding only when the complete path is supported. | Claim support from projectile-class detection alone. |
| `CEWeaponLifecycleDriver` | Bind/reconcile the CE gun host using the feasibility-spike result. | Reimplement CE ballistics. |
| `CEWeaponFireDriver` | Delegate shot execution to CE Verb and preserve shuttle muzzle semantics through the chosen typed adapter. | Manually launch `ProjectileCE` from the main DLL. |
| `CEWeaponMagazineDriver` | Read/write CE magazine and selected ammo as the sole authority and expose safe reload commits. | Mirror live values into core magazine count. |
| `CEWeaponChannelDriver` | Expose CE fire modes/ammo modes as stable shuttle channel IDs. | Store CE private field names in shared core. |
| `CEWeaponCompatibilityProbe` | Fail closed with precise missing-holder/API/version reasons. | Log every tick or silently fall back to Native after CE state exists. |

If the CE feasibility spike cannot establish a safe hidden-gun owner/reload path, the CE milestone stops as `blocked by unsupported host semantics`; it does not ship another reflection-based partial magazine implementation.

## Existing Class Disposition

| Existing class | Disposition |
|---|---|
| `ShuttleWeaponRuntimeSystem` | Keep; rewrite as thin orchestration facade. |
| `ShuttleWeaponRuntimeState` | Keep Scribe root and existing labels; remove behavior not related to persistence/basic sanitization. |
| `ShuttleWeaponAmmoState` | Keep current save type for non-CE core magazine and compatibility; move retry/policy/transfer behavior out. |
| `ShuttleWeaponTickPipeline` | Temporary Legacy-only implementation; delete after Native cutover. No replacement mega pipeline. |
| `ShuttleWeaponVerbBinder` | Delete after lifecycle drivers cover existing weapons. |
| `ShuttleWeaponBurstExecutor` | Delete after fire driver + cycle policy cutover. |
| `ShuttleWeaponReloadService` | Deleted in M4-C6; source gate prevents reintroduction. |
| `IShuttleAmmoSource` | Replace with backend-neutral `IShuttleWeaponAmmoSupply` using `ThingDef` requests. |
| `ShuttleCargoAmmoSource` / `ShuttleLogisticsAmmoSource` | Replace with narrow broker adapters. |
| `ShuttleWeaponTargetValidator` | Replace with structured `ShuttleWeaponEngagementEvaluator`. |
| `ShuttleWeaponTargetingService` | Replace with fire-control controller + target selector. |
| `ShuttleWeaponTargetScorer` | Keep as pure scorer; add hysteresis only if characterization approves. |
| `ShuttleWeaponFireControlPolicy` | Keep/refine as pure mode and capability policy. |
| `ShuttleWeaponMuzzleResolver` | Keep; it remains the single visible-muzzle source. |
| `ShuttleWeaponRuntimeProfiler` | Preserve behavior first, then split into metrics/profiler/diagnostics. |
| `ShuttleRuntimeWeaponCommandService` | Keep only as thin facade; move control/ammo/job behavior out. |
| `ShuttleWeaponBayReadModelBuilder` | Keep only as thin Defense aggregate; split weapon ammo/control and shield projection. |
| `Verb_ShuttleMuzzleShoot` | Keep for existing content during Native cutover; remove embedded soft CE reflection after typed CE path is verified. |
| `Verb_ShuttleRocketShoot` | Keep as a compatibility Verb alias unless a concrete new rocket weapon requires a dedicated adapter. |
| `LegacyWeaponBackend` | Temporary only; removed before this ExecPlan is complete. It is never a content-facing backend or long-term fallback. |

## Existing Weapon Design Freeze

The following existing content is frozen unless the user separately authorizes a design/balance change:

- `CT_Shuttle_Module_6mmPointDefense`
- `CT_Shuttle_Weapon_6mmPointDefenseGun`
- `CT_ShuttleAmmo_6mmAP`
- `CT_ShuttleAmmoSet_PointDefense`
- `CT_Shuttle_Module_40mmCIWS`
- `CT_Shuttle_Weapon_40mmCIWSCannon`
- `CT_ShuttleAmmo_40mmAPHE`
- `CT_ShuttleAmmoSet_40mmCIWS`
- Existing module construction costs/work, idle/firing/reload power, warmup/cooldown authored fields, Verb stats, burst counts, projectile Defs, visual masks/mounts, textures and sounds.

User-authorized exception recorded 2026-08-02: `CT_ShuttleAmmo_6mmAP` Thing/weapon-ammo
mass and market value may change to represent a casing-free electromagnetic projectile. Damage,
penetration, cadence, capacity, recipe yield and all other frozen design fields remain unchanged.

Before cutover, record actual observed cadence from trigger to first shot, burst duration and next-ready time. If current implementation applies both host warmup and Verb warmup, that actual behavior is documented. Changing the intended cadence requires a separate recorded decision rather than being hidden inside the refactor.

## Milestone 0 Source Characterization Baseline

Recorded 2026-08-01 from the active source, RimWorld 1.6 reference source, Celestial source and installed CE 16.7.3.0 assembly. In-game timing confirmation remains required before Milestone 3 cutover.

### Current Existing-Weapon Cycle

- The hidden gun uses `tickerType=Never`; `ShuttleWeaponVerbBinder.TickGunVerbs()` explicitly calls `CompEquippable.verbTracker.VerbsTick()`.
- RimWorld `ThingWithComps.Tick()` calls every `ThingComp.CompTick()`. RimWorld `CompEquippable.CompTick()` itself calls `VerbTracker.VerbsTick()`. Calling both a full gun tick and the current explicit Verb tick would therefore double-tick bursts.
- RimWorld `Verb.TryStartCastOn()` applies `Verb.WarmupTime` only when the caster is a Pawn. The shuttle host is a non-Pawn `ThingWithComps`, so `TryStartCastOn()` immediately calls `WarmupComplete()` and fires the first burst shot.
- Current shuttle warmup is therefore the authored module `warmupTicks` after combat-tuning multiplication, not module warmup plus Verb warmup.
- A successful `TryStartCastOn()` starts the first projectile immediately. Remaining projectiles are driven by `VerbTracker.VerbsTick()` and `ticksBetweenBurstShots`.
- `castCompleteCallback` invokes `ShuttleWeaponBurstExecutor.HandleCastComplete()`, which starts the module-authored cooldown after the final burst shot.
- Authored 6mm baseline: 1 module warmup tick, 12-shot Verb burst, 3 ticks between remaining burst shots, 3 module cooldown ticks, and 12 core-magazine rounds reserved before cast start.
- Authored 40mm baseline: 3 module warmup ticks, 8-shot Verb burst, 7 ticks between remaining burst shots, 12 module cooldown ticks, and 8 core-magazine rounds reserved before cast start.
- The first live 6mm capture disproved the earlier source assumption: `Verb_ShuttleMuzzleShoot`
  inherited `Verb_LaunchProjectile`, whose protected `ShotsPerBurst` returns one. Raw
  `verbProps.burstShotCount` still reported 12, so both existing weapons launched one projectile
  while reserving their full authored burst ammunition. The 2026-08-02 hotfix restores the exact
  `Verb_Shoot` burst-count contract in the custom shuttle Verb.
- Ammo is reserved once per fire cycle before `TryStartCastOn()`. If cast start returns false, the authored `ammoPerShot` amount is refunded. Individual failed later burst shots are not independently refunded by the shuttle runtime.

### Current Target Semantics

- The manual command currently accepts any valid same-map Thing and role-allowed in-bounds cell.
- Runtime validation additionally checks fog, hostility, Pawn dead/downed state, range, minimum range, LOS, thick roof and `Verb.CanHitTargetFrom()`.
- `ShuttleWeaponTargetingService` clears an invalid forced target before falling back to automatic targeting. It does not persist the specific invalidation reason.
- This confirms that command/runtime rule mismatch is a concrete manual-fire defect, not a hypothetical interface requirement.

### Verified Reference Lifecycle/API Facts

- Vanilla `Building_TurretGun` creates a gun Thing, binds all gun Verbs to the building, ticks only `GunCompEq.verbTracker`, and owns turret warmup/cooldown outside the Verb. This matches the viable baseline for simple non-Pawn shuttle guns.
- Celestial `CompLaserHeat.CompTick()` cools only while the gun's primary Verb is not bursting. Verb-only ticking leaves laser heat permanently hot after firing.
- Celestial `CompSecondaryVerb_Rework` does not expose a second Verb. It swaps `PrimaryVerb.verbProps`, persists `CMC_useSecondaryVerb`, and clears private Verb burst caches through reflection.
- Celestial CE `CompSecondaryAmmo` swaps `CompAmmoUser.props`, `CurMagCount`, `SelectedAmmo` and `PrimaryVerb.verbProps`; its reload path calls `CompAmmoUser.TryMakeReloadJob()` and assumes an equipped Pawn path.
- Reflection against installed CE 16.7.3.0 confirms `CompAmmoUser` publicly exposes `CurMagCount`, `CurrentAmmo`, `SelectedAmmo`, `TryPrepareShot()`, `Notify_ShotFired(int)`, `TryMakeReloadJob()`, `TryStartReload()` and `TryUnload(...)`.
- The same installed CE assembly confirms `Verb_ShootCE` exposes `Available()`, `CanHitTargetFrom(...)`, `WarmupComplete()`, `TryCastShot()` and CE-specific burst/fire calculations.
- Installed CE `CompFireModes` exposes `CurrentFireMode`, `CurrentAimMode`, available-mode lists and toggle/reset methods.
- Installed CE area interception registry type is `CombatExtended.Compatibility.BlockerRegistry`; its public registration methods include `RegisterCheckForCollisionBetweenCallback(...)` and `RegisterImpactSomethingCallback(...)`.
- These CE signatures are evidence for the later feasibility spike only. Milestone 1 does not add CE contracts or infer hidden-gun holder behavior from public signatures.

### Milestone 0 Automated Baseline

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU` passed with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passed with 0 failures; 168 XML files and 19 required runtime assets were validated.
- Baseline commit is `c618318 before weapon system`.
- The only pre-implementation working-tree addition is this ExecPlan.

### Milestone 0 Manual Gate

Source-derived expectations are recorded separately from observations so the Native cutover does
not quietly turn an assumption into a compatibility promise:

| Weapon | Acquisition-to-first-shot expectation | Burst expectation | Core magazine reservation | Reload work |
|---|---:|---:|---:|---:|
| 6mm point defense | 1 host warmup tick after the acquisition tick | 12 projectiles; first immediately, last nominally 33 ticks later | 12 once before cast start | 60 ticks |
| 40mm CIWS | 3 host warmup ticks after the acquisition tick | 8 projectiles; first immediately, last nominally 49 ticks later | 8 once before cast start | 150 ticks |

These rows are code-derived and do not complete the manual gate. Record the observed trigger tick,
first projectile tick, final projectile/callback tick, next accepted burst tick and loaded-ammo
delta with all combat multipliers at `1.0`.

For repeatable timing capture, enable Development mode and the existing
`[DEV] Detailed performance breakdown logs` setting, then filter the RimWorld log for
`WeaponBaseline`. The gated recorder emits one `start` and one `complete` line per burst, including
the acquisition delay, first/last observed projectile ticks, burst duration, next-cycle delay,
cooldown and loaded-ammo delta. It allocates no sample while that existing diagnostic setting is
off and does not persist diagnostic state.

- [ ] Vanilla 6mm: manual forced target, automatic target and hold-fire interruption.
- [ ] Vanilla 40mm: manual forced target, automatic target and hold-fire interruption.
- [ ] Both weapons: insufficient ammo, failed cast/refund and partial/manual/automatic reload.
- [ ] Both weapons: save/load during idle, warmup, burst, cooldown, automatic reload and Pawn reload.
- [ ] CE active with the current projectile-only patch: repeat cadence/origin/ammo checks and record
  any difference; do not treat this as typed CE backend validation.

First supplied live observation, 2026-08-01:

| Observed weapon | Acquisition to start | Observed completion spacing | Core ammo delta | Notes |
|---|---:|---:|---:|---|
| 40mm CIWS, `module-10` and `module-11` | 3 ticks | 25 ticks between repeated completion/start cycles | 8 per accepted cycle | Repeated consistently across both modules. Reported cooldown field was 17 ticks. |

The attachment contains no 6mm `WeaponBaseline` line. Its first 40mm completion has a duration of
`-1` because detailed capture began after that cycle had already started; later samples report 25.
The active combat multipliers and CE state were not included, so these values are recorded as a live
observation but do not replace the required all-`1.0` design comparison or close the manual gate.

Second supplied non-CE live observation, 2026-08-04, with all combat multipliers at `1.0`:

| Observed weapon | Acquisition to first shot | Complete burst | Reservation / cooldown | Notes |
|---|---:|---:|---:|---|
| 6mm point defense, `module-16` | 1 tick | 12 projectiles over 33 ticks | 12 / 4 ticks | First cycle exactly matches the source-derived projectile timing and reservation. The next accepted start followed 5 ticks after completion. |
| 40mm CIWS, `module-10` and `module-11` | 3 ticks | 8 projectiles over 49 ticks | 8 / 17 ticks | Both modules independently produced the same complete first-cycle result. |

This capture also records an interrupted 6mm cycle: the module reserved 12 rounds, observed 7
projectiles over 18 ticks, then the Legacy muzzle Verb warned that the target was on a different map
and completed the diagnostic cycle. A later 6mm start and both later 40mm starts have no matching
`complete` records because capture ended. These are useful interruption/start observations, but they
do not count as the requested second complete cycle and do not close the cadence/save gate.

Third supplied non-CE live observation, 2026-08-04, closes the repeated-cadence portion. It records
another complete 6mm cycle at the same 1-tick acquisition, 12 projectiles, 33-tick duration, 12-round
reservation and 4-tick reported cooldown. It also records another complete cycle from each 40mm
module at the same 3-tick acquisition, 8 projectiles, 49-tick duration, 8-round reservation and
17-tick reported cooldown. Combined with the preceding capture, both weapon families now have two
independent complete cycles with exact timing/count/ammo parity. A following 6mm cycle was again
interrupted when its target moved to another map, this time after 9/12 observed projectiles; it is
retained only as interruption evidence and does not invalidate the completed cycle.

The supplied idle save/load observation then closes the idle-rebind portion. Before save and after
load, the Defense read model shows both 40mm magazines unchanged at `272/280`, the 6mm magazine
unchanged at `976/1000`, and all three modules still holding fire. After fire was reopened, both
40mm modules completed an exact 8-projectile/49-tick cycle and the 6mm completed an exact
12-projectile/33-tick cycle. The resulting `264/280`, `264/280` and later `952/1000` counts match two
additional 6mm reservations and one additional reservation per 40mm module with no load-time loss,
duplication or hidden-gun failure. The second post-load 6mm cycle was interrupted after 5/12 observed
projectiles by the separately logged cross-map target transition; the prior post-load complete cycle
already establishes idle rebind and ordinary firing continuity.

The first active-burst save/load attempt records the selected 40mm cycle reserving exactly eight
rounds at start (`264 -> 256`) and the supplied captured states retain `256/280` across load, so no
second reservation occurs merely because the save is loaded. The log contains only one profiled game
tick after `Loading game from file M3_Legacy_Burst`, and the later screenshot shows hold fire. Since
the Legacy pipeline hard-stops before `VerbTracker` while holding fire, no corresponding `complete`
could occur in this capture. Resume/callback ordering therefore remains unverified rather than failed.

The rerun of that exact active-burst save closes the final pre-Native gate. After load, the saved
40mm Verb completes first at tick `31826`, firing the seven remaining projectiles and retaining the
already-reserved `256` rounds. Only afterward, at tick `31847`, does the next accepted cycle reserve
`256 -> 248`; it then completes all eight projectiles over 49 ticks. The 21-tick complete-to-start
spacing, absence of another reservation before saved-burst completion, and absence of hidden-gun/
Verb load errors prove active-cycle rebind, callback restoration and single reservation ownership.

## Migration / Save-Load Risk

Initial registry, target and Native-backend milestones do not rename current Scribe labels or DefNames.

Compatibility policy:

- Continue reading `ShuttleWeaponRuntimeState` version 6 fields and the deep-scribed hidden `gun`/`ammo` records.
- Backend bindings and external compat objects are runtime-only and never deep-scribed.
- Do not persist CE/TOT adapter types in the main runtime root.
- Do not dual-write loaded ammo into core and CE owners.
- If CE first ownership transfer requires a marker, add one explicit versioned field and a one-time migration; record it before implementation.
- Removing `LegacyWeaponBackend` does not remove the old Scribe reader. Old save DTO support and old execution code have separate lifetimes.
- Unsupported/missing backend on load keeps module topology and state, disables firing, and exposes a compatibility reason; it does not delete the module or gun automatically.
- Milestone 4A increments weapon runtime save version 7 -> 8 and adds only nested ammo-state
  labels for request kind, active request kind, executor kind, Pawn Thing ID and Job load ID.
  Existing labels are not renamed. Missing executor data is inferred as automatic only for an
  active reload; missing or stale Pawn identity is released by runtime reconciliation.
- Milestone 4-C1 is a runtime-only responsibility split. It renames no Scribe label, adds no saved
  field or holder, and leaves `ShuttleWeaponAmmoState` as the sole non-CE magazine truth.

Save/load tests are required around target, warmup, cooldown, reload, hidden gun rebind, channel selection and CE magazine authority.

## Expected Touched Files

This is a master plan; each milestone must update this list with exact actual files. Expected areas:

- `Source/Runtime/Modules/Weapon/`: contracts, registry, lifecycle, fire control, ammo/reload, Native backend, state/status and temporary Legacy wrapper.
- `Source/Commands/ShuttleWeaponCommandHandler.cs`: command routing only.
- `Source/Commands/ShuttleWeaponCommands.cs`: channel/structured command additions if required.
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`: retain narrow delegation only.
- `Source/Core/ShuttleWeaponBayReadModelBuilder.cs`: split mixed projection responsibilities.
- `Source/Presentation/ShuttleWeaponBayReadModel.cs`: compatibility/status/channel/heat read fields.
- `Source/Core/ShuttleController.WeaponReloadJobs.cs`: delegate to the focused reload-job service.
- `Source/Weapons/Verb_ShuttleMuzzleShoot.cs`: Native muzzle path cleanup and eventual CE reflection removal.
- `Source/AI/Weapon/`: preserve JobDriver/WorkGiver behavior while changing only the command/service seam.
- `Source/UI/ShuttleControl/Pages/Defense/`: fewer-click presentation after backend/read-model stabilization.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for every added/moved C# file.

Milestone 3-A shadow Native slice actual files:

- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendContracts.cs`: add the exact fire and
  stable-channel facets required by Native without making them mandatory for the still-selected
  Legacy/CE bindings.
- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendRegistry.cs`: register the Native
  candidate factory; its shadow probe is forbidden from returning `Supported` in this slice.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponCompatibilityEvaluator.cs`: inspect
  only immutable module/gun/Verb/Comp definition shape and fail closed for unknown stateful Comps.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponBackendFactory.cs`: publish
  `native-cutover-pending` for ready candidates while leaving Registry selection unchanged.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponHost.cs` and
  `NativeVerbWeaponLifecycleDriver.cs`: prepare the supported hidden-gun creation/rebind and sole
  `VerbTracker` tick seam without executing it from ordinary runtime.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponFireDriver.cs`: prepare native cast,
  authored muzzle injection and completion handling; it does not reserve ammunition or own target
  selection.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponChannelDriver.cs`: expose the
  single stable `primary` channel without persisting a raw Verb index.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponBackendDebugActions.cs`: report
  definition readiness only; no gun creation, cast, state mutation or backend selection.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: explicitly compile
  and statically guard the shadow-only Native contract.

Milestone 3-B production Native slice actual files:

- `Source/Runtime/Modules/Weapon/Backends/ShuttleWeaponBackendContracts.cs` and
  `ShuttleWeaponBackendBinding.cs`: add the narrow selected-host/reserved-burst seams and carry the
  focused fire/channel facets without making them mandatory for the already-deployed CE binding.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTickPipeline.cs`, `ShuttleWeaponVerbBinder.cs` and
  `ShuttleWeaponBurstExecutor.cs`: keep target/reload/timing policy shared while making Legacy host
  and burst execution explicit implementations instead of hard-coded pipeline dependencies.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponBackendFactory.cs`: return the
  definition evaluator's real `Supported` result and compose a complete production Native binding.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponBurstStarter.cs`: own the sole core-
  magazine reservation/refund transaction around the Native fire facet.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponTickDriver.cs`,
  `NativeVerbWeaponLifecycleDriver.cs`, `NativeVerbWeaponPowerDemandDriver.cs` and
  `NativeVerbWeaponForcedTargetEvaluator.cs`: enter the shared cycle pipeline through only the
  selected Native host/Verb and preserve common power/engagement rules.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponFireDriver.cs`: retain authored
  muzzle/cast ownership and now emit the same dev-only completion baseline as Legacy.
- `Source/Runtime/Modules/Weapon/Backends/Native/NativeVerbWeaponBackendDebugActions.cs`: report
  real Registry production selection plus cached selected-shuttle backend/authority/cycle invariants.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: compile the three new
  Native drivers and replace the shadow-only guard with production selection/cycle boundary checks.

Milestone 9A actual files:

- Existing Defense projection/host files: `V3DefenseReadModel.cs`, `V3DefenseReadModelBuilder.cs`,
  `V3DefenseWeaponModelBuilder.cs`, `V3DefenseSystemPanel.cs` and
  `V3DefenseWeaponSettingsMenu.cs`.
- Focused card files: `V3DefenseWeaponCardDrawer.cs`, `V3DefenseWeaponCardText.cs`,
  `V3DefenseWeaponCardActionDrawer.cs`, `V3DefenseWeaponPowerButtonDrawer.cs` and
  `V3DefenseWeaponModuleLookup.cs`.
- `Source/CMC_Shuttle_Extension.csproj` and both keyed `CeleTech_Shuttle.xml` language files.
- Milestone 9B changes only `V3DefensePage.cs` and `V3DefenseSystemPanel.cs`; the overview
  implementation itself remains in the latter.
- `LoadFolders.xml`: conditional compat folders.
- `About/About.xml`: optional load ordering only if required.
- `1.6/CombatExtended/`: CE XML and optional compiled compat output.
- New conditional Celestial compat folder only if typed special adapters are implemented.
- `tools/Test-ShuttleModContent.ps1` and `tools/New-ReleasePackage.ps1`: validate/package optional compat assemblies without contaminating non-CE load paths.
- `Languages/English/` and `Languages/ChineseSimplified/`: structured compatibility and action failure messages.
- `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`: living progress, verification, discoveries, decisions and outcome.

No Def/content file for the existing two weapons is expected to change during structural milestones. A diff touching those Defs must be treated as a scope exception and reviewed against the design freeze.

Milestone 4A actual additions/edits:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponAmmoState.cs`: durable request/executor/claim
  identity plus runtime-only power-admission handshake.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadPowerCoordinator.cs`: bounded reload-power
  admission and retry only.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponManualReloadClaimReconciler.cs`: reconcile saved
  Pawn/Job claim identity only.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs`: delegate power admission and
  enforce single-executor transitions while the Legacy reload service remains active.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponTickPipeline.cs`: order reload lifecycle before
  fire-control hard stop.
- `Source/Runtime/Modules/Weapon/Backends/Legacy/LegacyWeaponBackendFactory.cs` and
  `LegacyWeaponPowerDemandDriver.cs`: compose/use the focused power coordinator.
- `Source/AI/Weapon/JobDriver_ReloadShuttleWeapon.cs`: acquire the custom claim only after Job
  cleanup registration and pass Pawn/Job identity through completion/release.
- `Source/Core/ShuttleController.WeaponReloadJobs.cs`,
  `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`, and
  `Source/Runtime/Modules/Weapon/ShuttleRuntimeWeaponCommandService.cs`: separate read-only Job
  availability from identity-bound claim/complete/release calls.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponRuntimeState.cs`: save version 8.
- `Source/CMC_Shuttle_Extension.csproj`: explicit compile includes for the two focused classes.
- `Docs/Weapon/ReloadStateMachine.md`: current state-machine behavior and remaining cargo-backed
  manual-source boundary.

Milestone 4-C1 expected files:

- `Source/Runtime/Modules/Weapon/IShuttleWeaponAmmoSupply.cs`: replace the weapon-Def-aware source
  contract with a `ThingDef`-based count/consume boundary.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponCargoAmmoSupply.cs`,
  `ShuttleWeaponLogisticsAmmoSupply.cs` and `ShuttleWeaponPawnCarriedAmmoSupply.cs`: retain the
  existing broker/Pawn ownership behavior behind the narrower supply contract.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponAmmoSupplyResolver.cs`: choose cargo or logistics
  supply for one explicit request without consuming or retaining state.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponAmmoTransferCommitter.cs` and
  `ShuttleWeaponAmmoTransferResult.cs`: stage and verify one exact synchronous source-to-core-
  magazine delta, expose partial/failure results, and restore the staged magazine delta if the
  source commits nothing.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadService.cs` and
  `ShuttleWeaponReloadBaselineRecorder.cs`: delegate supply selection and transfer mutation while
  preserving the current coordinator/policy behavior until later M4 slices replace the facade.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponAmmoState.cs`: add only exact checked magazine-delta
  operations; save labels and existing stored values remain unchanged.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: replace obsolete
  compile/source guards and include the focused M4-C1 files.

Milestone 4-C2 expected files:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponAmmoDefinitionCatalog.cs`: read-only authored Def
  lookup, selected-ammo resolution and option enumeration.
- `Source/Runtime/Modules/Weapon/CoreMagazineDriver.cs`: focused non-CE magazine initialization,
  selection, load/reserve/rollback and capacity quoting only.
- `ShuttleWeaponAmmoTransferCommitter.cs`, Native/Legacy burst starters, core ammo read/command/
  manual-reload drivers, power drivers, removal refund and tick composition: redirect existing core
  magazine callers without changing their reload, fire-control or UI policy.
- `Source/Compatibility/CombatExtended/Production/CeWeaponBackendLifecycleDriver.cs`: route only
  the pre-transfer core source initialization through the core magazine boundary; CE remains the
  sole live magazine authority after transfer.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: compile the two new
  focused files and enforce their small-class/dependency/mutation boundaries.

Milestone 4-C3 expected files:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadPolicy.cs`: one size-capped static home for
  request priority/inference, failure disposition, retry delay, top-off threshold and partial
  continuation decisions over detached enum/scalar/string inputs.
- Remove `ShuttleWeaponAutomaticTopOffPolicy.cs` and `ShuttleWeaponReloadRequestPolicy.cs`; their
  rules move without behavioral changes instead of remaining duplicate policy authorities.
- `ShuttleWeaponReloadService.cs` and `ShuttleWeaponRuntimeProfiler.cs`: delegate decisions while
  retaining state application and diagnostics respectively.
- `CeWeaponCargoReloadTransaction.cs` and `CeWeaponManualReloadDriver.cs`: share the consolidated
  request-continuation rule without depending on the old reload service.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: replace old compile
  entries and enforce the pure-policy size/dependency/caller boundary.

Milestone 4-C4 expected files:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadCoordinator.cs`: size-capped common request,
  cancellation, intent-memory, automatic-claim, progress and failure/retry state transitions only.
- `ShuttleWeaponReloadService.cs`: delegate those transitions while retaining temporary automatic
  eligibility, power admission, supply selection and completion orchestration.
- `Backends/Legacy/LegacyWeaponAmmoCommandDriver.cs` plus Native/Legacy composition roots: inject
  the coordinator directly for core request/cancel commands.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: compile and enforce
  the focused coordinator boundary.

Milestone 4-C5 expected files:

- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadCompletionTransaction.cs`: size-capped core-
  magazine reload quote plus one synchronous supply-to-magazine completion attempt.
- `Source/Runtime/Modules/Weapon/ShuttleWeaponReloadCompletionResult.cs`: detached outcome consumed
  by continuation and diagnostics without giving the transaction runtime-context access.
- `ShuttleWeaponReloadService.cs` plus Native/Legacy composition roots: delegate quote/commit/final
  reload-state application while retaining retry, continuation, telemetry and Pawn orchestration.
- `Source/CMC_Shuttle_Extension.csproj` and `tools/Test-ShuttleModContent.ps1`: compile and enforce
  the focused completion boundary.

Milestone 4-C6 final decomposition expected files:

- `ShuttleWeaponAmmoLoaderAvailability.cs`: segment-local enabled-loader discovery only.
- `ShuttleWeaponAutomaticReloadEligibility.cs`: automatic power/loader/source/loadable admission
  checks only.
- `ShuttleWeaponAutomaticReloadExecutor.cs`: start/progress/terminal-completion execution only.
- `ShuttleWeaponReloadRequestProcessor.cs`: pending request, required-for-fire and top-off routing.
- `ShuttleWeaponReloadCompletionOrchestrator.cs`: completion result, retry, continuation and
  existing diagnostic notification only; exact resource mutation stays in the C5 transaction.
- `ShuttleWeaponManualReloadHandler.cs`: core Pawn plan eligibility and exact claimed completion.
- Existing Tick/Burst/AmmoRead/Manual adapters and Native/Legacy roots: inject only the focused
  components they call. `ShuttleWeaponReloadService.cs` and its compile include are deleted.
- `tools/Test-ShuttleModContent.ps1`: enforce service deletion, per-file size/dependency caps and
  absence of a renamed aggregate replacement.

## Implementation Plan / Milestones

### Milestone 0: Characterization And Compatibility Inventory

Target:

- Record current 6mm/40mm actual firing cadence, target acceptance, ammo consumption, partial reload, automatic retry, manual Job and save/load behavior.
- Record a compatibility table for Celestial standard Verb, switch fire, sustain laser, rocket, multi-target, world fire and CE-patched guns.
- Keep the executable compatibility decisions in `Docs/Weapon/CelestialWeaponCompatibilityInventory.md`.
- Add no gameplay abstraction yet.

Prohibited:

- No behavior/Def change.
- No copying Celestial building classes.

Verification:

- Build/content baseline passes.
- Manual results are added to this plan before Native cutover.

### Milestone 1: Internal Contracts, Registry And Temporary Isolation

Target:

- Add backend contracts, binding, probe report and registry.
- Wrap the complete existing execution chain behind `LegacyWeaponBackend` only to keep intermediate commits runnable.
- Route the runtime-system framework hooks through backend-neutral lifecycle/tick/power facets first (`Milestone 1A`).
- Do not invent fire/channel/magazine command or read contracts before Milestones 2-4 prove their exact inputs and authority. Existing command/read callers of `ShuttleWeaponReloadService` remain explicitly tracked debt; they are redirected when the corresponding focused contracts are implemented, not hidden behind another temporary universal interface.

Prohibited:

- No new weapon behavior.
- No new Scribe fields.
- No external public SDK.
- No direct old-state access from newly added command/read classes.

Verification:

- Existing behavior matrix unchanged.
- `rg` proves the runtime-system facade no longer constructs or directly calls the old binder/burst/reload/tick chain.
- Binder/burst/tick composition is Legacy-only. Direct reload references in the existing command/read paths are listed and must be removed in Milestone 4 before Legacy removal.

### Milestone 2: Shared Engagement Evaluation And Manual Fire Fix

Target:

- Introduce structured engagement result, evaluator, target sources and selector.
- Make manual command, target continuation, automatic acquisition and UI availability call the same evaluator.
- Store/report why a forced target became invalid instead of silently clearing it.

Prohibited:

- No ammo/reload rewrite.
- No target-score balance change without characterization evidence.

Verification:

- Valid manual Thing and cell targets fire without radar when design permits.
- Invalid targets fail at command time with the same reason runtime would return.
- Hold fire/offline still block correctly.

### Milestone 2C: Early Typed CE Feasibility Gate

Target:

- Move the CE feasibility proof ahead of Native cutover because CE ownership and lifecycle facts may constrain the Native fire/channel/magazine seams.
- Resolve the installed CE build actually used by RimWorld and compile a minimal conditional project against that exact API.
- Prove, without registering a production backend, the typed shapes required for hidden-gun owner/caster binding, `Verb_ShootCE`, `CompAmmoUser`, selected ammo, fire modes and muzzle handoff.
- Record which facts are compile-proven and which still require a RimWorld runtime/save-load check. Feed only proven constraints into Milestones 3 and 4.

Prohibited:

- No CE type reference in the main `CeleTech_Shuttle.dll` project.
- No production backend registration, gameplay change or claim of full CE support.
- No mirrored core/CE magazine value and no guessed Pawn-equipment substitution for the shuttle host.
- No change to the frozen 6mm/40mm Defs.

Verification:

- The minimal CE project builds against the installed CE version and is absent from the non-CE load path.
- Static dependency inspection proves the main assembly still has no CE reference.
- A short evidence table records API owner, lifecycle, shot-consumption, reload, mode and save/load findings; runtime-only rows remain explicitly pending until tested in RimWorld.

#### Milestone 2C-B: Development-Only CE Runtime Probe

Target:

- Add a separate CE-referencing development assembly that is loaded only from the CE-gated `1.6`
  folder after an explicit deploy build. The assembly must not register a weapon backend or change
  ordinary weapon selection.
- Use DevMode actions to select a real modular-shuttle host, choose a resolved CE gun Def and select
  a map target. Keep candidate discovery, hidden-gun construction, persisted session ownership and
  reporting in separate focused classes.
- Do not reference the main shuttle assembly from the development probe: `LoadFolders.xml` presents
  the CE-gated folder before the mod root, so the probe must load independently and let the tester
  identify the real shuttle host through the map targeter.
- Bind the hidden gun's CE Verb to the shuttle host, tick its `VerbTracker` exactly once per active
  game tick, let CE remain the only magazine authority, and record cast acceptance/completion plus
  before/after CE magazine, owner, mode and save/load state.
- First reproduce and characterize stock `CompAmmoUser` hidden-host behavior. Do not introduce a
  proxy turret, Harmony owner patch or production owner adapter until the runtime evidence shows
  which exact CE assumptions must be adapted.

Prohibited:

- No CE reference in `CeleTech_Shuttle.dll`, no production backend registration and no modification
  of the existing 6mm/40mm Defs or runtime state.
- No second magazine count, shuttle-cargo transaction or Pawn/CE reload Job in the probe.
- No always-deployed probe binary. The exact development DLL path must be ignored by Git and
  rejected by release packaging even if it exists in a local CE load folder.

Verification:

- Default probe build remains under `Source/bin`; explicit deploy places only the probe DLL under
  the CE-gated load folder. Main-assembly reference inspection still finds no CE dependency.
- CE-off loading is unaffected because the CE folder is conditional and the probe DLL is absent by
  default. Release manifest/package validation excludes the development DLL by exact path.
- Static audit proves one `VerbTracker.VerbsTick()` call and no direct `VerbTickCE()` call. RimWorld
  manual runs remain authoritative for hidden-host fire, exact muzzle origin and save/load results.

#### Milestone 2C-C: Development-Only CE Reload Commit Probe

Target:

- Extend the independent CE probe with a separate reload-session object. The fire session remains
  responsible only for cast/tick evidence; the reload session owns only modeled source staging,
  CE-magazine commit/rollback evidence and its own report fields.
- Follow the exact CE 16.7.3 `Building_AutoloaderCE.ReloadFinalize()` boundary: after a source
  transaction has granted a compatible count, update CE's authoritative `CurrentAmmo`,
  `SelectedAmmo` and `CurMagCount` directly. Do not call CE's Pawn/turret reload entry points.
- Model the already-withdrawn source grant as a persisted staged count, not as another magazine.
  Exercise insufficient supply, cancellation without magazine mutation, partial commit, exact
  remaining fill and save/load while a grant is pending.
- Keep candidate selection, commit validation/mutation, reload-session persistence and reporting in
  focused classes. A failed post-mutation verification must restore the exact previous CE magazine
  state before the modeled source grant can be released or retried.

Prohibited:

- No reference or reflection into `CeleTech_Shuttle.dll`, no real cargo/transporter mutation and no
  new `ThingOwner` or staging holder. This probe cannot claim that shuttle cargo integration passes.
- No `TryStartReload`, `TryMakeReloadJob`, `LoadAmmo`, Pawn Job or CE turret-reload registry call.
- No mirrored CE loaded count in shuttle runtime state, no production backend registration and no
  change to existing weapon/module Defs.
- No ordinary-tick allocation or scan. Reload mutations occur only from explicit DevMode actions;
  the tick path is limited to bounded post-load reference rebinding/reporting.

Save/load risk:

- New Scribe labels belong only to the ignored development probe's test session. Existing saves and
  normal shuttle `AssemblyState`/`RuntimeState` schemas are unchanged; old probe saves load with no
  reload session. A staged-count snapshot is compared after load before any commit is permitted.

Verification:

- Start at `0 / MagSize`; stage less than the requested full count and require no CE-magazine change.
- Save/load the pending grant and require exact staged/requested counts, selected ammo, empty CE
  magazine and reconstructed owner context before any action can commit.
- Cancel a pending grant and require zero CE-magazine delta. Restage and commit the insufficient
  grant, then require an exact partial delta and no source remainder.
- Stage the exact missing count and commit to `MagSize`; an over-capacity or incompatible grant fails
  before mutation. Every report records that no CE reload Job/entry point was invoked.
- Runtime-probe and combined Release builds pass; release manifest/content validation still reject
  the deployed development DLL.

Manual test matrix:

- Begin -> insufficient stage -> save -> load -> post-load report -> cancel: no staged-count or
  magazine drift, and cancel leaves `loaded=0`.
- Insufficient stage -> partial commit: committed count equals the CE magazine delta exactly once.
- Exact remaining stage -> full commit: final count equals `MagSize` without overfill.
- Report/clear at each boundary: no hidden source Thing, Pawn Job, turret reload registry activity,
  duplicate commit or no-owner diagnostic.
- Actual shuttle-cargo withdrawal/deposit, failure recovery and launch interaction remain mandatory
  production-integration tests because this development probe deliberately does not touch them.

#### Milestone 2C-D: Development-Only CE Muzzle Override Probe

Target:

- Add a third, transient probe session dedicated only to CE muzzle geometry. The tester selects a
  spawned shuttle host, an exact map-space muzzle point, a stock `Verb_ShootCE` candidate and a
  target. The probe must record the selected source separately from CE's incoming caster root.
- Replace only the transient hidden gun's exact stock primary `Verb_ShootCE` instance with a typed
  probe subclass. Do not mutate the shared weapon Def or its `VerbPropertiesCE`; custom CE Verb
  subclasses fail closed because replacing them would discard authored behavior.
- Override `TryFindCEShootLineFromTo(...)` so range/LOS use the selected muzzle cell. Override
  `ShiftTarget(...)` so the protected CE `sourceLoc` moves from caster center to the selected
  muzzle draw position while preserving CE's own multi-barrel offset, scatter, recoil and target
  point. Recalculate only source-dependent rotation, launch angle and distance.
- Render one development-only shot flash at the selected draw position after a successful CE shot,
  and report that CE's stock non-Pawn casing path does not consume `drawPos`. Production visuals
  must remain shuttle-owned rather than pretending the shuttle is a Pawn.
- Keep Verb installation, geometry observation, session lifecycle, report formatting and DevMode
  selection in focused classes. Reuse the proven owner token and let `CompAmmoUser` remain the sole
  magazine authority.

Prohibited:

- No reference or reflection into `CeleTech_Shuttle.dll`, no production backend registration, no
  real module/runtime-state mutation and no change to existing weapon/module Defs.
- No copied CE `TryCastShot()` implementation, projectile launch replacement, direct
  `VerbTickCE()` call, Pawn/turret reload entry point or second magazine count.
- No persistence claim for the runtime-replaced probe Verb. The muzzle session is deliberately not
  scribed; active-burst persistence remains proven separately by the unmodified CE Verb session.
- No acceptance of a custom CE Verb through the stock replacement path. Exact-type admission is a
  required fail-closed gate.

Verification:

- The first log record shows a selected muzzle cell/draw position distinct from the host center and
  an exact stock `Verb_ShootCE` replacement.
- Every CE shoot-line call records the incoming caster root and the applied muzzle root. The final
  successful call returns a `ShootLine.Source` equal to the selected muzzle cell. CE's protected
  collision check also receives the exact fractional muzzle X/Z, preserves CE's shot height and
  reports the before/applied ray source; integer-cell equality is not sufficient evidence.
- Every non-mechanical target shift records a final projectile source equal to the selected muzzle
  draw X/Z plus any CE-authored multi-barrel offset. Source adjustment occurs once per pellet and
  does not accumulate the host-to-muzzle delta.
- A successful shot consumes CE ammunition exactly once, retains owner context and produces one
  completion callback. The report includes source-dependent angle/distance values and the visible
  development flash point.
- Runtime-probe and combined Release builds pass; content and release-manifest validation continue
  to reject the deployed probe DLL. RimWorld testing repeats the action for each authored shuttle
  rotation/mount that the production backend intends to support.

#### Milestone 2C-E: Existing Resolver To Typed CE Integration Gate

Target:

- Add a main-assembly read-only integration port that enumerates enabled installed weapon modules
  and resolves a selected module through the existing `ShuttleWeaponMuzzleResolver`. It returns
  detached identity/source values only and neither exposes controller/runtime objects nor advances
  the real weapon's muzzle cursor.
- Add a separate development action that selects a shuttle, one of its installed weapon modules, a
  CE candidate and a target. It obtains the source after target selection from the main port and
  passes that exact value into the already typed CE muzzle Verb; no manual source click remains in
  this integrated path.
- Preserve the existing isolated manual-source action as a CE-consumer diagnostic. Its result is
  not the production integration gate.
- Keep all main types out of CE probe type signatures and persistent fields. The direct reference is
  permitted only if a cold `Assembly.LoadFrom(...).GetTypes()` equivalent succeeds before loading
  `CeleTech_Shuttle.dll`; actual invocation occurs only after RimWorld has loaded all mod assemblies.

Prohibited:

- No change to `LoadFolders.xml` merely to make the reference convenient: its conditional folder
  also contains CE Defs/Patches, so reordering changes more than assembly order.
- No reflection into controller/state, no copied mount/rotation formula, no CE reference in the main
  assembly, no real target/runtime/ammo mutation and no production backend registration.
- No public third-party API promise. Friend access is limited to the explicitly named ignored probe
  assembly; production compatibility packaging is decided only after this gate.

Verification:

- Cold type-load the runtime probe without preloading `CeleTech_Shuttle.dll`; reject the direct
  dependency design if type discovery resolves the main assembly early.
- The integrated completion log identifies the installed module/slot/weapon Def, reports
  `sourceMode=existing-resolver`, `resolvedUsesFallback`, `sourceNearHost=True`, and proves the CE
  shoot-line root, internal collision-ray X/Z and actual `ProjectileCE.origin` match that exact
  resolved source.
- Main Release and runtime-probe Release/deployment builds pass with no CE reference in the main
  DLL. Content validation passes and the release manifest still contains no runtime-probe DLL.
- RimWorld repeats three authored mounts across four host rotations before this milestone is
  accepted. Real cargo reload and production backend registration remain separate gates.

#### Milestone 2C-F: Real Cargo To CE Magazine Transaction Probe

Target:

- Add a friend-only main-assembly transaction port that synchronously withdraws one exact matching
  ammunition stack through `IShuttleCargoResourceBroker`, invokes a caller-supplied magazine commit,
  and consumes the withdrawn Thing only after that commit succeeds.
- On CE commit rejection, restore the exact withdrawn Thing to its source before returning. If cargo
  finalization unexpectedly fails after CE mutation, request an exact CE magazine rollback before
  using the cargo withdrawal's existing recovery chain.
- Extend the existing CE reload DevMode session with explicit real-cargo commit and injected-rollback
  actions. Keep CE magazine snapshot/mutation, main cargo transaction orchestration and report
  formatting in separate focused classes.
- Keep the whole probe synchronous. It creates no persisted grant, new holder, reload Job, ordinary-
  tick scan or production backend registration.

Prohibited:

- No CE reference in the main DLL and no cargo/container reference in the CE magazine mutator.
- No `TryConsumeImmediatelyAndDestroy`, external SDK consume shortcut, CE `LoadAmmo`, Pawn reload Job
  or CE turret reload registry. The probe must use the exact withdrawal/rollback handle directly.
- No save/load or launch window while a withdrawal is open. If later production work needs an
  asynchronous grant, stop and add the full holder/launch transfer plan rather than persisting this
  synchronous handle.

Verification:

- With compatible CE ammunition loaded in ordinary shuttle cargo, a real-cargo action changes cargo
  by `-N` and the CE magazine by `+N` exactly once; `N` is bounded by one source stack and the missing
  magazine capacity.
- Injected CE mutation failure restores the original CE magazine fields and exact cargo stack/count;
  no staged count, loose Thing, Pawn Job or CE reload entry point remains.
- Missing cargo, incompatible ammo, offline cargo access and a full magazine fail before mutation.
- Main Release and explicitly deployed probe Release builds pass; main assembly still has no CE
  reference, content validation passes and release packaging still rejects the probe DLL.
- This probe closes immediate item conservation only. Save/load, launch and long-lived recovery stay
  out of scope because no transaction survives the action call.

### Milestone 3: Native Lifecycle, Channels And Existing-Weapon Cutover

Target:

- Implement Native factory/lifecycle/fire/channel and core cycle policy.
- Cut existing 6mm and 40mm weapons to Native backend without changing their Defs.
- Bind/tick only supported lifecycle; unknown stateful Comps fail with adapter-required report.
- Add stable `primary` channel semantics without relying on Verb index.

Prohibited:

- No CE reflection expansion.
- No blanket hidden-gun `ThingWithComps.Tick()`.
- No design/balance change.

Verification:

- Existing design-freeze comparison passes.
- Visible muzzle and projectile origin match.
- Save/load rebind works during idle/warmup/cooldown/burst.

#### Milestone 3-A: Shadow Native Definition And Host Boundary

Target:

- Add exact Native fire/channel facets plus focused compatibility, host, lifecycle, fire and
  single-channel implementations.
- Register a Native factory whose readiness path reports `native-cutover-pending` and never returns
  `Supported`; Legacy remains selected without changing existing 6mm/40mm execution.
- Accept only one supported projectile Verb and only the proven `CompEquippable` lifecycle shape.
  Unknown or additional stateful Comps remain adapter-required.
- Provide a definition-only DevMode report that proves the two authored non-CE guns are candidates
  without creating a hidden gun or touching runtime state.

Prohibited:

- No selected-backend, magazine-authority, Scribe, target, cadence, reload, UI or Def change.
- No call to `ThingWithComps.Tick()` and no Comp ticking beyond the focused VerbTracker seam.
- No ammunition reservation inside the fire driver; the exact magazine transaction remains an M3-B/
  M4 composition responsibility.
- No CE/TOT type check or reflection in the main Native implementation.

Verification:

- Static validation proves the Native factory is registered but cannot return `Supported`.
- Definition readiness accepts the authored non-CE 6mm/40mm shapes as one-channel candidates and
  rejects unknown Comp/Verb shapes with stable reason codes.
- Existing Legacy and CE Registry selections, saved state and gameplay behavior are unchanged.
- Release build, content validation and `git diff --check` pass before any M3-B authority cutover.

#### Milestone 3-B: Production Native Selection And Existing-Weapon Cutover

Target:

- Promote only definition-supported, core-magazine weapons from the shadow candidate to the real
  priority-10 Native binding; CE remains higher priority and authoritative CE state cannot fall back.
- Keep target selection, reload progression, warmup/cooldown and scan policy in one backend-neutral
  cycle pipeline while the selected backend alone owns hidden-Verb lifecycle and burst start.
- Preserve the existing core magazine count, reload requests, targets, hidden gun and saved Verb
  state across selection. Do not introduce a second magazine or a one-time data migration.
- Bind the focused Native fire and stable `primary` channel facets into the production binding and
  expose actual cached-backend/cutover diagnostics for the selected shuttle.

Prohibited:

- No Legacy and Native double tick/cast, full hidden-gun Thing/Comp tick, CE reflection or Def change.
- No ammo mutation inside the Native fire facet and no cargo access inside Native host/fire code.
- No persisted execution-backend field: Registry selection remains derived and runtime-only.
- No claim that M3 is complete until fresh-process non-CE cadence and idle/active save-load parity pass.

Verification:

- Automated build/content/whitespace gates pass and static checks prove the Native factory can return
  a complete binding without referencing Legacy firing types.
- A fresh non-CE report shows both authored definitions production-selected as Native and every
  installed weapon reports `cached=native`, `legacyRuntimeActive=False`, `cutoverInvariant=True`.
- 6mm/40mm acquisition delay, projectile count, burst duration, cooldown and ammo reservation match
  the accepted Legacy baseline; hold fire and manual/automatic targeting still use shared policy.
- Idle and active-burst save/load retain exact core ammunition, restore Native callbacks and never
  reserve a second cycle before the deserialized burst completes.

### Milestone 4: Magazine And Reload Decomposition

Target:

- Introduce magazine facet, reload coordinator, reload policy, supply resolver/adapters, transfer committer and focused manual Job service.
- Preserve existing automatic loader module, logistics eligibility and Pawn manual reload design.
- Make partial reload, retry, cancel and no-ammo results explicit and idempotent.
- Remove policy and cargo calls from `ShuttleWeaponAmmoState` and command facade.

Prohibited:

- No direct cargo/transporter/ThingOwner access outside broker-backed supply.
- No duplicated magazine count.
- No UI-triggered state mutation outside commands.

Verification:

- Empty/partial/full cargo, top-off, required-for-fire, manual Job, cancel and retry matrix passes.
- Ammo is consumed exactly once and loaded count changes by the committed amount.
- Save/load during reload produces neither duplication nor loss.

### Milestone 4A: Reload-State Correctness Hotfix Before Native Cutover

Target:

- Correct the existing durable reload state before Milestone 3 changes the firing backend.
- Advance reload independently from Hold Fire and `FireControlMode.Offline`; lack of admitted
  internal power may pause reload work, but fire-control policy may not own reload lifecycle.
- Prevent reload demand from holding the internal bus in an unrecoverable off state. A blocked
  reload retries admission at a bounded cadence and advances only on a tick where its demand was
  actually admitted.
- Persist pending/active reload request kinds and the single reload executor owner while keeping
  all existing Scribe labels readable.
- Make automatic-loader and Pawn manual execution mutually exclusive.
- Replace WorkGiver claim/release probing with a read-only availability query, register the Pawn
  cleanup action before the custom claim is acquired, and reconcile saved/stale claims by Pawn and
  Job identity.
- Initialize newly created weapon states' Pawn reload preference from the authored
  `allowManualReload` capability without overwriting an existing saved player preference.

Prohibited:

- No weapon Def, cadence, magazine-capacity, reload-time, damage, visual or sound changes.
- No direct transporter/ThingOwner mutation and no new staged ammo holder.
- No CE/TOT implementation and no public backend API expansion.
- No automatic top-off threshold guess; combat cadence must not change without an explicit policy
  decision and characterization.

Verification:

- Static ordering audit proves reload reconciliation/progress occurs before the fire-control stop.
- Static ownership audit proves automatic start rejects an active Pawn claim and Pawn completion
  verifies the same Pawn/Job claim.
- Save labels for existing magazine fields remain unchanged; new enum/identity labels use safe
  defaults and old missing values are sanitized.
- Release build, content validation and `git diff --check` pass.
- Manual RimWorld checks cover Hold Fire/Offline mid-reload, insufficient reload power recovery,
  Pawn interruption, competing automatic loader and save/load during both automatic and Pawn work.

### Milestone 4-C1: Neutral Ammo Supply And Exact Transfer Boundary

Target:

- Replace `IShuttleAmmoSource` with a backend-neutral `ThingDef` supply contract so cargo/logistics/
  Pawn ownership code does not know shuttle weapon or ammo Defs.
- Move cargo-vs-logistics source selection out of `ShuttleWeaponReloadService` into a stateless
  resolver.
- Move the synchronous source-consume plus core-magazine delta into one transfer committer with an
  explicit result and exact conservation checks.
- Preserve the existing reload coordinator, retry, partial continuation, Pawn claim and UI behavior
  in this slice; later M4 slices replace those remaining responsibilities.

Prohibited:

- No direct `ThingOwner` or transporter access, new staged holder, save field, Def/balance change,
  CE magazine mutation or command/read-model behavior change.
- No source consumption without a prevalidated core-magazine delta and no silent partial commit.

Verification:

- Static audit finds no `IShuttleAmmoSource`, `ShuttleCargoAmmoSource`,
  `ShuttleLogisticsAmmoSource` or `ShuttlePawnCarriedAmmoSource` runtime reference.
- Cargo, logistics and Pawn adapters accept only `ThingDef`; only the resolver constructs them and
  only the transfer committer performs the paired source/magazine mutation.
- Release build, content validation and `git diff --check` pass. Existing live empty/partial/full,
  automatic, Pawn and save/load records remain the behavior baseline; focused live conservation is
  retained for final Milestone 4 closure.

### Milestone 4-C2: Focused Core Magazine Boundary

Target:

- Add a sealed `CoreMagazineDriver` as the only runtime boundary for non-CE loaded-round and
  selected-ammo mutations. It may initialize the existing `ShuttleWeaponAmmoState`, reserve one
  authored fire-cycle amount, restore only that rejected reservation, and perform exact load/rollback
  deltas for the transfer committer.
- Add a separate read-only ammunition definition catalog for extension lookup, selected-ammo
  resolution and option enumeration. Definition lookup is not folded into reload coordination.
- Redirect Native/Legacy fire reservation, read/command projection, removal-refund quoting and reload
  completion through those focused components, shrinking the old reload service without changing its
  remaining request/progress/retry policy.

Prohibited:

- No replacement superclass, universal weapon service, inheritance hierarchy or new service locator.
  `CoreMagazineDriver` owns no cargo/supply selection, tick, retry, Job, target, firing, UI or backend
  selection behavior; the definition catalog performs no runtime mutation.
- No save label/field, Def/balance, CE magazine, holder, launch or cargo broker change.
- Do not mark parent Milestone 4 complete or remove `ShuttleWeaponReloadService` in this slice; later
  slices must still extract reload policy/coordinator and manual Job ownership before deleting it.

Verification:

- Static source checks enforce the small-class dependency boundaries and ensure fire reservation,
  restoration, ammo selection and exact transfer deltas route through `CoreMagazineDriver`.
- The old reload service no longer exposes or implements core-magazine selection/fire transaction
  methods; its remaining direct `ShuttleWeaponAmmoState` mutations are reload-state coordination only.
- Release build, content validation and `git diff --check` pass. Existing live cadence, save/load and
  conservation evidence remains the behavioral baseline.

### Milestone 4-C3: Pure Reload Policy

Target:

- Replace the two scattered request/top-off policy helpers and the pure decision methods still in
  `ShuttleWeaponReloadService` with one small static `ShuttleWeaponReloadPolicy`.
- Accept only detached enum/scalar/string inputs and return request kinds, failure actions,
  continuation actions, threshold decisions or retry delays. The policy never receives or mutates
  `ShuttleWeaponAmmoState`.
- Preserve request priority, inferred required-for-fire versus top-off intent, manual failure
  clearing, automatic retry timing, top-off eligibility and partial-reload continuation behavior
  exactly; the old service remains responsible for applying returned decisions in this slice.

Prohibited:

- No policy access to magazine/runtime state objects, cargo/supply, Pawn/Job, tick context, backend,
  target, firing, UI, Scribe or mutable collections. No inheritance/base class and no replacement
  coordinator hidden inside the policy.
- No save label/version, Def/balance, CE magazine, holder, launch or cargo behavior change.
- Do not move state transitions, supply commits or Job ownership into this class, and do not mark
  parent Milestone 4 complete.

Verification:

- Static source checks cap the policy file size, reject runtime/mutation dependencies, require all
  existing decision families and prove the old policy classes/methods are absent.
- Native/core and CE callers use the same request-priority/continuation rules without introducing a
  dependency on the old reload service.
- Release build, content validation and `git diff --check` pass. Existing live reload/cadence/save
  evidence remains the behavior baseline.

### Milestone 4-C4: Reload Request And Progress Coordinator

Target:

- Add one small sealed `ShuttleWeaponReloadCoordinator` as the mutation boundary for common reload
  request queuing/priority, cancellation, inferred-intent persistence, automatic executor claim,
  admitted work progress and failure/retry state application.
- Accept only `ShuttleWeaponAmmoState`, request/action enums and detached scalar/string values.
  Definition/magazine/resource/power checks occur before entry; completion commits remain outside
  this slice and call back into the coordinator only for request-state transitions.
- Redirect the core ammo command driver directly to the coordinator for request/cancel so it no
  longer depends on `ShuttleWeaponReloadService`. The old service temporarily orchestrates automatic
  eligibility, power admission, supply resolution and completion through focused collaborators.

Prohibited:

- No weapon/module Def, runtime context, profile, power coordinator, magazine driver, ammo supply,
  cargo, Pawn/Job, backend, target, firing, UI, Scribe or collection dependency in the coordinator.
- No inheritance/base class, service locator, tick loop, automatic-loader discovery or source/
  magazine commit logic. Cap the coordinator so later completion and Job work cannot turn it into a
  replacement superclass.
- No save label/version, Def/balance, CE live-magazine, holder, launch or cargo behavior change;
  CE-specific execution-state migration is not claimed by this narrow source slice.

Verification:

- Static checks enforce the coordinator size/dependency boundary, centralize core request/progress
  mutations and prove the core ammo command driver has no old-service dependency.
- Release build, content validation and `git diff --check` pass. Existing live reload/cadence/save
  evidence remains the behavior baseline; completion/manual-Job splits remain later M4 gates.

### Milestone 4-C5: Core Reload Completion Transaction

Target:

- Add one small sealed completion transaction that quotes the loadable count, invokes the existing
  exact transfer committer once, applies only terminal `FinishReload`/`FailReload` state and returns
  a detached result containing the facts needed by continuation and diagnostics.
- Keep request-kind resolution, retry scheduling, partial-continuation policy, runtime profiling and
  baseline recording in their existing focused callers. Both automatic and core Pawn completion use
  the same transaction, while CE retains its separate live-magazine transaction authority.
- Inject the transaction with the same core magazine driver and transfer committer used by each
  Native/Legacy binding. Remove duplicate quote/commit/final-state code from the old reload service.

Prohibited:

- No runtime context/profile, power coordinator, request coordinator/policy, retry scheduling,
  supply resolver/concrete cargo adapter, cargo broker, Pawn/Job, backend, target/fire, UI, profiler,
  baseline recorder, Scribe or collection dependency in the transaction/result.
- No reimplementation of exact source/magazine rollback; that remains solely in
  `ShuttleWeaponAmmoTransferCommitter`. Cap the transaction/result so telemetry, continuation and
  manual Job orchestration cannot accumulate into a replacement superclass.
- No save label/version, Def/balance, CE magazine, holder, launch, cargo ownership or UI behavior
  change; no claim that the remaining Pawn Job boundary or full Milestone 4 is complete.

Verification:

- Static checks enforce transaction/result size and dependency limits, require the old service to
  delegate quotes/completion and reject direct transfer-committer or terminal reload-state mutation
  there. Native/Legacy roots share the injected completion transaction.
- Release build, content validation and `git diff --check` pass. Existing live reload/cadence/save
  evidence remains the behavior baseline; final focused cargo/Pawn conservation remains an M4 gate.

### Milestone 4-C6: Delete The Monolithic Reload Service

Target:

- Split the remaining 834-line service by caller and lifecycle: loader availability, automatic
  admission, automatic execution, request routing, completion aftermath and core Pawn manual reload.
- Make Tick/Burst depend only on automatic executor/request routing, manual backend depend only on
  the manual handler, and ammo read projection count stock through the neutral supply resolver.
- Delete `ShuttleWeaponReloadService.cs`, remove its compile include and prove no source reference
  remains. Preserve the C1-C5 supply/magazine/policy/coordinator/completion boundaries unchanged.

Prohibited:

- No renamed all-purpose reload manager, shared base class, service locator or interface containing
  the union of old service methods. Each replacement is sealed and size/dependency capped.
- No automatic component may own Pawn/Job claims; no manual component may tick weapons, discover
  firing targets or own power progression; no read driver may mutate reload state.
- No direct source/magazine commit outside the C5 transaction/committer pair. No save label/version,
  Def/balance, CE live-magazine, cargo ownership, holder, launch, targeting, firing or UI contract
  behavior change.

Verification:

- Static gates require the old service/file/include/reference count to be zero, cap each replacement
  and reject cross-responsibility dependencies. They also prove Tick/Burst, manual and read callers
  use only their narrow components.
- Release build, content validation and `git diff --check` pass. Then run the final focused non-CE
  empty/partial/full cargo and Pawn conservation matrix before closing parent Milestone 4.

### Milestone 5: Legacy Runtime Removal

Target:

- Remove `LegacyWeaponBackend` registration and execution code.
- Delete obsolete tick pipeline, binder, burst executor and monolithic reload service after all call sites are gone.
- Retain only needed Scribe compatibility readers/state types.
- Split profiler and mixed read-model builder after behavior equivalence is demonstrated.

Prohibited:

- No deletion of old save reader merely because old execution code is gone.
- No new fallback to Legacy on compatibility failure.

Verification:

- `rg` finds no Legacy backend or old execution-type runtime references.
- All existing weapons resolve Native backend.
- Full manual weapon matrix passes before marking complete.

Implementation slices:

- M5-A removes the Legacy factory registration and all Legacy-only host/fire/lifecycle/power/target
  execution classes. The three core-magazine read/command/manual adapters move to backend-neutral
  names and paths. The persisted `legacy` discriminator remains as the core-magazine authority ID;
  it is save compatibility data, not a selectable runtime backend.
- M5-B replaces the 875-line duplicated profiled/unprofiled tick pipeline with focused reload,
  fast-path/scan, cycle and instrumentation collaborators, then deletes the old pipeline. No renamed
  mega pipeline or backend base class is permitted.
- M5-C splits the profiler and mixed Defense read-model builder only after their current outputs are
  pinned by source/content gates. This slice may not change gameplay or UI contracts.

### Milestone 6: Celestial Standard And Special Weapon Adapters

Target:

- Validate standard Celestial `Verb_Shoot` guns through Native backend without hard TOT reference.
- Add a conditionally loaded typed Celestial assembly only for proven special lifecycle/mode cases.
- Implement sustain-laser heat/beam lifecycle first; add other special modes only from explicit compatibility entries.
- New weapon content may be added as new Defs after its backend reports supported.

Prohibited:

- No modification of existing 6mm/40mm design.
- No inheritance from Celestial turret buildings.
- No world-fire weapon in the map weapon backend.

Verification:

- Standard, sustain-laser and each explicitly supported special class has a separate test entry.
- Unknown custom Verb/Comp fails closed with one diagnostic.

#### Milestone 6-A: Exact Native Base-Verb Admission And Typed Celestial Gate

Target:

- Replace only an exact runtime `Verse.Verb_Shoot` instance on the hidden gun with the existing
  shuttle muzzle Verb, preserving the authored `VerbProperties` and tracker ownership. Existing
  authored `Verb_ShuttleMuzzleShoot` instances remain unchanged.
- Tighten Native definition admission to the exact base `Verb_Shoot` or the exact shuttle muzzle
  Verb. An unknown subclass must not pass merely because it inherits from `Verb_Shoot`.
- Add a Celestial-only conditional assembly that recognizes the exact sustained-laser
  `Verb_Laser_Sustain` plus `Comp_LaserData_Sustain` shape and blocks Native fallback with one
  stable diagnostic until an exact beam-origin seam exists.
- Add separate DevMode definition-readiness entries for ordinary Celestial guns and sustained
  lasers. These actions inspect final resolved Defs and do not mutate installed modules.

Prohibited:

- No global mutation of Celestial `ThingDef`/`VerbProperties` objects.
- No copied or reimplemented Celestial beam method, Harmony patch around `Thing.DrawPos`, hidden
  spawned caster proxy, or inheritance from a Celestial building.
- No support claim for sustained lasers while their beam still starts at `caster.DrawPos` instead
  of the shuttle module's resolved muzzle.
- No new player-facing weapon module Def in this slice.

Verification:

- Existing 6mm/40mm definitions still resolve to Native and keep their authored shuttle Verb.
- An exact ordinary Celestial `Verb_Shoot` definition reports Native-ready and its transient hidden
  gun reports the shuttle muzzle Verb after installation.
- The exact sustained-laser shape reports the typed Celestial backend rejection reason and cannot
  fall through to Native; unknown Celestial custom Verbs remain rejected.
- Celestial off: the typed assembly is not loaded and no missing `TOT_DLL_test` reference appears.
- Celestial on: the typed registrar loads after the main assembly and its definition audit action
  is available. CE-on behavior remains owned by the higher-priority CE backend.

#### Milestone 6-B: Shuttle-Owned HPJ-L01 Sustained-Laser Adapter

Superseding product decision (2026-08-08): the HPJ-L01 clone is base mod content. Celestial Arsenal
is a read-only behavior reference, not a runtime/content prerequisite. The older conditional wording
below is replaced by the standalone target and verification rules in this section.

Fidelity cleanup decision (2026-08-09): retain only behavior that is effective for HPJ-L01. The
shuttle module has a fixed 2 kW enabled demand and no additional firing demand. Its 360 pulses add
only 90 heat while the following 112-tick cooldown can remove 112 heat, so the inherited hidden-gun
overheat chain has no reachable gameplay state and is removed. The 112-tick weapon cooldown remains
the live post-burst gate. Beam and hit visuals are narrowed to the L01-used data surface, with the
per-damage-pulse hit-Fleck probability authored in XML.

Target:

- Add one always-loaded shuttle module and hidden gun Def that independently reproduce the HPJ-L01
  sustained beam cadence, damage role and effective cooldown using only this mod plus required
  RimWorld DLC content. Do not reference Celestial Defs, textures, sounds, Comps or assemblies.
- Admit only the exact shuttle-authored sustained-laser Verb plus the exact shuttle-owned data
  Comp shape. Compatibility support for original Celestial special Verbs remains separate M6-A work.
- Keep the hidden gun deep-scribed in `ShuttleWeaponRuntimeState`. A focused lifecycle host ticks
  its Verb tracker once; no duplicate heat/cooldown authority is added.
- Split the compatibility implementation into a thin Verse Verb bridge plus focused beam-effects,
  retarget, damage, hidden-host, cast, cycle, power/target and no-ammunition facets. No class may
  absorb registry, UI, cargo, profile mutation or controller orchestration responsibilities.
- Keep one outer and one core beam Mote. Roll the XML-authored impact-Fleck probability only after
  a successful damage pulse, and remove secondary-damage, scatter and periodic-effect fields unused
  by HPJ-L01.

Prohibited:

- No global Def mutation, Harmony patch, spawned proxy caster, Celestial turret-building
  inheritance, core-magazine initialization or direct cargo access.
- No hidden heat Comp, replacement heat field in shuttle runtime state, or persisted derived profile data.
- No reuse of the core-magazine Native tick/reload pipeline for this ammunition-free laser.
- No broad admission of arbitrary Celestial custom Verbs or Comp combinations.

Verification:

- Celestial absent: the HPJ-L01 module Def and research unlock are present, its standalone assembly
  loads, and no package or assembly metadata references `TOT.CeleTech.MKIII` or `TOT_DLL_test`.
- The definition audit reports the shuttle HPJ-L01 shape as `Supported`; unknown custom Verb/Comp
  combinations still fail closed instead of entering Native execution.
- A live installed module fires from the resolved visual muzzle, applies the HPJ-L01 two-tick
  damage cadence, maintains/ends its beam and sound, reports a fixed 2 kW enabled demand and no
  additional firing demand, then observes the existing 112-tick cooldown.
  It survives idle plus active-burst save/load without duplicate gun/Verb ticks.
- Hold fire, loss of internal-bus power and invalid target all end an active beam without
  leaving a Sustainer or stale current-target/warmup state.
- Definition/runtime debug actions identify the lance from its exact Verb/data Comp shape and do
  not contain the module DefName as a selection key.

### Milestone 7: Typed CE Feasibility Spike And Backend

Target:

- Consume the completed Milestone 2C feasibility findings rather than reopening the contract from guesses.
- Complete any runtime-only hidden-gun owner/caster, selected-ammo, fire-mode, muzzle and save/load proofs left pending by the early compile gate.
- Only after those proofs pass, implement CE lifecycle/fire/magazine/channel facets in the conditional assembly.
- Remove main-DLL manual `ProjectileCE.Launch` reflection when typed CE firing is verified.

Prohibited:

- No main assembly CE reference.
- No CE support claim based only on projectile creation.
- No simultaneous core/CE loaded-ammo authority.

Verification:

- CE on/off and Celestial on/off matrix.
- CE magazine decrements exactly once.
- CE reload uses shuttle cargo transaction and not Pawn-only CE Job assumptions.
- CE API mismatch fails closed without repeated log spam.

### Milestone 8: Projectile Threat Sources And Point Defense Policy

Target:

- Add vanilla projectile threat source and port Celestial ETA/overkill avoidance as pure selection policy.
- Add CE projectile threat source in the CE assembly through CE's typed APIs.
- Keep target domain separate from ordinary hostile Thing acquisition.

Prohibited:

- No map-wide shield/turret scan per projectile.
- No CE type in main source.
- No global static target ownership.

Implementation record, 2026-08-09:

- Added a backend-neutral projectile-threat adapter registry containing stateless adapters only.
  Vanilla translation lives in the main assembly; typed `ProjectileCE` translation registers from
  the CE bootstrap. The hot scan path reads an immutable adapter array and contains no per-candidate
  lock, Harmony launch hook, or CE reflection.
- Added a per-shuttle transient assignment comp. It stores only short leases, prefers unassigned
  threats by ETA, caps each threat at the Def-authored assignment count, and never serializes a
  projectile reference.
- Point-defense mode now has its own evaluator and selector. It protects an authored radius around
  the shuttle, filters explosive/overhead and incoming speed from Def data, estimates warmup plus
  outbound flight against ETA, and never sends projectile targets through ordinary hostility rules.
- Native and CE outbound rounds home and roll an XML-authored probability against only their
  assigned projectile. CeleTech Arsenal's area-wide Def loop and arbitrary nearby destruction were
  not copied.
- Main/CE Release builds, content validation, diff hygiene, type-leak/hardcoding searches, and
  focused class-size review pass. Manual native/CE interception and save/load verification remain.

Verification:

- Incoming projectile prioritization, assignment cap, range and time-to-impact tests.
- No duplicate interceptor assignment beyond policy.

### Milestone 9: Defense UI Operation Reduction

Target:

- Common actions remain one level: select weapon, set/clear target, hold fire, reload, auto reload.
- Advanced fire-control priority/mode/ammo options remain in a secondary menu.
- Display compatibility reason, active channel, ammo authority and last target/reload failure from detached models.

Prohibited:

- No UI access to backend/state/cargo.
- No change to weapon content design or visual mount composition.
- No new generic page superclass.

Verification:

- UI commands route through existing command interfaces.
- No read-path mutation.
- Existing Defense page layout/visual regression checks pass.

#### Milestone 9A: Per-Weapon Card Operation Pass

Scope for the first UI pass:

- Keep the shared header, summary strip, bottom diagnostics and existing all-weapon behavior unchanged.
- Give each weapon card a compact ammunition/reload summary and direct actions for target selection,
  hold/open fire, reload/cancel and fire-control configuration.
- Reuse the established main-page module power toggle and the existing Defense action interfaces;
  the UI remains a detached read-model consumer and command/action caller.
- Split card layout, card text, module-slot lookup and card-action drawing into focused helpers rather
  than adding more responsibilities to the existing Defense system/action panel classes.
- Resolve installed module slots while building the detached page model. Normal drawing must not
  query runtime/cargo state or allocate a weapon action target; construct a target only for an
  interaction or tooltip that needs one.

Deferred from this pass:

- Do not add all-weapon/global action buttons.
- Do not move the per-shuttle shield range and recharge controls out of Defense until the Settings
  page has an equivalent per-shuttle command host; removing them now would orphan persisted controls.
- Do not alter weapon Defs, authored visuals, backend behavior, save fields or reload policy.

Verification:

- Card actions route through `IShuttleDefenseWeapon*UIActions` or
  `IShuttleMainModuleEnablementUIActions`.
- New user-visible text exists in both keyed language files; no card label is hard-coded.
- Release build, content validation and `git diff --check` pass. In-game visual/interaction checks
  remain explicit manual verification.

#### Milestone 9B: Retire The In-Page Defense Overview

Scope:

- Stop laying out and calling the center Defense overview from `V3DefensePage`; retain its drawing,
  preview and hotspot code for possible future reuse.
- Give the released left-center body width to the weapon panel while leaving the right shield/
  selected-weapon stack and bottom diagnostics unchanged.
- Arrange cards in a bounded responsive grid using arithmetic only; do not allocate collections,
  query runtime state or perform preview work in the draw loop.

Verification:

- `V3DefenseSystemPanel.DrawOverview` and its helpers remain present but have no Defense-page caller.
- No `PaintPreviewProvider.TryGetPreview` path is reached by ordinary Defense-page drawing.
- Narrow widths retain one column; wider widths use up to three readable card columns.
- Release build and `git diff --check` pass; in-game width/scale/scroll checks remain manual.

#### Milestone 9C: Restore The Agreed Defense Page Responsibilities

Corrective scope:

- Replace the hosted right-side shield control with a read-only shield information panel. Keep the
  existing control class in source but remove its Defense-page call.
- Replace the hosted selected-weapon command panel with a read-only selected-weapon detail panel.
  Card actions remain the only per-weapon quick-operation surface in this pass; keep the legacy
  selected command panel in source but unhosted.
- Add a current-shuttle Defense section to the unified Settings hub. It owns working copies for
  shield radius and surface-shield recharge speed and commits through the existing shield command
  action seam.
- Pass the detached weapon-bay projection through the typed Settings input/action/dialog chain.
  Settings may refresh that cached projection at the existing heavy-UI cadence; no live shield,
  runtime-state or backend access is allowed in the dialog.
- Do not add global/all-weapon actions. Do not move global combat multipliers or confuse them with
  per-shuttle shield configuration.

Class boundaries:

- `V3DefenseShieldInfoPanel`: read-only shield layout and telemetry only.
- `V3DefenseSelectedWeaponInfoPanel`: read-only selected-weapon layout and diagnostics only.
- `ShuttleDefenseSettingsSection`: per-shuttle shield working values and explicit command commit.
- Existing Settings actions/launcher classes only transport detached inputs and open the hub; they
  do not own shield policy.

Verification:

- No ordinary Defense draw calls `V3DefenseShieldPanel.Draw`,
  `V3DefenseActionPanel.DrawSelectedWeapon` or `V3DefenseSystemPanel.DrawOverview`.
- Defense card operations remain routed through existing action seams, and right-side information
  drawing creates no command target.
- Settings commands use `IShuttleDefenseShieldUIActions`; the section never mutates runtime state.
- Release build, keyed-content validation and `git diff --check` pass. Manual Settings apply/reset,
  Defense layout and UI-scale checks remain required.

#### Milestone 9D: Group Controls, Balanced Cards And North-Up Weapon Map

Corrective scope after the live layout review:

- Preserve the top shuttle Gizmo row exactly. "Group controls" means commands applied to the
  installed weapon modules, not shuttle-global Gizmos and not a replacement for card controls.
- Add a compact right-column group-control panel with explicit open fire, hold fire, reload,
  fire-control link, fire-control unlink and forced-target clear operations.
- Keep single-weapon commands as the command authority. A focused group UI action may dispatch
  those commands only on click and must report one aggregate result, including partial failure;
  it must not emit one player message per weapon or claim transactional rollback.
- Rebalance the weapon grid so the common three-weapon layout uses three columns and no empty
  card-sized cell. Preserve bounded one-to-three-column behavior at narrower UI scales.
- Replace the redundant selected-weapon information panel with a compact shuttle weapon map.
  Request the existing painted landed-browser projection with `Rot4.North` and resolve turret
  anchors with the same authored mount transform. Never read the landed shuttle rotation for this
  map. Hotspots remain selectable and show the exact weapon tooltip.
- Keep the retired large overview implementation compiled and unhosted. The compact map is a new
  fixed host, not a return to the former center-column layout.

Class boundaries:

- `ShuttleDefenseWeaponGroupUIActions`: click-time multi-command dispatch and aggregate feedback.
- `V3DefenseWeaponGroupPanel`: group-control layout and detached availability scans only.
- `V3DefenseWeaponMapProjection`: cached mount metadata and fixed-rotation anchor projection only.
- `V3DefenseWeaponMapPanel`: compact north-up preview, connector/hotspot drawing and selection only.
- `V3DefenseSystemPanel` remains the weapon-list host; card layout arithmetic changes there, but
  no group-command or compact-map responsibility is added to it.

Verification:

- The top header/Gizmo and summary classes are untouched by Milestone 9D.
- Group action targets and commands are created only after a button click; ordinary drawing uses
  detached booleans and scalar loops only.
- Static audit finds `Rot4.North` at both the compact preview request and mount projection call,
  with no `context.PreviewRotation` use inside the compact map classes.
- The selected-weapon information panel and old large overview remain compiled but have no ordinary
  Defense-page caller.
- Release build, keyed-content validation and `git diff --check` pass. Manual north orientation,
  hotspot alignment, partial batch failure and UI-scale checks remain required.

#### Milestone 9E: Weapon Rows, Ammunition Meter And East-Facing Map

Follow-up scope from the rendered three-column review:

- Replace the weapon grid host with one full-width row per installed weapon. Preserve the existing
  per-weapon power, target, hold/open fire, reload and fire-control action seams.
- Divide each row into bounded identity/status, fire-control/performance and ammunition regions.
  Add a focused ammunition meter that visualizes loaded rounds against magazine capacity and, when
  active, reload progress. Text remains localized and exact counts remain visible.
- Follow the cargo-row disclosure pattern: row information and passive power state remain visible,
  while power, target, hold/open-fire, reload and fire-control buttons are drawn only while that
  weapon row is hovered. Keep action geometry reserved so information does not jump horizontally.
- Fit the common three-weapon configuration without scrolling at the reviewed high UI scale by
  using a 114-unit row with a 120-unit pitch. Compute list extent without a trailing row gap and
  reserve scrollbar width only for actual overflow; four or more weapons continue to scroll.
- Remove the repeated standalone fire-control heading. Use the center region's three lines for
  fire-control purpose, reload state and reload policy so the density pass does not hide information.
- Keep group-command availability semantics unchanged, but render every emphasized/available
  command with the shared dedicated cyan-blue selection background, border and title text. Remove
  action-specific green/yellow/red selection colors; disabled/no-op commands remain muted.
- Treat a missing automatic ammo loader as a critical Defense metric so both its value and status
  underline use the established red severity color instead of moderate amber.
- Remove the visible east-facing badge from the compact map and return its reserved vertical space
  to the shuttle preview. Preview and mount projection remain internally fixed to `Rot4.East`.
- Apply the approved visual hierarchy inside the existing 114-unit row: identity, fire-control and
  ammunition zones receive aligned baselines and subtle separators; the ammo meter loses its nested
  card frame; the hover action rail begins at the fire-control zone and spans the remaining row.
- Keep `V3DefenseWeaponAmmoMeterDrawer`, `V3DefenseWeaponCardText` and the existing action/power
  drawers as focused collaborators. Do not add improvised target/reload icons when the repository's
  established action asset set provides only settings and power icons.
- Keep the former card drawer compiled but unhosted. Do not fold row drawing, ammunition drawing or
  command dispatch into `V3DefenseSystemPanel`.
- Change the compact weapon map from fixed north to fixed east. Both painted preview and authored
  mount projection use `Rot4.East`; the map still ignores the shuttle's landed rotation and
  `ShuttlePageDrawContext.PreviewRotation`.
- Preserve the top shuttle Gizmos, summary, group-control panel, shield information and bottom
  diagnostics.

Class boundaries:

- `V3DefenseWeaponRowDrawer`: one weapon row's layout, selection and existing action-host geometry.
- `V3DefenseWeaponAmmoMeterDrawer`: magazine/reload meter and localized ammunition text only.
- `V3DefenseSystemPanel`: scrolling row host and no weapon-row internals.
- `V3DefenseWeaponMapProjection` / `V3DefenseWeaponMapPanel`: fixed-east projection and map drawing.

Verification:

- No ordinary Defense caller constructs `V3DefenseWeaponCardDrawer` or mounts
  `V3DefenseSelectedWeaponInfoPanel`/the large overview.
- Meter values clamp only for drawing; exact loaded/capacity/read-model values are not mutated.
- Static audit confirms command drawers are reached only from the row-hover branch; the idle branch
  draws a non-interactive power status and does not construct action targets.
- Three rows require 354 logical height rather than the previous 414. The scroll host resets stale
  scroll state and consumes scrollbar width only when exact content height exceeds its viewport.
- Static audit finds no compact-map call to the east-facing translation badge; the preview uses the
  full inner inset while projection remains east-fixed. Group commands use the shared tinted-button
  path with one `SelectedColor`/primary-border treatment, while disabled rendering remains owned by
  the shared drawer.
- Row height/pitch remain 114/120. Static layout review finds two passive zone dividers, a localized
  compact fire-control purpose line, unboxed ammo heading/type/count/meter/stock rendering and a
  hover-only action rail whose geometry starts at the fire-control region.
- Static metric review confirms `AutoLoaderInstalled == false` maps to `SeverityCritical`; installed
  state remains stable/green and no other Defense metric thresholds are changed.
- Static audit finds `Rot4.East` at the compact preview request and both authored anchor paths, with
  no `context.PreviewRotation` inside compact map classes.
- Release build, content validation and `git diff --check` pass. Manual row readability, meter
  scaling, east-facing hotspot alignment and narrow-window behavior remain required.

#### Milestone 9F: Selected-Shuttle Fire-Control Gizmo

Scope:

- Add one compact compound fire-control Gizmo to a selected modular shuttle. This is a new
  selection-level quick-operation surface and deliberately supersedes only Milestone 9D/9E's
  temporary "top shuttle Gizmos unchanged" constraint; it does not change the Defense page header,
  summary, weapon rows, right column or diagnostics.
- Follow the proven Celestial Arsenal integrated-panel interaction density without copying its
  turret/runtime implementation: provide group open fire, hold fire, shared forced-target
  designation, forced-target clear, explicit fire-control mode selection, fire-control link/
  unlink, reload-all and open-Defense-page actions.
- Derive a new shuttle-owned icon set from the author's Celestial Arsenal source assets. Preserve
  semantic silhouettes, restyle them for the shuttle cyan/white visual language, store them under
  this mod's own texture namespace and leave all source images untouched.
- Read only through a detached `ShuttleWeaponBayReadModel`, refreshed at a bounded cadence while
  the shuttle is selected. Build group action targets only on interaction; ordinary Gizmo drawing
  performs scalar aggregation over the cached detached projection and never reads runtime state,
  cargo holders or backend internals.
- Route every state change through existing weapon commands and the focused group-action seam.
  Mode selection is explicit rather than a blind cycle so mixed weapon states remain legible and
  cannot accidentally pass through offline mode.
- Do not change weapon Defs, authored weapon appearance, save fields, backend selection, reload
  policy, Defense-page layout or shield behavior.
- Layout follow-up after exact Celestial source review: retain the native 150x75 compound-Gizmo
  envelope, but preserve the source panel's visible gutters. The two side columns are equal
  half-height squares; shared targeting fills the center upper region; link/reload/Defense divide a
  fixed center footer. Each icon is normalized onto a transparent canvas matching its slot family,
  aspect-fitted at draw time and framed by the same one-pixel host border. Preserve all actions,
  read cadence and command ownership.

Class boundaries:

- `Gizmo_ShuttleFireControl`: compound layout, tooltip/disabled/active presentation and click
  dispatch only; it owns no weapon truth or command policy.
- `ShuttleFireControlGizmoModelBuilder`: bounded-cadence detached read-model aggregation only.
- `ShuttleFireControlGizmoActionTargetBuilder`: click-time conversion from detached weapon rows to
  existing group command targets only.
- `ShuttleFireControlGizmoTargeter`: one shared RimWorld targeting session and final group-target
  dispatch only.
- `ShuttleFireControlGizmoProvider`: runtime-only composition/caching of the Gizmo and UI ports; it
  does not own persisted state.
- `ShuttleDefenseWeaponGroupUIActions`: remains the click-time multi-command dispatcher and gains
  only forced-target and fire-control-mode group operations.
- `ShuttleControlUIOpener`: gains a focused Defense-page entry point; it remains window-opening
  plumbing and owns no weapon policy.

Verification:

- Static review confirms no Gizmo draw path calls controller/runtime/cargo state and no command
  target is allocated until a click or targeting completion.
- Mixed modes have no false selected state; unavailable automatic/point-defense modes remain
  visibly disabled, while disabled and selected colors are distinct.
- All visible labels/tooltips/disabled reasons are keyed in both supported language files.
- Release build, content validation and `git diff --check` pass. Manual Gizmo scaling, targeting,
  mode-menu, partial group failure and icon-legibility checks remain required.

### Milestone 10: Closeout, Packaging And Release Matrix

Target:

- Update this plan's Progress, Verification, Surprises, Decision Log and Outcome.
- Run build/content/release validation and manual mod matrix.
- Confirm Legacy runtime is absent and optional assemblies are folder-gated/package-safe.

Verification:

- Commands and matrix below.

## Verification Commands

Recorded 2026-08-09 for the HPJ-L01 disappearing-beam correction:

- The live `Player.log` records particle-lance burst starts at ticks 26039/26249 and a completed
  cycle at tick 26813 while the user observed missing beam geometry. This separates firing/runtime
  execution from the transient visual failure.
- RimWorld Odyssey's `Mote_BeamRepeaterLaser` is a short pulse Mote with `fadeInTime=0.1`,
  `solidTime=0.1`, `fadeOutTime=0.1` and no `needsMaintenance`; retaining one instance and calling
  `Maintain()` therefore cannot keep it alive through a sustained burst.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  rebuilds the main, integrations, CE and particle-lance assemblies with 0 warnings and 0 errors.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 177 XML files,
  398 Def-like nodes, 205 texture references, 3475 matching keys per language, 22 required assets
  and all focused source contracts with 0 failures.
- `git diff --check` reports only the repository's existing LF-to-CRLF warnings.
- User-run live closure now passes continuous outer/core beam visibility and save/load while the
  laser is actively attacking. The remaining focused live checks are exact selected-runtime
  invariants, one uninterrupted high-health-target cadence/cooldown cycle, fixed enabled power,
  muzzle placement/rotation, probabilistic impact sparks and target-change/stop cleanup.

Recorded 2026-08-09 for the HPJ-L01 resolved-Comp admission fix:

- The supplied replacement/targeting log shows the old 40mm runtime being removed, followed by
  `Particle Lance selected runtime summary inspected=0`; target assignment therefore failed before
  range/LOS evaluation because no specialized binding/Verb was admitted.
- Source comparison with RimWorld 1.6 `BaseWeaponTurret -> BaseWeapon` proves every resolved hidden
  gun also contains one passive `CompForbiddable` and one passive `CompStyleable` in addition to the
  required `CompEquippable` and shuttle laser-data Comp.
- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  deploys all four assemblies with 0 warnings and 0 errors.
- Full content validation passes 177 XML files, 397 Def-like nodes, 204 texture references, 22
  runtime assets and the strengthened exact resolved-Comp source contract with 0 failures.
- `git diff --check` reports only the repository's existing LF-to-CRLF warnings.

Recorded 2026-08-09 for the HPJ-L01 player-facing copy refresh:

- Full content validation passes 177 XML files, 397 Def-like nodes, both 3475-key language sets,
  204 texture references and 22 runtime assets with 0 failures.
- Focused `git diff --check` for the module Def and both DefInjected files passes cleanly.

Recorded 2026-08-09 for the HPJ-L01 ThingDef identity correction:

- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 177 XML files,
  397 Def-like nodes, 204 texture references, 22 required runtime assets and all focused contracts
  with 0 failures. The identity gate reports zero ThingDef defNames ending in a numerical digit.
- `git diff --check` reports only the repository's existing LF-to-CRLF warnings.
- The supplied Player.log reports the old `CT_Shuttle_Weapon_HPJ_L01` trailing-digit config error,
  while the standalone particle-lance backend registers successfully and no DLL/data-Comp mismatch
  is present. Repository search confirms the invalid live Def/reference and both DefInjected keys
  have been replaced by `CT_Shuttle_Weapon_HPJ_L01Emitter`.

Recorded 2026-08-09 for the HPJ-L01 fidelity cleanup:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations, conditional CE and the base-loaded
  particle-lance assembly deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 177 XML files,
  204 texture references, 3475 matching keys per language, 22 required assets and all source
  contracts with 0 failures.
- Static source gates require fixed `idle/firing=2000/0`, the 112-tick cooldown, XML-authored `0.4`
  impact-Fleck probability, one data Comp, no heat source/compile include, no dead L01 fields and no
  debug module-DefName selector.
- `git diff --check` reports only the repository's existing LF-to-CRLF warnings.
- Live testing must compare the reduced two-Mote beam with the prior four-Mote composition and prove
  fixed enabled power, successful-pulse-only probabilistic sparks, full cadence/cooldown and save/load.

Superseded record from 2026-08-08 for the standalone HPJ-L01 dependency cutover before fidelity cleanup:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations, conditional CE and the base-loaded
  `CeleTech_Shuttle_ParticleLance.dll` deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 177 XML files,
  22 required runtime assets, 204 texture references, 3475 matching keys per language and the
  standalone M6 source/assembly contracts with 0 failures.
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1` passes the 401-file dry
  run and retains the base DLL, module Def, translations and 128x128 icon.
- Reflection-only metadata inspection proves the particle-lance DLL references the main/game
  assemblies but not `TOT_DLL_test`; the main DLL is also `TOT_DLL_test`-neutral.
- The old `1.6/CelestialArsenal` module/DLL load folder is removed. The base Def uses only the
  shuttle weapon research, shuttle-owned data/heat Comps, Core `Beam` damage and sustainer/fleck
  resources plus Odyssey's required `Mote_BeamRepeaterLaser`.
- `git diff --check` reports only the repository's existing LF-to-CRLF warnings.
- Live testing no longer has a Celestial-on prerequisite. It still must prove module visibility,
  resolved muzzle origin, 360-pulse/two-tick cadence, idle-only cooling, 20 kW demand, stop paths
  and idle/active-burst save-load.

Superseded record from 2026-08-08 for the earlier conditional M6-B implementation:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations, conditional CE and the version `0.2.0.0`
  conditional Celestial adapter deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 177 XML files,
  22 required runtime assets, conditional-reference isolation and the expanded M6 source contract
  with 0 failures.
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1` passes the dry run with
  400 files. The manifest retains the conditional Celestial DLL, HPJ-L01 Def and both English and
  Simplified Chinese DefInjected files.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- Static validation proves the original `Verb_Laser_Sustain` still fails closed, only the exact
  shuttle Verb/data/heat shape can return a binding, the main assembly remains `TOT_DLL_test`-
  neutral, the hidden gun owns the sole deep-scribed heat Comp, and no core magazine/reload or cargo
  path participates.
- Separate DevMode actions now report standard Native readiness, original-vs-shuttle sustained-
  laser admission, and selected-shuttle live backend/Verb/target/heat/muzzle/power invariants without
  mutating runtime state.
- All production classes are sealed/static and responsibility-split; the largest compatibility
  class is the required Verse Verb bridge at 279 lines, while factory, admission, host, tick,
  effects, retarget, damage, cast, power/target and no-ammo responsibilities remain separate.
- The HPJ-L01 control icon is now the owned 128x128
  `Textures/Icon/Module/Weapon/ParticleLance.png` asset. Both module identities resolve the same
  local `Icon/Module/Weapon/ParticleLance` path; content validation passes all 201 texture
  references, and the 401-file release dry-run retains the PNG.
- The selected-shuttle runtime report now exposes the exact resolved muzzle draw position plus
  remaining/total pulses, next-pulse delay, last-pulse tick, authored interval and transient beam
  activity. These values are read directly from the active Verb/effects and add no saved diagnostic
  state. Release builds with 0 warnings/errors, and content validation now locks the HPJ-L01
  range/cadence/damage/heat/warmup/cooldown/power/no-ammo values against accidental drift.
- Live Celestial-on testing remains required for resolved-Def admission, exact visual-muzzle beam,
  360-pulse/two-tick cadence, idle-only heat cooling, 20 kW firing demand, stop conditions and
  idle/active-burst save-load. Automated gates do not claim those observations.

Recorded 2026-08-05 for Milestone 6-A exact Native base-Verb admission and typed Celestial gate:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations, conditional CE and conditional Celestial
  assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  22 required runtime assets, 3472 matching keys per language, conditional-reference isolation and
  the M6 source contract with 0 failures.
- `powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1` passes the dry run with
  395 files and retains `1.6/CelestialArsenal/Assemblies/CeleTech_Shuttle_CelestialArsenal.dll`.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- Static validation proves the main assembly does not reference `TOT_DLL_test`; the conditional
  assembly references both the main and Celestial assemblies; exact base `Verb_Shoot` replacement
  does not rewrite shared `VerbProperties`; and the typed sustain factory cannot return a binding
  or a `Supported` report.
- Live Celestial-on/off and CE-on/off cold-load reports plus the two new DevMode definition actions
  remain required. No sustained-laser firing acceptance is claimed by this slice.

Recorded 2026-08-04 for Milestone 3-A shadow Native source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 runtime assets, 3472 matching keys per language and the new Native shadow-source contract with
  0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- Static validation proves the registered Native factory always returns `NotApplicable`, exposes no
  binding, ticks exactly one `VerbTracker`, and keeps fire free of magazine/reload/cargo mutation.
- The supplied fresh non-CE RimWorld report closes the definition-readiness gate: both
  `CT_Shuttle_Module_6mmPointDefense` and `CT_Shuttle_Module_40mmCIWS` resolve their authored guns as
  `ready=True`, `support=Supported`, `reason=native-definition-ready`; the summary is exactly
  `inspected=2 ready=2 productionSelection=false`.
- The supplied non-CE `WeaponBaseline` report verifies exact first-cycle timing/count/reservation for
  6mm (`1`, `12`, `33`, `12`) and both 40mm modules (`3`, `8`, `49`, `8`). It also contains one
  Legacy cross-map target warning and a corresponding 7/12 interrupted 6mm cycle; the final three
  starts have no completion records, so repeated-cycle and save/load verification remain open.
- The follow-up non-CE report repeats the exact complete-cycle result for 6mm and both 40mm modules.
  Repeated cadence is accepted; its later cross-map warning corresponds to a separate 9/12 interrupted
  6mm cycle. Focused idle/active-cycle save/load comparison remains the only pre-M3-B live gate.
- The supplied before-save/after-load Defense screenshots retain exact magazine counts and hold-fire
  state for all three weapons. After reopening fire, `WeaponBaseline` records exact complete cycles
  for both weapon families with no load/rebind error. Idle save/load is accepted; only active-cycle
  save/load remains before M3-B.
- The first active-cycle capture records `start loaded=264->256`, retains `256/280` across load and
  reports no load/rebind error. Only one post-load game tick ran before hold fire stopped the Legacy
  pipeline ahead of `VerbTracker`; absence of `complete` is therefore inconclusive. Reload the same
  save with fire open and retain the first post-load completion/start ordering.
- The rerun closes active-cycle persistence: the saved burst first emits `complete` with seven
  remaining observed shots and `loaded=256`; the next `start` occurs 21 ticks later and alone reserves
  `256->248`, then completes 8/8 over 49 ticks. No load/rebind error appears. The complete non-CE
  cadence/idle-save/active-save baseline is accepted and M3-B may begin.

Recorded 2026-08-04 for Milestone 3-B production Native source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and the production Native source
  contract with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- Static source checks prove the Native factory can return a real complete binding; Native enters the
  shared cycle policy through its own host and reservation boundary; its fire facet contains no ammo,
  reload or cargo mutation; its host contains exactly one `VerbTracker.VerbsTick()` call and no full
  Thing/Comp tick.
- The supplied non-CE production report resolves both authored weapon definitions as Native with
  `ready=True`, `selected=native` and summary `nativeSelected=2 productionSelection=True`. All three
  installed weapon records report `cached=native`, `legacyRuntimeActive=False` and
  `cutoverInvariant=True` while the core-magazine authority token remains `legacy` as designed.
- Production cadence evidence includes exact 6mm `1/12/33/12` and 40mm `3/8/49/8`
  acquisition/projectile/duration/reservation results. The captured cross-map interruptions are
  retained as interruption evidence rather than cadence failures. The user subsequently confirmed
  the remaining uninterrupted 40mm repetition plus the documented idle full-restart and active-
  burst save/load ordering checks. Counts remain exact, the deserialized reserved burst completes
  before a later reservation, and no Native rebind/double-execution error was observed. Milestone 3
  is accepted.

Recorded 2026-08-04 for Milestone 4-C1 neutral supply/transfer source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and the new ammo-supply/transfer
  source contract with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- Static audit finds no obsolete weapon-aware ammo-source type. Cargo, logistics and Pawn adapters
  accept only `ThingDef`; adapter construction is isolated in the stateless resolver; paired source/
  magazine mutation is isolated in the transfer committer; and the reload service no longer imports
  the cargo broker or constructs concrete supplies.
- No Scribe label, runtime save version, Def, UI command/read-model contract, CE magazine path,
  holder or launch behavior changed. Focused live cargo/Pawn empty/partial/full conservation remains
  part of final Milestone 4 acceptance rather than being claimed from static validation.

Recorded 2026-08-04 for Milestone 4-C2 focused core magazine source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and all CE/Native/M4-C1/M4-C2 source
  contracts with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- `CoreMagazineDriver` is 169 lines and `ShuttleWeaponAmmoDefinitionCatalog` is 101 lines. The
  source contract caps them at 220/160 lines respectively and rejects cargo/supply/reload-request/
  runtime-context dependencies from the magazine driver plus all runtime mutation from the catalog.
- `ShuttleWeaponReloadService` is reduced from 1260 to 1091 lines. It no longer exposes or
  implements extension lookup, ammo-state initialization, selection, fire readiness, fire-cycle
  reservation/refund or ammo-option enumeration, and contains no direct loaded-round mutation.
- No save label/version, Def/balance, UI contract, CE live-magazine, cargo broker, holder or launch
  behavior changed. Existing accepted cadence/save evidence remains the behavior baseline; focused
  cargo/Pawn conservation remains the parent Milestone 4 live gate.

Recorded 2026-08-04 for Milestone 4-C3 pure reload policy source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and all CE/Native/M4-C1/M4-C2/M4-C3
  source contracts with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- `ShuttleWeaponReloadPolicy` is 206 lines under a 220-line source cap. The source gate strips
  comments before rejecting runtime-state/context, magazine, supply/cargo, Pawn/Job, backend,
  target/fire, Scribe, collection and mutation dependencies.
- The two old scattered policy files are absent. Core/Native reload coordination, CE cargo/Pawn
  continuation and reload diagnostics call the consolidated pure policy; the old service no longer
  contains its former manual-failure, automatic-kind, retry-delay or completion-kind rule methods.
- `ShuttleWeaponReloadService` is reduced from 1091 to 1051 lines. It still applies returned actions
  and therefore remains temporary coordinator debt; no coordinator/Job ownership is claimed here.
- No save label/version, Def/balance, UI contract, CE magazine, cargo, holder or launch behavior
  changed. Existing accepted live evidence remains the baseline.

Recorded 2026-08-04 for Milestone 4-C4 reload request/progress coordinator source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and all CE/Native/M4-C1 through M4-C4
  source contracts with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- `ShuttleWeaponReloadCoordinator` is 249 physical lines under a 260-line source cap. Its source gate
  rejects weapon/module Defs, runtime context, magazine/power/supply/cargo, Pawn/Job, backend,
  target/fire, UI/Scribe/collection and service-construction dependencies.
- Request priority/application, cancellation, inferred-kind persistence, automatic executor claim,
  admitted work progress and failure/retry state application route through the coordinator. The core
  ammo command driver contains no `ShuttleWeaponReloadService` dependency; Native and Legacy roots
  share one coordinator instance with their temporary reload service.
- `ShuttleWeaponReloadService` is reduced from 1051 to 942 physical lines. Completion/resource
  orchestration and manual Pawn Job execution remain deliberately outside this coordinator and are
  later M4 slices; no save label/version, Def/balance, CE magazine, cargo, holder, launch or UI
  contract changed.

Recorded 2026-08-04 for Milestone 4-C5 core reload completion transaction source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and all CE/Native/M4-C1 through M4-C5
  source contracts with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- `ShuttleWeaponReloadCompletionTransaction` is 143 physical lines under a 190-line source cap, and
  its detached result is 113 lines under a 130-line cap. Gates reject runtime context, power,
  request/retry policy, supply resolution/concrete cargo adapters, Pawn/Job, backend, firing/UI,
  telemetry, persistence, CE and collection dependencies.
- Automatic-loader and core Pawn completion now share the same quote/exact-commit/terminal-state
  transaction. The old service contains no transfer-committer call and no direct `FinishReload` or
  `FailReload`; retry, partial continuation, profiling and baseline recording remain outside.
- `ShuttleWeaponReloadService` is reduced from 942 to 834 physical lines. CE retains its independent
  live-magazine transaction authority. No save label/version, Def/balance, cargo ownership, holder,
  launch or UI contract changed.

Recorded 2026-08-04 for Milestone 4-C6 final reload-service decomposition source:

- `dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU`
  passes with 0 warnings and 0 errors; main, integrations and conditional CE assemblies deploy after
  the old service file and compile include are removed.
- `powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1` passes 172 XML files,
  21 required runtime assets, 3472 matching keys per language and all CE/Native/M4-C1 through M4-C6
  source contracts with 0 failures.
- `git diff --check` passes with only the repository's existing LF-to-CRLF warnings.
- The old source/include has been deleted and `Source/**/*.cs` contains zero
  `ShuttleWeaponReloadService` references. Its final 834 lines are not retained as a wrapper or
  renamed aggregate.
- The replacements are sealed and capped: loader availability 47 lines, automatic eligibility 116,
  automatic executor 179, request processor 222, completion aftermath 212 and manual handler 177.
  Tick/Burst, manual and read adapters depend only on their matching narrow facets.
- Terminal `FinishReload`/`FailReload` and the exact paired supply/magazine commit remain isolated in
  the 143-line completion transaction/committer boundary. CE retains independent live-magazine
  ownership. No save label/version, Def/balance, cargo ownership, holder, launch, targeting, firing
  or UI contract changed.

Recorded 2026-08-01 for the Milestone 0 baseline and Milestone 1A implementation:

- Release compilation: main project passed with `BuildCeleTechShuttleIntegrations=false`, 0 warnings/0 errors; Integrations passed separately with isolated `obj\Validation`, 0 warnings/0 errors. The normal combined command also passed once after Milestone 2A, but later retries repeatedly found the old Integrations `obj\Release` DLL/cache held by an external process. Directory/file ACLs allow modification and shutting down the .NET build servers did not release that external handle.
- Content validation: passed; 168 XML files, 19 required runtime assets and 3397 keys in each supported language validated, 0 failures.
- Whitespace audit: passed; only Git's existing LF-to-CRLF conversion warnings were printed.
- Static dependency audit: `ShuttleWeaponRuntimeSystem` has no direct binder/burst/reload/tick-pipeline dependency. Binder/burst/tick composition is under `Backends/Legacy`; the two expected non-Legacy reload callers remain `ShuttleRuntimeWeaponCommandService` and `ShuttleWeaponBayReadModelBuilder` for Milestone 4.
- Engagement audit: manual command, forced-target continuation and automatic acquisition all reach `ShuttleWeaponEngagementEvaluator`; final burst commit retains the same base target validator as a safety recheck. Target identity, ballistic geometry, automatic radius and selection classes are each 114-180 lines.
- Manual RimWorld cadence/save/mod-matrix checks: not run yet; they remain a gate before Milestone 3 and final closeout.

Recorded 2026-08-01 for Milestone 4A:

- Combined Release build passed with 0 warnings and 0 errors; both
  `CeleTech_Shuttle.dll` and `CeleTech_Shuttle_Integrations.dll` were produced.
- Content validation passed: 168 XML files, 19 required runtime assets and 3397 keyed entries in
  each supported language, with 0 failures.
- `git diff --check` passed; output contained only the repository's existing LF-to-CRLF working
  copy warnings.
- Static ordering audit confirms `GetOrCreateAmmoState`, manual-claim reconciliation,
  `TickReload` and request processing precede `IsFireControlHardStopped` in both profiled and
  non-profiled tick paths.
- Static ownership audit confirms automatic request processing rejects Pawn ownership and manual
  claim/complete/release uses exact Pawn Thing ID plus Job load ID.
- Manual RimWorld checks are not run in this environment and remain required before Milestone 4A
  can be considered game-tested.

Recorded 2026-08-01 for Milestone 9A:

- Combined Release build passed with 0 warnings and 0 errors; both shuttle assemblies were
  produced.
- Content validation passed: 168 XML files, 19 required runtime assets and 3408 keyed entries in
  each supported language, with 0 failures.
- `git diff --check` passed; output contained only the repository's existing LF-to-CRLF working
  copy warnings.
- Static review confirms the shared header, summary, body column widths, shield panel and bottom
  diagnostics were not changed. No all-weapon command was added.
- Module slot binding scans detached lists without LINQ or per-frame dictionaries. Weapon action
  targets are created only while an action is hovered for its exact tooltip/availability or when
  the player clicks an action.
- RimWorld visual, scrolling, targeting and command interaction checks were not run in this
  environment and remain the manual gate for Milestone 9A.

Recorded 2026-08-01 for Milestone 9B:

- Combined Release build passed with 0 warnings and 0 errors.
- `git diff --check` passed with only the repository's existing LF-to-CRLF working-copy warnings.
- Static call-site audit finds no `.DrawOverview(` caller under `Source/UI`. The retained
  `PaintPreviewProvider.TryGetPreview` call exists only inside the now-unhosted overview method.
- The weapon panel receives the full left-center body width and computes one to three columns with
  scalar arithmetic. The right panel stack and bottom diagnostic geometry are unchanged.
- RimWorld UI-scale, card readability and scroll interaction checks remain manual.

Recorded 2026-08-01 for Milestone 9E:

- Combined Release build passed with 0 warnings and 0 errors; both shuttle assemblies were
  produced.
- Content validation passed: 168 XML files, 19 required runtime assets and 3444 keyed entries in
  each supported language, with 0 failures.
- `git diff --check` passed; output contained only the repository's existing LF-to-CRLF working
  copy warnings.
- Static call-site review confirms the active weapon list hosts `V3DefenseWeaponRowDrawer`, the
  compact map requests and projects only `Rot4.East`, and the retired card/overview classes remain
  compiled but unhosted.
- Weapon-row command and power-toggle drawers are reached only while the row is hovered. The idle
  path retains localized status/ammunition text plus a non-interactive power indicator.
- The common three-row content extent is 354 logical units and does not include a trailing pitch.
  Scrollbar width is conditional on overflow, and the repeated fire-control label is absent.
- RimWorld visual scaling, east-facing mount alignment, list scrolling and weapon-action checks
  remain manual.

Recorded 2026-08-01 for Milestone 9F:

- Combined Release build passed with 0 warnings and 0 errors; both shuttle assemblies were
  produced.
- Content validation passed: 168 XML files, 19 required runtime assets, 201 texture references and
  3453 keyed entries in each supported language, with 0 failures.
- `git diff --check` passed; output contained only the repository's existing LF-to-CRLF working
  copy warnings.
- Static ownership review confirms the selected-shuttle Gizmo reads only the detached weapon-bay
  port at a maximum once per 60 game ticks while selected. Command targets are constructed only
  after a click or after shared targeting completes.
- The initial compound drawing class was split before handoff. Layout/action placement, button
  chrome/aspect fitting, click orchestration, targeting, aggregation, target construction, icon
  resolution and host composition remain separate focused 32-211 line classes.
- Layout follow-up keeps Celestial's native 150x75 envelope while adding fixed gutters between all
  button blocks. Square, wide-target and mini-footer icons use separate transparent canvas ratios;
  the draw helper aspect-fits those canvases and gives every slot the same one-pixel border. The
  Defense shortcut has a dedicated frameless icon instead of reusing the framed shield-module art.
- RimWorld Gizmo scaling, targeter acceptance, mixed-mode display, partial group result and final
  icon legibility checks remain manual.

Recorded 2026-08-01 for the early Milestone 2C CE compile gate:

- Located the installed `CETeam.CombatExtended` workshop item `2890901044`; its Mod metadata version
  is `16.7.3.0`. The CLR assembly/file version is `0.0.0.0`, so it is not a sufficient compatibility key.
- Added a compile-only, non-packaged project under
  `Source/Compatibility/CombatExtended/Feasibility`. Its Release build passes with 0 warnings and
  0 errors against the installed `CombatExtended.dll`.
- Reference inspection confirms `CeleTech_Shuttle.dll` has no `CombatExtended` assembly reference,
  while the feasibility DLL does. The feasibility DLL remains under the ignored Source `bin` tree
  and is absent from every RimWorld load folder.
- Typed compile and installed-assembly IL inspection prove the fire, magazine, mode and save member
  shapes recorded in `Docs/Weapon/CEWeaponTypedFeasibility.md`. They also prove CE's own Verb owns
  shot consumption and its standard reload entry points are Pawn/turret oriented.
- Exact muzzle-cell parity, one tick owner, non-Pawn hidden-caster execution and save/load behavior
  remain runtime gates; the production CE backend is not registered.

Recorded 2026-08-01 for the Milestone 0 observation aid:

- Added a focused, dev-gated cycle recorder plus a runtime-only last-projectile tick on the existing
  shuttle muzzle Verb. It observes target acquisition, cast start/result, cast completion, cooldown
  and core loaded-ammo delta without owning or changing any gameplay decision.
- The recorder is gated by the existing detailed-performance setting and uses weak state keys; the
  ordinary path performs only the existing settings predicate and creates no sample.
- Combined Release build passes with 0 warnings and 0 errors. Content validation passes with 168
  XML files, 19 required assets, 201 texture references and 3453 keyed entries in both languages.
  `git diff --check` passes with only existing line-ending conversion warnings.

Recorded 2026-08-01 for the Milestone 0 Celestial compatibility inventory:

- Added `Docs/Weapon/CelestialWeaponCompatibilityInventory.md` after reading the resolved weapon
  Def shapes, Celestial Verb/Comp implementations and Celestial CE patches.
- Plain `Verb_Shoot` guns are Native candidates only after a resolved Verb/Comp lifecycle audit.
  Switch fire, secondary property swapping, sustained/instant lasers and rockets require focused
  typed adapters. Multi-target remains rejected until its per-projectile consumption semantics are
  defined; world fire remains outside the map weapon backend.
- CE-patched guns resolve to CE Verb/ammo/mode ownership and cannot fall through to Native. The
  inventory starts no shield work and does not register a production Celestial or CE backend.

Recorded 2026-08-01 for the 6mm manual-reload routing hotfix:

- The supplied runtime profile recorded one `Manual` request, zero active Pawn reload Jobs and
  `AmmoLoaderUnavailable` as the only blocker. It recorded no empty source or incompatible-ammo
  failure, so the request was being presented through the wrong executor path.
- The Pawn reload WorkGiver now belongs to `Hauling` rather than `Crafting`. A manual request without
  an enabled automatic loader remains available to the Pawn route and no longer stores the missing
  automatic loader as its blocker. Automatic reload/top-off still requires the loader.

Recorded 2026-08-02 for the existing-weapon burst hotfix and authorized 6mm projectile logistics:

- The supplied live capture showed 6mm starts at ticks `24917/24923/24929/24935/24941/24947`, one
  immediate completion per accepted cast and loaded-ammo deltas of 12. Reference-source inspection
  confirmed that the custom `Verb_LaunchProjectile` subclass executed one shot despite the raw
  XML `burstShotCount=12` diagnostic.
- `Verb_ShuttleMuzzleShoot` now overrides only `ShotsPerBurst` with the exact `Verb_Shoot`
  `BurstShotCount` contract. Its shuttle muzzle, target, projectile and soft-CE launch code is
  unchanged. The dev recorder also reports `observedShotCount` at completion.
- `CT_ShuttleAmmo_6mmAP` now represents a casing-free electromagnetic projectile at `0.006 kg`
  and `0.15` market value per round in both matching Def types. A full 1000-round magazine is
  therefore 6 kg and 150 market value. Damage, penetration and player combat tuning are unchanged.
- Combined Release build passes with 0 warnings and 0 errors. Content validation passes with 168
  XML files, 19 required assets, 201 texture references and 3453 keyed entries in both languages.

Recorded 2026-08-02 for loaded-ammunition replacement/removal refunds:

- Static ownership review confirms the weapon runtime contributes only a detached selected-ammo
  `ThingDef`/loaded-count quote. It does not clear the magazine, create Things, place refunds, or
  access cargo. Assembly replacement/removal retains transaction ownership and existing retry paths.
- Replacement appends the quote before executing `ReplaceModuleCommand`; removal creates the ammo
  stacks in its durable pending-refund holder before deleting the module runtime record. Reload-Pawn
  carried ammunition is excluded because it has not committed to `LoadedAmmoCount`.
- Combined Release build passes with 0 warnings and 0 errors. Content validation passes with 168
  XML files, 19 required assets, 201 texture references and 3454 keyed entries in both languages.
  `git diff --check` reports only existing LF-to-CRLF conversion warnings. Live 6mm/40mm replacement,
  ordinary removal, save/load refund-pending and full-cargo fallback checks remain manual.

Recorded 2026-08-02 for Milestone 4B-H4:

- The supplied live sequence proves the replacement-created 6mm instance was valid but Reload All
  skipped it while `RequiredForFire` was active. The automatic trip loaded `0 -> 75/1000`; a later
  Manual command then retained every partial continuation through `1000/1000`.
- Request priority is isolated in a focused pure policy. Reflection against the produced Release DLL
  passes eight priority/continuation assertions: Manual cannot be downgraded, RequiredForFire cannot
  be downgraded by AutoTopOff, and both lower kinds can be promoted.
- A second Release-DLL state matrix passes twelve assertions across Pawn and automatic-loader
  ownership. Promotion preserves the original active request and executor, retains pending Manual,
  survives state sanitization, releases the Pawn snapshot with its exact claim, and resolves Manual
  as the next completion intent.
- The combined Release build passes with 0 warnings and 0 errors. Content validation passes with 168
  XML files, 19 required assets, 201 texture references and 3454 keyed entries in both languages.
- Static review confirms promotion changes only the pending request. Pawn claim and automatic-loader
  start each snapshot the active request; executor, Pawn/job identity, source quote and committed
  ammunition remain untouched until the existing completion boundary. `git diff --check` passes with
  line-ending conversion warnings only.
- Live automatic-loader/Pawn mid-trip promotion, cancellation, save/load and mixed 6mm/40mm Reload
  All checks remain the manual gate.

Run at each source milestone as appropriate:

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
dotnet build Source\Compatibility\CombatExtended\Feasibility\CT_Shuttle_WeaponCE_Feasibility.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

For optional CE/TOT projects, add their exact build commands to this section before implementation.

Closeout/internal release:

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

Required static audits:

```powershell
rg -n "LegacyWeaponBackend|ShuttleWeaponTickPipeline|ShuttleWeaponVerbBinder|ShuttleWeaponBurstExecutor|ShuttleWeaponReloadService" Source
```

```powershell
rg -n "CombatExtended|TOT_DLL_test" Source -g "*.cs"
```

All remaining external-type references must be inside conditionally built compat projects or deliberate reflection-free metadata comments/tests.

## Manual Test Matrix

### Existing Weapon Design Regression

- 6mm and 40mm labels, icons, installed visuals and mount masks unchanged.
- Range, first-shot delay, burst count, burst duration, next-ready delay and power draw compared with Milestone 0 baseline.
- Projectile, damage, impact effect, sound and visible muzzle unchanged.
- Existing ammo Def, capacity, ammo-per-cycle and reload time unchanged.

### Fire Control

- Manual Thing target: valid hostile, neutral, friendly, downed and destroyed target.
- Manual cell target for allowed/disallowed roles.
- Range minimum/maximum, LOS, fog and thick-roof rejection.
- Clear forced target, hold fire, Offline, ManualOnly, AutoDefense and PointDefense.
- Radar present/absent and fallback automatic range.
- Target becomes invalid after command: explicit reason appears; no silent behavior.

### Ammo And Reload

- Empty cargo, exact amount, partial amount and more than one magazine.
- Required-for-fire reload and automatic top-off.
- Auto loader enabled/disabled/unpowered.
- Logistics feed present/absent.
- Pawn manual reload claim, cancel, interruption, completion and competing Pawn.
- Ammo selection allowed/disallowed and selection while magazine/reload is non-empty.
- Save/load idle, mid-reload, after partial reload and immediately after completion.
- Module disable/remove request during reload follows an explicit non-lossy policy.
- Cargo load/unload and cargo mass remain stable after ammo operations.
- Launch attempt with idle/reloading weapon preserves the existing documented launch policy and loses no ammo.

### Backend/Lifecycle

- Unsupported Verb/Comp reports one stable reason and does not tick/fire partially.
- Standard native gun rebind after save/load.
- Sustain laser heat rises, blocks as designed, cools and restores after load.
- Channel/mode choice survives load without depending on Verb index.
- Gun/mode change does not resurrect stale Legacy ammo state.

### Mod Matrix

- Base mod only.
- Base + Celestial Arsenal.
- Base + CE.
- Base + Celestial Arsenal + CE.
- Save created without CE loaded with CE, and CE save loaded without CE: fail-closed behavior documented; no module/topology deletion.
- Optional compat DLL/API mismatch: one clear diagnostic, no red-error loop.

### Performance

- One, two and ten installed weapons while idle.
- Active automatic acquisition with many pawns/buildings/projectiles.
- Defense page open/closed.
- No per-tick Def scan, backend registration, reflection lookup, translated-string construction or cargo enumeration on fast paths.

This plan touches ammo consumption through the existing cargo broker but does not redesign cargo holder/launch transactions. Cargo smoke coverage above is mandatory; the full holder-transfer matrix is not required unless implementation introduces a new ThingOwner/staging holder or changes launch handoff. If that occurs, stop and add the full holder/cargo/launch matrix before editing that path.

Recorded 2026-08-02 for the Milestone 2C-B development-only CE runtime probe:

- Added `Source/Compatibility/CombatExtended/RuntimeProbe` as a separate typed CE project. The
  default build remains under ignored `Source/bin`; `DeployRuntimeProbe=true` explicitly copies one
  ignored DLL into the CE-gated load folder for a local DevMode run.
- RimWorld preserves `LoadFolders.xml` order while loading a mod's assemblies, so the CE-gated
  folder is visited before the root. The probe therefore references only `Assembly-CSharp`, CE and
  framework assemblies; it does not reference or reflect the main shuttle DLL. The tester selects
  the spawned shuttle host through the map targeter.
- Candidate discovery, hidden-gun creation, typed binding, save snapshot, bounded session runner,
  report writer and debug entry points are separate focused classes. The runner has one
  `VerbTracker.VerbsTick()` call, no direct `VerbTickCE()` call, no backend registration and no
  cargo/reload path.
- The locally deployed DLL is ignored by Git. Release manifest construction and release-content
  contamination rules both reject its exact path; a dry-run manifest produced with the DLL present
  contains no runtime-probe entry.
- Main Release build and runtime-probe Release/deploy builds pass with 0 warnings and 0 errors.
  Content validation passes with 168 XML files, 19 required assets and 3454 matching keyed entries.
  `git diff --check` passes with line-ending warnings only. The first CE-enabled fire/save-load run
  and exact muzzle-source experiment remain manual; no production CE backend is registered.
- The first CE-enabled run used `QBZoneooneXuanMing_Elite` with a 24-round magazine. CE accepted the
  shuttle-bound `SingleFire` cast, completed it synchronously with one callback and changed its own
  magazine exactly once from 24 to 23. The same call emitted CE's hard `tried reducing its ammo
  count without a wielder` error; the report confirmed `isEquippedGun=False`, `holder=null` and
  `turret=null`. This runtime-rejects the unadapted stock owner shape. `trackerTicks=0` is expected
  for this synchronous single shot and leaves multi-tick lifecycle proof pending; no post-load
  record was supplied, so persistence also remains pending.
- The subsequent `test1` save/load produced `phase=post-load` with `loaded=23`, the same selected
  `Ammo_CMC_20x220mmSmart_Regular`, `SingleFire`, `Snapshot`, `callbacks=1` and
  `savedSnapshotMatches=True`. Loading did not fire again, decrement again or add a callback. This
  closes only post-shot idle deep-scribe persistence; active-burst and reload-staging persistence
  remain open.
- Source audit of the exact CE 16.7.3.0 `CompAmmoUser` shows that shot ownership is a concrete
  Pawn-or-`Building_Turret` test. Its last-round out-of-ammo branch needs owner map/position context
  but does not require that owner to become the Verb caster. The next development probe therefore
  uses an unspawned typed turret token held under the selected shuttle's map context. It neither
  spawns a ghost building nor owns targeting, firing, reload or magazine state; the real shuttle
  remains the Verb caster, and the token throws if CE calls `OrderAttack` unexpectedly.
- Added a separate `CE owner-token last-round probe...` action while retaining the stock-owner
  baseline. The new scenario starts CE's magazine at one round and records token attachment/context,
  the zero-round result and callback count. The supplied XuanMing run completed synchronously with
  `ownerAttached=True`, `ownerContext=True`, `initialLoaded=1`, `loaded=0`, `callbacks=1` and no
  earlier no-wielder error or token exception. This accepts only the last-round owner/context seam.
- Added a third `CE owner-token burst probe...` scenario. It fails closed unless the selected CE
  weapon exposes `BurstFire`, keeps the same owner token, fills CE's authoritative magazine, and
  reports requested mode, CE `ShotsPerBurst`, exact magazine delta, tracker ticks and callbacks.
  `QBZoneooneXuanMing_Elite` authors a two-shot BurstFire sequence with ten ticks between shots, so
  the expected completion is 24 -> 22 over ten tracker ticks with one callback. The supplied run
  matched exactly: first shot synchronously at `trackerTicks=0`, completion at `trackerTicks=10`,
  `consumed=2`, `callbacks=1`, with owner attachment/context true throughout and no reported owner
  or token error.
- Verse source confirms that `Verb.ExposeData()` persists `state`, current target/destination,
  `burstShotsLeft` and `ticksToNextBurstShot`, while `VerbTracker` deep-scribes its Verbs. Added a
  held-burst save/load scenario that fires the first shot and then withholds tracker ticks without
  rewriting CE state. A separate resume action validates that the loaded Verb is still publicly
  `Bursting` before permitting ticks. Snapshot comparison now also includes public Verb state.
- The first held-burst load preserved CE's own state exactly (`loaded=23`, `consumed=1`,
  `verbState=Bursting`, `verbBursting=True`, `savedSnapshotMatches=True`) but the development probe
  attempted owner rebinding inside `PostLoadInit` before the shuttle host became spawned. That
  transient failure incorrectly changed the loaded session from active to inactive. Rebinding now
  occurs on game ticks with a 60-attempt bound; pending attempts never tick the Verb or rewrite the
  loaded active state, and terminal failure has its own report phase.
- The corrected held-burst load passes the deferred-rebind checkpoint: `active=True`, `loaded=23`,
  `consumed=1`, `trackerTicks=0`, `callbacks=0`, `verbState=Bursting`, `verbBursting=True`,
  `ownerAttached=True`, `ownerContext=True` and `savedSnapshotMatches=True`, with no rebind failure
  or no-wielder error. Explicit resume then completes at `trackerTicks=10` with `loaded=22`,
  `consumed=2`, `callbacks=1`, `verbState=Idle` and `verbBursting=False`, closing the active-burst
  persistence checkpoint without duplicate consumption or callback.
- After the delayed-rebind correction, the development probe and combined Release projects both
  compile with 0 warnings/0 errors. Content validation passes with 168 XML files, 201 texture
  references, 19 required runtime assets, 3454 matching English/Chinese keyed entries and 0
  failures. The dry-run release manifest contains no runtime-probe project or DLL, and
  `git diff --check` reports line-ending conversion warnings only.
- Exact CE 16.7.3 reload-source audit rejects `CompAmmoUser.LoadAmmo()` as the shuttle transaction
  boundary: it owns source-Thing destruction and calls CE turret reload state. CE's own
  `Building_AutoloaderCE.ReloadFinalize()` proves a narrower direct magazine-count transfer. The
  development probe now has a separate persisted reload session, scalar source grant, staging/
  cancellation service, exact magazine committer with rollback verification and detached report
  writer. It never calls CE reload entry points and does not touch real shuttle cargo.
- The expanded runtime probe compiles and deploys with 0 warnings/0 errors. The combined Release
  build also passes with 0 warnings/0 errors; content validation passes with 168 XML files, 201
  texture references, 19 required runtime assets, 3454 matching English/Chinese keyed entries and
  0 failures. The 391-file dry-run release manifest contains no probe file. Static source audit finds
  no CE reload-entry/Job call, and `git diff --check` reports line-ending conversion warnings only.
- The supplied XuanMing reload run completes the detached CE-side matrix. Save/load restored
  `requested=24`, `staged=8`, `loaded=0` with `savedSnapshotMatches=True`; injected failure restored
  the CE magazine to 0 and retained all 8 staged rounds; cancellation reported all 8 rounds; partial
  and final commits produced exact `0 -> 8 -> 24` magazine changes. Owner attachment/context stayed
  true. Every record retained `ceReloadEntryPointInvoked=False` and `pawnReloadJobCreated=False`,
  with no no-wielder warning, CE reload Job, duplicate commit, overfill or staged-count drift.
- This evidence-review step changes documentation only. No source build was rerun; the preceding
  implementation build remains the source validation result. `git diff --check` passes with the
  repository's line-ending conversion warnings only.
- The development-only muzzle probe is implemented as a third, non-scribed session. It accepts a
  manually selected exact map-space source, replaces only an exact stock `Verb_ShootCE` instance in
  the transient hidden gun, redirects CE shoot-line and projectile-source geometry, preserves CE's
  own multi-barrel offset, and records the actual public `ProjectileCE.origin` after launch. Verb
  installation, source/observation data, geometry, lifecycle, reporting and DevMode selection are
  separate 35-207 line classes; the delegating GameComponent remains below 300 lines.
- Exact CE source review also closes the `drawPos` assumption: `Verb_ShootCE.OnCastSuccessful()`
  uses it for ordinary casing placement only when `ShooterPawn != null`. The probe therefore renders
  one development flash at the selected source and reports the expected
  `stockDrawPosEligible=False`; it does not impersonate a Pawn or copy CE's shot implementation.
- Runtime-probe build/deploy and the combined Release build pass with 0 warnings/0 errors. Content
  validation passes with 168 XML files, 201 texture references, 19 required assets and 3454
  matching English/Chinese keyed entries. The 391-file dry-run manifest contains zero runtime-probe
  entries, the main assembly has zero `CombatExtended` references, and `git diff --check` reports
  only repository line-ending warnings. The authored rotation/mount RimWorld matrix remains manual.
- After the first muzzle log exposed an invalid remote source, the bounded/previewed selector's
  runtime-probe Release deployment passes with 0 warnings/0 errors and the deployed DLL SHA-256
  matches its build output. Content validation remains at 0 failures, the 391-file dry-run manifest
  contains no runtime-probe entry, and `git diff --check` reports line-ending warnings only. The
  main assembly was not rebuilt because this correction touches only the development probe and
  documentation; the corrected RimWorld muzzle matrix remains pending.
- Milestone 2C-E implementation is complete: the main assembly exposes a friend-only read port over
  the existing resolver, and a separate CE action chooses an installed source module plus target
  without a manual muzzle click. Main and probe Release builds pass with 0 warnings/0 errors. A cold
  type-load discovered all 55 probe types with `CeleTech_Shuttle` absent before and after
  `GetTypes()`; loading main afterwards allowed the adapter method body to bind and return its
  expected null-host rejection. Main reference audit retains zero CE dependencies, content
  validation passes with 0 failures, the 391-file dry-run manifest contains no probe entry and
  `git diff --check` reports line-ending warnings only. The live three-mount/four-rotation matrix
  remains pending.
- The first two East-facing records prove the existing resolver geometry and exact projectile
  origin for installed 40mm slots 1 and 2, but slot 3 exposed that CE's internal cover ray still
  began at the integer muzzle-cell center. The probe now injects only the exact resolver X/Z into
  CE's protected collision check, retains CE's shot height and obstruction policy, and reports the
  before/applied ray coordinates. Previous cells are retained as partial evidence but reopened;
  the full twelve-cell matrix remains pending under the strengthened criterion.
- The fractional collision-ray correction's runtime-probe Release/deployment build passes with
  0 warnings/0 errors, and its built/deployed SHA-256 values both equal
  `2371860AC01D050E2C44B0248CE7FFDE4E68BF889880122AA8EF3C84A40A02BA`. Content validation passes
  with 0 failures, the 391-file dry-run manifest has zero probe entries, and `git diff --check`
  reports line-ending warnings only. The main assembly was not rebuilt because only the ignored
  development probe and documentation changed; the strengthened live matrix remains pending.
- The post-correction East/slot-3 rerun still rejects both XuanMing and `QBUS85XWJ` after recording
  exact fractional collision-ray injection. Both attempts stop before target shift/projectile spawn,
  preserve the full CE magazine and retain valid owner context. A focused read-only line tracer is
  now built and deployed to identify CE's selected Pawn/cover Thing per occupied line cell; its
  built/deployed SHA-256 values both equal
  `A4D8845EA3AC6B11319FE54B93E476157A385493D8D90E9C205DCAEEBCEE6A88`. The probe Release build has
  0 warnings/0 errors, content validation has 0 failures, and the 391-file manifest has zero probe
  entries. The main assembly remained unchanged; at that checkpoint the next slot-3 run was required
  to capture blocker evidence.
- The supplied traced rerun records four `muzzle-cast-complete-immediate` passes: East slot 3 and
  South slots 1, 2 and 3. All four satisfy the strengthened source, line, collision-ray, projectile,
  ammunition, callback and owner-context requirements. Successful occupied-cell traces contain only
  `CT_ModularShuttleHost` entries marked `caster=True`; no Dubs plumbing or other cover Thing is
  reported. The strengthened matrix is 4/12 complete. This evidence-only update changes no runtime
  source, so the build/content/package checks above remain the applicable deployed-probe baseline.
- Milestone 2C-F implementation builds and deploys with 0 warnings/0 errors. The main exact-
  withdrawal port contains no CE reference; the probe owns the reversible CE mutation and adds no
  persisted grant or tick work. A strict cold audit enumerates 58 probe types and 807 declared
  signatures while keeping `CeleTech_Shuttle` unloaded. Main reference audit reports zero CE
  references; built/deployed probe SHA-256 values both equal
  `53DA86DE9AC40F2CF3A82961E249801D3704F5256E61BB2A4EA063E62300496B`. Content validation has
  0 failures, the 391-file manifest has zero probe entries, and `git diff --check` has line-ending
  warnings only. The two live real-cargo actions remain pending.
- The Celestial dual-ammo follow-up confirms two separate concerns: conditional CE activation
  replaces the final weapon shape rather than bridging two simultaneous ammo authorities, while
  `CompSecondaryAmmo` swaps two CE channel snapshots through one active `CompAmmoUser`. The reload
  probe now prints the exact CE AmmoDef class, AmmoSet and required cargo ThingDef. Its Release
  deployment builds with 0 warnings/0 errors; built/deployed SHA-256 values both equal
  `8CC9E07321808122E64646B2F6C89241BE26F80B622E460092F9F00A0B747691`. Content validation has
  0 failures, the 391-file dry-run manifest contains no runtime probe, and `git diff --check`
  reports line-ending conversion warnings only.
- The first post-label real-cargo run selected temporary external probe candidate
  `CE_MechanoidMinigun` with `Ammo_762x51mmNATO_FMJ` from `AmmoSet_762x51mmNATO`. This is not an
  installed shuttle weapon and is not evidence that the authored 6mm/40mm weapons accept 7.62mm.
  Both explicit actions reported `cargoStoredBefore=0`, `compatible-cargo-ammo-missing`, zero
  withdrawal, zero CE mutation and `loaded=0`, so only the generic missing-compatible-cargo
  preflight rejection branch passed. Inspection of `test1.rws` then showed that otherwise-default
  cargo-region filter snapshots omit every late-enabled CE AmmoDef. The narrow migration and
  visibility prerequisite is owned by `plans/CE_AMMO_CARGO_VISIBILITY_EXECPLAN.md`; exact-cargo
  rollback and successful commit remain pending after its live verification.

## Progress

- [x] 2026-08-09 HPJ-L01 disappearing-beam correction: replace the short-lived Odyssey
  pulse Mote references with one shuttle-owned maintained beam Def while retaining the existing
  outer/core two-Mote host. No new C# type, superclass, framework seam or per-tick Mote allocation
  was added. Automated gates pass; the user-run restarted continuous-beam and active-attack
  save/load checks both pass.

- [x] Fixed HPJ-L01 runtime admission after a live replacement/targeting report exposed that the
  exact Comp audit forgot the two passive Comps inherited from vanilla `BaseWeapon`. Admission now
  requires exactly one `CompEquippable`, laser-data Comp, `CompForbiddable` and `CompStyleable`;
  every unknown/additional stateful Comp still fails closed. No weapon framework or base class was
  added.

- [x] Replaced the HPJ-L01 module's dry technical description with matched Chinese/English flavor
  copy. Both versions retain the exact enabled demand (`2 kW`) and ammunition-free behavior; the
  Chinese model spelling is corrected to `HPJ-L01`, and the English names the reference mod as
  CeleTech Arsenal.

- [x] Corrected the standalone HPJ-L01 hidden gun ThingDef identity after a live 1.6 startup log
  proved that `CT_Shuttle_Weapon_HPJ_L01` was rejected for ending in a digit. The hidden gun and its
  module/translation references now use `CT_Shuttle_Weapon_HPJ_L01Emitter`; the public module DefName
  and HPJ-L01 label remain stable. Content validation now rejects any future ThingDef defName ending
  in a numerical digit.

- [x] Planning: confirm module-readiness gate is complete.
- [x] Planning: inspect existing weapon runtime, ammo, fire-control, commands, read-model and CE soft compatibility.
- [x] Planning: inspect Celestial weapon/shield implementation and identify reuse/adaptation boundaries.
- [x] Planning: define class responsibilities, dependency direction and anti-superclass gates.
- [x] Planning: validate the new plan file for whitespace errors; no source/build validation is required for this docs-only step.
- [ ] Milestone 0: source characterization and the static Celestial compatibility inventory are complete; in-game cadence/save-load confirmation remains required before Milestone 3.
- [x] Milestone 1A: exact current runtime hooks isolated behind lifecycle/tick/power facets; Legacy object graph moved to its temporary factory.
- [ ] Milestone 1B: complete only after later exact fire/channel/magazine seams remove the tracked command/read direct callers; no speculative placeholder contract is added now.
- [x] Milestone 2A: structured engagement result/evaluator, exact manual command validation, runtime continuation/acquisition reuse, persisted invalidation reason and detached UI feedback.
- [x] Milestone 2A: split target identity, ballistic geometry, automatic range policy and candidate selection into separate 114-180 line classes.
- [ ] Milestone 2B: optional targeter-hover prevalidation read port. Do not execute commands or reach runtime state from the UI validator; add this only with an exact read-only controller seam.
- [x] Milestone 2C-A: installed-version discovery, typed compile proof, dependency audit and evidence table complete without production registration.
- [ ] Milestone 2C-B: latest 16.7.3.0 full-source audit proves the single VerbTracker tick owner and
  typed muzzle override seams. The development-only runtime probe is implemented, explicitly
  deployed locally and package-excluded. Single-shot cast and exactly-once CE consumption are
  runtime-proven, post-shot idle save/load passes, and stock hidden-caster ownership is
  runtime-rejected. Typed owner-token last-round and ordinary BurstFire experiments pass. A
  controlled held-burst load has proven that CE preserves its magazine and active Verb state and
  that delayed owner rebinding succeeds; explicit resume completed the remaining shot at the
  authored tick count with exactly one total callback. The detached reload-staging live matrix also
  passes, including save/load, rollback, cancellation and exact partial/full commits without a CE
  reload Job. The exact-stock transient muzzle override is implemented and deployed, but its live
  rotation/mount origin matrix and real shuttle-cargo conservation remain before production
  registration.
- [ ] Milestone 2C-D: typed CE muzzle override, actual projectile-origin capture, transient session
  isolation and automated validation are complete. The first live record exposed an invalid manual
  source about 18.6 cells from the host; source selection is now bounded and previewed. Rerun the
  documented RimWorld source/LOS/origin/flash matrix for each authored mount rotation before
  accepting the muzzle contract.
- [ ] Milestone 2C-E: existing-resolver read port, direct development adapter, cold type-load gate
  and integrated no-manual-source action are complete. The strengthened exact-source matrix now
  accepts East slot 3 and South slots 1, 2 and 3 (4/12). East slots 1 and 2 retain only earlier
  partial resolver/projectile evidence; all West/North slots remain untested under the strengthened
  criterion. The remaining eight cells are retained as regression coverage rather than blocking
  the next feasibility probe; they are not recorded as passed.
- [ ] Milestone 2C-F: synchronous real-cargo-to-CE-magazine commit/rollback probe is implemented,
  built, deployed and package-excluded without adding a holder, persisted grant, reload Job or
  production backend. Candidate selection and reports now identify the exact CE `AmmoDef`, active
  `AmmoSetDef` and required cargo ThingDef, and now state explicitly that this is a temporary
  external candidate rather than installed 6mm/40mm armament. The missing-compatible-cargo
  preflight branch passes without mutation. Default cargo-filter refresh is implemented under
  `plans/CE_AMMO_CARGO_VISIBILITY_EXECPLAN.md`; its live migration check plus injected rollback and
  successful commit evidence remain pending.
- [x] Installed 6mm/40mm CE Milestone 1: conditional AmmoDef shapes, authored CE AmmoSetDefs and a
  development-only resolved-shape report are implemented with automated validation passing. The
  supplied CE-active run resolves both Defs/AmmoSets/projectiles and fills 40mm from cargo plus 6mm
  through bounded cargo/Pawn work without a stopped Manual continuation. The core magazine remains
  the sole runtime authority. CE-off startup and exact old-save stack identity/count continuity now
  pass the user-run comparison. See `plans/INSTALLED_SHUTTLE_CE_WEAPONS_EXECPLAN.md`.
- [x] Installed 6mm/40mm CE Milestone 2 is closed by CE-on and CE-off cold starts. Milestone 3's
  separate-runtime-gun magazine preflight passes two partial 40mm magazines and one empty 6mm
  magazine with exact counts and unchanged core sources.
- [x] Installed 6mm/40mm CE Milestone 4: transient 40mm/6mm target-to-cooldown firing cycles pass;
  formal idle-boundary CE binding, magazine transfer, firing, muzzle, power, detached ammo read and
  fail-closed removal source are implemented with automated validation passing. A full-process
  `test1` load transitions all three installed full magazines to the typed CE backend with exact
  counts and empty core state, and ordinary play consumes both CE magazine families without core
  resurrection. The first CE-authoritative `test2` load exposed a saved/Def Verb-type mismatch;
  runtime Defs and content validation now enforce the persistent custom Verb. The clean rerun
  restores exact counts with CE authority and no replacement warning. Exact ordinary single-cannon/
  single-burst isolation is not required because the current compound control cannot reliably
  provide it and the isolated 8/12-shot production probes already pass.
- [x] Installed 6mm/40mm CE Milestone 5: backend-routed cargo/Pawn reload, exact synchronous
  cargo-to-CE-magazine commit/rollback, reload read projection and exact loaded-ammunition removal
  refund quoting are implemented with automated validation passing. Basic Pawn commits pass for
  both families; Cancel Reload releases a partial Manual request for firing; the first manually
  requested 6mm cargo commit conserves exactly `+500/-500`; automatic 40mm top-off then triggers
  without a Manual command and conserves exactly `+9/-9` after the active burst reaches idle.
  A pre-save module-18 Manual/Pawn claim resumes after load and commits exactly `0->40`, closing
  functional Pawn save/load continuity. The retained Manual request then completes a second exact
  `40->80`, `committed=40` trip without another Reload command. Loaded module-10 removal refunds its
  exact 280 CE rounds to cargo with no duplicate, loss or core-magazine resurrection. Combined with
  the earlier cancel-then-fire record, the installed CE reload/refund milestone is accepted.
- [x] Installed 6mm/40mm CE Milestone 6 source: CE lifecycle no longer constructs the Legacy reload
  service; authored CE failures block fallback; Defense ammo controls expose backend-routed state;
  diagnostics report cached/live selection and explicit cutover invariants. Automated build and
  content gates pass. A fresh-process report now passes the complete backend/read-model/Legacy-
  execution invariant for all three installed 40mm modules, and the Defense screenshot matches all
  three counts while exposing real reload state/policies/actions without the obsolete CE
  placeholder. The follow-up installed 6mm reports exact `0/1000` projection, CE cached/selected
  authority, cancellation availability, no Legacy execution and a valid cutover invariant. Combined
  with the already-passed M5 live 6mm Cancel-to-fire command, the child Milestone 6 is accepted.
  Global Legacy removal still belongs to parent Milestone 5 after Native exists.
- [x] Milestone 3: Native lifecycle/channels and existing-weapon cutover accepted after automated
  gates and the user-run non-CE production-selection, cadence and idle/active save-load matrix.
- [x] Milestone 3-A: shadow Native definition/host/fire/channel source implemented and statically
  validated; Registry selection, persisted state and existing weapon execution remain unchanged.
- [x] Milestone 3-A live gate: a fresh non-CE process reports both authored guns
  `ready=True`, `reason=native-definition-ready` while production selection remains false.
- [x] Milestone 0 pre-Native cadence/save gate: repeated non-CE cadence now passes. Two independent
  complete 6mm cycles and two complete cycles from each 40mm module match their source-derived
  acquisition, projectile-count, duration and ammo-reservation expectations exactly. Cross-map
  target transitions separately demonstrate Legacy interruption after 7/12 and 9/12 projectiles.
  Idle save/load now also preserves exact `272/280`, `272/280`, `976/1000` magazines and hold-fire
  state, followed by exact complete post-load cycles. The active 40mm save resumes its seven remaining
  shots at constant `256`, completes before the next `256 -> 248` reservation, and restores the cast
  callback/cooldown without an error. M3-B cutover work is now authorized.
- [x] Milestone 3-B source: production Native selection and complete host/cycle/fire/channel binding
  are implemented. Core magazine/reload truth remains single-owned, the shared cycle pipeline no
  longer hard-codes Legacy host/burst types, and automated Release/content/whitespace gates pass.
  The fresh non-CE report selects Native for both authored definitions and all installed weapons,
  exact cadence parity passes, and the user confirms idle plus active-burst save/load continuity.
- [x] Milestone 4: magazine/reload decomposition and live non-CE conservation matrix.
- [x] Milestone 4-C1 source: neutral ammo-supply resolver and exact transfer-commit boundary are
  implemented and pass Release/content/whitespace validation; focused live conservation remains in
  the parent Milestone 4 manual gate.
- [x] Milestone 4-C2 source: the 169-line sealed core magazine driver and 101-line read-only Def
  catalog own the non-CE magazine boundary; old reload-service core-magazine APIs are removed and
  automated Release/content/whitespace gates pass. Parent M4 coordinator/policy/Job split remains.
- [x] Milestone 4-C3 source: one 206-line pure static reload policy replaces two scattered helpers
  plus old-service rule methods; core/Native, CE and diagnostics share it, automated gates pass and
  parent M4 coordinator/manual-Job extraction remains.
- [x] Milestone 4-C4 source: one sealed 249-line request/progress coordinator owns common state
  transitions under a 260-line dependency gate; core ammo request/cancel commands no longer depend
  on the old reload service, and automated Release/content/whitespace gates pass. Completion and
  manual-Job extraction remain.
- [x] Milestone 4-C5 source: a sealed 143-line core completion transaction plus 113-line detached
  result own quote/exact commit/terminal reload state under dependency caps; the old service drops to
  834 lines with no direct transfer commit or terminal reload-state mutation. Partial continuation
  and manual-Job extraction remain, and automated Release/content/whitespace gates pass.
- [x] Milestone 4-C6 source: the remaining 834-line service is split into six sealed 47-222-line
  components and deleted with zero source/include references. Tick/Burst, core Pawn manual reload and
  ammo reads use narrow dependencies; automated Release/content/whitespace gates pass. Parent M4 now
  waits only for the focused live non-CE empty/partial/full cargo and Pawn conservation matrix.
- [x] Milestone 4A: reload ordering, power admission, durable executor ownership and Pawn Job
  claim hardening implemented; automated validation passes, manual RimWorld matrix pending.
- [x] Milestone 4B: Pawn map-ammo hauling and automatic-loader-only configurable top-off
  threshold implemented; automated validation passes, manual RimWorld matrix pending.
- [x] Milestone 4B-H1: manual reload without an automatic loader routes cleanly to the Hauling
  WorkGiver; supplied log diagnosis and automated validation pass, live 6mm confirmation pending.
- [x] Milestone 4B-H2: a manual/group reload remains requested across bounded Pawn carry Jobs until
  the magazine is full; the post-fix aggregate profile records 15 partial completions, three full
  completions and zero `stopped manual` events. Per-module final-capacity confirmation remains.
- [x] Milestone 4B-H3: return loaded ammunition through the existing durable refund transaction when
  a weapon module is replaced or removed; block mutation if a positive loaded count cannot be quoted
  safely. Automated validation passes; live replacement/removal confirmation pending.
- [x] Milestone 4B-H4: player reload/reload-all promotes pending or active automatic requests to a
  durable fill-magazine continuation without interrupting the current executor. Automated validation
  passes; live interruption/save-load/mixed-weapon checks remain.
- [x] Milestone 0-H2: restore the authored multi-projectile burst contract shared by the 6mm/40mm
  shuttle muzzle Verb and adjust only the user-authorized 6mm projectile mass/value; automated
  validation passes, live projectile-count/cadence confirmation pending.
- [x] Pre-Native validation instrumentation: add dev-only per-module reload completion and loaded-
  ammunition refund quote records; normal play remains inert and the records own no gameplay state.
- [ ] Milestone 5: Legacy runtime removal; source complete, full live Native/CE matrix pending.
- [x] Milestone 5-A source: Legacy registration/execution classes removed and retained core ammo
  adapters renamed to backend-neutral focused components.
- [x] Milestone 5-B source: 875-line tick pipeline deleted and replaced by seven sealed/static
  30-183-line tick/reload/scan/cycle/instrumentation components.
- [x] Milestone 5-C source: 794-line profiler reduced to a 142-line facade over six 46-238-line
  metric components; mixed Defense builder reduced from 220 to 52 lines with loader/status splits.
- [x] Milestone 5 non-CE live gate, part 1: a fresh report resolves both authored definitions and
  all three installed weapons to Native with no Legacy execution; one complete 6mm cycle, two
  complete 40mm cycles and exact Pawn reloads for all three modules pass. Split profiler summaries
  emit with no weapon-runtime error. Save/load and automatic top-off remain.
- [ ] Milestone 6: Celestial adapter inventory plus the standalone shuttle particle lance. M6-A
  exact Native base-Verb muzzle admission remains separate optional compatibility work. M6-B's
  dependency cutover is complete; live sustained-laser firing/save-load proof remains open.
- [x] Milestone 6-A source: exact ordinary `Verb_Shoot` hidden-gun muzzle installation, strict
  subclass rejection, conditional Celestial registration, sustained-laser fallback block, separate
  DevMode reports and release validation are implemented. Live cold-load/definition reports remain.
- [x] Milestone 6-B standalone source: HPJ-L01 module/hidden gun content now loads from the base
  mod, the base-loaded focused assembly owns one typed data Comp, all TianGong Def/texture/sound/
  assembly/research references are removed from this weapon, and automated build/content/package
  gates pass. Live module visibility/firing/power/save-load verification remains.
- [x] Milestone 6-B source: shuttle-owned HPJ-L01 Def, exact-muzzle sustained Verb, ammunition-free
  backend facets, localization/icon and source diagnostics are implemented. The unreachable heat
  lifecycle is removed; live exact-muzzle/cadence/power/save-load verification remains required.
- [x] Milestone 6-B fidelity cleanup: fixed enabled demand is 2 kW with zero firing surcharge; the
  hidden heat Comp and overheat path are absent; the beam owns one outer and one core Mote; impact
  Fleck chance is `0.4` per successful damage pulse from XML; unused second-damage/scatter/periodic
  fields and both debug DefName selectors are removed. Build/content/source gates pass.
- [x] Milestone 6-B icon: a high-fill cyan/white tapered energy lance with a dark emitter aperture
  matches the established weapon-module icon language, is exported at exactly 128x128, and replaces
  the external Celestial UI texture path for both HPJ-L01 module identities.
- [x] Milestone 6-B live diagnostics: the read-only selected-shuttle report exposes muzzle draw
  position, base-Verb pulse progress/timing and transient beam activity without adding a saved field,
  runtime bucket, controller API or gameplay mutation.
- [ ] Milestone 7: CE spike/backend.
- [x] Milestone 8 implementation: vanilla/CE projectile threat sources, ETA/assignment policy and target-specific interceptors are statically validated.
- [ ] Milestone 8 live gate: native/CE interception, assignment cap, miss behavior and save/load remain to be observed in game.
- [ ] Milestone 9: Defense UI operation reduction.
- [x] Milestone 9A: per-weapon card operation pass implemented and statically validated; no global weapon controls. In-game visual/interaction verification remains pending.
- [x] Milestone 9B: center overview retired from the page and responsive weapon grid implemented; in-game width/scale verification remains pending.
- [x] Milestone 9C: corrective Defense-page responsibility alignment implemented and
  statically validated; in-game visual and interaction verification remains pending.
- [x] Milestone 9D: group controls, balanced cards and north-up compact weapon map implemented and
  statically validated; in-game visual and partial-failure verification remains pending.
- [x] Milestone 9E: weapon rows, ammunition meter and fixed-east compact map implemented and
  statically validated; fixed-east hotspot alignment is validated in game, while unrelated visual
  and interaction checks remain pending.
- [x] Milestone 9F: selected-shuttle compound fire-control Gizmo, shared targeting and explicit
  group mode menu implemented and statically validated; in-game visual/interaction verification
  remains pending.
- [ ] Milestone 10: closeout/release matrix.

## Surprises & Discoveries

- The reduced two-Mote host was correct about duplicate geometry but wrong about the selected
  Odyssey Def's lifetime contract. `Mote_BeamRepeaterLaser` is authored as a roughly 0.3-second
  pulse and does not opt into maintenance, so the held references stayed non-null after their
  geometry expired. `beamActive=True` could consequently describe host ownership rather than a
  still-rendered beam.
- The user's `selectedShuttle=false` report did not inspect a runtime at all: the debug action uses
  `Find.Selector.SingleSelectedThing`, and the selected Thing was not a modular shuttle. The same
  live log independently records particle-lance burst start/completion events, proving this report
  is not evidence that the backend stopped firing.

- XML source inspection of the child gun alone was insufficient for M6-B admission: RimWorld merges
  `BaseWeapon`'s `CompForbiddable`, `CompEquippable` and `CompStyleable` into the resolved
  `BaseWeaponTurret` child. The original evaluator treated the two harmless passive Comps as unknown,
  so an installed HPJ-L01 appeared as `inspected=0` and manual targeting reported that its backend or
  fire Verb was unavailable.

- RimWorld 1.6 applies an extra identity rule to `ThingDef`: unlike other Def types in this mod,
  its `defName` cannot end in a numerical digit. XML parsing and duplicate-identity checks alone did
  not expose this; `CT_Shuttle_Weapon_HPJ_L01` parsed cleanly but failed `BuildableDef` config checks
  during live play-data loading. The content validator now mirrors that engine rule.

- The retained TianGong snapshot has inconsistent L01/L21 power values. The user clarified the
  fidelity target for HPJ-L01 as a fixed 2 kW enabled draw with no firing surcharge; that product
  decision supersedes the earlier 20 kW firing mapping.
- HPJ-L01's inherited heat numbers cannot reach overheat: 360 pulses add 90 heat and the following
  112-tick cooldown can remove 112. Retaining a deep-scribed heat Comp would therefore add save and
  tick ownership without a reachable gameplay state.
- The outer and core forward/reverse Motes use the same connecting MoteDef over the same endpoints.
  Reducing each pair to one Mote removes duplicate geometry; the outer alpha is compensated to match
  the two old half-alpha layers. Final visual parity remains an in-game gate.

- The existing non-CE reload completion already used the cargo broker's synchronous exact immediate-
  consume operation and held no staged ammo holder across ticks. M4-C1 can therefore isolate supply
  selection and exact paired mutation without changing save structure or holder ownership. The new
  committer stages only an in-call magazine delta and restores it when the source commits nothing.

- The production CE lifecycle still initialized the core source state immediately before its idle
  authority transfer. M4-C2 routes that pre-transfer initialization through `CoreMagazineDriver`;
  it does not give the core driver access to or authority over the post-transfer CE magazine.

- Reload request priority already had a pure helper shared by core and CE, but automatic top-off,
  effective-kind inference, failure disposition, retry timing, diagnostics and partial continuation
  were split across another helper plus the monolithic service/profiler. They can share one policy
  without moving any state transition or backend authority.

- The resolved Verse API exposes inherited authored Verb definitions through `ThingDef.Verbs`, not
  the XML-shaped lowercase field name. The shadow compatibility evaluator uses that resolved list,
  so inherited Verb definitions are inspected without constructing a gun.
- The current complete binding contract still expresses lifecycle/tick/power/target/ammo facets,
  while both Legacy and CE own firing inside their tick compositions. M3-A therefore adds exact
  fire/channel interfaces without making them mandatory on existing bindings; binding promotion is
  deferred to M3-B so this slice cannot change selected execution.

- Current hidden gun has `tickerType=Never`; the runtime ticks its VerbTracker but not arbitrary ThingComps. This is sufficient only for simple guns and is not a general lifecycle contract.
- Current manual target command performs a permissive preliminary check, while runtime validation applies hostility/range/LOS/roof/Verb checks and may then clear the target.
- Current `ShuttleWeaponAmmoState` is read directly by tick, command, read-model and profiler paths, so a nominal Legacy wrapper would be expensive to remove unless those consumers are first redirected to neutral seams.
- Existing `ShuttleWeaponReloadService` consumes and destroys cargo ammo only at reload completion, then changes loaded count. It has no separate durable staged-ammo holder.
- Celestial standard guns are mostly ordinary Verse Verbs and can often use a generic Native backend; Celestial turret building classes are not a safe reuse boundary.
- Celestial sustain laser depends on `CompTick` heat cooling, proving that Verb-only compatibility is incomplete.
- Celestial multi-target firing consumes its extra resource only for recognized turret-building
  casters and ignores individual base-shot failures. A shuttle hidden caster would make generic
  reuse semantically wrong even if the Verb happened to run.
- Celestial world fire hard-casts its caster to the main-battery building and creates a world object;
  it is a separate command/transaction domain, not another map-fire channel.
- Celestial CE patches replace resolved gun Verbs with `Verb_ShootCE` and supply CE ammo/fire-mode
  data, including some weapons that use custom Celestial Verbs without CE. Backend selection must
  inspect the final patched shape, and a recognized CE gun must never fall through to Native.
- Celestial CE compatibility lets CE own its turret runtime and magazine; it does not demonstrate that a shuttle hidden gun satisfies CE's Pawn/turret owner assumptions.
- Current CE support is projectile launch compatibility, not full CE weapon/ammo/fire-mode compatibility.
- `ShuttleWeaponBayReadModelBuilder` currently mixes weapon and shield projection responsibilities and must be mechanically split without changing shield behavior.
- Vanilla non-Pawn Verb warmup is immediate; the current module-level warmup is the sole pre-burst delay for existing shuttle guns.
- A full hidden-gun `ThingWithComps.Tick()` would double-tick its `CompEquippable` Verb when combined with explicit Verb ticking.
- Installed CE public APIs can be reflected exactly, but method availability alone does not prove that CE's holder/reload implementation supports a shuttle-bound hidden gun.
- A binary supported/unsupported probe result is insufficient: a specialized backend that recognizes a weapon but cannot safely host it must block a generic lower-priority fallback. The registry therefore distinguishes not-applicable, supported and rejected.
- Backend resolution runs before the selected lifecycle creates a missing hidden gun. A factory must establish applicability from the authored module/gun Def; `ExistingGun` may corroborate a loaded instance but may not be the sole reason a backend becomes applicable after resolution.
- The manual-target command previously had no `ShuttleProfile`/runtime context and therefore could not run the same real Verb/muzzle checks as the tick path. The command chain now passes the current derived profile and constructs the same narrow module runtime context before evaluation.
- Target identity/hostility, ballistic geometry and automatic-radius rules were all housed in the old validator. Keeping them together would have produced a 360-line multi-responsibility class, so they were split before further behavior was added.
- Reload work previously ran after the fire-control hard-stop return, so Hold Fire, Offline and an
  unpowered bus all froze the same state machine even though only power should gate reload work.
- The Pawn reload WorkGiver was registered under `Crafting` even though its admission path is a
  map-stack haul. A colony with no Pawn assigned to Crafting could keep a valid manual reload request
  pending forever; the automatic-executor probe then made the visible blocker misleadingly report a
  missing ammo loader.
- Reload demand is collected before `PowerSystem.Tick`, while reload work advances afterwards.
  Persistently reporting demand from a paused reload therefore created a self-sustaining bus-off
  state unless demand admission and progress were explicitly paired by tick.
- RimWorld calls `TryMakePreToilReservations()` before `Notify_Starting()` and may replace the Job
  in between through opportunistic work. Acquiring the custom reload claim in the reservation
  method could therefore bypass the later finish-action cleanup.
- Vanilla `Toils_Haul.StartCarryThing` clamps `job.count` by Pawn stack space and source stack
  count, then rewrites the target to the carried Thing. Manual reload completion therefore uses a
  Pawn-carried ammo source and accepts partial delivery without a separate staged holder.
- At the start of Milestone 9C, per-shuttle shield range and surface recharge speed were hosted only
  by the Defense page. Global combat multipliers were not equivalent per-instance controls, so the
  information-only shield panel required a real Settings command host first.
- The first center-overview removal left the old shield and selected-weapon control panels mounted.
  Removing one draw call did not establish the agreed page responsibilities; the corrective pass
  therefore replaced both right-side hosts instead of continuing to resize the old layout.
- The north landed-browser source is a portrait shuttle texture rendered inside the existing
  landscape 512x360 preview target. Hotspot alignment therefore requires the same two-stage aspect
  fit used by the original overview: preview target first, then the rotation-specific source image.
- The east landed-browser source uses the right-side map's horizontal space more effectively than
  the north texture. Keeping preview selection and mount projection on the same explicit rotation
  preserves hotspot alignment without consulting landed orientation.
- The reviewed 150%-scale layout turned a 132-unit logical row into roughly 198 physical pixels;
  three old row pitches therefore overflowed despite the panel looking tall. Reducing row density
  and removing the synthetic trailing pitch fixes the common case without special-casing weapon IDs.
- Group-button booleans describe whether an operation would change at least one weapon, not a
  selected toggle state. Coloring enabled amber actions with amber text on a dark amber background
  made this availability distinction visually ambiguous.
- The available shuttle action texture set contains expand, settings, power and remove assets but
  no matching target, hold-fire or reload set. Text buttons preserve the established visual language
  more reliably than introducing a partial or synthetic icon vocabulary.
- The selected-shuttle Gizmo can reuse the complete existing weapon-bay projection without a new
  runtime seam, but that projection includes ammunition/cargo-derived information the Gizmo does
  not display. The read is therefore selected-only and capped at once per 60 game ticks; a lighter
  dedicated read port is deferred unless live profiling identifies this bounded path as material.
- `Verb_ShuttleMuzzleShoot` inherited directly from `Verb_LaunchProjectile`. Unlike `Verb_Shoot`,
  that base class returns one from protected `ShotsPerBurst`; reading public/raw
  `burstShotCount` in diagnostics therefore concealed a real one-projectile/full-burst-ammo defect.
- The supplied reload profile recorded two partial completions as `stopped manual` while recording
  zero source-empty stops. `TryCompleteManualReload` cleared the request after every successful
  Pawn Job, and the partial-completion branch separately classified all manual requests as done.
  A carried stack describes only one trip, so neither signal establishes that the map has no more
  compatible ammunition.
- Module construction replacement refunded only the old module's authored construction costs, then
  `NotifyModuleRemoved` deleted every runtime record for the old instance. Ordinary module removal
  likewise built its durable pending-refund holder from construction costs alone. The weapon's
  committed loaded count therefore had no transfer destination in either path.
- A replacement-created empty 6mm module entered `RequiredForFire` before Reload All was dispatched.
  The detached read model marked every requested/in-progress weapon as `CanReload = false`, so the
  group action skipped that module. Its first Pawn trip loaded `0 -> 75/1000`, correctly stopped once
  one fire cycle was possible, and only a later direct player reload established the Manual chain to
  `1000/1000`. Replacement identity and refund state were intact; the defect is request promotion at
  the UI/command-to-completion boundary.
- The exact CE 16.7.3.0 source confirms that `VerbTracker.VerbsTick()` is Harmony-patched to invoke
  `VerbTickCE()` for CE launch Verbs. Calling both explicitly would double-own CE lifecycle work.
- Stock CE `CompAmmoUser.Notify_ShotFired()` logs an error when the gun has neither a Pawn wielder
  nor a CE turret, even though it then decrements the magazine. Public `CurMagCount` access does not
  make the shuttle hidden-gun owner shape supported.
- CE `drawPos` does not own the ballistic source. Shoot-line checks use `caster.Position`, and
  `ShiftTarget()` seeds projectile `sourceLoc` from `GenThing.TrueCenter(caster)`. Both relevant
  methods are virtual and compile-proven override seams for a conditional CE muzzle Verb.
- CE `CompAmmoUser.LoadAmmo()` is not a neutral magazine setter: it can destroy the supplied source
  Thing and calls the CE turret reload registry. By contrast, `Building_AutoloaderCE.ReloadFinalize()`
  directly transfers a bounded count between authoritative CE magazines. This makes a focused
  direct committer plus outer cargo rollback the accurate shuttle boundary.
- The first exact-muzzle log was geometrically self-consistent inside CE, but its manually selected
  source was about 18.6 cells from the Kun Peng center. Since the landed shuttle footprint is 5x9
  and the rendered body is 7x9, `projectileOriginMatchesSource=True` alone can validate only the CE
  consumer; an unconstrained manual point cannot validate an authored shuttle mount.
- RimWorld's assembly loader processes `LoadFolders.xml` entries in authored order for assemblies
  but in reverse priority order for XML content. The current CE folder therefore loads its assembly
  before the root main DLL, while root Defs precede the CE Def/Patch content. Reordering the folders
  would change both domains and is not a narrow assembly fix.
- A main reference contained only in CE probe method bodies does not force the main assembly during
  RimWorld-style type discovery. The cold gate loaded all probe types with zero loaded
  `CeleTech_Shuttle` assemblies, then successfully bound the adapter after main was loaded. Main
  types must remain out of probe base classes, fields and method signatures for this property to
  remain true.
- The first existing-resolver live sample can be checked without trusting the probe's Boolean
  summary: the East-authored slot-1 mount `(-2.17,-1.68)`, target direction and 1.08 forward offset
  independently reproduce `sourceXZ=138.113,119.878`. The later slot-3 rejection revealed that this
  proves resolver geometry and projectile origin but not the fractional origin of CE's private
  cover ray; integer `ShootLine.Source` equality had hidden that distinction.
- Correct fractional source injection does not itself guarantee cast acceptance. In the hygiene
  test map, two different exact-stock CE candidates reject East/slot 3 from exact resolver X/Z
  before projectile creation. Because the prior observation did not retain CE's selected cover
  Thing, Dubs plumbing remains a hypothesis rather than an accepted cause.
- A later traced East/slot-3 target path succeeds under the same exact-source adapter, as do all
  three South mounts. When the line crosses the shuttle footprint, CE reports the shuttle as
  `caster=True` and accepts the line even when `boundsHit=True`; explicit caster filtering is
  already working. No plumbing appears in those four successful traces, so neither the mount nor
  Dubs can be named as the invariant cause of the earlier target-specific rejection.
- The earlier cold gate called only `Assembly.GetTypes()`. A stricter declared-member signature
  audit exposed one private resolver menu helper whose parameter was a main-assembly choice type.
  Passing only its five detached strings removes that metadata dependency; all 807 signatures now
  enumerate while the main assembly remains unloaded.
- The existing exact cargo withdrawal already supplies source identity, rollback, transfer-state
  recovery and inventory invalidation. A synchronous CE transaction therefore needs no new holder
  or persisted grant; it only needs a reversible magazine callback between withdrawal and consume.
- Celestial Arsenal does not keep a vanilla magazine and CE magazine active together. Its
  conditional load folder converts the final weapon Def into a CE-owned shape when CE is active;
  its secondary-ammo Comp swaps two CE channel snapshots through one active `CompAmmoUser`. This
  confirms backend selection by resolved Def and one active magazine authority, but its Pawn-only
  reload Job is not a shuttle integration boundary.
- CE `AmmoBase` starts hidden and destroy-on-drop, then its injector enables ammunition later. A
  cargo-region `ThingFilter` that captured the default Def set earlier can therefore remain broadly
  default while omitting all CE ammo. `test1.rws` contains this exact shape in all three normal cargo
  regions; it is a filter-intent migration issue, not a reason to map 6mm/40mm to 7.62mm.

## Decision Log

- 2026-08-09: Preserve the two-Mote optimization, but give HPJ-L01 a local
  `CT_Mote_ShuttleParticleLanceBeam` with the same Odyssey beam texture/shader parameters,
  `needsMaintenance=true` and a long solid lifetime. The existing visual host remains the sole
  owner: it creates one outer and one core instance, maintains them during `Bursting`, then stops
  maintenance on reset. Do not restore TianGong's repeated short-Mote spawning and do not add a
  visual manager or weapon superclass.

- 2026-08-09: Keep the particle-lance backend fail-closed, but define its exact supported resolved
  Comp shape as the two required operational Comps plus vanilla `BaseWeapon`'s one forbiddable and
  one styleable passive Comp. Do not remove vanilla inheritance or accept arbitrary Comps merely to
  make the live gun bind.

- 2026-08-09: Keep the user's light “ammo anxiety” tone for the HPJ-L01 description, but express
  consumption as enabled power (`2 kW`) rather than “2000 kWh per hour,” which would misstate the
  authored value. Use “CeleTech Arsenal” as the official English name for 天工铸造.

- 2026-08-09: Rename only the transient hidden gun identity from `CT_Shuttle_Weapon_HPJ_L01` to
  `CT_Shuttle_Weapon_HPJ_L01Emitter`. Keep `CT_Shuttle_Module_CelestialParticleLance` unchanged so
  installed-module/save identity and player-facing HPJ-L01 terminology remain stable. Add the
  trailing-digit rule to generic ThingDef content validation rather than special-casing runtime code.

- 2026-08-05: Start M6 without closing M5, per the user's instruction. M5's remaining non-CE
  automatic-top-off/save-load and CE matrix gates stay open and are not reclassified as complete.
- 2026-08-05: Admit an external ordinary gun through Native only when its resolved Verb type is
  exactly `Verse.Verb_Shoot` and its Comp set is already accepted. Install the existing shuttle
  muzzle Verb into the transient hidden gun rather than mutating the third-party Def globally.
- 2026-08-05: The installed Celestial `Verb_Laser_Sustain` directly reads `caster.DrawPos` throughout
  its beam lifecycle and exposes no source-origin override. M6-A therefore adds a typed recognition
  and fallback-blocking gate but does not claim sustained-laser firing support. Copying its large
  beam implementation, globally patching `Thing.DrawPos`, or spawning a save-visible caster proxy
  would violate the maintainability and exact-muzzle requirements.
- 2026-08-08: Complete HPJ-L01 through a shuttle-owned conditional gun/Verb instead of changing the
  Celestial original. The installed turret places `CompLaserHeat` on the building while its Verb
  reads heat from `EquipmentSource`; the shuttle clone therefore places the single deep-scribed heat
  Comp on its hidden gun and gives cooling to a dedicated lifecycle facet. The custom Verb remains a
  thin Verse bridge over separate effects, retarget and damage collaborators; original Celestial
  `Verb_Laser_Sustain` definitions remain fail-closed.
- 2026-08-08 superseding decision: HPJ-L01 is not a Celestial compatibility module. TianGong is
  reference code only. Publish the clone as unconditional base content with a base-loaded focused
  assembly, shuttle-owned data/heat Comps and only Core/Odyssey visual/audio/damage Defs. Preserve
  the existing small-class composition and do not move it into a controller, universal backend or
  superclass. Original Celestial special-Verb compatibility remains separate optional work.
- 2026-08-08: Give the player-facing HPJ-L01 module one owned local icon rather than retaining a
  dependency on Celestial's building UI texture. Reuse the established cyan module-frame language,
  depict only a standalone tapered energy lance emerging from a dark aperture, and map both module
  identities to the same local texture so compatibility naming does not duplicate art assets.
- 2026-08-08: Keep HPJ-L01 live-test evidence derived and read-only. Expose the custom Verb's existing
  protected pulse counters through internal diagnostic getters and report transient beam activity;
  do not persist telemetry, mirror pulse truth into `RuntimeState`, or add a new manager/base class.
- 2026-08-09 superseding fidelity cleanup: use the clarified HPJ-L01 fixed 2 kW enabled demand and
  zero firing surcharge. Delete the unreachable hidden-gun heat authority instead of moving it into
  another state bucket; keep the effective 112-tick post-burst cooldown. Reduce the two geometrically
  duplicated forward/reverse Mote pairs to one outer and one core Mote, compensating the old outer
  alpha. Roll TianGong's `0.4` spark probability only after a successful damage pulse and author it
  in XML. Debug discovery must use the exact Verb/data-Comp shape, never a module DefName selector.
- 2026-08-04: Register the M3-A Native factory at priority 10 but force every production `Probe`
  result to `NotApplicable`; even a definition-ready gun reports `native-cutover-pending`, and
  `CreateBinding` returns null because Registry cannot legally call it. This makes the candidate
  observable through the separate definition-only action without changing Legacy/CE selection.
- 2026-08-04: Name the fire entry `TryStartReservedCast` and keep ammunition outside it. The future
  coordinator must reserve the sole authoritative magazine before entry and roll it back on a false
  result; the fire facet owns only muzzle injection and native Verb cast/completion.
- 2026-08-04: Accept only one `Verb_Shoot`/`Verb_ShuttleMuzzleShoot`-family projectile Verb and one
  `CompEquippable` in the initial Native evaluator. Multiple Verbs and any additional stateful Comp
  require a later explicit adapter instead of partial hidden-gun lifecycle support.
- 2026-08-04: Accept the supplied non-CE definition report as the M3-A live gate only. Its exact
  `2/2` readiness plus `productionSelection=false` proves recognition and non-selection; it does not
  replace the still-required Legacy cadence/save baseline or authorize M3-B cutover by itself.
- 2026-08-04: Record a Legacy burst whose target moves to another map as interruption evidence, not
  as a failed Native cadence sample or a complete parity cycle. Legacy reserves the authored burst
  count before cast start and does not refund later unlaunched burst shots; the Native cutover must
  preserve that accepted-cycle ownership unless a separate gameplay decision changes it.
- 2026-08-04: Accept exact before-save/after-load read-model counts plus a complete post-load cycle
  from each weapon family as the idle hidden-gun rebind baseline. This proves idle persistence and
  resumed execution only; it does not substitute for saving while a Verb is actively bursting.
- 2026-08-04: Do not accept retained ammunition alone as the active-burst save/load gate. Loading
  must be followed by enough open-fire ticks to observe the saved Verb's completion before any new
  reservation; a hold-fire return before `VerbTracker` is an intentional pause, not a resume result.
- 2026-08-04: Accept the active Legacy persistence gate when the deserialized saved Verb completes
  its seven remaining shots at the already-reserved count before the coordinator starts and reserves
  any later cycle. The supplied `complete@31826 loaded=256` followed by
  `start@31847 loaded=256->248` proves that exact ordering and authorizes M3-B.
- 2026-08-04: M3-B keeps reload, targeting and warmup/cooldown policy in the existing shared cycle
  pipeline but replaces its concrete Legacy binder/burst dependencies with two narrow internal seams.
  The selected backend alone supplies the hidden-Verb host and the reservation-to-cast transaction;
  Native and Legacy therefore cannot both tick or start a cast for the same binding.
- 2026-08-04: Native execution does not transfer or rename the persisted core magazine authority.
  The existing `legacy` discriminator continues to mean the core `ShuttleWeaponAmmoState` owns the
  magazine; the cached binding ID independently proves Native owns execution. Renaming or migrating
  that durable discriminator is deferred because it would add save risk without changing ownership.
- 2026-08-04: Reuse the existing focused core ammo read/command/manual-reload adapters in the Native
  binding until Milestone 4/5 removes the remaining Legacy-named composition. They may touch only the
  core magazine/reload service; Native host/tick/fire never delegates to Legacy firing execution.
- 2026-08-04: Accept M3-B when the supplied production report proves both authored definitions and
  all installed weapons select Native with no Legacy execution, exact clean cadence samples match
  the accepted baseline, and the user confirms the remaining uninterrupted 40mm repetition plus
  idle full-restart and active-burst save/load ordering. Cross-map interrupted samples remain valid
  interruption evidence and do not replace the clean cadence records.
- 2026-08-04: Start Milestone 4 with a narrow supply/transfer slice before renaming or replacing the
  reload coordinator. Supplies accept `ThingDef`, not shuttle ammo/module Defs; a stateless resolver
  selects cargo/logistics/Pawn ownership; and one committer reconciles the exact consumed count to
  the core magazine before returning. Keep the current retry, continuation, Job and command behavior
  unchanged until later M4 slices can redirect each exact caller.
- 2026-08-04: Treat the user's no-superclass requirement as a source gate. M4-C2 uses a sealed,
  size-capped `CoreMagazineDriver` for non-CE magazine mutation and a separate size-capped read-only
  definition catalog. Neither may absorb supply, cargo, reload request/retry, Pawn Job, target,
  firing, UI or backend-selection responsibilities. The 1260-line reload service must continue
  shrinking through coordinator/policy/Job extraction and must ultimately be deleted, not renamed.
- 2026-08-04: Consolidate only reload decisions in M4-C3. The static policy takes detached
  enum/scalar/string values and returns actions; it may not receive `ShuttleWeaponAmmoState` or
  execute the returned action. Cap it at 220 lines so adding coordinator, Job or resource behavior
  fails validation instead of turning the policy into the next superclass.
- 2026-08-04: M4-C4 centralizes only common request/progress state transitions in a sealed
  coordinator accepting `ShuttleWeaponAmmoState` plus detached enums/scalars/strings. Cap it at 260
  physical lines and reject Def/context, magazine, power, supply/cargo, Pawn/Job, backend, fire/UI,
  persistence and collection dependencies. Completion commits and Pawn Job ownership remain separate
  so the 1051-line old service is reduced rather than renamed into another superclass.
- 2026-08-04: M4-C5 composes the already-focused core magazine driver and exact transfer committer in
  one synchronous completion transaction. It may quote supply, apply only terminal reload state and
  return detached facts, but it may not resolve sources, schedule retries, choose continuation,
  inspect runtime context/Pawn Jobs or emit diagnostics. Cap transaction/result files at 190/130
  physical lines; CE continues to own its separate live-magazine completion transaction.
- 2026-08-04: Finish the old-service decomposition by caller/lifecycle, not by renaming it. Loader
  discovery, automatic admission, automatic execution, request routing, completion aftermath and
  core Pawn manual reload are separate sealed types capped at 80/150/220/260/250/220 physical lines.
  Tick/Burst may see only automatic execution/request facets; manual and read adapters may not depend
  on them. Delete the old file/include and reject any source reference in automated validation.
- 2026-08-04: Accept the user-run M4 non-CE empty/partial/full cargo and Pawn reload conservation
  matrix as the parent Milestone 4 live gate. Begin M5 by separating executable Legacy backend
  removal from the larger tick/profiler/read-model decompositions so each boundary remains reviewable.
- 2026-08-04: Retain the serialized string `legacy` as the backend-neutral core-magazine authority
  discriminator. Move its constant to the runtime-state compatibility boundary; no runtime backend
  may register under that ID after M5-A. This avoids a save migration while removing Legacy execution.
- 2026-08-04: Do not rename the 875-line `ShuttleWeaponTickPipeline`. M5-B must split its reload,
  fast-path/scan, cycle and profiling responsibilities into sealed, size-capped collaborators before
  deleting the old type.
- 2026-08-04: M5-A removes the default Legacy registration and every Legacy-only execution class.
  The retained core ammo read/command/manual adapters are renamed, moved out of `Backends/Legacy`
  and remain capped at 220 lines. Unsupported Native shapes now fail Registry resolution instead of
  receiving a priority-zero execution fallback.
- 2026-08-04: M5-B uses one behavior path whether performance collection is enabled or disabled.
  Instrumentation is a no-op observer when disabled; reload advancement, fast-path policy, scan
  scheduling, cycle advancement and state transitions remain separate focused components. No common
  backend base, replacement pipeline or service locator is introduced.
- 2026-08-04: M5-C retains the `ShuttleWeaponRuntimeProfiler` call surface as a small facade so
  callers and metric text remain stable, while section, cycle, reload-state, blocker, completion and
  log-interval ownership move to capped stores. The Defense page aggregate similarly delegates typed
  loader availability and combined status projection without changing its read-model contract.
- 2026-08-05: Accept the supplied fresh non-CE report as M5's selection, ordinary-cycle, Pawn reload
  and profiler-decomposition live gate. Both definitions resolve `Supported:native-definition-ready`;
  modules 10/11/16 report `cached=native`, `legacyRuntimeActive=False` and
  `cutoverInvariant=True`. Exact complete cycles are 6mm `12/12` over 33 tracker ticks and both 40mm
  `8/8` over 49 ticks. Pawn reload commits are `272->280`, `272->280` and `976->1000`, all full.
  A later 6mm `7/12` cycle follows the explicit different-map target warning and remains interruption
  evidence, not a cadence regression. This evidence does not substitute for save/load, automatic
  top-off or the CE on/off matrix.

- 2026-08-01: Use an internal registry plus small facet interfaces, not one universal weapon adapter and not a weapon/shield combined backend.
- 2026-08-01: Preserve existing weapon content design while allowing its runtime implementation to be replaced.
- 2026-08-01: Keep current Scribe roots initially; extract behavior rather than splitting persistence for cosmetic file-size reasons.
- 2026-08-01: `LegacyWeaponBackend` is temporary scaffolding only and must be removed inside this ExecPlan. Old save readers may remain after old execution code is deleted.
- 2026-08-01: Reject partial compatibility. Unknown stateful Comp lifecycle produces an adapter-required report.
- 2026-08-01: A backend owns actual shot execution; fire control selects/requests but does not manually emulate every projectile implementation.
- 2026-08-01: Manual commands, runtime continuation, automatic acquisition and UI availability share one structured engagement evaluator.
- 2026-08-01: Use one magazine authority. CE `CompAmmoUser` and core loaded count must never both own/mirror active CE ammo.
- 2026-08-01: Standard Celestial guns should pass through generic Native support; typed Celestial assembly is reserved for special lifecycle/mode classes.
- 2026-08-01: CE support requires a typed conditional feasibility spike before the existing reflection projectile path is removed.
- 2026-08-01: Execute the typed CE feasibility gate before Native cutover. CE magazine ownership,
  caster/owner assumptions and fire-mode APIs are allowed to constrain the later Native facet
  boundaries; the production CE backend still remains Milestone 7 work.
- 2026-08-01: Celestial Arsenal shield integration is frozen and out of scope for the remaining
  weapon milestones. Weapon work may study Celestial weapon code, but it must not introduce a
  shared weapon/shield backend or begin shield adaptation.
- 2026-08-01: Use `Docs/Weapon/CelestialWeaponCompatibilityInventory.md` as the admission table for
  Celestial weapon work. Only a resolved ordinary Verse Verb with an explicitly accepted Comp set
  may enter Native; custom lifecycle/mode types require focused typed adapters, while multi-target
  and world-fire remain rejected until their distinct semantics have dedicated plans.
- 2026-08-01: A final CE-patched gun is CE-owned even when its non-CE Def was a Native candidate or
  used a Celestial custom Verb. A matching CE probe must support or reject it and may not allow a
  lower-priority Native fallback.
- 2026-08-01: Do not introduce a staged ammo ThingOwner unless the immediate broker-to-magazine commit cannot be made deterministic; introducing one expands the task to holder-tree, removal, launch and recovery testing.
- 2026-08-02: Treat the external CE-gun candidate as a generic transaction/lifecycle probe only.
  Installed shuttle 6mm/40mm compatibility requires their own conditional CE Def shapes and must
  preserve their caliber, Def identity and single-magazine authority.
- 2026-08-02: Repair CE cargo visibility by preserving semantic default-filter intent. Refresh
  confirmed default filters from the current storable Def set; never hard-allow CE ammo through a
  player-customized cargo filter.
- 2026-08-01: Milestone 1 introduces only the three hooks the framework actually calls today: ensure-ready, tick and collect-power-demand. Fire/channel/magazine contracts are deferred until their real callers and ownership rules are implemented.
- 2026-08-01: Backend probing is tri-state. `Rejected` from an equal/higher-priority specialized backend blocks lower-priority fallback; `NotApplicable` does not.
- 2026-08-01: The backend binding cache is runtime-only and keyed by installed weapon module Def. No Scribe label or save version changes in Milestone 1A.
- 2026-08-01: Milestone 2 adds exactly one durable field, `lastForcedTargetFailureCode`, and increments weapon runtime save version 6 -> 7. Existing Scribe labels and values are unchanged; old saves load the new field as null.
- 2026-08-01: Manual command acceptance now uses the selected backend's actual attack Verb and the same hostility/range/min-range/LOS/roof/`CanHitTargetFrom` checks as runtime continuation. Rejected commands return a localized reason instead of succeeding and being cleared on the next tick.
- 2026-08-01: The current hostile Thing selector is separated from target-state control. Generic target-source registration is deferred until projectile/CE sources provide a concrete second domain; no one-implementation interface is introduced merely to satisfy a diagram.
- 2026-08-01: Execute Milestone 4A before Native cutover because reload correctness is independent
  of the firing backend and the reported defects are already present in the Legacy path.
- 2026-08-01: Persist one reload executor owner. Automatic-loader start and Pawn claim are mutually
  exclusive; Pawn completion/release must match the exact Pawn Thing ID and Job load ID.
- 2026-08-01: Pair reload power demand and progress by game tick. A rejected demand pauses and
  retries every 60 ticks; an idle retry interval does not advance reload merely because the bus
  recovered after the demand was withdrawn.
- 2026-08-01: Do not guess an auto-top-off threshold or change the current cargo-backed manual
  source during this correctness hotfix. Both alter gameplay/cargo behavior and require their own
  explicit Milestone 4 policy decision and manual matrix.
- 2026-08-01: Milestone 4B sets the automatic-loader-only top-off threshold to 20 loaded ammo
  units, exposes it through global combat settings, and keeps Pawn Jobs ineligible for
  `AutoTopOff` requests.
- 2026-08-01: Pawn manual reload obtains a detached ammo/count/work quote, searches only at
  WorkGiver cadence, and consumes only the carried compatible stack. It does not use or mutate
  shuttle cargo ownership.
- 2026-08-01: Classify Pawn weapon reload as Hauling work. When a `Manual` request has no enabled
  automatic loader, keep it Pawn-owned, throttle the loader recheck and clear the automatic-loader
  blocker; do not relax the loader requirement for automatic or top-off execution.
- 2026-08-01: Milestone 9A changes only per-weapon cards. Global weapon commands and body-wide
  Defense layout redesign remain deferred so the shared header, summary and diagnostics do not
  regress in the first operation pass.
- 2026-08-01: Retain the Defense shield range/recharge controls until Settings exposes equivalent
  per-shuttle commands; the existing global multipliers are not a replacement for those values.
- 2026-08-01: Reuse the main-page module power toggle and Defense action seams. Resolve module
  slots in the detached model and avoid constructing action targets during ordinary card drawing.
- 2026-08-01: Milestone 9B preserves the center overview implementation but removes its page call.
  Its former width becomes a bounded one-to-three-column weapon grid; the right and bottom panels
  retain their existing geometry.
- 2026-08-01: Milestone 9C treats shield radius/recharge speed as current-shuttle configuration in
  the unified Settings hub, not as global combat tuning. Defense hosts read-only right-side panels;
  per-weapon commands remain on weapon cards, and global weapon commands remain deferred.
- 2026-08-01: The unified Settings section owns detached shield working values and an explicit
  apply/reset boundary. It invokes the existing shield UI action seam; the Defense page does not
  retain a second write path. The old shield/action panel classes and overview implementation remain
  compiled for now, but no ordinary Defense-page caller mounts or updates them.
- 2026-08-01: Milestone 9D distinguishes the unchanged shuttle Gizmo row from weapon-group commands.
  Group controls issue existing per-weapon commands only after a click and report one aggregate,
  non-transactional result. Explicit open/hold fire and link/unlink actions avoid mixed-state toggle
  ambiguity; reload and forced-target clearing skip ineligible weapons.
- 2026-08-01: The compact weapon map fixes both the paint-preview request and authored mount
  projection to `Rot4.North`. It never reads the landed shuttle rotation or
  `ShuttlePageDrawContext.PreviewRotation`. The retired large overview remains unhosted.
- 2026-08-01: Milestone 9E supersedes the compact map's north-up presentation with fixed
  `Rot4.East` for both preview texture selection and mount projection; landed orientation remains
  irrelevant. The active weapon host changes from a card grid to one full-width row per weapon.
  A focused read-only ammo drawer visualizes clamped magazine fill and reload progress from the
  detached read model, while existing command drawers continue to own all mutations.
- 2026-08-01: Weapon-row controls use the established cargo-row hover disclosure pattern. Ordinary
  idle drawing exposes information and passive power state only; entering the row reveals the
  existing command buttons without changing their reserved layout or command ownership.
- 2026-08-01: The common three-weapon fit is achieved through fixed compact row geometry and exact
  overflow calculation, not by scaling individual text or suppressing data. Scroll remains the
  fallback for additional weapons and smaller viewports.
- 2026-08-01: Group-button command semantics remain operation-based. Use the established cyan-blue
  selection palette for every emphasized group command instead of semantic per-action colors; do
  not convert batch commands into persisted toggle selections. Remove the east-facing label while
  preserving fixed-east preview/projection behavior.
- 2026-08-01: Implement the approved card mockup as hierarchy and alignment, not literal generated
  pixels. Preserve the compact row size and existing command seams; use localized text actions until
  a complete repository-native icon set exists.
- 2026-08-01: A missing automatic ammo loader is a conspicuous equipment gap on the Defense page,
  so it uses critical red rather than the generic moderate/missing palette.
- 2026-08-01: Defense-page group state pairs use highlight only for the actual common state, never
  for mere command availability. Both choices remain clickable: clicking the highlighted state
  toggles to its opposite, while clicking the unhighlighted state applies that state. Mixed groups
  highlight neither choice. Reload and target clearing remain ordinary one-shot actions.
- 2026-08-01: Keep the Defense tutorial aligned with the visible page rather than preserving steps
  for hidden legacy panels. Its five targets are now the whole-page overview, weapon rows, group
  controls, shield information and east-fixed weapon map. Tutorial copy should invite the player to
  inspect and try controls, explain highlight behavior plainly, and avoid terse system-language.
- 2026-08-01: Milestone 9F copies Celestial Arsenal's compact interaction density, not its turret
  building/runtime implementation. New derivative icons keep the original action semantics but are
  stored under this mod's texture namespace; source assets remain untouched.
- 2026-08-01: Group fire-control mode uses an explicit four-option menu. Mixed current modes have no
  false selected state, automatic and point-defense choices skip unsupported weapons, and batch
  results remain non-transactional and aggregated through the existing group action seam.
- 2026-08-01: The selected-shuttle compound Gizmo is hidden when the detached projection contains no
  weapon controls. Its cached read model refreshes at most once per 60 ticks during selection and is
  invalidated immediately after a successful command.
- 2026-08-01: Keep the compound panel at Celestial's native 150x75 logical size. Increasing height
  would overlap the next Gizmo row because the host exposes width but no custom-height allocation
  contract; widening is unnecessary once the side cells are square and icons fill their cells.
- 2026-08-01: Preserve small gutters between compound-panel cells and make borders host-owned and
  uniform. Normalize icons into square, wide-target and mini-footer transparent canvases, then
  aspect-fit them at runtime; do not rely on stretching unlike source aspect ratios. Use a dedicated
  frameless Defense shortcut so authored module-card chrome is never nested inside button chrome.
- 2026-08-01: Keep disabled-button frames as visible as ordinary frames; communicate disabled state
  through icon/background dimming instead of erasing the cell boundary. Use the same two-unit gutter
  between the three footer cells as between the compound panel's larger blocks.
- 2026-08-02: Restore the authored burst count in `Verb_ShuttleMuzzleShoot` with the narrow
  `ShotsPerBurst -> BurstShotCount` override used by vanilla `Verb_Shoot`. Do not change the base
  class, duplicate the launch path or special-case the 6mm/40mm DefNames. Count successful shuttle
  projectile launches in the dev recorder so configured and observed burst behavior can be compared.
- 2026-08-02: Exercise the user's explicit exception to the existing-weapon design freeze only for
  6mm ammunition logistics: use 6 grams and 0.15 market value per casing-free electromagnetic
  projectile in both corresponding Def types. Do not rebalance damage or penetration.
- 2026-08-02: Treat a player/manual reload, including Reload All, as a request to fill the magazine.
  Each Pawn Job remains one bounded carry and releases its exact claim after commit; a partial commit
  re-requests `Manual`, allowing the WorkGiver to quote and reserve the remaining amount in a new Job.
  Do not loop one Job, retain a source reservation across trips, or infer map-stockpile exhaustion
  from the consumed carried stack.
- 2026-08-02: Loaded ammunition is module-owned runtime payload and must join the same durable map-
  return transaction as construction-cost refunds before a weapon runtime record is deleted. Use a
  narrow internal runtime refund contributor and detached `ThingDef`/count quotes; assembly removal
  and replacement remain the transaction owners. Do not write cargo, create a new ammo holder, or
  let the weapon runtime place Things directly. A positive loaded count with no resolvable ammo Thing
  blocks the mutation rather than silently deleting value.
- 2026-08-02: Treat the decompiled installed CE 16.7.3.0 source as exact-version evidence, not as
  repository source or a stable public API. CE lifecycle calls `VerbTracker.VerbsTick()` exactly
  once; never call `VerbTickCE()` separately.
- 2026-08-02: Do not register a CE magazine backend until a typed conditional adaptation removes
  the stock no-wielder/no-turret error without creating a Pawn reload path or a second magazine
  authority. If that owner adaptation cannot be proven safely, fail closed.
- 2026-08-02: A CE muzzle adapter must replace both shoot-line root and projectile source through
  the compile-proven virtual methods. Setting `Verb_ShootCE.drawPos` alone is visual-only and does
  not satisfy authored shuttle mount parity.
- 2026-08-02: A player reload command means "fill this installed magazine" and has higher continuation
  priority than `RequiredForFire` or `AutoTopOff`. It must not cancel, reclaim, restart or change the
  executor of a trip already in progress. The active request remains the immutable completion record;
  the pending Manual request is consumed only at the completion boundary, where it queues another
  bounded trip if the magazine is still partial. Automatic requests may never downgrade Manual.
- 2026-08-02: Continue CE feasibility with an explicitly deployed, development-only conditional
  assembly before any production backend. Its first purpose is to reproduce stock hidden-host
  ownership and lifecycle behavior using CE's own magazine and one VerbTracker tick. Do not hide the
  known no-Pawn/no-turret error behind a guessed proxy or patch; packaging must reject the probe DLL.
- 2026-08-02: Keep the CE runtime probe independent of `CeleTech_Shuttle.dll`. RimWorld enumerates
  this mod's CE-gated assembly folder before its root folder, so a direct main-DLL reference creates
  an avoidable load-order failure. Host selection is manual DevMode input; production integration
  remains behind the future conditional backend boundary.
- 2026-08-02: Treat CE's runtime `without a wielder` result as an owner-contract failure, not harmless
  log noise. The cast succeeding and the magazine decrementing do not authorize production use of
  the stock hidden owner shape. Do not suppress the message or install a guessed proxy turret; the
  next adapter experiment must also cover `Notify_PostShotFired` at an empty magazine.
- 2026-08-02: Test the now-audited owner contract with a development-only, unspawned
  `Building_Turret` token rooted in the shuttle map. Keep the shuttle as Verb caster and CE's
  `CompAmmoUser` as sole magazine authority. The token may provide only identity plus map/position
  context and must fail visibly if asked to control firing. Runtime last-round success is necessary
  but not sufficient for a production adapter.
- 2026-08-02: Accept the typed owner token for the synchronous last-round branch only. Continue with
  the same token under CE `BurstFire`; require CE-authored shots-per-burst, exact ammo delta, more
  than zero tracker ticks and exactly one completion callback before designing reload staging.
- 2026-08-02: Accept the typed owner token and single `VerbTracker` tick owner for XuanMing's
  ordinary two-shot BurstFire path. Before reload design, freeze only the development runner after
  shot one, save/load CE's untouched `Bursting` Verb, rebind transient references, and require an
  explicit resume command. Do not scribe a second burst countdown in shuttle state.
- 2026-08-02: Treat post-load host availability as a lifecycle boundary. Do not require
  `host.Spawned` or clear durable probe activity during `PostLoadInit`; defer transient owner/caster
  rebinding to a bounded game-tick retry and report terminal failure separately before any Verb tick.
- 2026-08-02: Accept CE-owned active-burst persistence for the XuanMing probe: the loaded CE Verb
  remains the sole burst countdown and magazine authority, while the shuttle layer reconstructs only
  transient owner/caster references. This evidence opens reload-staging and muzzle experiments; it
  does not by itself authorize production backend registration.
- 2026-08-02: For CE reload staging, follow the exact `Building_AutoloaderCE.ReloadFinalize()`
  authority boundary instead of `CompAmmoUser.LoadAmmo()`. The probe may persist a detached source
  grant count solely to test commit/cancel/save behavior, but it may not create a second magazine,
  staging holder, real cargo transaction or CE reload Job. Production must later replace that model
  with the existing rollback-safe cargo withdrawal boundary.
- 2026-08-02: Accept the detached CE-side reload commit boundary after the live XuanMing matrix
  preserved the staged grant across save/load, rolled back an injected magazine mutation, cancelled
  without count loss and committed exact `0 -> 8 -> 24` deltas without CE reload entry points or a
  Pawn Job. This authorizes designing the cargo-to-committer transaction seam, not registering a
  production backend or claiming cargo conservation.
- 2026-08-02: Test CE muzzle geometry with an exact-stock-only transient Verb replacement. The
  development subclass may override the two compile-proven ballistic seams and observe the public
  projectile origin, but it may not copy `TryCastShot()`, mutate shared Verb properties, replace a
  custom CE Verb or claim save compatibility. Production support for a candidate still requires an
  explicitly authored/admitted adapter shape.
- 2026-08-02: Treat CE `drawPos` as insufficient for a non-Pawn shuttle. Stock CE gates its casing
  position on `ShooterPawn != null`, so the typed adapter owns ballistic source injection while the
  shuttle owns its visible muzzle flash. Do not invent a Pawn merely to enter the stock visual path.
- 2026-08-02: Reject the first live muzzle record as mount-parity evidence even though CE used the
  supplied source exactly. Bound development source selection to the host occupied rectangle plus
  two cells, keep the accepted source highlighted during target selection, and report its host
  distance. This hardens only the manual test harness; production still receives the real
  `ShuttleWeaponMuzzleResolver` result through its typed adapter.
- 2026-08-02: Add a separate existing-resolver integration gate instead of promoting the manual
  source selector. Keep `LoadFolders.xml` unchanged because its ordering also controls CE XML/Patch
  priority. Permit a friend-only direct reference from the ignored probe when main types occur only
  in method bodies and require the cold `GetTypes()` gate; retain zero CE references in the main
  assembly and expose only detached installed-weapon/source values.
- 2026-08-02: Accept the supplied integrated muzzle record only for the East-facing Kun Peng's
  installed 40mm `segment-4.slot.1` resolver/projectile subchecks. Reopen its full matrix status
  after slot 3 proved that integer shoot-line-root equality does not establish the origin of CE's
  fractional cover ray. Require exact collision-ray X/Z evidence for all twelve cells.
- 2026-08-02: Preserve CE's obstruction policy when correcting the muzzle consumer. Override only
  the protected collision-check source X/Z, retain CE's computed shot height, and delegate the
  complete hit/cover decision back to CE. A post-fix rejection is treated as real obstruction
  evidence rather than bypassed by the adapter.
- 2026-08-02: Diagnose the post-fix slot-3 rejection by observing CE's existing line cells and
  selected cover Things. Do not add a Dubs-specific exclusion, ignore the shuttle footprint, or
  override CE's Boolean result until the exact blocker is recorded. Keep this tracer development-
  only, bounded to sixteen reported occupied cells and allocation-free outside an explicit probe.
- 2026-08-02: Accept East slot 3 and South slots 1-3 as the first four strengthened muzzle-matrix
  cells. Treat the earlier East slot-3 failures as target-path evidence only: do not add a slot,
  shuttle-footprint or Dubs exception when the current trace proves CE already ignores its caster
  and identifies no plumbing. Require the same full proof for the remaining eight cells.
- 2026-08-02: With user authorization, do not block the next feasibility experiment on West/North
  muzzle repetition after East/South established the typed consumer and existing resolver handoff.
  Keep those eight cells explicitly unverified and in the regression matrix; this is a sequencing
  decision, not an assertion that rotation-specific failures are impossible.
- 2026-08-02: Test real CE reload conservation through one synchronous exact cargo withdrawal and
  caller-supplied commit/rollback delegates. Do not expose cargo holders to CE, reference CE from
  main, persist the withdrawal or reuse irreversible SDK/immediate-consume shortcuts.
- 2026-08-02: Follow Celestial Arsenal's conditional-resolution and single-authority principles,
  not its Pawn reload implementation. CE-off weapons resolve to Native/Core ammunition; CE-shaped
  weapons resolve to a typed CE backend whose active `CompAmmoUser` is the only magazine authority.
  Multiple Celestial CE channels may retain inactive typed snapshots in their focused adapter, but
  common runtime state must not mirror either channel.
- 2026-08-02: Do not patch the existing hidden 6mm/40mm gun Defs into CE shapes while Legacy owns
  execution. Use separate non-placeable CE runtime gun Defs, prove exact installed count/selection
  staging on transient instances first, and write neither the runtime gun nor an authority marker
  until that selected-shuttle preflight passes.
- 2026-08-02: Represent the committed magazine owner with one durable backend ID in the existing
  weapon runtime Scribe root. Missing means Legacy for old saves. Commit the ID only after a
  synchronous CE gun/magazine validation; do not save a Prepared stage or retained backup count,
  and never fall back to Legacy after the ID names CE.
- 2026-08-03: The installed-weapon production single-shot probe passes both 40mm modules and the
  6mm module against a clear target (`inspected=3 passed=3 allPassed=True`). Each shot consumes one
  CE round, emits one completion callback, preserves the Legacy source and uses the existing
  fractional muzzle origin. Retain CE's target rejection as authoritative; the earlier 6mm failure
  was target-specific rather than an ammo, replacement or ownership defect.
- 2026-08-03: Validate production burst cadence with one transient session per installed weapon and
  one ordinary `VerbTracker.VerbsTick()` per game tick. Require exact authored burst count, one CE
  completion callback, unchanged Legacy magazine and muzzle-origin parity before wiring the CE
  firing driver or selecting the CE backend. Do not synchronously fast-forward a burst in a debug
  action, because that would not characterize the production tick contract.
- 2026-08-03: In current CE, `AutoFire` means the full Def-authored burst; `BurstFire` is an optional
  shorter aimed burst gated by `aimedBurstShotCount`. The shuttle's production lifecycle must expose
  a semantic full-burst operation, select `AutoFire`, and derive the expected count from CE
  `ShotsPerBurst` rather than leaking or guessing the third-party enum at call sites.
- 2026-08-03: The corrected installed full-burst probe passes 40mm at `8` shots/`49` tracker ticks
  and 6mm at `12` shots/`33` tracker ticks, with one callback, exact CE deltas, unchanged Legacy
  sources and matching muzzle origins. Move only the one-tick CE `VerbTracker` operation into a
  focused production driver; keep target, power, cooldown and reload orchestration outside it.
- 2026-08-03: Extract backend-neutral warmup, cooldown and firing-power tuning from the Legacy burst
  executor into one stateless cycle policy used by both Legacy and CE. CE target validation receives
  the authored source through a narrow internal validation-muzzle seam before its own
  `CanHitTargetFrom`; this seam cannot launch, consume ammo or advance a barrel.
- 2026-08-03: Validate the production CE target-to-cooldown loop against an isolated weapon runtime
  state and private demand sink before backend selection. The probe may spawn real projectiles but
  must not replace the installed gun, mutate its magazine/targets/cooldown, commit authority, touch
  cargo or submit test watts to the real shuttle power bus.
- 2026-08-03: Accept East/South/West authored-mount rotation evidence and retain the inconclusive
  North record as regression coverage rather than a cutover blocker. Its observed target destruction
  and intervening chunk do not demonstrate a transform defect.
- 2026-08-03: The installed 40mm and 6mm production cycle reports now pass full target, warmup,
  authored burst, callback, cooldown, power and fractional-origin postconditions. Permit the formal
  CE binding only at a complete Legacy cycle/reload idle boundary; a busy weapon stays on its cached
  Legacy binding rather than letting one backend drain another backend's active work.
- 2026-08-03: During the firing-only cutover, expose the CE magazine through a detached read driver,
  preserve common policy toggles, fail reload explicitly and block removal of positive loaded CE
  ammunition. Cargo refill and exact refund remain Milestone 5; no temporary driver may consume,
  place or silently discard cargo ammunition.
- 2026-08-03: Route manual reload through a required backend facet so Legacy behavior is preserved
  while CE owns its magazine transaction. CE cargo reload synchronously withdraws an exact grant,
  stages the same delta in `CompAmmoUser`, then finalizes cargo; rejection rolls the magazine back
  before the existing cargo recovery chain runs. Pawn reload stages the exact magazine delta before
  consuming the matching carried stack and rolls back on failure. Loaded-module removal only quotes
  the exact CE `AmmoDef` and count; the existing durable refund transaction owns placement/recovery.
- 2026-08-03: Preserve the existing Manual fill-magazine contract during CE cutover: a retained
  partial Manual request blocks firing until completion or explicit Cancel Reload, while waiting
  AutoTopOff remains non-blocking. The live cancel/fire record proves the command releases the
  already-loaded rounds without changing CE magazine authority.
- 2026-08-03: Record reload intent separately from reload transport. The `467 -> 967` cargo commit
  was initiated by the player's Manual Reload command and validates that transaction path; it must
  not be counted as automatic `AutoTopOff` trigger evidence.
- 2026-08-03: Accept the CE loaded-removal refund gate from the exact pre/post conservation chain:
  module-10 `280/280` plus cargo 0 becomes an absent module-10 plus cargo 280, while the surviving
  40mm runtime remains CE-authoritative and core-empty.
- 2026-08-03: AutoTopOff may be requested while a burst is active but cannot own reload work until
  the firing cycle becomes idle. Calculate the committed deficit from the CE magazine at transaction
  time; the live `278` baseline followed by `271 -> 280` and cargo `280 -> 271` proves that the
  intervening burst consumption is preserved rather than overwritten.
- 2026-08-03: Accept functional Pawn reload persistence from a pre-save claimed module/executor and
  a post-load exact `pawn commit` for that same module, even if the paused post-load selection report
  was missed. Require a final selected report separately for request and authority postconditions.
- 2026-08-03: Close installed CE Milestone 5 when the retained Manual request completes the second
  exact module-18 Pawn trip without another Reload command. The consecutive `0 -> 40 -> 80` commits
  supply partial-stack conservation and continuation evidence; the earlier cancel-then-fire run
  already covers releasing a retained partial request.

## Outcome / Handoff

The disappearing HPJ-L01 beam fix is live-confirmed. Runtime evidence shows the weapon starts and
completes bursts, and the user reports both continuous beam rendering and save/load during an active
attack work without issue. The two-instance effect host therefore remains accepted without per-tick
Mote allocation. M6-B still needs a properly selected runtime report, one uninterrupted high-health
target cycle for pulse/cooldown evidence, fixed enabled-power observation, muzzle/rotation review,
probabilistic impact-spark review and target-change/stop cleanup before the full laser acceptance
matrix is closed.

The HPJ-L01 manual-target failure caused by specialized backend non-admission is fixed and deployed.
The replacement command had removed the old 40mm correctly; the resolved laser gun was then rejected
only because its inherited passive vanilla Comps were omitted from the exact-shape policy. The policy
and automated contract now include those two precise passive Comps while continuing to reject every
unknown lifecycle. Release/content gates pass. A cold restart and selected-shuttle runtime report
showing `inspected=1 ready=1 allReady=True` remain the live closure check.

The HPJ-L01 module now uses matched flavor copy in its default Def, English translation and
Simplified Chinese translation. It credits 天工铸造/Celestial Arsenal, states the exact 2 kW enabled
draw, and communicates that the weapon needs no ammunition. Content and focused whitespace checks
pass; no gameplay, framework, runtime or save data changed.

The supplied startup error attributable to this mod is corrected. RimWorld rejected the hidden
particle-lance gun because `CT_Shuttle_Weapon_HPJ_L01` ended in a digit; it is now
`CT_Shuttle_Weapon_HPJ_L01Emitter` everywhere the live Def, module reference and translations need
it. The module DefName and visible HPJ-L01 name are unchanged, and no framework/superclass/runtime
state was added. Full content validation passes with zero failures, including a new generic guard
for this RimWorld 1.6 ThingDef rule. A cold game restart is required to verify the startup log clears.

Milestone 3-A shadow Native source is implemented. The main Registry now contains a priority-10
Native candidate, but its factory cannot return `Supported` or construct a production binding in
this slice. Focused classes inspect immutable definition shape, create/rebind only the proven
hidden-gun form, tick only `VerbTracker`, start only caller-reserved native casts, inject the shared
muzzle source and expose one stable `primary` channel. No saved field, Def, target rule, magazine,
reload path, UI or selected backend changed. Automated Release/content/whitespace gates pass. The
fresh non-CE report now passes both authored definitions at `2/2` while confirming
`productionSelection=false`, so M3-A is complete. The next gate is the Milestone 0 non-CE cadence/
save baseline; M3-B selection and the actual 6mm/40mm Native cutover remain prohibited until that
baseline is recorded.

The first non-CE cadence capture now proves one exact 6mm cycle and one exact cycle from each of two
40mm modules. A cross-map target transition interrupted the next 6mm burst after 7/12 observed
projectiles, and capture stopped before the final three started cycles completed. Native remains
unselected; one clean additional cycle per family and the focused pre-cutover save/load capture are
still required.

The follow-up capture supplies that clean additional cycle for 6mm and both 40mm modules with exact
repeat timing, projectile count and ammunition reservation. The pre-Native cadence gate is closed.
Native remains unselected until the focused Legacy idle/active-cycle save/load baseline is recorded.

The following idle save/load run preserves both 40mm magazines at `272/280`, the 6mm magazine at
`976/1000` and all three hold-fire settings, then produces exact complete post-load cycles from both
families. Idle persistence/rebind is closed. Native remains unselected until one active 40mm burst is
saved and resumed without a duplicate reservation or hidden-gun/Verb failure.

The first active-burst capture proves the selected 40mm reserved `264 -> 256` before save and still
held `256/280` after load. It ran only one post-load tick before hold fire paused the pipeline ahead
of the Verb tracker, so it neither proves nor disproves burst resume. The same save can close the gate
by running briefly with fire open and capturing completion before any later start.

That rerun now closes the gate: the deserialized Verb fires seven remaining projectiles and completes
at unchanged `256`, then waits 21 ticks before a new cycle reserves `256 -> 248` and completes 8/8.
The full pre-Native cadence, idle persistence and active-cycle persistence baseline is recorded.
Milestone 3-B production selection/cutover is authorized; Native is still unselected in the currently
deployed assembly until that source change is implemented and validated.

Milestone 3-B production source is now implemented and deployed by the Release build. Eligible
single-Verb/core-magazine weapons resolve the priority-10 Native binding; the same shared cycle policy
now invokes only the selected Native host and Native reservation-to-cast transaction. Native ticks
one Verb tracker, injects the authored muzzle, reserves/refunds the core magazine exactly once, and
exposes stable `primary` channel plus selected-shuttle cutover diagnostics. No Def, save label, target
rule, reload policy, cargo owner or CE assembly contract changed. Automated Release/content/
whitespace gates pass. The fresh non-CE report proves `cached=native`,
`legacyRuntimeActive=False` and `cutoverInvariant=True` for all three installed weapons. Exact clean
6mm/40mm cadence records match the accepted Legacy baseline, and the user confirms the remaining
uninterrupted 40mm repetition plus idle full-restart and active-burst save/load ordering without
duplicate reservation or rebind failure. Milestone 3 is closed; the next implementation boundary is
the remaining Milestone 4 magazine/reload decomposition before global Legacy removal in Milestone 5.

Milestone 4-C1 source is implemented. The old `IShuttleAmmoSource` and weapon-aware cargo/logistics/
Pawn source classes are replaced by `ThingDef`-only supplies. A stateless resolver is now the sole
constructor of those adapters, and `ShuttleWeaponAmmoTransferCommitter` owns the paired synchronous
source consumption plus exact core-magazine delta with rollback on zero-consume/exception paths.
`ShuttleWeaponReloadService` still owns the remaining coordination and policy temporarily, but no
longer imports the cargo broker, selects concrete supplies or mutates the reload magazine directly at
completion. Release/content/whitespace validation passes. No save, Def, CE, UI, holder or launch
contract changed.

Milestone 4-C2 source is implemented without a replacement superclass. A 101-line read-only
definition catalog owns authored ammo lookup, while the sealed 169-line `CoreMagazineDriver` is the
runtime boundary for non-CE initialization, selected-ammo mutation, load deficit quotes, fire-cycle
reservation/exact rejection rollback and transfer load/rollback deltas. Native and Legacy
composition share one driver instance per binding; reload completion, read/command/manual paths,
power projection, removal refund and CE's pre-transfer source initialization route through it. The
old reload service drops from 1260 to 1091 lines and no longer exposes or implements core-magazine
transaction APIs, but it deliberately remains temporary; at the C2 boundary request/progress/retry/
manual-Job policy was still combined. Release/content/whitespace gates pass. No save, Def, CE live-magazine,
cargo, holder, launch or UI contract changed.

Milestone 4-C3 source is implemented as one 206-line static pure policy, not a stateful service or
base class. It replaces the old top-off/request helpers and owns only request priority/inference,
failure action, retry delay, top-off eligibility and partial-continuation decisions over detached
inputs. `ShuttleWeaponReloadService`, CE cargo/Pawn continuation and the profiler now consume those
decisions; mutation stays with the existing coordinators. The old service drops from 1091 to 1051
lines. Release/content/whitespace gates pass, and no save, Def, CE magazine, cargo, holder, launch or
UI contract changed. The next M4 slice is reload-coordinator extraction; manual Job ownership remains
a separate later slice. Final M4 closure still requires old-service deletion and focused live empty/
partial/full cargo plus Pawn conservation checks.

Milestone 4-C4 source is implemented as one sealed 249-line state/scalar coordinator, not a new
reload superclass. It owns common request queue/priority, cancellation, effective/completion intent
memory, automatic executor claim, admitted progress and failure/retry transitions. Core ammo commands
now request/cancel through that boundary directly, while both production composition roots share the
same coordinator with the temporary reload orchestration service. The old service drops from 1051 to
942 physical lines. Its remaining completion/resource and Pawn Job responsibilities were not moved
into the coordinator; those stay as separate later M4 slices. Release/content/whitespace gates pass,
and no save, Def, CE magazine, cargo, holder, launch or UI contract changed. Final M4 closure still
requires old-service deletion and the focused live conservation matrix.

Milestone 4-C5 source is implemented as a sealed 143-line synchronous transaction plus a 113-line
detached result, not another reload manager. It quotes the current core-magazine deficit against one
neutral supply, delegates the exact paired mutation to `ShuttleWeaponAmmoTransferCommitter`, applies
only terminal success/failure state and returns the facts needed by outer continuation/telemetry.
Automatic-loader and core Pawn completion share this boundary; CE remains on its distinct typed live-
magazine transaction. The old service drops from 942 to 834 physical lines and no longer calls the
transfer committer or mutates `FinishReload`/`FailReload` directly. Retry, partial continuation,
profiling and Pawn Job orchestration remain separate. Release/content/whitespace gates pass, with no
save, Def, cargo ownership, holder, launch or UI contract change. Final M4 closure still requires
old-service deletion and the focused live conservation matrix.

Milestone 4-C6 completes the requested decomposition: `ShuttleWeaponReloadService.cs` and its compile
include are deleted, and no C# source references the type. The former responsibilities now reside in
six sealed, dependency-capped components ranging from 47 to 222 physical lines: loader discovery,
automatic admission, automatic execution, request routing, completion aftermath and core Pawn manual
reload. The Native/Legacy composition roots share the same magazine, coordinator, supply resolver and
completion transaction while injecting only narrow caller-facing facets into Tick/Burst/manual/read
paths. Automated Release/content/whitespace gates pass. No replacement superclass, base class or
service locator was introduced, and no save, Def, CE magazine, cargo ownership, holder, launch,
targeting, firing or UI contract changed. Source decomposition is complete; parent M4 acceptance now
requires only the focused live non-CE empty/partial/full cargo plus Pawn conservation matrix.

- Current state: source/API characterization, Milestone 1A runtime-dispatch isolation, Milestone 2A
  shared engagement/manual-command repair and Milestone 4A reload-state correctness are
  implemented. Existing weapons still execute the Legacy firing chain through the registry, but
  reload progression, power admission and Pawn execution ownership are hardened behind focused
  helpers.
- Milestone 2C-B handoff: a typed, development-only CE runtime probe is built and locally deployed
  behind the CE load-folder condition. It persists only its own test hidden gun/session, records CE
  owner/magazine/mode/cast/tick/reload state, and is excluded from releases. The documented fire,
  save/load and detached reload-staging matrices pass. Exact-stock muzzle injection and actual
  projectile-origin capture are implemented and await the authored rotation/mount RimWorld matrix;
  real cargo-backed reload remains a separate experiment.
- CE runtime evidence proves shuttle-caster cast acceptance, exactly-once magazine consumption,
  last-round completion, ordinary multi-tick BurstFire and active-burst save/load/resume through the
  typed owner token. It still rejects the stock magazine owner shape because CE emits a hard
  no-wielder/no-turret error. Exact muzzle parity remains open.
- The follow-up save/load evidence closes idle post-shot persistence: CE magazine count, selected
  ammo, fire mode and aim mode survived with one callback and no duplicate consumption. It does not
  by itself prove cargo-transaction persistence; active-burst and detached reload-staging
  persistence have now passed their separate gates.
- The development probe now contains the next bounded owner experiment: a separate last-round
  action attaches an unspawned typed turret token without changing shuttle inheritance or spawning
  another map building. Its XuanMing run proves `1 -> 0`, one callback, valid owner context and no
  CE owner/token error for that synchronous branch.
- A separate BurstFire action is built for the next manual gate. It must prove the XuanMing two-shot
  burst consumes exactly two rounds over the authored ten-tick interval with one callback. The
  supplied run now proves that path.
- The next deployed scenario holds tracker ticks after shot one so an active CE Verb can be saved
  and loaded deterministically. It records public Verb state, requires explicit post-load resume,
  and still leaves CE as the only burst/magazine authority. No production CE backend is registered.
- Its first load exposed and now fixes a probe-only lifecycle defect: CE's burst survived, but the
  host was not yet spawned during `PostLoadInit`. The revised probe preserves loaded activity and
  delays transient rebinding until the game-tick boundary. The corrected load and explicit resume
  now complete the remaining shot after ten tracker ticks with exact two-round total consumption
  and one callback, closing active-burst persistence.
- The next development-only reload probe is implemented as a separate session and direct CE
  magazine committer. It models an already-withdrawn source grant as a persisted count, supports
  insufficient/exact staging, cancellation, injected post-mutation rollback and partial/full commit,
  and never invokes CE reload entry points. Its documented XuanMing matrix now passes exactly; it
  still does not prove real shuttle-cargo conservation or recovery.
- The muzzle probe is now a separate transient session with a typed stock-Verb replacement. It
  redirects range/LOS and final CE projectile origin to a manually selected exact source, records
  the actual launched projectile origin and draws a development-only flash there. After the first
  live record accepted an obviously remote manual source, the selector now shows a bounded cyan
  area, rejects remote points, retains an exact source marker/line while choosing the target, and
  reports `sourceDistance`/`sourceNearHost`. It is compiled, deployed and release-excluded, but
  still needs the corrected in-game rotation/mount matrix and does not establish a persistent
  production adapter.
- The follow-up integrated action now selects an installed shuttle weapon and calls the original
  `ShuttleWeaponMuzzleResolver` after target selection. Its detached source is passed unchanged into
  the typed CE consumer and reported as `sourceMode=existing-resolver` with module/Def/slot/fallback
  provenance. The cold assembly gate and post-main adapter binding pass. East slots 1 and 2 retain
  resolver/projectile partial evidence; the strengthened exact collision-ray requirement reopens
  the complete twelve-cell matrix before production work.
- The latest East/slot-3 evidence confirms exact fractional ray injection yet still fails CE line
  acceptance on two earlier target paths with different candidate guns. The deployed bounded line
  tracer has since recorded a successful East slot-3 path and all three South mounts. Those four
  records close 4/12 strengthened matrix cells and show CE correctly ignoring the shuttle caster;
  no plumbing appears in their cover traces. The next handoff is East slots 1-2, then all three West
  and North mounts, using the same probe and full completion-record requirements.
- The next development handoff is now deployed: start an empty owner-token reload session, place its
  selected CE ammo in shuttle cargo, run `CE reload probe: inject cargo rollback`, then run
  `CE reload probe: commit from shuttle cargo`. The first must preserve both cargo and magazine; the
  second must report identical positive cargo/CE deltas. No ordinary tick or production backend is
  involved. Candidate selection and the start/report records display the exact CE ammo Def and
  AmmoSet and now state that the selected gun is a temporary external probe candidate, not installed
  6mm/40mm armament.
- The first rerun selected the CE mechanoid minigun, but the otherwise-default cargo-region filters
  in `test1.rws` omit every late-enabled CE AmmoDef. The missing-cargo branch therefore passes only
  as generic transaction evidence. `plans/CE_AMMO_CARGO_VISIBILITY_EXECPLAN.md` now refreshes
  confirmed default filters while preserving custom filters; rerun rollback/commit after its live
  migration check. This does not authorize 7.62mm for the shuttle's installed weapons.
- Repository changes: internal backend registry/binding/facets; temporary Legacy composition drivers; shared engagement result/evaluator; split identity, ballistic, automatic-range and selector classes; exact manual command runtime context; persisted target-loss diagnostic and detached UI/tooltips; explicit project compile includes; this ExecPlan.
- Validation: after Milestone 4A the combined Release build passes with 0 warnings/0 errors.
  Content validation passes with 168 XML files, 19 required assets, 3397 matching English/Chinese
  keyed entries and 0 failures. `git diff --check` passes apart from repository line-ending
  conversion warnings. RimWorld manual reload tests remain pending.
- Milestone 4B validation: the combined Release build passes with 0 warnings/0 errors. Content
  validation passes with 168 XML files, 19 required assets, 3399 matching English/Chinese keyed
  entries and 0 failures. `git diff --check` passes with line-ending conversion warnings only.
  Map-haul interruption and live-burst top-off timing still require the in-game manual matrix.
- Milestone 9A adds localized fire-control purpose, ammunition, magazine/stock, reload progress and
  reload-policy rows to each weapon card. Direct target, hold/open-fire, reload/cancel and focused
  fire-control actions now sit on the card; module enablement reuses the established main-page
  power icon and command seam. Shared header/summary/diagnostics and all-weapon controls are
  unchanged. Release build, content validation and whitespace checks pass; manual RimWorld visual
  and interaction verification remains pending.
- Milestone 9B removes the center overview only from the Defense page call/layout. Its code remains
  available, but ordinary Defense drawing no longer requests the shuttle paint preview or draws
  weapon hotspots. The weapon panel now occupies the released width and lays cards out in a bounded
  responsive grid. Release build and whitespace validation pass; manual UI-scale verification is
  pending.
- Milestone 9C replaces the right-side shield controls with read-only shield information and the
  duplicate selected-weapon command area with read-only weapon details. Per-shuttle shield radius
  and surface-shield recharge speed now live under the unified Settings hub's current-shuttle group,
  using detached working values plus the existing command-backed shield actions. No global weapon
  buttons were added. The Release build passes with 0 warnings/0 errors; content validation passes
  with 168 XML files, 19 required assets, 3423 matching English/Chinese keyed entries and 0 failures;
  `git diff --check` reports line-ending conversion warnings only. Live RimWorld layout, slider apply,
  and card-action interaction checks remain pending.
- Milestone 9D adds a six-button all-weapon panel above shield information, while leaving the top
  shuttle Gizmo/header and summary untouched. The common three-weapon layout now selects three card
  columns instead of leaving one empty card-sized cell. The former selected-weapon information host
  is replaced by a selectable compact weapon map whose paint preview and mount coordinates are both
  fixed to north. Batch target lists and commands are allocated only on click, results are aggregated,
  and ordinary map/group drawing uses cached mount metadata plus detached scalar scans. The combined
  Release build passes with 0 warnings/0 errors; content validation passes with 168 XML files,
  19 required assets, 3441 matching English/Chinese keyed entries and 0 failures;
  `git diff --check` passes with line-ending conversion warnings only. Live north-up alignment,
  three-column readability and partial batch failures remain manual checks.
- Milestone 9E replaces the active card grid with full-width weapon rows and adds a localized
  ammunition block containing ammo type, loaded/capacity values, a magazine fill meter, map reserve
  count and reload progress when active. The compact map is now fixed east for both paint preview
  and authored mount projection, independent of landed rotation. The old card and large-overview
  code remains compiled but unhosted. Per-weapon command buttons now follow cargo rows and render
  only on row hover; the idle row keeps a passive power indicator and stable geometry. The combined
  Release build passes with 0 warnings/0 errors;
  content validation passes with 168 XML files, 19 required assets, 3444 matching English/Chinese
  keyed entries and 0 failures; `git diff --check` reports line-ending conversion warnings only.
  Live row readability, scroll behavior, east-facing hotspot alignment and button interaction
  remain manual checks.
- Milestone 9E density follow-up reduces each active row to 114 logical units with a 120-unit pitch,
  moves reload policy into the formerly redundant fire-control heading area, and calculates exact
  list extent without a trailing gap. Three weapons now occupy 354 logical units; no scrollbar rail
  is reserved when they fit. The combined Release build still passes with 0 warnings/0 errors and
  `git diff --check` reports line-ending conversion warnings only. Live 150%-scale confirmation
  remains pending.
- Milestone 9E right-column follow-up gives the hold-fire and fire-control-link pairs real selected
  states: highlight reflects the common current state, mixed states highlight neither choice, and
  both choices remain clickable. Clicking the selected state toggles to its opposite; clicking its
  unselected peer applies that state. Reload and target clearing remain visually ordinary one-shot
  commands. The compact map no longer displays the east-facing badge and uses the recovered space
  for its preview; both preview and mount coordinates remain fixed east. The combined Release build
  passes with 0 warnings/0 errors; content validation passes with 3453 matching English/Chinese
  keyed entries and 0 failures; `git diff --check` reports line-ending conversion warnings only.
  The Defense tutorial now follows the five visible page regions and explains the state-pair,
  hover-action, shield-settings and east-fixed map behavior in softer task-oriented language. Live
  color contrast, tutorial placement, state-pair interaction and map framing remain manual checks.
- Milestone 9E weapon-row visual follow-up implements three aligned zones with subtle dividers,
  compact localized fire-control purpose text, an unboxed ammunition hierarchy and a unified
  hover-only action rail. Row height/pitch remain 114/120, so the common three-weapon fit is
  unchanged. The combined Release build passes with 0 warnings/0 errors; content validation passes
  with 168 XML files, 19 required assets, 3446 matching English/Chinese keyed entries and 0 failures;
  `git diff --check` reports line-ending conversion warnings only. Live visual review remains pending.
- Milestone 9E metric follow-up changes only the missing automatic-loader severity from moderate to
  critical red. The combined Release build passes with 0 warnings/0 errors and `git diff --check`
  reports line-ending conversion warnings only.
- Milestone 9F adds a 150x75 selected-shuttle compound fire-control Gizmo with open fire, hold fire,
  shared forced-target designation, forced-target clear, explicit group mode, fire-control link/
  unlink, reload-all and direct Defense-page actions. It uses eight shuttle-owned panel icons on
  slot-specific transparent canvases, fixed inter-cell gutters and uniform host-drawn borders,
  keeps Defense-page layout and weapon/save/backend behavior unchanged, and routes writes through
  existing per-weapon commands. The combined Release build
  passes with 0 warnings/0 errors; content validation passes with 168 XML files, 19 required assets,
  201 texture references and 3453 matching English/Chinese keyed entries; `git diff --check` reports
  line-ending conversion warnings only. Live Gizmo interaction and visual review remain pending.
- Milestone 0 static characterization now includes an executable Celestial compatibility inventory;
  the early typed CE compile feasibility gate is also complete. Neither registers production
  Celestial/CE behavior, and Celestial shield work remains frozen.
- The supplied live profile exposed a manual-reload routing defect before Native cutover. The 6mm
  request now enters the Hauling WorkGiver without requiring Crafting work or presenting the absent
  automatic loader as a manual blocker. Live confirmation with map-stockpile ammunition remains.
- The next supplied 6mm live capture exposed a shared custom-Verb contract defect: authored burst
  counts were displayed but not executed, while full-burst ammunition was consumed. The Legacy
  shuttle muzzle Verb now executes the authored 12-shot 6mm and 8-shot 40mm bursts and records the
  observed projectile count. The authorized 6mm projectile-only mass/value change is also applied;
  live cadence and projectile-count confirmation remains part of the Milestone 0 manual gate.
- The supplied Reload All profile then showed one full and two partial completions, with both partial
  chains stopped by manual-command completion rather than source exhaustion. Manual completion now
  clears the request only on a full magazine or failure; a successful partial commit releases the
  current Pawn claim and leaves a fresh manual request for the next bounded haul. Release build passes
  with 0 warnings/0 errors; content validation passes with 168 XML files, 19 required assets,
  201 texture references and 3453 matching English/Chinese keyed entries. Live verification should
  confirm repeated partial completions followed by a full completion and zero `stopped manual` events.
- Loaded core-magazine ammunition now joins module construction refunds for replacement and the
  durable pending-refund holder for ordinary removal before the old runtime record is deleted. A
  narrow internal contributor makes this reusable by future runtime modules without giving weapon
  code cargo/placement ownership; the CE backend must later quote its own sole magazine facet through
  the same seam. Automated build/content/whitespace validation passes; live refund placement and
  failure-retry verification remains pending.
- The latest installed CE DLL is decompiled outside the repository at
  `D:/Document/Riwmrold/CombatExtended-16.7.3.0`. Its full-source audit resolves Tick ownership,
  proves typed muzzle override seams, and exposes the stock hidden-host magazine error as an
  explicit backend blocker. The CE feasibility project and combined Release build both pass with
  0 warnings and 0 errors.
- Dev-only `WeaponReloadBaseline` completion records now identify module, weapon, request/executor,
  source, ammo, before/after/capacity, committed count and retained request. Dev-only
  `WeaponRefundBaseline` records quote loaded ammunition before mutation; both paths return before
  formatting or additional source counting when detailed diagnostics are disabled.
- Reload All no longer skips a non-full Core magazine merely because an automatic request already
  owns or awaits one trip. The player command raises only the pending intent; request priority is
  monotonic, the active executor/claim remains unchanged, and the existing completion boundary queues
  bounded Manual continuations until full. No save field, holder, cargo transaction, Def, CE magazine
  path or module-replacement ownership changed.
- The installed-weapon CE plan's Milestone 1B now routes detached ammo reads, player ammo commands
  and removal-refund quotes through three required backend facets. Legacy adapters preserve current
  gameplay and save data; Pawn reload Job execution remains explicitly Legacy until the cargo-backed
  authority cutover. Main, feasibility and runtime-probe Release builds pass with 0 warnings/errors,
  and content validation passes 171 XML files with 0 failures.
- Next executable sequence: add the conditionally loaded production assembly and prove registration
  plus CE-on/CE-off cold load. Do not attach a live CE magazine until the explicit single-authority
  transfer milestone. The remaining cadence/muzzle probe matrix stays as regression evidence and
  the UI targeter-hover read port remains independently optional.
- The conditional production assembly is now built and packaged. It registers a typed CE factory,
  recognizes only the authored 6mm/40mm CE Def relationships, and deliberately reports
  `authority-cutover-pending`, so the complete Legacy binding remains selected. Main/production/
  feasibility/runtime-probe builds pass with 0 warnings/errors; automated metadata validation keeps
  the main DLL CE-neutral; the release zip includes the production DLL and excludes the development
  probe. The current hard gate is a CE-on and CE-off full RimWorld restart plus the CE production
  backend DevMode registration report. Do not start magazine authority transfer before that passes.
- The first production cold start failed before bootstrap: Mono found the conditional DLL but
  scanned it before the main folder and could not resolve its internal backend interface. The log
  records `ReflectionTypeLoadException`/`IShuttleWeaponBackendFactory`. `LoadFolders.xml` now orders
  base `/` before `1.6/CombatExtended`; the friend identity and local assembly metadata are correct.
  Repeat the full CE-active restart before changing any backend authority code.
- The corrected CE-active restart now passes. The production shell registers successfully; both
  authored module Defs report `authority-cutover-pending`; Registry selects `legacy` with
  `legacy-runtime`. No typed authority is active. Complete one CE-off full-process restart and
  confirm the conditional assembly produces no load/missing-reference error before Milestone 3.
- The CE-off cold restart also passes, closing the production registration gate. The next deployed
  action is `CE installed magazine transfer: preflight selected shuttle`. It validates the exact
  authored 6mm/40mm CE runtime Def, AmmoSet, capacity and source-count conservation on transient
  guns only. Main/production builds pass with 0 warnings/errors, content validation passes 172 XML
  files and 21 required runtime assets, and the release dry-run contains 394 files. A successful
  per-module live report is required before adding any durable magazine authority marker.
- The installed preflight passes `3/3`: both 40mm `240/280` magazines and the empty 6mm `0/1000`
  magazine stage exactly into separate CE guns while the core source remains unchanged. Save
  version 9 now carries one backend authority discriminator, and a focused synchronous writer
  transfers gun/count/selection only while weapon and reload executors are idle. It keeps queued
  reload intent and player policies, blocks the direct Legacy Pawn Job path after CE ownership,
  and retains no durable backup or Prepared state. A new selected-shuttle DevMode action commits
  and immediately rolls back the real installed-state boundary before any tick/save can interleave.
  Combined Release build and 172-file content validation pass; the transaction probe is the next
  live gate. Registry still selects Legacy until CE firing and reload facets are complete.
- The installed commit/rollback probe passes `3/3` with full `280`, `280` and `1000` magazines;
  authority changes to CE and back to Legacy while every source gun/count/selection is restored.
  The next isolated production layer now contains a minimal CE magazine owner, a custom authored-
  muzzle `Verb_ShootCE`, exact-stock Verb installer and shot-start lifecycle. Unlike the development
  integration port, its projectile hot path is pre-bound to module/slot/runtime references and
  performs no controller lookup or profile read. A new transient SingleFire action verifies all
  three installed weapon shapes without committing authority; this is the next live gate.
- The first production shot run passes both 40mm paths (`280 -> 279`, callback 1, exact projectile
  origin, unchanged Legacy source) and safely rejects 6mm before consumption (`1000 -> 1000`).
  Because the transient Verb is freshly Idle, Verse's `TryStartCastOn` contract narrows the result
  to CE `CanHitTarget=false`, not owner or ammo failure. The follow-up preserves CE's decision and
  adds only failure-path reporting of CE's reason plus range and concrete line-cover cells; no
  successful-shot or ordinary-tick overhead is added. A clear-cell rerun is required.
- The later family-level cycle evidence closes the transient firing gate: installed 40mm
  `module-11` completes 8 shots over 49 tracker ticks with one callback and exact origin/power
  parity; installed 6mm `module-16` completes 12 shots over 33 tracker ticks with one callback,
  `ce=1000->988`, unchanged core source, `1400/1400` peak watts and `passed=True`.
- Formal CE firing/muzzle cutover source is now deployed. Registry may select the typed binding for
  authored weapons only at an idle Legacy authority boundary or for an already-authoritative valid
  CE runtime gun. Lifecycle performs the synchronous single-authority transfer and rebind; focused
  facets own CE tick, forced-target evaluation, firing demand, detached ammo projection, policy
  commands and a temporary loaded-removal guard. Cargo refill and positive CE refund remain absent
  and fail closed. Combined Release build passes with 0 warnings/errors, content validation passes
  172 XML files and 21 required assets with 0 failures, and whitespace validation reports only the
  existing line-ending warnings. Ordinary installed fire and idle save/load are the next live gate.
- The first production `test1` load closes the idle Legacy-to-CE transition gate for all three
  installed weapons. Both 40mm modules report `280/280`; the 6mm module reports `1000/1000`; every
  module has `authority=combat-extended`, `coreAmmo=<none>:0`, the matching CE runtime gun and
  Registry selection `combat-extended` with `Supported:ce-authority-active`. No lifecycle warning
  appears. This is not yet a CE-owned save/rebind test: ordinary 40mm/6mm fire, save while idle,
  full restart, authority re-report and repeated ordinary fire remain the Milestone 4 live gate.
- Ordinary installed-state combat consumes the authoritative CE magazines while core state stays
  empty: the supplied pre-`test2` report records `269/280`, `274/280` and `883/1000`, all with the
  matching CE runtime gun and Registry binding. The following load exposes three Verse
  `Replaced verb CombatExtended.Verb_ShootCE/...` warnings because the tracker saved the runtime-
  installed `CeWeaponMuzzleVerb` while the runtime-gun Def still authored the stock concrete type.
  Both conditional Defs now author the custom Verb directly, and content validation asserts that
  exact contract. Release build passes with 0 warnings/errors and content validation passes 172 XML
  files/21 assets with 0 failures. Fully restart, load `test2`, select the shuttle, require no new
  replacement warning and record preserved module counts before repeating ordinary fire.
- The clean post-fix `test2` report restores exact pre-save counts `269/280`, `274/280` and
  `883/1000`, with all three modules still CE-authoritative, matching their runtime guns, empty in
  core and selected by Registry; the supplied record contains no new replacement warning. The
  following 2,500-tick profile records positive weapon firing demand and 10,000 valid/zero invalid
  power-dispatch bindings. Since the compound fire-control surface cannot reliably isolate exactly
  one cannon for one burst, isolated probe evidence remains authoritative for exact 8/12-shot
  cadence and ordinary combat is accepted for authority/consumption continuity. Installed CE
  Milestone 4 is closed; cargo reload/refund is next.
- Installed CE Milestone 5 source is deployed. The main runtime now requires a backend manual-reload
  facet; Legacy wraps its existing service, while the conditional CE assembly owns cargo/Pawn reload
  execution, power admission, read projection and exact refund quotes without introducing CE types
  into the main assembly or a second ammunition count. Cargo commits remain synchronous at work
  completion, so no withdrawn grant crosses a save boundary. Release build passes with 0 warnings/
  errors and content validation passes 172 XML files and 21 required runtime assets with 0 failures.
  Live basic Pawn commits now pass for both families. Module-16 also proves Cancel Reload restores
  firing from a partial magazine and then completes a manually requested cargo commit with exact
  `magazine=467->967`, `cargo=500->0`, retaining CE authority, empty core state and a cleared reload
  executor. The separate no-command AutoTopOff record then commits exactly
  `magazine=271->280`, `cargo=280->271` after the active burst reaches idle. The remaining gate is
  module-18's pre-save Pawn claim resumes after load and commits exactly `0->40`; its retained Manual
  request then commits a second exact `40->80` trip without another command. Together with the prior
  cancellation result, this closes partial continuation/interruption and installed CE Milestone 5.
  Loaded module-10 removal refunds its exact 280 CE rounds to cargo while the surviving 40mm runtime
  remains CE-authoritative and core-empty; firing isolation is not part of this gate. Milestone 6
  read-model/Legacy execution-gate source is now implemented and automatically validated. The
  remaining child gate is a fresh CE process showing real Defense reload controls plus
  `cached/selected=combat-extended`, `legacyRuntimeActive=False` and `cutoverInvariant=True` for
  each authored installed module. This does not close the parent global Legacy-removal milestone;
  CE-off and non-cut-over weapons still require Legacy until the Native backend exists.
- The user-run focused non-CE empty/partial/full cargo and Pawn conservation matrix passes after
  M4-C6, so parent Milestone 4 is closed. Milestone 5 starts with fail-closed removal of the
  selectable Legacy execution backend while preserving the serialized core-magazine authority
  discriminator for old saves. The 875-line tick pipeline will be decomposed, not renamed.
- Milestone 5 source is implemented. The default Registry no longer registers a Legacy fallback;
  Legacy factory/lifecycle/tick/power/target/Binder/Burst sources and includes are deleted, while the
  serialized `legacy` value remains only as the core-magazine authority discriminator. Core ammo
  adapters use backend-neutral names. The old 875-line tick pipeline and 794-line profiler are
  replaced by capped focused components, and the mixed Defense builder is now a 52-line aggregate.
  Release build passes with 0 warnings/errors, content validation passes 172 XML files and 21
  required assets with 0 failures, static search finds none of the deleted execution types, and
  `git diff --check` reports line-ending warnings only. Parent M5 remains open for the full live
  non-CE Native plus CE fail-closed/save-load/manual weapon matrix.
- The first M5 live non-CE run passes production selection for `2/2` authored definitions and all
  three installed weapons, with no Legacy execution. It records exact complete 6mm `12/12` and two
  40mm `8/8` cycles, then exact full Pawn reload commits of 8, 8 and 24 rounds. All six split weapon
  performance-summary families emit through their new focused stores; no weapon-runtime error is
  present. The sole warning is the expected different-map target interruption, which explains a
  separate 6mm `7/12` sample. M5 still needs non-CE automatic top-off, idle/active save-load and the
  CE on/off fail-closed matrix before closure.
- M6-A source is deployed without closing M5. An exact external `Verse.Verb_Shoot` is now converted
  only inside its transient hidden gun to `Verb_ShuttleMuzzleShoot`, preserving authored properties
  while making validation and committed launch share the shuttle muzzle. The main assembly remains
  Celestial-neutral. A 14 KB conditional Celestial assembly recognizes the exact sustained-laser
  Verb/data/optional-heat shape at priority 50 and blocks Native fallback with
  `celestial-sustain-exact-muzzle-unavailable`; it deliberately has no runtime binding. Its focused
  source files range from 30 to 235 lines, with no superclass, Celestial building inheritance,
  copied beam loop, global patch or player-facing Def. Automated build/content/package/whitespace
  gates pass. The next handoff is a full-process Celestial-off cold start and a Celestial-on run of
  the separate standard-readiness and sustained-laser-gate DevMode actions.
- Superseded M6-B implementation record: source was initially deployed as conditional adapter
  version `0.2.0.0`. The player-facing HPJ-L01
  module and hidden gun exist only under `1.6/CelestialArsenal`; the gun authors the custom shuttle
  sustained Verb directly, preserves Celestial's 28.9 range, 360 pulses at two-tick spacing, six
  InfernoBeamPlus damage, 1.2 armor penetration, beam/core motes, Sustainer, retarget values and
  120/0.25/1 heat values, while zeroing the original start offset because the shuttle visual muzzle
  already supplies the complete origin. Backend priority remains 50, original Celestial sustain
  Verbs remain rejected, and ammunition facets explicitly report no magazine. The implementation
  is split across sealed host/cast/tick/effects/retarget/damage/power/target/channel/no-ammo parts;
  no global Def mutation, Harmony patch, proxy caster, controller expansion, Profile persistence,
  cargo access or replacement superclass was introduced. Release/content/dry-run/whitespace gates
  pass. The player-facing module now owns a 128x128 local cyan/white line-art laser icon using the
  established module frame; both control-icon identities point at that asset, and the release
  manifest retains it. A separate read-only selected-shuttle runtime report now exposes backend,
  Verb, target, heat, exact muzzle draw position, base pulse progress/timing, beam activity and power
  invariants for testing without saved telemetry. Live Celestial-on firing and save-load evidence is
  the remaining M6-B acceptance gate. On 2026-08-08 the user clarified that the clone must not load
  Celestial Arsenal. The standalone dependency cutover is complete: the focused lifecycle/firing
  classes and exact shuttle muzzle remain, all `TOT_DLL_test` Comp/Def references are replaced by
  shuttle-owned equivalents, the player content now loads from the unconditional base path, and
  the old conditional runtime folder is removed. Main/particle-lance metadata inspection, combined
  Release build, 177-file content validation, 401-file release dry run and whitespace checks pass.
  Live visibility/firing/heat/power/save-load evidence remains the M6-B acceptance gate.
- The 2026-08-09 HPJ-L01 fidelity cleanup supersedes that heat/power acceptance wording. The module
  now draws a fixed 2 kW whenever enabled and adds zero firing demand. The hidden heat Comp, its
  Scribe value, cooling tick, overheat stops and backswing data are deleted; the existing 112-tick
  runtime cooldown remains the only post-burst gate. The visual host maintains one outer and one
  core Mote instead of two coincident forward/reverse copies, with compensated outer alpha. A
  successful damage pulse alone rolls the XML-authored `0.4` impact-Fleck chance. Secondary damage,
  scatter, start-offset and generic periodic-effect fields are absent. Both DevMode reports discover
  the module from its exact Verb/data-Comp definition shape and contain no module DefName selector.
  Combined Release build passes with 0 warnings/errors; content validation passes 177 XML files,
  204 texture references, 22 required runtime assets and all focused source contracts with 0
  failures. Live two-Mote visual parity, fixed 2 kW demand, pulse/cooldown and save-load remain.
- A non-CE live report found that the 6mm and 40mm projectile bursts were visually firing but not
  audibly reporting their authored sounds. Source/asset/package inspection confirms both SoundDefs
  and all three OGG clips are present. Comparison against Celestial Arsenal confirms it relies on
  Verse's successful-shot burst scheduler rather than a custom player. The shuttle muzzle Verb's
  duplicate manual `soundCast`/`soundCastTail` path is removed so Verse is again the sole sound
  owner. The persistent silence was authored in the ported SoundDefs: the 6mm clip had gained an
  incorrect `0.75~0.9` range where the reference has no explicit volume, while the two cannon
  layers had been reduced from their reference `300.8~350.9` and `329.7~330.8` values to
  `0.8~1.0` and `0.65~0.8`. The reference values are restored without adding a sound manager or
  runtime state. Release build passes with 0 warnings/errors and content validation passes 177 XML
  files and 22 required runtime assets with 0 failures. One restarted non-CE 6mm/40mm near/far live
  burst is still required to close the audio regression.
- Critical completion condition: the task is not complete while `LegacyWeaponBackend` or the old monolithic execution chain remains active.
