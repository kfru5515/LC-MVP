-- 개발용: 지형 이음새 손질 (Studio 편집 모드에서 실행, 여러 번 실행해도 같다)
--   local F = require(game.ServerStorage._TerrainFix:Clone())
--   F.voids()        지표 밑에 숨은 빈 틈(공기·물 4~8스터드)을 위쪽 흙으로 메운다.
--                    지형을 여러 번 겹쳐 쌓으면서 생긴 틈 때문에 비탈·물가에서 땅이 얇은 판처럼 떠 보이고 잘린 단면이 드러났다.
--   F.slopes(dry)    거의 수직인 벽(4스터드 만에 높이 차가 큰 곳)의 발치에 비탈을 덧붙인다. 깎지 않고 더하기만 한다.
--                    건물·성벽·다리 같은 World 파트가 있는 칸, 물(강·바다), 길 위는 건드리지 않는다.
--   F.decor()        떠 있는 나무·소품(문파·마을 안 장식 포함)을 바로 아래 땅이나 바닥 파트에 맞춘다.
--   그다음 require(game.ServerStorage._GroundFix:Clone()).run() 으로 들판 나무를 다시 땅에 맞춘다.
--   F.props()        천마신교·마교 가는 길·장강수로채·보스 거처의 땅바닥 작은 소품(돌·뼈·짐짝·등롱 등) 충돌을 끈다.
--                    보법·질주로 지나가다 발이 걸려 넘어지던 곳. 성벽 위 여장·난간·계단·나무 줄기는 그대로 둔다.
--   F.flames()       옆으로 눕힌 원기둥(화로·횃불 그릇)에 붙은 Fire가 옆으로 뿜어지던 것을 바로잡는다:
--                    그릇 위에 보이지 않는 곧은 파트(FlameAnchor)를 두고 Fire·PointLight를 옮긴다. 다시 지은 뒤 한 번 더 부른다.
local F = {}

function F.flames()
	local n = 0
	for _, f in ipairs(workspace:GetDescendants()) do
		if f:IsA("Fire") and f.Parent:IsA("BasePart") and f.Parent.CFrame.UpVector.Y < 0.7 then
			local b = f.Parent
			local cf, s = b.CFrame, b.Size
			local ext = math.abs(cf.RightVector.Y) * s.X / 2 + math.abs(cf.UpVector.Y) * s.Y / 2 + math.abs(cf.LookVector.Y) * s.Z / 2
			local a = Instance.new("Part")
			a.Name = "FlameAnchor"
			a.Size = Vector3.new(0.4, 0.4, 0.4)
			a.Transparency = 1
			a.Anchored = true
			a.CanCollide = false
			a.CanQuery = false
			a.CanTouch = false
			a.CastShadow = false
			a.CFrame = CFrame.new(b.Position.X, b.Position.Y + ext + 0.3, b.Position.Z) -- 그릇 윗면 바로 위
			a.Parent = b.Parent
			f.Parent = a
			for _, l in ipairs(b:GetChildren()) do
				if l:IsA("PointLight") then
					l.Parent = a
				end
			end
			n += 1
		end
	end
	return "flames " .. n
end

local T = workspace.Terrain
local Mat = Enum.Material
local Air, Water = Mat.Air, Mat.Water
local Y0, Y1 = -24, 404
local CH = 256 -- 한 번에 읽는 칸 (스터드)
local AREA = { minX = -2560, maxX = 1792, minZ = -1024, maxZ = 1792 }

local function solid(m, o)
	return m ~= Air and m ~= Water and o > 0.4
end

