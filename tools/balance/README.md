# 밸런스 시뮬레이터 (오프라인)

ReplicatedStorage의 실제 데이터(MonsterData·JobData·ItemData·WorldMap·QuestData·CombatRules)를 그대로 불러와
레벨별 처치 시간, 처치당 잃는 HP, 레벨업 시간을 계산한다. Roblox 없이 [Luau CLI](https://github.com/luau-lang/luau/releases)로 돈다.

```
python3 build.py prog.luau && luau bundle.luau      # 직업별 Lv10·15·20·25·28까지 걸리는 시간 (혼자 한 마리씩)
python3 build.py tune.luau && luau bundle.luau      # 몬스터별 현재 값과 목표에 맞춘 HP·공격·경험치 제안
```

- `lib.luau`: 플레이어 모델(능력치 배분·레벨대 장비·스킬 회전·MP)과 몬스터 수치
- `prog.luau`: 레벨마다 가장 효율 좋은 사냥감을 골라 레벨업 시간을 더한다. 앞에 `GEAR="lag"`(장비 한 단계 늦게) · `GEAR="nocraft"`(Lv26 제작 전용 방어구 없이, 상점 장비만), `MAXL=32`(몇 레벨까지), `REGEN_OOC=0.03`, `VERBOSE=true` 같은 값을 붙여 바꿀 수 있다
- `econ.luau`: 사냥으로 들어오는 금전·주문서·재료. `prog.luau`와 함께 묶는다 (`NOPROG=true` 줄 + prog.luau + econ.luau)
- `tune.luau`: 목표(처치 시간·처치당 HP 손실·한 대 피해 상한·레벨당 분)에 맞춰 수치를 제안한다
- 모델은 단순화되어 있다(광역기·여러 마리 몰이·파티는 빠짐). 실제 플레이 시험과 함께 쓴다
- 직업끼리 비교는 이 모델이 원거리 견제·광역기를 빼서 믿기 어렵다. Studio 사냥 시험(봇이 같은 사냥터에서 2분 사냥: 경험치·죽음, 또는 사거리 안 시간당 피해)을 함께 본다
- `econsim.luau`: 게임 경제 시뮬레이션 — Lv1→32 금전 흐름(물약·이동·상점·제작비), 제작 재료 모으는 시간, 만렙 뒤 시간당 수입, 문파 신물 재료 시간, 강화 몬테카를로, 보따리 기댓값, 금전 상품의 무게
  (`python3 build.py econsim.luau /tmp/np.luau prog.luau && luau bundle.luau`, `/tmp/np.luau`는 `NOPROG=true` 한 줄)
