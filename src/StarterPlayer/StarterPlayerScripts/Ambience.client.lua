-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > Ambience
-- 들판의 작은 생명감 (내 화면에서만, 서버·다른 사람에게는 없다):
--   낮: 나비가 내 둘레를 팔랑이고, 가끔 새 떼가 하늘을 가로지르고, 꽃가루·민들레 씨가 떠다닌다.
--   밤: 반딧불이가 풀숲 높이에서 깜빡인다.
--   나무 곁: 잎이 떨어진다 (근처 나무 수만큼).
--   비가 오거나, 사막(x < -1500)·높은 산(고도 150 이상)·본거지 대전 안이면 나오지 않는다.
--   가벼운 그래픽(Device.lowFx)이면 수를 절반쯤으로 줄인다.

local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GameClock = require(ReplicatedStorage:WaitForChild("GameClock"))
local WorldMap = require(ReplicatedStorage:WaitForChild("WorldMap"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local LOW_FX = require(ReplicatedStorage:WaitForChild("Device")).lowFx

local player = Players.LocalPlayer
local DESERT_X = WorldMap.centralMinX or -1500
local SNOW_Y = 150
local rng = Random.new()

local BUTTERFLIES = LOW_FX and 2 or 5
local FLOCK_SIZE = LOW_FX and 4 or 7

local folder = Instance.new("Folder")
folder.Name = "Ambience"

local function localPart(size, color, material)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	return p
end

---------------------------------------------------------------------
-- 파티클 판: 내 발 높이에 보이지 않는 넓은 판 (반딧불이·꽃가루), 머리 위 판 (낙엽)
---------------------------------------------------------------------
local ground = localPart(Vector3.new(70, 6, 70), Color3.new(), nil)
ground.Name = "AmbienceGround"
ground.Transparency = 1
ground.Parent = folder
local canopy = localPart(Vector3.new(46, 2, 46), Color3.new(), nil)
canopy.Name = "AmbienceCanopy"
canopy.Transparency = 1
canopy.Parent = folder

local function emitter(parent, props)
	local e = Instance.new("ParticleEmitter")
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.Rate = 0
	e.LockedToPart = false
	for k, v in pairs(props) do
		e[k] = v
	end
	e.Parent = parent
	return e
end

-- 반딧불이: 노르스름한 작은 빛이 천천히 떠다니며 깜빡인다
local fireflies = emitter(ground, {
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(214, 255, 120)),
	LightEmission = 1,
	LightInfluence = 0,
	Brightness = 3,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.18), NumberSequenceKeypoint.new(0.5, 0.32), NumberSequenceKeypoint.new(1, 0.16) }),
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.15, 0.05),
		NumberSequenceKeypoint.new(0.3, 0.7),
		NumberSequenceKeypoint.new(0.45, 0.05),
		NumberSequenceKeypoint.new(0.7, 0.6),
		NumberSequenceKeypoint.new(0.85, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	}),
	Speed = NumberRange.new(0.4, 1.4),
	SpreadAngle = Vector2.new(180, 180),
	Lifetime = NumberRange.new(5, 8),
	Acceleration = Vector3.new(0, 0.15, 0),
	Drag = 0.4,
})

-- 꽃가루·민들레 씨: 하얀 솜털이 바람에 옆으로 흐른다
local pollen = emitter(ground, {
	Texture = "rbxasset://textures/particles/sparkles_main.dds",
	Color = ColorSequence.new(Color3.fromRGB(255, 252, 236)),
	LightEmission = 0.3,
	LightInfluence = 1,
	Size = NumberSequence.new(0.14),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.2, 0.35), NumberSequenceKeypoint.new(0.8, 0.45), NumberSequenceKeypoint.new(1, 1) }),
	Speed = NumberRange.new(0.5, 1.5),
	SpreadAngle = Vector2.new(180, 40),
	Lifetime = NumberRange.new(6, 10),
	Acceleration = Vector3.new(1.2, 0.1, 0.5),
	Drag = 0.3,
	RotSpeed = NumberRange.new(-40, 40),
})

-- 낙엽: 초록·누런 잎이 빙글빙글 돌며 비스듬히 떨어진다
local leaves = emitter(canopy, {
	Texture = "rbxasset://textures/particles/smoke_main.dds",
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(116, 150, 62)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(168, 156, 70)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 104, 50)),
	}),
	LightInfluence = 1,
	Size = NumberSequence.new(0.32),
	Squash = NumberSequence.new(0.7), -- 납작한 잎 모양
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.1, 0.1), NumberSequenceKeypoint.new(0.85, 0.15), NumberSequenceKeypoint.new(1, 1) }),
	EmissionDirection = Enum.NormalId.Bottom,
	Speed = NumberRange.new(1.5, 3),
	SpreadAngle = Vector2.new(25, 25),
	Lifetime = NumberRange.new(6, 9),
	Acceleration = Vector3.new(1.4, -0.6, 0.6),
	Drag = 0.5,
	Rotation = NumberRange.new(0, 360),
	RotSpeed = NumberRange.new(-200, 200),
})

