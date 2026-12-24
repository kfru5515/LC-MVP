-- 개발용: 지형 점검·손질 (Studio 편집 모드에서 실행). 2026-12 지형 세부 점검 때 쓴 것을 모았다.
--   local TP = require(game.ServerStorage._TerrainPass)
--   TP.pits()       외딴 깊은 구멍(산비탈의 좁은 수직 굴) 메우기: 둘레 고리 높이에 맞춰 둘레 재질로 채운다
--   TP.trenches()   길이 언덕을 좁게 파고 지나가는 곳: 길 양옆을 기울기 0.62로 깎아 V자 길목으로 넓힌다
--   TP.bumps()      길 위 짧은 혹·구덩이(24스터드 안에서 원래 높이로 돌아오는 곳): 양 끝을 잇는 높이로 깎거나 메운다
--   TP.steps()      길 위 6 넘는 단차: 비탈 0.5짜리 경사로로 (높은 쪽은 깎고 낮은 쪽은 흙을 쌓는다)
--   TP.gates()      길이 성벽·난간·담장을 가로지르는 곳에 길 폭(14)만큼 틈을 낸다 (비스듬하면 더 넓게)
--   그다음 require(game.ServerStorage._GroundFix).run() 으로 나무·소품을 다시 땅에 맞춘다.
-- 건물(World 파트)이 있는 칸은 깎거나 메우지 않는다. 물(강·호수)은 건드리지 않는다.
local TP = {}

local T = workspace.Terrain
local Mat = Enum.Material

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
local function gy(x, z)
	rp.FilterDescendantsInstances = { T }
	local r = workspace:Raycast(Vector3.new(x, 700, z), Vector3.new(0, -900, 0), rp)
	return r and r.Position.Y, r and r.Material
end

local function worldParams()
	local op = OverlapParams.new()
	op.FilterType = Enum.RaycastFilterType.Include
	op.FilterDescendantsInstances = { workspace.World }
	return op
end

local function routes()
	local WB = require(game.ServerStorage._WorldBuilder:Clone())
	local W = require(game.ReplicatedStorage.WorldMap:Clone())
	local list = {}
	for _, r in ipairs(W.regions) do
		if r.id ~= "luoyang" then
			table.insert(list, { id = r.id, pts = WB.routeOf(W, r) })
		end
	end
	return list
end

-- 길을 4스터드 점으로 (c = 위치, u = 방향, h·m = 땅 높이·재질)
local function samples(pts)
	local P = {}
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
		local L = d.Magnitude
		if L > 0.1 then
			local u = d.Unit
			for t = 0, L - 0.01, 4 do
				local c = a + u * t
				local h, m = gy(c.X, c.Z)
				table.insert(P, { c = c, u = u, h = h, m = m })
			end
		end
	end
	return P
end

-- 길 단면 하나를 want 높이로 맞춘다 (길 폭 ±7은 흙길, 그 밖은 기울기 bank로 원래 땅에 이어 붙임)
local function shapeSection(c, u, want, half, bank, allowFill, op, stat)
	local side = Vector3.new(-u.Z, 0, u.X)
	for o = -half, half, 4 do
		local q = c + side * o
		local h, m = gy(q.X, q.Z)
		if h and m ~= Mat.Water then
			local wq = want + math.max(0, math.abs(o) - 7) * bank
			if h > wq + 0.8 then
				if #workspace:GetPartBoundsInBox(CFrame.new(q.X, (wq + h) / 2 + 2, q.Z), Vector3.new(4, h - wq + 6, 4), op) == 0 then
					T:FillBlock(CFrame.new(q.X, (wq + h) / 2 + 1.5, q.Z), Vector3.new(4.5, h - wq + 3, 4.5), Mat.Air)
					T:FillBlock(CFrame.new(q.X, wq - 1, q.Z), Vector3.new(4.5, 2, 4.5), math.abs(o) <= 7 and Mat.Ground or m)
					stat.cut += 1
				end
			elseif allowFill then
				local wf = want - math.max(0, math.abs(o) - 7) * 0.8
				if wf > h + 0.8 and #workspace:GetPartBoundsInBox(CFrame.new(q.X, (wf + h) / 2, q.Z), Vector3.new(4, wf - h + 4, 4), op) == 0 then
					T:FillBlock(CFrame.new(q.X, (h + wf) / 2 - 0.5, q.Z), Vector3.new(4.5, wf - h + 1, 4.5), math.abs(o) <= 7 and Mat.Ground or m)
					stat.fill += 1
				end
			end
		end
	end
