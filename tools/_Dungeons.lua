-- 개발용: 던전 짓기 (Studio 편집 모드에서 실행)
--   local B = require(game.ServerStorage._Dungeons)  B.build()            -- 모두
--   B.build({ dokryong = true })                                          -- 하나만
-- ReplicatedStorage.Dungeons 의 nodes(방)·spawns를 따라
--   1) 맵 밖 origin 둘레를 바위 지형으로 채우고 방(원기둥+둥근 천장)과 굴을 파낸다 → 바닥은 평평하게 다시 깐다
--   2) 방마다 꾸민다 (style: poison = 독룡동 / blood = 혈운동천)
--   3) 표지: DungeonSpawn(들어온 자리) · DungeonExit(입구 방 빛기둥) · BossExit(보스 방 안쪽 빛기둥)
--   4) 몬스터 스폰 포인트: workspace.SpawnPoints 에 Part (Monster, Dungeon, RayUp = 6, Wander)
--   5) 바깥 입구: 산기슭 벼랑을 찾아 굴 입구를 파고 꾸민다. DungeonGate(들어가기 자리) · GateOut(나왔을 때 서는 자리)
-- 결과: workspace.World.Dungeons.<id> { Interior, Gate }
local B = {}
local Mat = Enum.Material
local T = workspace.Terrain
local floorAt -- 아래 「짓기」에서 정의

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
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
	p.CastShadow = false
	p.CanCollide = size.Magnitude > 5
	p.Parent = parent
	return p
end

local function marker(parent, name, cf, size)
	local p = P(parent, size or Vector3.new(2, 2, 2), cf, rgb(255, 255, 255), Mat.SmoothPlastic, name)
	p.Transparency = 1
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	return p
end

local function light(part, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright or 1.5, false
	l.Parent = part
	return l
end

local function fire(part, color, size)
	local f = Instance.new("Fire")
	f.Color = color
	f.SecondaryColor = color:Lerp(rgb(0, 0, 0), 0.6)
	f.Size = size or 4
	f.Heat = 8
	f.Parent = part
end

local function mist(part, color, rate, size, dir)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(color)
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.3, 0.72), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new(size or 4, (size or 4) * 2.4)
	e.Lifetime = NumberRange.new(4, 6)
	e.Rate = rate or 4
	e.Speed = NumberRange.new(0.4, 1.4)
	e.SpreadAngle = Vector2.new(60, 60)
	e.EmissionDirection = dir or Enum.NormalId.Top
	e.LightEmission = 0.35
	e.Parent = part
	return e
end

local function sign(parent, cf, size, text, bg, fg)
	local p = P(parent, size, cf, bg, Mat.Wood, "Sign")
	p.CanCollide = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.3
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = Enum.Font.Antique
	t.TextColor3 = fg
	t.Parent = g
	return p
end

-- 방 가운데 c에서 각도 a, 거리 d 떨어진 바닥 위 (가운데를 바라본다)
local function at(c, a, d, y)
	local p = Vector3.new(c.X + math.cos(a) * d, c.Y + (y or 0), c.Z + math.sin(a) * d)
	return CFrame.lookAt(p, Vector3.new(c.X, p.Y, c.Z))
end

---------------------------------------------------------------- 공통 장식
-- 종유석 (천장에서 늘어진 바위, 끝으로 갈수록 가늘게)
local function stalactite(m, top, len, color)
	for k = 0, 2 do
		local w = (3 - k) * len * 0.09 + 0.6
		local h = len / 3
		P(m, Vector3.new(w, h, w), CFrame.new(top - Vector3.new(0, h * (k + 0.5), 0)) * CFrame.Angles(0, k * 0.7, 0), color, Mat.Slate, "Stalactite")
	end
end
local function stalagmite(m, base, len, color)
	for k = 0, 2 do
		local w = (3 - k) * len * 0.1 + 0.6
		local h = len / 3
		P(m, Vector3.new(w, h, w), CFrame.new(base + Vector3.new(0, h * (k + 0.5), 0)) * CFrame.Angles(0, k * 0.9, 0), color, Mat.Slate, "Stalagmite")
	end
end
-- 빛나는 결정 무더기
local function crystals(m, cf, color, n, scale)
	scale = scale or 1
	local first
	for k = 1, n do
		local h = (2.5 + (k % 3) * 1.6) * scale
		local c = P(m, Vector3.new(0.9 * scale, h, 0.9 * scale), cf * CFrame.new((k - n / 2) * 0.9 * scale, h / 2 - 0.3, (k % 2) * 0.8 * scale) * CFrame.Angles(math.rad((k - n / 2) * 14), 0, math.rad((k % 3 - 1) * 16)), color, Mat.Neon, "Crystal")
		c.Transparency = 0.3
		c.CanCollide = false
		first = first or c
	end
	return first
end
-- 빛나는 버섯 무더기
local function mushrooms(m, cf, cap, n)
	for k = 1, n do
		local s = 0.8 + (k % 3) * 0.5
		local off = CFrame.new(math.cos(k * 2.3) * 1.6, 0, math.sin(k * 2.3) * 1.6)
		P(m, Vector3.new(0.4 * s, 1.6 * s, 0.4 * s), cf * off * CFrame.new(0, 0.8 * s, 0), rgb(230, 222, 200), Mat.SmoothPlastic, "ToxicStem").CanCollide = false
		local c = P(m, Vector3.new(1.8 * s, 0.8 * s, 1.8 * s), cf * off * CFrame.new(0, 1.7 * s, 0), cap, Mat.Neon, "ToxicCap", "ball")
		c.CanCollide = false
		if k == 1 then
			light(c, cap, 12, 0.5)
		end
	end
end
local function bones(m, cf, color)
	P(m, Vector3.new(1.5, 1.5, 1.5), cf * CFrame.new(0, 0.7, 0), color, Mat.SmoothPlastic, "Skull", "ball")
	P(m, Vector3.new(0.4, 0.4, 3), cf * CFrame.new(1.3, 0.2, 0.5) * CFrame.Angles(0, math.rad(40), 0), color, Mat.SmoothPlastic, "Bone")
	P(m, Vector3.new(0.4, 0.4, 2.6), cf * CFrame.new(-1, 0.2, -0.6) * CFrame.Angles(0, math.rad(-70), 0), color, Mat.SmoothPlastic, "Bone")
