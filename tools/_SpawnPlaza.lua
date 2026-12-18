-- 개발용 (ServerStorage > _SpawnPlaza): 낙양성 시작 광장 꾸미기 (Studio 편집 모드에서 실행)
--   require(game.ServerStorage._SpawnPlaza).build()
-- workspace.World.낙양성.SpawnPlaza 를 지우고 다시 짓는다.
-- 광장(Ground.Plaza): 가운데 (-38, 2), 크기 124 x 92, 윗면 y = -0.85 / 시작 자리(SpawnLocation): (0, 0)

local M = {}
local Mat = Enum.Material

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local GOLD = rgb(214, 170, 70)
local LACQUER = rgb(160, 40, 32)
local MARBLE = rgb(226, 220, 206)
local STONE = rgb(164, 158, 146)
local STONE_D = rgb(112, 106, 98)
local BRONZE = rgb(118, 92, 54)
local WOOD_D = rgb(66, 44, 30)

local FLOOR = -0.85 -- 광장 윗면
local CX, CZ = -38, 2 -- 광장 가운데

local function P(parent, size, cf, color, mat, name, small, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.Name = name or "Part"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if small then
		p.CastShadow = false
		p.CanCollide = false
	end
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end
local function cyl(parent, d, h, cf, color, mat, name, small)
	return P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, small, Enum.PartType.Cylinder)
end
local function ball(parent, d, cf, color, mat, name, small)
	return P(parent, Vector3.new(d, d, d), cf, color, mat, name, small, Enum.PartType.Ball)
end
local function light(part, range, bright, color)
	local l = Instance.new("PointLight")
	l.Range = range
	l.Brightness = bright
	l.Color = color or rgb(255, 180, 120)
	l.Shadows = false
	l.Parent = part
	return l
end
local function at(x, y, z)
	return CFrame.new(x, FLOOR + y, z)
end

---------------------------------------------------------------- 어도 (궁궐 계단 → 남문 큰길)
local function imperialWay(f)
	local z0, z1 = CZ - 44, CZ + 46
	local len = z1 - z0
	local mz = (z0 + z1) / 2
	P(f, Vector3.new(10, 0.12, len), at(CX, 0.06, mz), MARBLE, Mat.Marble, "ImperialWay", true)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.8, 0.14, len), at(CX + sx * 5.4, 0.07, mz), rgb(150, 120, 70), Mat.Slate, "WayBorder", true)
	end
	-- 가로 이음줄
	for z = z0 + 4, z1 - 4, 8 do
		P(f, Vector3.new(10, 0.13, 0.25), at(CX, 0.065, z), rgb(196, 188, 172), Mat.Marble, "WaySeam", true)
	end
end