end

function TP.pits(list)
	local done = 0
	for _, p in ipairs(list) do
		local x0, z0 = p[1], p[2]
		local mats = {}
		local ringPts = {}
		for a = 0, 15 do
			local ang = a / 16 * math.pi * 2
			local qx, qz = x0 + math.cos(ang) * 30, z0 + math.sin(ang) * 30
			local h, m = gy(qx, qz)
			table.insert(ringPts, { qx, qz, h })
			if m ~= Mat.Water then
				mats[m] = (mats[m] or 0) + 1
			end
		end
		local mat, mc = Mat.Rock, 0
		for m, c in pairs(mats) do
			if c > mc then
				mat, mc = m, c
			end
		end
		for x = x0 - 28, x0 + 28, 4 do
			for z = z0 - 28, z0 + 28, 4 do
				local h = gy(x, z)
				local sum, wsum = 0, 0
				for _, q in ipairs(ringPts) do
					local d = math.max(1, math.sqrt((q[1] - x) ^ 2 + (q[2] - z) ^ 2))
					sum += q[3] / d ^ 2
					wsum += 1 / d ^ 2
				end
				local want = sum / wsum - 1
				if h and want - h > 6 then
					T:FillBlock(CFrame.new(x, (h + want) / 2, z), Vector3.new(4, want - h + 2, 4), mat)
					done += 1
				end
			end
		end
	end
	return "pits filled cols " .. done
end

function TP.trenches()
	local op = worldParams()
	local stat = { cut = 0, fill = 0, spots = 0 }
	local seen = {}
	for _, r in ipairs(routes()) do
		for _, s in ipairs(samples(r.pts)) do
			local key = math.floor(s.c.X / 4) .. "_" .. math.floor(s.c.Z / 4)
			if not seen[key] and s.h and s.m ~= Mat.Water then
				seen[key] = true
				local side = Vector3.new(-s.u.Z, 0, s.u.X)
				local hl = gy(s.c.X + side.X * 10, s.c.Z + side.Z * 10)
				local hr = gy(s.c.X - side.X * 10, s.c.Z - side.Z * 10)
				if (hl and hl > s.h + 8) or (hr and hr > s.h + 8) then
					stat.spots += 1
					shapeSection(s.c, s.u, s.h, 44, 0.62, false, op, stat)
				end
			end
		end
	end
	return string.format("trenches %d · cut %d", stat.spots, stat.cut)
end