end
-- 출구 빛기둥 (위에서 내려오는 빛 + 밧줄 사다리)
local function exitShaft(m, cf, color, name)
	local base = marker(m, name, cf * CFrame.new(0, 3, 0), Vector3.new(6, 6, 6))
	local beam = P(m, Vector3.new(5, 30, 5), cf * CFrame.new(0, 15, 0), color, Mat.Neon, "ExitBeam", "cyl")
	beam.CFrame = cf * CFrame.new(0, 15, 0) * CFrame.Angles(0, 0, math.rad(90))
	beam.Size = Vector3.new(30, 5, 5)
	beam.Transparency = 0.82
	beam.CanCollide = false
	local glow = P(m, Vector3.new(0.3, 8, 8), cf * CFrame.new(0, 0.1, 0) * CFrame.Angles(0, 0, math.rad(90)), color, Mat.Neon, "ExitGlow", "cyl")
	glow.Transparency = 0.5
	glow.CanCollide = false
	light(glow, color, 20, 1.2)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(0.3, 20, 0.3), cf * CFrame.new(sx * 1.2, 10, 1.5), rgb(120, 92, 60), Mat.Fabric, "Rope")
	end
	for k = 1, 9 do
		P(m, Vector3.new(2.6, 0.3, 0.3), cf * CFrame.new(0, k * 2, 1.5), rgb(110, 80, 50), Mat.Wood, "Rung").CanCollide = false
	end
	return base
end

---------------------------------------------------------------- 지형 파기
local function carve(d)
	local o = d.origin
	local last = d.nodes[#d.nodes]
	local minX, maxX = -60, last.x + last.r + 40
	local maxH = 0
	for _, n in ipairs(d.nodes) do
		maxH = math.max(maxH, n.h + n.r * 0.5)
	end
	local wall = d.style == "blood" and Mat.Basalt or Mat.Rock
	local floorMat = d.style == "blood" and Mat.Slate or Mat.Ground
	local size = Vector3.new(maxX - minX, maxH + 60, 240)
	T:FillBlock(CFrame.new(o + Vector3.new((minX + maxX) / 2, size.Y / 2 - 30, 0)), size, wall)
	local rng = Random.new(#d.id * 7)
	for _, n in ipairs(d.nodes) do
		local c = o + Vector3.new(n.x, 0, n.z)
		T:FillCylinder(CFrame.new(c + Vector3.new(0, n.h / 2, 0)), n.h, n.r, Mat.Air)
		T:FillBall(c + Vector3.new(0, n.h * 0.55, 0), n.r * 0.92, Mat.Air)
		-- 벽을 울퉁불퉁하게 (작은 굴을 몇 개 더 판다)
		for k = 1, 6 do
			local a = rng:NextNumber() * math.pi * 2
			T:FillBall(c + Vector3.new(math.cos(a) * n.r * 0.9, n.h * 0.4 + rng:NextNumber() * 4, math.sin(a) * n.r * 0.9), 5 + rng:NextNumber() * 4, Mat.Air)
		end
	end
	for i = 1, #d.nodes - 1 do
		local a = o + Vector3.new(d.nodes[i].x, 0, d.nodes[i].z)
		local b = o + Vector3.new(d.nodes[i + 1].x, 0, d.nodes[i + 1].z)
		local len = (b - a).Magnitude
		local mid = (a + b) / 2
		local cf = CFrame.lookAt(mid, b)
		T:FillBlock(cf * CFrame.new(0, d.tunnelH / 2, 0), Vector3.new(d.tunnelW, d.tunnelH, len), Mat.Air)
		-- 굴 천장을 둥글게
		for k = 0, 4 do
			local p = cf * CFrame.new(0, d.tunnelH * 0.75, -len / 2 + len * k / 4)
			T:FillBall(p.Position, d.tunnelW * 0.55, Mat.Air)
		end
		T:FillBlock(cf * CFrame.new(0, -6, 0), Vector3.new(d.tunnelW + 6, 12, len), floorMat)
	end
	for _, n in ipairs(d.nodes) do
		local c = o + Vector3.new(n.x, 0, n.z)
		T:FillCylinder(CFrame.new(c - Vector3.new(0, 14, 0)), 28, n.r + 2, floorMat)
	end
end

---------------------------------------------------------------- 독룡동 (poison)
local TOX = rgb(110, 200, 70)

-- 빛나는 못 위에 유리 같은 물낯을 한 겹 덮고 기포를 올린다 (형광 원판만 있으면 납작한 빛 판으로 보였다, 2027-01-02)
local function liquidTop(m, water, color)
	local top = water:Clone()
	top.Name = water.Name .. "Surface"
	top.Material = Mat.Glass
	top.Color = color
	top.Transparency = 0.3
	top.Reflectance = 0.08
	top.Size = Vector3.new(0.1, water.Size.Y * 0.98, water.Size.Z * 0.98)
	top.CFrame = water.CFrame + Vector3.new(0, water.Size.X / 2 + 0.06, 0)
	for _, ch in ipairs(top:GetChildren()) do
		ch:Destroy()
	end
	top.Parent = m
	local e = Instance.new("ParticleEmitter")
	e.Name = "Bubbles"
	e.EmissionDirection = Enum.NormalId.Right -- 원기둥을 눕혀 놓아 +X가 위
	e.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35))
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 0) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.7) })
	e.Lifetime = NumberRange.new(0.6, 1.2)
	e.Rate = math.floor(water.Size.Y * 0.8)
	e.Speed = NumberRange.new(1, 2.4)
	e.LightEmission = 0.7
	e.Parent = top
	return top
end
local VIOLET = rgb(160, 80, 220)
local BONE = rgb(222, 212, 182)
local STONE = rgb(84, 88, 78)
local DEAD = rgb(70, 60, 52)

