-- ModuleScript | 위치: ReplicatedStorage > ItemData
-- 아이템 / 장비 칸 / 강화 규칙 데이터 (밸런싱은 여기서만 수정)
--
-- type : "weapon"(무기) / "equip"(방어구·장신구) / "scroll"(주문서) / "consumable"(물약)
-- price: 상점 구매 가격 (판매가는 40%). use = { hp = 회복량, mp = 회복량 } (consumable 전용)
-- slot : 장착 칸 종류. "ring"은 반지 칸 2개, "bracelet"은 팔찌 칸 2개 중 빈 곳에 들어간다.
-- dice : { 주사위 개수, 주사위 면 수 } (무기 전용)  예) { 1, 6 } = 1d6
-- bonus: { hp = 최대 HP 증가, dmg = 공격 데미지 증가 }
-- color: 캐릭터에 붙는 장비 외형 색 + 슬롯 배경 색
-- icon : 임시 아이콘(이모지).
-- image: (선택) 직접 올린 이미지의 에셋 ID, 예) "rbxassetid://1234567890"
--        image가 있으면 icon 대신 이미지가 표시된다.
-- job  : (무기 전용) 이 무기를 장착할 수 있는 직업 id (JobData 참고)
-- hold : (무기 전용) 드는 방향 forward(기본, 앞으로) / up(위로) / down(아래로)
--        / fan(위로 들되 부채 면이 앞을 봄) / chest(손이 아니라 가슴 앞에 가로로 띄움 - 현악기)
-- 예전 아이템 id → 새 id (저장 데이터를 불러올 때 자동으로 바꾼다)
-- model: (무기 전용) ReplicatedStorage.WeaponModels 안의 3D 모델 이름.
--        캐릭터 손에 들리고, 인벤토리·상점 아이콘으로도 그려진다.

