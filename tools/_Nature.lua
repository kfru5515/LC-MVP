-- 개발용: 지형 재질 칠하기, 산 재생성, 나무·바위 배치 (Studio 편집 모드에서 실행)
local N = {}
local T = workspace.Terrain
local Mat = Enum.Material
local function wm() return require(game.ReplicatedStorage.WorldMap:Clone()) end

local function smooth(e0, e1, x)
	local t = math.clamp((x - e0) / (e1 - e0), 0, 1)
	return t * t * (3 - 2 * t)
end

-- 건물·길·역참 주변 보호 (0 = 완전히 평평하게, 1 = 영향 없음)
local function buildMask(W)
	local pts, segs = {}, {}
	for _, r in ipairs(W.regions) do
		table.insert(pts, { r.pos, 55, 100 })
		if not r.noStation then table.insert(pts, { W.stationPos(r), 16, 40 }) end
		if r.id ~= "luoyang" then
			local route = { Vector3.zero }
			for _, v in ipairs(r.via or {}) do table.insert(route, v) end
			table.insert(route, r.pos)
			for i = 1, #route - 1 do table.insert(segs, { route[i], route[i + 1] }) end
		end
	end
	table.insert(pts, { Vector3.zero, 85, 140 })
	return function(x, z, roadPad)
		local k = 1
		for _, p in ipairs(pts) do
			local d = math.sqrt((x - p[1].X) ^ 2 + (z - p[1].Z) ^ 2)
			if d < p[3] then k = math.min(k, smooth(p[2], p[3], d)) end
		end
		for _, s in ipairs(segs) do
			local a, b = s[1], s[2]
			local abx, abz = b.X - a.X, b.Z - a.Z
			local len2 = abx * abx + abz * abz
			local t = len2 > 0 and math.clamp(((x - a.X) * abx + (z - a.Z) * abz) / len2, 0, 1) or 0
			local d = math.sqrt((x - a.X - abx * t) ^ 2 + (z - a.Z - abz * t) ^ 2)
			local r0, r1 = 10 + (roadPad or 0), 34 + (roadPad or 0)
			if d < r1 then k = math.min(k, smooth(r0, r1, d)) end
		end
		return k
	end
end
N.buildMask = buildMask

---------------------------------------------------------------- 색감
function N.palette()
	local c = Color3.fromRGB
	T:SetMaterialColor(Mat.Grass, c(122, 138, 74))
	T:SetMaterialColor(Mat.LeafyGrass, c(84, 108, 58))
	T:SetMaterialColor(Mat.Ground, c(134, 110, 80))
	T:SetMaterialColor(Mat.Mud, c(100, 82, 64))
	T:SetMaterialColor(Mat.Rock, c(120, 114, 106))
	T:SetMaterialColor(Mat.Slate, c(88, 88, 94))
	T:SetMaterialColor(Mat.Sandstone, c(178, 146, 104))
	T:SetMaterialColor(Mat.Sand, c(198, 178, 136))
	T.Decoration = false -- 3D 풀잎 끄기 (잔디 과다 + 모바일 부담)
	T.WaterColor = c(62, 112, 118)
	T.WaterTransparency = 0.55
	T.WaterWaveSize = 0.12
	T.WaterReflectance = 0.6
	return "palette ok"
end

---------------------------------------------------------------- 평야 재질
local function groundMat(x, z)
	local n1 = math.noise(x / 220, z / 220, 3.3)
	local n2 = math.noise(x / 60, z / 60, 8.8)
	local v = n1 * 0.65 + n2 * 0.35
	if x < -850 then -- 서역 (곤륜·당가 쪽): 메마른 황토
		if v < -0.12 then return Mat.Sandstone end
		if v < 0.22 then return Mat.Ground end
		return Mat.Grass
	elseif z < -330 then -- 황하 이북: 건조한 초원
		if v < -0.02 then return Mat.Ground end
		if v < 0.3 then return Mat.Grass end
		return Mat.LeafyGrass
	elseif z > 960 then -- 강남: 습하고 짙은 초지
		if v < -0.3 then return Mat.Mud end
		if v > -0.02 then return Mat.LeafyGrass end
		return Mat.Grass
	end
	if v < -0.22 then return Mat.Ground end
	if v > 0.16 then return Mat.LeafyGrass end
	return Mat.Grass
end

