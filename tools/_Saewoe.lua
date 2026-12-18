-- 개발용: 새외(塞外) 지역 생성 — 옥문관 서쪽 분지, 서역 사막, 천산, 천마신교 총단 (Studio 편집 모드에서 실행)
-- WorldMap.saewoe(분지), WorldMap.regions 의 xiyu / mogyo 를 따른다.
--   local S = require(game.ServerStorage._Saewoe)
--   S.terrain(1, 4) ... S.terrain(4, 4)  -- 지형 (오래 걸려서 4번에 나눠 실행)
--   S.oasis()  S.outpost()  S.mogyo()      -- 오아시스, 서역 야영지, 마교 총단
--   S.finish()                              -- 역참·스폰 지점·경계 벽
local S = {}
local T = workspace.Terrain
local Mat = Enum.Material
local function wm() return require(game.ReplicatedStorage.WorldMap:Clone()) end

local AREA = { x0 = -2800, x1 = -1500, z0 = -1100, z1 = 1000 } -- 다시 쓰는 지형 범위
local TOP = 440 -- 이 높이까지 지형을 통째로 다시 쓴다
local EDGE = -1500 -- 중원 지도와 맞닿는 경계 (여기서 원래 지형 높이로 이어 붙인다)

local function smooth(e0, e1, x)
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

local function rectDist(x, z, r)
	local dx = math.max(r.x0 - x, 0, x - r.x1)
	local dz = math.max(r.z0 - z, 0, z - r.z1)
	return math.sqrt(dx * dx + dz * dz)
end

local function segDist(x, z, a, b)
	local abx, abz = b.X - a.X, b.Z - a.Z
	local len2 = abx * abx + abz * abz
	local t = len2 > 0 and math.clamp(((x - a.X) * abx + (z - a.Z) * abz) / len2, 0, 1) or 0
	return math.sqrt((x - a.X - abx * t) ^ 2 + (z - a.Z - abz * t) ^ 2)
end

-- 분지 모양: 큰 분지 + 옥문관 쪽으로 열린 통로
local function shapes(W)
	local b = W.saewoe
	return {
		{ x0 = b.minX, x1 = -1690, z0 = b.minZ, z1 = b.maxZ },
		{ x0 = -1720, x1 = b.maxX + 40, z0 = -320, z1 = 220 },
	}
end

local function context()
	local W = wm()
	local C = { W = W, rects = shapes(W), flat = {}, roads = {} }
	for _, r in ipairs(W.regions) do
		if r.kind == "frontier" or r.kind == "demon" then
			C[r.id] = r
			local frame = CFrame.lookAt(r.pos, r.pos + Vector3.new(-r.pos.X, 0, -r.pos.Z))
			if r.kind == "demon" then
				-- 총단 마당까지 평평하게 (총단은 정문이 pos, 몸채는 뒤로 60)
				table.insert(C.flat, { (frame * CFrame.new(0, 0, 60)).Position, 95, 140 })
			else
				table.insert(C.flat, { r.pos, 50, 90 })
			end
			table.insert(C.flat, { W.stationPos(r), 16, 40 })
			local route = {}
			for _, v in ipairs(r.via or {}) do
				table.insert(route, v)
			end
			table.insert(route, r.pos)
			for i = 1, #route - 1 do
				table.insert(C.roads, { route[i], route[i + 1] })
			end
		end
	end
	C.oasis = { at = Vector3.new(-1830, 0, 40), radius = 26 }
	return C
end

-- 경계(x = EDGE)의 원래 지형 높이 (이어 붙이기용)
local function edgeHeights()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { T }
	local e = {}
	for z = AREA.z0, AREA.z1, 4 do
		local r = workspace:Raycast(Vector3.new(EDGE + 6, 700, z), Vector3.new(0, -900, 0), rp)
		e[z] = r and (r.Position.Y - 2) or 0
	end
	return e
end