-- 1) 숨은 빈 틈 메우기
function F.voids()
	local filled, cols = 0, 0
	for cx = AREA.minX, AREA.maxX - 1, CH do
		for cz = AREA.minZ, AREA.maxZ - 1, CH do
			local reg = Region3.new(Vector3.new(cx, Y0, cz), Vector3.new(cx + CH, Y1, cz + CH))
			local mats, occ = T:ReadVoxels(reg, 4)
			local SX, SY, SZ = mats.Size.X, mats.Size.Y, mats.Size.Z
			local changed = false
			for ix = 1, SX do
				local mx, ox = mats[ix], occ[ix]
				for iz = 1, SZ do
					local top
					for iy = SY, 1, -1 do
						if solid(mx[iy][iz], ox[iy][iz]) then
							top = iy
							break
						end
					end
					local bottom
					if top then
						for iy = 1, top do
							if solid(mx[iy][iz], ox[iy][iz]) then
								bottom = iy
								break
							end
						end
					end
					if top and bottom and top - bottom > 1 then
						local fillMat = mx[top][iz]
						local did = false
						for iy = top - 1, bottom + 1, -1 do
							if solid(mx[iy][iz], ox[iy][iz]) then
								fillMat = mx[iy][iz]
							else
								mx[iy][iz] = fillMat
								ox[iy][iz] = 1
								filled += 1
								did = true
							end
						end
						if did then
							cols += 1
							changed = true
						end
					end
				end
			end
			if changed then
				T:WriteVoxels(reg, 4, mats, occ)
			end
		end
	end
	return string.format("voids: columns %d · voxels %d", cols, filled)
end

-- 길 경로 (WorldBuilder.routeOf) — 길 위는 비탈을 덧붙이지 않는다
local function roadMask()
	local mask = {}
	local ok, WB = pcall(function()
		return require(game.ServerStorage._WorldBuilder:Clone())
	end)
	local W = require(game.ReplicatedStorage.WorldMap:Clone())
	if not ok then
		return mask
	end
	for _, r in ipairs(W.regions) do
		local okR, pts = pcall(WB.routeOf, W, r)
		if okR and pts then
			for i = 1, #pts - 1 do
				local a, b = pts[i], pts[i + 1]
				local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
				local L = d.Magnitude
				for t = 0, L, 3 do
					local c = a + d.Unit * t
					for dx = -12, 12, 4 do
						for dz = -12, 12, 4 do
							mask[math.floor((c.X + dx) / 4) .. "," .. math.floor((c.Z + dz) / 4)] = true
						end
					end
				end
			end
		end
	end
	return mask
end

local SKIP_DECOR = { Nature = true, Biomes = true, Trees = true, Boats = true, LakeDecor = true }
local function isDecor(p)
	local a = p.Parent
	while a and a ~= workspace do
		if SKIP_DECOR[a.Name] then
			return true
		end
		a = a.Parent
	end
	return false
end

