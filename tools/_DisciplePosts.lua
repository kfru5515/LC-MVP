-- 개발용 (ServerStorage > _DisciplePosts): 문파 본거지 제자 두 명의 자리와 그 둘레 소품을 문파마다 다르게 꾸민다
--   require(game.ServerStorage._DisciplePosts).all()
-- 예전엔 15곳 모두 정전 계단 앞 가운데 길 양옆에 똑같이 섰다 (2026-12-31 문파 성격·제자 직함에 맞게 나눔).
-- 지객(손님 맞는) 제자는 산문(패루) 안쪽 길가에, 수련·일하는 제자는 문파 특색(매화장·태극 마당·검총·독못·연못…) 곁에 선다.
-- 결과: World.Villages.<마을>.Posts 폴더 = 표지 파트 disciple_<문파>_<1|2> (발밑, 바라보는 방향) + 소품.
-- Npcs 스크립트는 표지가 있으면 거기 세우고, 없으면 예전처럼 정전 문 앞에 세운다.
-- 여러 번 실행해도 된다 (Posts 폴더를 지우고 다시 짓는다).

local Mat = Enum.Material
local D = {}

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local WOOD = rgb(110, 74, 48)
local WOOD_D = rgb(70, 46, 32)
local STONE = rgb(160, 156, 146)
local STONE_D = rgb(112, 108, 100)
local STRAW = rgb(206, 176, 104)
local IRON = rgb(70, 72, 78)
local STEEL = rgb(200, 206, 214)
local GOLD = rgb(212, 168, 72)
local RED = rgb(150, 40, 32)
local PAPER = rgb(238, 230, 208)
local BALL = Enum.PartType.Ball

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then
		p.Shape = shape
	end
	p.Name = name or "Prop"
	p.Parent = parent
	-- 작은 소품은 걸리지 않게, 그림자도 끈다
	if math.max(size.X, size.Y, size.Z) < 3 then
		p.CanCollide = false
		p.CastShadow = false
	end
	return p
end
local function cyl(parent, d, h, cf, color, mat, name)
	return P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, Enum.PartType.Cylinder)
end
local function light(part, range, bright, color)
	local l = Instance.new("PointLight")
	l.Range = range
	l.Brightness = bright
	l.Color = color or rgb(255, 196, 130)
	l.Shadows = false
	l.Parent = part
end
local function smoke(part, color)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Rate = 3
	e.Lifetime = NumberRange.new(2, 3.5)
	e.Speed = NumberRange.new(0.6, 1.2)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(1, 1.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Color = ColorSequence.new(color or rgb(220, 220, 220))
	e.LightEmission = 0.1
	e.Parent = part
end

---------------------------------------------------------------- 소품 조각
-- 모든 키트는 F(제자 발밑, -Z가 바라보는 쪽) 기준. 앞(-Z)에 놓는 것은 제자와 손님 사이, 옆(±X)·뒤(+Z)는 제자 곁.
local function lowTable(f, cf, w, d, color)
	P(f, Vector3.new(w, 0.35, d), cf * CFrame.new(0, 1.6, 0), color or WOOD, Mat.Wood, "TableTop")
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(f, Vector3.new(0.3, 1.45, 0.3), cf * CFrame.new(sx * (w / 2 - 0.3), 0.72, sz * (d / 2 - 0.3)), WOOD_D, Mat.Wood, "TableLeg")
		end
	end
end
local function desk(f, cf, w, d, color)
	P(f, Vector3.new(w, 0.35, d), cf * CFrame.new(0, 2.8, 0), color or WOOD, Mat.Wood, "DeskTop")
	P(f, Vector3.new(w - 0.4, 2.6, 0.2), cf * CFrame.new(0, 1.4, -d / 2 + 0.2), (color or WOOD):Lerp(Color3.new(), 0.25), Mat.Wood, "DeskFront")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.25, 2.6, d - 0.2), cf * CFrame.new(sx * (w / 2 - 0.2), 1.4, 0), WOOD_D, Mat.Wood, "DeskSide")
	end
end
local function scroll(f, cf, len, color)
	cyl(f, 0.45, len, cf * CFrame.Angles(0, 0, math.rad(90)), color or PAPER, Mat.Fabric, "Scroll")
	for _, s in ipairs({ -1, 1 }) do
		cyl(f, 0.55, 0.15, cf * CFrame.new(s * len / 2, 0, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD_D, Mat.Wood, "ScrollEnd")
	end
end
local function cushion(f, cf, color)
	P(f, Vector3.new(2, 0.35, 2), cf * CFrame.new(0, 0.18, 0), color or rgb(150, 50, 40), Mat.Fabric, "Cushion")
end
local function jar(f, cf, h, color)
	P(f, Vector3.new(h * 0.8, h, h * 0.8), cf * CFrame.new(0, h / 2, 0), color or rgb(90, 64, 44), Mat.Slate, "Jar", BALL)
	cyl(f, h * 0.38, h * 0.25, cf * CFrame.new(0, h * 0.98, 0), color or rgb(90, 64, 44), Mat.Slate, "JarNeck")
	cyl(f, h * 0.42, h * 0.12, cf * CFrame.new(0, h * 1.12, 0), RED, Mat.Fabric, "JarCloth")
end
local function weaponRack(f, cf, kind)
	P(f, Vector3.new(5, 0.4, 1.4), cf * CFrame.new(0, 0.2, 0), WOOD_D, Mat.Wood, "RackBase")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.35, 5, 0.35), cf * CFrame.new(sx * 2.3, 2.7, 0), WOOD_D, Mat.Wood, "RackPost")
	end
	P(f, Vector3.new(5, 0.3, 0.4), cf * CFrame.new(0, 4.6, 0), WOOD_D, Mat.Wood, "RackBar")
	for i = -1, 1 do
		if kind == "spear" then
			P(f, Vector3.new(0.18, 6.4, 0.18), cf * CFrame.new(i * 1.4, 3.4, 0.15) * CFrame.Angles(0, 0, math.rad(-6)), WOOD, Mat.Wood, "Spear")
			P(f, Vector3.new(0.3, 0.9, 0.12), cf * CFrame.new(i * 1.4 - 0.34, 6.9, 0.15) * CFrame.Angles(0, 0, math.rad(-6)), STEEL, Mat.Metal, "SpearHead")
		elseif kind == "staff" then
			P(f, Vector3.new(0.22, 6, 0.22), cf * CFrame.new(i * 1.4, 3.2, 0.15) * CFrame.Angles(0, 0, math.rad(-5)), rgb(150, 110, 60), Mat.Wood, "Staff")
		else
			P(f, Vector3.new(0.12, 3.8, 0.4), cf * CFrame.new(i * 1.4, 2.6, 0.15), STEEL, Mat.Metal, "RackSword")
			P(f, Vector3.new(0.8, 0.16, 0.5), cf * CFrame.new(i * 1.4, 4.4, 0.15), GOLD, Mat.Metal, "RackGuard")
			P(f, Vector3.new(0.18, 0.9, 0.18), cf * CFrame.new(i * 1.4, 4.9, 0.15), RED, Mat.Fabric, "RackGrip")
		end
	end
end
local function strawDummy(f, cf)
	P(f, Vector3.new(0.45, 5.4, 0.45), cf * CFrame.new(0, 2.7, 0), WOOD_D, Mat.Wood, "DummyPost")
	P(f, Vector3.new(3.4, 0.4, 0.4), cf * CFrame.new(0, 4.2, 0), WOOD_D, Mat.Wood, "DummyArmBar")
	cyl(f, 1.7, 2.6, cf * CFrame.new(0, 3.3, 0), STRAW, Mat.Fabric, "DummyStraw")
	P(f, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 5.3, 0), STRAW, Mat.Fabric, "DummyHead", BALL)
	for _, y in ipairs({ 2.4, 4.0 }) do
		cyl(f, 1.8, 0.2, cf * CFrame.new(0, y, 0), rgb(120, 80, 40), Mat.Fabric, "DummyRope")
	end
