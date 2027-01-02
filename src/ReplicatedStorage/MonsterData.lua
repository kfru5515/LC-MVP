-- ModuleScript | 위치: ReplicatedStorage > MonsterData
-- 몬스터 데이터 (새 몬스터는 여기에 추가하고, 스폰 포인트 Attribute "Monster"에 id를 적으면 됨)
-- attack = { 주사위 개수, 주사위 면 수, 고정 보너스 }  예) { 1, 6, 2 } = 1d6+2
-- gold = { 최소, 최대 }  → 자동 지급이 아니라 바닥에 떨어진다
-- drops: 아이템도 바닥에 떨어진다
--        { id = "아이템id", chance = 확률 } 또는
--        { weaponTier = 단계, chance = 확률 } = 잡은 플레이어 직업의 해당 단계 무기 (ItemData.jobWeapons)

-- 천마전 대전 안 (맵 밖, ReplicatedStorage.CheonmaHall). 천마·좌우호법이 이 안에서는 끝까지 쫓는다
local CheonmaHall = require(script.Parent:WaitForChild("CheonmaHall"))
local MOGYO_ARENA = CheonmaHall.arena

-- 제작 재료 드롭 (CraftData): 사냥터 단계의 두 재료 + 한 단계 아래 두 재료, 깊은 곳에서는 귀한 재료.
--   낮은 확률이다 (주로 보물 상자에서 얻는다). 4단계(새외·마교)는 한 마리가 오래 걸려 확률을 두 배로
local MATS = { { "mat_hide", "mat_ore" }, { "mat_steel", "mat_silk" }, { "mat_xuan", "mat_jade" }, { "mat_heaven_silk", "mat_demon_crystal" } }
local function addMaterials(drops, tier)
	local k = tier >= 4 and 2 or 1
	local own = MATS[tier]
	if own then
		table.insert(drops, { id = own[1], chance = 0.015 * k, material = true })
		table.insert(drops, { id = own[2], chance = 0.012 * k, material = true })
	end
	local below = MATS[tier - 1]
	if below then
		table.insert(drops, { id = below[1], chance = 0.012 * k, material = true })
		table.insert(drops, { id = below[2], chance = 0.010 * k, material = true })
	end
	if tier >= 3 then
		table.insert(drops, { id = "mat_dragon_scale", chance = tier >= 4 and 0.002 or 0.0005, material = true })
	end
	if tier >= 4 then
		table.insert(drops, { id = "mat_cheonma_core", chance = 0.0004, material = true })
	end
end

-- 금전 드롭 배율 (2026-12-30 경제 시뮬레이션: 3·4단계 사냥터 금전이 쓸 곳보다 훨씬 많아 줄임). 보스는 그대로
local GOLD_TIER = { 1, 1, 0.7, 0.55 }
local function m(name, hp, attack, exp, gold, size, color, speed, tier, tierChance, extra)
	if not (extra and extra.boss) and GOLD_TIER[tier] and GOLD_TIER[tier] ~= 1 then
		local k = GOLD_TIER[tier]
		gold = { math.max(1, math.floor(gold[1] * k)), math.max(1, math.floor(gold[2] * k)) }
	end
	local d = {
		name = name,
		hp = hp,
		attack = attack,
		exp = exp,
		gold = gold,
		size = size,
		color = color,
		speed = speed,
		aggroRange = 24,
		attackRange = size / 2 + 3,
		attackCooldown = 1.5,
		respawn = 10 + math.floor(hp / 40),
		-- 드롭 (2026-12-27 리니지식으로 크게 줄임). 강화부적은 혼자 사냥 30분에 한 장쯤:
		--   단계가 높을수록 한 마리가 오래 걸리므로 확률을 높인다 (시간당 약 2장). 상점에서는 주문서를 팔지 않는다.
		--   예전 값(4.5~9%)은 Lv1~29 동안 무기 강화부적 120장이 넘게 나와 강화가 값어치가 없었다
		drops = {
			{ weaponTier = tier, chance = tierChance * 0.2 },
			{ id = "scroll_enhance", chance = ({ 0.004, 0.006, 0.008, 0.014 })[tier] or 0.008 },
			{ id = "scroll_armor", chance = ({ 0.005, 0.007, 0.01, 0.017 })[tier] or 0.01 },
			{ id = "scroll_accessory", chance = ({ 0.0025, 0.0035, 0.005, 0.008 })[tier] or 0.005 },
			{ id = tier >= 3 and "potion_hp2" or "potion_hp", chance = 0.04 }, -- 3단계 사냥터부터 상급 물약
			{ id = tier >= 3 and "potion_mp2" or "potion_mp", chance = 0.02 },
		},
	}
	addMaterials(d.drops, tier)
	for k, v in pairs(extra or {}) do
		d[k] = v
	end
	return d
end

