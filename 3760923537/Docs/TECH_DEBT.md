# TECH_DEBT

## Status Update 2026-08-08

- Temporarily reopened for manual compatibility verification: removed the `sz.yaopt` / Yet Another
  Optimizer entry from `About/About.xml` after a player report found no conflict. No optimizer-
  specific runtime behavior changed; combined-mod startup, idle, UI, save/load and flight tests
  remain the acceptance gate before treating compatibility as confirmed.
- Implemented, manual verification pending: drafted colonists use the modular shuttle's own
  right-click cockpit boarding command for both single and multi-selection. Multi-selection filters
  invalid/unreachable pawns, reports the eligible count, revalidates on click and submits one cargo
  command. Load and unload dialogs now support left-button row sweeping for maximum-select/clear
  intent while child quantity/info controls keep priority and window dragging outside cargo rows
  remains unchanged.
- Implemented, manual verification pending: generated maps now remain open while a spawned modular
  shuttle is present, including `SpaceMapParent`, so an unmanned arrival no longer loses its map and
  shuttle solely because no colonist blocks map removal.
- Implemented, manual verification pending: invalid staged animal corpses now cancel the current
  cycle, suspend the order, and recover through the existing cargo broker. Active orders can be
  cancelled without deleting staged Things, and confirmed launch pauses valid processing instead
  of blocking on it. Completion-commit corruption remains fail-closed.
- Implemented, manual verification pending: orbital shuttle visits use the existing exact-cell
  footprint targeter instead of vanilla random landing placement on small `SpaceMapParent` maps.
- Implemented, manual verification pending: both map-origin and caravan-origin launches move
  unequipped passenger-inventory weapons into top-level flight cargo. Equipped primary weapons
  remain equipped, while unsold trade weapons and mission loot stay aboard after pawn-only unload.

## Status Update 2026-05-14

- Resolved P1: GameEnder `CheckOrUpdateGameOver` is no longer short-circuited; shuttle-held colonists are handled by a narrow postfix correction.
- Resolved P1: external runtime state now has bounded writes, dev-stage load sanitization, and initialize/schema-reset failure isolation.
- Resolved P1: `ShuttleAssemblyState.RebuildIndexes` no longer silently overwrites duplicate segment/module instance IDs; development builds repair duplicate instance IDs and warn.
- P2-A: `ShuttleController.Tick` has DevMode-only section profiling for the main tick phases. Cache review found no obvious low-risk invalidation gap that should be patched in this pass.
- Resolved P1: external runtime failure isolation blocks failed runtimes without bringing down core shuttle tick/launch paths.
- Resolved P1: tick path profiling/cache gating is in place for the main shuttle tick phases.
- Completed P2-A: diagnostics/cache/log治理 closed with safe tick helpers, DevMode-only profiling, and throttled high-frequency runtime dispatcher logging.
- Completed P2-B: partial split program is closed. P2-B1 through P2-B6 remain complete; large-class splitting is paused.
- Completed P2-C: Habitat export transaction, Habitat restore transaction, LoadCargoSelectionModel, and MedicalBayPatientRecordService are complete.
- Resolved P2-6: refrigerated cargo `autoTransferIntervalTicks <= 0` now disables runtime auto-transfer scheduling instead of becoming a fallback/every-tick cadence; enabled-by-default defs with non-positive intervals report `ConfigErrors()`.
- Resolved P3: duplicate DevMode hull/armor fill gizmo removed; only the hull fill action remains because current hull armor/integrity share the same runtime path.
- Resolved P3: `Source/Properties/AssemblyInfo.cs` is UTF-8 and its garbled comments were replaced with readable English comments without changing assembly metadata values.
- Resolved P3: obvious external runtime UI/read-model status labels, page labels, tooltips, and command fallback messages now use translation keys. Runtime diagnostic/failure reason text is intentionally retained as diagnostics unless it is promoted to a UI status label.
- Resolved P3: static cache cleanup added for joy map cache, assembly work effecters, external runtime metrics, and external panel guard session state on new/load game; the joy map cache also prunes removed map IDs.
- NeedsVerification: release packaging/tool script references in DevelopmentBaseline remain handled by the packaging workflow and are not part of this code pass.

