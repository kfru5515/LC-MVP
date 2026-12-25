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
	g.CanvasSize = Vector2.new(part.Size.X * 40, part.Size.Y * 40)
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

local function bambooCluster(parent, cf, n)
	local rr = Random.new(n * 7)
	cyl(parent, 6, 1.4, cf * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "Planter")
	for i = 1, n do
		local x, z = rr:NextNumber(-2, 2), rr:NextNumber(-2, 2)
		local h = rr:NextNumber(14, 22)
		cyl(parent, 0.5, h, cf * CFrame.new(x, h / 2 + 1, z), rgb(80, 140, 70), Mat.SmoothPlastic, "Bamboo")
		for k = 1, 3 do
			P(parent, Vector3.new(0.2, 1.2, 2.4), cf * CFrame.new(x + 0.6, h * (0.55 + k * 0.13), z) * CFrame.Angles(0, rr:NextNumber(0, 6), math.rad(40)), rgb(90, 160, 80), Mat.SmoothPlastic, "BambooLeaf")
		end
	end
end

local function blossomTree(parent, cf, color)
	cyl(parent, 6, 1.4, cf * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "Planter")
	P(parent, Vector3.new(1, 9, 1), cf * CFrame.new(0, 5.5, 0) * CFrame.Angles(0, 0, math.rad(8)), WOOD_D, Mat.Wood, "Trunk")
	local rr = Random.new(math.floor(cf.X + cf.Z))
	for i = 1, 9 do
		P(parent, Vector3.one * rr:NextNumber(2.2, 3.6), cf * CFrame.new(rr:NextNumber(-3, 3), rr:NextNumber(8.5, 12), rr:NextNumber(-3, 3)), color, Mat.SmoothPlastic, "Blossom", Enum.PartType.Ball)
	end
end

