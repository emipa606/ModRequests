# PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN

## Purpose / Big Picture

鏈换鍔′笉鏄户缁墿鏋舵瀯锛屼篃涓嶆槸琛?caravan/trade 鍏ㄥ吋瀹癸紝鑰屾槸鎶婂綋鍓?modular shuttle 浠庘€滈鏋跺凡榻愨€濇帹杩涘埌**涓€鏉＄湡姝ｅ彲鐜╃殑鏈€灏忕幇瀹為棴鐜?*锛?
- 鍦板浘涓婃湁涓€鏋剁湡瀹?shuttle building
- 瀹冩寕鐪熷疄 vanilla/Odyssey comps
- 鐜╁鑳借璐с€佽ˉ鐕冩枡銆佹墦寮€绐楀彛銆佸紑濮嬮€夋嫨鐩爣骞跺彂灏?- 绂诲紑鍚庤繘鍏?travelling world object
- 鍒拌揪鍚庨€氳繃 incoming skyfaller 钀藉湴鎭㈠ shuttle
- on-map save/load 涓?mid-cooldown save/load 涓嶇偢

瀹屾垚鍚庯紝浠撳簱灏嗙涓€娆¤瘉鏄庯細

> 褰撳墠 typed core + controlled extensions 鏋舵瀯锛岀‘瀹炶兘鎵挎帴鐪熷疄澶栭儴杩愯閾俱€?
---

## Scope

### 鏈瑕佸仛

1. 钀藉湴鐪熷疄瀹夸富鍐呭灞?2. 鎶?`BridgeSyncContext` 浠?type-name seam 鏀剁揣鎴?typed host seam
3. 璁?`TransporterBridge` / `LaunchBridge` 鍙樻垚鐪熸鐨?external adapter
4. 鎵撻€?cargo 鐪熷鍣ㄤ笌 `RefuelFromCargoCommand`
5. 鍔犲叆 runtime control commands锛?   - `BeginLaunchTargetingCommand`
   - `ConfirmLaunchCommand`
   - `CancelLaunchWarmupCommand`
6. 鎺ラ€?world travel / arrival / landing restore
7. 鍋?smoke test锛?   - on-map save/load
   - mid-cooldown save/load

### 鏈鏄庣‘涓嶅仛

1. 涓嶆墿 registry / extension 骞冲彴
2. 涓嶉噸鍐欏弬鑰冨疄鐜扮殑鍗曚綋 building 缁撴瀯
3. 涓嶅仛 caravan / trade / merge / reform 鍏ㄥ吋瀹?4. 涓嶅厛鍋?low-level `ThingRequestGroup` / helper patch
5. 涓嶆妸 internal UI 鍋氭垚瀹屾暣 launch UI 濂椾欢
6. 涓嶄负浜嗏€滄湭鏉ユ墿灞曗€濇彁鍓嶅紩鍏ユ洿澶氭娊璞″眰

---

## Architecture constraints

1. **涓夊眰鐘舵€佽竟鐣屼笉鑳界牬鍧?*
   - `AssemblyState`锛氬畨瑁呭叧绯讳笌闈欐€侀厤缃?   - `ShuttleProfile`锛氭淳鐢熷揩鐓э紝涓嶆寔涔呭寲
   - `RuntimeState`锛歭ive 鍊笺€亀armup銆乻ummary銆乥ucket

2. **涓嶈涓轰簡璺戦€氬姛鑳藉洖閫€鍒板崟浣?building 涓绘帶**
   - 涓嶉噸寤轰竴涓柊鐨?`Building_PassengerShuttle` 椋庢牸涓績绫?
3. **bridge 鍙仛 external adapter锛屼笉鍋氫笟鍔′富鎺?*
   - cargo 瑙勫垯涓嶆斁杩?`TransporterBridge`
   - launch 瑙勫垯涓嶆斁杩?`LaunchBridge`

4. **controller 浠嶆槸鍞竴 command 鍏ュ彛锛屼絾涓嶆槸 God object**
   - controller 璐熻矗鍒嗗彂 / orchestration
   - 涓嶇洿鎺ュ啓鏁村 external side effect 缁嗚妭

5. **cargo 鐪熺浉鍙兘鏈変竴浠?*
   - actual contents truth锛歚CompTransporter.innerContainer`
   - `RuntimeState.Cargo` 鍙繚鐣?summary / occupancy / live 杈呭姪鐘舵€?   - 绂佹鍦?`RuntimeState` 鍐嶅瓨涓€浠?item list

6. **fuel 鐪熺浉鍙兘鏈変竴浠?*
   - actual fuel truth锛歚CompRefuelable`

7. **椋炶涓?world travel 鐪熺浉涓嶈鍐嶉暅鍍忚繘 `RuntimeState`**
   - on-map warmup / pending state 鍙互鍦?runtime
   - 璧烽鍚?travelling state 浜ょ粰 world-layer / skyfaller chain

8. **UI 鍙 ReadModel锛屽彧鍐?Command**
   - 涓嶅厑璁?UI 鐩存帴鎶?external comp

9. **浼樺厛澶嶇敤鐪熷疄 vanilla/Odyssey launch chain**
   - 鍏堣瘯 `CompLaunchable + TransportShipDef + WorldObjectDef + Skyfaller`
   - 鍙湁榛樿閾炬棤娉曚繚鐣?modular host 鐘舵€佹椂锛屾墠琛ユ渶灏?custom helper

---

## C# 7.3 hard constraints

鏈换鍔″繀椤绘寜 **C# 7.3** 瀹炴柦銆?
### 绂佹浣跨敤

- `??=`
- switch expression
- nullable reference types
- using declaration
- default interface methods
- record
- init-only setter
- target-typed `new()`
- file-scoped namespace
- `^` / `..`
- `is not`
- 浠讳綍 8.0+ 璇硶绯?
### 瑙︾杩欎簺鏂囦欢鏃讹紝椤烘墜鍥為€€鐜版湁 8.0 璇硶

- `Source/ModularShuttle/Core/CompModularShuttleCore.cs`
- `Source/ModularShuttle/Core/ShuttleController.cs`
- `Source/ModularShuttle/Core/ShuttleAssemblyState.cs`
- `Source/ModularShuttle/Core/ShuttleRuntimeState.cs`
- `Source/ModularShuttle/Defs/ShuttleSegmentDef.cs`
- `Source/ModularShuttle/Defs/ShuttleModuleDef.cs`
- `Source/ModularShuttle/Runtime/WeaponSystem.cs`

---

## Reference usage rules

