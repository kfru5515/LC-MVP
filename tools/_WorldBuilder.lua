-- 개발용: WorldMap 데이터로 지형과 건물을 생성한다 (Studio 편집 모드에서 실행)
local M = {}
local T = workspace.Terrain
local Mat = Enum.Material
local function wm() return require(game.ReplicatedStorage.WorldMap:Clone()) end

local function worldFolder(name)
	local w = workspace:FindFirstChild("World") or Instance.new("Folder")
	w.Name = "World" w.Parent = workspace
	local f = w:FindFirstChild(name) or Instance.new("Folder")
	f.Name = name f.Parent = w
	return f
end

---------------------------------------------------------------- 평야
function M.ground()
	local b = wm().bounds
	local bp = workspace:FindFirstChild("Baseplate") if bp then bp:Destroy() end
	T:Clear()
	local pad = 120
	local x0, x1, z0, z1 = b.minX - pad, b.maxX + pad, b.minZ - pad, b.maxZ + pad
	for x = x0, x1 - 1, 512 do
		for z = z0, z1 - 1, 512 do
			local sx, sz = math.min(512, x1 - x), math.min(512, z1 - z)
			T:FillBlock(CFrame.new(x + sx / 2, -8, z + sz / 2), Vector3.new(sx, 16, sz), Mat.Grass)
		end
		task.wait()
	end
	-- 낙양 광장
	T:FillCylinder(CFrame.new(0, -1.5, 0), 3, 62, Mat.Cobblestone)
	return "ground ok"
end

---------------------------------------------------------------- 길
local function routeOf(W, r)
	local pts = { Vector3.new(0, 0, 0) }
	for _, v in ipairs(r.via or {}) do table.insert(pts, v) end
	table.insert(pts, r.pos)
	return pts
end
M.routeOf = routeOf

function M.roads()
	local W = wm()
	for _, r in ipairs(W.regions) do
		if r.id ~= "luoyang" then
			local pts = routeOf(W, r)
			for i = 1, #pts - 1 do
				local a, b = pts[i], pts[i + 1]
				local mid, len = (a + b) / 2, (b - a).Magnitude
				local cf = CFrame.lookAt(Vector3.new(mid.X, -1.5, mid.Z), Vector3.new(b.X, -1.5, b.Z))
				T:FillBlock(cf, Vector3.new(12, 3, len + 12), Mat.Ground)
			end
		end
		task.wait()
	end
	return "roads ok"
end

---------------------------------------------------------------- 산
local function height(m, seed, x, z)
	local dx, dz = x - m.at.X, z - m.at.Z
	local d = math.sqrt(dx * dx + dz * dz) / m.radius
	if d >= 1 then return 0 end
	local bell = (1 - d * d) ^ 2
	local n = math.noise(x / 70 + seed, z / 70, 0.37) * 0.6 + math.noise(x / 28, z / 28 + seed, 1.71) * 0.3
	local h = m.height * bell * (1 + n * (m.sharp and 0.55 or 0.35))
	if m.sharp then
		-- 화산: 깎아지른 봉우리 여러 개
		h = h * (0.7 + 0.45 * math.abs(math.noise(x / 40, z / 40, seed + 3)))
	end
	return math.max(0, h)
end

local function matFor(m, y, h, top)
	local r = y / m.height
	if m.snow and r > 0.55 then return Mat.Snow end
	if m.desert then
		if r < 0.5 then return Mat.Sandstone end
		return Mat.Rock
	end
	if r < 0.18 then return Mat.Grass end
	if r < 0.4 then return Mat.LeafyGrass end
	if r < 0.75 then return Mat.Rock end
	return m.snow and Mat.Snow or Mat.Slate
end

