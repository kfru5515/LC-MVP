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
function S.hipRoof(parent, cf, w, d, h, color, ridgeColor, mat)
	mat = mat or Mat.Slate
	local n = 6
	local th = h / n * 1.35
	for i = 0, n - 1 do
		local t = i / n
		local inset = (t ^ 0.75) * 0.82 -- 0 → 0.82 (위로 갈수록 빨리 좁아짐 = 오목)
		local y = h * (t ^ 1.35)
		local lw = w * (1 - inset * 0.62)
		local ld = d * (1 - inset)
		P(parent, Vector3.new(lw, th, ld), cf * CFrame.new(0, y + th / 2, 0), color, mat, "Roof")
	end
	-- 용마루 + 치미
	local rc = ridgeColor or color:Lerp(Color3.new(0, 0, 0), 0.35)
	local rw = w * (1 - 0.82 * 0.62) + 1.2
	P(parent, Vector3.new(rw, 0.9, 0.9), cf * CFrame.new(0, h + th * 0.6, 0), rc, mat, "Ridge")
	for _, s in ipairs({ -1, 1 }) do
		W(parent, Vector3.new(0.7, 1.8, 1.4), cf * CFrame.new(s * rw / 2, h + th * 0.6 + 1.1, 0) * CFrame.Angles(0, s * math.pi / 2, 0), rc, "RidgeEnd").Material = mat
	end
	-- 네 귀퉁이 들린 추녀
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local corner = cf * CFrame.new(sx * (w / 2 - 0.4), th * 0.9, sz * (d / 2 - 0.4))
			local dir = math.atan2(sx, sz)
			local u = W(parent, Vector3.new(0.7, 1.6, 2.6), corner * CFrame.Angles(0, dir, 0) * CFrame.new(0, 0.6, 0.6), color, "Upturn")
			u.Material = mat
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
	-- 본거지가 2.6배라 등롱 빛도 커진다: 눈부시지 않게 어둡고 반투명한 불빛
	local l = P(parent, Vector3.new(1.3, 1.3, 1.3), cf * CFrame.new(0, 4.9, 0), Color3.fromRGB(196, 140, 84), Mat.Neon, "SL_Light")
	l.Transparency = 0.35
	l.CastShadow = false
	light(l, 12, 0.6)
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


local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

---------------------------------------------------------------- 지형·나무 도우미
local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }

-- frame 기준 (x, z) 지점의 지면 높이 (frame 높이 기준 상대값)
local function groundRel(frame, x, z)
	local wp = (frame * CFrame.new(x, 0, z)).Position
	local r = workspace:Raycast(wp + Vector3.new(0, 400, 0), Vector3.new(0, -800, 0), rp)
	if not r then return 0 end
	return r.Position.Y - frame.Position.Y
end

