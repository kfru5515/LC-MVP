-- 개발용 (ServerStorage > _Landscape): 필드를 실제 중국 지도처럼 꾸민다 (Studio 편집 모드에서 실행)
--   local L = require(game.ServerStorage._Landscape)
--   L.sea()        -- 발해·동해 해안선 (지형을 깎아 바다·모래사장)
--   L.towns()      -- 장안·개봉·북평·성도·무창·소주 성읍 + 옥문관 (WorldMap.towns) + 둘레 밭·논
--   L.wall()       -- 만리장성 + 거용관 + 산해관 (WorldMap.greatWall)
--   L.roads()      -- 길가 가로수·이정표·객잔
--   L.hamlets()    -- 길가 농촌 마을 + 밭·논
--   L.rivers()     -- 황하·장강 돛단배와 나루
--   L.biomes()     -- 파촉 대숲, 강남 버드나무·연못, 서역 낙타 행렬·봉수대, 화북 양 떼
--   L.all()        -- 위 전부 (각 단계는 workspace.World.Landscape.<이름>을 지우고 다시 짓는다)
-- 지을 자리는 산·본거지·사냥터·길·강을 피해 평평한 땅을 찾아 정한다.

local L = {}
local Mat = Enum.Material
local T = workspace.Terrain

local function wm()
	return require(game.ReplicatedStorage.WorldMap:Clone())
end
local function SB()
	return require(game.ServerStorage._SectBuilder:Clone())
end
local function FO()
	return require(game.ServerStorage._Foliage:Clone())
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local GOLD = rgb(214, 170, 70)
local LACQUER = rgb(150, 40, 32)
local STONE = rgb(160, 156, 146)
local STONE_D = rgb(108, 104, 98)
local WOOD = rgb(120, 82, 52)
local WOOD_D = rgb(66, 44, 30)
local TILE = rgb(66, 70, 76)
local CLOTH = rgb(232, 220, 190)

local STYLE = {
	north = { wall = rgb(140, 132, 120), wallMat = Mat.Brick, body = rgb(190, 172, 146), bodyMat = Mat.Brick, roof = rgb(70, 74, 80), col = LACQUER, floor = Mat.Cobblestone },
	south = { wall = rgb(150, 140, 126), wallMat = Mat.Brick, body = rgb(220, 206, 178), bodyMat = Mat.Plaster, roof = rgb(64, 66, 70), col = LACQUER, floor = Mat.Cobblestone },
	sichuan = { wall = rgb(168, 146, 112), wallMat = Mat.Sandstone, body = rgb(150, 108, 70), bodyMat = Mat.Wood, roof = rgb(58, 60, 62), col = WOOD_D, floor = Mat.Ground },
	jiangnan = { wall = rgb(236, 234, 226), wallMat = Mat.Plaster, body = rgb(238, 236, 228), bodyMat = Mat.Plaster, roof = rgb(46, 50, 56), col = WOOD_D, floor = Mat.Pavement, gable = true },
	fort = { wall = rgb(190, 160, 110), wallMat = Mat.Sandstone, body = rgb(186, 156, 112), bodyMat = Mat.Sandstone, roof = rgb(90, 80, 70), col = WOOD_D, floor = Mat.Ground },
}

---------------------------------------------------------------- 파트 도우미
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
-- 세로 원기둥
local function cyl(parent, d, h, cf, color, mat, name, small)
	return P(parent, Vector3.new(h, d, d), cf * CFrame.Angles(0, 0, math.rad(90)), color, mat, name, small, Enum.PartType.Cylinder)
end
local function ball(parent, d, cf, color, mat, name, small)
	return P(parent, Vector3.new(d, d, d), cf, color, mat, name, small, Enum.PartType.Ball)
end
local function model(parent, name, pivot)
	local m = Instance.new("Model")
	m.Name = name
	if pivot then
		m.WorldPivot = pivot
	end
	m.Parent = parent
	return m
end
local function surfaceText(part, face, text, color, bg)
	local g = Instance.new("SurfaceGui")
	g.Face = face or Enum.NormalId.Front
	local f = g.Face -- 옆면은 Z×Y, 윗면은 X×Z (2027-01-02)
	local w = (f == Enum.NormalId.Left or f == Enum.NormalId.Right) and part.Size.Z or part.Size.X
	local h = (f == Enum.NormalId.Top or f == Enum.NormalId.Bottom) and part.Size.Z or part.Size.Y
	g.CanvasSize = Vector2.new(w * 40, h * 40)
	g.LightInfluence = 0.3
	g.Parent = part
	local l = Instance.new("TextLabel")
	l.Size = UDim2.fromScale(1, 1)
	l.BackgroundTransparency = bg and 0 or 1
	l.BackgroundColor3 = bg or Color3.new()
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = color or GOLD
	l.Text = text
	l.Parent = g
end
local function nameTag(parent, pos, title, sub, maxDist)
	local a = P(parent, Vector3.new(1, 1, 1), CFrame.new(pos), Color3.new(), nil, "NameAnchor", true)
	a.Transparency = 1
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.new(0, 240, 0, 56)
	g.MaxDistance = maxDist or 700
	g.LightInfluence = 0
	g.Parent = a
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.62, 0)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.GothamBlack
	t.TextScaled = true
	t.TextColor3 = rgb(255, 236, 190)
	t.TextStrokeTransparency = 0.25
	t.TextStrokeColor3 = rgb(40, 26, 18)
	t.Text = title
	t.Parent = g
	if sub then
		local s = t:Clone()
		s.Position = UDim2.new(0, 0, 0.62, 0)
		s.Size = UDim2.new(1, 0, 0.38, 0)
		s.Font = Enum.Font.GothamBold
		s.TextColor3 = rgb(230, 196, 120)
		s.Text = sub
		s.Parent = g
	end
	return a
end

local function root(name)
	local w = workspace.World
	local f = w:FindFirstChild("Landscape")
	if not f then
		f = Instance.new("Folder")
		f.Name = "Landscape"
		f.Parent = w
	end
	local old = f:FindFirstChild(name)
	if old then
		old:Destroy()
	end
	local m = Instance.new("Folder")
	m.Name = name
	m.Parent = f
	return m
end

---------------------------------------------------------------- 땅 읽기
local trp = RaycastParams.new()
trp.FilterType = Enum.RaycastFilterType.Include
trp.FilterDescendantsInstances = { T }
-- 지형 높이 (물 위면 water = true)
local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), trp)
	if not r then
		return 0, Vector3.yAxis, true
	end
	return r.Position.Y, r.Normal, r.Material == Mat.Water
end
L.ground = ground

-- 피할 곳: 원 {x, z, r} / 선분 {a, b, r} / 대지 사각형
local AV
local function segDist(px, pz, a, b)
	local abx, abz = b.X - a.X, b.Z - a.Z
	local l2 = abx * abx + abz * abz
	local t = l2 > 0 and math.clamp(((px - a.X) * abx + (pz - a.Z) * abz) / l2, 0, 1) or 0
	local dx, dz = px - (a.X + abx * t), pz - (a.Z + abz * t)
	return math.sqrt(dx * dx + dz * dz)
end
L.segDist = segDist

local function routes(W)
	local list = {}
	for _, r in ipairs(W.regions) do
		if r.id ~= "luoyang" then
			local pts = { Vector3.zero }
			for _, v in ipairs(r.via or {}) do
				table.insert(pts, v)
			end
			table.insert(pts, r.pos)
			table.insert(list, { r = r, pts = pts })
		end
	end
	return list
end

local function buildAvoid()
	local W = wm()
	local A = { circles = {}, segs = {}, rects = {}, boxes = {}, W = W }
	local function c(x, z, r)
		table.insert(A.circles, { x, z, r })
	end
	c(0, 0, 150) -- 낙양성
	-- 평지 본거지는 실제 모델 크기로
	local flatBox = {}
	for _, v in ipairs(workspace.World.Villages:GetChildren()) do
		local id = v:GetAttribute("RegionId")
		local ok, cf, sz = pcall(function()
			return v:GetBoundingBox()
		end)
		if id and ok then
			-- 원(긴 변 절반)으로 잡으면 네모난 담 모서리가 빠져 밭이 담에 박힌다 → 실제 상자 그대로
			flatBox[id] = { cf, sz.X / 2 + 12, sz.Z / 2 + 12 }
		end
	end
	for _, r in ipairs(W.regions) do
		if r.hq and not r.terrace then
			local fb = flatBox[r.id]
			if fb then
				table.insert(A.boxes, fb)
			else
				c(r.pos.X, r.pos.Z, 125 * (W.HQ_SCALE or 1))
			end
		end
		if r.mountain then
			c(r.mountain.at.X, r.mountain.at.Z, r.mountain.radius * 0.85)
		end
		local t = W.terrace(r)
		if t then
			table.insert(A.rects, t)
			c(r.pos.X, r.pos.Z, 30)
		end
		if r.kind == "mountain" then
			c(r.pos.X, r.pos.Z, 40)
		end
		for _, h in ipairs(r.hunt or {}) do
			c(h.at.X, h.at.Z, 60)
		end
	end
	for _, rt in ipairs(routes(W)) do
		for i = 1, #rt.pts - 1 do
			table.insert(A.segs, { rt.pts[i], rt.pts[i + 1], 12, true })
		end
	end
	for _, rv in ipairs(W.rivers) do
		for i = 1, #rv.points - 1 do
			table.insert(A.segs, { rv.points[i], rv.points[i + 1], rv.width / 2 + 12 })
		end
	end
	for _, lk in ipairs(W.lakes or {}) do
		c(lk.at.X, lk.at.Z, lk.radius + 22)
	end
	local br = workspace.World:FindFirstChild("Bridges")
	if br then
		for _, m in ipairs(br:GetChildren()) do
			local p = m:GetPivot().Position
			c(p.X, p.Z, 36)
		end
	end
	-- 이미 지은 장식도 피한다
	local R = { Field = 17, Hamlet = 38, Inn = 20, Pavilion = 12, Grove = 9, LotusPond = 16, Beacon = 8 }
	local land = workspace.World:FindFirstChild("Landscape")
	if land then
		local towns = land:FindFirstChild("Towns")
		for _, t in ipairs(towns and towns:GetChildren() or {}) do
			local p = t:GetPivot().Position
			c(p.X, p.Z, t.Name == "yumen" and 40 or 62)
		end
		for _, d in ipairs(land:GetDescendants()) do
			if d:IsA("Model") and R[d.Name] then
				local p = d:GetPivot().Position
				c(p.X, p.Z, R[d.Name])
			end
		end
	end
	AV = A
	return A