-- 높이(지면 2 기준)와 겉 재질
local function sample(C, edge, x, z)
	local d = math.huge
	for _, r in ipairs(C.rects) do
		d = math.min(d, rectDist(x, z, r))
	end
	local n1 = math.noise(x / 210, z / 210, 3.7)
	local n2 = math.noise(x / 70, z / 70, 9.1)
	local h, mat
	-- 분지 안: 바람결 따라 길게 늘어선 모래 언덕 + 붉은 바위 대지(메사)
	local dune = (1 - math.abs(math.noise(x / 95, z / 190, 5.3))) ^ 3
	local base = math.max(0, 16 * dune + 5 * n1 + 2 * n2 + 2)
	local n3 = math.noise(x / 230, z / 230, 21.4)
	local mesa = 34 * smooth(0.32, 0.4, n3) * (0.85 + 0.15 * n2)
	if d <= 0 then
		h = math.max(base, mesa)
	else
		-- 둘레 산줄기: 산기슭 언덕부터 천천히 솟는다
		local rise = math.min(d * 0.95, 280 + 50 * n1)
		h = math.max(base * (1 - smooth(0, 60, d)), rise * smooth(0, 90, d) + 46 * math.abs(n2) * smooth(10, 120, d) + 10 * n1 * smooth(0, 40, d))
	end
	-- 천산 주봉
	local m = C.mogyo and C.mogyo.mountain
	if m then
		local dm = math.sqrt((x - m.at.X) ^ 2 + (z - m.at.Z) ^ 2)
		if dm < m.radius then
			local t = 1 - dm / m.radius
			h = math.max(h, m.height * t ^ 1.5 * (0.9 + 0.1 * n2))
		end
	end
	-- 평평하게 지킬 곳 (총단·야영지·역참)
	local keep = 1
	for _, f in ipairs(C.flat) do
		local df = math.sqrt((x - f[1].X) ^ 2 + (z - f[1].Z) ^ 2)
		if df < f[3] then
			keep = math.min(keep, smooth(f[2], f[3], df))
		end
	end
	-- 길: 평평하게 + 흙길
	local road = math.huge
	for _, s in ipairs(C.roads) do
		road = math.min(road, segDist(x, z, s[1], s[2]))
	end
	keep = math.min(keep, smooth(8, 30, road))
	h *= keep
	if h < 22 and d <= 30 then
		mat = Mat.Sand -- 모래 바닥 (바위 대지·산비탈은 아래 surfaceMat이 고른다)
	end
	if road < 7 then
		mat = Mat.Ground
	end
	-- 오아시스 못
	local o = C.oasis
	local dO = math.sqrt((x - o.at.X) ^ 2 + (z - o.at.Z) ^ 2)
	if dO < o.radius + 14 then
		h = math.min(h, dO < o.radius and -4 or 0)
		if dO >= o.radius then
			mat = Mat.Grass
		end
	end
	-- 중원 지도와 맞닿는 곳: 원래 높이로 이어 붙인다
	if x > EDGE - 140 then
		local zz = math.clamp(math.floor(z / 4 + 0.5) * 4, AREA.z0, AREA.z1)
		local e = edge[zz] or 0
		local k = smooth(EDGE, EDGE - 140, x)
		h = e + (h - e) * k
	end
	return h, mat
end

-- 재질: 높이·비탈에 따라
local function surfaceMat(h, slope, mat)
	if mat then
		return mat
	end
	if h > 230 then
		return slope > 1.5 and Mat.Rock or Mat.Snow
	elseif slope > 1.1 then
		return Mat.Rock
	elseif h > 110 then
		return Mat.Ground
	elseif slope > 0.45 then
		return Mat.Sandstone -- 바위 대지 비탈
	end
	return h > 24 and Mat.Ground or Mat.Sand
end

