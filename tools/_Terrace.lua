-- 개발용 (ServerStorage > _Terrace): 구파 산문파 본거지를 산 중턱 대지 위로 올린다
-- WorldMap 지역에 terrace(대지 높이)가 있으면:
--   pos(원래 본거지 자리) = 산 아래 산문(山門) + 역참
--   산문 → 돌계단 → 앞마당 → 대지 위 본거지 (뒤는 주봉 절벽)
-- 대지 지형은 _Nature.mountain이 만든다 (WorldMap.terrace 참고). 이 모듈은 본거지 옮기기, 계단·산문, 나무 정리.
--
-- 순서 (각각 따로 실행해도 된다):
--   local T = require(game.ServerStorage._Terrace)
--   T.moveAll()                                   -- 본거지 모델을 대지 위로 (한 번만, 속성 Terraced로 표시)
--   require(game.ServerStorage._Nature).allMountains() -- 산 + 대지 지형 다시 만들기
--   T.stairsAll()                                 -- 돌계단·산문·난간
--   T.rebuildAll()                                -- 본거지 장식(_SectBuilder) 새 지형에 맞춰 다시 짓기
--   T.repaintAll()                                -- 옛 자리 포장 걷기 + 역참→산문 돌길
--   require(game.ServerStorage._Foliage).groundAll() -- 나무·바위 지형에 다시 심기

local M = {}
local Mat = Enum.Material

local function wm()
	return require(game.ReplicatedStorage.WorldMap:Clone())
end

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local STONE = rgb(150, 146, 136)
local STONE_D = rgb(112, 108, 100)
local LACQUER = rgb(150, 38, 30)
local GOLD = rgb(214, 170, 70)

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

local function villageOf(id)
	for _, v in ipairs(workspace.World.Villages:GetChildren()) do
		if v:GetAttribute("RegionId") == id then
			return v
		end
	end
end

local function terraceRegions()
	local W = wm()
	local list = {}
	for _, r in ipairs(W.regions) do
		local t = W.terrace(r)
		if t then
			table.insert(list, { r = r, t = t })
		end
	end
	return list
end

-- 대지·계단 자리에 있던 나무·바위를 치운다
local function clearNature(t)
	local nature = workspace:FindFirstChild("Nature")
	if not nature then
		return 0
	end
	local rc = t.rect
	local n = 0
	for _, m in ipairs(nature:GetChildren()) do
		local pos = m:IsA("Model") and m:GetPivot().Position or (m:IsA("BasePart") and m.Position)
		if pos then
			local p = t.gate:PointToObjectSpace(Vector3.new(pos.X, 0, pos.Z))
			local onTerrace = p.X > rc[1] - 8 and p.X < rc[2] + 8 and p.Z > rc[3] - 8 and p.Z < rc[4] + 4
			local onStairs = math.abs(p.X) < 12 and p.Z > -14 and p.Z < rc[3] + 2
			if onTerrace or onStairs then
				m:Destroy()
				n += 1
			end
		end
	end
	return n
end

-- 본거지 모델 전체를 산문 자리(원래 프레임)에서 대지 위 프레임으로 옮긴다
function M.move(id)
	local W = wm()
	local r = W.byId[id]
	local t = W.terrace(r)
	local v = villageOf(id)
	if not (t and v) then
		return id .. ": no terrace/model"
	end
	if v:GetAttribute("Terraced") then
		return id .. ": already"
	end
	local toTown = Vector3.new(-r.pos.X, 0, -r.pos.Z)
	local old = CFrame.lookAt(r.pos, r.pos + toTown) -- _WorldBuilder.villages가 지을 때 쓴 프레임
	v:PivotTo(t.hq * old:Inverse() * v:GetPivot())
	v:SetAttribute("Terraced", true)
	return id .. ": moved, nature cleared " .. clearNature(t)
end

function M.moveAll()
	local out = {}
	for _, e in ipairs(terraceRegions()) do
		table.insert(out, M.move(e.r.id))
	end
	return table.concat(out, "\n")
