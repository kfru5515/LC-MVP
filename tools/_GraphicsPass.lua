--!strict
-- _GraphicsPass: 낙양성·문파 본거지·필드의 조명/색감/재질/장식을 한 번에 다듬는 Studio 편집 모드 도구.
-- 사용법 (명령 창): require(game.ServerStorage._GraphicsPass).run()
-- 여러 번 실행해도 결과가 같도록(idempotent) 작성됨. Decor 모델은 매번 새로 만든다.
-- Lighting.Technology(Future 권장)는 스크립트 권한으로 바꿀 수 없으니 Lighting 속성 창에서 직접 설정.

local ChangeHistoryService = game:GetService("ChangeHistoryService")
local InsertService = game:GetService("InsertService")
local Lighting = game:GetService("Lighting")

local GraphicsPass = {}

-- 채도를 낮춘 칠기 빨강 + 청회색 기와 + 초록 두공(斗拱) + 황금 정전 지붕
local P = {
	lacquer = Color3.fromRGB(142, 36, 28),
	lacquerDark = Color3.fromRGB(98, 26, 22),
	tile = Color3.fromRGB(58, 62, 70),
	tileEdge = Color3.fromRGB(44, 47, 54),
	ridge = Color3.fromRGB(30, 32, 36),
	gold = Color3.fromRGB(198, 150, 58),
	goldDark = Color3.fromRGB(150, 108, 40),
	bracket = Color3.fromRGB(40, 88, 80),
	lattice = Color3.fromRGB(78, 34, 26),
	plaster = Color3.fromRGB(232, 224, 206),
	stone = Color3.fromRGB(150, 144, 132),
	stoneDark = Color3.fromRGB(104, 100, 94),
	brick = Color3.fromRGB(118, 112, 104),
	paving = Color3.fromRGB(162, 152, 136),
	metalGold = Color3.fromRGB(212, 168, 72),
	lantern = Color3.fromRGB(214, 64, 34),
	lanternWood = Color3.fromRGB(64, 40, 28),
}

local NATURE_TINT = {
	Tree = Color3.fromRGB(236, 236, 222),
	Pine = Color3.fromRGB(220, 228, 214),
	Bush = Color3.fromRGB(230, 236, 214),
	Rock = Color3.fromRGB(214, 208, 198),
}

local PETAL_DECAL_ID = 243344624 -- Creator Store "Sakura Petal" (무료 데칼)

local function eachPart(root: Instance, fn: (BasePart) -> ())
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			fn(d)
		end
	end
end

local function isRed(p: BasePart): boolean
	return p.BrickColor.Name == "Bright red" or p.Color == P.lacquer
end

function GraphicsPass.lighting()
	-- 늦은 오후의 따뜻한 무협 분위기
	Lighting.ClockTime = 16.2
	Lighting.GeographicLatitude = 35
	Lighting.Brightness = 2.6
	Lighting.Ambient = Color3.fromRGB(70, 62, 58)
	Lighting.OutdoorAmbient = Color3.fromRGB(128, 116, 104)
	Lighting.ExposureCompensation = 0.05
	Lighting.EnvironmentDiffuseScale = 0.8
	Lighting.EnvironmentSpecularScale = 0.85 -- 청동·물·기와가 하늘을 조금 더 비추게
	Lighting.ShadowSoftness = 0.18

	local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Lighting)
	atmo.Density = 0.3
	atmo.Offset = 0.12
	atmo.Color = Color3.fromRGB(222, 208, 190)
	atmo.Decay = Color3.fromRGB(132, 124, 140)
	atmo.Glare = 0.6
	atmo.Haze = 1.35 -- 지도 밖 먼 산맥이 공기 속으로 겹겹이 옅어지게

	local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect", Lighting)
	bloom.Intensity = 0.6
	bloom.Size = 30
	bloom.Threshold = 1.15

	local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect", Lighting)
	cc.Brightness = 0.01
	cc.Contrast = 0.14
	cc.Saturation = 0.1
	cc.TintColor = Color3.fromRGB(255, 244, 228)

	local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect", Lighting)
	rays.Intensity = 0.09
	rays.Spread = 0.7

	local dof = Lighting:FindFirstChildOfClass("DepthOfFieldEffect")
	if dof then
		dof.Enabled = false -- 모바일 부담 + 전투 시 시야 흐림 방지
	end
end