function N.paintGround()
	local b = wm().bounds
	local pad = 120
	local x0 = math.floor((b.minX - pad) / 4) * 4
	local x1 = math.ceil((b.maxX + pad) / 4) * 4
	local z0 = math.floor((b.minZ - pad) / 4) * 4
	local z1 = math.ceil((b.maxZ + pad) / 4) * 4
	local CH = 128
	local changed = 0
	for cx = x0, x1 - 1, CH do
		for cz = z0, z1 - 1, CH do
			local ex, ez = math.min(cx + CH, x1), math.min(cz + CH, z1)
			local region = Region3.new(Vector3.new(cx, -4, cz), Vector3.new(ex, 0, ez))
			local mats, occ = T:ReadVoxels(region, 4)
			local sx, sy, sz = mats.Size.X, mats.Size.Y, mats.Size.Z
			for ix = 1, sx do
				for iz = 1, sz do
					for iy = 1, sy do
						if mats[ix][iy][iz] == Mat.Grass then
							mats[ix][iy][iz] = groundMat(cx + (ix - 0.5) * 4, cz + (iz - 0.5) * 4)
							changed += 1
						end
					end
				end
			end
			T:WriteVoxels(region, 4, mats, occ)
		end
		task.wait()
	end
	return "ground painted " .. changed
end

---------------------------------------------------------------- 산
local function ridge(x, z, f, seed)
	local n = 1 - math.abs(math.noise(x * f, z * f, seed))
	return n * n
end

-- 산 모양: 넓은 산자락 + 여러 개의 뾰족한 봉우리(중국 산수화식 군봉) + 능선 침식
local peakCache = {}
local function peaksOf(m, seed)
	local key = tostring(m.at) .. seed
	if peakCache[key] then return peakCache[key] end
	local rnd = Random.new(math.floor(seed * 1000) + 17)
	local list = { { x = m.at.X + rnd:NextNumber(-0.08, 0.08) * m.radius, z = m.at.Z + rnd:NextNumber(-0.08, 0.08) * m.radius, h = 1, w = 0.34 } }
	local n = m.peaks or 6
	for i = 1, n do
		local a = (i / n) * math.pi * 2 + rnd:NextNumber(-0.4, 0.4)
		local d = rnd:NextNumber(0.22, 0.58) * m.radius
		table.insert(list, {
			x = m.at.X + math.cos(a) * d,
			z = m.at.Z + math.sin(a) * d,
			h = rnd:NextNumber(0.42, 0.8) * (1 - d / m.radius * 0.5),
			w = rnd:NextNumber(0.16, 0.26),
		})
	end
	peakCache[key] = list
	return list
end

local function mh(m, seed, x, z)
	local dx, dz = x - m.at.X, z - m.at.Z
	local d0 = math.sqrt(dx * dx + dz * dz) / m.radius
	if d0 >= 1 then return 0 end
	local warp = m.radius * 0.18
	local wx = x + math.noise(x / 110, z / 110, seed + 0.5) * warp
	local wz = z + math.noise(x / 110 + 9.1, z / 110, seed + 2.5) * warp
	-- 산자락
	local base = (1 - d0) ^ 1.7 * 0.32
	-- 봉우리들 (부드러운 최대값으로 합쳐 골짜기가 생기게)
	local acc = 0
	for _, p in ipairs(peaksOf(m, seed)) do
		local pd = math.sqrt((wx - p.x) ^ 2 + (wz - p.z) ^ 2) / (p.w * m.radius)
		local v = p.h * math.exp(-(pd ^ 1.35))
		acc += v ^ 6
	end
	local peaks = acc ^ (1 / 6)
	local r = ridge(x, z, 1 / 120, seed) * 0.45 + ridge(x, z, 1 / 48, seed + 3.3) * 0.35 + ridge(x, z, 1 / 19, seed + 7.7) * 0.2
	local h = m.height * math.max(base, peaks) * (0.62 + 0.5 * r)
	h *= smooth(0, 0.22, 1 - d0)
	if m.sharp then -- 화산: 깎아지른 단애 (계단식 절벽)
		local step = 18
		local t = h / step
		local fl = math.floor(t)
		h = (fl + smooth(0.4, 1, t - fl)) * step
	end
	return h
end
N.mh = mh