-- part / parts: 지형 범위를 parts개 띠(x 방향)로 나눠 그중 part번째만 쓴다
function S.terrain(part, parts)
	part, parts = part or 1, parts or 1
	local C = context()
	local edge = edgeHeights()
	local TILE = 64
	local width = AREA.x1 - AREA.x0
	local bx0 = AREA.x0 + math.floor(width * (part - 1) / parts / TILE) * TILE
	local bx1 = part == parts and AREA.x1 or AREA.x0 + math.floor(width * part / parts / TILE) * TILE
	local tiles = 0
	for tx = bx0, bx1 - 1, TILE do
		for tz = AREA.z0, AREA.z1 - 1, TILE do
			local ex, ez = math.min(tx + TILE, bx1), math.min(tz + TILE, AREA.z1)
			local sx, sz = (ex - tx) / 4, (ez - tz) / 4
			local hm, mm = {}, {}
			for ix = 0, sx + 1 do
				hm[ix], mm[ix] = {}, {}
				for iz = 0, sz + 1 do
					hm[ix][iz], mm[ix][iz] = sample(C, edge, tx + (ix - 0.5) * 4, tz + (iz - 0.5) * 4)
				end
			end
			local sy = (TOP + 16) / 4
			local mats, occ = {}, {}
			for ix = 1, sx do
				mats[ix], occ[ix] = {}, {}
				for iy = 1, sy do
					mats[ix][iy], occ[ix][iy] = {}, {}
				end
				for iz = 1, sz do
					local h = hm[ix][iz]
					local slope = math.max(math.abs(hm[ix + 1][iz] - hm[ix - 1][iz]), math.abs(hm[ix][iz + 1] - hm[ix][iz - 1])) / 8
					local top = surfaceMat(h, slope, mm[ix][iz])
					local surf = 2 + h
					for iy = 1, sy do
						local yb = -16 + (iy - 1) * 4
						local o = math.clamp((surf - yb) / 4, 0, 1)
						occ[ix][iy][iz] = o
						if o > 0 then
							mats[ix][iy][iz] = (surf - yb > 10) and Mat.Rock or top
						else
							mats[ix][iy][iz] = Mat.Air
						end
					end
				end
			end
			T:WriteVoxels(Region3.new(Vector3.new(tx, -16, tz), Vector3.new(ex, TOP, ez)), 4, mats, occ)
			tiles += 1
			task.wait()
		end
	end
	return string.format("terrain %d/%d: x %d..%d, tiles %d", part, parts, bx0, bx1, tiles)
end

---------------------------------------------------------------- 건물 도우미
local function folder()
	local w = workspace:FindFirstChild("World")
	local f = w:FindFirstChild("Saewoe") or Instance.new("Folder")
	f.Name = "Saewoe"
	f.Parent = w
	return f
end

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
	p.Parent = parent
	return p
end

local function groundY(x, z)
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { T }
	local r = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), rp)
	return r and r.Position.Y or 2
end

local function roof(parent, cf, w, d, h, color, mat)
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(w, h, d / 2), cf * CFrame.new(0, h / 2, s * d / 4) * CFrame.Angles(0, s == 1 and math.pi or 0, 0), color, mat or Mat.Slate, "Roof", "wedge")
	end
	P(parent, Vector3.new(w + 0.8, 0.9, 0.9), cf * CFrame.new(0, h + 0.2, 0), color, mat or Mat.Slate, "Ridge")
	-- 처마 끝이 들린 모서리
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(parent, Vector3.new(1.4, 0.6, 2.4), cf * CFrame.new(sx * (w / 2 + 0.2), 0.5, sz * (d / 2 - 0.4)) * CFrame.Angles(math.rad(sz * 20), 0, 0), color, mat or Mat.Slate, "EaveTip")
		end
	end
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
	t.TextColor3 = fg or Color3.fromRGB(240, 210, 120)
	t.Parent = g
	return p
end

local function nameTag(part, text, sub, offsetY)
	local g = Instance.new("BillboardGui")
	g.Name = "RegionLabel"
	g.Size = UDim2.new(0, 240, 0, 56)
	g.StudsOffset = Vector3.new(0, offsetY or 0, 0)
	g.MaxDistance = 300
	g.Parent = part -- StreamingEnabled: 따라갈 파트에 붙여야 원점에 뜨지 않는다
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.6, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(255, 240, 220)
	t.TextStrokeColor3 = Color3.fromRGB(50, 16, 16)
	t.TextStrokeTransparency = 0
	t.Parent = g
	local s = t:Clone()
	s.Size = UDim2.new(1, 0, 0.4, 0)
	s.Position = UDim2.new(0, 0, 0.6, 0)
	s.Text = sub or ""
	s.TextColor3 = Color3.fromRGB(255, 200, 140)
	s.Parent = g
end

local function lantern(parent, cf, color)
	local l = P(parent, Vector3.new(1.6, 2, 1.6), cf, color or Color3.fromRGB(200, 40, 34), Mat.Neon, "Lantern", "ball")
	l.Transparency = 0.1
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 120, 80)
	light.Range = 14
	light.Brightness = 1.2
	light.Shadows = false
	light.Parent = l
	P(parent, Vector3.new(0.3, 1.4, 0.3), cf * CFrame.new(0, 1.6, 0), Color3.fromRGB(30, 24, 20), Mat.Metal, "LanternHook")
	return l
end

