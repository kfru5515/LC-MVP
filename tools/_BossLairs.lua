-- 개발용: 지역 보스 거처 꾸미기 (Studio 편집 모드에서 실행)
--   local L = require(game.ServerStorage._BossLairs)  L.build()
-- 자리는 MonsterData의 lair를 따른다. 가운데(반지름 20)는 보스가 내려찍는 자리라 비워 둔다.
--   boss_bandit   흑호채(黑虎寨): 목책 울타리, 천막, 모닥불, 무기대, 범 가죽 깃발 (지금은 짓지 않는다)
--   boss_tiger    백호굴(白虎窟): 둥글게 둘러선 바위, 동굴 입구, 흩어진 뼈
--   boss_jiangshi 천년고분(千年古墳): 봉분, 비석, 깨진 관, 부적 말뚝, 푸른 귀화
--   boss_serpent  독룡담(毒龍潭): 초록 독물 못, 독안개, 말라 죽은 나무, 허물, 뼈 무더기, 빛나는 독버섯, 귀문 독 항아리
--   boss_bloodtao 혈운관(血雲觀): 협곡 바닥을 평평하게 고른 뒤 무너진 도관 — 패방, 반쯤 무너진 정전, 핏빛 향로,
--                 깨진 태극 바닥, 귀문 깃발, 쓰러진 곤륜 비석, 붉은 불꽃 팔괘 기둥
local L = {}
local Mat = Enum.Material

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new(shape == "wedge" and "WedgePart" or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "ball" then
		p.Shape = Enum.PartType.Ball
	end
	p.Name = name or "Part"
	p.CastShadow = size.Magnitude > 8
	p.CanCollide = size.Magnitude > 4
	p.Parent = parent
	return p
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function groundY(x, z)
	local r = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y or 2
end
-- 중심에서 각도 a(라디안), 거리 d 떨어진 땅 위 (중심을 바라본다)
local function ring(c, a, d, yOff)
	local x, z = c.X + math.cos(a) * d, c.Z + math.sin(a) * d
	local y = groundY(x, z) + (yOff or 0)
	return CFrame.lookAt(Vector3.new(x, y, z), Vector3.new(c.X, y, c.Z))
end

local function light(part, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright or 1.5, false
	l.Parent = part
end

local function fire(part, color, size)
	local f = Instance.new("Fire")
	f.Color = color or Color3.fromRGB(255, 120, 50)
	f.SecondaryColor = Color3.fromRGB(120, 30, 10)
	f.Size = size or 5
	f.Heat = 9
	f.Parent = part
end

local function sign(parent, cf, size, text, bg, fg)
	local p = P(parent, size, cf, bg, Mat.Wood, "Sign")
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.4
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.Antique
	t.TextColor3 = fg
	t.Parent = g
	return p
end

---------------------------------------------------------------- 흑호채 (산적왕)
local function bandit(m, c)
	local WOOD = Color3.fromRGB(96, 70, 46)
	local DARKW = Color3.fromRGB(64, 46, 32)
	-- 목책: 반지름 32, 남쪽(입구) 40도를 비운다
	for i = 0, 43 do
		local a = i / 44 * math.pi * 2
		local deg = math.deg(a) % 360
		if not (deg > 70 and deg < 110) then
			local cf = ring(c, a, 32)
			local h = 9 + (i % 3) * 1.2
			P(m, Vector3.new(1.6, h, 1.6), cf * CFrame.new(0, h / 2 - 1, 0), i % 2 == 0 and WOOD or DARKW, Mat.Wood, "Stake")
			P(m, Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(0, h - 0.6, 0) * CFrame.Angles(0, math.rad(45), math.rad(45)), DARKW, Mat.Wood, "StakeTip")
		end
	end
	-- 입구 문루 + 현판
	local gate = ring(c, math.rad(90), 32)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(2.2, 16, 2.2), gate * CFrame.new(sx * 7, 7, 0), DARKW, Mat.Wood, "GatePost")
	end
	P(m, Vector3.new(17, 1.6, 2.4), gate * CFrame.new(0, 14.6, 0), DARKW, Mat.Wood, "GateBeam")
	sign(m, gate * CFrame.new(0, 12, 1.3) * CFrame.Angles(0, math.pi, 0), Vector3.new(9, 2.6, 0.3), "黑虎寨", Color3.fromRGB(30, 24, 20), Color3.fromRGB(230, 170, 60))
	-- 천막 3개 (안쪽 둘레)
	for _, deg in ipairs({ 200, 270, 330 }) do
		local cf = ring(c, math.rad(deg), 25) * CFrame.Angles(0, math.pi, 0)
		local col = deg == 270 and Color3.fromRGB(120, 40, 30) or Color3.fromRGB(150, 130, 100)
		for _, s in ipairs({ -1, 1 }) do
			P(m, Vector3.new(9, 6, 4), cf * CFrame.new(0, 3, s * 2) * CFrame.Angles(0, s == 1 and math.pi or 0, 0), col, Mat.Fabric, "Tent", "wedge")
		end
		P(m, Vector3.new(0.4, 7, 0.4), cf * CFrame.new(-4.6, 3.5, 0), DARKW, Mat.Wood, "TentPole")
		P(m, Vector3.new(0.4, 7, 0.4), cf * CFrame.new(4.6, 3.5, 0), DARKW, Mat.Wood, "TentPole")
	end
	-- 범 가죽 깃발 (뒤쪽 가운데)
	local fl = ring(c, math.rad(270), 29)
	P(m, Vector3.new(0.9, 24, 0.9), fl * CFrame.new(0, 12, 0), DARKW, Mat.Wood, "FlagPole")
	local hide = P(m, Vector3.new(6, 8, 0.3), fl * CFrame.new(3, 18, 0), Color3.fromRGB(214, 130, 50), Mat.Fabric, "TigerHide")
	for j = -1, 1 do
		P(m, Vector3.new(0.6, 8, 0.32), hide.CFrame * CFrame.new(j * 1.8, 0, 0), Color3.fromRGB(30, 24, 20), Mat.Fabric, "HideStripe")
	end
	-- 모닥불 둘 + 무기대 + 술독
	for _, deg in ipairs({ 140, 20 }) do
		local cf = ring(c, math.rad(deg), 24)
		for k = 0, 5 do
			P(m, Vector3.new(1, 1, 1), cf * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(1.6, 0.4, 0), Color3.fromRGB(80, 76, 72), Mat.Rock, "FireStone", "ball")
		end
		local logs = P(m, Vector3.new(2.6, 0.6, 0.6), cf * CFrame.new(0, 0.4, 0), DARKW, Mat.Wood, "FireLog")
		fire(logs, nil, 5)
		light(logs, Color3.fromRGB(255, 140, 70), 22, 1.6)
	end
	for _, deg in ipairs({ 170, 240, 300, 0 }) do
		local cf = ring(c, math.rad(deg), 28)
		P(m, Vector3.new(2.4, 2.4, 2.4), cf * CFrame.new(0, 1.2, 0), Color3.fromRGB(110, 84, 54), Mat.WoodPlanks, "Crate")
		P(m, Vector3.new(1.8, 2.2, 1.8), cf * CFrame.new(2.6, 1.1, 0), Color3.fromRGB(90, 60, 40), Mat.Wood, "WineJar", "ball")
	end
	local rack = ring(c, math.rad(230), 27)
	P(m, Vector3.new(6, 0.4, 0.4), rack * CFrame.new(0, 4, 0), DARKW, Mat.Wood, "RackBar")
	for k = -1, 1 do
		P(m, Vector3.new(0.3, 5, 0.6), rack * CFrame.new(k * 2, 2.5, -0.3) * CFrame.Angles(0, 0, math.rad(8)), Color3.fromRGB(160, 160, 170), Mat.Metal, "RackBlade")
	end
end

---------------------------------------------------------------- 백호굴 (백호왕)
local function tiger(m, c)
	local ROCK = Color3.fromRGB(150, 146, 138)
	local MOSS = Color3.fromRGB(98, 112, 80)
	-- 둘러선 바위 (입구 쪽 60도는 비운다)
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		local deg = math.deg(a) % 360
		if not (deg > 60 and deg < 120) then
			local s = 7 + (i * 37 % 5)
			local cf = ring(c, a, 30 + (i % 2) * 3, s * 0.3) * CFrame.Angles(math.rad(i * 13 % 20), math.rad(i * 47), math.rad(i * 29 % 15))
			P(m, Vector3.new(s, s * 1.3, s * 0.9), cf, i % 3 == 0 and MOSS or ROCK, Mat.Rock, "DenRock")
		end
	end
	-- 동굴 입구 (뒤쪽): 큰 바위 둘 위에 덮개 바위, 안은 어두운 구멍
	local cave = ring(c, math.rad(270), 36)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(8, 16, 10), cave * CFrame.new(sx * 8, 7, 0) * CFrame.Angles(0, 0, math.rad(sx * -6)), ROCK, Mat.Rock, "CaveWall")
	end
	P(m, Vector3.new(26, 7, 12), cave * CFrame.new(0, 16, 0) * CFrame.Angles(math.rad(4), 0, 0), ROCK, Mat.Rock, "CaveRoof")
	P(m, Vector3.new(9, 13, 1), cave * CFrame.new(0, 6.5, 3), Color3.fromRGB(14, 12, 12), Mat.SmoothPlastic, "CaveDark")
	sign(m, cave * CFrame.new(0, 20.6, -5.8) * CFrame.Angles(0, math.pi, 0), Vector3.new(9, 2.6, 0.3), "白虎窟", Color3.fromRGB(70, 66, 62), Color3.fromRGB(230, 236, 245))
	-- 흩어진 뼈와 해골
	for i = 0, 9 do
		local a = i * 2.4
		local cf = ring(c, a, 21 + (i % 4) * 2, 0.3) * CFrame.Angles(0, a * 3, math.rad(80))
		P(m, Vector3.new(0.5, 2.6, 0.5), cf, Color3.fromRGB(226, 218, 196), Mat.SmoothPlastic, "Bone")
	end
	for _, deg in ipairs({ 30, 200 }) do
		P(m, Vector3.new(1.8, 1.6, 2), ring(c, math.rad(deg), 23, 0.8), Color3.fromRGB(226, 218, 196), Mat.SmoothPlastic, "Skull", "ball")
	end
	-- 할퀸 자국 난 고목 둥치
	local stump = ring(c, math.rad(160), 26)
	P(m, Vector3.new(4.5, 6, 4.5), stump * CFrame.new(0, 3, 0), Color3.fromRGB(90, 66, 44), Mat.Wood, "Stump")
	for k = -1, 1 do
		P(m, Vector3.new(0.2, 3.4, 0.3), stump * CFrame.new(k * 0.7, 3.4, -2.3) * CFrame.Angles(0, 0, math.rad(12)), Color3.fromRGB(200, 170, 120), Mat.Wood, "ClawMark")
	end
