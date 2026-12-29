-- ModuleScript | 위치: ReplicatedStorage > WorldMap
-- 필드 월드 설계도: 오악, 구파일방, 오대세가, 강, 사냥터, 순간이동 도착 지점
-- 좌표: 낙양 = (0, 0, 0). -Z = 북쪽, +X = 동쪽. 지면 높이 = 0. (1 칸 ≈ 600 스터드)
-- 지형과 건물은 Studio에서 한 번 생성해 저장해 두고, 게임 중에는 순간이동·지역 이름에만 이 데이터를 쓴다.
--
-- 새외(塞外): 진마관 서쪽 x < -1500 분지 — 서역 사막과 천산 마교 총단, 그 남쪽 흑사곡 (tools/_Saewoe.lua)
-- 추후 확장 자리 (비워 둠): 새외 북방 z < -900, 새외 남방 z > 1500

local WorldMap = {}

-- 문파·세가 본거지 크기 배율 (본거지 모델은 _Terrace.scaleAll로 이 배율에 맞춘다)
WorldMap.HQ_SCALE = 2.6 -- 2 → 2.6 (본거지가 캐릭터에 비해 작았다)

WorldMap.bounds = { minX = -2500, maxX = 1500, minZ = -900, maxZ = 1500 }
-- 원래 중원 지도 서쪽 끝 (이 서쪽은 새외 분지와 그 둘레 산)
WorldMap.centralMinX = -1500
-- 새외 분지: 진마관에서 서쪽으로 열린 평지. 둘레는 천산 산줄기가 막는다.
WorldMap.saewoe = { minX = -2380, maxX = -1500, minZ = -660, maxZ = 260 }

