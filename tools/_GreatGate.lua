-- 개발용: 진마관(鎭魔關) 짓기 (Studio 편집 모드에서 실행)
--   local G = require(game.ServerStorage._GreatGate)  G.build()
-- 옥문관 서쪽, 남북 산줄기 사이 협곡을 가로막는 대관문. 마교가 서역 사막에서 중원으로 들어오는 길을 막는다.
--   성벽: x = WX 를 따라 남북으로, 땅이 성벽보다 높아지는(산에 닿는) 곳까지. 바깥(서쪽)에 성가퀴 (안쪽은 계단으로 오르게 트여 있다)
--   성문: 가운데(GZ) 문루 — 통로·열린 철문·2층 누각·현판 「鎭魔關」, 양옆 보루(궁수 자리)
--   망루: 성벽을 따라 일정 간격, 성벽 위로는 성문 양옆 돌계단
--   안쪽: 15문파 깃발 길(대제자들이 양옆에 선다), 군막·화로·병기대·보급 상자, 성벽 위 노포
--   표지: Spots.<NPC id> (Npcs 스크립트가 WorldConfig.npcs 중 gate = true를 그 자리에 세운다)
-- 결과: workspace.World.GreatGate
local G = {}
local Mat = Enum.Material
local T = workspace.Terrain

local WX, GZ = -1490, -40 -- 성벽 선(x)·성문 가운데(z)
local H = 30 -- 성벽 높이 (골짜기 바닥 기준)
local TH = 12 -- 성벽 두께 (x)
local SEG = 16 -- 성벽 한 칸 (z)
local GATE_W, GATE_D = 64, 22 -- 문루 폭(z)·깊이(x)
local OPEN_W, OPEN_H = 18, 22 -- 통로

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local EARTH = rgb(184, 156, 116) -- 다진 흙 성벽
local EARTH_D = rgb(150, 124, 92)
local BRICK = rgb(132, 116, 100)
local RED = rgb(150, 34, 30)
local DARKWOOD = rgb(70, 46, 34)
local ROOF = rgb(54, 60, 58)
local GOLD = rgb(214, 170, 70)
local function shade(c)
	return Color3.new(c.R * 0.7, c.G * 0.7, c.B * 0.7)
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
	p.CastShadow = size.Magnitude > 6
	p.CanCollide = size.Magnitude > 3
	p.Parent = parent
	return p
end

local function light(part, color, range, bright)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = color, range, bright or 1.2, false
	l.Parent = part
end

local function fire(part, size)
	local f = Instance.new("Fire")
	f.Color = rgb(255, 150, 60)
	f.SecondaryColor = rgb(160, 50, 20)
	f.Size = size or 4
	f.Heat = 8
	f.Parent = part
end

local function sign(parent, cf, size, text, bg, fg, font)
	local p = P(parent, size, cf, bg, Mat.Wood, "Sign")
	p.CanCollide = false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 30
	g.LightInfluence = 0.3
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextScaled = true
	t.Font = font or Enum.Font.Antique
	t.TextColor3 = fg
	t.Parent = g
	return p
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { T }
local function gy(x, z)
	local r = workspace:Raycast(Vector3.new(x, 500, z), Vector3.new(0, -700, 0), rp)
	return r and r.Position.Y or 0
end
-- 성벽 두께만큼(x 방향)의 가장 낮은/높은 땅
local function spanY(z)
	local lo, hi = math.huge, -math.huge
	for dx = -TH / 2, TH / 2, TH / 4 do
		local y = gy(WX + dx, z)
		lo, hi = math.min(lo, y), math.max(hi, y)
	end
	return lo, hi
end