end
local function targetBoard(f, cf, rings)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.3, 4.6, 0.3), cf * CFrame.new(sx * 1.2, 2.3, 0.3) * CFrame.Angles(math.rad(-10), 0, 0), WOOD_D, Mat.Wood, "TargetLeg")
	end
	local c = cf * CFrame.new(0, 3.6, 0) * CFrame.Angles(math.rad(-10), 0, 0)
	local cols = rings or { STRAW, RED, PAPER, RED }
	for i, col in ipairs(cols) do
		local d = 3.2 - (i - 1) * 0.75
		P(f, Vector3.new(0.2 + i * 0.02, d, d), c * CFrame.new(0, 0, -(i - 1) * 0.02) * CFrame.Angles(0, math.rad(90), 0), col, Mat.Fabric, "Target", Enum.PartType.Cylinder)
	end
	return c
end

---------------------------------------------------------------- 키트 (제자 한 명의 자리)
local KIT = {}
-- 소림 지객승: 비질하던 낙엽 더미와 세워 둔 대빗자루, 손님용 찻상
KIT.broom = function(f, F)
	local b = F * CFrame.new(2.4, 0, 0.6) * CFrame.Angles(0, 0, math.rad(-14))
	P(f, Vector3.new(0.2, 5.6, 0.2), b * CFrame.new(0, 3.2, 0), rgb(170, 140, 80), Mat.Wood, "BroomHandle")
	P(f, Vector3.new(1.2, 1.2, 0.5), b * CFrame.new(0, 0.6, 0), STRAW, Mat.Fabric, "BroomHead")
	local rr = Random.new(5)
	for i = 1, 10 do
		local col = ({ rgb(196, 120, 40), rgb(170, 70, 30), rgb(210, 170, 60) })[rr:NextInteger(1, 3)]
		P(f, Vector3.new(0.6, 0.08, 0.4), F * CFrame.new(-2.6 + rr:NextNumber(-0.9, 0.9), 0.05 + i * 0.03, -1.4 + rr:NextNumber(-0.9, 0.9)) * CFrame.Angles(0, rr:NextNumber(0, 6), 0), col, Mat.Fabric, "Leaf")
	end
	lowTable(f, F * CFrame.new(-2.8, 0, 1.6), 2.4, 1.6)
	cyl(f, 0.7, 0.5, F * CFrame.new(-3.2, 2.02, 1.6), rgb(90, 110, 90), Mat.Slate, "TeaBowl")
	cyl(f, 0.7, 0.5, F * CFrame.new(-2.4, 2.02, 1.6), rgb(90, 110, 90), Mat.Slate, "TeaBowl")
end
-- 소림 막내 나한: 앞에 목인장(팔 셋 달린 나무 인형)
KIT.dummy = function(f, F)
	local c = F * CFrame.new(0, 0, -3.2)
	cyl(f, 1.5, 6.2, c * CFrame.new(0, 3.1, 0), rgb(120, 82, 50), Mat.Wood, "WoodenMan")
	cyl(f, 2.6, 0.5, c * CFrame.new(0, 0.25, 0), STONE_D, Mat.Slate, "WoodenManBase")
	for k, a in ipairs({ -30, 30, 0 }) do
		P(f, Vector3.new(0.35, 0.35, 2), c * CFrame.new(0, 3 + k * 0.9, 0) * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 0, 1.1), WOOD_D, Mat.Wood, "WoodenManArm")
	end
	P(f, Vector3.new(0.35, 0.35, 1.6), c * CFrame.new(0, 1.3, 0.9) * CFrame.Angles(math.rad(-30), 0, 0), WOOD_D, Mat.Wood, "WoodenManLeg")
	weaponRack(f, F * CFrame.new(3.4, 0, 1) * CFrame.Angles(0, math.rad(-70), 0), "staff")
end
-- 무당 도동: 향 피우는 작은 향상(香床)과 향로, 향 연기
KIT.censerTable = function(f, F)
	local t = F * CFrame.new(2.8, 0, -0.6)
	lowTable(f, t, 2.6, 1.8, RED)
	local c = cyl(f, 1.1, 0.8, t * CFrame.new(0, 2.2, 0), rgb(120, 92, 52), Mat.Metal, "Censer")
	for i = -1, 1 do
		P(f, Vector3.new(0.06, 1, 0.06), t * CFrame.new(i * 0.2, 3, 0), rgb(160, 60, 40), Mat.SmoothPlastic, "Incense")
	end
	smoke(c, rgb(230, 230, 230))
	scroll(f, F * CFrame.new(-2.6, 0.25, 1.4), 2.2)
	cushion(f, F * CFrame.new(-2.6, 0, -0.6), rgb(60, 70, 110))
end
-- 무당 삼대제자: 태극 마당 곁, 검 거치대와 수련용 목검
KIT.swordRack = function(f, F)
	weaponRack(f, F * CFrame.new(3, 0, 1.2) * CFrame.Angles(0, math.rad(-60), 0), "sword")
	P(f, Vector3.new(0.18, 3.6, 0.3), F * CFrame.new(-2.2, 0.15, -0.8) * CFrame.Angles(math.rad(90), math.rad(30), 0), rgb(150, 110, 60), Mat.Wood, "WoodSword")
	cyl(f, 2.6, 0.25, F * CFrame.new(-2.6, 0.12, 1.6), rgb(240, 236, 226), Mat.Marble, "StepMark")
	cyl(f, 2.6, 0.25, F * CFrame.new(-5, 0.12, 0.2), rgb(30, 30, 34), Mat.Marble, "StepMark")
end
-- 화산 이대제자: 검총 곁, 검을 꽂은 작은 돌무더기와 숫돌
KIT.whetstone = function(f, F)
	local c = F * CFrame.new(-2.8, 0, 0.8)
	P(f, Vector3.new(2.6, 1.2, 2), c * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0.3, 0), STONE_D, Mat.Rock, "Cairn")
	P(f, Vector3.new(1.8, 0.9, 1.5), c * CFrame.new(0.2, 1.6, 0) * CFrame.Angles(0, 1, 0), STONE, Mat.Rock, "Cairn")
	for i = -1, 1 do
		P(f, Vector3.new(0.12, 3.4, 0.4), c * CFrame.new(i * 0.55, 3.2, 0) * CFrame.Angles(0, 0, math.rad(i * 8)), STEEL, Mat.Metal, "PlantedSword")
		P(f, Vector3.new(0.7, 0.14, 0.4), c * CFrame.new(i * 0.55 + i * 0.25, 4.9, 0) * CFrame.Angles(0, 0, math.rad(i * 8)), GOLD, Mat.Metal, "PlantedGuard")
	end
	local w = F * CFrame.new(2.6, 0, -0.4)
	P(f, Vector3.new(1.6, 1, 1.2), w * CFrame.new(0, 0.5, 0), WOOD_D, Mat.Wood, "WhetStand")
	P(f, Vector3.new(1.4, 0.3, 0.5), w * CFrame.new(0, 1.15, 0), rgb(90, 96, 104), Mat.Slate, "Whetstone")
	cyl(f, 0.8, 0.6, w * CFrame.new(0.9, 0.3, 0.6), rgb(70, 110, 130), Mat.Glass, "WaterBowl")
end
-- 화산 여검수: 매화나무 아래 돌 의자와 떨어진 꽃잎
KIT.petalBench = function(f, F)
	local b = F * CFrame.new(3, 0, 0.6) * CFrame.Angles(0, math.rad(-80), 0)
	P(f, Vector3.new(4, 0.5, 1.4), b * CFrame.new(0, 1.5, 0), STONE, Mat.Slate, "BenchTop")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.7, 1.3, 1.2), b * CFrame.new(sx * 1.4, 0.65, 0), STONE_D, Mat.Slate, "BenchLeg")
	end
	local rr = Random.new(12)
	for i = 1, 16 do
		local a, r = rr:NextNumber(0, 6.28), rr:NextNumber(0.6, 4.5)
		P(f, Vector3.new(0.45, 0.06, 0.35), F * CFrame.new(math.cos(a) * r, 0.05, math.sin(a) * r) * CFrame.Angles(0, a, 0), rgb(248, 190, 210):Lerp(Color3.new(1, 1, 1), rr:NextNumber(0, 0.4)), Mat.Fabric, "FallenPetal")
	end
	P(f, Vector3.new(0.14, 3.6, 0.35), F * CFrame.new(3, 2, 0.6) * CFrame.Angles(0, 0, math.rad(80)), STEEL, Mat.Metal, "RestingSword")
