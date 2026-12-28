-- ModuleScript | 위치: ReplicatedStorage > NpcLooks (서버 NPC와 클라이언트 마을 사람이 함께 쓴다)
-- 마을 NPC와 본거지 장문인의 외형. 고정(Anchored) 파트로 사람 모양을 조립한다.
-- 로블록스 아바타처럼 블록 몸통(2×2×1)·블록 팔다리(1×2×1)·둥근 로블록스 머리 + 기본 얼굴로 만들고,
-- 옷 색·깃·띠·도포 자락·머리카락·관·수염·소품으로 직업마다 차림을 다르게 한다.
--   M.build(model, base, style, pose) → torso, head
--     base : 발바닥 가운데, -Z가 앞
--     pose : "stand"(서기) | "sit"(방석 위 정좌)
--   M.STYLES[id] : NPC id(또는 장문인 "master_<문파>")별 차림새

local M = {}
local Faces = require(script.Parent:WaitForChild("Faces"))

local Mat = Enum.Material
local FAB, SM, METAL, WOOD, LEATHER = Mat.Fabric, Mat.SmoothPlastic, Mat.Metal, Mat.Wood, Mat.Leather
local CYLROT = CFrame.Angles(0, 0, math.rad(90))
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local function shade(c, k)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
local BLACK = rgb(24, 20, 18)
local WHITE = rgb(240, 236, 228)
local GOLD = rgb(214, 170, 70)
local RED = rgb(190, 40, 34)

---------------------------------------------------------------------
-- 차림새
---------------------------------------------------------------------
-- skin, robe, trim, inner(속옷 깃), sash, pants, boots, hair, hairStyle("topknot"|"bun"|"twinbun"|"bald"|"long"|"messy"),
-- hat("scholar"|"taoist"|"straw"|"band"|"nun"|"noble"), hatColor, beard("long"|"goatee"|"full"), beardColor,
-- female, old, burly, apron, vest, kasaya, patches, bareArms, prop, back(등에 멘 것: "sword"|"bundle"),
-- brows("stern"|"kind"|"bold"), browColor, mask(복면 색)
local SKIN = rgb(234, 198, 160)
M.STYLES = {
	merchant = { robe = rgb(150, 96, 50), trim = rgb(214, 170, 70), sash = rgb(90, 50, 30), hair = rgb(200, 200, 196), hairStyle = "topknot", hat = "scholar", hatColor = rgb(40, 34, 30), beard = "goatee", beardColor = rgb(226, 226, 222), old = true, prop = "abacus" },
	smith = { robe = rgb(90, 70, 56), trim = rgb(60, 44, 34), sash = rgb(40, 30, 24), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(170, 50, 36), beard = "full", beardColor = rgb(40, 30, 24), burly = true, bareArms = true, apron = rgb(110, 76, 46), prop = "hammer", skin = rgb(206, 156, 116) },
	healer = { robe = rgb(238, 238, 244), trim = rgb(120, 190, 150), sash = rgb(120, 190, 150), inner = rgb(200, 230, 210), hair = BLACK, hairStyle = "twinbun", female = true, prop = "herbs" },
	armorer = { robe = rgb(120, 90, 60), trim = rgb(70, 50, 34), sash = rgb(60, 44, 30), hair = rgb(50, 40, 34), hairStyle = "topknot", hat = "band", hatColor = rgb(60, 60, 70), beard = "goatee", beardColor = rgb(50, 40, 34), vest = rgb(84, 70, 60), prop = "shield", burly = true },
	innkeeper = { robe = rgb(196, 70, 60), trim = rgb(240, 200, 120), sash = rgb(240, 200, 120), inner = rgb(250, 230, 220), hair = BLACK, hairStyle = "bun", female = true, apron = rgb(244, 238, 226), prop = "jug" },
	-- 길가 객잔: 주인(남·여)과 잡화 상인 (WorldConfig 길가 객잔 NPC의 style)
	inn_host = { robe = rgb(150, 90, 56), trim = rgb(230, 200, 140), sash = rgb(90, 50, 30), inner = rgb(240, 230, 210), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(60, 40, 30), beard = "goatee", beardColor = BLACK, apron = rgb(240, 234, 220), prop = "jug" },
	inn_hostess = { robe = rgb(180, 110, 140), trim = rgb(240, 210, 150), sash = rgb(240, 210, 150), inner = rgb(250, 236, 228), hair = BLACK, hairStyle = "bun", female = true, apron = rgb(244, 238, 226), prop = "jug" },
	peddler = { robe = rgb(96, 110, 130), trim = rgb(200, 180, 130), sash = rgb(140, 70, 40), hair = rgb(50, 40, 34), hairStyle = "topknot", hat = "straw", prop = "abacus", back = "bundle", skin = rgb(204, 160, 120) },
	trainer = { robe = rgb(40, 40, 48), trim = rgb(200, 60, 50), sash = rgb(200, 60, 50), pants = rgb(30, 30, 36), hair = BLACK, hairStyle = "topknot", beard = "full", beardColor = BLACK, burly = true, prop = "staff" },
	wanderer = { robe = rgb(150, 124, 92), trim = rgb(110, 80, 50), sash = rgb(120, 50, 40), hair = rgb(60, 50, 40), hairStyle = "topknot", hat = "straw", beard = "goatee", beardColor = rgb(80, 66, 50), prop = "herbs", back = "bundle", skin = rgb(196, 150, 110) },
	guide = { robe = rgb(70, 130, 190), trim = rgb(230, 220, 190), sash = rgb(40, 70, 110), hair = BLACK, hairStyle = "topknot", hat = "straw", prop = "scroll", back = "bundle" },

	master_shaolin = { robe = rgb(226, 150, 50), trim = rgb(150, 40, 30), sash = rgb(150, 40, 30), hairStyle = "bald", beard = "long", beardColor = WHITE, old = true, kasaya = rgb(170, 40, 30), prop = "beads" },
	master_emei = { robe = rgb(150, 150, 162), trim = rgb(90, 90, 104), sash = rgb(90, 90, 104), inner = WHITE, hat = "nun", hatColor = rgb(110, 110, 124), female = true, prop = "beads" },
	master_wudang = { robe = rgb(64, 84, 120), trim = WHITE, sash = rgb(30, 36, 50), inner = WHITE, hair = rgb(200, 200, 200), hairStyle = "topknot", hat = "taoist", beard = "long", beardColor = rgb(220, 220, 220), old = true, prop = "whisk", back = "sword" },
	master_huashan = { robe = rgb(236, 232, 240), trim = rgb(170, 60, 110), sash = rgb(170, 60, 110), hair = rgb(60, 56, 60), hairStyle = "topknot", hat = "taoist", beard = "goatee", beardColor = rgb(60, 56, 60), prop = "plumsword" },
	master_kunlun = { robe = rgb(240, 244, 250), trim = rgb(110, 150, 200), sash = rgb(110, 150, 200), hair = rgb(230, 230, 236), hairStyle = "long", hat = "taoist", beard = "long", beardColor = rgb(236, 236, 240), old = true, back = "sword" },
	master_kongtong = { robe = rgb(140, 100, 60), trim = rgb(70, 50, 30), sash = rgb(70, 50, 30), hair = rgb(80, 70, 60), hairStyle = "topknot", hat = "taoist", beard = "full", beardColor = rgb(80, 70, 60), burly = true },
	master_diancang = { robe = rgb(150, 196, 226), trim = WHITE, sash = rgb(60, 100, 140), hair = BLACK, hairStyle = "topknot", beard = "goatee", beardColor = BLACK, back = "sword" },
	master_qingcheng = { robe = rgb(70, 120, 80), trim = rgb(220, 230, 200), sash = rgb(40, 70, 46), hair = rgb(160, 160, 160), hairStyle = "topknot", hat = "taoist", beard = "long", beardColor = rgb(200, 200, 200), old = true, prop = "whisk" },
	master_zhongnan = { robe = rgb(50, 60, 90), trim = WHITE, sash = WHITE, hair = rgb(120, 120, 120), hairStyle = "topknot", hat = "taoist", beard = "long", beardColor = rgb(180, 180, 180), prop = "scroll" },
	master_beggars = { robe = rgb(130, 110, 80), trim = rgb(90, 74, 54), sash = rgb(70, 110, 60), hair = rgb(90, 80, 70), hairStyle = "messy", beard = "full", beardColor = rgb(110, 100, 90), patches = true, prop = "dogstaff", back = "gourd" },
	master_namgung = { robe = rgb(40, 80, 150), trim = GOLD, sash = GOLD, inner = WHITE, hair = BLACK, hairStyle = "topknot", hat = "noble", hatColor = BLACK, beard = "goatee", beardColor = BLACK, back = "sword" },
	master_zhuge = { robe = rgb(240, 240, 236), trim = rgb(60, 60, 70), sash = rgb(60, 60, 70), hair = BLACK, hairStyle = "topknot", hat = "scholar", hatColor = rgb(40, 40, 50), beard = "goatee", beardColor = BLACK, prop = "featherfan" },
	master_peng = { robe = rgb(130, 34, 30), trim = rgb(40, 30, 26), sash = rgb(40, 30, 26), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(40, 30, 26), beard = "full", beardColor = BLACK, burly = true, prop = "saber" },
	master_tang = { robe = rgb(30, 50, 40), trim = rgb(120, 200, 120), sash = rgb(120, 200, 120), hair = BLACK, hairStyle = "topknot", hat = "noble", hatColor = BLACK, beard = "goatee", beardColor = BLACK, gloves = rgb(20, 30, 24) },
	master_murong = { robe = rgb(196, 180, 220), trim = rgb(90, 70, 130), sash = rgb(90, 70, 130), inner = WHITE, hair = BLACK, hairStyle = "long", hat = "noble", hatColor = rgb(90, 70, 130), prop = "fan" },
}