local function yasuTree(parent, pos, height, canopy, kind)
	local pack = game.ServerStorage:FindFirstChild("YasuTreePack")
	if not pack then return end
	local names = kind == "tall" and { "Tree_08", "Tree_13", "Tree_16" } or { "Tree_01", "Tree_03", "Tree_05", "Tree_09", "Tree_12", "Tree_14" }
	local c = pack.Models_Trees.Models[names[math.random(#names)]]:Clone()
	local cf, size = c:GetBoundingBox()
	c:ScaleTo(c:GetScale() * height / size.Y)
	local bcf, bs = c:GetBoundingBox()
	local off = c:GetPivot().Position.Y - (bcf.Position.Y - bs.Y / 2)
	c:PivotTo(CFrame.new(pos + Vector3.new(0, off - 0.4, 0)) * CFrame.Angles(0, math.random() * 6.28, 0))
	for _, d in c:GetDescendants() do
		if d:IsA("SurfaceAppearance") and d.Parent.Name:find("Canopy") then
			pcall(function() d.Color = canopy end)
		end
		if d:IsA("BasePart") and d.Name:find("Canopy") then d.CanCollide = false end
	end
	c.Name = "Tree"
	c.Parent = parent
	return c
end

-- 대나무 한 무더기
local function bamboo(parent, cf, n, h)
	local green = { rgb(96, 140, 64), rgb(110, 150, 70), rgb(84, 126, 58) }
	for i = 1, n do
		local a = math.random() * 6.28
		local d = math.random() * 2.2
		local hh = h * (0.7 + math.random() * 0.4)
		local lean = CFrame.Angles(math.rad(math.random(-8, 8)), 0, math.rad(math.random(-8, 8)))
		local base = cf * CFrame.new(math.cos(a) * d, 0, math.sin(a) * d) * lean
		P(parent, Vector3.new(hh, 0.45, 0.45), base * CFrame.new(0, hh / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), green[math.random(#green)], Mat.SmoothPlastic, "Bamboo", Enum.PartType.Cylinder)
		for k = 1, 3 do
			local leaf = P(parent, Vector3.new(2.6, 0.15, 0.9), base * CFrame.new(0, hh * (0.65 + k * 0.1), 0) * CFrame.Angles(0, math.random() * 6.28, math.rad(-25)) * CFrame.new(1.2, 0, 0), rgb(92, 140, 60), Mat.LeafyGrass, "BambooLeaf")
			leaf.CanCollide = false
			leaf.CastShadow = false
		end
	end
end

local function particles(parent, cf, size, props)
	local p = P(parent, size, cf, Color3.new(), Mat.SmoothPlastic, "FxEmitter")
	p.Transparency = 1
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		e[k] = v
	end
	e.Parent = p
	return p
end

local function stele(parent, cf, h, text)
	P(parent, Vector3.new(3, 1.2, 4.2), cf * CFrame.new(0, 0.6, 0), STONE_D, Mat.Slate, "SteleBase")
	local t = P(parent, Vector3.new(2.4, h, 0.6), cf * CFrame.new(0, 1.2 + h / 2, 0), rgb(70, 72, 76), Mat.Slate, "Stele")
	P(parent, Vector3.new(2.8, 0.8, 0.9), cf * CFrame.new(0, 1.6 + h, 0), STONE_D, Mat.Slate, "SteleCap")
	if text then
		local g = Instance.new("SurfaceGui")
		g.Face = Enum.NormalId.Front
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.LightInfluence = 1
		g.Parent = t
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(1, 1)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextScaled = true
		l.TextWrapped = true
		l.Font = Enum.Font.Antique
		l.TextColor3 = rgb(200, 170, 90)
		l.Parent = g
	end
	return t
end

---------------------------------------------------------------- 공통 건물
-- 이중 처마 본전 (테마 색 적용)
local function mainHall(parent, frame, r, T)
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end
	local Z = 25
	P(parent, Vector3.new(38, 1.6, 26), at(0, 0.8, Z), T.terrace or STONE_D, Mat.Cobblestone, "Terrace")
	P(parent, Vector3.new(34, 1.4, 22), at(0, 2.3, Z), T.stone or STONE, Mat.Slate, "Terrace2")
	for i = 1, 3 do
		P(parent, Vector3.new(12, 1, 1.4), at(0, i * 1 - 0.5, Z - 13 - (3 - i) * 1.4 - 0.7), T.stone or STONE, Mat.Slate, "Step")
	end
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.8, 1.2, 22), at(s * 16.6, 3.6, Z), T.rail or T.stone or STONE, T.railMat or Mat.Slate, "Rail")
	end
	local Y0 = 3
	local colH = 10
	local col = T.column or LACQUER
	for _, x in ipairs({ -13, -7.8, -2.6, 2.6, 7.8, 13 }) do
		for _, z in ipairs({ Z - 7.5, Z + 7.5 }) do
			P(parent, Vector3.new(1.3, colH, 1.3), at(x, Y0 + colH / 2, z), col, T.columnMat or Mat.Wood, "Column")
			P(parent, Vector3.new(1.9, 0.6, 1.9), at(x, Y0 + 0.3, z), T.stone or STONE, Mat.Slate, "ColumnBase")
		end
	end
	P(parent, Vector3.new(24, colH, 11), at(0, Y0 + colH / 2, Z + 1), T.body or PLASTER, T.bodyMat or Mat.Plaster, "Body")
	for _, x in ipairs({ -10.4, -5.2, 5.2, 10.4 }) do
		P(parent, Vector3.new(4.6, 7, 0.4), at(x, Y0 + 4.2, Z - 4.6), T.lattice or LATTICE, Mat.Wood, "Lattice")
		P(parent, Vector3.new(4.6, 0.5, 0.6), at(x, Y0 + 7.9, Z - 4.6), T.lacquerD or LACQUER_D, Mat.Wood, "LatticeTop")
	end
	P(parent, Vector3.new(28, 1.2, 1.2), at(0, Y0 + colH - 0.2, Z - 7.5), col, T.columnMat or Mat.Wood, "Beam")
	P(parent, Vector3.new(28, 1.2, 1.2), at(0, Y0 + colH - 0.2, Z + 7.5), col, T.columnMat or Mat.Wood, "Beam")
	P(parent, Vector3.new(29, 1, 17), at(0, Y0 + colH + 0.8, Z), T.bracket or BRACKET, Mat.Wood, "Brackets")
	S.hipRoof(parent, at(0, Y0 + colH + 1.3, Z), 38, 24, 4.2, T.roof, T.ridge, T.roofMat)
	if not T.singleEave then
		P(parent, Vector3.new(20, 4.2, 11), at(0, Y0 + colH + 6.4, Z), T.upper or col, T.columnMat or Mat.Wood, "UpperBody")
		P(parent, Vector3.new(19, 2.6, 0.4), at(0, Y0 + colH + 6.6, Z - 5.6), T.lattice or LATTICE, Mat.Wood, "UpperLattice")
		P(parent, Vector3.new(21, 0.9, 12), at(0, Y0 + colH + 8.9, Z), T.bracket or BRACKET, Mat.Wood, "UpperBrackets")
		S.hipRoof(parent, at(0, Y0 + colH + 9.3, Z), 28, 17, 6.2, T.roof, T.ridge, T.roofMat)
		plaque(parent, at(0, Y0 + colH + 6.6, Z - 6.1), Vector3.new(7, 2.2, 0.3), r.name)
	else
		plaque(parent, at(0, Y0 + colH - 1.6, Z - 8.3), Vector3.new(7, 2, 0.3), r.name)
	end
	return Y0, Z
end

-- 삼문 패루 (산문 앞)
local function paifang(parent, frame, z, text, T)
	local function at(x, y, zz) return frame * CFrame.new(x, y, zz) end
	local post = T.paifangPost or T.column or LACQUER
	local pmat = T.paifangMat or Mat.Wood
	for _, x in ipairs({ -10, -3.6, 3.6, 10 }) do
		local h = math.abs(x) < 5 and 15 or 12
		P(parent, Vector3.new(1.3, h, 1.3), at(x, h / 2, z), post, pmat, "PaifangPost")
		P(parent, Vector3.new(2.6, 2.2, 2.6), at(x, 1.1, z), T.stone or STONE, Mat.Slate, "PaifangBase")
	end
	P(parent, Vector3.new(9, 1, 1), at(0, 13.4, z), post, pmat, "PaifangBeam")
	P(parent, Vector3.new(8.6, 1.1, 1.3), at(0, 14.4, z), T.bracket or BRACKET, Mat.Wood, "PaifangBracket")
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(7.2, 1, 1), at(s * 6.8, 10.6, z), post, pmat, "PaifangBeam")
		P(parent, Vector3.new(7, 1, 1.2), at(s * 6.8, 11.5, z), T.bracket or BRACKET, Mat.Wood, "PaifangBracket")
		S.hipRoof(parent, at(s * 6.8, 12, z), 8.2, 3.4, 1.8, T.roof, T.ridge, T.roofMat)
	end
	S.hipRoof(parent, at(0, 15, z), 10.5, 3.8, 2.4, T.roof, T.ridge, T.roofMat)
	plaque(parent, at(0, 12.2, z - 0.7), Vector3.new(5, 1.6, 0.25), text)
end

-- 다층 탑. style = "wood"(채색 목탑) | "white"(대리 백탑, 촘촘한 처마) | "brick"(전탑)
local function pagoda(parent, cf, tiers, roofColor, style, scale)
	scale = scale or 1
	local body = style == "white" and rgb(238, 234, 224) or (style == "brick" and rgb(150, 136, 120) or LACQUER)
	local bmat = style == "wood" and Mat.Wood or Mat.Plaster
	local eave = style == "white" and rgb(226, 222, 212) or roofColor
	P(parent, Vector3.new(15, 1.6, 15) * scale, cf * CFrame.new(0, 0.8 * scale, 0), STONE_D, Mat.Cobblestone, "PagodaBase")
	local y = 1.6 * scale
	local base = (style == "white" and 7.5 or 9.5) * scale
	for i = 0, tiers - 1 do
		local k = i / math.max(1, tiers - 1)
		local s = base * (1 - 0.45 * k)
		local h = (i == 0 and (style == "white" and 10 or 6) or (style == "white" and 2.4 or 3.6)) * scale
		P(parent, Vector3.new(s, h, s), cf * CFrame.new(0, y + h / 2, 0), i == 0 and (style == "wood" and PLASTER or body) or body, i == 0 and Mat.Plaster or bmat, "PagodaBody")
		if style == "white" then
			-- 촘촘한 겹처마: 얇은 판 두 장
			P(parent, Vector3.new(s + 2.4 * scale, 0.5 * scale, s + 2.4 * scale), cf * CFrame.new(0, y + h + 0.25 * scale, 0), eave, Mat.Plaster, "PagodaEave")
			P(parent, Vector3.new(s + 1.2 * scale, 0.5 * scale, s + 1.2 * scale), cf * CFrame.new(0, y + h + 0.75 * scale, 0), eave, Mat.Plaster, "PagodaEave")
			y += h + 1 * scale
		else
			P(parent, Vector3.new(s + 1, 0.7, s + 1), cf * CFrame.new(0, y + h + 0.35, 0), BRACKET, Mat.Wood, "PagodaBracket")
			S.hipRoof(parent, cf * CFrame.new(0, y + h + 0.6, 0), s + 5 * scale, s + 5 * scale, 1.9 * scale, roofColor)
			y += h + 2.6 * scale
		end
	end
	P(parent, Vector3.new(0.6, 6, 0.6) * scale, cf * CFrame.new(0, y + 2.4 * scale, 0), GOLD, Mat.Metal, "Finial")
	for k = 0, 3 do
		P(parent, Vector3.new(0.4, 1.6 - k * 0.3, 1.6 - k * 0.3) * scale, cf * CFrame.new(0, y + (1 + k * 1.1) * scale, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Mat.Metal, "FinialRing", Enum.PartType.Cylinder)
	end
	return y
end

-- 작은 정자 (육각 대신 사각, 기둥 4 + 지붕)
local function pavilion(parent, cf, w, h, T, roofColor)
	P(parent, Vector3.new(w + 2, 1, w + 2), cf * CFrame.new(0, 0.5, 0), T.stone or STONE, Mat.Slate, "PavilionBase")
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(parent, Vector3.new(0.8, h, 0.8), cf * CFrame.new(sx * w / 2, 1 + h / 2, sz * w / 2), T.column or LACQUER, Mat.Wood, "Column")
		end
	end
	P(parent, Vector3.new(w + 1, 0.7, w + 1), cf * CFrame.new(0, 1 + h + 0.35, 0), T.bracket or BRACKET, Mat.Wood, "Brackets")
	S.hipRoof(parent, cf * CFrame.new(0, 1 + h + 0.6, 0), w + 5, w + 5, 3, roofColor or T.roof, T.ridge, T.roofMat)
end

---------------------------------------------------------------- 문파별 특색 연출
local SIG = {}

-- 소림사: 탑림(크기·모양이 제각각인 승탑 숲) + 종루 + 매화장(수련용 말뚝)
SIG.shaolin = function(deco, frame, at, T)
	local rnd = Random.new(11)
	for i = 0, 13 do
		local x = -30 + (i % 5) * 15 + rnd:NextNumber(-3, 3)
		local z = 52 + math.floor(i / 5) * 13 + rnd:NextNumber(-2, 2)
		local gy = groundRel(frame, x, z)
		local cf = at(x, gy, z)
		local tiers = rnd:NextInteger(1, 5)
		local shape = rnd:NextInteger(1, 3)
		local col = ({ rgb(150, 138, 124), rgb(130, 122, 112), rgb(168, 156, 140) })[rnd:NextInteger(1, 3)]
		P(deco, Vector3.new(4, 1.2, 4), cf * CFrame.new(0, 0.6, 0), STONE_D, Mat.Slate, "StupaBase")
		local y = 1.2
		for t = 1, tiers do
			local s = 3 - t * 0.35
			local h = t == 1 and 3 or 1.6
			if shape == 2 then
				P(deco, Vector3.new(h, s, s), cf * CFrame.new(0, y + h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), col, Mat.Brick, "Stupa", Enum.PartType.Cylinder)
			else
				P(deco, Vector3.new(s, h, s), cf * CFrame.new(0, y + h / 2, 0), col, Mat.Brick, "Stupa")
			end
			P(deco, Vector3.new(s + 0.8, 0.35, s + 0.8), cf * CFrame.new(0, y + h + 0.17, 0), rgb(90, 88, 86), Mat.Slate, "StupaEave")
			y += h + 0.35
		end
		if shape == 3 then
			P(deco, Vector3.new(2.2, 2.2, 2.2), cf * CFrame.new(0, y + 1, 0), col, Mat.Brick, "StupaBulb", Enum.PartType.Ball)
			y += 2
		end
		P(deco, Vector3.new(0.4, 1.4, 0.4), cf * CFrame.new(0, y + 0.7, 0), rgb(120, 100, 70), Mat.Metal, "StupaTip")
	end
	-- 종루 (마당 왼쪽 앞)
	local bc = at(-12, 0.6, -24)
	pavilion(deco, bc, 5, 7, T)
	P(deco, Vector3.new(2.8, 3.2, 2.8), bc * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, 0, math.rad(90)), BRONZE, Mat.Metal, "Bell", Enum.PartType.Cylinder)
	P(deco, Vector3.new(6, 0.5, 0.5), bc * CFrame.new(0, 7.6, 0), LACQUER_D, Mat.Wood, "BellBeam")
	-- 매화장: 높이가 다른 말뚝 위에서 보법 수련
	for i = 0, 8 do
		local x, z = 40 + (i % 3) * 3, -12 + math.floor(i / 3) * 3
		local h = 2 + ((i * 7) % 5) * 0.6
		P(deco, Vector3.new(0.8, h, 0.8), at(x, groundRel(frame, x, z) + h / 2, z), rgb(110, 80, 50), Mat.Wood, "PlumStake")
	end
end

-- 무당파: 금전(금동 전각)을 세 단 석축 위에 + 태극 마당
SIG.wudang = function(deco, frame, at, T)
	local gy = groundRel(frame, 0, 60)
	local base = at(0, gy, 60)
	for i = 0, 2 do
		local s = 22 - i * 5
		P(deco, Vector3.new(s, 2.4, s), base * CFrame.new(0, 1.2 + i * 2.4, 0), i % 2 == 0 and STONE_D or STONE, Mat.Cobblestone, "Mound")
	end
	for i = 0, 6 do
		P(deco, Vector3.new(4, 1, 1.4), base * CFrame.new(0, 0.5 + i * 1, -11 - 0.2 + i * 0.75), STONE, Mat.Slate, "Step")
	end
	local top = base * CFrame.new(0, 7.2, 0)
	local gold = rgb(214, 172, 74)
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(deco, Vector3.new(0.9, 6, 0.9), top * CFrame.new(sx * 3.6, 3, sz * 2.8), gold, Mat.Metal, "GoldColumn")
		end
	end
	P(deco, Vector3.new(6.6, 5.4, 5), top * CFrame.new(0, 2.7, 0), gold, Mat.Metal, "GoldHall")
	P(deco, Vector3.new(8.6, 0.6, 7), top * CFrame.new(0, 6.3, 0), gold, Mat.Metal, "GoldBracket")
	S.hipRoof(deco, top * CFrame.new(0, 6.6, 0), 11, 9, 2.2, gold, rgb(180, 140, 50), Mat.Metal)
	S.hipRoof(deco, top * CFrame.new(0, 9, 0), 8, 6.4, 2.6, gold, rgb(180, 140, 50), Mat.Metal)
	-- 태극 마당 (원판 위 태극 문양)
	local disc = P(deco, Vector3.new(0.3, 15, 15), at(0, 0.75, -8) * CFrame.Angles(0, 0, math.rad(90)), STONE, Mat.Slate, "TaijiDisc", Enum.PartType.Cylinder)
	local pad = P(deco, Vector3.new(13, 0.1, 13), at(0, 0.92, -8), Color3.new(), Mat.SmoothPlastic, "TaijiCanvas")
	pad.Transparency = 1
	pad.CanCollide = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 20
	g.LightInfluence = 1
	g.Parent = pad
	local function circ(parent, sx, px, py, color, gradHalf)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromScale(px, py)
		f.Size = UDim2.fromScale(sx, sx)
		f.BackgroundColor3 = color
		f.BorderSizePixel = 0
		f.Parent = parent
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.5, 0)
		c.Parent = f
		if gradHalf then
			local gr = Instance.new("UIGradient")
			gr.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.499, 0),
				NumberSequenceKeypoint.new(0.5, 1), NumberSequenceKeypoint.new(1, 1),
			})
			gr.Parent = f
		end
		return f
	end
	local dark, light = rgb(34, 34, 38), rgb(236, 232, 222)
	circ(g, 1, 0.5, 0.5, light)
	circ(g, 1, 0.5, 0.5, dark, true)
	circ(g, 0.5, 0.5, 0.25, light)
	circ(g, 0.5, 0.5, 0.75, dark)
	circ(g, 0.14, 0.5, 0.25, dark)
	circ(g, 0.14, 0.5, 0.75, light)
