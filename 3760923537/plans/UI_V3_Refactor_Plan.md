# UI V3 重构计划：Fallback 全面退休版

> 当前有效版本：2026-06-02 计划重置。
> 本文件取代旧的“V3 shell + V2 adapter + 可回退”路线。旧版 Phase 0-6 中关于
> “先 adapter、保留 V2 fallback、等 smoke 后再决定”的内容全部作废。

## 0. 当前决定

现在的目标不是继续维护双 UI，也不是把 V2 fallback 包装得更干净，而是：

```text
V3 是唯一 Shuttle Control UI。
V2 fallback 必须拆除。
LegacyBridge 是删除队列，不是长期架构层。
如果 V2 时代代码仍有价值，把行为迁移/重命名到 UI/Common 或 UI/V3；不要再保留
可执行 V2 fallback。
```

所有后续 PR 必须让 V2 依赖指标单调下降。任何新增 `Fallback`、`Compatibility`、
`LegacyBridge`、`V2Adapter`、`ToLegacyV2Page` 包装层的做法都不符合当前计划。

## 1. 当前静态基线

| 指标 | 当前值 | 目标 |
|---|---:|---:|
| `Source/UI/V2` C# 文件 | 0 | 0 |
| `.csproj` 中 `UI\\V2` compile include | 0 | 0 |
| `Source/UI/V3/LegacyBridge` C# 文件 | 0 | 0 |
| `Source/UI/V3` 下 `UI.V2` 引用 | 0 | 0 |
| Core/settings 中 V2 entry/fallback 路由命中 | 2 inert `UseV3ControlUI` Scribe compatibility reads | 0 routing hits |

## 2. 硬约束

必须做：

- `OpenControlUI(...)` 最终只能打开 V3。
- V3 打不开时只能 reject/log，不能回退 V2。
- quick load / quick launch / passenger unload 必须走 V3 modal/action。
- V3 Shell / State / Pages / Shared Dialog 不能直接引用 `UI.V2`。
- `Source/UI/Common` 必须保持中立，不能引用 `UI.V2` 或 `UI.V3`。
- 仍需保留的 V2 行为必须迁到 `UI/Common` 或 `UI/V3`，并改成中立/V3 命名。
- 移动或删除 `.cs` 文件时必须同步更新 `Source/CMC_Shuttle_Extension.csproj`。

禁止做：

- 不要新增 LegacyBridge / Compatibility / Fallback / Adapter 包装层。
- 不要把 `UseV3ControlUI` 继续作为运行时路由开关。
- 不要保留能打开 `Dialog_ShuttleControlV2` 的 dev/debug gizmo。
- 不要让 V3 dialog/page API 接受 `ShuttleControlV2Page`。
- 不要为了“降低风险”继续保留 V2 fallback；风险通过小步迁移、编译、smoke 控制。

## 3. 新 PR 顺序

当前活跃执行计划在：

```text
plans/UI_V3_FALLBACK_RETIREMENT_EXECPLAN.md
```

摘要如下：

```text
PR-FB-00  Plan reset and guardrails
PR-FB-01  Make V3 the only control UI entry
PR-FB-02  Convert quick actions to V3-only
PR-FB-03  Retire V2 page identity and V2 view-state sync
PR-FB-04  Neutralize V2-era shared services
PR-FB-05  Replace remaining V2 dialogs with V3/Common dialogs
PR-FB-06  Remove V2-backed page/runtime panels
PR-FB-07  V3-only static closeout and V2 deletion readiness audit
PR-FB-08  Delete Source/UI/V2
PR-FB-09  V3-only smoke and closeout
PR-FB-10  Post-retirement neutral rename to Source/UI/ShuttleControl
```

Status: PR-FB-01 through PR-FB-08 are complete. PR-FB-09 static closeout is complete, but RimWorld manual smoke was NOT RUN and is still required before claiming smoke pass. PR-FB-09-FIX-A static/build repair of the V3 Main visual regression is complete using `backup/master` / `101d11c before 0.9.2` as the initial backup reference, followed by a Main-page icon/layout pass using the user-provided latest saved reference `3ab8862 after_bug_fixed`, and a Main-control visual parity pass using the external V2 visual reference at `E:\SteamLibrary\steamapps\common\RimWorld\_ModDevReference\CeleTech Arsenal - Shuttle Extension\Backup\UI`. RimWorld visual validation and screenshots were NOT RUN. PR-FB-10 remains future naming cleanup only and stays blocked until visual validation is recorded.