end

---------------------------------------------------------------- 천년고분 (천년 강시)
local function jiangshi(m, c)
	local STONE = Color3.fromRGB(110, 112, 116)
	local GHOST = Color3.fromRGB(110, 255, 170)
	-- 뒤쪽 큰 봉분 + 무덤 문
	local mound = ring(c, math.rad(270), 40)
	P(m, Vector3.new(40, 22, 30), mound * CFrame.new(0, 2, 6), Color3.fromRGB(84, 96, 72), Mat.Grass, "Mound", "ball")
	P(m, Vector3.new(12, 12, 3), mound * CFrame.new(0, 6, -7), STONE, Mat.Slate, "TombGateFrame")
	P(m, Vector3.new(8, 10, 1), mound * CFrame.new(0, 5, -8.4), Color3.fromRGB(16, 20, 18), Mat.SmoothPlastic, "TombDark")
	sign(m, mound * CFrame.new(0, 13.4, -8.7) * CFrame.Angles(0, math.pi, 0), Vector3.new(10, 2.6, 0.3), "千年古墳", Color3.fromRGB(60, 62, 66), Color3.fromRGB(220, 230, 220))
	-- 비석 둘레 (입구 쪽은 비운다)
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		local deg = math.deg(a) % 360
		if not (deg > 65 and deg < 115) and not (deg > 250 and deg < 290) then
			local cf = ring(c, a, 28) * CFrame.Angles(math.rad((i % 3 - 1) * 8), 0, math.rad((i % 2) * 6 - 3))
			P(m, Vector3.new(3, 5, 0.9), cf * CFrame.new(0, 2.2, 0), STONE, Mat.Slate, "Tombstone")
			P(m, Vector3.new(3.6, 0.6, 1.2), cf * CFrame.new(0, 4.9, 0), STONE, Mat.Slate, "TombCap")
		end
	end
	-- 깨진 관 셋
	for _, deg in ipairs({ 20, 160, 215 }) do
		local cf = ring(c, math.rad(deg), 23, 0.6) * CFrame.Angles(0, math.rad(deg), 0)
		P(m, Vector3.new(3, 1.6, 7), cf, Color3.fromRGB(70, 46, 36), Mat.Wood, "Coffin")
		P(m, Vector3.new(3.2, 0.4, 7.2), cf * CFrame.new(1.6, 0.9, 0.8) * CFrame.Angles(0, 0.3, math.rad(35)), Color3.fromRGB(86, 58, 44), Mat.Wood, "CoffinLid")
		P(m, Vector3.new(0.9, 1.4, 0.05), cf * CFrame.new(0, 0.85, -1), Color3.fromRGB(240, 210, 80), Mat.Fabric, "Talisman")
	end
	-- 부적 말뚝 + 푸른 귀화 등
	for i = 0, 5 do
		local cf = ring(c, i / 6 * math.pi * 2 + 0.3, 33)
		P(m, Vector3.new(0.6, 7, 0.6), cf * CFrame.new(0, 3.5, 0), Color3.fromRGB(50, 40, 34), Mat.Wood, "TalismanPost")
		for k = 0, 2 do
			P(m, Vector3.new(0.7, 1.3, 0.05), cf * CFrame.new(0, 5.6 - k * 1.4, -0.33) * CFrame.Angles(0, 0, math.rad(k * 7 - 7)), Color3.fromRGB(240, 210, 80), Mat.Fabric, "Talisman")
		end
		local orb = P(m, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(0, 7.8, 0), GHOST, Mat.Neon, "GhostFire", "ball")
		orb.Transparency = 0.2
		fire(orb, GHOST, 3)
		light(orb, GHOST, 18, 1.4)
	end
