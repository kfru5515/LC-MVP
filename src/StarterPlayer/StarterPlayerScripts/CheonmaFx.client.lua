-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > CheonmaFx
-- 천마 강림 연출 (서버 ServerScriptService.CheonmaHall → Remotes.CheonmaEvent)
--   descend : 두 호법이 쓰러진 뒤 dur초 동안 — 대전 등불이 꺼져 가고, 옥좌의 봉인 구슬이 금 가며 붉은 번개가 내리치고,
--             바닥에 혈문(血紋)이 차오르다 하늘에서 핏빛 빛기둥이 떨어진다. 화면이 점점 크게 흔들린다.
--   arrive  : 천마가 나오는 순간 — 하얀 섬광, 퍼지는 충격파 고리 셋, 솟구치는 마기, 화면 가운데 「天魔降臨」
--   sealed / open : 결전장 문 봉인 / 열림 (전실 안에 있을 때만 소리)
-- 대전 밖(천마전에 없는 사람)에게는 아무것도 하지 않는다. 모든 파트는 내 화면에만 있다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local H = require(ReplicatedStorage:WaitForChild("CheonmaHall"))
local CameraFx = require(ReplicatedStorage:WaitForChild("CameraFx"))
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local lowFx = require(ReplicatedStorage:WaitForChild("Device")).lowFx

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("CheonmaEvent")

local RED = Color3.fromRGB(255, 30, 30)
local DRED = Color3.fromRGB(120, 0, 10)
local PURPLE = Color3.fromRGB(170, 40, 255)
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function here()
	local char = player.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return r and r.Position
end

local function inHall()
	local p = here()
	return p ~= nil and H.at(p)
end

local function tw(o, t, props, style, dir)
	local x = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local function part(size, cf, color, mat, shape, trans)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.Neon
	p.Transparency = trans or 0
	if shape then
		p.Shape = shape
	end
	p.Parent = workspace
	return p
end

-- 바닥에 누운 원판 (실린더를 눕힌다)
local function disc(center, radius, color, trans, y)
	return part(Vector3.new(0.2, radius * 2, radius * 2), CFrame.new(center + Vector3.new(0, y or 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)), color, Enum.Material.Neon, Enum.PartType.Cylinder, trans)
end

-- 대전 등불: 연출 동안 어둡게 했다가 되돌린다
local function hallLights()
	local list = {}
	local f = workspace:FindFirstChild("World")
	f = f and f:FindFirstChild("Dungeons")
	f = f and f:FindFirstChild(H.id)
	if f then
		for _, d in ipairs(f:GetDescendants()) do
			if d:IsA("PointLight") or d:IsA("SpotLight") then
				table.insert(list, d)
			end
		end
	end
	return list
end

local cc = Instance.new("ColorCorrectionEffect")
cc.Name = "CheonmaTint"
cc.Enabled = false
cc.Parent = Lighting

---------------------------------------------------------------- 화면 가운데 글씨
local gui = Instance.new("ScreenGui")
gui.Name = "CheonmaFx"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 30
gui.Parent = player:WaitForChild("PlayerGui")

local flash = Instance.new("Frame")
flash.Size = UDim2.fromScale(1, 1)
flash.BackgroundColor3 = Color3.new(1, 1, 1)
flash.BackgroundTransparency = 1
flash.BorderSizePixel = 0
flash.Parent = gui

-- 화면 가장자리가 붉게 물든다 (가운데는 투명한 그라데이션 테 네 개)
local vignette = Instance.new("Frame")
vignette.Size = UDim2.fromScale(1, 1)
vignette.BackgroundTransparency = 1
vignette.Parent = gui
local edges = {}
for i, spec in ipairs({ { UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0), 90 }, { UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0.7), -90 }, { UDim2.fromScale(0.25, 1), UDim2.fromScale(0, 0), 0 }, { UDim2.fromScale(0.25, 1), UDim2.fromScale(0.75, 0), 180 } }) do
	local e = Instance.new("Frame")
	e.Size, e.Position = spec[1], spec[2]
	e.BackgroundColor3 = DRED
	e.BorderSizePixel = 0
	e.BackgroundTransparency = 0
	e.Parent = vignette
	local g = Instance.new("UIGradient")
	g.Rotation = spec[3]
	g.Transparency = NumberSequence.new(0, 1)
	g.Parent = e
	edges[i] = e