## 鍙互鐩存帴鍊熺殑鍙傝€冨唴瀹?
1. `Source/Backup/PassengerShuttle/Buildings_Misc.xml`
   - 鍙€?`PassengerShuttle` / `Ship_PassengerShuttle` 鐗囨

2. `Source/Backup/PassengerShuttle/WorldObjects.xml`
   - 鍙€?`PassengerShuttle` world object 鐗囨

3. `Source/Backup/PassengerShuttle/Ethereal_Skyfallers.xml`
   - 鍙€?`PassengerShuttleIncoming` / `PassengerShuttleLeaving` 鐗囨

4. `Source/Backup/PassengerShuttle/PassengerShuttleIncoming.cs`

5. `Source/Backup/PassengerShuttle/PassengerShuttleLeaving.cs`

## 鍙€熺墖娈垫垨鎬濊矾锛屼笉鍑嗘暣鎼殑鏂囦欢

1. `Source/Backup/PassengerShuttle/Building_PassengerShuttle.cs`
   - 鍙€燂細
     - `shipParent.Start()`
     - fuel scan / consume 鐗囨
     - refuel gizmo 鎬濊矾

2. `Source/Backup/PassengerShuttle/CaravanShuttleUtility.cs`
   - 鍙€?launch sequence shape
   - 涓嶅甫 caravan owner / caravan destroy / caravan tile 璇箟

3. `Source/Backup/PassengerShuttle/Caravan.cs`
   - 鍙€?launch targeter / refuel gizmo 鎺ュ彛褰㈢姸
   - 涓嶆暣鎼?caravan 閫昏緫

## 鏈疆绂佹杩佸叆鐨勫弬鑰冩枃浠?
- `Caravan.cs`
- `Dialog_Trade.cs`
- `FormCaravanComp.cs`
- `CaravanMergeUtility.cs`
- `ThingListGroupHelper.cs`
- `ThingRequestGroup.cs`
- `ThingRequestGroupUtility.cs`
- `ThingDefOf.cs`

---

## Files and components

## 蹇呴』鏂板鐨?live content 鏂囦欢

- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`
- `Defs/ModularShuttle/Shuttle_TransportShipDefs.xml`
- `Defs/ModularShuttle/Shuttle_WorldObjectDefs.xml`
- `Defs/ModularShuttle/Shuttle_SkyfallerDefs.xml`
- `Defs/ModularShuttle/Shuttle_SegmentDefs.xml`
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml`
- 鏈€灏忚创鍥惧崰浣嶈祫婧愶紙鎸夋渶缁?`texPath` 鍛藉悕锛?
## 蹇呴』鏂板鐨勬簮鐮佹枃浠?
- `Source/ModularShuttle/Commands/RefuelFromCargoCommand.cs`
- `Source/ModularShuttle/Commands/BeginLaunchTargetingCommand.cs`
- `Source/ModularShuttle/Commands/ConfirmLaunchCommand.cs`
- `Source/ModularShuttle/Commands/CancelLaunchWarmupCommand.cs`
- `Source/ModularShuttle/Bridges/ShuttleHostComps.cs`锛堟垨鍚岀瓑鐨勭獎 typed helper锛?- `Source/ModularShuttle/World/ModularShuttleIncoming.cs`
- `Source/ModularShuttle/World/ModularShuttleLeaving.cs`
- 瑙嗛渶瑕佹柊澧?`Source/ModularShuttle/Defs/ShuttleDefOf.cs`

## 鏈疆楂樹紭鍏堜慨鏀圭殑鐜版湁鏂囦欢

- `Source/ModularShuttle/Core/CompModularShuttleCore.cs`
- `Source/ModularShuttle/Core/ShuttleController.cs`
- `Source/ModularShuttle/Bridges/BridgeSyncContext.cs`
- `Source/ModularShuttle/Bridges/TransporterBridge.cs`
- `Source/ModularShuttle/Bridges/LaunchBridge.cs`
- `Source/ModularShuttle/Runtime/CargoSystem.cs`
- `Source/ModularShuttle/Runtime/LaunchSystem.cs`
- `Source/ModularShuttle/Core/ShuttleRuntimeState.cs`
- `Source/ModularShuttle/ReadModel/CargoReadModel.cs`
- `Source/ModularShuttle/ReadModel/ShuttleReadModelBuilder.cs`
- `Source/ModularShuttle/UI/ShuttleCargoPage.cs`
- `Source/ModularShuttle/UI/ShuttleOverviewPage.cs`
- 瑙嗛渶瑕?`Source/ModularShuttle/UI/ShuttleWindow.cs`

---

## Milestones

## Milestone 1锛氱湡瀹炲涓诲唴瀹瑰眰钀藉湴

### 鐩爣

璁?live mod 閲岀湡姝ｅ嚭鐜帮細

- shuttle `ThingDef`
- `TransportShipDef`
- `WorldObjectDef`
- incoming / leaving skyfaller defs
- 鏈€灏?`ShuttleSegmentDef` / `ShuttleModuleDef`
- 鏈€灏忚创鍥惧崰浣嶈祫婧?
### 鍏抽敭鍔ㄤ綔

- 鏂板 live XML
- 瀹夸富鎸傦細
  - `CompModularShuttleCore`
  - `CompTransporter`
  - `CompLaunchable`
  - `CompRefuelable`
  - `CompShuttle`
- `CompModularShuttleCore` 琛ョ湡瀹炲涓?lifecycle
- 鍚告敹 `shipParent.Start()` 杩欑被瀹夸富鍚姩缁嗚妭

### 瀹屾垚鏍囧噯

- Dev 妯″紡鍙?spawn 鐪熷疄 shuttle building
- inspect pane / transporter tab / launch gizmo 鑳藉嚭鐜?- 鏃犵己澶?def / 璐村浘绾㈠瓧

### 鍏堥獙楠岃瘉

**杩欎竴姝ュ仛瀹屽悗锛岀涓€浠朵簨涓嶆槸缁х画鍐欎唬鐮侊紝鑰屾槸鍏堥獙璇侊細**
浠呴潬鐪熷疄瀹夸富 + defs + skyfaller锛岄粯璁?vanilla/Odyssey launch chain 鍒板簳宸茬粡閫氬埌浠€涔堢▼搴︺€?
---

## Milestone 2锛歵yped host seam + cargo 鐪熷鍣?
### 鐩爣

- typed host comp access
- `CompTransporter.innerContainer` 鎴愪负 cargo 鐪熺浉
- `RefuelFromCargoCommand` 璺戦€?
### 鍏抽敭鍔ㄤ綔