---------------------------------------------------------------- 청동 정 (향로) + 받침 + 화단
local function ding(f)
	local m = Instance.new("Model")
	m.Name = "BronzeDing"
	m.Parent = f
	local c = at(CX, 0, CZ + 6)
	cyl(m, 22, 1.2, c * CFrame.new(0, 0.6, 0), STONE_D, Mat.Slate, "DingPlinth")
	cyl(m, 22.6, 0.3, c * CFrame.new(0, 1.3, 0), GOLD, Mat.Metal, "DingPlinthTrim", true)
	cyl(m, 16, 1.2, c * CFrame.new(0, 1.8, 0), MARBLE, Mat.Marble, "DingBase")
	cyl(m, 10, 1, c * CFrame.new(0, 2.9, 0), STONE, Mat.Slate, "DingStand")
	-- 세 다리 + 몸통 + 테두리 + 귀 두 개
	for k = 0, 2 do
		local a = k / 3 * math.pi * 2
		P(m, Vector3.new(0.9, 3.4, 0.9), c * CFrame.new(math.cos(a) * 2.6, 4.9, math.sin(a) * 2.6), BRONZE, Mat.Metal, "DingLeg")
	end
	cyl(m, 7.4, 4.2, c * CFrame.new(0, 8.4, 0), BRONZE, Mat.Metal, "DingBody")
	cyl(m, 8.2, 0.6, c * CFrame.new(0, 10.7, 0), rgb(96, 74, 44), Mat.Metal, "DingRim")
	cyl(m, 7.8, 0.6, c * CFrame.new(0, 6.6, 0), rgb(96, 74, 44), Mat.Metal, "DingBand")
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.5, 2.2, 2.4), c * CFrame.new(sx * 3.6, 11.8, 0), BRONZE, Mat.Metal, "DingEar")
	end
	-- 무늬 띠 (도철문 느낌의 금빛 점)
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		P(m, Vector3.new(0.9, 0.9, 0.2), c * CFrame.Angles(0, a, 0) * CFrame.new(0, 8.6, 3.72), GOLD, Mat.Metal, "DingMotif", true)
	end
	-- 향 연기 + 불빛
	local ash = cyl(m, 6.4, 0.3, c * CFrame.new(0, 10.6, 0), rgb(70, 62, 56), Mat.Sand, "DingAsh", true)
	for k = -1, 1 do
		P(m, Vector3.new(0.15, 3, 0.15), c * CFrame.new(k * 0.8, 12.1, k * 0.4), rgb(170, 60, 40), Mat.Wood, "IncenseStick", true)
	end
	local smoke = Instance.new("Smoke")
	smoke.Color = rgb(220, 214, 206)
	smoke.Opacity = 0.12
	smoke.RiseVelocity = 3
	smoke.Size = 2.4
	smoke.Parent = ash
	light(ash, 18, 1.2, rgb(255, 160, 90))
	local glow = Instance.new("ParticleEmitter")
	glow.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	glow.Color = ColorSequence.new(rgb(255, 190, 110))
	glow.LightEmission = 1
	glow.Size = NumberSequence.new(0.25, 0)
	glow.Lifetime = NumberRange.new(1.5, 2.5)
	glow.Rate = 6
	glow.Speed = NumberRange.new(1, 2)
	glow.SpreadAngle = Vector2.new(25, 25)
	glow.Parent = ash
	-- 둘레 화단 여섯 (어도 방향은 비운다)
	local FLOWERS = { rgb(232, 90, 110), rgb(250, 190, 70), rgb(240, 240, 230), rgb(190, 110, 200), rgb(240, 130, 60) }
	local rnd = Random.new(7)
	for _, deg in ipairs({ 0, 40, 140, 180, 220, 320 }) do
		local a = math.rad(deg)
		local p = c * CFrame.new(math.cos(a) * 15.5, 0, math.sin(a) * 15.5) * CFrame.Angles(0, -a, 0)
		P(m, Vector3.new(5, 1.4, 5), p * CFrame.new(0, 0.7, 0), STONE, Mat.Slate, "FlowerBed")
		P(m, Vector3.new(4.4, 0.2, 4.4), p * CFrame.new(0, 1.45, 0), rgb(84, 60, 44), Mat.Ground, "FlowerSoil", true)
		ball(m, 2.6, p * CFrame.new(0, 2.4, 0), rgb(84, 128, 62), Mat.LeafyGrass, "FlowerBush", true)
		for k = 1, 6 do
			ball(m, 0.9, p * CFrame.new(rnd:NextNumber(-1.8, 1.8), 2 + rnd:NextNumber(0, 1.6), rnd:NextNumber(-1.8, 1.8)), FLOWERS[rnd:NextInteger(1, #FLOWERS)], Mat.SmoothPlastic, "Flower", true)
		end
	end
end

---------------------------------------------------------------- 시작 자리 문양 (팔괘 원판)
local function spawnSeal(f)
	local m = Instance.new("Model")
	m.Name = "SpawnSeal"
	m.Parent = f
	local c = at(0, 0, 0)
	local function disc(d, y, color, mat, name)
		return cyl(m, d, 0.1, c * CFrame.new(0, y, 0), color, mat, name, true)
	end
	disc(19, 0.05, rgb(70, 64, 60), Mat.Slate, "SealRing")
	disc(17.6, 0.08, MARBLE, Mat.Marble, "SealStone")
	disc(16.4, 0.1, rgb(150, 120, 70), Mat.Slate, "SealLine")
	disc(15.8, 0.12, MARBLE, Mat.Marble, "SealStone2")
	-- 팔괘 막대 (8방향 × 3줄, 끊긴 줄 섞어서)
	for k = 0, 7 do
		local rot = c * CFrame.Angles(0, k * math.pi / 4, 0)
		for line = 0, 2 do
			local r = 5.2 + line * 0.9
			if (k + line) % 3 == 0 then
				for _, sx in ipairs({ -1, 1 }) do
					P(m, Vector3.new(1.1, 0.06, 0.4), rot * CFrame.new(sx * 0.8, 0.15, -r), GOLD, Mat.Metal, "Trigram", true)
				end
			else
				P(m, Vector3.new(2.8, 0.06, 0.4), rot * CFrame.new(0, 0.15, -r), GOLD, Mat.Metal, "Trigram", true)
			end
		end
	end
	-- 가운데 빛나는 태극 원
	local core = disc(4.2, 0.16, rgb(255, 222, 150), Mat.Neon, "SealCore")
	core.Transparency = 0.35
	disc(4.8, 0.14, GOLD, Mat.Metal, "SealCoreRim")
	light(core, 16, 0.8, rgb(255, 214, 150))
	local motes = Instance.new("ParticleEmitter")
	motes.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	motes.Color = ColorSequence.new(rgb(255, 226, 160))
	motes.LightEmission = 1
	motes.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.3, 0.3), NumberSequenceKeypoint.new(1, 0) })
	motes.Lifetime = NumberRange.new(2, 3.5)
	motes.Rate = 5
	motes.Speed = NumberRange.new(1.5, 3)
	motes.SpreadAngle = Vector2.new(10, 10)
	motes.Parent = core