local function torch(parent, cf, flame)
	P(parent, Vector3.new(1.2, 7, 1.2), cf * CFrame.new(0, 3.5, 0), Color3.fromRGB(40, 32, 30), Mat.Basalt, "TorchPost")
	local bowl = P(parent, Vector3.new(2.6, 1.2, 2.6), cf * CFrame.new(0, 7.4, 0), Color3.fromRGB(60, 50, 40), Mat.Metal, "TorchBowl", "cyl")
	bowl.CFrame = cf * CFrame.new(0, 7.4, 0) * CFrame.Angles(0, 0, math.rad(90))
	local f = Instance.new("Fire")
	f.Color = flame or Color3.fromRGB(255, 110, 50)
	f.SecondaryColor = Color3.fromRGB(120, 20, 20)
	f.Size = 5
	f.Heat = 9
	f.Parent = bowl
	local l = Instance.new("PointLight")
	l.Color = flame or Color3.fromRGB(255, 120, 60)
	l.Range = 20
	l.Brightness = 1.4
	l.Shadows = false
	l.Parent = bowl
end

local function flag(parent, cf, color, h)
	h = h or 14
	P(parent, Vector3.new(0.5, h, 0.5), cf * CFrame.new(0, h / 2, 0), Color3.fromRGB(40, 30, 26), Mat.Wood, "FlagPole")
	P(parent, Vector3.new(0.15, 5, 3.4), cf * CFrame.new(0, h - 3, 1.8), color, Mat.Fabric, "Flag")
end

---------------------------------------------------------------- 오아시스
function S.oasis()
	local C = context()
	local o = C.oasis
	-- 못: 공기 → 물 순서 (물은 흙을 덮어쓰지 못한다)
	T:FillCylinder(CFrame.new(o.at.X, -1.5, o.at.Z), 5, o.radius, Mat.Air)
	T:FillCylinder(CFrame.new(o.at.X, -1.5, o.at.Z), 5, o.radius, Mat.Water)
	local f = folder()
	local m = f:FindFirstChild("오아시스")
	if m then
		m:Destroy()
	end
	m = Instance.new("Model")
	m.Name = "오아시스"
	m.Parent = f
	-- 대추야자: 휜 줄기 + 늘어진 잎
	local rnd = Random.new(11)
	for i = 1, 9 do
		local a = i / 9 * math.pi * 2 + rnd:NextNumber(-0.2, 0.2)
		local r = o.radius + rnd:NextNumber(3, 10)
		local x, z = o.at.X + math.cos(a) * r, o.at.Z + math.sin(a) * r
		local y = groundY(x, z)
		local lean = CFrame.Angles(math.rad(rnd:NextNumber(-12, 12)), a, math.rad(rnd:NextNumber(4, 14)))
		local base = CFrame.new(x, y, z) * lean
		local hgt = rnd:NextNumber(14, 20)
		local segs = 5
		local cur = base
		for s = 1, segs do
			local seg = P(m, Vector3.new(1.3 - s * 0.1, hgt / segs + 0.2, 1.3 - s * 0.1), cur * CFrame.new(0, hgt / segs / 2, 0), s % 2 == 0 and Color3.fromRGB(120, 92, 60) or Color3.fromRGB(104, 80, 52), Mat.Wood, "PalmTrunk")
			cur = cur * CFrame.new(0, hgt / segs, 0) * CFrame.Angles(0, 0, math.rad(3))
			seg.CastShadow = true
		end
		for k = 1, 7 do
			local leaf = cur * CFrame.Angles(0, k / 7 * math.pi * 2, 0) * CFrame.Angles(math.rad(-28), 0, 0) * CFrame.new(0, 0, -3.6)
			P(m, Vector3.new(1.6, 0.2, 7.4), leaf, Color3.fromRGB(70, 120, 50), Mat.Grass, "PalmLeaf")
		end
		P(m, Vector3.new(1.4, 1.4, 1.4), cur * CFrame.new(0, -0.6, 0), Color3.fromRGB(140, 80, 40), Mat.SmoothPlastic, "Dates", "ball")
	end
	-- 갈대
	for i = 1, 26 do
		local a = rnd:NextNumber(0, math.pi * 2)
		local r = o.radius + rnd:NextNumber(-1, 3)
		local x, z = o.at.X + math.cos(a) * r, o.at.Z + math.sin(a) * r
		P(m, Vector3.new(0.2, rnd:NextNumber(3, 5), 0.2), CFrame.new(x, groundY(x, z) + 1.6, z) * CFrame.Angles(math.rad(rnd:NextNumber(-10, 10)), 0, math.rad(rnd:NextNumber(-10, 10))), Color3.fromRGB(130, 140, 70), Mat.Grass, "Reed")
	end
	return "oasis ok"
