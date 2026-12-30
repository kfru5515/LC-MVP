-- ModuleScript | 위치: ReplicatedStorage > ItemData
-- 아이템 / 장비 칸 / 강화 규칙 데이터 (밸런싱은 여기서만 수정)
--
-- type : "weapon"(무기) / "equip"(방어구·장신구) / "scroll"(주문서) / "consumable"(물약·이동 주문서) / "mount"(탈것) / "material"(제작 재료)
-- crafted: 제작 전용 장비 (상점에서 팔지 않는다, CraftData). tint: (무기) 3D 모델 색을 이 색 쪽으로 바꾼다
-- price: 상점 구매 가격 (판매가는 40%). use = { hp = 회복량, mp = 회복량 } (consumable 전용)
-- slot : 장착 칸 종류. "ring"은 반지 칸 2개, "bracelet"은 팔찌 칸 2개 중 빈 곳에 들어간다.
-- dice : { 주사위 개수, 주사위 면 수 } (무기 전용)  예) { 1, 6 } = 1d6
-- bonus: { hp = 최대 HP 증가, dmg = 공격 데미지 증가 }
-- def  : (방어구) 방어력. 받는 피해를 def / (def + 60) 만큼 줄인다 (최대 60%, 버프와 함께 최대 80%)
-- look : (방어구·목걸이) 캐릭터에 붙는 모양 (ServerScriptService.ArmorLooks 참고)
-- color: 캐릭터에 붙는 장비 외형 색 + 슬롯 배경 색
-- icon : 임시 아이콘(이모지).
-- image: (선택) 직접 올린 이미지의 에셋 ID, 예) "rbxassetid://1234567890"
--        image가 있으면 icon 대신 이미지가 표시된다.
-- job  : (무기 전용) 이 무기를 장착할 수 있는 직업 id (JobData 참고)
-- level: (선택) 착용 가능한 최소 레벨
-- desc : (선택) 상점에 보이는 짧은 설명 (음식 효과 등)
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
		{ id = "shield", label = "보조" }, -- 검사·문주는 방패, 궁수는 화살통, 도사는 법기, 악사는 피리·방울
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
			price = 50, name = "목검", type = "weapon", slot = "weapon", dice = { 1, 4 }, small = 6, large = 5, hit = 0, job = "swordsman", model = "wooden_sword",
			icon = "🗡", color = Color3.fromRGB(140, 100, 60),
		},
		iron_sword = {
			price = 400, name = "철검", type = "weapon", slot = "weapon", dice = { 1, 6 }, small = 8, large = 9, hit = 1, job = "swordsman", model = "iron_sword",
			icon = "⚔", color = Color3.fromRGB(170, 175, 185),
		},
		steel_sword = {
			price = 1500, name = "청강검", type = "weapon", slot = "weapon", dice = { 2, 4 }, small = 11, large = 12, hit = 2, job = "swordsman", model = "steel_sword",
			icon = "🔪", color = Color3.fromRGB(120, 170, 230),
		},
		-- 궁사
		bamboo_bow = {
			price = 50, name = "죽궁", type = "weapon", slot = "weapon", dice = { 1, 4 }, small = 7, large = 3, hit = 0, job = "archer", model = "bamboo_bow", hold = "bow",
			icon = "🏹", color = Color3.fromRGB(170, 160, 90),
		},
		horn_bow = {
			price = 400, name = "각궁", type = "weapon", slot = "weapon", dice = { 1, 6 }, small = 9, large = 7, hit = 1, job = "archer", model = "horn_bow", hold = "bow",
			icon = "🏹", color = Color3.fromRGB(120, 80, 50),
		},
		dragon_bow = {
			price = 1500, name = "흑룡궁", type = "weapon", slot = "weapon", dice = { 2, 4 }, small = 12, large = 10, hit = 2, job = "archer", model = "dragon_bow", hold = "bow",
			icon = "🏹", color = Color3.fromRGB(40, 40, 50),
		},
		-- 도사 (부채)
		paper_fan = {
			price = 50, name = "종이 부채", type = "weapon", slot = "weapon", dice = { 1, 4 }, small = 6, large = 4, hit = 0, job = "taoist", model = "paper_fan", hold = "fan",
			icon = "🪭", color = Color3.fromRGB(236, 222, 196),
		},
		feather_fan = {
			price = 400, name = "백우선", type = "weapon", slot = "weapon", dice = { 1, 6 }, small = 8, large = 8, hit = 1, job = "taoist", model = "feather_fan", hold = "fan",
			icon = "🪶", color = Color3.fromRGB(235, 240, 235),
		},
		bagua_fan = {
			price = 1500, name = "팔괘 철선", type = "weapon", slot = "weapon", dice = { 2, 4 }, small = 11, large = 11, hit = 2, job = "taoist", model = "bagua_fan", hold = "fan",
			icon = "☯", color = Color3.fromRGB(230, 190, 80),
		},
		-- 문주
		iron_spear = {
			price = 50, name = "철창", type = "weapon", slot = "weapon", dice = { 1, 4 }, small = 5, large = 6, hit = 0, job = "master", model = "iron_spear", hold = "up",
			icon = "🔱", color = Color3.fromRGB(150, 150, 160),
		},
		guandao = {
			price = 400, name = "언월도", type = "weapon", slot = "weapon", dice = { 1, 6 }, small = 7, large = 10, hit = 1, job = "master", model = "guandao", hold = "up",
			icon = "🌙", color = Color3.fromRGB(190, 195, 205),
		},
		fangtian_ji = {
			price = 1500, name = "방천화극", type = "weapon", slot = "weapon", dice = { 2, 4 }, small = 10, large = 13, hit = 2, job = "master", model = "fangtian_ji", hold = "up",
			icon = "🔱", color = Color3.fromRGB(230, 190, 80),
		},
		-- 악사 (현악기: 가슴 앞에 띄워 든다)
		small_gayageum = {
			price = 50, name = "소가야금", type = "weapon", slot = "weapon", dice = { 1, 4 }, small = 6, large = 4, hit = 0, job = "musician", model = "small_gayageum", hold = "chest",
			icon = "🎵", color = Color3.fromRGB(200, 150, 100),
		},
		geomungo = {
			price = 400, name = "거문고", type = "weapon", slot = "weapon", dice = { 1, 6 }, small = 8, large = 8, hit = 1, job = "musician", model = "geomungo", hold = "chest",
			icon = "🎶", color = Color3.fromRGB(120, 84, 60),
		},
		phoenix_zither = {
			price = 1500, name = "봉황 칠현금", type = "weapon", slot = "weapon", dice = { 2, 4 }, small = 11, large = 11, hit = 2, job = "musician", model = "phoenix_zither", hold = "chest",
			icon = "🎼", color = Color3.fromRGB(176, 52, 44),
		},

		-- 4단계 (Lv20, 2d6): 비취와 금으로 장식한 명품
		jade_sword = {
			price = 6000, name = "벽옥검", type = "weapon", slot = "weapon", dice = { 2, 6 }, small = 15, large = 16, hit = 3, job = "swordsman", model = "jade_sword", level = 20,
			icon = "🗡", color = Color3.fromRGB(90, 200, 150),
		},
		phoenix_bow = {
			price = 6000, name = "봉명궁", type = "weapon", slot = "weapon", dice = { 2, 6 }, small = 16, large = 14, hit = 3, job = "archer", model = "phoenix_bow", hold = "bow", level = 20,
			icon = "🏹", color = Color3.fromRGB(230, 120, 60),
		},
		jade_fan = {
			price = 6000, name = "현천 옥선", type = "weapon", slot = "weapon", dice = { 2, 6 }, small = 15, large = 15, hit = 3, job = "taoist", model = "jade_fan", hold = "fan", level = 20,
			icon = "🪭", color = Color3.fromRGB(120, 210, 190),
		},
		dragon_guandao = {
			price = 6000, name = "청룡언월도", type = "weapon", slot = "weapon", dice = { 2, 6 }, small = 14, large = 17, hit = 3, job = "master", model = "dragon_guandao", hold = "up", level = 20,
			icon = "🔱", color = Color3.fromRGB(70, 170, 120),
		},
		thunder_zither = {
			price = 6000, name = "천뢰금", type = "weapon", slot = "weapon", dice = { 2, 6 }, small = 15, large = 15, hit = 3, job = "musician", model = "thunder_zither", hold = "chest", level = 20,
			icon = "🎵", color = Color3.fromRGB(150, 130, 230),
		},

		-- 방어구 / 장신구 (임시 오리지널 데이터)
		leather_helm = {
			price = 120, name = "가죽 투구", type = "equip", slot = "helmet", bonus = { hp = 10 }, look = "cap", def = 2,
			icon = "⛑", color = Color3.fromRGB(120, 80, 45),
		},
		copper_necklace = {
			price = 200, name = "구리 목걸이", type = "equip", slot = "necklace", bonus = { hp = 15 }, look = "bead",
			icon = "📿", color = Color3.fromRGB(190, 120, 70),
		},
		leather_armor = {
			price = 260, name = "가죽 갑옷", type = "equip", slot = "armor", bonus = { hp = 25 }, look = "vest", def = 4,
			icon = "👕", color = Color3.fromRGB(110, 75, 45),
		},
		old_cloak = {
			price = 80, name = "낡은 망토", type = "equip", slot = "cloak", bonus = { hp = 6 }, look = "short", def = 1,
			icon = "🧥", color = Color3.fromRGB(120, 40, 40),
		},
		wooden_shield = {
			price = 120, name = "나무 방패", type = "equip", slot = "shield", jobs = { swordsman = true, master = true }, bonus = { hp = 10 }, look = "round", def = 3,
			icon = "🛡", color = Color3.fromRGB(150, 110, 65),
		},
		leather_belt = {
			price = 100, name = "가죽 벨트", type = "equip", slot = "belt", bonus = { hp = 12 }, look = "leather", def = 1,
			icon = "🥋", color = Color3.fromRGB(90, 60, 35),
		},
		leather_boots = {
			price = 90, name = "가죽 신발", type = "equip", slot = "boots", bonus = { hp = 8 }, look = "low", def = 1,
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

		-- 2단계 방어구 (Lv10): 쇠와 은
		iron_helm = {
			price = 450, name = "철 투구", type = "equip", slot = "helmet", bonus = { hp = 22 }, look = "iron", def = 4, level = 10,
			icon = "⛑", color = Color3.fromRGB(150, 150, 160),
		},
		silver_necklace = {
			price = 700, name = "은 목걸이", type = "equip", slot = "necklace", bonus = { hp = 30 }, look = "chain", level = 10,
			icon = "📿", color = Color3.fromRGB(200, 205, 215),
		},
		iron_armor = {
			price = 950, name = "철편 갑옷", type = "equip", slot = "armor", bonus = { hp = 50 }, look = "lamellar", def = 8, level = 10,
			icon = "👕", color = Color3.fromRGB(120, 125, 135),
		},
		padded_cloak = {
			price = 320, name = "무명 피풍의", type = "equip", slot = "cloak", bonus = { hp = 14 }, look = "long", def = 2, level = 10,
			icon = "🧥", color = Color3.fromRGB(70, 80, 110),
		},
		iron_shield = {
			price = 450, name = "철 방패", type = "equip", slot = "shield", jobs = { swordsman = true, master = true }, bonus = { hp = 22 }, look = "kite", def = 6, level = 10,
			icon = "🛡", color = Color3.fromRGB(130, 130, 140),
		},
		silk_belt = {
			price = 380, name = "비단 요대", type = "equip", slot = "belt", bonus = { hp = 24 }, look = "silk", def = 2, level = 10,
			icon = "🥋", color = Color3.fromRGB(150, 40, 50),
		},
		war_boots = {
			price = 340, name = "전투화", type = "equip", slot = "boots", bonus = { hp = 16 }, look = "war", def = 2, level = 10,
			icon = "👢", color = Color3.fromRGB(70, 60, 55),
		},
		silver_ring = {
			price = 900, name = "은 반지", type = "equip", slot = "ring", bonus = { dmg = 2 }, level = 10,
			icon = "💍", color = Color3.fromRGB(210, 215, 225),
		},
		silver_bracelet = {
			price = 300, name = "은 팔찌", type = "equip", slot = "bracelet", bonus = { hp = 12 }, level = 10,
			icon = "🔗", color = Color3.fromRGB(190, 195, 205),
		},
		-- 3단계 방어구 (Lv18): 명광개와 옥
		bright_helm = {
			price = 1500, name = "명광 투구", type = "equip", slot = "helmet", bonus = { hp = 40 }, look = "crest", def = 6, level = 18,
			icon = "⛑", color = Color3.fromRGB(220, 180, 80),
		},
		jade_necklace = {
			price = 2200, name = "옥 목걸이", type = "equip", slot = "necklace", bonus = { hp = 55 }, look = "bi", level = 18,
			icon = "📿", color = Color3.fromRGB(110, 200, 150),
		},
		bright_armor = {
			price = 3200, name = "명광개", type = "equip", slot = "armor", bonus = { hp = 90 }, look = "mingguang", def = 12, level = 18,
			icon = "👕", color = Color3.fromRGB(210, 170, 70),
		},
		crane_cloak = {
			price = 1100, name = "학창의", type = "equip", slot = "cloak", bonus = { hp = 26 }, look = "crane", def = 3, level = 18,
			icon = "🧥", color = Color3.fromRGB(235, 235, 240),
		},
		turtle_shield = {
			price = 1500, name = "귀갑 방패", type = "equip", slot = "shield", jobs = { swordsman = true, master = true }, bonus = { hp = 40 }, look = "turtle", def = 9, level = 18,
			icon = "🛡", color = Color3.fromRGB(90, 120, 80),
		},
		-- 보조 칸(shield) 직업 전용 물건: 방패 대신 (jobs = 착용할 수 있는 직업)
		--   궁수 화살통(등) / 도사 법기(허리·가슴) / 악사 피리·방울(허리). 방패보다 방어는 낮고 피해를 조금 올린다
		leather_quiver = {
			price = 120, name = "가죽 화살통", type = "equip", slot = "shield", jobs = { archer = true }, bonus = { hp = 6, dmg = 1 }, look = "quiver", def = 1,
			icon = "🏹", color = Color3.fromRGB(130, 86, 50),
		},
		iron_quiver = {
			price = 450, name = "철테 화살통", type = "equip", slot = "shield", jobs = { archer = true }, bonus = { hp = 14, dmg = 2 }, look = "quiver", def = 2, level = 10,
			icon = "🏹", color = Color3.fromRGB(70, 60, 54),
		},
		phoenix_quiver = {
			price = 1500, name = "봉황 화살통", type = "equip", slot = "shield", jobs = { archer = true }, bonus = { hp = 26, dmg = 3 }, look = "quiver", def = 4, level = 18,
			icon = "🏹", color = Color3.fromRGB(150, 36, 30),
		},
		gourd = {
			price = 120, name = "호리병", type = "equip", slot = "shield", jobs = { taoist = true }, bonus = { hp = 6, dmg = 1 }, look = "gourd", def = 1,
			icon = "🍶", color = Color3.fromRGB(196, 150, 70),
		},
		bagua_mirror = {
			price = 450, name = "팔괘경", type = "equip", slot = "shield", jobs = { taoist = true }, bonus = { hp = 14, dmg = 2 }, look = "mirror", def = 2, level = 10,
			icon = "☯", color = Color3.fromRGB(176, 140, 70),
		},
		taiji_seal = {
			price = 1500, name = "태극 법인", type = "equip", slot = "shield", jobs = { taoist = true }, bonus = { hp = 26, dmg = 3 }, look = "seal", def = 4, level = 18,
			icon = "☯", color = Color3.fromRGB(110, 200, 150),
		},
		bamboo_flute = {
			price = 120, name = "대나무 피리", type = "equip", slot = "shield", jobs = { musician = true }, bonus = { hp = 6, dmg = 1 }, look = "flute", def = 1,
			icon = "🎋", color = Color3.fromRGB(150, 170, 90),
		},
		jade_xiao = {
			price = 450, name = "옥소", type = "equip", slot = "shield", jobs = { musician = true }, bonus = { hp = 14, dmg = 2 }, look = "flute", def = 2, level = 10,
			icon = "🎋", color = Color3.fromRGB(110, 190, 150),
		},
		gold_bells = {
			price = 1500, name = "봉명 금령", type = "equip", slot = "shield", jobs = { musician = true }, bonus = { hp = 26, dmg = 3 }, look = "bells", def = 4, level = 18,
			icon = "🔔", color = Color3.fromRGB(226, 180, 70),
		},
		gold_belt = {
			price = 1300, name = "금사 요대", type = "equip", slot = "belt", bonus = { hp = 44 }, look = "gold", def = 3, level = 18,
			icon = "🥋", color = Color3.fromRGB(220, 170, 60),
		},
		cloud_boots = {
			price = 1200, name = "운리화", type = "equip", slot = "boots", bonus = { hp = 30 }, look = "cloud", def = 3, level = 18,
			icon = "👢", color = Color3.fromRGB(120, 150, 200),
		},
		gold_ring = {
			price = 3000, name = "금 반지", type = "equip", slot = "ring", bonus = { dmg = 3 }, level = 18,
			icon = "💍", color = Color3.fromRGB(235, 190, 70),
		},
		jade_bracelet = {
			price = 1000, name = "옥 팔찌", type = "equip", slot = "bracelet", bonus = { hp = 18, dmg = 1 }, level = 18,
			icon = "🔗", color = Color3.fromRGB(100, 190, 140),
		},
		-- 4단계 방어구 (Lv26): 현철(玄鐵)과 천잠사(天蠶絲), 혈옥. 새외(서역·천마신교) 사냥에 맞춘다
		xuan_helm = {
			price = 4200, name = "현철 투구", type = "equip", slot = "helmet", bonus = { hp = 62 }, look = "xuan", def = 8, level = 26,
			icon = "⛑", color = Color3.fromRGB(70, 74, 92),
		},
		bloodjade_necklace = {
			price = 6000, name = "혈옥 목걸이", type = "equip", slot = "necklace", bonus = { hp = 84 }, look = "bi", level = 26,
			icon = "📿", color = Color3.fromRGB(190, 40, 50),
		},
		xuan_armor = {
			price = 8800, name = "현철 명광개", type = "equip", slot = "armor", bonus = { hp = 135 }, look = "xuan", def = 16, level = 26,
			icon = "👕", color = Color3.fromRGB(96, 104, 128),
		},
		silkworm_cloak = {
			price = 3000, name = "천잠사 피풍의", type = "equip", slot = "cloak", bonus = { hp = 40 }, look = "silkworm", def = 5, level = 26,
			icon = "🧥", color = Color3.fromRGB(236, 228, 206),
		},
		xuan_shield = {
			price = 4200, name = "현철 귀갑순", type = "equip", slot = "shield", jobs = { swordsman = true, master = true }, bonus = { hp = 62 }, look = "xuan", def = 12, level = 26,
			icon = "🛡", color = Color3.fromRGB(70, 78, 96),
		},
		dragon_quiver = {
			price = 4200, name = "흑룡 화살통", type = "equip", slot = "shield", jobs = { archer = true }, bonus = { hp = 40, dmg = 4 }, look = "quiver", def = 6, level = 26,
			icon = "🏹", color = Color3.fromRGB(40, 44, 60),
		},
		heaven_seal = {
			price = 4200, name = "천강 법인", type = "equip", slot = "shield", jobs = { taoist = true }, bonus = { hp = 40, dmg = 4 }, look = "seal", def = 6, level = 26,
			icon = "☯", color = Color3.fromRGB(230, 200, 110),
		},
		jade_bells = {
			price = 4200, name = "천음 옥령", type = "equip", slot = "shield", jobs = { musician = true }, bonus = { hp = 40, dmg = 4 }, look = "bells", def = 6, level = 26,
			icon = "🔔", color = Color3.fromRGB(130, 220, 200),
		},
		silkworm_belt = {
			price = 3400, name = "천잠 요대", type = "equip", slot = "belt", bonus = { hp = 66 }, look = "silk", def = 4, level = 26,
			icon = "🥋", color = Color3.fromRGB(60, 40, 90),
		},
		feiyun_boots = {
			price = 3200, name = "비운화", type = "equip", slot = "boots", bonus = { hp = 46 }, look = "cloud", def = 4, level = 26,
			icon = "👢", color = Color3.fromRGB(60, 70, 120),
		},
		dragon_ring = {
			price = 8000, name = "흑룡 반지", type = "equip", slot = "ring", bonus = { dmg = 4 }, level = 26,
			icon = "💍", color = Color3.fromRGB(50, 50, 70),
		},
		-- 천마만 떨어뜨리는 장신구
		demon_pendant = {
			price = 9000, name = "천마 혈옥패", type = "equip", slot = "necklace", bonus = { hp = 110, dmg = 3 }, look = "bi", level = 28,
			icon = "📿", color = Color3.fromRGB(150, 10, 24), desc = "천마의 마기가 서린 혈옥 패. 천마를 쓰러뜨리면 얻을 수 있다.",
		},
		bloodjade_bracelet = {
			price = 2800, name = "혈옥 팔찌", type = "equip", slot = "bracelet", bonus = { hp = 28, dmg = 2 }, level = 26,
			icon = "🔗", color = Color3.fromRGB(180, 40, 50),
		},

		-- ===== 제작 전용 장비 (2026-12-27): 마을 대장간·갑주점의 「제작」 탭에서 재료를 모아 만든다 (상점에서 팔지 않는다) =====
		-- 5단계 무기 (Lv26): 현철과 천잠사. AI 3D 메시 모델 (WeaponModels, 2026-12-27)
		xuan_sword = {
			price = 15000, name = "현철 중검", type = "weapon", slot = "weapon", small = 19, large = 20, hit = 4, job = "swordsman", model = "xuan_sword", level = 26,
			icon = "🗡", color = Color3.fromRGB(78, 84, 106), crafted = true,
		},
		silkworm_bow = {
			price = 15000, name = "천잠 신궁", type = "weapon", slot = "weapon", small = 20, large = 18, hit = 4, job = "archer", model = "silkworm_bow", hold = "bow", level = 26,
			icon = "🏹", color = Color3.fromRGB(70, 84, 140), crafted = true,
		},
		xuan_fan = {
			price = 15000, name = "현철 묵선", type = "weapon", slot = "weapon", small = 19, large = 19, hit = 4, job = "taoist", model = "xuan_fan", hold = "fan", level = 26,
			icon = "🪭", color = Color3.fromRGB(60, 66, 90), crafted = true,
		},
		xuan_glaive = {
			price = 15000, name = "현철 대도", type = "weapon", slot = "weapon", small = 18, large = 21, hit = 4, job = "master", model = "xuan_glaive", hold = "up", level = 26,
			icon = "🔱", color = Color3.fromRGB(70, 78, 104), crafted = true,
		},
		silkworm_zither = {
			price = 15000, name = "천잠 칠현금", type = "weapon", slot = "weapon", small = 19, large = 19, hit = 4, job = "musician", model = "silkworm_zither", hold = "chest", level = 26,
			icon = "🎵", color = Color3.fromRGB(80, 90, 160), crafted = true,
		},
		-- 6단계 무기 (Lv30): 천마의 혈정을 녹여 벼린 마병(魔兵)
		demon_sword = {
			price = 40000, name = "천마검", type = "weapon", slot = "weapon", small = 23, large = 24, hit = 5, job = "swordsman", model = "demon_sword", level = 30,
			icon = "🗡", color = Color3.fromRGB(170, 20, 36), crafted = true,
		},
		blood_dragon_bow = {
			price = 40000, name = "혈룡궁", type = "weapon", slot = "weapon", small = 24, large = 22, hit = 5, job = "archer", model = "blood_dragon_bow", hold = "bow", level = 30,
			icon = "🏹", color = Color3.fromRGB(170, 24, 30), crafted = true,
		},
		blood_fan = {
			price = 40000, name = "혈천 마선", type = "weapon", slot = "weapon", small = 23, large = 23, hit = 5, job = "taoist", model = "blood_fan", hold = "fan", level = 30,
			icon = "🪭", color = Color3.fromRGB(150, 16, 40), crafted = true,
		},
		demon_ji = {
			price = 40000, name = "천마극", type = "weapon", slot = "weapon", small = 22, large = 25, hit = 5, job = "master", model = "demon_ji", hold = "up", level = 30,
			icon = "🔱", color = Color3.fromRGB(160, 18, 30), crafted = true,
		},
		demon_zither = {
			price = 40000, name = "마음 혈금", type = "weapon", slot = "weapon", small = 23, large = 23, hit = 5, job = "musician", model = "demon_zither", hold = "chest", level = 30,
			icon = "🎵", color = Color3.fromRGB(150, 20, 60), crafted = true,
		},
		-- 6단계 방어구·장신구 (Lv30): 천마 혈갑 일습
		demon_helm = {
			price = 12000, name = "천마 투구", type = "equip", slot = "helmet", bonus = { hp = 85 }, look = "demon", def = 10, level = 30,
			icon = "⛑", color = Color3.fromRGB(110, 18, 30), crafted = true,
		},
		demon_armor = {
			price = 25000, name = "천마 혈갑", type = "equip", slot = "armor", bonus = { hp = 180 }, look = "demon", def = 19, level = 30,
			icon = "👕", color = Color3.fromRGB(120, 16, 28), crafted = true,
		},
		demon_cloak = {
			price = 9000, name = "천마 혈풍의", type = "equip", slot = "cloak", bonus = { hp = 55 }, look = "silkworm", def = 6, level = 30,
			icon = "🧥", color = Color3.fromRGB(100, 12, 24), crafted = true,
		},
		demon_shield = {
			price = 12000, name = "천마 귀순", type = "equip", slot = "shield", jobs = { swordsman = true, master = true }, bonus = { hp = 85 }, look = "demon", def = 14, level = 30,
			icon = "🛡", color = Color3.fromRGB(110, 20, 30), crafted = true,
		},
		blood_quiver = {
			price = 12000, name = "혈룡 화살통", type = "equip", slot = "shield", jobs = { archer = true }, bonus = { hp = 55, dmg = 5 }, look = "quiver", def = 8, level = 30,
			icon = "🏹", color = Color3.fromRGB(140, 20, 30), crafted = true,
		},
		demon_seal = {
			price = 12000, name = "천마 법인", type = "equip", slot = "shield", jobs = { taoist = true }, bonus = { hp = 55, dmg = 5 }, look = "seal", def = 8, level = 30,
			icon = "🔯", color = Color3.fromRGB(140, 16, 40), crafted = true,
		},
		demon_bells = {
			price = 12000, name = "혈음 마령", type = "equip", slot = "shield", jobs = { musician = true }, bonus = { hp = 55, dmg = 5 }, look = "bells", def = 8, level = 30,
			icon = "🔔", color = Color3.fromRGB(150, 20, 50), crafted = true,
		},
		demon_belt = {
			price = 9000, name = "천마 요대", type = "equip", slot = "belt", bonus = { hp = 90 }, look = "silk", def = 5, level = 30,
			icon = "🎗", color = Color3.fromRGB(120, 20, 32), crafted = true,
		},
		demon_boots = {
			price = 9000, name = "천마화", type = "equip", slot = "boots", bonus = { hp = 62 }, look = "cloud", def = 5, level = 30,
			icon = "👢", color = Color3.fromRGB(90, 16, 26), crafted = true,
		},
		dragon_necklace = {
			price = 15000, name = "혈룡 목걸이", type = "equip", slot = "necklace", bonus = { hp = 120, dmg = 3 }, look = "chain", level = 30,
			icon = "📿", color = Color3.fromRGB(200, 30, 40), crafted = true,
		},
		demon_ring = {
			price = 20000, name = "천마 반지", type = "equip", slot = "ring", bonus = { dmg = 5 }, level = 30,
			icon = "💍", color = Color3.fromRGB(160, 20, 30), crafted = true,
		},
		demon_bracelet = {
			price = 8000, name = "천마 팔찌", type = "equip", slot = "bracelet", bonus = { hp = 38, dmg = 3 }, level = 30,
			icon = "🔗", color = Color3.fromRGB(150, 20, 32), crafted = true,
		},

		-- 제작 재료 (몬스터가 낮은 확률로 떨어뜨리고, 주로 보물 상자에서 나온다. 상점에 팔면 price의 40%)
		--   1단계 사냥터: 짐승 가죽·철광석 / 2단계: 정련 강철·비단실 / 3단계: 현철·옥석 / 4단계(새외·마교): 천잠사·마정석
		--   귀한 재료: 용린(3·4단계 사냥터·지역 보스), 천마 혈정(마교 사냥터·천마)
		mat_hide = { name = "짐승 가죽", type = "material", stackable = true, price = 12, tier = 1, icon = "🟫", color = Color3.fromRGB(150, 104, 64), desc = "제작 재료 · 들짐승에게서 얻는다" },
		mat_ore = { name = "철광석", type = "material", stackable = true, price = 12, tier = 1, icon = "🪨", color = Color3.fromRGB(130, 120, 112), desc = "제작 재료 · 초반 사냥터" },
		mat_steel = { name = "정련 강철", type = "material", stackable = true, price = 30, tier = 2, icon = "🔩", color = Color3.fromRGB(170, 180, 190), desc = "제작 재료 · Lv10 이후 사냥터" },
		mat_silk = { name = "비단실", type = "material", stackable = true, price = 30, tier = 2, icon = "🧵", color = Color3.fromRGB(230, 210, 170), desc = "제작 재료 · Lv10 이후 사냥터" },
		mat_xuan = { name = "현철", type = "material", stackable = true, price = 70, tier = 3, icon = "⬛", color = Color3.fromRGB(70, 76, 100), desc = "제작 재료 · Lv18 이후 사냥터" },
		mat_jade = { name = "옥석", type = "material", stackable = true, price = 70, tier = 3, icon = "🟩", color = Color3.fromRGB(90, 190, 140), desc = "제작 재료 · Lv18 이후 사냥터" },
		mat_heaven_silk = { name = "천잠사", type = "material", stackable = true, price = 140, tier = 4, icon = "🪡", color = Color3.fromRGB(200, 220, 255), desc = "제작 재료 · 새외·마교 사냥터" },
		mat_demon_crystal = { name = "마정석", type = "material", stackable = true, price = 140, tier = 4, icon = "🔻", color = Color3.fromRGB(160, 30, 60), desc = "제작 재료 · 마교 사냥터" },
		mat_dragon_scale = { name = "용린", type = "material", stackable = true, price = 600, tier = 5, rare = true, icon = "🐉", color = Color3.fromRGB(80, 200, 170), desc = "귀한 제작 재료 · 지역 보스·깊은 사냥터" },
		mat_cheonma_core = { name = "천마 혈정", type = "material", stackable = true, price = 2000, tier = 5, rare = true, icon = "🩸", color = Color3.fromRGB(200, 10, 30), desc = "귀한 제작 재료 · 천마·마교 깊은 곳" },

		-- 소비 아이템
		potion_hp = {
			name = "생기 물약", type = "consumable", stackable = true, use = { hp = 60 }, price = 30,
			icon = "🧪", color = Color3.fromRGB(190, 50, 50),
		},
		potion_mp = {
			name = "마나 물약", type = "consumable", stackable = true, use = { mp = 40 }, price = 40,
			icon = "💧", color = Color3.fromRGB(50, 90, 200),
		},
		-- 상급 물약: 고레벨(체력 600~900)에는 생기 물약 60으로는 모자라다. 자동 물약은 상급부터 마신다
		potion_hp2 = {
			name = "상급 생기 물약", type = "consumable", stackable = true, use = { hp = 260 }, price = 140,
			icon = "🧪", color = Color3.fromRGB(230, 40, 70), desc = "HP 260 회복",
		},
		potion_mp2 = {
			name = "상급 마나 물약", type = "consumable", stackable = true, use = { mp = 140 }, price = 150,
			icon = "💧", color = Color3.fromRGB(70, 60, 230), desc = "MP 140 회복",
		},
		-- 약초 (필드의 약초 무더기에서 E를 눌러 캔다. 먹거나 상점에 판다. 상점에서는 팔지 않는다 → 판매가는 price의 40%)
		herb_ginseng = {
			name = "산삼", type = "consumable", stackable = true, use = { hp = 80, mp = 20 }, price = 60,
			icon = "🌿", color = Color3.fromRGB(190, 160, 90), desc = "HP 80 · MP 20 회복 (약초 채집)",
		},
		herb_lingzhi = {
			name = "영지버섯", type = "consumable", stackable = true, use = { hp = 200, mp = 80 }, price = 200,
			icon = "🍄", color = Color3.fromRGB(170, 60, 40), desc = "HP 200 · MP 80 회복 (깊은 산 약초)",
		},
		-- 객잔 음식 (buff = { name, duration(초), dmg, hit(확률), speed, reduction })
		meat_bun = {
			name = "고기만두", type = "consumable", stackable = true, use = { hp = 150 }, price = 70,
			icon = "🥟", color = Color3.fromRGB(230, 210, 170), desc = "HP 150 회복",
		},
		noodles = {
			name = "우육면", type = "consumable", stackable = true, use = { hp = 90, mp = 60 }, price = 90,
			icon = "🍜", color = Color3.fromRGB(200, 120, 60), desc = "HP 90 · MP 60 회복",
		},
		liquor = {
			name = "죽엽청 화주", type = "consumable", stackable = true, price = 200,
			use = { buff = { name = "화주의 기운", duration = 300, dmg = 2 } },
			icon = "🍶", color = Color3.fromRGB(120, 170, 110), desc = "5분 동안 피해 +2",
		},
		longjing_tea = {
			name = "용정차", type = "consumable", stackable = true, price = 180,
			use = { mp = 40, buff = { name = "맑은 정신", duration = 300, hit = 0.05 } },
			icon = "🍵", color = Color3.fromRGB(110, 160, 90), desc = "MP 40 · 5분 동안 명중 +5%",
		},
		qinggong_pill = {
			name = "경공환", type = "consumable", stackable = true, price = 220,
			use = { buff = { name = "경공", duration = 300, speed = 3 } },
			icon = "💊", color = Color3.fromRGB(230, 200, 90), desc = "5분 동안 이동 속도 +3",
		},
		-- 보따리 (로벅스 확률 상품, RobuxShop.bundles): 누르면 연다. 10번 열 수 있고 한 번 열면 6분 뒤에 다시 (Monetization)
		bundle_gangho = {
			name = "강호 보따리", type = "bundle", bundle = "gangho",
			icon = "👝", color = Color3.fromRGB(176, 120, 70), desc = "10번 열 수 있다 (6분마다) · 10번째에 행운 주머니, 5% 확률로 명문 보따리 3개",
		},
		bundle_myeongmun = {
			name = "명문 보따리", type = "bundle", bundle = "myeongmun",
			icon = "🎒", color = Color3.fromRGB(80, 150, 210), desc = "10번 열 수 있다 (6분마다) · 10번째에 행운 주머니, 5% 확률로 천하 보따리 3개",
		},
		bundle_cheonha = {
			name = "천하 보따리", type = "bundle", bundle = "cheonha", rare = true,
			icon = "💰", color = Color3.fromRGB(230, 180, 60), desc = "10번 열 수 있다 (6분마다) · 10번째에 천하 행운 주머니",
		},
		-- 이동 주문서 (use.teleport = true: 가 본 지역 중 골라서 / "luoyang": 낙양으로). 3초 시전, 맞으면 끊긴다 (Teleport)
		scroll_teleport = {
			name = "순간이동 주문서", type = "consumable", stackable = true, price = 60,
			use = { teleport = true },
			icon = "🌀", color = Color3.fromRGB(90, 150, 200), desc = "가 본 지역으로 순간이동 (3초 시전, 맞으면 끊김)",
		},
		scroll_return = {
			name = "귀환 주문서", type = "consumable", stackable = true, price = 25,
			use = { teleport = "luoyang" },
			icon = "🏯", color = Color3.fromRGB(200, 150, 70), desc = "낙양성으로 귀환 (3초 시전, 맞으면 끊김)",
		},
		-- 탈것 (인벤토리에서 누르면 그 탈것을 골라 타고, Z 키는 마지막에 고른 탈것으로 타기/내리기). 공격·피격 시 내린다 (Mounts)
		--   mount = MountLooks.SKINS 이름, speed = 탔을 때 더 붙는 이동 속도
		mount_horse = {
			name = "준마 고삐", type = "mount", mount = "horse", speed = 16, price = 2500, level = 5,
			icon = "🐎", color = Color3.fromRGB(150, 96, 50), desc = "밤색 준마를 불러 탄다 (Z) · 이동 속도 +16 · 공격하거나 맞으면 내린다",
		},
		mount_white = {
			name = "백마 고삐", type = "mount", mount = "white", speed = 16, price = 4000, level = 5,
			icon = "🐎", color = Color3.fromRGB(232, 230, 224), desc = "흰 말을 불러 탄다 (Z) · 이동 속도 +16",
		},
		mount_black = {
			name = "흑마 고삐", type = "mount", mount = "black", speed = 16, price = 4000, level = 5,
			icon = "🐎", color = Color3.fromRGB(60, 54, 56), desc = "검은 말을 불러 탄다 (Z) · 이동 속도 +16",
		},
		mount_ox = {
			name = "청우 코뚜레", type = "mount", mount = "ox", speed = 17, price = 6000, level = 10,
			icon = "🐂", color = Color3.fromRGB(70, 98, 96), desc = "노자가 탔다는 푸른 소를 불러 탄다 (Z) · 이동 속도 +17 · 느긋해 보여도 걸음이 묵직하다",
		},
		mount_deer = {
			name = "백록 굴레", type = "mount", mount = "deer", speed = 18, price = 15000, level = 18,
			icon = "🦌", color = Color3.fromRGB(236, 230, 216), desc = "신선이 타는 흰 사슴을 불러 탄다 (Z) · 이동 속도 +18",
		},
		mount_tiger = {
			name = "백호 목줄", type = "mount", mount = "tiger", speed = 20, price = 35000, level = 28,
			icon = "🐅", color = Color3.fromRGB(238, 236, 228), desc = "흰 범을 불러 탄다 (Z) · 이동 속도 +20 · 발소리 없이 달린다",
		},
		mount_panther = {
			name = "흑표 목줄", type = "mount", mount = "panther", speed = 21, price = 60000, level = 38,
			icon = "🐆", color = Color3.fromRGB(40, 36, 44), desc = "밤그늘 같은 검은 표범을 불러 탄다 (Z) · 이동 속도 +21 · 발소리 없이 달린다",
		},
		mount_qilin = {
			name = "기린 여의주", type = "mount", mount = "qilin", speed = 23, price = 150000, level = 50,
			icon = "🐉", color = Color3.fromRGB(56, 132, 108), desc = "상서로운 신수 기린을 불러 탄다 (Z) · 이동 속도 +23 · 발굽마다 불꽃이 인다",
		},
		-- 강화부적 (예전 이름 「강화 주문서」. 2026-12-28 바꿈). 축복받은 강화부적은 리니지 클래식 「축복받은 마법 주문서」:
		--   +6 아래에서는 +1~+3 (+7까지), +6부터는 성공 확률은 같고 성공하면 +1 또는 +2 (ItemData.enhanceOutcomes)
		scroll_enhance = {
			price = 800, name = "무기 강화부적", type = "scroll", stackable = true, target = "weapon",
			icon = "📜", color = Color3.fromRGB(70, 110, 170), desc = "무기 강화 +1 (피해 +1/단계)",
		},
		scroll_armor = {
			price = 600, name = "방어구 강화부적", type = "scroll", stackable = true, target = "armor",
			icon = "📜", color = Color3.fromRGB(150, 90, 50), desc = "방어구 강화 +1 (방어·HP 증가)",
		},
		scroll_accessory = {
			price = 700, name = "장신구 강화부적", type = "scroll", stackable = true, target = "accessory",
			icon = "📜", color = Color3.fromRGB(150, 80, 170), desc = "목걸이·반지·팔찌 강화 +1 (HP·공격 증가)",
		},
		scroll_enhance_b = {
			price = 4000, name = "축복받은 무기 강화부적", type = "scroll", stackable = true, target = "weapon", blessed = true, rare = true,
			icon = "✨", color = Color3.fromRGB(240, 200, 80), desc = "+6 아래에서는 +1~+3 (+7까지) · +6부터는 성공하면 +1 또는 +2",
		},
		scroll_armor_b = {
			price = 3000, name = "축복받은 방어구 강화부적", type = "scroll", stackable = true, target = "armor", blessed = true, rare = true,
			icon = "✨", color = Color3.fromRGB(240, 200, 80), desc = "+6 아래에서는 +1~+3 (+7까지) · +6부터는 성공하면 +1 또는 +2",
		},
		scroll_accessory_b = {
			price = 3500, name = "축복받은 장신구 강화부적", type = "scroll", stackable = true, target = "accessory", blessed = true, rare = true,
			icon = "✨", color = Color3.fromRGB(240, 200, 80), desc = "+6 아래에서는 +1~+3 (+7까지) · +6부터는 성공하면 +1 또는 +2",
		},
	},

	-- 직업별 무기 단계 (1단계, 2단계, 3단계). MonsterData의 { weaponTier = n } 드롭에 쓰인다.
	jobWeapons = {
		swordsman = { "wooden_sword", "iron_sword", "steel_sword", "jade_sword" },
		archer = { "bamboo_bow", "horn_bow", "dragon_bow", "phoenix_bow" },
		taoist = { "paper_fan", "feather_fan", "bagua_fan", "jade_fan" },
		master = { "iron_spear", "guandao", "fangtian_ji", "dragon_guandao" },
		musician = { "small_gayageum", "geomungo", "phoenix_zither", "thunder_zither" },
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

	-- 새 캐릭터가 처음 받는 보조 칸 물건 (GameServer.initNewCharacter)
	starterOffhand = {
		swordsman = "wooden_shield",
		master = "wooden_shield",
		archer = "leather_quiver",
		taoist = "gourd",
		musician = "bamboo_flute",
	},

	-- 상점 목록 (NPC의 shop 값과 연결)
	shops = {
		general = {
			title = "잡화상",
			items = { "potion_hp", "potion_mp", "potion_hp2", "potion_mp2", "scroll_return", "scroll_teleport", "mount_horse", "mount_white", "mount_black", "mount_ox", "mount_deer", "mount_tiger", "mount_panther", "mount_qilin" }, -- 강화부적은 팔지 않는다 (사냥·의뢰·보물 상자에서만)
		},
		smith = {
			title = "대장간",
			items = {
				-- Lv20 이상 무기는 제작 전용 (CraftData)
				"wooden_sword", "iron_sword", "steel_sword",
				"bamboo_bow", "horn_bow", "dragon_bow",
				"paper_fan", "feather_fan", "bagua_fan",
				"iron_spear", "guandao", "fangtian_ji",
				"small_gayageum", "geomungo", "phoenix_zither",
			},
		},
		armor = {
			title = "갑주점",
			items = {
				"leather_helm", "leather_armor", "old_cloak", "wooden_shield", "leather_belt",
				"leather_boots", "copper_necklace", "copper_ring", "leather_bracelet",
				"iron_helm", "iron_armor", "padded_cloak", "iron_shield", "silk_belt",
				"war_boots", "silver_necklace", "silver_ring", "silver_bracelet",
				"leather_quiver", "gourd", "bamboo_flute",
				"iron_quiver", "bagua_mirror", "jade_xiao",
				-- Lv18 이상 방어구·장신구는 제작 전용 (CraftData)
			},
		},
		-- 떠돌이 약장수 (마교 가는 길의 버려진 대상 행렬): 총단 앞에서 물약이 떨어졌을 때
		wanderer = {
			title = "떠돌이 약장수",
			items = { "potion_hp2", "potion_mp2", "potion_hp", "potion_mp", "scroll_return", "scroll_teleport", "liquor" },
		},
		-- 무림맹 전초 야영지 군수 (천마신교 총단 정문 밖): 결전 전 물약·음식
		camp = {
			title = "무림맹 보급소",
			items = { "potion_hp2", "potion_mp2", "potion_hp", "potion_mp", "meat_bun", "noodles", "longjing_tea", "qinggong_pill", "scroll_return", "scroll_teleport" },
		},
		inn = {
			title = "객잔",
			items = { "meat_bun", "noodles", "liquor", "longjing_tea", "qinggong_pill", "potion_hp", "potion_mp", "potion_hp2", "potion_mp2" },
		},

	},

	enhance = {
		safeLevel = 6, -- +6까지는 반드시 성공 (리니지 안전 인챈트). 그 위에서 실패하면 아이템이 사라진다
		maxLevel = 11,
		-- 현재 수치에서 +1 할 때 성공 확률 (+6→+7, +7→+8, +8→+9 25% · +9→+10 10% · +10→+11 5%)
		chance = { [6] = 0.25, [7] = 0.25, [8] = 0.25, [9] = 0.10, [10] = 0.05 },
		blessDropChance = 0.03, -- 사냥에서 강화부적이 나올 때 축복받은 것일 확률
		damagePerLevel = 1, -- (무기) 강화 1당 추가 데미지. 스킬 피해에도 더해진다
		-- 방어구 강화: 강화 1당 방어력·최대 HP 증가 (갑옷은 두 배)
		armorSlots = { helmet = true, armor = true, cloak = true, shield = true, belt = true, boots = true },
		defPerLevel = 1,
		hpPerLevel = 4,
		bodyArmorMult = 2,
		-- 장신구 강화: 목걸이는 HP, 반지는 공격, 팔찌는 둘 다 조금씩
		accessorySlots = { necklace = true, ring = true, bracelet = true },
		accessory = {
			necklace = { hp = 6 }, -- 강화 1당
			ring = { dmgEvery = 2 }, -- 강화 2당 공격 +1
			bracelet = { hp = 3, dmgEvery = 3 },
		},
	},
	armorDefScale = 60, -- 받는 피해 감소 = def / (def + armorDefScale)
	armorMaxReduction = 0.6,
}