end
-- 아미 지객 비구니: 목어(木魚)를 올린 낮은 상과 방석, 염주
KIT.moktak = function(f, F)
	local t = F * CFrame.new(0, 0, -2.4)
	lowTable(f, t, 2.8, 1.6, rgb(120, 50, 40))
	P(f, Vector3.new(1.4, 1, 1.2), t * CFrame.new(-0.5, 2.3, 0), rgb(160, 80, 40), Mat.Wood, "Moktak", BALL)
	P(f, Vector3.new(0.12, 0.12, 1.2), t * CFrame.new(0.6, 1.85, 0) * CFrame.Angles(0, 0.5, 0), WOOD_D, Mat.Wood, "MoktakStick")
	P(f, Vector3.new(0.9, 0.2, 1.2), t * CFrame.new(0.8, 1.9, 0.1), rgb(230, 210, 150), Mat.Fabric, "Sutra")
	cushion(f, F * CFrame.new(2.6, 0, 0.4), rgb(200, 160, 60))
	cushion(f, F * CFrame.new(-2.6, 0, 0.4), rgb(200, 160, 60))
	local l = P(f, Vector3.new(0.8, 1.2, 0.8), F * CFrame.new(-2.6, 0.6, 2.2), rgb(255, 230, 170), Mat.Neon, "Lamp")
	l.Transparency = 0.3
	light(l, 10, 0.8)
end
-- 아미 속가 여제자: 약초 말리는 대발 시렁과 바구니
KIT.herbRack = function(f, F)
	local r = F * CFrame.new(3.2, 0, 0.8) * CFrame.Angles(0, math.rad(-80), 0)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.3, 4, 0.3), r * CFrame.new(sx * 1.8, 2, 0), WOOD_D, Mat.Wood, "RackPost")
	end
	local rr = Random.new(3)
	for k = 0, 2 do
		P(f, Vector3.new(3.8, 0.15, 1.6), r * CFrame.new(0, 1 + k * 1.2, 0), STRAW, Mat.Fabric, "DryingTray")
		for i = 1, 4 do
			local col = ({ rgb(110, 140, 70), rgb(160, 120, 70), rgb(190, 80, 90) })[k + 1]
			P(f, Vector3.new(0.6, 0.2, 0.5), r * CFrame.new(-1.5 + i * 0.7, 1.15 + k * 1.2, rr:NextNumber(-0.4, 0.4)), col, Mat.Fabric, "DriedHerb")
		end
	end
	cyl(f, 1.8, 1, F * CFrame.new(-2.2, 0.5, -0.8), STRAW, Mat.Fabric, "Basket")
	for i = 1, 4 do
		P(f, Vector3.new(0.5, 0.4, 0.5), F * CFrame.new(-2.2 + (i - 2.5) * 0.3, 1.05, -0.8), rgb(110, 150, 70), Mat.Fabric, "Herb", BALL)
	end
end
-- 곤륜 수문 제자: 눈 덮인 화로와 창 거치대
KIT.snowGuard = function(f, F)
	local b = F * CFrame.new(-2.8, 0, -0.6)
	cyl(f, 2.4, 0.5, b * CFrame.new(0, 0.25, 0), STONE_D, Mat.Slate, "BrazierBase")
	local bowl = cyl(f, 2.2, 1, b * CFrame.new(0, 2.6, 0), IRON, Mat.Metal, "Brazier")
	for a = 0, 2 do
		P(f, Vector3.new(0.25, 2.2, 0.25), b * CFrame.Angles(0, math.rad(a * 120), 0) * CFrame.new(0, 1.3, 0.7), IRON, Mat.Metal, "BrazierLeg")
	end
	local fire = Instance.new("Fire")
	fire.Size = 3
	fire.Heat = 5
	fire.Parent = bowl
	light(bowl, 16, 1.2, rgb(255, 160, 90))
	weaponRack(f, F * CFrame.new(3, 0, 1) * CFrame.Angles(0, math.rad(-70), 0), "spear")
	for i = 1, 3 do
		P(f, Vector3.new(1.6 + i * 0.5, 0.4, 1.4), F * CFrame.new(3.6 - i, 0.15, -2.2 + i * 0.4) * CFrame.Angles(0, i, 0), rgb(245, 248, 252), Mat.Snow, "SnowPile", BALL)
	end
end
-- 곤륜 운룡대팔식 수련생: 높이가 다른 돌기둥 셋 (뛰어오르기 연습)
KIT.steppingPosts = function(f, F)
	for i = 1, 3 do
		local h = 1.4 + i * 1.3
		local c = F * CFrame.new(2.2 + i * 1.6, 0, -0.6 + (i % 2) * 1.4)
		cyl(f, 1.5, h, c * CFrame.new(0, h / 2, 0), rgb(196, 220, 214), Mat.Marble, "JumpPost")
		cyl(f, 1.7, 0.3, c * CFrame.new(0, h + 0.1, 0), rgb(245, 248, 252), Mat.Snow, "JumpPostSnow")
	end
	cushion(f, F * CFrame.new(-2.4, 0, 0.6), rgb(90, 130, 150))
end
-- 공동 수문 권사: 철사장 모래 솥과 짚 감은 타격 기둥
KIT.sandPot = function(f, F)
	local s = F * CFrame.new(2.8, 0, -0.6)
	for a = 0, 2 do
		P(f, Vector3.new(0.3, 2.2, 0.3), s * CFrame.Angles(0, math.rad(a * 120), 0) * CFrame.new(0, 1.1, 0.8), IRON, Mat.Metal, "PotLeg")
	end
	cyl(f, 2.4, 1.2, s * CFrame.new(0, 2.6, 0), IRON, Mat.Metal, "SandPot")
	cyl(f, 2.1, 0.2, s * CFrame.new(0, 3.15, 0), rgb(210, 180, 120), Mat.Sand, "Sand")
	local p = F * CFrame.new(-2.8, 0, 0.4)
	P(f, Vector3.new(0.9, 6, 0.9), p * CFrame.new(0, 3, 0), WOOD_D, Mat.Wood, "StrikePost")
	P(f, Vector3.new(1.1, 2.4, 1.1), p * CFrame.new(0, 3.6, 0), STRAW, Mat.Fabric, "StrikePad")
	for _, y in ipairs({ 2.6, 4.6 }) do
		P(f, Vector3.new(1.2, 0.2, 1.2), p * CFrame.new(0, y, 0), rgb(120, 80, 40), Mat.Fabric, "StrikeRope")
	end
end
-- 공동 서생 제자: 비석 앞 서안(書案), 펼친 두루마리·붓·벼루
KIT.readingDesk = function(f, F)
	local t = F * CFrame.new(0, 0, -2.2)
	desk(f, t, 3.4, 1.6, rgb(96, 62, 40))
	P(f, Vector3.new(2, 0.06, 1.1), t * CFrame.new(-0.3, 3, 0), PAPER, Mat.Fabric, "OpenScroll")
	P(f, Vector3.new(0.7, 0.2, 0.5), t * CFrame.new(1.2, 3.05, 0.2), rgb(40, 40, 44), Mat.Slate, "Inkstone")
	P(f, Vector3.new(0.08, 0.08, 1), t * CFrame.new(1.2, 3.1, -0.4) * CFrame.Angles(0, 0.4, 0), WOOD_D, Mat.Wood, "Brush")
	for i = 1, 3 do
		scroll(f, F * CFrame.new(2.6, 0.25 + (i - 1) * 0.45, 1) * CFrame.Angles(0, math.rad(i * 15), 0), 2)
	end
