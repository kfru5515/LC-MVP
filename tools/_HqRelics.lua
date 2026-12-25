-- 개발용 (ServerStorage > _HqRelics): 본거지 대전의 점령 자리를 문파 신물(信物)로 꾸민다
--   require(game.ServerStorage._HqRelics).all()      -- 모든 대전 (이름표를 넘겨도 된다: .all(relics))
--   require(game.ServerStorage._HqRelics).build(inside, id)
-- 점령전 판정은 그대로 HqSeal 부품이 맡는다 (Hq 스크립트가 그 위치에 "점령" 버튼을 단다).
-- 예전의 빛나는 유리 인장석은 숨기고(투명·통과), 받침 위에 문파마다 다른 신물 모형(Relic)을 세운다.
-- 이름은 ReplicatedStorage.WorldConfig.hq.relics (Hq 스크립트·HUD가 같은 이름을 쓴다)
local M = {}
local Mat = Enum.Material

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local GOLD = rgb(214, 170, 70)
local STEEL = rgb(200, 206, 214)
local DARK = rgb(40, 30, 26)
local WOOD = rgb(110, 70, 40)
local RED = rgb(170, 30, 30)

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.Name = name or "Part"
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "ball" then
		p.Shape = Enum.PartType.Ball
	elseif shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	end
	p.Parent = parent
	return p
end
-- 세로 원기둥 (Part 원기둥은 X축이 길이)
local function cyl(parent, d, h, cf, color, mat, name)
	return P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, "cyl")
end
local function glowLight(part, color, range)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range or 10
	l.Brightness = 0.6 -- 예전 인장석이 너무 밝았다: 은은하게
	l.Shadows = false
	l.Parent = part
	return l
end
local function sparkle(part, color, rate)
	local a = Instance.new("Attachment")
	a.Parent = part
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.6
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new(0.3)
	e.Lifetime = NumberRange.new(1.2, 2)
	e.Rate = rate or 4
	e.Speed = NumberRange.new(0.3, 0.8)
	e.SpreadAngle = Vector2.new(180, 180)
	e.Parent = a
end
-- 글씨판
local function plaque(parent, cf, w, h, str, bg, fg)
	local p = P(parent, Vector3.new(w, h, 0.2), cf, bg, Mat.Wood, "RelicPlaque")
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(w * 50, h * 50)
	g.LightInfluence = 0.3
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = fg or GOLD
	l.Text = str
	l.Parent = g
	return p
end

---------------------------------------------------------------- 신물 종류 (base = 받침 윗면, -Z = 대전 입구 쪽)
-- 검을 세운 검가(劍架): 칼끝이 위로
local function sword(f, base, o)
	P(f, Vector3.new(5.2, 0.6, 2.2), base * CFrame.new(0, 0.3, 0), DARK, Mat.Wood, "SwordStand")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.5, 2.6, 0.5), base * CFrame.new(sx * 2.1, 1.6, 0), DARK, Mat.Wood, "StandPost")
		P(f, Vector3.new(0.8, 0.3, 0.8), base * CFrame.new(sx * 2.1, 3, 0), GOLD, Mat.Metal, "StandCap")
	end
	local c = base * CFrame.new(0, 0.6, 0)
	P(f, Vector3.new(0.5, 1.6, 0.5), c * CFrame.new(0, 0.8, 0), o.grip or rgb(60, 30, 26), Mat.Fabric, "Hilt")
	P(f, Vector3.new(0.7, 0.4, 0.7), c * CFrame.new(0, 0.05, 0), GOLD, Mat.Metal, "Pommel", "ball")
	P(f, Vector3.new(2.2, 0.35, 0.7), c * CFrame.new(0, 1.75, 0), o.guard or GOLD, Mat.Metal, "Guard")
	local L = o.len or 6.4
	local blade = P(f, Vector3.new(o.w or 0.7, L, 0.16), c * CFrame.new(0, 1.9 + L / 2, 0), o.blade or STEEL, Mat.Metal, "Blade")
	P(f, Vector3.new(0.16, L * 0.92, 0.18), blade.CFrame, o.edge or rgb(255, 255, 255), Mat.Neon, "BladeEdge").Transparency = 0.55
	if o.tassel then
		P(f, Vector3.new(0.3, 1.4, 0.3), c * CFrame.new(0.15, -0.6, 0), o.tassel, Mat.Fabric, "Tassel")
	end
	if o.blossoms then
		-- 매화 다섯 송이가 칼날을 따라 핀다
		for k = 1, 5 do
			P(f, Vector3.new(0.55, 0.55, 0.55), blade.CFrame * CFrame.new((k % 2 == 0 and 0.45 or -0.45), -L / 2 + k * L / 6, -0.1), o.blossoms, Mat.Neon, "Blossom", "ball").Transparency = 0.15
		end
	end
	if o.sun then
		-- 사일검: 칼끝 뒤의 해 둥근판
		local d = P(f, Vector3.new(0.2, 3.4, 3.4), c * CFrame.new(0, 1.9 + L * 0.8, 0.5) * CFrame.Angles(0, math.rad(90), 0), o.sun, Mat.Neon, "SunDisc", "cyl")
		d.Transparency = 0.45
	end
	if o.taiji then
		-- 진무검: 받침 앞의 태극판
		-- 진무검: 검가 앞에 비스듬히 누운 태극판 (칼을 가리지 않게 낮게)
		local t = P(f, Vector3.new(0.15, 1.8, 1.8), base * CFrame.new(0, 0.75, -1.5) * CFrame.Angles(math.rad(-55), 0, 0) * CFrame.Angles(0, math.rad(90), 0), rgb(240, 240, 236), Mat.Marble, "Taiji", "cyl")
		P(f, Vector3.new(0.17, 0.9, 0.9), t.CFrame * CFrame.new(0, 0.22, 0), rgb(20, 20, 24), Mat.SmoothPlastic, "TaijiYin", "cyl")
	end
	return blade