-- ===== 문파 신물 장비 (2026-12-27): 최상위 (Lv32) =====
-- 문파 15곳마다 직업별 신물 무기 5종 + 문파 갑옷·투구. 그 문파 장문인에게서 제작한다 (CraftData, 비전을 전수받은 사람만).
--   재료: 그 문파 고유 재료(신물 조각 — 시련 사냥터 몬스터가 Lv30 이상에게만 아주 낮은 확률로 준다) + 최상급 재료
--   fx: 장착하면 그 문파 비전 효과가 조금 더 붙는다 (SectArts.totals가 더한다). 외형은 AI 3D 메시 (WeaponModels / GearMeshes)
ItemData.sects = {
	-- { 문파 id, 문파 이름, 무기 머리말, 재료 이름, fx(무기), fx(갑옷·투구), 색 }
	{ "shaolin", "소림", "금강", "달마경 조각", { hpPct = 0.06 }, { hpPct = 0.03 }, Color3.fromRGB(214, 160, 60) },
	{ "wudang", "무당", "진무", "태극 옥패 조각", { reduction = 0.04 }, { reduction = 0.02 }, Color3.fromRGB(80, 110, 170) },
	{ "huashan", "화산", "매화", "매화 검기 정수", { crit = 0.04 }, { crit = 0.02 }, Color3.fromRGB(230, 140, 170) },
	{ "emei", "아미", "불광", "불광 사리 조각", { leech = 0.02 }, { leech = 0.01 }, Color3.fromRGB(236, 220, 170) },
	{ "kunlun", "곤륜", "옥허", "옥허 현주 조각", { speed = 1, reduction = 0.02 }, { reduction = 0.02 }, Color3.fromRGB(180, 220, 240) },
	{ "kongtong", "공동", "칠상", "칠상 권비 조각", { dmg = 3, hit = 0.02 }, { dmg = 1 }, Color3.fromRGB(130, 100, 70) },
	{ "qingcheng", "청성", "송풍", "청성 보정 향재", { crit = 0.02, speed = 1 }, { crit = 0.01 }, Color3.fromRGB(80, 150, 90) },
	{ "diancang", "점창", "사일", "사일 금편", { hit = 0.04, crit = 0.02 }, { hit = 0.02 }, Color3.fromRGB(240, 170, 50) },
	{ "zhongnan", "종남", "중양", "중양 비급 잔편", { expPct = 0.05 }, { expPct = 0.03 }, Color3.fromRGB(60, 60, 70) },
	{ "beggars", "개방", "타구", "타구봉 마디", { goldPct = 0.08 }, { goldPct = 0.04 }, Color3.fromRGB(110, 140, 70) },
	{ "tang", "당가", "만천", "만천 독침 정수", { poison = 0.08 }, { poison = 0.03 }, Color3.fromRGB(110, 50, 140) },
	{ "namgung", "남궁", "창궁", "창궁 검편", { dmg = 2, hit = 0.03 }, { hit = 0.02 }, Color3.fromRGB(90, 160, 220) },
	{ "murong", "모용", "환시", "수경 파편", { dmg = 1, reduction = 0.02, hit = 0.01 }, { reduction = 0.02 }, Color3.fromRGB(110, 190, 190) },
	{ "peng", "팽가", "오호", "오호 도편", { dmg = 4 }, { dmg = 2 }, Color3.fromRGB(150, 40, 30) },
	{ "zhuge", "제갈", "팔진", "팔진도 잔편", { reduction = 0.02, expPct = 0.03 }, { expPct = 0.02 }, Color3.fromRGB(150, 110, 60) },
}
do
	local JOB = {
		-- 직업: 무기 꼴 이름, 작은·큰 몸집 주사위, 드는 방향, 아이콘
		swordsman = { "검", 27, 28, nil, "🗡" },
		archer = { "궁", 28, 26, "bow", "🏹" },
		taoist = { "선", 27, 27, "fan", "🪭" },
		master = { "창", 26, 29, "up", "🔱" },
		musician = { "금", 27, 27, "chest", "🎵" },
	}
	for _, e in ipairs(ItemData.sects) do
		local sect, sname, motif, matName, wfx, afx, col = e[1], e[2], e[3], e[4], e[5], e[6], e[7]
		for job, j in pairs(JOB) do
			local id = "sect_" .. sect .. "_" .. job
			ItemData.items[id] = {
				price = 80000, name = motif .. j[1], type = "weapon", slot = "weapon", small = j[2], large = j[3], hit = 6, job = job,
				model = id, hold = j[4], level = 32, icon = j[5], color = col, crafted = true, sect = sect, fx = wfx,
				desc = sname .. "의 신물 · 비전 효과가 더해진다",
			}
		end
		ItemData.items["sect_" .. sect .. "_armor"] = {
			price = 50000, name = sname .. " " .. motif .. "갑", type = "equip", slot = "armor", bonus = { hp = 210 }, look = "sect_" .. sect,
			def = 22, level = 32, icon = "👕", color = col, crafted = true, sect = sect, fx = afx, desc = sname .. "의 문파 갑옷",
		}
		ItemData.items["sect_" .. sect .. "_helm"] = {
			price = 24000, name = sname .. " " .. motif .. "관", type = "equip", slot = "helmet", bonus = { hp = 100 }, look = "sect_" .. sect,
			def = 12, level = 32, icon = "⛑", color = col, crafted = true, sect = sect, fx = afx, desc = sname .. "의 문파 투구",
		}
		ItemData.items["mat_sect_" .. sect] = {
			name = matName, type = "material", stackable = true, price = 3000, tier = 6, rare = true, icon = "🔶", color = col, sect = sect,
			desc = sname .. " 신물 재료 · " .. sname .. " 시련 사냥터에서 Lv30 이상만 얻는다",
		}
	end
