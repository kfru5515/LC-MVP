-- 개발용: 새외(塞外) 지역 생성 — 옥문관 서쪽 분지, 서역 사막, 천산, 천마신교 총단 (Studio 편집 모드에서 실행)
-- WorldMap.saewoe(분지), WorldMap.regions 의 xiyu / mogyo 를 따른다.
--   local S = require(game.ServerStorage._Saewoe)
--   S.terrain(1, 4) ... S.terrain(4, 4)  -- 지형 (오래 걸려서 4번에 나눠 실행)
--   S.oasis()  S.outpost()  S.mogyo()      -- 오아시스, 서역 야영지, 마교 총단
--   S.road()                                -- 마교 가는 길 (표석·혈등·버려진 대상·천마관 검문소·혈제단)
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

-- 흑사곡(黑沙谷, 2026-12-29 확장): 분지 남쪽 산줄기를 협곡으로 뚫고 그 너머에 둘째 분지
--   rects: 남쪽 분지 + 협곡 (분지 남쪽 끝 z 260과 겹쳐 이어진다)
--   fort / temple / den: 흑사채·마불사 폐허·혈랑곡 자리 (WorldMap heuksa 사냥터와 맞춘다)
--   box: S.southTerrain이 다시 쓰는 범위 (남쪽 분지가 둘레 산 높이에 영향을 주는 거리 약 300까지)
S.SOUTH = {
	rects = {
		{ x0 = -2400, x1 = -1780, z0 = 390, z1 = 700 },
		{ x0 = -1965, x1 = -1845, z0 = 215, z1 = 410 }, -- 협곡: 사막 쪽 바위 대지(x -2080~-1940)를 비켜 동쪽 낮은 골로
	},
	fort = Vector3.new(-2110, 0, 625),
	temple = Vector3.new(-2305, 0, 480),
	den = Vector3.new(-1875, 0, 525),
	gate = Vector3.new(-1905, 0, 238),
	-- 길: 협곡 입구 → 분지 안 꺾이는 곳 → 흑사채 북문 (WorldMap heuksa.pos는 협곡 안 도착 자리라 따로 둔다)
	route = { Vector3.new(-1905, 0, 225), Vector3.new(-1960, 0, 455), Vector3.new(-2110, 0, 590) },
	box = { x0 = -2720, x1 = -1500, z0 = 120, z1 = 1000 },
}

-- 첫 시도(협곡을 바위 대지 한가운데로 냈던 것). S.southTerrain(1, 1, S.SOUTH_V1)로 그때 깎은 자리까지 다시 쓴다
S.SOUTH_V1 = {
	rects = { { x0 = -2400, x1 = -1780, z0 = 390, z1 = 700 }, { x0 = -2015, x1 = -1895, z0 = 215, z1 = 410 } },
	fort = Vector3.new(-2110, 0, 625),
	temple = Vector3.new(-2305, 0, 480),
	route = { Vector3.new(-1950, 0, 250), Vector3.new(-1985, 0, 455), Vector3.new(-2110, 0, 590) },
}

-- 분지 모양: 큰 분지 + 옥문관 쪽으로 열린 통로 (+ 흑사곡, noSouth면 빼고)
local function shapes(W, noSouth, south)
	local b = W.saewoe
	local t = {
		{ x0 = b.minX, x1 = -1690, z0 = b.minZ, z1 = b.maxZ },
		{ x0 = -1720, x1 = b.maxX + 40, z0 = -320, z1 = 220 },
	}
	if not noSouth then
		for _, r in ipairs((south or S.SOUTH).rects) do
			table.insert(t, r)
		end
	end
	return t
end

