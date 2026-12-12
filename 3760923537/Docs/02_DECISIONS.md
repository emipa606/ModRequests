# 02_DECISIONS

## D1. 采用混合架构，而不是“全统一能力系统”

### 决策

核心能力使用强类型 profile，扩展能力使用 registry。

### 原因

- power/shield/cargo/weapon/flight 是全船预算能力
- 这些能力需要稳定的 UI 展示与系统约束
- 如果完全退化成 tag + callback，Profile 和 Bridge 很快会失控

### 影响

Codex 在实现时必须先写稳核心 profile section，再补 extension registry。

---

## D2. Provider 使用“基接口 + facet 小接口”

### 决策

保留 `IModuleProvider`，但能力拆给小接口：

- `IProfileContributor`
- `IInstallValidator`
- `IRuntimePartFactory`
- `IModuleUIProvider`
- `IRemovalGuard`
- `ICapabilityContributor<T>`

### 原因

避免 provider 变成万能接口。

### 影响

模块作者实现自己需要的 facet 即可，不需要空实现一堆方法。

---

## D3. Bridge 按运行系统边界切分

### 决策

Bridge 按外部系统边界拆，而不是按 stat 拆。

### 原因

一个系统的能力不应该散落到多个 if/else bridge 中。

### 影响

优先实现：

- `TransporterBridge`
- `LaunchBridge`

---

## D4. Profile 不持久化

### 决策

`ShuttleProfile` 只重建，不存档。

### 原因

Profile 是派生快照；真正需要保存的是装配图和运行态。

### 影响

Save/Load 后必须强制重建 profile。

---

## D5. cargo 是核心一等对象

### 决策

cargo 不是普通“能力点”，而是特殊核心对象。

### 原因

每个 cargo 段都需要独立 region、独立校验、独立卸载限制。

### 影响

`CargoProfile`、`CargoSystem`、cargo UI host 必须是核心内建。

---

## D6. UI 必须走宿主架构

### 决策

第三方 UI 只能挂到固定 Zone，不能自由改主布局。

### 原因

一旦允许自由注入，主界面会快速失控。

### 影响

Codex 需要先实现 `ReadModel + UIZoneHost`，而不是让模块直接绘制窗口。

---

## D7. 第一批不要做自动生产

### 决策

首个行为型示例模块使用扫描模块或简单开关型功能模块。

### 原因

自动生产会把配方、库存、流程、暂停、功耗、UI 全拖进首版。

### 影响

Phase 1-3 优先验证架构，不追求复杂功能量。

---

## D8. 第三方不能直接写核心状态

### 决策

第三方扩展只能通过贡献接口、服务接口、命令和状态桶参与系统。

### 原因

直接开放核心状态会导致兼容性与调试灾难。

### 影响

后续 API 设计必须围绕“声明”和“请求”，不能围绕“直接写”。