local function seedOf(id)
	return (#id * 13.7 + string.byte(id, 1)) % 50
end

function N.mountain(id, mask)
	local W = wm()
	local r = W.byId[id]
	local m = r.mountain
	mask = mask or buildMask(W)
	local seed = seedOf(id)
	local R = m.radius
	local TOP = m.height * 1.3
	local H = math.ceil((m.height * 1.7 + 12) / 4) * 4 -- 예전(더 높던) 지형까지 비우도록 여유
	local x0 = math.floor((m.at.X - R) / 4) * 4
	local x1 = math.ceil((m.at.X + R) / 4) * 4
	local z0 = math.floor((m.at.Z - R) / 4) * 4
	local z1 = math.ceil((m.at.Z + R) / 4) * 4
	-- 높이 지도 (테두리 1칸 포함, 경사 계산용)
	local nx, nz = (x1 - x0) / 4, (z1 - z0) / 4
	local hm = {}
	for ix = 0, nx + 1 do
		local col = {}
		for iz = 0, nz + 1 do
			local wx, wz = x0 + (ix - 0.5) * 4, z0 + (iz - 0.5) * 4
			col[iz] = mh(m, seed, wx, wz) * mask(wx, wz)
		end
		hm[ix] = col
	end
	local TILE = 96
	for tx = x0, x1 - 1, TILE do
		for tz = z0, z1 - 1, TILE do
			local tx1, tz1 = math.min(tx + TILE, x1), math.min(tz + TILE, z1)
			local sx, sy, szz = (tx1 - tx) / 4, H / 4, (tz1 - tz) / 4
			local mats, occ = table.create(sx), table.create(sx)
			for ix = 1, sx do
				local gx = (tx - x0) / 4 + ix
				local mx, ox = table.create(sy), table.create(sy)
				for iy = 1, sy do mx[iy] = table.create(szz, Mat.Air) ox[iy] = table.create(szz, 0) end
				for iz = 1, szz do
					local gz = (tz - z0) / 4 + iz
					local h = hm[gx][gz]
					if h > 0.5 then
						local s = math.max(math.abs(hm[gx + 1][gz] - hm[gx - 1][gz]), math.abs(hm[gx][gz + 1] - hm[gx][gz - 1])) / 8
						local wx, wz = tx + (ix - 0.5) * 4, tz + (iz - 0.5) * 4
						local hr = h / TOP
						local n = math.noise(wx / 26, wz / 26, seed + 4.4)
						local top
						if m.snow and hr > 0.6 then
							top = s > 1.3 and Mat.Rock or Mat.Snow
						elseif s > 1.7 then
							top = Mat.Slate
						elseif s > 0.95 then
							top = Mat.Rock
						elseif m.desert then
							top = hr < 0.55 and Mat.Sandstone or (n > 0 and Mat.Rock or Mat.Ground)
						elseif hr < 0.22 then
							top = n > -0.1 and Mat.LeafyGrass or Mat.Grass
						elseif hr < 0.5 then
							top = n > 0.05 and Mat.LeafyGrass or Mat.Ground
						else
							top = n > 0.15 and Mat.Ground or Mat.Rock
						end
						local topIy = math.floor(h / 4) + 1
						for iy = 1, math.min(sy, topIy) do
							local yb = (iy - 1) * 4
							local o = math.clamp((h - yb) / 4, 0, 1)
							if o > 0 then
								ox[iy][iz] = o
								mx[iy][iz] = (topIy - iy <= 1) and top or Mat.Rock
							end
						end
					end
				end
				mats[ix], occ[ix] = mx, ox
			end
			T:WriteVoxels(Region3.new(Vector3.new(tx, 0, tz), Vector3.new(tx1, H, tz1)), 4, mats, occ)
			task.wait()
		end
	end
	return id .. " ok"
end

function N.peak(id, mask)
	local W = wm()
	local m = W.byId[id].mountain
	mask = mask or buildMask(W)
	local seed = seedOf(id)
	local best, bp = 0, m.at
	for dx = -m.radius * 0.7, m.radius * 0.7, 6 do
		for dz = -m.radius * 0.7, m.radius * 0.7, 6 do
			local x, z = m.at.X + dx, m.at.Z + dz
			local h = mh(m, seed, x, z) * mask(x, z)
			if h > best then best, bp = h, Vector3.new(x, h, z) end
		end
	end
	return bp
end

function N.allMountains()
	local W = wm()
	local mask = buildMask(W)
	local done = {}
	for _, r in ipairs(W.regions) do
		if r.mountain then
			N.mountain(r.id, mask)
			-- 봉우리 이름표 위치 갱신
			for _, v in ipairs(workspace.World.Villages:GetChildren()) do
				if v:GetAttribute("RegionId") == r.id and v:FindFirstChild("PeakAnchor") then
					v.PeakAnchor.Position = N.peak(r.id, mask) + Vector3.new(0, 16, 0)
				end
			end
			table.insert(done, r.id)
		end
	end
	return "mountains: " .. table.concat(done, ",")
end

---------------------------------------------------------------- 나무·바위
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Include
rayParams.FilterDescendantsInstances = { T }

function N.groundAt(x, z)
	local res = workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -800, 0), rayParams)
	if not res then return nil end
	return res.Position, res.Material, res.Normal
end

return N