end
-- 경전함: 비단 덮은 낮은 책상 위 펼친 경전 + 두루마리
local function sutra(f, base, o)
	P(f, Vector3.new(5, 1.6, 3.4), base * CFrame.new(0, 0.8, 0), WOOD, Mat.Wood, "SutraTable")
	P(f, Vector3.new(5.3, 0.2, 3.7), base * CFrame.new(0, 1.7, 0), GOLD, Mat.Metal, "TableTrim")
	P(f, Vector3.new(4.6, 0.1, 3.2), base * CFrame.new(0, 1.85, 0), o.cloth or rgb(200, 140, 40), Mat.Fabric, "Silk")
	-- 펼친 책 두 쪽 (비스듬히)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(1.7, 0.18, 2.3), base * CFrame.new(sx * 0.85, 2.05, 0) * CFrame.Angles(0, 0, math.rad(sx * -12)), rgb(236, 222, 186), Mat.SmoothPlastic, "Page")
	end
	P(f, Vector3.new(0.3, 0.3, 2.4), base * CFrame.new(0, 1.95, 0), o.cover or rgb(120, 60, 30), Mat.Fabric, "Spine")
	local glow = P(f, Vector3.new(2.8, 0.2, 2), base * CFrame.new(0, 2.25, 0), o.glow or rgb(255, 210, 110), Mat.Neon, "SutraGlow")
	glow.Transparency = 0.75
	for k = -1, 1, 2 do
		cyl(f, 0.6, 2.2, base * CFrame.new(k * 1.9, 2.25, 1.1) * CFrame.Angles(0, 0, math.rad(90)), rgb(230, 214, 170), Mat.SmoothPlastic, "Scroll")
	end
	return glow
end
-- 봉(타구봉): 걸이에 비스듬히 기댄 옥봉
local function staff(f, base, o)
	P(f, Vector3.new(4, 0.6, 2), base * CFrame.new(0, 0.3, 0), DARK, Mat.Wood, "StaffStand")
	P(f, Vector3.new(0.6, 5, 0.6), base * CFrame.new(-1.4, 2.8, 0.4), DARK, Mat.Wood, "StaffPost")
	P(f, Vector3.new(1.4, 0.5, 0.6), base * CFrame.new(-1.1, 5.1, 0.4), GOLD, Mat.Metal, "StaffHook")
	local s = cyl(f, 0.45, 8, base * CFrame.new(0.2, 4.4, 0.2) * CFrame.Angles(0, 0, math.rad(-16)), o.color, o.mat or Mat.Glass, "Staff")
	s.Transparency = 0.15
	local tip = P(f, Vector3.new(0.6, 0.6, 0.6), base * CFrame.new(-0.9, 8.3, 0.2), o.tip or o.color, Mat.Neon, "StaffTip", "ball")
	tip.Transparency = 0.3
	-- 감은 끈
	for k = 0, 2 do
		cyl(f, 0.55, 0.25, base * CFrame.new(0.2 - k * 0.32, 3.2 + k * 1.1, 0.2) * CFrame.Angles(0, 0, math.rad(-16)), o.band or rgb(200, 170, 80), Mat.Fabric, "StaffBand")
	end
	return tip
