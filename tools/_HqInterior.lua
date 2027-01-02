-- 개발용 (ServerStorage > _HqInterior): 문파·세가 본거지 대전 내부를 짓는다
--   require(game.ServerStorage._HqInterior).all()
-- workspace.World.HqInteriors.<id> 에 지어지고, 게임 중에는 Hq 스크립트가 쓴다.
-- 대전은 지도 바깥 멀리(x, z = 4000~) 떠 있는 닫힌 방이라 필드에서는 보이지 않는다.
-- Hq 스크립트가 찾는 이름:
--   HqSpawn(들어왔을 때 서는 자리) / HqExit(나가는 문) / HqSeal(점령 자리, 점령전) /
--   MasterSpot(장문인 자리) / OwnerBanner(점령 문파 이름 현수막)

local M = {}
local Mat = Enum.Material

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local GOLD = rgb(214, 170, 70)
local LACQUER = rgb(150, 38, 30)
local STONE = rgb(150, 146, 136)
local STONE_D = rgb(104, 100, 94)
local WOOD = rgb(92, 58, 36)
local WOOD_D = rgb(58, 38, 26)
local TEAL = rgb(48, 104, 96)
local TILE = rgb(58, 62, 70)

local HAN = {
	shaolin = "少林寺", wudang = "武當派", huashan = "華山派", emei = "峨嵋派", kunlun = "崑崙派",
	kongtong = "崆峒派", diancang = "點蒼派", qingcheng = "靑城派", zhongnan = "終南派", beggars = "丐幇",
	namgung = "南宮世家", zhuge = "諸葛世家", peng = "河北彭家", tang = "四川唐家", murong = "慕容世家",
}

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.Name = name or "Part"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Parent = parent
	return p
end

local function cyl(parent, d, h, cf, color, mat, name)
	-- 세로 원기둥 (Part 원기둥은 X축이 길이라 Z로 90도 돌린다)
	return P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, Enum.PartType.Cylinder)
end

local function text(part, face, str, color, font, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = face or Enum.NormalId.Front
	-- 면마다 가로·세로가 다르다 (옆면은 Z×Y): 예전엔 늘 X×Y로 잡아 옆면 글씨가 한 줄로 납작해졌다 (2027-01-02)
	local f = g.Face
	local w = (f == Enum.NormalId.Left or f == Enum.NormalId.Right) and part.Size.Z or part.Size.X
	local h = (f == Enum.NormalId.Top or f == Enum.NormalId.Bottom) and part.Size.Z or part.Size.Y
	g.CanvasSize = Vector2.new(w * 40, h * 40)
	g.LightInfluence = 0.2
	g.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundTransparency = bg and 0 or 1
	l.BackgroundColor3 = bg or Color3.new()
	l.Font = font or Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = color or rgb(240, 200, 110)
	l.Text = str
	l.Parent = g
	return l
end

local function light(part, range, bright, color)
	local l = Instance.new("PointLight")
	l.Range = range
	l.Brightness = bright
	l.Color = color or rgb(255, 196, 130)
	l.Shadows = false
	l.Parent = part
	return l
end

---------------------------------------------------------------- 소품
local function lantern(parent, cf, scale)
	scale = scale or 1
	P(parent, Vector3.new(0.3, 6 * scale, 0.3), cf * CFrame.new(0, 3 * scale, 0), WOOD_D, Mat.Wood, "LanternCord")
	local body = cyl(parent, 3.2 * scale, 3.8 * scale, cf, rgb(220, 60, 40), Mat.Neon, "Lantern")
	body.Transparency = 0.1
	cyl(parent, 2.4 * scale, 0.5 * scale, cf * CFrame.new(0, 2.1 * scale, 0), GOLD, Mat.Metal, "LanternCap")
	cyl(parent, 2.4 * scale, 0.5 * scale, cf * CFrame.new(0, -2.1 * scale, 0), GOLD, Mat.Metal, "LanternCap")
	P(parent, Vector3.new(0.3, 1.6 * scale, 0.3), cf * CFrame.new(0, -3.1 * scale, 0), rgb(220, 60, 40), Mat.Fabric, "Tassel")
	light(body, 32, 1.6, rgb(255, 176, 118)) -- 대전이 어둡지 않게 (예전 24 / 0.8)
end

local function brazier(parent, cf)
	cyl(parent, 3.4, 0.6, cf * CFrame.new(0, 0.3, 0), STONE_D, Mat.Slate, "BrazierBase")
	for a = 0, 2 do
		P(parent, Vector3.new(0.4, 3, 0.4), cf * CFrame.Angles(0, math.rad(a * 120), 0) * CFrame.new(0, 2, 1.1) * CFrame.Angles(math.rad(-12), 0, 0), rgb(70, 60, 50), Mat.Metal, "BrazierLeg")
	end
	local bowl = cyl(parent, 3.6, 1.2, cf * CFrame.new(0, 3.8, 0), rgb(120, 90, 50), Mat.Metal, "BrazierBowl")
	local fireP = P(parent, Vector3.new(1, 1, 1), cf * CFrame.new(0, 4.8, 0), Color3.new(), Mat.SmoothPlastic, "Fire")
	fireP.Transparency = 1
	fireP.CanCollide = false
	local f = Instance.new("Fire")
	f.Size = 4
	f.Heat = 6
	f.Color = rgb(255, 150, 50)
	f.SecondaryColor = rgb(255, 70, 20)
	f.Parent = fireP
	light(bowl, 28, 1.8, rgb(255, 158, 80))
end

local function swordRack(parent, cf, n, color)
	P(parent, Vector3.new(8, 0.6, 1.6), cf * CFrame.new(0, 0.3, 0), WOOD, Mat.Wood, "RackBase")
	for _, sx in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.6, 6, 0.6), cf * CFrame.new(sx * 3.7, 3.3, 0), WOOD, Mat.Wood, "RackPost")
	end
	P(parent, Vector3.new(8, 0.5, 0.6), cf * CFrame.new(0, 5.8, 0), WOOD, Mat.Wood, "RackBar")
	for i = 1, n or 4 do
		local x = -3 + (i - 1) * (6 / math.max(1, (n or 4) - 1))
		P(parent, Vector3.new(0.15, 5, 0.5), cf * CFrame.new(x, 3.2, 0.1), color or rgb(200, 206, 214), Mat.Metal, "RackSword")
		P(parent, Vector3.new(0.9, 0.2, 0.6), cf * CFrame.new(x, 5.2, 0.1), GOLD, Mat.Metal, "RackGuard")
	end
end

local function stele(parent, cf, h, str)
	P(parent, Vector3.new(4, 1, 2.4), cf * CFrame.new(0, 0.5, 0), STONE_D, Mat.Slate, "SteleBase")
	local s = P(parent, Vector3.new(3, h, 0.9), cf * CFrame.new(0, 1 + h / 2, 0), rgb(84, 82, 80), Mat.Slate, "Stele")
	text(s, Enum.NormalId.Front, str, rgb(220, 200, 150), Enum.Font.GothamBold)
	P(parent, Vector3.new(3.6, 0.8, 1.3), cf * CFrame.new(0, 1.4 + h, 0), STONE_D, Mat.Slate, "SteleCap")
end

local function statue(parent, cf, color, scale, mat)
	scale = scale or 1
	local s = function(v)
		return v * scale
	end
	-- 연꽃 대좌 + 결가부좌 불상(또는 신상)
	cyl(parent, s(9), s(1.6), cf * CFrame.new(0, s(0.8), 0), rgb(200, 120, 140), Mat.SmoothPlastic, "LotusBase")
	for a = 0, 11 do
		P(parent, Vector3.new(s(1.6), s(1.4), s(2.4)), cf * CFrame.Angles(0, math.rad(a * 30), 0) * CFrame.new(0, s(1.8), s(3.8)) * CFrame.Angles(math.rad(-30), 0, 0), rgb(230, 150, 170), Mat.SmoothPlastic, "LotusPetal", Enum.PartType.Ball)
	end
	P(parent, Vector3.new(s(7), s(2.6), s(5)), cf * CFrame.new(0, s(3.2), 0), color, mat or Mat.Metal, "StatueLap")
	P(parent, Vector3.new(s(4.6), s(5.4), s(3.2)), cf * CFrame.new(0, s(6.8), 0), color, mat or Mat.Metal, "StatueBody")
	P(parent, Vector3.new(s(6.2), s(1.4), s(3.4)), cf * CFrame.new(0, s(8.6), 0), color, mat or Mat.Metal, "StatueShoulders")
	P(parent, Vector3.new(s(3), s(3.4), s(3)), cf * CFrame.new(0, s(11.2), 0), color, mat or Mat.Metal, "StatueHead", Enum.PartType.Ball)
	P(parent, Vector3.new(s(1.4), s(1.4), s(1.4)), cf * CFrame.new(0, s(13.1), 0), color, mat or Mat.Metal, "StatueUshnisha", Enum.PartType.Ball)
	local halo = cyl(parent, s(9), s(0.3), cf * CFrame.new(0, s(11.4), s(2.2)) * CFrame.Angles(math.rad(90), 0, 0), rgb(255, 210, 120), Mat.Neon, "Halo")
	halo.Transparency = 0.45
	light(halo, s(24), 1.1, rgb(255, 222, 156))
end

---------------------------------------------------------------- 꽃·나무·연못 (2026-12-31 다시 만듦: 공·원판 하나씩이던 것을 꽃잎·마디·물고기까지)
local PETAL = Enum.PartType.Ball

-- 화분: 돌 몸통 + 테두리 + 흙
local function planter(parent, cf, d)
	cyl(parent, d, 1.4, cf * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "Planter")
	cyl(parent, d + 0.5, 0.35, cf * CFrame.new(0, 1.42, 0), STONE, Mat.Slate, "PlanterRim")
	cyl(parent, d - 0.6, 0.12, cf * CFrame.new(0, 1.5, 0), rgb(70, 52, 38), Mat.Ground, "Soil")
end

-- 대나무 무더기: 마디 고리가 있는 줄기 + 가지 끝 잎 다발 (잎은 가늘고 길게 늘어진다)
local function bambooCluster(parent, cf, n)
	local rr = Random.new(n * 7 + math.floor(cf.X + cf.Z))
	planter(parent, cf, 6)
	for i = 1, n do
		local x, z = rr:NextNumber(-2, 2), rr:NextNumber(-2, 2)
		local h = rr:NextNumber(14, 22)
		local lean = CFrame.Angles(rr:NextNumber(-0.06, 0.06), 0, rr:NextNumber(-0.06, 0.06))
		local base = cf * CFrame.new(x, 1.5, z) * lean
		local green = rgb(78, 136, 66):Lerp(rgb(150, 170, 80), rr:NextNumber(0, 0.35))
		cyl(parent, 0.5, h, base * CFrame.new(0, h / 2, 0), green, Mat.SmoothPlastic, "Bamboo")
		for k = 1, 4 do
			cyl(parent, 0.62, 0.18, base * CFrame.new(0, h * k / 5, 0), green:Lerp(rgb(40, 60, 30), 0.35), Mat.SmoothPlastic, "BambooNode")
		end
		for k = 1, 4 do
			local y = h * (0.62 + k * 0.09)
			local yaw = rr:NextNumber(0, 6.28)
			P(parent, Vector3.new(0.12, 0.5, 3), base * CFrame.new(0, y, 0) * CFrame.Angles(0, yaw, 0) * CFrame.new(0, -0.3, 1.4) * CFrame.Angles(math.rad(25), 0, 0), rgb(96, 164, 78):Lerp(rgb(60, 120, 50), rr:NextNumber()), Mat.SmoothPlastic, "BambooLeaf")
			P(parent, Vector3.new(0.12, 0.45, 2.4), base * CFrame.new(0, y + 0.3, 0) * CFrame.Angles(0, yaw + 0.7, 0) * CFrame.new(0, -0.2, 1.1) * CFrame.Angles(math.rad(35), 0, 0), rgb(110, 176, 86), Mat.SmoothPlastic, "BambooLeaf")
		end
	end
end

