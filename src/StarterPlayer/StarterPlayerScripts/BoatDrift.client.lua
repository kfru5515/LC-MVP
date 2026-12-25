-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > BoatDrift
-- 강·바다의 배(workspace.World.Landscape.Boats)를 내 화면에서 움직인다. (서버 부담 없음, 장식용)
--   강 배  : WorldMap.rivers 물줄기를 따라 오르내린다. 물이 끊기는 곳(뭍)·다리 앞에서 뱃머리를 돌려 되돌아간다
--   바다 배: 처음 자리 둘레를 천천히 크게 돈다 (둘레가 모두 물일 때)
--   나루 배: 잔교(Dock) 곁에 묶여 있어 물결에 흔들리기만 한다
-- 위치는 서버 시각으로 정해서 누구 화면에서나 같은 곳에 보인다. 멀리 있는 배는 1초에 한 번만 옮긴다.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))

local NEAR = 500 -- 이 안의 배는 매 프레임
local TURN_RATE = 0.9 -- 뱃머리 돌리는 빠르기 (rad/s)

local world = workspace:WaitForChild("World")
local landscape = world:WaitForChild("Landscape", 60)
local folder = landscape and landscape:WaitForChild("Boats", 60)
if not folder then
	return
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function isWater(x, z)
	local r = workspace:Raycast(Vector3.new(x, 200, z), Vector3.new(0, -400, 0), rp)
	return r and r.Material == Enum.Material.Water
end