end
L.buildAvoid = buildAvoid

-- 이미 지은 것도 피하도록 등록
local function occupy(x, z, r)
	table.insert(AV.circles, { x, z, r })
end

local function isFree(x, z, rad, ignoreRoads)
	local b = AV.W.bounds
	if x - rad < b.minX + 20 or x + rad > b.maxX - 20 or z - rad < b.minZ + 20 or z + rad > b.maxZ - 20 then
		return false
	end
	if AV.W.coastX and x + rad > AV.W.coastX(z) - 10 then
		return false
	end
	for _, c in ipairs(AV.circles) do
		local dx, dz = x - c[1], z - c[2]
		local rr = c[3] + rad
		if dx * dx + dz * dz < rr * rr then
			return false
		end
	end
	for _, bx in ipairs(AV.boxes) do
		local p = bx[1]:PointToObjectSpace(Vector3.new(x, bx[1].Y, z))
		if math.abs(p.X) < bx[2] + rad and math.abs(p.Z) < bx[3] + rad then
			return false
		end
	end
	-- ignoreRoads: 길 위에 걸쳐도 된다 (강은 언제나 피한다)
	for _, s in ipairs(AV.segs) do
		if not (ignoreRoads and s[4]) and segDist(x, z, s[1], s[2]) < s[3] + rad then
			return false
		end
	end
	for _, t in ipairs(AV.rects) do
		local p = t.gate:PointToObjectSpace(Vector3.new(x, 0, z))
		local rc = t.rect
		if p.X > rc[1] - 10 - rad and p.X < rc[2] + 10 + rad and p.Z > -20 - rad and p.Z < rc[4] + 10 + rad then
			return false
		end
	end
	return true
end
L.isFree = isFree

-- 반경 rad 안이 평평한가 (높이 차 tol 이하, 물 없음, 가파른 곳 없음) → 평균 높이
local function flat(x, z, rad, tol)
	local lo, hi, sum, n = math.huge, -math.huge, 0, 0
	for _, o in ipairs({ { 0, 0 }, { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 }, { 0.7, 0.7 }, { -0.7, 0.7 }, { 0.7, -0.7 }, { -0.7, -0.7 } }) do
		local y, nrm, water = ground(x + o[1] * rad, z + o[2] * rad)
		if water or nrm.Y < 0.94 then
			return nil
		end
		lo, hi, sum, n = math.min(lo, y), math.max(hi, y), sum + y, n + 1
	end
	if hi - lo > tol then
		return nil
	end
	return sum / n
end
L.flat = flat

-- (x, z) 근처에서 지을 수 있는 가장 가까운 곳
local function findSpot(x, z, rad, tol, search, ignoreRoads)
	for d = 0, search or 200, 12 do
		local steps = d == 0 and 1 or math.max(6, math.floor(d / 10))
		for k = 0, steps - 1 do
			local a = k / steps * math.pi * 2
			local px, pz = x + math.cos(a) * d, z + math.sin(a) * d
			if isFree(px, pz, rad, ignoreRoads) then
				local y = flat(px, pz, rad, tol)
				if y then
					return Vector3.new(px, y, pz)
				end
			end
		end
	end
end
L.findSpot = findSpot

-- 지형을 사각형으로 고른다 (top 높이까지 채우고 위는 비움)
local function levelTerrain(cf, w, d, top, mat)
	T:FillBlock(cf * CFrame.new(0, 10, 0) + Vector3.new(0, top - cf.Y, 0), Vector3.new(w, 20, d), Mat.Air)
	T:FillBlock(cf * CFrame.new(0, -4, 0) + Vector3.new(0, top - cf.Y, 0), Vector3.new(w, 8, d), mat)
end

local function clearNature(x, z, rad)
	local nature = workspace:FindFirstChild("Nature")
	if not nature then
		return
	end
	for _, m in ipairs(nature:GetChildren()) do
		local p = m:IsA("Model") and m:GetPivot().Position or (m:IsA("BasePart") and m.Position)
		if p and (Vector3.new(p.X, 0, p.Z) - Vector3.new(x, 0, z)).Magnitude < rad then
			m:Destroy()
		end
	end
end

---------------------------------------------------------------- 건물
local function roof(parent, cf, w, d, h, color)
	SB().hipRoof(parent, cf, w, d, h, color, nil, Mat.Slate)
end

-- 집 한 채 (cf: 바닥 가운데, 앞 = -Z 쪽에 문)
-- 다 지은 뒤 바닥 가운데를 기준으로 HOUSE_K배 키운다 (2026-12-29: 문 높이 4.4가 캐릭터 키 5보다 작아 집이 사람보다 작아 보였다)
local HOUSE_K = 1.35
local function house(parent, cf, w, d, h, st, rnd)
	local m = model(parent, "House", cf)
	P(m, Vector3.new(w + 0.8, 1, d + 0.8), cf * CFrame.new(0, -0.3, 0), STONE_D, Mat.Slate, "Base")
	P(m, Vector3.new(w, h + 1, d), cf * CFrame.new(0, (h - 1) / 2, 0), st.body, st.bodyMat, "Body")
	if not st.gable then
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.7, h, 0.7), cf * CFrame.new(sx * (w / 2 + 0.1), h / 2, -d / 2 - 0.1), st.col, Mat.Wood, "Post", true)
		end
	end
	P(m, Vector3.new(2.8, 4.4, 0.3), cf * CFrame.new(0, 2.2, -d / 2 - 0.12), WOOD_D, Mat.Wood, "Door", true)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(2.2, 1.8, 0.3), cf * CFrame.new(sx * w * 0.3, h * 0.6, -d / 2 - 0.12), st.gable and rgb(40, 40, 44) or rgb(120, 70, 44), Mat.Wood, "Window", true)
	end
	if st.gable then
		-- 강남 마두벽: 지붕 위로 솟은 계단식 흰 박공벽
		roof(m, cf * CFrame.new(0, h, 0), w + 1, d + 3, 2.4, st.roof)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.8, 4, d + 1), cf * CFrame.new(sx * (w / 2), h + 1.6, 0), st.body, Mat.Plaster, "HorseHeadWall")
			P(m, Vector3.new(1.4, 0.5, d + 1.6), cf * CFrame.new(sx * (w / 2), h + 3.7, 0), st.roof, Mat.Slate, "WallCap", true)
			P(m, Vector3.new(0.8, 2, d * 0.5), cf * CFrame.new(sx * (w / 2), h + 4.6, 0), st.body, Mat.Plaster, "HorseHeadStep")
			P(m, Vector3.new(1.4, 0.5, d * 0.5 + 0.6), cf * CFrame.new(sx * (w / 2), h + 5.7, 0), st.roof, Mat.Slate, "WallCap", true)
		end
	else
		roof(m, cf * CFrame.new(0, h, 0), w + 3, d + 3, 2.6 + rnd:NextNumber(0, 0.8), st.roof)
	end
	m:ScaleTo(HOUSE_K)
	m:SetAttribute("HouseScaled", HOUSE_K)
	return m
end

