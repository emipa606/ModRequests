# PHASE1_EXECPLAN

这是一份活文档。执行过程中必须持续更新 `Progress`、`Surprises & Discoveries`、`Decision Log` 与 `Outcome / Handoff`。

本文件遵循仓库根目录 `PLANS.md` 的要求。

## Purpose / Big Picture

Phase 1 的目标不是把整个穿梭机功能一次做完，而是建立一个稳定的最小闭环：穿梭机宿主、三层状态、profile 构建、runtime systems、save/load。完成后，开发者应能在不依赖完整 UI 的情况下，从装配状态构建出 profile，并把 profile 应用到运行系统。

## Scope

本次要做：

- 建立 `CompModularShuttleCore`
- 建立 `ShuttleController`
- 建立 `AssemblyState / ShuttleProfile / RuntimeState`
- 建立最小 `ProfileBuilder`
- 建立最小 runtime systems 骨架
- 打通 save/load 路径
- 为后续 cargo/support/UI 留明确接口位置

本次不做：

- 完整 UI
- 第三方 registry
- 自动生产
- 复杂 bridge
- 全量扩展模块
- profile diff 优化

## Architecture constraints

- 必须保持三层状态边界
- `ShuttleProfile` 不得持久化
- 模块不能直接改核心状态
- bridge 若暂未接入，可留空骨架，但不要写成 God object
- UI 若需要占位，只能通过 read model/command 设计预留，不直接耦合底层
- first-class core profile 至少覆盖 layout/mass/power/shield/cargo/weapon/flight

## Files and components

建议新增或修改以下文件（可根据现有仓库结构微调，但职责不能变）：

- `Source/ModularShuttle/Core/CompModularShuttleCore.cs`
- `Source/ModularShuttle/Core/ShuttleController.cs`
- `Source/ModularShuttle/Core/ShuttleAssemblyState.cs`
- `Source/ModularShuttle/Core/ShuttleRuntimeState.cs`
- `Source/ModularShuttle/Core/ShuttleProfile.cs`
- `Source/ModularShuttle/Profile/ShuttleProfileBuilder.cs`
- `Source/ModularShuttle/Runtime/IRuntimeSystem.cs`
- `Source/ModularShuttle/Runtime/PowerSystem.cs`
- `Source/ModularShuttle/Runtime/ShieldSystem.cs`
- `Source/ModularShuttle/Runtime/CargoSystem.cs`
- `Source/ModularShuttle/Runtime/WeaponSystem.cs`
- `Source/ModularShuttle/Runtime/LaunchSystem.cs`

如果仓库已有类似文件，优先在现有结构中落位，而不是平行再造一套。

## Milestones

### Milestone 1：三层状态与 controller 骨架

实现 `CompModularShuttleCore` 与 `ShuttleController`，并定义：

- `AssemblyState`
- `ShuttleProfile`
- `RuntimeState`
- dirty 标记与 revision

验证结果：

- controller 可初始化
- 可标记 profile dirty
- 可在需要时重建 profile

### Milestone 2：最小 profile builder 与 core sections

实现 `ShuttleProfileBuilder`，至少构建以下 core sections：

- layout
- mass
- power
- shield
- cargo
- weapon
- flight

验证结果：

- profile 可从空装配或最小装配构建
- profile 不持久化
- build 失败时能输出 issues 或最小错误信息

### Milestone 3：runtime systems 骨架与 apply profile

实现最小 runtime system 接口和核心系统骨架，并支持：

- `ApplyProfile`
- `Tick`
- `ExposeData`

验证结果：

- 新 profile 可 apply 到 systems
- system state 可独立存档
- 高频运行态不会反向写入 profile

### Milestone 4：save/load 闭环

把 `AssemblyState` 与 `RuntimeState` 接到 save/load 生命周期。

验证结果：

- 载入后能强制 profile 重建
- 载入后 runtime state 被保留
- profile 重新派生，不从存档恢复

## Verification

至少完成以下验证之一，并在结果中说明：

- 编译通过
- 能创建宿主并初始化 controller
- 手动或自动调用一次 profile build + apply
- save/load 后 profile revision 重新生成，runtime state 保留

如果当前环境无法完整编译，也必须尽量完成静态验证，并明确写出缺失条件。

## Progress

- [x] Milestone 1：三层状态与 controller 骨架
- [x] Milestone 2：最小 profile builder 与 core sections
- [x] Milestone 3：runtime systems 骨架与 apply profile
- [ ] Milestone 4：save/load 闭环