-- 밸런스 기준 (2026-12-27, 오프라인 시뮬레이션: 사냥터 레벨대 가운데, 장비 한 단계 늦은 중앙값 직업, 혼자 한 마리씩)
--   처치 시간: 초반 2~5초 · 중반 5~8초 · 마교 13~30초(단단한 것은 길게)
--   처치 한 번에 잃는 HP: 첫 사냥터(들개·산적·멧돼지) 3~8% · Lv10~15 약 18% · Lv16~22 약 25% · 마교 40~50% (장비를 갖추면 그 60% 정도)
--   2026-12-27 리니지 전투(명중 d20·AC)로 바꾸며 고정 피해를 다시 맞춤: 몬스터는 레벨로 명중을 굴리고, 맞으면 AC 방어만큼 덜 아프다
--   그래서 방어구(AC)를 갖추면 처치당 잃는 HP가 장비가 늦을 때의 절반쯤이 된다
--   전투 중에는 체력이 저절로 차지 않는다 (StarterCharacterScripts.Health: 5초 동안 맞지 않으면 초당 3%, 마을은 8%)
--   레벨업 시간: Lv10 약 30분 · Lv20 약 2.3시간 · Lv28 약 6시간 (혼자 한 마리씩. 여럿 몰아 잡거나 파티면 더 빠르다)
local MonsterData = {
	-- 무협 필드 몬스터 (WorldMap의 사냥터에 배치). 낙양 근처가 약하고 가장자리로 갈수록 강하다.
	--                   이름        HP   공격          경험치 금전        크기  색                                 속도 무기단계 확률
	-- 처음 사냥하는 세 몬스터는 체력을 낮게 (궁사 1레벨 기준 들개 6~8대, 첫 사냥이 지루하지 않게)
	-- 들개는 첫 의뢰 대상: 무리 전체가 한꺼번에 달려들어 1레벨이 죽지 않게 감지 거리를 줄이고 공격을 조금 느리게
	wild_dog = m("들개", 26, { 1, 4, 7 }, 12, { 5, 12 }, 2.6, Color3.fromRGB(150, 110, 70), 12, 1, 0.05, { aggroRange = 14, attackCooldown = 1.8, noElite = true }),
	bandit = m("산적", 52, { 1, 6, 10 }, 30, { 12, 25 }, 4, Color3.fromRGB(95, 85, 72), 11, 1, 0.05),
	boar = m("멧돼지", 88, { 1, 6, 9 }, 45, { 15, 30 }, 4.4, Color3.fromRGB(110, 78, 58), 12, 1, 0.06),
	wolf = m("늑대", 110, { 1, 8, 10 }, 75, { 18, 34 }, 3.6, Color3.fromRGB(125, 125, 130), 14, 2, 0.04),
	monkey = m("원숭이", 130, { 1, 8, 19 }, 75, { 18, 32 }, 3, Color3.fromRGB(165, 125, 82), 15, 2, 0.04),
	snake = m("독사", 120, { 1, 10, 23 }, 70, { 16, 30 }, 3, Color3.fromRGB(78, 140, 62), 10, 2, 0.04),
	bandit_chief = m("산적 두목", 200, { 2, 10, 18 }, 210, { 40, 80 }, 5.6, Color3.fromRGB(72, 50, 50), 11, 2, 0.06),
	scorpion = m("독전갈", 180, { 2, 12, 14 }, 225, { 40, 75 }, 4, Color3.fromRGB(175, 122, 60), 12, 2, 0.05),
	bear = m("곰", 240, { 2, 12, 13 }, 255, { 45, 90 }, 6, Color3.fromRGB(62, 46, 36), 10, 3, 0.02),
	mounted_bandit = m("마적", 270, { 2, 12, 10 }, 350, { 60, 120 }, 5.6, Color3.fromRGB(102, 70, 50), 13, 3, 0.03),
	jiangshi = m("강시", 260, { 2, 12, 25 }, 305, { 50, 100 }, 5, Color3.fromRGB(92, 112, 122), 9, 3, 0.03),
	tiger = m("호랑이", 310, { 2, 12, 35 }, 385, { 70, 140 }, 6, Color3.fromRGB(232, 142, 40), 14, 3, 0.04),
	-- 지역 특색 몬스터: 사천당가의 독충, 강남 물길의 수적
	poison_toad = m("독두꺼비", 180, { 2, 10, 10 }, 235, { 40, 80 }, 3.6, Color3.fromRGB(96, 110, 54), 9, 2, 0.05),
	poison_spider = m("독거미", 210, { 2, 12, 32 }, 270, { 45, 85 }, 4, Color3.fromRGB(48, 34, 56), 14, 3, 0.03),
	centipede = m("왕지네", 250, { 2, 12, 29 }, 330, { 50, 95 }, 5, Color3.fromRGB(70, 34, 26), 13, 3, 0.03),
	river_pirate = m("수적", 300, { 2, 12, 26 }, 375, { 65, 130 }, 4.4, Color3.fromRGB(46, 74, 96), 13, 3, 0.03),

	-- 새외 (진마관 서쪽): 서역 사막과 천마신교. 4단계 무기가 떨어진다.
	sand_bandit = m("서역 마적", 360, { 2, 12, 20 }, 450, { 80, 150 }, 4.6, Color3.fromRGB(196, 160, 104), 13, 3, 0.03),
	blood_wolf = m("혈랑", 380, { 2, 12, 30 }, 480, { 80, 160 }, 4, Color3.fromRGB(120, 32, 30), 16, 3, 0.03),
	-- 천마신교: 새외 끝의 최상위 사냥터. 서역 사막보다 한 단계 위로, 무리 지어 몰아친다.
	-- 2026-12-28 밸런스: Lv26 방어구가 제작 전용이 되어 상점 장비(Lv18 세트)가 보통이 됐다 → 처치당 잃는 HP 40~60% → 30~50%로 공격 고정 피해를 줄임
	demon_cultist = m("마교 교도", 580, { 3, 12, 27 }, 830, { 130, 230 }, 4.8, Color3.fromRGB(34, 28, 34), 14, 4, 0.014, {
		aggroRange = 28,
		attackCooldown = 1.3,
	}),
	-- 혈마검수: 교도보다 빠르고 날카로운 칼잡이
	demon_blade = m("혈마검수", 840, { 3, 10, 16 }, 1150, { 170, 300 }, 5.2, Color3.fromRGB(96, 14, 22), 15, 4, 0.02, {
		aggroRange = 30,
		attackCooldown = 1.15,
	}),
	-- 장로: 마기로 땅을 내려찍는다 (붉은 원 경고 뒤 광역)
	demon_elder = m("마교 장로", 2880, { 4, 8, 5 }, 3200, { 500, 900 }, 6.6, Color3.fromRGB(70, 20, 60), 12, 4, 0.08, {
		aggroRange = 34,
		attackCooldown = 1.4,
		slamRadius = 11,
		respawn = 150,
	}),
	-- 총단과 그 둘레 (tools/_Saewoe S.mogyo / S.outskirts): 총단 담장 안팎·외성촌·연병장·혈지·뇌옥
	-- 혈마 친위대: 천마를 지키는 중갑 무사. 느리지만 단단하고 큰 도끼로 내려찍는다
	demon_guard = m("혈마 친위대", 1380, { 3, 10, 15 }, 1600, { 220, 380 }, 5.8, Color3.fromRGB(60, 14, 18), 12, 4, 0.03, {
		aggroRange = 30,
		attackCooldown = 1.55,
		atkStyles = "chop,sweep,chop",
	}),
	-- 마교 주술사: 보랏빛 마기를 모아 땅을 터뜨린다 (붉은 원 경고 뒤 광역)
	demon_sorcerer = m("마교 주술사", 900, { 3, 12, 20 }, 1310, { 180, 320 }, 5, Color3.fromRGB(56, 22, 70), 12, 4, 0.025, {
		aggroRange = 32,
		attackCooldown = 1.6,
		slamRadius = 9,
	}),
	-- 혈마견: 마교가 피로 길러 낸 뿔 달린 사냥개. 빠르게 몰려든다
	demon_hound = m("혈마견", 600, { 3, 12, 17 }, 895, { 120, 210 }, 4.4, Color3.fromRGB(78, 18, 22), 18, 4, 0.012, {
		aggroRange = 32,
		attackCooldown = 1.0,
	}),
	-- 뇌옥 옥졸: 쇠사슬을 두른 거구, 철퇴
	demon_jailer = m("뇌옥 옥졸", 1200, { 3, 12, 13 }, 1440, { 200, 340 }, 6, Color3.fromRGB(70, 52, 44), 11, 4, 0.028, {
		aggroRange = 26,
		attackCooldown = 1.5,
	}),
	-- 암영살수: 검은 복면의 쌍도 자객. 약하지만 빠르고 아프다
	demon_assassin = m("암영살수", 690, { 3, 12, 20 }, 1120, { 160, 300 }, 4.8, Color3.fromRGB(26, 24, 32), 17, 4, 0.022, {
		aggroRange = 30,
		attackCooldown = 1.0,
		atkStyles = "double,thrust,double",
	}),

	-- 밤에만 나오는 몬스터 (MonsterSpawner가 밤이면 사냥터 둘레에 불러내고, 날이 밝으면 거둔다).
	-- 낮 몬스터보다 경험치·금전이 넉넉하다.
	night_wolf = m("흑풍랑", 140, { 2, 8, 12 }, 120, { 30, 60 }, 4, Color3.fromRGB(38, 42, 58), 16, 2, 0.05, {
		aggroRange = 34,
		night = true,
	}),
	wraith = m("원귀", 310, { 2, 12, 30 }, 450, { 70, 130 }, 5, Color3.fromRGB(190, 210, 236), 12, 3, 0.06, {
		aggroRange = 30,
		hover = 1.4, -- 땅에서 떠서 천천히 오르내린다 (MonsterSpawner)
		night = true,
	}),

	-- 본거지 대전의 호법 무사 (점령전 방어 NPC). 신물 둘레에 서 있고, 점령 문파원은 공격하지 않는다.
	-- 모두 쓰러뜨려야 신물을 차지해 점령할 수 있다. 쓰러지면 respawn초 뒤 다시 선다.
	hq_guard = m("호법 무사", 540, { 2, 12, 24 }, 670, { 90, 170 }, 5.4, Color3.fromRGB(120, 34, 30), 13, 3, 0.06, {
		aggroRange = 30,
		respawn = 300,
	}),

	-- 지역 보스 (regionBoss): 정해진 거처(lair)에 늘 있고, 쓰러지면 respawn초 뒤 다시 나온다. 거처 꾸밈은 tools/_BossLairs.
	-- lairName = 지도·알림에 쓰는 거처 이름. band = 권장 레벨 (개발 명령 /보스 1이 고를 때도 쓴다).
	-- 7~9초마다 땅을 내려찍는 광역 공격(붉은 원 경고 뒤 slamRadius 안 전원)을 쓴다.
	-- 쓰러뜨리면 막타 보상과 별도로, 피해를 2% 이상 준 모두에게 기여도만큼 경험치·금전, 1위에게 강화부적 세 장.
	boss_bandit = m("산적왕 흑호", 2600, { 2, 8, 6 }, 900, { 300, 500 }, 7.5, Color3.fromRGB(60, 30, 28), 11, 2, 0.5, {
		look = "bandit_chief",
		boss = true,
		atkStyles = "sweep,uppercut,double,chop", -- 평타를 칠 때마다 돌아가며
		regionBoss = true,
		lair = Vector3.new(720, 0, 540), -- 제갈세가 동쪽 흑호채
		lairName = "흑호채",
		respawn = 10 * 60,
		band = { 1, 11 },
		aggroRange = 36,
		attackCooldown = 1.7,
		slamRadius = 13,
	}),
	boss_tiger = m("백호왕", 6500, { 3, 8, 8 }, 2200, { 600, 1000 }, 9, Color3.fromRGB(236, 236, 230), 13, 3, 0.4, {
		look = "tiger",
		boss = true,
		regionBoss = true,
		lair = Vector3.new(1110, 0, -420), -- 태산 범굴 아래 백호굴
		lairName = "백호굴",
		respawn = 10 * 60,
		band = { 12, 19 },
		aggroRange = 38,
		attackCooldown = 1.6,
		slamRadius = 15,
	}),
	-- 장강수로채주 (장강수로채 안마당, tools/_WaterFort)
	boss_pirate = m("장강수로채주 철갑룡", 9500, { 3, 8, 21 }, 3200, { 800, 1400 }, 8, Color3.fromRGB(34, 58, 84), 11, 3, 0.35, {
		boss = true,
		atkStyles = "thrust,sweep,kick,thrust", -- 평타를 칠 때마다 돌아가며
		regionBoss = true,
		lair = Vector3.new(1393, 0, 720), -- 동해 바닷가 장강수로채 취의청 앞마당
		lairName = "장강수로채",
		respawn = 10 * 60,
		band = { 18, 26 },
		aggroRange = 36,
		attackCooldown = 1.7,
		slamRadius = 15,
	}),
	-- 만독사왕 (사천당가 뒷산 아래 지하동굴 던전 독룡동의 가장 깊은 곳 독룡담, ReplicatedStorage.Dungeons): 혈독의 근원이 된 거대 독사
	boss_serpent = m("만독사왕", 8200, { 3, 8, 20 }, 2900, { 700, 1200 }, 12, Color3.fromRGB(58, 104, 52), 13, 3, 0.35, {
		boss = true,
		regionBoss = true,
		dungeon = "dokryong", -- lair·mapLair는 아래에서 던전 보스 방·바깥 입구로 채운다
		lairName = "독룡동",
		respawn = 10 * 60,
		band = { 18, 23 },
		aggroRange = 36,
		attackCooldown = 1.6,
		slamRadius = 15,
	}),
	-- 흑사채주 사혈마 (흑사곡 흑사채 혈제단 뒤, 2026-12-29): 서역 마적 두령에서 마교 남부 분타주가 된 쌍도의 거한
	boss_heuksa = m("흑사채주 사혈마", 11000, { 3, 10, 41 }, 3800, { 900, 1500 }, 7.8, Color3.fromRGB(110, 30, 30), 13, 4, 0.3, {
		boss = true,
		atkStyles = "double,sweep,double,thrust", -- 평타를 칠 때마다 돌아가며
		regionBoss = true,
		lair = Vector3.new(-2110, 0, 642), -- 흑사채 안마당, 혈제단(뒤끝 634)과 병영(앞 650) 사이
		lairName = "흑사채",
		respawn = 10 * 60,
		band = { 26, 30 },
		aggroRange = 34,
		attackCooldown = 1.5,
		slamRadius = 15,
	}),
	-- 혈운도인 (곤륜·공동 사이 깊은 협곡 아래 던전 혈운동천의 혈운전): 곤륜에서 파문당하고 마교에 귀순한 도인
	boss_bloodtao = m("혈운도인", 11500, { 3, 10, 43 }, 3900, { 900, 1600 }, 7.5, Color3.fromRGB(150, 30, 40), 12, 4, 0.3, {
		boss = true,
		atkStyles = "thrust,sweep,double,palm", -- 평타를 칠 때마다 돌아가며
		regionBoss = true,
		dungeon = "hyeolun",
		lairName = "혈운동천",
		respawn = 10 * 60,
		band = { 23, 28 },
		aggroRange = 36,
		attackCooldown = 1.5,
		slamRadius = 16,
	}),
	boss_jiangshi = m("천년 강시", 13000, { 3, 10, 25 }, 4500, { 1000, 1800 }, 9, Color3.fromRGB(70, 96, 110), 10, 4, 0.25, {
		look = "jiangshi",
		boss = true,
		atkStyles = "palm,double,palm", -- 평타를 칠 때마다 돌아가며
		regionBoss = true,
		lair = Vector3.new(260, 0, 1220), -- 형산 기슭 천년고분
		lairName = "천년고분",
		respawn = 10 * 60,
		band = { 20, 99 },
		aggroRange = 38,
		attackCooldown = 1.8,
		slamRadius = 16,
	}),

	-- 천마(天魔): 천마전 대전 옥좌에 봉인된 토벌 보스. 필드 보스 순번에는 끼지 않는다 (raid).
	-- scripted: MonsterSpawner가 스스로 세우지 않는다 — ServerScriptService.CheonmaHall이 좌우호법을 다 쓰러뜨린 뒤 강림시킨다.
	-- 패턴은 ServerScriptService.BossPatterns (체력 60%·25%에서 국면이 바뀐다).
	-- arena: 대전 안 어디로 달아나도 끝까지 쫓아오고, 전실로 나가야 싸움을 접는다 (MonsterSpawner)
	heavenly_demon = m("천마", 32000, { 4, 10, 41 }, 18000, { 4000, 7000 }, 10, Color3.fromRGB(26, 18, 22), 13, 4, 1, {
		boss = true,
		atkStyles = "sweep,double,thrust,uppercut,kick", -- 평타를 칠 때마다 돌아가며
		raid = true,
		scripted = true,
		lair = CheonmaHall.world(CheonmaHall.descend),
		mapLair = CheonmaHall.door, -- 지도·의뢰 표시: 총단 천마전 문 앞
		patterns = true,
		aggroRange = 40,
		attackCooldown = 1.5,
		respawn = 20 * 60,
		arena = MOGYO_ARENA,
	}),
	-- 천마의 좌우 호법: 천마전 대전 옥좌 앞을 지킨다. 둘 다 쓰러져야 천마가 강림한다 (ServerScriptService.CheonmaHall이 세운다).
	-- 하나가 덤비면 나머지도 같은 적을 노린다.
	-- 초식은 DuelArts.ARTS.boss_demon_left/right (좌호법 = 권법, 우호법 = 창술)
	boss_demon_left = m("좌호법 파천권마", 12500, { 4, 9, 42 }, 6500, { 1500, 2400 }, 7, Color3.fromRGB(72, 16, 20), 14, 4, 0.45, {
		boss = true,
		regionBoss = true,
		hideMark = true, -- 지도에는 천마 표시 하나만
		scripted = true,
		lair = CheonmaHall.world(CheonmaHall.guards.boss_demon_left),
		mapLair = CheonmaHall.door,
		lairName = "천마신교 총단",
		respawn = 10 * 60,
		band = { 26, 99 },
		aggroRange = 34,
		attackCooldown = 1.25,
		slamRadius = 14,
		atkStyles = "palm,kick,uppercut,double,palm,kick",
		arena = MOGYO_ARENA,
	}),
	boss_demon_right = m("우호법 혈영창마", 12000, { 4, 10, 40 }, 6500, { 1500, 2400 }, 7, Color3.fromRGB(40, 14, 24), 13, 4, 0.45, {
		boss = true,
		regionBoss = true,
		hideMark = true,
		scripted = true,
		lair = CheonmaHall.world(CheonmaHall.guards.boss_demon_right),
		mapLair = CheonmaHall.door,
		lairName = "천마신교 총단",
		respawn = 10 * 60,
		band = { 26, 99 },
		aggroRange = 34,
		attackRange = 7.5, -- 창이 길다
		attackCooldown = 1.45,
		slamRadius = 14,
		atkStyles = "thrust,sweep,thrust,double",
		arena = MOGYO_ARENA,
	}),

	-- 예전 테스트용 몬스터 (필드에는 배치하지 않음)
	slime = {
		name = "슬라임",
		hp = 30,
		attack = { 1, 4, 0 },
		exp = 10,
		gold = { 5, 10 },
		size = 3,
		color = Color3.fromRGB(90, 200, 120),
		speed = 10,
		aggroRange = 20,
		attackRange = 5,
		attackCooldown = 1.5,
		respawn = 8,
		drops = {
			{ weaponTier = 1, chance = 0.05 },
			{ id = "scroll_enhance", chance = 0.15 },
			{ id = "scroll_armor", chance = 0.1 },
			{ id = "scroll_accessory", chance = 0.06 },
			{ id = "potion_hp", chance = 0.12 },
			{ id = "potion_mp", chance = 0.06 },
		},
	},

	goblin = {
		name = "고블린",
		hp = 80,
		attack = { 1, 6, 2 },
		exp = 30,
		gold = { 15, 30 },
		size = 4,
		color = Color3.fromRGB(120, 150, 70),
		speed = 12,
		aggroRange = 25,
		attackRange = 5.5,
		attackCooldown = 1.5,
		respawn = 12,
		drops = {
			{ weaponTier = 2, chance = 0.05 },
			{ id = "scroll_enhance", chance = 0.2 },
			{ id = "scroll_armor", chance = 0.14 },
			{ id = "scroll_accessory", chance = 0.09 },
			{ id = "potion_hp", chance = 0.12 },
			{ id = "potion_mp", chance = 0.06 },
		},
	},

	orc = {
		name = "오크",
		hp = 200,
		attack = { 2, 6, 2 },
		exp = 90,
		gold = { 40, 80 },
		size = 5.5,
		color = Color3.fromRGB(110, 90, 70),
		speed = 12,
		aggroRange = 28,
		attackRange = 6.5,
		attackCooldown = 1.8,
		respawn = 20,
		drops = {
			{ weaponTier = 3, chance = 0.03 },
			{ id = "scroll_enhance", chance = 0.3 },
			{ id = "scroll_armor", chance = 0.2 },
			{ id = "scroll_accessory", chance = 0.13 },
			{ id = "potion_hp", chance = 0.12 },
			{ id = "potion_mp", chance = 0.06 },
		},
	},
}