end
-- 점창 쾌검 제자: 짚 인형 둘
KIT.strawTargets = function(f, F)
	strawDummy(f, F * CFrame.new(-3, 0, -1.6))
	strawDummy(f, F * CFrame.new(3, 0, -1.2) * CFrame.Angles(0, 0.5, 0))
	P(f, Vector3.new(1.4, 0.3, 0.6), F * CFrame.new(-3.4, 0.15, 0.4), STRAW, Mat.Fabric, "CutStraw")
end
-- 점창 한량 제자: 호숫가 낚시 (걸상·낚싯대·물통)
KIT.fishing = function(f, F, _, ctx)
	local s = F * CFrame.new(2.2, 0, 0.6)
	P(f, Vector3.new(1.4, 0.3, 1.2), s * CFrame.new(0, 1.3, 0), WOOD, Mat.Wood, "Stool")
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.2, 1.2, 1), s * CFrame.new(sx * 0.55, 0.6, 0), WOOD_D, Mat.Wood, "StoolLeg")
	end
	local rod = F * CFrame.new(1.2, 1.2, -0.6) * CFrame.Angles(math.rad(28), 0, 0)
	P(f, Vector3.new(0.12, 0.12, 8), rod * CFrame.new(0, 0, -4), rgb(150, 130, 70), Mat.Wood, "FishingRod")
	local tip = (rod * CFrame.new(0, 0, -8)).Position
	local wy = (ctx and ctx.waterY) or (F.Y - 0.3)
	local line = P(f, Vector3.new(0.03, math.max(0.2, tip.Y - wy), 0.03), CFrame.new(tip.X, (tip.Y + wy) / 2, tip.Z), rgb(240, 240, 240), Mat.SmoothPlastic, "FishingLine")
	line.Transparency = 0.3
	P(f, Vector3.new(0.4, 0.4, 0.4), CFrame.new(tip.X, wy + 0.1, tip.Z), RED, Mat.SmoothPlastic, "Bobber", BALL)
	cyl(f, 1.2, 1.1, F * CFrame.new(-2.2, 0.55, 0.8), WOOD, Mat.WoodPlanks, "Bucket")
	jar(f, F * CFrame.new(-3.2, 0, 1.6), 1.2)
end
-- 청성 지객 도사: 청성 찻상 (찻주전자·찻잔·차 항아리)
KIT.teaTable = function(f, F)
	local t = F * CFrame.new(0, 0, -2.4)
	lowTable(f, t, 3, 2, rgb(80, 96, 60))
	P(f, Vector3.new(1, 0.9, 1), t * CFrame.new(-0.6, 2.2, 0), rgb(120, 70, 50), Mat.Slate, "Teapot", BALL)
	P(f, Vector3.new(0.6, 0.18, 0.18), t * CFrame.new(-1.2, 2.3, 0) * CFrame.Angles(0, 0, math.rad(30)), rgb(120, 70, 50), Mat.Slate, "TeapotSpout")
	for i = 0, 2 do
		cyl(f, 0.45, 0.3, t * CFrame.new(0.4 + i * 0.5, 1.93, 0.3), rgb(230, 230, 220), Mat.Marble, "TeaCup")
	end
	jar(f, F * CFrame.new(2.6, 0, 1), 1.6, rgb(70, 90, 60))
	cushion(f, F * CFrame.new(-1.4, 0, -4.4), rgb(80, 110, 70))
	cushion(f, F * CFrame.new(1.4, 0, -4.4), rgb(80, 110, 70))
end
-- 청성 여검수: 베어 넘긴 대나무 표적
KIT.bambooTargets = function(f, F)
	local rr = Random.new(21)
	for i = 1, 5 do
		local h = rr:NextNumber(2.4, 4.6)
		local c = F * CFrame.new(-4 + i * 1.6, 0, -2.4 + rr:NextNumber(-0.5, 0.5))
		cyl(f, 0.5, h, c * CFrame.new(0, h / 2, 0), rgb(110, 160, 80), Mat.SmoothPlastic, "BambooStake")
		P(f, Vector3.new(0.52, 0.1, 0.52), c * CFrame.new(0, h + 0.02, 0) * CFrame.Angles(math.rad(35), 0, 0), rgb(220, 230, 170), Mat.SmoothPlastic, "BambooCut")
	end
	for i = 1, 3 do
		cyl(f, 0.45, 2.4, F * CFrame.new(2.6, 0.25, 0.6 + i * 0.5) * CFrame.Angles(0, 0, math.rad(90)) * CFrame.Angles(0, rr:NextNumber(-0.4, 0.4), 0), rgb(120, 160, 80), Mat.SmoothPlastic, "FallenBamboo")
	end
end
-- 종남 지객 도사: 방명록 서안과 장대 등
KIT.registry = function(f, F)
	local t = F * CFrame.new(0, 0, -2.2)
	desk(f, t, 3, 1.4, rgb(70, 50, 40))
	P(f, Vector3.new(1.4, 0.25, 1), t * CFrame.new(-0.5, 3.05, 0), rgb(160, 40, 40), Mat.Fabric, "GuestBook")
	P(f, Vector3.new(1.3, 0.05, 0.9), t * CFrame.new(-0.5, 3.2, 0), PAPER, Mat.Fabric, "GuestBookPage")
	P(f, Vector3.new(0.08, 0.08, 1), t * CFrame.new(0.8, 3.05, 0) * CFrame.Angles(0, 0.4, 0), WOOD_D, Mat.Wood, "Brush")
	local pole = F * CFrame.new(-3.8, 0, 0.8)
	P(f, Vector3.new(0.3, 7, 0.3), pole * CFrame.new(0, 3.5, 0), WOOD_D, Mat.Wood, "LanternPole")
	P(f, Vector3.new(1.6, 0.2, 0.2), pole * CFrame.new(0.7, 6.9, 0), WOOD_D, Mat.Wood, "LanternArm")
	local l = cyl(f, 1.2, 1.5, pole * CFrame.new(1.3, 5.9, 0), rgb(240, 230, 200), Mat.Neon, "PaperLantern")
	l.Transparency = 0.2
	light(l, 14, 1)
end
-- 종남 밤샘 수련생: 비석 앞 방석, 촛불, 흩어진 탁본
KIT.nightVigil = function(f, F)
	cushion(f, F * CFrame.new(0, 0, -1.2), rgb(60, 60, 80))
	for i, x in ipairs({ -2, 2 }) do
		local c = F * CFrame.new(x, 0, -2.8)
		cyl(f, 0.5, 1.4, c * CFrame.new(0, 0.7, 0), rgb(240, 236, 220), Mat.SmoothPlastic, "Candle")
		local fl = P(f, Vector3.new(0.25, 0.45, 0.25), c * CFrame.new(0, 1.65, 0), rgb(255, 200, 100), Mat.Neon, "CandleFlame", BALL)
		if i == 1 then
			light(fl, 12, 1.1, rgb(255, 190, 110))
		end
	end
	local rr = Random.new(8)
	for i = 1, 5 do
		P(f, Vector3.new(1.2, 0.05, 1.6), F * CFrame.new((i % 2 == 0 and 1 or -1) * rr:NextNumber(1.4, 3), 0.04, rr:NextNumber(0.4, 2.6)) * CFrame.Angles(0, rr:NextNumber(-0.6, 0.6), 0), i % 2 == 0 and rgb(40, 40, 44) or PAPER, Mat.Fabric, "Rubbing")
	end
	scroll(f, F * CFrame.new(2.6, 0.25, 0.4), 2)
