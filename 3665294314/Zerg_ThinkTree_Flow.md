# Zerg 전투 ThinkTree 및 타겟팅 우선순위 도식화

## 1. 타겟팅 우선순위 (`JobGiver_ZergPriorityTargetFocus`)
저그 유닛은 전투 중 다음 순서대로 타겟을 포착하고 집중합니다. **구조물 타겟팅은 현재 이 리스트에서 제외**되었으며, 대신 가장 하단에 있는 바닐라 AI(`LordDuty`)가 구조물 파괴를 전담합니다.

```mermaid
flowchart TD
    Start([적 탐색 시작]) --> Cond1{"나를 방금 공격한 적이 있는가?"}
    Cond1 -- Yes --> T1[1순위: 나를 공격한 적]
    Cond1 -- No --> Cond2{"동료를 방금 공격한 적이 있는가?"}
    Cond2 -- Yes --> T2[2순위: 동료를 공격한 적]
    Cond2 -- No --> Cond3{"반경 60칸 내 적대 인간형이 있는가?"}
    Cond3 -- Yes --> T3[3순위: 가장 가까운 인간형 폰]
    Cond3 -- No --> Cond4{"반경 50칸 내 적대 동물이 있는가?"}
    Cond4 -- Yes --> T4[4순위: 가장 가까운 적대 동물]
    Cond4 -- No --> Cond5{"초근접(5칸 내)에 중립/야생 동물이 있는가?"}
    Cond5 -- Yes --> T5[5순위: 거슬리는 근접 동물]
    Cond5 -- No --> Cond6{"그 외 탐지된 적대 폰(메카노이드 등)이 있는가?"}
    Cond6 -- Yes --> T6[6순위: 기타 가장 가까운 적대 폰]
    Cond6 -- No --> NoTarget([타겟 없음 -> 바닐라 AI 이동 로직으로 전환])
```

---

## 2. 저그 전투 ThinkTree 흐름 (Zerg Combat ThinkTree)
XML 및 C# 코드가 결합된 저그의 전체적인 두뇌(AI) 흐름도입니다. 상단부터 순서대로 조건에 맞는 행동을 시도하며, 아래로 내려갈수록 기본적이고 넓은 범위의 행동을 합니다.

```mermaid
flowchart TD
    Root([전투 로직 시작]) --> Downed{"쓰러졌는가? (Downed)"}
    Downed -- Yes --> DoDowned[쓰러짐 처리]
    Downed -- No --> Fire{"불이 붙었는가? (Burning)"}
    
    Fire -- Yes --> DoFire[불 끄기/패닉]
    Fire -- No --> Melee{"근접 위협이 있는가?\n(EmergencyMelee)"}
    
    Melee -- Yes --> DoMelee[우선적으로 주먹/물기 등 근접 반격 시도]
    Melee -- No --> TargetFocus{"위의 '타겟 우선순위' 중\n포착된 적이 있는가?"}
    
    TargetFocus -- Yes --> SetTarget[최우선 타겟 고정]
    SetTarget --> Ability{"특수 능력이 있는가?\n(도약, 가시, 담즙)"}
    
    Ability -- Yes --> DoAbility[능력 사용 (쿨다운 아닐 시)]
    Ability -- No --> RangedHold{"원거리 유닛인가?\n(RangedHoldLine)"}
    
    RangedHold -- Yes --> DoRanged[사거리 유지, 자리 잡기, 사격 대기]
    RangedHold -- No --> FightEne{"적 폰이 교전 반경 내에 있는가?\n(AIFightEnemies)"}
    
    FightEne -- Yes --> DoFight[일반 사격/근접 교전 진입]
    FightEne -- No --> Breach{"공병(Breach) 상태인가?"}
    
    Breach -- Yes --> DoBreach[원거리로 벽 타격 우선]
    Breach -- No --> Kidnap{"근처에 플레이어의 시체가 있거나\n쓰러진 폰이 있는가?"}
    
    Kidnap -- Yes --> DoKidnap[시체/폰 군락으로 납치]
    Kidnap -- No --> Vanilla{"[핵심] 타겟이 안 보이거나 막혔다\n(Vanilla LordDuty : AssaultColony)"}
    
    TargetFocus -- No --> Vanilla
    
    Vanilla --> Logic_Vanilla["바닐라 돌격 로직 실행\n(1) 문과 벽을 부수며 기지 내부로 진입\n(2) 가구, 발전기, 생산시설 등 파괴\n(3) 새로운 타겟 탐색"]
    
    Logic_Vanilla --> End([완료 / 다음 틱 대기])
```

### 💡 왜 구조물 타겟팅을 뺐나요?
기존 시스템(구조물을 타겟팅 우선순위에 직접 포함)의 치명적인 문제점은 **"벽 너머나 멀리 있는 건물을 최우선 타겟으로 잡아버리고, 정작 거기로 가는 '길'을 찾는 바닐라의 똑똑한 공병 로직을 무시해버리는 것"**이었습니다.

지금은 적 폰을 못 찾으면 **곧바로 바닐라의 `LordDuty(AssaultColony)`로 전환**됩니다.
림월드의 바닐라 습격 AI는 우리가 만든 그 어떤 로직보다 **건물을 부수고, 문을 깨고, 기지 내부로 쳐들어가는 데에 완벽하게 최적화**되어 있습니다. 간헐천을 치는 멍청한 짓도 하지 않으며, 가장 가치 있는 플레이어의 방어벽과 가구를 우선적으로 박살 냅니다!