end

---------------------------------------------------------------- 계단 · 산문 · 난간
local function lantern(parent, cf)
	P(parent, Vector3.new(1.6, 0.6, 1.6), cf * CFrame.new(0, 0.3, 0), STONE_D, Mat.Slate, "LanternBase")
	P(parent, Vector3.new(0.7, 2.4, 0.7), cf * CFrame.new(0, 1.8, 0), STONE, Mat.Slate, "LanternPost")
	local box = P(parent, Vector3.new(1.4, 1.2, 1.4), cf * CFrame.new(0, 3.6, 0), rgb(255, 214, 140), Mat.Neon, "LanternLight")
	box.Transparency = 0.15
	P(parent, Vector3.new(2, 0.4, 2), cf * CFrame.new(0, 4.4, 0), STONE_D, Mat.Slate, "LanternCap")
	local l = Instance.new("PointLight")
	l.Color = rgb(255, 190, 120)
	l.Range = 16
	l.Brightness = 1.2
	l.Shadows = false
	l.Parent = box
end

local function plaque(parent, cf, text)
	local b = P(parent, Vector3.new(7, 2, 0.4), cf, rgb(28, 22, 20), Mat.Wood, "Plaque")
	P(parent, Vector3.new(7.6, 2.6, 0.3), cf * CFrame.new(0, 0, 0.1), GOLD, Mat.Metal, "PlaqueFrame")
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.CanvasSize = Vector2.new(350, 100)
	g.LightInfluence = 0.3
	g.Parent = b
	local l = Instance.new("TextLabel")
	l.Size = UDim2.new(1, 0, 1, 0)
	l.BackgroundTransparency = 1
	l.Font = Enum.Font.GothamBlack
	l.TextScaled = true
	l.TextColor3 = rgb(240, 200, 110)
	l.Text = text
	l.Parent = g
end

