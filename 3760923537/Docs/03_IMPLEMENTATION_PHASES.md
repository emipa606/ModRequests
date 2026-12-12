# 03_IMPLEMENTATION_PHASES

## Phase 1：最小可运行框架

目标：

- 建立 `ShuttleController`
- 建立三层状态模型
- 建立 `ShuttleProfileBuilder`
- 建立核心 typed profile sections
- 建立最小 runtime systems
- 打通 Save/Load

完成标准：

- 可以从装配状态重建 profile
- profile 可以应用到 runtime systems
- 可以保存和载入
- 不依赖 UI 也能运行最小闭环

---

## Phase 2：内建能力接入

目标：

- 固定动力舱段
- 基础反应堆、基础护盾、基础武器
- 一个 cargo 段
- 一个 support 段
- `TransporterBridge`
- `LaunchBridge`

完成标准：

- cargo 段可改变 cargo profile
- support 段可安装示例功能模块
- 运行系统与外部系统桥接最小可用

---

## Phase 3：UI 接入

目标：

- 主界面
- 舱段界面
- cargo 页
- 模块卡片
- ReadModel + Command 通路

完成标准：

- UI 不直接写底层状态
- cargo 段插入后能生成可视区域
- 功能模块可以挂按钮或内联区

---

## Phase 4：第三方扩展支持

目标：

- `CapabilityRegistry`
- `UIZoneHost`
- `IRuntimePartFactory`
- 示例扩展模块

完成标准：

- 不改核心代码即可新增示例模块
- 示例模块能走公开 API 完成接入

---

## Phase 5：优化与测试

目标：

- profile inspector
- issue viewer
- 缺失模块 fallback
- 状态版本迁移
- 单元测试 / 集成测试

完成标准：

- 能排查 profile 构建问题
- 缺失第三方模块时不会导致存档加载失败