end
-- 0 = 짙게, 1 = 없음
local function setVignette(t, goal)
	for _, e in ipairs(edges) do
		tw(e, t, { BackgroundTransparency = goal })
	end
end
for _, e in ipairs(edges) do
	e.BackgroundTransparency = 1
end

local title = Instance.new("TextLabel")
title.AnchorPoint = Vector2.new(0.5, 0.5)
title.Position = UDim2.fromScale(0.5, 0.4)
title.Size = UDim2.fromScale(0.7, 0.16)
title.BackgroundTransparency = 1
title.Font = Enum.Font.Antique
title.TextScaled = true
title.Text = "天魔降臨"
title.TextColor3 = Color3.fromRGB(255, 60, 50)
title.TextStrokeColor3 = Color3.fromRGB(20, 0, 0)
title.TextStrokeTransparency = 1
title.TextTransparency = 1
title.Parent = gui
local sub = title:Clone()
sub.Position = UDim2.fromScale(0.5, 0.52)
sub.Size = UDim2.fromScale(0.5, 0.05)
sub.Font = Enum.Font.GothamBold
sub.Text = "천마(天魔)가 강림했다"
sub.TextColor3 = Color3.fromRGB(255, 220, 200)
sub.Parent = gui

local function showTitle()
	title.Size = UDim2.fromScale(1.1, 0.24)
	title.TextTransparency, title.TextStrokeTransparency = 0, 0.2
	sub.TextTransparency, sub.TextStrokeTransparency = 1, 1
	tw(title, 0.5, { Size = UDim2.fromScale(0.7, 0.16) }, Enum.EasingStyle.Back)
	task.delay(0.4, function()
		tw(sub, 0.6, { TextTransparency = 0, TextStrokeTransparency = 0.4 })
	end)
	task.delay(3.4, function()
		tw(title, 1.2, { TextTransparency = 1, TextStrokeTransparency = 1 })
		tw(sub, 1.2, { TextTransparency = 1, TextStrokeTransparency = 1 })
	end)
end

---------------------------------------------------------------- 강림 연출
local busy = false
local function lightning(from, to, color)
	-- 꺾인 번개 한 줄기 (짧게 번쩍)
	local pts = { from }
	local n = 6
	for i = 1, n - 1 do
		local t = i / n
		local p = from:Lerp(to, t) + Vector3.new(math.random(-30, 30) / 10, 0, math.random(-30, 30) / 10) * (1 - math.abs(t - 0.5))
		table.insert(pts, p)
	end
	table.insert(pts, to)
	local segs = {}
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local s = part(Vector3.new(0.5, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), color, Enum.Material.Neon, nil, 0)
		table.insert(segs, s)
	end
	for _, s in ipairs(segs) do
		tw(s, 0.35, { Transparency = 1, Size = Vector3.new(0.1, 0.1, s.Size.Z) })
		Debris:AddItem(s, 0.4)
	end
end

