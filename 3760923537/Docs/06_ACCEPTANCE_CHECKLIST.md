# 06_ACCEPTANCE_CHECKLIST

每次让 Codex 提交一个任务前，用这个清单做最终核对。

## 架构边界

- [ ] 没有把运行态塞进 `ShuttleProfile`
- [ ] 没有把安装关系塞进 `RuntimeState`
- [ ] 模块没有直接修改核心系统内部字段
- [ ] provider 没有变成万能接口
- [ ] bridge 没有承担业务主控职责
- [ ] UI 没有直接写底层状态

## 可扩展性

- [ ] 核心能力仍是 typed profile
- [ ] 扩展能力没有反向污染核心模型
- [ ] 新增能力如属第三方型，走注册/扩展点
- [ ] cargo 仍是核心一等对象

## 工程质量

- [ ] 变更范围与任务范围一致
- [ ] 相关验证已执行或说明原因
- [ ] 文档进度已更新
- [ ] 关键决策已记录
- [ ] 没有无意义过度抽象
- [ ] Release 构建会更新 `Assemblies/CeleTech_Shuttle.dll`，这是 RimWorld 实际加载的 DLL。
- [ ] 发布包排除 `Source/bin`、`Source/obj`、`Source/.vs`、`Source/Backup`，并确认 `Assemblies` 中没有旧名或重复 DLL。

## Release / Packaging Hygiene

- [ ] 运行 dry-run 清单：`powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1`
- [ ] 需要实际 zip 时运行：`powershell -ExecutionPolicy Bypass -File tools\New-ReleasePackage.ps1 -Package`
- [ ] `release/release-manifest.txt` 包含 `Assemblies/CeleTech_Shuttle.dll`。
- [ ] `release/release-manifest.txt` 不包含 `Source/.vs`、`Source/bin`、`Source/obj`、`Source/Backup`。
- [ ] 发布包/manifest 不包含 backup zip、`.pdb`、`.mdb`。
- [ ] `Assemblies/` 下只有 `CeleTech_Shuttle.dll` 会进入发布包；旧名或重复 DLL 必须在发布前处理。
- [ ] `Source/Backup` 作为历史参考保留在仓库/工作区，但不得进入发布包。

## Reviewer Non-Bugs

- [ ] Do not flag empty module slots after shuttle construction as a bug. Modules are
      player-installed; required module slots block launch readiness, not construction.
- [ ] Do not flag `Optional`/default slot-type fallback as a bug by itself. Current design
      intentionally uses Optional as a permissive default unless product design changes.
