-- 개발용: 문파·세가 본거지와 오악 정자를 고퀄리티로 다시 꾸민다 (Studio 편집 모드에서 실행)
-- require(game.ServerStorage._SectBuilder).all()
-- _WorldBuilder.villages()가 만든 기본 건물(담장·곁채·산문 기둥·HqEntrance·이름표)은 유지하고,
-- 본전을 이중 처마 전각으로 바꾸고 지붕을 들린 처마(우진각)로 교체, 패루·탑·석등·향로·길을 더한다.
-- 여러 번 실행해도 되도록 이 도구가 만든 것은 "Deco" 폴더에 모아 두고 매번 지운다.

local Mat = Enum.Material
local S = {}

local TILE = Color3.fromRGB(58, 62, 70)
local LACQUER = Color3.fromRGB(142, 36, 28)
local LACQUER_D = Color3.fromRGB(98, 26, 22)
local PLASTER = Color3.fromRGB(232, 224, 206)
local STONE = Color3.fromRGB(168, 162, 150)
local STONE_D = Color3.fromRGB(120, 116, 108)
local BRACKET = Color3.fromRGB(40, 88, 80)
local GOLD = Color3.fromRGB(212, 168, 72)
local BRONZE = Color3.fromRGB(120, 92, 52)
local LATTICE = Color3.fromRGB(88, 36, 26)

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape then p.Shape = shape end
	p.Name = name or "Part"
	p.Parent = parent
	return p
end

local function W(parent, size, cf, color, name)
	local w = Instance.new("WedgePart")
	w.Anchored = true
	w.Size = size
	w.CFrame = cf
	w.Color = color
	w.Material = Mat.Slate
	w.TopSurface = Enum.SurfaceType.Smooth
	w.BottomSurface = Enum.SurfaceType.Smooth
	w.Name = name or "Wedge"
	w.Parent = parent
	return w
end

local function tint(c, k)
	return TILE:Lerp(c, k)
end

-- 들린 처마의 우진각 지붕. cf = 처마선 가운데(지붕 아래면), w = 가로(X), d = 깊이(Z), h = 높이
-- 아래는 넓고 완만, 위로 갈수록 가파른 오목한 단면을 판을 쌓아 표현한다.
function S.hipRoof(parent, cf, w, d, h, color, ridgeColor)
	local n = 6
	local th = h / n * 1.35
	for i = 0, n - 1 do
		local t = i / n
		local inset = (t ^ 0.75) * 0.82 -- 0 → 0.82 (위로 갈수록 빨리 좁아짐 = 오목)
		local y = h * (t ^ 1.35)
		local lw = w * (1 - inset * 0.62)
		local ld = d * (1 - inset)
		P(parent, Vector3.new(lw, th, ld), cf * CFrame.new(0, y + th / 2, 0), color, Mat.Slate, "Roof")
	end
	-- 용마루 + 치미
	local rc = ridgeColor or color:Lerp(Color3.new(0, 0, 0), 0.35)
	local rw = w * (1 - 0.82 * 0.62) + 1.2
	P(parent, Vector3.new(rw, 0.9, 0.9), cf * CFrame.new(0, h + th * 0.6, 0), rc, Mat.Slate, "Ridge")
	for _, s in ipairs({ -1, 1 }) do
		W(parent, Vector3.new(0.7, 1.8, 1.4), cf * CFrame.new(s * rw / 2, h + th * 0.6 + 1.1, 0) * CFrame.Angles(0, s * math.pi / 2, 0), rc, "RidgeEnd")
	end
	-- 네 귀퉁이 들린 추녀
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local corner = cf * CFrame.new(sx * (w / 2 - 0.4), th * 0.9, sz * (d / 2 - 0.4))
			local dir = math.atan2(sx, sz)
			W(parent, Vector3.new(0.7, 1.6, 2.6), corner * CFrame.Angles(0, dir, 0) * CFrame.new(0, 0.6, 0.6), color, "Upturn")
		end
	end
end

local function plaque(parent, cf, size, text)
	local p = P(parent, size, cf, Color3.fromRGB(30, 24, 20), Mat.Wood, "Plaque")
	local frame = P(parent, size + Vector3.new(0.5, 0.5, -0.1), cf * CFrame.new(0, 0, 0.1), GOLD, Mat.Metal, "PlaqueFrame")
	frame.CanCollide = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.3
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.Antique
	t.TextColor3 = Color3.fromRGB(240, 206, 110)
	t.Parent = g
	return p
end

local function light(p, range, bright)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 170, 90)
	l.Range = range or 12
	l.Brightness = bright or 1.3
	l.Shadows = false
	l.Parent = p
end