-- 노점 (차양 + 좌판 + 물건)
local CLOTHS = { rgb(170, 50, 40), rgb(60, 100, 140), rgb(200, 160, 70), rgb(70, 120, 80), rgb(150, 90, 140) }
local function stall(parent, cf, rnd)
	local m = model(parent, "Stall")
	P(m, Vector3.new(5, 2.2, 2.4), cf * CFrame.new(0, 1.1, 0), WOOD, Mat.Wood, "Counter")
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.4, 6, 0.4), cf * CFrame.new(sx * 2.6, 3, 1.4), WOOD_D, Mat.Wood, "Pole", true)
		P(m, Vector3.new(0.4, 5, 0.4), cf * CFrame.new(sx * 2.6, 2.5, -1.4), WOOD_D, Mat.Wood, "Pole", true)
	end
	P(m, Vector3.new(6, 0.25, 4), cf * CFrame.new(0, 5.6, 0) * CFrame.Angles(math.rad(-12), 0, 0), CLOTHS[rnd:NextInteger(1, #CLOTHS)], Mat.Fabric, "Awning", true)
	for k = -1, 1 do
		local goods = ({ rgb(220, 120, 50), rgb(230, 200, 90), rgb(120, 170, 70), rgb(190, 60, 60) })[rnd:NextInteger(1, 4)]
		ball(m, 1.3, cf * CFrame.new(k * 1.5, 2.8, 0), goods, Mat.SmoothPlastic, "Goods", true)
	end
	return m
end

local function lanternPost(parent, cf)
	P(parent, Vector3.new(0.5, 7, 0.5), cf * CFrame.new(0, 3.5, 0), WOOD_D, Mat.Wood, "LanternPost", true)
	P(parent, Vector3.new(2.4, 0.4, 0.4), cf * CFrame.new(0.9, 6.8, 0), WOOD_D, Mat.Wood, "LanternArm", true)
	local l = cyl(parent, 1.4, 1.8, cf * CFrame.new(1.8, 5.8, 0), rgb(220, 70, 40), Mat.Neon, "Lantern", true)
	local pl = Instance.new("PointLight")
	pl.Range = 16
	pl.Brightness = 1
	pl.Color = rgb(255, 170, 110)
	pl.Parent = l
end

local function well(parent, cf)
	cyl(parent, 4, 2.4, cf * CFrame.new(0, 1.2, 0), STONE, Mat.Cobblestone, "Well")
	cyl(parent, 3, 0.2, cf * CFrame.new(0, 2.3, 0), rgb(50, 80, 90), Mat.Glass, "WellWater", true)
	for _, sx in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(0.4, 5, 0.4), cf * CFrame.new(sx * 2, 3.5, 0), WOOD_D, Mat.Wood, "WellPost", true)
	end
	P(parent, Vector3.new(5, 0.4, 3), cf * CFrame.new(0, 6.2, 0), TILE, Mat.Slate, "WellRoof", true)
end

-- 성벽 한 변 (a→b, 로컬 좌표), gap = 가운데 성문 폭
local function wallSide(parent, cf, a, b, hgt, thick, st, gap)
	local function piece(p0, p1)
		local len = (p1 - p0).Magnitude
		if len < 1 then
			return
		end
		local mid = (p0 + p1) / 2
		local f = cf * CFrame.lookAt(mid, mid + (p1 - p0))
		P(parent, Vector3.new(thick, hgt + 2, len + thick), f * CFrame.new(0, hgt / 2 - 1, 0), st.wall, st.wallMat, "CityWall")
		P(parent, Vector3.new(thick + 0.8, 0.6, len + thick + 0.4), f * CFrame.new(0, hgt + 0.3, 0), STONE_D, Mat.Slate, "WallTop", true)
		for s = -len / 2 + 2, len / 2 - 2, 8 do
			P(parent, Vector3.new(1, 2, 3), f * CFrame.new(-thick / 2 + 0.5, hgt + 1.6, s), st.wall, st.wallMat, "Merlon", true)
		end
	end
	if gap then
		local dir = (b - a).Unit
		local mid = (a + b) / 2
		piece(a, mid - dir * gap / 2)
		piece(mid + dir * gap / 2, b)
	else
		piece(a, b)
	end
end

-- 성문 누각
local function gateTower(parent, cf, hgt, st, han)
	local m = model(parent, "GateTower")
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(4, hgt + 2, 8), cf * CFrame.new(sx * 8, hgt / 2 - 1, 0), st.wall, st.wallMat, "GatePier")
	end
	P(m, Vector3.new(20, 3, 8), cf * CFrame.new(0, hgt + 0.5, 0), st.wall, st.wallMat, "GateTop")
	P(m, Vector3.new(14, 6, 6), cf * CFrame.new(0, hgt + 5, 0), st.col, Mat.Wood, "GateHall")
	roof(m, cf * CFrame.new(0, hgt + 8, 0), 20, 10, 3.6, st.roof)
	local plq = P(m, Vector3.new(7, 2.2, 0.4), cf * CFrame.new(0, hgt + 5.2, -3.3), rgb(30, 24, 20), Mat.Wood, "Plaque")
	surfaceText(plq, Enum.NormalId.Front, han, GOLD)
	return m
end

---------------------------------------------------------------- 명소
local LANDMARK = {}
-- 장안 대안탑: 7층 전탑
LANDMARK.bigGoose = function(m, cf)
	SB().pagoda(m, cf, 7, rgb(96, 84, 72), "brick", 1.25)
end
-- 개봉 철탑: 가늘고 높은 갈색 유리 벽돌탑
LANDMARK.ironPagoda = function(m, cf)
	local y = 1.2
	P(m, Vector3.new(12, 1.2, 12), cf * CFrame.new(0, 0.6, 0), STONE_D, Mat.Slate, "PagodaBase")
	for i = 0, 10 do
		local s = 7.2 - i * 0.35
		local h = i == 0 and 7 or 3.4
		P(m, Vector3.new(s, h, s), cf * CFrame.new(0, y + h / 2, 0), rgb(116, 72, 48), Mat.Glass, "IronBody")
		P(m, Vector3.new(s + 1.8, 0.6, s + 1.8), cf * CFrame.new(0, y + h + 0.3, 0), rgb(90, 56, 38), Mat.Slate, "IronEave", true)
		y += h + 0.6
	end
	P(m, Vector3.new(0.6, 5, 0.6), cf * CFrame.new(0, y + 2.5, 0), GOLD, Mat.Metal, "Finial", true)
end
-- 북평 고루: 붉은 벽돌 대 위 이층 누각
LANDMARK.drumTower = function(m, cf)
	P(m, Vector3.new(26, 12, 18), cf * CFrame.new(0, 6, 0), rgb(150, 54, 44), Mat.Brick, "DrumBase")
	P(m, Vector3.new(7, 8, 19), cf * CFrame.new(0, 4, 0), rgb(40, 30, 26), Mat.Slate, "Arch", true)
	P(m, Vector3.new(20, 7, 13), cf * CFrame.new(0, 15.5, 0), LACQUER, Mat.Wood, "DrumHall")
	roof(m, cf * CFrame.new(0, 19, 0), 28, 20, 2.6, TILE)
	P(m, Vector3.new(16, 5, 10), cf * CFrame.new(0, 23.5, 0), LACQUER, Mat.Wood, "DrumHall2")
	roof(m, cf * CFrame.new(0, 26, 0), 24, 17, 4, TILE)
	cyl(m, 4.6, 3, cf * CFrame.new(0, 15.5, -6.8) * CFrame.Angles(math.rad(90), 0, 0), rgb(170, 60, 40), Mat.Fabric, "Drum")
end
-- 성도 찻집: 정자 + 다탁 + 대숲
LANDMARK.teahouse = function(m, cf)
	local S = SB()
	S.pavilion(m, cf, 12, 7, { column = WOOD_D }, rgb(58, 60, 62))
	for _, o in ipairs({ { -3, -3 }, { 3, 3 }, { 3, -3 }, { -3, 3 } }) do
		cyl(m, 2.4, 2.6, cf * CFrame.new(o[1], 2.3, o[2]), WOOD, Mat.Wood, "TeaTable")
		cyl(m, 0.8, 0.8, cf * CFrame.new(o[1], 4, o[2]), rgb(230, 230, 220), Mat.SmoothPlastic, "TeaPot", true)
	end
	for _, sx in ipairs({ -1, 1 }) do
		S.bamboo(m, cf * CFrame.new(sx * 13, 0, 6), 7, 20)
	end
end
-- 무창 황학루: 노란 기와 삼층 누각
LANDMARK.yellowCrane = function(m, cf)
	local y = 0
	P(m, Vector3.new(26, 4, 26), cf * CFrame.new(0, 2, 0), STONE, Mat.Cobblestone, "TowerBase")
	y = 4
	for i = 0, 2 do
		local s = 18 - i * 3.5
		P(m, Vector3.new(s, 7, s), cf * CFrame.new(0, y + 3.5, 0), LACQUER, Mat.Wood, "TowerHall")
		for _, sx in ipairs({ -1, 1 }) do
			for _, sz in ipairs({ -1, 1 }) do
				P(m, Vector3.new(0.9, 7, 0.9), cf * CFrame.new(sx * (s / 2 + 0.4), y + 3.5, sz * (s / 2 + 0.4)), rgb(120, 30, 24), Mat.Wood, "TowerPost", true)
			end
		end
		roof(m, cf * CFrame.new(0, y + 7, 0), s + 7, s + 7, i == 2 and 5 or 2.6, rgb(214, 170, 60))
		y += 9.5
	end
end
-- 소주: 운하 + 무지개다리
LANDMARK.humpBridge = function(m, cf)
	local water = P(m, Vector3.new(10, 0.6, 38), cf * CFrame.new(0, 0.1, 0), rgb(70, 120, 120), Mat.Glass, "Canal", true)
	water.Transparency = 0.25
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1.4, 1.6, 38), cf * CFrame.new(sx * 5.6, 0.6, 0), STONE, Mat.Slate, "CanalBank")
	end
	-- 다리: 쐐기 넷으로 둥글게
	for i = -3, 3 do
		local a = i / 3
		local yy = 3.2 * (1 - a * a)
		P(m, Vector3.new(2.2, 0.8, 4), cf * CFrame.new(i * 2.1, 0.8 + yy, 0) * CFrame.Angles(0, 0, math.atan(-6.4 * a / 6.3)), STONE, Mat.Slate, "BridgeDeck")
	end
	for _, sz in ipairs({ -1, 1 }) do
		P(m, Vector3.new(14, 1, 0.4), cf * CFrame.new(0, 4.6, sz * 2.1), STONE_D, Mat.Slate, "BridgeRail", true)
	end
	for k = 1, 5 do
		local lp = cyl(m, 1.6, 0.15, cf * CFrame.new((k % 2 == 0) and 2 or -2, 0.45, -16 + k * 5), rgb(80, 150, 80), Mat.SmoothPlastic, "LilyPad", true)
		lp.Transparency = 0
	end