-- 지형 색: 풀은 조금 더 생기 있게, 흙은 밝고 덜 얼룩지게
function GraphicsPass.terrain()
	local T = workspace.Terrain
	local c = Color3.fromRGB
	T:SetMaterialColor(Enum.Material.Grass, c(112, 140, 72))
	T:SetMaterialColor(Enum.Material.LeafyGrass, c(80, 112, 58))
	T:SetMaterialColor(Enum.Material.Ground, c(142, 126, 96))
	T:SetMaterialColor(Enum.Material.Mud, c(118, 102, 80))
	T:SetMaterialColor(Enum.Material.Rock, c(124, 120, 114))
	T:SetMaterialColor(Enum.Material.Slate, c(92, 94, 100))
	T:SetMaterialColor(Enum.Material.Pavement, c(150, 144, 130))
	T:SetMaterialColor(Enum.Material.Snow, c(236, 240, 246))
	T:SetMaterialColor(Enum.Material.Sandstone, c(176, 150, 112))
	-- 시작 지점 받침은 보이지 않게 (광장 바닥과 높이 맞춤)
	local spawn = workspace:FindFirstChild("SpawnLocation")
	if spawn then
		spawn.Transparency = 1
		spawn.Position = Vector3.new(spawn.Position.X, -0.04, spawn.Position.Z)
		for _, d in spawn:GetChildren() do
			if d:IsA("Decal") then
				d.Transparency = 1
			end
		end
	end
end

function GraphicsPass.castle(castle: Model)
	local palace = castle:FindFirstChild("Palace")
	local n = 0
	eachPart(castle, function(p)
		local name = p.Name
		local inPalace = palace ~= nil and p:IsDescendantOf(palace)
		if name == "Column" or name == "Beam" or name == "GatePost" or name == "BridgeRail"
			or name == "YardGatePost" or name == "YardGateBeam" then
			p.Color = P.lacquer
		elseif name == "Door" or name == "GateDoor" or name == "GateBeam" then
			p.Color = P.lacquerDark
		elseif name == "Body" then
			p.Material = Enum.Material.Plaster
			p.Color = if isRed(p) then P.lacquer else P.plaster
		elseif name == "GableEnd" then
			p.Color = P.plaster
		elseif name == "Roof" or name == "Eave" then
			-- 기와 재질(ClayRoofTiles): 판판한 슬레이트보다 기와 골이 보인다 (2027-01-02)
			if inPalace then
				p.Material = Enum.Material.ClayRoofTiles
				p.Color = if name == "Roof" then P.gold else P.goldDark
			elseif p.Material == Enum.Material.Slate or p.Material == Enum.Material.ClayRoofTiles then
				p.Material = Enum.Material.ClayRoofTiles
				p.Color = if name == "Roof" then P.tile else P.tileEdge
			end
		elseif name == "Ridge" or name == "RidgeEnd" then
			p.Color = if inPalace then P.bracket else P.ridge
		elseif name == "Eaves" then
			p.Color = P.bracket
		elseif name == "Lattice" or name == "UpperLattice" then
			p.Color = P.lattice
		elseif name == "Merlon" or name == "Wall" or name == "Parapet" or name == "Bastion" or name == "Lintel" then
			p.Material = Enum.Material.Brick
			p.Color = P.brick
		elseif name == "WallBase" or name == "BastionBase" or name == "TerraceFoot" or name == "TerraceEdge" or name == "Curb" then
			p.Material = Enum.Material.Cobblestone
			p.Color = P.stoneDark
		elseif name == "WallTop" or name == "Base" or name == "Plinth" or name == "Step" or name == "Terrace"
			or name == "Rail" or name == "RailPost" or name == "StairRail" or name == "PondRim" then
			p.Color = P.stone
		elseif name == "Road" or name == "AvenueS" or name == "PathN" or name == "PathBack" then
			p.Material = Enum.Material.Cobblestone
			p.Color = P.paving
		elseif name == "Plaza" or name == "GateApron" or name == "GateFloor" then
			p.Material = Enum.Material.Pavement
			p.Color = P.paving
		elseif name == "Finial" or name == "FinialBall" or name == "Censer" then
			p.Color = P.metalGold
		elseif name == "body_geom" then
			p.Color = Color3.fromRGB(232, 232, 222) -- 텍스처 메시는 회색 틴트가 칙칙하게 만듦
		elseif name == "Goods" then
			p.Material = Enum.Material.Fabric
		elseif name == "LilyPad" then
			p.Material = Enum.Material.LeafyGrass
			p.Color = Color3.fromRGB(70, 120, 60)
		elseif name == "Earth" then
			p.Material = Enum.Material.Ground
			p.Color = Color3.fromRGB(110, 92, 68)
		else
			return
		end
		n += 1
	end)
	return n