本文档记录当前已识别但本次不修复的技术债与后续重构项。这里的条目只是 backlog，不代表已经实现、修复或改变了任何游戏行为。

## P1

### 1. Profile 输入防御仍未覆盖 segment mass

**问题描述**

`ShuttleSegmentProfileContributorRunner` 中 segment mass 仍可能直接写入 profile accumulator，例如直接执行 `context.Accumulator.SegmentMass += installedSegment.SegmentDef.mass`。这绕过了 `ShuttleProfileAccumulatorContributionSink` 中已有的 finite / non-negative / clamp 防御路径。

同时，cargo region count 如果仍通过直接 `++` 或直接写 accumulator，也会绕过统一 contribution sink。

**风险**

坏的 segment Def 如果提供 `NaN`、`Infinity`、负数或极端大的 `mass`，仍可能污染最终 `ShuttleProfile`。被污染的 profile 可能继续影响载重、发射能耗、UI 显示、launch validation 或运行时同步。

**建议修法**

- 不要直接执行 `context.Accumulator.SegmentMass += installedSegment.SegmentDef.mass`。
- 给 `ShuttleProfileAccumulatorContributionSink` 增加 `internal AddSegmentMassKg(float massKg)`。
- segment mass 走 `AddNonNegativeFinite` / clamp / issue 上报路径。
- `CargoRegionCount` 不要直接 `++`，改为 `contributionSink.AddCargoRegionCount(1u)`。
- sink 不要再硬编码 `ProfileBuildIssueScope.Module`，应支持 Segment / Module / Profile 等 contribution source。

**验收标准**

- 合法 segment mass 生成的 profile 数值完全不变。
- 非法 segment mass 不会让 profile 出现 `NaN` / `Infinity`。
- 非法 segment mass 会生成明确 warning issue，且 scope/reference 指向 segment。
- cargo region count 走统一防御路径，合法结果不变。

**相关文件路径**

- `Source/Profile/ShuttleSegmentProfileContributorRunner.cs`
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`

## P2

### 2. Profile contribution issue 上报 scope 偏 module-only

**问题描述**

`ShuttleProfileAccumulatorContributionSink` 当前的 issue 上报语义偏向 module contribution。未来如果 segment-level 或 profile-level contribution 触发输入防御，可能被错误标记成 module issue。

**风险**

玩家和开发者看到的 issue scope/reference 可能不准确，导致排查 Def 或 contributor 问题时定位错误。后续新增 segment/profile contributor 后，这个问题会放大。

**建议修法**

- 将当前 module-specific 字段泛化为：
  - `ProfileBuildIssueScope contributionScope`
  - `string contributionReferenceID`
  - `string contributionFallbackReference`
- 保留现有 module 构造函数，内部转发到通用构造函数，避免破坏现有 contributor API。

**验收标准**

- module contribution issue 仍显示为 `Module`。
- segment contribution issue 能显示为 `Segment`。
- profile-level contribution issue 能显示为合适的 profile/general scope。
- 合法 profile 数值结果不变。

**相关文件路径**

- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`

### 3. 缺少 profile contribution warning 的翻译 key

**问题描述**

profile contribution 输入防御相关 warning key 需要补齐中英文翻译：

- `CT_Shuttle_Issue_ProfileContributionInvalid`
- `CT_Shuttle_Issue_ProfileContributionClamped`

建议文案保持通用，不要写死 module：

- English invalid: `{0}: ignored invalid profile contribution "{1}" value {2}.`
- English clamped: `{0}: clamped profile contribution "{1}" from {2} to {3}.`
- Chinese invalid: `{0}：已忽略无效的 profile 贡献 "{1}"，值为 {2}。`
- Chinese clamped: `{0}：已将 profile 贡献 "{1}" 从 {2} 限制为 {3}。`

**风险**

游戏内可能显示 raw translation key，或者 module / segment issue 文案不自然。

**建议修法**

- 在 English / ChineseSimplified Keyed localization 文件中补齐上述 key。
- 保持 English 和 ChineseSimplified 的占位符数量、顺序一致。
- 不翻译 defName、issue code、runtime system key 或 save label。

**验收标准**