end

---------------------------------------------------------------- 밭 · 논
local FIELD = {
	wheat = { soil = rgb(150, 122, 86), crop = { rgb(214, 186, 96), rgb(222, 196, 110), rgb(204, 174, 86) } },
	millet = { soil = rgb(146, 116, 82), crop = { rgb(196, 160, 76), rgb(180, 150, 70) } },
	veg = { soil = rgb(120, 92, 66), crop = { rgb(110, 160, 70), rgb(126, 172, 80), rgb(96, 146, 66) } },
	rape = { soil = rgb(120, 96, 68), crop = { rgb(238, 210, 60), rgb(226, 200, 54) } }, -- 유채꽃 (남쪽 봄)
}
local function plot(parent, cf, kind, rnd)
	local m = model(parent, "Field", cf)
	local W, D = 30, 22
	if kind == "paddy" then
		P(m, Vector3.new(W + 2, 3, D + 2), cf * CFrame.new(0, -1.4, 0), rgb(110, 92, 70), Mat.Mud, "PaddySoil")
		local w = P(m, Vector3.new(W, 0.3, D), cf * CFrame.new(0, 0.2, 0), rgb(96, 136, 124), Mat.Glass, "PaddyWater", true)
		w.Transparency = 0.25
		w.Reflectance = 0.15
		for _, s in ipairs({ { W + 2, 0, 0, -D / 2 - 0.5 }, { W + 2, 0, 0, D / 2 + 0.5 }, { 1, 1, -W / 2 - 0.5, 0 }, { 1, 1, W / 2 + 0.5, 0 } }) do
			local size = s[2] == 0 and Vector3.new(s[1], 0.9, 1) or Vector3.new(1, 0.9, D + 2)
			P(m, size, cf * CFrame.new(s[3], 0.35, s[4]), rgb(120, 104, 76), Mat.Ground, "Bund")
		end
		local g = rgb(120 + rnd:NextInteger(-10, 10), 170, 70)
		for i = 0, 6 do
			P(m, Vector3.new(0.7, 0.7, D - 2), cf * CFrame.new(-W / 2 + 2.5 + i * 4.2, 0.55, 0), g, Mat.Grass, "Rice", true)
		end
	else
		local f = FIELD[kind]
		P(m, Vector3.new(W, 3, D), cf * CFrame.new(0, -1.3, 0), f.soil, Mat.Ground, "Soil")
		local col = f.crop[rnd:NextInteger(1, #f.crop)]
		for i = 0, 5 do
			P(m, Vector3.new(2.6, kind == "veg" and 0.8 or 1.4, D - 2), cf * CFrame.new(-W / 2 + 2.6 + i * 4.95, kind == "veg" and 0.5 or 0.8, 0), col, Mat.Grass, "Crop", true)
		end
		if kind == "wheat" and rnd:NextNumber() < 0.35 then
			local hs = cf * CFrame.new(W / 2 + 3, 0, rnd:NextNumber(-6, 6))
			cyl(m, 4, 3, hs * CFrame.new(0, 1.5, 0), rgb(214, 184, 110), Mat.Grass, "Haystack")
			ball(m, 4, hs * CFrame.new(0, 3, 0), rgb(214, 184, 110), Mat.Grass, "HaystackTop")
		end
	end
	if rnd:NextNumber() < 0.15 then
		-- 허수아비
		local s = cf * CFrame.new(rnd:NextNumber(-8, 8), 0, rnd:NextNumber(-5, 5))
		P(m, Vector3.new(0.3, 5, 0.3), s * CFrame.new(0, 2.5, 0), WOOD, Mat.Wood, "Scarecrow", true)
		P(m, Vector3.new(3, 0.3, 0.3), s * CFrame.new(0, 3.8, 0), WOOD, Mat.Wood, "Scarecrow", true)
		P(m, Vector3.new(1.4, 1.8, 0.8), s * CFrame.new(0, 3.4, 0), rgb(110, 90, 140), Mat.Fabric, "Scarecrow", true)
		cyl(m, 2.6, 0.3, s * CFrame.new(0, 5.2, 0), rgb(210, 180, 110), Mat.Grass, "StrawHat", true)
	end
	return m
end

local function fieldKind(z, style, rnd)
	if style == "sichuan" or style == "jiangnan" or style == "south" or z > 650 then
		local r = rnd:NextNumber()
		return r < 0.7 and "paddy" or (r < 0.85 and "rape" or "veg")
	end
	local r = rnd:NextNumber()
	return r < 0.55 and "wheat" or (r < 0.8 and "millet" or "veg")
end

-- frame 둘레에 밭을 격자로 (frame의 앞 -Z 쪽은 길이라 비운다)
local function fieldsAround(parent, frame, inner, outer, style, rnd, maxN)
	local n = 0
	local placed = {}
	local function done()
		-- 밭끼리는 맞붙어도 되므로, 다 깐 뒤에 한꺼번에 등록
		for _, q in ipairs(placed) do
			occupy(q.X, q.Z, 16)
		end
		return n
	end
	for gz = -outer, outer, 26 do
		for gx = -outer, outer, 34 do
			if n >= maxN then
				return done()
			end
			local inside = math.abs(gx) < inner and math.abs(gz) < inner
			local road = math.abs(gx) < 20 and gz < 0
			if not inside and not road then
				local p = frame * CFrame.new(gx, 0, gz)
				if isFree(p.X, p.Z, 18) then
					local y = flat(p.X, p.Z, 18, 2)
					if y then
						local cf = CFrame.new(p.X, y, p.Z) * (frame - frame.Position)
						plot(parent, cf, fieldKind(p.Z, style, rnd), rnd)
						table.insert(placed, p.Position)
						clearNature(p.X, p.Z, 20)
						n += 1
					end
				end
			end
		end
	end
	return done()
end

---------------------------------------------------------------- 성읍
local function buildTown(parent, def, rnd)
	local st = STYLE[def.style]
	local fort = def.style == "fort"
	local half = fort and 24 or 44
	-- 성읍은 큰길 위에 앉아도 된다 (길이 성문으로 드나드는 셈)
	local spot = findSpot(def.at.X, def.at.Z, half + 6, 4, 320, true)
	if not spot then
		return def.id .. ": no spot"
	end
	local y = spot.Y
	local frame = CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(0, y, 0))
	if fort then
		-- 옥문관은 동쪽(중원)을 본다
		frame = CFrame.lookAt(Vector3.new(spot.X, y, spot.Z), Vector3.new(spot.X + 100, y, spot.Z))
	end
	local m = model(parent, def.id, frame)
	m:SetAttribute("TownId", def.id)
	clearNature(spot.X, spot.Z, half + 24)
	levelTerrain(frame, half * 2 + 10, half * 2 + 10, y, st.floor)
	local function at(x, yy, z)
		return frame * CFrame.new(x, yy, z)
	end
	local hgt = fort and 14 or 11
	local thick = fort and 6 or 4
	local c = {
		Vector3.new(-half, 0, -half), Vector3.new(half, 0, -half), Vector3.new(half, 0, half), Vector3.new(-half, 0, half),
	}
	wallSide(m, frame, c[1], c[2], hgt, thick, st, 14)
	wallSide(m, frame, c[2], c[3], hgt, thick, st)
	wallSide(m, frame, c[3], c[4], hgt, thick, st, (not fort) and 14 or nil)
	wallSide(m, frame, c[4], c[1], hgt, thick, st)
	gateTower(m, at(0, 0, -half), hgt, st, def.han)
	if not fort then
		gateTower(m, at(0, 0, half) * CFrame.Angles(0, math.pi, 0), hgt, st, def.han)
	end
	-- 모서리 각루
	for _, p in ipairs(c) do
		P(m, Vector3.new(8, hgt + 4, 8), at(p.X, (hgt + 4) / 2 - 1, p.Z), st.wall, st.wallMat, "CornerTower")
		roof(m, at(p.X, hgt + 3, p.Z), 10, 10, 2.6, st.roof)
	end
	nameTag(m, frame.Position + Vector3.new(0, hgt + 22, 0) + frame.LookVector * half, def.name, def.han, 900)

	if fort then
		-- 토성 안: 관청 한 채 + 깃발 + 말뚝
		house(m, at(0, 0, 8), 16, 10, 7, st, rnd)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.4, 16, 0.4), at(sx * 10, 8, -half + 4), WOOD_D, Mat.Wood, "FlagPole", true)
			P(m, Vector3.new(0.2, 4, 6), at(sx * 10, 13.5, -half + 7), rgb(170, 40, 34), Mat.Fabric, "Flag", true)
		end
		occupy(spot.X, spot.Z, half + 12)
		return def.id .. ": fort"
	end

	-- 거리: 남북 큰길 + 동서 길
	P(m, Vector3.new(10, 0.4, half * 2), at(0, 0.1, 0), rgb(150, 144, 132), Mat.Slate, "MainStreet")
	P(m, Vector3.new(half * 2 - 8, 0.4, 8), at(0, 0.1, 0), rgb(150, 144, 132), Mat.Slate, "CrossStreet")
	well(m, at(-9, 0, 9))
	for _, z in ipairs({ -half + 8, half - 8 }) do
		for _, sx in ipairs({ -1, 1 }) do
			lanternPost(m, at(sx * 6.5, 0, z) * CFrame.Angles(0, sx > 0 and 0 or math.pi, 0))
		end
	end
	-- 노점 거리
	for i = 0, 3 do
		local z = -half + 16 + i * 8
		if math.abs(z) > 6 then
			for _, sx in ipairs({ -1, 1 }) do
				stall(m, at(sx * 8.5, 0, z) * CFrame.Angles(0, sx * math.pi / 2, 0), rnd)
			end
		end
	end
	-- 집: 네 구역, 큰길을 바라본다. 명소는 뒤-오른쪽 구역에
	for _, qx in ipairs({ -1, 1 }) do
		for _, qz in ipairs({ -1, 1 }) do
			if qx == 1 and qz == 1 and def.landmark then
				local lm = model(m, "Landmark")
				LANDMARK[def.landmark](lm, at(half * 0.52, 0, half * 0.52) * CFrame.Angles(0, math.pi, 0))
			else
				for _, hx in ipairs({ 17, 33 }) do
					for _, hz in ipairs({ 14, 32 }) do
						local w, d, hh = rnd:NextNumber(10, 13), rnd:NextNumber(8, 10), rnd:NextNumber(6, 8)
						local face = qx > 0 and math.pi / 2 or -math.pi / 2
						house(m, at(qx * hx, 0, qz * hz) * CFrame.Angles(0, face, 0), w, d, hh, st, rnd)
					end
				end
			end
		end
	end
	if def.style == "sichuan" then
		local S = SB()
		for k = 0, 5 do
			local a = k / 6 * math.pi * 2
			S.bamboo(m, at(math.cos(a) * (half + 14), 0, math.sin(a) * (half + 14) + 10), 8, 22)
		end
	end
	occupy(spot.X, spot.Z, half + 16)
	local nf = fieldsAround(model(m, "Fields"), frame, half + 22, half + 140, def.style, rnd, 16)
	return string.format("%s @(%d,%d) fields %d", def.id, spot.X, spot.Z, nf)