- 鏀规帀 `BridgeSyncContext` 鐨勫瓧绗︿覆鏌ユ壘
- `TransporterBridge` 鏀规垚 real adapter
- `CargoSystem` / `ShuttleRuntimeState.Cargo` 鍙繚鐣?live summary
- read model 鑳芥樉绀虹湡瀹?cargo / mass / fuel 鎽樿

### 瀹屾垚鏍囧噯

- cargo 鍙鍏?transporter
- fuel 鍙粠 cargo 涓娊鍙栧苟鍔犲埌 `CompRefuelable`
- cargo page / overview 鑷冲皯鏄剧ず鐪熷疄鎽樿

### 鏄庣‘绂佹

- 涓嶅湪 `RuntimeState` 鍐嶅瓨涓€浠?cargo item list
- 涓嶅湪 UI 鐩存帴璇?`innerContainer`

---

## Milestone 3锛歭aunch commands + world travel / arrival

### 鐩爣

- runtime control commands 钀藉湴
- 鍙戝皠杩涘叆鐪熷疄 travelling world object
- 鍒拌揪鍚?incoming skyfaller 鎭㈠ shuttle

### 鍏抽敭鍔ㄤ綔

- 鏂板 launch 鐩稿叧 commands
- `LaunchSystem` 鍙 on-map warmup / cancel / local pending state
- `LaunchBridge` 璐熻矗 external adapter
- 浼樺厛澶嶇敤鐪熷疄 `CompLaunchable` 閾?- 鏂板 incoming / leaving skyfaller carrier 绫?
### 瀹屾垚鏍囧噯

- 鐜╁鑳藉紑濮嬮€夋嫨鐩爣骞跺彂灏?- 鍙戝皠鍚庣寮€鍦板浘
- 涓栫晫灞傚嚭鐜?travelling shuttle
- 鍒拌揪鍚庤惤鍦版仮澶?shuttle
- landing 鍚?modular controller 鐘舵€佷粛鍙

### 鏄庣‘绂佹

- 涓嶅湪 `LaunchBridge` 閲屽仛瀹屾暣涓氬姟瑁佸喅
- 涓嶅湪 `RuntimeState` 鍐嶉暅鍍?travelling world state
- 涓嶅洜涓?launch 澶嶆潅灏卞洖閫€鎴愬崟浣?building 涓绘帶

---

## Milestone 4锛歴ave/load smoke test

### 鐩爣

纭繚杩欎笉鏄€滀竴娆℃€ф紨绀洪棴鐜€濄€?
### 蹇呮祴鍦烘櫙

1. on-map idle save/load
2. on-map cargo loaded save/load
3. warmup / cooldown 涓?save/load

### 鏆傛椂鍙瘎浼般€佷笉浣滀负鏈疆纭爣鍑?
- mid-flight save/load

### 瀹屾垚鏍囧噯

- load 鍚?controller 浠嶇粦瀹?host
- cargo / fuel / cooldown 涓嶉敊涔?- 浠嶅彲鎵撳紑绐楀彛锛屼粛鍙户缁彂灏勬祦绋?
---

## Verification

## 鎵嬪姩楠岃瘉娓呭崟

### A. 瀹夸富鍐呭灞?
- [ ] Dev 妯″紡 spawn shuttle
- [ ] real comps 鍏ㄦ寕涓?- [ ] internal window 鑳藉紑
- [ ] transporter tab 鑳界湅 contents
- [ ] launch gizmo 鑳藉嚭鐜?
### B. cargo / fuel

- [ ] 鑳借鍏?chemfuel
- [ ] 鑳借鍏ユ櫘閫?cargo
- [ ] `RefuelFromCargoCommand` 鍚?chemfuel stack 鍑忓皯
- [ ] `CompRefuelable.Fuel` 澧炲姞
- [ ] cargo/mass 鎽樿鍒锋柊

### C. launch / travel / arrival

- [ ] 杩涘叆 targeter
- [ ] 鍙€夋湁鏁堢洰鐨勫湴
- [ ] 鍙戝皠绂诲浘
- [ ] 涓栫晫灞傚嚭鐜?travelling shuttle
- [ ] 鍒拌揪鍚?incoming skyfaller 钀藉湴
- [ ] 钀藉湴鍚?host/controller 姝ｅ父

### D. save/load

- [ ] on-map idle save/load
- [ ] cargo loaded save/load
- [ ] mid-cooldown save/load

---

## Priority order to follow

鎸変笅闈㈤『搴忓仛锛?*涓嶈涔卞簭鎵╂暎**锛?
1. live host defs / textures
2. typed host seam
3. cargo true container
4. `RefuelFromCargoCommand`
5. launch commands
6. world travel / arrival
7. smoke tests
8. internal UI 鎽樿琛ラ綈
9. 鍏朵粬鍏煎鍏ㄩ儴鍚庣疆

---

## Common failure modes to avoid

### 1. 鎶?`Building_PassengerShuttle.cs` 鍙樼浉鎼洖鏉?
濡傛灉浣犲紑濮嬪湪 `CompModularShuttleCore` 閲屽爢锛?
- refuel 閫昏緫
- launch 閫昏緫
- skyfaller 閫昏緫
- cargo rules
- rename / label / UI

璇存槑鏂瑰悜宸茬粡姝簡銆?
### 2. 鎶?bridge 鍐欐垚 God object

濡傛灉浣犲紑濮嬪湪 `TransporterBridge` / `LaunchBridge` 閲屽仛锛?
- 瑙勫垯鍒ゆ柇
- domain 鏍￠獙
- profile 鎺ㄥ
- full world travel orchestration

璇存槑 bridge 瓒婃潈浜嗐€?
### 3. controller 鑶ㄨ儉

濡傛灉 `ShuttleController` 鐩存帴鎿嶇旱锛?
- `innerContainer`
- `CompLaunchable`
- `WorldObjects`
- `SkyfallerMaker`

璇存槑 orchestration 鍜?side effect 缁嗚妭娌℃湁鍒嗗紑銆?
### 4. 鐢熸垚鍙屼唤鐪熺浉

绂佹锛?
- `RuntimeState` 閲屽瓨 cargo item list
- `RuntimeState` 閲屽瓨鐪熷疄 fuel 鍓湰
- 璧烽鍚庣户缁湪 runtime 閲岄暅鍍?travelling world state

### 5. C# 鐗堟湰婕傜Щ

涓€鏃﹀紑濮嬫柊鍐?`??=` / target-typed `new()` / `is not`锛岀珛鍗冲洖閫€銆?
---

