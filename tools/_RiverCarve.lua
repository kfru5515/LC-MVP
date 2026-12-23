-- ModuleScript | 위치: ServerStorage > _RiverCarve  (개발 도구, 게임 중에는 쓰지 않는다)
-- 황하·장강을 WorldMap.rivers 선을 따라 다시 판다.
--   산 자락(Skirt)·언덕 다듬기로 강의 절반쯤이 흙에 묻혀 지도에는 강이 있는데 실제로는 풀밭·산이었다
--   (나룻배·나루가 땅속에 묻혀 있던 것도 이 때문).
--   require(game.ServerStorage._RiverCarve).carve(1)  -- 1 = 황하, 2 = 장강 (Studio 편집 모드에서)
--
-- 방식
--   선을 6스터드마다 끊어, 그 자리 지형이 높으면 협곡처럼 양옆을 SLOPE 기울기로 깎는다
--   (높이 y에서 반폭 = 강폭/2 + (y - 수면) / SLOPE). 깎는 칸에 건물·성벽 같은 파트가 있으면 그 칸은 깎지 않는다.
--   강 자리에 건물이 걸치면(개봉 성벽, 모용세가 월동문) 그 근처만 옆으로 비켜 판다 (비킴은 앞뒤로 부드럽게 이어 붙인다).
--   바닥은 모래, 물은 수면(-1)까지. 낮은 곳에서는 강둑 양옆을 모래로 덮는다.
--   깎인 자리에 떠 버린 나무·바위(Nature)는 지운다.
local M = {}

local T = workspace.Terrain
local WATER_TOP = -1
local BED = -10
local SLOPE = 1.5

local function params()
	local P = RaycastParams.new()
	P.FilterType = Enum.RaycastFilterType.Include
	P.FilterDescendantsInstances = { T }
	P.IgnoreWater = true
	local ov = OverlapParams.new()
	ov.FilterType = Enum.RaycastFilterType.Exclude
	local ignore = { T, workspace:FindFirstChild("Nature"), workspace:FindFirstChild("SpawnPoints") }
	local world = workspace:FindFirstChild("World")
	if world then
		table.insert(ignore, world:FindFirstChild("Bridges"))
		table.insert(ignore, world:FindFirstChild("Bounds"))
		local ls = world:FindFirstChild("Landscape")
		if ls then
			table.insert(ignore, ls:FindFirstChild("Boats"))
		end
	end
	local clean = {}
	for _, v in ipairs(ignore) do
		if v then
			table.insert(clean, v)
		end
	end
	ov.FilterDescendantsInstances = clean
	return P, ov
end