-- 꽃나무(매화·벚꽃): 굽은 줄기에서 세 가지가 뻗고, 가지 끝마다 꽃송이가 몽글몽글 + 바닥에 떨어진 꽃잎
local function blossomTree(parent, cf, color)
	local rr = Random.new(math.floor(cf.X * 3 + cf.Z))
	planter(parent, cf, 6)
	local trunkTop = cf * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, rr:NextNumber(0, 6.28), math.rad(10))
	local BARK = rgb(96, 66, 50)
	P(parent, Vector3.new(1.3, 6, 1.3), trunkTop * CFrame.new(0, 3, 0), BARK, Mat.Wood, "Trunk")
	P(parent, Vector3.new(1, 3, 1), trunkTop * CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(-22)) * CFrame.new(0, 1.2, 0), BARK, Mat.Wood, "Trunk")
	local top = (trunkTop * CFrame.new(0, 6, 0)).Position
	for b = 0, 2 do
		local yaw = math.rad(b * 120 + rr:NextNumber(-25, 25))
		local len = rr:NextNumber(3.5, 5)
		local br = CFrame.new(top) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(math.rad(50), 0, 0)
		P(parent, Vector3.new(0.55, 0.55, len), br * CFrame.new(0, 0, -len / 2), BARK, Mat.Wood, "Branch")
		-- 잔가지 하나
		P(parent, Vector3.new(0.3, 0.3, 2.2), br * CFrame.new(0, 0, -len * 0.6) * CFrame.Angles(math.rad(30), math.rad(40), 0) * CFrame.new(0, 0, -1), BARK, Mat.Wood, "Twig")
		local tip = br * CFrame.new(0, 0, -len)
		-- 꽃송이: 작은 송이를 많이, 천(Fabric) 재질로 번들거리지 않게
		for k = 1, 8 do
			local c = color:Lerp(Color3.new(1, 1, 1), rr:NextNumber(0, 0.5))
			P(parent, Vector3.one * rr:NextNumber(1, 1.9), tip * CFrame.new(rr:NextNumber(-1.8, 1.8), rr:NextNumber(-0.8, 1.2), rr:NextNumber(-1.8, 1.8)), c, Mat.Fabric, "Blossom", PETAL)
		end
		for k = 1, 2 do
			P(parent, Vector3.one * 0.9, br * CFrame.new(rr:NextNumber(-0.5, 0.5), 0.4, -len * (0.3 + k * 0.2)), color:Lerp(Color3.new(1, 1, 1), 0.3), Mat.Fabric, "Blossom", PETAL)
		end
	end
	for k = 1, 7 do
		local a, r = rr:NextNumber(0, 6.28), rr:NextNumber(3.6, 6)
		P(parent, Vector3.new(0.5, 0.06, 0.4), cf * CFrame.new(math.cos(a) * r, 0.04, math.sin(a) * r) * CFrame.Angles(0, a, 0), color:Lerp(Color3.new(1, 1, 1), 0.25), Mat.SmoothPlastic, "FallenPetal")
	end
end

-- 연잎: 가장자리가 짙은 둥근 잎 + 잎맥, 살짝 기울어 떠 있다
local function lilyPad(parent, cf, d, rr)
	local g = rgb(64, 132, 64):Lerp(rgb(120, 160, 70), rr:NextNumber(0, 0.5))
	local c = cf * CFrame.Angles(rr:NextNumber(-0.05, 0.05), rr:NextNumber(0, 6.28), rr:NextNumber(-0.05, 0.05))
	cyl(parent, d + 0.25, 0.1, c * CFrame.new(0, -0.03, 0), g:Lerp(rgb(30, 60, 30), 0.4), Mat.SmoothPlastic, "LilyPadRim")
	cyl(parent, d, 0.12, c, g, Mat.SmoothPlastic, "LilyPad")
	P(parent, Vector3.new(0.08, 0.13, d * 0.48), c * CFrame.new(0, 0.01, d * 0.25), g:Lerp(rgb(200, 220, 120), 0.4), Mat.SmoothPlastic, "LilyVein")
end

-- 연꽃: 바깥 꽃잎 여덟 장이 벌어지고 안쪽 다섯 장이 오므린, 가운데 노란 연밥. bud면 오므린 봉오리
local function lotusFlower(parent, cf, s, bud)
	s = s or 1
	if bud then
		P(parent, Vector3.new(0.12, 1.4 * s, 0.12), cf * CFrame.new(0, 0.7 * s, 0), rgb(80, 130, 60), Mat.SmoothPlastic, "LotusStem")
		P(parent, Vector3.new(0.7, 1.2, 0.7) * s, cf * CFrame.new(0, 1.8 * s, 0), rgb(240, 150, 180), Mat.SmoothPlastic, "LotusBud", PETAL)
		return
	end
	-- 꽃잎은 두툼한 타원으로 (얇으면 위에서 볼 때 점처럼 보였다)
	s = s * 1.5
	for a = 0, 7 do
		P(parent, Vector3.new(0.75, 0.28, 2.3) * s, cf * CFrame.Angles(0, math.rad(a * 45 + 22), 0) * CFrame.new(0, 0.5 * s, 0.85 * s) * CFrame.Angles(math.rad(-40), 0, 0), rgb(248, 196, 214), Mat.SmoothPlastic, "LotusPetal", PETAL)
	end
	for a = 0, 4 do
		P(parent, Vector3.new(0.7, 0.26, 1.8) * s, cf * CFrame.Angles(0, math.rad(a * 72), 0) * CFrame.new(0, 0.95 * s, 0.36 * s) * CFrame.Angles(math.rad(-68), 0, 0), rgb(234, 104, 150), Mat.SmoothPlastic, "LotusPetal", PETAL)
	end
	cyl(parent, 0.5 * s, 0.3 * s, cf * CFrame.new(0, 0.95 * s, 0), rgb(232, 200, 72), Mat.SmoothPlastic, "LotusSeed")
end

-- 비단잉어: 주황·흰 얼룩 몸통 + 꼬리, 물 밑에 비스듬히
local function koi(parent, cf, rr)
	local col = ({ rgb(240, 120, 40), rgb(240, 240, 236), rgb(230, 70, 40) })[rr:NextInteger(1, 3)]
	local c = cf * CFrame.Angles(0, rr:NextNumber(0, 6.28), 0)
	P(parent, Vector3.new(0.7, 0.45, 2), c, col, Mat.SmoothPlastic, "Koi", PETAL)
	P(parent, Vector3.new(0.5, 0.3, 0.8), c * CFrame.new(0, 0.12, -0.2), col == rgb(240, 240, 236) and rgb(230, 80, 40) or rgb(245, 245, 240), Mat.SmoothPlastic, "KoiSpot", PETAL)
	P(parent, Vector3.new(0.9, 0.1, 0.7), c * CFrame.new(0, 0, 1.2) * CFrame.Angles(0, math.rad(45), 0), col, Mat.SmoothPlastic, "KoiTail")
end

-- 갈대·부들 한 무더기
local function reeds(parent, cf, rr, n)
	for i = 1, n or 5 do
		local h = rr:NextNumber(2.5, 4.5)
		local c = cf * CFrame.new(rr:NextNumber(-0.8, 0.8), 0, rr:NextNumber(-0.8, 0.8)) * CFrame.Angles(rr:NextNumber(-0.15, 0.15), 0, rr:NextNumber(-0.15, 0.15))
		P(parent, Vector3.new(0.14, h, 0.14), c * CFrame.new(0, h / 2, 0), rgb(96, 140, 70), Mat.SmoothPlastic, "Reed")
		if i % 2 == 0 then
			cyl(parent, 0.32, 0.8, c * CFrame.new(0, h - 0.3, 0), rgb(110, 70, 40), Mat.Fabric, "Cattail")
		end
	end
end

-- 연못: 크기가 제각각인 자연석으로 두른 테두리, 짙은 바닥, 맑은 물, 연잎·연꽃·봉오리, 잉어, 모서리 갈대와 이끼 바위
local function pond(parent, cf, w, d)
	local rr = Random.new(math.floor(cf.X * 7 + cf.Z * 3 + w))
	P(parent, Vector3.new(w + 1, 0.4, d + 1), cf * CFrame.new(0, 0.2, 0), rgb(36, 46, 44), Mat.Slate, "PondBed")
	local water = P(parent, Vector3.new(w, 1.1, d), cf * CFrame.new(0, 0.95, 0), rgb(52, 112, 118), Mat.Glass, "PondWater")
	water.Transparency = 0.35
	water.CanCollide = false
	-- 테두리 돌: 둘레를 따라 크기·높이·빛깔이 다른 돌을 이어 놓는다
	local function edge(x0, z0, x1, z1)
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local n = math.max(2, math.floor(len / 2.6))
		for i = 0, n - 1 do
			local t = (i + 0.5) / n
			local sw = len / n + rr:NextNumber(0.2, 0.8)
			local h = rr:NextNumber(1.3, 2)
			local col = STONE:Lerp(STONE_D, rr:NextNumber()):Lerp(rgb(110, 120, 90), rr:NextNumber(0, 0.25))
			local yaw = math.atan2(x1 - x0, z1 - z0)
			P(parent, Vector3.new(rr:NextNumber(1.4, 2), h, sw), cf * CFrame.new(x0 + (x1 - x0) * t, h / 2, z0 + (z1 - z0) * t) * CFrame.Angles(0, yaw + rr:NextNumber(-0.12, 0.12), 0), col, Mat.Slate, "PondRim")
		end
	end
	local hw, hd = w / 2 + 0.6, d / 2 + 0.6
	edge(-hw, -hd, hw, -hd)
	edge(-hw, hd, hw, hd)
	edge(-hw, -hd, -hw, hd)
	edge(hw, -hd, hw, hd)
	local top = 1.52
	local n = math.floor(w * d / 22)
	for i = 1, n do
		local x, z = rr:NextNumber(-w / 2 + 1.5, w / 2 - 1.5), rr:NextNumber(-d / 2 + 1.5, d / 2 - 1.5)
		local pd = rr:NextNumber(1.6, 2.6)
		lilyPad(parent, cf * CFrame.new(x, top, z), pd, rr)
		if i % 3 == 0 then
			lotusFlower(parent, cf * CFrame.new(x + 0.3, top + 0.05, z), rr:NextNumber(0.8, 1.05))
		elseif i % 4 == 0 then
			lotusFlower(parent, cf * CFrame.new(x + pd * 0.4, top - 0.4, z), 0.8, true)
		end
	end
	for i = 1, math.clamp(math.floor(w / 6), 2, 5) do
		koi(parent, cf * CFrame.new(rr:NextNumber(-w / 2 + 2, w / 2 - 2), 0.75, rr:NextNumber(-d / 2 + 1.5, d / 2 - 1.5)), rr)
	end
	for _, s in ipairs({ { -1, -1 }, { 1, 1 } }) do
		local c = cf * CFrame.new(s[1] * (w / 2 - 1.2), 0.4, s[2] * (d / 2 - 1.2))
		reeds(parent, c, rr, 6)
		local r = P(parent, Vector3.new(2.6, 1.8, 2.2), c * CFrame.new(-s[1] * 2.2, 0.7, 0) * CFrame.Angles(0.2, rr:NextNumber(0, 6), 0.1), rgb(110, 108, 100), Mat.Rock, "PondRock")
		P(parent, Vector3.new(2.2, 0.3, 1.8), r.CFrame * CFrame.new(0, 0.85, 0), rgb(80, 120, 60), Mat.Grass, "Moss")
	end
end