end

function L.towns()
	local f = root("Towns")
	buildAvoid()
	local W = wm()
	local out = {}
	for i, def in ipairs(W.towns) do
		table.insert(out, buildTown(f, def, Random.new(100 + i)))
		task.wait()
	end
	return table.concat(out, "\n")
end

---------------------------------------------------------------- 농촌 마을
local function hamlet(parent, spot, rnd, style)
	local st = STYLE[style]
	local frame = CFrame.lookAt(spot, Vector3.new(0, spot.Y, 0))
	local m = model(parent, "Hamlet", frame)
	clearNature(spot.X, spot.Z, 34)
	local function at(x, z)
		return frame * CFrame.new(x, 0, z)
	end
	-- 흙담 마당 + 집 셋
	house(m, at(0, 13), 14, 9, 6.5, st, rnd) -- 키운 집끼리 모서리가 겹치지 않게 뒤로 3
	house(m, at(-12, -1) * CFrame.Angles(0, math.pi / 2, 0), 10, 8, 5.5, st, rnd)
	house(m, at(12, -1) * CFrame.Angles(0, -math.pi / 2, 0), 10, 8, 5.5, st, rnd)
	for _, s in ipairs({ { -18, -10, 18, -10 }, { -18, -10, -18, 4 }, { 18, -10, 18, 4 } }) do
		local a, b = Vector3.new(s[1], 0, s[2]), Vector3.new(s[3], 0, s[4])
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		local cf = frame * CFrame.lookAt(mid, mid + (b - a))
		for t = -len / 2, len / 2 - 0.1, 6 do
			if not (s[2] == -10 and s[4] == -10 and math.abs(t) < 4) then
				P(m, Vector3.new(0.5, 2.6, 6), cf * CFrame.new(0, 1.3, t + 3), rgb(176, 150, 110), Mat.Ground, "MudWall")
			end
		end
	end
	well(m, at(-6, -3))
	if style == "north" then
		cyl(m, 4.4, 3.4, at(7, -5) * CFrame.new(0, 1.7, 0), rgb(214, 184, 110), Mat.Grass, "Haystack")
		ball(m, 4.4, at(7, -5) * CFrame.new(0, 3.4, 0), rgb(214, 184, 110), Mat.Grass, "HaystackTop")
	end
	occupy(spot.X, spot.Z, 36)
	return fieldsAround(model(m, "Fields"), frame, 40, 110, style, rnd, 8)
end

function L.hamlets()
	local f = root("Hamlets")
	buildAvoid()
	local W = wm()
	local rnd = Random.new(77)
	local n, fields = 0, 0
	for _, rt in ipairs(routes(W)) do
		local pts = rt.pts
		local total = 0
		for i = 1, #pts - 1 do
			total += (pts[i + 1] - pts[i]).Magnitude
		end
		if total > 380 then
			-- 길의 40% 지점 옆
			local want = total * 0.4
			for i = 1, #pts - 1 do
				local len = (pts[i + 1] - pts[i]).Magnitude
				if want <= len then
					local dir = (pts[i + 1] - pts[i]).Unit
					local p = pts[i] + dir * want
					local side = Vector3.new(-dir.Z, 0, dir.X)
					for _, s in ipairs({ 1, -1 }) do
						local c = p + side * s * 60
						local spot = findSpot(c.X, c.Z, 26, 3, 70)
						if spot then
							local z = spot.Z
							local style = (spot.X < -650 and z > 300) and "sichuan" or (z > 850 and "jiangnan" or (z > 300 and "south" or "north"))
							fields += hamlet(f, spot, rnd, style)
							n += 1
							break
						end
					end
					break
				end
				want -= len
			end
		end
		task.wait()
	end
	return string.format("hamlets %d, fields %d", n, fields)
end

---------------------------------------------------------------- 만리장성
local function wallTower(parent, cf, name)
	local m = model(parent, name or "Watchtower")
	P(m, Vector3.new(14, 14, 14), cf * CFrame.new(0, 7, 0), rgb(150, 144, 130), Mat.Brick, "TowerBody")
	for _, f in ipairs({ { 0, -7.05 }, { 0, 7.05 } }) do
		for k = -1, 1 do
			P(m, Vector3.new(1.2, 2.4, 0.2), cf * CFrame.new(k * 4, 8.5, f[2]), rgb(40, 34, 30), Mat.Slate, "Loophole", true)
		end
	end
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(m, Vector3.new(3, 2.2, 3), cf * CFrame.new(sx * 5.5, 15, sz * 5.5), rgb(150, 144, 130), Mat.Brick, "TowerMerlon", true)
		end
	end
	return m
end

function L.wall()
	local f = root("GreatWall")
	buildAvoid()
	local W = wm()
	local GW = W.greatWall
	local seg = 20
	local x1 = W.coastX(GW.z) - 6
	local n, towers = 0, 0
	local prev
	local count = 0
	for x = GW.x0, x1, seg do
		local function zAt(xx)
			return GW.z + math.sin(xx / 80) * 12 + math.sin(xx / 23) * 3
		end
		local a = Vector3.new(x, 0, zAt(x))
		local b = Vector3.new(math.min(x + seg, x1), 0, zAt(math.min(x + seg, x1)))
		local ga, _, wa = ground(a.X, a.Z)
		local gb, _, wb = ground(b.X, b.Z)
		local nearPass = math.abs(x - GW.passX) < 14
		-- 양 끝 두 점만 보면 가운데 언덕·옆 비탈이 성벽을 삼켰다 (2027-01-02): 구간을 따라 5점 × 폭 3줄을 재서 가장 높은 땅 위에 쌓는다
		local lo, hi = math.min(ga, gb), math.max(ga, gb)
		do
			local dir = (b - a).Magnitude > 0 and (b - a).Unit or Vector3.xAxis
			local side = Vector3.new(-dir.Z, 0, dir.X)
			for t = 0, 1, 0.25 do
				for w = -4, 4, 4 do
					local q = a:Lerp(b, t) + side * w
					local gq, _, wq = ground(q.X, q.Z)
					if not wq then
						lo, hi = math.min(lo, gq), math.max(hi, gq)
					end
				end
			end
		end
		if not wa and not wb and not nearPass and hi < 140 then
			local top = hi + 9
			local mid = (a + b) / 2
			local cf = CFrame.lookAt(Vector3.new(mid.X, 0, mid.Z), Vector3.new(b.X, 0, b.Z))
			local len = (b - a).Magnitude + 0.6
			local hgt = top - lo + 3
			P(f, Vector3.new(7, hgt, len), cf + Vector3.new(0, lo - 3 + hgt / 2, 0), rgb(156, 148, 132), Mat.Brick, "WallBody")
			P(f, Vector3.new(7.6, 0.6, len), cf + Vector3.new(0, top + 0.3, 0), rgb(120, 116, 108), Mat.Slate, "WallWalk", true)
			P(f, Vector3.new(0.8, 1.4, len), cf * CFrame.new(3.4, 0, 0) + Vector3.new(0, top + 1.3, 0), rgb(156, 148, 132), Mat.Brick, "WallParapet", true)
			for k = -1, 1, 2 do
				P(f, Vector3.new(1, 2.4, 2.6), cf * CFrame.new(-3.3, 0, k * len / 4) + Vector3.new(0, top + 1.8, 0), rgb(156, 148, 132), Mat.Brick, "WallMerlon", true)
			end
			n += 1
			count += 1
			if count % 9 == 0 then
				wallTower(f, cf + Vector3.new(0, lo - 2, 0), "Watchtower")
				towers += 1
			end
		end
		if (x - GW.x0) % (seg * 15) == 0 then
			task.wait()
		end
	end
	-- 거용관: 장성을 지나는 관문
	local pz = GW.z + math.sin(GW.passX / 80) * 12
	local pg = ground(GW.passX, pz)
	local gate = model(f, "Pass")
	local pcf = CFrame.new(GW.passX, pg, pz)
	for _, sx in ipairs({ -1, 1 }) do
		P(gate, Vector3.new(10, 16, 12), pcf * CFrame.new(sx * 9, 8, 0), rgb(150, 144, 130), Mat.Brick, "PassPier")
	end
	P(gate, Vector3.new(28, 4, 12), pcf * CFrame.new(0, 17, 0), rgb(150, 144, 130), Mat.Brick, "PassTop")
	P(gate, Vector3.new(20, 7, 8), pcf * CFrame.new(0, 22.5, 0), LACQUER, Mat.Wood, "PassHall")
	roof(gate, pcf * CFrame.new(0, 26, 0), 26, 14, 4.2, TILE)
	local plq = P(gate, Vector3.new(9, 2.6, 0.4), pcf * CFrame.new(0, 14, 6.2), rgb(30, 24, 20), Mat.Wood, "Plaque")
	surfaceText(plq, Enum.NormalId.Back, "居庸關", GOLD)
	nameTag(gate, pcf.Position + Vector3.new(0, 40, 0), GW.passName, "居庸關", 900)
	-- 산해관: 바다에 닿는 동쪽 끝 (노룡두)
	local ex = x1
	local ez = GW.z + math.sin(ex / 80) * 12
	local eg = ground(ex - 10, ez)
	local sea = model(f, "SeaEnd")
	local ecf = CFrame.new(ex - 12, eg, ez)
	P(sea, Vector3.new(24, 20, 24), ecf * CFrame.new(0, 10, 0), rgb(150, 144, 130), Mat.Brick, "FortBody")
	P(sea, Vector3.new(18, 7, 14), ecf * CFrame.new(0, 23.5, 0), LACQUER, Mat.Wood, "FortHall")
	roof(sea, ecf * CFrame.new(0, 27, 0), 24, 20, 4.4, TILE)
	local p2 = P(sea, Vector3.new(12, 3, 0.4), ecf * CFrame.new(0, 16, 12.2), rgb(30, 24, 20), Mat.Wood, "Plaque")
	surfaceText(p2, Enum.NormalId.Back, "天下第一關", GOLD)
	nameTag(sea, ecf.Position + Vector3.new(0, 44, 0), GW.seaName, "山海關", 900)
	nameTag(f, Vector3.new(-300, 120, GW.z), GW.label, "萬里長城", 1400)
	return string.format("wall segs %d, towers %d", n, towers)