-- south: 흑사곡 설정 (없으면 S.SOUTH). 예전 설정으로 쓴 지형을 되돌릴 때 쓴다
local function context(noSouth, south)
	local W = wm()
	south = south or S.SOUTH
	local C = { W = W, rects = shapes(W, noSouth, south), flat = {}, roads = {} }
	for _, r in ipairs(W.regions) do
		if r.id == "heuksa" then
			-- 흑사곡: 요새·사원 마당과 역참 자리를 평평하게, 길은 협곡 입구부터만 (사막 안 모래 언덕은 그대로 둔다)
			if not noSouth then
				C[r.id] = r
				table.insert(C.flat, { south.fort, 52, 96 })
				table.insert(C.flat, { south.temple, 26, 58 })
				table.insert(C.flat, { W.stationPos(r), 16, 40 })
				local route = south.route or { r.via[#r.via - 1], r.via[#r.via], r.pos }
				for i = 1, #route - 1 do
					table.insert(C.roads, { route[i], route[i + 1] })
				end
			end
		elseif r.kind == "frontier" or r.kind == "demon" then
			C[r.id] = r
			local frame = CFrame.lookAt(r.pos, r.pos + Vector3.new(-r.pos.X, 0, -r.pos.Z))
			if r.id == "mogyo" then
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

-- 흑사곡 지형 (2026-12-29): S.SOUTH.box 안에서 흑사곡이 생겨 높이·재질이 달라지는 칸만 다시 쓴다.
--   흑사곡이 없을 때(noSouth)와 있을 때를 둘 다 계산해 달라진 기둥만 바꾸고, 나머지는 지금 지형(손질한 것 포함)을 그대로 둔다.
--   part / parts: 상자를 x 방향 띠로 나눠 일부만 (오래 걸리면)
--   prev: 전에 이 함수로 지형을 쓸 때의 흑사곡 설정 (자리를 옮겼으면). 그때 바뀐 칸도 다시 쓴다
function S.southTerrain(part, parts, prev)
	part, parts = part or 1, parts or 1
	local C0, C1 = context(true), context(false)
	local CP = prev and context(false, prev)
	local edge = edgeHeights()
	local B = S.SOUTH.box
	local TILE = 64
	local width = B.x1 - B.x0
	local bx0 = B.x0 + math.floor(width * (part - 1) / parts / TILE) * TILE
	local bx1 = part == parts and B.x1 or B.x0 + math.floor(width * part / parts / TILE) * TILE
	local tiles, cols = 0, 0
	for tx = bx0, bx1 - 1, TILE do
		for tz = B.z0, B.z1 - 1, TILE do
			local ex, ez = math.min(tx + TILE, bx1), math.min(tz + TILE, B.z1)
			local sx, sz = (ex - tx) / 4, (ez - tz) / 4
			local hm, mm, dirty, any = {}, {}, {}, false
			for ix = 0, sx + 1 do
				hm[ix], mm[ix], dirty[ix] = {}, {}, {}
				for iz = 0, sz + 1 do
					local x, z = tx + (ix - 0.5) * 4, tz + (iz - 0.5) * 4
					local h1, m1 = sample(C1, edge, x, z)
					hm[ix][iz], mm[ix][iz] = h1, m1
					if ix >= 1 and ix <= sx and iz >= 1 and iz <= sz then
						local h0, m0 = sample(C0, edge, x, z)
						local hp, mp = h0, m0
						if CP then
							hp, mp = sample(CP, edge, x, z)
						end
						if math.abs(h1 - h0) > 0.25 or m1 ~= m0 or math.abs(hp - h0) > 0.25 or mp ~= m0 then
							dirty[ix][iz] = true
							any = true
						end
					end
				end
			end
			if any then
				local region = Region3.new(Vector3.new(tx, -16, tz), Vector3.new(ex, TOP, ez))
				local mats, occ = T:ReadVoxels(region, 4)
				local sy = (TOP + 16) / 4
				for ix = 1, sx do
					for iz = 1, sz do
						if dirty[ix][iz] then
							cols += 1
							local h = hm[ix][iz]
							local slope = math.max(math.abs(hm[ix + 1][iz] - hm[ix - 1][iz]), math.abs(hm[ix][iz + 1] - hm[ix][iz - 1])) / 8
							local top = surfaceMat(h, slope, mm[ix][iz])
							local surf = 2 + h
							for iy = 1, sy do
								local yb = -16 + (iy - 1) * 4
								local o = math.clamp((surf - yb) / 4, 0, 1)
								occ[ix][iy][iz] = o
								mats[ix][iy][iz] = o > 0 and ((surf - yb > 10) and Mat.Rock or top) or Mat.Air
							end
						end
					end
				end
				T:WriteVoxels(region, 4, mats, occ)
				tiles += 1
			end
			task.wait()
		end
	end
	return string.format("southTerrain %d/%d: x %d..%d, tiles %d, columns %d", part, parts, bx0, bx1, tiles, cols)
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

-- maxDist: 이 거리 밖에서는 안 보인다 (총단 둘레처럼 이름표가 몰린 곳은 짧게 해 겹치지 않게)
local function nameTag(part, text, sub, offsetY, maxDist)
	local g = Instance.new("BillboardGui")
	g.Name = "RegionLabel"
	g.Size = UDim2.new(0, 240, 0, 56)
	g.StudsOffset = Vector3.new(0, offsetY or 0, 0)
	g.MaxDistance = maxDist or 300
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
	-- 원기둥은 X가 길이: 세우면 높이 1.2·지름 2.6 접시 (예전 2.6·1.2·2.6은 기둥 위에 2.6 높이 막대가 섰다)
	local bowl = P(parent, Vector3.new(1.2, 2.6, 2.6), cf * CFrame.new(0, 7.4, 0), Color3.fromRGB(60, 50, 40), Mat.Metal, "TorchBowl", "cyl")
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
		-- 게르 한 채씩 모델로 묶어 바닥 가운데 기준 1.3배 (2026-12-29: 문이 캐릭터보다 낮았다)
		local yurt = Instance.new("Model")
		yurt.Name = "Yurt"
		yurt.WorldPivot = c
		yurt.Parent = m
		local m = yurt -- 이 게르의 파트는 게르 모델에 (반복이 끝나면 바깥 m으로 돌아간다)
		-- 둥근 천막(게르): 원통 벽 + 원뿔 지붕(쐐기 8장)
		local wall = P(m, Vector3.new(6, 14, 14), c * CFrame.new(0, 3, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(226, 214, 186), Mat.Fabric, "YurtWall", "cyl")
		wall.CastShadow = true
		for k = 1, 8 do
			local ang = k / 8 * math.pi * 2
			P(m, Vector3.new(5.6, 3.6, 7), c * CFrame.Angles(0, ang, 0) * CFrame.new(0, 7.8, -3.5), col, Mat.Fabric, "YurtRoof", "wedge")
		end
		P(m, Vector3.new(1.6, 1, 1.6), c * CFrame.new(0, 9.8, 0), Color3.fromRGB(90, 60, 40), Mat.Wood, "YurtCrown", "cyl").CFrame = c * CFrame.new(0, 9.8, 0) * CFrame.Angles(0, 0, math.rad(90))
		P(m, Vector3.new(3, 4.4, 0.4), c * CFrame.new(0, 2.2, -7), Color3.fromRGB(120, 40, 30), Mat.Fabric, "YurtDoor")
		yurt:ScaleTo(1.3)
	end
	-- 모닥불
	local fireBase = P(m, Vector3.new(0.6, 4, 4), at(0, 0.3, 18), Color3.fromRGB(60, 50, 44), Mat.Slate, "FirePit", "cyl") -- 세우면 높이 0.6·지름 4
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
	-- (낙타는 뺐다: 진마관 근처 낙타가 어색하다는 의견)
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
	-- 천마신교 총단 (최종 보스 거처): 담장 안 300×232, 정문 누각 높이 약 80, 천마전 높이 약 100
	--   앞(-Z) 정문(천마문) → 수호 석상이 늘어선 앞마당 → 원형 혈마연무장(반지름 42) → 대계단 + 거대 석상 → 천마전
	--   천마전 문(HallDoor)을 누르면 맵 밖 천마전 안(S.hall)으로 들어간다 (ServerScriptService.CheonmaHall)
	--   양옆 전각 여섯 채, 마당 곳곳에 친위대·검수·주술사 (스폰 지점 Region = "mogyo_core")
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
	local DARK = Color3.fromRGB(38, 34, 38)
	local RED = Color3.fromRGB(150, 22, 28)
	local DRED = Color3.fromRGB(96, 16, 22)
	local GOLD = Color3.fromRGB(200, 160, 60)
	local PURPLE = Color3.fromRGB(190, 70, 255)
	local W, Z1 = 300, 232 -- 담장 안 너비, 정문(z=0)에서 뒷담까지
	local ARENA_Z, ARENA_R = 115, 42

	-- 0. 땅 고르기: 담장 둘레까지 평평한 현무암 바닥
	T:FillBlock(at(0, -8, Z1 / 2), Vector3.new(W + 24, 16, Z1 + 28), Mat.Basalt)
	T:FillBlock(at(0, 70, Z1 / 2), Vector3.new(W + 24, 140, Z1 + 28), Mat.Air)

	-- 1. 바닥: 검은 판석 + 정문에서 결전장, 계단까지 붉은 길
	P(m, Vector3.new(W, 1, Z1), at(0, 0.5, Z1 / 2), Color3.fromRGB(44, 40, 44), Mat.Slate, "Courtyard")
	P(m, Vector3.new(14, 0.2, ARENA_Z - ARENA_R), at(0, 1.05, (ARENA_Z - ARENA_R) / 2), DRED, Mat.Slate, "RedPath")
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1, 0.25, ARENA_Z - ARENA_R), at(sx * 7.5, 1.1, (ARENA_Z - ARENA_R) / 2), GOLD, Mat.Metal, "PathTrim")
	end

	-- 2. 담장 (높이 28, 성가퀴·붉은 갓돌) + 망루 8개
	local wallH = 28
	local function wall(len, cf)
		P(m, Vector3.new(len, wallH + 6, 6), cf * CFrame.new(0, wallH / 2 - 3, 0), STONE, Mat.Basalt, "Wall")
		P(m, Vector3.new(len, 2, 6.4), cf * CFrame.new(0, wallH * 0.55, 0), DARK, Mat.Basalt, "WallBand")
		P(m, Vector3.new(len + 1, 1.2, 8), cf * CFrame.new(0, wallH + 0.6, 0), RED, Mat.Slate, "WallCap")
		for i = -len / 2 + 3, len / 2 - 3, 6 do
			for _, sz in ipairs({ -1, 1 }) do
				P(m, Vector3.new(3, 3, 1.6), cf * CFrame.new(i, wallH + 2.7, sz * 3.2), STONE, Mat.Basalt, "Merlon")
			end
		end
	end
	local gateW = 30
	local side = (W - gateW) / 2
	wall(side, at(-(gateW / 2 + side / 2), 0, 0))
	wall(side, at(gateW / 2 + side / 2, 0, 0))
	wall(W, at(0, 0, Z1))
	wall(Z1, at(-W / 2, 0, Z1 / 2) * CFrame.Angles(0, math.rad(90), 0))
	wall(Z1, at(W / 2, 0, Z1 / 2) * CFrame.Angles(0, math.rad(90), 0))
	local function tower(c, h)
		P(m, Vector3.new(18, h + 6, 18), c * CFrame.new(0, h / 2 - 3, 0), STONE, Mat.Basalt, "Tower")
		P(m, Vector3.new(18.6, 2, 18.6), c * CFrame.new(0, h * 0.62, 0), RED, Mat.Slate, "TowerBand")
		P(m, Vector3.new(20, 1.2, 20), c * CFrame.new(0, h + 0.6, 0), DARK, Mat.Basalt, "TowerTop")
		for _, p in ipairs({ { -7, -7 }, { 7, -7 }, { -7, 7 }, { 7, 7 } }) do
			P(m, Vector3.new(1.6, 9, 1.6), c * CFrame.new(p[1], h + 5.7, p[2]), BLACK, Mat.Wood, "TowerPost")
		end
		roof(m, c * CFrame.new(0, h + 10, 0), 24, 24, 8, BLACK)
		for _, sx in ipairs({ -1, 1 }) do
			lantern(m, c * CFrame.new(sx * 10.6, h + 7, -10.6))
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 0, Z1 / 2, Z1 }) do
			tower(at(sx * W / 2, 0, z), 40)
		end
	end
	tower(at(0, 0, Z1 + 2), 46)

	-- 3. 천마문 (정문 누각): 쌍탑 + 문루 3층
	local g = at(0, 0, 0)
	for _, sx in ipairs({ -1, 1 }) do
		local tc = g * CFrame.new(sx * (gateW / 2 + 9), 0, 0)
		P(m, Vector3.new(18, 50, 22), tc * CFrame.new(0, 22, 0), STONE, Mat.Basalt, "GateTower")
		P(m, Vector3.new(18.6, 3, 22.6), tc * CFrame.new(0, 30, 0), RED, Mat.Slate, "GateTowerBand")
		P(m, Vector3.new(19, 4, 23), tc * CFrame.new(0, 2, 0), DARK, Mat.Basalt, "GateTowerBase")
		lantern(m, tc * CFrame.new(-sx * 9.6, 24, -11.6))
		lantern(m, tc * CFrame.new(-sx * 9.6, 34, -11.6))
		torch(m, g * CFrame.new(sx * (gateW / 2 + 22), 0.9, -18), PURPLE)
		-- 활짝 열린 거대한 문짝 (안쪽으로 젖혀짐) + 금 징
		local hinge = g * CFrame.new(sx * gateW / 2, 0, 4) * CFrame.Angles(0, math.rad(sx * 70), 0)
		local door = P(m, Vector3.new(15, 34, 1.6), hinge * CFrame.new(-sx * 7.5, 17, 0), Color3.fromRGB(40, 16, 20), Mat.Wood, "GateDoor")
		for gx = -1, 1 do
			for gy2 = -2, 2 do
				P(m, Vector3.new(1, 1, 1), door.CFrame * CFrame.new(gx * 4.5, gy2 * 6, -0.9), GOLD, Mat.Metal, "DoorStud", "ball")
			end
		end
	end
	P(m, Vector3.new(gateW + 36, 10, 22), g * CFrame.new(0, 42, 0), STONE, Mat.Basalt, "GateArch")
	P(m, Vector3.new(gateW + 37, 1.6, 22.6), g * CFrame.new(0, 37.4, 0), RED, Mat.Slate, "GateArchTrim")
	sign(m, g * CFrame.new(0, 42, -11.3), Vector3.new(28, 7, 0.4), "天魔神敎", BLACK, Color3.fromRGB(230, 40, 40))
	-- 문루 1층
	local gh = g * CFrame.new(0, 47, 0)
	P(m, Vector3.new(60, 14, 18), gh * CFrame.new(0, 7, 0), RED, Mat.Wood, "GateHall")
	for i = -3, 3 do
		P(m, Vector3.new(1.8, 14, 1.8), gh * CFrame.new(i * 9.5, 7, -9.6), BLACK, Mat.Wood, "GateHallPillar")
	end
	P(m, Vector3.new(64, 1.4, 24), gh * CFrame.new(0, 0.7, 0), DARK, Mat.Basalt, "GateHallFloor")
	roof(m, gh * CFrame.new(0, 14, 0), 74, 30, 9, BLACK)
	-- 2층
	P(m, Vector3.new(40, 10, 14), gh * CFrame.new(0, 19, 0), RED, Mat.Wood, "GateHall2")
	roof(m, gh * CFrame.new(0, 24, 0), 52, 24, 8, BLACK)
	P(m, Vector3.new(1.4, 6, 1.4), gh * CFrame.new(0, 35, 0), GOLD, Mat.Metal, "GateSpire")
	local orb = P(m, Vector3.new(2.6, 2.6, 2.6), gh * CFrame.new(0, 38.6, 0), Color3.fromRGB(255, 40, 40), Mat.Neon, "GateOrb", "ball")
	local ol = Instance.new("PointLight")
	ol.Color, ol.Range, ol.Brightness, ol.Shadows = Color3.fromRGB(255, 60, 60), 30, 2, false
	ol.Parent = orb
	for i = -2, 2 do
		lantern(m, gh * CFrame.new(i * 12, 12.5, -10.6))
	end
	local anchor = P(m, Vector3.new(1, 1, 1), g * CFrame.new(0, 92, 0), BLACK, Mat.Basalt, "LabelAnchor")
	anchor.Transparency = 1
	anchor.CanCollide = false
	nameTag(anchor, "천마신교 총단", "새외 · Lv.24~30", 0)
	-- 정문 밖 길: 붉은 깃발 행렬
	for i = 1, 4 do
		for _, sx in ipairs({ -1, 1 }) do
			flag(m, g * CFrame.new(sx * 20, 0, -18 - i * 12), i % 2 == 0 and RED or BLACK, 22)
		end
	end

	-- 4. 수호 석상: 앞마당 길 양옆 (높이 약 20, 장도를 짚고 선 마교 장수)
	local function guardian(c, scale)
		local k = scale or 1
		P(m, Vector3.new(9 * k, 3 * k, 9 * k), c * CFrame.new(0, 1.5 * k, 0), DARK, Mat.Basalt, "StatuePedestal")
		P(m, Vector3.new(9.6 * k, 0.8 * k, 9.6 * k), c * CFrame.new(0, 3.2 * k, 0), RED, Mat.Slate, "StatuePedestalTrim")
		local s = c * CFrame.new(0, 3.6 * k, 0)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(2.2 * k, 7 * k, 2.6 * k), s * CFrame.new(sx * 1.5 * k, 3.5 * k, 0), BLACK, Mat.Basalt, "StatueLeg")
		end
		P(m, Vector3.new(6 * k, 4 * k, 3.6 * k), s * CFrame.new(0, 6.5 * k, 0.2 * k), BLACK, Mat.Basalt, "StatueSkirt")
		P(m, Vector3.new(6.4 * k, 6.5 * k, 3.8 * k), s * CFrame.new(0, 10.8 * k, 0), BLACK, Mat.Basalt, "StatueTorso")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(3.4 * k, 2 * k, 4.2 * k), s * CFrame.new(sx * 3.8 * k, 13.6 * k, 0), DARK, Mat.Basalt, "StatuePauldron")
			P(m, Vector3.new(2 * k, 6 * k, 2 * k), s * CFrame.new(sx * 3.9 * k, 10.4 * k, -1.2 * k) * CFrame.Angles(math.rad(-25), 0, 0), BLACK, Mat.Basalt, "StatueArm")
		end
		P(m, Vector3.new(3.2 * k, 3.4 * k, 3.2 * k), s * CFrame.new(0, 15.8 * k, 0), BLACK, Mat.Basalt, "StatueHead")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.6 * k, 0.4 * k, 0.3 * k), s * CFrame.new(sx * 0.7 * k, 16 * k, -1.65 * k), Color3.fromRGB(255, 40, 40), Mat.Neon, "StatueEye")
			P(m, Vector3.new(0.8 * k, 3 * k, 0.8 * k), s * CFrame.new(sx * 1.4 * k, 18.4 * k, 0) * CFrame.Angles(0, 0, math.rad(sx * -22)), DARK, Mat.Basalt, "StatueHorn")
		end
		-- 두 손으로 짚은 장도 (칼끝이 받침에 닿는다)
		P(m, Vector3.new(0.6 * k, 11 * k, 2.2 * k), s * CFrame.new(0, 3.5 * k, -3.6 * k), Color3.fromRGB(90, 90, 100), Mat.Metal, "StatueBlade")
		P(m, Vector3.new(4.4 * k, 0.8 * k, 1.4 * k), s * CFrame.new(0, 9.3 * k, -3.6 * k), GOLD, Mat.Metal, "StatueGuard")
		P(m, Vector3.new(0.9 * k, 3 * k, 0.9 * k), s * CFrame.new(0, 11 * k, -3.6 * k), Color3.fromRGB(40, 20, 20), Mat.Wood, "StatueHilt")
	end
	for _, z in ipairs({ 22, 46 }) do
		for _, sx in ipairs({ -1, 1 }) do
			guardian(at(sx * 18, 1, z) * CFrame.Angles(0, math.rad(sx * -90), 0), 1)
		end
	end
	-- 담장 안쪽을 따라 세운 긴 깃발
	for z = 24, 184, 32 do
		for _, sx in ipairs({ -1, 1 }) do
			local c = at(sx * (W / 2 - 8), 1, z)
			P(m, Vector3.new(0.8, 32, 0.8), c * CFrame.new(0, 16, 0), Color3.fromRGB(40, 30, 26), Mat.Wood, "BannerPole")
			P(m, Vector3.new(7, 0.6, 0.6), c * CFrame.new(-sx * 3, 31, 0), Color3.fromRGB(40, 30, 26), Mat.Wood, "BannerBar")
			P(m, Vector3.new(6, 18, 0.2), c * CFrame.new(-sx * 3, 21.6, 0), (z / 32) % 2 < 1 and RED or BLACK, Mat.Fabric, "Banner")
		end
	end

	-- 5. 결전장: 천마가 기다리는 원형 단 (반지름 42) + 둘레 기둥 8개 (꼭대기 보랏빛 마염)
	local ac = at(0, 0, ARENA_Z)
	local function disc(rad, h, color, mat, name)
		local p = P(m, Vector3.new(h, rad * 2, rad * 2), ac * CFrame.new(0, 1 + h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, "cyl")
		return p
	end
	disc(ARENA_R, 0.6, DRED, Mat.Slate, "ArenaRim")
	disc(ARENA_R - 2, 0.7, Color3.fromRGB(34, 30, 34), Mat.Slate, "ArenaFloor")
	disc(ARENA_R * 0.62, 0.74, DRED, Mat.Slate, "ArenaRing")
	disc(ARENA_R * 0.62 - 1.2, 0.78, Color3.fromRGB(30, 26, 30), Mat.Slate, "ArenaInner")
	disc(7, 0.82, Color3.fromRGB(120, 20, 30), Mat.Neon, "ArenaSeal").Transparency = 0.35
	-- 바닥에 새긴 붉은 방사선 8줄
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		P(m, Vector3.new(0.8, 0.1, ARENA_R * 0.62 - 9), ac * CFrame.Angles(0, a, 0) * CFrame.new(0, 1.8, -(ARENA_R * 0.62 + 7) / 2 + 1), Color3.fromRGB(170, 24, 34), Mat.Neon, "ArenaLine").Transparency = 0.45
	end
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		local c = ac * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(ARENA_R + 9))
		P(m, Vector3.new(7, 3, 7), c * CFrame.new(0, 2.5, 0), DARK, Mat.Basalt, "PillarBase")
		P(m, Vector3.new(4.4, 30, 4.4), c * CFrame.new(0, 19, 0), BLACK, Mat.Basalt, "ArenaPillar")
		for _, hy in ipairs({ 10, 22, 32 }) do
			P(m, Vector3.new(5, 1, 5), c * CFrame.new(0, hy, 0), RED, Mat.Slate, "PillarRing")
		end
		P(m, Vector3.new(7, 1.6, 7), c * CFrame.new(0, 34.8, 0), GOLD, Mat.Metal, "PillarCap")
		local bowl = P(m, Vector3.new(1.6, 5, 5), c * CFrame.new(0, 36.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(50, 40, 40), Mat.Metal, "PillarBowl", "cyl")
		local fire = Instance.new("Fire")
		fire.Color, fire.SecondaryColor, fire.Size, fire.Heat = PURPLE, Color3.fromRGB(60, 0, 80), 9, 14
		fire.Parent = bowl
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = PURPLE, 34, 1.6, false
		pl.Parent = bowl
	end

	-- 6. 양옆 전각 (마교도 숙소·무기고) 4채
	local function hall(c, w, d, h, title)
		P(m, Vector3.new(w + 4, 2, d + 4), c * CFrame.new(0, 1, 0), DARK, Mat.Basalt, "HallBase")
		P(m, Vector3.new(w, h, d), c * CFrame.new(0, 2 + h / 2, 0), DRED, Mat.Wood, "SideHall")
		for i = -2, 2 do
			P(m, Vector3.new(1.4, h, 1.4), c * CFrame.new(i * (w / 4 - 0.5), 2 + h / 2, -d / 2 - 0.4), BLACK, Mat.Wood, "SidePillar")
		end
		P(m, Vector3.new(6, h * 0.7, 0.4), c * CFrame.new(0, 2 + h * 0.35, -d / 2 - 0.1), Color3.fromRGB(30, 12, 14), Mat.Wood, "SideDoor")
		roof(m, c * CFrame.new(0, 2 + h, 0), w + 8, d + 8, 7, BLACK)
		if title then
			sign(m, c * CFrame.new(0, 2 + h - 2.5, -d / 2 - 0.5), Vector3.new(8, 2.4, 0.3), title, BLACK, GOLD)
		end
		lantern(m, c * CFrame.new(-w / 2 + 2, 2 + h - 1.5, -d / 2 - 1.6))
		lantern(m, c * CFrame.new(w / 2 - 2, 2 + h - 1.5, -d / 2 - 1.6))
	end
	local TITLES = { { "血魔堂", "暗影堂" }, { "藏經閣", "毒藥堂" }, { "武器庫", "刑堂" } }
	for i, z in ipairs({ 40, 100, 160 }) do
		for _, sx in ipairs({ -1, 1 }) do
			hall(at(sx * (W / 2 - 34), 1, z) * CFrame.Angles(0, math.rad(sx * -90), 0), 40, 20, 16, TITLES[i][sx < 0 and 1 or 2])
		end
	end
	-- 전각 사이 회랑: 붉은 기둥 + 지붕 (담장 안쪽을 따라)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 70, 130 }) do
			local c = at(sx * (W / 2 - 34), 1, z)
			for _, dz in ipairs({ -8, 0, 8 }) do
				for _, dx in ipairs({ -5, 5 }) do
					P(m, Vector3.new(1.4, 12, 1.4), c * CFrame.new(dx, 6, dz), DRED, Mat.Wood, "CorridorPillar")
				end
			end
			roof(m, c * CFrame.new(0, 12, 0) * CFrame.Angles(0, math.rad(90), 0), 22, 14, 4, BLACK)
		end
	end

	-- 7. 대계단 (z 166~186, 높이 16) + 거대 석상 둘
	local B = 16.8 -- 기단 윗면
	local stairs = 20
	for k = 1, stairs do
		local h = B * k / stairs
		P(m, Vector3.new(56, h, 1.05), at(0, 1 + h / 2, 165 + k), STONE, Mat.Basalt, "Stair")
	end
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(3, 4, 22), at(sx * 29.5, 1 + B * 0.5, 176) * CFrame.Angles(math.atan2(B, 20), 0, 0), RED, Mat.Slate, "StairRail")
		guardian(at(sx * 44, 1, 172), 1.8)
	end

	-- 8. 천마전 기단 + 본전 + 3층 지붕 (안은 맵 밖 S.hall)
	P(m, Vector3.new(156, B, 46), at(0, 1 + B / 2 - 0.5, 208), STONE, Mat.Basalt, "HallPlatform")
	P(m, Vector3.new(157, 1, 47), at(0, B + 0.6, 208), RED, Mat.Slate, "HallPlatformTrim")
	for i = -7, 7 do
		if math.abs(i) > 2 then
			P(m, Vector3.new(2, 2.4, 2), at(i * 10.5, B + 2.2, 185.6), DARK, Mat.Basalt, "Balustrade")
		end
	end
	local base = at(0, B + 1, 214)
	P(m, Vector3.new(116, 30, 26), base * CFrame.new(0, 15, 2), DRED, Mat.Wood, "HallBody")
	P(m, Vector3.new(118, 2, 28), base * CFrame.new(0, 1, 2), DARK, Mat.Basalt, "HallSill")
	for i = -5, 5 do
		local pc = base * CFrame.new(i * 11, 15, -13.5)
		P(m, Vector3.new(30, 2.8, 2.8), pc * CFrame.Angles(0, 0, math.rad(90)), BLACK, Mat.Wood, "HallPillar", "cyl")
		P(m, Vector3.new(3.6, 1.2, 3.6), base * CFrame.new(i * 11, 30.4, -13.5), GOLD, Mat.Metal, "PillarCap")
		P(m, Vector3.new(3.6, 1.2, 3.6), base * CFrame.new(i * 11, 0.6, -13.5), GOLD, Mat.Metal, "PillarFoot")
	end
	-- 붉게 빛나는 정문 (안이 마기로 가득한 듯). 누르면 천마전 안으로 (CheonmaHall)
	local door = P(m, Vector3.new(22, 24, 0.6), base * CFrame.new(0, 12, -11.3), Color3.fromRGB(150, 20, 30), Mat.Neon, "HallDoor")
	door.Transparency = 0.25
	local dfx = Instance.new("ParticleEmitter")
	dfx.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dfx.Color = ColorSequence.new(Color3.fromRGB(160, 10, 24), Color3.fromRGB(30, 0, 8))
	dfx.Transparency = NumberSequence.new(0.5, 1)
	dfx.Size = NumberSequence.new(3, 7)
	dfx.Lifetime = NumberRange.new(2, 3)
	dfx.Rate = 6
	dfx.Speed = NumberRange.new(1, 2)
	dfx.EmissionDirection = Enum.NormalId.Front
	dfx.LightEmission = 0.3
	dfx.Parent = door
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1.8, 25, 1.4), base * CFrame.new(sx * 11.8, 12.5, -11.6), GOLD, Mat.Metal, "DoorFrame")
	end
	P(m, Vector3.new(25, 1.8, 1.4), base * CFrame.new(0, 24.6, -11.6), GOLD, Mat.Metal, "DoorFrame")
	sign(m, base * CFrame.new(0, 27.4, -11.8), Vector3.new(26, 5, 0.4), "天魔殿", BLACK, GOLD)
	-- 문 앞 (천마전에서 나오면 여기 선다, 총단 정문 쪽을 본다)
	local out = P(m, Vector3.new(4, 1, 4), base * CFrame.new(0, 0.5, -24) * CFrame.Angles(0, math.pi, 0), BLACK, Mat.Basalt, "HallDoorOut")
	out.Transparency, out.CanCollide, out.CanQuery = 1, false, false
	roof(m, base * CFrame.new(0, 30, 2), 136, 42, 13, BLACK)
	P(m, Vector3.new(86, 16, 22), base * CFrame.new(0, 43, 2), DRED, Mat.Wood, "UpperBody")
	for i = -4, 4 do
		P(m, Vector3.new(1.8, 16, 1.8), base * CFrame.new(i * 10, 43, -9.4), BLACK, Mat.Wood, "UpperPillar")
	end
	roof(m, base * CFrame.new(0, 51, 2), 104, 34, 11, BLACK)
	P(m, Vector3.new(46, 11, 14), base * CFrame.new(0, 64, 2), DRED, Mat.Wood, "TopBody")
	roof(m, base * CFrame.new(0, 69.5, 2), 62, 22, 9, BLACK)
	P(m, Vector3.new(1.8, 10, 1.8), base * CFrame.new(0, 84, 2), GOLD, Mat.Metal, "HallSpire")
	local hOrb = P(m, Vector3.new(4.4, 4.4, 4.4), base * CFrame.new(0, 90, 2), Color3.fromRGB(255, 30, 40), Mat.Neon, "HallOrb", "ball")
	local hl = Instance.new("PointLight")
	hl.Color, hl.Range, hl.Brightness, hl.Shadows = Color3.fromRGB(255, 40, 40), 60, 2.4, false
	hl.Parent = hOrb
	for i = -4, 4 do
		lantern(m, base * CFrame.new(i * 13, 28, -15.6))
	end
	for i = -3, 3 do
		lantern(m, base * CFrame.new(i * 12, 49, -11))
	end
	-- 기단 양옆 큰 화로
	for _, sx in ipairs({ -1, 1 }) do
		local c = at(sx * 64, B + 1, 196)
		P(m, Vector3.new(6, 2, 6), c * CFrame.new(0, 1, 0), DARK, Mat.Basalt, "BrazierBase")
		local bowl = P(m, Vector3.new(2.4, 8, 8), c * CFrame.new(0, 4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(50, 40, 40), Mat.Metal, "Brazier", "cyl")
		local fire = Instance.new("Fire")
		fire.Color, fire.SecondaryColor, fire.Size, fire.Heat = PURPLE, Color3.fromRGB(60, 0, 80), 12, 16
		fire.Parent = bowl
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = PURPLE, 36, 1.6, false
		pl.Parent = bowl
	end

	-- 9. 화로: 앞마당·결전장 둘레·계단 앞
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ 12, 60, 166 }) do
			torch(m, at(sx * (z == 166 and 60 or 28), 1, z), z == 60 and PURPLE or nil)
		end
		torch(m, at(sx * 62, 1, ARENA_Z), PURPLE)
	end

	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") then
			p.CastShadow = p.Size.Magnitude > 12
			if p.Size.Magnitude < 3 then
				p.CanCollide = false
			end
		end
	end
	-- 10. 담장 안 몬스터 자리 (Region = "mogyo_core": WorldBuilder.spawns가 지우지 않는다)
	local sp = workspace:FindFirstChild("SpawnPoints")
	local nSpawn = 0
	if sp then
		for _, p in ipairs(sp:GetChildren()) do
			if p:GetAttribute("Region") == "mogyo_core" then
				p:Destroy()
			end
		end
		local SPOTS = {
			{ -30, 30, "demon_guard" }, { 30, 30, "demon_guard" }, -- 정문 안 친위대
			{ -22, 98, "demon_blade" }, { 22, 98, "demon_blade" }, { -18, 132, "demon_sorcerer" }, { 18, 132, "demon_sorcerer" }, -- 혈마연무장
			{ -85, 70, "demon_cultist" }, { 85, 70, "demon_cultist" }, { -85, 130, "demon_assassin" }, { 85, 130, "demon_assassin" }, -- 전각 앞
			{ -40, 192, "demon_guard" }, { 40, 192, "demon_guard" }, -- 천마전 기단 위
		}
		for _, s in ipairs(SPOTS) do
			local c = at(s[1], 0, s[2])
			local p = Instance.new("Part")
			p.Name = "SpawnPoint"
			p.Size = Vector3.new(2, 1, 2)
			p.Position = c.Position + Vector3.new(0, (s[2] > 180 and B or 0) + 3, 0)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Transparency = 1
			p:SetAttribute("Monster", s[3])
			p:SetAttribute("Region", "mogyo_core")
			p:SetAttribute("RayUp", 8)
			p:SetAttribute("Wander", 7)
			p.Parent = sp
			nSpawn += 1
		end
	end
	local doorPos = (base * CFrame.new(0, 0, -24)).Position
	return string.format("mogyo ok: %d, spawns %d, door = Vector3.new(%.0f, %.1f, %.0f)", #m:GetDescendants(), nSpawn, doorPos.X, doorPos.Y, doorPos.Z)
end

---------------------------------------------------------------- 천마전 안 (맵 밖)
-- ReplicatedStorage.CheonmaHall 의 좌표대로 짓는다 → workspace.World.Dungeons.cheonma
--   전실 (x 0~44): 들어서는 자리 HallSpawn, 나가는 문 HallExit, 결전장 문 SealDoor (재정비 중 봉인)
--   대전 (x 46~276, 폭 132, 천장 92): 붉은 기둥 두 줄, 혈문 바닥, 깃발, 화로, 3단 옥좌 단 + 옥좌 + 거대한 천마상
--   천장 아래 60 안에는 아무것도 걸지 않는다 (몬스터가 위에서 바닥을 찾을 때 걸리지 않게)
function S.hall()
	local Hc = require(game.ReplicatedStorage.CheonmaHall:Clone())
	local O = Hc.origin
	local w = workspace:FindFirstChild("World")
	local dg = w:FindFirstChild("Dungeons") or Instance.new("Folder")
	dg.Name = "Dungeons"
	dg.Parent = w
	local old = dg:FindFirstChild(Hc.id)
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = Hc.id
	local function at(x, y, z)
		return CFrame.new(O + Vector3.new(x, y, z))
	end
	local BLACK = Color3.fromRGB(26, 22, 26)
	local STONE = Color3.fromRGB(56, 50, 54)
	local DARK = Color3.fromRGB(36, 32, 36)
	local RED = Color3.fromRGB(150, 22, 28)
	local DRED = Color3.fromRGB(96, 16, 22)
	local GOLD = Color3.fromRGB(200, 160, 60)
	local PURPLE = Color3.fromRGB(190, 70, 255)
	local hx0, hx1, hz, hh = Hc.hall.x0, Hc.hall.x1, Hc.hall.z, Hc.hall.h
	local function box(size, cf, color, mat, name)
		return P(m, size, cf, color, mat, name)
	end
	local function brazier(c, scale, color)
		local k = scale or 1
		box(Vector3.new(5 * k, 1.6 * k, 5 * k), c * CFrame.new(0, 0.8 * k, 0), DARK, Mat.Basalt, "BrazierBase")
		box(Vector3.new(1.6 * k, 4 * k, 1.6 * k), c * CFrame.new(0, 3.6 * k, 0), BLACK, Mat.Metal, "BrazierStem")
		local bowl = P(m, Vector3.new(1.6 * k, 6 * k, 6 * k), c * CFrame.new(0, 6.2 * k, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 44, 40), Mat.Metal, "Brazier", "cyl")
		local fire = Instance.new("Fire")
		fire.Color, fire.SecondaryColor, fire.Size, fire.Heat = color or PURPLE, Color3.fromRGB(60, 0, 40), 7 * k, 12
		fire.Parent = bowl
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = color or PURPLE, 30 * k, 1.8, false
		pl.Parent = bowl
	end

	---------------- 전실 (x 0~44, 폭 36, 높이 26)
	box(Vector3.new(46, 2, 40), at(22, -1, 0), Color3.fromRGB(40, 36, 40), Mat.Slate, "AnteFloor")
	box(Vector3.new(30, 0.2, 8), at(22, 0.1, 0), DRED, Mat.Fabric, "AnteCarpet")
	box(Vector3.new(2, 28, 40), at(-1, 13, 0), STONE, Mat.Basalt, "AnteWall")
	for _, sz in ipairs({ -1, 1 }) do
		box(Vector3.new(46, 28, 2), at(22, 13, sz * 19), STONE, Mat.Basalt, "AnteWall")
		box(Vector3.new(46, 1.4, 0.6), at(22, 9, sz * 17.8), RED, Mat.Slate, "AnteTrim")
	end
	box(Vector3.new(48, 2, 40), at(22, 27, 0), DARK, Mat.Basalt, "AnteCeiling")
	-- 나가는 문 (뒤벽, 붉게 일렁이는 문)
	local ex = box(Vector3.new(0.6, 14, 10), at(0.4, 7, 0), Color3.fromRGB(110, 20, 30), Mat.Neon, "HallExit")
	ex.Transparency = 0.35
	sign(m, at(0.7, 16, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(8, 2.4, 0.4), "出 天魔殿", BLACK, GOLD)
	local spawnPart = box(Vector3.new(4, 1, 4), CFrame.lookAt(O + Vector3.new(Hc.spawn.X, 0.5, Hc.spawn.Z), O + Vector3.new(Hc.spawn.X + 10, 0.5, Hc.spawn.Z)), BLACK, Mat.Basalt, "HallSpawn")
	spawnPart.Transparency, spawnPart.CanCollide, spawnPart.CanQuery = 1, false, false
	for _, sz in ipairs({ -1, 1 }) do
		brazier(at(8, 0, sz * 14), 0.9, Color3.fromRGB(255, 120, 60))
		brazier(at(38, 0, sz * 14), 0.9, Color3.fromRGB(255, 120, 60))
		lantern(m, at(22, 18, sz * 17.4))
	end
	-- 경고 석판
	sign(m, at(22, 14, 17.9), Vector3.new(16, 6, 0.4), "入此門者\n生死不問", BLACK, Color3.fromRGB(230, 50, 40))
	sign(m, at(22, 14, -17.9) * CFrame.Angles(0, math.pi, 0), Vector3.new(16, 6, 0.4), "左右護法守座\n二人倒則天魔醒", BLACK, GOLD)

	---------------- 결전장 문 (전실 → 대전): 폭 16, 높이 20. 재정비 중이면 봉인 (CheonmaHall)
	local dx = Hc.sealDoor.X
	for _, sz in ipairs({ -1, 1 }) do
		box(Vector3.new(4, 24, 3), at(dx, 12, sz * 10), BLACK, Mat.Basalt, "SealPost")
		box(Vector3.new(4.6, 1.2, 3.6), at(dx, 23.4, sz * 10), GOLD, Mat.Metal, "SealPostCap")
	end
	box(Vector3.new(4, 3, 24), at(dx, 25.5, 0), BLACK, Mat.Basalt, "SealLintel")
	sign(m, at(dx - 2.1, 25.5, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(12, 2.4, 0.3), "天魔決戰場", BLACK, Color3.fromRGB(230, 50, 40))
	local seal = box(Vector3.new(1, 20, 16), at(dx, 10, 0), Color3.fromRGB(200, 20, 30), Mat.ForceField, "SealDoor")
	seal.Transparency = 1
	seal.CanCollide = false
	local sg = Instance.new("SurfaceGui")
	sg.Face = Enum.NormalId.Left
	sg.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	sg.PixelsPerStud = 30
	sg.LightInfluence = 0
	sg.Enabled = false
	sg.Parent = seal
	local gl = Instance.new("TextLabel")
	gl.Size = UDim2.fromScale(1, 1)
	gl.BackgroundTransparency = 1
	gl.Font = Enum.Font.Antique
	gl.TextScaled = true
	gl.Text = "封"
	gl.TextColor3 = Color3.fromRGB(255, 80, 70)
	gl.TextTransparency = 0.15
	gl.Parent = sg
	local sl = Instance.new("PointLight")
	sl.Color, sl.Range, sl.Brightness, sl.Shadows, sl.Enabled = Color3.fromRGB(255, 40, 40), 22, 2, false, false
	sl.Parent = seal

	---------------- 대전 바닥·벽·천장
	local cx, lx = (hx0 + hx1) / 2, hx1 - hx0
	box(Vector3.new(lx + 4, 2, hz * 2 + 4), at(cx, -1, 0), Color3.fromRGB(34, 30, 34), Mat.Slate, "HallFloor")
	-- 바닥 판석 줄눈 (어두운 띠)
	for x = hx0 + 12, hx1 - 6, 12 do
		box(Vector3.new(0.4, 0.06, hz * 2), at(x, 0.03, 0), Color3.fromRGB(22, 20, 22), Mat.Slate, "FloorSeam")
	end
	-- 붉은 길: 문에서 옥좌 단까지 + 금 테
	box(Vector3.new(184, 0.2, 14), at(hx0 + 92, 0.1, 0), DRED, Mat.Fabric, "HallCarpet")
	for _, sz in ipairs({ -1, 1 }) do
		box(Vector3.new(184, 0.24, 0.8), at(hx0 + 92, 0.12, sz * 7.4), GOLD, Mat.Metal, "CarpetTrim")
	end
	-- 벽 (옆벽 두 장 + 뒷벽 + 앞벽(문 양옆·위))
	for _, sz in ipairs({ -1, 1 }) do
		box(Vector3.new(lx + 4, hh + 2, 3), at(cx, hh / 2, sz * (hz + 1.5)), STONE, Mat.Basalt, "HallWall")
		box(Vector3.new(lx + 4, 6, 3.4), at(cx, 3, sz * (hz + 1.3)), DARK, Mat.Basalt, "HallWallBase")
		box(Vector3.new(lx + 4, 1.6, 3.6), at(cx, 30, sz * (hz + 1.2)), RED, Mat.Slate, "HallWallBand")
		box(Vector3.new(lx + 4, 1.6, 3.6), at(cx, 58, sz * (hz + 1.2)), GOLD, Mat.Metal, "HallWallBand")
		box(Vector3.new(3, hh + 2, hz - 8), at(hx0 - 1.5, hh / 2, sz * (8 + (hz - 8) / 2)), STONE, Mat.Basalt, "HallFront")
	end
	box(Vector3.new(3, hh - 24, 16), at(hx0 - 1.5, 24 + (hh - 24) / 2, 0), STONE, Mat.Basalt, "HallFront")
	box(Vector3.new(3, hh + 2, hz * 2 + 6), at(hx1 + 1.5, hh / 2, 0), STONE, Mat.Basalt, "HallBack")
	box(Vector3.new(lx + 8, 3, hz * 2 + 8), at(cx, hh + 1.5, 0), DARK, Mat.Basalt, "HallCeiling")
	-- 천장 들보 (천장 바로 아래, 높이 86~90)
	for x = hx0 + 14, hx1 - 10, 24 do
		box(Vector3.new(3, 4, hz * 2), at(x, hh - 4, 0), BLACK, Mat.Wood, "CeilingBeam")
		box(Vector3.new(3.2, 0.8, hz * 2), at(x, hh - 6.2, 0), RED, Mat.Wood, "CeilingBeamTrim")
	end
	box(Vector3.new(lx, 3, 3), at(cx, hh - 5, 0), BLACK, Mat.Wood, "CeilingRidge")

	---------------- 붉은 기둥 두 줄 (z ±40) + 사이의 깃발·화로
	local px = {}
	for x = hx0 + 20, hx1 - 46, 24 do
		table.insert(px, x)
	end
	for _, x in ipairs(px) do
		for _, sz in ipairs({ -1, 1 }) do
			local c = at(x, 0, sz * 40)
			box(Vector3.new(8, 3, 8), c * CFrame.new(0, 1.5, 0), DARK, Mat.Basalt, "PillarBase")
			P(m, Vector3.new(hh - 6, 5.4, 5.4), c * CFrame.new(0, (hh - 6) / 2 + 3, 0) * CFrame.Angles(0, 0, math.rad(90)), RED, Mat.Wood, "HallColumn", "cyl")
			for _, y in ipairs({ 12, 40, 70 }) do
				P(m, Vector3.new(1.4, 6.2, 6.2), c * CFrame.new(0, y, 0) * CFrame.Angles(0, 0, math.rad(90)), GOLD, Mat.Metal, "ColumnRing", "cyl")
			end
			-- 기둥을 감아 오르는 검은 용 (비늘 마디)
			for i = 0, 13 do
				local a = i * 0.9
				local y = 8 + i * 3.6
				P(m, Vector3.new(1.8, 1.8, 1.8), c * CFrame.new(math.cos(a) * 3, y, math.sin(a) * 3), BLACK, Mat.Slate, "DragonCoil", "ball")
			end
			P(m, Vector3.new(2.6, 2.2, 3.6), c * CFrame.new(math.cos(13 * 0.9) * 3.4, 8 + 13 * 3.6 + 1.6, math.sin(13 * 0.9) * 3.4), BLACK, Mat.Slate, "DragonHead")
			box(Vector3.new(14, 4, 14), c * CFrame.new(0, hh - 8, 0), BLACK, Mat.Wood, "ColumnCap")
		end
	end
	-- 옆벽 깃발 (기둥 사이) + 벽 등불
	for i = 1, #px - 1 do
		local x = (px[i] + px[i + 1]) / 2
		for _, sz in ipairs({ -1, 1 }) do
			local wz = sz * (hz - 0.2)
			box(Vector3.new(10, 40, 0.3), at(x, 36, wz), (i % 2 == 0) and RED or BLACK, Mat.Fabric, "WallBanner")
			box(Vector3.new(12, 1, 1), at(x, 56.6, wz - sz * 0.4), GOLD, Mat.Metal, "BannerRod")
			sign(m, at(x, 40, wz - sz * 0.25) * CFrame.Angles(0, sz > 0 and 0 or math.pi, 0), Vector3.new(7, 7, 0.2), (i % 2 == 0) and "魔" or "天", (i % 2 == 0) and RED or BLACK, (i % 2 == 0) and Color3.fromRGB(20, 10, 10) or Color3.fromRGB(220, 40, 40))
			lantern(m, at(x, 22, wz - sz * 1.2), RED)
		end
	end
	for i = 1, #px, 2 do
		for _, sz in ipairs({ -1, 1 }) do
			brazier(at(px[i] + 12, 0, sz * 26), 1, PURPLE)
		end
	end

	---------------- 강림 자리: 바닥에 새긴 혈문 (지름 40)
	local dc = at(Hc.descend.X, 0, Hc.descend.Z)
	local function inlay(rad, h, color, mat, name, trans)
		local p = P(m, Vector3.new(h, rad * 2, rad * 2), dc * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, "cyl")
		p.Transparency = trans or 0
		p.CanCollide = false
		return p
	end
	inlay(20, 0.16, DRED, Mat.Slate, "SealRim")
	inlay(18.6, 0.2, Color3.fromRGB(28, 24, 28), Mat.Slate, "SealFloor")
	inlay(12, 0.24, Color3.fromRGB(130, 18, 28), Mat.Neon, "SealRing", 0.55)
	inlay(11, 0.28, Color3.fromRGB(28, 24, 28), Mat.Slate, "SealInner")
	inlay(3.4, 0.32, Color3.fromRGB(170, 20, 30), Mat.Neon, "SealCore", 0.3)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local l = box(Vector3.new(0.7, 0.3, 6.4), dc * CFrame.Angles(0, a, 0) * CFrame.new(0, 0.18, -15), Color3.fromRGB(170, 24, 34), Mat.Neon, "SealSpoke")
		l.Transparency, l.CanCollide = 0.5, false
	end

	---------------- 옥좌 단 (3단) + 옥좌 + 천마상
	local tx = Hc.throne.X
	local steps = { { 44, 70, 2 }, { 34, 56, 4 }, { 24, 40, 6 } }
	for i, s in ipairs(steps) do
		local d, wdt, h = s[1], s[2], s[3]
		box(Vector3.new(d, h, wdt), at(hx1 - d / 2, h / 2, 0), i % 2 == 1 and STONE or DARK, Mat.Basalt, "DaisStep")
		box(Vector3.new(0.8, 0.4, wdt), at(hx1 - d + 0.4, h + 0.2, 0), i == 3 and GOLD or RED, i == 3 and Mat.Metal or Mat.Slate, "DaisEdge")
	end
	local top = at(tx, 6, 0)
	-- 옥좌: 받침 + 앉는 판 + 높은 등받이 + 팔걸이 + 용머리
	box(Vector3.new(9, 3, 12), top * CFrame.new(0, 1.5, 0), BLACK, Mat.Basalt, "ThroneBase")
	box(Vector3.new(7, 1.6, 10), top * CFrame.new(-0.5, 3.8, 0), DRED, Mat.Fabric, "ThroneSeat")
	box(Vector3.new(2, 22, 14), top * CFrame.new(3.6, 13, 0), BLACK, Mat.Wood, "ThroneBack")
	box(Vector3.new(2.2, 20, 11), top * CFrame.new(3.2, 13, 0), DRED, Mat.Fabric, "ThroneBackCloth")
	box(Vector3.new(2.4, 2, 16), top * CFrame.new(3.6, 24.6, 0), GOLD, Mat.Metal, "ThroneCrest")
	for _, sz in ipairs({ -1, 1 }) do
		box(Vector3.new(8, 4, 1.6), top * CFrame.new(-0.4, 5.6, sz * 5.8), BLACK, Mat.Wood, "ThroneArm")
		box(Vector3.new(2.4, 2.4, 2), top * CFrame.new(-4.2, 7.6, sz * 5.8), GOLD, Mat.Metal, "ThroneDragon")
		P(m, Vector3.new(1, 1, 1), top * CFrame.new(-5.4, 7.9, sz * 5.8), Color3.fromRGB(255, 40, 40), Mat.Neon, "ThroneEye", "ball")
		box(Vector3.new(1.4, 6, 1.4), top * CFrame.new(3.6, 27, sz * 6.4) * CFrame.Angles(math.rad(sz * 20), 0, 0), GOLD, Mat.Metal, "ThroneHorn")
	end
	-- 봉인된 옥좌 위의 검은 구슬 (호법전 동안 그대로, 강림 연출은 클라이언트가 따로 그린다)
	local orb = P(m, Vector3.new(4, 4, 4), at(tx, 22, 0), Color3.fromRGB(30, 4, 10), Mat.Neon, "SealedOrb", "ball")
	orb.CanCollide = false
	local of = Instance.new("ParticleEmitter")
	of.Texture = "rbxasset://textures/particles/smoke_main.dds"
	of.Color = ColorSequence.new(Color3.fromRGB(150, 0, 20), Color3.fromRGB(20, 0, 6))
	of.Transparency = NumberSequence.new(0.5, 1)
	of.Size = NumberSequence.new(2, 6)
	of.Lifetime = NumberRange.new(1.5, 2.5)
	of.Rate = 10
	of.Speed = NumberRange.new(1, 3)
	of.SpreadAngle = Vector2.new(180, 180)
	of.LightEmission = 0.3
	of.Parent = orb
	local ol = Instance.new("PointLight")
	ol.Color, ol.Range, ol.Brightness, ol.Shadows = Color3.fromRGB(255, 30, 40), 30, 1.6, false
	ol.Parent = orb
	-- 거대한 천마상: 옥좌 뒤 벽에 기대 선 높이 약 60의 석상 (장검을 짚고 굽어본다)
	do
		local k = 3
		local c = at(hx1 - 3, 6, 0) * CFrame.Angles(0, math.rad(90), 0)
		local s0 = c
		for _, sx in ipairs({ -1, 1 }) do
			box(Vector3.new(2.4 * k, 7 * k, 2.8 * k), s0 * CFrame.new(sx * 1.6 * k, 3.5 * k, 0), BLACK, Mat.Basalt, "ColossusLeg")
			box(Vector3.new(3.6 * k, 2.2 * k, 4.4 * k), s0 * CFrame.new(sx * 4 * k, 13.8 * k, 0), DARK, Mat.Basalt, "ColossusPauldron")
			box(Vector3.new(2.1 * k, 6.4 * k, 2.1 * k), s0 * CFrame.new(sx * 4.1 * k, 10.6 * k, -1.3 * k) * CFrame.Angles(math.rad(-25), 0, 0), BLACK, Mat.Basalt, "ColossusArm")
			box(Vector3.new(0.9 * k, 3.2 * k, 0.9 * k), s0 * CFrame.new(sx * 1.5 * k, 18.8 * k, 0) * CFrame.Angles(0, 0, math.rad(sx * -22)), GOLD, Mat.Metal, "ColossusHorn")
			box(Vector3.new(0.7 * k, 0.4 * k, 0.3 * k), s0 * CFrame.new(sx * 0.75 * k, 16.2 * k, -1.75 * k), Color3.fromRGB(255, 30, 30), Mat.Neon, "ColossusEye")
		end
		box(Vector3.new(6.4 * k, 4.2 * k, 3.8 * k), s0 * CFrame.new(0, 6.6 * k, 0.2 * k), BLACK, Mat.Basalt, "ColossusSkirt")
		box(Vector3.new(6.8 * k, 6.8 * k, 4 * k), s0 * CFrame.new(0, 11 * k, 0), BLACK, Mat.Basalt, "ColossusTorso")
		box(Vector3.new(7 * k, 0.8 * k, 4.2 * k), s0 * CFrame.new(0, 8.6 * k, 0), GOLD, Mat.Metal, "ColossusBelt")
		box(Vector3.new(3.4 * k, 3.6 * k, 3.4 * k), s0 * CFrame.new(0, 16 * k, 0), BLACK, Mat.Basalt, "ColossusHead")
		box(Vector3.new(0.7 * k, 11 * k, 1.8 * k), s0 * CFrame.new(0, 3.5 * k, -3.8 * k), Color3.fromRGB(70, 66, 76), Mat.Metal, "ColossusBlade")
		box(Vector3.new(4.8 * k, 0.8 * k, 1.4 * k), s0 * CFrame.new(0, 9.4 * k, -3.8 * k), GOLD, Mat.Metal, "ColossusGuard")
		-- 등 뒤 붉은 후광
		local halo = P(m, Vector3.new(1, 30 * k / 3.2 * 1.2, 30 * k / 3.2 * 1.2), at(hx1 - 0.6, 6 + 16 * k, 0), Color3.fromRGB(150, 14, 24), Mat.Neon, "ColossusHalo", "cyl")
		halo.Transparency = 0.35
		local hl = Instance.new("PointLight")
		hl.Color, hl.Range, hl.Brightness, hl.Shadows = Color3.fromRGB(255, 40, 40), 60, 2, false
		hl.Parent = halo
	end
	sign(m, at(hx1 - 0.2, 76, 0) * CFrame.Angles(0, math.rad(90), 0), Vector3.new(34, 9, 0.4), "天下唯我獨尊", BLACK, GOLD)
	for _, sz in ipairs({ -1, 1 }) do
		brazier(at(hx1 - 30, 2, sz * 30), 1.6, RED)
		brazier(at(hx0 + 8, 0, sz * 22), 1.2, PURPLE)
	end

	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = d.Size.Magnitude > 14 and d.Name ~= "HallCeiling"
			if d.Size.Magnitude < 3 then
				d.CanCollide = false
			end
		end
	end
	seal.CanCollide = false
	m.Parent = dg
	return "hall ok: " .. #m:GetDescendants()
end

---------------------------------------------------------------- 무림맹 전초 야영지 (총단 정문 밖)
-- ReplicatedStorage.CheonmaHall.camp 자리. 안전지대(WorldConfig.isInSafeZone)라 몬스터가 들어오지 않고, 총단·천마전에서 쓰러지면 여기서 일어난다.
--   목책 울타리 + 천막 넷 + 모닥불 + 무림맹 깃발 + 결전 현황 게시판(CampBoard, CheonmaHall이 적는다) + 부활 자리(CampSpawn)
--   의원·군수 NPC는 WorldConfig.npcs (camp_healer / camp_sutler)
function S.camp()
	local Hc = require(game.ReplicatedStorage.CheonmaHall:Clone())
	local f = folder()
	local old = f:FindFirstChild("무림맹 야영지")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "무림맹 야영지"
	m.Parent = f
	local C = Hc.camp.pos
	local y = groundY(C.X, C.Z)
	-- 땅 고르기 (지름 76, 위는 비운다)
	T:FillBlock(CFrame.new(C.X, y - 5, C.Z), Vector3.new(80, 10, 80), Mat.Sand)
	T:FillBlock(CFrame.new(C.X, y + 25, C.Z), Vector3.new(80, 50, 80), Mat.Air)
	T:FillBlock(CFrame.new(C.X, y - 0.5, C.Z), Vector3.new(44, 1, 44), Mat.Ground)
	-- 앞(-Z)이 총단 정문 쪽
	local frame = CFrame.lookAt(Vector3.new(C.X, y, C.Z), Vector3.new(-2170, y, -250))
	local function at(x, yy, z)
		return frame * CFrame.new(x, yy, z)
	end
	local WOOD = Color3.fromRGB(96, 70, 46)
	local CLOTH = Color3.fromRGB(226, 220, 204)
	local BLUE = Color3.fromRGB(40, 70, 130)
	local GOLD = Color3.fromRGB(220, 180, 80)
	local DARK = Color3.fromRGB(40, 32, 28)

	-- 목책: 반지름 30 둘레, 앞쪽(정문 쪽)과 뒤쪽(길 쪽)은 비운다
	for i = 0, 47 do
		local a = i / 48 * math.pi * 2
		local open = math.abs(math.cos(a)) > 0.93
		if not open then
			local c = at(math.sin(a) * 30, 0, -math.cos(a) * 30)
			local h = 7 + (i % 3) * 0.6
			P(m, Vector3.new(1.2, h, 1.2), c * CFrame.new(0, h / 2 - 0.5, 0), WOOD, Mat.Wood, "Palisade")
			P(m, Vector3.new(0.9, 0.9, 0.9), c * CFrame.new(0, h - 0.4, 0) * CFrame.Angles(math.rad(45), 0, math.rad(45)), WOOD, Mat.Wood, "PalisadeTip")
		end
	end
	-- 입구 두 곳: 기둥 + 가로대 + 현판
	for _, sz in ipairs({ -1, 1 }) do
		local g = at(0, 0, sz * 30)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1.6, 13, 1.6), g * CFrame.new(sx * 6, 6.5, 0), BLUE, Mat.Wood, "CampGatePost")
		end
		P(m, Vector3.new(15, 1.4, 1.8), g * CFrame.new(0, 12.4, 0), DARK, Mat.Wood, "CampGateBeam")
		sign(m, g * CFrame.new(0, 10.6, sz * 1.1) * CFrame.Angles(0, sz > 0 and math.pi or 0, 0), Vector3.new(8, 2, 0.3), "武林盟", DARK, GOLD)
	end
	-- 천막 넷 (사방 대각선)
	local function tent(c, wdt, dep, h, color)
		roof(m, c, dep, wdt, h, color, Mat.Fabric) -- 땅에 닿은 맞배 천막
		P(m, Vector3.new(0.4, h + 1.2, 0.4), c * CFrame.new(dep / 2 - 0.3, (h + 1.2) / 2, 0), WOOD, Mat.Wood, "TentPole")
		P(m, Vector3.new(0.4, h + 1.2, 0.4), c * CFrame.new(-dep / 2 + 0.3, (h + 1.2) / 2, 0), WOOD, Mat.Wood, "TentPole")
		P(m, Vector3.new(0.2, 3, 2), c * CFrame.new(dep / 2 - 0.3, h + 2, 1), BLUE, Mat.Fabric, "TentFlag")
		P(m, Vector3.new(dep - 1, 0.2, wdt - 2), c * CFrame.new(0, 0.1, 0), Color3.fromRGB(150, 60, 50), Mat.Fabric, "TentRug")
	end
	for i, a in ipairs({ 45, 135, 225, 315 }) do
		local r = math.rad(a)
		tent(at(math.sin(r) * 18, 0, -math.cos(r) * 18) * CFrame.Angles(0, -r, 0), 10, 12, 7, i % 2 == 0 and CLOTH or Color3.fromRGB(196, 206, 226))
	end
	-- 모닥불 + 둘러앉는 통나무
	local fc = at(0, 0, 4)
	for i = 1, 8 do
		local a = i / 8 * math.pi * 2
		P(m, Vector3.new(1.1, 0.7, 1.1), fc * CFrame.new(math.cos(a) * 1.8, 0.35, math.sin(a) * 1.8), Color3.fromRGB(110, 104, 96), Mat.Rock, "FireStone")
	end
	local logs = P(m, Vector3.new(0.7, 0.7, 3), fc * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0.5, 0), DARK, Mat.Wood, "Log")
	P(m, Vector3.new(0.7, 0.7, 3), fc * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, -0.7, 0), DARK, Mat.Wood, "Log")
	local fire = Instance.new("Fire")
	fire.Size, fire.Heat, fire.Color = 5, 8, Color3.fromRGB(255, 140, 60)
	fire.Parent = logs
	local fl = Instance.new("PointLight")
	fl.Color, fl.Range, fl.Brightness, fl.Shadows = Color3.fromRGB(255, 150, 80), 26, 1.6, false
	fl.Parent = logs
	for i = 0, 3 do
		local a = i / 4 * math.pi * 2 + 0.4
		P(m, Vector3.new(5, 1.2, 1.2), fc * CFrame.Angles(0, -a, 0) * CFrame.new(5.5, 0.6, 0) * CFrame.Angles(0, math.pi / 2, 0), WOOD, Mat.Wood, "SeatLog", "cyl")
	end
	-- 부활 자리 (모닥불 옆)
	local sp = P(m, Vector3.new(4, 1, 4), at(0, 0.5, 10) * CFrame.Angles(0, math.pi, 0), DARK, Mat.Wood, "CampSpawn")
	sp.Transparency, sp.CanCollide, sp.CanQuery = 1, false, false
	-- 무림맹 깃발 넷 + 무기 시렁 + 짐짝
	for _, p in ipairs({ { -10, -24 }, { 10, -24 }, { -10, 24 }, { 10, 24 } }) do
		flag(m, at(p[1], 0, p[2]), BLUE, 16)
	end
	for _, sx in ipairs({ -1, 1 }) do
		local r = at(sx * 22, 0, 4) * CFrame.Angles(0, math.rad(90), 0)
		for _, dx in ipairs({ -2.5, 2.5 }) do
			P(m, Vector3.new(0.5, 5, 0.5), r * CFrame.new(dx, 2.5, 0), WOOD, Mat.Wood, "RackPost")
		end
		P(m, Vector3.new(6, 0.4, 0.4), r * CFrame.new(0, 4.6, 0), WOOD, Mat.Wood, "RackBar")
		for i = -2, 2 do
			P(m, Vector3.new(0.2, 5.4, 0.2), r * CFrame.new(i * 1.1, 2.8, 0.4) * CFrame.Angles(math.rad(-10), 0, 0), Color3.fromRGB(170, 170, 180), Mat.Metal, "RackSpear")
		end
		for i = 1, 3 do
			P(m, Vector3.new(2.2, 2, 2.2), at(sx * 24, 1 + (i == 3 and 2 or 0), -8 + (i == 2 and 2.4 or 0)), Color3.fromRGB(150, 110, 70), Mat.WoodPlanks, "Crate")
		end
	end
	-- 결전 현황 게시판 (CheonmaHall이 Status 글씨를 고친다)
	local bc = at(-8, 0, -10) * CFrame.Angles(0, math.pi, 0) -- 모닥불 쪽을 본다
	for _, dx in ipairs({ -3.6, 3.6 }) do
		P(m, Vector3.new(0.6, 8, 0.6), bc * CFrame.new(dx, 4, 0), WOOD, Mat.Wood, "BoardPost")
	end
	roof(m, bc * CFrame.new(0, 8.4, 0), 9, 2.4, 1.4, DARK)
	local board = P(m, Vector3.new(7, 5, 0.4), bc * CFrame.new(0, 4.8, 0), Color3.fromRGB(70, 52, 36), Mat.WoodPlanks, "CampBoard")
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.3
	g.Parent = board
	local head = Instance.new("TextLabel")
	head.Size = UDim2.fromScale(1, 0.24)
	head.BackgroundTransparency = 1
	head.Font = Enum.Font.Antique
	head.TextScaled = true
	head.Text = "天魔殿 決戰"
	head.TextColor3 = Color3.fromRGB(240, 70, 60)
	head.Parent = g
	local st = Instance.new("TextLabel")
	st.Name = "Status"
	st.Position = UDim2.fromScale(0.05, 0.26)
	st.Size = UDim2.fromScale(0.9, 0.7)
	st.BackgroundTransparency = 1
	st.Font = Enum.Font.GothamMedium
	st.TextScaled = true
	st.RichText = true
	st.Text = "…"
	st.TextColor3 = Color3.fromRGB(245, 236, 214)
	st.Parent = g
	-- 등불 + 이름표
	for _, p in ipairs({ { -6, -30 }, { 6, -30 }, { -6, 30 }, { 6, 30 } }) do
		lantern(m, at(p[1], 11, p[2]), Color3.fromRGB(255, 220, 150))
	end
	local tag = P(m, Vector3.new(1, 1, 1), at(0, 20, 0), DARK, Mat.Wood, "RegionTag")
	tag.Transparency, tag.CanCollide, tag.CanQuery = 1, false, false
	nameTag(tag, "무림맹 전초 야영지", "안전지대 · 천마전 결전 준비", 0, 150)
	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CastShadow = d.Size.Magnitude > 4
			if d.Size.Magnitude < 2.5 then
				d.CanCollide = false
			end
		end
	end
	local function w(x, z)
		local p = at(x, 0, z).Position
		return string.format("Vector3.new(%.1f, 0, %.1f)", p.X, p.Z)
	end
	return "camp ok: " .. #m:GetDescendants() .. " healer " .. w(6, -6) .. " face " .. w(0, 4) .. " sutler " .. w(-12, 8) .. " face2 " .. w(0, 4)