end
-- 구슬: 연꽃잎 받침 위에 떠 있는 옥구슬
local function orb(f, base, o)
	cyl(f, 3.6, 1, base * CFrame.new(0, 0.5, 0), o.stone or rgb(220, 226, 232), Mat.Marble, "OrbBase")
	for k = 0, 7 do
		local a = k * math.pi / 4
		P(f, Vector3.new(1, 0.3, 1.8), base * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.3, 1.2) * CFrame.Angles(math.rad(-35), 0, 0), o.petal or rgb(240, 240, 250), Mat.Marble, "Petal")
	end
	local ball = P(f, Vector3.new(2.6, 2.6, 2.6), base * CFrame.new(0, 3.3, 0), o.color, Mat.Glass, "Orb", "ball")
	ball.Transparency = 0.2
	local core = P(f, Vector3.new(1.3, 1.3, 1.3), ball.CFrame, o.core or o.color, Mat.Neon, "OrbCore", "ball")
	core.Transparency = 0.25
	if o.crystals then
		for k = 0, 4 do
			local a = k * math.pi * 2 / 5
			P(f, Vector3.new(0.5, 1.6, 0.5), base * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.6, 1.8) * CFrame.Angles(math.rad(18), 0, 0), o.color, Mat.Glass, "Crystal").Transparency = 0.25
		end
	end
	return core
end
-- 비석: 주먹 자국이 깊이 팬 권보 비석
local function tablet(f, base, o)
	P(f, Vector3.new(4.4, 0.8, 2.2), base * CFrame.new(0, 0.4, 0), rgb(90, 80, 70), Mat.Slate, "TabletBase")
	local t = P(f, Vector3.new(3.6, 5.4, 0.9), base * CFrame.new(0, 3.5, 0), o.stone or rgb(120, 104, 90), Mat.Slate, "Tablet")
	P(f, Vector3.new(4, 0.6, 1.2), base * CFrame.new(0, 6.4, 0), rgb(80, 70, 60), Mat.Slate, "TabletCap")
	-- 주먹 자국 일곱 개 (칠상권) — 입구 쪽 면
	for k = 0, 6 do
		local x = ((k % 3) - 1) * 1.05
		local y = 1.7 - math.floor(k / 3) * 1.35
		P(f, Vector3.new(0.7, 0.55, 0.1), t.CFrame * CFrame.new(x, y, -0.46), o.mark or rgb(200, 70, 40), Mat.Neon, "FistMark").Transparency = 0.35
	end
	plaque(f, t.CFrame * CFrame.new(0, -1.9, -0.47), 2.6, 0.9, o.han, rgb(60, 44, 36), GOLD)
	return t
end
-- 암기함: 반쯤 열린 검은 함, 안에 독침 다발, 초록 독기
local function box(f, base, o)
	P(f, Vector3.new(4.2, 1.8, 2.8), base * CFrame.new(0, 0.9, 0), rgb(30, 34, 30), Mat.Wood, "BoxBody")
	P(f, Vector3.new(4.4, 0.25, 3), base * CFrame.new(0, 1.85, 0), GOLD, Mat.Metal, "BoxRim")
	-- 뚜껑: 뒤쪽 경첩으로 열려 있다
	P(f, Vector3.new(4.2, 0.35, 2.8), base * CFrame.new(0, 2.6, 1.6) * CFrame.Angles(math.rad(-70), 0, 0), rgb(26, 30, 26), Mat.Wood, "BoxLid")
	for k = 0, 11 do
		local x = -1.6 + (k % 6) * 0.64
		local z = -0.6 + math.floor(k / 6) * 1.1
		P(f, Vector3.new(0.08, 1.4, 0.08), base * CFrame.new(x, 2.4, z) * CFrame.Angles(math.rad(z * 6), 0, math.rad(x * 5)), STEEL, Mat.Metal, "Needle")
	end
	local mist = P(f, Vector3.new(3.8, 0.3, 2.4), base * CFrame.new(0, 1.9, 0), o.glow, Mat.Neon, "PoisonGlow")
	mist.Transparency = 0.6
	return mist