end

---------------------------------------------------------------- 바다
function L.sea()
	local W = wm()
	local b = W.bounds
	local z0, z1 = b.minZ - 60, b.maxZ + 60
	local far = b.maxX + 900 -- 지도 밖까지 바다를 넓혀 수평선이 보이게
	local n = 0
	for z = z0, z1, 8 do
		local cx = W.coastX(z) + math.noise(z / 70, 4.2) * 22 + math.noise(z / 19, 7.7) * 6
		if cx < far then
			local w = far - cx
			local mid = (cx + far) / 2
			-- 모래사장 (해안선 안쪽 28)
			T:FillBlock(CFrame.new(cx - 14, 6, z + 4), Vector3.new(28, 12, 8), Mat.Air)
			T:FillBlock(CFrame.new(cx - 14, -8, z + 4), Vector3.new(28, 16, 8), Mat.Sand)
			-- 바다: 위는 비우고 물 -16 ~ -1, 바닥 모래
			-- 물은 단단한 땅을 덮어쓰지 못하므로 바닥(-16)까지 먼저 비운다
			T:FillBlock(CFrame.new(mid, 22.5, z + 4), Vector3.new(w, 77, 8), Mat.Air)
			T:FillBlock(CFrame.new(mid, -8.5, z + 4), Vector3.new(w, 15, 8), Mat.Water)
			T:FillBlock(CFrame.new(mid, -20, z + 4), Vector3.new(w, 8, 8), Mat.Sand)
			n += 1
		end
		if n % 20 == 0 then
			task.wait()
		end
	end
	-- 바다·모래사장에 있던 나무·바위 치우기
	local nature = workspace:FindFirstChild("Nature")
	local removed = 0
	if nature then
		for _, m in ipairs(nature:GetChildren()) do
			local p = m:IsA("Model") and m:GetPivot().Position or (m:IsA("BasePart") and m.Position)
			if p and p.X > W.coastX(p.Z) - 40 then
				m:Destroy()
				removed += 1
			end
		end
	end
	-- 바다 이름
	local f = root("Seas")
	for _, s in ipairs(W.seas or {}) do
		nameTag(f, s.at + Vector3.new(0, 40, 0), s.name, nil, 1400)
	end
	return string.format("sea rows %d, nature removed %d", n, removed)
end

---------------------------------------------------------------- 배
local function boat(parent, cf, big, rnd)
	local m = model(parent, big and "Junk" or "Sampan")
	local k = big and 1.8 or 1
	P(m, Vector3.new(4 * k, 1.4 * k, 11 * k), cf * CFrame.new(0, 0.3 * k, 0), rgb(110, 76, 48), Mat.WoodPlanks, "Hull")
	for _, sz in ipairs({ -1, 1 }) do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = Vector3.new(4 * k, 1.4 * k, 3 * k)
		w.CFrame = cf * CFrame.new(0, 0.3 * k, sz * 7 * k) * CFrame.Angles(0, sz > 0 and 0 or math.pi, 0)
		w.Color = rgb(110, 76, 48)
		w.Material = Mat.WoodPlanks
		w.Name = "Bow"
		w.Parent = m
	end
	P(m, Vector3.new(3.4 * k, 2 * k, 4 * k), cf * CFrame.new(0, 1.9 * k, 1.5 * k), rgb(176, 150, 100), Mat.Fabric, "Cabin")
	if big or rnd:NextNumber() < 0.4 then
		cyl(m, 0.4 * k, 11 * k, cf * CFrame.new(0, 6.5 * k, -1.5 * k), WOOD_D, Mat.Wood, "Mast", true)
		local sail = P(m, Vector3.new(0.2, 7 * k, 5 * k), cf * CFrame.new(0, 7 * k, -2.5 * k), big and rgb(170, 80, 50) or CLOTH, Mat.Fabric, "Sail", true)
		for i = 1, 3 do
			P(m, Vector3.new(0.35, 0.25, 5.2 * k), sail.CFrame * CFrame.new(0, -3.5 * k + i * 1.75 * k, 0), WOOD_D, Mat.Wood, "Batten", true)
		end
	end
	return m
end

function L.rivers()
	local f = root("Boats")
	buildAvoid()
	local W = wm()
	local rnd = Random.new(5)
	local bridges = {}
	local br = workspace.World:FindFirstChild("Bridges")
	for _, m in ipairs(br and br:GetChildren() or {}) do
		table.insert(bridges, m:GetPivot().Position)
	end
	local n = 0
	for _, rv in ipairs(W.rivers) do
		local pts = rv.points
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			for k = 1, 2 do
				local t = (k - 0.5) / 2 + rnd:NextNumber(-0.15, 0.15)
				local p = a:Lerp(b, t)
				local dir = (b - a).Unit
				local side = Vector3.new(-dir.Z, 0, dir.X)
				p += side * rnd:NextNumber(-rv.width * 0.22, rv.width * 0.22)
				local ok = true
				for _, bp in ipairs(bridges) do
					if (Vector3.new(bp.X, 0, bp.Z) - p).Magnitude < 50 then
						ok = false
					end
				end
				local gy, _, water = ground(p.X, p.Z)
				if ok and water then
					local yaw = rnd:NextNumber() < 0.5 and 0 or math.pi
					boat(f, CFrame.lookAt(Vector3.new(p.X, gy, p.Z), Vector3.new(p.X, gy, p.Z) + dir) * CFrame.Angles(0, yaw + rnd:NextNumber(-0.15, 0.15), 0), rv.width > 50 and rnd:NextNumber() < 0.4, rnd)
					n += 1
				end
			end
		end
		task.wait()
	end
	-- 바다의 큰 배
	for _, z in ipairs({ -640, -480, 420, 760, 1080, 1340 }) do
		local x = W.coastX(z) + 50 + rnd:NextNumber(0, 40)
		local gy, _, water = ground(x, z)
		if water then
			boat(f, CFrame.new(x, gy, z) * CFrame.Angles(0, rnd:NextNumber(0, 6.28), 0), true, rnd)
			n += 1
		end
	end
	-- 나루: 강가 도시마다 물가에 잔교 + 배
	local docks = 0
	local towns = workspace.World:FindFirstChild("Landscape") and workspace.World.Landscape:FindFirstChild("Towns")
	for _, tm in ipairs(towns and towns:GetChildren() or {}) do
		local c = tm:GetPivot().Position
		local best, bp, bdir
		for _, rv in ipairs(W.rivers) do
			for i = 1, #rv.points - 1 do
				local a, b = rv.points[i], rv.points[i + 1]
				local d = segDist(c.X, c.Z, a, b)
				if d < 190 and (not best or d < best) then
					best = d
					local ab = b - a
					local t = math.clamp((Vector3.new(c.X, 0, c.Z) - a):Dot(ab) / ab:Dot(ab), 0, 1)
					bp = a + ab * t
					bdir = (Vector3.new(c.X, 0, c.Z) - bp).Unit
					bp = bp + bdir * (rv.width / 2 - 4)
				end
			end
		end
		if bp then
			local gy = ground(bp.X + bdir.X * 14, bp.Z + bdir.Z * 14)
			local cf = CFrame.lookAt(Vector3.new(bp.X, 0, bp.Z), Vector3.new(bp.X, 0, bp.Z) - bdir)
			local dock = model(f, "Dock")
			P(dock, Vector3.new(6, 0.6, 30), cf * CFrame.new(0, 0, -6) + Vector3.new(0, math.max(gy, 0) + 0.4, 0), WOOD, Mat.WoodPlanks, "Pier")
			for z = -20, 4, 8 do
				for _, sx in ipairs({ -1, 1 }) do
					cyl(dock, 0.8, 6, cf * CFrame.new(sx * 3, 0, z) + Vector3.new(0, math.max(gy, 0) - 2.4, 0), WOOD_D, Mat.Wood, "Piling", true)
				end
			end
			for _, sx in ipairs({ -1, 1 }) do
				boat(f, cf * CFrame.new(sx * 7, 0, -14) + Vector3.new(0, -1, 0), false, rnd)
			end
			docks += 1
		end
	end
	return string.format("boats %d, docks %d", n, docks)
