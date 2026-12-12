# Shuttle Drone Framework ExecPlan

## Purpose / Big Picture

为模块化穿梭机增加一个小型、内部使用的无人机框架，第一阶段服务于攻击、狩猎、搬运、
部署与召回，同时为未来更丰富的无人机工作和第三方兼容保留可验证的扩展边界。

本计划接受“穿梭机有一个任务中控”的产品方向，但不把中控实现成一个超级类，也不把
原版 `Job` 当成可以被普通 `Thing` 抢占、保存和转发的通用任务对象。中控接入的是工作
来源和无人机领域任务；只有真正的 Pawn 无人机执行后端才在最终分派阶段创建并持有原版
`Job`。

完成后，玩家应能从穿梭机的固定 UI 区域部署、召回和管理无人机。轻量 Thing 无人机负责
第一阶段的定向搬运、攻击和狩猎；未来若确实需要建造、修理、灭火、清洁、医疗、工作台或
模组 Job，再通过可选 Pawn 执行后端接入，而不重写任务中控、协作状态或穿梭机模块框架。

## Scope

本计划包含：

- 定义穿梭机无人机模块的静态 Def、派生 Profile 能力与独立 RuntimeState。
- 定义部署、召回、失联、摧毁、恢复和模块移除/发射阻挡规则。
- 建立中立的工作请求、协同行动、原子任务、租约和执行分派模型。
- 实现一个轻量 `ThingWithComps`/`Thing` 无人机执行后端的可行路径。
- 以搬运作为首个端到端切片，并通过现有货舱资源 Broker 完成入舱。
- 在武器重做满足前置条件后，实现攻击与狩猎；狩猎定义为战斗加可选尸体搬运。
- 复用天工铸造浮游炮的内容、表现和已验证战术语义，并为特殊实现保留有类型的可选适配。
- 保留未来 Pawn 无人机执行后端，使已知原版/模组 Job 能由真实 Pawn、`JobTracker`、
  `JobDriver` 和 `ReservationManager` 执行。
- 定义有限、可恢复的多无人机协作任务。
- 定义性能预算、分析指标和严格的主线程/后台计算边界。
- 定义 UI read model、command、存档、CE、天工铸造和模组缺失测试矩阵。

## Non-Goals

本计划不做：

- 不承诺普通 Thing 能执行任意原版或第三方 `Job`。
- 不拦截、偷取或长期保存殖民者已经生成的 `Job`。
- 不用隐藏代理 Pawn 冒充 Thing 无人机，也不 Harmony 改写原版 `ReservationManager` 的
  claimant 语义。
- 不在首个 MVP 实现建造、修理、灭火、清洁、医疗、制作或任意 ThinkTree 兼容。
- 不在首个 MVP 引入多线程调度。
- 不实现无人机之间的点对点通信网络或通用行为树/任意 DAG 工作流编辑器。
- 不把无人机自己的持有物直接写入 `CompTransporter` 或货舱后端内部。
- 不改变现有穿梭机武器的名称、数值、图标、挂点、外观或玩家可见设计。
- 不复制天工铸造的 `CompDroneMovement`、`CompFunnelHauler` 等大型类。
- 不让主 DLL 硬引用天工铸造或 Combat Extended 类型。
- 不在第一阶段增加新的 drone 模块类型或专用 segment 类型；无人机舱先作为 support
  模块安装。若未来需要专用拓扑，另立产品决策和迁移计划。
- 不让已部署无人机随穿梭机直接起飞。该能力涉及新的 holder/launch handoff，必须另立
  ExecPlan。
- 不在 MVP 发布通用第三方无人机 SDK。

## Source Of Truth / Context

实现时按以下顺序遵循：

1. `AGENTS.md`
2. `PLANS.md`
3. `Docs/00_PROJECT_CONTEXT.md`
4. `Docs/01_ARCHITECTURE.md`
5. `Docs/02_DECISIONS.md`
6. `Docs/03_IMPLEMENTATION_PHASES.md`
7. `Docs/04_TASK_BOARD.md`
8. `Docs/05_CODEX_PROMPT_TEMPLATES.md`
9. `Docs/06_ACCEPTANCE_CHECKLIST.md`
10. `Docs/07_CODE_REVIEW.md`
11. `Docs/DevelopmentBaseline.md`
12. `Docs/MODULAR_SHUTTLE_DESIGN_INVARIANTS.md`
13. `Docs/MODULAR_SHUTTLE_MODULE_GAMEPLAY.md`
14. `Docs/TECH_DEBT.md`
15. `plans/MODULE_READINESS_HARDENING_EXECPLAN.md`
16. `plans/WEAPON_SYSTEM_REBUILD_EXECPLAN.md`
17. 本计划

外部参考代码：

- RimWorld 原版反编译/参考源码：
  `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\RimWorld Source Code\Assembly.CSharp\Assembly-CSharp`
- 天工铸造源码：
  `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\[DPC]Celestial_Arsenal\[DPC]Celestial_Arsenal\Solution`

入口条件：

- `MODULE_READINESS_HARDENING_EXECPLAN.md` 已完成，可以开始高复杂度模块开发。
- 无人机战斗集成不能依赖临时 `LegacyWeaponBackend`。当前武器重做尚未完成 Native、天工特殊
  适配、CE 可行性和 Legacy 移除，因此本计划先做领域、生命周期和搬运切片，战斗按里程碑
  前置条件后移。

## Verified Reference Findings

计划阶段已经确认：

- 原版 `WorkGiver`、`WorkGiver_Scanner` 的工作查询需要 `Pawn`。
- `Job.MakeDriver(Pawn)`、`JobDriver`、Toil、stance、health 和 `Pawn_JobTracker` 都以 Pawn
  为执行者；一个 `Job` 不能安全地同时交给两个执行者。
- 原版 `ReservationManager.Reserve` 需要真实 `Pawn` 和有效 `Job`。普通 Thing 无法以原版
  语义占用 reservation。
- `IThingHolder` 只解决所有权树、保存和递归持有物访问，不提供工作发现、寻路、预留或
  Job 执行能力。
- `ThingOwner.TryAddOrTransfer` 不替代 map spawn/despawn 与失败恢复。搬运必须显式处理
  重验、拆栈、来源记录、despawn、入 holder 和失败回滚/安全落地。
- RimWorld 1.6 的 PathFinder 会在主线程收集/参数化后使用 Unity jobs；Verse 的 map、pawn
  和 thing 访问仍有主线程约束。不能把 Verse 对象直接送入自建后台线程。