当前已完成：

- 已新增 `CompModularShuttleCore`、`ShuttleController`、`ShuttleAssemblyState`、`ShuttleRuntimeState`、`ShuttleProfile`、`ProfileDirtyReason`
- 已接通宿主初始化、`PostExposeData`、`CompTick` 与 controller 的最小生命周期
- 已支持 profile dirty 标记、revision 递增、按需重建以及 `ShuttleProfile` 非持久化
- 已让 `AssemblyState` 与 `RuntimeState` 进入存档路径；`ShuttleProfile` 仍保持运行时派生
- T1 当前结论：骨架通过 / 待编译验证
- 尚未完成编译验证与游戏内 save/load 验证
- T2 已开始并完成装配拓扑、Def 约束、slot 模型与实例状态的最小建模落地
- T3 已开始并完成 provider 基础接口、facet 小接口与默认数据驱动 provider 骨架
- T4 已开始并完成 `ShuttleProfileBuilder`、typed core profile sections 与静态 profile 贡献闭环
- T5 已开始并完成核心 runtime systems、profile apply/reconcile、per-system runtime buckets 与固定 tick 顺序
- T6 已开始并完成 bridge 层骨架，以及 profile apply 后 / tick 后的显式 bridge sync 时机
- T7 已开始并完成显式 command 入口与纯投影 read model 闭环

## Surprises & Discoveries

- 仓库当前没有现成的 `Source` C# 代码结构，也没有可直接运行的项目文件；T1 以新建最小源码骨架的方式落地。
- 当前目录不是 git 工作树，无法通过 `git status` 记录改动，只能基于文件系统与源码检索做校验。
- T2 不需要提前引入 provider 或 profile section 也能先把“SegmentSlot / ModuleSlot / InstanceState / stable id”模型落清楚，这有助于后续分阶段推进。
- T3 可以先把 provider 解析路径做成“module record -> module def -> built-in provider kind -> provider instance”的最小接缝，而不提前引入 registry/discovery。
- T4 可以在不引入 segment provider、runtime system 或 UI 的前提下，先用 `SegmentDef + AssemblyTopology + DataDrivenModuleProvider` 打通第一条静态派生闭环。
- T5 可以先让 runtime systems 只维护最小 live 值，而把更复杂的跨系统协作、命令和 bridge 集成都留给后续阶段。
- T6 在缺少明确 vanilla/Odyssey API 细节时，仍可先把 bridge 做成“internal snapshot -> external target seam”的薄适配层，并把外部 comp 解析收敛在 bridge 内部。
- T7 不需要先落 UI，也能先把“写只经 command、读只经 read model”的应用层边界固定下来。

## Decision Log

