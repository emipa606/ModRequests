# 04_TASK_BOARD

## T1. 建立核心聚合根与三层状态

目标：
- 实现 `CompModularShuttleCore`
- 实现 `ShuttleController`
- 实现 `AssemblyState / RuntimeState / ShuttleProfile`

完成标准：
- 可创建 controller
- 可标记 dirty 并重建 profile
- Save/Load 可工作
- Profile 不持久化

---

## T2. 定义 Segment / Module Def 与实例状态

目标：
- 定义 segment/module 的 Def
- 定义 instance state 与 slot 模型

完成标准：
- 支持固定动力舱段
- 支持可选 segment 插槽
- 支持模块安装关系

---

## T3. Provider 与默认数据驱动 Provider

目标：
- 定义 provider 基础接口
- 提供纯静态模块的默认 provider

完成标准：
- 纯 stat 模块可无需专门代码类也能贡献 profile
- provider 使用 facet 小接口

---

## T4. Profile Builder 与核心 typed sections

目标：
- 实现 `ShuttleProfileBuilder`
- 实现 layout/mass/crew/power/shield/weapon/cargo/flight/ui

完成标准：
- 安装变化可全量重建 profile
- cargo bay descriptor 可生成
- validation issues 可输出

---

## T5. 核心 Runtime Systems

目标：
- 实现 `PowerSystem`
- 实现 `ShieldSystem`
- 实现 `CargoSystem`
- 实现 `WeaponSystem`
- 实现 `LaunchSystem`

完成标准：
- 系统能应用 profile
- Tick 可推进最小运行逻辑
- 状态独立持久化

---

## T6. Bridge 接入

目标：
- `TransporterBridge`
- `LaunchBridge`

完成标准：
- cargo/launch 能对接真实运行系统
- bridge 不承担业务主控职责

---

## T7. Command 与 ReadModel

目标：
- 定义 command 基础设施
- 定义 read model

完成标准：
- 安装/拆卸/启停走命令
- UI 只依赖 read model

---

## T8. 主界面、舱段页、cargo 页

目标：
- 落地 UI 草图的三层宿主
- 定义固定 Zone

完成标准：
- 主界面展示总览与入口
- 舱段页展示模块卡片
- cargo 页生成 cargo region

---

## T9. 第三方扩展 API 与示例模块

目标：
- `CapabilityRegistry`
- `UIZoneHost`
- 示例扫描模块

完成标准：
- 示例模块可通过公开 API 接入，不改核心

---

## T10. 调试、兼容与测试

目标：
- profile inspector
- issue viewer
- save migration
- 缺失模块 fallback
- tests

完成标准：
- 可以定位 profile/build/save/load 问题

## 当前推荐执行顺序

T1 -> T2 -> T3 -> T4 -> T5 -> T6 -> T7 -> T8 -> T9 -> T10

---

## T11. Dubs Bad Hygiene 联动复查（代码完成，待游戏内验证）

玩家反馈：
- 卫生模块看起来无法连接 Dubs Bad Hygiene 管线。
- 囚室囚犯无法使用机载厕所。
- 医疗仓患者无法使用机载厕所。

已按 `plans/DBH_INTEGRATION_HARDENING_EXECPLAN.md` 完成代码加固：清水与污水管网
分别识别和调用；连接检查前刷新 DBH 脏管网；囚室内 Pawn 与栖居舱、医疗仓一样
保持 Tick；卫生与膀胱服务优先调用 DBH 自身的需求方法；界面会分别提示供水/排污
连接以及 DBH 未创建囚犯或患者需求的情况。性能审计已移除 60 Tick 热路径上的静态
元数据重建和重复 ThingComp 管线扫描，并加入仅开发者模式启用的低频分段计时。
Release 编译和内容校验已通过。

仍需在游戏中完成清水/污水独立管网、断线/重连、囚犯需求开关、医疗仓患者以及
含乘员存档读档的测试矩阵，因此此项暂不标记为完全关闭。