local function descend(info)
	if busy or not inHall() then
		return
	end
	busy = true
	local pos, throne, dur = info.pos, info.throne or info.pos, info.dur or 6
	local lights = hallLights()
	local saved = {}
	for _, l in ipairs(lights) do
		saved[l] = l.Brightness
		tw(l, dur * 0.6, { Brightness = l.Brightness * 0.12 })
	end
	cc.Enabled = true
	cc.TintColor, cc.Saturation, cc.Contrast = Color3.new(1, 1, 1), 0, 0
	tw(cc, dur * 0.8, { TintColor = Color3.fromRGB(255, 170, 170), Saturation = -0.35, Contrast = 0.2 })
	setVignette(dur * 0.8, 0.35)
	Sfx.play2D("rumble", 0.7)

	-- 옥좌 위 봉인 구슬: 부풀어 오르며 금이 간다
	local orbPos = throne + Vector3.new(0, 16, 0)
	local orb = part(Vector3.new(4, 4, 4), CFrame.new(orbPos), Color3.fromRGB(30, 0, 8), Enum.Material.Neon, Enum.PartType.Ball, 0.1)
	local shell = part(Vector3.new(6, 6, 6), CFrame.new(orbPos), RED, Enum.Material.ForceField, Enum.PartType.Ball, 0.3)
	local ol = Instance.new("PointLight")
	ol.Color, ol.Range, ol.Brightness, ol.Shadows = RED, 40, 3, false
	ol.Parent = orb
	tw(orb, dur * 0.85, { Size = Vector3.new(11, 11, 11) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tw(shell, dur * 0.85, { Size = Vector3.new(15, 15, 15), Transparency = 0.05 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	-- 구슬에서 흘러내리는 검붉은 마기
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = SMOKE
	mist.Color = ColorSequence.new(Color3.fromRGB(150, 0, 20), Color3.fromRGB(20, 0, 6))
	mist.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
	mist.Size = NumberSequence.new(4, 12)
	mist.Lifetime = NumberRange.new(1.5, 2.5)
	mist.Rate = lowFx and 20 or 45
	mist.Speed = NumberRange.new(4, 10)
	mist.SpreadAngle = Vector2.new(180, 180)
	mist.LightEmission = 0.4
	mist.Parent = orb

	-- 바닥 혈문: 천마가 설 자리에 겹겹이 차오르는 붉은 원과 여덟 갈래 줄
	local rings = {}
	for i, r in ipairs({ 6, 13, 20 }) do
		local d = disc(pos, r, i == 2 and PURPLE or RED, 1, 0.12 + i * 0.03)
		table.insert(rings, d)
		task.delay(dur * 0.12 * i, function()
			tw(d, 0.8, { Transparency = 0.45 })
		end)
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local l = part(Vector3.new(0.6, 0.15, 18), CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -12), RED, Enum.Material.Neon, nil, 1)
		table.insert(rings, l)
		task.delay(dur * 0.35 + i * 0.08, function()
			tw(l, 0.4, { Transparency = 0.3 })
		end)
	end

	-- 붉은 번개: 천장에서 구슬로, 구슬에서 바닥으로 (갈수록 잦아지고 굵어진다)
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < dur - 0.6 do
			local k = (os.clock() - t0) / dur
			local top = orbPos + Vector3.new(math.random(-40, 40), 60, math.random(-40, 40))
			lightning(top, orbPos, k > 0.5 and RED or PURPLE)
			if math.random() < 0.6 then
				lightning(orbPos, pos + Vector3.new(math.random(-16, 16), 0.5, math.random(-16, 16)), RED)
			end
			CameraFx.shake(0.06 + k * 0.18)
			if math.random() < 0.35 then
				Sfx.play3D("whoosh", orbPos, 0.6 + k * 0.3, 0.6)
			end
			task.wait(0.55 - k * 0.38)
		end
	end)

	-- 마지막 순간: 하늘에서 핏빛 빛기둥이 내리꽂힌다
	task.delay(dur - 1, function()
		local pillar = part(Vector3.new(80, 2, 2), CFrame.new(pos + Vector3.new(0, 40, 0)) * CFrame.Angles(0, 0, math.rad(90)), RED, Enum.Material.Neon, Enum.PartType.Cylinder, 0.1)
		tw(pillar, 0.9, { Size = Vector3.new(80, 16, 16), Transparency = 0.35 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(pillar, 2.2)
		task.delay(1, function()
			tw(pillar, 0.9, { Size = Vector3.new(80, 0.5, 0.5), Transparency = 1 })
		end)
		Sfx.play2D("roar", 0.65)
		CameraFx.shake(0.3)
		tw(orb, 0.8, { Size = Vector3.new(0.5, 0.5, 0.5), CFrame = CFrame.new(pos + Vector3.new(0, 6, 0)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tw(shell, 0.8, { Size = Vector3.new(1, 1, 1), CFrame = CFrame.new(pos + Vector3.new(0, 6, 0)), Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(orb, 1)
		Debris:AddItem(shell, 1)
	end)

	task.delay(dur + 0.2, function()
		for _, r in ipairs(rings) do
			tw(r, 1.5, { Transparency = 1 })
			Debris:AddItem(r, 1.6)
		end
		task.delay(1.2, function()
			for l, b in pairs(saved) do
				if l.Parent then
					tw(l, 2, { Brightness = b })
				end
			end
		end)
		busy = false
	end)
end

local function arrive(info)
	if not inHall() then
		return
	end
	local pos = info.pos
	flash.BackgroundTransparency = 0.05
	tw(flash, 0.9, { BackgroundTransparency = 1 })
	CameraFx.shake(0.65)
	Sfx.play2D("boom", 0.8)
	task.delay(0.15, function()
		Sfx.play2D("death", 0.6)
	end)
	showTitle()
	-- 충격파 고리 셋 (바닥을 따라 퍼진다)
	for i = 1, 3 do
		task.delay((i - 1) * 0.18, function()
			local ring = part(Vector3.new(1.2, 6, 6), CFrame.new(pos + Vector3.new(0, 0.8, 0)) * CFrame.Angles(0, 0, math.rad(90)), i == 2 and PURPLE or RED, Enum.Material.Neon, Enum.PartType.Cylinder, 0.15)
			local inner = part(Vector3.new(1.4, 5, 5), ring.CFrame, Color3.fromRGB(10, 0, 4), Enum.Material.SmoothPlastic, Enum.PartType.Cylinder, 0)
			tw(ring, 1.1, { Size = Vector3.new(0.3, 130, 130), Transparency = 1 })
			tw(inner, 1.1, { Size = Vector3.new(0.5, 126, 126), Transparency = 1 })
			Debris:AddItem(ring, 1.2)
			Debris:AddItem(inner, 1.2)
		end)
	end
	-- 솟구치는 마기 기둥 + 불티
	local column = part(Vector3.new(30, 10, 10), CFrame.new(pos + Vector3.new(0, 15, 0)) * CFrame.Angles(0, 0, math.rad(90)), DRED, Enum.Material.Neon, Enum.PartType.Cylinder, 0.2)
	tw(column, 1.6, { Size = Vector3.new(70, 1, 1), Transparency = 1, CFrame = column.CFrame + Vector3.new(0, 20, 0) })
	Debris:AddItem(column, 1.7)
	local anchor = part(Vector3.new(1, 1, 1), CFrame.new(pos + Vector3.new(0, 2, 0)), RED, Enum.Material.Neon, nil, 1)
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = SPARK
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 120, 80), RED)
	sparks.Size = NumberSequence.new(1.4, 0)
	sparks.Lifetime = NumberRange.new(0.8, 1.6)
	sparks.Speed = NumberRange.new(30, 60)
	sparks.SpreadAngle = Vector2.new(70, 70)
	sparks.EmissionDirection = Enum.NormalId.Top
	sparks.Acceleration = Vector3.new(0, -30, 0)
	sparks.LightEmission = 1
	sparks.Rate = 0
	sparks.Parent = anchor
	sparks:Emit(lowFx and 60 or 160)
	Debris:AddItem(anchor, 2.5)
	-- 붉은 기운은 천천히 걷힌다
	setVignette(3, 0.65)
	tw(cc, 3, { TintColor = Color3.fromRGB(255, 225, 225), Saturation = -0.1, Contrast = 0.08 })
end

-- 천마전을 나가면 붉은 기운도 걷는다
task.spawn(function()
	while true do
		task.wait(1)
		if cc.Enabled and not inHall() and not busy then
			setVignette(1, 1)
			cc.Enabled = false
		end
	end
end)

remote.OnClientEvent:Connect(function(info)
	if type(info) ~= "table" then
		return
	end
	if info.stage == "descend" then
		descend(info)
	elseif info.stage == "arrive" then
		arrive(info)
	elseif info.stage == "sealed" or info.stage == "open" then
		if inHall() then
			Sfx.play2D(info.stage == "sealed" and "rumble" or "levelup", 0.8)
		end
	end
end)