-- 던전 보스: 보스 방 가운데(맵 밖 던전 안)에 나오고, 지도·의뢰 표시는 바깥 입구(mapLair)를 가리킨다
do
	local Dungeons = require(game:GetService("ReplicatedStorage"):WaitForChild("Dungeons"))
	for _, dg in ipairs(Dungeons.list) do
		local d = MonsterData[dg.boss]
		if d then
			d.lair = Dungeons.nodePos(dg, "boss")
			d.mapLair = dg.gate
			d.lairY = true -- lair.Y가 던전 바닥 높이 (MonsterSpawner가 천장 아래에서 바닥을 찾는다)
		end
	end
end

-- 천마 전용 드롭: 천마 혈옥패 (35%)
table.insert(MonsterData.heavenly_demon.drops, { id = "demon_pendant", chance = 0.35 })

-- 문파별 평타 동작 조합 (MonsterAnim이 칠 때마다 다음 동작으로): chop 내리치기 · thrust 찌르기 · sweep 휩쓸기
-- · double 쌍수 · palm 장풍(두 손 밀기) · kick 발차기 · uppercut 올려베기
local SECT_ATK = {
	beggars = "chop,sweep,kick",
	shaolin = "palm,kick,chop",
	wudang = "sweep,thrust,palm",
	huashan = "thrust,sweep,thrust",
	zhongnan = "chop,thrust,sweep",
	zhuge = "thrust,palm,thrust",
	emei = "sweep,thrust,palm",
	peng = "chop,uppercut,chop",
	qingcheng = "sweep,thrust,sweep",
	kongtong = "palm,kick,uppercut",
	namgung = "thrust,chop,sweep",
	tang = "sweep,thrust,double",
	diancang = "thrust,thrust,sweep",
	murong = "sweep,palm,thrust",
	kunlun = "sweep,uppercut,thrust",
}