end
-- 개방 소문 담당: 쪽지가 덕지덕지 붙은 소문 게시판과 술동이
KIT.rumorBoard = function(f, F)
	local b = F * CFrame.new(2.8, 0, 0.8) * CFrame.Angles(0, math.rad(-70), 0)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(0.3, 5.6, 0.3), b * CFrame.new(sx * 1.9, 2.8, 0), WOOD_D, Mat.Wood, "BoardPost")
	end
	P(f, Vector3.new(4, 2.8, 0.2), b * CFrame.new(0, 3.6, 0), rgb(120, 90, 60), Mat.WoodPlanks, "RumorBoard")
	local rr = Random.new(4)
	for i = 1, 7 do
		P(f, Vector3.new(rr:NextNumber(0.6, 1), rr:NextNumber(0.7, 1.1), 0.05), b * CFrame.new(rr:NextNumber(-1.5, 1.5), 3.6 + rr:NextNumber(-1, 1), -0.13) * CFrame.Angles(0, 0, rr:NextNumber(-0.3, 0.3)), PAPER:Lerp(rgb(200, 180, 140), rr:NextNumber()), Mat.Fabric, "RumorNote")
	end
	jar(f, F * CFrame.new(-2.4, 0, 0.6), 1.8)
	cyl(f, 0.6, 0.3, F * CFrame.new(-1.4, 0.15, -0.6), rgb(150, 120, 80), Mat.Wood, "Bowl")
end
-- 개방 꼬마 거지: 타구봉 연습하는 짚 인형, 동냥 그릇, 나뭇가지 더미
KIT.stickPractice = function(f, F)
	strawDummy(f, F * CFrame.new(0, 0, -3.4))
	cyl(f, 1, 0.4, F * CFrame.new(2.4, 0.2, 0.4), rgb(140, 110, 70), Mat.Wood, "BeggingBowl")
	for i = 1, 3 do
		P(f, Vector3.new(0.3, 0.2, 0.3), F * CFrame.new(2.4 + (i - 2) * 0.2, 0.45, 0.4), rgb(180, 150, 90), Mat.Metal, "Coin", Enum.PartType.Cylinder)
	end
	local rr = Random.new(6)
	for i = 1, 6 do
		P(f, Vector3.new(0.18, 0.18, rr:NextNumber(2, 3.2)), F * CFrame.new(-2.6 + rr:NextNumber(-0.4, 0.4), 0.12 + i * 0.1, 0.8) * CFrame.Angles(0, rr:NextNumber(-0.8, 0.8), 0), rgb(110, 80, 50), Mat.Wood, "Stick")
	end
end
-- 남궁 호위무사: 창궁 깃발 세운 초소와 검 거치대
KIT.guardPost = function(f, F, color)
	local pole = F * CFrame.new(-2.6, 0, 0.8)
	cyl(f, 1.6, 0.6, pole * CFrame.new(0, 0.3, 0), STONE_D, Mat.Slate, "FlagBase")
	P(f, Vector3.new(0.3, 9, 0.3), pole * CFrame.new(0, 4.8, 0), WOOD_D, Mat.Wood, "FlagPole")
	local flag = P(f, Vector3.new(0.1, 3.4, 2.4), pole * CFrame.new(0, 7.4, -1.3), color or rgb(40, 90, 170), Mat.Fabric, "GuardFlag")
	flag.CanCollide = false
	P(f, Vector3.new(0.12, 3.5, 0.12), pole * CFrame.new(0, 7.4, -2.5), GOLD, Mat.Metal, "FlagEdge")
	weaponRack(f, F * CFrame.new(3, 0, 1) * CFrame.Angles(0, math.rad(-70), 0), "sword")
end
-- 남궁 다도 시비: 칠기 찻상, 다구 한 벌, 화병의 매화 가지
KIT.teaSet = function(f, F)
	local t = F * CFrame.new(0, 0, -2.4)
	lowTable(f, t, 3.2, 2, rgb(110, 26, 22))
	P(f, Vector3.new(3.24, 0.08, 0.15), t * CFrame.new(0, 1.8, -0.95), GOLD, Mat.Metal, "TableInlay")
	P(f, Vector3.new(0.9, 0.8, 0.9), t * CFrame.new(-0.8, 2.15, 0), rgb(236, 236, 228), Mat.Marble, "Teapot", BALL)
	P(f, Vector3.new(0.5, 0.15, 0.15), t * CFrame.new(-1.3, 2.25, 0) * CFrame.Angles(0, 0, math.rad(30)), rgb(236, 236, 228), Mat.Marble, "TeapotSpout")
	P(f, Vector3.new(1.6, 0.1, 1), t * CFrame.new(0.6, 1.83, 0.1), rgb(70, 50, 40), Mat.Wood, "TeaTray")
	for i = 0, 3 do
		cyl(f, 0.4, 0.28, t * CFrame.new(0.05 + i * 0.38, 2.02, 0.1), rgb(70, 110, 170), Mat.Marble, "TeaCup")
	end
	local v = F * CFrame.new(2.8, 0, 0.6)
	P(f, Vector3.new(0.9, 1.6, 0.9), v * CFrame.new(0, 0.8, 0), rgb(60, 100, 160), Mat.Marble, "Vase", BALL)
	for k = 1, 3 do
		local br = v * CFrame.new(0, 1.6, 0) * CFrame.Angles(0, k * 2, math.rad(18))
		P(f, Vector3.new(0.1, 2.4, 0.1), br * CFrame.new(0, 1.2, 0), WOOD_D, Mat.Wood, "PlumTwig")
		P(f, Vector3.new(0.45, 0.45, 0.45), br * CFrame.new(0, 2.3, 0), rgb(250, 200, 214), Mat.Fabric, "PlumFlower", BALL)
	end
	cushion(f, F * CFrame.new(0, 0, -4.4), rgb(170, 40, 40))
end
-- 제갈 진법 서생: 팔괘 진도를 펼친 서안과 수판, 쌓인 책
KIT.baguaDesk = function(f, F)
	local t = F * CFrame.new(0, 0, -2.2)
	desk(f, t, 3.4, 1.8, rgb(80, 60, 44))
	cyl(f, 1.5, 0.06, t * CFrame.new(-0.4, 3, 0), PAPER, Mat.Fabric, "BaguaMap")
	for k = 0, 7 do
		P(f, Vector3.new(0.12, 0.07, 0.4), t * CFrame.new(-0.4, 3.02, 0) * CFrame.Angles(0, math.rad(k * 45), 0) * CFrame.new(0, 0, 0.55), rgb(30, 30, 30), Mat.SmoothPlastic, "Trigram")
	end
	P(f, Vector3.new(1, 0.15, 0.6), t * CFrame.new(1.1, 3.05, 0.1), WOOD_D, Mat.Wood, "Abacus")
	for i = 1, 4 do
		P(f, Vector3.new(1.4, 0.35, 1), F * CFrame.new(2.6, (i - 0.5) * 0.36, 1.2) * CFrame.Angles(0, i * 0.2, 0), ({ rgb(60, 80, 120), rgb(120, 40, 40), rgb(70, 100, 70), rgb(150, 120, 70) })[i], Mat.Fabric, "Book")
	end