local function stoneLantern(parent, cf)
	P(parent, Vector3.new(2.2, 0.8, 2.2), cf * CFrame.new(0, 0.4, 0), STONE_D, Mat.Slate, "SL_Base")
	P(parent, Vector3.new(0.9, 3, 0.9), cf * CFrame.new(0, 2.3, 0), STONE, Mat.Slate, "SL_Post")
	P(parent, Vector3.new(2, 0.5, 2), cf * CFrame.new(0, 4, 0), STONE, Mat.Slate, "SL_Top")
	local l = P(parent, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 4.9, 0), Color3.fromRGB(255, 196, 120), Mat.Neon, "SL_Light")
	l.CastShadow = false
	light(l, 12, 1.2)
	W(parent, Vector3.new(2.4, 0.9, 1.2), cf * CFrame.new(0, 6, 0.6), STONE_D, "SL_Cap")
	W(parent, Vector3.new(2.4, 0.9, 1.2), cf * CFrame.new(0, 6, -0.6) * CFrame.Angles(0, math.pi, 0), STONE_D, "SL_Cap")
end

local function censer(parent, cf)
	P(parent, Vector3.new(4, 0.8, 4), cf * CFrame.new(0, 0.4, 0), STONE_D, Mat.Slate, "CenserBase")
	for i = 0, 2 do
		local a = i / 3 * math.pi * 2
		P(parent, Vector3.new(0.4, 1.6, 0.4), cf * CFrame.new(math.cos(a) * 1.1, 1.5, math.sin(a) * 1.1), BRONZE, Mat.Metal, "CenserLeg")
	end
	P(parent, Vector3.new(2, 2.8, 2.8), cf * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(90)), BRONZE, Mat.Metal, "Censer", Enum.PartType.Cylinder)
	local top = P(parent, Vector3.new(0.6, 1.2, 0.6), cf * CFrame.new(0, 4.4, 0), BRONZE, Mat.Metal, "CenserLid")
	-- 향 연기 (가볍게)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(220, 215, 205))
	e.LightInfluence = 1
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 3) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(3, 4)
	e.Rate = 3
	e.Speed = NumberRange.new(1.5, 2.5)
	e.SpreadAngle = Vector2.new(8, 8)
	e.Acceleration = Vector3.new(0.4, 0.3, 0)
	e.Parent = top
end

-- 이중 처마 본전
local function mainHall(parent, frame, r, roofTint)
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end
	local Z = 25
	-- 2단 기단 + 계단
	P(parent, Vector3.new(38, 1.6, 26), at(0, 0.8, Z), STONE_D, Mat.Cobblestone, "Terrace")
	P(parent, Vector3.new(34, 1.4, 22), at(0, 2.3, Z), STONE, Mat.Slate, "Terrace2")
	for i = 1, 3 do
		P(parent, Vector3.new(12, 1, 1.4), at(0, i * 1 - 0.5, Z - 13 - (3 - i) * 1.4 - 0.7), STONE, Mat.Slate, "Step")
	end
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.8, 1.2, 22), at(s * 16.6, 3.6, Z), STONE, Mat.Slate, "Rail")
	end
	local Y0 = 3
	local colH = 10
	-- 기둥 (앞 6, 뒤 6)
	for _, x in ipairs({ -13, -7.8, -2.6, 2.6, 7.8, 13 }) do
		for _, z in ipairs({ Z - 7.5, Z + 7.5 }) do
			P(parent, Vector3.new(1.3, colH, 1.3), at(x, Y0 + colH / 2, z), LACQUER, Mat.Wood, "Column")
			P(parent, Vector3.new(1.9, 0.6, 1.9), at(x, Y0 + 0.3, z), STONE, Mat.Slate, "ColumnBase")
		end
	end
	-- 벽체 (안쪽으로 물려 회랑이 생기게)
	P(parent, Vector3.new(24, colH, 11), at(0, Y0 + colH / 2, Z + 1), PLASTER, Mat.Plaster, "Body")
	-- 앞면 창살 (문 자리는 비움)
	for _, x in ipairs({ -10.4, -5.2, 5.2, 10.4 }) do
		P(parent, Vector3.new(4.6, 7, 0.4), at(x, Y0 + 4.2, Z - 4.6), LATTICE, Mat.Wood, "Lattice")
		P(parent, Vector3.new(4.6, 0.5, 0.6), at(x, Y0 + 7.9, Z - 4.6), LACQUER_D, Mat.Wood, "LatticeTop")
	end
	-- 창방·두공 띠
	P(parent, Vector3.new(28, 1.2, 1.2), at(0, Y0 + colH - 0.2, Z - 7.5), LACQUER, Mat.Wood, "Beam")
	P(parent, Vector3.new(28, 1.2, 1.2), at(0, Y0 + colH - 0.2, Z + 7.5), LACQUER, Mat.Wood, "Beam")
	P(parent, Vector3.new(29, 1, 17), at(0, Y0 + colH + 0.8, Z), BRACKET, Mat.Wood, "Brackets")
	-- 아래 처마
	local roofC = tint(r.color or LACQUER, roofTint)
	S.hipRoof(parent, at(0, Y0 + colH + 1.3, Z), 38, 24, 4.2, roofC)
	-- 위층
	P(parent, Vector3.new(20, 4.2, 11), at(0, Y0 + colH + 6.4, Z), LACQUER, Mat.Wood, "UpperBody")
	P(parent, Vector3.new(19, 2.6, 0.4), at(0, Y0 + colH + 6.6, Z - 5.6), LATTICE, Mat.Wood, "UpperLattice")
	P(parent, Vector3.new(21, 0.9, 12), at(0, Y0 + colH + 8.9, Z), BRACKET, Mat.Wood, "UpperBrackets")
	S.hipRoof(parent, at(0, Y0 + colH + 9.3, Z), 28, 17, 6.2, roofC)
	plaque(parent, at(0, Y0 + colH + 6.6, Z - 6.1), Vector3.new(7, 2.2, 0.3), r.name)
	return Y0, Z