-- 강 선을 6스터드 간격 점들로 (건물을 피해 옆으로 비킨 값까지)
function M.samples(ri)
	local WM = require(game.ReplicatedStorage.WorldMap)
	local rv = WM.rivers[ri]
	local _, ov = params()
	local s = {}
	for j = 1, #rv.points - 1 do
		local a, b = rv.points[j], rv.points[j + 1]
		a, b = Vector3.new(a.X, 0, a.Z), Vector3.new(b.X, 0, b.Z)
		local len = (b - a).Magnitude
		local d = (b - a).Unit
		for t = 0, len - 0.01, 6 do
			table.insert(s, { p = a + d * t, d = d, off = 0 })
		end
	end
	local last = rv.points[#rv.points]
	table.insert(s, { p = Vector3.new(last.X, 0, last.Z), d = s[#s].d, off = 0 })
	-- 건물 피하기: 강폭+24 칸에 파트가 걸리면 옆으로 10씩 비켜 본다
	local function blocked(p, d)
		local look = CFrame.lookAt(p + Vector3.new(0, 60, 0), p + Vector3.new(0, 60, 0) + d)
		return #workspace:GetPartBoundsInBox(look, Vector3.new(rv.width + 24, 400, 8), ov) > 0
	end
	for _, sm in ipairs(s) do
		if blocked(sm.p, sm.d) then
			local n = Vector3.new(-sm.d.Z, 0, sm.d.X)
			for k = 10, 80, 10 do
				if not blocked(sm.p + n * k, sm.d) then
					sm.off = k
					break
				elseif not blocked(sm.p - n * k, sm.d) then
					sm.off = -k
					break
				end
			end
		end
	end
	-- 비킴을 앞뒤로 부드럽게 (갑자기 꺾이지 않게): 최댓값 퍼뜨리기 후 평균
	local raw = {}
	for i, sm in ipairs(s) do
		raw[i] = sm.off
	end
	local spread = {}
	for i = 1, #s do
		local best = 0
		for k = -10, 10 do
			local v = raw[i + k]
			if v and math.abs(v) > math.abs(best) then
				best = v * (1 - math.abs(k) / 11)
			end
		end
		spread[i] = best
	end
	for i, sm in ipairs(s) do
		local sum, n = 0, 0
		for k = -4, 4 do
			if spread[i + k] then
				sum += spread[i + k]
				n += 1
			end
		end
		sm.off = sum / n
		local nrm = Vector3.new(-sm.d.Z, 0, sm.d.X)
		sm.c = sm.p + nrm * sm.off
	end
	return s, rv
end

function M.carve(ri)
	local P, ov = params()
	local s, rv = M.samples(ri)
	local half = rv.width / 2
	local cut, skipped = 0, 0
	for i, sm in ipairs(s) do
		local c = sm.c
		local look = CFrame.lookAt(c, c + sm.d)
		-- 이 자리 지형 높이 (양옆까지 보고 가장 높은 값)
		local top = WATER_TOP
		local lats = { 0 }
		for k = 0, 12 do
			table.insert(lats, half + k * 8)
			table.insert(lats, -(half + k * 8))
		end
		for _, lat in ipairs(lats) do
			local q = (look * CFrame.new(lat, 0, 0)).Position
			local r = workspace:Raycast(Vector3.new(q.X, 500, q.Z), Vector3.new(0, -700, 0), P)
			if r then
				top = math.max(top, r.Position.Y)
			end
		end
		-- 수면 위: 높이마다 반폭을 넓혀 비탈 협곡으로
		for y = WATER_TOP, top + 6, 4 do
			local hw = half + math.max(0, y - WATER_TOP) / SLOPE
			local box = look * CFrame.new(0, y + 2, 0)
			-- 칸에 건물이 걸리면 폭을 줄여 가며 다시 (강 물길 폭까지는 꼭 판다: 막히면 강이 끊긴다)
			local done = false
			for _, f in ipairs({ 1, 0.8, 0.6, 0.4 }) do
				local w = math.max(half, hw * f)
				local size = Vector3.new(w * 2, 4, 7)
				if #workspace:GetPartBoundsInBox(box, size, ov) == 0 then
					T:FillBlock(box, size, Enum.Material.Air)
					cut += 1
					done = true
					break
				end
			end
			if not done then
				skipped += 1
			end
		end
		-- 바닥·물·모래 강둑
		T:FillBlock(look * CFrame.new(0, BED - 2, 0), Vector3.new(rv.width + 6, 4, 7), Enum.Material.Sand)
		T:FillBlock(look * CFrame.new(0, (BED + WATER_TOP) / 2, 0), Vector3.new(rv.width, WATER_TOP - BED, 7), Enum.Material.Water)
		if top < 12 then
			T:FillBlock(look * CFrame.new(-half - 7, WATER_TOP - 1.5, 0), Vector3.new(14, 3, 7), Enum.Material.Sand)
			T:FillBlock(look * CFrame.new(half + 7, WATER_TOP - 1.5, 0), Vector3.new(14, 3, 7), Enum.Material.Sand)
		end
		if i % 20 == 0 then
			task.wait()
		end
	end
	-- 떠 버린 나무·바위 지우기
	local removed = 0
	local nature = workspace:FindFirstChild("Nature")
	if nature then
		for _, m in ipairs(nature:GetChildren()) do
			local ok, cf, size = pcall(function()
				return m:GetBoundingBox()
			end)
			if ok then
				-- (레이는 위에서 쏜다: 땅속에서 시작하면 지형에 맞지 않는다)
				local bottom = cf.Position.Y - size.Y / 2
				local from = Vector3.new(cf.Position.X, bottom + 60, cf.Position.Z)
				local r = workspace:Raycast(from, Vector3.new(0, -160, 0), P)
				local PW = RaycastParams.new()
				PW.FilterType = Enum.RaycastFilterType.Include
				PW.FilterDescendantsInstances = { T }
				local w = workspace:Raycast(from, Vector3.new(0, -160, 0), PW)
				if (r and bottom - r.Position.Y > 2) or (w and w.Material == Enum.Material.Water) then
					m:Destroy()
					removed += 1
				end
			end
		end
	end
	return string.format("%s: samples %d, cut %d, skipped(건물) %d, removed nature %d", rv.name, #s, cut, skipped, removed)
end

return M