-- 기와지붕 (가운데 경사 두 장 + 처마 끝이 살짝 들린 모서리)
local function roof(m, cf, w, d, h, color)
	for _, sx in ipairs({ -1, 1 }) do
		local wedge = P(m, Vector3.new(w, h, d / 2), cf * CFrame.new(0, h / 2, sx * d / 4) * CFrame.Angles(0, sx == 1 and math.pi or 0, 0), color, Mat.Slate, "Roof", "wedge")
		wedge.CanCollide = true
		for _, ex in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1.2, 0.6, 2.2), cf * CFrame.new(ex * (w / 2 + 0.2), 0.4, sx * (d / 2 + 0.3)) * CFrame.Angles(math.rad(sx * 20), 0, 0), color, Mat.Slate, "EaveTip")
		end
	end
	P(m, Vector3.new(w + 1, 0.8, 1), cf * CFrame.new(0, h + 0.2, 0), shade(color), Mat.Slate, "RoofRidge")
end

---------------------------------------------------------------- 성벽
local function wall(m, z0, z1, baseTop)
	local segs = {}
	local dir = z1 > z0 and 1 or -1
	local z = z0
	while (z1 - z) * dir > 0 do
		local zc = z + dir * SEG / 2
		local lo, hi = spanY(zc)
		local top = math.max(baseTop, hi + 12)
		if hi > baseTop + 4 then
			-- 산에 닿았다: 산속으로 조금 더 묻고 끝
			P(m, Vector3.new(TH, top - lo + 6, SEG + 0.2), CFrame.new(WX, (top + lo - 6) / 2, zc), EARTH, Mat.Sandstone, "WallEnd")
			table.insert(segs, { z = zc, top = top, last = true })
			break
		end
		P(m, Vector3.new(TH, top - lo + 6, SEG + 0.2), CFrame.new(WX, (top + lo - 6) / 2, zc), EARTH, Mat.Sandstone, "Wall")
		-- 아래쪽 돌 기단 띠 + 위쪽 벽돌 띠
		P(m, Vector3.new(TH + 1.2, 4, SEG + 0.2), CFrame.new(WX, lo + 1.5, zc), BRICK, Mat.Cobblestone, "WallFooting")
		P(m, Vector3.new(TH + 0.6, 1.4, SEG + 0.2), CFrame.new(WX, top - 0.7, zc), BRICK, Mat.Brick, "WallCap")
		-- 바깥(서쪽) 성가퀴: 이빨 넷
		for k = 0, 3 do
			P(m, Vector3.new(1.6, 3.2, 2.4), CFrame.new(WX - TH / 2 + 0.8, top + 1.6, zc - SEG / 2 + 2 + k * 4), BRICK, Mat.Brick, "Merlon")
		end
		table.insert(segs, { z = zc, top = top })
		z = z + dir * SEG
	end
	return segs
end

-- 망루: 성벽 위로 솟은 네모 탑 + 작은 정자 지붕 + 화로
local function tower(m, z, top, lo)
	local tTop = top + 10
	P(m, Vector3.new(TH + 6, tTop - lo + 4, 16), CFrame.new(WX, (tTop + lo - 4) / 2, z), EARTH_D, Mat.Sandstone, "Tower")
	P(m, Vector3.new(TH + 7, 1.4, 17), CFrame.new(WX, tTop - 0.7, z), BRICK, Mat.Brick, "TowerCap")
	for _, c in ipairs({ { -1, -1 }, { -1, 1 }, { 1, -1 }, { 1, 1 } }) do
		P(m, Vector3.new(1.2, 8, 1.2), CFrame.new(WX + c[1] * 7, tTop + 4, z + c[2] * 7), RED, Mat.Wood, "TowerPost")
	end
	roof(m, CFrame.new(WX, tTop + 8, z) * CFrame.Angles(0, math.rad(90), 0), 18, 20, 4, ROOF)
	local br = P(m, Vector3.new(2.2, 1.4, 2.2), CFrame.new(WX, tTop + 0.7, z), rgb(60, 52, 44), Mat.Metal, "Brazier")
	fire(br, 5)
	light(br, rgb(255, 160, 80), 30, 1.4)
	-- 서쪽 성가퀴
	for k = -3, 3 do
		P(m, Vector3.new(1.6, 3, 1.8), CFrame.new(WX - (TH + 6) / 2 + 0.8, tTop + 1.5, z + k * 2.3), BRICK, Mat.Brick, "Merlon")
	end
end