function M.mountain(id)
	local W = wm()
	local r = W.byId[id]
	local m = r.mountain
	local seed = (#id * 13.7 + string.byte(id, 1)) % 50
	local R = m.radius
	local H = math.ceil((m.height * 1.5 + 8) / 4) * 4
	local x0 = math.floor((m.at.X - R) / 4) * 4
	local x1 = math.ceil((m.at.X + R) / 4) * 4
	local z0 = math.floor((m.at.Z - R) / 4) * 4
	local z1 = math.ceil((m.at.Z + R) / 4) * 4
	local TILE = 96
	local tiles = 0
	for tx = x0, x1 - 1, TILE do
		for tz = z0, z1 - 1, TILE do
			local tx1, tz1 = math.min(tx + TILE, x1), math.min(tz + TILE, z1)
			local nx, ny, nz = (tx1 - tx) / 4, H / 4, (tz1 - tz) / 4
			local mats, occ = table.create(nx), table.create(nx)
			local any = false
			for ix = 1, nx do
				local mx, ox = table.create(ny), table.create(ny)
				for iy = 1, ny do mx[iy] = table.create(nz, Mat.Air) ox[iy] = table.create(nz, 0) end
				for iz = 1, nz do
					local wx, wz = tx + (ix - 0.5) * 4, tz + (iz - 0.5) * 4
					local h = height(m, seed, wx, wz)
					if h > 0 then
						for iy = 1, ny do
							local yb = (iy - 1) * 4
							local o = math.clamp((h - yb) / 4, 0, 1)
							if o <= 0 then break end
							ox[iy][iz] = o
							mx[iy][iz] = matFor(m, yb, h)
							any = true
						end
					end
				end
				mats[ix], occ[ix] = mx, ox
			end
			if any then
				T:WriteVoxels(Region3.new(Vector3.new(tx, 0, tz), Vector3.new(tx1, H, tz1)), 4, mats, occ)
			end
			tiles += 1
			task.wait()
		end
	end
	return id .. " ok tiles=" .. tiles
end

function M.mountainPeak(id)
	local m = wm().byId[id].mountain
	local seed = (#id * 13.7 + string.byte(id, 1)) % 50
	local best, bp = 0, m.at
	for dx = -m.radius * 0.5, m.radius * 0.5, 8 do
		for dz = -m.radius * 0.5, m.radius * 0.5, 8 do
			local h = height(m, seed, m.at.X + dx, m.at.Z + dz)
			if h > best then best, bp = h, Vector3.new(m.at.X + dx, h, m.at.Z + dz) end
		end
	end
	return bp
end

---------------------------------------------------------------- 강·호수·다리
local function seg2(a, b, c, d)
	-- 2D 선분 교차 (x,z)
	local r = Vector2.new(b.X - a.X, b.Z - a.Z)
	local s = Vector2.new(d.X - c.X, d.Z - c.Z)
	local den = r.X * s.Y - r.Y * s.X
	if math.abs(den) < 1e-6 then return nil end
	local q = Vector2.new(c.X - a.X, c.Z - a.Z)
	local t = (q.X * s.Y - q.Y * s.X) / den
	local u = (q.X * r.Y - q.Y * r.X) / den
	if t >= 0 and t <= 1 and u >= 0 and u <= 1 then
		return Vector3.new(a.X + r.X * t, 0, a.Z + r.Y * t)
	end
end

function M.rivers()
	local W = wm()
	for _, rv in ipairs(W.rivers) do
		local pts = rv.points
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local mid, len = (a + b) / 2, (b - a).Magnitude
			local look = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Z), Vector3.new(b.X, 0, b.Z))
			T:FillBlock(look * CFrame.new(0, -2, 0), Vector3.new(rv.width + 24, 4, len + rv.width), Mat.Sand)
			T:FillBlock(look * CFrame.new(0, -12, 0), Vector3.new(rv.width + 6, 4, len + rv.width), Mat.Sand)
			T:FillBlock(look * CFrame.new(0, -5, 0), Vector3.new(rv.width, 10, len + rv.width), Mat.Air)
			T:FillBlock(look * CFrame.new(0, -5.5, 0), Vector3.new(rv.width, 9, len + rv.width), Mat.Water)
			task.wait()
		end
	end
	for _, lk in ipairs(W.lakes) do
		T:FillCylinder(CFrame.new(lk.at.X, -2, lk.at.Z), 4, lk.radius + 14, Mat.Sand)
		T:FillCylinder(CFrame.new(lk.at.X, -5, lk.at.Z), 10, lk.radius, Mat.Air)
		T:FillCylinder(CFrame.new(lk.at.X, -5.5, lk.at.Z), 9, lk.radius, Mat.Water)
	end
	return "rivers ok"
end

local function P(parent, size, cf, color, mat, name)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Name = name or "Part"
	p.Parent = parent
	return p
end
M.P = P