end
-- 향로(보정): 세 발 청동솥에서 옥빛 연기
local function censer(f, base, o)
	cyl(f, 3.4, 2.4, base * CFrame.new(0, 2.6, 0), o.color or rgb(110, 120, 80), Mat.Metal, "Ding")
	cyl(f, 3.8, 0.4, base * CFrame.new(0, 3.9, 0), GOLD, Mat.Metal, "DingRim")
	for k = 0, 2 do
		local a = k * math.pi * 2 / 3
		P(f, Vector3.new(0.5, 1.6, 0.5), base * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.8, 1.2), o.color or rgb(110, 120, 80), Mat.Metal, "DingLeg")
	end
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.3, 1.2, 1.1), base * CFrame.new(sx * 1.8, 4.5, 0), GOLD, Mat.Metal, "DingEar")
	end
	local glow = cyl(f, 2.8, 0.2, base * CFrame.new(0, 3.95, 0), o.glow, Mat.Neon, "DingGlow")
	glow.Transparency = 0.4
	local a = Instance.new("Attachment")
	a.Parent = glow
	a.WorldCFrame = CFrame.new(glow.Position) -- 연기는 위로 (원기둥은 돌아가 있다)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(o.glow)
	e.LightEmission = 0.3
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 2.2) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(2, 3)
	e.Rate = 5
	e.Speed = NumberRange.new(1, 1.6)
	e.SpreadAngle = Vector2.new(12, 12)
	e.Parent = a
	return glow
end
-- 거울(수경): 둥근 동경을 받친 받침대
local function mirror(f, base, o)
	P(f, Vector3.new(3.4, 0.6, 1.8), base * CFrame.new(0, 0.3, 0), DARK, Mat.Wood, "MirrorStand")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.4, 4.2, 0.4), base * CFrame.new(sx * 1.9, 2.4, 0), GOLD, Mat.Metal, "MirrorPost")
	end
	local ring = P(f, Vector3.new(0.4, 4.2, 4.2), base * CFrame.new(0, 3.8, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, Mat.Metal, "MirrorRim", "cyl")
	local face = P(f, Vector3.new(0.45, 3.6, 3.6), ring.CFrame, o.color, Mat.Glass, "MirrorFace", "cyl")
	face.Transparency = 0.1
	face.Reflectance = 0.4
	local glow = P(f, Vector3.new(0.5, 2.2, 2.2), ring.CFrame, o.glow, Mat.Neon, "MirrorGlow", "cyl")
	glow.Transparency = 0.7
	return glow
end
-- 큰 칼(오호단문도): 칼걸이에 가로로 걸린 넓은 칼
local function saber(f, base, o)
	P(f, Vector3.new(6, 0.6, 2), base * CFrame.new(0, 0.3, 0), DARK, Mat.Wood, "SaberRack")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.6, 3.6, 0.6), base * CFrame.new(sx * 2.4, 2.1, 0), DARK, Mat.Wood, "RackPost")
		P(f, Vector3.new(0.8, 0.5, 1.2), base * CFrame.new(sx * 2.4, 3.7, 0), o.trim or RED, Mat.Metal, "RackHook")
	end
	local c = base * CFrame.new(0, 4.2, 0)
	P(f, Vector3.new(1.8, 0.45, 0.45), c * CFrame.new(-3.4, 0, 0), rgb(60, 30, 20), Mat.Fabric, "SaberGrip")
	P(f, Vector3.new(0.35, 1.3, 0.9), c * CFrame.new(-2.4, 0, 0), GOLD, Mat.Metal, "SaberGuard")
	local blade = P(f, Vector3.new(5.6, 1.15, 0.14), c * CFrame.new(0.5, 0.15, 0), STEEL, Mat.Metal, "SaberBlade")
	P(f, Vector3.new(5.4, 0.12, 0.16), blade.CFrame * CFrame.new(0, -0.56, 0), rgb(255, 255, 255), Mat.Neon, "SaberEdge").Transparency = 0.5
	-- 칼등의 고리 다섯 (오호)
	for k = 0, 4 do
		P(f, Vector3.new(0.18, 0.45, 0.45), blade.CFrame * CFrame.new(-2 + k * 0.9, 0.55, 0) * CFrame.Angles(0, math.rad(90), 0), GOLD, Mat.Metal, "SaberRing", "cyl")
	end
	plaque(f, base * CFrame.new(0, 1.2, -1.05), 3, 0.9, o.han, rgb(110, 26, 22), GOLD)
	return blade