end

function GraphicsPass.villages(villages: Instance, bridges: Instance?)
	local n = 0
	eachPart(villages, function(p)
		local name = p.Name
		if name == "Hall" then
			p.Material = Enum.Material.Plaster
			local h, s, v = p.Color:ToHSV()
			-- 문파 색은 유지하되 채도·밝기를 눌러 형광 느낌 제거 (재실행해도 과하게 어두워지지 않게 하한)
			p.Color = Color3.fromHSV(h, math.max(s * 0.7, 0.2), math.clamp(v * 0.85, 0.35, 0.9))
		elseif name == "GatePillar" or name == "HallPillar" or name == "Lintel" then
			if not isRed(p) then return end
			p.Color = P.lacquer
		elseif name == "Roof" then
			p.Color = P.tile
			if p.Material == Enum.Material.Slate then
				p.Material = Enum.Material.ClayRoofTiles
			end
		elseif name == "Ridge" or name == "WallCap" then
			p.Color = P.tileEdge
		elseif name == "Wall" or name == "SideHall" then
			if p.BrickColor.Name ~= "Wheat" and p.Color ~= P.plaster then return end
			p.Color = P.plaster
		elseif name == "Floor" or name == "HallBase" then
			p.Material = Enum.Material.Pavement
			p.Color = P.stone
		else
			return
		end
		n += 1
	end)
	if bridges then
		eachPart(bridges, function(p)
			if isRed(p) then
				p.Color = P.lacquer
				n += 1
			end
		end)
	end
	return n
end

function GraphicsPass.nature(nature: Instance)
	local n = 0
	for i, m in nature:GetChildren() do
		local tint = NATURE_TINT[m.Name]
		if tint then
			eachPart(m, function(p)
				p.Color = tint
				n += 1
			end)
		end
		if i % 200 == 0 then
			task.wait()
		end
	end
	return n
end