end

---------------------------------------------------------------- 총단 둘레 (외성촌 · 연병장 · 혈지 · 뇌옥)
-- 총단 정문 기준틀(S.mogyo와 같다: -Z = 바깥, +X = 북쪽)로 자리를 잡는다. 몬스터는 WorldMap mogyo.hunt (S.finish → WorldBuilder.spawns)
--   외성촌(外城村)  (+215, 60)  : 마교도 마을. 광장 + 우물 + 집 여덟 채
--   연병장(練兵場)  (+215, -45) : 울타리 친 훈련장. 허수아비·병기대·북 단
--   혈지(血池)      (-215, -110): 핏물 못 + 뼈 기둥 + 제단
--   뇌옥(牢獄)      (-195, -5)  : 돌 감옥 + 쇠창살 우리 + 망루
S.OUT = { village = { 215, 60 }, drill = { 215, -45 }, pond = { -215, -110 }, prison = { -195, -5 } }
function S.outskirts()
	local C = context()
	local r = C.mogyo
	local f = folder()
	local old = f:FindFirstChild("총단 둘레")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "총단 둘레"
	m.Parent = f
	local gy0 = groundY(r.pos.X, r.pos.Z)
	local frame = CFrame.lookAt(Vector3.new(r.pos.X, gy0, r.pos.Z), Vector3.new(0, gy0, 0))
	local BLACK = Color3.fromRGB(28, 24, 28)
	local STONE = Color3.fromRGB(62, 56, 58)
	local DARK = Color3.fromRGB(38, 34, 38)
	local RED = Color3.fromRGB(150, 22, 28)
	local DRED = Color3.fromRGB(96, 16, 22)
	local WOOD = Color3.fromRGB(78, 54, 38)
	local BONE = Color3.fromRGB(226, 214, 190)
	local IRON = Color3.fromRGB(60, 58, 62)
	local rnd = Random.new(311)
	local out = {}
	-- 기준틀의 한 점 → 그 자리를 고르게 다진 CFrame (방향은 기준틀)
	local function site(key, size)
		local lx, lz = S.OUT[key][1], S.OUT[key][2]
		local p = (frame * CFrame.new(lx, 0, lz)).Position
		-- 둘레 다섯 점의 땅 높이 가운데 값으로 다진다
		local hs = {}
		for _, o in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			local q = (frame * CFrame.new(lx + o[1] * size / 3, 0, lz + o[2] * size / 3)).Position
			table.insert(hs, groundY(q.X, q.Z))
		end
		table.sort(hs)
		local y = hs[3]
		local c = CFrame.new(p.X, y, p.Z) * (frame - frame.Position)
		T:FillBlock(c * CFrame.new(0, -6, 0), Vector3.new(size, 12, size), Mat.Ground)
		T:FillBlock(c * CFrame.new(0, 30, 0), Vector3.new(size, 60, size), Mat.Air)
		-- 가장자리를 둘레 땅과 이어지게 조금 넓게 모래 비탈
		T:FillBlock(c * CFrame.new(0, -8, 0), Vector3.new(size + 16, 10, size + 16), Mat.Sand)
		table.insert(out, string.format("%s Vector3.new(%.0f, 0, %.0f)", key, p.X, p.Z))
		return c
	end
	local function house(c, w, d, h, wall, title)
		P(m, Vector3.new(w + 2, 1.4, d + 2), c * CFrame.new(0, 0.7, 0), DARK, Mat.Basalt, "HouseBase")
		P(m, Vector3.new(w, h, d), c * CFrame.new(0, 1.4 + h / 2, 0), wall, Mat.Wood, "House")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1, h, 1), c * CFrame.new(sx * (w / 2 - 0.2), 1.4 + h / 2, -d / 2 - 0.3), BLACK, Mat.Wood, "HousePillar")
		end
		P(m, Vector3.new(3.4, h * 0.7, 0.4), c * CFrame.new(0, 1.4 + h * 0.35, -d / 2 - 0.1), Color3.fromRGB(30, 14, 14), Mat.Wood, "HouseDoor")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(2.4, 2, 0.3), c * CFrame.new(sx * w / 3.2, 1.4 + h * 0.6, -d / 2 - 0.1), Color3.fromRGB(230, 200, 150), Mat.Neon, "HouseWindow").Transparency = 0.4
		end
		roof(m, c * CFrame.new(0, 1.4 + h, 0), w + 4, d + 4, 4.5, BLACK)
		lantern(m, c * CFrame.new(w / 2 - 1, 1.4 + h - 1.5, -d / 2 - 1.2), RED)
		if title then
			sign(m, c * CFrame.new(0, 1.4 + h - 1.4, -d / 2 - 0.4), Vector3.new(5, 1.6, 0.3), title, BLACK, Color3.fromRGB(230, 180, 70))
		end
	end
	local function tagAt(c, text, sub)
		local t = P(m, Vector3.new(1, 1, 1), c * CFrame.new(0, 24, 0), BLACK, Mat.SmoothPlastic, "RegionTag")
		t.Transparency, t.CanCollide, t.CanQuery = 1, false, false
		nameTag(t, text, sub, 0, 150)
	end
	local function bones(c, n)
		for _ = 1, n do
			local q = c * CFrame.new(rnd:NextNumber(-3, 3), 0.2, rnd:NextNumber(-3, 3)) * CFrame.Angles(0, rnd:NextNumber(0, 6.3), math.rad(rnd:NextNumber(-8, 8))) -- 눕힌 뼈 (예전 Z 90°는 막대처럼 섰다)
			P(m, Vector3.new(rnd:NextNumber(1.6, 3), 0.35, 0.35), q, BONE, Mat.SmoothPlastic, "Bone", "cyl")
		end
		P(m, Vector3.new(1.1, 1, 1.2), c * CFrame.new(rnd:NextNumber(-2, 2), 0.5, rnd:NextNumber(-2, 2)), BONE, Mat.SmoothPlastic, "Skull", "ball")
	end

	---------------- 외성촌
	do
		local c = site("village", 110)
		-- 광장 판석 + 우물
		P(m, Vector3.new(34, 0.4, 34), c * CFrame.new(0, 0.2, 0), Color3.fromRGB(70, 64, 62), Mat.Slate, "Plaza")
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			P(m, Vector3.new(2.2, 2.6, 1.2), c * CFrame.new(math.cos(a) * 3.4, 1.3, math.sin(a) * 3.4) * CFrame.Angles(0, -a, 0), STONE, Mat.Slate, "WellStone")
		end
		P(m, Vector3.new(0.2, 6.2, 6.2), c * CFrame.new(0, 0.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(60, 10, 14), Mat.Glass, "WellWater", "cyl").Transparency = 0.2
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.6, 6, 0.6), c * CFrame.new(sx * 3.4, 3, 0), WOOD, Mat.Wood, "WellPost")
		end
		roof(m, c * CFrame.new(0, 6, 0), 8, 5, 2, BLACK)
		-- 집 여덟 채 (광장을 바라본다)
		local titles = { "酒", "藥", nil, "鐵", nil, "米", nil, "布" }
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2 + 0.2
			local hc = c * CFrame.new(math.cos(a) * 34, 0, math.sin(a) * 34)
			local face = CFrame.lookAt(hc.Position, c.Position * Vector3.new(1, 0, 1) + Vector3.new(0, hc.Y, 0))
			house(face, 12 + (i % 3) * 2, 9, 8 + (i % 2) * 2, i % 2 == 0 and Color3.fromRGB(86, 34, 32) or Color3.fromRGB(70, 56, 46), titles[i + 1])
		end
		-- 빨랫줄 깃발, 수레, 짐짝
		for i = 1, 6 do
			local q = c * CFrame.new(rnd:NextNumber(-14, 14), 0, rnd:NextNumber(-14, 14))
			local sz = rnd:NextNumber(1.6, 2.6)
			P(m, Vector3.new(sz, sz * 0.8, sz), q * CFrame.new(0, sz * 0.4, 0) * CFrame.Angles(0, rnd:NextNumber(0, 3), 0), Color3.fromRGB(140, 104, 70), Mat.WoodPlanks, "Crate")
		end
		for _, p in ipairs({ { 14, 14 }, { -14, -14 }, { 14, -14 }, { -14, 14 } }) do
			flag(m, c * CFrame.new(p[1], 0, p[2]), RED, 14)
		end
		tagAt(c, "외성촌 (外城村)", "마교도 마을 · Lv.26~30")
	end

	---------------- 연병장
	do
		local c = site("drill", 80)
		P(m, Vector3.new(62, 0.3, 42), c * CFrame.new(0, 0.15, 0), Color3.fromRGB(120, 96, 70), Mat.Ground, "DrillYard")
		-- 울타리
		for _, sz in ipairs({ -1, 1 }) do
			for x = -30, 30, 3 do
				P(m, Vector3.new(0.6, 4, 0.6), c * CFrame.new(x, 2, sz * 21), WOOD, Mat.Wood, "Fence")
			end
			P(m, Vector3.new(62, 0.4, 0.4), c * CFrame.new(0, 3.2, sz * 21), WOOD, Mat.Wood, "FenceRail")
		end
		for _, sx in ipairs({ -1, 1 }) do
			for z = -18, 18, 3 do
				if math.abs(z) > 4 then
					P(m, Vector3.new(0.6, 4, 0.6), c * CFrame.new(sx * 31, 2, z), WOOD, Mat.Wood, "Fence")
				end
			end
		end
		-- 허수아비 열둘 (두 줄)
		for i = 0, 5 do
			for _, sz in ipairs({ -8, 8 }) do
				local q = c * CFrame.new(-20 + i * 8, 0, sz)
				P(m, Vector3.new(0.8, 6, 0.8), q * CFrame.new(0, 3, 0), WOOD, Mat.Wood, "DummyPost")
				P(m, Vector3.new(4.4, 0.6, 0.6), q * CFrame.new(0, 4.6, 0), WOOD, Mat.Wood, "DummyArm")
				P(m, Vector3.new(2, 2.6, 1.4), q * CFrame.new(0, 3.8, 0), Color3.fromRGB(190, 160, 100), Mat.Fabric, "DummyBody")
				P(m, Vector3.new(1.4, 1.4, 1.4), q * CFrame.new(0, 5.8, 0), Color3.fromRGB(200, 170, 110), Mat.Fabric, "DummyHead", "ball")
			end
		end
		-- 북 단 + 병기대
		local st = c * CFrame.new(0, 0, 26)
		P(m, Vector3.new(14, 3, 8), st * CFrame.new(0, 1.5, 0), DARK, Mat.Basalt, "DrumStage")
		P(m, Vector3.new(3.4, 5, 5), st * CFrame.new(0, 5.2, 0) * CFrame.Angles(0, math.rad(90), math.rad(90)), Color3.fromRGB(150, 30, 26), Mat.Wood, "WarDrum", "cyl")
		roof(m, st * CFrame.new(0, 10, 0), 16, 10, 3, BLACK)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.6, 7, 0.6), st * CFrame.new(sx * 6.5, 6.5, -3.5), BLACK, Mat.Wood, "StagePost")
			P(m, Vector3.new(0.6, 7, 0.6), st * CFrame.new(sx * 6.5, 6.5, 3.5), BLACK, Mat.Wood, "StagePost")
			local rk = c * CFrame.new(sx * 26, 0, 14)
			P(m, Vector3.new(6, 0.4, 0.4), rk * CFrame.new(0, 4.4, 0), WOOD, Mat.Wood, "RackBar")
			for i = -2, 2 do
				P(m, Vector3.new(0.2, 5.4, 0.2), rk * CFrame.new(i * 1.1, 2.7, 0.3) * CFrame.Angles(math.rad(-10), 0, 0), IRON, Mat.Metal, "RackSpear")
			end
			flag(m, c * CFrame.new(sx * 31, 0, -21), RED, 16)
			flag(m, c * CFrame.new(sx * 31, 0, 21), BLACK, 16)
		end
		tagAt(c, "연병장 (練兵場)", "마교 병사 훈련장 · Lv.27~30")
	end

	---------------- 혈지
	do
		local c = site("pond", 70)
		-- 못: 땅을 파고 검붉은 물을 채운다
		T:FillBlock(c * CFrame.new(0, -2, 0), Vector3.new(28, 4, 28), Mat.Air)
		T:FillCylinder(c * CFrame.new(0, -2, 0), 4, 15, Mat.Air)
		local water = P(m, Vector3.new(0.4, 30, 30), c * CFrame.new(0, -1.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(90, 6, 14), Mat.Glass, "BloodPool", "cyl")
		water.Transparency, water.CanCollide = 0.1, false
		local bed = P(m, Vector3.new(0.6, 30, 30), c * CFrame.new(0, -3.4, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(30, 4, 8), Mat.Slate, "PoolBed", "cyl")
		bed.CanCollide = true
		local mist = Instance.new("ParticleEmitter")
		mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
		mist.Color = ColorSequence.new(Color3.fromRGB(150, 20, 30), Color3.fromRGB(40, 4, 8))
		mist.Transparency = NumberSequence.new(0.6, 1)
		mist.Size = NumberSequence.new(4, 10)
		mist.Lifetime = NumberRange.new(3, 5)
		mist.Rate = 4
		mist.Speed = NumberRange.new(0.5, 1.5)
		mist.EmissionDirection = Enum.NormalId.Right
		mist.LightEmission = 0.2
		mist.Parent = water
		local pl = Instance.new("PointLight")
		pl.Color, pl.Range, pl.Brightness, pl.Shadows = Color3.fromRGB(255, 40, 40), 30, 1.4, false
		pl.Parent = water
		-- 둘레의 뼈 기둥 여덟 + 쇠사슬
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local q = c * CFrame.new(math.cos(a) * 19, 0, math.sin(a) * 19)
			P(m, Vector3.new(1.6, 9, 1.6), q * CFrame.new(0, 4.5, 0), BONE, Mat.SmoothPlastic, "BonePillar")
			P(m, Vector3.new(1.3, 1.2, 1.4), q * CFrame.new(0, 9.6, 0), BONE, Mat.SmoothPlastic, "Skull", "ball")
			local n = c * CFrame.new(math.cos(a + math.pi / 8) * 18.4, 6.4, math.sin(a + math.pi / 8) * 18.4)
			P(m, Vector3.new(0.3, 0.3, 7.4), n * CFrame.Angles(0, -(a + math.pi / 8), 0), IRON, Mat.Metal, "Chain")
			if i % 2 == 0 then
				bones(q * CFrame.new(0, 0, 3), 3)
			end
		end
		-- 제단: 못가의 계단 단 + 혈등
		local al = c * CFrame.new(0, 0, 24)
		P(m, Vector3.new(12, 1.4, 8), al * CFrame.new(0, 0.7, 0), STONE, Mat.Slate, "AltarStep")
		P(m, Vector3.new(7, 2, 5), al * CFrame.new(0, 2.4, 0), DARK, Mat.Basalt, "AltarTop")
		torch(m, al * CFrame.new(-7, 0, 0), Color3.fromRGB(210, 20, 30))
		torch(m, al * CFrame.new(7, 0, 0), Color3.fromRGB(210, 20, 30))
		tagAt(c, "혈지 (血池)", "피의 못 · Lv.26~30")
	end

	---------------- 뇌옥
	do
		local c = site("prison", 72)
		-- 감옥 본채: 두꺼운 돌벽 + 쇠창살 창
		local b = c * CFrame.new(0, 0, 14)
		P(m, Vector3.new(42, 1.6, 22), b * CFrame.new(0, 0.8, 0), DARK, Mat.Basalt, "PrisonBase")
		P(m, Vector3.new(40, 14, 20), b * CFrame.new(0, 8.6, 0), STONE, Mat.Basalt, "Prison")
		for i = -4, 4 do
			if i ~= 0 then
				local wc = b * CFrame.new(i * 4.2, 9, -10.1)
				P(m, Vector3.new(2.6, 3, 0.3), wc, Color3.fromRGB(14, 10, 12), Mat.SmoothPlastic, "PrisonWindow")
				for k = -1, 1 do
					P(m, Vector3.new(0.25, 3, 0.25), wc * CFrame.new(k * 0.8, 0, -0.2), IRON, Mat.Metal, "Bar")
				end
			end
		end
		P(m, Vector3.new(6, 9, 0.6), b * CFrame.new(0, 6.1, -10.2), Color3.fromRGB(44, 40, 42), Mat.Metal, "PrisonGate")
		for gx = -2, 2 do
			P(m, Vector3.new(0.3, 9, 0.3), b * CFrame.new(gx * 1.2, 6.1, -10.6), IRON, Mat.Metal, "Bar")
		end
		sign(m, b * CFrame.new(0, 12.6, -10.4), Vector3.new(8, 2.2, 0.3), "牢獄", BLACK, Color3.fromRGB(220, 60, 50))
		roof(m, b * CFrame.new(0, 15.6, 0), 46, 26, 5, BLACK)
		-- 마당의 쇠창살 우리 셋
		for i = -1, 1 do
			local q = c * CFrame.new(i * 13, 0, -12)
			P(m, Vector3.new(7, 0.6, 7), q * CFrame.new(0, 0.3, 0), IRON, Mat.Metal, "CageFloor")
			P(m, Vector3.new(7.4, 0.6, 7.4), q * CFrame.new(0, 7, 0), IRON, Mat.Metal, "CageTop")
			for k = -3, 3 do
				for _, sz in ipairs({ -1, 1 }) do
					P(m, Vector3.new(0.3, 6.4, 0.3), q * CFrame.new(k, 3.6, sz * 3.4), IRON, Mat.Metal, "Bar")
					P(m, Vector3.new(0.3, 6.4, 0.3), q * CFrame.new(sz * 3.4, 3.6, k), IRON, Mat.Metal, "Bar")
				end
			end
			bones(q * CFrame.new(0, 0.6, 0), 2)
		end
		-- 망루 + 화톳불
		local tw = c * CFrame.new(26, 0, -6)
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				P(m, Vector3.new(1.2, 16, 1.2), tw * CFrame.new(sx * 3, 8, sz * 3), WOOD, Mat.Wood, "TowerLeg")
			end
		end
		P(m, Vector3.new(8.4, 0.8, 8.4), tw * CFrame.new(0, 14, 0), WOOD, Mat.WoodPlanks, "TowerFloor")
		roof(m, tw * CFrame.new(0, 19, 0), 9.6, 9.6, 3, BLACK)
		torch(m, c * CFrame.new(-12, 0, 0))
		torch(m, c * CFrame.new(12, 0, 0))
		tagAt(c, "뇌옥 (牢獄)", "마교 감옥 · Lv.27~30")
	end

	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = d.Name ~= "Bone" and d.Name ~= "Skull" and d.Name ~= "Chain"
			if d.Size.Magnitude < 2.5 then
				d.CastShadow = false
				d.CanCollide = false
			end
		end
	end
	return "outskirts ok: " .. #m:GetDescendants() .. " | " .. table.concat(out, " | ")
end

---------------------------------------------------------------- 마교 가는 길
-- 서역 야영지(xiyu.pos)에서 총단 정문(mogyo.pos)까지 곧게 뻗은 길을 따라 세운다.
--   t = 길 위 비율(0 야영지 → 1 총단), o = 길에서 옆으로 떨어진 거리(+ 북쪽)
--   0.15 경계 표석   0.25~0.95 혈등(붉은 등) 행렬   0.45 버려진 대상 행렬(떠돌이 약장수)
--   0.62 천마관(天魔關) 요새: 돌 성벽 + 쌍탑 관문루 + 각루 + 병영   0.8 혈제단(血祭壇)
S.ROAD = { checkpoint = 0.62, caravan = 0.45, caravanSide = -20 }
function S.roadFrame()
	local W = wm()
	local A, B
	for _, r in ipairs(W.regions) do
		if r.id == "xiyu" then
			A = r.pos
		elseif r.id == "mogyo" then
			B = r.pos
		end
	end
	local d = Vector3.new(B.X - A.X, 0, B.Z - A.Z)
	local u = d.Unit
	local side = Vector3.new(-u.Z, 0, u.X)
	return function(t, o)
		local p = A + d * t + side * (o or 0)
		return Vector3.new(p.X, 0, p.Z)
	end, u, side
end

function S.road()
	local at, u, side = S.roadFrame()
	local f = folder()
	local old = f:FindFirstChild("마교 가는 길")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "마교 가는 길"
	m.Parent = f
	local STONE = Color3.fromRGB(70, 62, 60)
	local DARK = Color3.fromRGB(34, 28, 30)
	local RED = Color3.fromRGB(150, 22, 28)
	local WOOD = Color3.fromRGB(78, 54, 38)
	local BONE = Color3.fromRGB(226, 214, 190)
	local yaw = math.atan2(-u.X, -u.Z) -- 길 방향(총단 쪽)을 앞으로
	local function frameAt(t, o, extraYaw)
		local p = at(t, o)
		return CFrame.new(p.X, groundY(p.X, p.Z), p.Z) * CFrame.Angles(0, yaw + (extraYaw or 0), 0)
	end
	local rnd = Random.new(77)
	local function bones(cf, n)
		for i = 1, n do
			local c = cf * CFrame.new(rnd:NextNumber(-3, 3), 0.2, rnd:NextNumber(-3, 3)) * CFrame.Angles(0, rnd:NextNumber(0, 6.3), math.rad(rnd:NextNumber(-8, 8))) -- 눕힌 뼈
			P(m, Vector3.new(rnd:NextNumber(1.6, 3), 0.35, 0.35), c, BONE, Mat.SmoothPlastic, "Bone", "cyl")
		end
		P(m, Vector3.new(1.1, 1, 1.2), cf * CFrame.new(rnd:NextNumber(-2, 2), 0.5, rnd:NextNumber(-2, 2)), BONE, Mat.SmoothPlastic, "Skull", "ball")
	end

	-- 1) 경계 표석: "此去天魔神敎 生死自負" (여기부터 천마신교, 목숨은 스스로 책임진다)
	do
		local cf = frameAt(0.15, -11, math.pi / 2) -- 남쪽 (북쪽은 모래 언덕)
		P(m, Vector3.new(6, 1.4, 3), cf * CFrame.new(0, 0.7, 0), STONE, Mat.Slate, "SteleBase")
		local st = sign(m, cf * CFrame.new(0, 5.6, 0) * CFrame.Angles(0, math.pi / 2, 0), Vector3.new(4, 8.6, 1.6), "此去天魔神敎\n生死自負", DARK, Color3.fromRGB(220, 50, 40))
		st.Material = Mat.Slate
		st.Name = "Stele"
		P(m, Vector3.new(5, 0.8, 2.2), cf * CFrame.new(0, 10.3, 0), RED, Mat.Slate, "SteleCap")
		bones(cf * CFrame.new(0, 0, 4), 5)
		flag(m, cf * CFrame.new(3.6, 0, -2), RED, 11)
	end

	-- 2) 혈등 행렬: 길 양쪽에 번갈아 선 돌기둥 붉은 등
	local k = 0
	for t = 0.25, 0.96, 0.075 do
		k += 1
		local o = (k % 2 == 0) and 8.5 or -8.5
		local cf = frameAt(t, o)
		P(m, Vector3.new(1.4, 8, 1.4), cf * CFrame.new(0, 4, 0), DARK, Mat.Basalt, "LanternPost")
		P(m, Vector3.new(3, 0.6, 0.6), cf * CFrame.new(0, 8, 0), DARK, Mat.Wood, "LanternArm")
		local l = lantern(m, cf * CFrame.new(o > 0 and -1.2 or 1.2, 6.2, 0), RED)
		l.Name = "BloodLantern"
		if k % 3 == 0 then
			bones(cf * CFrame.new(0, 0, 2.5), 2)
		end
	end

	-- 3) 버려진 대상 행렬: 뒤집힌 수레, 흩어진 짐짝, 찢긴 천막, 낙타 뼈 (떠돌이 약장수가 짐을 뒤지고 있다)
	do
		local cf = frameAt(S.ROAD.caravan, S.ROAD.caravanSide)
		local function cart(c, tilt)
			c = c * CFrame.Angles(0, 0, math.rad(tilt))
			P(m, Vector3.new(6, 0.6, 9), c * CFrame.new(0, 1.8, 0), WOOD, Mat.WoodPlanks, "CartBed")
			for _, sx in ipairs({ -1, 1 }) do
				P(m, Vector3.new(0.5, 3, 9), c * CFrame.new(sx * 3, 2.9, 0), WOOD, Mat.WoodPlanks, "CartSide")
				local w = P(m, Vector3.new(0.6, 3.6, 3.6), c * CFrame.new(sx * 3.4, 1.8, 2.6), DARK, Mat.Wood, "Wheel", "cyl")
				w.CFrame = c * CFrame.new(sx * 3.4, 1.8, 2.6)
			end
			P(m, Vector3.new(0.5, 0.5, 6), c * CFrame.new(0, 1.6, -7), WOOD, Mat.Wood, "CartShaft")
		end
		cart(cf * CFrame.new(-4, 0, 0) * CFrame.Angles(0, 0.4, 0), 24)
		cart(cf * CFrame.new(9, -0.6, 6) * CFrame.Angles(0, -0.9, 0), -70)
		for i = 1, 9 do
			local c = cf * CFrame.new(rnd:NextNumber(-10, 14), 0, rnd:NextNumber(-8, 10)) * CFrame.Angles(0, rnd:NextNumber(0, 6.3), math.rad(rnd:NextNumber(-20, 20)))
			local sz = rnd:NextNumber(1.6, 2.8)
			P(m, Vector3.new(sz, sz * 0.8, sz), c * CFrame.new(0, sz * 0.4, 0), i % 3 == 0 and Color3.fromRGB(150, 110, 70) or WOOD, Mat.WoodPlanks, "Crate")
		end
		-- 찢긴 천막
		P(m, Vector3.new(0.4, 7, 0.4), cf * CFrame.new(-12, 3.5, -6), WOOD, Mat.Wood, "TentPole")
		P(m, Vector3.new(0.4, 5, 0.4), cf * CFrame.new(-4, 2.5, -10), WOOD, Mat.Wood, "TentPole")
		P(m, Vector3.new(9, 0.2, 7), cf * CFrame.new(-8, 4.6, -8) * CFrame.Angles(math.rad(18), 0.5, math.rad(12)), Color3.fromRGB(196, 170, 130), Mat.Fabric, "TornCloth")
		P(m, Vector3.new(6, 0.2, 4), cf * CFrame.new(5, 0.2, -6) * CFrame.Angles(0, 0.8, 0), Color3.fromRGB(150, 60, 50), Mat.Fabric, "Rug")
		bones(cf * CFrame.new(14, 0, -4), 7) -- 낙타
		bones(cf * CFrame.new(-6, 0, 9), 4)
		-- 꺼져 가는 모닥불 (약장수 옆)
		local fireCf = cf * CFrame.new(2, 0, -2)
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			P(m, Vector3.new(0.9, 0.6, 0.9), fireCf * CFrame.new(math.cos(a) * 1.4, 0.3, math.sin(a) * 1.4), STONE, Mat.Rock, "FireStone")
		end
		local logs = P(m, Vector3.new(0.6, 0.6, 2.4), fireCf * CFrame.new(0, 0.4, 0) * CFrame.Angles(0, 0.6, 0), DARK, Mat.Wood, "Log")
		local fire = Instance.new("Fire")
		fire.Size = 3
		fire.Heat = 5
		fire.Color = Color3.fromRGB(255, 130, 60)
		fire.Parent = logs
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 140, 70)
		light.Range = 16
		light.Brightness = 1.2
		light.Shadows = false
		light.Parent = logs
	end

	-- 4) 천마관(天魔關) 요새: 길을 가로막은 돌 성벽(폭 170, 높이 22) + 쌍탑 관문루 + 양끝 각루 + 안쪽(총단 쪽) 병영 둘·망루·연무 마당
	--   땅이 고르지 않아 성벽은 8칸씩 그 자리 땅 높이에 맞춰 세우고 아래를 10만큼 묻는다
	do
		local cf = frameAt(S.ROAD.checkpoint, 0)
		local gy = cf.Y
		local BLACKS = Color3.fromRGB(46, 40, 42)
		local function ground(x, z)
			local p = (cf * CFrame.new(x, 0, z)).Position
			return groundY(p.X, p.Z)
		end
		local function lc(x, z, yy)
			local p = (cf * CFrame.new(x, 0, z)).Position
			return CFrame.new(p.X, (yy or ground(x, z)), p.Z) * (cf - cf.Position)
		end
		local WH = 22
		-- 성벽 (관문 자리 |x| < 12 는 비운다)
		for _, dir in ipairs({ -1, 1 }) do
			for x = 12, 84, 8 do
				local c = lc(dir * (x + 4), 0)
				P(m, Vector3.new(8.2, WH + 10, 6), c * CFrame.new(0, WH / 2 - 5, 0), STONE, Mat.Basalt, "FortWall")
				P(m, Vector3.new(8.4, 1.4, 6.6), c * CFrame.new(0, WH * 0.6, 0), DARK, Mat.Basalt, "FortWallBand")
				P(m, Vector3.new(8.4, 1, 7.4), c * CFrame.new(0, WH + 0.5, 0), RED, Mat.Slate, "FortWallCap")
				for _, sz in ipairs({ -1, 1 }) do
					P(m, Vector3.new(3, 2.6, 1.4), c * CFrame.new(-2, WH + 2.3, sz * 3), STONE, Mat.Basalt, "FortMerlon")
					P(m, Vector3.new(3, 2.6, 1.4), c * CFrame.new(2.2, WH + 2.3, sz * 3), STONE, Mat.Basalt, "FortMerlon")
				end
			end
			-- 각루 (성벽 끝)
			local t = lc(dir * 92, 0)
			P(m, Vector3.new(14, WH + 20, 14), t * CFrame.new(0, (WH + 10) / 2, 0), STONE, Mat.Basalt, "FortTower")
			P(m, Vector3.new(14.6, 2, 14.6), t * CFrame.new(0, WH + 2, 0), RED, Mat.Slate, "FortTowerBand")
			P(m, Vector3.new(16, 1.2, 16), t * CFrame.new(0, WH + 20.6, 0), DARK, Mat.Basalt, "FortTowerTop")
			for _, q in ipairs({ { -5.5, -5.5 }, { 5.5, -5.5 }, { -5.5, 5.5 }, { 5.5, 5.5 } }) do
				P(m, Vector3.new(1.4, 8, 1.4), t * CFrame.new(q[1], WH + 25, q[2]), BLACKS, Mat.Wood, "FortTowerPost")
			end
			roof(m, t * CFrame.new(0, WH + 29, 0), 19, 19, 6, DARK)
			flag(m, t * CFrame.new(0, WH + 35, 0), RED, 10)
			torch(m, t * CFrame.new(0, WH + 21.2, -6))
		end
		-- 관문루: 쌍탑 + 아치 들보 + 2층 누각
		for _, sx in ipairs({ -1, 1 }) do
			local t = lc(sx * 16, 0, gy)
			P(m, Vector3.new(10, WH + 22, 12), t * CFrame.new(0, (WH + 22) / 2 - 6, 0), STONE, Mat.Basalt, "GateTower")
			P(m, Vector3.new(10.6, 2, 12.6), t * CFrame.new(0, WH - 2, 0), RED, Mat.Slate, "GateTowerBand")
			lantern(m, t * CFrame.new(-sx * 5.4, 14, -6.6), RED)
			lantern(m, t * CFrame.new(-sx * 5.4, 14, 6.6), RED)
			-- 활짝 열린 쇠 문짝
			local hinge = cf * CFrame.new(sx * 11, 0, -2) * CFrame.Angles(0, math.rad(sx * -75), 0)
			local door = P(m, Vector3.new(10, 18, 1.2), hinge * CFrame.new(-sx * 5, 9, 0), Color3.fromRGB(50, 30, 28), Mat.Metal, "FortDoor")
			for gx = -1, 1 do
				for gy2 = -2, 2 do
					P(m, Vector3.new(0.8, 0.8, 0.8), door.CFrame * CFrame.new(gx * 3, gy2 * 3.2, 0.8), Color3.fromRGB(200, 160, 70), Mat.Metal, "DoorStud", "ball")
				end
			end
		end
		P(m, Vector3.new(42, 6, 12), cf * CFrame.new(0, WH + 1, 0), STONE, Mat.Basalt, "GateArch")
		P(m, Vector3.new(42.6, 1.2, 12.6), cf * CFrame.new(0, WH - 1.6, 0), RED, Mat.Slate, "GateArchTrim")
		local gh = cf * CFrame.new(0, WH + 4, 0)
		P(m, Vector3.new(30, 9, 10), gh * CFrame.new(0, 4.5, 0), RED, Mat.Wood, "GateHall")
		for i = -3, 3 do
			P(m, Vector3.new(1.4, 9, 1.4), gh * CFrame.new(i * 4.6, 4.5, -5.4), BLACKS, Mat.Wood, "GateHallPillar")
			P(m, Vector3.new(1.4, 9, 1.4), gh * CFrame.new(i * 4.6, 4.5, 5.4), BLACKS, Mat.Wood, "GateHallPillar")
		end
		roof(m, gh * CFrame.new(0, 9, 0), 38, 17, 6, DARK)
		roof(m, gh * CFrame.new(0, 15, 0), 22, 11, 4.5, DARK)
		P(m, Vector3.new(16, 4, 7), gh * CFrame.new(0, 13, 0), RED, Mat.Wood, "GateHall2")
		local tablet = sign(m, cf * CFrame.new(0, WH + 1, 6.3) * CFrame.Angles(0, math.pi, 0), Vector3.new(14, 4, 0.4), "天魔關", Color3.fromRGB(30, 20, 22), Color3.fromRGB(230, 180, 70))
		tablet.Name = "GateTablet"
		local back = sign(m, cf * CFrame.new(0, WH + 1, -6.3), Vector3.new(14, 4, 0.4), "天魔關", Color3.fromRGB(30, 20, 22), Color3.fromRGB(230, 180, 70))
		back.Name = "GateTablet"
		for i = -2, 2 do
			lantern(m, gh * CFrame.new(i * 6, 7.5, 6.6), RED)
		end
		-- 관문 앞 거마창 + 효수대 (뼈)
		for _, o in ipairs({ -6, 6 }) do
			local c = cf * CFrame.new(o, 0, 14)
			for _, r in ipairs({ 40, -40 }) do
				P(m, Vector3.new(0.5, 0.5, 6), c * CFrame.new(0, 1.6, 0) * CFrame.Angles(math.rad(r), 0, 0), WOOD, Mat.Wood, "Chevaux")
			end
			P(m, Vector3.new(4, 0.5, 0.5), c * CFrame.new(0, 1.6, 0), WOOD, Mat.Wood, "ChevauxBar")
		end
		for _, o in ipairs({ -26, 26 }) do
			local c = lc(o, 12)
			P(m, Vector3.new(0.6, 10, 0.6), c * CFrame.new(0, 5, 0), WOOD, Mat.Wood, "Pike")
			P(m, Vector3.new(1.1, 1, 1.2), c * CFrame.new(0, 10.3, 0), BONE, Mat.SmoothPlastic, "Skull", "ball")
			bones(c * CFrame.new(0, 0, 1.5), 3)
		end
		-- 안쪽(총단 쪽, -Z): 병영 둘 + 망루 + 화톳불 + 짐 검사대
		local function barracks(c)
			P(m, Vector3.new(28, 2, 14), c * CFrame.new(0, 0, 0), DARK, Mat.Basalt, "BarracksBase")
			P(m, Vector3.new(26, 10, 12), c * CFrame.new(0, 6, 0), Color3.fromRGB(80, 30, 30), Mat.Wood, "Barracks")
			for i = -3, 3 do
				P(m, Vector3.new(1.2, 10, 1.2), c * CFrame.new(i * 4.2, 6, 6.4), BLACKS, Mat.Wood, "BarracksPillar")
			end
			P(m, Vector3.new(4, 7, 0.4), c * CFrame.new(0, 4.5, 6.2), Color3.fromRGB(30, 14, 14), Mat.Wood, "BarracksDoor")
			roof(m, c * CFrame.new(0, 11, 0), 32, 18, 5, DARK)
			lantern(m, c * CFrame.new(-8, 9, 7.6), RED)
			lantern(m, c * CFrame.new(8, 9, 7.6), RED)
		end
		for _, sx in ipairs({ -1, 1 }) do
			local x = sx * 44
			local by = ground(x, -26)
			T:FillBlock(lc(x, -26, by - 3), Vector3.new(34, 6, 20), Mat.Ground)
			T:FillBlock(lc(x, -26, by + 12), Vector3.new(34, 24, 20), Mat.Air)
			barracks(lc(x, -26, by + 1) * CFrame.Angles(0, math.pi, 0))
		end
		do
			local c = lc(-20, -48)
			for _, sx in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					P(m, Vector3.new(1.2, 18, 1.2), c * CFrame.new(sx * 3, 9, sz * 3), WOOD, Mat.Wood, "TowerLeg")
				end
			end
			P(m, Vector3.new(8.4, 0.8, 8.4), c * CFrame.new(0, 16, 0), WOOD, Mat.WoodPlanks, "TowerFloor")
			roof(m, c * CFrame.new(0, 21, 0), 9.6, 9.6, 3, DARK)
			flag(m, c * CFrame.new(0, 21, 0), RED, 9)
		end
		torch(m, lc(14, -18))
		torch(m, lc(-14, -18))
		P(m, Vector3.new(4, 2.6, 2), lc(-8, -10) * CFrame.new(0, 1.3, 0), WOOD, Mat.WoodPlanks, "InspectTable")
		local tag = P(m, Vector3.new(1, 1, 1), cf * CFrame.new(0, 52, 0), RED, Mat.SmoothPlastic, "RegionTag")
		tag.Transparency = 1
		tag.CanCollide = false
		nameTag(tag, "천마관 (天魔關)", "마교 관문 요새 · Lv.24~30", 0)
	end

	-- 5) 혈제단: 길 옆 둔덕의 붉은 불기둥과 뼈 더미, 둘레의 쇠사슬 기둥
	do
		local cf = frameAt(0.8, 24)
		P(m, Vector3.new(14, 1.4, 14), cf * CFrame.new(0, 0.7, 0), STONE, Mat.Slate, "AltarStep")
		P(m, Vector3.new(9, 1.4, 9), cf * CFrame.new(0, 2.1, 0), DARK, Mat.Basalt, "AltarTop")
		local bowl = P(m, Vector3.new(2, 5, 5), cf * CFrame.new(0, 3.8, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(40, 20, 20), Mat.Metal, "BloodBowl", "cyl")
		local fire = Instance.new("Fire")
		fire.Size = 9
		fire.Heat = 14
		fire.Color = Color3.fromRGB(210, 20, 30)
		fire.SecondaryColor = Color3.fromRGB(40, 0, 10)
		fire.Parent = bowl
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 40, 40)
		light.Range = 26
		light.Brightness = 1.6
		light.Shadows = false
		light.Parent = bowl
		for i = 1, 6 do
			local a = i / 6 * math.pi * 2
			local c = cf * CFrame.new(math.cos(a) * 9, 0, math.sin(a) * 9)
			P(m, Vector3.new(1.2, 6, 1.2), c * CFrame.new(0, 3, 0), DARK, Mat.Basalt, "ChainPost")
			P(m, Vector3.new(1.8, 0.6, 1.8), c * CFrame.new(0, 6.2, 0), RED, Mat.Slate, "ChainCap")
			local n = cf * CFrame.new(math.cos(a + math.pi / 6) * 8.6, 4.4, math.sin(a + math.pi / 6) * 8.6)
			P(m, Vector3.new(0.3, 0.3, 4.6), n * CFrame.Angles(0, -(a + math.pi / 6), 0), Color3.fromRGB(60, 56, 56), Mat.Metal, "Chain")
		end
		bones(cf * CFrame.new(4, 2.8, 3), 4)
		bones(cf * CFrame.new(-8, 0, -6), 5)
		flag(m, cf * CFrame.new(-5, 2.8, -5), RED, 10)
		flag(m, cf * CFrame.new(5, 2.8, -5), RED, 10)
	end

	for _, d in ipairs(m:GetDescendants()) do
		if d:IsA("BasePart") then
			d.CanQuery = d.Name ~= "Bone" and d.Name ~= "Skull" and d.Name ~= "Chain"
			if d.Size.Magnitude < 2.5 then
				d.CastShadow = false
				d.CanCollide = false
			end
		end
	end
	return "road ok: " .. #m:GetDescendants()