local ItemData = {
	-- 장비 칸 목록 (캐릭터 창에 표시되는 칸)
	slots = {
		{ id = "weapon", label = "무기" },
		{ id = "helmet", label = "투구" },
		{ id = "necklace", label = "목걸이" },
		{ id = "armor", label = "갑옷" },
		{ id = "cloak", label = "망토" },
		{ id = "shield", label = "방패" },
		{ id = "belt", label = "벨트" },
		{ id = "boots", label = "신발" },
		{ id = "ring1", label = "반지" },
		{ id = "ring2", label = "반지" },
		{ id = "bracelet1", label = "팔찌" },
		{ id = "bracelet2", label = "팔찌" },
	},

	slotGroups = {
		ring = { "ring1", "ring2" },
		bracelet = { "bracelet1", "bracelet2" },
	},

	items = {
		-- 무기 (직업별 3단계: 1단계 1d4 / 2단계 1d6 / 3단계 2d4)
		-- 검사
		wooden_sword = {
			price = 50, name = "목검", type = "weapon", slot = "weapon", dice = { 1, 4 }, job = "swordsman", model = "wooden_sword",
			icon = "🗡", color = Color3.fromRGB(140, 100, 60),
		},
		iron_sword = {
			price = 400, name = "철검", type = "weapon", slot = "weapon", dice = { 1, 6 }, job = "swordsman", model = "iron_sword",
			icon = "⚔", color = Color3.fromRGB(170, 175, 185),
		},
		steel_sword = {
			price = 1500, name = "청강검", type = "weapon", slot = "weapon", dice = { 2, 4 }, job = "swordsman", model = "steel_sword",
			icon = "🔪", color = Color3.fromRGB(120, 170, 230),
		},
		-- 궁사
		bamboo_bow = {
			price = 50, name = "죽궁", type = "weapon", slot = "weapon", dice = { 1, 4 }, job = "archer", model = "bamboo_bow", hold = "bow",
			icon = "🏹", color = Color3.fromRGB(170, 160, 90),
		},
		horn_bow = {
			price = 400, name = "각궁", type = "weapon", slot = "weapon", dice = { 1, 6 }, job = "archer", model = "horn_bow", hold = "bow",
			icon = "🏹", color = Color3.fromRGB(120, 80, 50),
		},
		dragon_bow = {
			price = 1500, name = "흑룡궁", type = "weapon", slot = "weapon", dice = { 2, 4 }, job = "archer", model = "dragon_bow", hold = "bow",
			icon = "🏹", color = Color3.fromRGB(40, 40, 50),
		},
		-- 도사 (부채)
		paper_fan = {
			price = 50, name = "종이 부채", type = "weapon", slot = "weapon", dice = { 1, 4 }, job = "taoist", model = "paper_fan", hold = "fan",
			icon = "🪭", color = Color3.fromRGB(236, 222, 196),
		},
		feather_fan = {
			price = 400, name = "백우선", type = "weapon", slot = "weapon", dice = { 1, 6 }, job = "taoist", model = "feather_fan", hold = "fan",
			icon = "🪶", color = Color3.fromRGB(235, 240, 235),
		},
		bagua_fan = {
			price = 1500, name = "팔괘 철선", type = "weapon", slot = "weapon", dice = { 2, 4 }, job = "taoist", model = "bagua_fan", hold = "fan",
			icon = "☯", color = Color3.fromRGB(230, 190, 80),
		},
		-- 문주
		iron_spear = {
			price = 50, name = "철창", type = "weapon", slot = "weapon", dice = { 1, 4 }, job = "master", model = "iron_spear", hold = "up",
			icon = "🔱", color = Color3.fromRGB(150, 150, 160),
		},
		guandao = {
			price = 400, name = "언월도", type = "weapon", slot = "weapon", dice = { 1, 6 }, job = "master", model = "guandao", hold = "up",
			icon = "🌙", color = Color3.fromRGB(190, 195, 205),
		},
		fangtian_ji = {
			price = 1500, name = "방천화극", type = "weapon", slot = "weapon", dice = { 2, 4 }, job = "master", model = "fangtian_ji", hold = "up",
			icon = "🔱", color = Color3.fromRGB(230, 190, 80),
		},
		-- 악사 (현악기: 가슴 앞에 띄워 든다)
		small_gayageum = {
			price = 50, name = "소가야금", type = "weapon", slot = "weapon", dice = { 1, 4 }, job = "musician", model = "small_gayageum", hold = "chest",
			icon = "🎵", color = Color3.fromRGB(200, 150, 100),
		},
		geomungo = {
			price = 400, name = "거문고", type = "weapon", slot = "weapon", dice = { 1, 6 }, job = "musician", model = "geomungo", hold = "chest",
			icon = "🎶", color = Color3.fromRGB(120, 84, 60),
		},
		phoenix_zither = {
			price = 1500, name = "봉황 칠현금", type = "weapon", slot = "weapon", dice = { 2, 4 }, job = "musician", model = "phoenix_zither", hold = "chest",
			icon = "🎼", color = Color3.fromRGB(176, 52, 44),
		},

		-- 방어구 / 장신구 (임시 오리지널 데이터)
		leather_helm = {
			price = 120, name = "가죽 투구", type = "equip", slot = "helmet", bonus = { hp = 10 },
			icon = "⛑", color = Color3.fromRGB(120, 80, 45),
		},
		copper_necklace = {
			price = 200, name = "구리 목걸이", type = "equip", slot = "necklace", bonus = { hp = 15 },
			icon = "📿", color = Color3.fromRGB(190, 120, 70),
		},
		leather_armor = {
			price = 260, name = "가죽 갑옷", type = "equip", slot = "armor", bonus = { hp = 25 },
			icon = "👕", color = Color3.fromRGB(110, 75, 45),
		},
		old_cloak = {
			price = 80, name = "낡은 망토", type = "equip", slot = "cloak", bonus = { hp = 6 },
			icon = "🧥", color = Color3.fromRGB(120, 40, 40),
		},
		wooden_shield = {
			price = 120, name = "나무 방패", type = "equip", slot = "shield", bonus = { hp = 10 },
			icon = "🛡", color = Color3.fromRGB(150, 110, 65),
		},
		leather_belt = {
			price = 100, name = "가죽 벨트", type = "equip", slot = "belt", bonus = { hp = 12 },
			icon = "🥋", color = Color3.fromRGB(90, 60, 35),
		},
		leather_boots = {
			price = 90, name = "가죽 신발", type = "equip", slot = "boots", bonus = { hp = 8 },
			icon = "👢", color = Color3.fromRGB(95, 65, 40),
		},
		copper_ring = {
			price = 250, name = "구리 반지", type = "equip", slot = "ring", bonus = { dmg = 1 },
			icon = "💍", color = Color3.fromRGB(205, 130, 75),
		},
		leather_bracelet = {
			price = 70, name = "가죽 팔찌", type = "equip", slot = "bracelet", bonus = { hp = 5 },
			icon = "🔗", color = Color3.fromRGB(100, 70, 45),
		},

		-- 소비 아이템
		potion_hp = {
			name = "생기 물약", type = "consumable", stackable = true, use = { hp = 60 }, price = 30,
			icon = "🧪", color = Color3.fromRGB(190, 50, 50),
		},
		potion_mp = {
			name = "마나 물약", type = "consumable", stackable = true, use = { mp = 40 }, price = 40,
			icon = "💧", color = Color3.fromRGB(50, 90, 200),
		},
		scroll_enhance = {
			price = 800, name = "무기 강화 주문서", type = "scroll", stackable = true,
			icon = "📜", color = Color3.fromRGB(70, 110, 170),
		},
	},

	-- 직업별 무기 단계 (1단계, 2단계, 3단계). MonsterData의 { weaponTier = n } 드롭에 쓰인다.
	jobWeapons = {
		swordsman = { "wooden_sword", "iron_sword", "steel_sword" },
		archer = { "bamboo_bow", "horn_bow", "dragon_bow" },
		taoist = { "paper_fan", "feather_fan", "bagua_fan" },
		master = { "iron_spear", "guandao", "fangtian_ji" },
		musician = { "small_gayageum", "geomungo", "phoenix_zither" },
	},

	-- 예전 아이템 id → 새 id (PlayerData가 저장 데이터를 불러올 때 바꾼다. 강화 수치는 유지)
	renamed = {
		peach_sword = "paper_fan",
		fly_whisk = "feather_fan",
		bagua_staff = "bagua_fan",
		bamboo_flute = "small_gayageum",
		jade_xiao = "geomungo",
		pipa = "phoenix_zither",
	},

	-- 직업별 시작 무기
	starterWeapons = {
		swordsman = "wooden_sword",
		archer = "bamboo_bow",
		taoist = "paper_fan",
		master = "iron_spear",
		musician = "small_gayageum",
	},

	-- 상점 목록 (NPC의 shop 값과 연결)
	shops = {
		general = {
			title = "잡화상",
			items = { "potion_hp", "potion_mp", "scroll_enhance" },
		},
		smith = {
			title = "대장간",
			items = {
				"wooden_sword", "iron_sword", "steel_sword",
				"bamboo_bow", "horn_bow", "dragon_bow",
				"paper_fan", "feather_fan", "bagua_fan",
				"iron_spear", "guandao", "fangtian_ji",
				"small_gayageum", "geomungo", "phoenix_zither",
				"leather_helm", "leather_armor", "old_cloak", "wooden_shield", "leather_belt",
				"leather_boots", "copper_necklace", "copper_ring", "leather_bracelet",
			},
		},
	},

	enhance = {
		safeLevel = 6, -- 이 강화 수치 미만까지는 실패해도 안전
		maxLevel = 10,
		damagePerLevel = 1, -- 강화 1당 추가 데미지
	},
}

-- 강화 성공 확률 (현재 강화 수치 level에서 +1 할 때). 서버 판정과 강화 창 표시가 같이 쓴다.
function ItemData.enhanceChance(level)
	local cfg = ItemData.enhance
	if level < cfg.safeLevel then
		return 1
	end
	return math.max(0.2, 1 - (level - cfg.safeLevel + 1) * 0.15)
end

return ItemData