---------------------------------------------------------------------
-- 나비: 몸통 + 날개 두 장, 내 둘레 땅 가까이에서 팔랑인다
---------------------------------------------------------------------
local BUTTERFLY_COLORS = {
	Color3.fromRGB(255, 214, 90), -- 노랑나비
	Color3.fromRGB(250, 250, 244), -- 흰나비
	Color3.fromRGB(240, 150, 70), -- 주황
	Color3.fromRGB(120, 170, 255), -- 푸른부전나비
	Color3.fromRGB(236, 130, 190), -- 분홍
}
local butterflies = {}
for i = 1, BUTTERFLIES do
	local col = BUTTERFLY_COLORS[(i - 1) % #BUTTERFLY_COLORS + 1]
	local b = { parts = {} }
	b.body = localPart(Vector3.new(0.06, 0.06, 0.3), Color3.fromRGB(40, 34, 28))
	b.wingL = localPart(Vector3.new(0.34, 0.03, 0.3), col)
	b.wingR = localPart(Vector3.new(0.34, 0.03, 0.3), col)
	for _, p in ipairs({ b.body, b.wingL, b.wingR }) do
		p.Name = "Butterfly"
		p.Parent = folder
	end
	b.phase = rng:NextNumber(0, 10)
	b.flap = rng:NextNumber(14, 20)
	table.insert(butterflies, b)
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
local function groundY(x, z, fromY)
	local hit = workspace:Raycast(Vector3.new(x, fromY + 30, z), Vector3.new(0, -90, 0), groundParams)
	if hit and hit.Material ~= Enum.Material.Water then
		return hit.Position.Y
	end
	return nil
end

local function placeButterfly(b, around)
	for _ = 1, 4 do
		local a = rng:NextNumber(0, math.pi * 2)
		local r = rng:NextNumber(8, 26)
		local x, z = around.X + math.cos(a) * r, around.Z + math.sin(a) * r
		local y = groundY(x, z, around.Y)
		if y then
			b.home = Vector3.new(x, y + rng:NextNumber(1.2, 2.6), z)
			b.pos = b.home
			b.target = b.home
			b.nextHop = 0
			return true
		end
	end
	b.home = nil
	return false
end

---------------------------------------------------------------------
-- 새 떼: 하늘 높이 V자로 날아 지나간다
---------------------------------------------------------------------
local flock = nil -- { birds = { {body, wingL, wingR, off} }, start, dir, t0, life }
local nextFlockAt = os.clock() + rng:NextNumber(15, 40)

local function spawnFlock(center)
	local dirA = rng:NextNumber(0, math.pi * 2)
	local dir = Vector3.new(math.cos(dirA), 0, math.sin(dirA))
	local side = Vector3.new(-dir.Z, 0, dir.X)
	local height = rng:NextNumber(55, 85)
	local start = center - dir * 140 + side * rng:NextNumber(-30, 30) + Vector3.new(0, height, 0)
	local f = { birds = {}, start = start, dir = dir, t0 = os.clock(), life = 280 / 28 }
	for i = 1, FLOCK_SIZE do
		local row = math.floor(i / 2)
		local sgn = (i % 2 == 0) and 1 or -1
		local off = -dir * (row * 4.5) + side * (row * 3.5 * sgn) + Vector3.new(0, rng:NextNumber(-1, 1), 0)
		local bird = {
			body = localPart(Vector3.new(0.35, 0.3, 1.1), Color3.fromRGB(46, 42, 40)),
			wingL = localPart(Vector3.new(1.3, 0.06, 0.5), Color3.fromRGB(56, 50, 46)),
			wingR = localPart(Vector3.new(1.3, 0.06, 0.5), Color3.fromRGB(56, 50, 46)),
			off = off,
			phase = rng:NextNumber(0, 6),
		}
		for _, p in ipairs({ bird.body, bird.wingL, bird.wingR }) do
			p.Name = "Bird"
			p.Parent = folder
		end
		table.insert(f.birds, bird)
	end
	return f
end

local function clearFlock()
	if flock then
		for _, b in ipairs(flock.birds) do
			b.body:Destroy()
			b.wingL:Destroy()
			b.wingR:Destroy()
		end
		flock = nil
	end
end

---------------------------------------------------------------------
-- 근처 나무 수 (2초마다): 낙엽 양을 정한다
---------------------------------------------------------------------
local treesNear = 0
local function countTrees(pos)
	local nature = workspace:FindFirstChild("Nature")
	local n = 0
	if nature then
		for _, m in ipairs(nature:GetChildren()) do
			if m.Name ~= "Bush" and m:IsA("Model") then
				local p = m.PrimaryPart and m.PrimaryPart.Position or m:GetPivot().Position
				if math.abs(p.X - pos.X) < 40 and math.abs(p.Z - pos.Z) < 40 then
					n += 1
				end
			end
		end
	end
	return n
end

---------------------------------------------------------------------
-- 매 프레임
---------------------------------------------------------------------
local treeAt = 0
local stateAt = 0
local hiddenWings = false
local day, dark, center = false, false, Vector3.zero
RunService.RenderStepped:Connect(function()
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	if folder.Parent ~= cam then
		folder.Parent = cam -- 카메라 아래: 레이캐스트·다른 스크립트가 보지 않는다
	end
	local now = os.clock()
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	center = root and root.Position or cam.CFrame.Position

	-- 날씨·밤낮·장소 판단과 파티클 세기는 1초에 4번 (매 프레임 할 필요가 없다)
	if now - stateAt > 0.25 then
		stateAt = now
		groundParams.FilterDescendantsInstances = { folder, char }
		local rain = workspace:GetAttribute("Rain") or GameClock.rain()
		local night = workspace:GetAttribute("Night") or 0
		local indoor = center.X > 3000 or player:GetAttribute("InHq") ~= nil
		local outdoorsOk = not indoor and center.X > DESERT_X and center.Y < SNOW_Y and rain < 0.3
		day = outdoorsOk and night < 0.35
		dark = outdoorsOk and night > 0.6
		local q = LOW_FX and 0.5 or 1
		fireflies.Rate = dark and 12 * q or 0
		pollen.Rate = (day and not WorldConfig.isInSafeZone(center)) and 5 * q or 0
		if now - treeAt > 2 then
			treeAt = now
			treesNear = countTrees(center)
		end
		leaves.Rate = (not indoor and center.X > DESERT_X and center.Y < SNOW_Y) and math.min(treesNear * 0.5, 8) * q or 0
	end
	-- 파티클 판은 나를 따라다닌다
	local feetY = center.Y - 2
	ground.CFrame = CFrame.new(center.X, feetY + 2.5, center.Z)
	canopy.CFrame = CFrame.new(center.X, feetY + 16, center.Z)

	local moveParts, moveCFrames = {}, {}

	-- 나비 (낮에만): 집 둘레에서 짧게 이리저리 날다가, 내가 멀어지면 내 근처로 다시 온다
	if day then
		for _, b in ipairs(butterflies) do
			if not b.home or (b.home - center).Magnitude > 45 then
				placeButterfly(b, center)
			end
			if b.home then
				if now > b.nextHop then
					b.nextHop = now + rng:NextNumber(0.8, 2.2)
					b.target = b.home + Vector3.new(rng:NextNumber(-4, 4), rng:NextNumber(-0.6, 1.2), rng:NextNumber(-4, 4))
				end
				local to = b.target - b.pos
				b.pos += to * 0.035
				local bob = math.sin(now * 3 + b.phase) * 0.15
				local yaw = math.atan2(-to.X, -to.Z)
				local cf = CFrame.new(b.pos + Vector3.new(0, bob, 0)) * CFrame.Angles(0, yaw, 0)
				local flap = math.sin(now * b.flap + b.phase) * 1.1
				table.insert(moveParts, b.body)
				table.insert(moveCFrames, cf)
				table.insert(moveParts, b.wingL)
				table.insert(moveCFrames, cf * CFrame.Angles(0, 0, flap) * CFrame.new(-0.17, 0, 0))
				table.insert(moveParts, b.wingR)
				table.insert(moveCFrames, cf * CFrame.Angles(0, 0, -flap) * CFrame.new(0.17, 0, 0))
			end
		end
		if hiddenWings then
			hiddenWings = false
			for _, b in ipairs(butterflies) do
				for _, p in ipairs({ b.body, b.wingL, b.wingR }) do
					p.Transparency = 0
				end
			end
		end
	elseif not hiddenWings then
		hiddenWings = true
		for _, b in ipairs(butterflies) do
			b.home = nil
			for _, p in ipairs({ b.body, b.wingL, b.wingR }) do
				p.Transparency = 1
			end
		end
	end

	-- 새 떼 (낮에만, 40~90초마다 한 번)
	if not flock and day and now > nextFlockAt then
		flock = spawnFlock(center)
		nextFlockAt = now + rng:NextNumber(40, 90)
	end
	if flock then
		local t = now - flock.t0
		if t > flock.life then
			clearFlock()
		else
			local lead = flock.start + flock.dir * (t * 28)
			local look = CFrame.lookAt(Vector3.zero, flock.dir)
			for _, b in ipairs(flock.birds) do
				local p = lead + b.off + Vector3.new(0, math.sin(t * 2 + b.phase) * 0.6, 0)
				local cf = CFrame.new(p) * look
				local flap = math.sin(t * 9 + b.phase) * 0.7
				table.insert(moveParts, b.body)
				table.insert(moveCFrames, cf)
				table.insert(moveParts, b.wingL)
				table.insert(moveCFrames, cf * CFrame.Angles(0, 0, flap) * CFrame.new(-0.75, 0, 0))
				table.insert(moveParts, b.wingR)
				table.insert(moveCFrames, cf * CFrame.Angles(0, 0, -flap) * CFrame.new(0.75, 0, 0))
			end
		end
	end

	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveCFrames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end)