-- 본거지 문파 제자 (각 문파 둘: _1 지객 · _2 수련). 같은 문파라도 맡은 일과 성격에 따라 차림이 다르다
local D = {
	-- 소림: 웃는 얼굴의 지객승 / 덩치 큰 막내 나한
	disciple_shaolin_1 = { robe = rgb(214, 160, 90), trim = rgb(130, 50, 34), sash = rgb(130, 50, 34), hairStyle = "bald", kasaya = rgb(150, 50, 36), prop = "beads", brows = "kind" },
	disciple_shaolin_2 = { robe = rgb(230, 140, 40), trim = rgb(90, 40, 26), sash = rgb(90, 40, 26), hairStyle = "bald", burly = true, bareArms = true, vest = rgb(200, 110, 30), prop = "staff", brows = "bold", browColor = rgb(60, 40, 30) },
	-- 무당: 단정한 도동 / 검을 멘 삼대제자
	disciple_wudang_1 = { robe = rgb(90, 110, 150), trim = WHITE, sash = rgb(40, 48, 66), inner = WHITE, hair = BLACK, hairStyle = "topknot", hat = "taoist", prop = "whisk", brows = "kind" },
	disciple_wudang_2 = { robe = rgb(236, 238, 244), trim = rgb(64, 84, 120), sash = rgb(64, 84, 120), hair = BLACK, hairStyle = "long", back = "sword", brows = "stern" },
	-- 화산: 매화 머리띠의 남검수 / 쌍상투 여검수
	disciple_huashan_1 = { robe = rgb(244, 240, 246), trim = rgb(176, 50, 110), sash = rgb(176, 50, 110), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(200, 70, 130), back = "sword", brows = "stern" },
	disciple_huashan_2 = { robe = rgb(250, 214, 230), trim = rgb(170, 60, 110), sash = rgb(240, 240, 246), inner = WHITE, hair = BLACK, hairStyle = "twinbun", female = true, prop = "plumsword", brows = "kind" },
	-- 아미: 두건 쓴 비구니 / 속가 여제자 (검을 멘)
	disciple_emei_1 = { robe = rgb(168, 168, 180), trim = rgb(100, 100, 114), sash = rgb(100, 100, 114), inner = WHITE, hat = "nun", hatColor = rgb(124, 124, 138), female = true, prop = "beads", brows = "kind" },
	disciple_emei_2 = { robe = rgb(214, 196, 232), trim = rgb(120, 96, 150), sash = rgb(120, 96, 150), inner = WHITE, hair = BLACK, hairStyle = "bun", female = true, back = "sword", brows = "stern" },
	-- 곤륜: 설산 문지기 (삿갓·덩치) / 긴 머리의 신법 수련생
	disciple_kunlun_1 = { robe = rgb(226, 234, 244), trim = rgb(90, 130, 180), sash = rgb(90, 130, 180), vest = rgb(200, 196, 186), hair = BLACK, hairStyle = "topknot", hat = "straw", burly = true, back = "sword", brows = "bold" },
	disciple_kunlun_2 = { robe = rgb(190, 214, 240), trim = WHITE, sash = rgb(110, 150, 200), hair = BLACK, hairStyle = "long", prop = "fan", brows = "kind" },
	-- 공동: 웃통 벗은 권사 / 구결을 외는 서생
	disciple_kongtong_1 = { robe = rgb(150, 104, 60), trim = rgb(70, 50, 30), sash = rgb(200, 60, 40), pants = rgb(90, 66, 44), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(200, 60, 40), burly = true, bareArms = true, brows = "bold", skin = rgb(214, 166, 120) },
	disciple_kongtong_2 = { robe = rgb(196, 160, 100), trim = rgb(110, 80, 46), sash = rgb(110, 80, 46), hair = BLACK, hairStyle = "topknot", hat = "scholar", hatColor = rgb(70, 50, 30), prop = "scroll", brows = "kind" },
	-- 점창: 삿갓 쓴 쾌검수 / 등짐 진 한량
	disciple_diancang_1 = { robe = rgb(140, 190, 224), trim = WHITE, sash = rgb(50, 90, 130), hair = BLACK, hairStyle = "topknot", hat = "straw", back = "sword", brows = "stern" },
	disciple_diancang_2 = { robe = rgb(230, 236, 240), trim = rgb(60, 100, 140), sash = rgb(60, 100, 140), hair = BLACK, hairStyle = "messy", back = "bundle", prop = "jug", brows = "kind" },
	-- 청성: 지객 도사 / 대숲의 여검수
	disciple_qingcheng_1 = { robe = rgb(80, 130, 90), trim = rgb(220, 230, 200), sash = rgb(40, 70, 46), hair = BLACK, hairStyle = "topknot", hat = "taoist", prop = "whisk", brows = "kind" },
	disciple_qingcheng_2 = { robe = rgb(170, 210, 160), trim = rgb(50, 90, 56), sash = rgb(50, 90, 56), inner = WHITE, hair = BLACK, hairStyle = "bun", female = true, back = "sword", brows = "stern" },
	-- 종남: 두루마리 든 지객 / 머리띠 묶은 수련생
	disciple_zhongnan_1 = { robe = rgb(60, 72, 104), trim = WHITE, sash = WHITE, hair = BLACK, hairStyle = "topknot", hat = "taoist", prop = "scroll", brows = "kind" },
	disciple_zhongnan_2 = { robe = rgb(90, 100, 130), trim = rgb(220, 220, 230), sash = rgb(30, 36, 56), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(30, 36, 56), back = "sword", brows = "stern" },
	-- 개방: 술병 든 오결 제자 / 꼬마 여거지
	disciple_beggars_1 = { robe = rgb(140, 116, 84), trim = rgb(90, 74, 54), sash = rgb(70, 110, 60), hair = rgb(60, 50, 40), hairStyle = "messy", beard = "goatee", beardColor = rgb(60, 50, 40), patches = true, prop = "jug", back = "gourd", brows = "bold" },
	disciple_beggars_2 = { robe = rgb(160, 134, 96), trim = rgb(100, 80, 58), sash = rgb(200, 80, 60), hair = rgb(40, 34, 30), hairStyle = "twinbun", female = true, patches = true, prop = "dogstaff", brows = "kind" },
	-- 남궁: 호위무사 / 찻주전자 든 시비
	disciple_namgung_1 = { robe = rgb(40, 80, 150), trim = GOLD, sash = GOLD, inner = WHITE, vest = rgb(30, 50, 90), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(30, 50, 90), back = "sword", brows = "stern", burly = true },
	disciple_namgung_2 = { robe = rgb(170, 200, 236), trim = rgb(40, 80, 150), sash = rgb(40, 80, 150), inner = WHITE, hair = BLACK, hairStyle = "bun", female = true, apron = rgb(244, 240, 230), prop = "jug", brows = "kind" },
	-- 제갈: 진법 서생 / 앞치마 두른 기관사
	disciple_zhuge_1 = { robe = rgb(236, 236, 230), trim = rgb(60, 60, 70), sash = rgb(60, 60, 70), hair = BLACK, hairStyle = "topknot", hat = "scholar", hatColor = rgb(40, 40, 50), prop = "fan", brows = "kind" },
	disciple_zhuge_2 = { robe = rgb(110, 100, 86), trim = rgb(60, 56, 50), sash = rgb(60, 56, 50), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(80, 70, 60), apron = rgb(130, 96, 60), burly = true, prop = "hammer", beard = "goatee", beardColor = BLACK, brows = "bold" },
	-- 팽가: 큰 칼 든 수문 무사 / 팔뚝 자랑하는 도객
	disciple_peng_1 = { robe = rgb(140, 40, 34), trim = rgb(40, 30, 26), sash = rgb(40, 30, 26), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(40, 30, 26), burly = true, prop = "saber", beard = "full", beardColor = BLACK, brows = "bold" },
	disciple_peng_2 = { robe = rgb(100, 30, 26), trim = rgb(220, 170, 70), sash = rgb(220, 170, 70), pants = rgb(40, 30, 26), hair = BLACK, hairStyle = "messy", burly = true, bareArms = true, vest = rgb(60, 40, 30), prop = "saber", brows = "stern", skin = rgb(214, 166, 120) },
	-- 당가: 복면 쓴 암기 호위 / 약초 든 시녀
	disciple_tang_1 = { robe = rgb(24, 40, 32), trim = rgb(110, 190, 110), sash = rgb(110, 190, 110), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(20, 30, 24), mask = rgb(20, 30, 24), gloves = rgb(20, 30, 24), vest = rgb(36, 54, 44), brows = "stern" },
	disciple_tang_2 = { robe = rgb(150, 200, 150), trim = rgb(40, 80, 56), sash = rgb(40, 80, 56), inner = WHITE, hair = BLACK, hairStyle = "twinbun", female = true, apron = rgb(230, 240, 220), prop = "herbs", brows = "kind" },
	-- 모용: 관 쓴 호위무사 / 부채 든 시녀
	disciple_murong_1 = { robe = rgb(150, 120, 190), trim = rgb(70, 50, 110), sash = rgb(70, 50, 110), inner = WHITE, hair = BLACK, hairStyle = "topknot", hat = "noble", hatColor = rgb(70, 50, 110), back = "sword", brows = "stern" },
	disciple_murong_2 = { robe = rgb(226, 210, 240), trim = rgb(120, 90, 160), sash = rgb(120, 90, 160), inner = WHITE, hair = BLACK, hairStyle = "twinbun", female = true, prop = "fan", brows = "kind" },
}
for id, st in pairs(D) do
	M.STYLES[id] = st