-- kind: "sect"(구파일방) / "clan"(오대세가) / "mountain"(오악 명소·사냥터) / "town"(낙양)
--       "frontier"(새외 사냥터) / "demon"(마교)
-- pos      : 마을(산문·장원)의 위치. 순간이동 주문서 도착 지점도 이 앞이다 (noStation = 도착 지점 없음).
-- mountain : { at = 산 중심, height = 높이, radius = 반경, snow = 눈 덮인 정상 }
-- color    : 문파·세가 색 (깃발·기둥)
-- hq       : 본거지(별도 맵) 입장 지점이 있는 곳. placeId는 본거지 맵을 만들면 채운다.
-- terrace  : 산 중턱 본거지 대지 높이. pos는 산 아래 산문(山門)이 되고, 돌계단을 올라 대지 위 본거지로 간다 (WorldMap.terrace)
-- hunt     : 사냥터 { at = 위치, monsters = { 몬스터id, ... } } (몬스터 하나당 스폰 1곳)
-- via      : 낙양에서 오는 길이 산을 피해 거치는 지점 (없으면 직선)
WorldMap.regions = {
	-- 중원
	{
		id = "luoyang", name = "낙양", kind = "town", pos = Vector3.new(0, 0, 0), level = "시작 마을",
		hunt = {
			{ at = Vector3.new(0, 0, -190), monsters = { "wild_dog", "wild_dog", "wild_dog", "bandit" } },
			{ at = Vector3.new(-200, 0, 40), monsters = { "wild_dog", "wild_dog", "bandit", "bandit" } },
			{ at = Vector3.new(210, 0, -60), monsters = { "wild_dog", "bandit", "bandit", "boar" } },
		},
	},
	{
		id = "beggars", name = "개방 총타", kind = "sect", pos = Vector3.new(249, 0, 287), color = Color3.fromRGB(150, 120, 80),
		hq = true, noStation = true, level = "낙양 성 밖",
	},
	{
		id = "shaolin", name = "소림사", kind = "sect", pos = Vector3.new(420, 0, 30), color = Color3.fromRGB(230, 170, 60),
		mountain = { at = Vector3.new(795, 0, -22), height = 195, radius = 185, label = "숭산 (중악)" },
		hq = true, terrace = 37, level = "Lv.3~8",
		hunt = { { at = Vector3.new(380, 0, 160), monsters = { "boar", "boar", "bandit", "bandit" } } },
	},
	{
		id = "huashan", name = "화산파", kind = "sect", pos = Vector3.new(-430, 0, -30), color = Color3.fromRGB(120, 60, 140),
		mountain = { at = Vector3.new(-833, 0, -83), height = 276, radius = 251, sharp = true, label = "화산 (서악)" },
		hq = true, terrace = 53, level = "Lv.5~10",
		hunt = { { at = Vector3.new(-380, 0, -200), monsters = { "wolf", "wolf", "bandit", "bandit" } } },
	},
	{
		id = "zhongnan", name = "종남파", kind = "sect", pos = Vector3.new(-760, 0, 230), color = Color3.fromRGB(60, 110, 70),
		mountain = { at = Vector3.new(-1116, 0, 104), height = 172, radius = 209 },
		hq = true, terrace = 34, level = "Lv.8~13",
		hunt = { { at = Vector3.new(-620, 0, 330), monsters = { "wolf", "bandit_chief", "wolf", "bandit_chief" } } },
	},
	{
		id = "taishan", name = "태산 (동악)", kind = "mountain", pos = Vector3.new(1020, 0, -60), via = { Vector3.new(640, 0, -230) },
		mountain = { at = Vector3.new(1240, 0, -80), height = 220, radius = 200 },
		level = "Lv.14~20",
		hunt = {
			{ at = Vector3.new(1060, 0, -230), monsters = { "bear", "tiger", "bear", "tiger" } },
			{ at = Vector3.new(1150, 0, -360), monsters = { "tiger", "bear", "tiger", "tiger" } }, -- 범 굴 (의뢰 "산군" 6마리)
		},
	},
	-- 북쪽
	{
		id = "hengshan_n", name = "항산 (북악)", kind = "mountain", pos = Vector3.new(0, 0, -470),
		mountain = { at = Vector3.new(0, 0, -700), height = 200, radius = 190, snow = true },
		level = "Lv.10~16",
		hunt = { { at = Vector3.new(-170, 0, -480), monsters = { "wolf", "bear", "wolf", "bear" } } },
	},
	{
		id = "peng", name = "하북팽가", kind = "clan", pos = Vector3.new(620, 0, -560), color = Color3.fromRGB(150, 40, 40),
		hq = true, level = "Lv.12~18",
		hunt = { { at = Vector3.new(800, 0, -430), monsters = { "mounted_bandit", "mounted_bandit", "bandit_chief", "bandit_chief" } } },
	},
	{
		id = "kongtong", name = "공동파", kind = "sect", pos = Vector3.new(-560, 0, -480), color = Color3.fromRGB(160, 110, 50),
		mountain = { at = Vector3.new(-692, 0, -845), height = 207, radius = 237, desert = true },
		hq = true, terrace = 40, level = "Lv.14~20",
		hunt = { { at = Vector3.new(-330, 0, -530), monsters = { "scorpion", "scorpion", "scorpion", "mounted_bandit" } } },
	},
	{
		id = "kunlun", name = "곤륜파", kind = "sect", pos = Vector3.new(-1130, 0, -420), color = Color3.fromRGB(70, 120, 190),
		mountain = { at = Vector3.new(-1346, 0, -784), height = 322, radius = 336, snow = true },
		hq = true, terrace = 60, level = "Lv.22~30",
		hunt = { { at = Vector3.new(-1000, 0, -300), monsters = { "tiger", "bear", "tiger", "tiger" } } },
	},
	-- 남쪽
	{
		id = "wudang", name = "무당파", kind = "sect", pos = Vector3.new(0, 0, 430), color = Color3.fromRGB(70, 90, 120),
		mountain = { at = Vector3.new(0, 0, 821), height = 241, radius = 190 },
		hq = true, terrace = 46, level = "Lv.5~10",
		hunt = { { at = Vector3.new(170, 0, 400), monsters = { "boar", "boar", "monkey", "monkey" } } },
	},
	{
		id = "zhuge", name = "제갈세가", kind = "clan", pos = Vector3.new(520, 0, 560), color = Color3.fromRGB(60, 130, 120),
		hq = true, level = "Lv.10~15",
		hunt = { { at = Vector3.new(700, 0, 430), monsters = { "bandit", "bandit_chief", "bandit_chief", "bandit" } } },
	},
	{
		id = "namgung", name = "남궁세가", kind = "clan", pos = Vector3.new(1120, 0, 520), color = Color3.fromRGB(40, 70, 150),
		hq = true, level = "Lv.14~20",
		hunt = { { at = Vector3.new(1000, 0, 330), monsters = { "bear", "bandit_chief", "bear", "bandit_chief" } } },
	},
	{
		id = "emei", name = "아미파", kind = "sect", pos = Vector3.new(-560, 0, 640), color = Color3.fromRGB(200, 90, 130),
		mountain = { at = Vector3.new(-837, 0, 917), height = 253, radius = 175 },
		hq = true, terrace = 48, level = "Lv.10~16",
		hunt = { { at = Vector3.new(-420, 0, 760), monsters = { "snake", "monkey", "snake", "snake" } } },
	},
	{
		id = "qingcheng", name = "청성파", kind = "sect", pos = Vector3.new(-930, 0, 460), color = Color3.fromRGB(70, 150, 100),
		mountain = { at = Vector3.new(-1293, 0, 363), height = 161, radius = 196 },
		hq = true, terrace = 34, level = "Lv.12~18",
		hunt = { { at = Vector3.new(-912, 0, 570), monsters = { "snake", "poison_toad", "monkey", "poison_toad" } } },
	},
	{
		id = "tang", name = "사천당가", kind = "clan", pos = Vector3.new(-1180, 0, 780), color = Color3.fromRGB(60, 100, 60),
		hq = true, level = "Lv.16~22",
		hunt = {
			{ at = Vector3.new(-1050, 0, 940), monsters = { "poison_spider", "poison_toad", "centipede", "poison_spider" } },
			{ at = Vector3.new(-980, 0, 1060), monsters = { "poison_spider", "centipede", "poison_spider", "centipede" } }, -- 독충 바위밭 (의뢰 "독 재료" 독거미 12마리)
		},
	},
	{
		id = "diancang", name = "점창파", kind = "sect", pos = Vector3.new(-1060, 0, 1180), color = Color3.fromRGB(110, 160, 200), via = { Vector3.new(-300, 0, 860) },
		mountain = { at = Vector3.new(-1372, 0, 1410), height = 207, radius = 237 },
		hq = true, terrace = 40, level = "Lv.20~28",
		hunt = { { at = Vector3.new(-860, 0, 1260), monsters = { "tiger", "centipede", "tiger", "centipede" } } },
	},
	{
		id = "hengshan_s", name = "형산 (남악)", kind = "mountain", pos = Vector3.new(0, 0, 1100), via = { Vector3.new(240, 0, 640) },
		mountain = { at = Vector3.new(0, 0, 1310), height = 190, radius = 180 },
		level = "Lv.18~25",
		hunt = { { at = Vector3.new(190, 0, 1150), monsters = { "jiangshi", "jiangshi", "tiger", "jiangshi" } } },
	},
	{
		id = "murong", name = "모용세가", kind = "clan", pos = Vector3.new(1080, 0, 1150), color = Color3.fromRGB(170, 60, 160),
		hq = true, level = "Lv.20~28",
		hunt = {
			{ at = Vector3.new(815, 0, 1272), monsters = { "river_pirate", "river_pirate", "river_pirate", "river_pirate" } },
			{ at = Vector3.new(1405, 0, 700), monsters = { "river_pirate", "river_pirate", "river_pirate", "river_pirate", "river_pirate" } }, -- 동해 장강수로채 (tools/_WaterFort)
		},
	},

	-- 새외 (진마관 서쪽)
	{
		id = "xiyu", name = "서역 사막", kind = "frontier", pos = Vector3.new(-1720, 0, 20), color = Color3.fromRGB(210, 170, 100),
		via = { Vector3.new(-1400, 0, -60) }, level = "Lv.20~26",
		hunt = {
			{ at = Vector3.new(-1830, 0, -170), monsters = { "sand_bandit", "sand_bandit", "sand_bandit", "blood_wolf" } },
			-- (2026-12-29: 혈랑 무리는 흑사곡 혈랑곡으로 옮기고 이 자리는 마적 위주로, 흑사곡 협곡 입구를 비켜 동쪽으로)
			{ at = Vector3.new(-1800, 0, 175), monsters = { "sand_bandit", "blood_wolf", "sand_bandit", "sand_bandit" } },
		},
	},
	{
		id = "mogyo", name = "천마신교 총단", kind = "demon", pos = Vector3.new(-2170, 0, -250), color = Color3.fromRGB(150, 24, 30),
		via = { Vector3.new(-1400, 0, -60), Vector3.new(-1720, 0, 20) },
		mountain = { at = Vector3.new(-2330, 0, -560), height = 300, radius = 230, snow = true, label = "천산" },
		level = "Lv.24~30",
		hunt = {
			-- (2026-12-29: 사냥터가 몰려 있어 혈지·연병장 몬스터는 흑사곡으로 옮겼다. 혈지·연병장 건물은 그대로)
			-- 외성촌: 총단 북쪽 마교도 마을
			{ at = Vector3.new(-2254, 0, -43), monsters = { "demon_cultist", "demon_assassin", "demon_cultist", "demon_hound", "blood_wolf" } },
			-- 뇌옥(牢獄): 총단 남쪽 산기슭 감옥
			{ at = Vector3.new(-2143, 0, -443), monsters = { "demon_jailer", "demon_jailer", "demon_assassin", "demon_elder" } },
			-- 천마관(天魔關) 요새 (마교 가는 길 한가운데, tools/_Saewoe S.road)
			{ at = Vector3.new(-2026, 0, -103), monsters = { "demon_cultist", "demon_guard", "demon_blade", "demon_cultist", "demon_assassin" } },
		},
	},
	-- 흑사곡(黑沙谷): 새외 분지 남쪽 산줄기 너머 두 번째 분지 (2026-12-29 확장, tools/_Saewoe S.SOUTH / S.southTerrain / S.south)
	--   서역 사막 남쪽 끝(-1905, 225)에서 협곡을 지나 들어간다.
	--   pos = 협곡 안 길 (2026-12-29: 흑사채 북문에 두었더니 순간이동 도착 자리가 요새 몬스터 34 앞이라 내리자마자 맞았다)
	{
		id = "heuksa", name = "흑사곡", kind = "demon", pos = Vector3.new(-1950, 0, 385), color = Color3.fromRGB(120, 30, 36),
		via = { Vector3.new(-1400, 0, -60), Vector3.new(-1720, 0, 20), Vector3.new(-1905, 0, 225) },
		level = "Lv.25~30",
		hunt = {
			-- 흑사채(黑沙寨): 마교 남부 분타 요새
			{ at = Vector3.new(-2110, 0, 645), monsters = { "demon_guard", "demon_blade", "demon_cultist", "demon_guard", "demon_sorcerer" } },
			-- 혈랑곡(血狼谷): 협곡 동쪽 늑대 소굴
			{ at = Vector3.new(-1875, 0, 525), monsters = { "blood_wolf", "blood_wolf", "demon_hound", "blood_wolf", "demon_hound" } },
			-- 마불사(魔佛寺) 폐허: 서쪽 무너진 사원
			{ at = Vector3.new(-2305, 0, 480), monsters = { "demon_assassin", "demon_sorcerer", "demon_cultist", "demon_elder", "demon_hound" } },
		},
	},
}