- 游戏内不显示 raw key。
- module / segment issue 文案都自然。
- 占位符数量和顺序在 English / ChineseSimplified 中一致。

**相关文件路径**

- `Languages/English/Keyed/CeleTech_Shuttle.xml`
- `Languages/ChineseSimplified/Keyed/CeleTech_Shuttle.xml`
- `Source/Profile/ShuttleProfileAccumulatorContributionSink.cs`

### 4. `Building_ModularShuttle.RenamableLabel` setter 注释和代码不一致

**问题描述**

`RenamableLabel` setter 的注释语义与实际处理可能不一致。空字符串或纯空白字符串可能被保存成自定义名字，而不是回退默认 label。

**风险**

UI label 可能显示为空或异常，且行为不符合注释表达的语义。

**建议修法**

将 setter 改为：

```csharp
this.shuttleName = string.IsNullOrWhiteSpace(value) ? null : value.Trim();
```

**验收标准**

- `null` / empty / whitespace name 回退默认 label。
- 正常自定义名字会 `Trim()` 后保存。
- save/load 字段名不变。

**相关文件路径**

- `Source/Core/Building_ModularShuttle.cs`

### 5. `ShuttleController.CurrentProfile` 是 unsafe cache getter，容易误用

**问题描述**

`ShuttleController.CurrentProfile` 语义容易被理解成“永远可用且最新的 profile”，但它实际可能只是 cache getter。调用者可能拿到 `null` 或 stale profile。

**风险**

后续调用点可能绕过 `GetProfileForRead()` / profile rebuild gate，读取到过期 profile，进而导致 UI、launch quote、runtime sync 或 host sync 显示/行为不一致。

**建议修法**

二选一：

- 改名为 `CachedProfileUnsafe`，明确它不保证刷新。
- 或让 `CurrentProfile` 内部调用 `GetProfileForRead()` / 等价安全刷新方法。

**验收标准**

- 外部调用不会误以为 `CurrentProfile` 一定有效。
- `ShuttleProfile` 仍然不被持久化。
- load 后 profile cache 仍会失效并重建。
- profile dirty / runtime sync / external sync gate 行为不变。

**相关文件路径**

- `Source/Core/ShuttleController.cs`

## P3

### 6. `Dialog_ShuttleControl` 仍然偏大，需要继续拆

**问题描述**

`Dialog_ShuttleControl` 已经拆出部分 UI 类，但仍承担窗口生命周期、tab/page composition、assembly page 绘制、菜单打开、安装/移除命令触发、cargo/launch 入口等多个职责。

**风险**

后续新增 UI 页或控制项时，Dialog 仍可能继续膨胀，增加 review 难度，并提高 UI 直接绕过 command/service 的风险。

**建议修法**

后续继续拆分：

- `ShuttleControlAssemblyPage`
- `ShuttleControlCargoPage`
- `ShuttleControlOverviewPage`
- `ShuttleControlUIState` / `ShuttleControlViewState`

拆分时保持 `Dialog_ShuttleControl` 作为 composition root，只负责窗口生命周期、tab/page 状态和页面调用。

**验收标准**

- `Dialog_ShuttleControl` 只负责窗口生命周期、tab/page composition、少量 UI 状态。
- UI 仍然不直接修改 `AssemblyState` / `RuntimeState`。
- 安装、移除、替换、cargo filter、weapon target、hold fire 等仍走 command/service。
- 按钮文案、tooltip、排序、enabled/disabled 逻辑不变。

**相关文件路径**

- `Source/UI/Dialog_ShuttleControl.cs`
- `Source/UI/ShuttleControlIssueList.cs`
- `Source/UI/ShuttleControlPowerPanel.cs`
- `Source/UI/ShuttleControlWeaponsPage.cs`
- `Source/UI/ShuttleModuleSlotPresenter.cs`
- `Source/UI/ShuttleSegmentSlotPresenter.cs`

### 7. UI style 常量存在重复和硬编码

**问题描述**

颜色、panel 样式、header/background color 等 UI 常量仍散落在多个 UI 类里。虽然已经有 `ShuttleControlUIStyle`，但并未完全收敛所有重复常量。

**风险**

后续维护 UI 时容易出现视觉不一致，或多个类里重复修改同一风格值。