-- 2) 수직 벽 발치에 비탈
--   SLOPE: 4스터드 갈 때 오를 수 있는 높이 = 4*SLOPE (1.4 → 약 54도). 이보다 가파른 곳만 손댄다
--   MAXRAISE: 한 칸을 이 이상 높이지 않는다
function F.slopes(dry, SLOPE, MAXRAISE)
	SLOPE = SLOPE or 1.4
	MAXRAISE = MAXRAISE or 44
	local M = 64 -- 가장자리 여유 (이웃 덩어리의 벽이 넘어오도록)
	local roads = roadMask()
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { workspace.World }
	local stat = { cols = 0, vox = 0 }
	local drop = 4 * SLOPE
	local dropD = 4 * math.sqrt(2) * SLOPE
	for cx = AREA.minX, AREA.maxX - 1, CH do
		for cz = AREA.minZ, AREA.maxZ - 1, CH do
			local reg = Region3.new(Vector3.new(cx - M, Y0, cz - M), Vector3.new(cx + CH + M, Y1, cz + CH + M))
			local mats, occ = T:ReadVoxels(reg, 4)
			local SX, SY, SZ = mats.Size.X, mats.Size.Y, mats.Size.Z
			-- 높이 · 맨 위 재질 · 물 여부
			local H, TOP, TM, WET, LOCK = {}, {}, {}, {}, {}
			for ix = 1, SX do
				H[ix], TOP[ix], TM[ix], WET[ix], LOCK[ix] = {}, {}, {}, {}, {}
				local mx, ox = mats[ix], occ[ix]
				for iz = 1, SZ do
					local top = 0
					for iy = SY, 1, -1 do
						if solid(mx[iy][iz], ox[iy][iz]) then
							top = iy
							break
						end
					end
					TOP[ix][iz] = top
					H[ix][iz] = top > 0 and (Y0 + (top - 1) * 4 + ox[top][iz] * 4) or -1e9
					TM[ix][iz] = top > 0 and mx[top][iz] or Air
					local wet = false
					for iy = top + 1, math.min(SY, top + 3) do
						if mx[iy][iz] == Water then
							wet = true
						end
					end
					WET[ix][iz] = wet
					local wx, wz = cx - M + (ix - 1) * 4, cz - M + (iz - 1) * 4
					LOCK[ix][iz] = wet or top == 0 or roads[math.floor(wx / 4) .. "," .. math.floor(wz / 4)] or false
				end
			end
			-- 건물 파트 칸
			local parts = workspace:GetPartBoundsInBox(
				CFrame.new(cx + CH / 2, (Y0 + Y1) / 2, cz + CH / 2),
				Vector3.new(CH + 2 * M, Y1 - Y0, CH + 2 * M),
				op
			)
			for _, p in ipairs(parts) do
				if (p.Transparency < 0.95 or p.CanCollide) and not isDecor(p) then
					local cf, s = p.CFrame, p.Size
					local ex = (math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z) / 2 + 3
					local ez = (math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z) / 2 + 3
					local x0 = math.max(1, math.floor((p.Position.X - ex - (cx - M)) / 4) + 1)
					local x1 = math.min(SX, math.floor((p.Position.X + ex - (cx - M)) / 4) + 1)
					local z0 = math.max(1, math.floor((p.Position.Z - ez - (cz - M)) / 4) + 1)
					local z1 = math.min(SZ, math.floor((p.Position.Z + ez - (cz - M)) / 4) + 1)
					for ix = x0, x1 do
						for iz = z0, z1 do
							LOCK[ix][iz] = true
						end
					end
				end
			end
			-- 목표 높이: 이웃보다 drop 넘게 낮으면 끌어올린다 (두 방향 훑기 ×2)
			local G = {}
			for ix = 1, SX do
				G[ix] = {}
				for iz = 1, SZ do
					G[ix][iz] = H[ix][iz]
				end
			end
			local function relax(ix, iz, nx, nz, d)
				if nx < 1 or nx > SX or nz < 1 or nz > SZ or LOCK[ix][iz] then
					return
				end
				local want = G[nx][nz] - d
				if want > G[ix][iz] then
					G[ix][iz] = math.min(want, H[ix][iz] + MAXRAISE)
				end
			end
			for _ = 1, 2 do
				for ix = 1, SX do
					for iz = 1, SZ do
						relax(ix, iz, ix - 1, iz, drop)
						relax(ix, iz, ix, iz - 1, drop)
						relax(ix, iz, ix - 1, iz - 1, dropD)
						relax(ix, iz, ix + 1, iz - 1, dropD)
					end
				end
				for ix = SX, 1, -1 do
					for iz = SZ, 1, -1 do
						relax(ix, iz, ix + 1, iz, drop)
						relax(ix, iz, ix, iz + 1, drop)
						relax(ix, iz, ix + 1, iz + 1, dropD)
						relax(ix, iz, ix - 1, iz + 1, dropD)
					end
				end
			end
			-- 채우기 (가장자리 여유 칸은 이웃 덩어리 차례에 채운다)
			local changed = false
			local m0 = M / 4
			for ix = m0 + 1, SX - m0 do
				local mx, ox = mats[ix], occ[ix]
				for iz = m0 + 1, SZ - m0 do
					local h, g = H[ix][iz], G[ix][iz]
					if g - h >= 2 then
						stat.cols += 1
						local fm = TM[ix][iz]
						if fm == Mat.Cobblestone or fm == Mat.Brick or fm == Mat.Pavement or fm == Mat.Concrete or fm == Mat.Asphalt then
							fm = Mat.Ground
						end
						if g - h > 24 and (fm == Mat.Grass or fm == Mat.LeafyGrass) then
							fm = Mat.Ground
						end
						for iy = math.max(1, TOP[ix][iz]), SY do
							local lo = Y0 + (iy - 1) * 4
							if lo >= g then
								break
							end
							local want = math.clamp((g - lo) / 4, 0, 1)
							if want > ox[iy][iz] or not solid(mx[iy][iz], ox[iy][iz]) then
								if mx[iy][iz] ~= Water then
									mx[iy][iz] = fm
									ox[iy][iz] = math.max(ox[iy][iz], want)
									stat.vox += 1
									changed = true
								end
							end
						end
					end
				end
			end
			if changed and not dry then
				T:WriteVoxels(reg, 4, mats, occ)
			end
		end
	end
	return string.format("slopes%s: columns %d · voxels %d", dry and " (dry)" or "", stat.cols, stat.vox)