-- 독초: 줄기 + 늘어진 잎 두 장 + 꽃잎 다섯 장짜리 꽃(독은 보라, 약초는 흰빛), 독버섯도 섞는다
local function herb(parent, cf, rr, kind)
	if kind == 3 then
		for k = 1, 3 do
			local h = rr:NextNumber(0.6, 1.3)
			local c = cf * CFrame.new(rr:NextNumber(-0.6, 0.6), 0, rr:NextNumber(-0.6, 0.6))
			P(parent, Vector3.new(0.3, h, 0.3), c * CFrame.new(0, h / 2, 0), rgb(226, 214, 190), Mat.SmoothPlastic, "MushStem")
			P(parent, Vector3.new(h * 1.2, h * 0.5, h * 1.2), c * CFrame.new(0, h, 0), rgb(170, 40, 50), Mat.SmoothPlastic, "MushCap", PETAL)
			P(parent, Vector3.new(0.2, 0.1, 0.2), c * CFrame.new(h * 0.2, h + h * 0.24, 0), rgb(250, 246, 236), Mat.SmoothPlastic, "MushDot", PETAL)
		end
		return
	end
	local h = rr:NextNumber(1.6, 2.8)
	local c = cf * CFrame.Angles(0, rr:NextNumber(0, 6.28), 0)
	P(parent, Vector3.new(0.12, h, 0.12), c * CFrame.new(0, h / 2, 0), rgb(70, 120, 60), Mat.SmoothPlastic, "HerbStem")
	for _, sx in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.7, 0.08, 1.4), c * CFrame.new(sx * 0.45, h * 0.35, 0) * CFrame.Angles(0, 0, math.rad(sx * -25)), rgb(80, 150, 70), Mat.SmoothPlastic, "HerbLeaf", PETAL)
	end
	local petal = kind == 1 and rgb(150, 60, 190) or rgb(236, 236, 226)
	local head = c * CFrame.new(0, h, 0)
	for a = 0, 4 do
		P(parent, Vector3.new(0.4, 0.1, 0.7), head * CFrame.Angles(0, math.rad(a * 72), 0) * CFrame.new(0, 0, 0.3) * CFrame.Angles(math.rad(-20), 0, 0), petal, Mat.SmoothPlastic, "HerbPetal", PETAL)
	end
	P(parent, Vector3.one * 0.28, head * CFrame.new(0, 0.06, 0), kind == 1 and rgb(200, 240, 90) or rgb(240, 200, 60), Mat.Neon, "HerbEye", PETAL)
end
local function herbBed(parent, cf, rr)
	P(parent, Vector3.new(9.6, 0.5, 5.6), cf * CFrame.new(0, 0.85, 0), rgb(64, 46, 34), Mat.Ground, "BedSoil")
	for _, sz in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(10.4, 1.3, 0.4), cf * CFrame.new(0, 0.65, sz * 3), WOOD, Mat.WoodPlanks, "BedPlank")
		P(parent, Vector3.new(0.4, 1.3, 6.4), cf * CFrame.new(sz * 5, 0.65, 0), WOOD, Mat.WoodPlanks, "BedPlank")
	end
	for k = 1, 5 do
		herb(parent, cf * CFrame.new(-4 + k * 1.6 + rr:NextNumber(-0.3, 0.3), 1.1, rr:NextNumber(-1.6, 1.6)), rr, (k % 3) + 1)
	end
	P(parent, Vector3.new(0.7, 1.1, 0.7), cf * CFrame.new(4.2, 1.6, 2.2), rgb(130, 140, 120), Mat.Glass, "HerbJar").Transparency = 0.3
end

local function disc(parent, cf, d, color, mat, name)
	return cyl(parent, d, 0.25, cf, color, mat or Mat.SmoothPlastic, name)
end

---------------------------------------------------------------- 문파별 특색 (대전 좌표: 바닥 y = 0, 문 -Z, 단상 +Z)
local SIG = {}
SIG.shaolin = function(f, at, T)
	statue(f, at(0, 6.5, 60), GOLD, 1.25)
	for i = 0, 3 do
		for _, sx in ipairs({ -1, 1 }) do
			-- 목인장 (나무 인형)
			local c = at(sx * 36, 0, -30 + i * 16)
			cyl(f, 1.6, 6, c * CFrame.new(0, 3, 0), WOOD, Mat.Wood, "Dummy")
			for k = 1, 3 do
				P(f, Vector3.new(0.4, 0.4, 2.2), c * CFrame.new(sx * -0.2, 2 + k * 1.1, -0.8) * CFrame.Angles(0, math.rad(k * 35), 0), WOOD_D, Mat.Wood, "DummyArm")
			end
		end
	end
end
SIG.wudang = function(f, at, T)
	-- 바닥의 태극도: 흰 원판 위에 검은 반원(가는 띠를 원 모양으로 잘라 쌓음) + 두 물고기 머리 + 눈
	local c = at(0, 0.15, 0)
	local R = 15
	disc(f, c * CFrame.new(0, -0.03, 0), R * 2 + 1.4, rgb(30, 30, 34), Mat.Marble, "TaijiRing")
	disc(f, c, R * 2, rgb(240, 236, 226), Mat.Marble, "TaijiWhite")
	for x = 0.5, R - 0.5, 1 do
		local len = 2 * math.sqrt(R * R - x * x)
		P(f, Vector3.new(1.02, 0.27, len), c * CFrame.new(x, 0.01, 0), rgb(30, 30, 34), Mat.Marble, "TaijiBlack")
	end
	disc(f, c * CFrame.new(0, 0.04, -R / 2), R, rgb(30, 30, 34), Mat.Marble, "TaijiBlackFish")
	disc(f, c * CFrame.new(0, 0.04, R / 2), R, rgb(240, 236, 226), Mat.Marble, "TaijiWhiteFish")
	disc(f, c * CFrame.new(0, 0.07, -R / 2), 4, rgb(240, 236, 226), Mat.Marble, "TaijiEye")
	disc(f, c * CFrame.new(0, 0.07, R / 2), 4, rgb(30, 30, 34), Mat.Marble, "TaijiEye")
	for _, sx in ipairs({ -1, 1 }) do
		swordRack(f, at(sx * 38, 0, 10) * CFrame.Angles(0, math.rad(sx * -90), 0), 5)
	end
end
SIG.huashan = function(f, at, T)
	for i = 0, 2 do
		for _, sx in ipairs({ -1, 1 }) do
			blossomTree(f, at(sx * 36, 0, -36 + i * 26), rgb(240, 150, 180))
		end
	end
	swordRack(f, at(0, 0, 30), 6)
end
SIG.emei = function(f, at, T)
	statue(f, at(0, 6.5, 60), rgb(236, 232, 224), 1.15, Mat.Marble)
	pond(f, at(0, 0, -20), 22, 12)
	for _, sx in ipairs({ -1, 1 }) do
		blossomTree(f, at(sx * 36, 0, -10), rgb(250, 190, 210))
	end
end
SIG.kunlun = function(f, at, T)
	local rr = Random.new(11)
	for i = 1, 10 do
		local sx = (i % 2 == 0) and 1 or -1
		local c = at(sx * rr:NextNumber(32, 40), 0, rr:NextNumber(-50, 30))
		for k = 1, 3 do
			local h = rr:NextNumber(4, 10)
			local cr = P(f, Vector3.new(1.6, h, 1.6), c * CFrame.new(rr:NextNumber(-1.5, 1.5), h / 2, rr:NextNumber(-1.5, 1.5)) * CFrame.Angles(rr:NextNumber(-0.3, 0.3), 0, rr:NextNumber(-0.3, 0.3)), rgb(170, 220, 255), Mat.Glass, "IceCrystal")
			cr.Transparency = 0.25
		end
	end
	swordRack(f, at(0, 0, 30), 6, rgb(190, 230, 255))
end
SIG.kongtong = function(f, at, T)
	local words = { "崆峒", "七傷", "道", "仙", "拳", "心" }
	for i = 0, 5 do
		local sx = (i % 2 == 0) and -1 or 1
		stele(f, at(sx * 36, 0, -36 + math.floor(i / 2) * 26) * CFrame.Angles(0, math.rad(sx * -90), 0), 7, words[i + 1])
	end
end
SIG.diancang = function(f, at, T)
	pond(f, at(0, 0, -22), 26, 10)
	for _, sx in ipairs({ -1, 1 }) do
		-- 작은 흰 탑
		local c = at(sx * 36, 0, 10)
		for k = 0, 4 do
			local w = 5 - k * 0.7
			P(f, Vector3.new(w, 2.4, w), c * CFrame.new(0, 1.2 + k * 2.6, 0), rgb(236, 234, 228), Mat.Plaster, "Pagoda")
			P(f, Vector3.new(w + 1.4, 0.4, w + 1.4), c * CFrame.new(0, 2.5 + k * 2.6, 0), rgb(70, 74, 80), Mat.Slate, "PagodaEave")
		end
	end
end
SIG.qingcheng = function(f, at, T)
	for i = 0, 2 do
		for _, sx in ipairs({ -1, 1 }) do
			bambooCluster(f, at(sx * 36, 0, -36 + i * 26), 6)
		end
	end
end
SIG.zhongnan = function(f, at, T)
	local words = { "全眞", "重陽", "道德", "無爲", "淸靜", "玄妙", "太乙", "長生" }
	for i = 0, 7 do
		local sx = (i % 2 == 0) and -1 or 1
		stele(f, at(sx * (30 + (i % 4 < 2 and 0 or 7)), 0, -40 + math.floor(i / 2) * 20) * CFrame.Angles(0, math.rad(sx * -90), 0), 6 + (i % 3), words[i + 1])
	end
end
SIG.beggars = function(f, at, T)
	local rr = Random.new(3)
	for i = 1, 10 do
		local c = at(rr:NextNumber(-36, 36), 0.1, rr:NextNumber(-45, 20))
		if math.abs(c.X - at(0, 0, 0).X) > 10 then
			P(f, Vector3.new(5, 0.2, 3.4), c * CFrame.Angles(0, rr:NextNumber(0, 3), 0), rgb(190, 160, 100), Mat.Fabric, "StrawMat")
			cyl(f, 1.4, 0.7, c * CFrame.new(1.2, 0.45, 0.6), rgb(110, 80, 50), Mat.Wood, "Bowl")
		end
	end
	for i = 0, 5 do
		P(f, Vector3.new(0.35, 7, 0.35), at(-38 + i * 1.2, 3.6, 40) * CFrame.Angles(0, 0, math.rad(6)), rgb(90, 150, 90), Mat.Wood, "BeggarStaff")
	end
end
SIG.namgung = function(f, at, T)
	for _, sx in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			swordRack(f, at(sx * 38, 0, -30 + i * 22) * CFrame.Angles(0, math.rad(sx * -90), 0), 5, rgb(210, 220, 235))
		end
	end
end
SIG.zhuge = function(f, at, T)
	-- 바닥 팔괘진: 여덟 방향의 괘 막대
	local c = at(0, 0.15, 0)
	disc(f, c, 34, rgb(60, 130, 120), Mat.Marble, "BaguaBase")
	disc(f, c * CFrame.new(0, 0.03, 0), 10, rgb(240, 236, 226), Mat.Marble, "BaguaCenter")
	for k = 0, 7 do
		local rot = c * CFrame.Angles(0, math.rad(k * 45), 0)
		for line = 0, 2 do
			local broken = ((k + line) % 3 == 0)
			if broken then
				for _, sx in ipairs({ -1, 1 }) do
					P(f, Vector3.new(2.2, 0.3, 0.7), rot * CFrame.new(sx * 1.5, 0.05, -(9 + line * 1.6)), rgb(30, 30, 34), Mat.Marble, "Trigram")
				end
			else
				P(f, Vector3.new(5.2, 0.3, 0.7), rot * CFrame.new(0, 0.05, -(9 + line * 1.6)), rgb(30, 30, 34), Mat.Marble, "Trigram")
			end
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		-- 서가
		local s = at(sx * 40, 0, 10) * CFrame.Angles(0, math.rad(sx * -90), 0)
		P(f, Vector3.new(14, 12, 3), s * CFrame.new(0, 6, 0), WOOD, Mat.Wood, "Bookshelf")
		for row = 0, 3 do
			P(f, Vector3.new(13, 0.3, 2.6), s * CFrame.new(0, 2 + row * 2.8, -0.3), WOOD_D, Mat.Wood, "Shelf")
			P(f, Vector3.new(12, 1.8, 2), s * CFrame.new(0, 3.1 + row * 2.8, -0.5), rgb(200, 180, 130), Mat.Fabric, "Scrolls")
		end
	end