end

---------------------------------------------------------------- 길가
local function inn(parent, cf, rnd)
	local m = model(parent, "Inn", cf)
	P(m, Vector3.new(20, 1, 14), cf * CFrame.new(0, -0.3, 0), STONE_D, Mat.Slate, "Base")
	P(m, Vector3.new(18, 8, 12), cf * CFrame.new(0, 3.6, 0), rgb(190, 160, 120), Mat.Wood, "Floor1")
	P(m, Vector3.new(19, 0.6, 13.6), cf * CFrame.new(0, 7.9, 0), WOOD_D, Mat.Wood, "Balcony")
	for x = -9, 9, 3 do
		P(m, Vector3.new(0.3, 1.6, 0.3), cf * CFrame.new(x, 9, -6.7), LACQUER, Mat.Wood, "BalconyRail", true)
	end
	P(m, Vector3.new(19, 0.3, 0.3), cf * CFrame.new(0, 9.8, -6.7), LACQUER, Mat.Wood, "BalconyRail", true)
	P(m, Vector3.new(16, 6, 10), cf * CFrame.new(0, 11, 0), rgb(200, 170, 128), Mat.Wood, "Floor2")
	roof(m, cf * CFrame.new(0, 14, 0), 21, 15, 3.4, TILE)
	P(m, Vector3.new(4, 5, 0.3), cf * CFrame.new(0, 2.5, -6.1), WOOD_D, Mat.Wood, "Door", true)
	for _, sx in ipairs({ -1, 1 }) do
		lanternPost(m, cf * CFrame.new(sx * 6, 0, -8))
	end
	-- 객잔 깃발
	P(m, Vector3.new(0.5, 16, 0.5), cf * CFrame.new(11, 8, -6), WOOD_D, Mat.Wood, "FlagPole", true)
	local flag = P(m, Vector3.new(0.2, 7, 3.4), cf * CFrame.new(11, 11.5, -7.9), rgb(232, 220, 190), Mat.Fabric, "InnFlag", true)
	surfaceText(flag, Enum.NormalId.Left, "客\n棧", rgb(150, 30, 24))
	surfaceText(flag, Enum.NormalId.Right, "客\n棧", rgb(150, 30, 24))
	-- 바깥 탁자·수레·말뚝
	for _, x in ipairs({ -5, 5 }) do
		local t = cf * CFrame.new(x, 0, -12)
		P(m, Vector3.new(4, 0.4, 3), t * CFrame.new(0, 2.6, 0), WOOD, Mat.Wood, "Table")
		P(m, Vector3.new(0.6, 2.4, 0.6), t * CFrame.new(0, 1.2, 0), WOOD_D, Mat.Wood, "TableLeg", true)
		for _, sz in ipairs({ -1, 1 }) do
			P(m, Vector3.new(4, 0.4, 1), t * CFrame.new(0, 1.5, sz * 2.4), WOOD, Mat.Wood, "Bench", true)
		end
	end
	local cart = cf * CFrame.new(-13, 0, -4) * CFrame.Angles(0, 0.4, 0)
	P(m, Vector3.new(4, 1.6, 7), cart * CFrame.new(0, 2.4, 0), WOOD, Mat.WoodPlanks, "Cart")
	for _, sx in ipairs({ -1, 1 }) do
		cyl(m, 4, 0.5, cart * CFrame.new(sx * 2.3, 2, 0) * CFrame.Angles(0, 0, math.rad(90)), WOOD_D, Mat.Wood, "Wheel", true)
	end
	P(m, Vector3.new(0.4, 0.4, 6), cart * CFrame.new(0, 2.2, -6), WOOD_D, Mat.Wood, "Shaft", true)
	ball(m, 2, cart * CFrame.new(0, 3.6, 1.5), rgb(200, 170, 110), Mat.Fabric, "Sack", true)
	return m
end

local stonesPlaced = {} -- 길이 겹치는 곳(갈림길)에 이정표가 두세 개씩 겹쳐 서던 것을 막는다 (2027-01-02)
local function milestone(parent, cf, text)
	for _, q in ipairs(stonesPlaced) do
		if (q - cf.Position).Magnitude < 20 then
			return
		end
	end
	table.insert(stonesPlaced, cf.Position)
	P(parent, Vector3.new(2.6, 0.8, 1.6), cf * CFrame.new(0, 0.4, 0), STONE_D, Mat.Slate, "MilestoneBase", true)
	local s = P(parent, Vector3.new(1.8, 4, 0.8), cf * CFrame.new(0, 2.6, 0), rgb(150, 146, 138), Mat.Slate, "Milestone")
	surfaceText(s, Enum.NormalId.Front, text, rgb(60, 40, 30))
end

function L.roads()
	local f = root("Roadside")
	buildAvoid()
	local W = wm()
	local Fo = FO()
	local trees = model(f, "Trees")
	local rnd = Random.new(31)
	local nT, nInn, nStone = 0, 0, 0
	for _, rt in ipairs(routes(W)) do
		local pts = rt.pts
		local walked = 0
		local total = 0
		for i = 1, #pts - 1 do
			total += (pts[i + 1] - pts[i]).Magnitude
		end
		local innAt = total > 460 and total * 0.55 or nil
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local len = (b - a).Magnitude
			local dir = (b - a).Unit
			local side = Vector3.new(-dir.Z, 0, dir.X)
			for s = 0, len, 26 do
				local d = walked + s
				local p = a + dir * s
				-- 가로수 (양쪽 번갈아): 북쪽 미루나무, 남쪽 버드나무 빛
				if d > 170 and d < total - 60 then
					local sgn = (math.floor(d / 26) % 2 == 0) and 1 or -1
					local q = p + side * sgn * 11
					local gy, nrm, water = ground(q.X, q.Z)
					if not water and nrm.Y > 0.9 and isFree(q.X, q.Z, 3, true) then
						local south = q.Z > 300
						local tr = Fo.make(south and "Tree" or "Pine", rnd, south and rnd:NextNumber(14, 18) or rnd:NextNumber(18, 24))
						tr.Name = south and "Willow" or "Poplar"
						for _, x in ipairs(tr:GetDescendants()) do
							if x:IsA("SurfaceAppearance") and x.Parent and x.Parent.Name:find("Canopy") then
								pcall(function()
									x.Color = south and rgb(150, 182, 86) or rgb(96, 132, 70)
								end)
							end
						end
						Fo.plant(tr, Vector3.new(q.X, gy, q.Z), nrm, rnd:NextNumber(0, 6.28))
						tr.Parent = trees
						nT += 1
					end
				end
				-- 이정표 (낙양에서 몇 리)
				if math.floor(d / 300) ~= math.floor((d - 26) / 300) and d > 200 then
					local q = p + side * 8
					local gy, _, water = ground(q.X, q.Z)
					if not water then
						local li = math.floor(d / 30 + 0.5) * 1
						milestone(f, CFrame.lookAt(Vector3.new(q.X, gy, q.Z), Vector3.new(p.X, gy, p.Z)), "洛陽\n" .. li .. "里")
						nStone += 1
					end
				end
				-- 객잔
				if innAt and d >= innAt and d - 26 < innAt then
					-- 길에서 30~54 떨어진 곳 중 평평한 데 (양쪽, 앞뒤로 조금씩 옮겨 가며)
					local cands = {}
					for _, off in ipairs({ 30, 40, 54 }) do
						for _, along in ipairs({ 0, 24, -24 }) do
							for _, sgn in ipairs({ 1, -1 }) do
								table.insert(cands, p + side * sgn * off + dir * along)
							end
						end
					end
					for _, q in ipairs(cands) do
						if isFree(q.X, q.Z, 16, true) then
							local y = flat(q.X, q.Z, 16, 4)
							if y then
								local cf = CFrame.lookAt(Vector3.new(q.X, y, q.Z), Vector3.new(p.X, y, p.Z))
								clearNature(q.X, q.Z, 22)
								levelTerrain(cf, 30, 30, y, Mat.Ground)
								inn(f, cf, rnd)
								nameTag(f, Vector3.new(q.X, y + 24, q.Z), "객잔", "客棧", 170) -- 300이면 멀리 있는 마을·산 이름과 겹쳤다
								occupy(q.X, q.Z, 20)
								nInn += 1
								break
							end
						end
					end
				end
			end
			walked += len
			task.wait()
		end
	end
	return string.format("trees %d, inns %d, milestones %d", nT, nInn, nStone)