end

---------------------------------------------------------------- 홍등 줄
local function lanternString(f, z, x0, x1, top, sag)
	local m = Instance.new("Model")
	m.Name = "LanternString"
	m.Parent = f
	for _, x in ipairs({ x0, x1 }) do
		P(m, Vector3.new(2.4, 1, 2.4), at(x, 0.5, z), STONE_D, Mat.Slate, "PoleBase")
		cyl(m, 0.9, top + 2, at(x, (top + 2) / 2 + 1, z), LACQUER, Mat.Wood, "Pole")
		ball(m, 1.4, at(x, top + 3.4, z), GOLD, Mat.Metal, "PoleCap")
	end
	local n = math.floor((x1 - x0) / 7)
	local function yAt(t)
		return top - sag * 4 * t * (1 - t)
	end
	local prev = Vector3.new(x0, FLOOR + yAt(0), z)
	for i = 1, n do
		local t = i / n
		local p = Vector3.new(x0 + (x1 - x0) * t, FLOOR + yAt(t), z)
		local mid = (prev + p) / 2
		P(m, Vector3.new(0.15, 0.15, (p - prev).Magnitude), CFrame.lookAt(mid, p), rgb(60, 40, 30), Mat.Fabric, "Rope", true)
		if i < n then
			local lc = CFrame.new(p) * CFrame.new(0, -1.6, 0)
			P(m, Vector3.new(0.08, 1, 0.08), CFrame.new(p) * CFrame.new(0, -0.5, 0), rgb(60, 40, 30), Mat.Fabric, "Cord", true)
			local body = cyl(m, 1.7, 2.1, lc, rgb(225, 50, 36), Mat.Neon, "Lantern", true)
			body.Transparency = 0.08
			cyl(m, 1.2, 0.3, lc * CFrame.new(0, 1.15, 0), GOLD, Mat.Metal, "LanternCap", true)
			cyl(m, 1.2, 0.3, lc * CFrame.new(0, -1.15, 0), GOLD, Mat.Metal, "LanternCap", true)
			P(m, Vector3.new(0.2, 1.2, 0.2), lc * CFrame.new(0, -1.9, 0), rgb(240, 200, 80), Mat.Fabric, "Tassel", true)
			if i % 3 == 0 then
				light(body, 14, 0.9, rgb(255, 120, 80))
			end
		end
		prev = p
	end
end

---------------------------------------------------------------- 깃발 장대
local function banner(f, x, z, text)
	local m = Instance.new("Model")
	m.Name = "Banner"
	m.Parent = f
	P(m, Vector3.new(3, 1.2, 3), at(x, 0.6, z), STONE_D, Mat.Slate, "BannerBase")
	cyl(m, 0.7, 22, at(x, 12, z), WOOD_D, Mat.Wood, "BannerPole")
	ball(m, 1.2, at(x, 23.4, z), GOLD, Mat.Metal, "BannerFinial")
	P(m, Vector3.new(4.6, 0.3, 0.3), at(x, 21.4, z), WOOD_D, Mat.Wood, "BannerArm")
	local cloth = P(m, Vector3.new(4, 12, 0.15), at(x, 15, z) * CFrame.new(0, 0, 0.25), rgb(150, 30, 28), Mat.Fabric, "BannerCloth", true)
	P(m, Vector3.new(4.2, 0.6, 0.2), cloth.CFrame * CFrame.new(0, -6.1, 0), GOLD, Mat.Fabric, "BannerFringe", true)
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.CanvasSize = Vector2.new(160, 480)
		g.LightInfluence = 0.4
		g.Parent = cloth
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = rgb(250, 214, 120)
		l.Text = text
		l.Parent = g
	end
end