end

---------------------------------------------------------------- 서역 야영지 (대상 천막)
function S.outpost()
	local C = context()
	local r = C.xiyu
	local f = folder()
	local old = f:FindFirstChild("서역 야영지")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "서역 야영지"
	m.Parent = f
	local y = groundY(r.pos.X, r.pos.Z)
	local frame = CFrame.lookAt(Vector3.new(r.pos.X, y, r.pos.Z), Vector3.new(0, y, 0))
	local function at(x, yy, z)
		return frame * CFrame.new(x, yy, z)
	end
	local CLOTH = { Color3.fromRGB(196, 70, 50), Color3.fromRGB(220, 190, 130), Color3.fromRGB(60, 90, 140), Color3.fromRGB(200, 150, 70) }
	local tents = { { -22, 6 }, { 20, 10 }, { -8, 30 }, { 18, 34 }, { -30, 26 } }
	for i, t in ipairs(tents) do
		local c = at(t[1], 0, t[2]) * CFrame.Angles(0, math.rad(i * 37), 0)
		local col = CLOTH[(i - 1) % #CLOTH + 1]
		-- 둥근 천막(게르): 원통 벽 + 원뿔 지붕(쐐기 8장)
		local wall = P(m, Vector3.new(6, 14, 14), c * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(226, 214, 186), Mat.Fabric, "YurtWall", "cyl")
		wall.CastShadow = true
		for k = 1, 8 do
			local ang = k / 8 * math.pi * 2
			P(m, Vector3.new(5.6, 3.6, 7), c * CFrame.Angles(0, ang, 0) * CFrame.new(0, 7.8, -3.5), col, Mat.Fabric, "YurtRoof", "wedge")
		end
		P(m, Vector3.new(1.6, 1, 1.6), c * CFrame.new(0, 9.8, 0), Color3.fromRGB(90, 60, 40), Mat.Wood, "YurtCrown", "cyl").CFrame = c * CFrame.new(0, 9.8, 0) * CFrame.Angles(0, 0, math.rad(90))
		P(m, Vector3.new(3, 4.4, 0.4), c * CFrame.new(0, 2.2, -7), Color3.fromRGB(120, 40, 30), Mat.Fabric, "YurtDoor")
	end
	-- 모닥불
	local fireBase = P(m, Vector3.new(4, 0.6, 4), at(0, 0.3, 18), Color3.fromRGB(60, 50, 44), Mat.Slate, "FirePit", "cyl")
	fireBase.CFrame = at(0, 0.3, 18) * CFrame.Angles(0, 0, math.rad(90))
	for k = 1, 4 do
		P(m, Vector3.new(0.6, 0.6, 3.4), at(0, 0.8, 18) * CFrame.Angles(0, k * math.pi / 4, math.rad(12)), Color3.fromRGB(90, 60, 40), Mat.Wood, "Log")
	end
	local fire = Instance.new("Fire")
	fire.Size = 4
	fire.Heat = 7
	fire.Parent = fireBase
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 150, 80)
	l.Range = 22
	l.Brightness = 1.6
	l.Parent = fireBase
	-- 짐 상자·항아리·수레
	for i = 1, 6 do
		P(m, Vector3.new(2.4, 2, 2.4), at(-10 + i * 3.4, 1, 44) * CFrame.Angles(0, math.rad(i * 23), 0), Color3.fromRGB(130, 96, 60), Mat.WoodPlanks, "Crate")
		P(m, Vector3.new(1.8, 2.4, 1.8), at(-14 + i * 4, 1.2, -6), Color3.fromRGB(150, 90, 60), Mat.Slate, "Jar", "ball")
	end
	local cart = at(30, 0, 22) * CFrame.Angles(0, math.rad(20), 0)
	P(m, Vector3.new(6, 0.8, 10), cart * CFrame.new(0, 2.6, 0), Color3.fromRGB(110, 80, 50), Mat.WoodPlanks, "CartBed")
	for _, sx in ipairs({ -3.4, 3.4 }) do
		P(m, Vector3.new(0.6, 4.6, 4.6), cart * CFrame.new(sx, 2.3, 0), Color3.fromRGB(80, 56, 36), Mat.Wood, "Wheel", "cyl")
	end
	P(m, Vector3.new(4, 2, 6), cart * CFrame.new(0, 4, 0), Color3.fromRGB(210, 190, 140), Mat.Fabric, "Cargo")
	-- 낙타 (단순한 형체)
	for i, pos in ipairs({ { 36, 2 }, { 40, 10 } }) do
		local c = at(pos[1], 0, pos[2]) * CFrame.Angles(0, math.rad(80 + i * 15), 0)
		local col = Color3.fromRGB(196, 156, 100)
		P(m, Vector3.new(3, 3, 6.5), c * CFrame.new(0, 6, 0), col, Mat.Fabric, "CamelBody", "ball")
		P(m, Vector3.new(2.4, 2.2, 2.4), c * CFrame.new(0, 7.8, -1.2), col, Mat.Fabric, "Hump", "ball")
		P(m, Vector3.new(2.2, 2, 2.2), c * CFrame.new(0, 7.6, 1.6), col, Mat.Fabric, "Hump", "ball")
		P(m, Vector3.new(1, 4.6, 1), c * CFrame.new(0, 8, -4) * CFrame.Angles(math.rad(-25), 0, 0), col, Mat.Fabric, "Neck")
		P(m, Vector3.new(1.3, 1.2, 2.4), c * CFrame.new(0, 10.2, -5.2), col, Mat.Fabric, "Head")
		for _, lx in ipairs({ -1, 1 }) do
			for _, lz in ipairs({ -2.2, 2.2 }) do
				P(m, Vector3.new(0.6, 5, 0.6), c * CFrame.new(lx, 2.5, lz), col, Mat.Fabric, "Leg")
			end
		end
	end
	-- 이름표 + 깃발
	local post = P(m, Vector3.new(0.8, 10, 0.8), at(0, 5, -14), Color3.fromRGB(60, 40, 30), Mat.Wood, "SignPost")
	sign(m, at(0, 8.4, -14.5), Vector3.new(5, 2.4, 0.3), "西域", Color3.fromRGB(150, 40, 30))
	nameTag(post, "서역 사막", "새외 · Lv.20~26", 9)
	flag(m, at(-12, 0, -10), Color3.fromRGB(200, 160, 60), 16)
	flag(m, at(12, 0, -10), Color3.fromRGB(190, 60, 40), 16)
	return "outpost ok"
