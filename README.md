# LC MVP — 동양 무림 RPG (Roblox)

중국 오악(五嶽)과 구파일방·오대세가를 배경으로 한 Roblox 오픈월드 RPG의 MVP입니다.
리니지류의 성향(라우풀)·PK·강화 시스템에 무협 세계관을 입혔고, 모바일에서도 돌아가도록 가볍게 만드는 것을 목표로 합니다.

- Roblox 플레이스 ID: `106668287983086`
- 이 저장소에는 **코드(스크립트)만** 들어 있습니다. 지형·건물·무기 3D 모델은 Roblox 클라우드의 플레이스에 저장되어 있습니다.

## 주요 기능

| 분야 | 내용 |
| --- | --- |
| 직업 5종 | 검객·궁수·도사·문주·악사. 직업별 전용 무기 3단계(15종), 스킬 8개씩(총 40개) |
| 전투 | 서버 판정 기본 공격·스킬, 명중/데미지 주사위, 버프·디버프·지속 피해, 몬스터 상태이상(기절·감속·약화) |
| 모션 | 애니메이션 에셋 없이 코드로 설계한 관절 모션(`Motions`). 관절 계산(FK)으로 활시위·창끝 방향을 맞춤. 공격 중 이동 잠금 |
| 활 | 절차적으로 만든 활 3종, 오른손을 따라 당겨지는 Beam 시위와 화살 |
| 스킬 이펙트 | 스킬 40개 + 원거리 기본 공격 전용 연출(칼날 궤적, 부적, 번개, 바닥 문양, 음파 등). 클라이언트에서 그리고 근처 플레이어에게만 전송 |
| 성향·PK | 라우풀 -100~100, 풀카오틱 사망 시 아이템 손실, PK 기록, 정화 NPC |
| 성장 | 레벨·능력치(힘/민첩/체력/지능/지혜), 장비 12칸, 강화 주문서(안전 강화 이후 소실 위험) |
| 캐릭터 | 계정당 5슬롯, DataStore 저장 |
| 월드 | 3000×2400 스터드 필드: 낙양성(성벽·4성문·정전·상점가·연무장·정원으로 된 시작 마을), 구파일방·오대세가 본거지, 오악 사냥터, 황하·장강·태호, 필드 나무·바위 약 1,000개 |
| 이동 | 강호 지도(M), 문파 본거지 입구(점령전용 별도 플레이스 연결 예정) |
| UI | 어두운 칠기+금장 테마 HUD, 가운데 PK 문장 버튼, 직업 선택 카드(3D 캐릭터 미리보기), 인벤토리(I)·캐릭터(C)·스킬(K)·지도(M)·상점·단축창(F1~F8) |
| 의뢰 | 14단계 주 의뢰(대화·처치·방문·레벨), 오른쪽 위 추적창(방향·거리 안내), 지도에 목적지 표시, 어디서나 보상 수령 |
| 몬스터 | 종류별 파트 조립 외형(네발짐승·사람형·뱀·전갈), 움직일 때 다리·꼬리 흔들림(클라이언트), 매 프레임 부드러운 이동 |
| 사운드 | 오디오 API(AudioPlayer/Emitter) 기반 지역별 BGM(성 안/밖 교차), 직업별 공격음·타격음·스킬·레벨업 징·줍기 소리 |
| 개발용 | Studio 테스트 전용 채팅 명령 `/레벨 20`, `/골드 5000` |

## 폴더 구조 (Rojo)