end

---------------------------------------------------------------- 독룡담 (만독사왕)
local function serpent(m, c)
	local TOX = Color3.fromRGB(130, 230, 70)
	local BONE = Color3.fromRGB(220, 210, 180)
	local DEAD = Color3.fromRGB(70, 60, 52)
	-- 뒤쪽 독물 못 (지름 30) + 못가 바위 + 피어오르는 독안개
	local pond = ring(c, math.rad(270), 38)
	local water = P(m, Vector3.new(0.6, 30, 30), pond * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), TOX, Mat.Neon, "PoisonPond", "cyl")
	water.Transparency = 0.35
	water.CanCollide = false
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Color = ColorSequence.new(TOX)
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 1) })
	mist.Size = NumberSequence.new(4, 10)
	mist.Lifetime = NumberRange.new(4, 6)
	mist.Rate = 5
	mist.Speed = NumberRange.new(0.5, 1.5)
	mist.SpreadAngle = Vector2.new(60, 60)
	mist.EmissionDirection = Enum.NormalId.Right
	mist.LightEmission = 0.4
	mist.Parent = water
	light(water, TOX, 40, 1.2)
	for i = 0, 9 do
		local a = i / 10 * math.pi * 2
		local cf = pond * CFrame.new(math.cos(a) * 16, 0, math.sin(a) * 16) * CFrame.Angles(math.rad(i * 37), math.rad(i * 53), 0)
		P(m, Vector3.new(3 + i % 3, 2 + i % 2, 3), cf, Color3.fromRGB(70, 74, 64), Mat.Slate, "PondRock")
	end
	sign(m, ring(c, math.rad(270), 20, 5) * CFrame.Angles(0, math.pi, 0), Vector3.new(10, 2.6, 0.3), "毒龍潭", Color3.fromRGB(40, 50, 36), Color3.fromRGB(180, 255, 130))
	P(m, Vector3.new(0.6, 6, 0.6), ring(c, math.rad(270), 20, 2), DEAD, Mat.Wood, "SignPost")
	-- 말라 죽은 나무 다섯 (가지 둘)
	for i, deg in ipairs({ 30, 110, 160, 210, 330 }) do
		local cf = ring(c, math.rad(deg), 34 + (i % 2) * 6)
		local h = 12 + i % 3 * 3
		P(m, Vector3.new(1.4, h, 1.4), cf * CFrame.new(0, h / 2 - 0.5, 0) * CFrame.Angles(0, 0, math.rad(i * 3 - 6)), DEAD, Mat.Wood, "DeadTrunk")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.6, 6, 0.6), cf * CFrame.new(sx * 1.8, h * 0.75, 0) * CFrame.Angles(0, 0, math.rad(sx * -45)), DEAD, Mat.Wood, "DeadBranch")
		end
	end
	-- 거대한 허물 (반투명 마디 고리)
	local skin = ring(c, math.rad(60), 28, 1)
	for k = 0, 7 do
		local seg = P(m, Vector3.new(3.6 - k * 0.3, 3.6 - k * 0.3, 2.6), skin * CFrame.Angles(0, math.rad(90 + k * 12), 0) * CFrame.new(0, 0, k * 2.4), Color3.fromRGB(220, 214, 170), Mat.SmoothPlastic, "ShedSkin", "ball")
		seg.Transparency = 0.45
		seg.CanCollide = false
	end
	-- 뼈 무더기 + 빛나는 독버섯
	for i = 0, 5 do
		local cf = ring(c, i / 6 * math.pi * 2 + 0.4, 25, 0.6)
		P(m, Vector3.new(1.6, 1.6, 1.6), cf, BONE, Mat.SmoothPlastic, "Skull", "ball")
		P(m, Vector3.new(0.4, 0.4, 3), cf * CFrame.new(1.4, -0.3, 0.4) * CFrame.Angles(0, math.rad(40), 0), BONE, Mat.SmoothPlastic, "Bone")
		local cap = P(m, Vector3.new(1.6, 0.8, 1.6), ring(c, i / 6 * math.pi * 2 + 0.9, 30, 1.6), Color3.fromRGB(180, 60, 200), Mat.Neon, "ToxicCap", "ball")
		light(cap, Color3.fromRGB(190, 90, 255), 10, 0.8)
		P(m, Vector3.new(0.5, 1.6, 0.5), ring(c, i / 6 * math.pi * 2 + 0.9, 30, 0.8), Color3.fromRGB(230, 220, 200), Mat.SmoothPlastic, "ToxicStem")
	end
	-- 귀문이 새겨진 독 항아리 셋 (마교가 독을 짜 가던 자리)
	for _, deg in ipairs({ 240, 255, 290 }) do
		local cf = ring(c, math.rad(deg), 26, 1.4)
		P(m, Vector3.new(2.4, 2.8, 2.4), cf, Color3.fromRGB(60, 36, 30), Mat.Slate, "PoisonJar", "ball")
		local mark = P(m, Vector3.new(1, 1, 0.1), cf * CFrame.new(0, 0.3, -1.2), Color3.fromRGB(200, 30, 30), Mat.Neon, "GuimunMark")
		mark.CanCollide = false
	end