end
-- 제갈 기관 장인: 톱니바퀴·목우(木牛)가 놓인 작업대와 연장
KIT.workbench = function(f, F)
	local t = F * CFrame.new(2.6, 0, -0.6) * CFrame.Angles(0, math.rad(-80), 0)
	desk(f, t, 4, 1.8, rgb(120, 86, 54))
	for i, d in ipairs({ 1.4, 0.9, 0.6 }) do
		local g = P(f, Vector3.new(0.25, d, d), t * CFrame.new(-1.3 + i * 0.6, 3 + d / 2, 0.2) * CFrame.Angles(0, math.rad(90), 0), rgb(150, 120, 70), Mat.Metal, "Gear", Enum.PartType.Cylinder)
		g.CanCollide = false
	end
	P(f, Vector3.new(0.12, 0.12, 1), t * CFrame.new(1.4, 3.05, 0) * CFrame.Angles(0, 0.4, 0), IRON, Mat.Metal, "Chisel")
	-- 목우유마: 나무 소 모형
	local ox = F * CFrame.new(-2.8, 0, 0.6)
	P(f, Vector3.new(1.4, 1.2, 2.6), ox * CFrame.new(0, 1.8, 0), rgb(130, 90, 56), Mat.Wood, "WoodenOx")
	P(f, Vector3.new(1, 1, 1), ox * CFrame.new(0, 2.4, -1.6), rgb(130, 90, 56), Mat.Wood, "WoodenOxHead")
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(f, Vector3.new(0.35, 1.2, 0.35), ox * CFrame.new(sx * 0.5, 0.6, sz * 0.9), WOOD_D, Mat.Wood, "WoodenOxLeg")
		end
	end
	cyl(f, 0.5, 0.3, ox * CFrame.new(0.75, 1.8, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Mat.Metal, "WoodenOxGear")
end
-- 팽가 수문 무사: 받침대에 세운 큰 도(刀)와 범 가죽 깔개
KIT.bigDaoStand = function(f, F)
	local s = F * CFrame.new(-2.8, 0, 0.6)
	P(f, Vector3.new(2, 0.6, 1.4), s * CFrame.new(0, 0.3, 0), STONE_D, Mat.Slate, "DaoBase")
	P(f, Vector3.new(0.3, 6, 1.6), s * CFrame.new(0, 3.6, 0), STEEL, Mat.Metal, "BigDao")
	P(f, Vector3.new(0.35, 5.6, 0.25), s * CFrame.new(0, 3.6, -0.75), rgb(160, 164, 170), Mat.Metal, "BigDaoBack")
	P(f, Vector3.new(1.4, 0.3, 0.6), s * CFrame.new(0, 6.7, 0), GOLD, Mat.Metal, "BigDaoGuard")
	P(f, Vector3.new(0.4, 1.8, 0.4), s * CFrame.new(0, 7.8, 0), RED, Mat.Fabric, "BigDaoGrip")
	P(f, Vector3.new(3.6, 0.12, 2.4), F * CFrame.new(2.6, 0.06, -0.6), rgb(220, 140, 50), Mat.Fabric, "TigerRug")
	for i = -1, 1 do
		P(f, Vector3.new(3.62, 0.14, 0.3), F * CFrame.new(2.6, 0.07, -0.6 + i * 0.7), rgb(30, 22, 18), Mat.Fabric, "TigerStripe")
	end
end
-- 팽가 팔뚝 자랑 도객: 들돌(석쇄)과 둥근 들돌, 팔씨름 통나무 상
KIT.stoneWeights = function(f, F)
	for i, x in ipairs({ -2.6, -3.8 }) do
		local c = F * CFrame.new(x, 0, 0.6 + i * 0.6)
		P(f, Vector3.new(1.4, 1.1, 1), c * CFrame.new(0, 0.55, 0), STONE_D, Mat.Rock, "StoneLock")
		P(f, Vector3.new(0.9, 0.3, 0.3), c * CFrame.new(0, 1.4, 0), STONE_D, Mat.Rock, "StoneLockHandle")
		for _, sx in ipairs({ -1, 1 }) do
			P(f, Vector3.new(0.25, 0.5, 0.3), c * CFrame.new(sx * 0.45, 1.15, 0), STONE_D, Mat.Rock, "StoneLockHandle")
		end
	end
	P(f, Vector3.new(1.8, 1.8, 1.8), F * CFrame.new(-2.4, 0.9, -1.4), STONE, Mat.Rock, "LiftStone", BALL)
	local t = F * CFrame.new(2.8, 0, -0.6)
	cyl(f, 2.4, 2.2, t * CFrame.new(0, 1.1, 0), rgb(110, 76, 48), Mat.Wood, "StumpTable")
	cyl(f, 2.5, 0.15, t * CFrame.new(0, 2.25, 0), rgb(150, 110, 70), Mat.Wood, "StumpRing")
	jar(f, F * CFrame.new(3.6, 0, 1.4), 1.3)
end
-- 당가 암기 호위: 비도·암기가 꽂힌 과녁 둘
KIT.dartBoards = function(f, F)
	for i, x in ipairs({ -3, 3 }) do
		local c = targetBoard(f, F * CFrame.new(x, 0, -2) * CFrame.Angles(0, math.rad(i == 1 and 25 or -25), 0), { rgb(60, 50, 40), rgb(120, 40, 140), rgb(60, 50, 40), rgb(200, 220, 80) })
		local rr = Random.new(i)
		for k = 1, 4 do
			P(f, Vector3.new(0.08, 0.08, 0.8), c * CFrame.new(rr:NextNumber(-0.9, 0.9), rr:NextNumber(-0.9, 0.9), -0.4) , STEEL, Mat.Metal, "ThrownDart")
		end
	end
	P(f, Vector3.new(1.4, 0.8, 1), F * CFrame.new(2.4, 0.4, 1.2), rgb(40, 34, 30), Mat.Wood, "DartBox")
end
-- 당가 정원 시녀: 물뿌리개와 약초 바구니, 작은 화분 셋
KIT.gardenCare = function(f, F)
	local w = F * CFrame.new(2.4, 0, -0.8)
	cyl(f, 1, 1.1, w * CFrame.new(0, 0.55, 0), rgb(120, 130, 120), Mat.Metal, "WateringCan")
	P(f, Vector3.new(0.16, 0.16, 1.2), w * CFrame.new(0, 0.8, -0.8) * CFrame.Angles(math.rad(-30), 0, 0), rgb(120, 130, 120), Mat.Metal, "WateringSpout")
	cyl(f, 1.7, 0.9, F * CFrame.new(-2.4, 0.45, -0.4), STRAW, Mat.Fabric, "Basket")
	for i = 1, 4 do
		P(f, Vector3.new(0.5, 0.45, 0.5), F * CFrame.new(-2.4 + (i - 2.5) * 0.32, 1, -0.4), i % 2 == 0 and rgb(150, 60, 190) or rgb(100, 160, 70), Mat.Fabric, "PickedHerb", BALL)
	end
	for i = 1, 3 do
		local c = F * CFrame.new(-1.6 + i * 1.1, 0, 1.8)
		cyl(f, 0.9, 0.8, c * CFrame.new(0, 0.4, 0), rgb(150, 90, 60), Mat.Slate, "Pot")
		P(f, Vector3.new(0.6, 0.8, 0.6), c * CFrame.new(0, 1.1, 0), rgb(90, 150, 70), Mat.Fabric, "PotHerb", BALL)
		P(f, Vector3.new(0.3, 0.3, 0.3), c * CFrame.new(0, 1.6, 0), rgb(160, 70, 200), Mat.Neon, "PotFlower", BALL)
	end
end
-- 모용 호위무사: 석등과 검 거치대
KIT.lanternGuard = function(f, F)
	local l = F * CFrame.new(-2.8, 0, 0.4)
	P(f, Vector3.new(1.4, 0.5, 1.4), l * CFrame.new(0, 0.25, 0), STONE_D, Mat.Slate, "LanternBase")
	P(f, Vector3.new(0.6, 2.6, 0.6), l * CFrame.new(0, 1.8, 0), STONE, Mat.Slate, "LanternPost")
	local g = P(f, Vector3.new(1.2, 1, 1.2), l * CFrame.new(0, 3.6, 0), rgb(255, 230, 170), Mat.Neon, "LanternGlow")
	g.Transparency = 0.2
	light(g, 12, 1)
	P(f, Vector3.new(1.8, 0.4, 1.8), l * CFrame.new(0, 4.3, 0), STONE_D, Mat.Slate, "LanternRoof")
	weaponRack(f, F * CFrame.new(3, 0, 1) * CFrame.Angles(0, math.rad(-70), 0), "sword")
end
-- 모용 뱃사공 시녀: 연못가에 매어 둔 쪽배와 노, 연밥 바구니 (배는 물 위, ctx.water 높이)
KIT.boat = function(f, F, _, ctx)
	local wy = ctx and ctx.waterY
	local b = F * CFrame.new(0, 0, -6.6)
	if wy then
		b = CFrame.new(b.X, wy + 0.2, b.Z) * b.Rotation
	end
	b = b * CFrame.Angles(0, math.rad(90), 0)
	P(f, Vector3.new(6, 0.3, 2), b * CFrame.new(0, 0.2, 0), rgb(120, 80, 50), Mat.WoodPlanks, "BoatFloor")
	for _, sz in ipairs({ -1, 1 }) do
		P(f, Vector3.new(6, 0.9, 0.25), b * CFrame.new(0, 0.6, sz * 1), rgb(100, 66, 40), Mat.WoodPlanks, "BoatSide")
	end
	for _, sx in ipairs({ -1, 1 }) do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = Vector3.new(2.2, 0.9, 1.4)
		w.CFrame = b * CFrame.new(sx * 3.6, 0.6, 0) * CFrame.Angles(0, math.rad(sx * -90), 0)
		w.Color = rgb(100, 66, 40)
		w.Material = Mat.WoodPlanks
		w.Name = "BoatBow"
		w.Parent = f
	end
	P(f, Vector3.new(0.16, 0.16, 5), F * CFrame.new(1.6, 2.4, 0.4) * CFrame.Angles(math.rad(70), 0, math.rad(10)), rgb(150, 110, 60), Mat.Wood, "Oar")
	cyl(f, 1.5, 0.8, F * CFrame.new(-2.2, 0.4, 0.4), STRAW, Mat.Fabric, "LotusBasket")
	for i = 1, 3 do
		cyl(f, 0.6, 0.3, F * CFrame.new(-2.2 + (i - 2) * 0.4, 0.95, 0.4), rgb(140, 170, 80), Mat.SmoothPlastic, "LotusPod")
	end
	-- 매어 둔 밧줄 말뚝
	P(f, Vector3.new(0.4, 2.2, 0.4), F * CFrame.new(1.4, 1.1, -1.8), WOOD_D, Mat.Wood, "MooringPost")
end

---------------------------------------------------------------- 문파별 배치
-- at: "gate" = 산문(패루) 안쪽 길가 / near = 이 이름의 장식 곁 (가까운 것 하나)
-- face: nil = 길 쪽(손님)을 본다 / "anchor" = 장식 쪽(호수·연못)을 본다
local SPEC = {
	shaolin = { { at = "gate", kit = "broom" }, { near = { "PlumStake" }, kit = "dummy" } },
	wudang = { { at = "gate", kit = "censerTable" }, { near = { "TaijiDisc", "TaijiCanvas" }, kit = "swordRack" } },
	huashan = { { near = { "Pommel", "SwordBase" }, kit = "whetstone" }, { near = { "Tree" }, kit = "petalBench" } },
	emei = { { at = "gate", kit = "moktak" }, { near = { "ElephantBody" }, kit = "herbRack" } },
	kunlun = { { at = "gate", kit = "snowGuard" }, { near = { "JadePillar" }, kit = "steppingPosts" } },
	kongtong = { { at = "gate", kit = "sandPot" }, { near = { "SteleBase", "Statue" }, kit = "readingDesk" } },
	diancang = { { near = { "PagodaBase" }, kit = "strawTargets" }, { near = { "LakeRim" }, kit = "fishing", face = "anchor" } },
	qingcheng = { { at = "gate", kit = "teaTable" }, { near = { "Bamboo" }, kit = "bambooTargets" } },
	zhongnan = { { at = "gate", kit = "registry" }, { near = { "Stele" }, kit = "nightVigil" } },
	beggars = { { near = { "GatePost" }, kit = "rumorBoard" }, { near = { "Fire" }, kit = "stickPractice" } },
	namgung = { { at = "gate", kit = "guardPost" }, { near = { "HorseHeadWall", "Censer" }, kit = "teaSet" } },
	zhuge = { { near = { "BaguaCenter" }, kit = "baguaDesk" }, { near = { "LibraryBase" }, kit = "workbench" } },
	peng = { { at = "gate", kit = "bigDaoStand" }, { near = { "WatchTower" }, kit = "stoneWeights" } },
	tang = { { near = { "Needle", "Target" }, kit = "dartBoards" }, { near = { "PoisonRim", "PoisonFlower" }, kit = "gardenCare" } },
	murong = { { at = "gate", kit = "lanternGuard" }, { near = { "LotusLeaf" }, kit = "boat", face = "anchor" } },
}

---------------------------------------------------------------- 자리 찾기
local function excludeList(v)
	local list = {}
	local npcs = workspace:FindFirstChild("NPCs")
	if npcs then
		table.insert(list, npcs)
	end
	local posts = v:FindFirstChild("Posts")
	if posts then
		table.insert(list, posts)
	end
	return list
end
local function groundAt(v, pos, topY)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = excludeList(v)
	return workspace:Raycast(Vector3.new(pos.X, topY, pos.Z), Vector3.new(0, -60, 0), rp)
end
-- 이 자리에 제자와 소품(가로세로 9 안팎)이 들어갈 만큼 비어 있나
local function isFree(v, p, half)
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Exclude
	local npcs = workspace:FindFirstChild("NPCs")
	op.FilterDescendantsInstances = npcs and { npcs } or {} -- 앞서 놓은 다른 제자의 소품과도 겹치지 않게 (Posts는 빼지 않는다)
	local parts = workspace:GetPartBoundsInBox(CFrame.new(p + Vector3.new(0, 3.4, 0)), Vector3.new(half * 2, 5.6, half * 2), op)
	for _, q in ipairs(parts) do
		if q.Transparency < 1 or q.CanCollide then
			return false
		end
	end
	return true
end
local function nearestNamed(v, names, from, maxD, ok)
	local best, bd = nil, maxD
	local want = {}
	for _, n in ipairs(names) do
		want[n] = true
	end
	for _, d in ipairs(v:GetDescendants()) do
		if want[d.Name] and (d:IsA("BasePart") or d:IsA("Model")) then
			local pos = d:IsA("Model") and d:GetPivot().Position or d.Position
			local dist = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(from.X, 0, from.Z)).Magnitude
			if dist < bd and (not ok or ok(pos)) then
				best, bd = d, dist
			end
		end
	end
	return best