end
SIG.peng = function(f, at, T)
	for _, sx in ipairs({ -1, 1 }) do
		for i = 0, 2 do
			local c = at(sx * 38, 0, -30 + i * 22) * CFrame.Angles(0, math.rad(sx * -90), 0)
			P(f, Vector3.new(6, 0.6, 1.6), c * CFrame.new(0, 0.3, 0), WOOD, Mat.Wood, "RackBase")
			for k = -1, 1 do
				-- 큰 도(刀)
				P(f, Vector3.new(0.25, 6.5, 1.6), c * CFrame.new(k * 2, 3.8, 0), rgb(200, 204, 210), Mat.Metal, "BigDao")
				P(f, Vector3.new(0.3, 2.2, 0.5), c * CFrame.new(k * 2, 0.9, 0), rgb(120, 30, 26), Mat.Fabric, "DaoHandle")
			end
		end
	end
	-- 호피 깔개
	P(f, Vector3.new(10, 0.2, 14), at(0, 0.12, 22), rgb(220, 140, 50), Mat.Fabric, "TigerRug")
	for i = -2, 2 do
		P(f, Vector3.new(10.2, 0.22, 0.8), at(0, 0.14, 22 + i * 2.6), rgb(30, 22, 18), Mat.Fabric, "TigerStripe")
	end
end
SIG.tang = function(f, at, T)
	local rr = Random.new(9)
	for i = 0, 2 do
		for _, sx in ipairs({ -1, 1 }) do
			local c = at(sx * 36, 0, -36 + i * 26)
			herbBed(f, c, rr)
		end
	end
	-- 암기 진열장
	local s = at(0, 0, 32)
	P(f, Vector3.new(14, 8, 2), s * CFrame.new(0, 4, 0), WOOD_D, Mat.Wood, "WeaponCabinet")
	for k = -5, 5 do
		P(f, Vector3.new(0.3, 1.6, 0.2), s * CFrame.new(k, 5.5, -1.1), rgb(200, 206, 214), Mat.Metal, "Needle")
		P(f, Vector3.new(0.9, 0.9, 0.15), s * CFrame.new(k, 3, -1.1) * CFrame.Angles(0, 0, math.rad(45)), rgb(200, 206, 214), Mat.Metal, "Dart")
	end
end
SIG.murong = function(f, at, T)
	pond(f, at(0, 0, -24), 30, 14)
	for _, sx in ipairs({ -1, 1 }) do
		for i = 0, 1 do
			-- 서예 족자
			local s = P(f, Vector3.new(5, 12, 0.3), at(sx * 46, 14, -20 + i * 30) * CFrame.Angles(0, math.rad(sx * -90), 0), rgb(236, 226, 200), Mat.Fabric, "Calligraphy")
			text(s, Enum.NormalId.Front, ({ "以彼之道", "還施彼身" })[i + 1], rgb(30, 24, 20), Enum.Font.GothamBold)
		end
	end
end

---------------------------------------------------------------- 대전 구조 (문파마다 다른 공간)
-- 예전엔 15곳 모두 기둥 두 줄짜리 같은 직사각 대전이었다 (2026-12-31 문파 성격에 맞게 나눔):
--   hall 정통 대전 · arena 비무대가 있는 대전 · library 서가가 늘어선 대전 · temple 불전(옆 회랑·감실 나한상)
--   court 하늘이 뚫린 마당(회랑·담장) · cliff 한쪽이 벼랑인 마당(운해) · cave 동굴(얼음·독) · tomb 돌 무덤(아치 천장)
--   water 물 위 누각(돌다리·섬) · ruin 무너진 사당(뚫린 지붕·쓰러진 기둥)
-- 입구(-Z)·단상(+Z)·신물·호법 자리는 모두 같은 자리라 Hq·호법 무사 스크립트는 그대로 쓴다. 가운데(|x|<20)는 늘 평평한 바닥
local STYLE_OF = {
	namgung = "hall", peng = "arena", kongtong = "arena", zhuge = "library",
	shaolin = "temple", emei = "temple",
	wudang = "court", qingcheng = "court", huashan = "cliff",
	kunlun = "cave", tang = "cave", zhongnan = "tomb",
	murong = "water", diancang = "water", beggars = "ruin",
}
local LAYOUT = {}

local function slab(f, at, c, color, mat, y)
	P(f, Vector3.new(c.HW * 2, 2, c.HD * 2), at(0, (y or 0) - 1, 0), color, mat, "Floor")
end
local function seams(f, at, c, step, color, y)
	for x = -c.HW + step, c.HW - step, step do
		P(f, Vector3.new(0.25, 0.05, c.HD * 2), at(x, (y or 0) + 0.02, 0), color, Mat.Slate, "FloorSeam")
	end
	for z = -c.HD + step, c.HD - step, step do
		P(f, Vector3.new(c.HW * 2, 0.05, 0.25), at(0, (y or 0) + 0.02, z), color, Mat.Slate, "FloorSeam")
	end
end
local SIDES = function(c)
	return {
		front = { 0, -c.HD, c.HW * 2 + 4, 3 }, back = { 0, c.HD, c.HW * 2 + 4, 3 },
		left = { -c.HW, 0, 3, c.HD * 2 }, right = { c.HW, 0, 3, c.HD * 2 },
	}
end
local function walls(f, at, c, color, mat, h, which)
	local S = SIDES(c)
	for _, k in ipairs(which or { "front", "back", "left", "right" }) do
		local s = S[k]
		P(f, Vector3.new(s[3], h or c.HH, s[4]), at(s[1], (h or c.HH) / 2, s[2]), color, mat, "Wall")
	end
end
local function barrier(f, at, c, h) -- 보이지 않는 벽·천장: 담장이 낮거나 지붕이 없는 곳에서 밖으로 못 나가게
	local S = SIDES(c)
	for _, k in ipairs({ "front", "back", "left", "right" }) do
		local s = S[k]
		local b = P(f, Vector3.new(s[3], h, s[4]), at(s[1], h / 2, s[2]), Color3.new(), Mat.SmoothPlastic, "Barrier")
		b.Transparency = 1
		b.CastShadow = false
	end
	local top = P(f, Vector3.new(c.HW * 2 + 4, 2, c.HD * 2 + 4), at(0, h + 1, 0), Color3.new(), Mat.SmoothPlastic, "Barrier")
	top.Transparency = 1
	top.CastShadow = false
end
-- 기둥 안쪽(통로 쪽)에 걸린 깃발: 글씨는 통로(가운데)를 본다 (2027-01-02. 예전엔 기둥 쪽을 봐서 가려졌다)
local function sectBanners(f, at, c, xs, zs, y)
	for _, x in ipairs(xs) do
		for _, z in ipairs(zs) do
			local b = P(f, Vector3.new(0.2, 16, 4.6), at(x, y, z), c.sect, Mat.Fabric, "SectBanner")
			text(b, x < 0 and Enum.NormalId.Right or Enum.NormalId.Left, HAN[c.id] and HAN[c.id]:sub(1, 3) or "", GOLD)
			P(f, Vector3.new(0.3, 0.5, 5), b.CFrame * CFrame.new(0, 8.2, 0), GOLD, Mat.Metal, "BannerRod")
		end
	end
end
local function stoneLamp(f, cf, glow)
	P(f, Vector3.new(2.4, 1, 2.4), cf * CFrame.new(0, 0.5, 0), STONE_D, Mat.Slate, "LampBase")
	P(f, Vector3.new(1, 3.4, 1), cf * CFrame.new(0, 2.7, 0), STONE, Mat.Slate, "LampPost")
	local box = P(f, Vector3.new(2, 1.8, 2), cf * CFrame.new(0, 5.3, 0), glow or rgb(255, 210, 140), Mat.Neon, "LampLight")
	box.Transparency = 0.25
	P(f, Vector3.new(3, 0.6, 3), cf * CFrame.new(0, 6.5, 0), STONE_D, Mat.Slate, "LampCap")
	light(box, 22, 1.4, glow or rgb(255, 190, 120))
end
local function rock(f, rr, cf, size, color, mat, name)
	return P(f, size, cf * CFrame.Angles(rr:NextNumber(-0.5, 0.5), rr:NextNumber(0, 6.28), rr:NextNumber(-0.5, 0.5)), color, mat, name or "Rock")
end

-- 정통 대전: 기둥 두 줄 + 들보 천장 + 창살 창 + 매단 등롱 + 가운데 융단 (예전 모양)
LAYOUT.hall = function(f, at, c)
	local HW, HD, HH, T, col, wall = c.HW, c.HD, c.HH, c.T, c.col, c.wall
	slab(f, at, c, (T.stone or STONE):Lerp(c.DIM, 0.3), Mat.Slate)
	seams(f, at, c, 8, STONE_D)
	P(f, Vector3.new(12, 0.12, HD * 2 - 24), at(0, 0.06, -8), rgb(140, 34, 30), Mat.Fabric, "Carpet")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.8, 0.14, HD * 2 - 24), at(sx * 6, 0.07, -8), GOLD, Mat.Fabric, "CarpetTrim")
	end
	local S = SIDES(c)
	for _, k in ipairs({ "front", "back", "left", "right" }) do
		local s = S[k]
		local x, z, w, d = s[1], s[2], s[3], s[4]
		P(f, Vector3.new(w, HH, d), at(x, HH / 2, z), wall, T.wallMat or Mat.Plaster, "Wall")
		P(f, Vector3.new(w + 0.2, 6, d + 0.2), at(x, 3, z), WOOD_D, Mat.Wood, "Wainscot")
		P(f, Vector3.new(w + 0.4, 1, d + 0.4), at(x, 6.5, z), col, Mat.Wood, "WallRail")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for z = -45, 45, 30 do
			local cw = at(sx * (HW - 1.4), 18, z) * CFrame.Angles(0, math.rad(90), 0)
			local glass = P(f, Vector3.new(14, 14, 0.4), cw, rgb(214, 176, 120), Mat.Neon, "WindowGlow")
			glass.Transparency = 0.62
			for k = -2, 2 do
				P(f, Vector3.new(0.5, 14, 0.6), cw * CFrame.new(k * 3.2, 0, 0), WOOD_D, Mat.Wood, "Lattice")
				P(f, Vector3.new(14, 0.5, 0.6), cw * CFrame.new(0, k * 3.2, 0), WOOD_D, Mat.Wood, "Lattice")
			end
			P(f, Vector3.new(15.4, 15.4, 0.5), cw * CFrame.new(0, 0, 0.1), col, Mat.Wood, "WindowFrame")
		end
	end
	if not c.noColumns then
		for _, sx in ipairs({ -1, 1 }) do
			for z = -50, 40, 18 do
				local cc = at(sx * 22, 0, z)
				P(f, Vector3.new(6, 1.4, 6), cc * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "ColumnBase")
				cyl(f, 4, HH - 2, cc * CFrame.new(0, (HH - 2) / 2 + 1.2, 0), col, Mat.Wood, "Column")
				cyl(f, 4.4, 0.8, cc * CFrame.new(0, 8, 0), GOLD, Mat.Metal, "ColumnBand")
				cyl(f, 4.4, 0.8, cc * CFrame.new(0, HH - 5, 0), GOLD, Mat.Metal, "ColumnBand")
				P(f, Vector3.new(7, 2, 7), cc * CFrame.new(0, HH - 2.5, 0), TEAL, Mat.Wood, "Bracket")
			end
		end
		sectBanners(f, at, c, { -19.6, 19.6 }, { -50, -32, -14, 4, 22, 40 }, HH - 16)
	end
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), WOOD_D, Mat.Wood, "Ceiling")
	for x = -HW + 12, HW - 12, 12 do
		P(f, Vector3.new(1.6, 2.4, HD * 2), at(x, HH - 1, 0), col, Mat.Wood, "CeilingBeam")
	end
	for z = -HD + 12, HD - 12, 12 do
		P(f, Vector3.new(HW * 2, 2, 1.6), at(0, HH - 1.4, z), TEAL, Mat.Wood, "CeilingBeam")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for z = -40, 30, 23 do
			lantern(f, at(sx * 11, HH - 12, z), 1.2)
		end
	end
end