end

---------------------------------------------------------------- 천마신교 총단
function S.mogyo()
	local C = context()
	local r = C.mogyo
	local f = folder()
	local old = f:FindFirstChild("천마신교 총단")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "천마신교 총단"
	m.Parent = f
	local y = groundY(r.pos.X, r.pos.Z)
	-- 정문이 낙양(동쪽)을 본다: 앞(-Z) = 바깥, 뒤(+Z) = 안쪽
	local frame = CFrame.lookAt(Vector3.new(r.pos.X, y, r.pos.Z), Vector3.new(0, y, 0))
	local function at(x, yy, z)
		return frame * CFrame.new(x, yy, z)
	end
	local BLACK = Color3.fromRGB(28, 24, 28)
	local STONE = Color3.fromRGB(52, 46, 50)
	local RED = Color3.fromRGB(150, 22, 28)
	local GOLD = Color3.fromRGB(200, 160, 60)
	local W, D = 140, 116 -- 담장 안 너비·깊이
	local cz = 60 -- 마당 중심
	-- 마당 바닥 (검은 돌)
	P(m, Vector3.new(W, 1, D), at(0, 0.4, cz), Color3.fromRGB(46, 42, 46), Mat.Slate, "Courtyard")
	-- 담장 (정문 자리는 비운다)
	local wallH = 14
	local function wall(len, cf)
		P(m, Vector3.new(len, wallH, 3), cf * CFrame.new(0, wallH / 2, 0), STONE, Mat.Basalt, "Wall")
		P(m, Vector3.new(len + 1, 1, 4.6), cf * CFrame.new(0, wallH + 0.5, 0), RED, Mat.Slate, "WallCap")
		-- 성가퀴
		for i = -len / 2 + 2, len / 2 - 2, 5 do
			P(m, Vector3.new(2.4, 2, 3), cf * CFrame.new(i, wallH + 2, 0), STONE, Mat.Basalt, "Merlon")
		end
	end
	local gateW = 18
	local side = (W - gateW) / 2
	wall(side, at(-(gateW / 2 + side / 2), 0, cz - D / 2))
	wall(side, at(gateW / 2 + side / 2, 0, cz - D / 2))
	wall(W, at(0, 0, cz + D / 2))
	wall(D, at(-W / 2, 0, cz) * CFrame.Angles(0, math.rad(90), 0))
	wall(D, at(W / 2, 0, cz) * CFrame.Angles(0, math.rad(90), 0))
	-- 모서리 망루
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local c = at(sx * W / 2, 0, cz + sz * D / 2)
			P(m, Vector3.new(9, 22, 9), c * CFrame.new(0, 11, 0), STONE, Mat.Basalt, "Tower")
			roof(m, c * CFrame.new(0, 22, 0), 12, 12, 4, BLACK)
			lantern(m, c * CFrame.new(sx * -5, 18, sz * -5))
		end
	end
	-- 정문 누각
	local g = at(0, 0, cz - D / 2)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(4, 20, 5), g * CFrame.new(sx * (gateW / 2 + 1), 10, 0), BLACK, Mat.Basalt, "GatePillar")
		P(m, Vector3.new(5, 3, 6), g * CFrame.new(sx * (gateW / 2 + 1), 1.5, 0), STONE, Mat.Basalt, "GateBase")
		lantern(m, g * CFrame.new(sx * (gateW / 2 + 1), 15, -3.6))
		torch(m, g * CFrame.new(sx * (gateW / 2 + 7), 0, -10), Color3.fromRGB(200, 60, 255))
	end
	P(m, Vector3.new(gateW + 8, 3, 6), g * CFrame.new(0, 21.5, 0), RED, Mat.Wood, "GateBeam")
	P(m, Vector3.new(gateW + 6, 6, 8), g * CFrame.new(0, 26, 0), BLACK, Mat.Wood, "GateHouse")
	roof(m, g * CFrame.new(0, 29, 0), gateW + 14, 12, 5, BLACK)
	sign(m, g * CFrame.new(0, 21.5, -3.2), Vector3.new(14, 3.4, 0.3), "天魔神敎", BLACK, Color3.fromRGB(220, 40, 40))
	nameTag(P(m, Vector3.new(1, 1, 1), g * CFrame.new(0, 34, 0), BLACK, Mat.Basalt, "LabelAnchor"), "천마신교 총단", "새외 · Lv.24~30", 4)
	m.LabelAnchor.Transparency = 1
	m.LabelAnchor.CanCollide = false
	-- 길 양옆 붉은 깃발
	for i = 1, 4 do
		for _, sx in ipairs({ -1, 1 }) do
			flag(m, g * CFrame.new(sx * 14, 0, -14 - i * 10), i % 2 == 0 and RED or BLACK, 18)
		end
	end
	-- 대전 (천마전): 3단 기단 + 검은 기둥 + 붉은 벽 + 겹지붕
	local hall = at(0, 0, cz + 22)
	for k = 0, 2 do
		P(m, Vector3.new(62 - k * 6, 2, 40 - k * 4), hall * CFrame.new(0, 1 + k * 2, 0), STONE, Mat.Basalt, "Platform")
	end
	for k = 0, 4 do
		P(m, Vector3.new(14, 1, 2.4), hall * CFrame.new(0, 0.5 + k * 1.2, -22 - k * 0 + k * 1.6 - 6), STONE, Mat.Slate, "Stair")
	end
	local base = hall * CFrame.new(0, 6, 0)
	P(m, Vector3.new(44, 16, 26), base * CFrame.new(0, 8, 2), Color3.fromRGB(110, 20, 24), Mat.Wood, "HallBody")
	for i = -2, 2 do
		P(m, Vector3.new(2.2, 17, 2.2), base * CFrame.new(i * 10, 8.5, -12), BLACK, Mat.Wood, "HallPillar", "cyl").CFrame = base * CFrame.new(i * 10, 8.5, -12) * CFrame.Angles(0, 0, math.rad(90))
		P(m, Vector3.new(2.8, 1, 2.8), base * CFrame.new(i * 10, 17.2, -12), GOLD, Mat.Metal, "PillarCap")
	end
	P(m, Vector3.new(10, 12, 0.6), base * CFrame.new(0, 6, -11), Color3.fromRGB(50, 14, 18), Mat.Wood, "HallDoor")
	roof(m, base * CFrame.new(0, 17, 2), 52, 34, 7, BLACK)
	P(m, Vector3.new(34, 4, 22), base * CFrame.new(0, 26, 2), Color3.fromRGB(110, 20, 24), Mat.Wood, "UpperBody")
	roof(m, base * CFrame.new(0, 28, 2), 40, 26, 6, BLACK)
	sign(m, base * CFrame.new(0, 19.5, -12.4), Vector3.new(12, 3, 0.3), "天魔殿", BLACK, GOLD)
	for _, sx in ipairs({ -1, 1 }) do
		lantern(m, base * CFrame.new(sx * 16, 14, -13.5))
		lantern(m, base * CFrame.new(sx * 6, 14, -13.5))
	end
	-- 천마상: 마당 가운데 제단 + 거대한 검은 석상 + 보랏빛 마염
	local altar = at(0, 0, cz - 14)
	P(m, Vector3.new(16, 2, 16), altar * CFrame.new(0, 1, 0), STONE, Mat.Basalt, "AltarBase")
	P(m, Vector3.new(11, 3, 11), altar * CFrame.new(0, 3.5, 0), BLACK, Mat.Basalt, "AltarTop")
	local statue = altar * CFrame.new(0, 5, 0)
	P(m, Vector3.new(5, 7, 3.4), statue * CFrame.new(0, 7, 0), BLACK, Mat.Basalt, "StatueTorso")
	P(m, Vector3.new(6, 6, 4), statue * CFrame.new(0, 2.4, 0), BLACK, Mat.Basalt, "StatueLegs")
	P(m, Vector3.new(3, 3.2, 3), statue * CFrame.new(0, 12.4, 0), BLACK, Mat.Basalt, "StatueHead")
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1.6, 6.4, 1.6), statue * CFrame.new(sx * 3.4, 8, -0.6) * CFrame.Angles(math.rad(-20), 0, math.rad(sx * 10)), BLACK, Mat.Basalt, "StatueArm")
		P(m, Vector3.new(0.4, 0.4, 0.4), statue * CFrame.new(sx * 0.7, 12.8, -1.5), Color3.fromRGB(220, 40, 255), Mat.Neon, "StatueEye")
	end
	P(m, Vector3.new(2, 2.6, 1.2), statue * CFrame.new(0, 14.2, 0), BLACK, Mat.Basalt, "StatueCrown")
	local flame = P(m, Vector3.new(2, 2, 2), statue * CFrame.new(0, 16.4, 0), Color3.fromRGB(180, 60, 255), Mat.Neon, "DemonFlame", "ball")
	flame.Transparency = 0.3
	local fire = Instance.new("Fire")
	fire.Color = Color3.fromRGB(170, 60, 255)
	fire.SecondaryColor = Color3.fromRGB(60, 0, 80)
	fire.Size = 7
	fire.Heat = 12
	fire.Parent = flame
	local pl = Instance.new("PointLight")
	pl.Color = Color3.fromRGB(190, 70, 255)
	pl.Range = 40
	pl.Brightness = 2
	pl.Parent = flame
	-- 마당 둘레 화로
	for _, sx in ipairs({ -1, 1 }) do
		for k = 0, 2 do
			torch(m, at(sx * 40, 0.9, cz - 40 + k * 26), k == 1 and Color3.fromRGB(190, 70, 255) or nil)
		end
	end
	-- 무기대·수련 말뚝
	for i = 0, 4 do
		local c = at(-58 + i * 4, 0.9, cz + 40)
		P(m, Vector3.new(0.8, 5, 0.8), c * CFrame.new(0, 2.5, 0), Color3.fromRGB(60, 40, 30), Mat.Wood, "Dummy")
		P(m, Vector3.new(3, 0.8, 0.8), c * CFrame.new(0, 3.6, 0), Color3.fromRGB(60, 40, 30), Mat.Wood, "DummyArm")
	end
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Size.Magnitude > 12 then
			p.CastShadow = true
		end
	end
	return "mogyo ok: " .. #m:GetDescendants()
end

---------------------------------------------------------------- 마무리
function S.finish()
	local WB = require(game.ServerStorage._WorldBuilder:Clone())
	local only = { xiyu = true, mogyo = true }
	local a = WB.stations(only)
	local b = WB.spawns(only)
	local c = WB.bounds()
	return table.concat({ a, b, c }, " / ")
end

return S