- 天工浮游炮的活动实体是 `CMC_Drone : ThingWithComps, IAttackTarget`，具有直接浮点移动、
  目标选择、攻击、守卫/突击、手动集火和召回等能力。
- 天工的 `CompDroneMovement` 与 `CompFunnelHauler` 同时承担大量移动、武器、部署、UI、
  装备、存档和反射职责，适合做行为参考，不适合直接作为穿梭机框架边界。
- 现有天工浮游炮不提供原版 Job、reservation、一般搬运或狩猎工作兼容；天工的猎人补丁
  只处理 Pawn 是否有狩猎武器。
- 未发现足以证明天工浮游炮在 CE 下完整拥有 holder、弹匣、射击模式和装填语义的专用适配。

## Architecture Summary

逻辑链路如下：

```text
玩家命令 / Designation / Lister / Threat / 已知模组 API
                         |
                         v
               DroneWorkOfferCollector
                         |
                         v
        DroneOperationPlanner -> DroneOperationState
                         |              |
                         v              v
                   DroneTaskState + DroneTaskLease
                         |
                         v
               DroneAssignmentPlanner
                         |
                         v
                 DroneTaskDispatcher
                   /               \
                  v                 v
       Thing drone executor   future Pawn executor
                                   |
                                   v
                      real Job/JobTracker/Reservation
```

这里的“中控”是以上组件的组合，不对应一个掌管扫描、寻路、战斗、搬运、UI、存档和兼容的
`DroneController` 类。

## Architecture Constraints

### State Layer Ownership

- `AssemblyState` 只保存无人机舱是否安装/启用及静态的每实例配置。MVP 优先使用 Def 编写的
  固定槽位和 loadout；若需要玩家可编辑的持久策略，必须先找到现有 command-owned assembly
  config 模式，再增加独立配置记录。
- `ShuttleProfile` 只保存由安装模块推导出的容量、角色、部署半径、静态质量/功耗能力等快照；
  不保存无人机、任务、能量或当前位置，也不 Scribe。
- `RuntimeState` 保存槽位生命周期、停靠能量/完整度、协同行动、原子任务、租约、重试、
  失败信息和无人机携带物 holder。
- 已部署 Thing 的 map 位置、旋转、当前 HP 和绘制状态以该 Thing 为物理真相；停靠时的完整度
  以 runtime slot 为真相。部署/召回在边界上做一次显式转换，不做两个实时字段的双向镜像。
- 任务与租约始终以 runtime state 为真相；无人机 Thing 不保存第二份任务状态。
- `DroneWorkOffer`、agent snapshot、候选列表、距离估算和 claim 索引均可重建，不持久化。

### Job Compatibility Boundary

- 中控在 `Job` 生成之前接入：它收集工作来源，生成 `DroneWorkOffer`，再变成自己的 operation
  和 task。
- Thing 执行后端只执行框架明确支持的 typed task，不持有原版 Job，不向原版
  `ReservationManager` 伪造 claimant。
- Pawn 执行后端只在某个 task 已被分配给一个真实 Pawn 无人机后，调用该任务的有类型适配器
  创建一个新的真实 Job。之后 Job 的执行、保存、中断和 reservation 由 Pawn 自己的原版组件
  负责。
- 核心 runtime state 不保存 Job、JobDriver 或 Toil，也不试图从 Pawn JobTracker 反向复制
  一份执行真相。
- 任意未知 Job 不视为兼容。已知 JobDef/WorkGiver 必须有明确能力检查和适配；假设不成立时
  fail closed，并给出稳定原因。

兼容层级：

| 工作来源 | Thing 后端 | Pawn 后端 |
| --- | --- | --- |
| 框架定向攻击/搬运/狩猎 | 首期支持 | 可选支持 |
| 已知原版工作 | 需要 typed task 实现 | 由已验证 Job adapter 支持 |
| 已知模组公开 API | 可写有类型 source/executor adapter | 可写有类型 Job adapter |
| 任意未知 WorkGiver/Job | 不支持 | 不承诺；能力不足时拒绝 |
| 任意 ThinkTree 自主工作 | 不支持 | 未来独立可行性项，不属于中控精确分配 |

### Reservation And Claims

- Thing 后端使用内部 `DroneTaskClaimIndex` 防止无人机互相重复领取。
- Thing 后端读取现有友方 reservation 并跳过/重验，但不写入 vanilla reservation。
- Pawn 后端在 Job 真正启动时使用原版 reservation。
- Pawn 在 Thing 无人机途中后占用目标属于允许的竞争条件：无人机必须安全取消、重选或返回，
  不能强占、删除目标或造成物品重复。
- 若某工作要求与原版 Pawn 严格互斥，必须使用真实 Pawn 后端；不得以补丁改变全局 reservation
  规则。

### Cooperative Operations

- 协作由中心 operation 组织，不让无人机互发消息。
- `DroneOperationState` 只支持少量固定 operation 模板、阶段和子任务依赖，不发展为通用工作流
  引擎。
- 大宗搬运按 stack count 拆成多个独立 child task。
- 协同攻击共享一个 operation，但每个无人机拥有单独目标/位置租约。
- 狩猎最少拆为“攻击目标 -> 确认死亡 -> 可选尸体搬运”。
- 某个 agent 丢失、任务超时或目标失效时，只重排未提交的 child task；已持有物品和已发生伤害
  通过各自物理真相处理。
- 首期分配使用确定性的贪心匹配和稳定 tie-break，不上匈牙利算法或通用求解器。

### Thing Actor Boundary

- `Thing_ShuttleDrone` 只负责 map 上的 Thing 身份、物理状态、选择/绘制入口和必要的 Def/Comp
  宿主语义，不扫描工作、不访问货舱、不写 operation。
- Thing actor 的移动、搬运和战斗由独立执行服务驱动。无人机 runtime system 在活动时以必要
  cadence 调用这些服务；不把所有行为塞进 Thing 的 `Tick()`。
- 每个 runtime slot 的 `ThingOwner<Thing>` 是携带物的唯一 authority。actor 不再创建第二个
  cargo holder。
- bay runtime state 必须通过 `IThingHolder` child roots 暴露所有 slot holder，保证 Scribe 和
  RimWorld holder traversal 可达。
- `IThingHolder` 只用于持有/恢复，不能被描述为 Job 兼容层。

### Cargo And Launch Boundary

- 拾取流程必须是可验证的短事务：重验目标和数量、记录来源、拆栈、despawn、加入 slot
  holder；失败时回到来源、附近安全格、受控恢复 holder，或者返回 fatal unresolved。