end
-- 팔진도: 기울어진 팔괘 판 + 가운데 태극 + 둘레 여덟 괘
local function bagua(f, base, o)
	cyl(f, 2, 2.2, base * CFrame.new(0, 1.1, 0), DARK, Mat.Wood, "BaguaPost")
	local disc = P(f, Vector3.new(0.4, 5, 5), base * CFrame.new(0, 3.4, 0.4) * CFrame.Angles(math.rad(-60), 0, 0) * CFrame.Angles(0, 0, math.rad(90)), o.color or rgb(60, 60, 70), Mat.Wood, "BaguaDisc", "cyl")
	local face = disc.CFrame * CFrame.new(0.21, 0, 0)
	for k = 0, 7 do
		local a = k * math.pi / 4
		for b = 0, 2 do
			P(f, Vector3.new(0.05, 0.16, 0.8), face * CFrame.Angles(a, 0, 0) * CFrame.new(0, 2.05 - b * 0.28, 0), GOLD, Mat.Neon, "Trigram").Transparency = 0.25
		end
	end
	local t = P(f, Vector3.new(0.06, 1.6, 1.6), face, rgb(240, 240, 236), Mat.Marble, "Taiji", "cyl")
	P(f, Vector3.new(0.08, 0.8, 0.8), t.CFrame * CFrame.new(0, 0, 0.4), rgb(20, 20, 24), Mat.SmoothPlastic, "TaijiYin", "cyl")
	return t
end
-- 사리탑: 금빛 작은 탑 + 꼭대기의 빛나는 사리
local function stupa(f, base, o)
	cyl(f, 3.6, 0.8, base * CFrame.new(0, 0.4, 0), GOLD, Mat.Metal, "StupaBase")
	P(f, Vector3.new(2.8, 2.6, 2.8), base * CFrame.new(0, 2.1, 0), GOLD, Mat.Metal, "StupaBody", "ball")
	for k = 0, 4 do
		cyl(f, 1.6 - k * 0.25, 0.3, base * CFrame.new(0, 3.6 + k * 0.45, 0), GOLD, Mat.Metal, "StupaRing")
	end
	local pearl = P(f, Vector3.new(0.9, 0.9, 0.9), base * CFrame.new(0, 6.2, 0), o.glow, Mat.Neon, "Sarira", "ball")
	pearl.Transparency = 0.1
	return pearl
end

local SCALE = 1.55 -- 신물 모형 크기 (아래 치수는 1배 기준)
local KIND = { sword = sword, sutra = sutra, staff = staff, orb = orb, tablet = tablet, box = box, censer = censer, mirror = mirror, saber = saber, bagua = bagua, stupa = stupa }

-- 문파마다: 신물 종류와 꾸밈 (이름은 WorldConfig.hq.relics)
local LOOK = {
	shaolin = { kind = "sutra", cloth = rgb(210, 150, 40), cover = rgb(150, 70, 30), glow = rgb(255, 210, 120) },
	wudang = { kind = "sword", blade = rgb(220, 228, 240), edge = rgb(200, 220, 255), taiji = true, tassel = rgb(240, 240, 240), glow = rgb(190, 210, 255) },
	huashan = { kind = "sword", blade = rgb(236, 220, 230), edge = rgb(255, 160, 200), blossoms = rgb(255, 120, 170), tassel = rgb(220, 60, 110), glow = rgb(255, 150, 200) },
	emei = { kind = "stupa", glow = rgb(255, 236, 170) },
	kunlun = { kind = "orb", color = rgb(170, 220, 255), core = rgb(220, 245, 255), crystals = true, glow = rgb(170, 220, 255) },
	kongtong = { kind = "tablet", mark = rgb(230, 90, 40), glow = rgb(255, 120, 60) },
	qingcheng = { kind = "censer", color = rgb(70, 110, 80), glow = rgb(140, 240, 170) },
	diancang = { kind = "sword", blade = rgb(236, 232, 214), edge = rgb(255, 230, 150), sun = rgb(255, 200, 90), glow = rgb(255, 220, 130) },
	zhongnan = { kind = "sutra", cloth = rgb(60, 80, 140), cover = rgb(30, 40, 80), glow = rgb(170, 190, 255) },
	beggars = { kind = "staff", color = rgb(90, 200, 110), tip = rgb(170, 255, 170), band = rgb(200, 170, 80), glow = rgb(140, 255, 150) },
	tang = { kind = "box", glow = rgb(90, 230, 90) },
	namgung = { kind = "sword", blade = rgb(230, 234, 244), edge = rgb(150, 190, 255), guard = rgb(230, 190, 80), len = 7.2, w = 0.55, tassel = rgb(40, 80, 160), glow = rgb(140, 180, 255) },
	murong = { kind = "mirror", color = rgb(190, 200, 230), glow = rgb(200, 170, 255) },
	peng = { kind = "saber", trim = rgb(150, 40, 30), glow = rgb(255, 150, 90) },
	zhuge = { kind = "bagua", color = rgb(54, 54, 64), glow = rgb(240, 230, 160) },
}