-- 강호인 비무 상대 (ReplicatedStorage.Wanderers): 들판의 문파 무인이 비무·시비에 응하면 이 몬스터로 바뀐다.
-- 정해진 자리에 나오지 않고(사냥터 목록에 없음), 서버 Wanderers 스크립트가 그때그때 불러낸다.
do
	local Wanderers = require(game:GetService("ReplicatedStorage"):WaitForChild("Wanderers"))
	for _, w in ipairs(Wanderers.list) do
		local L = math.max(4, w.level)
		local tier = L < 8 and 1 or (L < 16 and 2 or 3)
		local d = m(w.name, 140 + L * 42, { 2, 4 + math.floor(L / 3), math.floor(0.035 * L * L + 0.4 * L) }, 40 + L * 16, { L * 8, L * 15 }, 4.4, w.look.robe, 14, tier, 0.12, {
			look = "duelist",
			duel = true,
			sect = w.sect, -- 문파 무공 (ServerScriptService.DuelArts)
			artLevel = L,
			aggroRange = 40,
			attackCooldown = 1.3,
			respawn = 999999,
		})
		for k, v in pairs(w.look) do
			d[k] = v
		end
		d.atkStyles = SECT_ATK[w.sect]
		-- 들판에 서 있는 무인과 같은 차림 (WorldConfig가 강호인 NPC에 disciple_<문파>_2 차림을 준다)
		local okL, NpcLooks = pcall(require, game:GetService("ReplicatedStorage"):WaitForChild("NpcLooks"))
		local st = okL and NpcLooks.STYLES and NpcLooks.STYLES["disciple_" .. w.sect .. "_2"]
		if st then
			d.npcStyle = st
			d.female = st.female or nil
			-- 키도 NPC와 같게: 몸집 4.4로 만들면 들판 NPC보다 한 뼘(약 13%) 작았다 (키 4.6 vs 5.2)
			d.size = 4.4 * 1.15
		end
		MonsterData[w.duelId] = d
	end