-- 비무대가 있는 대전 (하북팽가·공동파): 입구와 신물 사이에 붉은 비무대(擂台) + 양옆 구경꾼 걸상
LAYOUT.arena = function(f, at, c)
	LAYOUT.hall(f, at, c)
	local z0 = -40
	local top = P(f, Vector3.new(28, 2.4, 16), at(0, 1.2, z0), rgb(120, 40, 30), Mat.WoodPlanks, "Leitai")
	P(f, Vector3.new(29, 0.4, 17), top.CFrame * CFrame.new(0, 1.25, 0), rgb(170, 60, 40), Mat.Fabric, "LeitaiMat")
	for _, sz in ipairs({ -1, 1 }) do
		P(f, Vector3.new(10, 1.2, 3), at(0, 0.6, z0 + sz * 9.5), STONE_D, Mat.Slate, "LeitaiStep")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local post = at(sx * 13.6, 2.4, z0 + sz * 7.6)
			cyl(f, 0.9, 6, post * CFrame.new(0, 3, 0), rgb(150, 36, 30), Mat.Wood, "LeitaiPost")
			cyl(f, 1.3, 0.6, post * CFrame.new(0, 6.2, 0), GOLD, Mat.Metal, "LeitaiCap")
		end
		-- 옆쪽 밧줄 (앞뒤는 오르내리는 곳이라 비운다)
		for _, y in ipairs({ 4.4, 6.6 }) do
			P(f, Vector3.new(0.25, 0.25, 15.2), at(sx * 13.6, y, z0), rgb(220, 200, 150), Mat.Fabric, "LeitaiRope")
		end
		-- 구경꾼 걸상
		for k = 0, 2 do
			P(f, Vector3.new(3, 1.4, 14), at(sx * (31 + k * 4), 0.7 + k * 0.9, -50), WOOD, Mat.Wood, "Bench")
		end
	end
	local sign = P(f, Vector3.new(10, 3, 0.4), at(0, 8.5, z0 + 7.8), rgb(30, 22, 18), Mat.Wood, "LeitaiSign")
	text(sign, Enum.NormalId.Front, "比武", rgb(240, 200, 110))
	text(sign, Enum.NormalId.Back, "比武", rgb(240, 200, 110))
	P(f, Vector3.new(0.4, 3, 0.4), sign.CFrame * CFrame.new(-4.6, -3, 0), rgb(150, 36, 30), Mat.Wood, "SignPole")
	P(f, Vector3.new(0.4, 3, 0.4), sign.CFrame * CFrame.new(4.6, -3, 0), rgb(150, 36, 30), Mat.Wood, "SignPole")
end

-- 서가 대전 (제갈세가): 가운데 기둥 대신 양옆으로 서가가 칸칸이 늘어선 장서각
LAYOUT.library = function(f, at, c)
	c.noColumns = true
	LAYOUT.hall(f, at, c)
	for _, sx in ipairs({ -1, 1 }) do
		for z = -56, -14, 14 do
			local s = at(sx * 34, 0, z)
			P(f, Vector3.new(18, 14, 2.4), s * CFrame.new(0, 7, 0), WOOD, Mat.Wood, "Bookshelf")
			for row = 0, 3 do
				for _, face in ipairs({ -1, 1 }) do
					P(f, Vector3.new(17, 0.3, 1), s * CFrame.new(0, 2 + row * 3.1, face * 1.25), WOOD_D, Mat.Wood, "Shelf")
					P(f, Vector3.new(16, 2, 0.8), s * CFrame.new(0, 3.2 + row * 3.1, face * 1.3), (row % 2 == 0) and rgb(200, 180, 130) or rgb(140, 70, 50), Mat.Fabric, "Scrolls")
				end
			end
		end
		-- 서가 앞 독서대 + 등잔
		for z = -49, -21, 14 do
			local d = at(sx * 27, 0, z)
			P(f, Vector3.new(4, 2.6, 2.4), d * CFrame.new(0, 1.3, 0), WOOD_D, Mat.Wood, "ReadingDesk")
			local lamp = P(f, Vector3.new(0.8, 0.8, 0.8), d * CFrame.new(1.2, 3, 0), rgb(255, 200, 120), Mat.Neon, "DeskLamp")
			light(lamp, 14, 1.1)
		end
	end
	-- 천장에서 늘어뜨린 족자
	for _, sx in ipairs({ -1, 1 }) do
		for i, z in ipairs({ -40, -10, 20 }) do
			local s = P(f, Vector3.new(0.3, 12, 5), at(sx * 18, c.HH - 12, z), rgb(236, 226, 200), Mat.Fabric, "HangingScroll")
			text(s, sx < 0 and Enum.NormalId.Left or Enum.NormalId.Right, ({ "天時", "地利", "人和" })[i], rgb(30, 24, 20), Enum.Font.GothamBold)
		end
	end
end

-- 불전 (소림·아미): 두 색 벽, 낮은 옆 회랑 + 기둥, 벽 감실마다 나한상, 우물 천장
LAYOUT.temple = function(f, at, c)
	local HW, HD, HH = c.HW, c.HD, c.HH
	local white = c.id == "emei"
	slab(f, at, c, white and rgb(206, 202, 194) or rgb(96, 62, 40), white and Mat.Marble or Mat.WoodPlanks)
	P(f, Vector3.new(16, 0.1, HD * 2 - 20), at(0, 0.05, -6), white and rgb(238, 234, 228) or rgb(150, 144, 132), Mat.Slate, "Path")
	local low = white and rgb(214, 208, 198) or rgb(128, 34, 28)
	local up = white and rgb(236, 228, 216) or rgb(196, 146, 66)
	local S = SIDES(c)
	for _, k in ipairs({ "front", "back", "left", "right" }) do
		local s = S[k]
		P(f, Vector3.new(s[3], 14, s[4]), at(s[1], 7, s[2]), low, Mat.Plaster, "Wall")
		P(f, Vector3.new(s[3], HH - 14, s[4]), at(s[1], 14 + (HH - 14) / 2, s[2]), up, Mat.Plaster, "Wall")
		P(f, Vector3.new(s[3] + 0.4, 1, s[4] + 0.4), at(s[1], 14, s[2]), GOLD, Mat.Metal, "WallRail")
	end
	for _, sx in ipairs({ -1, 1 }) do
		-- 옆 회랑: 기둥 + 낮은 천장
		for z = -56, 28, 14 do
			local cc = at(sx * 28, 0, z)
			P(f, Vector3.new(4.6, 1, 4.6), cc * CFrame.new(0, 0.5, 0), STONE_D, Mat.Slate, "ColumnBase")
			cyl(f, 3.2, 21, cc * CFrame.new(0, 11.5, 0), c.col, Mat.Wood, "Column")
			P(f, Vector3.new(5, 1.6, 5), cc * CFrame.new(0, 22.4, 0), TEAL, Mat.Wood, "Bracket")
		end
		P(f, Vector3.new(19, 1.4, 92), at(sx * 37.5, 23.8, -14), WOOD_D, Mat.Wood, "AisleCeiling")
		P(f, Vector3.new(1.4, 2.4, 92), at(sx * 28, 23.2, -14), c.col, Mat.Wood, "AisleBeam")
		-- 감실 나한상 (벽을 따라, 안쪽을 본다)
		for z = -54, 26, 16 do
			local niche = at(sx * (HW - 6), 0, z) * CFrame.Angles(0, math.rad(sx * 90), 0)
			P(f, Vector3.new(9, 13, 0.6), niche * CFrame.new(0, 6.5, 3.4), white and rgb(240, 214, 220) or rgb(150, 40, 30), Mat.Fabric, "Niche")
			P(f, Vector3.new(10, 0.8, 1), niche * CFrame.new(0, 13.2, 3.2), GOLD, Mat.Metal, "NicheTop")
			statue(f, niche, white and rgb(236, 232, 224) or GOLD, 0.42, white and Mat.Marble or Mat.Metal)
		end
		-- 높은 창 (회랑 지붕 위로 빛이 든다)
		for z = -45, 45, 30 do
			local w = P(f, Vector3.new(0.4, 7, 12), at(sx * (HW - 1.4), HH - 9, z), rgb(255, 214, 150), Mat.Neon, "WindowGlow")
			w.Transparency = 0.5
		end
		sectBanners(f, at, c, { sx * 25.6 }, { -42, -14, 14 }, 14)
	end
	-- 우물 천장: 금테 두른 칸
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), WOOD_D, Mat.Wood, "Ceiling")
	for x = -20, 20, 10 do
		P(f, Vector3.new(1, 1.6, HD * 2 - 8), at(x, HH - 0.8, 0), GOLD, Mat.Metal, "Coffer")
	end
	for z = -HD + 10, HD - 10, 10 do
		P(f, Vector3.new(40, 1.6, 1), at(0, HH - 0.8, z), GOLD, Mat.Metal, "Coffer")
	end
	for z = -40, 30, 23 do
		lantern(f, at(0, HH - 12, z), 1.4)
	end
end

-- 마당 (무당·청성): 지붕 없이 하늘이 보이고, 담장 안쪽으로 지붕 덮인 회랑, 뒤쪽은 정전 앞면과 처마
-- 2026-12-31: 하늘이 트여 다른 곳처럼 보인다는 의견 → 담을 천장까지 올리고 지붕을 덮은 실내 회랑 마당으로 (개방·곤륜처럼 안)
local function courtyard(f, at, c, openSide)
	local HW, HD, HH, T = c.HW, c.HD, c.HH, c.T
	openSide = nil
	local green = c.id == "qingcheng"
	slab(f, at, c, green and rgb(120, 112, 96) or (T.stone or STONE):Lerp(c.DIM, 0.1), Mat.Slate)
	seams(f, at, c, 12, STONE_D)
	local wc = T.wall or rgb(220, 210, 190)
	local wallH = HH
	local which = { "front", "left", "right" }
	if openSide then
		which = { "front", openSide == "right" and "left" or "right" }
	end
	walls(f, at, c, wc, T.wallMat or Mat.Plaster, wallH, which)
	local S = SIDES(c)
	for _, k in ipairs(which) do
		local s = S[k]
		P(f, Vector3.new(s[3] + 3, 1.4, s[4] + 3), at(s[1], wallH + 0.7, s[2]), T.roof or TILE, Mat.Slate, "WallCoping")
	end
	-- 뒤: 정전 앞면 (높은 벽 + 처마 + 기둥)
	P(f, Vector3.new(HW * 2 + 4, HH, 3), at(0, HH / 2, HD), wc, T.wallMat or Mat.Plaster, "Wall")
	P(f, Vector3.new(HW * 2 + 6, 1.6, 40), at(0, HH - 6, HD - 18), T.roof or TILE, Mat.Slate, "PorchRoof")
	P(f, Vector3.new(HW * 2 + 6, 2.2, 2), at(0, HH - 6.6, HD - 38), c.col, Mat.Wood, "PorchEave")
	for _, sx in ipairs({ -1, 1 }) do
		local cc = at(sx * 32, 0, HD - 36)
		P(f, Vector3.new(5, 1.2, 5), cc * CFrame.new(0, 0.6, 0), STONE_D, Mat.Slate, "ColumnBase")
		cyl(f, 3.4, HH - 7, cc * CFrame.new(0, (HH - 7) / 2 + 1, 0), c.col, Mat.Wood, "Column")
	end
	-- 회랑: 담장 안쪽 기둥 줄 + 지붕
	for _, sx in ipairs({ -1, 1 }) do
		local side = sx < 0 and "left" or "right"
		if not (openSide == side) then
			for z = -60, 24, 12 do
				local cc = at(sx * 40, 0, z)
				cyl(f, 1.6, 14, cc * CFrame.new(0, 7, 0), c.col, Mat.Wood, "GalleryPost")
				P(f, Vector3.new(0.6, 1.6, 0.6), cc * CFrame.new(0, 3, 0), GOLD, Mat.Metal, "PostBand")
			end
			P(f, Vector3.new(11, 1.2, 96), at(sx * 43.5, 14.6, -18), T.roof or TILE, Mat.Slate, "GalleryRoof")
			P(f, Vector3.new(1, 1.4, 96), at(sx * 40, 13.8, -18), c.col, Mat.Wood, "GalleryBeam")
			for z = -54, 18, 24 do
				local lamp = P(f, Vector3.new(1.6, 2.2, 1.6), at(sx * 43, 11.6, z), rgb(220, 60, 40), Mat.Neon, "GalleryLantern")
				light(lamp, 18, 1.2)
			end
		end
	end
	-- 마당 석등
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -50, -26, 26 }) do
			stoneLamp(f, at(sx * 24, 0, z))
		end
	end
	-- 천장: 들보를 드러낸 나무 천장 + 가운데 우물반자 + 매단 등롱 (밖이 보이지 않는다)
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), WOOD_D, Mat.Wood, "Ceiling")
	for x = -HW + 12, HW - 12, 12 do
		P(f, Vector3.new(1.6, 2.4, HD * 2), at(x, HH - 1, 0), c.col, Mat.Wood, "CeilingBeam")
	end
	for z = -HD + 12, HD - 12, 12 do
		P(f, Vector3.new(HW * 2, 2, 1.6), at(0, HH - 1.4, z), TEAL, Mat.Wood, "CeilingBeam")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for z = -44, 20, 32 do
			lantern(f, at(sx * 14, HH - 12, z), 1.2)
		end
	end
	-- 담 위쪽 창살 창 (은은한 빛)
	for _, sx in ipairs({ -1, 1 }) do
		for z = -50, 20, 35 do
			local cw = at(sx * (HW - 1.4), HH - 9, z) * CFrame.Angles(0, math.rad(90), 0)
			local glass = P(f, Vector3.new(14, 8, 0.4), cw, rgb(214, 176, 120), Mat.Neon, "WindowGlow")
			glass.Transparency = 0.62
			for k = -2, 2 do
				P(f, Vector3.new(0.5, 8, 0.6), cw * CFrame.new(k * 3.2, 0, 0), WOOD_D, Mat.Wood, "Lattice")
			end
			P(f, Vector3.new(15.4, 9.4, 0.5), cw * CFrame.new(0, 0, 0.1), c.col, Mat.Wood, "WindowFrame")
		end
	end