## Design Invariants / Non-Bugs

### Modules are not auto-installed after construction

A newly built modular shuttle is not expected to come with functional modules pre-installed.

Construction creates the shuttle assembly structure. Segment slots and module slots may be
created or materialized as empty runtime slots so the UI can display valid installation targets.
Installing cockpit, reactor, battery, cargo, navigation, support, or other modules is a later
player-driven action.

Required module slots are launch-readiness requirements, not construction-time auto-install
rules. A required module slot may remain empty after construction, but launch validation must
block launch until the player installs a compatible module.

Validators must not install modules. Bootstrap/initialization code may create empty slots, but
it must not create installed module instances unless a future explicit blueprint/autofill feature
is added.

### Optional means default/fallback compatibility

In the current modular shuttle design, `Optional` often represents the default/fallback/permissive
slot type. It should not automatically be interpreted as missing data or an authoring error.

Omitted, empty, or default slot-type fields may intentionally normalize to Optional/Default when
the intended behavior is broad compatibility. Future reviews should not flag this behavior as a
bug unless the product design explicitly changes.

Required behavior should be expressed through explicit readiness constraints such as
`isRequired=true`. Optional/default compatibility and launch-readiness requirements are separate
concepts.

If future strict Def validation is added, it must preserve intentional Optional/Default fallback
behavior and distinguish between product-designed defaults and genuinely malformed authoring data.

---

## Progress

- [x] M1 live host content layer
- [x] Phase 1A live host/skyfaller source seam restored
- [x] Phase 1A.5 UI test wiring for module install/remove
- [ ] M2 typed host seam + cargo true container
- [ ] M3 launch + world travel / arrival
- [ ] M4 smoke test

---

## Surprises & Discoveries

- 褰撳墠 live `Defs/` / `Textures/` 鍩烘湰涓虹┖锛岀湡瀹炲涓诲唴瀹瑰眰灏氭湭钀藉湴銆?- 褰撳墠 `TransporterBridge` / `LaunchBridge` 浠嶆槸 snapshot seam锛屼笉鏄?real adapter銆?- 褰撳墠 `CargoSystem` / `LaunchSystem` 浠嶅亸鏈€灏忛鏋躲€?- 褰撳墠 source 涓凡鏈夊澶?`??=`锛屼笌 C# 7.3 鐩爣涓嶄竴鑷达紱鏈疆鎺ヨЕ鍒扮殑鏂囦欢搴旈『鎵嬪洖閫€銆?
---

## Decision Log

- 鏈疆浼樺厛澶嶇敤鐪熷疄 vanilla/Odyssey launch chain锛岃€屼笉鏄厛鑷缓 travelling system銆?- cargo actual contents truth 鍥哄畾涓?`CompTransporter.innerContainer`銆?- fuel truth 鍥哄畾涓?`CompRefuelable`銆?- internal UI 鏈疆鍙仛鐪熷疄鎽樿涓庢渶灏忓懡浠ゅ叆鍙ｏ紝涓嶅仛瀹屾暣 launch UI銆?- caravan / trade / merge / reform / low-level patch 缁熶竴鍚庣疆銆?
---

## Outcome / Handoff

涓嬩竴浣嶆墽琛岃€呭紑濮嬪墠锛屽厛鍋氳繖涓変欢浜嬶細

1. 鍏堣锛?   - `AGENTS.md`
   - `PLANS.md`
   - 鏈枃浠?2. 鍏堝疄鐜?**Milestone 1**
3. **Milestone 1 鍋氬畬鍏堥獙璇侀粯璁ょ湡瀹?launch chain 閫氬埌鍝?*锛屽啀鍐冲畾 Milestone 3 閲岃涓嶈琛ユ渶灏?custom helper

濡傛灉楠岃瘉鍙戠幇锛?
- 鐪熷疄 host defs + skyfaller + `CompShuttle` 閾惧凡缁忚兘鐩存帴璧?travelling world object锛?  - 閭ｄ箞涓嶈鑷垱 world travel 浣撶郴锛?- 鍙湁 landing restore 鐘舵€佷繚鐣欏瓨鍦ㄧ己鍙ｏ紝
  - 鍙ˉ鏈€灏?arrival/restore helper锛?- 鍙湁 cargo/fuel summary 涓?internal UI 涓嶄竴鑷达紝
  - 浼樺厛鏀?read model锛屼笉瑕佹敼 UI 鐩存帴璇?comp銆?
## M1 Update (2026-04-22)

### Progress
- M1 live host content layer is now landed.
- Work in this pass stopped after M1. M2/M3/M4 were not started.

### Touched for M1
- Added live defs for:
  - `CT_ModularShuttleHost`
  - `CT_ModularShuttleTransportShip`
  - `CT_ModularShuttleWorldObject`
  - `CT_ModularShuttleIncoming`
  - `CT_ModularShuttleLeaving`
- Added minimal `ShuttleSegmentDef` / `ShuttleModuleDef` live content.
- Added placeholder textures for live host/world texPaths.
- Patched `CompModularShuttleCore` for real host first-spawn startup and C# 7.3-safe touched code.

### Decision Log
- M1 keeps the current modular host architecture and does not revive a monolithic `Building_PassengerShuttle`.
- M1 only absorbs the minimal `shipParent.Start()` startup shape needed for a real `CompShuttle` host on first spawn.
- M1 intentionally does not pull cargo truth, launch commands, world travel helpers, or restore helpers forward from later milestones.

### Outcome / Handoff
- A real shuttle building now exists in live content with the required vanilla/Odyssey comps mounted.
- Transport ship, world object, and skyfaller defs now exist in the live mod content layer.
- The next required stop is to verify how far the default vanilla/Odyssey launch chain already works before starting M2.

### Carry-forward Notes
- Compile verification passed on 2026-04-24 with `dotnet build Source/CeleTech_Shuttle.csproj`.
- In-game dev spawn verification is still pending.
- M1 follow-up patched the incoming/leaving skyfaller chain so it no longer assumes a Building_PassengerShuttle host type.
- M2 remains responsible for typed host seam tightening and real cargo truth wiring.

## Phase 1A Update (2026-04-24)

### Progress
- Restored live `ModularShuttleIncoming` / `ModularShuttleLeaving` source files to match the live XML chain.
- Reconnected first-spawn `CompShuttle.shipParent.Start()` in the live core comp.
- Work in this pass stopped before bridge, cargo truth, or launch-command implementation.