end

-- 본거지 대전 호법 무사: 문파마다 셋 (hq_<문파>_1 수문 검수 · _2 중갑 호법 · _3 수좌/당주)
--   차림은 MonsterLooks hq_sect (강호인 look + 문파 특색 + 역할), 문파 무공(DuelArts)은 1 = 첫째 초식, 2 = 둘째, 3 = 둘 다
--   세기는 모두 비슷하게 (옛 호법 무사 900/2d8+6 기준), 문파 레벨(강호인 level)에 따라 ±12% 안에서만 다르다
--   2는 단단하고 느리며 덜 아프게, 3은 덜 단단하지만 빠르고 아프게 친다
do
	local Wanderers = require(game:GetService("ReplicatedStorage"):WaitForChild("Wanderers"))
	local HQ_NAMES = {
		shaolin = { "나한당 무승", "계율원 호법승", "달마원 수좌" },
		wudang = { "태극검 수문제자", "진무전 호법도인", "자소궁 수좌" },
		huashan = { "매화검 수문제자", "낙안봉 호법검수", "매화검 수좌" },
		zhongnan = { "비석림 수문검수", "종남 호법도인", "전진각 수좌" },
		zhuge = { "팔괘진 수문가병", "제갈 호법무사", "와룡각 책사" },
		emei = { "금정 수문여승", "아미 호법사태", "만불정 수좌" },
		peng = { "오호문 수문도객", "팽가 철갑도수", "오호당 당주" },
		qingcheng = { "송풍검 수문제자", "청성 호법도인", "상청궁 수좌" },
		kongtong = { "칠상권 수문권사", "공동 철권호법", "칠상당 수좌" },
		namgung = { "창궁검 수문검사", "남궁 호위무사", "창궁각 총관" },
		tang = { "당가 수문암기수", "독공당 호법", "만독당 당주" },
		diancang = { "쾌검 수문검수", "점창 호법쌍검", "창산각 수좌" },
		murong = { "두전성이 수문검사", "모용 호위무사", "연자오 총관" },
		kunlun = { "설산 수문검수", "곤륜 호법검객", "옥허궁 수좌" },
		beggars = { "개방 수문걸개", "타구진 호법", "오결 장로" },
	}
	local ROLE = {
		{ hp = 1.0, dmg = 1.0, speed = 13, size = 5.2, pick = { 1 } },
		{ hp = 1.25, dmg = 0.9, speed = 11, size = 5.8, pick = { 2, 3 }, atk = "chop,uppercut,chop" },
		{ hp = 0.85, dmg = 1.12, speed = 14, size = 5.4, pick = { 1, 2, 3 } }, -- 수좌는 세 절기를 모두 쓴다
	}
	for _, w in ipairs(Wanderers.list) do
		local names = HQ_NAMES[w.sect]
		if names then
			local mult = 1 + math.clamp((w.level - 14) * 0.012, -0.12, 0.12)
			for r, R in ipairs(ROLE) do
				local hp = math.floor(900 * mult * R.hp)
				local d = m(names[r], hp, { 2, 8, math.floor(6 * mult * R.dmg + 0.5) }, math.floor(420 * mult), { 90, 170 }, R.size, w.look.robe, R.speed, 3, 0.06, {
					look = "hq_sect",
					aggroRange = 30,
					respawn = 300,
					attackCooldown = r == 3 and 1.15 or (r == 2 and 1.6 or 1.35),
				})
				for k, v in pairs(w.look) do
					d[k] = v
				end
				d.sect, d.role, d.hqGuard = w.sect, r, true
				d.artPick = R.pick
				d.artLevel = w.level + 6
				d.showLevel = 18 + math.floor((w.level - 14) / 4) + (r == 3 and 1 or 0)
				d.atkStyles = (r == 2 and (w.sect == "kongtong" or w.sect == "shaolin")) and "palm,kick,palm" or (R.atk or SECT_ATK[w.sect])
				MonsterData["hq_" .. w.sect .. "_" .. r] = d
			end
		end
	end