end

-- 아미파: 흰 코끼리 넷이 떠받친 금빛 연화대 + 금탑, 구름바다 안개
local function elephant(parent, cf)
	local white = rgb(236, 234, 228)
	P(parent, Vector3.new(3.4, 2.6, 5), cf * CFrame.new(0, 3.3, 0), white, Mat.Marble, "ElephantBody")
	P(parent, Vector3.new(2.4, 2.4, 2), cf * CFrame.new(0, 4, -3.3), white, Mat.Marble, "ElephantHead")
	P(parent, Vector3.new(0.7, 3, 0.7), cf * CFrame.new(0, 2.4, -4.4) * CFrame.Angles(math.rad(-12), 0, 0), white, Mat.Marble, "ElephantTrunk")
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.3, 2.2, 1.8), cf * CFrame.new(s * 1.4, 4.2, -2.8), white, Mat.Marble, "ElephantEar")
		P(parent, Vector3.new(0.3, 0.3, 1.6), cf * CFrame.new(s * 0.7, 3, -4.5) * CFrame.Angles(math.rad(20), 0, 0), rgb(250, 246, 230), Mat.SmoothPlastic, "Tusk")
		for _, z in ipairs({ -1.6, 1.6 }) do
			P(parent, Vector3.new(1, 2.2, 1), cf * CFrame.new(s * 1.1, 1.1, z), white, Mat.Marble, "ElephantLeg")
		end
	end
	P(parent, Vector3.new(3.8, 0.4, 3), cf * CFrame.new(0, 4.8, 0.2), rgb(200, 60, 50), Mat.Fabric, "Saddle")
end

SIG.emei = function(deco, frame, at, T)
	local gy = groundRel(frame, 0, 60)
	local base = at(0, gy, 60)
	P(deco, Vector3.new(26, 1.6, 26), base * CFrame.new(0, 0.8, 0), rgb(232, 230, 224), Mat.Marble, "MarbleTerrace")
	for i, a in ipairs({ 45, 135, 225, 315 }) do
		local cf = base * CFrame.Angles(0, math.rad(a), 0) * CFrame.new(0, 1.6, -6.5) * CFrame.Angles(0, math.pi, 0)
		elephant(deco, cf)
	end
	local gold = rgb(222, 180, 80)
	P(deco, Vector3.new(1.4, 8, 8), base * CFrame.new(0, 7.6, 0) * CFrame.Angles(0, 0, math.rad(90)), gold, Mat.Metal, "LotusPedestal", Enum.PartType.Cylinder)
	for k = 0, 7 do
		P(deco, Vector3.new(2.4, 0.5, 3.6), base * CFrame.Angles(0, k * math.pi / 4, 0) * CFrame.new(0, 8.4, -3.6) * CFrame.Angles(math.rad(-35), 0, 0), gold, Mat.Metal, "LotusPetal")
	end
	-- 금탑 (병 모양)
	P(deco, Vector3.new(5, 5, 5), base * CFrame.new(0, 11.4, 0), gold, Mat.Metal, "GoldStupaBulb", Enum.PartType.Ball)
	for k = 0, 5 do
		P(deco, Vector3.new(0.5, 2.6 - k * 0.35, 2.6 - k * 0.35), base * CFrame.new(0, 14.2 + k * 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)), gold, Mat.Metal, "GoldRing", Enum.PartType.Cylinder)
	end
	P(deco, Vector3.new(0.5, 3, 0.5), base * CFrame.new(0, 20.5, 0), gold, Mat.Metal, "GoldTip")
	-- 흰 대리석 난간
	for _, s in ipairs({ -1, 1 }) do
		P(deco, Vector3.new(0.6, 1.4, 26), base * CFrame.new(s * 12.7, 2.3, 0), rgb(240, 238, 232), Mat.Marble, "Balustrade")
		P(deco, Vector3.new(26, 1.4, 0.6), base * CFrame.new(0, 2.3, s * 12.7), rgb(240, 238, 232), Mat.Marble, "Balustrade")
	end
	-- 구름바다
	particles(deco, base * CFrame.new(0, -1, 0), Vector3.new(80, 1, 80), {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(250, 248, 244)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 8), NumberSequenceKeypoint.new(1, 14) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.7), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(10, 14), Rate = 4, Speed = NumberRange.new(0.5, 1), LightInfluence = 1,
		Acceleration = Vector3.new(0.4, 0.05, 0), RotSpeed = NumberRange.new(-5, 5),
	})
end

-- 화산파: 매화 숲 + 꽃잎 + 검총(검을 꽂은 비석)
SIG.huashan = function(deco, frame, at, T)
	local pinks = { rgb(244, 168, 196), rgb(250, 214, 226), rgb(236, 140, 176) }
	local spots = { { -24, 14 }, { 24, 14 }, { -24, -18 }, { 24, -18 }, { -38, 44 }, { 38, 44 }, { -40, -40 }, { 40, -40 }, { -16, 48 }, { 16, 48 }, { -46, 6 }, { 46, 6 } }
	for _, sp in ipairs(spots) do
		local x, z = sp[1], sp[2]
		yasuTree(deco, at(x, groundRel(frame, x, z), z).Position, 13 + math.random() * 5, pinks[math.random(#pinks)])
	end
	particles(deco, at(0, 22, 0), Vector3.new(90, 1, 110), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(255, 196, 214)),
		Size = NumberSequence.new(0.35), Lifetime = NumberRange.new(8, 11), Rate = 10, Speed = NumberRange.new(1, 2),
		EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(1, -1.4, 0.5), Drag = 0.4,
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-90, 90), LightInfluence = 1,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	})
	-- 검총: 매화 문양 석단에 꽂힌 거대한 검
	local c = at(0, 0.6, -20)
	P(deco, Vector3.new(7, 1.4, 7), c * CFrame.new(0, 0.7, 0), STONE, Mat.Slate, "SwordBase")
	P(deco, Vector3.new(4.6, 1.6, 4.6), c * CFrame.new(0, 2.2, 0), STONE_D, Mat.Slate, "SwordBase2")
	P(deco, Vector3.new(1.4, 11, 0.3), c * CFrame.new(0, 8.5, 0), rgb(200, 206, 214), Mat.Metal, "Blade")
	P(deco, Vector3.new(4.2, 0.6, 0.9), c * CFrame.new(0, 14.3, 0), rgb(196, 150, 70), Mat.Metal, "Guard")
	P(deco, Vector3.new(0.6, 3.4, 0.6), c * CFrame.new(0, 16.3, 0), rgb(70, 30, 40), Mat.Fabric, "Grip")
	P(deco, Vector3.new(1, 1, 1), c * CFrame.new(0, 18.3, 0), rgb(196, 150, 70), Mat.Metal, "Pommel", Enum.PartType.Ball)
	P(deco, Vector3.new(0.15, 2.4, 0.15), c * CFrame.new(0, 17, 0.4), rgb(236, 120, 160), Mat.Fabric, "Tassel")
