-- 개발용: 장강수로채(長江水路寨) 짓기 (Studio 편집 모드에서 실행)
--   local F = require(game.ServerStorage._WaterFort)  F.build()
-- 동해 바닷가(중심 1385, 720). 요새 안쪽 좌표(x, z)에서 -z 쪽이 바다(세계 +X, 동쪽)를 바라본다:
--   세계 위치 = (C.X - z, C.Z + x)
-- 바다 물문 → 잔교 세 줄 → 묶어 둔 수적선 네 척. 목책(200×150, 안쪽 땅을 평평하게 고른다) · 망루 여덟 ·
-- 뭍 쪽 뒷문(F.landGate: 취의청 뒤, 서쪽 들판으로 흙길) — 예전엔 바다 물문뿐이라 뭍에서 들어오기 어려웠다 ·
-- 취의청(聚義廳) 2층 · 수적 숙소 여덟 · 창고 · 봉화대 · 그물 건조대 · 모닥불. 가운데 마당(반지름 26)은 채주 자리라 비워 둔다.
local F = {}
local Mat = Enum.Material
local C = Vector3.new(1385, 0, 720)
local FRAME = CFrame.new(C) * CFrame.Angles(0, -math.pi / 2, 0) -- 안쪽 -Z = 세계 +X (바다)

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
-- 요새 안쪽 (x, z) → 땅 위 CFrame (요새와 같은 방향, -z = 바다)
local function at(x, z, yOff)
	local w = FRAME:PointToWorldSpace(Vector3.new(x, 0, z))
	local y = ground(w.X, w.Z)
	return CFrame.new(w.X, y + (yOff or 0), w.Z) * FRAME.Rotation
end
-- 물 위 (잔교·배): 높이를 정해서
local function atY(x, z, y)
	local w = FRAME:PointToWorldSpace(Vector3.new(x, 0, z))
	return CFrame.new(w.X, y, w.Z) * FRAME.Rotation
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