- 2026-04-22：T1 的 `ShuttleProfile` 只保留最小派生快照元数据（revision、dirty 来源、装配计数、issues），不提前引入 typed profile sections，避免越界到 T4。
- 2026-04-22：`CompModularShuttleCore` 只负责宿主生命周期转发，不承载 profile 构建规则或模块业务，保持聚合根边界清晰。
- 2026-04-22：`ShuttleAssemblyState` 不预置固定动力舱段。固定舱段属于 T2 的 Def/slot 范畴，T1 仅提供可持久化的安装关系骨架，避免范围蔓延。
- 2026-04-22：Save/Load 只持久化 `ShuttleAssemblyState` 与 `ShuttleRuntimeState`；载入后通过 dirty 标记强制重建 `ShuttleProfile`，不从存档恢复 profile。
- 2026-04-22：controller 不再持久化 `profileRevision`、`profileDirty` 与 `pendingDirtyReasons`。这些都属于派生流程元数据，不应进入存档边界。
- 2026-04-22：原 `ModuleAssemblyRecord.Enabled` 重命名为 `IsStaticallyEnabled`，明确它是装配静态配置而不是运行时启停状态；未来若出现临时启停，应进入 `RuntimeState`。
- 2026-04-22：segment/module record 新增最小 stable instance id 保障，采用“创建时生成，载入时补齐”的策略，保证后续系统能稳定引用安装记录。
- 2026-04-22：`IsStaticallyEnabled` 在 T1 中被确认为静态装配配置，不表示运行时启停；运行时启停若出现，应归属 `RuntimeState` 或后续 runtime system。
- 2026-04-22：后续进入 typed core profile 演进时，需要继续收紧 `BuildProfile()` 的职责，使其保持“只做派生快照构建”，不要承担数据修补之外的业务协调。
- 2026-04-22：T2 采用“SegmentSlot -> SegmentInstance -> ModuleSlot -> ModuleInstance”的装配拓扑模型，明确区分 slot identity 与 instance identity。
- 2026-04-22：固定动力舱段通过固定 segment slot + 固定 installed record 表达，而不是在 controller 中写成业务特例分支。
- 2026-04-22：Def 层只保存静态装配约束与默认静态配置，不加入 provider class、profile contribution 或 runtime behavior 字段。
- 2026-04-22：T3 的 `IModuleProvider` 保持极小，只承载 provider identity、Def 引用、module record 引用与 facet 查询入口。
- 2026-04-22：真实 provider 职责通过 `IProfileContributor`、`IInstallValidator`、`IRuntimePartFactory`、`IModuleUIProvider`、`IRemovalGuard`、`ICapabilityContributor<T>` 等 facet 小接口表达；本阶段只定义边界，不消费它们。
- 2026-04-22：`ShuttleModuleDef` 只增加最小内建 provider 选择元数据 `ProviderKind`，当前仅支持 `DataDriven`，不引入第三方 registry/discovery。
- 2026-04-22：`DataDrivenModuleProvider` 在 T3 只作为 Def-backed 默认 provider 骨架，可被创建、可被解析、可查询 facet，不参与 profile 聚合、runtime tick、bridge 或 UI。
- 2026-04-22：T4 引入 `ShuttleProfileBuilder` 作为唯一静态派生协调者；controller 只负责触发构建并保存快照，不承担 section 聚合。
- 2026-04-22：T4 只消费 `IProfileContributor`，且采用 builder-owned contribution contract；provider 只能向 accumulator 贡献静态事实，不能直接写核心状态或最终 profile。
- 2026-04-22：T4 不引入 segment provider。segment 的静态事实直接由 builder 从 `ShuttleSegmentDef + AssemblyTopology` 读取。
- 2026-04-22：build 过程中不写回修复 `AssemblyState`。必要的初始化仍由 controller 在进入 builder 前完成。
- 2026-04-22：T5 引入 `IRuntimeSystem` 以及 `PowerSystem -> ShieldSystem -> CargoSystem -> WeaponSystem -> LaunchSystem` 的固定 apply/tick 顺序；controller 只做高层 orchestration。
- 2026-04-22：T5 的 `RuntimeState` 改为显式 per-system buckets：`PowerRuntimeState`、`ShieldRuntimeState`、`CargoRuntimeState`、`WeaponRuntimeState`、`LaunchRuntimeState`，并继续作为 save/load 的状态真相。
- 2026-04-22：runtime systems 只维护自己的 live 值，读取 typed `ShuttleProfile` 做 reconcile / clamp / initialize，不反向写 `AssemblyState` 或修改 `ShuttleProfile`。
- 2026-04-22：T5 不消费 provider runtime parts，也不引入跨系统服务总线；复杂跨系统协调留待后续阶段。
- 2026-04-22：T6 引入极薄的 `IShuttleBridge`，并拆为 `TransporterBridge` 与 `LaunchBridge` 两个外部集成边界适配器。
- 2026-04-22：bridge 采用两段同步：`SyncStaticShape` 在 profile apply 后触发，`SyncLiveState` 在 systems tick 后触发；bridge 不拥有 runtime tick。
- 2026-04-22：T6 默认优先 internal -> external 单向同步；在没有明确需要前，不做外部状态反向回流。
- 2026-04-22：bridge 只读取 `ShuttleProfile`、`ShuttleRuntimeState` 与宿主 comp，不能修改 `AssemblyState`，也不能取代 `CargoSystem` 或 `LaunchSystem` 的领域规则。
- 2026-04-22：T7 只实现显式 assembly commands：`InstallSegmentCommand`、`RemoveSegmentCommand`、`InstallModuleCommand`、`RemoveModuleCommand`；command 只携带稳定标识和值，不携带 domain 对象引用。
- 2026-04-22：controller 作为唯一 command 入口，负责校验/分发并调用现有装配入口；command 不允许直接改 `AssemblyState`、`RuntimeState` 或 `ShuttleProfile` 字段。
- 2026-04-22：T7 引入 `ShuttleReadModelBuilder` 作为纯投影层，只从 `ShuttleProfile + ShuttleRuntimeState` 生成 focused read model，不暴露原始可变 domain 对象。
- 2026-04-22：T7 不引入 command bus、mediator、event framework，也不消费 `IInstallValidator`、`IRemovalGuard` 或其他 provider facets。