function M.bridges()
	local W = wm()
	local f = worldFolder("Bridges")
	f:ClearAllChildren()
	local WOOD, RAIL = Color3.fromRGB(140, 96, 60), Color3.fromRGB(110, 40, 34)
	local n = 0
	for _, r in ipairs(W.regions) do
		if r.id ~= "luoyang" then
			local pts = routeOf(W, r)
			for i = 1, #pts - 1 do
				for _, rv in ipairs(W.rivers) do
					for j = 1, #rv.points - 1 do
						local hit = seg2(pts[i], pts[i + 1], rv.points[j], rv.points[j + 1])
						if hit then
							local dir = (pts[i + 1] - pts[i]).Unit
							local cf = CFrame.lookAt(hit + Vector3.new(0, 0.6, 0), hit + Vector3.new(0, 0.6, 0) + dir)
							local L = rv.width + 30
							local m = Instance.new("Model") m.Name = "다리" m.Parent = f
							P(m, Vector3.new(14, 1.2, L), cf, WOOD, Mat.WoodPlanks, "Deck")
							for _, sx in ipairs({ -6.6, 6.6 }) do
								P(m, Vector3.new(0.6, 2.2, L), cf * CFrame.new(sx, 1.7, 0), RAIL, Mat.Wood, "Rail")
							end
							n += 1
						end
					end
				end
			end
		end
	end
	return "bridges " .. n
end

---------------------------------------------------------------- 건물
local TILE = Color3.fromRGB(58, 66, 70)
local WALL = Color3.fromRGB(236, 228, 208)
local STONE = Color3.fromRGB(176, 172, 160)

local function gable(parent, cf, w, d, h, color)
	-- 맞배지붕: 쐐기 두 개를 등지게
	for _, s in ipairs({ -1, 1 }) do
		local wd = Instance.new("WedgePart")
		wd.Anchored = true
		wd.Size = Vector3.new(w, h, d / 2)
		wd.CFrame = cf * CFrame.new(0, h / 2, s * d / 4) * CFrame.Angles(0, s == 1 and math.pi or 0, 0)
		wd.Color = color
		wd.Material = Mat.Slate
		wd.TopSurface = Enum.SurfaceType.Smooth
		wd.BottomSurface = Enum.SurfaceType.Smooth
		wd.Name = "Roof"
		wd.Parent = parent
	end
	P(parent, Vector3.new(w + 0.6, 0.8, 0.8), cf * CFrame.new(0, h + 0.2, 0), color, Mat.Slate, "Ridge")
end
M.gable = gable

local function sign(parent, cf, size, text, bg, fg)
	local p = P(parent, size, cf, bg, Mat.Wood, "Sign")
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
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

local function billboard(parent, adornee, text, sub, offsetY, maxDist)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(0, 220, 0, 52)
	g.StudsOffset = Vector3.new(0, offsetY or 0, 0)
	g.MaxDistance = maxDist or 260
	g.Adornee = adornee
	g.Parent = adornee
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.6, 0)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = Color3.fromRGB(255, 246, 220)
	t.TextStrokeColor3 = Color3.fromRGB(60, 36, 20)
	t.TextStrokeTransparency = 0
	t.Parent = g
	if sub then
		local s = t:Clone()
		s.Size = UDim2.new(1, 0, 0.4, 0)
		s.Position = UDim2.new(0, 0, 0.6, 0)
		s.Text = sub
		s.TextColor3 = Color3.fromRGB(255, 220, 140)
		s.Parent = g
	end
	return g
end

