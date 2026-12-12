# Modular Shuttle Module Gameplay Design

Status: planned gameplay design only. This document records intended built-in module roles for the modular shuttle framework. It is not an implementation checklist and does not mean these modules already exist.

## Purpose

This document records planned built-in module gameplay for the modular shuttle framework so future implementation tasks can pick small, bounded capabilities without breaking the current architecture.

The module list below is design planning only. A module should not be treated as implemented unless active C# code and XML defs already implement that behavior.

## Design Principles

- RimWorld-first gameplay: logistics, expeditions, evacuation, landing support, colony operations, and controlled combat support.
- Avoid turning the shuttle into a full space-combat system.
- Prefer small profile/UI/command features before complex runtime systems.
- Keep dangerous state changes behind command handlers.
- Modules are not auto-installed after shuttle construction.
- Validators and contributors must not auto-install modules.
- Required modules are launch-readiness requirements only.
- Optional, default, and fallback compatibility semantics must remain unchanged.
- Cargo backend truth must remain outside AssemblyState/Profile.
- Cargo truth must stay in the cargo/backend/controller layer.
- External-mod integrations must be optional or clearly documented.

## Implementation Complexity Legend

- Profile-only: can be represented as static profile contribution.
- Profile + UI: needs display or selection UI.
- Command: needs a player action or controlled command.
- Runtime: needs tick/update behavior.
- Save state: needs persisted runtime data or migration.
- External dependency: depends on another mod or external system.

## Flight and Launch Modules

| Module | Gameplay Role | Likely Effects | Implementation Complexity | Notes |
| --- | --- | --- | --- | --- |
| 导航计算机 | Improve routine navigation. | Increase range. Reduce launch cooldown. | Profile-only initially. | Good early candidate because it fits existing flight profile tuning. |
| 高级导航模块 | Allow autonomous or low-crew flight rules. | Allow flight without colonists when the launch rules permit it. | Profile + launch validation / launch rule. | Must not bypass safety checks accidentally. Should be a launch capability flag, not automatic launch behavior. |
| 推进控制模块 | Improve drive efficiency under load. | Lower energy cost per tile. Improve maximum loaded range. | Profile-only initially. | Should affect the flight energy formula through controlled profile contribution, not cargo truth. |
| 起降稳定器 | Improve bad-weather launch handling. | Remove severe weather launch restriction when the capability is present. | Launch validation / weather rule. | Should be implemented as a specific launch validator exception/capability. |
| 电力调节器 | Improve charging support. | Increase charging speed. Does not change cargo truth. | Profile-only initially, maybe runtime later. | Should affect battery charge capability or power profile, not cargo backend. |

## Cargo and Containment Modules

| Module | Gameplay Role | Likely Effects | Implementation Complexity | Notes |
| --- | --- | --- | --- | --- |
| 标准货舱模块 | Add ordinary cargo capacity and organization. | Increase cargo region count. | Profile-only. | Current cargo backend remains authoritative. |
| 冷藏货舱模块 | Protect temperature-sensitive cargo. | Reduce spoilage for food and medicine during transport. | Runtime or cargo item handling later. | First version may be UI/profile flag only. |
| 贵重货舱模块 | Protect valuable stored cargo during shuttle loss. | Preserve contents better after shuttle destruction or explosion. | Explosion/destruction handling. | Needs careful event handling; should not duplicate cargo truth. |
| 囚犯舱模块 | Support secure prisoner transport. | Allow safe prisoner loading and transport rules. | Cargo loading rules + UI. | Must respect RimWorld prisoner handling. |
| 动物舱模块 | Support animal transport. | Allow animal transport. May auto-feed animals later. | Cargo loading + runtime/job/food handling. | Auto-feeding likely requires runtime or cargo item interaction. |
| 装卸辅助模块 | Improve loading workflow. | Shorten loading time or increase loading pawn work efficiency. | Job/work speed integration. | Should improve loading workflow, not directly mutate cargo. |
| 实体关押模块 | Support containment for special entities. | Allow entity containment if the target ecosystem defines entities. | Unknown/entity containment system. | High-risk and needs definition depending on what "entity" means in the mod ecosystem. |

## Medical and Evacuation Modules