end

-- 곤륜파: 눈 덮인 지붕, 눈보라, 옥기둥
SIG.kunlun = function(deco, frame, at, T, model)
	-- 지붕 위 눈 (지붕 판마다 조금 작고 얇은 흰 판)
	local snow = rgb(244, 248, 252)
	local roofs = {}
	for _, d in deco:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Roof" then table.insert(roofs, d) end
	end
	for _, r in ipairs(roofs) do
		local s = P(deco, Vector3.new(r.Size.X * 0.96, 0.25, r.Size.Z * 0.92), r.CFrame * CFrame.new(0, r.Size.Y / 2 + 0.1, 0), snow, Mat.Snow, "Snow")
		s.CastShadow = false
	end
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Name == "WallCap" then
			P(deco, Vector3.new(d.Size.X, 0.3, d.Size.Z), d.CFrame * CFrame.new(0, d.Size.Y / 2 + 0.12, 0), snow, Mat.Snow, "Snow")
		end
	end
	-- 옥기둥 네 개
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -22, 6 }) do
			local cf = at(sx * 9, 0.6, z)
			P(deco, Vector3.new(2.4, 1, 2.4), cf * CFrame.new(0, 0.5, 0), STONE, Mat.Slate, "JadeBase")
			P(deco, Vector3.new(1.4, 9, 1.4), cf * CFrame.new(0, 5.5, 0), rgb(120, 200, 180), Mat.Glass, "JadePillar").Transparency = 0.15
			P(deco, Vector3.new(1.8, 1.8, 1.8), cf * CFrame.new(0, 10.6, 0), rgb(180, 240, 230), Mat.Neon, "JadeOrb", Enum.PartType.Ball)
		end
	end
	particles(deco, at(0, 30, 10), Vector3.new(110, 1, 120), {
		Texture = "rbxasset://textures/particles/sparkles_main.dds", Color = ColorSequence.new(rgb(255, 255, 255)),
		Size = NumberSequence.new(0.3), Lifetime = NumberRange.new(9, 12), Rate = 30, Speed = NumberRange.new(2, 3),
		EmissionDirection = Enum.NormalId.Bottom, Acceleration = Vector3.new(1.5, -1, 0), Drag = 0.3, LightInfluence = 1,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	})
end

-- 공동파: 황토 판축 담과 절벽 석굴(감실 셋) + 비석
SIG.kongtong = function(deco, frame, at, T)
	local gy = groundRel(frame, 0, 62)
	local cliff = at(0, gy, 64)
	P(deco, Vector3.new(56, 26, 10), cliff * CFrame.new(0, 13, 0), rgb(170, 136, 96), Mat.Sandstone, "Cliff")
	P(deco, Vector3.new(44, 10, 8), cliff * CFrame.new(-6, 28, 1), rgb(160, 126, 88), Mat.Sandstone, "Cliff")
	for i, x in ipairs({ -14, 0, 14 }) do
		local h = i == 2 and 12 or 9
		P(deco, Vector3.new(8, h, 3), cliff * CFrame.new(x, 2 + h / 2, -4), rgb(40, 32, 26), Mat.Slate, "Niche")
		-- 감실 속 좌상 (단순화)
		local s = i == 2 and 1.3 or 1
		P(deco, Vector3.new(4, 1.6, 2.4) * s, cliff * CFrame.new(x, 2.8 * s, -5.2), rgb(150, 130, 100), Mat.Sandstone, "Statue")
		P(deco, Vector3.new(3, 3.4, 2) * s, cliff * CFrame.new(x, 5.2 * s, -5.3), rgb(150, 130, 100), Mat.Sandstone, "Statue")
		P(deco, Vector3.new(1.8, 1.8, 1.8) * s, cliff * CFrame.new(x, 7.8 * s, -5.3), rgb(150, 130, 100), Mat.Sandstone, "Statue", Enum.PartType.Ball)
		P(deco, Vector3.new(9, 1, 1.4), cliff * CFrame.new(x, 2.5 + h, -5.6), rgb(110, 40, 30), Mat.Wood, "NicheEave")
	end
	for i, x in ipairs({ -30, -24, 24, 30 }) do
		stele(deco, at(x, groundRel(frame, x, -20), -20), 5, ({ "崆峒", "道", "七傷", "仙" })[i])
	end
end

-- 점창파: 대리 숭성사 삼탑(가운데 높은 사각 백탑 + 양쪽 작은 탑) + 이해 호수
SIG.diancang = function(deco, frame, at, T)
	local gy = groundRel(frame, 0, 56)
	pagoda(deco, at(0, gy, 56), 16, T.roof, "white", 1)
	for _, s in ipairs({ -1, 1 }) do
		local x, z = s * 22, 74
		pagoda(deco, at(x, groundRel(frame, x, z), z), 10, T.roof, "white", 0.75)
	end
	local pond = P(deco, Vector3.new(30, 0.4, 14), at(-44, groundRel(frame, -44, -10) + 0.4, -10), rgb(70, 130, 150), Mat.Glass, "Lake")
	pond.Transparency = 0.25
	P(deco, Vector3.new(32, 0.6, 16), at(-44, groundRel(frame, -44, -10) + 0.1, -10), STONE_D, Mat.Slate, "LakeRim")
end

-- 청성파: 짙은 대숲과 이끼 낀 목조, 산안개
SIG.qingcheng = function(deco, frame, at, T)
	local spots = { { -40, -30 }, { -42, 0 }, { -40, 30 }, { 40, -30 }, { 42, 0 }, { 40, 30 }, { -24, 52 }, { 0, 56 }, { 24, 52 }, { -16, -48 }, { 16, -48 } }
	for _, sp in ipairs(spots) do
		bamboo(deco, at(sp[1], groundRel(frame, sp[1], sp[2]), sp[2]), 9, 20)
	end
	for _, sp in ipairs({ { -30, 64 }, { 30, 64 }, { -52, 20 }, { 52, 20 } }) do
		yasuTree(deco, at(sp[1], groundRel(frame, sp[1], sp[2]), sp[2]).Position, 26, rgb(64, 110, 70), "tall")
	end
	particles(deco, at(0, 3, 10), Vector3.new(90, 1, 100), {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(230, 240, 232)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 12) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, 0.8), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(10, 14), Rate = 3, Speed = NumberRange.new(0.3, 0.8), LightInfluence = 1,
	})
	-- 작은 폭포가 떨어지는 바위
	local rock = at(-30, groundRel(frame, -30, 62), 62)
	P(deco, Vector3.new(14, 16, 8), rock * CFrame.new(0, 8, 0), rgb(96, 100, 92), Mat.Rock, "FallRock")
	local fall = P(deco, Vector3.new(3, 15, 0.4), rock * CFrame.new(0, 7.5, -4.2), rgb(200, 230, 240), Mat.Glass, "Waterfall")
	fall.Transparency = 0.35
	fall.CanCollide = false
	local pool = P(deco, Vector3.new(10, 0.4, 6), rock * CFrame.new(0, 0.3, -7), rgb(80, 140, 150), Mat.Glass, "Pool")
	pool.Transparency = 0.3
end