end

-- 둘레를 돌며 빈 자리를 찾는다: 길(문에서 뻗는 선)을 막지 않고, 땅이 평평하고, 물이 아닌 곳
local function findSpot(v, center, r0, foot, look, refY, avoid)
	local function pathDist(p)
		local rel = Vector3.new(p.X - foot.X, 0, p.Z - foot.Z)
		local along = rel:Dot(look)
		if along < 0 then
			return rel.Magnitude
		end
		return (rel - look * along).Magnitude
	end
	for _, half in ipairs({ 4.5, 3.2, 2.4 }) do
		for r = r0, r0 + 40, 2 do
			-- 길에 가까운 방향부터
			local cands = {}
			for k = 0, 15 do
				local a = k / 16 * math.pi * 2
				local p = center + Vector3.new(math.cos(a) * r, 0, math.sin(a) * r)
				table.insert(cands, p)
			end
			table.sort(cands, function(a, b)
				return pathDist(a) < pathDist(b)
			end)
			for _, p in ipairs(cands) do
				if pathDist(p) > 6 and (pathDist(p) < 70) and (not avoid or (p - avoid).Magnitude > 16) then
					local hit = groundAt(v, p, refY + 30)
					-- 물(지형 물 + 연못·호수 물 파트)은 안 된다
					local wet = hit and (hit.Material == Enum.Material.Water or hit.Material == Enum.Material.Glass or hit.Instance.Name:find("Water") or hit.Instance.Name:find("Lotus") or hit.Instance.Name:find("Lily"))
					if hit and not wet and math.abs(hit.Position.Y - refY) < 4.5 then
						local g = hit.Position
						local ok = true
						for _, o in ipairs({ Vector3.new(2, 0, 0), Vector3.new(-2, 0, 0), Vector3.new(0, 0, 2), Vector3.new(0, 0, -2) }) do
							local h2 = groundAt(v, g + o, g.Y + 6)
							if not h2 or math.abs(h2.Position.Y - g.Y) > 1.3 then
								ok = false
								break
							end
						end
						if ok and isFree(v, g, half) then
							return g
						end
					end
				end
			end
		end
	end
	return nil