### Decision Log
- Phase 1A keeps the host thin and does not pull launch/refuel/business logic back into `Building_ModularShuttle`.
- The incoming/leaving skyfaller seam remains animation/arrival-only; it is not promoted into a launch controller.
- Real transporter/launch integration remains Phase 1B bridge work.

### Carry-forward Notes
- The live content chain is now source-complete for host + transport ship + world object + skyfallers.
- Compile verification passed on 2026-04-24 with `dotnet build Source/CeleTech_Shuttle.csproj`.
- In-game smoke verification is still pending.

## Compile Fix Update (2026-04-24)

### Progress
- Fixed current compile seams after live source files were included in `CeleTech_Shuttle.csproj`.
- This was a verification/compile-safety patch only. It did not start M2 cargo, bridge, command, launch, or read-model implementation.

### Touched
- `Source/Core/ShuttleProfile.cs`
- `Source/AssemblyState/ShuttleModule.cs`
- `Source/AssemblyState/ShuttleSegment.cs`
- `Source/Defs/ShuttleSegmentTypeCatalog.cs`
- `Source/Defs/ShuttleModuleTypeCatalog.cs`
- `Source/CeleTech_Shuttle.csproj`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.

## Phase 1A.5 UI Test Wiring Update (2026-04-24)

### Progress
- Added a practical Verse/RimWorld control window opened from the existing `Open Shuttle` gizmo.
- Added a temporary `ShuttleControlReadModel` projection so the dialog does not walk raw assembly state directly.
- Implemented module install/remove from installed segment module slots through `ShuttleController` public mutation entrypoints.
- Left `Load Cargo` and `Launch` visible but disabled as placeholders. This pass intentionally does not touch cargo truth, transporter flow, launch targeting, world travel, runtime systems, or bridges.

### Touched
- `Source/UI/Dialog_ShuttleControl.cs`
- `Source/UI/ShuttleControlReadModel.cs`
- `Source/Core/CompModularShuttleCore.cs`
- `Source/CeleTech_Shuttle.csproj`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

### Decision Log
- Current module buttons treat `ShuttleController.InstallModule` / `RemoveModule` as the narrow Phase 1A.5 command entrypoint. The UI does not mutate `AssemblyState` fields or module slot records directly.
- Segment install/remove is intentionally deferred in this pass. The left panel shows segment slot state and selection only.
- Cargo and launch remain reserved for Phase 1B/M2 bridge work; placeholder buttons prevent UI layout churn without starting external integration.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game UI/module install/remove smoke testing is pending.

## Phase 1A.5 Type and Live Content Expansion Update (2026-04-24)

### Progress
- Added `cockpit` as a first-class segment type for future crew-control testing.
- Added module types for `cockpit`, `navigation`, `support`, `scanner`, and `life-support`.
- Added concrete def classes for the new cockpit segment and expanded module kinds.
- Rewrote live segment/module XML to use the current mainline `ShuttleSegmentBaseDef` / `ShuttleModuleBaseDef` derived classes and lower-camel schema fields.
- Added `CT_KunPeng_DefaultLayout` with five segment slots: cockpit, power, support, cargo, living.
- Wired the host core comp to `CT_KunPeng_DefaultLayout`.

### Touched
- `Source/Defs/ShuttleSegmentType.cs`
- `Source/Defs/ShuttleSegmentTypeCatalog.cs`
- `Source/Defs/ShuttleModuleType.cs`
- `Source/Defs/ShuttleModuleTypeCatalog.cs`
- `Source/Defs/ShuttleCockpitSegmentDef.cs`
- `Source/Defs/ShuttleCockpitModuleDef.cs`
- `Source/Defs/ShuttleNavigationModuleDef.cs`
- `Source/Defs/ShuttleSupportModuleDef.cs`
- `Source/Defs/ShuttleScannerModuleDef.cs`
- `Source/Defs/ShuttleLifeSupportModuleDef.cs`
- `Source/Profile/ShuttleProfileBuilder.cs`
- `Source/CeleTech_Shuttle.csproj`
- `Defs/ModularShuttle/Shuttle_AssemblyLayoutDefs.xml`
- `Defs/ModularShuttle/Shuttle_SegmentDefs.xml`
- `Defs/ModularShuttle/Shuttle_ModuleDefs.xml`
- `Defs/ModularShuttle/Shuttle_HostThingDefs.xml`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

### Decision Log
- No `CT_Shuttle_CargoSegment_B` was added. Multiple cargo slots should install separate instances of the same `CT_Shuttle_CargoSegment` def when needed.
- The default layout now uses living instead of a second cargo slot so UI testing can cover more segment categories.
- `ShuttleSegmentBaseDef` remains the shared static field base. Only a concrete `ShuttleCockpitSegmentDef` was needed so XML can instantiate cockpit segment defs.
- Cockpit modules contribute `CrewProfile.CrewCapacity`; navigation/support/scanner/life-support are registered known module types with no current profile contribution.
- Bootstrapper behavior remains unchanged: it materializes segment slots from layout, but does not auto-install `defaultSegmentDefName` segments.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game def loading and UI segment-slot smoke testing are pending.

## Phase 1A.5 Segment UI Wiring Update (2026-04-24)

### Progress
- Extended the control-window read model with default segment def display data.
- Added segment install entry points to the selected slot view and each slot row menu.
- Added segment removal through the same UI, guarded from fixed/locked/required slots and slots with installed modules.
- Segment install/remove calls only `ShuttleController.InstallSegment` / `RemoveSegment`; the UI does not mutate `AssemblyState` or slot fields directly.
- Cargo and launch buttons remain placeholders.

### Touched
- `Source/UI/ShuttleControlReadModel.cs`
- `Source/UI/Dialog_ShuttleControl.cs`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

### Decision Log
- Bootstrapper behavior remains unchanged: layout creates segment slots only. Segment installation is now a UI/controller-driven test action.
- Invalid or protected segment removal is not offered as an active destructive action in the UI.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game segment install/remove smoke testing is pending.

## Phase 1A.5 Assembly UI Fix Update (2026-04-24)

### Progress
- Removed install-time mass-capacity rejection from `ShuttleController.InstallSegment` and `InstallModule`.
- Increased control-window row spacing for segment and module slot rows.
- Checked the `Open Shuttle` and in-window install controls. They are not gated by developer mode; only debug spawning is tied to dev-mode style setup.

### Decision Log
- Assembly installation should not be blocked by current mass capacity. Mass remains a derived profile summary here and should be enforced later by cargo/launch validation, not by basic segment/module installation.