end

---------------------------------------------------------------- 마무리
---------------------------------------------------------------- 흑사곡 (2026-12-29 확장)
-- S.southTerrain() 다음에 실행: 협곡 입구 표석, 흑사채(마교 남부 분타 요새), 마불사 폐허, 혈랑곡
-- 마당 바닥은 지형(현무암·흙)으로 둔다: 스폰 지점은 지형 위에만 놓이므로 파트 바닥을 깔면 몬스터가 안 나온다
function S.south()
	local f = folder()
	local old = f:FindFirstChild("흑사곡")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "흑사곡"
	m.Parent = f
	local Q = S.SOUTH
	local BLACK = Color3.fromRGB(28, 24, 28)
	local STONE = Color3.fromRGB(62, 56, 58)
	local DARK = Color3.fromRGB(38, 34, 38)
	local RED = Color3.fromRGB(150, 22, 28)
	local DRED = Color3.fromRGB(96, 16, 22)
	local WOOD = Color3.fromRGB(78, 54, 38)
	local BONE = Color3.fromRGB(226, 214, 190)
	local IRON = Color3.fromRGB(60, 58, 62)
	local SANDROCK = Color3.fromRGB(120, 86, 62)
	local rnd = Random.new(2912)
	local out = {}

	-- 둘레 다섯 점의 땅 높이 가운데 값 + 그 높이로 다진 땅 (fill = 다질 너비, 0이면 다지지 않는다)
	local function site(pos, face, fill, mat)
		local hs = {}
		for _, o in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
			table.insert(hs, groundY(pos.X + o[1] * fill / 3, pos.Z + o[2] * fill / 3))
		end
		table.sort(hs)
		local y = hs[3]
		local c = CFrame.lookAt(Vector3.new(pos.X, y, pos.Z), Vector3.new(pos.X + face.X, y, pos.Z + face.Z))
		if fill > 0 then
			T:FillBlock(c * CFrame.new(0, -6, 0), Vector3.new(fill, 12, fill), mat or Mat.Ground)
			T:FillBlock(c * CFrame.new(0, 30, 0), Vector3.new(fill, 60, fill), Mat.Air)
			T:FillBlock(c * CFrame.new(0, -8, 0), Vector3.new(fill + 16, 10, fill + 16), Mat.Sand)
		end
		return c
	end
	local function on(x, z)
		-- 그 자리 땅에 붙인 CFrame (방향 없음)
		return CFrame.new(x, groundY(x, z), z)
	end
	local function tagAt(c, text, sub, dist)
		local t = P(m, Vector3.new(1, 1, 1), c * CFrame.new(0, 26, 0), BLACK, Mat.SmoothPlastic, "RegionTag")
		t.Transparency, t.CanCollide, t.CanQuery = 1, false, false
		nameTag(t, text, sub, 0, dist or 220)
	end
	local function bones(c, n)
		for _ = 1, n do
			-- 원기둥은 X축이 길이라 돌리지 않으면 땅에 눕는다 (Z로 90° 돌리면 막대처럼 선다)
			local q = c * CFrame.new(rnd:NextNumber(-3, 3), 0.2, rnd:NextNumber(-3, 3)) * CFrame.Angles(0, rnd:NextNumber(0, 6.3), math.rad(rnd:NextNumber(-8, 8)))
			P(m, Vector3.new(rnd:NextNumber(1.6, 3), 0.35, 0.35), q, BONE, Mat.SmoothPlastic, "Bone", "cyl")
		end
		P(m, Vector3.new(1.1, 1, 1.2), c * CFrame.new(rnd:NextNumber(-2, 2), 0.5, rnd:NextNumber(-2, 2)), BONE, Mat.SmoothPlastic, "Skull", "ball")
	end
	-- 지형 바위(혈랑곡 굴·바위)는 한 번만 쌓는다: S.south()를 다시 부르면 바위 위에 바위가 또 얹혀 커졌다
	--   (다시 쌓으려면 workspace.Terrain의 HeuksaRocks 속성을 지운다)
	local rocksDone = T:GetAttribute("HeuksaRocks")
	local function rock(pos, r)
		if not rocksDone then
			T:FillBall(pos, r, Mat.Basalt)
		end
	end
	-- 바위: 파트 상자 대신 지형 바위 덩이 (둥글게 겹쳐서)
	local function boulder(c, s)
		local p = c.Position
		rock(p + Vector3.new(0, s * 0.15, 0), s * 0.75)
		rock(p + Vector3.new(s * 0.45, s * 0.05, rnd:NextNumber(-0.3, 0.3) * s), s * 0.5)
	end
	local function deadTree(c, h)
		P(m, Vector3.new(1.2, h, 1.2), c * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(rnd:NextNumber(-6, 6))), Color3.fromRGB(58, 40, 34), Mat.Wood, "Trunk")
		for i = 1, 3 do
			local a = rnd:NextNumber(0, 6.3)
			P(m, Vector3.new(0.5, h * 0.45, 0.5), c * CFrame.new(math.cos(a) * 1.2, h * (0.55 + i * 0.1), math.sin(a) * 1.2) * CFrame.Angles(math.sin(a) * 0.8, 0, -math.cos(a) * 0.8), Color3.fromRGB(58, 40, 34), Mat.Wood, "Branch")
		end
	end

	---------------- 협곡 입구: 표석 + 길가 횃불
	do
		local c = site(Q.gate, Vector3.new(0, 0, 1), 0)
		local st = c * CFrame.new(14, 0, 0)
		P(m, Vector3.new(6, 1.2, 3), st * CFrame.new(0, 0.6, 0), DARK, Mat.Basalt, "SteleBase")
		P(m, Vector3.new(4, 9, 1.4), st * CFrame.new(0, 5.6, 0), STONE, Mat.Slate, "Stele")
		sign(m, st * CFrame.new(0, 6.2, -0.75) * CFrame.Angles(0, math.pi, 0), Vector3.new(3.2, 7, 0.1), "黑\n沙\n谷", BLACK, Color3.fromRGB(220, 60, 50))
		bones(st * CFrame.new(-4, 0, 2), 4)
		tagAt(c, "흑사곡 (黑沙谷)", "↓ 마교 남부 · Lv.25~30", 160)
		-- 길(입구 → 꺾이는 곳 → 요새 북문)을 따라 30마다 양옆에 횃불
		local pts = Q.route
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local u = d.Unit
			local side = Vector3.new(-u.Z, 0, u.X)
			for t = 20, d.Magnitude - 20, 45 do
				for _, sx in ipairs({ -1, 1 }) do
					local q = a + u * t + side * sx * 11
					torch(m, on(q.X, q.Z))
				end
			end
		end
	end

	---------------- 흑사채 (黑沙寨): 마교 남부 분타. 80x80 검은 돌담, 북문, 모서리 망루 넷, 병영 셋, 혈제단
	do
		local c = site(Q.fort, Vector3.new(0, 0, -1), 96, Mat.Ground)
		local HALF, H, TH = 40, 12, 3
		-- 담장 (북쪽 가운데 문 자리 16 비움)
		for side = 0, 3 do
			local rot = CFrame.Angles(0, side * math.pi / 2, 0)
			local w = c * rot * CFrame.new(0, 0, -HALF)
			-- 북문 16 + 동·서 담은 가운데가 무너진 틈 10 (남쪽은 병영이 등을 대고 있어 막힌 담 그대로)
			local gap = side == 1 or side == 3
			local segs = side == 0 and { { -HALF, -8 }, { 8, HALF } } or gap and { { -HALF, -5 }, { 5, HALF } } or { { -HALF, HALF } }
			for _, sg in ipairs(segs) do
				local len = sg[2] - sg[1]
				local mid = (sg[1] + sg[2]) / 2
				P(m, Vector3.new(len, H, TH), w * CFrame.new(mid, H / 2 - 1, 0), BLACK, Mat.Basalt, "FortWall")
				P(m, Vector3.new(len, 0.6, TH + 0.6), w * CFrame.new(mid, H - 0.7, 0), DRED, Mat.Basalt, "WallCap")
				for x = sg[1] + 2, sg[2] - 2, 5 do
					P(m, Vector3.new(2.2, 2, TH), w * CFrame.new(x, H + 0.6, 0), BLACK, Mat.Basalt, "Merlon")
				end
				if gap then
					-- 무너진 틈 가장자리에 굴러떨어진 돌덩이
					local edge = sg[1] == -HALF and sg[2] or sg[1]
					P(m, Vector3.new(3, 2.2, 2.6), w * CFrame.new(edge + (sg[1] == -HALF and 1 or -1) * 1.5, 1.1, rnd:NextNumber(-2, 2)) * CFrame.Angles(0, rnd:NextNumber(0, 3), rnd:NextNumber(-0.3, 0.3)), BLACK, Mat.Basalt, "Rubble")
				end
			end
		end
		-- 북문: 문루
		local g = c * CFrame.new(0, 0, -HALF)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(4, H + 6, 5), g * CFrame.new(sx * 10, (H + 6) / 2 - 1, 0), DARK, Mat.Basalt, "GatePillar")
			lantern(m, g * CFrame.new(sx * 10, H - 2, -3), RED)
			torch(m, g * CFrame.new(sx * 15, 0, -6))
		end
		P(m, Vector3.new(24, 3, 6), g * CFrame.new(0, H + 3.5, 0), BLACK, Mat.Basalt, "GateBeam")
		roof(m, g * CFrame.new(0, H + 5, 0), 26, 9, 4, BLACK)
		sign(m, g * CFrame.new(0, H + 3.5, -3.1) * CFrame.Angles(0, math.pi, 0), Vector3.new(11, 2.6, 0.2), "黑沙寨", BLACK, Color3.fromRGB(220, 60, 50))
		-- 부서진 문짝 하나 (쳐들어온 흔적)
		P(m, Vector3.new(7.5, 11, 0.8), g * CFrame.new(-4.5, 0.6, -6) * CFrame.Angles(math.rad(-84), math.rad(12), 0), WOOD, Mat.WoodPlanks, "BrokenDoor")
		-- 모서리 망루
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				local t = c * CFrame.new(sx * HALF, 0, sz * HALF)
				for _, ox in ipairs({ -3, 3 }) do
					for _, oz in ipairs({ -3, 3 }) do
						P(m, Vector3.new(1.2, 22, 1.2), t * CFrame.new(ox, 10, oz), WOOD, Mat.Wood, "TowerPost")
					end
				end
				P(m, Vector3.new(9, 1, 9), t * CFrame.new(0, 19, 0), WOOD, Mat.WoodPlanks, "TowerFloor")
				for _, e in ipairs({ { 0, -4.3, 9, 0.5 }, { 0, 4.3, 9, 0.5 }, { -4.3, 0, 0.5, 9 }, { 4.3, 0, 0.5, 9 } }) do
					P(m, Vector3.new(e[3], 2.4, e[4]), t * CFrame.new(e[1], 20.7, e[2]), WOOD, Mat.Wood, "TowerRail")
				end
				roof(m, t * CFrame.new(0, 24, 0), 10, 10, 3.5, BLACK)
				flag(m, t * CFrame.new(0, 27, 0), RED, 8)
				torch(m, t * CFrame.new(-sx * 5, 0, -sz * 5))
			end
		end
		-- 병영 셋 (남쪽 담장 앞, 북문을 바라본다)
		for i = -1, 1 do
			local b = c * CFrame.new(i * 24, 0, HALF - 9)
			local w, d, h = 18, 10, 8
			P(m, Vector3.new(w + 2, 1.2, d + 2), b * CFrame.new(0, 0.6, 0), DARK, Mat.Basalt, "BarrackBase")
			P(m, Vector3.new(w, h, d), b * CFrame.new(0, 1.2 + h / 2, 0), i == 0 and DRED or Color3.fromRGB(70, 50, 44), Mat.Wood, "Barrack")
			P(m, Vector3.new(3.4, 5.6, 0.4), b * CFrame.new(0, 1.2 + 2.8, -d / 2 - 0.1), Color3.fromRGB(30, 14, 14), Mat.Wood, "BarrackDoor")
			for _, sx in ipairs({ -1, 1 }) do
				P(m, Vector3.new(2.4, 1.8, 0.3), b * CFrame.new(sx * 5.5, 1.2 + 5, -d / 2 - 0.1), Color3.fromRGB(230, 170, 120), Mat.Neon, "BarrackWindow").Transparency = 0.4
			end
			roof(m, b * CFrame.new(0, 1.2 + h, 0), w + 4, d + 4, 4.5, BLACK)
			lantern(m, b * CFrame.new(w / 2 - 1, 1.2 + h - 1.6, -d / 2 - 1.2), RED)
		end
		-- 혈제단 (마당 가운데): 3단 제단 + 붉은 불 + 둘레 혈등
		local a = c * CFrame.new(0, 0, 2)
		P(m, Vector3.new(14, 1, 14), a * CFrame.new(0, 0.5, 0), DARK, Mat.Basalt, "AltarStep")
		P(m, Vector3.new(9, 1, 9), a * CFrame.new(0, 1.5, 0), BLACK, Mat.Basalt, "AltarStep")
		local bowl = P(m, Vector3.new(2.4, 5, 5), a * CFrame.new(0, 3.2, 0) * CFrame.Angles(0, 0, math.rad(90)), IRON, Mat.Metal, "AltarBowl", "cyl")
		local fire = Instance.new("Fire")
		fire.Color = Color3.fromRGB(255, 50, 40)
		fire.SecondaryColor = Color3.fromRGB(80, 0, 10)
		fire.Size = 9
		fire.Heat = 14
		fire.Parent = bowl
		local light = Instance.new("PointLight")
		light.Color = Color3.fromRGB(255, 60, 40)
		light.Range = 28
		light.Brightness = 1.6
		light.Shadows = false
		light.Parent = bowl
		for i = 0, 3 do
			local q = a * CFrame.Angles(0, i * math.pi / 2 + math.pi / 4, 0) * CFrame.new(0, 0, 10)
			P(m, Vector3.new(0.8, 9, 0.8), q * CFrame.new(0, 4.5, 0), BLACK, Mat.Wood, "BannerPole")
			P(m, Vector3.new(0.2, 6, 2.6), q * CFrame.new(0, 5.2, 1.4), RED, Mat.Fabric, "Banner")
		end
		-- 병기대·짐짝·천막
		for _, sx in ipairs({ -1, 1 }) do
			local r0 = c * CFrame.new(sx * 30, 0, -14) * CFrame.Angles(0, math.rad(90 * sx), 0)
			P(m, Vector3.new(8, 0.6, 1), r0 * CFrame.new(0, 4, 0), WOOD, Mat.Wood, "RackBar")
			for _, x in ipairs({ -3.6, 3.6 }) do
				P(m, Vector3.new(0.7, 4.4, 0.7), r0 * CFrame.new(x, 2.2, 0), WOOD, Mat.Wood, "RackPost")
			end
			for j = -2, 2 do
				P(m, Vector3.new(0.25, 7, 0.25), r0 * CFrame.new(j * 1.4, 3.6, 0.3) * CFrame.Angles(math.rad(-10), 0, 0), IRON, Mat.Metal, "Spear")
			end
			-- 천막 (A자)
			local tc = c * CFrame.new(sx * 26, 0, 10)
			for _, s2 in ipairs({ -1, 1 }) do
				P(m, Vector3.new(10, 5, 3.4), tc * CFrame.new(0, 2.5, s2 * 1.7) * CFrame.Angles(0, s2 == 1 and math.pi or 0, 0), Color3.fromRGB(60, 34, 32), Mat.Fabric, "Tent", "wedge")
			end
			for k = 1, 3 do
				local sz = rnd:NextNumber(1.6, 2.6)
				P(m, Vector3.new(sz, sz * 0.8, sz), c * CFrame.new(sx * rnd:NextNumber(14, 22), sz * 0.4, rnd:NextNumber(-30, -20)) * CFrame.Angles(0, rnd:NextNumber(0, 3), 0), Color3.fromRGB(140, 104, 70), Mat.WoodPlanks, "Crate")
			end
		end
		tagAt(c * CFrame.new(0, 0, -HALF), "흑사채 (黑沙寨)", "마교 남부 분타 · Lv.26~30")
		table.insert(out, string.format("fort y %.1f", c.Y))
	end

	---------------- 마불사(魔佛寺) 폐허: 무너진 사원 + 마불 좌상
	do
		local c = site(Q.temple, Vector3.new(1, 0, 0), 60, Mat.Ground)
		local GREY = Color3.fromRGB(88, 82, 84)
		-- 기단 (계단 셋)
		P(m, Vector3.new(34, 1.6, 24), c * CFrame.new(0, 0.8, 8), GREY, Mat.Slate, "TempleBase")
		for i = 0, 2 do
			P(m, Vector3.new(10, 0.55, 1.6), c * CFrame.new(0, 0.28 + i * 0.55, -4.8 - (2 - i) * 1.6), GREY, Mat.Slate, "TempleStep")
		end
		-- 기둥: 앞줄 여섯 (부러진 것 섞어서), 쓰러진 기둥 둘
		for i = 0, 5 do
			local x = -14 + i * 5.6
			local broken = i == 1 or i == 4
			local h = broken and rnd:NextNumber(4, 7) or 14
			P(m, Vector3.new(h, 2, 2), c * CFrame.new(x, 1.6 + h / 2, -2) * CFrame.Angles(0, 0, math.rad(90)), DRED, Mat.Wood, "Pillar", "cyl")
			P(m, Vector3.new(2.8, 1, 2.8), c * CFrame.new(x, 2.1, -2), GREY, Mat.Slate, "PillarBase")
		end
		for _, d in ipairs({ { -10, -12, 30 }, { 9, -15, -20 } }) do
			P(m, Vector3.new(11, 2, 2), c * CFrame.new(d[1], 1, d[2]) * CFrame.Angles(0, math.rad(d[3]), 0), DRED, Mat.Wood, "FallenPillar", "cyl")
		end
		-- 반쯤 남은 지붕 (뒤쪽) + 땅에 떨어진 지붕 조각
		P(m, Vector3.new(30, 1.2, 12), c * CFrame.new(0, 15.6, 13), BLACK, Mat.Slate, "RoofSlab")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1.8, 14, 1.8), c * CFrame.new(sx * 13, 8.6, 18), DRED, Mat.Wood, "BackPillar")
		end
		P(m, Vector3.new(14, 4, 7), c * CFrame.new(-15, 2, -9) * CFrame.Angles(math.rad(-18), math.rad(25), math.rad(8)), BLACK, Mat.Slate, "RoofChunk", "wedge")
		P(m, Vector3.new(10, 3, 6), c * CFrame.new(16, 1.6, -7) * CFrame.Angles(math.rad(12), math.rad(-40), 0), BLACK, Mat.Slate, "RoofChunk", "wedge")
		-- 마불 좌상: 연꽃대 + 몸 + 머리 + 붉은 눈 + 손
		local b = c * CFrame.new(0, 1.6, 12)
		P(m, Vector3.new(3, 12, 12), b * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 60, 64), Mat.Slate, "Lotus", "cyl")
		P(m, Vector3.new(10, 6, 7), b * CFrame.new(0, 6, 0.5), Color3.fromRGB(52, 46, 52), Mat.Slate, "StatueLap")
		P(m, Vector3.new(7, 7, 5), b * CFrame.new(0, 11.5, 1), Color3.fromRGB(52, 46, 52), Mat.Slate, "StatueBody")
		P(m, Vector3.new(4.6, 4.6, 4.6), b * CFrame.new(0, 17, 1), Color3.fromRGB(52, 46, 52), Mat.Slate, "StatueHead", "ball")
		P(m, Vector3.new(2.2, 2.2, 2.2), b * CFrame.new(0, 19.4, 1), Color3.fromRGB(52, 46, 52), Mat.Slate, "StatueTopknot", "ball")
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.9, 0.35, 0.3), b * CFrame.new(sx * 0.95, 17.4, -1.3), Color3.fromRGB(255, 40, 40), Mat.Neon, "StatueEye")
			P(m, Vector3.new(2, 5, 2), b * CFrame.new(sx * 4.4, 10.6, 0.8) * CFrame.Angles(0, 0, math.rad(sx * 14)), Color3.fromRGB(52, 46, 52), Mat.Slate, "StatueArm")
		end
		P(m, Vector3.new(4, 1.2, 2.6), b * CFrame.new(0, 9.4, -1.6), Color3.fromRGB(52, 46, 52), Mat.Slate, "StatueHands")
		-- 금 간 자국 (붉은 빛 줄)
		P(m, Vector3.new(0.25, 5, 0.2), b * CFrame.new(1.2, 12, -1.55) * CFrame.Angles(0, 0, math.rad(18)), Color3.fromRGB(200, 30, 30), Mat.Neon, "StatueCrack")
		-- 향로 둘 (보랏빛 불)
		for _, sx in ipairs({ -1, 1 }) do
			local q = c * CFrame.new(sx * 7, 1.6, 4)
			local pot = P(m, Vector3.new(2.4, 3, 3), q * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), Color3.fromRGB(70, 56, 40), Mat.Metal, "Censer", "cyl")
			local fi = Instance.new("Fire")
			fi.Color = Color3.fromRGB(170, 60, 255)
			fi.SecondaryColor = Color3.fromRGB(40, 0, 60)
			fi.Size = 4
			fi.Heat = 6
			fi.Parent = pot
		end
		-- 둘레: 부서진 석등, 뼈, 마른 나무
		for i = 0, 5 do
			local a = i / 6 * math.pi * 2 + 0.3
			local q = c * CFrame.new(math.cos(a) * 32, 0, math.sin(a) * 30)
			local p = q.Position
			local g = on(p.X, p.Z)
			if i % 2 == 0 then
				P(m, Vector3.new(1.6, rnd:NextNumber(2, 4), 1.6), g * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(rnd:NextNumber(-12, 12))), GREY, Mat.Slate, "BrokenLamp")
				bones(g * CFrame.new(3, 0, 0), 3)
			else
				deadTree(g, rnd:NextNumber(9, 13))
			end
		end
		tagAt(c, "마불사 (魔佛寺)", "무너진 사원 · Lv.27~30")
	end

	---------------- 혈랑곡 (血狼谷): 바위 굴, 뼈 무더기, 마른 나무, 털린 수레
	do
		local c = site(Q.den, Vector3.new(-1, 0, 0), 0)
		-- 바위 굴 셋: 지형 바위 언덕 + 가운데를 바라보는 어두운 굴 입구
		for i = 0, 2 do
			local a = i / 3 * math.pi * 2 + 0.6
			local p = (c * CFrame.new(math.cos(a) * 34, 0, math.sin(a) * 34)).Position
			local g0 = on(p.X, p.Z)
			local face = CFrame.lookAt(g0.Position, Vector3.new(c.X, g0.Y, c.Z)) -- 앞(-Z) = 혈랑곡 가운데
			rock(face * CFrame.new(0, 2, 5).Position, 11)
			rock(face * CFrame.new(7, 0, 8).Position, 8)
			rock(face * CFrame.new(-7, 0, 8).Position, 8)
			-- 굴 입구 앞은 비운다 (바위 언덕 앞쪽을 파낸 자리)
			if not rocksDone then
				T:FillBlock(face * CFrame.new(0, 3.5, -4), Vector3.new(7, 7, 6), Mat.Air)
			end
			P(m, Vector3.new(6, 7, 0.4), face * CFrame.new(0, 3.5, -1.2), Color3.fromRGB(12, 8, 8), Mat.SmoothPlastic, "DenDark")
			bones(face * CFrame.new(0, 0, -7), 5)
		end
		-- 흩어진 바위·뼈·마른 나무
		for _ = 1, 12 do
			local a, r = rnd:NextNumber(0, 6.3), rnd:NextNumber(8, 55)
			local p = (c * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
			boulder(on(p.X, p.Z), rnd:NextNumber(3, 7))
		end
		for _ = 1, 6 do
			local a, r = rnd:NextNumber(0, 6.3), rnd:NextNumber(10, 50)
			local p = (c * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
			bones(on(p.X, p.Z), 4)
		end
		for _ = 1, 4 do
			local a, r = rnd:NextNumber(0, 6.3), rnd:NextNumber(20, 55)
			local p = (c * CFrame.new(math.cos(a) * r, 0, math.sin(a) * r)).Position
			deadTree(on(p.X, p.Z), rnd:NextNumber(8, 12))
		end
		-- 털린 수레 (바퀴 하나 빠진 채 기울어짐) + 찢긴 짐
		local cart = on(c.X - 12, c.Z + 8) * CFrame.Angles(0, 0.8, math.rad(12))
		P(m, Vector3.new(8, 1, 4), cart * CFrame.new(0, 2, 0), WOOD, Mat.WoodPlanks, "CartBed")
		P(m, Vector3.new(0.6, 3.6, 3.6), cart * CFrame.new(-2.5, 1.6, 2.2) * CFrame.Angles(0, math.rad(90), 0), Color3.fromRGB(70, 50, 36), Mat.Wood, "CartWheel", "cyl")
		P(m, Vector3.new(0.6, 3.6, 3.6), cart * CFrame.new(1, 0.3, -3.4) * CFrame.Angles(math.rad(80), math.rad(90), 0), Color3.fromRGB(70, 50, 36), Mat.Wood, "CartWheel", "cyl")
		for k = 1, 3 do
			P(m, Vector3.new(2.4, 1.4, 1.6), cart * CFrame.new(-3 + k * 1.8, 3.1, 0) * CFrame.Angles(0, k, 0), Color3.fromRGB(150, 120, 80), Mat.Fabric, "Sack")
		end
		tagAt(c, "혈랑곡 (血狼谷)", "혈랑 소굴 · Lv.25~28")
		T:SetAttribute("HeuksaRocks", true)
	end

	return "south ok " .. table.concat(out, ", ")
end

function S.finish()
	local WB = require(game.ServerStorage._WorldBuilder:Clone())
	local only = { xiyu = true, mogyo = true, heuksa = true }
	local a = WB.stations(only)
	local b = WB.spawns(only)
	local c = WB.bounds()
	return table.concat({ a, b, c }, " / ")
end

return S