local function newPart(props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	for k, v in props do
		(p :: any)[k] = v
	end
	return p
end

local function addLight(p: BasePart, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Color = Color3.fromRGB(255, 150, 80)
	l.Range = range
	l.Brightness = brightness
	l.Shadows = false -- 그림자 있는 점광원은 모바일에서 비쌈
	l.Parent = p
end

local function lanternPost(parent: Instance, pos: Vector3, faceDir: Vector3)
	local m = Instance.new("Model")
	m.Name = "LanternPost"
	local post = newPart({ Name = "Post", Size = Vector3.new(0.6, 9, 0.6), Material = Enum.Material.Wood,
		Color = P.lanternWood, CanCollide = true, CastShadow = true })
	post.CFrame = CFrame.new(pos + Vector3.new(0, 4.5, 0))
	post.Parent = m

	local top = pos + Vector3.new(0, 8.6, 0)
	local arm = newPart({ Name = "Arm", Size = Vector3.new(0.35, 0.35, 2.4), Material = Enum.Material.Wood, Color = P.lanternWood })
	arm.CFrame = CFrame.lookAt(top, top + faceDir) * CFrame.new(0, 0, -1.1)
	arm.Parent = m

	local tip = top + faceDir.Unit * 2
	local rope = newPart({ Name = "Rope", Size = Vector3.new(0.08, 0.6, 0.08), Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(30, 24, 20) })
	rope.CFrame = CFrame.new(tip - Vector3.new(0, 0.3, 0))
	rope.Parent = m

	local body = newPart({ Name = "Lantern", Shape = Enum.PartType.Cylinder, Size = Vector3.new(1.6, 1.3, 1.3),
		Material = Enum.Material.Neon, Color = P.lantern, Transparency = 0.05 })
	body.CFrame = CFrame.new(tip - Vector3.new(0, 1.4, 0)) * CFrame.Angles(0, 0, math.rad(90))
	body.Parent = m

	for _, y in { 0.55, 2.25 } do
		local cap = newPart({ Name = "Cap", Size = Vector3.new(1, 0.2, 1), Material = Enum.Material.Wood,
			Color = Color3.fromRGB(40, 26, 20) })
		cap.CFrame = CFrame.new(tip - Vector3.new(0, y, 0))
		cap.Parent = m
	end

	local tassel = newPart({ Name = "Tassel", Size = Vector3.new(0.12, 0.8, 0.12), Material = Enum.Material.Fabric,
		Color = Color3.fromRGB(230, 180, 60) })
	tassel.CFrame = CFrame.new(tip - Vector3.new(0, 2.75, 0))
	tassel.Parent = m

	addLight(body, 12, 1.4)
	m.Parent = parent
end

local function petalTexture(): string
	local ok, model = pcall(function()
		return InsertService:LoadAsset(PETAL_DECAL_ID)
	end)
	if ok and model then
		local decal = model:FindFirstChildWhichIsA("Decal", true)
		local tex = decal and decal.Texture
		model:Destroy()
		if tex then
			return tex
		end
	end
	return "rbxasset://textures/particles/sparkles_main.dds"
end

function GraphicsPass.decor(castle: Model)
	local old = castle:FindFirstChild("Decor")
	if old then
		old:Destroy()
	end
	local decor = Instance.new("Model")
	decor.Name = "Decor"

	-- 남쪽 대로 양옆
	for _, z in { 50, 64, 78 } do
		lanternPost(decor, Vector3.new(-10.5, 0.45, z), Vector3.new(1, 0, 0))
		lanternPost(decor, Vector3.new(10.5, 0.45, z), Vector3.new(-1, 0, 0))
	end
	-- 동·서 상점가 길
	for _, x in { 68, 86 } do
		for _, s in { 1, -1 } do
			lanternPost(decor, Vector3.new(x * s, 0.45, 8.5), Vector3.new(0, 0, -1))
			lanternPost(decor, Vector3.new(x * s, 0.45, -8.5), Vector3.new(0, 0, 1))
		end
	end
	-- 광장 네 귀퉁이
	for _, c in { Vector3.new(-56, 0.45, 40), Vector3.new(56, 0.45, 40), Vector3.new(-56, 0.45, -40), Vector3.new(56, 0.45, -40) } do
		lanternPost(decor, c, Vector3.new(-c.X, 0, -c.Z).Unit)
	end

	-- 기존 등롱·석등에 불 켜기
	local lit = 0
	eachPart(castle, function(p)
		if (p.Name == "Lantern" or p.Name == "SL_Light") and not p:FindFirstChildOfClass("PointLight") then
			if p.Name == "Lantern" then
				p.Material = Enum.Material.Neon
				p.Color = P.lantern
			else
				p.Color = Color3.fromRGB(255, 196, 120)
			end
			addLight(p, 11, 1.2)
			lit += 1
		end
	end)

	-- 성 안에 흩날리는 매화 꽃잎 (이미터 1개, 낮은 Rate)
	local emitterPart = newPart({ Name = "PetalEmitter", Size = Vector3.new(150, 1, 150), Transparency = 1,
		CanQuery = false, CanTouch = false })
	emitterPart.CFrame = CFrame.new(0, 38, 0)
	emitterPart.Parent = decor
	local pe = Instance.new("ParticleEmitter")
	pe.Name = "Petals"
	pe.Texture = petalTexture()
	pe.Color = ColorSequence.new(Color3.fromRGB(255, 235, 240))
	pe.LightEmission = 0.1
	pe.LightInfluence = 1
	pe.Size = NumberSequence.new(0.45)
	pe.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.1, 0.15),
		NumberSequenceKeypoint.new(0.85, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	pe.Lifetime = NumberRange.new(9, 13)
	pe.Rate = 14
	pe.Speed = NumberRange.new(1, 2)
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Acceleration = Vector3.new(1.2, -1.6, 0.6)
	pe.Drag = 0.4
	pe.Rotation = NumberRange.new(0, 360)
	pe.RotSpeed = NumberRange.new(-90, 90)
	pe.SpreadAngle = Vector2.new(25, 25)
	pe.Parent = emitterPart

	decor.Parent = castle
	return #decor:GetChildren(), lit
end

function GraphicsPass.run()
	local world = workspace:WaitForChild("World")
	local castle = world:WaitForChild("낙양성") :: Model
	local rec = ChangeHistoryService:TryBeginRecording("LC GraphicsPass")
	GraphicsPass.lighting()
	GraphicsPass.terrain()
	local c = GraphicsPass.castle(castle)
	local v = GraphicsPass.villages(world:WaitForChild("Villages"), world:FindFirstChild("Bridges"))
	local n = GraphicsPass.nature(workspace:WaitForChild("Nature"))
	local posts, lit = GraphicsPass.decor(castle)
	if rec then
		ChangeHistoryService:FinishRecording(rec, Enum.FinishRecordingOperation.Commit)
	end
	print(("[GraphicsPass] castle %d, villages %d, nature %d, decor %d, lanterns lit %d"):format(c, v, n, posts, lit))
end

return GraphicsPass
