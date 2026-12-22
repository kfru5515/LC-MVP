-- 개발 도구: 산자락 만들기. 게임에서는 쓰지 않는다.
-- 산이 평지에서 수직 벽처럼 솟은 곳(산기슭 4스터드 만에 30~50 높이)에, 바닥부터 완만한 비탈(돌무더기·풀밭)을 덧붙인다.
--   - 땅을 깎지 않고 더하기만 한다 (산 모양·정상은 그대로)
--   - 산 아래쪽(바닥 + MAX_RAISE 높이까지)만 채운다
--   - 물(강·호수), 건물·길·나무 같은 파트가 있는 칸, 문파 입구 근처는 건드리지 않는다
-- 쓰는 법 (스튜디오 Edit, 명령창):
--   local S = require(game.ServerStorage._Skirt:Clone())
--   print(S.run("taishan", true))   -- 시험: 채울 칸 수만 센다
--   print(S.run("taishan"))         -- 실제로 채운다
--   print(S.runAll())                -- 모든 산
local S = {}

local CELL = 4
local SLOPE = 0.95 -- 1스터드 갈 때 오를 수 있는 높이 (약 44도)
local MAX_RAISE = 34 -- 바닥에서 이 높이까지만 비탈을 붙인다

local function wm()
	return require(game.ReplicatedStorage.WorldMap:Clone())
end

local terrainParams = RaycastParams.new()
terrainParams.FilterType = Enum.RaycastFilterType.Include
terrainParams.FilterDescendantsInstances = { workspace.Terrain }

local overlap = OverlapParams.new()
overlap.FilterType = Enum.RaycastFilterType.Exclude
overlap.FilterDescendantsInstances = { workspace.Terrain }

local function surface(x, z)
	local r = workspace:Raycast(Vector3.new(x, 900, z), Vector3.new(0, -1100, 0), terrainParams)
	if not r then
		return nil
	end
	return r.Position.Y, r.Material
end

function S.run(regionId, dry)
	local W = wm()
	local region = W.byId[regionId]
	local m = region and region.mountain
	if not m then
		return regionId .. ": 산 없음"
	end
	local entrances = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == "HqEntrance" and d:IsA("BasePart") then
			table.insert(entrances, d.Position)
		end
	end
	local half = math.floor(m.radius * 1.5 / CELL) * CELL
	local n = half * 2 / CELL + 1
	local x0, z0 = m.at.X - half, m.at.Z - half
	-- 높이 지도
	local H, water = {}, {}
	local base = math.huge
	for i = 1, n do
		H[i], water[i] = {}, {}
		for j = 1, n do
			local y, mat = surface(x0 + (i - 1) * CELL, z0 + (j - 1) * CELL)
			H[i][j] = y or 0
			water[i][j] = (mat == Enum.Material.Water) or y == nil
			if y and mat ~= Enum.Material.Water then
				base = math.min(base, y)
			end
		end
		if i % 20 == 0 then
			task.wait()
		end
	end
	-- 비탈 한계로 채우기 (앞뒤로 두 번씩 훑는다)
	local F = {}
	for i = 1, n do
		F[i] = table.clone(H[i])
	end
	local d1, d2 = SLOPE * CELL, SLOPE * CELL * math.sqrt(2)
	local cap = base + MAX_RAISE
	local function relax(i, j, a, b, drop)
		if a < 1 or a > n or b < 1 or b > n or water[i][j] then
			return
		end
		local want = math.min(F[a][b], cap) - drop
		if want > F[i][j] then
			F[i][j] = want
		end
	end
	for _ = 1, 2 do
		for i = 1, n do
			for j = 1, n do
				relax(i, j, i - 1, j, d1)
				relax(i, j, i, j - 1, d1)
				relax(i, j, i - 1, j - 1, d2)
				relax(i, j, i - 1, j + 1, d2)
			end
		end
		for i = n, 1, -1 do
			for j = n, 1, -1 do
				relax(i, j, i + 1, j, d1)
				relax(i, j, i, j + 1, d1)
				relax(i, j, i + 1, j + 1, d2)
				relax(i, j, i + 1, j - 1, d2)
			end
		end
		task.wait()
	end
	-- 채우기
	local cells, maxRaise, skipped = 0, 0, 0
	for i = 1, n do
		for j = 1, n do
			local raise = F[i][j] - H[i][j]
			if raise >= 1 and not water[i][j] then
				local x, z = x0 + (i - 1) * CELL, z0 + (j - 1) * CELL
				local blocked = false
				for _, e in ipairs(entrances) do
					if (Vector3.new(e.X, 0, e.Z) - Vector3.new(x, 0, z)).Magnitude < 60 then
						blocked = true
						break
					end
				end
				if not blocked then
					local box = CFrame.new(x, (H[i][j] + F[i][j]) / 2, z)
					local parts = workspace:GetPartBoundsInBox(box, Vector3.new(CELL + 2, raise + 2, CELL + 2), overlap)
					if #parts > 0 then
						blocked = true
					end
				end
				if blocked then
					skipped += 1
				else
					cells += 1
					maxRaise = math.max(maxRaise, raise)
					if not dry then
						-- 아래는 흙, 높게 쌓인 곳은 돌 (돌무더기 산자락), 낮은 곳 겉은 풀
						local mat = raise > 10 and Enum.Material.Slate or Enum.Material.Ground
						workspace.Terrain:FillBlock(
							CFrame.new(x, H[i][j] + raise / 2 - 0.5, z),
							Vector3.new(CELL, raise + 1, CELL),
							mat
						)
						if raise <= 10 then
							workspace.Terrain:FillBlock(CFrame.new(x, F[i][j] - 0.5, z), Vector3.new(CELL, 1.5, CELL), Enum.Material.LeafyGrass)
						end
					end
				end
			end
		end
		if i % 10 == 0 then
			task.wait()
		end
	end
	return string.format("%s: 채운 칸 %d, 최대 %.0f, 건너뜀 %d (바닥 %.0f)", regionId, cells, maxRaise, skipped, base)
