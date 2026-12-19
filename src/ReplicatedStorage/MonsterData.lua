-- ModuleScript | 위치: ReplicatedStorage > MonsterData
-- 몬스터 데이터 (새 몬스터는 여기에 추가하고, 스폰 포인트 Attribute "Monster"에 id를 적으면 됨)
-- attack = { 주사위 개수, 주사위 면 수, 고정 보너스 }  예) { 1, 6, 2 } = 1d6+2
-- gold = { 최소, 최대 }  → 자동 지급이 아니라 바닥에 떨어진다
-- drops: 아이템도 바닥에 떨어진다
--        { id = "아이템id", chance = 확률 } 또는
--        { weaponTier = 단계, chance = 확률 } = 잡은 플레이어 직업의 해당 단계 무기 (ItemData.jobWeapons)

local function m(name, hp, attack, exp, gold, size, color, speed, tier, tierChance, extra)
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
		drops = {
			{ weaponTier = tier, chance = tierChance },
			{ id = "scroll_enhance", chance = 0.1 + tier * 0.06 },
			{ id = "potion_hp", chance = 0.12 },
			{ id = "potion_mp", chance = 0.06 },
		},
	}
	for k, v in pairs(extra or {}) do
		d[k] = v
	end
	return d
end

local MonsterData = {
	-- 무협 필드 몬스터 (WorldMap의 사냥터에 배치). 낙양 근처가 약하고 가장자리로 갈수록 강하다.
	--                   이름        HP   공격          경험치 골드        크기  색                                 속도 무기단계 확률
	wild_dog = m("들개", 40, { 1, 4, 0 }, 12, { 5, 12 }, 2.6, Color3.fromRGB(150, 110, 70), 12, 1, 0.05),
	bandit = m("산적", 70, { 1, 6, 1 }, 22, { 12, 25 }, 4, Color3.fromRGB(95, 85, 72), 11, 1, 0.05),
	boar = m("멧돼지", 110, { 1, 6, 2 }, 35, { 15, 30 }, 4.4, Color3.fromRGB(110, 78, 58), 12, 1, 0.06),
	wolf = m("늑대", 140, { 1, 8, 2 }, 48, { 18, 34 }, 3.6, Color3.fromRGB(125, 125, 130), 14, 2, 0.04),
	monkey = m("원숭이", 130, { 1, 6, 3 }, 46, { 18, 32 }, 3, Color3.fromRGB(165, 125, 82), 15, 2, 0.04),
	snake = m("독사", 120, { 1, 6, 3 }, 45, { 16, 30 }, 3, Color3.fromRGB(78, 140, 62), 10, 2, 0.04),
	bandit_chief = m("산적 두목", 300, { 2, 6, 3 }, 130, { 40, 80 }, 5.6, Color3.fromRGB(72, 50, 50), 11, 2, 0.06),
	scorpion = m("독전갈", 280, { 2, 6, 3 }, 140, { 40, 75 }, 4, Color3.fromRGB(175, 122, 60), 12, 2, 0.05),
	bear = m("곰", 380, { 2, 8, 2 }, 160, { 45, 90 }, 6, Color3.fromRGB(62, 46, 36), 10, 3, 0.02),
	snow_wolf = m("설랑", 300, { 2, 6, 4 }, 150, { 40, 85 }, 4, Color3.fromRGB(226, 232, 238), 15, 3, 0.02),
	mounted_bandit = m("마적", 460, { 2, 8, 5 }, 220, { 60, 120 }, 5.6, Color3.fromRGB(102, 70, 50), 13, 3, 0.03),
	jiangshi = m("강시", 420, { 2, 8, 3 }, 190, { 50, 100 }, 5, Color3.fromRGB(92, 112, 122), 9, 3, 0.03),
	tiger = m("호랑이", 520, { 2, 10, 4 }, 240, { 70, 140 }, 6, Color3.fromRGB(232, 142, 40), 14, 3, 0.04),

	-- 새외 (옥문관 서쪽): 서역 사막과 천마신교. 4단계 무기가 떨어진다.
	sand_bandit = m("서역 마적", 600, { 2, 8, 6 }, 280, { 80, 150 }, 4.6, Color3.fromRGB(196, 160, 104), 13, 3, 0.03),
	blood_wolf = m("혈랑", 640, { 2, 10, 5 }, 300, { 80, 160 }, 4, Color3.fromRGB(120, 32, 30), 16, 3, 0.03),
	demon_cultist = m("마교 교도", 760, { 3, 6, 6 }, 360, { 100, 190 }, 4.8, Color3.fromRGB(34, 28, 34), 13, 4, 0.012),
	demon_elder = m("마교 장로", 2200, { 3, 8, 10 }, 1200, { 300, 600 }, 6.4, Color3.fromRGB(70, 20, 60), 12, 4, 0.06, {
		aggroRange = 30,
		respawn = 120,
	}),

	-- 밤에만 나오는 몬스터 (MonsterSpawner가 밤이면 사냥터 둘레에 불러내고, 날이 밝으면 거둔다).
	-- 낮 몬스터보다 경험치·골드가 넉넉하다.
	night_wolf = m("흑풍랑", 240, { 2, 6, 2 }, 110, { 30, 60 }, 4, Color3.fromRGB(38, 42, 58), 16, 2, 0.05, {
		aggroRange = 34,
		night = true,
	}),
	wraith = m("원귀", 520, { 2, 8, 4 }, 280, { 70, 130 }, 5, Color3.fromRGB(190, 210, 236), 12, 3, 0.06, {
		aggroRange = 30,
		night = true,
	}),

	-- 본거지 대전의 호법 무사 (점령전 방어 NPC). 인장석 둘레에 서 있고, 점령 문파원은 공격하지 않는다.
	-- 모두 쓰러뜨려야 인장석을 점령할 수 있다. 쓰러지면 respawn초 뒤 다시 선다.
	hq_guard = m("호법 무사", 900, { 2, 8, 6 }, 420, { 90, 170 }, 5.4, Color3.fromRGB(120, 34, 30), 13, 3, 0.06, {
		aggroRange = 30,
		respawn = 300,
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
			{ id = "potion_hp", chance = 0.12 },
			{ id = "potion_mp", chance = 0.06 },
		},
	},
}

return MonsterData