-- 종남파: 비림(비석의 숲) + 고묘(활사인묘)
SIG.zhongnan = function(deco, frame, at, T)
	local words = { "全真", "重陽", "道", "天下", "終南", "玄門", "淸靜", "無爲", "劍", "德", "心", "古墓" }
	local k = 0
	for row = 0, 2 do
		for col = 0, 4 do
			k += 1
			local x, z = -24 + col * 12, 50 + row * 9
			stele(deco, at(x, groundRel(frame, x, z), z), 5 + (k % 3), words[(k - 1) % #words + 1])
		end
	end
	-- 고묘: 풀 덮인 봉분과 돌문
	local x, z = 44, 34
	local c = at(x, groundRel(frame, x, z), z) * CFrame.Angles(0, math.rad(-90), 0)
	P(deco, Vector3.new(22, 22, 22), c * CFrame.new(0, -3, 0), rgb(92, 120, 64), Mat.Grass, "TombMound", Enum.PartType.Ball)
	P(deco, Vector3.new(7, 7, 2), c * CFrame.new(0, 3.5, -9.6), rgb(96, 96, 100), Mat.Slate, "TombGate")
	P(deco, Vector3.new(4, 5.4, 0.6), c * CFrame.new(0, 2.7, -10.7), rgb(52, 52, 58), Mat.Slate, "TombDoor")
	stele(deco, c * CFrame.new(0, 0, -15), 4, "活死人墓")
end

-- 개방 총타: 초가지붕, 무너진 담, 천막·모닥불·누더기 깃발, 타구봉
SIG.beggars = function(deco, frame, at, T, model)
	-- 담 하나를 무너뜨리고 잔해
	for _, d in model:GetChildren() do
		if d:IsA("BasePart") and d.Name == "Wall" and frame:PointToObjectSpace(d.Position).X > 30 then
			local lp = frame:PointToObjectSpace(d.Position)
			d.Size = Vector3.new(d.Size.X, 3, d.Size.Z)
			d.CFrame = frame * CFrame.new(lp.X, 1.5, lp.Z) * (frame.Rotation:Inverse() * d.CFrame.Rotation)
		end
		if d:IsA("BasePart") and d.Name == "WallCap" and frame:PointToObjectSpace(d.Position).X > 30 then
			d.Transparency = 1
			d.CanCollide = false
		end
	end
	for i = 1, 9 do
		local x, z = 33 + math.random() * 4, -20 + math.random() * 40
		P(deco, Vector3.new(1 + math.random() * 1.5, 0.8 + math.random(), 1 + math.random() * 1.5), at(x, 0.8, z) * CFrame.Angles(math.random(), math.random(), math.random()), rgb(150, 140, 120), Mat.Brick, "Rubble")
	end
	-- 천막
	local cloth = { rgb(150, 110, 70), rgb(120, 110, 90), rgb(160, 130, 80), rgb(110, 90, 80) }
	for i, sp in ipairs({ { -22, -22 }, { 22, -24 }, { -26, 14 }, { 12, 12 } }) do
		local c = at(sp[1], 0.6, sp[2]) * CFrame.Angles(0, math.random() * 6.28, 0)
		for _, s in ipairs({ -1, 1 }) do
			local w = W(deco, Vector3.new(6, 4, 3), c * CFrame.new(0, 2, s * 1.5) * CFrame.Angles(0, s == 1 and math.pi or 0, 0), cloth[i], "Tent")
			w.Material = Mat.Fabric
		end
	end
	-- 모닥불 + 솥
	local f = at(0, 0.6, -4)
	for k = 0, 5 do
		P(deco, Vector3.new(0.5, 0.5, 2.6), f * CFrame.Angles(0, k * math.pi / 3, 0) * CFrame.new(0, 0.3, 0) * CFrame.Angles(math.rad(20), 0, 0), rgb(70, 50, 34), Mat.Wood, "Firewood")
	end
	local fire = P(deco, Vector3.new(0.5, 0.5, 0.5), f * CFrame.new(0, 0.8, 0), Color3.new(), Mat.SmoothPlastic, "Fire")
	fire.Transparency = 1
	local fe = Instance.new("Fire")
	fe.Size = 4
	fe.Heat = 7
	fe.Parent = fire
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 150, 70)
	l.Range = 16
	l.Brightness = 1.6
	l.Parent = fire
	for _, s in ipairs({ -1, 1 }) do
		P(deco, Vector3.new(0.4, 4.5, 0.4), f * CFrame.new(s * 2.4, 2.2, 0), rgb(80, 60, 40), Mat.Wood, "PotStand")
	end
	P(deco, Vector3.new(5.2, 0.3, 0.3), f * CFrame.new(0, 4.4, 0), rgb(80, 60, 40), Mat.Wood, "PotBar")
	P(deco, Vector3.new(2.2, 2, 2.2), f * CFrame.new(0, 3, 0), rgb(50, 48, 46), Mat.Metal, "Pot", Enum.PartType.Ball)
	-- 누더기 깃발 장대
	for i, sp in ipairs({ { -14, -40 }, { 14, -40 }, { -30, -36 }, { 30, -36 } }) do
		local c = at(sp[1], 0, sp[2])
		P(deco, Vector3.new(0.5, 12, 0.5), c * CFrame.new(0, 6, 0) * CFrame.Angles(0, 0, math.rad(math.random(-6, 6))), rgb(130, 150, 70), Mat.Wood, "BambooPole")
		P(deco, Vector3.new(0.1, 4, 3), c * CFrame.new(0, 9.5, 1.6) * CFrame.Angles(0, 0, math.rad(math.random(-8, 8))), cloth[i], Mat.Fabric, "Rag")
	end
	-- 타구봉 (푸른 옥죽장) 거치대
	local s = at(0, 3, 21)
	P(deco, Vector3.new(4, 0.6, 1.2), s * CFrame.new(0, 3.2, 0), rgb(90, 64, 40), Mat.Wood, "StaffRack")
	P(deco, Vector3.new(0.35, 9, 0.35), s * CFrame.new(0, 4.5, -0.7) * CFrame.Angles(0, 0, math.rad(80)), rgb(70, 200, 150), Mat.Glass, "DogBeatingStaff")
	-- 초라한 나무 문 (패루 대신)
	for _, x in ipairs({ -5, 5 }) do
		P(deco, Vector3.new(0.9, 9, 0.9), at(x, 4.5, -46) * CFrame.Angles(0, 0, math.rad(x * 0.6)), rgb(110, 90, 60), Mat.Wood, "GatePost")
	end
	P(deco, Vector3.new(12, 0.8, 0.8), at(0, 8.6, -46) * CFrame.Angles(0, 0, math.rad(3)), rgb(110, 90, 60), Mat.Wood, "GateBeam")
	plaque(deco, at(0, 7.4, -46.6) * CFrame.Angles(0, 0, math.rad(-4)), Vector3.new(5, 1.4, 0.25), "丐幇")
end

-- 남궁세가: 휘주식 마두벽(계단식 박공 담), 창궁(푸른) 깃발, 거대한 검
SIG.namgung = function(deco, frame, at, T, model)
	local white, black = rgb(244, 242, 236), rgb(36, 38, 44)
	-- 좌우 담 위 계단식 마두벽
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -22, -4, 14, 30 }) do
			local base = at(sx * 32, 7, z)
			for k = 0, 2 do
				local h = 1.6
				P(deco, Vector3.new(2, h, 8 - k * 2.4), base * CFrame.new(0, k * h + h / 2, 0), white, Mat.Plaster, "HorseHeadWall")
				P(deco, Vector3.new(2.6, 0.5, 8.6 - k * 2.4), base * CFrame.new(0, (k + 1) * h + 0.25, 0), black, Mat.Slate, "HorseHeadCap")
			end
		end
	end
	-- 창궁검: 마당 앞 거대한 검
	local c = at(0, 0.6, -20)
	P(deco, Vector3.new(6, 1.2, 6), c * CFrame.new(0, 0.6, 0), STONE, Mat.Slate, "SwordBase")
	P(deco, Vector3.new(1.6, 14, 0.35), c * CFrame.new(0, 8, 0), rgb(196, 214, 232), Mat.Metal, "Blade")
	P(deco, Vector3.new(5, 0.8, 1), c * CFrame.new(0, 15.4, 0), rgb(50, 90, 170), Mat.Metal, "Guard")
	P(deco, Vector3.new(0.7, 4, 0.7), c * CFrame.new(0, 17.8, 0), rgb(30, 40, 80), Mat.Fabric, "Grip")
	P(deco, Vector3.new(1.2, 1.2, 1.2), c * CFrame.new(0, 20.2, 0), rgb(200, 170, 80), Mat.Metal, "Pommel", Enum.PartType.Ball)
	-- 푸른 깃발
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -42, -28 }) do
			P(deco, Vector3.new(0.5, 15, 0.5), at(sx * 9, 7.5, z), rgb(60, 50, 40), Mat.Wood, "FlagPole")
			P(deco, Vector3.new(0.15, 6, 3.4), at(sx * 9, 11.5, z - 1.8) * CFrame.Angles(0, math.pi / 2, 0), rgb(40, 80, 170), Mat.Fabric, "Flag")
		end
	end
end

-- 제갈세가: 팔진도(여덟 방위의 돌기둥 무리) + 장서각(3층 서고)
SIG.zhuge = function(deco, frame, at, T)
	local center = at(0, 0.6, -6)
	P(deco, Vector3.new(0.3, 10, 10), center * CFrame.new(0, 0.2, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 110, 110), Mat.Slate, "BaguaCenter", Enum.PartType.Cylinder)
	for k = 0, 7 do
		local a = k * math.pi / 4
		local g = center * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -11)
		for j = -1, 1 do
			local h = 3 + (k + j) % 3
			P(deco, Vector3.new(1.2, h, 1.2), g * CFrame.new(j * 2, h / 2, 0), rgb(140, 140, 136), Mat.Slate, "FormationStone")
		end
		local bar = (k % 2 == 0) and 3 or 1
		P(deco, Vector3.new(5, 0.25, 0.8), g * CFrame.new(0, 0.15, 2.6), rgb(40, 40, 44), Mat.Slate, "TrigramBar")
		if bar == 1 then
			P(deco, Vector3.new(2, 0.26, 0.8), g * CFrame.new(-1.5, 0.15, 3.8), rgb(40, 40, 44), Mat.Slate, "TrigramBar")
			P(deco, Vector3.new(2, 0.26, 0.8), g * CFrame.new(1.5, 0.15, 3.8), rgb(40, 40, 44), Mat.Slate, "TrigramBar")
		else
			P(deco, Vector3.new(5, 0.26, 0.8), g * CFrame.new(0, 0.15, 3.8), rgb(40, 40, 44), Mat.Slate, "TrigramBar")
		end
	end
	-- 장서각
	local gy = groundRel(frame, 0, 58)
	local c = at(0, gy, 58)
	P(deco, Vector3.new(20, 1.6, 16), c * CFrame.new(0, 0.8, 0), STONE_D, Mat.Cobblestone, "LibraryBase")
	local y = 1.6
	for i = 0, 2 do
		local w, d, h = 16 - i * 3, 12 - i * 2, 6
		P(deco, Vector3.new(w, h, d), c * CFrame.new(0, y + h / 2, 0), i == 0 and PLASTER or T.column, i == 0 and Mat.Plaster or Mat.Wood, "LibraryBody")
		P(deco, Vector3.new(w - 2, h * 0.5, 0.3), c * CFrame.new(0, y + h * 0.55, -d / 2 - 0.1), LATTICE, Mat.Wood, "LibraryLattice")
		S.hipRoof(deco, c * CFrame.new(0, y + h, 0), w + 5, d + 5, 2.4, T.roof, T.ridge)
		y += h + 2.4
	end
	plaque(deco, c * CFrame.new(0, 5.5, -6.3), Vector3.new(6, 1.6, 0.25), "藏書閣")