```
src/
├─ ReplicatedStorage/          # 서버·클라이언트 공용 데이터와 모듈
│  ├─ JobData.lua              # 직업·스킬 정의
│  ├─ ItemData.lua             # 아이템·무기·상점·강화 규칙
│  ├─ MonsterData.lua          # 몬스터 능력치·드롭
│  ├─ CombatRules.lua          # 데미지·명중·HP/MP 공식
│  ├─ WorldConfig.lua          # 마을·NPC 설정
│  ├─ WorldMap.lua             # 필드 월드 지역·강·호수 데이터
│  ├─ QuestData.lua            # 의뢰(퀘스트) 목록
│  ├─ Sfx.lua                  # 효과음·배경음악 (오디오 API, 클라이언트)
│  ├─ Motions.lua              # 코드 기반 전투 모션 엔진
│  └─ SkillFx.lua              # 스킬 이펙트 (클라이언트에서 실행)
├─ ServerScriptService/        # 서버 전용
│  ├─ GameServer.server.lua    # 전투·스킬·장비·강화·성향·채팅 등 핵심 로직
│  ├─ PlayerData.lua           # DataStore 저장/불러오기 (5슬롯)
│  ├─ MonsterSpawner.server.lua# 몬스터 생성·AI·리스폰
│  ├─ CombatFx.lua             # 모션 신호·타격 반응
│  ├─ Quests.server.lua        # 의뢰 진행·보상
│  ├─ ServerApi.lua            # GameServer 기능을 다른 서버 스크립트에 공개
│  ├─ MonsterLooks.lua         # 몬스터 외형 조립
│  ├─ Npcs.server.lua          # 마을 NPC
│  └─ Town.server.lua          # 안전지대·부활 지점
└─ StarterPlayer/StarterPlayerScripts/   # 클라이언트
   ├─ HUD.client.lua           # 전체 UI
   ├─ QuestUI.client.lua       # 의뢰 추적창
   ├─ WorldMapUI.client.lua    # 강호 지도 (M)
   ├─ AudioClient.client.lua   # 상황별 BGM·효과음
   ├─ MonsterAnim.client.lua   # 몬스터 걷기 흔들림
   ├─ StatsUI.client.lua
   ├─ CombatMotionClient.client.lua
   ├─ CombatFxClient.client.lua
   └─ SkillFxClient.client.lua
tools/                          # Studio 편집 모드 전용 개발 도구 (ServerStorage)
├─ _WorldBuilder.lua            # 지형·길·강·건물·스폰 생성
├─ _Nature.lua                  # 지형 재질 칠하기, 산 재생성(능선 노이즈)
├─ _PoseFK.lua                  # 관절 FK 계산으로 모션·무기 각도 검증
├─ _MotionBench.lua             # 모션 키프레임을 정지 자세로 늘어놓고 무기 위치 확인
├─ _CastleBuilder.lua           # 낙양성(성벽·전각·지붕) 생성 도구
├─ _GraphicsPass.lua            # 조명·색감·재질·지형색 정리, 등롱 가로등·꽃잎 이펙트 (재실행 가능)
├─ _SectBuilder.lua             # 문파·세가 본거지: 이중 처마 본전, 우진각 지붕, 패루, 탑, 석등·향로
└─ texgen/                      # 이펙트·배경 텍스처 생성 스크립트 (Python, 결과는 assets/)
assets/
├─ fx/                          # 칼날 궤적·법진·번개·불꽃·충격파 등 스킬 이펙트 텍스처
└─ bg/                          # 먼 산 수묵 실루엣·안개
```

## 개발 환경

[Rojo](https://rojo.space/)로 Studio와 동기화할 수 있습니다.

```bash
rojo serve        # Studio의 Rojo 플러그인에서 Connect
```

`tools/` 폴더의 모듈은 게임에 포함되지 않으며, 필요할 때 Studio의 `ServerStorage`에 넣고 명령 창에서 `require`해 실행합니다.

## 설계 메모

- **서버 권한**: 데미지·드롭·강화 등 중요한 판정은 모두 서버에서만 처리하고, 클라이언트는 요청만 보냅니다.
- **모바일 최적화**: StreamingEnabled, 이펙트·모션 신호는 근처(220~260 스터드) 플레이어에게만 전송, 모바일·저사양 기기는 이펙트 조각 수 절반, 주변에 플레이어가 없는 몬스터는 AI 정지.
- **구조**: 필드는 하나의 월드, 문파·세가 본거지는 점령전을 위해 별도 플레이스로 분리하는 혼합형.

## 앞으로

- 문파별 본거지 플레이스와 점령전
- 새외무림·마교 지역 추가
- 마을(낙양) 상점·NPC 확장