end

-- 이 아이템을 강화하는 주문서 종류: "weapon" / "armor" / nil(강화 불가)
function ItemData.enhanceTarget(def)
	if not def then
		return nil
	end
	if def.type == "weapon" then
		return "weapon"
	end
	if def.type == "equip" and ItemData.enhance.armorSlots[def.slot] then
		return "armor"
	end
	if def.type == "equip" and ItemData.enhance.accessorySlots[def.slot] then
		return "accessory"
	end
	return nil
end

-- 주문서 종류 이름 (강화 창·안내 문구)
ItemData.enhanceNouns = { weapon = "무기", armor = "방어구", accessory = "장신구" }

-- 장신구 강화로 늘어나는 최대 HP, 공격
function ItemData.accessoryEnhanceBonus(def, level)
	local rule = def and ItemData.enhance.accessory[def.slot]
	level = level or 0
	if not rule then
		return 0, 0
	end
	return level * (rule.hp or 0), rule.dmgEvery and math.floor(level / rule.dmgEvery) or 0
end

-- 강화로 늘어나는 (방어, 최대 HP, 공격): 방어구·장신구 공용 (무기 피해는 damagePerLevel)
function ItemData.enhanceBonus(def, level)
	local t = ItemData.enhanceTarget(def)
	if t == "armor" then
		local d, h = ItemData.armorEnhanceBonus(def, level)
		return d, h, 0
	elseif t == "accessory" then
		local h, dmg = ItemData.accessoryEnhanceBonus(def, level)
		return 0, h, dmg
	end
	return 0, 0, 0