end

-- 3) 떠 있는 장식 나무·소품을 아래 땅이나 바닥 파트에 맞춘다
local function lowest(m)
	local low, lp = math.huge, nil
	for _, p in ipairs(m:GetDescendants()) do
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local cf, s = p.CFrame, p.Size
			local y = p.Position.Y - (math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.RightVector.Y) * s.X + math.abs(cf.LookVector.Y) * s.Z) / 2
			if y < low then
				low, lp = y, p
			end
		end
	end
	return low, lp
end

function F.decor()
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Exclude
	local n = 0
	local function fix(m)
		local low, lp = lowest(m)
		if not lp then
			return
		end
		rp.FilterDescendantsInstances = { m }
		local c = lp.Position
		local hs = math.min(lp.Size.X, lp.Size.Z) * 0.3
		local best = -math.huge
		for _, o in ipairs({ { 0, 0 }, { hs, 0 }, { -hs, 0 }, { 0, hs }, { 0, -hs } }) do
			local r = workspace:Raycast(Vector3.new(c.X + o[1], low + 4, c.Z + o[2]), Vector3.new(0, -400, 0), rp)
			if r and r.Material ~= Water then
				best = math.max(best, r.Position.Y)
			end
		end
		if best > -math.huge and low - best > 0.8 then
			m:PivotTo(m:GetPivot() - Vector3.new(0, low - best + 0.3, 0))
			n += 1
		end
	end
	local names = { Tree = true, Pine = true, Bush = true, Willow = true, Plum = true, Bamboo = true, Grove = true }
	for _, root in ipairs({ workspace.World:FindFirstChild("Villages"), workspace.World:FindFirstChild("낙양성"), workspace.World.Landscape:FindFirstChild("Towns"), workspace.World.Landscape:FindFirstChild("Hamlets"), workspace.World:FindFirstChild("Saewoe") }) do
		if root then
			for _, m in ipairs(root:GetDescendants()) do
				if m:IsA("Model") and names[m.Name] and not m:FindFirstChildOfClass("Humanoid") then
					fix(m)
				end
			end
		end
	end
	return "decor fixed " .. n
end


-- 4) 발에 걸리는 작은 소품의 충돌 끄기
local KEEP = { "Merlon", "Balustrade", "Rail", "Step", "Stair", "Trunk", "Wall", "Floor", "Pier", "Plank", "Deck", "Base" }
function F.props(roots)
	roots = roots or { "Saewoe", "WaterFort", "BossLairs" }
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { workspace.Terrain }
	local n, seen = 0, 0
	for _, name in ipairs(roots) do
		local root = workspace.World:FindFirstChild(name)
		for _, p in ipairs(root and root:GetDescendants() or {}) do
			if p:IsA("BasePart") and p.CanCollide and p.Transparency < 1 then
				local sz = p.Size
				if math.max(sz.X, sz.Y, sz.Z) < 3.6 then
					seen += 1
					local keep = false
					for _, k in ipairs(KEEP) do
						if p.Name:find(k) then
							keep = true
							break
						end
					end
					-- 땅바닥 근처(윗면이 지면 +4 아래)만: 성벽·지붕 위 장식은 그대로
					local hit = workspace:Raycast(p.Position + Vector3.new(0, 30, 0), Vector3.new(0, -120, 0), rp)
					local top = p.Position.Y + sz.Magnitude / 2
					if not keep and hit and top < hit.Position.Y + 4 then
						p.CanCollide = false
						n += 1
					end
				end
			end
		end
	end
	return string.format("props: small %d · collision off %d", seen, n)
end

return F