---------------------------------------------------------------- 성문 (문루)
local function gatehouse(m, base)
	local top = base + H + 4
	local x0 = WX
	local half = GATE_W / 2
	local pierW = half - OPEN_W / 2
	-- 양쪽 기둥벽 + 통로 위 이맛돌
	for _, sz in ipairs({ -1, 1 }) do
		local zc = GZ + sz * (OPEN_W / 2 + pierW / 2)
		P(m, Vector3.new(GATE_D, top - base + 8, pierW), CFrame.new(x0, (top + base - 8) / 2, zc), EARTH_D, Mat.Sandstone, "GatePier")
		P(m, Vector3.new(GATE_D + 1.2, 5, pierW), CFrame.new(x0, base + 1.5, zc), BRICK, Mat.Cobblestone, "GateFooting")
	end
	P(m, Vector3.new(GATE_D, top - (base + OPEN_H), OPEN_W), CFrame.new(x0, (top + base + OPEN_H) / 2, GZ), EARTH_D, Mat.Sandstone, "GateLintel")
	-- 통로 안 아치 테두리 (벽돌) + 바닥 돌
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(1.2, 2, OPEN_W + 2), CFrame.new(x0 + sx * (GATE_D / 2 + 0.3), base + OPEN_H + 1, GZ), BRICK, Mat.Brick, "ArchBand")
		for _, sz in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1.2, OPEN_H, 1.4), CFrame.new(x0 + sx * (GATE_D / 2 + 0.3), base + OPEN_H / 2, GZ + sz * (OPEN_W / 2 + 0.4)), BRICK, Mat.Brick, "ArchSide")
		end
	end
	P(m, Vector3.new(GATE_D + 30, 0.6, OPEN_W), CFrame.new(x0 + 6, base + 0.1, GZ), rgb(150, 140, 126), Mat.Cobblestone, "GateRoad")
	-- 열린 철문 두 짝 (안쪽 동쪽으로 열렸다)
	for _, sz in ipairs({ -1, 1 }) do
		local hinge = Vector3.new(x0 + GATE_D / 2 - 1, base + OPEN_H / 2 - 0.5, GZ + sz * OPEN_W / 2)
		local cf = CFrame.new(hinge) * CFrame.Angles(0, math.rad(sz * -78), 0) * CFrame.new(0, 0, -sz * OPEN_W / 4)
		P(m, Vector3.new(1.6, OPEN_H - 1, OPEN_W / 2), cf, rgb(82, 50, 36), Mat.WoodPlanks, "GateDoor")
		for row = -2, 2 do
			for col = -1, 1 do
				local stud = P(m, Vector3.new(0.6, 0.6, 0.6), cf * CFrame.new(0.9, row * 4, col * 2.6), GOLD, Mat.Metal, "DoorStud", "ball")
				stud.CanCollide = false
			end
		end
		P(m, Vector3.new(1.8, 0.8, OPEN_W / 2), cf * CFrame.new(0, 6, 0), rgb(50, 44, 40), Mat.Metal, "DoorBand")
		P(m, Vector3.new(1.8, 0.8, OPEN_W / 2), cf * CFrame.new(0, -6, 0), rgb(50, 44, 40), Mat.Metal, "DoorBand")
	end
	-- 문루 위 평대 + 성가퀴 (서쪽)
	P(m, Vector3.new(GATE_D + 2, 1.4, GATE_W + 2), CFrame.new(x0, top - 0.7, GZ), BRICK, Mat.Brick, "GateCap")
	for k = -7, 7 do
		P(m, Vector3.new(1.6, 3.2, 2.4), CFrame.new(x0 - GATE_D / 2 - 0.2, top + 1.6, GZ + k * 4.2), BRICK, Mat.Brick, "Merlon")
	end
	-- 2층 누각: 붉은 기둥 + 1층 지붕 + 2층 몸채 + 2층 지붕
	local px, pz = 14, 44
	for i = -4, 4 do
		for _, sx in ipairs({ -1, 1 }) do
			P(m, Vector3.new(1.4, 10, 1.4), CFrame.new(x0 + sx * px / 2, top + 5, GZ + i * (pz / 8)), RED, Mat.Wood, "PavilionPost")
		end
	end
	P(m, Vector3.new(px - 1, 9, pz - 1), CFrame.new(x0, top + 4.5, GZ), rgb(200, 180, 150), Mat.WoodPlanks, "PavilionWall")
	P(m, Vector3.new(px + 6, 1, pz + 6), CFrame.new(x0, top + 10.5, GZ), DARKWOOD, Mat.Wood, "PavilionBeam")
	-- 지붕 용마루는 누각 긴 쪽(Z, 성벽 방향)을 따라야 한다: 예전엔 X로 놓여 2층 몸채가 지붕 양옆으로 빨갛게 삐져나왔다 (2027-01-02)
	local ROT = CFrame.Angles(0, math.pi / 2, 0)
	roof(m, CFrame.new(x0, top + 11, GZ) * ROT, pz + 8, px + 8, 4, ROOF)
	P(m, Vector3.new(px - 3, 7, pz - 10), CFrame.new(x0, top + 17, GZ), rgb(190, 60, 44), Mat.WoodPlanks, "UpperHall")
	roof(m, CFrame.new(x0, top + 20.5, GZ) * ROT, pz - 4, px + 2, 4.5, ROOF)
	-- 현판 「鎭魔關」: 서쪽(사막 쪽) 큰 것 + 동쪽(안쪽) 「天下雄關」
	sign(m, CFrame.lookAt(Vector3.new(x0 - GATE_D / 2 - 0.4, base + OPEN_H + 6, GZ), Vector3.new(x0 - 100, base + OPEN_H + 6, GZ)), Vector3.new(16, 5, 0.4), "鎭魔關", rgb(30, 22, 20), GOLD)
	sign(m, CFrame.lookAt(Vector3.new(x0 - px / 2 - 0.8, top + 17, GZ), Vector3.new(x0 - 100, top + 17, GZ)), Vector3.new(10, 2.6, 0.3), "西域第一關", rgb(30, 22, 20), GOLD)
	sign(m, CFrame.lookAt(Vector3.new(x0 + GATE_D / 2 + 0.4, base + OPEN_H + 6, GZ), Vector3.new(x0 + 100, base + OPEN_H + 6, GZ)), Vector3.new(14, 4.4, 0.4), "天下雄關", rgb(30, 22, 20), GOLD)
	-- 문 양옆 등롱
	for _, sx in ipairs({ -1, 1 }) do
		for _, sz in ipairs({ -1, 1 }) do
			local l = P(m, Vector3.new(2.2, 2.8, 2.2), CFrame.new(x0 + sx * (GATE_D / 2 + 1.6), base + OPEN_H - 2, GZ + sz * (OPEN_W / 2 + 3)), RED, Mat.Neon, "Lantern", "ball")
			l.Transparency = 0.2
			l.CanCollide = false
			light(l, rgb(255, 140, 80), 24, 1.2)
		end
	end
	-- 양옆 보루 (문루보다 높은 네모 탑)
	for _, sz in ipairs({ -1, 1 }) do
		local zc = GZ + sz * (half + 8)
		local lo = math.min(gy(x0 - 9, zc), gy(x0 + 9, zc))
		local btop = top + 6
		P(m, Vector3.new(GATE_D + 4, btop - lo + 6, 16), CFrame.new(x0, (btop + lo - 6) / 2, zc), EARTH, Mat.Sandstone, "Bastion")
		P(m, Vector3.new(GATE_D + 5, 1.4, 17), CFrame.new(x0, btop - 0.7, zc), BRICK, Mat.Brick, "BastionCap")
		for k = -3, 3 do
			P(m, Vector3.new(1.6, 3, 1.8), CFrame.new(x0 - (GATE_D + 4) / 2 + 0.8, btop + 1.5, zc + k * 2.3), BRICK, Mat.Brick, "Merlon")
			P(m, Vector3.new(1.8, 3, 1.6), CFrame.new(x0 + k * 3, btop + 1.5, zc + sz * 7.6), BRICK, Mat.Brick, "Merlon")
		end
		local br = P(m, Vector3.new(2.4, 1.4, 2.4), CFrame.new(x0 + 4, btop + 0.7, zc), rgb(60, 52, 44), Mat.Metal, "Brazier")
		fire(br, 5)
		light(br, rgb(255, 160, 80), 32, 1.4)
	end
	return top