### Touched
- `Source/Core/ShuttleController.cs`
- `Source/UI/Dialog_ShuttleControl.cs`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.

## Phase 1B Electric Drive / Cargo UI Step 1 (2026-04-24)

### Scope
- Replace visible chemfuel behavior with an electric-drive test seam while preserving the vanilla/Odyssey launch chain.
- Sync derived battery-backed remaining cargo mass capacity into `CompTransporter.massCapacityOverride`.
- Keep `CompTransporter.innerContainer` as the only durable cargo truth.
- Add a visual cargo page whose regions are display filters over the single real container.

### Decision Log
- `CompRefuelable` remains mounted for now as a hidden technical charge bucket because `CompLaunchable` still calls into it in the built-in launch path.
- Player-facing refuel gizmos and auto-refuel are disabled; batteries affect load capacity through `MassProfile`.
- The launch distance is expanded to three times the passenger shuttle fixed range (`62 -> 186`) for the current global-range test pass.
- Cargo region UI does not split or duplicate cargo storage. Region filters are a view-only presentation layer over the transporter contents.
- The early `CargoGroupCount` naming was renamed to `CargoRegionCount`; `additionalCargoGroupCount` remains as a legacy XML alias only.
- The live battery module currently contributes `additionalPowerCapacity=1000` for electric-drive load-capacity testing.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game smoke test is still pending.

## Phase 1B Cargo Region Filter Step (2026-04-24)

### Scope
- Added durable cargo region filter settings under `AssemblyState`.
- Cargo regions now use per-region `ThingFilter` settings plus a pawn toggle, similar to shelf storage filtering.
- Cargo View now assigns real transporter contents to the first matching visual region instead of duplicating rows across regions.
- Load Cargo now opens a filtered shuttle loading dialog. It filters selectable things through active cargo regions, then calls the vanilla transporter loading path.

### Decision Log
- `CompTransporter.innerContainer` remains the only real cargo container.
- Cargo region settings are persisted as static shuttle configuration, not runtime state and not profile data.
- The filtered load window does not directly move items into `innerContainer`; it populates the vanilla transporter load list and starts vanilla loading jobs.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game cargo loading and save/load validation are pending.

## Phase 1B Cargo Region UI Refinement (2026-04-24)

### Scope
- Split cargo-region pawn filtering into humans, animals, and mechanoids.
- Cargo snapshots now display both already loaded transporter contents and queued-to-load rows.
- Cargo View now has per-region scrolling and a Blocked / Unassigned visual card for rows that no active region allows.
- Load Cargo now separates passenger-style entries from normal cargo entries while still using the vanilla transporter loading path.
- Item display labels use no-count labels where available so stack counts are shown only once by the custom UI.

### Decision Log
- Pawn filters are static cargo-region configuration, so they remain in `AssemblyState`.
- Loaded and queued rows are rebuilt from `CompTransporter` on demand and are not persisted as a second cargo truth.
- People, animals, and mechanoids bypass the item `ThingFilter` and use the dedicated pawn-class toggles instead.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game cargo loading, queued-load visualization, and save/load validation are pending.

## Phase 1B Cargo / Crew UI Fix Pass (2026-04-24)

### Scope
- Reworked the filtered Load Cargo window into full-width passenger/cargo tabs so vanilla item and pawn icons are no longer squeezed out by duplicated columns.
- Added a Crew Bay page for loaded/queued pawns, including humans, animals, and mechanoids.
- Cargo View now shows non-pawn cargo with item icons; pawns are separated into Crew Bay.
- Added a Queued Load page for current `CompTransporter.leftToLoad` entries, with controlled cancel/clear actions.
- Load Cargo now asks before replacing an existing queued load instead of silently stacking or wiping pending entries.

### Decision Log
- `CompTransporter.innerContainer` remains the only loaded cargo truth, and `leftToLoad` remains the pending loading truth.
- The snapshot may carry transient `Thing` references strictly for immediate icon drawing; it is rebuilt on demand and is never persisted.
- Queue cancellation is routed through controller/command adapter methods instead of direct main UI mutation of transporter fields.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game validation is pending for human loading, item/pawn icon display, Crew Bay grouping, and queued-load cancellation.

## Phase 1B Loaded Cargo Row Unload Command (2026-04-25)

### Scope
- Added a row-level command for unloading one already loaded cargo stack or pawn from the
  real transporter container.
- Cargo View now exposes the action for loaded non-pawn cargo rows.
- Crew Bay now exposes the same action for loaded pawn rows.
- The command resolves snapshot row identity through transporter index, loaded container index,
  thing ID, and def name before dropping the thing near the shuttle.

### Decision Log
- This is not a cargo storage redesign. `CompTransporter.innerContainer` remains the only
  loaded-cargo truth and `CompTransporter.leftToLoad` remains the queued-load truth.
- The UI submits `UnloadLoadedCargoEntryCommand`; it does not touch transporter contents.
- `ShuttleController` only routes the command and reconciles host comps before calling the
  adapter. The actual `ThingOwner.TryDrop` side effect stays in `ShuttleHostCommandAdapter`.
- The single-row unload path intentionally does not call vanilla `CancelLoad` or
  `CleanUpLoadingVars`, because those methods unload/clear the entire transporter group.
- After a successful drop, the adapter calls `CompTransporter.Notify_ThingRemoved` so vanilla
  mass cache and pawn-exit effects stay synchronized.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- In-game validation is pending for unloading item stacks and pawns from loaded shuttle cargo.

## Phase 1B Source Refresh Project Sync (2026-04-26)

### Scope
- Synced `Source/CeleTech_Shuttle.csproj` with the refreshed live source tree.
- Added the new live source folders to the project compile list:
  - `Cargo`
  - `Comps`
  - `Flight`
  - `Launch`
  - `Runtime`
  - new command handlers/dispatcher
  - new world launch payload/factory files
- Kept `Source/Backup` as reference-only material and did not add it to the project.
- Updated the transitional `ShuttleHostCommandAdapter` load-cargo opener to use the current
  `Dialog_ShuttleLoadCargo` read-model constructor.

### Decision Log
- The project remains explicit about compiled live files instead of treating backup reference
  files as part of the mod assembly.
- The Load Cargo dialog now receives `ShuttleLoadCargoReadModel` and
  `IShuttleLoadCargoReadPort`; older map/transporter/config constructor wiring was removed
  from the adapter call site.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- Verified no live non-backup `.cs` files are missing from the project compile list.
- Verified no `Source/Backup` files are included by `Source/CeleTech_Shuttle.csproj`.