end
LAYOUT.court = function(f, at, c)
	courtyard(f, at, c, nil)
	if c.id == "wudang" then
		-- 태극 마당 둘레 향로 둘
		for _, sx in ipairs({ -1, 1 }) do
			local cc = at(sx * 20, 0, 0)
			cyl(f, 4, 1, cc * CFrame.new(0, 0.5, 0), STONE_D, Mat.Slate, "CenserBase")
			cyl(f, 3.6, 3, cc * CFrame.new(0, 2.5, 0), rgb(120, 92, 52), Mat.Metal, "Censer")
		end
	else
		-- 청성: 마당에 낀 옅은 안개
		local mist = P(f, Vector3.new(c.HW * 2 - 6, 3, c.HD * 2 - 30), at(0, 1.4, -10), rgb(230, 240, 236), Mat.SmoothPlastic, "Mist")
		mist.Transparency = 0.88
		mist.CanCollide = false
		mist.CanQuery = false
		mist.CastShadow = false
	end
end
-- 화산 대전: 안마당 회랑 + 오른쪽 벽 가득 화산 다섯 봉우리 벽화 (예전엔 벽 없이 운해·봉우리가 트여 있었다)
LAYOUT.cliff = function(f, at, c)
	courtyard(f, at, c)
	local HW, HD, HH = c.HW, c.HD, c.HH
	-- 벽화 판: 비단 바탕 + 액자
	local wx = HW - 1.6
	-- 회랑 지붕(높이 15) 위, 담 위 창(HH - 13 아래) 사이에 건다
	local W, H = HD * 2 - 30, HH - 31
	local cf = at(wx, 16.5 + H / 2, -6) * CFrame.Angles(0, math.rad(90), 0) -- 앞면(-Z)이 대전 안(-X)을 본다
	P(f, Vector3.new(W, H, 0.3), cf, rgb(226, 216, 190), Mat.Fabric, "Mural")
	P(f, Vector3.new(W + 2, H + 2, 0.25), cf * CFrame.new(0, 0, 0.1), c.col, Mat.Wood, "MuralFrame")
	-- 먹빛 봉우리: 납작한 쐐기를 벽에 붙여 산 실루엣 (낙안·연화·옥녀·조양·운대)
	local rr = Random.new(5)
	local peaks = { { -0.38, 0.62 }, { -0.18, 0.86 }, { 0.02, 1.0 }, { 0.22, 0.78 }, { 0.4, 0.58 } }
	for i, pk in ipairs(peaks) do
		local pw, ph = W * 0.22, H * 0.82 * pk[2]
		for _, half in ipairs({ -1, 1 }) do
			local wp = Instance.new("WedgePart")
			wp.Anchored = true
			wp.CanCollide = false
			wp.CastShadow = false
			wp.Size = Vector3.new(0.12, ph, pw / 2)
			-- 쐐기 단면(YZ)을 벽면(XY)으로 돌려 세운다
			wp.CFrame = cf * CFrame.new(W * pk[1] + half * pw / 4, -H / 2 + ph / 2 + 1, -0.2 - i * 0.01) * CFrame.Angles(0, math.rad(half > 0 and -90 or 90), 0)
			wp.Color = rgb(70, 76, 84):Lerp(rgb(150, 156, 160), (i % 2) * 0.35)
			wp.Material = Mat.SmoothPlastic
			wp.Name = "MuralPeak"
			wp.Parent = f
		end
	end
	-- 구름 띠·소나무·붉은 해
	for i = 1, 5 do
		local cl = P(f, Vector3.new(rr:NextNumber(10, 22), rr:NextNumber(1.2, 2.2), 0.1), cf * CFrame.new(rr:NextNumber(-W / 2 + 8, W / 2 - 8), -H / 2 + rr:NextNumber(6, H * 0.5), -0.32), rgb(248, 246, 240), Mat.SmoothPlastic, "MuralCloud")
		cl.CanCollide = false
	end
	local sun = cyl(f, 6, 0.1, cf * CFrame.new(W * 0.3, H * 0.3, -0.3) * CFrame.Angles(math.rad(90), 0, 0), rgb(200, 60, 40), Mat.SmoothPlastic, "MuralSun")
	sun.CanCollide = false
	local seal = P(f, Vector3.new(3.2, 3.2, 0.1), cf * CFrame.new(-W / 2 + 4, H / 2 - 4, -0.32), rgb(170, 40, 30), Mat.SmoothPlastic, "MuralSeal")
	text(seal, Enum.NormalId.Front, "華山", rgb(250, 230, 200), Enum.Font.GothamBold)
	-- 벽화 앞 소나무 분재 둘
	for _, z in ipairs({ -56, 24 }) do
		local base = at(HW - 8, 0, z)
		cyl(f, 5, 1.4, base * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "Planter")
		P(f, Vector3.new(1.2, 8, 1.2), base * CFrame.new(0.8, 5, 0) * CFrame.Angles(0, 0, math.rad(-18)), WOOD_D, Mat.Wood, "Trunk")
		P(f, Vector3.new(8, 1.6, 6), base * CFrame.new(3, 8.6, 0), rgb(50, 90, 60), Mat.Grass, "PineLayer")
		P(f, Vector3.new(5.6, 1.6, 4.4), base * CFrame.new(2.4, 10, 0), rgb(60, 104, 70), Mat.Grass, "PineLayer")
	end
end

-- 동굴 (곤륜 얼음굴·당가 독굴): 울퉁불퉁한 바위벽·종유석, 빛나는 수정이나 독버섯
LAYOUT.cave = function(f, at, c)
	local HW, HD, HH = c.HW, c.HD, c.HH
	local ice = c.id == "kunlun"
	local rockC = ice and rgb(196, 218, 236) or rgb(58, 56, 64)
	local rockM = ice and Mat.Glacier or Mat.Slate
	local glowC = ice and rgb(150, 210, 255) or rgb(120, 255, 120)
	local rr = Random.new(ice and 21 or 34)
	slab(f, at, c, ice and rgb(210, 226, 240) or rgb(52, 50, 54), ice and Mat.Ice or Mat.Slate)
	walls(f, at, c, rockC:Lerp(c.DIM, 0.3), rockM, HH)
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), rockC:Lerp(c.DIM, 0.4), rockM, "Ceiling")
	-- 바위벽: 벽 안쪽에 크고 작은 바위를 쌓아 굴 모양을 만든다 (가운데 길은 비운다)
	for _, sx in ipairs({ -1, 1 }) do
		for z = -HD + 6, HD - 6, 9 do
			for y = 3, HH - 4, 10 do
				rock(f, rr, at(sx * (HW - rr:NextNumber(2, 5)), y, z + rr:NextNumber(-3, 3)), Vector3.new(rr:NextNumber(6, 11), rr:NextNumber(7, 12), rr:NextNumber(7, 12)), rockC:Lerp(c.DIM, rr:NextNumber(0, 0.35)), rockM)
			end
		end
	end
	for x = -HW + 6, HW - 6, 10 do
		if math.abs(x) > 12 then
			for y = 4, HH - 4, 10 do
				rock(f, rr, at(x, y, -HD + rr:NextNumber(2, 4)), Vector3.new(rr:NextNumber(7, 11), rr:NextNumber(7, 11), rr:NextNumber(5, 8)), rockC:Lerp(c.DIM, rr:NextNumber(0, 0.35)), rockM)
			end
		end
	end
	-- 종유석 (천장에서 아래로)
	for i = 1, 34 do
		local x, z = rr:NextNumber(-HW + 4, HW - 4), rr:NextNumber(-HD + 6, HD - 6)
		local h = rr:NextNumber(4, 13)
		local st = P(f, Vector3.new(rr:NextNumber(1.4, 3), h, rr:NextNumber(1.4, 3)), at(x, HH - h / 2, z) * CFrame.Angles(0, rr:NextNumber(0, 6), 0), rockC:Lerp(c.DIM, 0.2), rockM, "Stalactite")
		st.CanCollide = false
	end
	-- 바닥 돌무더기 (벽가)
	for i = 1, 16 do
		local sx = (i % 2 == 0) and 1 or -1
		rock(f, rr, at(sx * rr:NextNumber(40, 45), 1, rr:NextNumber(-HD + 8, HD - 30)), Vector3.new(rr:NextNumber(3, 6), rr:NextNumber(2, 4), rr:NextNumber(3, 6)), rockC:Lerp(c.DIM, 0.2), rockM, "Boulder")
	end
	-- 빛: 수정 다발(얼음) / 독버섯 무리(당가)
	for i, z in ipairs(ice and { -54, -34, -14, 6, 26 } or { -56, -23, 3, 28 }) do -- 당가는 약초밭(SIG) 사이에
		for _, sx in ipairs({ -1, 1 }) do
			local base = at(sx * (39 + (i % 2) * 2), 0, z + sx * 3)
			if ice then
				for k = 1, 3 do
					local h = rr:NextNumber(3, 7)
					local cr = P(f, Vector3.new(1.2, h, 1.2), base * CFrame.new(rr:NextNumber(-1.5, 1.5), h / 2, rr:NextNumber(-1.5, 1.5)) * CFrame.Angles(rr:NextNumber(-0.35, 0.35), 0, rr:NextNumber(-0.35, 0.35)), glowC, Mat.Neon, "GlowCrystal")
					cr.Transparency = 0.35
					if k == 1 then
						light(cr, 20, 1.2, glowC)
					end
				end
			else
				for k = 1, 4 do
					local h = rr:NextNumber(1.2, 3)
					local stem = base * CFrame.new(rr:NextNumber(-2, 2), 0, rr:NextNumber(-2, 2))
					P(f, Vector3.new(0.5, h, 0.5), stem * CFrame.new(0, h / 2, 0), rgb(210, 200, 180), Mat.SmoothPlastic, "MushStem")
					local cap = P(f, Vector3.new(h * 1.3, h * 0.5, h * 1.3), stem * CFrame.new(0, h, 0), (k % 2 == 0) and glowC or rgb(200, 90, 255), Mat.Neon, "MushCap", Enum.PartType.Ball)
					cap.Transparency = 0.2
					if k == 1 then
						light(cap, 18, 1.1, glowC)
					end
				end
			end
		end
	end
	-- 길을 밝히는 화로
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -40, -8 }) do
			brazier(f, at(sx * 20, 0, z))
		end
	end
	if not ice then
		-- 독굴: 바닥에 낮게 깔린 초록 독무
		local fog = P(f, Vector3.new(HW * 2 - 8, 2.4, HD * 2 - 20), at(0, 1.1, -8), rgb(90, 200, 90), Mat.SmoothPlastic, "PoisonMist")
		fog.Transparency = 0.9
		fog.CanCollide = false
		fog.CanQuery = false
		fog.CastShadow = false
	end