## Outcome / Handoff

当前状态：
- T1 已落地为最小可运行骨架，宿主、controller、三层状态和 dirty/revision 路径已接通。
- `CompModularShuttleCore` 在初始化时绑定 `ShuttleController`，在 `PostExposeData` 中序列化 controller，并在 `CompTick` 中执行按需 profile 重建与运行态 tick。
- `ShuttleAssemblyState` 只保存安装关系与静态配置骨架；`ShuttleRuntimeState` 只保存当前运行态桶与 tick 计数；`ShuttleProfile` 保持非持久化。
- 已修补存档边界：controller 不再序列化 profile 流程元数据；载入后通过 `MarkProfileDirty(ProfileDirtyReason.LoadCompleted)` 触发重新派生。
- 已为 segment/module 记录补上最小 stable instance id 保障，并为三层状态边界补充关键注释。
- T1 审核结论为“骨架通过 / 待编译验证”。
- 目前仍缺少编译验证与游戏内 save/load 验证，因此 Phase 1 不能宣称完全闭环完成。
- T2 已补上 `ShuttleSegmentDef`、`ShuttleModuleDef`、`SegmentSlotRecord`、`ModuleSlotRecord`，并让 `AssemblyState` 能稳定表示“装了什么、装在哪、槽位是什么、实例 id 是什么”。
- `ShuttleController` 目前只补了最小装配入口：创建 slot、安装/拆卸 segment、安装/拆卸 module，以及对应 dirty 标记；未进入运行系统或 UI 通路。
- T3 已补上 provider 基础接口与 facet 小接口，并新增 `DataDrivenModuleProvider` 作为默认数据驱动 provider 骨架。
- `ShuttleController` 目前只新增最小 provider 解析接缝：从模块实例记录解析到 provider；尚未进入 provider orchestration。
- T4 已补上 `ShuttleProfileBuilder`、typed `ShuttleProfile` 容器和 9 个核心 profile section shell，并打通 `AssemblyState -> defs/topology -> provider resolution -> static profile contribution -> typed ShuttleProfile -> validation issues`。
- `DataDrivenModuleProvider` 在 T4 中只作为静态 profile 数据来源，通过 `IProfileContributor` 向 builder-owned accumulator 提供数据，不直接写 controller / assembly / runtime / profile。
- T5 已补上 `IRuntimeSystem` 和五个核心系统，并打通 `typed ShuttleProfile -> ApplyProfile/Reconcile -> RuntimeState buckets -> Tick -> Save/Load persistence`。
- `ShuttleController` 现在只负责高层 orchestration：重建 profile、按固定顺序 apply 到 systems、按固定顺序 tick systems。
- T6 已补上 `IShuttleBridge`、`TransporterBridge`、`LaunchBridge`，并由 controller 在固定时机显式调用 bridge sync。
- bridge 当前以“快照化 external seam”为最小实现：区分 cargo-facing / launch-facing 的静态 shape sync 与 live state sync，不承担业务主控职责。
- T7 已补上 `IShuttleCommand`、4 个显式 assembly commands、`CommandResult`、`ShuttleReadModel` 及其 focused submodels。
- controller 现在同时承担唯一应用层入口职责：写经 `ExecuteCommand(...)`，读经 `GetReadModel()`。
- 尚未进入 UI 或第三方扩展。

下一步：
- 若继续推进主线，进入 T8，落地主界面、舱段页、cargo 页与固定 UI zone。
- 继续保持 provider facet 的分层消费：runtime/ui/removal/capability facet 仍应留在后续阶段单独接入。

### Carry-forward Notes
T1：
- T1 accepted, but compile verification and in-game save/load verification are still pending.
- `IsStaticallyEnabled` is frozen as a static assembly configuration flag. Any future temporary enable/disable or fault/offline state must live in `RuntimeState`, not `AssemblyState`.
- `BuildProfile()` must continue to move toward pure derivation. Data repair and snapshot construction should remain separate responsibilities.

T2：
- T2 accepted, but compile verification is still pending.
- The normalization rule between `ShuttleSegmentDef` module slot definitions and `ModuleSlotRecord` instances must be made explicit later; installed segment instances should not drift from their def-defined slot structure.
- `fixed`, `required`, and `locked` must remain distinct semantics. `SlotId` and `InstanceId` scopes/semantics must also stay explicit and must not be mixed.