end

---------------------------------------------------------------- 성벽 오르는 돌계단 (안쪽 동쪽 벽에 붙여서)
local function stairs(m, zStart, dirZ, base, top)
	local rise = 2
	local run = 2.6
	local n = math.ceil((top - base) / rise)
	local x = WX + TH / 2 + 4
	for k = 1, n do
		local h = math.min(k * rise, top - base)
		local z = zStart + dirZ * (k - 0.5) * run
		P(m, Vector3.new(8, h + 4, run), CFrame.new(x, base + (h - 4) / 2, z), BRICK, Mat.Cobblestone, "Stair")
	end
	-- 계단 끝에서 성벽 위로 건너는 판
	P(m, Vector3.new(8, 1, 4), CFrame.new(x, top - 0.5, zStart + dirZ * (n * run + 2)), BRICK, Mat.Cobblestone, "StairLanding")
end

---------------------------------------------------------------- 안쪽: 깃발 길·군막·노포
local SECTS = {
	{ "shaolin", "少林", rgb(226, 150, 50) }, { "wudang", "武當", rgb(64, 84, 120) }, { "huashan", "華山", rgb(170, 60, 110) },
	{ "emei", "峨嵋", rgb(150, 150, 162) }, { "kunlun", "崑崙", rgb(110, 150, 200) }, { "kongtong", "崆峒", rgb(140, 100, 60) },
	{ "diancang", "點蒼", rgb(80, 150, 200) }, { "qingcheng", "靑城", rgb(70, 120, 80) }, { "zhongnan", "終南", rgb(50, 60, 90) },
	{ "beggars", "丐幇", rgb(110, 140, 70) }, { "namgung", "南宮", rgb(40, 80, 150) }, { "zhuge", "諸葛", rgb(70, 70, 80) },
	{ "peng", "彭家", rgb(130, 34, 30) }, { "tang", "唐家", rgb(30, 70, 50) }, { "murong", "慕容", rgb(120, 90, 160) },
}