- 入舱只调用 `IShuttleCargoResourceBroker.TryDepositFrom` 等窄接口；不得直接改 transporter、
  cargo backend 或货舱 ThingOwner。
- 货舱满、物流能力缺失、断电或 deposit 失败时，无人机保留明确的 cargo ownership，退避后
  重试或按命令安全放下。
- MVP 中，只要有无人机处于 deployed/recalling/missing、存在活动 operation/task，或任一
  slot holder 非空，就阻止模块移除和穿梭机发射。
- 召回必须先取消/收束任务并存放或安全落下物品，再 despawn actor。不能先 Vanish 再处理货物。
- host 或 drone 在搬运中被摧毁时必须保证物品仍在 holder、回到地图或进入既有恢复路径，
  不得丢失或复制。
- 未来若要求“已部署无人机随穿梭机起飞”，必须独立设计 holder transfer、rollback、arrival
  restore 和 destruction recovery，不在本计划中顺带实现。

### Weapon, Celestial Arsenal And CE Boundary

- 无人机框架是武器接入层的消费者，不创建第二套 Drone CE/Tian Gong 通用武器 backend。
- 当前 `LegacyWeaponBackend` 是临时执行链。无人机战斗不得调用它，也不得让其成为新的存档
  依赖。
- 在 `WEAPON_SYSTEM_REBUILD_EXECPLAN.md` 的 Native 生命周期/射击能力与必要的天工/CE spike
  完成前，只实现与武器无关的 actor、任务和搬运能力。
- 是否能把现有 weapon backend 抽成 host-neutral 执行 seam，必须用真实 Thing/Pawn caster、
  holder、muzzle、Verb lifecycle 和 ammo authority 做 spike；不根据类名猜接口。
- 普通天工枪若只是标准 Verse Verb，优先经验证后的通用 Native seam；持续激光等依赖特殊
  CompTick/模式的武器使用可选、typed compat assembly。
- 可复用天工浮游炮的 Def、图形、音效、loadout 语义、守卫/突击/集火设计；不复制其 building
  或 mega-comp 实现。
- 现有天工/穿梭机武器展示与设计冻结。新无人机可以使用新的 loadout Def，但不得改写已有
  武器内容来迁就框架。
- CE 下只能有一个弹药/弹匣 authority。若 CE holder/CompAmmoUser 假设未通过 typed spike，
  对该 loadout fail closed，不回退为看似能开火但弹药错乱的部分兼容。
- 主 DLL 不引用 CE 或天工类型；可选程序集和 load-folder 负责具体适配。

### UI And Command Boundary

- 无人机页面使用现有固定 host zone、read model/read port 和 command，不自由改写主窗口。
- UI 只读 detached snapshots，不拿 live runtime state、ThingOwner、actor 或 backend。
- 部署、召回、工作策略、定向攻击/搬运/狩猎、取消 operation 等都走 command/service。
- 地图 targeter 可以产生 command request，但不能在 hover/read 路径写任务或占用目标。
- 所有拒绝必须返回稳定、可本地化的原因，例如未停靠、无可用槽位、目标已占用、货舱满、
  武器后端不兼容、CE 适配缺失或召回路径失败。

### Performance And Threading Boundary

- 首期全部在主线程运行。典型无人机数量较少，确定性 `O(drone * candidate)` 匹配通常不是
  首要瓶颈；地图扫描、路径评估和 Verse 对象访问才是风险。
- 工作来源使用 dirty/event-driven 刷新、30-120 tick 分级 cadence、跨 tick 错峰、候选上限、
  快照缓存、先近似距离后精确验证和每 tick 处理预算。
- 热路径不做 Def 全表扫描、反射、翻译文本构造、无限 LINQ 枚举或无界列表分配。
- 先接入现有 runtime tick profiling，再决定是否需要后台计算。
- 唯一允许未来后台化的候选是纯 `DroneAssignmentPlanner`：输入只包含不可变的 primitive/value
  snapshot，输出只包含稳定 ID、分数和建议匹配。
- worker thread 不访问 `Map`、`Pawn`、`Thing`、`Job`、`WorkGiver`、`ReservationManager`、
  `DefDatabase`、Scribe 或 Unity 对象。
- 后台结果回主线程后必须检查 map/session/revision，重验 agent、目标、距离、reservation、
  电量和任务状态；不匹配就丢弃。
- 存档、读档、地图卸载、host despawn 和 runtime revision 变化会使未提交结果失效。
- 多线程不是 MVP。只有 profile 表明分配计算本身超预算，并且纯快照原型能保持确定性时，才
  新增独立性能里程碑。

## Class Responsibility Plan

以下名称是计划中的职责边界。Milestone 0 必须根据现有 API 再确认签名；不得为了保持这些
名字而猜测 Verse 接口。

### Static Definition And Profile

- `ShuttleDroneBayModuleDef`
  - 只描述槽位数、可用 drone/loadout Def、部署半径、静态/活动功耗、质量、扫描 cadence 和
    任务类型开关。
  - 做有限值、非负值、Def 引用和互斥配置校验。
  - 不保存当前无人机、任务、能量或目标。
- `ShuttleDroneDef`
  - 描述 actor ThingDef、角色能力、载重、移动参数、能量/完整度上限和 loadout 引用。
  - 不包含调度算法或模组探测逻辑。
- `DroneBayProfileContributor`
  - 把已安装/启用模块的静态能力写入现有 profile contribution sink。
  - 不读取 runtime task 或 deployed actor。

MVP 中 `ShuttleDroneBayModuleDef.moduleTypeID = support`，并安装到 support/optional 槽位；不修改
`ShuttleModuleTypeCatalog`。

### Durable Domain State

- `ShuttleDroneBayRuntimeState`
  - 是一个模块实例的 durable root，保存 save version、slot 列表、operation 列表、task 列表和
    单调 ID 计数器。
  - 负责 Scribe、初始化、上限校验和 holder child-root 暴露。
  - 不做地图扫描、任务打分、移动、战斗或货舱提交。
- `DroneSlotRuntimeState`
  - 保存稳定 agent ID、drone/loadout defName fallback、生命周期、停靠能量/完整度、已部署
    Thing 引用、最近失败和唯一携带物 holder。
  - 不选择任务，不直接操作 map/cargo backend。
- `DroneOperationState`
  - 保存 operation 类型、阶段、来源/目标稳定引用、child task ID、完成/取消/失败结果。
  - 不执行 tick，不直接持有 Job。