end

-- 하북팽가: 망루가 선 성채, 거대한 도(刀), 범 깃발, 도 거치대
SIG.peng = function(deco, frame, at, T, model)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -33, 39 }) do
			local c = at(sx * 32, 0, z)
			P(deco, Vector3.new(9, 18, 9), c * CFrame.new(0, 9, 0), rgb(84, 82, 80), Mat.Cobblestone, "WatchTower")
			for k = 0, 3 do
				local a = k * math.pi / 2
				P(deco, Vector3.new(2, 2, 1), c * CFrame.Angles(0, a, 0) * CFrame.new(-2.6, 19, -4), rgb(84, 82, 80), Mat.Cobblestone, "Merlon")
				P(deco, Vector3.new(2, 2, 1), c * CFrame.Angles(0, a, 0) * CFrame.new(2.6, 19, -4), rgb(84, 82, 80), Mat.Cobblestone, "Merlon")
			end
			for _, s in ipairs({ -1, 1 }) do
				P(deco, Vector3.new(0.6, 5, 0.6), c * CFrame.new(s * 3, 20.5, s * 3), rgb(60, 30, 26), Mat.Wood, "TowerPost")
				P(deco, Vector3.new(0.6, 5, 0.6), c * CFrame.new(s * 3, 20.5, -s * 3), rgb(60, 30, 26), Mat.Wood, "TowerPost")
			end
			S.hipRoof(deco, c * CFrame.new(0, 23, 0), 10, 10, 2.6, T.roof, T.ridge)
		end
	end
	-- 오호단문도: 큰 칼
	local c = at(0, 0.6, -20)
	P(deco, Vector3.new(7, 1.4, 5), c * CFrame.new(0, 0.7, 0), STONE_D, Mat.Slate, "SaberBase")
	P(deco, Vector3.new(3.2, 12, 0.4), c * CFrame.new(0.4, 7.4, 0), rgb(180, 186, 192), Mat.Metal, "SaberBlade")
	local tip = W(deco, Vector3.new(0.4, 3, 3.2), c * CFrame.new(0.4, 14.9, 0) * CFrame.Angles(0, math.rad(90), 0), rgb(180, 186, 192), "SaberTip")
	tip.Material = Mat.Metal
	P(deco, Vector3.new(4.2, 0.8, 1.2), c * CFrame.new(0, 1.8 + 12 - 10.4, 0), rgb(160, 120, 40), Mat.Metal, "SaberGuard")
	P(deco, Vector3.new(0.8, 3.4, 0.8), c * CFrame.new(0, 2.5 - 1.6 + 1.7, 0), rgb(120, 30, 24), Mat.Fabric, "SaberGrip").Transparency = 1
	-- 범 깃발 (주황 바탕에 검은 줄)
	for _, sx in ipairs({ -1, 1 }) do
		P(deco, Vector3.new(0.6, 16, 0.6), at(sx * 10, 8, -40), rgb(50, 30, 26), Mat.Wood, "FlagPole")
		local f = P(deco, Vector3.new(0.15, 6, 3.6), at(sx * 10, 12, -41.9) * CFrame.Angles(0, math.pi / 2, 0), rgb(220, 130, 40), Mat.Fabric, "TigerFlag")
		for k = -1, 1 do
			P(deco, Vector3.new(0.18, 0.5, 3.6), f.CFrame * CFrame.new(0, k * 1.6, 0) * CFrame.Angles(math.rad(12 * k), 0, 0), rgb(30, 26, 24), Mat.Fabric, "TigerStripe")
		end
	end
	-- 도 거치대
	for _, sx in ipairs({ -1, 1 }) do
		local r = at(sx * 24, 0.6, -14)
		P(deco, Vector3.new(0.5, 5, 0.5), r * CFrame.new(-2.5, 2.5, 0), rgb(70, 40, 30), Mat.Wood, "RackPost")
		P(deco, Vector3.new(0.5, 5, 0.5), r * CFrame.new(2.5, 2.5, 0), rgb(70, 40, 30), Mat.Wood, "RackPost")
		P(deco, Vector3.new(5.6, 0.4, 0.4), r * CFrame.new(0, 4.6, 0), rgb(70, 40, 30), Mat.Wood, "RackBar")
		for k = -1, 1 do
			P(deco, Vector3.new(0.9, 4.2, 0.2), r * CFrame.new(k * 1.6, 2.7, 0.35), rgb(190, 196, 200), Mat.Metal, "RackSaber")
		end
	end
end

-- 사천당가: 대숲 + 푸르게 빛나는 독못 + 독초 정원 + 암기 표적
SIG.tang = function(deco, frame, at, T)
	for _, sp in ipairs({ { -42, -30 }, { -44, 4 }, { -40, 34 }, { 42, -30 }, { 44, 4 }, { 40, 34 }, { -20, 54 }, { 20, 54 } }) do
		bamboo(deco, at(sp[1], groundRel(frame, sp[1], sp[2]), sp[2]), 8, 18)
	end
	local pond = at(-10, 0.6, -24)
	P(deco, Vector3.new(11, 0.8, 8), pond * CFrame.new(0, 0.2, 0), rgb(60, 60, 64), Mat.Slate, "PoisonRim")
	-- 독물: 형광 판 하나는 납작한 초록 사각형으로 보였다 → 거뭇한 초록 물(유리 반사) 아래에 은은히 비치는 빛 + 올라오는 기포 (2027-01-02)
	local glow = P(deco, Vector3.new(8.6, 0.02, 5.6), pond * CFrame.new(0, 0.61, 0), rgb(70, 170, 50), Mat.Neon, "PoisonGlow")
	glow.Transparency = 0.45
	local water = P(deco, Vector3.new(9, 0.12, 6), pond * CFrame.new(0, 0.66, 0), rgb(70, 140, 40), Mat.Glass, "PoisonWater")
	water.Transparency = 0.2
	water.Reflectance = 0.05 -- 반사가 세면 하늘빛이 비쳐 독물이 파랗게 보였다
	particles(deco, pond * CFrame.new(0, 0.9, 0), Vector3.new(8, 0.2, 5), {
		Color = ColorSequence.new(rgb(170, 255, 120)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.8, 0.35), NumberSequenceKeypoint.new(1, 0) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.6) }),
		Lifetime = NumberRange.new(0.6, 1.2), Rate = 10, Speed = NumberRange.new(0.6, 1.4), LightEmission = 0.6,
	})
	particles(deco, pond * CFrame.new(0, 1, 0), Vector3.new(8, 0.5, 5), {
		Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(rgb(140, 255, 110)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.5), NumberSequenceKeypoint.new(1, 4) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.6), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(3, 5), Rate = 6, Speed = NumberRange.new(0.5, 1.2), LightEmission = 0.4,
		Acceleration = Vector3.new(0, 0.6, 0),
	})
	-- 독초 정원: 보라·초록으로 빛나는 꽃
	for i = 1, 14 do
		local x, z = 6 + (i % 5) * 2, -26 + math.floor(i / 5) * 3
		local c = at(x, 0.6, z)
		local h = 1 + math.random()
		P(deco, Vector3.new(0.15, h, 0.15), c * CFrame.new(0, h / 2, 0), rgb(60, 90, 50), Mat.LeafyGrass, "Stem")
		P(deco, Vector3.new(0.7, 0.7, 0.7), c * CFrame.new(0, h + 0.2, 0), i % 2 == 0 and rgb(190, 80, 230) or rgb(120, 240, 90), Mat.Neon, "PoisonFlower", Enum.PartType.Ball)
	end
	-- 암기 표적 판
	local t = at(24, 0.6, -24)
	P(deco, Vector3.new(6, 6, 0.6), t * CFrame.new(0, 4, 0), rgb(120, 90, 60), Mat.WoodPlanks, "TargetBoard")
	for k = 1, 9 do
		P(deco, Vector3.new(0.08, 0.08, 1.2), t * CFrame.new((k % 3 - 1) * 1.4, 4 + (math.floor(k / 3) - 1) * 1.4, -0.7), rgb(200, 200, 210), Mat.Metal, "Needle")
	end
end