function TP.bumps()
	local op = worldParams()
	local stat = { cut = 0, fill = 0, n = 0 }
	for _, r in ipairs(routes()) do
		local P = samples(r.pts)
		local i = 1
		while i < #P do
			if math.abs(P[i + 1].h - P[i].h) > 3 then
				local j
				for k = i + 2, math.min(#P, i + 8) do
					if math.abs(P[k].h - P[i].h) <= 1.2 * (k - i) then
						j = k
						break
					end
				end
				if j then
					stat.n += 1
					for k = i + 1, j - 1 do
						local want = P[i].h + (P[j].h - P[i].h) * (k - i) / (j - i)
						shapeSection(P[k].c, P[k].u, want, 18, 0.62, true, op, stat)
					end
					i = j
				else
					i += 1
				end
			else
				i += 1
			end
		end
	end
	return string.format("bumps %d · cut %d · fill %d", stat.n, stat.cut, stat.fill)
end

function TP.steps()
	local op = worldParams()
	local stat = { cut = 0, fill = 0, n = 0 }
	local seen = {}
	for _, r in ipairs(routes()) do
		local P = samples(r.pts)
		for i = 1, #P - 1 do
			local dh = P[i + 1].h - P[i].h
			local key = math.floor(P[i].c.X / 8) .. "_" .. math.floor(P[i].c.Z / 8)
			if math.abs(dh) > 6 and P[i].m ~= Mat.Water and P[i + 1].m ~= Mat.Water and not seen[key] then
				seen[key] = true
				stat.n += 1
				local n = math.ceil(math.abs(dh) / 4) + 1
				local s, e = math.max(1, i - n + 1), math.min(#P, i + n)
				for k = s + 1, e - 1 do
					local want = P[s].h + (P[e].h - P[s].h) * (k - s) / (e - s)
					shapeSection(P[k].c, P[k].u, want, 22, 0.62, true, op, stat)
				end
			end
		end
	end
	return string.format("steps %d · cut %d · fill %d", stat.n, stat.cut, stat.fill)
end

function TP.gates()
	local GAP = 14
	local segs = {}
	for _, r in ipairs(routes()) do
		for i = 1, #r.pts - 1 do
			table.insert(segs, { r.pts[i], r.pts[i + 1], r.id, r.pts[#r.pts] })
		end
	end
	local function inter(a, b, c, d)
		local function cr(o, p, q)
			return (p.X - o.X) * (q.Z - o.Z) - (p.Z - o.Z) * (q.X - o.X)
		end
		local d1, d2, d3, d4 = cr(c, d, a), cr(c, d, b), cr(a, b, c), cr(a, b, d)
		if ((d1 > 0 and d2 < 0) or (d1 < 0 and d2 > 0)) and ((d3 > 0 and d4 < 0) or (d3 < 0 and d4 > 0)) then
			return a + (b - a) * (d1 / (d1 - d2))
		end
	end
	local targets = {}
	local land = workspace.World:FindFirstChild("Landscape")
	for _, folder in ipairs({ land and land:FindFirstChild("Towns"), workspace.World:FindFirstChild("Terraces") }) do
		if folder then
			for _, p in ipairs(folder:GetDescendants()) do
				if p:IsA("BasePart") and (p.Name == "CityWall" or p.Name == "WallTop" or p.Name == "Merlon" or (p.Name == "Wall" and p.Size.Magnitude > 8) or p.Name:find("Balustrade")) then
					table.insert(targets, p)
				end
			end
		end
	end
	local cuts = 0
	for _, p in ipairs(targets) do
		if p.Parent then
			local ax, len
			if p.Size.X >= p.Size.Z then
				ax, len = p.CFrame.RightVector, p.Size.X
			else
				ax, len = p.CFrame.LookVector, p.Size.Z
			end
			local axf = Vector3.new(ax.X, 0, ax.Z).Unit
			local A, B = p.Position - axf * len / 2, p.Position + axf * len / 2
			for _, s in ipairs(segs) do
				if (Vector3.new(p.Position.X, 0, p.Position.Z) - s[4]).Magnitude > 90 and p.Position.Magnitude > 150 then
					local X = inter(Vector3.new(A.X, 0, A.Z), Vector3.new(B.X, 0, B.Z), s[1], s[2])
					local u = (s[2] - s[1]).Unit
					-- 길과 거의 나란한 벽은 자르지 않는다 (나란하면 벽이 통째로 잘려 나간다)
					if X and math.abs(u:Dot(axf)) < 0.75 then
						local along = (Vector3.new(X.X, p.Position.Y, X.Z) - p.Position):Dot(ax)
						local g = GAP / math.max(0.4, math.sqrt(1 - u:Dot(axf) ^ 2))
						local function piece(s0, e0)
							if e0 - s0 < 0.6 then
								return
							end
							local q = p:Clone()
							if p.Size.X >= p.Size.Z then
								q.Size = Vector3.new(e0 - s0, p.Size.Y, p.Size.Z)
							else
								q.Size = Vector3.new(p.Size.X, p.Size.Y, e0 - s0)
							end
							q.CFrame = p.CFrame + ax * ((s0 + e0) / 2)
							q.Parent = p.Parent
						end
						piece(-len / 2, along - g / 2)
						piece(along + g / 2, len / 2)
						p:Destroy()
						cuts += 1
						break
					end
				end
			end
		end
	end
	return "gates cut " .. cuts
end

return TP