| Module | Gameplay Role | Likely Effects | Implementation Complexity | Notes |
| --- | --- | --- | --- | --- |
| 医疗舱 | Support medical evacuation. | Allow injured pawns to be marked as priority load. UI displays medevac capability. | Profile + UI + loading priority. | Strong RimWorld fit. |
| 伤员稳定模块 | Stabilize casualties after landing. | Act as temporary medical bed/stabilization point. Reduce evacuation penalty. | Runtime/map support/UI. | Could start as profile/UI only, with deeper medical behavior later. |
| 低温休眠舱 | Support long expeditions and evacuation. | Later connects to pawn hediff behavior. | Save state / hediff later. | Do not implement hediff behavior in first pass. |
| 快速撤离模块 | Improve repeated evacuation operations. | Lower relaunch cooldown. | Profile-only or launch cooldown capability. | Good early candidate. |
| 娱乐室 | Support pawn morale during operations. | Increase recreation value later. | Pawn need interaction later. | First version can be profile/UI support tag. |

## Expedition and Colony Support Modules

| Module | Gameplay Role | Likely Effects | Implementation Complexity | Notes |
| --- | --- | --- | --- | --- |
| 通讯模块 | Provide field communications. | After landing, provide comms-console-like function or unlock recall. | Map support + command. | Recall should go through command/launch flow, not direct teleport. |
| 传感器模块 | Support detection/scanning. | Scan hidden or invisible things if a target system defines them. | External detection mechanics / runtime. | Needs definition of "隐形的东西". Could start as quest/event/scanning support. |
| 工作台模块 | Provide limited field production. | Simple repair and automatic assembly. | Map support / bill / job integration. | Avoid making it a universal workbench too early. |
| 机械体充电模块 | Support mechanoid logistics. | Charge mechanoids. | Mechanoid energy integration. | Needs compatibility with Biotech/mechanitor mechanics if applicable. |
| 无人机模块 | Provide drone-based utility. | Carry drones for specialized functions. | Pawn/thing spawn, AI/job, runtime/save state. | High complexity; later-stage feature. |
| 卫生联动模块 | Integrate hygiene facilities. | Provide toilet, septic, or bathroom support. | External dependency. | Must be optional integration with the relevant hygiene mod. Do not make this a hard dependency unless explicitly chosen. |

## Combat Support Modules

| Module | Gameplay Role | Likely Effects | Implementation Complexity | Notes |
| --- | --- | --- | --- | --- |
| 武器舱 | Integrate 天工铸造 weapons into the shuttle. | Weapon bay provides slots/integration for those weapons. | External dependency + UI/runtime/combat integration. | Do not design as space dogfighting. Focus on map-side landing support, evacuation cover, or shuttle defense. |
| 护盾模块 | Protect the shuttle. | Provide shuttle shielding. | Runtime + damage interception + save state. | High complexity. First version may be profile/UI only before actual damage interception. |
| 火控雷达模块 | Support weapon targeting and fire control. | Enable advanced weapon targeting/fire-control behavior. | Combat UI / targeting / weapon integration. | Should be required for advanced weapon behavior, not for basic shuttle launch unless a specific combat layout requires it. |

## Suggested Development Priority

### Phase 1: Low-risk profile modules

- 导航计算机
- 推进控制模块
- 电力调节器
- 标准货舱模块
- 快速撤离模块

### Phase 2: UI and command-supported modules

- 高级导航模块
- 起降稳定器
- 医疗舱
- 通讯模块
- 装卸辅助模块

### Phase 3: Cargo and pawn-specialized modules

- 囚犯舱模块
- 动物舱模块
- 冷藏货舱模块
- 贵重货舱模块
- 伤员稳定模块
- 低温休眠舱

### Phase 4: External integration / high-complexity modules

- 武器舱 using 天工铸造
- 护盾模块
- 火控雷达模块
- 机械体充电模块
- 卫生联动模块
- 无人机模块
- 实体关押模块

## Explicit Non-Goals for First Implementation Pass

- No space dogfighting.
- No direct world-map bombardment unless separately designed.
- No contributor or validator may install modules.
- No direct cargo mutation outside cargo backend/command flow.
- No hard dependency on external mods unless explicitly chosen.
- No third-party save-state API in the first pass.
- No automatic module installation after construction.

## Notes for Future Codex Tasks

Future implementation prompts should pick one small module or one small capability at a time.

Each task should state:

- whether it is profile-only, UI, command, runtime, or save-state;
- which profile section or capability it affects;
- whether it touches cargo truth;
- whether it depends on external mods;
- Debug and Release build requirements.

Implementation tasks must still follow the module-readiness gate, command boundaries, read-model boundaries, cargo backend boundaries, and save/load compatibility rules from the active architecture documents.