-- 모용세가(고소 연자오): 연못과 물가 정자, 지그재그 다리, 연잎, 달문(원형 문)
SIG.murong = function(deco, frame, at, T)
	local water = rgb(70, 130, 140)
	local pc = at(-60, groundRel(frame, -60, 6) + 0.6, 6)
	P(deco, Vector3.new(30, 0.8, 40), pc * CFrame.new(0, 0, 0), STONE_D, Mat.Slate, "PondRim")
	local w = P(deco, Vector3.new(28, 0.3, 38), pc * CFrame.new(0, 0.45, 0), water, Mat.Glass, "PondWater")
	w.Transparency = 0.2
	for i = 1, 10 do
		local lp = P(deco, Vector3.new(0.1, 1.6, 1.6), pc * CFrame.new(math.random(-11, 11), 0.65, math.random(-16, 16)) * CFrame.Angles(0, 0, math.rad(90)), rgb(70, 130, 60), Mat.LeafyGrass, "LotusLeaf", Enum.PartType.Cylinder)
		lp.CanCollide = false
		if i % 3 == 0 then
			P(deco, Vector3.new(0.6, 0.6, 0.6), lp.CFrame * CFrame.new(0.4, 0, 0), rgb(250, 170, 200), Mat.SmoothPlastic, "Lotus", Enum.PartType.Ball)
		end
	end
	-- 물가 정자 (연못 가운데)
	pavilion(deco, pc * CFrame.new(0, 0, 6), 5, 5.5, T)
	-- 지그재그 다리
	local segs = { { 4, -2, 0 }, { 0, -6, 90 }, { 4, -10, 0 } }
	for _, sg in ipairs(segs) do
		local cf = pc * CFrame.new(sg[1], 0.9, sg[2]) * CFrame.Angles(0, math.rad(sg[3]), 0)
		P(deco, Vector3.new(6, 0.4, 2), cf, rgb(176, 170, 160), Mat.Slate, "ZigzagBridge")
		P(deco, Vector3.new(6, 0.6, 0.3), cf * CFrame.new(0, 0.5, 1), rgb(176, 170, 160), Mat.Slate, "BridgeRail")
	end
	-- 달문: 원형 테두리 (16조각)
	local mg = at(34, 0.6, -46)
	P(deco, Vector3.new(14, 9, 1.2), mg * CFrame.new(-9.6, 4.5, 0), rgb(244, 242, 236), Mat.Plaster, "MoonWall")
	P(deco, Vector3.new(14, 9, 1.2), mg * CFrame.new(9.6, 4.5, 0), rgb(244, 242, 236), Mat.Plaster, "MoonWall")
	for k = 0, 15 do
		local a = k / 16 * math.pi * 2
		local r = 2.6
		if math.sin(a) > -0.95 then
			P(deco, Vector3.new(1.2, 1.2, 1.3), mg * CFrame.new(math.cos(a) * r, 3.4 + math.sin(a) * r, 0) * CFrame.Angles(0, 0, a), rgb(70, 72, 78), Mat.Slate, "MoonGateRing")
		end
	end
	P(deco, Vector3.new(5.4, 3, 1.2), mg * CFrame.new(0, 7.5, 0), rgb(244, 242, 236), Mat.Plaster, "MoonWallTop")
	P(deco, Vector3.new(32, 0.6, 1.8), mg * CFrame.new(0, 9.3, 0), rgb(50, 52, 58), Mat.Slate, "MoonWallCap")
	-- 작은 배
	local bt = pc * CFrame.new(-4, 0.7, -8) * CFrame.Angles(0, math.rad(20), 0)
	P(deco, Vector3.new(2, 0.6, 5), bt, rgb(110, 80, 50), Mat.WoodPlanks, "Boat")
	W(deco, Vector3.new(2, 0.6, 1.4), bt * CFrame.new(0, 0, -3.2) * CFrame.Angles(0, math.pi, 0), rgb(110, 80, 50), "BoatBow").Material = Mat.WoodPlanks
end

---------------------------------------------------------------- 테마 (색·재질)
-- roof: 지붕 / ridge: 용마루 / wall: 담 / column: 기둥 / body: 본전 벽 / stone: 기단
local THEMES = {
	shaolin = { roof = rgb(74, 76, 82), ridge = rgb(150, 110, 50), wall = rgb(166, 66, 44), body = rgb(170, 70, 46), column = rgb(150, 40, 30) },
	wudang = { roof = rgb(46, 116, 92), ridge = rgb(30, 80, 64), wall = rgb(170, 56, 42), body = rgb(176, 60, 44), column = rgb(152, 36, 28) },
	emei = { roof = rgb(204, 156, 56), ridge = rgb(150, 110, 40), wall = rgb(238, 236, 230), wallMat = Mat.Marble, body = rgb(240, 236, 226), column = rgb(150, 36, 30), stone = rgb(236, 234, 228), rail = rgb(240, 238, 232), railMat = Mat.Marble },
	huashan = { roof = rgb(64, 66, 84), ridge = rgb(40, 40, 56), wall = rgb(238, 232, 224), body = rgb(236, 228, 218), column = rgb(122, 40, 66), bracket = rgb(70, 60, 100) },
	kunlun = { roof = rgb(84, 98, 118), ridge = rgb(60, 70, 90), wall = rgb(232, 236, 240), body = rgb(226, 232, 238), column = rgb(80, 110, 150), bracket = rgb(70, 120, 130), ground = Mat.Snow },
	kongtong = { roof = rgb(104, 84, 64), ridge = rgb(70, 54, 40), wall = rgb(186, 152, 108), wallMat = Mat.Sandstone, body = rgb(196, 166, 122), bodyMat = Mat.Sandstone, column = rgb(120, 60, 36), stone = rgb(170, 146, 112), ground = Mat.Sandstone },
	diancang = { roof = rgb(72, 80, 94), ridge = rgb(50, 56, 66), wall = rgb(244, 244, 240), body = rgb(244, 242, 238), column = rgb(130, 40, 32), bracket = rgb(60, 100, 140) },
	qingcheng = { roof = rgb(52, 82, 62), ridge = rgb(34, 56, 42), wall = rgb(120, 100, 76), wallMat = Mat.Wood, body = rgb(112, 92, 70), bodyMat = Mat.Wood, column = rgb(90, 60, 40), bracket = rgb(50, 90, 70), ground = Mat.LeafyGrass },
	zhongnan = { roof = rgb(52, 58, 74), ridge = rgb(34, 38, 50), wall = rgb(150, 150, 146), wallMat = Mat.Slate, body = rgb(160, 160, 156), column = rgb(70, 70, 80), bracket = rgb(50, 70, 90) },
	beggars = { roof = rgb(176, 148, 92), ridge = rgb(140, 116, 70), roofMat = Mat.Fabric, wall = rgb(150, 140, 118), body = rgb(130, 112, 90), bodyMat = Mat.WoodPlanks, column = rgb(110, 88, 64), bracket = rgb(100, 84, 64), lattice = rgb(90, 74, 56), singleEave = true, noPaifang = true, noLanterns = true },
	namgung = { roof = rgb(40, 42, 48), ridge = rgb(24, 26, 30), wall = rgb(246, 244, 238), body = rgb(244, 242, 236), column = rgb(40, 60, 110), bracket = rgb(50, 80, 140) },
	zhuge = { roof = rgb(52, 104, 104), ridge = rgb(32, 70, 70), wall = rgb(238, 236, 228), body = rgb(236, 232, 220), column = rgb(60, 90, 90), bracket = rgb(40, 90, 80), noLanterns = true },
	peng = { roof = rgb(36, 36, 40), ridge = rgb(120, 30, 24), wall = rgb(92, 90, 86), wallMat = Mat.Cobblestone, body = rgb(110, 40, 32), bodyMat = Mat.Wood, column = rgb(60, 24, 20), stone = rgb(110, 108, 104), bracket = rgb(70, 30, 26) },
	tang = { roof = rgb(56, 46, 66), ridge = rgb(36, 30, 44), wall = rgb(84, 82, 88), body = rgb(70, 60, 78), bodyMat = Mat.Wood, column = rgb(50, 40, 56), bracket = rgb(50, 90, 60), lattice = rgb(40, 36, 46) },
	murong = { roof = rgb(60, 64, 72), ridge = rgb(38, 40, 46), wall = rgb(246, 244, 240), body = rgb(244, 242, 238), column = rgb(80, 56, 40), bracket = rgb(60, 100, 110) },
}

local function themeOf(r)
	local T = THEMES[r.id] or {}
	T.roof = T.roof or tint(r.color or LACQUER, 0.15)
	return T
end

local function localOf(frame, p)
	return frame:PointToObjectSpace(p.Position)
end

local function cleanOld(model, frame)
	local deco = model:FindFirstChild("Deco")
	if deco then deco:Destroy() end
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			if p.Name == "Hall" or p.Name == "HallPillar" or p.Name == "HallBase" or p.Name == "Roof" or p.Name == "Ridge" then
				p:Destroy()
			end
		end
	end
end

-- 기본 건물(담·곁채·산문 기둥·깃발)에 테마 색 입히기
local function paintBase(model, T, r)
	for _, p in ipairs(model:GetChildren()) do
		if p:IsA("BasePart") then
			local n = p.Name
			if n == "Wall" or n == "SideHall" then
				p.Color = T.wall or PLASTER
				p.Material = T.wallMat or Mat.Plaster
			elseif n == "WallCap" then
				p.Color = T.roof
				p.Material = T.roofMat or Mat.Slate
			elseif n == "GatePillar" or n == "Lintel" then
				p.Color = T.column or LACQUER
			elseif n == "Flag" then
				p.Color = r.color or LACQUER
			elseif n == "Floor" then
				p.Color = T.stone or STONE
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

local function paintGround(frame, mat)
	if not mat then return end
	local T = workspace.Terrain
	local c = frame.Position
	local R = 70
	local reg = Region3.new(Vector3.new(c.X - R, c.Y - 10, c.Z - R), Vector3.new(c.X + R, c.Y + 4, c.Z + R)):ExpandToGrid(4)
	for _, m in ipairs({ Mat.Grass, Mat.LeafyGrass, Mat.Ground, Mat.Mud }) do
		if m ~= mat then
			T:ReplaceMaterial(reg, 4, m, mat)
		end
	end
end