-- 강: 점들을 이어 흐른다 (폭 width)
WorldMap.rivers = {
	{
		name = "황하", width = 46,
		points = {
			Vector3.new(-1500, 0, -260), Vector3.new(-1000, 0, -200), Vector3.new(-600, 0, -330), Vector3.new(-200, 0, -300),
			Vector3.new(200, 0, -320), Vector3.new(600, 0, -260), Vector3.new(1000, 0, -330), Vector3.new(1500, 0, -280),
		},
	},
	{
		name = "장강", width = 60,
		points = {
			Vector3.new(-1500, 0, 1000), Vector3.new(-1000, 0, 1040), Vector3.new(-600, 0, 960), Vector3.new(-200, 0, 900),
			Vector3.new(300, 0, 920), Vector3.new(700, 0, 1000), Vector3.new(1100, 0, 960), Vector3.new(1500, 0, 1020),
		},
	},
}

-- 호수 (강남 태호)
WorldMap.lakes = {
	{ name = "태호", at = Vector3.new(1260, 0, 1340), radius = 110 },
}

-- 실제 지도를 따른 도시 (옛 옥문관 성읍은 진마관으로 대신해 없앴다) (필드 장식: tools/_Landscape.lua). at은 대략의 자리, 평지를 찾아 그 근처에 짓는다.
-- style: north(화북 회색 벽돌) / south(호광 붉은 기둥) / sichuan(파촉 목조·대숲) / jiangnan(강남 흰 벽·검은 기와) / fort(서역 토성)
WorldMap.towns = {
	{ id = "changan", name = "장안", han = "長安", at = Vector3.new(-600, 0, 110), style = "north", landmark = "bigGoose" },
	{ id = "kaifeng", name = "개봉", han = "開封", at = Vector3.new(560, 0, -170), style = "north", landmark = "ironPagoda" },
	{ id = "beiping", name = "북평", han = "北平", at = Vector3.new(330, 0, -640), style = "north", landmark = "drumTower" },
	{ id = "chengdu", name = "성도", han = "成都", at = Vector3.new(-820, 0, 660), style = "sichuan", landmark = "teahouse" },
	{ id = "wuchang", name = "무창", han = "武昌", at = Vector3.new(330, 0, 810), style = "south", landmark = "yellowCrane" },
	{ id = "suzhou", name = "소주", han = "蘇州", at = Vector3.new(1320, 0, 1170), style = "jiangnan", landmark = "humpBridge" },
}