local function pond(parent, cf, w, d)
	P(parent, Vector3.new(w + 2, 1.2, d + 2), cf * CFrame.new(0, 0.6, 0), STONE, Mat.Slate, "PondRim")
	local water = P(parent, Vector3.new(w, 1.3, d), cf * CFrame.new(0, 0.62, 0), rgb(60, 120, 130), Mat.Glass, "PondWater")
	water.Transparency = 0.25
	for i = 1, 5 do
		local x, z = (i - 3) * w / 6, ((i % 2) - 0.5) * d / 3
		cyl(parent, 2.2, 0.2, cf * CFrame.new(x, 1.35, z), rgb(70, 140, 70), Mat.SmoothPlastic, "LilyPad")
		P(parent, Vector3.new(0.9, 0.9, 0.9), cf * CFrame.new(x, 1.8, z), rgb(240, 150, 180), Mat.SmoothPlastic, "Lotus", Enum.PartType.Ball)
	end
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
			P(f, Vector3.new(10, 1.4, 6), c * CFrame.new(0, 0.7, 0), WOOD, Mat.Wood, "HerbBed")
			for k = 1, 8 do
				local col = (k % 2 == 0) and rgb(140, 60, 160) or rgb(90, 170, 70)
				P(f, Vector3.new(1, rr:NextNumber(1.4, 3), 1), c * CFrame.new(rr:NextNumber(-4, 4), 2.2, rr:NextNumber(-2, 2)), col, Mat.SmoothPlastic, "PoisonHerb", Enum.PartType.Ball)
			end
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

	-- 바닥: 돌판 + 이음줄 + 가운데 붉은 융단
	P(f, Vector3.new(HW * 2, 2, HD * 2), at(0, -1, 0), (T.stone or STONE):Lerp(DIM, 0.3), Mat.Slate, "Floor")
	for x = -HW + 8, HW - 8, 8 do
		P(f, Vector3.new(0.25, 0.05, HD * 2), at(x, 0.02, 0), STONE_D, Mat.Slate, "FloorSeam")
	end
	for z = -HD + 8, HD - 8, 8 do
		P(f, Vector3.new(HW * 2, 0.05, 0.25), at(0, 0.02, z), STONE_D, Mat.Slate, "FloorSeam")
	end
	P(f, Vector3.new(12, 0.12, HD * 2 - 24), at(0, 0.06, -8), rgb(140, 34, 30), Mat.Fabric, "Carpet")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.8, 0.14, HD * 2 - 24), at(sx * 6, 0.07, -8), GOLD, Mat.Fabric, "CarpetTrim")
	end

	-- 벽: 아래 판벽 + 회벽 + 창살 창
	for _, side in ipairs({ { 0, -HD, HW * 2 + 4, 3 }, { 0, HD, HW * 2 + 4, 3 }, { -HW, 0, 3, HD * 2 }, { HW, 0, 3, HD * 2 } }) do
		local x, z, w, d = side[1], side[2], side[3], side[4]
		P(f, Vector3.new(w, HH, d), at(x, HH / 2, z), wall, T.wallMat or Mat.Plaster, "Wall")
		P(f, Vector3.new(w + 0.2, 6, d + 0.2), at(x, 3, z), WOOD_D, Mat.Wood, "Wainscot")
		P(f, Vector3.new(w + 0.4, 1, d + 0.4), at(x, 6.5, z), col, Mat.Wood, "WallRail")
	end
	for _, sx in ipairs({ -1, 1 }) do
		for z = -45, 45, 30 do
			local c = at(sx * (HW - 1.4), 18, z) * CFrame.Angles(0, math.rad(90), 0)
			local glass = P(f, Vector3.new(14, 14, 0.4), c, rgb(214, 176, 120), Mat.Neon, "WindowGlow")
			glass.Transparency = 0.62
			for k = -2, 2 do
				P(f, Vector3.new(0.5, 14, 0.6), c * CFrame.new(k * 3.2, 0, 0), WOOD_D, Mat.Wood, "Lattice")
				P(f, Vector3.new(14, 0.5, 0.6), c * CFrame.new(0, k * 3.2, 0), WOOD_D, Mat.Wood, "Lattice")
			end
			P(f, Vector3.new(15.4, 15.4, 0.5), c * CFrame.new(0, 0, 0.1), col, Mat.Wood, "WindowFrame")
		end
	end

	-- 기둥 두 줄 + 받침돌 + 금 장식
	for _, sx in ipairs({ -1, 1 }) do
		for z = -50, 40, 18 do
			local c = at(sx * 22, 0, z)
			P(f, Vector3.new(6, 1.4, 6), c * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "ColumnBase")
			cyl(f, 4, HH - 2, c * CFrame.new(0, (HH - 2) / 2 + 1.2, 0), col, Mat.Wood, "Column")
			cyl(f, 4.4, 0.8, c * CFrame.new(0, 8, 0), GOLD, Mat.Metal, "ColumnBand")
			cyl(f, 4.4, 0.8, c * CFrame.new(0, HH - 5, 0), GOLD, Mat.Metal, "ColumnBand")
			P(f, Vector3.new(7, 2, 7), c * CFrame.new(0, HH - 2.5, 0), TEAL, Mat.Wood, "Bracket")
		end
	end
	-- 천장: 들보 격자 + 판
	P(f, Vector3.new(HW * 2 + 4, 2, HD * 2 + 4), at(0, HH + 1, 0), WOOD_D, Mat.Wood, "Ceiling")
	for x = -HW + 12, HW - 12, 12 do
		P(f, Vector3.new(1.6, 2.4, HD * 2), at(x, HH - 1, 0), col, Mat.Wood, "CeilingBeam")
	end
	for z = -HD + 12, HD - 12, 12 do
		P(f, Vector3.new(HW * 2, 2, 1.6), at(0, HH - 1.4, z), TEAL, Mat.Wood, "CeilingBeam")
	end
	-- 매단 등롱
	for _, sx in ipairs({ -1, 1 }) do
		for z = -40, 30, 23 do
			lantern(f, at(sx * 11, HH - 12, z), 1.2)
		end
	end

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

	-- 문파 깃발 (기둥마다)
	for _, sx in ipairs({ -1, 1 }) do
		for z = -50, 40, 18 do
			local b = P(f, Vector3.new(0.2, 16, 4.6), at(sx * 19.6, HH - 16, z), sect, Mat.Fabric, "SectBanner")
			text(b, sx < 0 and Enum.NormalId.Left or Enum.NormalId.Right, HAN[id] and HAN[id]:sub(1, 3) or "", GOLD)
			P(f, Vector3.new(0.3, 0.5, 5), b.CFrame * CFrame.new(0, 8.2, 0), GOLD, Mat.Metal, "BannerRod")
		end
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
		P(f, Vector3.new(0.2, 14, 0.2), banner.CFrame * CFrame.new(sx * 7.5, 10, 0), GOLD, Mat.Metal, "BannerCord")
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

-- 지도 바깥(동남쪽 먼 곳)에 대전을 한 줄로 늘어놓는다
function M.origin(i)
	return CFrame.new(4000 + (i - 1) * 260, 300, 4000)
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