end

-- 무기 강화 단계별 빛 (서버 외형과 강화 창이 같이 쓴다). 낮은 단계부터 차례로.
--   tier: 0 없음 · 1 은빛 반짝임 · 2 푸른 기운 · 3 보랏빛 불꽃 · 4 붉은 화염 · 5 황금 투기(몸 주위 오라)
ItemData.weaponGlow = {
	{ from = 3, name = "은빛", color = Color3.fromRGB(225, 232, 245) },
	{ from = 5, name = "청광", color = Color3.fromRGB(110, 180, 255) },
	{ from = 7, name = "자염", color = Color3.fromRGB(185, 110, 255) },
	{ from = 8, name = "적염", color = Color3.fromRGB(255, 96, 60) },
	{ from = 9, name = "뇌광", color = Color3.fromRGB(150, 220, 255) },
	{ from = 10, name = "금강투기", color = Color3.fromRGB(255, 205, 90) },
	{ from = 11, name = "천마혈광", color = Color3.fromRGB(255, 40, 70) },
}
function ItemData.weaponGlowTier(level)
	local tier = 0
	for i, g in ipairs(ItemData.weaponGlow) do
		if (level or 0) >= g.from then
			tier = i
		end
	end
	return tier, ItemData.weaponGlow[tier]
end