## Phase 1B PR 1 Launch Readiness Required Assembly Update (2026-04-26)

### Scope
- Added a dedicated assembly readiness validator for required slot and broken-reference checks.
- Launch validation now consumes assembly readiness issues directly and blocks launch on Error severity.
- Profile building projects the same readiness issues into `ShuttleProfile.Issues` so the control UI can show blocking text through its existing read model path.

### Decision Log
- `ShuttleProfileBuilder` is not the sole owner of readiness validation. It only reuses `ShuttleAssemblyReadinessValidator` for derived diagnostics.
- Empty required segment slots and empty required module slots are launch-blocking Errors.
- Installed segments/modules with missing defs and slot references pointing to missing instances are launch-blocking Errors.
- `defaultSegmentDefName` is validated as metadata and emits a Warning when missing; it does not make a slot required unless `isRequired` is true.
- No save/load fields or durable data structures were changed.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `dotnet build Source/CeleTech_Shuttle.csproj -c Release` passed with 0 warnings and 0 errors.

### Hotfix Note (2026-04-26)
- Required module readiness now treats `SegmentDef.moduleSlots` as the declared topology.
- A required def-declared module slot that is missing from materialized assembly state is a
  launch-blocking Error.
- The validator does not materialize slots and never installs modules; required module slots
  remain empty until filled by a player command.
- Missing core assembly lists are treated as launch-blocking consistency Errors instead of
  being repaired during validation.

## Phase 1B PR 3 Conservative Cargo-Safe Assembly Mutations (2026-04-26)

### Scope
- Blocked segment/module install and removal commands while the real transporter backend reports
  loaded cargo or queued loading.
- Kept cargo truth in the cargo backend / transporter path. Assembly mutation logic remains free
  of cargo runtime state.
- Tightened launch validation so any loaded cargo is rejected when derived cargo mass capacity is
  zero or negative.

### Decision Log
- The cargo-safe mutation guard lives in `ShuttleAssemblyCommandHandler`, the command boundary
  that can see both assembly mutation intent and cargo read snapshots.
- `ShuttleAssemblyMutationController` remains pure assembly logic and does not inspect cargo.
- There is still no reachable replace-module command in the live command set; the internal
  mutation helper was not exposed or changed in this pass.
- No save/load fields or profile formulas were changed.
- Final verification tightened the guard so unreadable cargo state, a missing transporter
  backend, or a missing queued-cargo backend fails the assembly command before mutation.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `dotnet build Source/CeleTech_Shuttle.csproj -c Release` passed with 0 warnings and 0 errors.

## Phase 1B PR 4 Atomic ReplaceModule Helper (2026-04-26)

### Scope
- Made `ShuttleAssemblyMutationController.ReplaceModule` pre-validate the target segment,
  module slot, replacement module compatibility, load-budget hook, and existing module
  reference before mutating assembly state.
- Kept `ReplaceModule` as an internal assembly mutation helper. No player command or UI path
  was added.

### Decision Log
- Module installation target validation is shared through a private helper used by
  `InstallModule` and `ReplaceModule`.
- Replacement no longer calls public remove-then-install helpers. It removes the old module
  and installs the replacement only after all validation succeeds, then rebuilds indexes and
  marks dirty once.
- Final verification tightened replacement ownership checks: `ReplaceModule` now requires an
  occupied target slot and confirms the referenced old module belongs to that exact segment/slot
  before any mutation.
- Failure paths leave the old slot reference in place and do not create a replacement module
  instance in assembly state.
- No save/load fields or durable schema were changed.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `dotnet build Source/CeleTech_Shuttle.csproj -c Release` passed with 0 warnings and 0 errors.

## Phase 1B PR 5 AssemblyState Index Lifecycle (2026-04-26)

### Scope
- Split `ShuttleAssemblyState.EnsureInitialized()` container/save repair from lookup-index
  rebuilding.
- Added non-persistent index lifecycle flags so normal `GetSegmentSlot`, `GetSegment`,
  `GetModuleSlot`, and `GetModule` lookups rebuild dictionaries only when indexes are missing
  or dirty.
- Kept successful assembly mutations explicit: install/remove/replace paths still rebuild
  indexes once after they finish changing topology.

### Decision Log
- `EnsureInitialized()` now initializes containers, cargo-region config, ID counters, and existing
  saved instances, then marks indexes dirty. It no longer unconditionally rebuilds dictionaries.
- Lookup methods call a private index-readiness helper instead of the full repair path.
- Add/remove helpers mark indexes dirty, while mutation controllers and bootstrapper continue to
  call `RebuildIndexes()` at known topology transition points.
- Post-load repair resets the non-persistent initialization flag, repairs saved containers once,
  marks indexes dirty, and lets the first lookup or explicit mutation rebuild the cache.
- No save/load fields or durable schema were changed.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `dotnet build Source/CeleTech_Shuttle.csproj -c Release` passed with 0 warnings and 0 errors.

## Phase 1B PR 6 Project Build Hygiene (2026-04-26)

### Scope
- Pointed Release output at the mod root `Assemblies` folder so the Release build updates the
  DLL RimWorld actually loads.
- Removed the unused Harmony project reference and About dependency declaration after verifying
  live source has no Harmony API usage.
- Added packaging hygiene checks to the acceptance checklist.

### Decision Log
- Debug and Release now both produce `Assemblies/CeleTech_Shuttle.dll`; no nested framework or
  configuration folder is created under `Assemblies`.
- Harmony is not kept as a dependency until a live patch actually uses `HarmonyLib`,
  `HarmonyPatch`, `PatchAll`, or `new Harmony`.
- Release packaging should exclude `Source/bin`, `Source/obj`, `Source/.vs`, `Source/Backup`,
  and stale duplicate DLLs. The `Assemblies` folder should contain only current loadable
  assembly outputs for this mod.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `dotnet build Source/CeleTech_Shuttle.csproj -c Release` passed with 0 warnings and 0 errors.
- Release build updated `Assemblies/CeleTech_Shuttle.dll`.
- Live source and About metadata no longer reference Harmony.
- Removed stale old-name `Assemblies/CeleTech_ShuttleExtension.dll` and `.pdb` artifacts.

## Phase 1B PR 7 Def-Driven Shuttle Tuning (2026-04-26)

### Scope
- Moved profile/launch numeric tuning out of `ShuttleProfileBuilder` and launch service
  constants into `ShuttleProfileTuningDef`.
- Added default XML tuning under `Defs/ModularShuttle/Shuttle_ProfileTuningDefs.xml` using the
  same values as the previous hardcoded behavior.