end

-- 깎기: 상자 안에서 낮은 땅(높이 < LOW)으로부터 멀어질수록 높아질 수 있는 한계(1스터드당 slope)를 넘는 부분을 깎는다.
-- 지형 생성 경계에 잘려 수직 벽처럼 선 산(예: 서남쪽 설산 x=-1768)을 비탈로 만든다. 평지는 그대로 둔다.
function S.carve(minX, maxX, minZ, maxZ, slope, dry)
	slope = slope or 1.25
	local LOW = 12
	local nx, nz = math.floor((maxX - minX) / CELL) + 1, math.floor((maxZ - minZ) / CELL) + 1
	local H, D = {}, {}
	for i = 1, nx do
		H[i], D[i] = {}, {}
		for j = 1, nz do
			local y = surface(minX + (i - 1) * CELL, minZ + (j - 1) * CELL) or 0
			H[i][j] = y
			D[i][j] = y < LOW and 0 or math.huge
		end
		if i % 20 == 0 then
			task.wait()
		end
	end
	-- 낮은 땅까지 거리 (스터드)
	local d1, d2 = CELL, CELL * math.sqrt(2)
	local function relax(i, j, a, b, d)
		if a >= 1 and a <= nx and b >= 1 and b <= nz and D[a][b] + d < D[i][j] then
			D[i][j] = D[a][b] + d
		end
	end
	for _ = 1, 2 do
		for i = 1, nx do
			for j = 1, nz do
				relax(i, j, i - 1, j, d1)
				relax(i, j, i, j - 1, d1)
				relax(i, j, i - 1, j - 1, d2)
				relax(i, j, i - 1, j + 1, d2)
			end
		end
		for i = nx, 1, -1 do
			for j = nz, 1, -1 do
				relax(i, j, i + 1, j, d1)
				relax(i, j, i, j + 1, d1)
				relax(i, j, i + 1, j + 1, d2)
				relax(i, j, i + 1, j - 1, d2)
			end
		end
		task.wait()
	end
	local cells, maxCut = 0, 0
	for i = 1, nx do
		for j = 1, nz do
			local cap = 2 + D[i][j] * slope
			local cut = H[i][j] - cap
			if D[i][j] < math.huge and cut > 2 then
				cells += 1
				maxCut = math.max(maxCut, cut)
				if not dry then
					local x, z = minX + (i - 1) * CELL, minZ + (j - 1) * CELL
					workspace.Terrain:FillBlock(CFrame.new(x, cap + cut / 2 + 1, z), Vector3.new(CELL, cut + 2, CELL), Enum.Material.Air)
					-- 새로 드러난 겉면: 높은 곳은 눈 덮인 바위, 낮은 곳은 바위
					workspace.Terrain:FillBlock(CFrame.new(x, cap - 1, z), Vector3.new(CELL, 2, CELL), cap > 120 and Enum.Material.Snow or Enum.Material.Rock)
				end
			end
		end
		if i % 10 == 0 then
			task.wait()
		end
	end
	return string.format("깎기 [%d..%d]x[%d..%d]: %d칸, 최대 %.0f", minX, maxX, minZ, maxZ, cells, maxCut)
