# 07_CODE_REVIEW

## Review goals

本项目的代码审查优先级如下：

1. 架构边界是否被破坏
2. Save/Load 是否安全
3. UI 是否绕过读写边界
4. 第三方扩展点是否污染核心
5. 代码风格与小型重构建议

## 必查问题

### P0 / Blocking

- 把运行态写进 `ShuttleProfile`
- 模块直接修改核心 runtime state
- UI 直接写底层状态
- bridge 变成业务主控对象
- save/load 破坏兼容或导致 profile 持久化
- cargo 段可在有货时被无保护拆卸

### P1 / Strong concern

- provider 变成胖接口
- 核心能力被退化成 tag + if/else
- 第三方示例模块绕过公开 API
- 计划范围之外的大型抽象或重构
- 新文档与既有规范相互冲突

### Non-blocking

- 命名不一致
- 注释不足
- 可读性一般但不影响边界正确性
- 可以后续补充的测试

## Review output format

1. Blocking issues
2. Strong concerns
3. Non-blocking issues
4. 文档同步建议
5. 最小修复路径

## Known Non-Bugs

- Empty module slots after shuttle construction are intentional. Modules are installed by
  player action; required module slots are launch-readiness gates, not construction-time
  auto-install rules.
- `Optional`/default slot-type fallback is intentional permissive behavior in the current
  design. Do not review it as strict parsing debt unless product design explicitly changes.