---------------------------------------------------------------- 방문 게시판
local function noticeBoard(f, cf)
	local m = Instance.new("Model")
	m.Name = "NoticeBoard"
	m.Parent = f
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.7, 8, 0.7), cf * CFrame.new(sx * 4.2, 4, 0), WOOD_D, Mat.Wood, "BoardPost")
	end
	P(m, Vector3.new(8, 5, 0.5), cf * CFrame.new(0, 4.6, 0), rgb(130, 92, 58), Mat.WoodPlanks, "Board")
	P(m, Vector3.new(10, 0.5, 2.4), cf * CFrame.new(0, 8.2, 0), rgb(66, 70, 76), Mat.Slate, "BoardRoof")
	local texts = { "榜", "急", "賞", "尋" }
	local rnd = Random.new(3)
	for i = 0, 3 do
		local sheet = P(m, Vector3.new(1.6, 2.2, 0.1), cf * CFrame.new(-2.7 + i * 1.8, 4.6 + rnd:NextNumber(-0.6, 0.6), -0.3) * CFrame.Angles(0, 0, math.rad(rnd:NextNumber(-6, 6))), rgb(238, 226, 196), Mat.Fabric, "Notice", true)
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.CanvasSize = Vector2.new(64, 88)
		g.Parent = sheet
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 0.5)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.GothamBlack
		l.TextScaled = true
		l.TextColor3 = rgb(150, 30, 24)
		l.Text = texts[i + 1]
		l.Parent = g
	end
end

---------------------------------------------------------------- 꽃잎
local function petals(f)
	local p = P(f, Vector3.new(120, 1, 90), at(CX, 30, CZ), Color3.new(), Mat.SmoothPlastic, "PetalSky", true)
	p.Transparency = 1
	p.CanQuery = false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(rgb(255, 190, 210), rgb(255, 230, 236))
	e.Size = NumberSequence.new(0.35)
	e.Lifetime = NumberRange.new(9, 13)
	e.Rate = 5
	e.Speed = NumberRange.new(1, 2)
	e.Acceleration = Vector3.new(1.2, -1.6, 0.6)
	e.Drag = 0.4
	e.RotSpeed = NumberRange.new(-90, 90)
	e.Rotation = NumberRange.new(0, 360)
	e.EmissionDirection = Enum.NormalId.Bottom
	e.SpreadAngle = Vector2.new(40, 40)
	e.LightInfluence = 1
	e.Parent = p
end

---------------------------------------------------------------- 화분 나무 제자리로
local function fixPlanterTrees(castle)
	local planters = {}
	for _, d in ipairs(castle.Plaza:GetChildren()) do
		if d.Name == "PlanterSoil" then
			table.insert(planters, d)
		end
	end
	local trees = {}
	for _, d in ipairs(castle.Plaza:GetChildren()) do
		if d:IsA("Model") and d.Name == "Tree" then
			table.insert(trees, d)
		end
	end
	local n = 0
	for i, t in ipairs(trees) do
		local soil = planters[i]
		if soil then
			local cf, size = t:GetBoundingBox()
			local bottom = cf.Position.Y - size.Y / 2
			local off = t:GetPivot().Position.Y - bottom
			t:PivotTo(CFrame.new(soil.Position.X, soil.Position.Y + soil.Size.Y / 2 + off - 0.3, soil.Position.Z) * CFrame.Angles(0, i * 1.3, 0))
			n += 1
		end
	end
	return n
end

function M.build()
	local castle = workspace.World["낙양성"]
	local old = castle:FindFirstChild("SpawnPlaza")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Model")
	f.Name = "SpawnPlaza"
	f.Parent = castle
	imperialWay(f)
	ding(f)
	spawnSeal(f)
	-- 홍등 줄 셋: 광장을 동서로 가로지른다
	-- 시작 자리(0, 0) 위로는 지나가지 않게: 카메라가 등롱에 가리지 않도록 높이 걸고, 가운데 줄은 서쪽 절반만
	for _, z in ipairs({ CZ - 22, CZ + 26 }) do
		lanternString(f, z, CX - 58, CX + 58, 21, 4)
	end
	lanternString(f, CZ + 2, CX - 58, CX - 20, 19, 3)
	-- 어도 양끝의 깃발
	for _, z in ipairs({ CZ - 38, CZ + 42 }) do
		for _, sx in ipairs({ -1, 1 }) do
			banner(f, CX + sx * 9, z, sx < 0 and "洛\n陽" or "武\n林")
		end
	end
	noticeBoard(f, at(10, 0, -12) * CFrame.Angles(0, math.rad(150), 0))
	petals(f)
	local moved = fixPlanterTrees(castle)
	-- 시작 자리 표식 자체는 감춘다 (문양이 대신한다)
	local sl = workspace:FindFirstChildOfClass("SpawnLocation")
	if sl then
		sl.Transparency = 1
		for _, d in ipairs(sl:GetChildren()) do
			if d:IsA("Decal") then
				d.Transparency = 1
			end
		end
	end
	local parts = 0
	for _, d in ipairs(f:GetDescendants()) do
		if d:IsA("BasePart") then
			parts += 1
		end
	end
	return "spawn plaza parts " .. parts .. ", trees fixed " .. moved
end

return M