-- 뭍 쪽 뒷문: 목책 뒤(+z, 세계 서쪽) 가운데 폭 2×LAND_GX를 틔우고 문루를 세운 뒤, 바깥 들판으로 흙길을 낸다.
--   existing = true 이면 이미 지어진 요새에서 그 자리 말뚝·가로대를 걷어 내고 단다 (F.build를 다시 돌리지 않고 고칠 때)
F.LAND_GX = 10
function F.landGate(m, existing)
	local W, D, GX = 100, 75, F.LAND_GX
	if existing then
		for _, d in ipairs(m:GetChildren()) do
			if d:IsA("BasePart") then
				local l = FRAME:PointToObjectSpace(d.Position)
				if (d.Name == "Stake" or d.Name == "StakeTip") and math.abs(l.Z - D) < 2 and math.abs(l.X) < GX + 0.6 then
					d:Destroy()
				elseif d.Name == "Rail" and math.abs(l.Z - D) < 2 and d.Size.Z > 150 then
					-- 뒤쪽 가로대 한 줄을 문 양옆 두 토막으로
					for _, side in ipairs({ { -W, -GX }, { GX, W } }) do
						local a, b = at(side[1], D).Position, at(side[2], D).Position
						local pa, pb = Vector3.new(a.X, d.Position.Y, a.Z), Vector3.new(b.X, d.Position.Y, b.Z)
						P(m, Vector3.new(0.7, 0.7, (pb - pa).Magnitude), CFrame.lookAt((pa + pb) / 2, pb), WOOD_D, Mat.Wood, "Rail")
					end
					d:Destroy()
				end
			end
		end
		local old = m:FindFirstChild("LandGate")
		if old then
			old:Destroy()
		end
	end
	local gm = Instance.new("Model")
	gm.Name = "LandGate"
	gm.Parent = m
	local g = at(0, D)
	for _, sx in ipairs({ -1, 1 }) do
		P(gm, Vector3.new(3, 22, 3), g * CFrame.new(sx * (GX + 1.2), 10, 0), WOOD_D, Mat.Wood, "GatePost")
		P(gm, Vector3.new(4, 2, 4), g * CFrame.new(sx * (GX + 1.2), 0.6, 0), rgb(90, 84, 78), Mat.Cobblestone, "GatePostBase")
		for _, sz in ipairs({ -1, 1 }) do
			lantern(gm, g * CFrame.new(sx * (GX + 1.2), 14, sz * 2.2))
		end
	end
	P(gm, Vector3.new(2 * GX + 6, 2.2, 3), g * CFrame.new(0, 20.4, 0), WOOD_D, Mat.Wood, "GateBeam")
	P(gm, Vector3.new(2 * GX + 6, 1, 3.2), g * CFrame.new(0, 18, 0), RED, Mat.Wood, "GateTrim")
	roof(gm, g * CFrame.new(0, 21.5, 0), 2 * GX + 10, 6, 3, rgb(44, 40, 38))
	-- 현판: 바깥(뭍)에서도 안에서도 보이게 두 장
	sign(gm, g * CFrame.new(0, 15.4, 1.8) * CFrame.Angles(0, math.pi, 0), Vector3.new(14, 3.4, 0.3), "長江水路寨", rgb(30, 26, 24), rgb(230, 200, 120))
	sign(gm, g * CFrame.new(0, 15.4, -1.8), Vector3.new(10, 3, 0.3), "後門", rgb(30, 26, 24), rgb(230, 200, 120))
	-- 바깥 흙길: 문에서 서쪽 들판으로 70
	local T = workspace.Terrain
	for z = D - 6, D + 72, 6 do
		local w = FRAME:PointToWorldSpace(Vector3.new(0, 0, z))
		local y = ground(w.X, w.Z)
		T:FillBlock(CFrame.new(w.X, y - 0.6, w.Z) * FRAME.Rotation, Vector3.new(12, 1.4, 7), Mat.Ground)
	end
	return #gm:GetDescendants()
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
	local W, D = 100, 75 -- 목책 반너비(안쪽 x) · 반깊이(안쪽 z)

	-- 안쪽 땅 고르기: 높이 2로 평평하게 (목책 바깥 6까지)
	local T = workspace.Terrain
	local box = FRAME * CFrame.new(0, 0, 4)
	T:FillBlock(box * CFrame.new(0, 24, 0), Vector3.new(2 * W + 12, 44, 2 * D + 20), Mat.Air)
	T:FillBlock(box * CFrame.new(0, -6, 0), Vector3.new(2 * W + 12, 16, 2 * D + 20), Mat.Ground)
	T:FillBlock(box * CFrame.new(0, 1.5, 0), Vector3.new(2 * W + 12, 1, 2 * D + 20), Mat.Grass)
	-- 둘레 띠: 바깥 땅으로 낮아지며 이어지게 (뭍 쪽 세 면, 턱이 보이지 않게)
	for i, pad in ipairs({ 10, 20, 30 }) do
		local top = 3.6 - i * 0.5
		T:FillBlock(FRAME * CFrame.new(0, top - 0.5, 4 + pad / 2), Vector3.new(2 * W + 12 + 2 * pad, 1, 2 * D + 20 + pad), Mat.Grass)
	end
	-- 물문 앞 모래톱 (물가까지)
	T:FillBlock(FRAME * CFrame.new(0, -4, -D - 12), Vector3.new(60, 12, 24), Mat.Sand)

	-- 잔교 자리에 떠 있던 배(Boats)와 안쪽 나무는 치운다
	local removed = 0
	local function inside(p, pad, zmin)
		local l = FRAME:PointToObjectSpace(Vector3.new(p.X, 0, p.Z))
		return math.abs(l.X) < W + pad and l.Z > (zmin or -D - pad) and l.Z < D + pad
	end
	local boats = world:FindFirstChild("Landscape") and world.Landscape:FindFirstChild("Boats")
	for _, b in ipairs(boats and boats:GetChildren() or {}) do
		if inside(b:GetPivot().Position, 30, -D - 140) then
			b:Destroy()
			removed += 1
		end
	end
	for _, folder in ipairs({ workspace:FindFirstChild("Nature"), world.Landscape:FindFirstChild("Biomes"), world.Landscape:FindFirstChild("Roadside") }) do
		if folder then
			for _, d in ipairs(folder:GetDescendants()) do
				if d:IsA("Model") and d.Parent and inside(d:GetPivot().Position, 8) then
					d:Destroy()
				end
			end
		end
	end

	-- 목책: 바다 쪽(-z) 물문(x ±18)은 비운다
	local function stakes(x0, z0, x1, z1)
		local len = math.sqrt((x1 - x0) ^ 2 + (z1 - z0) ^ 2)
		local n = math.floor(len / 2.4)
		for i = 0, n do
			local t = i / n
			local x, z = x0 + (x1 - x0) * t, z0 + (z1 - z0) * t
			local h = 12 + (i % 3) * 1.4
			local cf = at(x, z)
			P(m, Vector3.new(2, h + 3, 2), cf * CFrame.new(0, h / 2 - 1.5, 0), i % 2 == 0 and WOOD or WOOD_D, Mat.Wood, "Stake")
			P(m, Vector3.new(1.5, 1.5, 1.5), cf * CFrame.new(0, h, 0) * CFrame.Angles(0, math.rad(45), math.rad(45)), WOOD_D, Mat.Wood, "StakeTip")
		end
		local a, b = at(x0, z0).Position, at(x1, z1).Position
		for _, y in ipairs({ 3.5, 9 }) do
			local pa, pb = a + Vector3.new(0, y, 0), b + Vector3.new(0, y, 0)
			P(m, Vector3.new(0.7, 0.7, len), CFrame.lookAt((pa + pb) / 2, pb), WOOD_D, Mat.Wood, "Rail")
		end
	end
	stakes(-W, -D, -18, -D)
	stakes(18, -D, W, -D)
	stakes(-W, D, -F.LAND_GX, D)
	stakes(F.LAND_GX, D, W, D)
	stakes(-W, -D, -W, D)
	stakes(W, -D, W, D)

	-- 물문 + 현판 (바다를 바라본다)
	local g = at(0, -D)
	for _, sx in ipairs({ -1, 1 }) do
		P(m, Vector3.new(3, 24, 3), g * CFrame.new(sx * 17, 11, 0), WOOD_D, Mat.Wood, "GatePost")
		lantern(m, g * CFrame.new(sx * 17, 17, -2.2))
	end
	P(m, Vector3.new(38, 2.4, 3.2), g * CFrame.new(0, 22.6, 0), WOOD_D, Mat.Wood, "GateBeam")
	P(m, Vector3.new(38, 1.2, 3.4), g * CFrame.new(0, 20, 0), RED, Mat.Wood, "GateTrim")
	roof(m, g * CFrame.new(0, 23.8, 0), 42, 7, 3.2, rgb(44, 40, 38))
	sign(m, g * CFrame.new(0, 17.6, -1.8) * CFrame.Angles(0, math.pi, 0), Vector3.new(20, 4.4, 0.3), "長江水路寨", rgb(30, 26, 24), rgb(230, 200, 120))
	-- 이름표
	local anchor = P(m, Vector3.new(1, 1, 1), g * CFrame.new(0, 36, 0), WOOD, Mat.Wood, "LabelAnchor")
	anchor.Transparency = 1
	anchor.CanCollide = false
	local bb = Instance.new("BillboardGui")
	bb.Name = "RegionLabel"
	bb.Size = UDim2.new(0, 240, 0, 56)
	bb.MaxDistance = 360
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
	st.Text = "동해 수적 소굴 · Lv.18~26"
	st.TextColor3 = rgb(160, 210, 255)
	st.Parent = bb

	-- 망루 여덟 (네 모서리 + 긴 변 가운데 + 물문 양옆)
	for _, p in ipairs({ { -W, -D }, { W, -D }, { -W, D }, { W, D }, { -W, 0 }, { W, 0 } }) do
		tower(m, at(p[1], p[2]), 18)
	end
	F.landGate(m)
	tower(m, at(-28, -D - 4), 20)
	tower(m, at(28, -D - 4), 20)

	-- 잔교 셋 (물문에서 바다로) + 수적선 넷
	local function waterAt(x, z)
		local w = FRAME:PointToWorldSpace(Vector3.new(x, 0, z))
		local y, wet = ground(w.X, w.Z)
		return wet and y or nil
	end
	local waterY = waterAt(0, -D - 90) or waterAt(0, -D - 60) or 0
	local z0, z1 = -D + 2, -D - 110
	for _, px in ipairs({ -40, 0, 40 }) do
		local mid = (z0 + z1) / 2
		P(m, Vector3.new(8, 0.8, z0 - z1), atY(px, mid, waterY + 1.8), rgb(124, 92, 60), Mat.WoodPlanks, "Pier")
		for z = z0, z1, -9 do
			for _, sx in ipairs({ -1, 1 }) do
				P(m, Vector3.new(1, 10, 1), atY(px + sx * 3.6, z, waterY - 2.6), WOOD_D, Mat.Wood, "Piling")
			end
		end
		lantern(m, atY(px + 3.6, z1 + 2, waterY + 5))
		P(m, Vector3.new(0.5, 4, 0.5), atY(px + 3.6, z1 + 2, waterY + 3), WOOD_D, Mat.Wood, "LampPost")
	end
	for _, s in ipairs({ { -54, -92 }, { -26, -100 }, { 26, -96 }, { 54, -88 } }) do
		ship(m, atY(s[1], s[2] - D + 50, waterY - 0.6))
	end
	-- 물가 그물 건조대 · 창고
	for i = 0, 3 do
		local cf = at(-86 + i * 10, -D + 12)
		P(m, Vector3.new(0.5, 6, 0.5), cf * CFrame.new(-4, 3, 0), WOOD_D, Mat.Wood, "NetPole")
		P(m, Vector3.new(0.5, 6, 0.5), cf * CFrame.new(4, 3, 0), WOOD_D, Mat.Wood, "NetPole")
		local net = P(m, Vector3.new(8, 4.4, 0.1), cf * CFrame.new(0, 3.6, 0), rgb(90, 96, 80), Mat.Fabric, "Net")
		net.Transparency = 0.45
	end
	for _, sx in ipairs({ -1, 1 }) do
		local wh = at(sx * 66, -D + 22)
		P(m, Vector3.new(26, 10, 14), wh * CFrame.new(0, 5, 0), rgb(110, 80, 54), Mat.WoodPlanks, "Warehouse")
		roof(m, wh * CFrame.new(0, 10, 0), 28, 16, 4, THATCH, Mat.Fabric)
		P(m, Vector3.new(6, 7, 0.4), wh * CFrame.new(0, 3.5, 7.1), WOOD_D, Mat.Wood, "WarehouseDoor")
		for k = 0, 4 do
			P(m, Vector3.new(3, 3, 3), wh * CFrame.new(-10 + k * 4.6, 1.5, 10), rgb(140, 104, 64), Mat.WoodPlanks, "Crate")
		end
	end

	-- 취의청 (뭍 쪽): 기단 + 본채 + 기둥 + 겹지붕 + 2층 + 현판 + 깃발
	local hall = at(0, D - 32)
	P(m, Vector3.new(60, 2.4, 24), hall * CFrame.new(0, 1.2, 0), rgb(80, 74, 70), Mat.Slate, "HallBase")
	P(m, Vector3.new(14, 1.2, 6), hall * CFrame.new(0, 0.6, -14), rgb(80, 74, 70), Mat.Slate, "HallStep")
	P(m, Vector3.new(50, 14, 16), hall * CFrame.new(0, 9.4, 1.5), rgb(96, 60, 40), Mat.WoodPlanks, "HallBody")
	for i = -4, 4 do
		P(m, Vector3.new(1.6, 14, 1.6), hall * CFrame.new(i * 5.8, 9.4, -7.4), WOOD_D, Mat.Wood, "HallPillar")
	end
	P(m, Vector3.new(8, 10, 0.4), hall * CFrame.new(0, 7.4, -6.5), rgb(40, 28, 22), Mat.Wood, "HallDoor")
	roof(m, hall * CFrame.new(0, 16.4, 1.5), 58, 24, 6, rgb(44, 40, 38))
	P(m, Vector3.new(30, 6, 10), hall * CFrame.new(0, 22.4, 1.5), rgb(96, 60, 40), Mat.WoodPlanks, "HallUpper")
	roof(m, hall * CFrame.new(0, 25.4, 1.5), 36, 15, 5, rgb(44, 40, 38))
	-- 현판 글씨는 마당(앞) 쪽을 본다 (예전엔 돌려 달아 전각 안쪽을 봐서 검은 판만 보였다)
	sign(m, hall * CFrame.new(0, 14.2, -8.4), Vector3.new(12, 3, 0.3), "聚義廳", rgb(30, 26, 24), rgb(230, 200, 120))
	for _, sx in ipairs({ -1, 1 }) do
		lantern(m, hall * CFrame.new(sx * 10, 13, -9))
		flag(m, hall * CFrame.new(sx * 32, 0, -8), 24, NAVY, "長江")
	end

	-- 숙소 여덟 (좌우 두 줄)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -30, -6, 18, 42 }) do
			hut(m, at(sx * 80, z) * CFrame.Angles(0, math.rad(sx * 90), 0), 14, 10)
		end
	end

	-- 봉화대 (뒤편 모서리)
	local bc = at(-W + 14, D - 14)
	P(m, Vector3.new(8, 10, 8), bc * CFrame.new(0, 5, 0), rgb(110, 104, 96), Mat.Cobblestone, "BeaconBase")
	fire(P(m, Vector3.new(4, 1, 4), bc * CFrame.new(0, 10.5, 0), WOOD_D, Mat.Wood, "BeaconFire"), 9)

	-- 모닥불 넷 + 무기대 + 술통 (가운데 마당은 비운다)
	for _, sx in ipairs({ -1, 1 }) do
		for _, z in ipairs({ -40, 14 }) do
			local cf = at(sx * 40, z)
			for k = 0, 5 do
				P(m, Vector3.new(1, 1, 1), cf * CFrame.Angles(0, k / 6 * math.pi * 2, 0) * CFrame.new(1.8, 0.4, 0), rgb(80, 76, 72), Mat.Rock, "FireStone", "ball")
			end
			fire(P(m, Vector3.new(3, 0.6, 0.6), cf * CFrame.new(0, 0.4, 0), WOOD_D, Mat.Wood, "FireLog"), 6)
		end
		local rack = at(sx * 46, -14)
		P(m, Vector3.new(7, 0.4, 0.4), rack * CFrame.new(0, 4, 0), WOOD_D, Mat.Wood, "RackBar")
		for k = -1, 1 do
			P(m, Vector3.new(0.3, 6, 0.3), rack * CFrame.new(k * 2.2, 3, 0) * CFrame.Angles(0, 0, math.rad(6)), WOOD_D, Mat.Wood, "RackSpear")
			P(m, Vector3.new(0.2, 1.2, 0.6), rack * CFrame.new(k * 2.2 + 0.3, 6.4, 0), rgb(170, 170, 180), Mat.Metal, "RackTip", "wedge")
		end
		for k = 0, 3 do
			local b = at(sx * 40 + k * 2.4 * sx, D - 14)
			P(m, Vector3.new(2.4, 2.4, 2.4), b * CFrame.new(0, 1.2, 0) * CFrame.Angles(0, 0, math.rad(90)), rgb(110, 80, 50), Mat.Wood, "WineBarrel", "cyl")
		end
	end
	return string.format("waterfort parts %d, boats removed %d, water %.1f", #m:GetDescendants(), removed, waterY)
end

return F