-- 만리장성: 북쪽 끝을 동서로 가로질러 바다(산해관)에서 끝난다
WorldMap.greatWall = { z = -862, x0 = -1000, label = "만리장성", passX = 330, passName = "거용관", seaName = "산해관" }

-- 진마관: 서역으로 나가는 협곡을 남북으로 막은 대관문 (옛 옥문관 자리 바로 서쪽) (tools/_GreatGate.lua). z0~z1 = 성벽 끝, gateZ = 성문
WorldMap.westGate = { x = -1490, z0 = -448, z1 = 384, gateZ = -40, label = "진마관" }

-- 해안선: z(남북)에 따른 바다 시작 x. 북쪽은 발해만, 가운데는 산동 반도(바다 없음), 남쪽은 동해.
WorldMap.coast = {
	{ -940, 1330 }, { -820, 1290 }, { -720, 1180 }, { -620, 1080 }, { -520, 1060 }, { -430, 1130 },
	{ -360, 1270 }, { -300, 1420 }, { -250, 1520 }, { -200, 1640 }, { 150, 1640 }, { 230, 1490 },
	{ 400, 1440 }, { 700, 1460 }, { 900, 1430 }, { 1050, 1420 }, { 1250, 1450 }, { 1560, 1470 },
}
WorldMap.seas = {
	{ name = "발해", at = Vector3.new(1300, 0, -600) },
	{ name = "동해", at = Vector3.new(1660, 0, 380) }, -- 바닷가 장강수로채(1385, 720) 이름표와 겹치지 않게
}
function WorldMap.coastX(z)
	local c = WorldMap.coast
	if z <= c[1][1] then
		return c[1][2]
	end
	for i = 1, #c - 1 do
		local a, b = c[i], c[i + 1]
		if z <= b[1] then
			local t = (z - a[1]) / (b[1] - a[1])
			return a[2] + (b[2] - a[2]) * t
		end
	end
	return c[#c][2]
end

WorldMap.byId = {}
for _, r in ipairs(WorldMap.regions) do
	WorldMap.byId[r.id] = r
end

-- 산 중턱 본거지 배치: 산문(pos) → 돌계단(stairLen) → 앞마당 → 대지(높이 E) 위 본거지
-- gate: 산문 기준 프레임 (앞 -Z = 산 바깥쪽, +Z = 산 쪽) / hq: 본거지 기준 프레임 (본거지 앞 -Z = 산문 쪽)
-- rect: gate 프레임 기준 평평한 대지 범위 (x0, x1, z0, z1)
function WorldMap.terrace(region)
	local E = region.terrace
	local m = region.mountain
	if not E or not m then
		return nil
	end
	local k = WorldMap.HQ_SCALE
	local u = Vector3.new(m.at.X - region.pos.X, 0, m.at.Z - region.pos.Z).Unit
	local gate = CFrame.lookAt(region.pos, region.pos - u)
	local stairLen = E * 1.3
	return {
		E = E,
		stairLen = stairLen,
		gate = gate,
		hq = gate * CFrame.new(0, E, stairLen + 70 * k),
		rect = { -66 * k, 68 * k, stairLen - 4, stairLen + 156 * k },
	}
end

-- 순간이동 주문서 도착 지점: 마을·산문 앞 (낙양 쪽으로 40 스터드), 낙양은 시작 광장 서쪽
function WorldMap.stationPos(region)
	if region.id == "luoyang" then
		return Vector3.new(-45, 0, -20) -- 시작 광장 서쪽 (연무장 문을 피해서)
	end
	local toTown = -region.pos
	toTown = Vector3.new(toTown.X, 0, toTown.Z)
	if toTown.Magnitude < 1 then
		return region.pos
	end
	-- 평지 본거지는 크기(HQ_SCALE)만큼 커진 정문(패방) 앞에 역참을 둔다. 산문파는 산문 앞.
	local dist = (region.hq and not region.terrace) and (40 + 85 * (WorldMap.HQ_SCALE - 1)) or 40
	return region.pos + toTown.Unit * dist
end

return WorldMap