end

-- 돌 무덤 (종남 활사인묘): 돌벽돌 벽, 아치 갈비 천장, 벽 횃불, 석관
LAYOUT.tomb = function(f, at, c)
	local HW, HD, HH = c.HW, c.HD, c.HH
	local st = rgb(116, 114, 110)
	slab(f, at, c, rgb(84, 82, 80), Mat.Slate)
	seams(f, at, c, 6, rgb(56, 54, 52))
	walls(f, at, c, st, Mat.Slate, HH)
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), rgb(70, 68, 66), Mat.Slate, "Ceiling")
	local S = SIDES(c)
	for _, k in ipairs({ "left", "right", "front", "back" }) do
		local s = S[k]
		for y = 4, HH - 4, 4 do
			P(f, Vector3.new(s[3] + 0.3, 0.3, s[4] + 0.3), at(s[1], y, s[2]), rgb(70, 68, 66), Mat.Slate, "BrickCourse")
		end
	end
	-- 아치 갈비: 양쪽 벽에서 솟아 천장 가운데서 만난다
	for z = -56, 42, 14 do
		for _, sx in ipairs({ -1, 1 }) do
			P(f, Vector3.new(4, 24, 3), at(sx * (HW - 3), 12, z), rgb(96, 94, 90), Mat.Slate, "Pier")
			for k = 0, 9 do
				local a = math.rad(k * 10)
				local x = sx * (HW - 3) * math.cos(a)
				local y = 24 + (HH - 26) * math.sin(a)
				P(f, Vector3.new(7, 2.4, 3), at(x, y, z) * CFrame.Angles(0, 0, -sx * (math.rad(90) - a)), rgb(96, 94, 90), Mat.Slate, "ArchRib")
			end
		end
	end
	-- 벽 횃불
	for _, sx in ipairs({ -1, 1 }) do
		for z = -49, 35, 14 do
			local tcf = at(sx * (HW - 5.4), 14, z)
			P(f, Vector3.new(0.6, 3, 0.6), tcf * CFrame.Angles(0, 0, math.rad(sx * 20)), WOOD_D, Mat.Wood, "Torch")
			local fp = P(f, Vector3.new(0.8, 0.8, 0.8), tcf * CFrame.new(-sx * 0.5, 1.8, 0), rgb(255, 150, 60), Mat.Neon, "TorchFlame")
			fp.CanCollide = false
			local fire = Instance.new("Fire")
			fire.Size = 2.4
			fire.Heat = 4
			fire.Parent = fp
			light(fp, 20, 1.5, rgb(255, 150, 80))
		end
	end
	-- 석관 둘 (입구 양옆) + 가운데 길 돌판
	for _, sx in ipairs({ -1, 1 }) do
		local cc = at(sx * 30, 0, -54)
		P(f, Vector3.new(5, 3, 10), cc * CFrame.new(0, 1.5, 0), rgb(130, 128, 122), Mat.Slate, "Sarcophagus")
		P(f, Vector3.new(5.6, 0.8, 10.6), cc * CFrame.new(0, 3.4, 0), rgb(100, 98, 94), Mat.Slate, "SarcophagusLid")
	end
	P(f, Vector3.new(14, 0.1, HD * 2 - 20), at(0, 0.05, -6), rgb(110, 108, 104), Mat.Slate, "Path")
	-- 바닥 가운데 한옥상(寒玉床)처럼 차갑게 빛나는 줄
	for _, sx in ipairs({ -1, 1 }) do
		local g = P(f, Vector3.new(0.6, 0.08, HD * 2 - 24), at(sx * 7.6, 0.1, -6), rgb(160, 230, 220), Mat.Neon, "JadeLine")
		g.Transparency = 0.3
	end
end

-- 물 위 누각 (모용·점창): 가운데 돌 둑길 양옆이 연못, 연잎·연꽃, 섬과 무지개다리, 큰 창
LAYOUT.water = function(f, at, c)
	local HW, HD, HH, T = c.HW, c.HD, c.HH, c.T
	P(f, Vector3.new(HW * 2, 2, HD * 2), at(0, -5, 0), rgb(40, 54, 56), Mat.Slate, "LakeBed")
	local water = P(f, Vector3.new(HW * 2, 3, HD * 2), at(0, -2.6, 0), rgb(70, 130, 140), Mat.Glass, "PondWater")
	water.Transparency = 0.3
	water.CanCollide = false
	-- 둑길(가운데) + 앞뒤 바닥
	P(f, Vector3.new(40, 2, HD * 2), at(0, -1, 0), (T.stone or STONE):Lerp(c.DIM, 0.15), Mat.Slate, "Floor")
	P(f, Vector3.new(HW * 2, 2, 20), at(0, -1, -HD + 10), (T.stone or STONE):Lerp(c.DIM, 0.15), Mat.Slate, "Floor")
	P(f, Vector3.new(HW * 2, 2, 44), at(0, -1, HD - 22), (T.stone or STONE):Lerp(c.DIM, 0.15), Mat.Slate, "Floor")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(1.4, 1.4, 92), at(sx * 20.4, 0.3, -14), STONE_D, Mat.Slate, "Curb")
		for z = -58, 30, 8 do
			P(f, Vector3.new(0.8, 3, 0.8), at(sx * 20.4, 1.6, z), rgb(236, 232, 224), Mat.Marble, "RailPost")
		end
		P(f, Vector3.new(0.6, 0.6, 90), at(sx * 20.4, 2.8, -14), rgb(236, 232, 224), Mat.Marble, "RailBar")
		-- 섬 + 무지개다리 (점창의 흰 탑이 선다)
		local isl = at(sx * 36, 0, 10)
		P(f, Vector3.new(14, 2, 14), isl * CFrame.new(0, -1, 0), STONE, Mat.Slate, "Island")
		for k = 0, 4 do
			local x = sx * (21 + k * 2)
			P(f, Vector3.new(2.2, 0.6, 5), at(x, 0.2 + math.sin(k / 4 * math.pi) * 1.4, 10), rgb(150, 40, 30), Mat.Wood, "Bridge")
		end
	end
	-- 연잎·연꽃
	local rr = Random.new(c.id == "murong" and 7 or 13)
	for i = 1, 40 do
		local sx = (i % 2 == 0) and 1 or -1
		local x, z = sx * rr:NextNumber(23, 45), rr:NextNumber(-56, 26)
		if not (math.abs(math.abs(x) - 36) < 8 and math.abs(z - 10) < 8) then
			local pd = rr:NextNumber(1.8, 3.2)
			lilyPad(f, at(x, -1.05, z), pd, rr)
			if i % 3 == 0 then
				lotusFlower(f, at(x + 0.3, -1, z), rr:NextNumber(0.9, 1.2))
			elseif i % 5 == 0 then
				lotusFlower(f, at(x + pd * 0.4, -1.4, z), 0.9, true)
			end
		end
		if i % 6 == 0 then
			koi(f, at(sx * rr:NextNumber(24, 44), -1.7, rr:NextNumber(-50, 20)), rr)
		end
	end
	-- 벽: 아래는 낮고 위로 큰 창 (물빛이 비친다)
	local wc = (T.wall or rgb(236, 232, 224)):Lerp(c.DIM, 0.2)
	local S = SIDES(c)
	for _, k in ipairs({ "front", "back", "left", "right" }) do
		local s = S[k]
		P(f, Vector3.new(s[3], HH + 4, s[4]), at(s[1], HH / 2 - 2, s[2]), wc, Mat.Plaster, "Wall")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for z = -45, 45, 30 do
			local w = P(f, Vector3.new(0.4, 16, 22), at(sx * (HW - 1.4), 16, z), rgb(200, 230, 236), Mat.Neon, "WindowGlow")
			w.Transparency = 0.6
			for k = -3, 3 do
				P(f, Vector3.new(0.6, 16, 0.5), at(sx * (HW - 1.2), 16, z + k * 3.4), WOOD_D, Mat.Wood, "Lattice")
			end
		end
	end
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), WOOD_D, Mat.Wood, "Ceiling")
	for x = -HW + 12, HW - 12, 12 do
		P(f, Vector3.new(1.6, 2.4, HD * 2), at(x, HH - 1, 0), c.col, Mat.Wood, "CeilingBeam")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for z = -40, 30, 23 do
			lantern(f, at(sx * 32, HH - 14, z), 1.1)
		end
	end
end

-- 무너진 사당 (개방): 금 간 벽, 군데군데 빠진 지붕 판자로 드는 빛줄기, 기울고 쓰러진 기둥, 모닥불
LAYOUT.ruin = function(f, at, c)
	local HW, HD, HH = c.HW, c.HD, c.HH
	c.open = true
	local rr = Random.new(3)
	slab(f, at, c, rgb(110, 96, 76), Mat.Ground)
	for i = 1, 40 do
		P(f, Vector3.new(rr:NextNumber(3, 6), 0.2, rr:NextNumber(3, 6)), at(rr:NextNumber(-HW + 4, HW - 4), 0.05, rr:NextNumber(-HD + 4, HD - 4)) * CFrame.Angles(0, rr:NextNumber(0, 3), 0), rgb(130, 120, 104), Mat.Slate, "BrokenTile")
	end
	local wc = rgb(150, 136, 112)
	walls(f, at, c, wc, Mat.Plaster, HH)
	for i = 1, 26 do
		local sx = (i % 2 == 0) and 1 or -1
		P(f, Vector3.new(0.4, rr:NextNumber(3, 9), rr:NextNumber(0.3, 0.6)), at(sx * (HW - 1.45), rr:NextNumber(6, HH - 6), rr:NextNumber(-HD + 4, HD - 4)) * CFrame.Angles(rr:NextNumber(-0.6, 0.6), 0, 0), rgb(70, 60, 50), Mat.Plaster, "Crack")
		P(f, Vector3.new(0.3, rr:NextNumber(4, 8), rr:NextNumber(4, 8)), at(sx * (HW - 1.4), rr:NextNumber(4, HH - 8), rr:NextNumber(-HD + 6, HD - 6)), rgb(176, 160, 130), Mat.Plaster, "Patch")
	end
	-- 지붕: 판자를 깔되 군데군데 빠뜨린다 (빠진 곳으로 빛줄기)
	for z = -HD + 4, HD - 4, 8 do
		for x = -HW + 6, HW - 6, 12 do
			if rr:NextNumber() > 0.14 then
				P(f, Vector3.new(12, 1.2, 8), at(x, HH + 0.6, z), rgb(90, 72, 52), Mat.WoodPlanks, "RoofPlank")
			else
				local beam = P(f, Vector3.new(5, HH - 2, 3), at(x, HH / 2, z), rgb(255, 236, 190), Mat.Neon, "LightShaft")
				beam.Transparency = 0.96 -- 빛줄기는 아주 옅게 (0.9면 사당 안이 뿌옇게 하얗다)
				beam.CanCollide = false
				beam.CanQuery = false
				beam.CastShadow = false
				P(f, Vector3.new(9, 0.08, 6), at(x, 0.1, z), rgb(200, 180, 130), Mat.SmoothPlastic, "SunPatch").Transparency = 0.5
			end
		end
	end
	for x = -HW + 12, HW - 12, 24 do
		P(f, Vector3.new(1.6, 2.4, HD * 2), at(x, HH - 1, 0), rgb(70, 54, 40), Mat.Wood, "CeilingBeam")
	end
	-- 기둥: 기울고 하나는 쓰러졌다
	for _, sx in ipairs({ -1, 1 }) do
		for i, z in ipairs({ -50, -26, -2, 22 }) do
			if not (sx == 1 and i == 2) then
				cyl(f, 3.4, HH - 2, at(sx * 24, (HH - 2) / 2, z) * CFrame.Angles(math.rad(rr:NextNumber(-3, 3)), 0, math.rad(rr:NextNumber(-4, 4))), rgb(110, 88, 64), Mat.Wood, "Column")
			end
		end
	end
	cyl(f, 3.4, 30, at(33, 1.7, -26) * CFrame.Angles(math.rad(90), math.rad(20), 0), rgb(100, 80, 58), Mat.Wood, "FallenColumn")
	-- 누더기 깃발 (여러 천을 기운)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -38, -14, 10 }) do
			for k = 0, 3 do
				P(f, Vector3.new(0.2, 3.6, 4.2), at(sx * 21.6, HH - 14 - k * 3.6, z), ({ rgb(150, 120, 80), rgb(120, 60, 40), rgb(90, 110, 80), rgb(170, 150, 110) })[(k + z) % 4 + 1], Mat.Fabric, "RagBanner")
			end
		end
	end
	-- 모닥불 + 걸린 솥
	local fc = at(-30, 0, -42)
	for a = 0, 5 do
		P(f, Vector3.new(0.6, 0.6, 3), fc * CFrame.Angles(0, math.rad(a * 60), 0) * CFrame.new(0, 0.3, 0), WOOD_D, Mat.Wood, "Firewood")
	end
	local fp = P(f, Vector3.new(1, 1, 1), fc * CFrame.new(0, 1, 0), Color3.new(), Mat.SmoothPlastic, "Fire")
	fp.Transparency = 1
	fp.CanCollide = false
	local fire = Instance.new("Fire")
	fire.Size = 5
	fire.Heat = 7
	fire.Parent = fp
	light(fp, 30, 2, rgb(255, 150, 70))
	cyl(f, 3, 2, fc * CFrame.new(0, 4.6, 0), rgb(50, 46, 44), Mat.Metal, "Pot")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.4, 6, 0.4), fc * CFrame.new(sx * 2.6, 3, 0), WOOD_D, Mat.Wood, "PotStick")
	end
	P(f, Vector3.new(6, 0.4, 0.4), fc * CFrame.new(0, 6, 0), WOOD_D, Mat.Wood, "PotStick")
	-- 짚더미
	for i = 1, 6 do
		local sx = (i % 2 == 0) and 1 or -1
		P(f, Vector3.new(rr:NextNumber(4, 7), rr:NextNumber(1.6, 3), rr:NextNumber(4, 7)), at(sx * rr:NextNumber(36, 42), 0.8, rr:NextNumber(-56, 24)), rgb(200, 170, 100), Mat.Fabric, "StrawPile", Enum.PartType.Ball)
	end
	barrier(f, at, c, 70)