end

function D.build(v)
	local id = v:GetAttribute("RegionId")
	local e = v:FindFirstChild("HqEntrance")
	local spec = SPEC[id]
	if not (e and spec) then
		return nil
	end
	local old = v:FindFirstChild("Posts")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Folder")
	f.Name = "Posts"
	f.Parent = v
	local cf = e.CFrame
	local foot = cf.Position - Vector3.new(0, e.Size.Y / 2, 0)
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z).Unit
	local right = Vector3.new(cf.RightVector.X, 0, cf.RightVector.Z).Unit
	local report = {}
	for slot, s in ipairs(spec) do
		local center, r0, anchor
		if s.at == "gate" then
			-- 패루(또는 산문 기둥)가 있으면 그 안쪽 몇 걸음, 없으면 문에서 45쯤
			local gate = nearestNamed(v, { "PaifangPost", "PaifangBase", "GatePost" }, foot + look * 60, 90)
			local L = 45
			if gate then
				L = math.clamp((gate.Position - foot):Dot(look) - 10, 26, 80)
			end
			center = foot + look * L + right * (slot == 1 and 9 or -9)
			r0 = 0
		else
			-- 정전 앞(마당 쪽)에 있는 장식만: 정전 뒤는 손님이 가지 않는다
			anchor = nearestNamed(v, s.near, foot, 140, function(pos)
				return (pos - foot):Dot(look) > 6
			end)
			if anchor then
				local apos = anchor:IsA("Model") and anchor:GetPivot().Position or anchor.Position
				local asize = anchor:IsA("Model") and anchor:GetExtentsSize() or anchor.Size
				center = Vector3.new(apos.X, foot.Y, apos.Z)
				r0 = math.max(asize.X, asize.Z) / 2 + 4
				if r0 > 30 then
					-- 아주 큰 장식(호수 테두리 등)은 그 가장자리 가까운 곳부터
					r0 = 6
				end
			else
				center = foot + look * 45 + right * (slot == 1 and 12 or -12)
				r0 = 0
			end
		end
		-- 기준 높이: 장식 곁이면 그 장식 발밑 땅, 아니면 마당(문에서 30 앞) 땅 (정전 기단 위·담장 위에 서지 않게)
		local probe = foot + look * 30
		if anchor then
			local toFoot = Vector3.new(foot.X - center.X, 0, foot.Z - center.Z)
			probe = center + (toFoot.Magnitude > 0.1 and toFoot.Unit or look) * math.min(r0, toFoot.Magnitude)
		end
		local refHit = groundAt(v, probe, foot.Y + 20)
		if refHit and (refHit.Material == Enum.Material.Glass or refHit.Material == Enum.Material.Water or refHit.Instance.Name:find("Water")) then
			refHit = groundAt(v, foot + look * 30, foot.Y + 20)
		end
		local refY = refHit and refHit.Position.Y or foot.Y
		local spot
		local waterTop
		if s.face == "anchor" and anchor then
			-- 물가: 장식(호수·연못) 가운데서 마당 쪽으로 걸어 나오다 처음 만나는, 물높이와 비슷한 마른 땅(테두리 돌·둑) 위
			local best, bd = nil, 120
			for _, d in ipairs(v:GetDescendants()) do
				if d:IsA("BasePart") and (d.Name:find("Water") or d.Name == "Lake") then
					local dd = (Vector3.new(d.Position.X - center.X, 0, d.Position.Z - center.Z)).Magnitude
					if dd < bd then
						best, bd = d, dd
					end
				end
			end
			waterTop = best and (best.Position.Y + best.Size.Y / 2) or center.Y
			local yard = foot + look * 30
			local dir = Vector3.new(yard.X - center.X, 0, yard.Z - center.Z)
			for d = 2, dir.Magnitude, 1 do
				local hit = groundAt(v, center + dir.Unit * d, waterTop + 20)
				local wet = not hit or hit.Material == Enum.Material.Water or hit.Material == Enum.Material.Glass or hit.Instance.Name:find("Water") or hit.Instance.Name:find("Lotus") or hit.Instance.Name:find("Lily")
				if not wet and hit.Position.Y > waterTop - 1 and hit.Position.Y < waterTop + 3.5 then
					-- 테두리 돌(…Rim) 위면 좁아도 된다 (평평한 판)
					local ok = true
					for _, o in ipairs(hit.Instance.Name:find("Rim") and {} or { Vector3.new(0.8, 0, 0), Vector3.new(-0.8, 0, 0), Vector3.new(0, 0, 0.8), Vector3.new(0, 0, -0.8) }) do
						local h2 = groundAt(v, hit.Position + o, hit.Position.Y + 4)
						if not h2 or math.abs(h2.Position.Y - hit.Position.Y) > 0.6 then
							ok = false
						end
					end
					if ok then
						spot = hit.Position
						refY = spot.Y
						break
					end
				end
			end
		end
		spot = spot or findSpot(v, center, r0, foot, look, refY, report.first)
		if not spot then
			-- 장식 곁에 자리가 없으면 마당 길가로 (장식 한가운데에 세우지 않는다)
			local alt = foot + look * 40 + right * (slot == 1 and 10 or -10)
			local altHit = groundAt(v, alt, foot.Y + 20)
			anchor = nil
			spot = findSpot(v, alt, 0, foot, look, altHit and altHit.Position.Y or refY, report.first) or Vector3.new(alt.X, altHit and altHit.Position.Y or refY, alt.Z)
		end
		local faceAt
		local apos = anchor and (anchor:IsA("Model") and anchor:GetPivot().Position or anchor.Position)
		if s.face == "anchor" and apos and (Vector3.new(apos.X - spot.X, 0, apos.Z - spot.Z)).Magnitude > 1 then
			faceAt = apos
		else
			-- 길 위, 제자 자리에서 가장 가까운 점보다 조금 바깥(손님이 오는 쪽)
			local along = math.max(8, (spot - foot):Dot(look))
			faceAt = foot + look * (along + 6)
		end
		local F = CFrame.lookAt(spot, Vector3.new(faceAt.X, spot.Y, faceAt.Z))
		local mk = Instance.new("Part")
		mk.Name = "disciple_" .. id .. "_" .. slot
		mk.Anchored = true
		mk.CanCollide = false
		mk.CanQuery = false
		mk.CanTouch = false
		mk.Transparency = 1
		mk.Size = Vector3.new(1, 0.2, 1)
		mk.CFrame = F
		mk.Parent = f
		local ctx = {}
		if (s.kit == "boat" or s.kit == "fishing") and apos then
			-- 가장 가까운 물 파트의 윗면 높이 (없으면 장식 높이)
			local best, bd = nil, 80
			for _, d in ipairs(v:GetDescendants()) do
				if d:IsA("BasePart") and (d.Name:find("Water") or d.Name == "Lake") then
					local dd = (Vector3.new(d.Position.X - spot.X, 0, d.Position.Z - spot.Z)).Magnitude
					if dd < bd then
						best, bd = d, dd
					end
				end
			end
			ctx.waterY = waterTop or (best and (best.Position.Y + best.Size.Y / 2)) or apos.Y
		end
		KIT[s.kit](f, F, nil, ctx)
		report.first = report.first or Vector3.new(spot.X, foot.Y, spot.Z)
		table.insert(report, mk.Name .. "@" .. math.floor(spot.X) .. "," .. math.floor(spot.Y) .. "," .. math.floor(spot.Z) .. (anchor and (" near " .. anchor.Name) or ""))
	end
	return table.concat(report, " | ")
end

function D.all()
	local out = {}
	for _, v in ipairs(workspace.World.Villages:GetChildren()) do
		local r = D.build(v)
		if r then
			table.insert(out, r)
		end
	end
	return table.concat(out, "\n")
end

return D