local function banner(m, foot, color, text)
	P(m, Vector3.new(0.5, 15, 0.5), CFrame.new(foot + Vector3.new(0, 7.5, 0)), DARKWOOD, Mat.Wood, "BannerPole")
	P(m, Vector3.new(0.8, 0.8, 0.8), CFrame.new(foot + Vector3.new(0, 15.2, 0)), GOLD, Mat.Metal, "PoleTip", "ball")
	local flag = P(m, Vector3.new(3.4, 7, 0.15), CFrame.new(foot + Vector3.new(0, 10.6, 0) + Vector3.new(1.9, 0, 0)), color, Mat.Fabric, "SectBanner")
	flag.CanCollide = false
	for _, face in ipairs({ Enum.NormalId.Front, Enum.NormalId.Back }) do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		g.LightInfluence = 0.5
		g.Parent = flag
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Text = text:sub(1, 3) .. "\n" .. text:sub(4)
		t.TextScaled = true
		t.Font = Enum.Font.Antique
		t.TextColor3 = rgb(250, 240, 220)
		t.TextStrokeTransparency = 0.6
		t.Parent = g
	end
end

local function tent(m, c, rot, color)
	local cf = CFrame.new(c) * CFrame.Angles(0, rot, 0)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(12, 7, 4), cf * CFrame.new(0, 3.5, sx * 2) * CFrame.Angles(0, sx == 1 and math.pi or 0, 0), color, Mat.Fabric, "Tent", "wedge")
	end
	P(m, Vector3.new(0.4, 8.5, 0.4), cf * CFrame.new(0, 4.25, 0), DARKWOOD, Mat.Wood, "TentPole")
	local flap = P(m, Vector3.new(0.2, 4, 3), cf * CFrame.new(6.1, 2, 0), shade(color), Mat.Fabric, "TentFlap")
	flap.CanCollide = false