- `DroneTaskState`
  - 保存 typed task、目标引用/格子、数量、依赖阶段、assigned agent、lease expiry、重试和
    commit phase。
  - 不持有 JobDriver、路径对象或后台线程 future。
- `DroneTaskLease`
  - 表达 agent、task、获得 tick、到期 tick 和 lease revision；作为 task 的 durable live state
    保存。
  - 运行时 claim index 从 lease 重建，不另存第二套 authority。
- `DroneWorkOffer`
  - transient value，包含工作来源、目标稳定标识、能力要求、优先级和快照 revision。
  - 不 Scribe，不跨地图/session 保留。
- `DroneAgentSnapshot`
  - transient、只读、可用于打分；只包含稳定 ID、位置数值、可用角色、载荷、电量和状态。

### Module Lifecycle Composition

- `ShuttleDroneRuntimeSystem`
  - 唯一的 built-in module runtime 注册入口。
  - 负责 `AppliesTo`、state 创建、`Reconcile`、`Tick`、功耗/动态质量、`CanRemove`、
    `PreLaunchValidate`、安装/移除/到达 hooks。
  - 只编排下列 focused services，不内置工作扫描、寻路、搬运或战斗算法。
- `DroneLifecycleService`
  - 部署、召回、actor cross-reference 对账、失联/摧毁和停靠状态转换。
  - 不分配工作，不存货舱。
- `DroneTaskReconciler`
  - 在加载、目标消失、agent 消失、lease 过期和 operation 不一致时修复或 fail closed。
  - 不创建新地图目标，不执行任务动作。
- `DroneRuntimeProfiler`
  - 记录扫描、规划、分配、actor tick、路径、货物提交和兼容适配成本。
  - DevMode/诊断专用，不改变调度结果。

### Work Collection And Planning

- `DroneWorkOfferCollector`
  - 按 cadence 调用已注册的内部工作来源，执行候选上限与预算。
  - 不把 offer 直接写成 Job，不决定最终 agent。
- `DroneWorkSourceRegistry`
  - 显式注册核心 source adapter，拒绝反射扫描和 XML class-name 激活。
  - MVP 是内部 seam，不公开给第三方。
- `DroneDirectedCommandSource`
  - 把玩家已确认的 attack/haul/hunt command 转成定向 offer 或 operation 请求。
- `DroneHaulWorkSource`
  - 从已验证 lister/designation/区域来源生成搬运 offer；不调用任意 WorkGiver。
- `DroneThreatWorkSource`
  - 在战斗里程碑启用，提供合法敌对目标快照；不执行射击。
- `DroneOperationPlanner`
  - 把 offer 转为固定 operation 模板和 child tasks，处理大宗拆分与狩猎阶段。
  - 不打分 agent，不访问 weapon backend。
- `DroneAssignmentPlanner`
  - 对 agent snapshot 与可运行 task 做确定性贪心匹配。
  - 主线程版本只做纯计算；将来若后台化，仍使用同一输入/输出语义。
- `DroneTaskLeaseService`
  - 原子地建立、续期、释放内部 lease，并维护可重建 claim index。
  - 不触碰 vanilla reservations。
- `DroneTaskDispatcher`
  - 根据 task 类型和 agent backend 选择具体 executor，处理 start/cancel/result 转换。
  - 不包含具体 haul/combat/Pawn JobDriver 行为。

### Thing Execution

- `Thing_ShuttleDrone`
  - 最小 map actor，保存原版 Thing 物理状态并提供 selection/render/attack-target 身份。
  - 不拥有工作中控和货舱业务。
- `DroneAgentTickService`
  - 以 active agent 为单位调用移动和当前 task executor，返回结构化进度/失败。
  - 不收集新工作，不操作 UI。
- `DroneMovementService`
  - 负责 Thing actor 的移动状态、可达性、阻挡恢复和到达判断。
  - 具体采用 cell path 还是验证过的浮点飞行，必须在 Milestone 2 spike 后确定；不照搬天工
    1900 行 movement comp。
- `DroneHaulTaskExecutor`
  - 负责到目标、短事务拾取、携带、返回/入舱和失败恢复。
  - 货舱提交委托给 `DroneCargoTransferService`。
- `DroneCargoTransferService`
  - 只封装 slot holder 与 `IShuttleCargoResourceBroker` 之间的存入、拒绝、重试和恢复结果。
  - 不扫描任务，不直接访问 transporter。
- `DroneCombatTaskExecutor`
  - 战斗里程碑中负责到位、面向、射击请求、目标重验和结果上报。
  - 实际武器生命周期/弹药由已验证的 weapon seam 拥有。
- `DroneHuntOperationPolicy`
  - 只定义狩猎目标合法性、死亡确认和是否创建 corpse-haul child task。
  - 不复制一套射击实现。

### Future Pawn Execution

- `PawnDroneTaskDispatcher`
  - 只在 Pawn spike 通过后加入，接收已分配 typed task 和一个真实 Pawn agent。
  - 选择已知的 Job adapter，创建 Job，并交给 Pawn JobTracker。
- `PawnDroneJobAdapterRegistry`
  - 显式注册已知 task-to-Job adapter；不扫描所有 JobDef/WorkGiver。
- `PawnDroneJobReconciler`
  - 观察 Pawn 当前 Job 的完成/中断/失败，并转换为 task result；不复制 Job 状态。
- 每个具体 adapter 只负责一种已验证的工作语义，例如 haul 或 repair。只有出现第二种真实实现
  后才抽公共接口，避免先造万能 `IDroneJobAdapter`。

Pawn 执行目录不得被 Thing 后端引用。若 spike 证明 Pawn 的需求、性能或存档成本不合适，以上
类可以不落地，核心 operation/task/state 不受影响。

## Anti-Superclass Rules

- 不创建同时负责工作扫描、分配、移动、战斗、搬运、UI、Scribe 和兼容的 `DroneController`、
  `DroneComp` 或 `DroneUtility`。
- `ShuttleDroneRuntimeSystem` 只做模块框架编排；任何具体工作行为必须在 focused service。
- 不创建一个同时包含 Thing、Pawn、CE、天工、货舱和 UI 方法的万能 backend interface。
- known core task 使用 typed state/handler，不靠字符串 tag 的大 `if/else`。
- bridge/compat 只做外部类型适配，不拥有 operation、rollback 或 cargo transaction policy。
- UI model builder 不执行 command，command handler 不拼 UI。
- 任何类如果开始同时拥有三个以上独立变化原因，或因为加入新任务类型必须修改无关生命周期/
  UI/存档逻辑，先拆类再继续。