end

-- 상자 채우기: 상자 안 높은 지형에서 바깥쪽으로 비탈(1스터드당 slope)이 내려오도록 흙·바위를 쌓는다 (높이 제한 없음).
-- 서남쪽 설산의 동쪽 면(x=-1768, 높이 350 수직 벽)처럼 깎으면 산이 무너지는 곳에 쓴다. 파트가 있는 칸·물은 건너뛴다.
function S.fillBox(minX, maxX, minZ, maxZ, slope, dry)
	slope = slope or 1.3
	local nx, nz = math.floor((maxX - minX) / CELL) + 1, math.floor((maxZ - minZ) / CELL) + 1
	local H, F, water = {}, {}, {}
	for i = 1, nx do
		H[i], F[i], water[i] = {}, {}, {}
		for j = 1, nz do
			local y, mat = surface(minX + (i - 1) * CELL, minZ + (j - 1) * CELL)
			H[i][j] = y or 0
			F[i][j] = y or 0
			water[i][j] = mat == Enum.Material.Water or y == nil
		end
		if i % 20 == 0 then
			task.wait()
		end
	end
	local d1, d2 = slope * CELL, slope * CELL * math.sqrt(2)
	local function relax(i, j, a, b, drop)
		if a >= 1 and a <= nx and b >= 1 and b <= nz and not water[i][j] and F[a][b] - drop > F[i][j] then
			F[i][j] = F[a][b] - drop
		end
	end
	for _ = 1, 3 do
		for i = 1, nx do
			for j = 1, nz do
				relax(i, j, i - 1, j, d1)
				relax(i, j, i, j - 1, d1)
				relax(i, j, i - 1, j - 1, d2)
				relax(i, j, i - 1, j + 1, d2)
			end
		end
		for i = nx, 1, -1 do
			for j = nz, 1, -1 do
				relax(i, j, i + 1, j, d1)
				relax(i, j, i, j + 1, d1)
				relax(i, j, i + 1, j + 1, d2)
				relax(i, j, i + 1, j - 1, d2)
			end
		end
		task.wait()
	end
	local cells, maxRaise = 0, 0
	for i = 1, nx do
		for j = 1, nz do
			local raise = F[i][j] - H[i][j]
			if raise >= 1 and not water[i][j] then
				local x, z = minX + (i - 1) * CELL, minZ + (j - 1) * CELL
				local parts = workspace:GetPartBoundsInBox(CFrame.new(x, (H[i][j] + F[i][j]) / 2, z), Vector3.new(CELL + 2, raise + 2, CELL + 2), overlap)
				local blocking = false
				for _, part in ipairs(parts) do
					if part.Name ~= "Boundary" then
						blocking = true
						break
					end
				end
				if not blocking then
					cells += 1
					maxRaise = math.max(maxRaise, raise)
					if not dry then
						workspace.Terrain:FillBlock(CFrame.new(x, H[i][j] + raise / 2 - 0.5, z), Vector3.new(CELL, raise + 1, CELL), Enum.Material.Rock)
						-- 겉면: 높은 곳은 눈, 중간은 바위, 낮은 곳은 풀
						local top = F[i][j]
						local skin = top > 160 and Enum.Material.Snow or top > 40 and Enum.Material.Slate or Enum.Material.LeafyGrass
						workspace.Terrain:FillBlock(CFrame.new(x, top - 0.75, z), Vector3.new(CELL, 1.5, CELL), skin)
					end
				end
			end
		end
		if i % 8 == 0 then
			task.wait()
		end
	end
	return string.format("채우기 [%d..%d]x[%d..%d]: %d칸, 최대 %.0f", minX, maxX, minZ, maxZ, cells, maxRaise)
end

function S.runAll(dry)
	local out = {}
	for _, r in ipairs(wm().regions) do
		if r.mountain then
			table.insert(out, S.run(r.id, dry))
		end
	end
	return table.concat(out, "\n")
end

return S