T3：
- T3 accepted, but compile verification is still pending.
- Providers are lightweight per-module-instance adapters, not long-lived runtime logic hosts or global singletons.
- `ProviderKind` is only minimal built-in resolution metadata for now and must not evolve into a large enum-centered dispatch hub.
- `IInstallValidator` and `IRemovalGuard` must remain read-only validation boundaries.

T4：
- T4 accepted, but compile verification and in-game verification are still pending.
- Static profile data on `ShuttleSegmentDef` and `ShuttleModuleDef` must remain constrained to typed core-section needs and must not grow into an unbounded capability warehouse.
- `ProfileContributionAccumulator` must remain builder-owned and must not become a generic extension write surface.
- The boundary between `LayoutProfile` and `UILayoutProfile` must remain explicit and documented.

T5:
- T5 accepted, but compile verification and in-game verification are still pending.
- Runtime system objects are not the source of truth; `ShuttleRuntimeState` buckets remain the source of truth for live values.
- Current `PowerSystem`, `CargoSystem`, and `LaunchSystem` behaviors are structural minimums, not final gameplay models.
- Future cross-system collaboration must be introduced carefully and must not re-centralize domain rules in `ShuttleController`.

T6:
- T6 accepted, but compile verification and real external integration validation are still pending.
- Current bridges provide integration seams only; they do not yet represent complete cargo/launch synchronization against vanilla/Odyssey systems.
- `BridgeSyncContext` should be tightened later from type-name based lookup toward a more stable typed seam.
- If reverse sync is introduced later, internal `RuntimeState` must remain the source of truth.

T7:
- T7 accepted, but compile verification and UI-side consumption validation are still pending.
- `ShuttleController` remains the single application-layer entry point, but private handlers/helpers may be split later to prevent `ExecuteCommand(...)` from bloating.
- The read model must remain a pure projection and must not leak raw mutable domain objects.
- When `IInstallValidator` / `IRemovalGuard` are later connected into command handling, they must still be routed through the controller rather than allowing commands to mutate state directly.

## Cross-phase Validation Debt
- T1-T7 architecture is in place, but end-to-end compile verification is still pending.
- Full in-game verification is still incomplete across save/load, profile rebuild/apply, runtime tick behavior, bridge synchronization, and future UI consumption.
- Until those validations are completed, phase outcomes should be treated as "architecture accepted / implementation pending verification."

## T8 Update (2026-04-22)

### Progress
- T8 started and completed as an internal UI host pass only.
- Added `ShuttleWindow`, `ShuttleOverviewPage`, `ShuttleSegmentPage`, `ShuttleCargoPage`, `ModuleCardWidget`, `UIZoneId`, and `UIZoneHost`.
- Added a minimal gizmo/open-window seam in `CompModularShuttleCore`.
- Tightened the layout/read-model projection so UI can see empty segment slots and empty module slots without touching `AssemblyState`.
- T8 conclusion: internal UI host skeleton accepted / compile verification pending / in-game interaction validation pending.

### Decision Log
- 2026-04-22: T8 UI reads only through `ShuttleController.GetReadModel()` and writes only through `ShuttleController.ExecuteCommand(...)`; window/page/widget code does not read `AssemblyState`, `ShuttleProfile`, `ShuttleRuntimeState`, runtime systems, or bridges directly.
- 2026-04-22: `UIZoneHost` is intentionally a fixed host-point renderer only. It does not register, discover, or load third-party content in T8.
- 2026-04-22: `ModuleCardWidget` remains read-model based and callback driven. It does not resolve providers or inspect raw module assembly records.
- 2026-04-22: To preserve the "UI reads only from ReadModel" rule while still allowing install interactions, `LayoutProfile`/`ShuttleReadModel` were widened just enough to project empty slots and slot constraints. No write-back repair path was introduced.

### Outcome / Handoff
- The internal UI layer is now visible through a shuttle gizmo and a top-level `ShuttleWindow`.
- The overview page stays high-level only and provides summary/navigation rather than deep module operations.
- The segment page renders segment/module topology from read-model projections and sends explicit install/remove commands back through the controller.
- The cargo page reads only `CargoReadModel`; it does not inspect `CargoSystem`, `TransporterBridge`, or any external comp directly.
- Fixed internal host points now exist for:
  - `OverviewStatusBadge`
  - `OverviewQuickAction`
  - `SegmentModuleInline`
  - `SegmentModuleAction`
  - `ShuttleTab`
  - `SegmentTab`
  - `CargoRegionHeader`