function M.stairs(id)
	local W = wm()
	local r = W.byId[id]
	local t = W.terrace(r)
	if not t then
		return id .. ": no terrace"
	end
	local S = require(game.ServerStorage._SectBuilder:Clone())
	local theme = (S.THEMES and S.THEMES[id]) or {}
	local root = workspace.World:FindFirstChild("Terraces") or Instance.new("Folder")
	root.Name = "Terraces"
	root.Parent = workspace.World
	local old = root:FindFirstChild(id)
	if old then
		old:Destroy()
	end
	local f = Instance.new("Model")
	f.Name = id
	f:SetAttribute("RegionId", id)
	local g = t.gate
	local function at(x, y, z)
		return g * CFrame.new(x, y, z)
	end
	local E, L = t.E, t.stairLen
	local W2 = 12 -- 계단 폭

	-- 돌계단: 한 단마다 바닥까지 꽉 찬 돌덩이 (옆에서 보면 층층이 쌓인 축대)
	local n = math.max(8, math.floor(E + 0.5))
	local rise, run = E / n, L / n
	for i = 1, n do
		local top = i * rise
		P(f, Vector3.new(W2, top, run + 0.05), at(0, top / 2, (i - 0.5) * run), (i % 2 == 0) and STONE or rgb(142, 138, 128), Mat.Slate, "Step")
	end
	-- 계단 양옆 경사 난간 (돌)
	local slope = math.atan2(E, L)
	local len = math.sqrt(E * E + L * L)
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(1, 2.4, len), at(sx * (W2 / 2 + 0.5), E / 2 + 1.2, L / 2) * CFrame.Angles(-slope, 0, 0), STONE_D, Mat.Cobblestone, "StairRail")
		P(f, Vector3.new(1.3, 0.4, len), at(sx * (W2 / 2 + 0.5), E / 2 + 2.5, L / 2) * CFrame.Angles(-slope, 0, 0), STONE, Mat.Slate, "StairRailCap")
		-- 아래 받침 (난간 밑 축대)
		P(f, Vector3.new(1.2, 1, 1.2), at(sx * (W2 / 2 + 0.5), 0.5, 0.2), STONE_D, Mat.Slate, "RailFoot")
	end
	-- 계단 중간 쉼터 등불 (1/3, 2/3 높이)
	for _, k in ipairs({ 1 / 3, 2 / 3 }) do
		for _, sx in ipairs({ -1, 1 }) do
			local z = L * k
			lantern(f, at(sx * (W2 / 2 + 2.4), E * k - 0.2, z))
		end
	end

	-- 산문 (계단 아래): 붉은 기둥 둘 + 들보 + 기와지붕 + 현판
	local col = theme.column or LACQUER
	for _, sx in ipairs({ -1, 1 }) do
		P(f, Vector3.new(2.2, 1, 2.2), at(sx * 6.5, 0.5, -3), STONE_D, Mat.Slate, "GateBase")
		P(f, Vector3.new(1.4, 13, 1.4), at(sx * 6.5, 7, -3), col, Mat.Wood, "GatePillar")
	end
	P(f, Vector3.new(16, 1.2, 1.6), at(0, 11.4, -3), col, Mat.Wood, "GateBeam")
	P(f, Vector3.new(15, 1, 1.4), at(0, 13.6, -3), rgb(60, 110, 100), Mat.Wood, "GateBracket")
	S.hipRoof(f, at(0, 14.2, -3), 20, 6, 3.2, theme.roof or rgb(50, 56, 66), theme.ridge, theme.roofMat)
	plaque(f, at(0, 9.6, -3.9), r.name)
	for _, sx in ipairs({ -1, 1 }) do
		lantern(f, at(sx * 9.5, 0, -6))
	end

	-- 대지 앞 끝 난간 (계단 자리만 비우고 좌우로)
	local rc = t.rect
	local edgeZ = rc[3] + 0.8
	for _, side in ipairs({ { rc[1] + 2, -W2 / 2 - 1 }, { W2 / 2 + 1, rc[2] - 2 } }) do
		local x0, x1 = side[1], side[2]
		local w = x1 - x0
		P(f, Vector3.new(w, 2.2, 0.9), at((x0 + x1) / 2, E + 1.1, edgeZ), STONE_D, Mat.Cobblestone, "Balustrade")
		P(f, Vector3.new(w, 0.4, 1.2), at((x0 + x1) / 2, E + 2.4, edgeZ), STONE, Mat.Slate, "BalustradeCap")
		for x = x0, x1, 8 do
			P(f, Vector3.new(1.4, 3.2, 1.4), at(x, E + 1.6, edgeZ), STONE, Mat.Slate, "BalustradePost")
		end
	end
	-- 계단 꼭대기 등불
	for _, sx in ipairs({ -1, 1 }) do
		lantern(f, at(sx * (W2 / 2 + 2.6), E, L + 3))
	end
	f.Parent = root
	return id .. ": stairs " .. n
end

function M.stairsAll()
	local out = {}
	for _, e in ipairs(terraceRegions()) do
		table.insert(out, M.stairs(e.r.id))
		task.wait()
	end
	return table.concat(out, "\n")
end

-- 옛 본거지 자리의 포장(Pavement)·눈 칠을 걷어내고, 역참 → 산문까지 돌길을 깐다
function M.repaint(id)
	local W = wm()
	local r = W.byId[id]
	local t = W.terrace(r)
	if not t then
		return id .. ": no terrace"
	end
	local T = workspace.Terrain
	local c = r.pos
	local reg = Region3.new(Vector3.new(c.X - 100, -8, c.Z - 100), Vector3.new(c.X + 100, 4, c.Z + 100)):ExpandToGrid(4)
	T:ReplaceMaterial(reg, 4, Mat.Pavement, Mat.Grass)
	T:ReplaceMaterial(reg, 4, Mat.Snow, Mat.Ground)
	local function paint(p, half)
		local rg = Region3.new(Vector3.new(p.X - half, -8, p.Z - half), Vector3.new(p.X + half, 4, p.Z + half)):ExpandToGrid(4)
		for _, m in ipairs({ Mat.Grass, Mat.LeafyGrass, Mat.Ground, Mat.Mud, Mat.Sandstone }) do
			T:ReplaceMaterial(rg, 4, m, Mat.Pavement)
		end
	end
	local st = W.stationPos(r)
	paint(st, 8)
	local a, b = st, t.gate.Position
	local n = math.ceil((b - a).Magnitude / 4)
	for i = 0, n do
		paint(a:Lerp(b, i / n), 4)
	end
	paint(b + t.gate.LookVector * 6, 8) -- 산문 앞마당
	return id .. ": repainted"