end

---------------------------------------------------------------- 혈운관 (혈운도인)
local function bloodtao(m, c)
	local RED = Color3.fromRGB(150, 24, 34)
	local BLACKWOOD = Color3.fromRGB(36, 28, 30)
	local STONE = Color3.fromRGB(150, 146, 140)
	-- 협곡 바닥 고르기: 반지름 44 원을 높이 c.Y로 (위는 비우고 아래는 채운다)
	local T = workspace.Terrain
	T:FillCylinder(CFrame.new(c.X, c.Y + 30, c.Z), 60, 44, Mat.Air)
	T:FillCylinder(CFrame.new(c.X, c.Y - 6, c.Z), 12, 44, Mat.Ground)
	T:FillCylinder(CFrame.new(c.X, c.Y - 0.5, c.Z), 1, 44, Mat.Mud)
	-- 패방 (입구, 남쪽) + 현판
	local gate = ring(c, math.rad(90), 40)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(2, 16, 2), gate * CFrame.new(sx * 8, 8, 0), BLACKWOOD, Mat.Wood, "GatePillar")
	end
	P(m, Vector3.new(22, 1.6, 3), gate * CFrame.new(0, 15.6, 0), RED, Mat.Wood, "GateBeam")
	P(m, Vector3.new(24, 1, 4), gate * CFrame.new(0, 16.8, 0), BLACKWOOD, Mat.Slate, "GateRoof")
	sign(m, gate * CFrame.new(0, 13.4, -1.6) * CFrame.Angles(0, math.pi, 0), Vector3.new(9, 2.4, 0.3), "血雲觀", Color3.fromRGB(30, 20, 22), Color3.fromRGB(230, 70, 70))
	-- 반쯤 무너진 정전 (북쪽): 기단 + 기둥(몇 개는 부러짐) + 기울어진 지붕
	local hall = ring(c, math.rad(270), 40)
	P(m, Vector3.new(30, 2, 16), hall * CFrame.new(0, 1, 0), STONE, Mat.Slate, "HallBase")
	for i = -2, 2 do
		local broken = i == 1 or i == -2
		local h = broken and 5 or 11
		P(m, Vector3.new(1.6, h, 1.6), hall * CFrame.new(i * 6, 2 + h / 2, -6), RED, Mat.Wood, "HallPillar")
	end
	P(m, Vector3.new(26, 10, 1), hall * CFrame.new(0, 7, 6), Color3.fromRGB(70, 50, 48), Mat.WoodPlanks, "HallWall")
	P(m, Vector3.new(30, 1.2, 14), hall * CFrame.new(-3, 13, 0) * CFrame.Angles(math.rad(8), 0, math.rad(-9)), BLACKWOOD, Mat.Slate, "BrokenRoof")
	-- 핏빛 향로 (정전 앞)
	local censer = ring(c, math.rad(270), 26)
	P(m, Vector3.new(4.4, 3, 4.4), censer * CFrame.new(0, 1.5, 0), Color3.fromRGB(70, 56, 40), Mat.Metal, "Censer", "cyl").CFrame = censer * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90))
	local flame = P(m, Vector3.new(2, 0.6, 2), censer * CFrame.new(0, 3.2, 0), RED, Mat.Neon, "CenserFire")
	fire(flame, Color3.fromRGB(255, 40, 40), 6)
	light(flame, Color3.fromRGB(255, 60, 60), 30, 2)
	-- 깨진 태극 바닥 (가운데, 판 몇 장)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local tile = P(m, Vector3.new(7, 0.4, 5), CFrame.new(c.X + math.cos(a) * 11, c.Y + 0.15, c.Z + math.sin(a) * 11) * CFrame.Angles(0, -a, math.rad((i % 3 - 1) * 3)), i % 2 == 0 and Color3.fromRGB(40, 34, 36) or Color3.fromRGB(200, 196, 190), Mat.Slate, "TaijiTile")
		tile.CanCollide = false
	end
	-- 팔괘 기둥 여덟 + 붉은 불꽃 (입구·정전 쪽은 비운다)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2 + math.pi / 8
		local cf = ring(c, a, 30)
		P(m, Vector3.new(1.8, 8, 1.8), cf * CFrame.new(0, 4, 0), Color3.fromRGB(56, 50, 52), Mat.Slate, "BaguaPillar")
		local f = P(m, Vector3.new(1.4, 0.4, 1.4), cf * CFrame.new(0, 8.2, 0), RED, Mat.Neon, "BaguaFire")
		fire(f, Color3.fromRGB(255, 50, 50), 3.5)
	end
	-- 귀문 깃발 넷 + 쓰러진 곤륜 비석 둘
	for _, deg in ipairs({ 45, 135, 225, 315 }) do
		local cf = ring(c, math.rad(deg), 37)
		P(m, Vector3.new(0.5, 14, 0.5), cf * CFrame.new(0, 7, 0), BLACKWOOD, Mat.Wood, "BannerPole")
		local flag = P(m, Vector3.new(0.15, 7, 3.4), cf * CFrame.new(0, 10, 1.8), Color3.fromRGB(110, 14, 22), Mat.Fabric, "GuimunBanner")
		flag.CanCollide = false
		local mark = P(m, Vector3.new(0.2, 2, 2), cf * CFrame.new(0, 10.5, 1.8), Color3.fromRGB(20, 10, 10), Mat.SmoothPlastic, "GuimunMark")
		mark.CanCollide = false
	end
	for _, deg in ipairs({ 160, 20 }) do
		local cf = ring(c, math.rad(deg), 24, 0.7) * CFrame.Angles(math.rad(80), math.rad(deg), 0)
		P(m, Vector3.new(4, 8, 1.2), cf, STONE, Mat.Slate, "FallenStele")
	end