- 大类拆分以责任和依赖方向为依据，不为追求文件数量把一个事务随意切成互相回调的碎片。

## Expected Touched Files

本次计划整理只新增：

- `plans/SHUTTLE_DRONE_FRAMEWORK_EXECPLAN.md`

未来实现预计触及以下明确路径；Milestone 0 完成后必须根据真实 API 更新本节，未确认的可选
compat/Pawn 文件不得提前创建：

- `Source/Defs/ShuttleDroneBayModuleDef.cs`：无人机舱静态配置。
- `Source/Defs/ShuttleDroneDef.cs`：无人机 actor/能力/loadout 静态配置。
- `Source/Profile/Contributors/DroneBayProfileContributor.cs`：派生能力贡献。
- `Source/Runtime/Modules/Drone/ShuttleDroneBayRuntimeState.cs`：durable root/holder tree。
- `Source/Runtime/Modules/Drone/DroneSlotRuntimeState.cs`：单槽 lifecycle 与 carry holder。
- `Source/Runtime/Modules/Drone/DroneOperationState.cs`：协同行动状态。
- `Source/Runtime/Modules/Drone/DroneTaskState.cs`：原子任务状态。
- `Source/Runtime/Modules/Drone/DroneTaskLease.cs`：任务租约值。
- `Source/Runtime/Modules/Drone/ShuttleDroneRuntimeSystem.cs`：模块运行时接入。
- `Source/Runtime/Modules/Drone/DroneLifecycleService.cs`：部署/召回/恢复。
- `Source/Runtime/Modules/Drone/DroneTaskReconciler.cs`：任务与引用对账。
- `Source/Runtime/Modules/Drone/DroneWorkOfferCollector.cs`：工作来源采集。
- `Source/Runtime/Modules/Drone/DroneWorkSourceRegistry.cs`：内部显式 source 注册。
- `Source/Runtime/Modules/Drone/DroneOperationPlanner.cs`：固定 operation 拆分。
- `Source/Runtime/Modules/Drone/DroneAssignmentPlanner.cs`：确定性匹配。
- `Source/Runtime/Modules/Drone/DroneTaskLeaseService.cs`：lease/claim 管理。
- `Source/Runtime/Modules/Drone/DroneTaskDispatcher.cs`：执行后端分派。
- `Source/Runtime/Modules/Drone/DroneAgentTickService.cs`：活动 agent tick 组合。
- `Source/Runtime/Modules/Drone/DroneRuntimeProfiler.cs`：性能诊断。
- `Source/Runtime/Modules/Drone/Thing_ShuttleDrone.cs`：最小 Thing actor。
- `Source/Runtime/Modules/Drone/DroneMovementService.cs`：Thing 移动。
- `Source/Runtime/Modules/Drone/DroneHaulTaskExecutor.cs`：搬运执行。
- `Source/Runtime/Modules/Drone/DroneCargoTransferService.cs`：slot holder 到 cargo broker。
- `Source/Runtime/Modules/Drone/DroneCombatTaskExecutor.cs`：战斗执行，后置里程碑。
- `Source/Runtime/Modules/Drone/DroneHuntOperationPolicy.cs`：狩猎阶段策略。
- `Source/Runtime/Modules/BuiltInShuttleModuleRuntimeRegistry.cs`：显式注册无人机 runtime。
- `Source/Runtime/Modules/ShuttleModuleRuntimeCoordinator.cs`：仅在现有窄 context/hook 不足且 spike
  给出证据时扩展；不得为无人机加入具体业务。
- `Source/Commands/ShuttleDroneCommands.cs`：typed command DTO。
- `Source/Commands/ShuttleDroneCommandHandler.cs`：命令校验与 runtime service 调用。
- `Source/Presentation/ShuttleDroneBayReadModel.cs`：detached UI 模型。
- `Source/Presentation/ShuttleDroneBayReadModelBuilder.cs`：从只读 runtime snapshot 生成 UI 模型。
- `Source/UI/ShuttleControl/Pages/Drone/*`：固定 host zone 中的无人机页；具体文件按现有 V3 页面拆分
  模式在 UI 里程碑列清。