end

-- 삼문 패루 (산문 앞)
local function paifang(parent, frame, z, text, color)
	local function at(x, y, zz) return frame * CFrame.new(x, y, zz) end
	for _, x in ipairs({ -10, -3.6, 3.6, 10 }) do
		local h = math.abs(x) < 5 and 15 or 12
		P(parent, Vector3.new(1.3, h, 1.3), at(x, h / 2, z), LACQUER, Mat.Wood, "PaifangPost")
		P(parent, Vector3.new(2.6, 2.2, 2.6), at(x, 1.1, z), STONE, Mat.Slate, "PaifangBase")
	end
	P(parent, Vector3.new(9, 1, 1), at(0, 13.4, z), LACQUER, Mat.Wood, "PaifangBeam")
	P(parent, Vector3.new(8.6, 1.1, 1.3), at(0, 14.4, z), BRACKET, Mat.Wood, "PaifangBracket")
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(7.2, 1, 1), at(s * 6.8, 10.6, z), LACQUER, Mat.Wood, "PaifangBeam")
		P(parent, Vector3.new(7, 1, 1.2), at(s * 6.8, 11.5, z), BRACKET, Mat.Wood, "PaifangBracket")
		S.hipRoof(parent, at(s * 6.8, 12, z), 8.2, 3.4, 1.8, color)
	end
	S.hipRoof(parent, at(0, 15, z), 10.5, 3.8, 2.4, color)
	plaque(parent, at(0, 12.2, z - 0.7), Vector3.new(5, 1.6, 0.25), text)
end