-- 방어구 강화로 늘어나는 방어력·최대 HP
function ItemData.armorEnhanceBonus(def, level)
	local cfg = ItemData.enhance
	local k = (def and def.slot == "armor") and cfg.bodyArmorMult or 1
	level = level or 0
	return level * cfg.defPerLevel * k, level * cfg.hpPerLevel * k
end

-- 방어력 → 받는 피해 감소 비율
function ItemData.armorReduction(def)
	return math.min(ItemData.armorMaxReduction, def / (def + ItemData.armorDefScale))
end

-- 강화 성공 확률 (현재 강화 수치 level에서 +1 할 때). 서버 판정과 강화 창 표시가 같이 쓴다.
function ItemData.enhanceChance(level)
	local cfg = ItemData.enhance
	if level < cfg.safeLevel then
		return 1
	end
	return cfg.chance[level] or 0
end

-- 강화 수수료 (금전): 강화부적을 쓸 때마다 아이템 값에 비례해서 낸다 (2026-12-30, 만렙 금전이 남아돌아 소모처로)
--   +0~+5: 값의 10% · +6→7 50% · +7→8 80% · +8→9 120% · +9→10 200% · +10→11 300% (최소 10)
ItemData.enhanceFeeRate = { [6] = 0.5, [7] = 0.8, [8] = 1.2, [9] = 2, [10] = 3 }
function ItemData.enhanceFee(def, level)
	local rate = ItemData.enhanceFeeRate[level] or 0.1
	return math.max(10, math.floor((def and def.price or 500) * rate / 10 + 0.5) * 10)