- T9+ should own any real extension registration, discovery, and public UI API work. T8 intentionally stops short of that boundary.

### Carry-forward Notes
- T8 accepted, but compile verification is still pending.
- T8 accepted, but in-game window opening, command interaction, and page-refresh validation are still pending.
- `UIZoneHost` remains a fixed host-point renderer only; it is not yet a registry/discovery system or a public extension API.
- `LayoutProfile` was widened only enough to project empty slots for UI interaction. It must remain a profile/domain projection, not evolve into a window-layout model.
- The current UI is still an internal host layer. T8 does not mean third-party UI extension seams are ready yet.

### Verification
- Static verification only:
  - confirmed UI files only call `GetReadModel()` / `ExecuteCommand(...)`
  - confirmed no UI file reads `AssemblyState`, `ShuttleProfile`, `ShuttleRuntimeState`, runtime systems, or bridges directly
  - confirmed `UIZoneHost` has no registration/discovery behavior
  - confirmed `ModuleCardWidget` only consumes `ModuleReadModel`
- Not yet verified:
  - C# compile
  - in-game window opening
  - in-game command execution from UI
  - in-game page refresh after command execution

## T9 Update (2026-04-22)

### Progress
- T9 started and completed as a controlled extension-boundary pass only.
- Added a minimal provider-factory registry plus thin extension metadata objects.
- Added module-scoped runtime part interfaces and namespaced extension state buckets.
- Added controller-routed extension command and read-model supplement seams.
- Added fixed-zone UI contribution seams to `UIZoneHost` without turning it into a layout-injection system.
- T9 conclusion: controlled extension boundary accepted / compile verification pending / real third-party integration validation pending.

### Decision Log
- 2026-04-22: T9 keeps registry scope narrow to provider-factory resolution and metadata lookup only. There is still no global extension bus, runtime-system registry, or bridge registry.
- 2026-04-22: Runtime extensibility is limited to module-scoped runtime parts. Shuttle-global custom runtime systems remain closed.
- 2026-04-22: Third-party read-model contributions are namespaced supplements only; they may not replace the core read-model shape or expose raw domain objects.
- 2026-04-22: UI extension content may render only through fixed `UIZoneId` host points and only from `ReadModel + Command` inputs.
- 2026-04-22: Missing extension bucket payloads are preserved inertly in save data and surfaced as warnings rather than being silently dropped.

### Outcome / Handoff
- `ProviderFactoryRegistry` now resolves built-in and future third-party providers through explicit keys rather than global scanning.
- `ShuttleModuleDef` now distinguishes:
  - `ProviderKey`
  - `ExtensionId`
  - built-in `ProviderKind`
- `ShuttleRuntimeState` now preserves namespaced extension buckets with:
  - `OwnerKey`
  - `BucketKey`
  - `SchemaVersion`
  - raw `Payload`
- `ShuttleController` now owns the minimal third-party seams for:
  - provider resolution
  - module-scoped runtime part apply/tick
  - extension command routing
  - namespaced read-model supplements
  - fixed-zone UI contributor lookup
- `UIZoneHost` now has a fixed-zone mount seam, but still does not register, discover, or rearrange page layout.

### Carry-forward Notes
- T9 accepted, but compile verification is still pending.
- T9 accepted, but real third-party provider/runtime-part/UI-contributor integration has not been exercised yet.
- Core typed sections, core runtime systems, core bridges, and controller orchestration remain core-owned and are still not replaceable extension points.
- Future work must resist pressure to collapse these seams into a unified plugin platform or reflection-driven discovery framework.

### Verification
- Static verification only:
  - confirmed provider resolution now supports explicit provider keys through `ProviderFactoryRegistry`
  - confirmed extension runtime state is preserved in namespaced buckets without touching core runtime buckets
  - confirmed extension command handling remains controller-routed
  - confirmed read-model extension data is additive and namespaced
  - confirmed UI extension content is still constrained to fixed `UIZoneId` host points
- Not yet verified:
  - C# compile
  - real third-party provider registration
  - real module-scoped runtime part apply/tick behavior
  - real fixed-zone UI contributor rendering
  - missing-mod save/load fallback in-game