local function compound(parent, r, frame)
	local col = r.color or Color3.fromRGB(150, 50, 40)
	local pillar = Color3.fromRGB(160, 44, 36)
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end
	-- 바닥
	P(parent, Vector3.new(64, 0.6, 72), at(0, 0.3, 3), STONE, Mat.Slate, "Floor")
	-- 담장 (정문 쪽 가운데는 비움)
	local walls = {
		{ Vector3.new(66, 7, 2), at(0, 3.5, 39) },
		{ Vector3.new(2, 7, 72), at(-32, 3.5, 3) },
		{ Vector3.new(2, 7, 72), at(32, 3.5, 3) },
		{ Vector3.new(25, 7, 2), at(-19.5, 3.5, -33) },
		{ Vector3.new(25, 7, 2), at(19.5, 3.5, -33) },
	}
	for _, w in ipairs(walls) do
		local p = P(parent, w[1], w[2], WALL, Mat.Plaster, "Wall")
		P(parent, Vector3.new(w[1].X + 1, 1, w[1].Z + 1), w[2] * CFrame.new(0, 4, 0), TILE, Mat.Slate, "WallCap")
	end
	-- 산문 (정문)
	for _, x in ipairs({ -7, 7 }) do
		P(parent, Vector3.new(1.6, 11, 1.6), at(x, 5.5, -33), pillar, Mat.Wood, "GatePillar")
	end
	P(parent, Vector3.new(17, 1.4, 2), at(0, 11.2, -33), pillar, Mat.Wood, "Lintel")
	gable(parent, at(0, 11.9, -33), 20, 6, 2.6, TILE)
	sign(parent, at(0, 9, -34.2), Vector3.new(9, 2.4, 0.4), r.name, Color3.fromRGB(40, 30, 24))
	-- 본전
	P(parent, Vector3.new(32, 1.4, 20), at(0, 0.7, 22), STONE, Mat.Slate, "HallBase")
	P(parent, Vector3.new(26, 10, 14), at(0, 6.4, 23), col, Mat.SmoothPlastic, "Hall")
	for _, x in ipairs({ -12, -4, 4, 12 }) do
		P(parent, Vector3.new(1.2, 10, 1.2), at(x, 6.4, 15.4), pillar, Mat.Wood, "HallPillar")
	end
	gable(parent, at(0, 11.4, 23), 32, 20, 6, TILE)
	-- 본거지 대전 입구 (Hq 스크립트가 대전 안으로 순간이동)
	if r.hq then
		local door = P(parent, Vector3.new(6, 8, 0.6), at(0, 5.4, 15.9), Color3.fromRGB(210, 160, 90), Mat.Neon, "HqEntrance")
		door.Transparency = 0.55
		door.CanCollide = false
		door:SetAttribute("RegionId", r.id)
		-- "들어가기" 버튼은 게임 중에 Hq 스크립트가 붙인다
	end
	-- 곁채 둘
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(12, 7, 16), at(s * 21, 4, -4), WALL, Mat.Plaster, "SideHall")
		gable(parent, at(s * 21, 7.5, -4) * CFrame.Angles(0, math.pi / 2, 0), 18, 14, 4, TILE)
	end
	-- 깃발
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.5, 16, 0.5), at(s * 13, 8, -37), Color3.fromRGB(90, 60, 40), Mat.Wood, "FlagPole")
		P(parent, Vector3.new(0.15, 6, 3.2), at(s * 13, 12.5, -38.6) * CFrame.Angles(0, math.pi / 2, 0), col, Mat.Fabric, "Flag")
	end
end

local function shrine(parent, r, frame)
	-- 오악 명소: 정자 + 비석
	local function at(x, y, z) return frame * CFrame.new(x, y, z) end
	P(parent, Vector3.new(18, 1, 18), at(0, 0.5, 0), STONE, Mat.Slate, "Base")
	for _, x in ipairs({ -7, 7 }) do for _, z in ipairs({ -7, 7 }) do
		P(parent, Vector3.new(1, 9, 1), at(x, 5.5, z), Color3.fromRGB(160, 44, 36), Mat.Wood, "Post")
	end end
	gable(parent, at(0, 10, 0), 20, 20, 4, TILE)
	sign(parent, at(0, 3.5, -10), Vector3.new(6, 5, 1), r.name, Color3.fromRGB(120, 116, 108), Color3.fromRGB(40, 30, 24))
end

function M.villages()
	local W = wm()
	local f = worldFolder("Villages")
	f:ClearAllChildren()
	for _, r in ipairs(W.regions) do
		if r.id ~= "luoyang" then
			local toTown = Vector3.new(-r.pos.X, 0, -r.pos.Z)
			local frame = CFrame.lookAt(r.pos, r.pos + toTown)
			local m = Instance.new("Model")
			m.Name = r.name
			m:SetAttribute("RegionId", r.id)
			m.Parent = f
			if r.kind == "mountain" then
				shrine(m, r, frame)
			else
				compound(m, r, frame)
			end
			-- 이름표 (멀리서도 보이게)
			local anchor = P(m, Vector3.new(1, 1, 1), frame * CFrame.new(0, 24, -20), Color3.new(1, 1, 1), Mat.SmoothPlastic, "NameAnchor")
			anchor.Transparency = 1 anchor.CanCollide = false anchor.CanQuery = false anchor.CanTouch = false
			billboard(m, anchor, r.name, r.level, 0, 420)
			-- 산 이름표 (봉우리 위)
			if r.mountain then
				local peak = M.mountainPeak(r.id)
				local pa = P(m, Vector3.new(1, 1, 1), CFrame.new(peak + Vector3.new(0, 14, 0)), Color3.new(1, 1, 1), Mat.SmoothPlastic, "PeakAnchor")
				pa.Transparency = 1 pa.CanCollide = false pa.CanQuery = false pa.CanTouch = false
				billboard(m, pa, r.mountain.label or r.name, nil, 0, 900)
			end
		end
	end
	return "villages ok"
