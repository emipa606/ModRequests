# 01_ARCHITECTURE

## 总体架构

采用以下总体架构：

**Shuttle 聚合根 + 三层状态 + Typed Core Profile + Registered Extensions + Runtime Systems + Optional Bridges + Zone-based UI Host**

含义如下：

- `Shuttle` 是聚合根，不直接承载具体能力实现
- `AssemblyState` 只记录安装关系与静态配置
- `ShuttleProfile` 是由装配状态推导出的不可变快照
- `RuntimeState` 是运行时当前值和系统状态
- 已知核心能力使用强类型 profile section
- 扩展能力通过 registry 注册与聚合
- 运行逻辑放在 runtime systems / module runtime parts
- 只有跨外部系统边界时才使用 bridge
- UI 通过固定 Zone 挂接扩展内容

## 分层与职责

### 1. Shuttle Host / Core Comp

职责：

- 挂在实际游戏对象上
- 提供 Gizmo 入口
- 承载 `ShuttleController`
- 参与 Save/Load 和 Tick 生命周期

不负责：

- 直接计算所有能力
- 直接保存模块业务逻辑
- 直接在 UI 中做模块级行为判断

### 2. AssemblyState

职责：

- 记录安装了哪些 segment
- 记录每个 segment 安装了哪些 module
- 记录静态配置和锁定标记
- 为 segment/module 提供稳定 instance id

不负责：

- 当前电量、护盾、货物、冷却
- 运行时启停进度
- 聚合后的能力总和

### 3. ShuttleProfile

职责：

- 记录当前装配推导出的能力快照
- 作为 runtime system 的输入
- 作为 UI 的只读静态基础

不负责：

- 当前电量
- 当前护盾
- 当前 cargo 内容
- 当前武器冷却
- 其它高频运行态

### 4. RuntimeState

职责：

- 保存全船当前运行态
- 保存每个 system 的状态桶
- 保存每个 module runtime part 的状态桶

不负责：

- 安装图
- 舱段/模块定义
- 静态能力推导规则

### 5. Module Provider

职责：

- 作为模块能力入口
- 通过 facet interface 声明 profile 贡献、安装验证、运行部件、UI 入口等

不负责：

- 直接操作核心系统内部字段
- 取代 controller 成为全局协调者

### 6. ShuttleController

职责：

- 收命令
- 标记与重建 profile
- 把 profile 应用到 runtime systems
- 构建 UI read model
- 统筹 bridges

它是唯一允许协调多个层次的对象。

### 7. Runtime Systems

核心运行系统建议至少包括：

- `PowerSystem`
- `ShieldSystem`
- `CargoSystem`
- `WeaponSystem`
- `LaunchSystem`

职责：

- 接受 `ShuttleProfile`
- reconcile 自身 runtime state
- 处理本系统命令
- 在 Tick 中推进运行逻辑

### 8. Bridges

Bridge 只在需要把 profile/runtime 与外部系统对接时存在。

建议粒度：

- `TransporterBridge`
- `LaunchBridge`

不按零碎 stat 切分 bridge。

### 9. UI Layer

UI 必须通过：

- `ReadModel` 读取数据
- `Command` 修改系统

不允许：

- UI 直接改底层 state 字段
- 模块 UI 直接撕开主窗口布局

## 核心 typed profile

下列能力必须进入核心强类型 profile：

- `LayoutProfile`
- `MassProfile`
- `CrewProfile`
- `PowerProfile`
- `ShieldProfile`
- `WeaponProfile`
- `CargoProfile`
- `FlightProfile`
- `UILayoutProfile`

其中：

- `CargoProfile` 必须能导出 cargo bay descriptors
- `UILayoutProfile` 必须能支持 cargo 区域和模块详情宿主

## 扩展能力策略

核心原则：

- 已知核心能力：typed
- 未知第三方能力：registered

因此采用混合方案，而不是全统一方案。

扩展能力只负责：

- 附加功能
- 行为型模块
- 非全局预算型服务
- 自定义 UI 面板和动作
- 自定义 runtime part / runtime system
- 自定义状态桶

## 模块接入原则

模块不能直接修改核心状态。模块只允许通过以下通道参与系统：

- `IProfileContributor`
- `ICapabilityContributor<T>`
- `IInstallValidator`
- `IRuntimePartFactory`
- `IModuleUIProvider`
- 服务接口，例如 `IPowerService` / `ICargoService`
- 自有状态桶

## UI 宿主规则

页面建议：

- 主界面：总览
- 舱段界面：模块主交互宿主
- cargo 页：cargo region 宿主

Zone 建议：

- `OverviewStatusBadge`
- `OverviewQuickAction`
- `SegmentModuleInline`
- `SegmentModuleAction`
- `ShuttleTab`
- `SegmentTab`
- `CargoRegionHeader`

规则：

- 第三方不允许自由修改主界面布局
- 主界面只允许小型扩展
- 大型功能界面必须挂在独立 tab 或 segment detail

## 生命周期

1. 初始化 host/controller
2. Load `AssemblyState` 与 `RuntimeState`
3. 标记 profile dirty
4. build `ShuttleProfile`
5. apply 到 runtime systems
6. bridge 同步到外部系统
7. UI 构造 read model
8. Tick 推进运行
9. Save 只保存 assembly/runtime

## 重算机制

只有以下变化触发 profile 重算：

- 安装/拆卸 segment
- 安装/拆卸 module
- 影响静态能力的模块启停
- 静态配置变化
- 模块损坏/修复导致静态能力变化
- Load 完成

不会触发 profile 重算的变化：

- 当前电量变化
- 当前护盾值变化
- cargo 内容变化
- 武器冷却变化
- 普通 tick

第一版先做全量重建，不做 profile diff 优化。