end

-- 강화부적 한 장의 결과표 (서버 판정과 강화 창 표시가 같이 쓴다): { { to = 결과 수치, p = 확률 } ... }, 소실 확률
--   일반: 성공하면 +1. 축복받은 (리니지 클래식): 안전 수치(+6) 아래에서는 반드시 성공하고 +1~+3 가운데 하나 (안전 수치+1까지),
--   안전 수치부터는 성공 확률은 일반과 같고 성공하면 +1 또는 +2 반반 (최대 수치까지). 안전 수치부터 실패하면 소실
function ItemData.enhanceOutcomes(level, blessed)
	local cfg = ItemData.enhance
	local out = {}
	if not blessed then
		local p = ItemData.enhanceChance(level)
		table.insert(out, { to = level + 1, p = p })
		return out, level >= cfg.safeLevel and (1 - p) or 0
	end
	if level < cfg.safeLevel then
		local top = math.min(level + 3, cfg.safeLevel + 1, cfg.maxLevel)
		local n = top - level
		for to = level + 1, top do
			table.insert(out, { to = to, p = 1 / n })
		end
		return out, 0
	end
	local p = cfg.chance[level] or 0
	if level + 2 <= cfg.maxLevel then
		table.insert(out, { to = level + 1, p = p / 2 })
		table.insert(out, { to = level + 2, p = p / 2 })
	else
		table.insert(out, { to = level + 1, p = p })
	end
	return out, 1 - p