end

function M.repaintAll()
	local out = {}
	for _, e in ipairs(terraceRegions()) do
		table.insert(out, M.repaint(e.r.id))
	end
	return table.concat(out, " ")
end

-- 새 지형에 맞춰 본거지 장식 다시 짓기 (_SectBuilder.compound)
function M.rebuildAll()
	local S = require(game.ServerStorage._SectBuilder:Clone())
	local out = {}
	for _, e in ipairs(terraceRegions()) do
		local v = villageOf(e.r.id)
		if v then
			table.insert(out, e.r.id .. "=" .. tostring(S.compound(v, e.r)))
		end
		task.wait()
	end
	return table.concat(out, " ")
end

-- 본거지 크기 키우기: 모든 문파·세가 모델을 WorldMap.HQ_SCALE배로 (장식 포함 통째로)
--   산문파: 지금 배율(속성 HqScale)의 대지 프레임 → HQ_SCALE배 대지 프레임으로 옮긴 뒤 그 자리를 중심으로 확대
--   평지 본거지: 정문 쪽 지면 프레임을 중심으로 확대 (개방은 새 자리로 옮김)
-- oldPos: 위치가 바뀐 문파의 예전 pos (예: { beggars = Vector3.new(130, 0, 150) })
function M.scaleAll(oldPos)
	local W = wm()
	local k = W.HQ_SCALE or 1
	oldPos = oldPos or {}
	local nature = workspace:FindFirstChild("Nature")
	local out = {}
	for _, r in ipairs(W.regions) do
		local v = villageOf(r.id)
		if v and r.hq and (v:GetAttribute("HqScale") or 1) ~= k then
			local t = W.terrace(r)
			local frame
			local oldK = v:GetAttribute("HqScale") or 1
			if t then
				-- 지금 크기(oldK)일 때의 대지 프레임 → 새 크기(k)의 대지 프레임 (WorldMap.terrace의 hq와 같은 식)
				local hq1 = t.gate * CFrame.new(0, t.E, t.stairLen + 70 * oldK)
				frame = t.hq
				v:PivotTo(frame * hq1:Inverse() * v:GetPivot())
				clearNature(t)
			else
				local toTown = Vector3.new(-r.pos.X, 0, -r.pos.Z)
				local op = oldPos[r.id] or r.pos
				local oldF = CFrame.lookAt(op, op + Vector3.new(-op.X, 0, -op.Z))
				frame = CFrame.lookAt(r.pos, r.pos + toTown)
				v:PivotTo(frame * oldF:Inverse() * v:GetPivot())
				if nature then
					for _, m in ipairs(nature:GetChildren()) do
						local pos = m:IsA("Model") and m:GetPivot().Position or (m:IsA("BasePart") and m.Position)
						if pos and (Vector3.new(pos.X, 0, pos.Z) - r.pos).Magnitude < 100 * k then
							m:Destroy()
						end
					end
				end
			end
			v.WorldPivot = frame
			v:ScaleTo(k / (v:GetAttribute("HqScale") or 1) * v:GetScale())
			v:SetAttribute("HqScale", k)
			table.insert(out, r.id)
		end
		task.wait()
	end
	return "scaled " .. #out .. ": " .. table.concat(out, " ")
end

return M
