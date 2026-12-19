-- ModuleScript | 위치: ReplicatedStorage > NpcLooks (서버 NPC와 클라이언트 마을 사람이 함께 쓴다)
-- 마을 NPC와 본거지 장문인의 외형. 고정(Anchored) 파트로 사람 모양을 조립한다.
-- 몸통은 위가 넓고 허리로 좁아지는 납작한 원기둥(SpecialMesh 원기둥)을 쌓아 어깨선이 서도록 하고,
-- 팔다리는 가는 원기둥, 머리는 몸에 비해 작게(약 7등신에 가깝게) 만든다. 직업마다 옷차림·머리·소품을 다르게 한다.
--   M.build(model, base, style, pose) → torso, head
--     base : 발바닥 가운데, -Z가 앞
--     pose : "stand"(서기) | "sit"(방석 위 정좌)
--   M.STYLES[id] : NPC id(또는 장문인 "master_<문파>")별 차림새

local M = {}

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
-- female, old, burly, apron, vest, kasaya, patches, bareArms, prop, back(등에 멘 것: "sword"|"bundle")
local SKIN = rgb(234, 198, 160)
M.STYLES = {
	merchant = { robe = rgb(150, 96, 50), trim = rgb(214, 170, 70), sash = rgb(90, 50, 30), hair = rgb(200, 200, 196), hairStyle = "topknot", hat = "scholar", hatColor = rgb(40, 34, 30), beard = "goatee", beardColor = rgb(226, 226, 222), old = true, prop = "abacus" },
	smith = { robe = rgb(90, 70, 56), trim = rgb(60, 44, 34), sash = rgb(40, 30, 24), hair = BLACK, hairStyle = "topknot", hat = "band", hatColor = rgb(170, 50, 36), beard = "full", beardColor = rgb(40, 30, 24), burly = true, bareArms = true, apron = rgb(110, 76, 46), prop = "hammer", skin = rgb(206, 156, 116) },
	healer = { robe = rgb(238, 238, 244), trim = rgb(120, 190, 150), sash = rgb(120, 190, 150), inner = rgb(200, 230, 210), hair = BLACK, hairStyle = "twinbun", female = true, prop = "herbs" },
	armorer = { robe = rgb(120, 90, 60), trim = rgb(70, 50, 34), sash = rgb(60, 44, 30), hair = rgb(50, 40, 34), hairStyle = "topknot", hat = "band", hatColor = rgb(60, 60, 70), beard = "goatee", beardColor = rgb(50, 40, 34), vest = rgb(84, 70, 60), prop = "shield", burly = true },
	innkeeper = { robe = rgb(196, 70, 60), trim = rgb(240, 200, 120), sash = rgb(240, 200, 120), inner = rgb(250, 230, 220), hair = BLACK, hairStyle = "bun", female = true, apron = rgb(244, 238, 226), prop = "jug" },
	trainer = { robe = rgb(40, 40, 48), trim = rgb(200, 60, 50), sash = rgb(200, 60, 50), pants = rgb(30, 30, 36), hair = BLACK, hairStyle = "topknot", beard = "full", beardColor = BLACK, burly = true, prop = "staff" },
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
	-- 단면이 타원인 원기둥. size = (너비, 높이, 두께). horizontal이면 X축(좌우)으로 눕힌다
	local function ecyl(name, size, cf, color, mat, horizontal)
		local p = P(name, Vector3.new(1, 1, 1), cf, color, mat or FAB)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Cylinder
		m.Parent = p
		if horizontal then
			p.Size = size
		else
			p.Size = Vector3.new(size.Y, size.X, size.Z)
			p.CFrame = base * cf * CYLROT
		end
		return p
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
	local function joint(name, at, d, color, mat)
		return ell(name, Vector3.new(d, d, d), CFrame.new(at), color, mat)
	end

	-------------------------------------------------- 하체
	local hipY
	if sitting then
		-- 방석 위 결가부좌: 방석 → 포갠 다리(무릎 둘) → 무릎을 덮은 도포
		cyl("Cushion", Vector3.new(4.6, 0.7, 4.6), CFrame.new(0, 0.35, 0), rgb(150, 40, 34), FAB)
		cyl("CushionRim", Vector3.new(4.7, 0.16, 4.7), CFrame.new(0, 0.7, 0), GOLD, FAB)
		hipY = 1.3
		ell("Lap", Vector3.new(3.4 * W, 0.7, 2.4), CFrame.new(0, hipY - 0.15, -0.55), robe)
		for _, sx in ipairs({ -1, 1 }) do
			ell("Knee", Vector3.new(1.15, 0.72, 1.3), CFrame.new(sx * 1.3 * W, hipY - 0.15, -1.0), robe)
			ell("Foot", Vector3.new(0.55, 0.4, 0.95), CFrame.new(-sx * 0.55, hipY + 0.25, -1.35) * CFrame.Angles(0, sx * math.rad(60), 0), st.boots or BLACK, SM)
		end
		ell("LapHem", Vector3.new(3.6 * W, 0.2, 2.6), CFrame.new(0, hipY - 0.45, -0.5), trim)
	else
		hipY = 2.7
		-- 신발·발목 (도포 아래로 보이는 부분)
		for _, sx in ipairs({ -1, 1 }) do
			ell("Shoe", Vector3.new(0.62, 0.42, 1.0), CFrame.new(sx * 0.42, 0.2, -0.12), st.boots or BLACK, LEATHER)
			cyl("Ankle", Vector3.new(0.5, 0.7, 0.5), CFrame.new(sx * 0.42, 0.55, 0), st.pants or shade(robe, 0.55))
		end
		-- 도포 자락: 허리에서 발목까지 퍼지는 12폭 + 단
		local n = 12
		for j = 0, n - 1 do
			local a = j / n * math.pi * 2
			local rx, rz = 0.95 * W, 0.62
			local top = Vector3.new(math.sin(a) * rx * 0.92, hipY + 0.1, -math.cos(a) * rz * 0.92)
			local bot = Vector3.new(math.sin(a) * rx * 1.22, 0.62, -math.cos(a) * rz * 1.3)
			local mid = (top + bot) / 2
			local len = (top - bot).Magnitude
			local panel = CFrame.lookAt(mid, mid + Vector3.new(math.sin(a), 0, -math.cos(a))) -- 바깥쪽을 본다
			-- 아래로 갈수록 바깥으로 벌어지게 기울인다 (+X 회전 = 아랫단이 앞(-Z, 바깥)으로)
			local tilt = math.atan2(math.sqrt(bot.X ^ 2 + bot.Z ^ 2) - math.sqrt(top.X ^ 2 + top.Z ^ 2), top.Y - bot.Y)
			panel = panel * CFrame.Angles(tilt, 0, 0)
			local w = 2 * math.pi * rx * 1.1 / n + 0.12
			P("RobeSkirt", Vector3.new(w, len, 0.08), panel, robe, FAB)
			P("RobeHem", Vector3.new(w + 0.04, 0.16, 0.11), panel * CFrame.new(0, -len / 2 + 0.06, 0), trim, FAB)
		end
		-- 앞자락 여밈선
		P("RobeFront", Vector3.new(0.14, hipY - 0.6, 0.06), CFrame.new(0.18, (hipY + 0.6) / 2, -0.7) * CFrame.Angles(math.rad(8), 0, 0), trim, FAB)
	end

	-------------------------------------------------- 상체
	local chestY = hipY + 1.15
	-- 몸통: 어깨선(가로 원기둥) → 가슴(넓음) → 허리(좁음). 위에서 보면 납작한 타원이라 풍선처럼 부풀지 않는다
	local D = st.burly and 1.08 or 1 -- 몸 두께 배율
	local torso = ecyl("Torso", Vector3.new(1.76 * W, 1.5, 0.96 * D), CFrame.new(0, chestY + 0.12, 0), robe)
	torso.CanCollide = true
	torso.CanQuery = true
	ecyl("Shoulders", Vector3.new(2.06 * W, 0.46, 0.96 * D), CFrame.new(0, chestY + 0.8, 0.02), robe, FAB, true)
	ecyl("Waist", Vector3.new(1.5 * W, 0.9, 0.86 * D), CFrame.new(0, hipY + 0.5, 0), robe)
	local front = -0.48 * D -- 가슴 앞면
	-- 교령: 속옷 깃 + 겉깃 (V자)
	P("InnerCollar", Vector3.new(0.4, 0.34, 0.06), CFrame.new(0, chestY + 0.82, front - 0.01), inner, FAB)
	for _, sx in ipairs({ -1, 1 }) do
		-- 깃: 목 옆에서 가슴 가운데로 비스듬히
		P("Collar", Vector3.new(0.2, 1.05, 0.06), CFrame.new(sx * 0.2, chestY + 0.52, front - 0.02) * CFrame.Angles(math.rad(-4), 0, math.rad(sx * -26)), trim, FAB)
	end
	-- 허리띠 + 매듭 끈
	ecyl("Sash", Vector3.new(1.58 * W, 0.38, 0.92 * D), CFrame.new(0, hipY + 0.25, 0), sash)
	if not sitting then
		for _, dx in ipairs({ -0.12, 0.14 }) do
			P("SashTail", Vector3.new(0.18, 1.1, 0.06), CFrame.new(-0.42 + dx, hipY - 0.3, front - 0.06) * CFrame.Angles(math.rad(6), 0, math.rad(dx * 30)), sash, FAB)
		end
		ell("SashKnot", Vector3.new(0.3, 0.26, 0.16), CFrame.new(-0.4, hipY + 0.22, front - 0.02), sash)
	end
	if st.vest then
		-- 가죽 조끼
		ecyl("Vest", Vector3.new(1.84 * W, 1.4, 1.02 * D), CFrame.new(0, chestY + 0.15, 0), st.vest, LEATHER)
		for _, sx in ipairs({ -1, 1 }) do
			P("VestStrap", Vector3.new(0.22, 0.6, 0.08), CFrame.new(sx * 0.4, chestY + 0.95, -0.42), shade(st.vest, 0.7), LEATHER)
		end
	end
	if st.apron then
		P("ApronTop", Vector3.new(1.0 * W, 1.0, 0.06), CFrame.new(0, chestY - 0.05, front - 0.04), st.apron, FAB)
		if not sitting then
			P("Apron", Vector3.new(1.4 * W, hipY - 0.7, 0.08), CFrame.new(0, (hipY + 0.5) / 2 + 0.25, -0.86) * CFrame.Angles(math.rad(6), 0, 0), st.apron, FAB)
		end
	end
	if st.kasaya then
		-- 가사: 왼쪽 어깨에서 오른쪽 허리로 두른 붉은 천 + 금 고리
		P("Kasaya", Vector3.new(0.7, 2.6, 1.3), CFrame.new(0.05, chestY + 0.1, -0.05) * CFrame.Angles(0, 0, math.rad(38)), st.kasaya, FAB)
		ell("KasayaRing", Vector3.new(0.3, 0.3, 0.12), CFrame.new(-0.45, chestY + 0.55, front - 0.2), GOLD, METAL)
		for r = -1, 1 do
			P("KasayaLine", Vector3.new(0.72, 0.05, 1.32), CFrame.new(0.05, chestY + 0.1, -0.05) * CFrame.Angles(0, 0, math.rad(38)) * CFrame.new(0, r * 0.7, 0), GOLD, FAB)
		end
	end
	if st.patches then
		for i, pp in ipairs({ { -0.45, 0.3 }, { 0.5, -0.3 }, { 0.1, 0.7 } }) do
			P("Patch", Vector3.new(0.42, 0.38, 0.06), CFrame.new(pp[1], chestY + pp[2], front - 0.03) * CFrame.Angles(0, 0, math.rad(i * 17)), i % 2 == 0 and rgb(160, 120, 80) or rgb(90, 100, 70), FAB)
		end
	end

	-------------------------------------------------- 팔
	local shoulderY = chestY + 0.78
	local sleeve = st.bareArms and skin or robe
	local hands = {}
	for i, sx in ipairs({ -1, 1 }) do
		local sh = Vector3.new(sx * 1.13 * W, shoulderY, 0)
		local elbow, hand
		local holds = st.prop and i == 2 -- 오른손에 소품
		if sitting then
			-- 무릎 위에 손을 모은다 (선정인)
			elbow = Vector3.new(sx * 1.35 * W, shoulderY - 1.2, -0.35)
			hand = Vector3.new(sx * 0.32, hipY + 0.45, -1.05)
		elseif holds then
			elbow = Vector3.new(sx * 1.3 * W, shoulderY - 1.15, -0.25)
			hand = Vector3.new(sx * 1.15 * W, shoulderY - 1.75, -1.05)
		else
			-- 공수: 배 앞에서 두 손을 모은다
			elbow = Vector3.new(sx * 1.3 * W, shoulderY - 1.2, -0.15)
			hand = Vector3.new(sx * (st.prop and 0.35 or 0.15), shoulderY - 1.62, -0.85)
		end
		local aw = st.bareArms and W or 1 -- 맨팔(대장장이)만 굵게
		joint("ShoulderJoint", sh, 0.56 * aw, sleeve)
		limb("UpperArm", sh, elbow, 0.48 * aw, sleeve, st.bareArms and SM or FAB)
		joint("Elbow", elbow, 0.46 * aw, sleeve, st.bareArms and SM or FAB)
		limb("Forearm", elbow, hand, 0.4 * aw, sleeve, st.bareArms and SM or FAB)
		if not st.bareArms then
			-- 넓은 소매: 아래팔 끝에서 늘어진 천
			local dir = (hand - elbow).Unit
			local cuffAt = elbow + dir * ((hand - elbow).Magnitude * 0.78)
			-- 소매는 손목 쪽으로 갈수록 넓어지고, 아래로 처진 자락은 얇은 천 한 장
			limb("Sleeve", elbow + dir * 0.2, cuffAt - dir * 0.15, 0.54, robe)
			limb("SleeveMouth", cuffAt - dir * 0.2, cuffAt + dir * 0.2, 0.64, robe)
			P("SleeveDrape", Vector3.new(0.5, 0.7, 0.07), CFrame.lookAt(cuffAt, cuffAt + dir) * CFrame.new(0, -0.38, 0.05), robe, FAB)
			limb("Cuff", cuffAt + dir * 0.18, cuffAt + dir * 0.28, 0.68, trim)
		else
			limb("Bracer", elbow + (hand - elbow) * 0.55, elbow + (hand - elbow) * 0.85, 0.56, rgb(70, 50, 36), LEATHER)
		end
		local h = ell("Hand", Vector3.new(0.34, 0.4, 0.42), CFrame.new(hand), st.gloves or skin, SM)
		hands[i] = h
	end

	-------------------------------------------------- 머리
	local headY = chestY + 1.74
	local headStart = #model:GetChildren() -- 여기부터 만든 머리 파트는 마지막에 작게 줄인다
	cyl("Neck", Vector3.new(0.4, 0.45, 0.4), CFrame.new(0, chestY + 1.12, 0), skin, SM)
	local head = ell("Head", Vector3.new(1.08, 1.24, 1.14), CFrame.new(0, headY, 0), skin, SM)
	head.CanQuery = true
	ell("Jaw", Vector3.new(0.88, 0.55, 0.92), CFrame.new(0, headY - 0.35, -0.08), skin, SM)
	ell("Nose", Vector3.new(0.18, 0.26, 0.2), CFrame.new(0, headY - 0.08, -0.55), shade(skin, 0.94), SM)
	for _, sx in ipairs({ -1, 1 }) do
		ell("Ear", Vector3.new(0.13, 0.32, 0.22), CFrame.new(sx * 0.54, headY - 0.02, 0.02), skin, SM)
		-- 눈: 흰자 + 눈동자 + 반사광 (노인은 가늘게 감은 눈)
		local e = CFrame.new(sx * 0.22, headY + 0.08, -0.49)
		if st.old and sitting then
			P("EyeLine", Vector3.new(0.22, 0.04, 0.05), e * CFrame.Angles(0, 0, math.rad(sx * -8)), BLACK, SM)
		else
			ell("EyeWhite", Vector3.new(0.22, st.female and 0.2 or 0.17, 0.1), e, WHITE, SM)
			ell("Iris", Vector3.new(0.13, 0.15, 0.08), e * CFrame.new(0, -0.005, -0.035), rgb(50, 34, 26), SM)
			P("Glint", Vector3.new(0.04, 0.04, 0.03), e * CFrame.new(-sx * 0.03, 0.035, -0.07), WHITE, Mat.Neon, "ball")
		end
		local browColor = (st.old and (st.beardColor or WHITE)) or hair
		ell("Brow", Vector3.new(0.3, st.old and 0.1 or 0.07, 0.08), e * CFrame.new(sx * 0.01, 0.17, -0.01) * CFrame.Angles(0, 0, math.rad(sx * (st.old and -10 or 12))), browColor, SM)
	end
	if st.female then
		ell("Lips", Vector3.new(0.2, 0.07, 0.06), CFrame.new(0, headY - 0.36, -0.48), rgb(200, 90, 90), SM)
		for _, sx in ipairs({ -1, 1 }) do
			ell("Blush", Vector3.new(0.18, 0.1, 0.04), CFrame.new(sx * 0.3, headY - 0.18, -0.45), rgb(240, 160, 150), SM).Transparency = 0.35
		end
	else
		ell("Mouth", Vector3.new(0.26, 0.05, 0.06), CFrame.new(0, headY - 0.36, -0.48), shade(skin, 0.55), SM)
	end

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

	-- 머리 전체(얼굴·머리카락·수염·관)를 목 위를 기준으로 줄여 몸 비례를 키운다 (풍선 같은 큰 머리 방지)
	do
		local HEAD_K = 0.86
		local pivot = base * CFrame.new(0, chestY + 1.1, 0)
		local kids = model:GetChildren()
		for i = headStart + 1, #kids do
			local p = kids[i]
			if p:IsA("BasePart") and p.Name ~= "Neck" then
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
		local c = CFrame.new(0.1, backY, 0.58) * CFrame.Angles(0, 0, math.rad(35))
		P("BackScabbard", Vector3.new(0.18, 2.8, 0.3), c, rgb(50, 36, 30), LEATHER)
		P("BackGuard", Vector3.new(0.5, 0.1, 0.3), c * CFrame.new(0, 1.45, 0), GOLD, METAL)
		P("BackGrip", Vector3.new(0.14, 0.7, 0.14), c * CFrame.new(0, 1.85, 0), rgb(40, 30, 26), LEATHER)
		P("BackStrap", Vector3.new(0.18, 2.6, 0.06), CFrame.new(0, chestY + 0.3, front - 0.04) * CFrame.Angles(0, 0, math.rad(-35)), rgb(70, 50, 36), LEATHER)
	elseif st.back == "bundle" then
		ell("Bundle", Vector3.new(1.3, 0.9, 0.7), CFrame.new(0, backY + 0.2, 0.68), rgb(110, 150, 90), FAB)
		ell("BundleKnot", Vector3.new(0.3, 0.3, 0.3), CFrame.new(0, backY + 0.75, 0.52), rgb(110, 150, 90), FAB)
	elseif st.back == "gourd" then
		ell("Gourd", Vector3.new(0.7, 0.8, 0.7), CFrame.new(0.6, hipY - 0.2, 0.55), rgb(200, 150, 60), WOOD)
		ell("GourdTop", Vector3.new(0.5, 0.5, 0.5), CFrame.new(0.6, hipY + 0.35, 0.55), rgb(200, 150, 60), WOOD)
		cyl("GourdCord", Vector3.new(0.52, 0.08, 0.52), CFrame.new(0.6, hipY + 0.12, 0.55), RED, FAB)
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