end

-- 진마관(서역 대관문) 각 문파 차기 대제자: 장문인 차림을 젊게 + 전장이라 경갑(vest)을 걸친다
local HEIR = {
	shaolin = { prop = "staff", burly = true, brows = "bold" },
	wudang = { hat = "taoist", back = "sword", prop = false },
	huashan = { hat = "band", hatColor = rgb(200, 70, 130), prop = "plumsword" },
	emei = { female = true, hat = false, hairStyle = "bun", back = "sword", prop = false },
	kunlun = { hairStyle = "long", hat = false, back = "sword" },
	kongtong = { hat = "band", hatColor = rgb(200, 60, 40), bareArms = true, burly = true },
	diancang = { hat = "straw", hatColor = rgb(200, 180, 130), back = "sword" },
	qingcheng = { female = true, hat = false, hairStyle = "bun", back = "sword", prop = false },
	zhongnan = { hat = "band", hatColor = rgb(30, 36, 56), back = "sword", prop = false },
	beggars = { hairStyle = "messy", prop = "dogstaff", back = "gourd", patches = true },
	namgung = { hat = "band", hatColor = rgb(30, 50, 90), back = "sword", burly = true },
	zhuge = { hat = "scholar", prop = "featherfan" },
	peng = { hat = "band", prop = "saber", burly = true, bareArms = true },
	tang = { female = true, hat = false, hairStyle = "twinbun", mask = rgb(20, 30, 24), gloves = rgb(20, 30, 24) },
	murong = { hat = "noble", prop = "fan", back = "sword" },
}
for sect, extra in pairs(HEIR) do
	local base = M.STYLES["master_" .. sect]
	if base then
		local st = table.clone(base)
		st.old, st.beard, st.beardColor = nil, nil, nil
		if st.hairStyle ~= "bald" then
			st.hair = BLACK
			st.hairStyle = st.hairStyle == "long" and "long" or "topknot"
		end
		st.vest = shade(base.robe, 0.5)
		st.brows = "stern"
		for k, v in pairs(extra) do
			if v == false then
				st[k] = nil
			else
				st[k] = v
			end
		end
		M.STYLES["heir_" .. sect] = st
	end