**建议修法**

- 将重复的 `PanelColor`、`SelectedColor`、header/background color 等统一收敛到 `ShuttleControlUIStyle`。
- 保持视觉输出不变，只移动常量归属。

**验收标准**

- UI 视觉不变。
- 样式常量集中管理。
- 业务逻辑、command path、read model path 不变。

**相关文件路径**

- `Source/UI/Dialog_ShuttleControl.cs`
- `Source/UI/ShuttleControlUIStyle.cs`
- `Source/UI/ShuttleControlWeaponsPage.cs`

### 8. 发布包 / review 包包含构建产物和 IDE 缓存

**问题描述**

仓库或发布包中可能包含 IDE/cache/build artifacts，例如 `.vs`、`bin`、`obj`、`*.dll`、`*.pdb`、`*.suo`、`*.vsidx`。

**风险**

发布包污染、review 噪音增加，甚至可能混入旧 dll/pdb，造成玩家加载到非预期构建产物。

**建议修法**

- 更新 `.gitignore`。
- 增加 release packaging script 或发布文档说明，明确只打包 RimWorld mod 运行需要的目录和文件。

**验收标准**

- 发布包只包含 RimWorld mod 运行需要的目录和文件。
- 不包含 IDE/cache/build artifacts。
- review diff 中不出现构建输出和本地缓存。

**相关文件路径**

- `.gitignore`
- `release/`
- `Assemblies/`
- `Source/bin/`
- `Source/obj/`

### 9. `ElectricShuttleLaunchService` 中 `ShuttleLaunchPayload` 复用存在 future-proofing 风险

**问题描述**

当前 launch loop 中如果复用同一个 `ShuttleLaunchPayload` 并在循环内修改 `GroupID`，在现有 factory 立即复制字段时通常没有问题。但如果未来 factory 保存 payload 引用，多个 skyfaller 可能共享最后一个 group id。

**风险**

未来修改 skyfaller factory 或 launch handoff 结构时，可能引入非常隐蔽的 group id 串扰问题，导致多个 spawned skyfaller 元数据错误。

**建议修法**

任选其一：

- 每个 handoff 创建独立 `ShuttleLaunchPayload`。
- 使 `ShuttleLaunchPayload` immutable。
- 把 `groupID` 作为 `CreateLeavingSkyfaller` 的显式参数。

**验收标准**

- launch 行为不变。
- 每个 spawned skyfaller 拿到自己的 group id。
- 正确性不依赖 factory 是否复制 payload 字段。

**相关文件路径**

- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/World/ShuttleLaunchPayload.cs`
- `Source/World/IShuttleSkyfallerFactory.cs`
- `Source/World/DefaultShuttleSkyfallerFactory.cs`

### 10. Habitat rest JobGiver follow-up hardening

**问题描述**

`JobGiver_GetHabitatRest` 当前是阶段 6B 的未接入 MVP。它保持无副作用，但还有三项后续整理点：

- `TryGiveJob()` 会先调用 `GetPriority()`，而 `GetPriority()` 内部会调用 `HabitatUtility.FindBestHabitatForSleep(pawn)`；随后 `TryGiveJob()` 又会再次调用 `FindBestHabitatForSleep(pawn)`。未来接入 ThinkTree 后，每个 pawn 可能扫描两次 shuttle。
- `pawn.mindState` 理论上应始终存在，但最终防御阶段可以补一个 null guard，避免特殊 pawn / modded pawn 触发异常。
- 当前硬排除 `pawn.Downed`。MVP 中这是安全行为；如果未来希望轻伤或可移动 pawn 主动去 Habitat 休息，需要重新设计可移动伤员与医疗休息边界。

**风险**

- 接入 ThinkTree 后，重复扫描会增加 AI tick 成本，尤其是在 map 上 shuttle 数量和 pawn 数量都增加时。
- 特殊 modded pawn 如果缺少 vanilla 预期字段，可能让休息 AI 在边界情况下抛异常。
- 贸然允许 downed pawn 使用 Habitat 休息，可能和 vanilla 医疗床、救援、downed pawn job 语义冲突。

**建议修法**

- 将 `GetPriority()` 与 `TryGiveJob()` 的公共查询提取为 `TryFindHabitatRestJobTarget(Pawn pawn, out Thing shuttle, out float priority)` 或等价 helper，一次完成 eligibility、priority、shuttle target 查找。
- 在 pawn eligibility helper 中增加 `pawn.mindState == null` 防御。
- 保持 `pawn.Downed` 排除，直到单独设计 Habitat 医疗/休息交互；如果要支持轻伤可移动 pawn，应明确区分 `Downed`、medical rest、普通 rest 与 shuttle habitat rest。

**验收标准**

- 接入 ThinkTree 后，每次 rest job 查询只扫描一次可用 shuttle。
- modded pawn 缺失 `mindState` 时不会抛异常，只会返回 `0f` / `null`。
- 默认行为仍不处理 `Downed` pawn。
- 不新增 Harmony，不修改 vanilla bed inheritance，不调用 `Toils_LayDown.LayDown`。

**相关文件路径**

- `Source/AI/Habitat/JobGiver_GetHabitatRest.cs`
- `Source/AI/Habitat/HabitatUtility.cs`

### 11. Launch policy for held Habitat / recreation / medical occupants

**问题描述**

当前 `CompShuttleHabitatOccupancy` 和 `CompShuttleMedicalBayOccupancy` 会把 pawn 放在各自的 holder 内，而发射链路主要迁移 vanilla transporter 的 `innerContainer`。如果 holder 内人员没有被显式处理，发射/skyfaller/world object/arrival 链路可能无法携带这些 pawn。

需要后续单独设计并实现：

1. 发射前，将 Habitat、娱乐室、医疗仓等 holder 内人员安全转移到 `innerContainer`，或提供等价的正式 launch payload transfer。
2. 解决 holder 内人员的灵能连接、关系/链接类状态在 holder、save/load、launch handoff 中丢失的问题。
3. 解决飞行中 holder 内人员丢失的问题，包括 skyfaller、world object、arrival、失败回滚和存档读档路径。

**风险**

- 直接允许发射可能导致 holder 内 pawn 不进入 payload，从地图上消失或滞留在被销毁的 holder 中。
- 简单把 pawn 转进 `innerContainer` 可能丢失 Habitat/MedicalBay admission mode、comfort/treatment 状态、dining/joy/medical records。
- holder 内 pawn 可能和 vanilla psycast / psychic bond / link / relationship / hediff comp 等系统存在隐式 map/world 假设，迁移时需要验证。

**建议修法**

- 不要直接删除 Habitat/MedicalBay occupied launch blocker。
- 先设计 `ShuttleHeldOccupantLaunchTransferPolicy` 或等价服务，明确哪些 holder 可以转移、何时转移、失败如何 rollback。
- 第一版可以选择“发射前转入 `innerContainer`”作为保守方案，但必须记录并清理对应 holder records，避免一人同时存在于 holder 与 cargo。
- 更正式的方案是扩展 shuttle launch payload，让 holder contents + records 随 skyfaller/world object/arrival 迁移，并在飞行中暂停 holder tick。
- 对灵能连接和 modded pawn state 做专项测试：入舱前、holder 内、发射中、降落后、save/load 后均不丢引用。

**验收标准**

- Habitat/娱乐室/医疗仓内有人时，发射不会丢 pawn。
- 发射失败时，pawn 回到原 holder 或安全地图位置，不会静默删除。
- 到达后，pawn 要么在 `innerContainer`/乘客流程中可恢复，要么重新进入对应 holder，且 records 一致。
- holder 内人员的灵能连接、关系链接、重要 hediff comp 状态在 save/load 和 launch/arrival 后仍可用。
- 不把 UI 直接接到 holder 或 transporter internals；写操作仍走 command/service。

**相关文件路径**

- `Source/Comps/CompShuttleHabitatOccupancy.cs`
- `Source/Comps/CompShuttleMedicalBayOccupancy.cs`
- `Source/Launch/ElectricShuttleLaunchService.cs`
- `Source/Launch/ShuttleLaunchValidator.cs`
- `Source/Cargo/LaunchCargoTransaction.cs`
- `Source/World/ShuttleLaunchPayload.cs`