end

-- 보스: 주문서가 비교적 잘 떨어진다 (막타 한 명), 무기 드롭은 줄이지 않는다
for _, d in pairs(MonsterData) do
	if d.boss then
		for _, drop in ipairs(d.drops) do
			if drop.weaponTier then
				drop.chance = math.min(1, drop.chance * 5) -- m()에서 줄인 것을 되돌린다
			elseif drop.id == "scroll_enhance" then
				drop.chance = 0.25
			elseif drop.id == "scroll_armor" then
				drop.chance = 0.2
			elseif drop.id == "scroll_accessory" then
				drop.chance = 0.1
			elseif drop.id == "potion_hp" or drop.id == "potion_hp2" then
				drop.chance = 1
			elseif drop.material then
				-- 보스는 재료가 잘 나온다 (막타 한 명): 보통 재료 40%, 용린 30%, 천마 혈정 10%
				drop.chance = drop.id == "mat_dragon_scale" and 0.3 or drop.id == "mat_cheonma_core" and 0.1 or 0.4
			end
		end
		-- 지역 보스는 단계가 낮아도 용린을 가끔 준다
		local hasScale = false
		for _, drop in ipairs(d.drops) do
			hasScale = hasScale or drop.id == "mat_dragon_scale"
		end
		if not hasScale then
			table.insert(d.drops, { id = "mat_dragon_scale", chance = 0.1, material = true })
		end
	end