end

-- 탈것 이름(MountLooks 스킨) → 탔을 때 더 붙는 이동 속도 (GameServer 이동 속도 계산)
-- 탈것 외형 변경권 (기간제, 보따리에서만 나온다): 쓰면 그 날수만큼 타는 탈것의 모습이 바뀐다 (빠르기는 그대로, Mounts)
--   같은 외형을 또 쓰면 기간이 늘어난다. id: mountskin_<외형>_<날수>
ItemData.mountSkins = {
	{ "redhare", "적토마", "🐎" },
	{ "jadedeer", "옥록", "🦌" },
	{ "goldtiger", "금호", "🐅" },
	{ "azureqilin", "청린", "🐉" },
}
ItemData.mountSkinName = {}
for _, e in ipairs(ItemData.mountSkins) do
	ItemData.mountSkinName[e[1]] = e[2]
	for _, days in ipairs({ 3, 7, 30 }) do
		ItemData.items["mountskin_" .. e[1] .. "_" .. days] = {
			name = string.format("탈것 외형: %s (%d일)", e[2], days), type = "mountskin", stackable = true,
			skin = e[1], days = days, rare = days >= 7, icon = e[3], color = Color3.fromRGB(200, 170, 230),
			desc = string.format("쓰면 %d일 동안 타는 탈것이 %s 모습이 된다 (빠르기는 그대로) · 같은 외형은 기간이 늘어난다", days, e[2]),
		}
	end