local function poisonRoom(m, d, n, c, rng)
	-- 벽가 결정 (빛)
	local cnt = math.floor(n.r / 3.2)
	for k = 1, cnt do
		local a = k / cnt * math.pi * 2 + rng:NextNumber() * 0.3
		local cf = at(c, a, n.r - 2.5)
		local cr = crystals(m, cf, k % 3 == 0 and VIOLET or TOX, 3 + k % 3, 0.9 + rng:NextNumber() * 0.6)
		if k % 2 == 1 then
			light(cr, k % 3 == 0 and VIOLET or TOX, 20, 0.7)
		end
	end
	-- 종유석·석순
	for k = 1, math.floor(n.r / 2.5) do
		local a = rng:NextNumber() * math.pi * 2
		local r = n.r * (0.35 + rng:NextNumber() * 0.5)
		local top = c + Vector3.new(math.cos(a) * r, n.h + n.r * 0.25 - r * 0.25, math.sin(a) * r)
		stalactite(m, top, 4 + rng:NextNumber() * 6, STONE)
	end
	for k = 1, math.floor(n.r / 5) do
		local a = rng:NextNumber() * math.pi * 2
		stalagmite(m, c + Vector3.new(math.cos(a) * (n.r - 4), 0, math.sin(a) * (n.r - 4)), 3 + rng:NextNumber() * 5, STONE)
	end
	for k = 1, 3 do
		mushrooms(m, at(c, rng:NextNumber() * math.pi * 2, n.r - 5), VIOLET, 3 + k % 2)
	end
	for k = 1, 3 do
		bones(m, at(c, rng:NextNumber() * math.pi * 2, n.r * (0.4 + rng:NextNumber() * 0.4)), BONE)
	end

	if n.name == "entry" then
		-- 갱도처럼 버팀목 + 횃불
		for _, a in ipairs({ math.rad(60), math.rad(300) }) do
			local cf = at(c, a, n.r - 3)
			P(m, Vector3.new(1.2, 12, 1.2), cf * CFrame.new(-3, 6, 0), DEAD, Mat.Wood, "Support")
			P(m, Vector3.new(1.2, 12, 1.2), cf * CFrame.new(3, 6, 0), DEAD, Mat.Wood, "Support")
			P(m, Vector3.new(8, 1.2, 1.4), cf * CFrame.new(0, 12, 0), DEAD, Mat.Wood, "SupportBeam")
			local t = P(m, Vector3.new(0.5, 0.5, 0.5), cf * CFrame.new(0, 10, 0.8), TOX, Mat.Neon, "Torch")
			fire(t, rgb(255, 160, 70), 2.5)
			light(t, rgb(255, 210, 140), 24, 1.1) -- 갱도 횃불은 따뜻하게
		end
		sign(m, at(c, math.rad(180), n.r - 6, 6), Vector3.new(9, 2.4, 0.3), "毒龍洞", rgb(36, 46, 32), rgb(180, 255, 130))
	elseif n.name == "web" then
		-- 거미줄 (방을 가로지르는 줄) + 알주머니 + 고치
		for k = 1, 10 do
			local a1, a2 = rng:NextNumber() * math.pi * 2, rng:NextNumber() * math.pi * 2
			local p1 = c + Vector3.new(math.cos(a1) * n.r * 0.95, 5 + rng:NextNumber() * n.h * 0.7, math.sin(a1) * n.r * 0.95)
			local p2 = c + Vector3.new(math.cos(a2) * n.r * 0.95, 5 + rng:NextNumber() * n.h * 0.7, math.sin(a2) * n.r * 0.95)
			local w = P(m, Vector3.new(0.15, 0.15, (p2 - p1).Magnitude), CFrame.lookAt((p1 + p2) / 2, p2), rgb(235, 235, 240), Mat.SmoothPlastic, "Web")
			w.Transparency = 0.35
			w.CanCollide = false
		end
		for k = 1, 5 do
			local cf = at(c, k * 1.3, n.r - 4, 1.2)
			local e = P(m, Vector3.new(2.4, 2.4, 2.4), cf, rgb(236, 230, 214), Mat.SmoothPlastic, "EggSac", "ball")
			e.CanCollide = false
		end
		for k = 1, 2 do
			local cf = at(c, k * 2.8 + 0.4, n.r - 3, 5)
			local co = P(m, Vector3.new(2.6, 6, 2.6), cf, rgb(225, 225, 220), Mat.Fabric, "Cocoon", "ball")
			co.CanCollide = false
			P(m, Vector3.new(0.15, 8, 0.15), cf * CFrame.new(0, 6, 0), rgb(235, 235, 240), Mat.SmoothPlastic, "Thread").CanCollide = false
		end
	elseif n.name == "pool" then
		-- 독물 못 (방 한쪽) + 못가 바위 + 독안개
		local pc = at(c, math.rad(90), n.r * 0.42).Position
		local water = P(m, Vector3.new(0.6, n.r * 0.9, n.r * 0.9), CFrame.new(pc + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), TOX, Mat.Neon, "PoisonPool", "cyl")
		water.Transparency = 0.35
		water.CanCollide = false
		liquidTop(m, water, rgb(60, 120, 40))
		mist(water, TOX, 6, 5, Enum.NormalId.Right)
		light(water, TOX, 30, 0.9)
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			P(m, Vector3.new(3 + k % 3, 1.6 + k % 2, 3), CFrame.new(pc + Vector3.new(math.cos(a) * n.r * 0.46, 0.6, math.sin(a) * n.r * 0.46)) * CFrame.Angles(k, k * 2, 0), STONE, Mat.Slate, "PoolRock")
		end
		-- 천장에서 떨어지는 독물 줄기
		local drip = P(m, Vector3.new(0.6, n.h, 0.6), CFrame.new(pc + Vector3.new(2, n.h / 2, -3)), TOX, Mat.Neon, "Drip")
		drip.Transparency = 0.55
		drip.CanCollide = false
	elseif n.name == "den" then
		-- 지네 허물 (마디 껍데기) + 흙 둔덕
		local cf = at(c, math.rad(250), n.r * 0.55, 1)
		for k = 0, 9 do
			local seg = P(m, Vector3.new(2.6 - k * 0.15, 1.6, 2.2), cf * CFrame.Angles(0, math.rad(k * 9), 0) * CFrame.new(0, 0, k * 1.8), rgb(110, 52, 34), Mat.SmoothPlastic, "Husk", "ball")
			seg.Transparency = 0.3
			seg.CanCollide = false
		end
		for k = 1, 4 do
			P(m, Vector3.new(7, 2.4, 6), at(c, k * 1.6, n.r - 6, 0.6) * CFrame.Angles(0, k, 0), rgb(84, 62, 44), Mat.Ground, "DirtMound", "ball").CanCollide = false
		end
	elseif n.name == "boss" then
		-- 독룡담: 안쪽(+X)에 지하 독물 호수, 가운데 반지름 22는 비워 둔다
		local lake = c + Vector3.new(n.r * 0.62, 0, 0)
		local water = P(m, Vector3.new(0.6, 30, 30), CFrame.new(lake + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)), TOX, Mat.Neon, "PoisonLake", "cyl")
		water.Transparency = 0.3
		water.CanCollide = false
		liquidTop(m, water, rgb(60, 120, 40))
		mist(water, TOX, 8, 7, Enum.NormalId.Right)
		light(water, TOX, 44, 1.0)
		for k = 0, 11 do
			local a = k / 12 * math.pi * 2
			P(m, Vector3.new(3.5 + k % 3, 2 + k % 2, 3.5), CFrame.new(lake + Vector3.new(math.cos(a) * 15.5, 0.7, math.sin(a) * 15.5)) * CFrame.Angles(k, k * 1.7, 0), STONE, Mat.Slate, "LakeRock")
		end
		-- 호수로 쏟아지는 독 폭포
		local fall = P(m, Vector3.new(4, n.h, 1), CFrame.new(lake + Vector3.new(8, n.h / 2, 0)), TOX, Mat.Neon, "PoisonFall")
		fall.Transparency = 0.45
		fall.CanCollide = false
		-- 큰 종유석
		for k = 1, 10 do
			local a = k / 10 * math.pi * 2
			stalactite(m, c + Vector3.new(math.cos(a) * 30, n.h + 4, math.sin(a) * 30), 10 + (k % 3) * 4, STONE)
		end
		-- 말라 죽은 뿌리, 거대한 허물, 해골, 독 항아리 (마교가 독을 짜 가던 자리)
		for i, deg in ipairs({ 130, 160, 200, 230 }) do
			local cf = at(c, math.rad(deg), n.r - 6)
			local h = 10 + i % 2 * 4
			P(m, Vector3.new(1.4, h, 1.4), cf * CFrame.new(0, h / 2, 0) * CFrame.Angles(0, 0, math.rad(i * 4 - 8)), DEAD, Mat.Wood, "DeadRoot")
			for _, sx in ipairs({ -1, 1 }) do
				P(m, Vector3.new(0.6, 6, 0.6), cf * CFrame.new(sx * 1.8, h * 0.75, 0) * CFrame.Angles(0, 0, math.rad(sx * -45)), DEAD, Mat.Wood, "DeadBranch")
			end
		end
		local skin = at(c, math.rad(300), 30, 1)
		for k = 0, 8 do
			local seg = P(m, Vector3.new(4.4 - k * 0.32, 4.4 - k * 0.32, 3), skin * CFrame.Angles(0, math.rad(90 + k * 11), 0) * CFrame.new(0, 0, k * 2.8), rgb(220, 214, 170), Mat.SmoothPlastic, "ShedSkin", "ball")
			seg.Transparency = 0.45
			seg.CanCollide = false
		end
		for i = 0, 7 do
			bones(m, at(c, i / 8 * math.pi * 2 + 0.3, 27), BONE)
		end
		for _, deg in ipairs({ 60, 75, 95 }) do
			local cf = at(c, math.rad(deg), 34, 1.4)
			P(m, Vector3.new(2.6, 3, 2.6), cf, rgb(60, 36, 30), Mat.Slate, "PoisonJar", "ball")
			P(m, Vector3.new(1, 1, 0.1), cf * CFrame.new(0, 0.3, -1.3), rgb(200, 30, 30), Mat.Neon, "GuimunMark").CanCollide = false
		end
		sign(m, at(c, math.rad(180), n.r - 8, 7), Vector3.new(12, 3, 0.3), "毒龍潭", rgb(36, 46, 32), rgb(180, 255, 130))
	end