-- 탑 (문파 전용 — 멀리서도 보이는 실루엣)
local function pagoda(parent, cf, tiers, roofColor)
	P(parent, Vector3.new(15, 1.6, 15), cf * CFrame.new(0, 0.8, 0), STONE_D, Mat.Cobblestone, "PagodaBase")
	P(parent, Vector3.new(12.5, 1.2, 12.5), cf * CFrame.new(0, 2.2, 0), STONE, Mat.Slate, "PagodaBase2")
	local y = 2.8
	for i = 0, tiers - 1 do
		local s = 9.5 - i * 0.95
		local h = i == 0 and 6 or 3.6
		P(parent, Vector3.new(s, h, s), cf * CFrame.new(0, y + h / 2, 0), i == 0 and PLASTER or LACQUER, i == 0 and Mat.Plaster or Mat.Wood, "PagodaBody")
		if i == 0 then
			P(parent, Vector3.new(3, 4, 0.3), cf * CFrame.new(0, y + 2, -s / 2 - 0.05), LACQUER_D, Mat.Wood, "PagodaDoor")
		end
		P(parent, Vector3.new(s + 1, 0.7, s + 1), cf * CFrame.new(0, y + h + 0.35, 0), BRACKET, Mat.Wood, "PagodaBracket")
		S.hipRoof(parent, cf * CFrame.new(0, y + h + 0.6, 0), s + 5, s + 5, 1.9, roofColor)
		y += h + 2.6
	end
	-- 상륜 (꼭대기 장식)
	P(parent, Vector3.new(0.6, 6, 0.6), cf * CFrame.new(0, y + 2.4, 0), GOLD, Mat.Metal, "Finial")
	for k = 0, 3 do
		P(parent, Vector3.new(0.4, 1.6 - k * 0.3, 1.6 - k * 0.3), cf * CFrame.new(0, y + 1 + k * 1.1, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Mat.Metal, "FinialRing", Enum.PartType.Cylinder)
	end
end

local function localOf(frame, p)
	return frame:PointToObjectSpace(p.Position)
end

local function cleanOld(model, frame)
	local deco = model:FindFirstChild("Deco")
	if deco then deco:Destroy() end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			local lp = localOf(frame, p)
			local isRoof = p.Name == "Roof" or p.Name == "Ridge"
			if p.Name == "Hall" or p.Name == "HallPillar" or p.Name == "HallBase" then
				p:Destroy()
			elseif isRoof then
				p:Destroy() -- 맞배 지붕은 전부 우진각으로 바꾼다
			end
		end
	end
end

local function pineAt(parent, pos, scale)
	local src = workspace:FindFirstChild("Nature") and workspace.Nature:FindFirstChild("Pine")
	if not src then return end
	local c = src:Clone()
	c:ScaleTo(c:GetScale() * scale)
	local bcf, size = c:GetBoundingBox()
	local off = c:GetPivot().Position.Y - (bcf.Position.Y - size.Y / 2)
	c:PivotTo(CFrame.new(pos + Vector3.new(0, off - 0.3, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
	c.Parent = parent
end

function S.compound(model, r)
	local floor = model:FindFirstChild("Floor")
	if not floor then return false end
	local frame = floor.CFrame * CFrame.new(0, -0.3, -3)
	cleanOld(model, frame)
	local deco = Instance.new("Model")
	deco.Name = "Deco"
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end
	local isSect = r.kind == "sect"
	local roofTint = isSect and 0.12 or 0.18
	local roofC = tint(r.color or LACQUER, roofTint)

	-- 본전
	local Y0, Z = mainHall(deco, frame, r, roofTint)
	local door = model:FindFirstChild("HqEntrance")
	if door then
		door.CFrame = at(0, Y0 + 4, Z - 4.5)
		door.Size = Vector3.new(4.8, 8, 0.4)
	end
	-- 곁채 지붕
	for _, s in ipairs({ -1, 1 }) do
		S.hipRoof(deco, at(s * 21, 7.4, -4) * CFrame.Angles(0, math.pi / 2, 0), 19, 15, 3.6, roofC)
		for _, z in ipairs({ -11.5, -4, 3.5 }) do
			P(deco, Vector3.new(1, 7, 1), at(s * 14.6, 3.9, z), LACQUER, Mat.Wood, "Column")
		end
	end
	-- 산문 지붕
	S.hipRoof(deco, at(0, 11.9, -33), 21, 7.5, 3.2, roofC)
	P(deco, Vector3.new(18, 1, 2.4), at(0, 11.6, -33), BRACKET, Mat.Wood, "Brackets")
	-- 길과 마당
	P(deco, Vector3.new(7, 0.25, 44), at(0, 0.72, -10), STONE, Mat.Cobblestone, "Path")
	censer(deco, at(0, 0.6, 0))
	for _, s in ipairs({ -1, 1 }) do
		stoneLantern(deco, at(s * 6, 0.6, -14))
		pineAt(deco, at(s * 25, 0.6, 30).Position, 0.3)
	end
	-- 패루
	paifang(deco, frame, -52, r.name, roofC)
	P(deco, Vector3.new(7, 0.25, 18), at(0, 0.3, -43), STONE, Mat.Cobblestone, "Path")
	-- 탑 (문파만)
	if isSect then
		pagoda(deco, at(0, 0, 58), r.id == "shaolin" and 9 or 7, roofC)
	end
	deco.Parent = model
	return true
end

function S.shrine(model, r)
	local base = model:FindFirstChild("Base")
	if not base then return false end
	local frame = base.CFrame * CFrame.new(0, -0.5, 0)
	local deco = model:FindFirstChild("Deco")
	if deco then deco:Destroy() end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") and (p.Name == "Roof" or p.Name == "Ridge") then p:Destroy() end
	end
	deco = Instance.new("Model")
	deco.Name = "Deco"
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end
	P(deco, Vector3.new(16, 0.8, 16), at(0, 9.6, 0), BRACKET, Mat.Wood, "Brackets")
	S.hipRoof(deco, at(0, 10, 0), 22, 22, 3, TILE)
	P(deco, Vector3.new(9, 2.4, 9), at(0, 14.2, 0), LACQUER, Mat.Wood, "UpperBody")
	S.hipRoof(deco, at(0, 15.2, 0), 15, 15, 4.5, TILE)
	for _, s in ipairs({ -1, 1 }) do
		stoneLantern(deco, at(s * 6, 1, -12))
	end
	deco.Parent = model
	return true
end

function S.all()
	local Wm = require(game.ReplicatedStorage.WorldMap:Clone())
	local vill = workspace.World.Villages
	local n = 0
	for _, m in ipairs(vill:GetChildren()) do
		local r = Wm.byId[m:GetAttribute("RegionId")]
		if r then
			local ok = (r.kind == "mountain") and S.shrine(m, r) or S.compound(m, r)
			if ok then n += 1 end
		end
		task.wait()
	end
	return "sect compounds " .. n
end

return S