- `Defs/ModularShuttle/Modules/Modules_DroneBay.xml`：无人机舱模块 Def。
- `Defs/ModularShuttle/Runtime/Drones_Shuttle.xml`：actor/loadout Def。
- `Languages/English/Keyed/CeleTech_Shuttle.xml`：英文文案。
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`：中文文案。
- `Source/CMC_Shuttle_Extension.csproj`：所有新增 C# 文件的显式 compile includes。

只有 Pawn spike 通过后才增加 `Source/Runtime/Modules/Drone/Pawn/`；只有外部 API spike 通过后才
确定天工/CE optional assembly 的准确项目和路径。本计划禁止在未审计现有 integrations 项目
结构前猜一个新程序集路径。

## Migration / Save-Load Risk

总体风险为高，原因是新增 durable task state、Thing cross-reference 和 `ThingOwner`。

规则：

- 无人机 runtime state 自带 `CurrentSaveVersion` 和无破坏 migration hook。
- 旧存档没有无人机 bucket 时由现有 runtime registry 正常创建空状态，不修改现有 assembly
  topology、profile 或其他模块 bucket。
- 所有 Def 引用保存独立 defName fallback；缺失/重命名 Def 时保留 slot/operation 记录并
  fail closed，不静默删除携带物或模块。
- slot、operation、task 使用稳定且单调的本地 ID，不使用列表下标作为长期身份。
- actor cross-reference 在 PostLoad/Reconcile 后验证；缺失 actor 不直接生成替代品，先按 lifecycle
  和 holder 真相判定 missing/recoverable/fatal。
- slot carry holder 必须 deep-save，并通过 holder tree 可达。
- transient offer、snapshot、claim index、路径缓存和 backend binding 不 Scribe。
- Pawn 后端若落地，Job 由 Pawn 原版保存；runtime task 只保存外部执行关联的稳定标识/阶段，
  不 deep-save Job。
- 每次 schema 修改都要在本计划记录旧版本读取、缺失字段默认值和非法值 sanitize 策略。
- 任何需要把 deployed actor 或 holder 加入 launch payload 的需求都会触发独立 ExecPlan，不能在
  migration 中隐式加入。

## Implementation Plan / Milestones

### Milestone 0: Exact API Characterization And Design Freeze

目标：

- 用真实源码和最小 spike 固定 Verse、天工、武器和现有模块框架边界，不猜接口。

行动：

- 记录 `WorkGiver`、Job 创建、JobDriver、reservation、ThingOwner、spawn/despawn 和 save/load
  的实际调用链。
- 记录天工四种浮游炮 loadout、gun Def、图形/音效、特殊 Comp lifecycle、召回和销毁语义；
  核对显示文案与实际 gun Def 不一致风险，但不修改旧内容。
- 证明现有 runtime context 是否足以驱动 spawned actor；不足时提出最小、通用、无业务的
  context 扩展。
- 证明 per-slot holder 的 holder-root/Scribe 结构。
- 固定 MVP：Thing 后端的部署/召回、定向搬运、攻击、狩猎；其他工作不承诺。
- 在开始源码改动前创建单独 checkpoint，保留当前 weapon/DBH 等用户工作。

出口条件：

- 本计划的 Expected Touched Files、state authority、tick ownership 和 spike 结论已更新。
- 不存在“稍后再猜”的关键 Verse/weapon/holder 接口。

### Milestone 1: Neutral Domain And Save Schema

目标：

- 建立不依赖 Thing/Pawn/CE/天工的 operation/task/slot 状态，暂不在地图生成无人机。

行动：

- 加入 drone/module Def 和 profile contributor。
- 加入 bay/slot/operation/task/lease state、版本、上限和 sanitize。
- 加入 transient offer/snapshot 与确定性 ID/revision 规则。
- 注册 `ShuttleDroneRuntimeSystem`，只做 state creation/reconcile、静态功耗/质量和空状态验证。
- 用 dev-only inspect/dump 验证状态，但不把 live state 暴露给 UI。

出口条件：

- 旧存档加载不创建幽灵任务；新状态 idle save/load 等价。
- Profile 可重建且不含 runtime truth。
- runtime system 类没有地图扫描或具体任务行为。

### Milestone 2: Thing Actor Lifecycle

目标：

- 完成一架无武器、无货物 actor 的部署、移动基础 spike、召回、保存和销毁恢复。

行动：

- 实现最小 `Thing_ShuttleDrone`、lifecycle service 和 actor tick service。
- 在 cell path 与天工式浮点飞行之间用真实阻挡、屋顶、门、越界、地图卸载和性能测试选择，
  不混合两套位置 authority。
- 明确 deployed actor HP 与 docked integrity 的一次性转换。
- 保存/加载 deployed、recalling、missing、destroyed 状态。
- 已部署/失联时阻止模块移除和发射。

出口条件：

- 无物品、无任务时的所有生命周期测试通过。
- actor 重复生成、丢失 cross-ref 和 host 摧毁不会制造幽灵无人机。

### Milestone 3: Directed Haul Vertical Slice

目标：

- 用一个玩家定向搬运命令打通 offer -> operation -> task -> lease -> Thing executor -> cargo broker。

行动：

- 实现 directed source、operation planner、assignment planner、lease service 和 dispatcher。
- 实现 slot holder、holder tree、haul executor 和 cargo transfer service。
- 明确部分 stack、目标失效、Pawn 后占用、货舱满、召回、断电和中途摧毁的恢复结果。
- 所有 map/ThingOwner/cargo broker 提交在主线程完成。

出口条件：

- 任何失败路径都能指出物品唯一 owner。
- 没有直接 transporter mutation，没有复制/丢失物品。
- 两架无人机不会因内部 claim 搬同一 stack count。

### Milestone 4: Automatic Sources And Cooperative Operations

目标：

- 在不引入通用 Job 捕获的前提下，支持自动搬运和有限协作。

行动：

- 加入受限的 haul work source、dirty/cadence/cache 和候选预算。
- 实现大 stack 拆分、operation 阶段、agent 丢失后的 child task 重排。
- 加入稳定优先级、距离/电量/载重评分和确定性 tie-break。
- 加入 task/operation 取消、lease expiry 和 benign Pawn race。

出口条件：

- 多无人机结果与单线程确定性基线一致。
- 自动扫描在无人机/目标数量上有明确上限，不每 tick 扫全图。

### Milestone 5: Combat And Hunting After Weapon Prerequisites

前置条件：

- `WEAPON_SYSTEM_REBUILD_EXECPLAN.md` 已提供可验证的非 Legacy 武器生命周期/射击 seam。
- 目标 loadout 的 Verse/天工/CE holder、muzzle、CompTick 和 ammo authority 已完成 spike。

目标：

- 支持定向攻击、自动威胁响应和狩猎 operation，不复制穿梭机武器系统。

行动：

- 加入 threat source、combat executor 和 hunt policy。
- 复用天工视觉/loadout/音效和已验证的标准 Verb 内容；特殊 Comp 经 optional typed adapter。
- 狩猎采用攻击、死亡确认、可选尸体搬运三个阶段。
- CE 不可安全托管时按 loadout 给出明确不兼容原因。

出口条件：

- 无 `LegacyWeaponBackend` 引用。
- 无第二套弹匣 authority。
- CE 开关和天工缺失不会导致红字循环或删除无人机舱状态。

### Milestone 6: Pawn Job Compatibility Feasibility Spike

目标：

- 用一个真实 Pawn 无人机和一个明确的 vanilla 工作验证未来丰富 Job 兼容的实际代价。

行动：

- 选择一个已知工作，例如 vanilla haul 或 repair；记录 race、reservation、needs、health、
  faction、work settings、ThinkTree、save/load 和性能成本。
- task 分配后才生成真实 Job；Job 由 Pawn JobTracker/JobDriver 保存和执行。
- 验证 task result 与 Job 中断/失败的单向映射，不复制 Job。
- 对比 Pawn actor 与 Thing actor 的 tick、组件、存档、UI 和 CE 武器托管成本。
- 形成决策：发布 Pawn backend、仅保留内部实验，或拒绝。

出口条件：

- 只根据 spike 证据决定，不因为“未来可能需要所有工作”而默认发布 Pawn。
- 无隐藏 proxy Pawn，无全局 reservation 补丁。

### Milestone 7: Optional Compatibility And Extension Boundary

目标：

- 在有第二个真实适配对象后，固定最小兼容接口。

行动：

- 为已验证的天工特殊 loadout、CE 或一个真实第三方工作来源加入 typed optional adapter。
- 主 DLL 保持无硬引用；API 版本不匹配时一次性诊断并 fail closed。
- 只有两个以上真实实现共享稳定语义时才抽公共接口。
- 内部 registry 仍不自动等于 public SDK；若要公开，另行记录命名空间、版本、状态所有权、
  failure isolation 和注册时机。

出口条件：

- 第三方不能直接写 runtime/cargo/assembly。
- 缺失适配 DLL 或 API 漂移不影响核心无人机 state 加载。

### Milestone 8: Performance Review And Optional Pure Assignment Worker

目标：

- 先证明瓶颈，再决定是否后台化纯匹配。

行动：

- 测量 1、4、10 架无人机及低/中/高候选量下的扫描、路径、分配和 executor 开销。
- 优先优化 cadence、dirty source、candidate cap、cache 和近似评分。
- 只有 assignment planner 本身持续超预算时，实现 immutable primitive snapshot worker。
- 加 revision cancel、地图卸载/存读档失效、确定性回放和主线程 revalidation。

出口条件：

- 没有 worker 访问 Verse/Unity 对象。
- 后台结果与同步基线在相同 snapshot 下完全一致；过期结果被安全丢弃。

### Milestone 9: UI, Localization, Documentation And Release Closeout

目标：

- 提供固定区域中的易用无人机控制页，并完成发布矩阵。

行动：

- 加 detached read model、commands、状态/失败文案和地图 targeter。
- 常用操作保持一级可达：部署、召回、攻击、搬运、狩猎、取消。
- 高级自动策略放二级区，不修改主窗口骨架。
- 更新本计划 Progress、Verification、Surprises、Decision Log 和 Outcome。
- 完成 build、内容、package 和 in-game manual matrix。

出口条件：

- UI 无 live state 写入，现有武器展示无回归。
- 发版包不包含源码/缓存/调试产物，并在目标模组矩阵下通过。

## Verification Commands

每个源码里程碑至少运行：

```powershell
git diff --check
```

```powershell
dotnet build Source\CMC_Shuttle_Extension.csproj -p:Configuration=Release -p:Platform=AnyCPU
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1
```

静态边界审计：

```powershell
rg -n "WorkGiver|JobDriver|JobTracker|ReservationManager" Source\Runtime\Modules\Drone
```

Thing 后端目录不得出现原版 Job 执行依赖；允许的引用只能位于已通过 spike 的 `Drone/Pawn`
目录或纯诊断注释。

```powershell
rg -n "CompTransporter|VanillaTransporterCargoBackend" Source\Runtime\Modules\Drone
```

结果应为空；入舱必须通过 `IShuttleCargoResourceBroker`。

```powershell
rg -n "Task\.Run|Thread|Parallel|async|await|Unity\.Jobs" Source\Runtime\Modules\Drone
```

Milestone 8 以前结果应为空。Milestone 8 以后只允许在纯 snapshot assignment 实现中出现。

```powershell
rg -n "CombatExtended|CMC_Drone|CompFunnelHauler|CompDroneMovement" Source -g "*.cs"
```

主项目不得出现外部类型硬引用；剩余引用必须是 optional compat 或明确的元数据/诊断文本。

```powershell
rg -n "LegacyWeaponBackend" Source\Runtime\Modules\Drone Source\Commands Source\Presentation
```

结果必须为空。

最终内部发布：

```powershell
powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package
```

```powershell
powershell -ExecutionPolicy Bypass -File tools\Test-ShuttleModContent.ps1 -ReleasePath "release\CeleTech Arsenal - Shuttle Extension.zip"
```

## Manual Test Matrix

### Installation And State Layers

- 无人机舱安装到 support/optional 槽位；错误槽位明确拒绝。
- 启用/禁用、移除/替换遵守 complexity、power 和 cargo-sensitive gates。
- 旧存档无 drone bucket 时正常加载；Profile 重建，不保存 Profile。
- 缺失 drone/loadout Def 时 topology 和 holder 保留，功能 fail closed。

### Deploy, Recall And Recovery

- 单架/多架部署、重复部署命令、无可用槽位、断电和越界。
- idle、moving、working、returning、recalling、missing、destroyed 各阶段 save/load。
- actor 被摧毁、host 被摧毁、地图卸载、host despawn、cross-ref 丢失。
- 召回中目标消失/路径失败；不会生成重复 actor。
- deployed/recalling/missing/有任务/holder 非空时移除和发射被阻止。
- 全部召回且 holder 清空后可正常移除和发射。

### Hauling And Ownership

- 单个物品、部分 stack、完整 stack、多个 stack、大宗协作拆分。
- 目标被摧毁、合并、拆分、被 Pawn 捡起、被 Pawn reservation 后占用。
- 两架无人机同时看到同一 stack；内部 claim 不重复数量。
- 拾取前、中、后 save/load；携带中召回；deposit 前后 save/load。
- 货舱空、刚好足够、满、过滤器拒绝、物流能力缺失、断电。
- broker deposit 失败、重试、取消、安全落地和 fatal unresolved 诊断。
- drone/host 在携带中摧毁；物品唯一 owner 可证明，无丢失/复制。
- module disable/remove/launch 在 holder 非空时 fail closed。

### Cooperation And Scheduling

- 两架/四架无人机同一 haul operation，子任务数量总和正确。
- agent 中途摧毁/召回/断电，未提交任务重新分配，已提交结果不回滚。
- lease 到期、重复 result、过期 result、目标 revision 变化。
- 相同 snapshot 多次运行得到相同分配和 tie-break。
- candidate cap、扫描 cadence 和 tick budget 生效，不出现每 tick 全图扫描。

### Combat And Hunting

- 手动攻击、自动威胁、守卫/突击、集火、目标失效和友军/中立目标拒绝。
- 最大/最小射程、LOS、屋顶、fog、移动中开火策略和召回中停火。
- 狩猎合法动物、禁猎/驯服/倒地/死亡目标；死亡后可选尸体搬运。
- operation 中某架无人机丢失时剩余攻击/尸体任务正确收束。
- 弹药空、装填中、后端拒绝和特殊 Comp lifecycle。
- 现有穿梭机武器名称、数值、图标、挂点和展示完全不变。

### Pawn Backend Spike

- 真实 Pawn drone 的一个 allowlisted vanilla Job 完成、中断、失败和 save/load。
- reservation 由该 Pawn 建立/释放，task lease 与 reservation 不产生双 authority。
- Job 被 ThinkTree/玩家/危险状态中断后，task 收到一次结构化结果。
- Pawn needs、health、faction、draft、work settings 和 CE equipment 假设逐项记录。
- 不加载 Pawn backend 时，Thing backend save 正常工作。

### Mod Matrix

- 主模组 only。
- 主模组 + 天工铸造。
- 主模组 + CE。
- 主模组 + 天工铸造 + CE。
- 有 compat 创建的存档在 compat/天工/CE 缺失时加载：状态保留、功能拒绝、无红字循环。
- 无 compat 创建的存档在后来加入 compat 时，只经 reconcile 建立 runtime binding，不迁移
  assembly topology。
- optional API 版本漂移：一次清晰诊断，无部分执行。

### Performance

- 1、4、10 架无人机 idle、moving、hauling、combat。
- 低/中/高工作候选与敌人数量。
- UI 开/关、地图切换、暂停/高速、存读档。
- 分别记录 source scan、assignment、path、actor tick、cargo commit、weapon adapter。
- 若启用 worker：同步/异步结果一致，过期 snapshot 丢弃，存读档/卸载无后台回写。

## Progress

- [x] 计划：总结本轮关于轻量 Thing、Pawn Job、中控、协作和多线程的讨论。
- [x] 计划：核对原版 WorkGiver/Job/Reservation/IThingHolder 的真实边界。
- [x] 计划：核对天工浮游炮的功能、缺失能力和可复用边界。
- [x] 计划：确认模块 readiness gate 已完成，并记录 weapon backend 前置条件。
- [x] 计划：划分 state、采集、规划、分配、租约、执行、恢复、cargo、UI 和 compat 职责。
- [x] 计划：将先前“Thing-only”方向修正为中立 task core + Thing 首发 + 可选 Pawn 后端。
- [x] 计划：完成新计划文件的定向 whitespace 检查；本次没有源码改动，不运行 build/content。
- [ ] Milestone 0：精确 API characterization 和设计冻结。
- [ ] Milestone 1：中立领域状态与 save schema。
- [ ] Milestone 2：Thing actor 生命周期。
- [ ] Milestone 3：定向搬运端到端切片。
- [ ] Milestone 4：自动工作来源与有限协作。
- [ ] Milestone 5：非 Legacy 战斗与狩猎。
- [ ] Milestone 6：Pawn Job 兼容可行性 spike。
- [ ] Milestone 7：可选兼容与扩展边界。
- [ ] Milestone 8：性能审查及有证据时的纯匹配后台化。
- [ ] Milestone 9：UI、本地化、文档和发布收尾。

## Surprises & Discoveries

- 原版 Job 不是中立任务 DTO，而是与 Pawn、JobDriver、Toil 和 reservation 紧密绑定的执行
  对象。因此“中控先占 Job 再发给 Thing”会产生错误抽象。
- `IThingHolder` 对搬运很有用，但它只提供持有物 ownership/save traversal，不能替代工作
  系统。
- Thing 无人机无法与 vanilla Pawn 使用同一 reservation authority。内部 lease 加最终重验只能
  提供安全的乐观竞争；严格互斥需要真实 Pawn。
- 天工浮游炮已经足以证明轻量 Thing 战斗无人机可行，但其大型 Comp 正是本项目要避免的
  超级类结构，而且没有解决通用搬运/狩猎 Job。
- 计算量风险首先来自地图扫描和路径，不是几架无人机之间的匹配；过早多线程会增加 Verse
  线程安全、确定性和 save/load 风险。
- RimWorld PathFinder 已在受控边界内使用 Unity jobs，这不等于模组可以把 Map/Pawn/Thing
  任意放到后台线程。
- 当前武器重做仍由 Legacy 执行现有武器。无人机若现在复用 Legacy，会把临时技术债变成新
  架构依赖，因此战斗必须后置。
- 天工 QF loadout 的显示语义与实际 gun Def 可能存在不一致，需要在 Milestone 0 审计，但本
  计划不会借机修改现有显示设计。

## Decision Log

- 2026-08-01：建立内部小型无人机框架；不把功能直接堆入现有穿梭机 runtime system 或天工
  mega-comp。
- 2026-08-01：中控接入工作来源和 typed drone task，不捕获/保存原版 Job。
- 2026-08-01：采用中立 operation/task core。Thing 是首发执行后端，Pawn 是经 spike 决定的
  可选执行后端；先前 Thing-only 方向被本决策取代。
- 2026-08-01：中控是 focused services 的组合，不创建统一 `DroneController` 超级类。
- 2026-08-01：协作采用中心 operation、固定阶段和 child tasks，不采用点对点无人机通信或
  通用 DAG。
- 2026-08-01：Thing 后端使用内部 lease/claim 并读取/重验 vanilla reservation；严格互斥工作
  必须使用 Pawn 后端。
- 2026-08-01：per-slot runtime holder 是无人机携带物唯一 authority；actor 不拥有第二份 cargo
  holder，入舱只走 cargo broker。
- 2026-08-01：MVP 发射前必须召回全部无人机并清空 holder；不把无人机 holder 加入 launch
  payload。
- 2026-08-01：无人机舱首期使用 `support` module type；不增加 module/segment 拓扑类型。
- 2026-08-01：主线程、确定性、预算化调度优先。只有纯 assignment 计算经 profile 证明是瓶颈
  时才考虑后台化。
- 2026-08-01：复用天工内容和已验证战术，不复制大型实现类；特殊能力通过 typed optional
  adapter。
- 2026-08-01：无人机战斗不得依赖 `LegacyWeaponBackend`，且 CE/天工 ammo 只能有一个
  authority。
- 2026-08-01：现有武器可使用新的运行实现，但已有武器的玩家可见设计保持冻结。
- 2026-08-01：MVP 只开放内部 registry。只有第二个真实外部适配和状态/版本语义稳定后，才
  讨论 public drone SDK。

## Outcome / Handoff

当前状态：

- 无人机讨论已收束为一份可执行架构计划，没有修改 C#、XML、存档 schema 或运行 DLL。
- 推荐方向不是纯 Pawn，也不是纯 Thing 的永久封闭设计，而是中立 task core、轻量 Thing 首发、
  可选 Pawn Job 后端。
- 首个实现切片应是生命周期加定向搬运；战斗等待非 Legacy weapon seam，任意 Job 兼容等待
  Pawn spike。
- 多线程明确不是首发能力，只有 profiling 证明纯 assignment 是瓶颈时才进入 Milestone 8。
- 下一个可执行步骤是 Milestone 0：建立 drone 前 checkpoint，完成精确 API/holder/tick/weapon
  host spike，并把真实结论回写本计划后再改源码。

本次文档验证：2026-08-01 对新文件运行 no-index `git diff --check` 和行尾空白扫描，未发现
trailing whitespace 或 space-before-tab。由于本次只新增计划文档，没有运行 build、内容验证
或发布打包。