end

local function ballista(m, cf)
	P(m, Vector3.new(2, 1.2, 4), cf * CFrame.new(0, 0.6, 0), DARKWOOD, Mat.Wood, "BallistaBase")
	P(m, Vector3.new(0.6, 0.6, 6), cf * CFrame.new(0, 1.6, -0.8), rgb(110, 76, 44), Mat.Wood, "BallistaRail")
	P(m, Vector3.new(7, 0.5, 0.5), cf * CFrame.new(0, 1.7, -2.8) * CFrame.Angles(0, 0, 0), rgb(110, 76, 44), Mat.Wood, "BallistaArm")
	P(m, Vector3.new(0.25, 0.25, 6.5), cf * CFrame.new(0, 2.1, -1.2), rgb(200, 200, 210), Mat.Metal, "BallistaBolt")
end

---------------------------------------------------------------- 짓기
function G.build()
	local world = workspace:FindFirstChild("World")
	local old = world:FindFirstChild("GreatGate")
	if old then
		old:Destroy()
	end
	local f = Instance.new("Model")
	f.Name = "GreatGate"
	f.Parent = world
	local spots = Instance.new("Folder")
	spots.Name = "Spots"
	spots.Parent = f
	local function spot(id, pos, faceAt)
		local p = Instance.new("Part")
		p.Name = id
		p.Size = Vector3.new(1, 1, 1)
		p.Transparency = 1
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CFrame = CFrame.lookAt(pos, Vector3.new(faceAt.X, pos.Y, faceAt.Z))
		p.Parent = spots
	end

	local base = gy(WX, GZ)
	local baseTop = base + H
	-- 성문 자리 땅 고르기 (통로·안팎 마당)
	T:FillBlock(CFrame.new(WX + 10, base + 20, GZ), Vector3.new(80, 40, 40), Mat.Air)
	T:FillBlock(CFrame.new(WX + 10, base - 3, GZ), Vector3.new(80, 6, 40), Mat.Sand)
	-- 성벽 (북쪽·남쪽)
	local half = GATE_W / 2 + 16
	local north = wall(f, GZ + half, GZ + 600, baseTop)
	local south = wall(f, GZ - half, GZ - 600, baseTop)
	-- 망루: 7칸마다
	for _, list in ipairs({ north, south }) do
		for i, s in ipairs(list) do
			if i % 7 == 4 and not s.last then
				tower(f, s.z, s.top, (spanY(s.z)))
			end
		end
	end
	local top = gatehouse(f, base)
	-- 성벽 위로 오르는 계단 (문루 양옆 성벽 안쪽)
	stairs(f, GZ + half + 6, 1, base, baseTop)
	stairs(f, GZ - half - 6, -1, base, baseTop)

	-- 안쪽 깃발 길: 성문에서 동쪽으로, 길 양옆에 문파 깃발 (북쪽 8개·남쪽 7개)
	local inner = WX + GATE_D / 2 + 10
	for i, sct in ipairs(SECTS) do
		local side = (i % 2 == 1) and 1 or -1
		local k = math.floor((i - 1) / 2)
		local x = inner + k * 5
		local z = GZ + side * 14
		banner(f, Vector3.new(x, gy(x, z), z), sct[3], sct[2])
	end
	-- 대제자: 깃발 길에 줄 세우지 않고 안마당 여기저기 (둘씩 마주 보고 말을 나누거나 혼자 길을 지켜본다)
	-- { 문파, 성문 안쪽에서 동쪽 거리, 성문 축에서 남북 거리, 바라볼 곳(같은 좌표계) }
	local HEIRS = {
		{ "shaolin", 3, 11, { 3, 0 } },
		{ "wudang", 6, -12, { 3, 11 } },
		{ "huashan", 17, 19, { 23, 16 } },
		{ "zhongnan", 23, 16, { 17, 19 } },
		{ "emei", 14, -18, { 20, -21 } },
		{ "qingcheng", 20, -21, { 14, -18 } },
		{ "kunlun", 33, 12, { 33, 0 } },
		{ "kongtong", 39, -15, { 39, 0 } },
		{ "diancang", 49, 20, { 55, 14 } },
		{ "beggars", 55, 14, { 49, 20 } },
		{ "namgung", 59, -10, { 65, -6 } },
		{ "murong", 65, -6, { 59, -10 } },
		{ "peng", 45, 32, { 45, 0 } },
		{ "tang", 71, -24, { 60, 0 } },
		{ "zhuge", 46, -34, { 39, -15 } },
	}
	for _, h in ipairs(HEIRS) do
		local x, z = inner + h[2], GZ + h[3]
		spot("heir_" .. h[1], Vector3.new(x, gy(x, z), z), Vector3.new(inner + h[4][1], 0, GZ + h[4][2]))
	end
	P(f, Vector3.new(44, 0.5, 12), CFrame.new(inner + 16, base + 0.05, GZ), rgb(160, 148, 128), Mat.Cobblestone, "BannerRoad")

	-- 군막·화로·병기대·보급 상자 (남북 마당)
	local tc = { rgb(196, 176, 140), rgb(150, 40, 34), rgb(190, 170, 130) }
	for i = 0, 5 do
		local side = i < 3 and 1 or -1
		local x = inner + 4 + (i % 3) * 14
		local z = GZ + side * 44
		tent(f, Vector3.new(x, gy(x, z), z), math.rad(90), tc[i % 3 + 1])
	end
	-- 지휘 군막 (크게) + 작전 탁자
	do
		local x, z = inner + 20, GZ + 74 -- 북쪽 마당 안쪽
		local y = gy(x, z)
		local cf = CFrame.new(x, y, z)
		for _, sx in ipairs({ -1, 1 }) do
			P(f, Vector3.new(20, 11, 7), cf * CFrame.new(0, 5.5, sx * 3.5) * CFrame.Angles(0, sx == 1 and math.pi or 0, 0), rgb(130, 30, 28), Mat.Fabric, "CommandTent", "wedge")
		end
		P(f, Vector3.new(6, 2.6, 4), cf * CFrame.new(-6, 1.3, 0), DARKWOOD, Mat.Wood, "WarTable")
		P(f, Vector3.new(5.4, 0.1, 3.4), cf * CFrame.new(-6, 2.65, 0), rgb(220, 200, 160), Mat.Fabric, "WarMap").CanCollide = false
		sign(f, cf * CFrame.new(10.5, 9, 0) * CFrame.Angles(0, math.rad(-90), 0), Vector3.new(7, 2.2, 0.3), "鎭魔大營", rgb(30, 22, 20), GOLD)
	end
	for i = 0, 3 do
		local x = inner + 4 + i * 9
		for _, side in ipairs({ -1, 1 }) do
			local z = GZ + side * 26
			local y = gy(x, z)
			if i % 2 == 0 then
				local br = P(f, Vector3.new(2.4, 2.6, 2.4), CFrame.new(x, y + 1.3, z), rgb(60, 52, 44), Mat.Metal, "Brazier")
				fire(br, 4)
				light(br, rgb(255, 160, 80), 26, 1.2)
			else
				-- 병기대 (창 셋)
				P(f, Vector3.new(0.6, 4, 6), CFrame.new(x, y + 2, z), DARKWOOD, Mat.Wood, "WeaponRack")
				for k = -1, 1 do
					P(f, Vector3.new(0.2, 7, 0.2), CFrame.new(x + 0.5, y + 3.5, z + k * 2) * CFrame.Angles(0, 0, math.rad(-8)), rgb(110, 76, 44), Mat.Wood, "RackSpear")
				end
			end
			-- 보급 상자
			P(f, Vector3.new(3, 2.6, 3), CFrame.new(x + 5, y + 1.3, z + side * 3) * CFrame.Angles(0, i, 0), rgb(130, 96, 60), Mat.WoodPlanks, "Crate")
		end
	end
	-- 성벽 위 노포 (문루 양옆, 서쪽을 겨눈다)
	for _, sz in ipairs({ -1, 1 }) do
		for k = 1, 2 do
			local z = GZ + sz * (half + 12 + k * 14)
			ballista(f, CFrame.lookAt(Vector3.new(WX + 1, baseTop, z), Vector3.new(WX - 50, baseTop, z)))
		end
	end

	-- 관병 자리
	local gateTop = top
	spot("gate_captain", Vector3.new(WX - GATE_D / 2 + 2.5, gateTop, GZ + 6), Vector3.new(WX - 100, 0, GZ + 6)) -- 누각 앞 (서쪽 성가퀴 뒤)
	spot("gate_guard_1", Vector3.new(WX - GATE_D / 2 - 3, base, GZ + OPEN_W / 2 + 2), Vector3.new(WX - 100, 0, GZ + OPEN_W / 2 + 2))
	spot("gate_guard_2", Vector3.new(WX - GATE_D / 2 - 3, base, GZ - OPEN_W / 2 - 2), Vector3.new(WX - 100, 0, GZ - OPEN_W / 2 - 2))
	spot("gate_guard_3", Vector3.new(WX + GATE_D / 2 + 4, base, GZ + OPEN_W / 2 + 1), Vector3.new(WX + 100, 0, GZ))
	spot("gate_guard_4", Vector3.new(WX + GATE_D / 2 + 4, base, GZ - OPEN_W / 2 - 1), Vector3.new(WX + 100, 0, GZ))
	spot("gate_archer_1", Vector3.new(WX - 4, gateTop + 6, GZ + GATE_W / 2 + 8), Vector3.new(WX - 100, 0, GZ + 60))
	spot("gate_archer_2", Vector3.new(WX - 4, gateTop + 6, GZ - GATE_W / 2 - 8), Vector3.new(WX - 100, 0, GZ - 60))
	-- 성벽 순찰 넷: 북·남 성벽 위 (성벽 칸 꼭대기 높이)
	local patrol = { { north, 9, "gate_guard_5" }, { north, 18, "gate_guard_6" }, { south, 9, "gate_guard_7" }, { south, 18, "gate_guard_8" } }
	-- 망루 칸은 건너뛴다 (망루 몸통이 성벽보다 높아 그 칸 꼭대기에 세우면 탑 속에 묻혔다)
	local function inTower(z)
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("BasePart") and d.Name == "Tower" and math.abs(d.Position.Z - z) < d.Size.Z / 2 + 2 then
				return true
			end
		end
		return false
	end
	for _, pt in ipairs(patrol) do
		local list = pt[1]
		local s
		for _, k in ipairs({ pt[2], pt[2] - 1, pt[2] + 1, pt[2] - 2, pt[2] + 2 }) do
			local c = list[math.clamp(k, 1, math.max(1, #list - 1))]
			if c and not inTower(c.z) then
				s = c
				break
			end
		end
		if s then
			spot(pt[3], Vector3.new(WX - 1, s.top, s.z), Vector3.new(WX - 100, 0, s.z))
		end
	end

	-- 성벽에 걸리는 나무·잡동사니 치우기
	local zMin = south[#south] and south[#south].z or GZ
	local zMax = north[#north] and north[#north].z or GZ
	for _, inst in ipairs(world:GetDescendants()) do
		if inst:IsA("Model") and inst ~= f and not inst:IsDescendantOf(f) and (inst.Name:lower():find("tree") or inst.Name:find("나무") or inst.Name:lower():find("cactus") or inst.Name:lower():find("rock")) then
			local ok, pos = pcall(function()
				return inst:GetPivot().Position
			end)
			if ok and math.abs(pos.X - WX) < TH / 2 + 10 and pos.Z > zMin - 10 and pos.Z < zMax + 10 then
				inst:Destroy()
			end
		end
	end
	f:SetAttribute("WallZ0", zMin)
	f:SetAttribute("WallZ1", zMax)
	return string.format("parts %d  wall z %d..%d  base %.1f  north %d south %d", #f:GetDescendants(), zMin, zMax, base, #north, #south)
end

return G