- Added a small resolver/value object so profile formulas consume one resolved tuning object
  instead of scattering `DefDatabase` lookups through formula code.

### Tuned Values
- `baseCargoRegionCount`
- `baseLaunchEnergyWd`
- `energyPerTileWd`
- `energyPerKgTileWd`
- `reserveEnergyFraction`
- `hardRangeCapTiles`
- `launchCooldownTicks`

### Decision Log
- Numeric balance changes should now be made in Def XML, not by editing
  `ShuttleProfileBuilder`.
- Built-in fallback values remain in `ShuttleProfileTuningDef` only. If the default tuning Def
  is missing, profile building logs one warning and uses those fallback values.
- Layout-specific tuning was not added in this pass. Current profile building does not retain a
  clean layout-def reference after first creation, and adding one to durable assembly state would
  be a save/schema change. The default tuning Def keeps optional/default fallback semantics intact.
- This pass does not change module installation, required module readiness, module type handling,
  or third-party extension registration.
- No save/load fields or durable schema were changed.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `dotnet build Source/CeleTech_Shuttle.csproj -c Release` passed with 0 warnings and 0 errors.

## Phase 1B Mass Capacity Semantics Investigation (2026-04-25)

### Scope
- Investigated whether `TransporterBridge` should sync `MassProfile.MassCapacity` or
  `MassProfile.RemainingMassCapacity` into `CompTransporter.massCapacityOverride`.

### Conclusion
- `MassProfile.MassCapacity` is the gross battery-derived shuttle mass budget.
- `MassProfile.TotalMass` is installed segment/module structural mass.
- `MassProfile.RemainingMassCapacity` is the actual cargo mass budget left after structural mass.
- `CompTransporter.MassCapacity` gates live cargo loading, so it should receive the remaining
  cargo capacity, not the gross budget.

### Decision Log
- `TransporterBridge.ApplyProfile` should assign clamped `RemainingMassCapacity` to
  `massCapacityOverride`.
- This keeps cargo UI/loading capacity aligned with the vanilla transporter path and prevents
  structural/module mass from accidentally increasing usable cargo capacity.

## Phase 1B Command Framework Foundation (2026-04-25)

### Scope
- Added a concrete shuttle command boundary for current player-facing mutations and external host actions.
- Routed segment/module install/remove through `ShuttleController.Execute(IShuttleCommand)` instead of public direct mutation methods.
- Routed load-cargo opening, begin-loading, queued-load clear/cancel, cargo-region settings update, and launch targeting through command objects.
- Moved load-list side effects (`AddToTheToLoadList`, `TransporterUtility.InitiateLoading`, and `MakeLordsAsAppropriate`) out of `Dialog_ShuttleLoadCargo` and into `ShuttleHostCommandAdapter`.
- Changed cargo-region filter editing to use a local UI copy and `UpdateCargoRegionSettingsCommand` for durable config writes.

### Touched
- `Source/Commands/IShuttleCommand.cs`
- `Source/Commands/ShuttleCommandResult.cs`
- `Source/Commands/ShuttleAssemblyCommands.cs`
- `Source/Commands/ShuttleCargoCommands.cs`
- `Source/Commands/ShuttleLaunchCommands.cs`
- `Source/Commands/ShuttleHostCommandAdapter.cs`
- `Source/Core/ShuttleController.cs`
- `Source/UI/Dialog_ShuttleControl.cs`
- `Source/UI/Dialog_ShuttleLoadCargo.cs`
- `Source/UI/Dialog_ShuttleQueuedLoad.cs`
- `Source/UI/Dialog_ShuttleCargoRegionFilter.cs`
- `Source/UI/Dialog_ShuttleCargoView.cs`
- `Source/CeleTech_Shuttle.csproj`
- `plans/PHASE2_REAL_SHUTTLE_LOOP_EXECPLAN.md`

### Decision Log
- This pass does not introduce a generic third-party command registry yet. Commands are typed, concrete, and scoped to current Phase 1B/Phase 2 needs.
- UI may still request read projections, but current write paths now submit commands to the controller boundary.
- `CompTransporter.innerContainer` remains the loaded cargo truth, and `CompTransporter.leftToLoad` remains the queued-load truth.
- Vanilla/Odyssey transporter and launch code are still reused as backends. Their player-facing buttons will be hidden in a later control-surface cleanup pass.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `rg` check confirmed direct load side effects now appear under `Source/Commands`, not `Source/UI`.
- In-game command smoke testing is pending.

## Phase 1B Command Naming / Initial Cargo Region Follow-up (2026-04-25)

### Scope
- Renamed command identifier property from `CommandId` to `CommandID` to keep ID acronym naming consistent.
- Added focused comments around the command write boundary, transporter loading adapter side effects, and cargo-region filter edit-copy behavior.
- Made derived `CargoProfile` include one base general cargo region before any dedicated cargo segment/module contributions.

### Decision Log
- The first cargo region represents the shuttle's undivided general hold. Dedicated cargo segments/modules add extra regions for sorting/filtering; they are not required for the shuttle to have basic load capacity.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `rg CommandId Source` returned no matches.

## Phase 1B Command Immutability Follow-up (2026-04-25)

### Scope
- Added per-command `const string ID` fields and made `CommandID` return those constants.
- Converted command payload fields to get/private-set properties to match existing immutable profile/result style.
- `BeginLoadCargoCommand` now copies incoming transferable lists at construction time so the submitted command owns its list references.

### Decision Log
- Commands remain one-shot intent objects. The project already uses get/private-set DTOs heavily, so command immutability follows that style instead of introducing public readonly fields.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
- `rg "public (string|int|bool|List<|ThingFilter) [A-Z][A-Za-z0-9]*;" Source/Commands` returned no matches.

## Phase 1B Command Executor Boundary Follow-up (2026-04-25)

### Scope
- Added `IShuttleCommandExecutor` as a narrow write-only UI boundary.
- `ShuttleController` now implements `IShuttleCommandExecutor`.
- `Dialog_ShuttleCargoRegionFilter` now holds `IShuttleCommandExecutor` instead of the full `ShuttleController`.
- Added a controller dispatch comment clarifying that core command routing remains type-based; `CommandID` is diagnostic/logging metadata.

### Decision Log
- This pass intentionally narrows only the cargo-region filter dialog. Broader UI windows still keep their current controller/read-model dependencies until matching read-provider seams are introduced.

### Validation
- `dotnet build Source/CeleTech_Shuttle.csproj` passed with 0 warnings and 0 errors.