end

---------------------------------------------------------------- 역참 (쓰지 않음)
-- 빠른 이동은 순간이동 주문서(ServerScriptService.Teleport)로 바뀌어 역참 건물을 짓지 않는다.
-- 옛 역참 건물이 남아 있으면 지운다. 다시 짓고 싶으면 build = true 로 부른다.
-- only: { [지역id] = true } 를 주면 그 지역 역참만 다시 짓는다 (나머지는 그대로)
function M.stations(only, build)
	if not build then
		local old = workspace:FindFirstChild("World") and workspace.World:FindFirstChild("Stations")
		if old then
			old:Destroy()
		end
		return "stations removed (순간이동 주문서 사용)"
	end
	local W = wm()
	local f = worldFolder("Stations")
	if not only then
		f:ClearAllChildren()
	end
	for _, r in ipairs(W.regions) do
		if only and only[r.id] then
			local old = f:FindFirstChild("역참_" .. r.name)
			if old then
				old:Destroy()
			end
		end
		if not r.noStation and (not only or only[r.id]) then
			local pos = W.stationPos(r)
			local toTown = Vector3.new(-pos.X, 0, -pos.Z)
			local frame = (toTown.Magnitude > 1) and CFrame.lookAt(pos, pos + toTown) or CFrame.new(pos)
			local m = Instance.new("Model")
			m.Name = "역참_" .. r.name
			m.Parent = f
			local function at(x, y, z) return frame * CFrame.new(x, y, z) end
			P(m, Vector3.new(10, 0.6, 10), at(0, 0.3, 0), STONE, Mat.Slate, "Base")
			for _, x in ipairs({ -4, 4 }) do for _, z in ipairs({ -4, 4 }) do
				P(m, Vector3.new(0.8, 8, 0.8), at(x, 4.4, z), Color3.fromRGB(120, 80, 50), Mat.Wood, "Post")
			end end
			gable(m, at(0, 8.4, 0), 12, 12, 3, TILE)
			local post = P(m, Vector3.new(3, 4, 0.6), at(0, 2.6, 0), Color3.fromRGB(90, 60, 40), Mat.Wood, "StationPrompt")
			post:SetAttribute("StationId", r.id)
			sign(m, at(0, 3.6, -0.4), Vector3.new(2.6, 1.6, 0.2), "역참", Color3.fromRGB(40, 30, 24))
			local pp = Instance.new("ProximityPrompt")
			pp.ActionText = "역참 이용"
			pp.ObjectText = "역참 · " .. r.name
			pp.MaxActivationDistance = 10
			pp.RequiresLineOfSight = false
			pp.Parent = post
		end
	end
	return "stations ok"
end