end
-- 진마관 관병: 붉은 군복에 쇠 경갑·투구, 창
M.STYLES.gate_guard = { robe = rgb(128, 36, 30), trim = GOLD, sash = rgb(60, 30, 24), pants = rgb(40, 34, 30), vest = rgb(92, 94, 100), hair = BLACK, hairStyle = "topknot", hat = "helmet", hatColor = rgb(110, 112, 120), prop = "spear", brows = "stern" }
M.STYLES.gate_archer = { robe = rgb(70, 60, 50), trim = rgb(150, 40, 30), sash = rgb(150, 40, 30), pants = rgb(40, 34, 30), vest = rgb(110, 84, 56), hair = BLACK, hairStyle = "topknot", hat = "helmet", hatColor = rgb(96, 84, 70), prop = "shield", back = "sword", brows = "stern" }
M.STYLES.gate_captain = { robe = rgb(110, 24, 24), trim = GOLD, sash = GOLD, pants = rgb(30, 26, 24), vest = rgb(170, 136, 64), hair = BLACK, hairStyle = "topknot", hat = "helmet", hatColor = rgb(190, 150, 70), prop = "saber", beard = "full", beardColor = BLACK, burly = true, brows = "bold" }

-- 마을 사람(구경꾼) 차림새를 무작위로: 수수한 무명옷, 삿갓·두건·쪽머리, 가끔 수염·등짐
local PLAIN = { rgb(120, 104, 84), rgb(96, 110, 120), rgb(140, 120, 90), rgb(84, 96, 74), rgb(150, 140, 120), rgb(110, 80, 70), rgb(70, 84, 110) }
local BRIGHT = { rgb(200, 110, 120), rgb(220, 180, 120), rgb(150, 190, 200), rgb(190, 150, 210), rgb(230, 200, 170) }
function M.villager(rng)
	local female = rng:NextNumber() < 0.4
	local function pick(t)
		return t[rng:NextInteger(1, #t)]
	end
	local robe = female and pick(BRIGHT) or pick(PLAIN)
	local old = rng:NextNumber() < 0.25
	local hairColor = old and rgb(200, 200, 196) or BLACK
	local st = {
		robe = robe,
		trim = shade(robe, 0.65),
		sash = shade(robe, 0.5),
		hair = hairColor,
		female = female,
		old = old,
		skin = rgb(220 + rng:NextInteger(-16, 14), 184 + rng:NextInteger(-16, 12), 148 + rng:NextInteger(-16, 10)),
	}
	if female then
		st.hairStyle = rng:NextNumber() < 0.5 and "bun" or "twinbun"
	else
		st.hairStyle = "topknot"
		local h = rng:NextNumber()
		st.hat = h < 0.35 and "straw" or h < 0.6 and "scholar" or nil
		st.hatColor = rgb(50, 44, 40)
		if rng:NextNumber() < 0.45 then
			st.beard = old and "long" or "goatee"
			st.beardColor = hairColor
		end
		if rng:NextNumber() < 0.3 then
			st.back = "bundle"
		end
	end
	return st
end

---------------------------------------------------------------------
-- 조립
---------------------------------------------------------------------
M.SCALE = 0.83 -- 다 만든 뒤 몸 전체 배율 (플레이어 키에 맞춤)

function M.build(model, base, st, pose)
	st = st or {}
	local skin = st.skin or SKIN
	local robe = st.robe or rgb(120, 90, 60)
	local trim = st.trim or shade(robe, 0.6)
	local inner = st.inner or WHITE
	local sash = st.sash or trim
	local hair = st.hair or BLACK
	local sitting = pose == "sit"
	local W = (st.burly and 1.12 or 1) * (st.female and 0.88 or 1) -- 몸 너비 배율

	local function P(name, size, cf, color, mat, shape)
		local p = Instance.new(shape == "wedge" and "WedgePart" or "Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = mat or SM
		p.Color = color
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		if shape == "ell" then
			p.Size = size
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = p
			p.CFrame = base * cf
		elseif shape == "cyl" then -- 세로 원기둥 (size.Y = 길이)
			p.Shape = Enum.PartType.Cylinder
			p.Size = Vector3.new(size.Y, size.X, size.Z)
			p.CFrame = base * cf * CYLROT
		elseif shape == "ball" then
			p.Shape = Enum.PartType.Ball
			p.Size = size
			p.CFrame = base * cf
		else
			p.Size = size
			p.CFrame = base * cf
		end
		p.Parent = model
		return p
	end
	local function ell(name, size, cf, color, mat)
		return P(name, size, cf, color, mat or FAB, "ell")
	end
	local function cyl(name, size, cf, color, mat)
		return P(name, size, cf, color, mat or FAB, "cyl")
	end
	-- a에서 b로 잇는 원기둥 (팔·다리 마디)
	local function limb(name, a, b, d, color, mat)
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, b) * CFrame.Angles(math.rad(-90), 0, 0) -- Y축이 a→b
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored = true
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.CastShadow = false
		p.Material = mat or FAB
		p.Color = color
		p.Shape = Enum.PartType.Cylinder
		p.Size = Vector3.new(len, d, d)
		p.CFrame = base * cf * CYLROT
		p.Parent = model
		return p
	end

	-------------------------------------------------- 몸 (로블록스 아바타 비례: 머리 1.2 · 몸통 2×2×1 · 팔다리 1×2×1, K배)
	local K = 1.15
	local BW = W -- 몸통 너비 배율 (장사·여인)
	-- 어깨·팔·다리 너비는 플레이어(R15) 비율에 맞춘다 (2026-12-28: 예전 2K 몸통 + 1K 팔은 어깨가 떡 벌어져 보였다)
	local TWD = 1.75 * K * BW -- 몸통 너비
	local AW = 0.9 * K -- 팔 굵기
	local legW = 0.85 * K * (st.female and 0.92 or 1)
	local LX = 0.45 * K -- 다리 중심 x
	local hipY, chestY, headY
	local pantsC = st.pants or shade(robe, 0.55)
	local bootC = st.boots or BLACK
	-- 몸통 블록: 겉옷 색. 이름 Torso = NPC 기준(NpcIdle이 방향·높이를 읽는다)
	local function trunk()
		local torso = P("Torso", Vector3.new(TWD, 2 * K, K), CFrame.new(0, hipY + K, 0), robe, FAB)
		torso.CanCollide = true
		torso.CanQuery = true
		-- 교령: 속옷 깃 + V자 겉깃 + 허리띠
		local front = -K / 2 - 0.02
		P("InnerCollar", Vector3.new(0.5, 0.5, 0.04), CFrame.new(0, hipY + 2 * K - 0.3, front), inner, FAB)
		for _, sx in ipairs({ -1, 1 }) do
			P("Collar", Vector3.new(0.26, 1.3, 0.05), CFrame.new(sx * 0.26, hipY + 2 * K - 0.62, front - 0.01) * CFrame.Angles(0, 0, math.rad(sx * -24)), trim, FAB)
		end
		P("Sash", Vector3.new(TWD + 0.08, 0.42, K + 0.08), CFrame.new(0, hipY + 0.3, 0), sash, FAB)
		return torso, front
	end

	local hands = {}
	local torso, front
	if sitting then
		-- 방석 위 정좌: 다리를 앞으로 접어 내민다
		cyl("Cushion", Vector3.new(4.6, 0.7, 4.6), CFrame.new(0, 0.35, 0), rgb(150, 40, 34), FAB)
		cyl("CushionRim", Vector3.new(4.7, 0.16, 4.7), CFrame.new(0, 0.7, 0), GOLD, FAB)
		hipY = 0.75
		torso, front = trunk()
		for _, sx in ipairs({ -1, 1 }) do
			P("Leg", Vector3.new(legW, K, 2 * K), CFrame.new(sx * LX, hipY + K / 2, -K * 0.5), pantsC, FAB)
			P("Shoe", Vector3.new(legW + 0.04, K * 0.9, 0.3), CFrame.new(sx * LX, hipY + K / 2, -K * 1.5 - 0.12), bootC, LEATHER)
		end
		-- 무릎을 덮는 도포 자락
		P("Lap", Vector3.new(TWD + 0.2, 0.3, 2 * K + 0.1), CFrame.new(0, hipY + K + 0.12, -K * 0.5), robe, FAB)
		P("LapHem", Vector3.new(TWD + 0.24, 0.12, 0.2), CFrame.new(0, hipY + K + 0.12, -K * 1.5 - 0.02), trim, FAB)
	else
		hipY = 2 * K
		-- 다리: 넓적다리(도포에 가림) + 정강이(Ankle) + 신발(Shoe). 마을 사람은 Ankle·Shoe를 움직여 걷는다
		for _, sx in ipairs({ -1, 1 }) do
			P("UpperLeg", Vector3.new(legW, K, K), CFrame.new(sx * LX, hipY - K / 2, 0), pantsC, FAB)
			P("Ankle", Vector3.new(legW, K - 0.35, K), CFrame.new(sx * LX, 0.35 + (K - 0.35) / 2, 0), pantsC, FAB)
			P("Shoe", Vector3.new(legW + 0.04, 0.36, K + 0.1), CFrame.new(sx * LX, 0.18, -0.05), bootC, LEATHER)
		end
		torso, front = trunk()
		-- 도포 자락: 허리에서 정강이 중간까지 내려오는 상자 (로블록스 로브처럼)
		local skirtBot = 0.85
		P("RobeSkirt", Vector3.new(TWD + 0.12, hipY - skirtBot, K + 0.14), CFrame.new(0, (hipY + skirtBot) / 2, 0), robe, FAB)
		P("RobeHem", Vector3.new(TWD + 0.16, 0.16, K + 0.18), CFrame.new(0, skirtBot + 0.08, 0), trim, FAB)
		P("RobeFront", Vector3.new(0.2, hipY - skirtBot, 0.04), CFrame.new(0.3, (hipY + skirtBot) / 2, -(K + 0.14) / 2 - 0.02), trim, FAB)
	end
	chestY = hipY + K -- 가슴 가운데
	if st.vest then
		P("Vest", Vector3.new(TWD + 0.08, 1.7, K + 0.08), CFrame.new(0, chestY + 0.1, 0), st.vest, LEATHER)
	end
	if st.apron then
		P("ApronTop", Vector3.new(1.2, 1.1, 0.06), CFrame.new(0, chestY - 0.1, front - 0.03), st.apron, FAB)
		if not sitting then
			P("Apron", Vector3.new(1.6, hipY - 0.7, 0.06), CFrame.new(0, (hipY + 0.7) / 2, -(K + 0.14) / 2 - 0.05), st.apron, FAB)
		end
	end
	if st.kasaya then
		P("Kasaya", Vector3.new(0.75, 2.8, K + 0.12), CFrame.new(0.05, chestY, 0) * CFrame.Angles(0, 0, math.rad(40)), st.kasaya, FAB)
		P("KasayaRing", Vector3.new(0.3, 0.3, 0.08), CFrame.new(-0.5, chestY + 0.55, front - 0.1), GOLD, METAL, "ball")
	end
	if st.patches then
		for i, pp in ipairs({ { -0.5, 0.3 }, { 0.55, -0.35 }, { 0.1, 0.7 } }) do
			P("Patch", Vector3.new(0.45, 0.4, 0.04), CFrame.new(pp[1], chestY + pp[2], front - 0.02) * CFrame.Angles(0, 0, math.rad(i * 17)), i % 2 == 0 and rgb(160, 120, 80) or rgb(90, 100, 70), FAB)
		end
	end
	if not sitting then
		for _, dx in ipairs({ -0.14, 0.16 }) do
			P("SashTail", Vector3.new(0.2, 1.1, 0.05), CFrame.new(-0.5 + dx, hipY - 0.4, -(K + 0.14) / 2 - 0.04) * CFrame.Angles(0, 0, math.rad(dx * 30)), sash, FAB)
		end
	end

	-------------------------------------------------- 팔: 1×2×1 블록 (소매 + 손)
	local shoulderY = hipY + 2 * K
	local sleeveC = st.bareArms and skin or robe
	for i, sx in ipairs({ -1, 1 }) do
		local holds = st.prop and i == 2 -- 오른손에 소품: 로블록스 도구 든 자세처럼 팔을 앞으로 든다
		local pivot = CFrame.new(sx * (TWD / 2 + AW / 2 - 0.08), shoulderY - K / 2, 0) -- 어깨 관절
		local rot
		if holds and not sitting then
			rot = CFrame.Angles(math.rad(80), 0, 0)
		elseif sitting then
			rot = CFrame.Angles(math.rad(35), 0, 0)
		else
			rot = CFrame.Angles(0, 0, math.rad(sx * -4))
		end
		local arm = pivot * rot
		local sleeveLen = 2 * K - 0.42
		P("Sleeve", Vector3.new(AW, sleeveLen, AW), arm * CFrame.new(0, K / 2 - sleeveLen / 2, 0), sleeveC, st.bareArms and SM or FAB)
		if not st.bareArms then
			P("Cuff", Vector3.new(AW + 0.08, 0.16, AW + 0.08), arm * CFrame.new(0, K / 2 - sleeveLen + 0.08, 0), trim, FAB)
		else
			P("Bracer", Vector3.new(AW + 0.06, 0.5, AW + 0.06), arm * CFrame.new(0, K / 2 - sleeveLen + 0.3, 0), rgb(70, 50, 36), LEATHER)
		end
		local h = P("Hand", Vector3.new(AW - 0.04, 0.42, AW - 0.04), arm * CFrame.new(0, K / 2 - sleeveLen - 0.21, 0), st.gloves or skin, SM)
		hands[i] = h
	end

	-------------------------------------------------- 머리: 로블록스 머리(둥근 원기둥 모양) + 기본 얼굴
	headY = shoulderY + 0.6 * K
	local head = P("Head", Vector3.new(1.2 * K, 1.2 * K, 1.2 * K), CFrame.new(0, headY, 0), skin, SM)
	head.CanQuery = true
	local hm = Instance.new("SpecialMesh")
	hm.MeshType = Enum.MeshType.Head
	hm.Scale = Vector3.new(1, 1, 1)
	hm.Parent = head
	local headStart = #model:GetChildren() -- 여기부터 만든 머리 장식은 마지막에 머리 크기에 맞춰 키운다

	-- 머리카락
	local hs = st.hairStyle or "topknot"
	if hs ~= "bald" and st.hat ~= "nun" then
		-- 이마를 드러내고 정수리를 덮는 머리 (앞쪽을 살짝 들어 올린다)
		ell("Hair", Vector3.new(1.14, 0.72, 1.2), CFrame.new(0, headY + 0.44, 0.06) * CFrame.Angles(math.rad(-14), 0, 0), hair, SM)
		ell("HairBack", Vector3.new(1.08, 1.0, 0.56), CFrame.new(0, headY + 0.02, 0.33), hair, SM)
		if hs == "topknot" then
			ell("Topknot", Vector3.new(0.46, 0.46, 0.46), CFrame.new(0, headY + 0.78, 0.04), hair, SM)
			if st.hat ~= "taoist" then
				cyl("TopknotBand", Vector3.new(0.48, 0.12, 0.48), CFrame.new(0, headY + 0.6, 0.04), st.hatColor or GOLD, FAB)
			end
		elseif hs == "bun" then
			ell("Bun", Vector3.new(0.6, 0.55, 0.55), CFrame.new(0, headY + 0.42, 0.52), hair, SM)
			limb("Hairpin", Vector3.new(-0.5, headY + 0.55, 0.52), Vector3.new(0.5, headY + 0.35, 0.56), 0.06, GOLD, METAL)
			ell("PinJewel", Vector3.new(0.14, 0.14, 0.14), CFrame.new(0.52, headY + 0.34, 0.56), rgb(220, 60, 60), SM)
		elseif hs == "twinbun" then
			for _, sx in ipairs({ -1, 1 }) do
				ell("Bun", Vector3.new(0.44, 0.44, 0.44), CFrame.new(sx * 0.42, headY + 0.62, 0.1), hair, SM)
				cyl("BunRibbon", Vector3.new(0.46, 0.1, 0.46), CFrame.new(sx * 0.42, headY + 0.5, 0.1), st.trim or RED, FAB)
				P("Ribbon", Vector3.new(0.12, 0.7, 0.04), CFrame.new(sx * 0.5, headY + 0.1, 0.3) * CFrame.Angles(math.rad(10), 0, math.rad(sx * 10)), st.trim or rgb(200, 60, 60), FAB)
			end
		elseif hs == "long" then
			P("LongHair", Vector3.new(1.0, 1.9, 0.22), CFrame.new(0, headY - 0.7, 0.55) * CFrame.Angles(math.rad(6), 0, 0), hair, SM)
			ell("LongHairEnd", Vector3.new(1.0, 0.4, 0.26), CFrame.new(0, headY - 1.62, 0.65), hair, SM)
		elseif hs == "messy" then
			for j = 0, 6 do
				local a = j / 7 * math.pi * 2
				P("HairTuft", Vector3.new(0.24, 0.5, 0.24), CFrame.new(math.sin(a) * 0.42, headY + 0.5, math.cos(a) * 0.42 + 0.05) * CFrame.Angles(math.cos(a) * 0.6, 0, -math.sin(a) * 0.6), hair, SM, "wedge")
			end
		end
	elseif hs == "bald" then
		-- 계율 자국 (향 점 여섯)
		for j = 0, 5 do
			local x, z = (j % 3 - 1) * 0.18, (j < 3 and -0.08 or 0.12)
			P("Dot", Vector3.new(0.07, 0.07, 0.07), CFrame.new(x, headY + 0.6, z), shade(skin, 0.7), SM, "ball")
		end
	end

	-- 수염
	local bc = st.beardColor or hair
	if st.beard == "long" then
		ell("Beard", Vector3.new(0.6, 1.2, 0.32), CFrame.new(0, headY - 0.9, -0.42), bc, FAB)
		ell("BeardTip", Vector3.new(0.32, 0.55, 0.22), CFrame.new(0, headY - 1.55, -0.45), bc, FAB)
	elseif st.beard == "goatee" then
		ell("Beard", Vector3.new(0.3, 0.55, 0.22), CFrame.new(0, headY - 0.66, -0.43), bc, FAB)
	elseif st.beard == "full" then
		ell("Beard", Vector3.new(0.96, 0.85, 0.6), CFrame.new(0, headY - 0.5, -0.24), bc, FAB)
		for _, sx in ipairs({ -1, 1 }) do
			ell("Sideburn", Vector3.new(0.2, 0.55, 0.4), CFrame.new(sx * 0.48, headY - 0.1, -0.02), bc, FAB)
		end
	end
	if st.beard then
		for _, sx in ipairs({ -1, 1 }) do
			ell("Moustache", Vector3.new(0.38, 0.1, 0.12), CFrame.new(sx * 0.17, headY - 0.26, -0.5) * CFrame.Angles(0, 0, math.rad(sx * (st.beard == "long" and 28 or 14))), bc, FAB)
		end
	end

	-- 얼굴: 사람마다 다른 눈·눈썹·코·입 (Faces). 예전엔 모두 로블록스 기본 웃는 얼굴 그림 하나였다.
	--   같은 NPC는 늘 같은 얼굴 (이름+자리로 정함). 차림새의 brows(stern 매서운 / kind 순한 / bold 굵은)는 눈썹으로 지킨다
	--   복면(mask)은 코 아래를 가린다
	do
		local rng = Faces.rngFor(st.faceSeed or (model.Name .. math.floor(base.X) .. math.floor(base.Z)))
		local force = st.face and table.clone(st.face) or {}
		if st.brows and not force.brows then
			force.brows = (st.brows == "stern" and "angry") or (st.brows == "kind" and "sad") or "thick"
		end
		if st.mask then
			force.mouth = "flat"
		end
		local f = Faces.pick(rng, { female = st.female, old = st.old, kind = st.brows == "kind", force = force })
		Faces.draw(P, CFrame.new(0, headY, 0), 1, f, { skin = skin, hair = hair, brow = st.browColor or (st.old and st.beardColor) or hair })
	end
	if st.mask then
		P("Mask", Vector3.new(0.98, 0.42, 0.08), CFrame.new(0, headY - 0.2, -0.5), st.mask, FAB)
		P("MaskTie", Vector3.new(1.06, 0.1, 1.0), CFrame.new(0, headY - 0.06, 0.02), st.mask, FAB)
	end

	-- 모자·관
	local hc = st.hatColor or BLACK
	if st.hat == "scholar" then
		-- 복건: 부드러운 검은 두건 + 뒤로 늘어진 두 자락
		ell("Hat", Vector3.new(1.2, 0.85, 1.24), CFrame.new(0, headY + 0.42, 0.04), hc, FAB)
		for _, sx in ipairs({ -1, 1 }) do
			P("HatTail", Vector3.new(0.2, 0.9, 0.05), CFrame.new(sx * 0.18, headY - 0.05, 0.62) * CFrame.Angles(math.rad(12), 0, math.rad(sx * 6)), hc, FAB)
		end
	elseif st.hat == "taoist" then
		-- 도관(연꽃관) + 비녀
		cyl("Crown", Vector3.new(0.42, 0.34, 0.6), CFrame.new(0, headY + 0.82, 0.04), GOLD, METAL)
		for _, sx in ipairs({ -1, 1 }) do
			P("CrownPetal", Vector3.new(0.08, 0.34, 0.3), CFrame.new(sx * 0.2, headY + 0.95, 0.04) * CFrame.Angles(0, 0, math.rad(sx * -18)), GOLD, METAL)
		end
		limb("Hairpin", Vector3.new(-0.48, headY + 0.82, 0.04), Vector3.new(0.48, headY + 0.82, 0.04), 0.06, rgb(240, 230, 200), SM)
	elseif st.hat == "straw" then
		for j = 0, 2 do
			cyl("Hat", Vector3.new(2.5 - j * 0.8, 0.13, 2.5 - j * 0.8), CFrame.new(0, headY + 0.6 + j * 0.15, 0), rgb(196, 168, 100), WOOD)
		end
		P("HatStrap", Vector3.new(0.05, 0.9, 0.05), CFrame.new(0.42, headY - 0.1, -0.2) * CFrame.Angles(0, 0, math.rad(-10)), rgb(90, 60, 30), FAB)
	elseif st.hat == "band" then
		cyl("Headband", Vector3.new(1.14, 0.2, 1.2), CFrame.new(0, headY + 0.25, 0.02), hc, FAB)
		P("BandTail", Vector3.new(0.14, 0.8, 0.05), CFrame.new(0.16, headY - 0.05, 0.64) * CFrame.Angles(math.rad(22), 0, math.rad(-12)), hc, FAB)
	elseif st.hat == "helmet" then
		-- 관병 투구: 둥근 쇠 투구 + 챙 + 꼭지 + 붉은 술
		ell("Helmet", Vector3.new(1.3, 0.95, 1.34), CFrame.new(0, headY + 0.3, 0.02), hc, METAL)
		cyl("HelmetRim", Vector3.new(1.46, 0.14, 1.5), CFrame.new(0, headY + 0.02, 0.02), shade(hc, 0.75), METAL)
		P("HelmetSpike", Vector3.new(0.12, 0.5, 0.12), CFrame.new(0, headY + 0.95, 0.02), GOLD, METAL)
		P("Plume", Vector3.new(0.34, 0.5, 0.34), CFrame.new(0, headY + 1.28, 0.06), RED, FAB)
		P("NeckGuard", Vector3.new(1.2, 0.5, 0.12), CFrame.new(0, headY - 0.3, 0.6), shade(hc, 0.85), METAL)
	elseif st.hat == "nun" then
		-- 여승의 두건
		ell("Hood", Vector3.new(1.22, 1.3, 1.26), CFrame.new(0, headY + 0.2, 0.06), hc, FAB)
		ell("HoodBack", Vector3.new(1.3, 1.5, 0.8), CFrame.new(0, headY - 0.35, 0.4), hc, FAB)
		P("HoodBand", Vector3.new(1.1, 0.14, 0.08), CFrame.new(0, headY + 0.4, -0.52), shade(hc, 0.75), FAB)
	elseif st.hat == "noble" then
		-- 소관(小冠) + 비녀: 상투를 감싼 작은 관
		cyl("Crown", Vector3.new(0.56, 0.42, 0.6), CFrame.new(0, headY + 0.78, 0.04), hc, METAL)
		cyl("CrownBand", Vector3.new(0.6, 0.08, 0.64), CFrame.new(0, headY + 0.62, 0.04), GOLD, METAL)
		limb("Hairpin", Vector3.new(-0.5, headY + 0.8, 0.04), Vector3.new(0.5, headY + 0.8, 0.04), 0.06, GOLD, METAL)
	end

	-- 머리 장식(머리카락·수염·관)은 예전 작은 타원 머리 기준 치수로 만들었으니, 로블록스 머리 크기에 맞춰 키운다
	do
		local HEAD_K = 1.2
		local pivot = base * CFrame.new(0, headY, 0)
		local kids = model:GetChildren()
		for i = headStart + 1, #kids do
			local p = kids[i]
			if p:IsA("BasePart") then
				local rel = pivot:ToObjectSpace(p.CFrame)
				p.Size = p.Size * HEAD_K
				p.CFrame = pivot * (rel - rel.Position + rel.Position * HEAD_K)
			end
		end
	end

	-------------------------------------------------- 소품
	local rh = hands[2]
	local rhPos = rh and rh.Position
	-- 앉은 장문인은 긴 소품(지팡이·검)을 무릎 위에 가로로 눕힌다
	local LONG = { staff = true, dogstaff = true, saber = true, plumsword = true }
	local lay = sitting and LONG[st.prop or ""] and CFrame.new(-0.4, 0.15, 0) * CFrame.Angles(0, 0, math.rad(84)) or CFrame.new()
	local function atHand(cf)
		return base:Inverse() * CFrame.new(rhPos) * (base - base.Position) * lay * cf
	end
	local prop = st.prop
	if prop and rh then
		if prop == "abacus" then
			local c = atHand(CFrame.new(-0.35, 0.1, -0.15) * CFrame.Angles(math.rad(70), 0, 0))
			P("Abacus", Vector3.new(1.2, 0.08, 0.7), c, rgb(90, 56, 30), WOOD)
			for r = -2, 2 do
				P("AbacusRod", Vector3.new(0.04, 0.04, 0.62), c * CFrame.new(r * 0.22, 0.07, 0), rgb(160, 130, 90), WOOD)
				for b = -1, 1 do
					P("Bead", Vector3.new(0.12, 0.1, 0.12), c * CFrame.new(r * 0.22, 0.09, b * 0.16), rgb(60, 30, 20), WOOD, "ball")
				end
			end
		elseif prop == "hammer" then
			local c = atHand(CFrame.Angles(math.rad(-20), 0, 0))
			P("HammerHandle", Vector3.new(0.14, 1.5, 0.14), c * CFrame.new(0, 0.25, 0), rgb(100, 70, 40), WOOD)
			P("HammerHead", Vector3.new(0.8, 0.42, 0.42), c * CFrame.new(0, 1.0, 0), rgb(80, 80, 88), METAL)
		elseif prop == "herbs" then
			local c = atHand(CFrame.new(0, -0.35, -0.1))
			cyl("Basket", Vector3.new(0.9, 0.5, 0.9), c, rgb(170, 130, 70), WOOD)
			for j = 0, 4 do
				P("Herb", Vector3.new(0.12, 0.6, 0.3), c * CFrame.new(math.cos(j * 1.3) * 0.25, 0.45, math.sin(j * 1.3) * 0.25) * CFrame.Angles(0, j, math.rad(15)), rgb(80, 150 + j * 10, 70), Mat.Grass)
			end
		elseif prop == "shield" then
			local c = atHand(CFrame.new(0.1, 0, -0.1) * CFrame.Angles(0, math.rad(-80), 0))
			-- 둥근 방패: 앞을 보는 원판 (원기둥을 눕힌다) + 테 + 가운데 징
			local disk = c * CFrame.Angles(math.rad(90), 0, 0)
			cyl("Shield", Vector3.new(1.9, 0.22, 1.9), disk, rgb(110, 76, 46), WOOD)
			cyl("ShieldRim", Vector3.new(2.0, 0.16, 2.0), disk, rgb(80, 80, 88), METAL)
			ell("ShieldBoss", Vector3.new(0.5, 0.5, 0.3), c * CFrame.new(0, 0, -0.15), rgb(200, 160, 70), METAL)
		elseif prop == "jug" then
			local c = atHand(CFrame.new(0, -0.45, -0.05))
			ell("Jug", Vector3.new(0.85, 1.0, 0.85), c, rgb(140, 90, 60), Mat.Slate)
			cyl("JugNeck", Vector3.new(0.34, 0.3, 0.34), c * CFrame.new(0, 0.6, 0), rgb(140, 90, 60), Mat.Slate)
			P("JugLabel", Vector3.new(0.4, 0.5, 0.05), c * CFrame.new(0, 0, -0.42), rgb(220, 60, 50), FAB)
		elseif prop == "staff" or prop == "dogstaff" then
			local c = atHand(CFrame.new(0, 0, 0))
			local green = prop == "dogstaff"
			cyl("Staff", Vector3.new(0.16, 6.2, 0.16), c * CFrame.new(0, 0.3, 0), green and rgb(80, 160, 90) or rgb(110, 76, 44), green and Mat.Glass or WOOD)
		elseif prop == "spear" then
			-- 창: 긴 자루 + 쇠 창날 + 붉은 술
			local c = atHand(CFrame.new(0, 0, 0))
			cyl("SpearShaft", Vector3.new(0.14, 7.4, 0.14), c * CFrame.new(0, 0.9, 0), rgb(96, 64, 38), WOOD)
			P("SpearTip", Vector3.new(0.22, 0.9, 0.08), c * CFrame.new(0, 5.05, 0), rgb(205, 205, 215), METAL)
			P("SpearTassel", Vector3.new(0.32, 0.4, 0.32), c * CFrame.new(0, 4.45, 0), RED, FAB)
		elseif prop == "scroll" then
			local c = atHand(CFrame.new(0, 0, -0.1) * CFrame.Angles(0, 0, math.rad(80)))
			cyl("Scroll", Vector3.new(0.26, 1.2, 0.26), c, rgb(236, 224, 190), FAB)
			for _, e in ipairs({ -0.64, 0.64 }) do
				cyl("ScrollEnd", Vector3.new(0.3, 0.1, 0.3), c * CFrame.new(0, e, 0), rgb(110, 60, 30), WOOD)
			end
		elseif prop == "whisk" then
			local c = atHand(CFrame.Angles(math.rad(-30), 0, 0))
			cyl("WhiskHandle", Vector3.new(0.12, 1.0, 0.12), c * CFrame.new(0, 0.3, 0), rgb(120, 80, 40), WOOD)
			ell("WhiskHair", Vector3.new(0.32, 1.6, 0.32), c * CFrame.new(0, 1.5, 0.4) * CFrame.Angles(math.rad(50), 0, 0), WHITE, FAB)
		elseif prop == "beads" then
			for j = 0, 13 do
				local a = j / 14 * math.pi * 2
				P("Bead", Vector3.new(0.12, 0.12, 0.12), atHand(CFrame.new(math.cos(a) * 0.32, -0.25 + math.sin(a) * 0.32, -0.12)), rgb(110, 60, 30), WOOD, "ball")
			end
		elseif prop == "fan" or prop == "featherfan" then
			local c = atHand(CFrame.new(0, 0.5, -0.1) * CFrame.Angles(0, 0, math.rad(-10)))
			if prop == "featherfan" then
				for j = -3, 3 do
					P("Feather", Vector3.new(0.16, 1.2, 0.05), c * CFrame.Angles(0, 0, math.rad(j * 9)) * CFrame.new(0, 0.6, 0), WHITE, FAB)
				end
				cyl("FanHandle", Vector3.new(0.12, 0.6, 0.12), c * CFrame.new(0, -0.1, 0), rgb(90, 60, 30), WOOD)
			else
				for j = -4, 4 do
					P("FanRib", Vector3.new(0.2, 1.0, 0.04), c * CFrame.Angles(0, 0, math.rad(j * 11)) * CFrame.new(0, 0.5, 0), j % 2 == 0 and WHITE or rgb(210, 200, 230), FAB)
				end
			end
		elseif prop == "saber" or prop == "plumsword" then
			local c = atHand(CFrame.Angles(math.rad(prop == "saber" and -10 or 180), 0, 0))
			P("Grip", Vector3.new(0.16, 0.6, 0.16), c * CFrame.new(0, 0.1, 0), rgb(50, 30, 24), LEATHER)
			P("Guard", Vector3.new(0.5, 0.1, 0.3), c * CFrame.new(0, 0.45, 0), GOLD, METAL)
			if prop == "saber" then
				P("Blade", Vector3.new(0.08, 2.4, 0.5), c * CFrame.new(0, 1.7, 0.05), rgb(196, 202, 210), METAL)
			else
				-- 칼집에 든 검 (끝이 땅을 향함) + 매화 술
				P("Scabbard", Vector3.new(0.18, 2.6, 0.3), c * CFrame.new(0, 1.8, 0), rgb(60, 30, 40), LEATHER)
				ell("Tassel", Vector3.new(0.3, 0.5, 0.3), c * CFrame.new(0, -0.35, 0), rgb(230, 120, 160), FAB)
			end
		end
	end
	-- 등에 멘 것
	local backY = chestY + 0.3
	if st.back == "sword" then
		local c = CFrame.new(0.1, backY, K / 2 + 0.12) * CFrame.Angles(0, 0, math.rad(35))
		P("BackScabbard", Vector3.new(0.18, 2.8, 0.3), c, rgb(50, 36, 30), LEATHER)
		P("BackGuard", Vector3.new(0.5, 0.1, 0.3), c * CFrame.new(0, 1.45, 0), GOLD, METAL)
		P("BackGrip", Vector3.new(0.14, 0.7, 0.14), c * CFrame.new(0, 1.85, 0), rgb(40, 30, 26), LEATHER)
		P("BackStrap", Vector3.new(0.18, 2.6, 0.06), CFrame.new(0, chestY + 0.3, front - 0.03) * CFrame.Angles(0, 0, math.rad(-35)), rgb(70, 50, 36), LEATHER)
	elseif st.back == "bundle" then
		ell("Bundle", Vector3.new(1.4, 1.0, 0.8), CFrame.new(0, backY + 0.2, K / 2 + 0.38), rgb(110, 150, 90), FAB)
		ell("BundleKnot", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, backY + 0.8, K / 2 + 0.2), rgb(110, 150, 90), FAB)
	elseif st.back == "gourd" then
		ell("Gourd", Vector3.new(0.7, 0.8, 0.7), CFrame.new(0.6, hipY - 0.2, 0.55), rgb(200, 150, 60), WOOD)
		ell("GourdTop", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0.6, hipY + 0.35, 0.55), rgb(200, 150, 60), WOOD)
		cyl("GourdCord", Vector3.new(0.52, 0.08, 0.52), CFrame.new(0.6, hipY + 0.12, 0.55), RED, FAB)
	end

	-- 몸 전체를 플레이어(R15, 키 약 5) 크기로 줄인다 (2026-12-28: 예전엔 플레이어보다 1.2배 컸다)
	--   서 있으면 발밑, 앉아 있으면 엉덩이(방석·의자에 닿는 곳)를 기준으로 줄여 바닥·자리에서 뜨지 않게
	do
		local S = M.SCALE
		local pivot = sitting and base * CFrame.new(0, hipY, 0) or base
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") then
				local rel = pivot:ToObjectSpace(p.CFrame)
				p.Size = p.Size * S
				p.CFrame = pivot * (rel - rel.Position + rel.Position * S)
			end
		end
		model:SetAttribute("NpcScale", S)
	end

	-- 큰 파트만 그림자
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and p.Size.Magnitude > 1.3 then
			p.CastShadow = true
		end
	end
	return torso, head
end

return M