end
-- 문파 신물 재료: 그 문파 시련 사냥터의 몬스터가 Lv30 이상에게만 아주 낮은 확률로 준다 (minLevel은 GameServer가 본다)
do
	local SectArts = require(script.Parent:WaitForChild("SectArts"))
	for _, a in ipairs(SectArts.list) do
		for _, mid in ipairs(a.trial.monsters) do
			local d = MonsterData[mid]
			if d and d.drops then
				table.insert(d.drops, { id = "mat_sect_" .. a.sect, chance = 0.0015, material = true, minLevel = 30 })
			end
		end
	end
	-- 2026-12-28 밸런스: 시련 몬스터는 Lv1~10 짐승·산적이라 Lv30이 신물 한 벌(재료 53개)을 모으려면 약 2만 마리를 잡아야 했다.
	--   고레벨 사냥터(Lv20~30) 몬스터도 Lv30 이상에게 전수받은 문파 하나의 재료를 0.8%로 준다 → 시간당 약 1.5개, 무기 하나 약 15시간·한 벌 약 35시간
	for _, mid in ipairs({ "jiangshi", "centipede", "tiger", "river_pirate", "sand_bandit", "blood_wolf",
		"demon_cultist", "demon_hound", "demon_blade", "demon_sorcerer", "demon_jailer", "demon_guard", "demon_elder", "demon_assassin" }) do
		local d = MonsterData[mid]
		if d and d.drops then
			table.insert(d.drops, { sectMat = true, chance = mid == "demon_elder" and 0.03 or 0.008, material = true, minLevel = 30 })
		end
	end
end
-- 천마: 천마 혈정을 반드시 하나 (막타)
if MonsterData.heavenly_demon then
	table.insert(MonsterData.heavenly_demon.drops, { id = "mat_cheonma_core", chance = 1, material = true })
end

-- 리니지 전투 수치 (CombatRules): 큰 몸집(무기 대형 주사위)·보스 레벨(명중·AC 계산)
--   일반 몬스터의 레벨은 MonsterSpawner가 사냥터 권장 레벨로 정하고, AC는 CombatRules.monsterAc(레벨)
local LARGE = { bear = true, tiger = true, mounted_bandit = true, jiangshi = true, centipede = true,
	demon_guard = true, demon_jailer = true, demon_elder = true }
for id, d in pairs(MonsterData) do
	if LARGE[id] or d.boss then
		d.large = true
	end
	if not d.level then
		if type(d.band) == "table" then
			d.level = math.floor((d.band[1] + math.min(d.band[2], 30)) / 2)
		elseif d.artLevel then
			d.level = d.artLevel
		elseif d.showLevel then
			d.level = d.showLevel
		end
	end
end
if MonsterData.heavenly_demon then
	MonsterData.heavenly_demon.level = 32
end

return MonsterData