function M.build(inside, id, relics)
	local seal = inside:FindFirstChild("HqSeal")
	if not seal then
		return false, "HqSeal 없음"
	end
	-- relics: 이름표 (생략하면 WorldConfig에서. Studio에서 WorldConfig를 고친 직후엔 require가 옛것을 줄 수 있어 넘길 수 있게)
	relics = relics or require(game:GetService("ReplicatedStorage"):WaitForChild("WorldConfig")).hq.relics or {}
	local info = relics[id] or { name = "문파 신물", han = "信物" }
	local look = LOOK[id] or LOOK.shaolin
	local old = inside:FindFirstChild("Relic")
	if old then
		old:Destroy()
	end
	-- 예전 인장석은 숨긴다 (버튼 자리·빛·점령 연출은 그대로 이 부품이 맡는다)
	seal.Transparency = 1
	seal.CanCollide = false
	seal.Material = Mat.SmoothPlastic -- 유리는 투명해도 굴절이 비쳐 보인다
	local l = seal:FindFirstChildWhichIsA("PointLight")
	if l then
		l.Brightness = 0.5
		l.Range = 12
		l.Color = look.glow or l.Color
	end
	local core = inside:FindFirstChild("SealCore")
	if core then
		core:Destroy()
	end
	-- 받침 윗면: 인장석은 받침 위 4.1 높이에 45도 돌아가 있었다
	local trim = inside:FindFirstChild("SealTrim")
	local top = trim and (trim.Position.Y + trim.Size.Y / 2) or (seal.Position.Y - 1.9)
	local base = CFrame.new(seal.Position.X, top, seal.Position.Z) * (seal.CFrame - seal.Position) * CFrame.Angles(0, math.rad(-45), 0)
	local f = Instance.new("Model")
	f.Name = "Relic"
	local glowPart = KIND[look.kind](f, base, { han = info.han, color = look.color, core = look.core, crystals = look.crystals, blade = look.blade, edge = look.edge, guard = look.guard, len = look.len, w = look.w, tassel = look.tassel, blossoms = look.blossoms, sun = look.sun, taiji = look.taiji, cloth = look.cloth, cover = look.cover, glow = look.glow, tip = look.tip, band = look.band, mark = look.mark, trim = look.trim })
	-- 받침(9×9) 위에서 잘 보이게 키운다 (이름패는 받침 크기에 맞춰 따로)
	f.WorldPivot = base
	f:ScaleTo(SCALE)
	-- 이름패: 받침 앞(입구 쪽)
	plaque(f, base * CFrame.new(0, -1.2, -4.62), 5, 1, info.han .. "  " .. info.name, rgb(50, 30, 24), GOLD)
	if glowPart then
		glowLight(glowPart, look.glow or GOLD, 9)
		sparkle(glowPart, look.glow or GOLD, 3)
	end
	f.Parent = inside
	return true
end

function M.all(relics)
	local out = {}
	for _, inside in ipairs(workspace.World.HqInteriors:GetChildren()) do
		local ok, err = M.build(inside, inside.Name, relics)
		table.insert(out, inside.Name .. (ok and "" or ("✗" .. tostring(err))))
	end
	return table.concat(out, " ")
end

return M