end

---------------------------------------------------------------- 혈운동천 (blood)
local RED = rgb(160, 22, 32)
local DARKRED = rgb(90, 12, 20)
local BLACKWOOD = rgb(36, 28, 30)
local GREYSTONE = rgb(120, 114, 110)
local TALISMAN = rgb(230, 200, 90)

local function lantern(m, cf)
	P(m, Vector3.new(0.2, 3, 0.2), cf * CFrame.new(0, 1.5, 0), BLACKWOOD, Mat.Metal, "LanternCord").CanCollide = false
	local l = P(m, Vector3.new(2, 2.6, 2), cf, RED, Mat.Neon, "Lantern", "ball")
	l.Transparency = 0.2
	l.CanCollide = false
	light(l, rgb(255, 150, 96), 20, 1) -- 불빛은 주황: 빛까지 새빨가면 굴 전체가 한 가지 빨강으로 뭉개졌다 (2027-01-02)
end

local function bloodRoom(m, d, n, c, rng)
	-- 벽가 돌기둥 (붉은 등롱을 건다)
	local cnt = math.floor(n.r / 4)
	for k = 1, cnt do
		local a = k / cnt * math.pi * 2
		local cf = at(c, a, n.r - 2.2)
		local h = math.min(n.h, 16)
		P(m, Vector3.new(2.6, h, 2.6), cf * CFrame.new(0, h / 2, 0), GREYSTONE, Mat.Slate, "CarvedPillar")
		P(m, Vector3.new(3.4, 1, 3.4), cf * CFrame.new(0, 0.5, 0), rgb(70, 64, 62), Mat.Slate, "PillarBase")
		if k % 2 == 0 then
			lantern(m, cf * CFrame.new(0, h - 4, 2))
		end
	end
	-- 붉은 결정 (천장 쪽, 핏빛 기운)
	for k = 1, math.floor(n.r / 6) do
		local a = rng:NextNumber() * math.pi * 2
		local r = n.r * (0.3 + rng:NextNumber() * 0.5)
		local top = c + Vector3.new(math.cos(a) * r, n.h + n.r * 0.2 - r * 0.25, math.sin(a) * r)
		local cr = crystals(m, CFrame.new(top) * CFrame.Angles(math.pi, 0, 0), RED, 3, 1.1)
		light(cr, rgb(255, 50, 50), 18, 0.6)
	end
	for k = 1, math.floor(n.r / 6) do
		local a = rng:NextNumber() * math.pi * 2
		stalactite(m, c + Vector3.new(math.cos(a) * n.r * 0.6, n.h + 2, math.sin(a) * n.r * 0.6), 5 + rng:NextNumber() * 5, rgb(60, 54, 56))
	end
	-- 부적 줄 (기둥 사이)
	for k = 1, 4 do
		local a = rng:NextNumber() * math.pi * 2
		local cf = at(c, a, n.r - 3, 9)
		local strip = P(m, Vector3.new(0.6, 2.4, 0.05), cf, TALISMAN, Mat.SmoothPlastic, "Talisman")
		strip.CanCollide = false
	end

	if n.name == "entry" then
		-- 내려온 돌계단 + 「血雲洞天」 현판
		local back = at(c, math.pi, n.r - 3)
		for k = 0, 5 do
			P(m, Vector3.new(10, 1, 3), back * CFrame.new(0, k + 0.5, k * 1.8 + 3), GREYSTONE, Mat.Slate, "Stair")
		end
		sign(m, at(c, math.rad(180), n.r - 4, 9), Vector3.new(10, 2.6, 0.3), "血雲洞天", rgb(30, 18, 20), rgb(235, 70, 70))
	elseif n.name == "crypt" then
		-- 관 (몇 개는 뚜껑이 열림) + 부적 + 향
		for k = 1, 6 do
			local a = k / 6 * math.pi * 2 + 0.3
			local cf = at(c, a, n.r * 0.62) * CFrame.Angles(0, math.rad(90), 0)
			P(m, Vector3.new(3, 2.2, 7), cf * CFrame.new(0, 1.6, 0), rgb(54, 34, 28), Mat.Wood, "Coffin")
			P(m, Vector3.new(3.8, 0.6, 7.6), cf * CFrame.new(0, 0.3, 0), rgb(70, 64, 62), Mat.Slate, "CoffinStand")
			if k % 2 == 0 then
				P(m, Vector3.new(3.2, 0.4, 7.4), cf * CFrame.new(2.4, 1.2, 0) * CFrame.Angles(0, 0, math.rad(-60)), rgb(64, 40, 32), Mat.Wood, "CoffinLid")
			else
				P(m, Vector3.new(3.2, 0.4, 7.4), cf * CFrame.new(0, 2.9, 0), rgb(64, 40, 32), Mat.Wood, "CoffinLid")
				P(m, Vector3.new(0.8, 0.05, 2.2), cf * CFrame.new(0, 3.12, 0) * CFrame.Angles(math.rad(-90), 0, 0), TALISMAN, Mat.SmoothPlastic, "Talisman").CanCollide = false
			end
		end
		local inc = P(m, Vector3.new(2.4, 1.6, 2.4), CFrame.new(c + Vector3.new(0, 0.8, 0)), rgb(80, 62, 40), Mat.Metal, "Incense", "cyl")
		inc.CFrame = CFrame.new(c + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90))
		mist(inc, rgb(200, 200, 210), 2, 1.5)
	elseif n.name == "pond" then
		-- 혈지: 핏물 못 + 붉은 안개 + 쇠사슬
		local pc = at(c, math.rad(270), n.r * 0.4).Position
		local pool = P(m, Vector3.new(0.6, n.r * 0.9, n.r * 0.9), CFrame.new(pc + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), DARKRED, Mat.Neon, "BloodPool", "cyl")
		pool.Transparency = 0.25
		pool.CanCollide = false
		liquidTop(m, pool, rgb(90, 14, 20))
		mist(pool, rgb(200, 30, 40), 6, 5, Enum.NormalId.Right)
		light(pool, rgb(255, 40, 40), 34, 1.4)
		for k = 0, 9 do
			local a = k / 10 * math.pi * 2
			P(m, Vector3.new(3, 1.4, 2), CFrame.new(pc + Vector3.new(math.cos(a) * n.r * 0.47, 0.5, math.sin(a) * n.r * 0.47)) * CFrame.Angles(0, -a, 0), GREYSTONE, Mat.Slate, "PoolEdge")
		end
		for k = 1, 5 do
			local a = rng:NextNumber() * math.pi * 2
			local top = c + Vector3.new(math.cos(a) * n.r * 0.5, n.h + 4, math.sin(a) * n.r * 0.5)
			for j = 0, 8 do
				P(m, Vector3.new(0.5, 1.4, 0.3), CFrame.new(top - Vector3.new(0, j * 1.3, 0)) * CFrame.Angles(0, j * math.pi / 2, 0), rgb(70, 66, 64), Mat.Metal, "Chain").CanCollide = false
			end
		end
		for k = 1, 4 do
			bones(m, at(c, k * 1.5, n.r * 0.7), rgb(210, 196, 170))
		end
	elseif n.name == "altar" then
		-- 마교 제단: 계단식 단 + 불 그릇 + 귀문 깃발 + 우리
		local ac = at(c, math.rad(90), n.r * 0.5)
		for k = 0, 2 do
			P(m, Vector3.new(14 - k * 4, 1, 10 - k * 3), ac * CFrame.new(0, k + 0.5, 0), k == 2 and DARKRED or rgb(60, 54, 54), Mat.Slate, "AltarStep")
		end
		local skull = P(m, Vector3.new(2, 2, 2), ac * CFrame.new(0, 4, 0), rgb(220, 210, 190), Mat.SmoothPlastic, "AltarSkull", "ball")
		light(skull, rgb(255, 40, 40), 20, 1.6)
		for _, sx in ipairs({ -1, 1 }) do
			local bowl = P(m, Vector3.new(1.4, 3, 3), ac * CFrame.new(sx * 8, 1.5, -2) * CFrame.Angles(0, 0, math.rad(90)), rgb(60, 50, 40), Mat.Metal, "FireBowl", "cyl")
			bowl.CFrame = ac * CFrame.new(sx * 8, 1.5, -2) * CFrame.Angles(0, 0, math.rad(90))
			fire(bowl, rgb(255, 50, 40), 4)
			light(bowl, rgb(255, 124, 70), 24, 1.6)
			P(m, Vector3.new(0.5, 13, 0.5), ac * CFrame.new(sx * 6, 6.5, 4), BLACKWOOD, Mat.Wood, "BannerPole")
			P(m, Vector3.new(0.15, 7, 3.4), ac * CFrame.new(sx * 6, 9, 5.8), rgb(110, 14, 22), Mat.Fabric, "GuimunBanner").CanCollide = false
		end
		for k = 1, 2 do
			local cf = at(c, math.rad(220 + k * 50), n.r - 6)
			for i = -1, 1 do
				for j = -1, 1, 2 do
					P(m, Vector3.new(0.3, 6, 0.3), cf * CFrame.new(i * 1.6, 3, j * 1.6), rgb(60, 56, 54), Mat.Metal, "CageBar")
					P(m, Vector3.new(0.3, 6, 0.3), cf * CFrame.new(j * 1.6, 3, i * 1.6), rgb(60, 56, 54), Mat.Metal, "CageBar")
				end
			end
			P(m, Vector3.new(3.8, 0.4, 3.8), cf * CFrame.new(0, 6, 0), rgb(60, 56, 54), Mat.Metal, "CageTop")
		end
	elseif n.name == "boss" then
		-- 혈운전: 패방(들어오는 쪽 -X) · 반쯤 무너진 정전(안쪽 +X) · 향로 · 깨진 태극 바닥 · 팔괘 불기둥 · 귀문 깃발 · 쓰러진 곤륜 비석
		local gate = at(c, math.pi, n.r - 8)
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(2, 16, 2), gate * CFrame.new(sx * 8, 8, 0), BLACKWOOD, Mat.Wood, "GatePillar")
		end
		P(m, Vector3.new(22, 1.6, 3), gate * CFrame.new(0, 15.6, 0), RED, Mat.Wood, "GateBeam")
		P(m, Vector3.new(24, 1, 4), gate * CFrame.new(0, 16.8, 0), BLACKWOOD, Mat.Slate, "GateRoof")
		sign(m, gate * CFrame.new(0, 13.4, -1.8), Vector3.new(9, 2.4, 0.3), "血雲殿", rgb(30, 20, 22), rgb(230, 70, 70))
		local hall = at(c, 0, n.r - 9)
		P(m, Vector3.new(30, 2, 16), hall * CFrame.new(0, 1, 0), GREYSTONE, Mat.Slate, "HallBase")
		for i = -2, 2 do
			local broken = i == 1 or i == -2
			local h = broken and 5 or 12
			P(m, Vector3.new(1.6, h, 1.6), hall * CFrame.new(i * 6, 2 + h / 2, -6), RED, Mat.Wood, "HallPillar")
		end
		P(m, Vector3.new(26, 10, 1), hall * CFrame.new(0, 7, 6), rgb(70, 50, 48), Mat.WoodPlanks, "HallWall")
		P(m, Vector3.new(30, 1.2, 14), hall * CFrame.new(-3, 14, 0) * CFrame.Angles(math.rad(8), 0, math.rad(-9)), BLACKWOOD, Mat.Slate, "BrokenRoof")
		local censer = at(c, 0, n.r - 20)
		local cen = P(m, Vector3.new(3, 4.4, 4.4), censer * CFrame.new(0, 1.5, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(70, 56, 40), Mat.Metal, "Censer", "cyl")
		cen.CanCollide = true
		local flame = P(m, Vector3.new(2, 0.6, 2), censer * CFrame.new(0, 3.2, 0), RED, Mat.Neon, "CenserFire")
		fire(flame, rgb(255, 40, 40), 6)
		light(flame, rgb(255, 118, 72), 34, 2)
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			local tile = P(m, Vector3.new(7, 0.4, 5), CFrame.new(c.X + math.cos(a) * 11, c.Y + 0.15, c.Z + math.sin(a) * 11) * CFrame.Angles(0, -a, math.rad((i % 3 - 1) * 3)), i % 2 == 0 and rgb(40, 34, 36) or rgb(200, 196, 190), Mat.Slate, "TaijiTile")
			tile.CanCollide = false
		end
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2 + math.pi / 8
			local cf = at(c, a, 29)
			P(m, Vector3.new(1.8, 8, 1.8), cf * CFrame.new(0, 4, 0), rgb(56, 50, 52), Mat.Slate, "BaguaPillar")
			local f = P(m, Vector3.new(1.4, 0.4, 1.4), cf * CFrame.new(0, 8.2, 0), RED, Mat.Neon, "BaguaFire")
			fire(f, rgb(255, 50, 50), 3.5)
			if i % 2 == 0 then
				light(f, rgb(255, 120, 70), 26, 1.3)
			end
		end
		for _, deg in ipairs({ 45, 135, 225, 315 }) do
			local cf = at(c, math.rad(deg), 36)
			P(m, Vector3.new(0.5, 14, 0.5), cf * CFrame.new(0, 7, 0), BLACKWOOD, Mat.Wood, "BannerPole")
			P(m, Vector3.new(0.15, 7, 3.4), cf * CFrame.new(0, 10, 1.8), rgb(110, 14, 22), Mat.Fabric, "GuimunBanner").CanCollide = false
			P(m, Vector3.new(0.2, 2, 2), cf * CFrame.new(0, 10.5, 1.8), rgb(20, 10, 10), Mat.SmoothPlastic, "GuimunMark").CanCollide = false
		end
		for _, deg in ipairs({ 160, 200 }) do
			local cf = at(c, math.rad(deg), 25, 0.7) * CFrame.Angles(math.rad(80), math.rad(deg), 0)
			P(m, Vector3.new(4, 8, 1.2), cf, rgb(150, 146, 140), Mat.Slate, "FallenStele")
		end
	end
end

---------------------------------------------------------------- 바깥 입구
local terrainOnly = RaycastParams.new()
terrainOnly.FilterType = Enum.RaycastFilterType.Include
terrainOnly.FilterDescendantsInstances = { T }

local function buildGate(d, f, prev)
	local face = d.gateFace.Unit
	local g0 = d.gate
	local down = workspace:Raycast(Vector3.new(g0.X, 400, g0.Z), Vector3.new(0, -600, 0), terrainOnly)
	local gy = down and down.Position.Y or g0.Y
	-- 벼랑 찾기: 바깥에서 벼랑 쪽(-face)으로 수평 광선
	local hit = workspace:Raycast(Vector3.new(g0.X, gy + 6, g0.Z) + face * 40, -face * 140, terrainOnly)
	local wallP = hit and hit.Position or Vector3.new(g0.X, gy + 6, g0.Z)
	local mouth = Vector3.new(wallP.X, gy, wallP.Z) + face * 2 -- 입구 바닥 (벼랑 면 바로 앞)
	local fl = workspace:Raycast(mouth + Vector3.new(0, 30, 0), Vector3.new(0, -80, 0), terrainOnly)
	mouth = Vector3.new(mouth.X, fl and fl.Position.Y or gy, mouth.Z)
	if typeof(prev) == "Vector3" then
		mouth = prev -- 다시 지을 때는 처음 찾은 자리 그대로 (이미 판 둔덕에 광선이 걸려 밀려나지 않게)
	end
	-- 입구 바닥 높이 = 입구 앞 들판 높이 (비탈 위에 걸려 굴이 공중에 뜨지 않게)
	local front = workspace:Raycast(Vector3.new(mouth.X, 200, mouth.Z) + face * 14, Vector3.new(0, -400, 0), terrainOnly)
	if front then
		mouth = Vector3.new(mouth.X, front.Position.Y, mouth.Z)
	end
	local cf = CFrame.lookAt(mouth, mouth + face) -- 바깥을 본다 (-Z 앞 = face)
	local blood = d.style == "blood"
	local rock = blood and Mat.Basalt or Mat.Rock
	-- 입구를 감싸는 바위 둔덕 → 굴 파기 → 바닥
	T:FillBall((cf * CFrame.new(0, 8, 13)).Position, 13, rock)
	-- 입구 앞마당: 벼랑 면(z = 0)을 평평하게 깎아 장식이 묻히지 않게
	T:FillBlock(cf * CFrame.new(0, 10, -8), Vector3.new(26, 20, 16), Mat.Air)
	T:FillBlock(cf * CFrame.new(0, 6, 8), Vector3.new(12, 12, 20), Mat.Air)
	T:FillBall((cf * CFrame.new(0, 9, 7)).Position, 6.5, Mat.Air)
	T:FillBlock(cf * CFrame.new(0, -3, 3), Vector3.new(24, 6, 34), blood and Mat.Slate or Mat.Ground)
	local m = Instance.new("Model")
	m.Name = "Gate"
	m.Parent = f
	-- 굴 안쪽 끝: 칠흑 + 안개 (그 너머가 던전)
	local deep = P(m, Vector3.new(12, 12, 1), cf * CFrame.new(0, 6, 15.5), rgb(4, 4, 6), Mat.SmoothPlastic, "Abyss")
	deep.CanCollide = true
	mist(deep, blood and rgb(170, 20, 30) or rgb(90, 200, 60), 5, 4, Enum.NormalId.Back)
	marker(m, "DungeonGate", cf * CFrame.new(0, 3, 8), Vector3.new(8, 6, 8))
	marker(m, "GateOut", CFrame.lookAt(mouth + face * 9 + Vector3.new(0, 1, 0), mouth + face * 20 + Vector3.new(0, 1, 0)))
	if blood then
		-- 무너진 돌 패방 + 붉은 등롱 + 끊어진 부적 줄
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(2.2, 14, 2.2), cf * CFrame.new(sx * 7.5, 7, -1), GREYSTONE, Mat.Slate, "GatePillar")
			lantern(m, cf * CFrame.new(sx * 7.5, 10, -2.6))
		end
		P(m, Vector3.new(19, 1.6, 2.6), cf * CFrame.new(0, 13.6, -1) * CFrame.Angles(0, 0, math.rad(4)), DARKRED, Mat.Slate, "GateBeam")
		sign(m, cf * CFrame.new(0, 11.6, -2.4), Vector3.new(9, 2.2, 0.3), "血雲洞天", rgb(30, 18, 20), rgb(235, 70, 70))
		for k = -2, 2 do
			P(m, Vector3.new(0.6, 2, 0.05), cf * CFrame.new(k * 2.4, 9.2 - math.abs(k) * 0.3, -1.6), TALISMAN, Mat.SmoothPlastic, "Talisman").CanCollide = false
		end
		for _, deg in ipairs({ 30, -30 }) do
			P(m, Vector3.new(4, 7, 1.2), cf * CFrame.new(deg / 3, 0.6, -8) * CFrame.Angles(math.rad(80), math.rad(deg), 0), rgb(150, 146, 140), Mat.Slate, "FallenStele")
		end
	else
		-- 갱도 버팀목 + 초록 횃불 + 해골 토템 + 경고 팻말
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1.4, 12, 1.4), cf * CFrame.new(sx * 5.6, 6, -0.5), DEAD, Mat.Wood, "Support")
			local t = P(m, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(sx * 5.6, 9, -1.6), TOX, Mat.Neon, "Torch")
			fire(t, rgb(150, 255, 90), 3)
			light(t, rgb(170, 255, 120), 18, 0.9)
			P(m, Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(sx * 9, 5.2, -3), BONE, Mat.SmoothPlastic, "Skull", "ball")
			P(m, Vector3.new(0.5, 5, 0.5), cf * CFrame.new(sx * 9, 2.2, -3), DEAD, Mat.Wood, "TotemPole")
		end
		P(m, Vector3.new(13, 1.4, 1.6), cf * CFrame.new(0, 12, -0.5), DEAD, Mat.Wood, "SupportBeam")
		sign(m, cf * CFrame.new(0, 13.6, -1.4), Vector3.new(9, 2.2, 0.3), "毒龍洞", rgb(36, 46, 32), rgb(180, 255, 130))
		sign(m, cf * CFrame.new(-8, 3, -6) * CFrame.Angles(0, 0.3, math.rad(-6)), Vector3.new(4, 2.6, 0.3), "生人勿近", rgb(70, 56, 40), rgb(230, 70, 60))
		P(m, Vector3.new(0.5, 4, 0.5), cf * CFrame.new(-8, 1.6, -6.2), DEAD, Mat.Wood, "SignPost")
		mushrooms(m, cf * CFrame.new(7, 0, -4), VIOLET, 3)
		bones(m, cf * CFrame.new(3, 0, -6), BONE)
	end
	-- 입구에 걸리는 나무는 치운다
	local world = workspace:FindFirstChild("World")
	for _, inst in ipairs(world:GetDescendants()) do
		if inst:IsA("Model") and (inst.Name:lower():find("tree") or inst.Name:find("나무") or inst.Name:find("Bamboo")) then
			local ok, pos = pcall(function()
				return inst:GetPivot().Position
			end)
			if ok and (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(mouth.X, 0, mouth.Z)).Magnitude < 18 then
				inst:Destroy()
			end
		end
	end
	f:SetAttribute("GatePos", mouth)
	return mouth