end

---------------------------------------------------------------- 대전
function M.build(id, origin)
	local W = require(game.ReplicatedStorage.WorldMap:Clone())
	local S = require(game.ServerStorage._SectBuilder:Clone())
	local r = W.byId[id]
	local T = (S.THEMES and S.THEMES[id]) or {}
	local root = workspace.World:FindFirstChild("HqInteriors") or Instance.new("Folder")
	root.Name = "HqInteriors"
	root.Parent = workspace.World
	local old = root:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Model")
	f.Name = id
	f:SetAttribute("RegionId", id)
	local function at(x, y, z)
		return origin * CFrame.new(x, y, z)
	end
	local HW, HD, HH = 48, 70, 44 -- 반폭, 반깊이, 높이
	local col = T.column or LACQUER
	-- 실내는 차분하게: 벽·바닥 색을 어둡게 눌러 둔다 (밝은 회벽이 하늘빛을 받아 눈부셨다)
	local DIM = rgb(40, 30, 24)
	local wall = (T.wall or rgb(196, 176, 150)):Lerp(DIM, 0.38)
	local sect = r.color or LACQUER

	-- 바닥·벽·천장·기둥·조명: 문파마다 다른 공간 (위 LAYOUT)
	local style = STYLE_OF[id] or "hall"
	local c = { HW = HW, HD = HD, HH = HH, T = T, col = col, wall = wall, sect = sect, DIM = DIM, id = id }
	LAYOUT[style](f, at, c)
	f:SetAttribute("Style", style)

	-- 단상 (뒤쪽): 계단 3단 + 난간 + 병풍 + 현판 + 장문인 자리
	local dz0 = 36
	for k = 0, 2 do
		P(f, Vector3.new(60 - k * 4, 1.4, (HD - dz0) + 6 - k * 2), at(0, 0.7 + k * 1.4, (dz0 + HD) / 2 + k * 1), T.stone or STONE, Mat.Slate, "Dais")
	end
	local dy = 4.2
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(20, 2.4, 0.8), at(sx * 18, dy + 1.2, dz0 + 3.2), col, Mat.Wood, "DaisRail")
		for x = 8, 28, 5 do
			P(f, Vector3.new(0.9, 3, 0.9), at(sx * x, dy + 1.5, dz0 + 3.2), GOLD, Mat.Metal, "RailPost")
		end
		brazier(f, at(sx * 14, dy, dz0 + 8))
	end
	-- 병풍
	for k = -3, 3 do
		local p = P(f, Vector3.new(6, 16, 0.5), at(k * 6, dy + 8, HD - 3.5) * CFrame.Angles(0, math.rad((k % 2 == 0) and 8 or -8), 0), rgb(236, 226, 200), Mat.Fabric, "Screen")
		P(f, Vector3.new(6.2, 16.2, 0.3), p.CFrame * CFrame.new(0, 0, 0.2), WOOD_D, Mat.Wood, "ScreenFrame")
	end
	-- 현판
	local plaque = P(f, Vector3.new(30, 7, 0.8), at(0, HH - 10, HD - 2.6), rgb(26, 20, 18), Mat.Wood, "Plaque")
	P(f, Vector3.new(31.6, 8.6, 0.6), plaque.CFrame * CFrame.new(0, 0, 0.3), GOLD, Mat.Metal, "PlaqueFrame")
	text(plaque, Enum.NormalId.Front, HAN[id] or r.name, rgb(240, 200, 110))
	-- 장문인 자리 (단상 위)
	local spot = P(f, Vector3.new(2, 1, 2), at(0, dy, dz0 + 14), Color3.new(), Mat.SmoothPlastic, "MasterSpot") -- 앞(-Z) = 정문 쪽을 본다
	spot.Transparency = 1
	spot.CanCollide = false
	-- 태사의 (장문인 뒤 의자)
	local chair = at(0, dy, dz0 + 18)
	P(f, Vector3.new(8, 2.4, 5), chair * CFrame.new(0, 1.2, 0), GOLD, Mat.Metal, "ThroneSeat")
	P(f, Vector3.new(8, 9, 1), chair * CFrame.new(0, 5.5, 2.4), sect, Mat.Fabric, "ThroneBack")
	P(f, Vector3.new(9, 1, 1.4), chair * CFrame.new(0, 10.2, 2.4), GOLD, Mat.Metal, "ThroneCrest")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(1, 3.4, 5), chair * CFrame.new(sx * 4.2, 2.9, 0), GOLD, Mat.Metal, "ThroneArm")
	end

	-- 점령 자리 (점령전): 대전을 짓고 나면 tools/_HqRelics가 이 인장석을 숨기고 문파 신물 모형을 세운다.
	-- 단상에서 앞으로 떨어진 낮은 받침 위 (입구에서 볼 때 장문인을 가리지 않게)
	local sealBase = at(0, 0, dz0 - 22)
	P(f, Vector3.new(9, 1, 9), sealBase * CFrame.new(0, 0.5, 0), STONE_D, Mat.Slate, "SealPedestal")
	P(f, Vector3.new(7, 1.2, 7), sealBase * CFrame.new(0, 1.6, 0), GOLD, Mat.Metal, "SealTrim")
	local seal = P(f, Vector3.new(4.6, 4.6, 4.6), sealBase * CFrame.new(0, 4.1, 0) * CFrame.Angles(0, math.rad(45), 0), rgb(80, 200, 150), Mat.Glass, "HqSeal")
	seal.Transparency = 0.15
	light(seal, 16, 1, rgb(120, 255, 190))
	local glow = P(f, Vector3.new(2.6, 2.6, 2.6), seal.CFrame, rgb(150, 255, 210), Mat.Neon, "SealCore")
	glow.CanCollide = false
	-- 점령 현수막 (인장석 위에 매달림)
	local banner = P(f, Vector3.new(16, 6, 0.3), at(0, HH - 20, dz0 - 22), rgb(120, 26, 22), Mat.Fabric, "OwnerBanner")
	text(banner, Enum.NormalId.Front, "주인 없는 본거지", rgb(255, 226, 160), Enum.Font.GothamBold)
	text(banner, Enum.NormalId.Back, "주인 없는 본거지", rgb(255, 226, 160), Enum.Font.GothamBold)
	for _, sx in ipairs({ -1, 1 }) do
		if c.open then
			-- 지붕이 없는 곳: 바닥에 세운 두 기둥 사이에 건다
			local top = banner.Position.Y - at(0, 0, 0).Position.Y + 4
			P(f, Vector3.new(0.8, top, 0.8), at(sx * 8.6, top / 2, dz0 - 22), c.col, Mat.Wood, "BannerPole")
			P(f, Vector3.new(1.2, 1.2, 1.2), at(sx * 8.6, top, dz0 - 22), GOLD, Mat.Metal, "BannerPoleCap", Enum.PartType.Ball)
		else
			P(f, Vector3.new(0.2, 14, 0.2), banner.CFrame * CFrame.new(sx * 7.5, 10, 0), GOLD, Mat.Metal, "BannerCord")
		end
	end
	if c.open then
		P(f, Vector3.new(18, 0.6, 0.6), banner.CFrame * CFrame.new(0, 3.3, 0), c.col, Mat.Wood, "BannerBar")
	end

	-- 정문 (나가는 문): 앞벽 가운데 큰 두짝문
	local door = at(0, 0, -HD + 1.8)
	local exitP = P(f, Vector3.new(14, 18, 1), door * CFrame.new(0, 9, 0), rgb(120, 34, 28), Mat.Wood, "HqExit")
	for _, sx in ipairs({ -1, 1 }) do
		for k = 0, 3 do
			P(f, Vector3.new(0.6, 0.6, 0.4), exitP.CFrame * CFrame.new(sx * 3.4, 5 - k * 3, -0.6), GOLD, Mat.Metal, "DoorStud", Enum.PartType.Ball)
		end
		P(f, Vector3.new(1.2, 1.2, 0.5), exitP.CFrame * CFrame.new(sx * 1.4, -1, -0.6), GOLD, Mat.Metal, "DoorRing", Enum.PartType.Ball)
	end
	P(f, Vector3.new(17, 20, 1.2), door * CFrame.new(0, 10, 0.3), col, Mat.Wood, "DoorFrame")
	local spawn = P(f, Vector3.new(2, 1, 2), at(0, 0.5, -HD + 12) * CFrame.Angles(0, math.rad(180), 0), Color3.new(), Mat.SmoothPlastic, "HqSpawn") -- 단상 쪽을 보며 선다
	spawn.Transparency = 1
	spawn.CanCollide = false
	-- 입구 양옆 화로
	for _, sx in ipairs({ -1, 1 }) do
		brazier(f, at(sx * 12, 0, -HD + 10))
	end

	if SIG[id] then
		SIG[id](f, at, T)
	end
	f.WorldPivot = origin
	f.Parent = root
	return id
end

-- 지도 바깥(동남쪽 먼 곳) 하늘 높이(y 1800)에 대전을 늘어놓는다.
-- 2026-12-31: 예전엔 y 300에 260 간격이라, 하늘이 트인 대전(안마당·벼랑)에서 이웃 대전과
-- 아래쪽 비경(독룡동 만독사왕 등, y 250)이 보였다. 이제 서로 700, 비경과는 1500 넘게 떨어져
-- 스트리밍 반경(600) 밖이라 대전 안에서는 제 대전과 하늘만 보인다. (x > 3000이면 실내로 보는 날씨·소리 판정은 그대로)
function M.origin(i)
	return CFrame.new(4000 + (i - 1) * 700, 1800, 4000)
end

function M.all()
	local W = require(game.ReplicatedStorage.WorldMap:Clone())
	local out = {}
	local i = 0
	for _, r in ipairs(W.regions) do
		if r.hq then
			i += 1
			table.insert(out, M.build(r.id, M.origin(i)))
			task.wait()
		end
	end
	return "interiors " .. table.concat(out, ",")
end

return M