end

function ItemData.mountSpeed(skin)
	for _, def in pairs(ItemData.items) do
		if def.type == "mount" and def.mount == skin then
			return def.speed or 16
		end
	end
	return 16
end

-- 무기 3D 모델 색 바꾸기 (같은 모델을 쓰는 상위 무기: def.tint). 빛나는(Neon) 부분은 그 색으로, 나머지는 반쯤 섞는다
function ItemData.tintModel(model, def)
	local t = def and def.tint
	if not t or not model then
		return
	end
	for _, p in ipairs(model:GetDescendants()) do
		if p:IsA("BasePart") then
			if p.Material == Enum.Material.Neon then
				p.Color = t
			else
				p.Color = p.Color:Lerp(t, 0.55)
			end
		end
	end
end

-- 손에 든 무기 크기 (2026-12-28): 무기 모델은 예전 큰 몸에 맞춰 만들어져 캐릭터 키보다 길었다.
--   종류별로 캐릭터 키에 대한 길이 비율을 정하고, 모델이 그보다 길면 줄인다 (아이콘·미리보기는 그대로)
local WEAPON_REACH = { forward = 0.62, up = 1.05, bow = 0.8, chest = 0.7, fan = 0.32 }
local weaponLen = {}
local BODY_Y = { "Head", "UpperTorso", "LowerTorso", "RightUpperLeg", "RightLowerLeg", "RightFoot" }

-- 캐릭터 키 (머리~발, 부위 세로 길이의 합. R6·부위 없음은 5)
function ItemData.bodyHeight(character)
	local h = 0
	for _, n in ipairs(BODY_Y) do
		local p = character:FindFirstChild(n)
		if not p then
			return 5
		end
		h += p.Size.Y
	end
	return h
end

-- 복제한 무기 모델을 캐릭터에 맞게 줄인다 (template: WeaponModels의 원본, 길이를 한 번만 잰다)
function ItemData.fitWeapon(model, template, def, character)
	local len = weaponLen[template]
	if not len then
		local _, size = template:GetBoundingBox()
		len = math.max(size.X, size.Y, size.Z)
		weaponLen[template] = len
	end
	local want = (WEAPON_REACH[def.hold or "forward"] or 0.62) * ItemData.bodyHeight(character)
	local k = want / len
	if k < 0.98 then
		model:ScaleTo(model:GetScale() * k)
	end
end

return ItemData