end

---------------------------------------------------------------- 스폰 포인트
local function spawnPoints(d)
	local sp = workspace:FindFirstChild("SpawnPoints")
	for _, p in ipairs(sp:GetChildren()) do
		if p:GetAttribute("Dungeon") == d.id then
			p:Destroy()
		end
	end
	local o = d.origin
	local n = 0
	for _, s in ipairs(d.spawns) do
		local where, id, count = s[1], s[2], s[3]
		for k = 1, count do
			local pos, wander
			local ti = where:match("^t(%d+)$")
			if ti then
				-- 굴 tK: K번째 방 → K+1번째 방 사이
				local a, b = d.nodes[tonumber(ti)], d.nodes[tonumber(ti) + 1]
				local t = 0.5 + (k - (count + 1) / 2) * 0.18
				pos = o + Vector3.new(a.x + (b.x - a.x) * t, 0, a.z + (b.z - a.z) * t)
				wander = 4
			else
				local node = d.nodeBy[where]
				local a = (k / count) * math.pi * 2 + #id
				local r = node.r * 0.48
				pos = o + Vector3.new(node.x + math.cos(a) * r, 0, node.z + math.sin(a) * r)
				wander = math.min(8, node.r * 0.3)
			end
			local p = Instance.new("Part")
			p.Name = "SpawnPoint"
			p.Size = Vector3.new(2, 1, 2)
			p.Position = pos + Vector3.new(0, 1, 0)
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Transparency = 1
			p:SetAttribute("Monster", id)
			p:SetAttribute("Region", d.region)
			p:SetAttribute("Dungeon", d.id)
			p:SetAttribute("RayUp", 6)
			p:SetAttribute("Wander", wander)
			p.Parent = sp
			n += 1
		end
	end
	return n
