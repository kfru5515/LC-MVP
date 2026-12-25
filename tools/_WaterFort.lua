-- 개발용: 장강수로채(長江水路寨) 짓기 (Studio 편집 모드에서 실행)
--   local F = require(game.ServerStorage._WaterFort)  F.build()
-- 장강 남쪽 기슭(중심 770, 1095). 북쪽(-Z)이 강: 물문 → 잔교 두 줄 → 묶어 둔 수적선 두 척.
-- 목책(120×100) · 망루 다섯 · 취의청(聚義廳) · 수적 숙소 넷 · 그물 건조대 · 모닥불. 가운데 마당(반지름 20)은 채주 자리라 비워 둔다.
local F = {}
local Mat = Enum.Material
local C = Vector3.new(770, 0, 1095)

local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end
local WOOD = rgb(112, 80, 52)
local WOOD_D = rgb(70, 50, 34)
local THATCH = rgb(170, 140, 90)
local RED = rgb(160, 30, 28)
local NAVY = rgb(30, 44, 70)

local function P(parent, size, cf, color, mat, name, shape)
	local p = Instance.new(shape == "wedge" and "WedgePart" or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Mat.Wood
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if shape == "cyl" then
		p.Shape = Enum.PartType.Cylinder
	elseif shape == "ball" then
		p.Shape = Enum.PartType.Ball
	end
	p.Name = name or "Part"
	p.CastShadow = size.Magnitude > 10
	p.CanCollide = size.Magnitude > 3
	p.Parent = parent
	return p
end

local rp = RaycastParams.new()
rp.FilterType = Enum.RaycastFilterType.Include
rp.FilterDescendantsInstances = { workspace.Terrain }
local function ground(x, z)
	local r = workspace:Raycast(Vector3.new(x, 300, z), Vector3.new(0, -500, 0), rp)
	return r and r.Position.Y or 2, r and r.Material == Mat.Water
end
-- 중심 기준 (x, z) → 땅 위 CFrame (북쪽 = 강을 바라본다)
local function at(x, z, yOff)
	local y = ground(C.X + x, C.Z + z)
	return CFrame.new(C.X + x, y + (yOff or 0), C.Z + z)
end

local function roof(parent, cf, w, d, h, color, mat)
	for _, s in ipairs({ -1, 1 }) do
		P(parent, Vector3.new(w, h, d / 2), cf * CFrame.new(0, h / 2, s * d / 4) * CFrame.Angles(0, s == 1 and math.pi or 0, 0), color, mat or Mat.Slate, "Roof", "wedge")
	end
	P(parent, Vector3.new(w + 0.6, 0.8, 0.8), cf * CFrame.new(0, h + 0.2, 0), color, mat or Mat.Slate, "Ridge")
end

local function sign(parent, cf, size, text, bg, fg)
	local p = P(parent, size, cf, bg, Mat.Wood, "Sign")
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0.4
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

local function fire(part, size)
	local f = Instance.new("Fire")
	f.Size = size or 5
	f.Heat = 9
	f.Color = rgb(255, 120, 50)
	f.SecondaryColor = rgb(120, 30, 10)
	f.Parent = part
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = rgb(255, 140, 70), 22, 1.5, false
	l.Parent = part
end

local function lantern(parent, cf)
	local l = P(parent, Vector3.new(1.4, 1.8, 1.4), cf, RED, Mat.Neon, "Lantern", "ball")
	l.Transparency = 0.1
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = rgb(255, 120, 80), 14, 1.2, false
	light.Parent = l
end

local function flag(parent, cf, h, color, text)
	P(parent, Vector3.new(0.5, h, 0.5), cf * CFrame.new(0, h / 2, 0), WOOD_D, Mat.Wood, "FlagPole")
	local f = P(parent, Vector3.new(0.2, 6, 3.6), cf * CFrame.new(0, h - 3.4, 1.9), color, Mat.Fabric, "Flag")
	if text then
		for _, face in ipairs({ Enum.NormalId.Left, Enum.NormalId.Right }) do
			local g = Instance.new("SurfaceGui")
			g.Face = face
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 30
			g.Parent = f
			local t = Instance.new("TextLabel")
			t.Size = UDim2.fromScale(1, 1)
			t.BackgroundTransparency = 1
			t.Text = text
			t.TextScaled = true
			t.Font = Enum.Font.Antique
			t.TextColor3 = rgb(240, 230, 200)
			t.Parent = g
		end
	end
end

-- 망루: 기둥 넷 + 발판 + 난간 + 초가지붕 + 깃발
local function tower(m, cf, h)
	for _, p in ipairs({ { -3, -3 }, { 3, -3 }, { -3, 3 }, { 3, 3 } }) do
		P(m, Vector3.new(1.2, h + 4, 1.2), cf * CFrame.new(p[1], h / 2 - 2, p[2]), WOOD_D, Mat.Wood, "TowerLeg")
	end
	for _, y in ipairs({ h * 0.35, h * 0.7 }) do
		P(m, Vector3.new(7, 0.6, 0.6), cf * CFrame.new(0, y, -3), WOOD, Mat.Wood, "TowerBrace")
		P(m, Vector3.new(7, 0.6, 0.6), cf * CFrame.new(0, y, 3), WOOD, Mat.Wood, "TowerBrace")
	end
	P(m, Vector3.new(8.4, 0.8, 8.4), cf * CFrame.new(0, h, 0), WOOD, Mat.WoodPlanks, "TowerDeck")
	for _, s in ipairs({ -1, 1 }) do
		P(m, Vector3.new(8.4, 2, 0.4), cf * CFrame.new(0, h + 1.4, s * 4), WOOD_D, Mat.Wood, "TowerRail")
		P(m, Vector3.new(0.4, 2, 8.4), cf * CFrame.new(s * 4, h + 1.4, 0), WOOD_D, Mat.Wood, "TowerRail")
		P(m, Vector3.new(0.6, 5, 0.6), cf * CFrame.new(s * 3.8, h + 2.5, -3.8), WOOD_D, Mat.Wood, "RoofPost")
		P(m, Vector3.new(0.6, 5, 0.6), cf * CFrame.new(s * 3.8, h + 2.5, 3.8), WOOD_D, Mat.Wood, "RoofPost")
	end
	roof(m, cf * CFrame.new(0, h + 5, 0), 10, 10, 3, THATCH, Mat.Fabric)
	lantern(m, cf * CFrame.new(0, h + 3.6, -4.6))
	flag(m, cf * CFrame.new(3.6, h + 8, 3.6), 8, NAVY, "水")
end

-- 수적선: 검은 돛을 단 큰 배 (선체 + 뱃머리·고물 + 선실 + 돛대 둘 + 붉은 띠)
local function ship(m, cf)
	local k = 1.9
	P(m, Vector3.new(5 * k, 1.8 * k, 14 * k), cf * CFrame.new(0, 0.6 * k, 0), rgb(70, 48, 32), Mat.WoodPlanks, "Hull")
	P(m, Vector3.new(5.1 * k, 0.4 * k, 14.1 * k), cf * CFrame.new(0, 1.4 * k, 0), RED, Mat.Wood, "HullTrim")
	for _, sz in ipairs({ -1, 1 }) do
		local w = Instance.new("WedgePart")
		w.Anchored = true
		w.Size = Vector3.new(5 * k, 1.8 * k, 4 * k)
		w.CFrame = cf * CFrame.new(0, 0.6 * k, sz * 9 * k) * CFrame.Angles(0, sz > 0 and 0 or math.pi, 0)
		w.Color = rgb(70, 48, 32)
		w.Material = Mat.WoodPlanks
		w.Name = "Bow"
		w.Parent = m
	end
	P(m, Vector3.new(4.6 * k, 0.3 * k, 13.6 * k), cf * CFrame.new(0, 1.55 * k, 0), rgb(120, 90, 60), Mat.WoodPlanks, "Deck")
	P(m, Vector3.new(4 * k, 2.4 * k, 4 * k), cf * CFrame.new(0, 2.9 * k, 4.5 * k), rgb(60, 44, 34), Mat.Wood, "Cabin")
	roof(m, cf * CFrame.new(0, 4.1 * k, 4.5 * k), 4.6 * k, 4.6 * k, 1.4 * k, rgb(40, 34, 30))
	for i, z in ipairs({ -3.5, 1 }) do
		local h = (i == 1 and 13 or 10) * k
		P(m, Vector3.new(0.5 * k, h, 0.5 * k), cf * CFrame.new(0, 1.6 * k + h / 2, z * k), WOOD_D, Mat.Wood, "Mast")
		local sail = P(m, Vector3.new(0.2, h * 0.62, 6 * k), cf * CFrame.new(0, 1.6 * k + h * 0.56, z * k - 0.3), rgb(26, 24, 26), Mat.Fabric, "Sail")
		for j = 1, 4 do
			P(m, Vector3.new(0.35, 0.25, 6.2 * k), sail.CFrame * CFrame.new(0, -h * 0.31 + j * h * 0.124, 0), WOOD_D, Mat.Wood, "Batten")
		end
	end
	flag(m, cf * CFrame.new(0, 1.6 * k + 13 * k, -3.5 * k), 4, RED, "賊")
	lantern(m, cf * CFrame.new(0, 3.4 * k, -9.5 * k))
end

-- 숙소: 판잣집 + 초가지붕 + 문
local function hut(m, cf, w, d)
	P(m, Vector3.new(w, 8, d), cf * CFrame.new(0, 4, 0), rgb(130, 98, 66), Mat.WoodPlanks, "Hut")
	roof(m, cf * CFrame.new(0, 8, 0), w + 2, d + 2.4, 3.4, THATCH, Mat.Fabric)
	P(m, Vector3.new(3.4, 5.6, 0.3), cf * CFrame.new(0, 2.8, -d / 2 - 0.1), WOOD_D, Mat.Wood, "HutDoor")
	P(m, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(w / 2 - 1.2, 0.7, -d / 2 - 1.6), rgb(110, 80, 50), Mat.Wood, "Barrel", "cyl").CFrame = cf * CFrame.new(w / 2 - 1.2, 0.7, -d / 2 - 1.6) * CFrame.Angles(0, 0, math.rad(90))
end

function F.build()
	local world = workspace:FindFirstChild("World")
	local old = world:FindFirstChild("WaterFort")
	if old then
		old:Destroy()
	end
	local m = Instance.new("Model")
	m.Name = "WaterFort"
	m.Parent = world

	-- 잔교 자리에 떠 있던 배(Boats)는 치운다
	local boats = world:FindFirstChild("Landscape") and world.Landscape:FindFirstChild("Boats")
	local removed = 0
	for _, b in ipairs(boats and boats:GetChildren() or {}) do
		local p = b:GetPivot().Position
		if math.abs(p.X - C.X) < 80 and p.Z > C.Z - 140 and p.Z < C.Z - 30 then
			b:Destroy()
			removed += 1
		end
	end
	-- 안쪽 나무·풀 치우기
	for _, f in ipairs({ "Nature", "Foliage", "Biomes" }) do
		local folder = world:FindFirstChild(f, true)
		if folder then
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("Model") or (d:IsA("BasePart") and d.Parent == folder) then
					local p = d:IsA("Model") and d:GetPivot().Position or d.Position
					if math.abs(p.X - C.X) < 66 and math.abs(p.Z - C.Z) < 56 then
						d:Destroy()
					end
				end
			end
		end
	end

	-- 목책: x ±60, z -50 ~ 50. 북쪽 물문(x ±14)은 비운다
	local function stakes(x0, z0, x1, z1)
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local n = math.floor(len / 2.4)
		for i = 0, n do
			local t = i / n
			local x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
			local h = 10 + (i % 3) * 1.2
			local cf = at(x, z)
			P(m, Vector3.new(1.8, h + 3, 1.8), cf * CFrame.new(0, h / 2 - 1.5, 0), i % 2 == 0 and WOOD or WOOD_D, Mat.Wood, "Stake")
			P(m, Vector3.new(1.4, 1.4, 1.4), cf * CFrame.new(0, h, 0) * CFrame.Angles(0, math.rad(45), math.rad(45)), WOOD_D, Mat.Wood, "StakeTip")
		end
		for _, y in ipairs({ 3, 7.5 }) do
			local mid = at((x0 + x1) / 2, (z0 + z1) / 2)
			P(m, Vector3.new(len, 0.6, 0.6), CFrame.lookAt(mid.Position + Vector3.new(0, y, 0), mid.Position + Vector3.new(x1 - x0, y, z1 - z0)) * CFrame.Angles(0, math.rad(90), 0), WOOD_D, Mat.Wood, "Rail")
		end
	end
	stakes(-60, -50, -14, -50)
	stakes(14, -50, 60, -50)
	stakes(-60, 50, 60, 50)
	stakes(-60, -50, -60, 50)
	stakes(60, -50, 60, 50)

	-- 물문 + 현판
	local g = at(0, -50)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(2.4, 20, 2.4), g * CFrame.new(sx * 13, 9, 0), WOOD_D, Mat.Wood, "GatePost")
		lantern(m, g * CFrame.new(sx * 13, 14, -1.8))
	end
	P(m, Vector3.new(30, 2, 2.6), g * CFrame.new(0, 18.6, 0), WOOD_D, Mat.Wood, "GateBeam")
	P(m, Vector3.new(30, 1, 2.8), g * CFrame.new(0, 16.4, 0), RED, Mat.Wood, "GateTrim")
	sign(m, g * CFrame.new(0, 14.4, -1.5) * CFrame.Angles(0, math.pi, 0), Vector3.new(16, 3.6, 0.3), "長江水路寨", rgb(30, 26, 24), rgb(230, 200, 120))
	-- 이름표
	local anchor = P(m, Vector3.new(1, 1, 1), g * CFrame.new(0, 30, 0), WOOD, Mat.Wood, "LabelAnchor")
	anchor.Transparency = 1
	anchor.CanCollide = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "RegionLabel"
	bb.Size = UDim2.new(0, 240, 0, 56)
	bb.MaxDistance = 320
	bb.Parent = anchor
	local t = Instance.new("TextLabel")
	t.Size = UDim2.new(1, 0, 0.6, 0)
	t.BackgroundTransparency = 1
	t.Text = "장강수로채"
	t.TextScaled = true
	t.Font = Enum.Font.FredokaOne
	t.TextColor3 = rgb(255, 240, 220)
	t.TextStrokeColor3 = rgb(16, 24, 50)
	t.TextStrokeTransparency = 0
	t.Parent = bb
	local st = t:Clone()
	st.Size = UDim2.new(1, 0, 0.4, 0)
	st.Position = UDim2.new(0, 0, 0.6, 0)
	st.Text = "수적 소굴 · Lv.18~26"
	st.TextColor3 = rgb(160, 210, 255)
	st.Parent = bb

	-- 망루 다섯 (네 모서리 + 물문 옆)
	for _, p in ipairs({ { -60, -50 }, { 60, -50 }, { -60, 50 }, { 60, 50 } }) do
		tower(m, at(p[1], p[2]), 16)
	end
	tower(m, at(-20, -56), 18)

	-- 잔교 둘 (물문에서 강으로) + 수적선 + 작은 배
	local waterY = 0
	for _, px in ipairs({ -22, 22 }) do
		local z0, z1 = -48, -104
		local mid = (z0 + z1) / 2
		P(m, Vector3.new(7, 0.8, z0 - z1), CFrame.new(C.X + px, waterY + 1.6, C.Z + mid), rgb(124, 92, 60), Mat.WoodPlanks, "Pier")
		for z = z0, z1, -8 do
			for _, sx in ipairs({ -1, 1 }) do
				P(m, Vector3.new(0.9, 7, 0.9), CFrame.new(C.X + px + sx * 3.2, waterY - 1.5, C.Z + z), WOOD_D, Mat.Wood, "Piling")
			end
		end
		ship(m, CFrame.new(C.X + px + (px < 0 and -12 or 12), waterY - 0.6, C.Z - 82))
	end
	-- 물가 그물 건조대
	for i = 0, 2 do
		local cf = at(-44 + i * 9, -40)
		P(m, Vector3.new(0.5, 6, 0.5), cf * CFrame.new(-3.5, 3, 0), WOOD_D, Mat.Wood, "NetPole")
		P(m, Vector3.new(0.5, 6, 0.5), cf * CFrame.new(3.5, 3, 0), WOOD_D, Mat.Wood, "NetPole")
		local net = P(m, Vector3.new(7, 4.4, 0.1), cf * CFrame.new(0, 3.6, 0), rgb(90, 96, 80), Mat.Fabric, "Net")
		net.Transparency = 0.45
	end

	-- 취의청 (남쪽): 기단 + 본채 + 기둥 + 겹지붕 + 현판 + 깃발
	local hall = at(0, 32)
	P(m, Vector3.new(44, 2, 18), hall * CFrame.new(0, 1, 0), rgb(80, 74, 70), Mat.Slate, "HallBase")
	P(m, Vector3.new(36, 12, 12), hall * CFrame.new(0, 8, 1), rgb(96, 60, 40), Mat.WoodPlanks, "HallBody")
	for i = -3, 3 do
		P(m, Vector3.new(1.4, 12, 1.4), hall * CFrame.new(i * 5.6, 8, -5.6), WOOD_D, Mat.Wood, "HallPillar")
	end
	P(m, Vector3.new(6, 8, 0.4), hall * CFrame.new(0, 6, -5.1), rgb(40, 28, 22), Mat.Wood, "HallDoor")
	roof(m, hall * CFrame.new(0, 14, 1), 42, 18, 5, rgb(44, 40, 38))
	P(m, Vector3.new(22, 4, 8), hall * CFrame.new(0, 19, 1), rgb(96, 60, 40), Mat.WoodPlanks, "HallUpper")
	roof(m, hall * CFrame.new(0, 21, 1), 28, 12, 4, rgb(44, 40, 38))
	sign(m, hall * CFrame.new(0, 12.4, -6.3) * CFrame.Angles(0, math.pi, 0), Vector3.new(10, 2.6, 0.3), "聚義廳", rgb(30, 26, 24), rgb(230, 200, 120))
	for _, sx in ipairs({ -1, 1 }) do
		lantern(m, hall * CFrame.new(sx * 8, 11, -7))
		flag(m, hall * CFrame.new(sx * 24, 0, -6), 20, NAVY, "長江")
	end

	-- 숙소 넷 (동서)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -10, 22 }) do
			hut(m, at(sx * 44, z) * CFrame.Angles(0, math.rad(sx * 90), 0), 14, 10)
		end
	end

	-- 모닥불 둘 + 무기대 + 술통 (가운데 마당은 비운다)
	for _, sx in ipairs({ -1, 1 }) do
		local cf = at(sx * 28, -26)
		for k = 0, 5 do
			P(m, Vector3.new(1, 1, 1), cf * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(1.8, 0.4, 0), rgb(80, 76, 72), Mat.Rock, "FireStone", "ball")
		end
		fire(P(m, Vector3.new(3, 0.6, 0.6), cf * CFrame.new(0, 0.4, 0), WOOD_D, Mat.Wood, "FireLog"), 6)
		local rack = at(sx * 30, 12)
		P(m, Vector3.new(7, 0.4, 0.4), rack * CFrame.new(0, 4, 0), WOOD_D, Mat.Wood, "RackBar")
		for k = -1, 1 do
			P(m, Vector3.new(0.3, 6, 0.3), rack * CFrame.new(k * 2.2, 3, 0) * CFrame.Angles(0, 0, math.rad(6)), WOOD_D, Mat.Wood, "RackSpear")
			P(m, Vector3.new(0.2, 1.2, 0.6), rack * CFrame.new(k * 2.2 + 0.3, 6.4, 0), rgb(170, 170, 180), Mat.Metal, "RackTip", "wedge")
		end
		for k = 0, 2 do
			local b = at(sx * 36 + k * 2.2 * sx, 40)
			P(m, Vector3.new(2.4, 2.4, 2.4), b * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 80, 50), Mat.Wood, "WineBarrel", "cyl")
		end
	end
	return string.format("waterfort parts %d, boats removed %d", #m:GetDescendants(), removed)
end

return F