-- 강 물줄기: 누적 거리
local rivers = {}
for _, rv in ipairs(WorldMap.rivers) do
	local pts, acc = rv.points, { 0 }
	for i = 2, #pts do
		acc[i] = acc[i - 1] + (Vector3.new(pts[i].X, 0, pts[i].Z) - Vector3.new(pts[i - 1].X, 0, pts[i - 1].Z)).Magnitude
	end
	table.insert(rivers, { pts = pts, acc = acc, width = rv.width, len = acc[#acc] })
end
-- 물줄기 위 거리 s → 점, 진행 방향
local function along(rv, s)
	s = math.clamp(s, 0, rv.len)
	for i = 2, #rv.pts do
		if s <= rv.acc[i] or i == #rv.pts then
			local a, b = rv.pts[i - 1], rv.pts[i]
			local t = (s - rv.acc[i - 1]) / math.max(1e-3, rv.acc[i] - rv.acc[i - 1])
			local p = a:Lerp(b, math.clamp(t, 0, 1))
			local d = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
			return Vector3.new(p.X, 0, p.Z), d
		end
	end
end
-- 점 → 가장 가까운 물줄기 (강, s, 옆으로 떨어진 거리(+왼쪽), 거리)
local function project(p)
	local best
	for _, rv in ipairs(rivers) do
		for i = 2, #rv.pts do
			local a, b = rv.pts[i - 1], rv.pts[i]
			local ab = Vector3.new(b.X - a.X, 0, b.Z - a.Z)
			local ap = Vector3.new(p.X - a.X, 0, p.Z - a.Z)
			local t = math.clamp(ap:Dot(ab) / ab:Dot(ab), 0, 1)
			local q = Vector3.new(a.X, 0, a.Z) + ab * t
			local dist = (Vector3.new(p.X, 0, p.Z) - q).Magnitude
			if not best or dist < best.dist then
				local d = ab.Unit
				local side = Vector3.new(-d.Z, 0, d.X)
				best = { rv = rv, s = rv.acc[i - 1] + ab.Magnitude * t, off = (Vector3.new(p.X, 0, p.Z) - q):Dot(side), dist = dist }
			end
		end
	end
	return best
end

local bridges = {}
local br = world:FindFirstChild("Bridges")
for _, b in ipairs(br and br:GetChildren() or {}) do
	table.insert(bridges, b:GetPivot().Position)
end
local docks = {}
for _, d in ipairs(folder:GetChildren()) do
	if d.Name == "Dock" then
		table.insert(docks, d:GetPivot().Position)
	end
end
local function nearAny(list, p, r)
	for _, q in ipairs(list) do
		if Vector3.new(q.X - p.X, 0, q.Z - p.Z).Magnitude < r then
			return true
		end
	end
	return false
end

-- 배 하나의 움직임 계획 (처음 보일 때 한 번 만든다)
local plans = setmetatable({}, { __mode = "k" })
local function plan(model, index)
	local pivot = model:GetPivot()
	local p = pivot.Position
	local seed = (index * 0.618) % 1
	local pl = { base = pivot, y = p.Y, seed = seed, kind = "bob", yaw = math.atan2(-pivot.LookVector.X, -pivot.LookVector.Z) }
	if nearAny(docks, p, 40) then
		return pl
	end
	local pr = project(p)
	if pr and pr.dist < pr.rv.width * 0.6 then
		-- 강 배: 처음 자리에서 앞뒤로 물이 이어지는 만큼 (다리·뭍 앞 20에서 멈춘다)
		local rv = pr.rv
		local function ok(s)
			local q, d = along(rv, s)
			local side = Vector3.new(-d.Z, 0, d.X)
			local w = q + side * pr.off
			return isWater(w.X, w.Z) and not nearAny(bridges, w, 45)
		end
		local lo, hi = pr.s, pr.s
		while lo - 8 > 0 and ok(lo - 8) and pr.s - lo < 500 do
			lo -= 8
		end
		while hi + 8 < rv.len and ok(hi + 8) and hi - pr.s < 500 do
			hi += 8
		end
		lo, hi = lo + 20, hi - 20
		if hi - lo > 40 then
			pl.kind = "river"
			pl.rv, pl.off, pl.lo, pl.hi = rv, pr.off, lo, hi
			pl.speed = 3 + seed * 2.5 -- 스터드/초
		end
		return pl
	end
	-- 바다 배: 둘레가 모두 물이면 반지름 36으로 돈다
	local R = 36
	local allWater = true
	for k = 0, 7 do
		local a = k / 8 * math.pi * 2
		if not isWater(p.X + math.cos(a) * R + R, p.Z + math.sin(a) * R) then
			allWater = false
			break
		end
	end
	if allWater then
		pl.kind = "sea"
		pl.center = Vector3.new(p.X + R, 0, p.Z)
		pl.R = R
		pl.w = 0.04 + seed * 0.03 -- rad/s
	end
	return pl
end

-- 지금 시각의 자리와 뱃머리 방향(목표 yaw)
local function target(pl, t)
	local bobY = math.sin(t * 1.3 + pl.seed * 6.28) * 0.22
	if pl.kind == "river" then
		-- 끝에 다가갈수록 느려져 거의 멈춘 채 뱃머리를 돌린다 (코사인 왕복, 평균 속도 = speed)
		local L = pl.hi - pl.lo
		local th = t * math.pi * pl.speed / L + pl.seed * 6.28
		local s = pl.lo + L * (1 - math.cos(th)) / 2
		local q, d = along(pl.rv, s)
		local side = Vector3.new(-d.Z, 0, d.X)
		local pos = q + side * pl.off
		local dir = math.sin(th) >= 0 and d or -d
		return Vector3.new(pos.X, pl.y + bobY, pos.Z), math.atan2(-dir.X, -dir.Z)
	elseif pl.kind == "sea" then
		local a = t * pl.w + pl.seed * 6.28
		local pos = pl.center + Vector3.new(-math.cos(a) * pl.R, 0, math.sin(a) * pl.R)
		local dir = Vector3.new(math.sin(a), 0, math.cos(a))
		return Vector3.new(pos.X, pl.y + bobY, pos.Z), math.atan2(-dir.X, -dir.Z)
	end
	return pl.base.Position + Vector3.new(0, bobY, 0), pl.yaw
end

local function angleDiff(a, b)
	return (a - b + math.pi) % (2 * math.pi) - math.pi
end

local lastFar = 0
local boats = {}
local function refresh()
	boats = {}
	for i, m in ipairs(folder:GetChildren()) do
		if m:IsA("Model") and m.Name ~= "Dock" then
			table.insert(boats, { model = m, index = i })
		end
	end
end
refresh()
folder.ChildAdded:Connect(refresh)
folder.ChildRemoved:Connect(refresh)

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local t = workspace:GetServerTimeNow()
	local now = os.clock()
	local doFar = now - lastFar > 1
	if doFar then
		lastFar = now
	end
	for _, b in ipairs(boats) do
		local m = b.model
		if m.Parent and m:FindFirstChildWhichIsA("BasePart") then
			local pl = plans[m]
			if not pl then
				pl = plan(m, b.index)
				plans[m] = pl
				pl.cur = pl.yaw
			end
			local pos, yaw = target(pl, t)
			local near = (pos - camPos).Magnitude < NEAR
			if near or doFar then
				local step = near and dt or 1
				local diff = angleDiff(yaw, pl.cur)
				local maxTurn = TURN_RATE * step
				pl.cur += math.clamp(diff, -maxTurn, maxTurn)
				local roll = math.sin(t * 0.9 + pl.seed * 3) * 0.03
				m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, pl.cur, 0) * CFrame.Angles(0, 0, roll))
			end
		end
	end
end)