function S.compound(model, r)
	local floor = model:FindFirstChild("Floor")
	if not floor then return false end
	math.randomseed(#r.id * 97)
	local frame = floor.CFrame * CFrame.new(0, -0.3, -3)
	cleanOld(model, frame)
	local T = themeOf(r)
	paintBase(model, T, r)
	local deco = Instance.new("Model")
	deco.Name = "Deco"
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end

	local Y0, Z = mainHall(deco, frame, r, T)
	local door = model:FindFirstChild("HqEntrance")
	if door then
		door.CFrame = at(0, Y0 + 4, Z - 4.5)
		door.Size = Vector3.new(4.8, 8, 0.4)
	end
	for _, s in ipairs({ -1, 1 }) do
		S.hipRoof(deco, at(s * 21, 7.4, -4) * CFrame.Angles(0, math.pi / 2, 0), 19, 15, 3.6, T.roof, T.ridge, T.roofMat)
		for _, z in ipairs({ -11.5, -4, 3.5 }) do
			P(deco, Vector3.new(1, 7, 1), at(s * 14.6, 3.9, z), T.column or LACQUER, Mat.Wood, "Column")
		end
	end
	S.hipRoof(deco, at(0, 11.9, -33), 21, 7.5, 3.2, T.roof, T.ridge, T.roofMat)
	P(deco, Vector3.new(18, 1, 2.4), at(0, 11.6, -33), T.bracket or BRACKET, Mat.Wood, "Brackets")
	P(deco, Vector3.new(7, 0.25, 44), at(0, 0.72, -10), T.stone or STONE, Mat.Cobblestone, "Path")
	if r.id ~= "zhuge" and r.id ~= "beggars" and r.id ~= "wudang" then
		censer(deco, at(0, 0.6, 0))
	end
	if not T.noLanterns then
		for _, s in ipairs({ -1, 1 }) do
			stoneLantern(deco, at(s * 6, 0.6, -14))
		end
	end
	if not T.noPaifang then
		paifang(deco, frame, -52, r.name, T)
		P(deco, Vector3.new(7, 0.25, 18), at(0, 0.3, -43), T.stone or STONE, Mat.Cobblestone, "Path")
	end
	if SIG[r.id] then
		SIG[r.id](deco, frame, at, T, model)
	end
	paintGround(frame, T.ground)
	deco.Parent = model
	return true
end

---------------------------------------------------------------- 오악 명소
local SHRINE = {}

-- 태산(동악): 긴 돌계단 끝의 남천문 + "五岳獨尊" 비석
SHRINE.taishan = function(deco, frame, at)
	for i = 0, 9 do
		P(deco, Vector3.new(8, 1, 2), at(0, 0.5 + i * 0.9, -26 + i * 1.8), STONE, Mat.Slate, "Stair")
	end
	local g = at(0, 9, -6)
	P(deco, Vector3.new(16, 10, 8), g * CFrame.new(0, 5, 0), rgb(170, 56, 42), Mat.Plaster, "HeavenGate")
	P(deco, Vector3.new(5, 7, 8.4), g * CFrame.new(0, 3.5, 0), rgb(30, 24, 22), Mat.Slate, "GateArch")
	P(deco, Vector3.new(17, 1.2, 9), g * CFrame.new(0, 10.6, 0), BRACKET, Mat.Wood, "Brackets")
	P(deco, Vector3.new(9, 3.6, 5.5), g * CFrame.new(0, 13, 0), rgb(150, 36, 28), Mat.Wood, "GateUpper")
	S.hipRoof(deco, g * CFrame.new(0, 11.2, 0), 20, 12, 2.4, rgb(214, 168, 60), rgb(160, 120, 40))
	S.hipRoof(deco, g * CFrame.new(0, 14.8, 0), 13, 8, 3, rgb(214, 168, 60), rgb(160, 120, 40))
	plaque(deco, g * CFrame.new(0, 8.6, -4.3), Vector3.new(6, 1.6, 0.25), "南天門")
	-- 계단 아래 두 덩어리 축대
	P(deco, Vector3.new(4, 9, 22), at(-6, 4.5, -16), STONE_D, Mat.Cobblestone, "StairWall")
	P(deco, Vector3.new(4, 9, 22), at(6, 4.5, -16), STONE_D, Mat.Cobblestone, "StairWall")
	stele(deco, at(-12, 0, -24), 7, "五岳獨尊")
end

-- 항산(북악): 절벽에 매달린 현공사 — 가는 나무 기둥 위 붉은 전각들
SHRINE.hengshan_n = function(deco, frame, at)
	local cliff = at(0, 0, 14)
	P(deco, Vector3.new(44, 44, 10), cliff * CFrame.new(0, 22, 0), rgb(112, 106, 98), Mat.Rock, "Cliff")
	P(deco, Vector3.new(30, 6, 10), cliff * CFrame.new(-4, 38, -6), rgb(104, 98, 90), Mat.Rock, "Overhang")
	-- 바위 덩어리로 절벽 윤곽을 거칠게
	local rr = Random.new(5)
	for i = 1, 14 do
		local sz = Vector3.new(rr:NextNumber(8, 16), rr:NextNumber(8, 18), rr:NextNumber(6, 12))
		local pos = CFrame.new(rr:NextNumber(-24, 24), rr:NextNumber(4, 46), rr:NextNumber(-2, 6))
		P(deco, sz, cliff * pos * CFrame.Angles(rr:NextNumber(-0.5, 0.5), rr:NextNumber(-0.8, 0.8), rr:NextNumber(-0.5, 0.5)), rgb(106 + i % 3 * 6, 100 + i % 3 * 5, 92), Mat.Rock, "CliffRock")
	end
	local halls = { { -10, 14, 7 }, { 2, 20, 8 }, { 12, 16, 6 }, { -2, 28, 6 } }
	for _, h in ipairs(halls) do
		local c = cliff * CFrame.new(h[1], h[2], -9)
		local w = h[3]
		P(deco, Vector3.new(w, 0.6, 6), c, rgb(110, 70, 40), Mat.WoodPlanks, "Floor")
		P(deco, Vector3.new(w - 1, 4, 4), c * CFrame.new(0, 2.3, 0.6), rgb(170, 50, 36), Mat.Wood, "HangingHall")
		P(deco, Vector3.new(w + 1, 0.6, 7), c * CFrame.new(0, 4.6, 0), BRACKET, Mat.Wood, "Brackets")
		S.hipRoof(deco, c * CFrame.new(0, 4.9, 0), w + 3, 8, 2.2, TILE)
		for _, sx in ipairs({ -1, 1 }) do
			-- 가늘고 긴 받침 기둥 (땅까지)
			P(deco, Vector3.new(0.35, h[2], 0.35), c * CFrame.new(sx * (w / 2 - 0.5), -h[2] / 2, -2.6), rgb(100, 70, 44), Mat.Wood, "Stilt")
		end
	end
	-- 잔도 (전각을 잇는 다리)
	P(deco, Vector3.new(14, 0.4, 2), cliff * CFrame.new(-4, 14, -11.8) * CFrame.Angles(0, 0, math.rad(20)), rgb(110, 70, 40), Mat.WoodPlanks, "Walkway")
	P(deco, Vector3.new(12, 0.4, 2), cliff * CFrame.new(7, 18, -11.8) * CFrame.Angles(0, 0, math.rad(-18)), rgb(110, 70, 40), Mat.WoodPlanks, "Walkway")
end

-- 형산(남악): 화강암 축융전 + 불의 신을 위한 큰 화로
SHRINE.hengshan_s = function(deco, frame, at)
	local granite = rgb(130, 128, 124)
	local c = at(0, 1, 10)
	P(deco, Vector3.new(14, 8, 10), c * CFrame.new(0, 4, 0), granite, Mat.Granite, "StoneHall")
	P(deco, Vector3.new(4, 6, 0.6), c * CFrame.new(0, 3, -5.1), rgb(40, 34, 30), Mat.Slate, "StoneDoor")
	S.hipRoof(deco, c * CFrame.new(0, 8, 0), 18, 14, 3.4, rgb(110, 108, 104), rgb(80, 78, 76), Mat.Granite)
	plaque(deco, c * CFrame.new(0, 6.6, -5.3), Vector3.new(5, 1.4, 0.25), "祝融殿")
	local b = at(0, 1, -10)
	P(deco, Vector3.new(5, 1, 5), b * CFrame.new(0, 0.5, 0), granite, Mat.Granite, "BrazierBase")
	P(deco, Vector3.new(2.4, 4.2, 4.2), b * CFrame.new(0, 2.4, 0) * CFrame.Angles(0, 0, math.rad(90)), BRONZE, Mat.Metal, "Brazier", Enum.PartType.Cylinder)
	local fire = P(deco, Vector3.new(1, 1, 1), b * CFrame.new(0, 4, 0), Color3.new(), Mat.SmoothPlastic, "Fire")
	fire.Transparency = 1
	local f = Instance.new("Fire")
	f.Size = 6
	f.Heat = 9
	f.Color = rgb(255, 140, 40)
	f.SecondaryColor = rgb(255, 60, 20)
	f.Parent = fire
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 140, 60)
	l.Range = 20
	l.Brightness = 2
	l.Parent = fire
	for _, s in ipairs({ -1, 1 }) do
		P(deco, Vector3.new(0.5, 14, 0.5), at(s * 9, 7, -14), rgb(60, 30, 26), Mat.Wood, "FlagPole")
		P(deco, Vector3.new(0.15, 5, 3), at(s * 9, 11, -15.6) * CFrame.Angles(0, math.pi / 2, 0), rgb(210, 60, 36), Mat.Fabric, "Flag")
	end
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
	if SHRINE[r.id] then
		-- 정자 뒤쪽(또는 옆)에 명소를 둔다: 정자 프레임을 옮겨서 겹치지 않게
		local sf = frame * CFrame.new(0, groundRel(frame, 0, 40), 40)
		SHRINE[r.id](deco, sf, function(x, y, z) return sf * CFrame.new(x, y, z) end)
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

S.THEMES = THEMES
S.pagoda = pagoda
S.pavilion = pavilion
S.bamboo = bamboo
return S