end

---------------------------------------------------------------- 짓기
-- 판 뒤 실제 바닥 높이 (복셀 4칸 단위라 설계 높이보다 조금 올라온다: 장식이 묻히지 않게 여기에 맞춘다)
floorAt = function(p)
	local r = workspace:Raycast(p + Vector3.new(0, 8, 0), Vector3.new(0, -20, 0), terrainOnly)
	return r and Vector3.new(p.X, r.Position.Y, p.Z) or p
end
function B.build(only)
	local D = require(game.ReplicatedStorage.Dungeons:Clone())
	local world = workspace:FindFirstChild("World")
	local root = world:FindFirstChild("Dungeons") or Instance.new("Folder")
	root.Name = "Dungeons"
	root.Parent = world
	local out = {}
	for _, d in ipairs(D.list) do
		if not only or only[d.id] then
			local old = root:FindFirstChild(d.id)
			local prevGate = old and old:GetAttribute("GatePos")
			if old then
				old:Destroy()
			end
			local f = Instance.new("Folder")
			f.Name = d.id
			f:SetAttribute("DungeonName", d.name)
			f.Parent = root
			carve(d)
			local m = Instance.new("Model")
			m.Name = "Interior"
			m.Parent = f
			local rng = Random.new(#d.id * 31)
			for _, n in ipairs(d.nodes) do
				local c = floorAt(d.origin + Vector3.new(n.x, 0, n.z))
				if d.style == "blood" then
					bloodRoom(m, d, n, c, rng)
				else
					poisonRoom(m, d, n, c, rng)
				end
			end
			local entry = d.nodes[1]
			local ec = floorAt(d.origin + Vector3.new(entry.x, 0, entry.z))
			marker(m, "DungeonSpawn", CFrame.lookAt(ec + Vector3.new(2, 3, 0), ec + Vector3.new(20, 3, 0)))
			local shaftColor = d.style == "blood" and rgb(255, 200, 170) or rgb(220, 255, 210)
			exitShaft(m, CFrame.lookAt(ec + Vector3.new(-entry.r + 5, 0, 0), ec + Vector3.new(0, 0, 0)), shaftColor, "DungeonExit")
			local bn = d.nodes[#d.nodes]
			local bc = floorAt(d.origin + Vector3.new(bn.x, 0, bn.z))
			local ea = math.rad(270) -- 옆벽 (안쪽 +X에는 호수·정전이 있다)
			exitShaft(m, CFrame.lookAt(bc + Vector3.new(math.cos(ea), 0, math.sin(ea)) * (bn.r - 7), bc), shaftColor, "BossExit")
			local gatePos = buildGate(d, f, prevGate)
			local sp = spawnPoints(d)
			table.insert(out, string.format("%s parts %d spawns %d gate (%d,%d,%d)", d.id, #m:GetDescendants(), sp, gatePos.X, gatePos.Y, gatePos.Z))
		end
	end
	return table.concat(out, " | ")
end

return B