PR-FB-06 note: `ShuttleLegacyTutorialTargetService` was replaced by
`ShuttleControlV3TutorialTargetService` under `Source/UI/V3/Shell/Tutorial`,
and `Source/UI/V3/LegacyBridge` has been deleted. Tutorial target registration
is intentionally disabled/deferred until a V3 tutorial renderer owns target
consumption.

PR-FB-07 note: `Source/UI/V2` is isolated and ready for PR-FB-08 deletion.
Inventory: 254 files under `Source/UI/V2`, 254 `UI\V2` compile includes,
0 files missing includes, 0 includes missing files. Outside `Source/UI/V2`,
the required V2 source grep has no V2 UI/type/path hits. The only remaining
hits are the deprecated inert `UseV3ControlUI` Scribe compatibility reads in
settings. Stale V2 UI localization keys and the stale
`Source/Defs/ShuttleControlV2UIDefs.cs` filename were cleaned in PR-FB-07.

PR-FB-08 note: deleted all 254 files under `Source/UI/V2` and removed all 254
`UI\V2` compile includes from `Source/CMC_Shuttle_Extension.csproj`. No V2 UI
C# references or project includes remain. `UseV3ControlUI` remains only as
inert deprecated Scribe compatibility.

PR-FB-09 note: static greps, `git diff --check`, and Release build passed after
V2 deletion. `UseV3ControlUI` remains only as inert deprecated Scribe
compatibility. Manual RimWorld smoke was not run; the V3 manual smoke checklist
remains all Not run.

PR-FB-09-FIX-A note: V3/Common Main-page visual primitives were restored from
the backup-era style reference without restoring `Source/UI/V2`, LegacyBridge,
or V2 fallback. A follow-up pass using `3ab8862 after_bug_fixed` restored
Main-page icon/card composition and moved V3 UI texture paths into
XML-configured `ShuttleControlIconDef` entries. A second follow-up using the
external `Backup\UI` V2 visual reference restored Main-control segment/module
frames, frameless icons, status-meter frames, slot dots, and topology-node
styling through narrow V3 Main helper classes. Content validation and Release
build passed with 0 warnings / 0 errors, but RimWorld screenshot/manual visual
confirmation was not run.

## 4. 下一步：PR-FB-09-FIX-A visual validation / PR-FB-09 manual smoke / PR-FB-10

先做 V3 Main visual validation 和 V3-only manual smoke；通过后再进入 PR-FB-10 命名清理。不做未验证的 smoke pass 声明。

必须改：

```text
运行 V3-only manual smoke checklist
打开 Main 页并截图，确认 PR-FB-09-FIX-A 修复后的 Main 视觉不再是线框/debug 样式
确认没有普通路径能打开 V2
不要新增 LegacyBridge / Compatibility / Fallback / Adapter 包装层
不要重命名 Source/UI/V3
UseV3ControlUI 如仍保留，只能是旧存档 Scribe 兼容读取，不能影响 UI 路由
```

验收 grep：

```bash
test ! -d Source/UI/V2
rg -n "UI\\V2" Source/CMC_Shuttle_Extension.csproj
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|V2.*Adapter|LegacyBridge|ShuttleLegacy|Compatibility|ToLegacyV2Page|UseV3ControlUI" Source -g "*.cs"
```

目标：没有 V2 UI/source/include 命中。若 `UseV3ControlUI` 仍命中，必须明确说明它只是 inert deprecated Scribe 兼容读取。PR-FB-10 仍然只在 smoke/closeout 后做命名清理。

## 5. 全局验收

最终必须满足：

```bash
test ! -d Source/UI/V3/LegacyBridge
test ! -d Source/UI/V2
rg -n "UI\\V2" Source/CMC_Shuttle_Extension.csproj
rg -n "UI\.V2|ShuttleControlV2|Dialog_.*V2|V2.*Adapter|LegacyBridge|ShuttleLegacy|Compatibility|ToLegacyV2Page|UseV3ControlUI" Source -g "*.cs"
rg -n "UI\.V2|UI\.V3" Source/UI/Common -g "*.cs"
```

最终目标：除历史文档说明外，没有 V2 UI fallback、没有 LegacyBridge、没有 V2 compile include，V3 是唯一控制 UI。