end

---------------------------------------------------------------- 풍토
local function willow(parent, cf, rnd)
	local m = model(parent, "Willow")
	local h = rnd:NextNumber(9, 12)
	local lean = CFrame.Angles(math.rad(rnd:NextNumber(-8, 8)), 0, math.rad(rnd:NextNumber(-8, 8)))
	cyl(m, 1.4, h, cf * lean * CFrame.new(0, h / 2, 0), rgb(90, 70, 50), Mat.Wood, "Trunk")
	local top = cf * lean * CFrame.new(0, h, 0)
	ball(m, 9, top, rgb(132, 170, 80), Mat.LeafyGrass, "Crown", true)
	for k = 0, 9 do
		local a = k / 10 * math.pi * 2
		P(m, Vector3.new(0.5, rnd:NextNumber(6, 9), 0.5), top * CFrame.new(math.cos(a) * 4.2, -3.6, math.sin(a) * 4.2), rgb(150, 186, 90), Mat.LeafyGrass, "Strand", true)
	end
	return m
end

local function lotusPond(parent, cf, r)
	local m = model(parent, "LotusPond", cf)
	cyl(m, r * 2 + 2, 1.2, cf * CFrame.new(0, 0.2, 0), STONE, Mat.Slate, "PondRim")
	local w = cyl(m, r * 2, 1.25, cf * CFrame.new(0, 0.24, 0), rgb(70, 120, 120), Mat.Glass, "PondWater", true)
	w.Transparency = 0.2
	for k = 1, math.floor(r * 1.2) do
		local a, d = k * 2.4, (k % 4 + 1) / 5 * r * 0.85
		local p = cf * CFrame.new(math.cos(a) * d, 0.9, math.sin(a) * d)
		cyl(m, 2.2, 0.15, p, rgb(80, 150, 80), Mat.SmoothPlastic, "LilyPad", true)
		if k % 2 == 0 then
			ball(m, 0.9, p * CFrame.new(0, 0.5, 0), rgb(240, 150, 180), Mat.SmoothPlastic, "Lotus", true)
		end
	end
	return m
end

local function camel(parent, cf)
	local m = model(parent, "Camel")
	local c = rgb(190, 150, 100)
	P(m, Vector3.new(2.4, 2.4, 5.4), cf * CFrame.new(0, 5, 0), c, Mat.Fabric, "Body")
	for _, z in ipairs({ -1, 1 }) do
		ball(m, 2.2, cf * CFrame.new(0, 6.6, z * 1.2), c, Mat.Fabric, "Hump")
	end
	P(m, Vector3.new(0.9, 3.4, 1), cf * CFrame.new(0, 6.4, -3.3) * CFrame.Angles(math.rad(25), 0, 0), c, Mat.Fabric, "Neck")
	P(m, Vector3.new(1, 1, 2.2), cf * CFrame.new(0, 8, -4.4), c, Mat.Fabric, "Head")
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			P(m, Vector3.new(0.6, 4, 0.6), cf * CFrame.new(sx * 0.8, 2, sz * 2), c, Mat.Fabric, "Leg", true)
		end
		P(m, Vector3.new(0.8, 1.6, 2.4), cf * CFrame.new(sx * 1.6, 5.2, 0), ({ rgb(160, 60, 50), rgb(60, 90, 130) })[sx > 0 and 1 or 2], Mat.Fabric, "Pack", true)
	end
	return m
end

local function sheep(parent, cf, rnd)
	local m = model(parent, "Sheep")
	P(m, Vector3.new(1.8, 1.5, 2.8), cf * CFrame.new(0, 1.7, 0), rgb(236, 232, 222), Mat.Fabric, "Wool", true)
	P(m, Vector3.new(0.8, 0.9, 1), cf * CFrame.new(0, 2.1, -1.8), rgb(50, 44, 40), Mat.SmoothPlastic, "Head", true)
	P(m, Vector3.new(1.4, 1, 2.2), cf * CFrame.new(0, 0.5, 0), rgb(60, 54, 48), Mat.SmoothPlastic, "Legs", true)
	return m
end

local function beacon(parent, cf, smoke)
	local m = model(parent, "Beacon", cf)
	P(m, Vector3.new(9, 14, 9), cf * CFrame.new(0, 6, 0), rgb(190, 160, 110), Mat.Sandstone, "BeaconTower")
	P(m, Vector3.new(6, 2, 6), cf * CFrame.new(0, 14, 0), rgb(176, 146, 100), Mat.Sandstone, "BeaconTop")
	if smoke then
		local s = Instance.new("Smoke")
		s.Color = rgb(90, 86, 80)
		s.Opacity = 0.25
		s.RiseVelocity = 6
		s.Size = 4
		s.Parent = m.BeaconTop
	end
	return m
end

function L.biomes()
	local f = root("Biomes")
	buildAvoid()
	local W = wm()
	local S = SB()
	local rnd = Random.new(9)
	local out = {}
	-- 파촉 대숲 (사천 분지)
	local nB = 0
	local bf = model(f, "Bamboo")
	for i = 1, 260 do
		if nB >= 34 then
			break
		end
		local x, z = rnd:NextNumber(-1350, -480), rnd:NextNumber(330, 1000)
		if isFree(x, z, 8) then
			local y = flat(x, z, 6, 3)
			if y then
				local g = model(bf, "Grove", CFrame.new(x, y, z))
				math.randomseed(i)
				S.bamboo(g, CFrame.new(x, y, z), rnd:NextInteger(9, 14), rnd:NextNumber(20, 28))
				occupy(x, z, 9)
				clearNature(x, z, 8)
				nB += 1
			end
		end
	end
	table.insert(out, "bamboo " .. nB)
	-- 강남 버드나무·연못
	local nW, nL = 0, 0
	local wf = model(f, "Jiangnan")
	for i = 1, 120 do
		if nW >= 30 then
			break
		end
		local x, z = rnd:NextNumber(650, 1420), rnd:NextNumber(820, 1460)
		if isFree(x, z, 5, true) then
			local y, nrm, water = ground(x, z)
			if not water and nrm.Y > 0.95 then
				willow(wf, CFrame.new(x, y - 0.3, z), rnd)
				occupy(x, z, 6)
				nW += 1
			end
		end
	end
	for i = 1, 60 do
		if nL >= 5 then
			break
		end
		local x, z = rnd:NextNumber(700, 1400), rnd:NextNumber(820, 1450)
		if isFree(x, z, 14) then
			local y = flat(x, z, 12, 1.5)
			if y then
				lotusPond(wf, CFrame.new(x, y, z), rnd:NextNumber(8, 12))
				occupy(x, z, 16)
				clearNature(x, z, 14)
				nL += 1
			end
		end
	end
	table.insert(out, "willow " .. nW .. ", lotus " .. nL)
	-- 서역: 옥문관에서 동쪽으로 낙타 행렬 + 봉수대
	local town = W.towns and (function()
		for _, t in ipairs(W.towns) do
			if t.id == "yumen" then
				return t
			end
		end
	end)()
	local fortModel = workspace.World.Landscape:FindFirstChild("Towns") and workspace.World.Landscape.Towns:FindFirstChild("yumen")
	local fp = fortModel and fortModel:GetPivot().Position or (town and town.at)
	if fp then
		local cf = model(f, "Silkroad")
		local start = fp + Vector3.new(60, 0, 10)
		for k = 0, 4 do
			local p = start + Vector3.new(k * 9, 0, k * 1.5)
			local y = ground(p.X, p.Z)
			camel(cf, CFrame.lookAt(Vector3.new(p.X, y, p.Z), Vector3.new(p.X - 10, y, p.Z)))
		end
		local nb = 0
		for k = 1, 5 do
			local p = fp + Vector3.new(120 + k * 70, 0, -60 - k * 40)
			local spot = findSpot(p.X, p.Z, 6, 4, 60)
			if spot then
				beacon(cf, CFrame.new(spot), k % 2 == 1)
				occupy(spot.X, spot.Z, 8)
				nb += 1
			end
		end
		table.insert(out, "silkroad beacons " .. nb)
	end
	-- 화북 양 떼 (항산·북평 사이 초원)
	local sf = model(f, "Sheep")
	local flocks = 0
	for i = 1, 40 do
		if flocks >= 4 then
			break
		end
		local x, z = rnd:NextNumber(-300, 900), rnd:NextNumber(-820, -380)
		if isFree(x, z, 14) and flat(x, z, 12, 3) then
			for k = 1, rnd:NextInteger(7, 11) do
				local px, pz = x + rnd:NextNumber(-11, 11), z + rnd:NextNumber(-11, 11)
				local y = ground(px, pz)
				sheep(sf, CFrame.new(px, y, pz) * CFrame.Angles(0, rnd:NextNumber(0, 6.28), 0), rnd)
			end
			occupy(x, z, 14)
			flocks += 1
		end
	end
	table.insert(out, "sheep flocks " .. flocks)
	return table.concat(out, " | ")
end

function L.all()
	local out = {}
	table.insert(out, L.sea())
	table.insert(out, L.towns())
	table.insert(out, L.wall())
	table.insert(out, L.hamlets())
	table.insert(out, L.roads())
	table.insert(out, L.rivers())
	table.insert(out, L.biomes())
	return table.concat(out, "\n")
end

return L