end

-- 만독사왕·혈운도인은 던전(tools/_Dungeons.lua) 보스 방으로 옮겼다. serpent·bloodtao는 그 장식의 원본으로 남겨 둔다.
local BUILD = { boss_tiger = tiger, boss_jiangshi = jiangshi } -- 흑호채(bandit)는 뺐다: 제갈세가 옆 목책 울타리가 필요 없다는 의견

-- 거처 하나만 다시 지으려면 L.build({ boss_serpent = true })
function L.build(only)
	local MonsterData = require(game.ReplicatedStorage.MonsterData:Clone())
	local world = workspace:FindFirstChild("World")
	local f = world:FindFirstChild("BossLairs") or Instance.new("Folder")
	f.Name = "BossLairs"
	f.Parent = world
	local out = {}
	for id, fn in pairs(BUILD) do
		local d = MonsterData[id]
		if d and d.lair and (not only or only[id]) then
			local old = f:FindFirstChild(id)
			if old then
				old:Destroy()
			end
			local m = Instance.new("Model")
			m.Name = id
			m.Parent = f
			local c = Vector3.new(d.lair.X, groundY(d.lair.X, d.lair.Z), d.lair.Z)
			if id == "boss_bloodtao" then
				c = Vector3.new(c.X, 36, c.Z) -- 협곡 바닥 높이로 고른다
			end
			fn(m, c)
			table.insert(out, id .. " " .. #m:GetDescendants())
		end
	end
	return table.concat(out, ", ")
end

return L