---------------------------------------------------------------- 사냥터 스폰 지점
-- only: { [지역id] = true } 를 주면 그 지역 스폰 지점만 다시 만든다 (나머지는 그대로)
function M.spawns(only)
	-- 사냥터마다 몬스터 자리를 넓게 흩뜨린다: 반경 18~62 안에서 서로 16 이상 떨어지고,
	-- 평평한 땅(물·가파른 비탈·건물 위 제외)만 고른다. 시작하자마자 한데 뭉쳐 보이지 않게.
	-- 밀도: 몬스터 항목 하나당 낙양 시작 사냥터 2마리, 그 밖은 1.5마리 (여럿이 사냥해도 모자라지 않게)
	-- 피하는 곳: 마을 경계 45 안(성문 앞에서 바로 맞지 않게), 길 22 안, 문파 입구 40 안
	local W = wm()
	local WC = require(game:GetService("ReplicatedStorage"):WaitForChild("WorldConfig"))
	local f = workspace:FindFirstChild("SpawnPoints") or Instance.new("Folder")
	f.Name = "SpawnPoints"
	if only then
		for _, p in ipairs(f:GetChildren()) do
			if only[p:GetAttribute("Region")] then
				p:Destroy()
			end
		end
	else
		f:ClearAllChildren()
	end
	f.Parent = workspace
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	rp.FilterDescendantsInstances = { f }
	local roads, entrances = {}, {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			if d.Name == "HqEntrance" then
				table.insert(entrances, d.Position)
			elseif d.Name:lower():find("road") then
				table.insert(roads, d)
			end
		end
	end
	local tb = WC.townBounds
	local function blocked(x, z)
		local p = Vector3.new(x, 0, z)
		if math.max(math.abs(x - tb.center.X), math.abs(z - tb.center.Z)) - tb.half < 45 then
			return true
		end
		for _, e in ipairs(entrances) do
			if (Vector3.new(e.X, 0, e.Z) - p).Magnitude < 40 then
				return true
			end
		end
		for _, r in ipairs(roads) do
			local lp = r.CFrame:PointToObjectSpace(Vector3.new(x, r.Position.Y, z))
			if math.abs(lp.X) < r.Size.X / 2 + 22 and math.abs(lp.Z) < r.Size.Z / 2 + 22 then
				return true
			end
		end
		return false
	end
	local function groundOK(x, z)
		if blocked(x, z) then
			return nil
		end
		local r = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), rp)
		if not r or r.Instance ~= workspace.Terrain or r.Material == Mat.Water or r.Normal.Y < 0.88 then
			return nil
		end
		return r.Position.Y
	end
	local n, fallback = 0, 0
	for _, r in ipairs(W.regions) do
		for hi, h in ipairs((not only or only[r.id]) and r.hunt or {}) do
			local rnd = Random.new(#r.id * 97 + hi * 13)
			local placed = {}
			-- 몬스터 목록을 밀도만큼 늘린다 (앞에서부터 고르게 반복)
			local mult = r.kind == "town" and 2 or 1.5
			local list = {}
			local total = math.floor(#h.monsters * mult + 0.5)
			for i = 1, total do
				table.insert(list, h.monsters[(i - 1) % #h.monsters + 1])
			end
			for _, mid in ipairs(list) do
				local pos
				for _ = 1, 120 do
					local ang = rnd:NextNumber(0, math.pi * 2)
					local rad = rnd:NextNumber(18, 62)
					local x, z = h.at.X + math.cos(ang) * rad, h.at.Z + math.sin(ang) * rad
					local ok = true
					for _, q in ipairs(placed) do
						if (Vector3.new(x, 0, z) - Vector3.new(q.X, 0, q.Z)).Magnitude < 16 then
							ok = false
							break
						end
					end
					local y = ok and groundOK(x, z)
					if y then
						pos = Vector3.new(x, y + 1, z)
						break
					end
				end
				if not pos then
					fallback += 1 -- 알맞은 자리가 없으면 이 몬스터는 두지 않는다 (물·비탈·길 위에 억지로 두지 않게)
					continue
				end
				table.insert(placed, pos)
				local p = Instance.new("Part")
				p.Name = "SpawnPoint"
				p.Size = Vector3.new(2, 1, 2)
				p.Position = pos
				p.Anchored = true
				p.CanCollide = false
				p.CanQuery = false
				p.CanTouch = false
				p.Transparency = 1
				p:SetAttribute("Monster", mid)
				p:SetAttribute("Region", r.id)
				p.Parent = f
				n += 1
			end
		end
	end
	return "spawns " .. n .. " (skipped " .. fallback .. ")"
end

---------------------------------------------------------------- 경계
function M.bounds()
	local b = wm().bounds
	local f = worldFolder("Bounds")
	f:ClearAllChildren()
	local cx, cz = (b.minX + b.maxX) / 2, (b.minZ + b.maxZ) / 2
	local w, d = b.maxX - b.minX + 160, b.maxZ - b.minZ + 160
	local walls = {
		{ Vector3.new(w, 400, 4), CFrame.new(cx, 200, b.minZ - 80) },
		{ Vector3.new(w, 400, 4), CFrame.new(cx, 200, b.maxZ + 80) },
		{ Vector3.new(4, 400, d), CFrame.new(b.minX - 80, 200, cz) },
		{ Vector3.new(4, 400, d), CFrame.new(b.maxX + 80, 200, cz) },
	}
	for _, x in ipairs(walls) do
		local p = P(f, x[1], x[2], Color3.new(1, 1, 1), Mat.SmoothPlastic, "Boundary")
		p.Transparency = 1
	end
	return "bounds ok"
end

return M
