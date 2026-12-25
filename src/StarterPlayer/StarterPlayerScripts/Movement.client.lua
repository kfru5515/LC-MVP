-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > Movement
-- 경공(輕功): 질주 · 보법(대시) · 이단 점프 + 기력(氣) 바
--   PC     : 왼쪽 Shift 누르고 있기 = 질주 / Q = 보법 / 공중에서 Space 한 번 더 = 이단 점프
--   모바일 : 오른쪽의 "疾"(질주 켜기/끄기) · "閃"(보법) 버튼 / 공중에서 점프 버튼 한 번 더 = 이단 점프
-- 기력은 서버가 관리한다 (Player 속성 "Stamina"). 질주 속도도 서버가 WalkSpeed로 정한다.
-- 보법·이단 점프는 반응이 빨라야 해서 내 화면에서 바로 움직이고, 서버에는 기력 소모만 알린다.
-- 질주 중인 다른 플레이어(캐릭터 속성 "Sprinting")에게도 잔상 꼬리를 그려 준다.
-- 박진감 연출 (CameraFx): 질주하며 방향을 틀면 화면이 기울고, 화면 가장자리에 속도선이 흐른다.
--   보법 = 시야 확 넓힘 + 짧은 흔들림 + 속도선 폭발 / 높은 곳에서 착지 = 충격파·흔들림 / 맞으면 붉은 테두리 + 흔들림

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("Movement")
local CameraFx = require(ReplicatedStorage:WaitForChild("CameraFx"))
local dashBurst = 0 -- 보법 직후 속도선 세기 (1에서 줄어든다)
local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

local DASH_COST = 22
local DASH_COOLDOWN = 0.85
local DASH_SPEED = 95 -- 스터드/초
local DASH_TIME = 0.17
local DJUMP_COST = 16
local DJUMP_POWER = 56
local FOV_BASE, FOV_SPRINT = 70, 80

local GOLD = Color3.fromRGB(240, 198, 112)
local WIND = Color3.fromRGB(226, 236, 240)

local function stamina()
	return player:GetAttribute("Stamina") or 100
end

local function getHum()
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if hum and root and hum.Health > 0 then
		return hum, root, char
	end
end

local function canAct(hum)
	-- 공격 모션 중(서버가 WalkSpeed 0으로 묶음)에는 쓸 수 없다 (말 위에서는 쓸 수 있다)
	return hum.WalkSpeed > 0 and hum.PlatformStand == false and hum.Sit == false
end

---------------------------------------------------------------------
-- 연출 도구
---------------------------------------------------------------------
local fxFolder = Instance.new("Folder")
fxFolder.Name = "MovementFx"
fxFolder.Parent = workspace

-- 바닥에 퍼지는 바람 고리
local function ring(pos, color, size, life)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Shape = Enum.PartType.Cylinder
	p.Material = Enum.Material.Neon
	p.Color = color
	p.Transparency = 0.35
	p.Size = Vector3.new(0.15, 1, 1)
	p.CFrame = CFrame.new(pos) * CFrame.Angles(0, 0, math.rad(90))
	p.Parent = fxFolder
	TweenService:Create(p, TweenInfo.new(life, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, size, size),
		Transparency = 1,
	}):Play()
	Debris:AddItem(p, life + 0.05)
end

-- 흙먼지 한 번
local function dustPuff(pos, n)
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(196, 178, 150))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 2.6) })
	e.Lifetime = NumberRange.new(0.4, 0.7)
	e.Speed = NumberRange.new(3, 7)
	e.SpreadAngle = Vector2.new(70, 20)
	e.EmissionDirection = Enum.NormalId.Top
	e.Drag = 4
	e.Rate = 0
	e.LightInfluence = 1
	e.Parent = a
	e:Emit(n or 8)
	Debris:AddItem(a, 1)
end

-- 잔상: 캐릭터 겉모습을 반투명하게 복제해 그 자리에 남기고 사라지게 한다
local function afterimage(char, color)
	local g = Instance.new("Model")
	g.Name = "Afterimage"
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("BasePart") and d.Name ~= "HumanoidRootPart" and d.Transparency < 0.9 then
			local ok, c = pcall(function()
				return d:Clone()
			end)
			if ok and c then
				-- 모양(SpecialMesh)만 남기고 용접·얼굴·소리 등은 버린다
				for _, ch in ipairs(c:GetChildren()) do
					if not ch:IsA("SpecialMesh") then
						ch:Destroy()
					end
				end
				c.Anchored, c.CanCollide, c.CanQuery, c.CanTouch, c.CastShadow = true, false, false, false, false
				c.Massless = true
				c.CFrame = d.CFrame
				c.Color = color
				c.Material = Enum.Material.Neon
				c.Transparency = 0.55
				if c:IsA("MeshPart") then
					c.TextureID = ""
				end
				c.Parent = g
				TweenService:Create(c, TweenInfo.new(0.3), { Transparency = 1 }):Play()
			end
		end
	end
	g.Parent = fxFolder
	Debris:AddItem(g, 0.35)
end

---------------------------------------------------------------------
-- 질주
---------------------------------------------------------------------
local sprintWanted = false
local function setSprint(on)
	if on and stamina() < 6 then
		on = false
	end
	if on == sprintWanted then
		return
	end
	sprintWanted = on
	remote:FireServer("sprint", on)
end

-- 기력이 바닥나면 서버가 질주를 끈다. 다시 켜려면 Shift를 떼었다 누른다.
player:GetAttributeChangedSignal("Stamina"):Connect(function()
	if sprintWanted and stamina() <= 0 then
		sprintWanted = false
	end
end)

ContextActionService:BindActionAtPriority("LC_Sprint", function(_, state)
	if state == Enum.UserInputState.Begin then
		setSprint(true)
	elseif state == Enum.UserInputState.End or state == Enum.UserInputState.Cancel then
		setSprint(false)
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.LeftShift)

---------------------------------------------------------------------
-- 보법 (대시)
---------------------------------------------------------------------
local dashReadyAt = 0
local MAX_RISE = 4 -- 보법 중·직후 위로 솟는 속도 상한 (비탈에 부딪혀 하늘로 튀지 않게)
local STEEP = 0.6 -- 이보다 가파른 면(법선 Y)이 앞에 있으면 거기서 멈춘다
local MAX_CLIMB = 30 -- 보법으로 비탈을 오르는 최대 상승 속도 (스터드/초)
local STEP_UP = 2.6 -- 보법 중 발목에 걸린 턱이 이보다 낮으면 몸을 들어 넘는다
local dashRay = RaycastParams.new()
dashRay.FilterType = Enum.RaycastFilterType.Exclude
dashRay.IgnoreWater = true

-- 발밑 지면 법선 (없으면 nil = 공중)
local function groundNormal(root, hum, char)
	dashRay.FilterDescendantsInstances = { char }
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -(hum.HipHeight + root.Size.Y / 2 + 2.5), 0), dashRay)
	return hit and hit.Normal
end

local function dash()
	local hum, root, char = getHum()
	if not hum or not canAct(hum) then
		return
	end
	local now = os.clock()
	if now < dashReadyAt or stamina() < DASH_COST then
		return
	end
	dashReadyAt = now + DASH_COOLDOWN
	remote:FireServer("dash")

	local dir = hum.MoveDirection
	if dir.Magnitude < 0.1 then
		dir = root.CFrame.LookVector
	end
	dir = Vector3.new(dir.X, 0, dir.Z).Unit

	-- 수평 속도만 묶는다 (중력은 그대로)
	local att = Instance.new("Attachment")
	att.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = att
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.VelocityConstraintMode = Enum.VelocityConstraintMode.Plane
	lv.PrimaryTangentAxis = Vector3.new(1, 0, 0)
	lv.SecondaryTangentAxis = Vector3.new(0, 0, 1)
	lv.PlaneVelocity = Vector2.new(dir.X * DASH_SPEED, dir.Z * DASH_SPEED)
	lv.MaxForce = 1e6
	lv.Parent = root
	-- 보법 동안 몸을 곧게 세운다 (빠른 속도로 모서리에 부딪혀 기울어지지 않게)
	local upright = Instance.new("AlignOrientation")
	upright.Mode = Enum.OrientationAlignmentMode.OneAttachment
	upright.Attachment0 = att
	upright.CFrame = CFrame.lookAt(Vector3.zero, dir)
	upright.MaxTorque = 1e6
	upright.Responsiveness = 60
	upright.Parent = root
	root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)

	-- 비탈 보정 (물리 계산 직전마다): 오르막에서는 지면을 따라 오를 만큼만 위로 움직이고(최대 MAX_CLIMB),
	-- 가파를수록 수평 속도를 줄여 그 안에 맞춘다. 공중이거나 비탈 끝을 넘으면 위로 솟는 속도를 MAX_RISE로 자른다.
	-- (예전에는 높은 수평 속도가 비탈에 부딪히며 위로 튕겨 캐릭터가 하늘로 날아갔다)
	-- 바로 앞이 오를 수 없는 벽·급경사면 거기서 멈춘다.
	local ended = false
	local function clampRise()
		local v = root.AssemblyLinearVelocity
		local cap = MAX_RISE
		local speed = DASH_SPEED
		local n = groundNormal(root, hum, char)
		if n and n.Y > STEEP then
			local along = dir - n * dir:Dot(n)
			if along.Magnitude > 0.01 then
				along = along.Unit
				local flatLen = math.max(0.2, Vector3.new(along.X, 0, along.Z).Magnitude)
				local slope = along.Y / flatLen -- 수평 1스터드당 오르는 높이
				if slope > 0 then
					speed = math.min(DASH_SPEED, MAX_CLIMB / slope)
					cap = speed * slope + MAX_RISE
				end
			end
		end
		dashRay.FilterDescendantsInstances = { char }
		local ahead = workspace:Raycast(root.Position - Vector3.new(0, hum.HipHeight * 0.6, 0), dir * 3.5, dashRay)
		if ahead and ahead.Normal.Y < STEEP then
			speed = 0
		else
			-- 발목 높이에만 걸리는 낮은 턱(계단 한 칸·돌부리): 멈추지 않고 그 높이만큼 몸을 들어 넘어간다
			local footY = root.Position.Y - (hum.HipHeight + root.Size.Y / 2) + 0.35
			local low = workspace:Raycast(Vector3.new(root.Position.X, footY, root.Position.Z), dir * 4, dashRay)
			if low and low.Normal.Y < STEEP then
				local top = workspace:Raycast(low.Position + dir * 0.6 + Vector3.new(0, STEP_UP + 0.5, 0), Vector3.new(0, -(STEP_UP + 1), 0), dashRay)
				local rise = top and (top.Position.Y - (footY - 0.35)) or nil
				if rise and rise > 0 and rise <= STEP_UP then
					root.CFrame = root.CFrame + Vector3.new(0, rise + 0.1, 0)
				else
					speed = 0
				end
			end
		end
		lv.PlaneVelocity = Vector2.new(dir.X * speed, dir.Z * speed)
		if v.Y > cap then
			root.AssemblyLinearVelocity = Vector3.new(v.X, cap, v.Z)
		end
	end
	local pre = RunService.PreSimulation:Connect(function()
		if not ended and root.Parent then
			clampRise()
		end
	end)
	local post = RunService.PostSimulation:Connect(function()
		if not ended and root.Parent then
			local v = root.AssemblyLinearVelocity
			if v.Y > MAX_CLIMB + MAX_RISE then
				root.AssemblyLinearVelocity = Vector3.new(v.X, MAX_CLIMB + MAX_RISE, v.Z)
			end
		end
	end)
	clampRise()

	local feet = root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2 - 0.2, 0)
	ring(feet, WIND, 9, 0.3)
	dustPuff(feet, 10)
	afterimage(char, GOLD)
	task.delay(DASH_TIME * 0.5, function()
		if char.Parent then
			afterimage(char, GOLD)
		end
	end)
	task.delay(DASH_TIME, function()
		ended = true
		pre:Disconnect()
		post:Disconnect()
		upright:Destroy()
		lv:Destroy()
		att:Destroy()
		if char.Parent then
			afterimage(char, WIND)
			-- 끝나고 미끄러지거나 비탈 끝에서 튀어 오르지 않게 수평·상승 속도를 줄인다
			local v = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(v.X * 0.3, math.min(v.Y, MAX_RISE), v.Z * 0.3)
		end
	end)
	-- 화면 순간 확대 + 짧은 흔들림 + 속도선
	local cam = workspace.CurrentCamera
	if cam then
		local base = cam.FieldOfView
		cam.FieldOfView = base + 12
	end
	CameraFx.shake(0.18)
	dashBurst = 1
end

ContextActionService:BindActionAtPriority("LC_Dash", function(_, state)
	if state == Enum.UserInputState.Begin then
		dash()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 50, Enum.KeyCode.Q)

---------------------------------------------------------------------
-- 이단 점프 (공중에서 한 번 더)
---------------------------------------------------------------------
local airborneSince = nil
local doubleUsed = false
local hurtFlash -- 아래 UI에서 만든다 (맞으면 붉은 테두리)
local function hookCharacter(char)
	local hum = char:WaitForChild("Humanoid")
	-- 걸려 넘어지기·래그돌 상태를 끈다: 보법·질주로 계단 모서리나 낮은 장식에 발이 걸리면
	-- 캐릭터가 옆으로 쓰러져 한참 못 일어나던 문제 (천마신교 총단 계단·마교 가는 길 소품)
	hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
	doubleUsed = false
	airborneSince = nil
	-- 맞으면: 잃은 체력 비율만큼 흔들리고 화면 가장자리가 붉게 번쩍인다
	local lastHp = hum.Health
	hum.HealthChanged:Connect(function(h)
		local lost = lastHp - h
		lastHp = h
		if lost > 0 and hum.MaxHealth > 0 then
			local ratio = lost / hum.MaxHealth
			if ratio >= 0.02 then
				CameraFx.shake(math.min(0.55, 0.12 + ratio * 2.2))
				if hurtFlash then
					hurtFlash(math.min(1, 0.35 + ratio * 4))
				end
			end
		end
	end)
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Freefall then
			airborneSince = airborneSince or os.clock()
		elseif new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running or new == Enum.HumanoidStateType.RunningNoPhysics then
			local air = airborneSince and os.clock() - airborneSince or 0
			if air > 0.35 then
				local root = char:FindFirstChild("HumanoidRootPart")
				if root then
					local feet = root.Position - Vector3.new(0, hum.HipHeight + root.Size.Y / 2 - 0.2, 0)
					dustPuff(feet, air > 0.9 and 16 or 6)
					if air > 0.7 then
						-- 높은 곳에서 떨어지면 쿵: 충격파 고리 + 흔들림
						ring(feet, WIND, air > 1.2 and 16 or 10, 0.4)
						CameraFx.shake(math.min(0.5, 0.15 + (air - 0.7) * 0.4))
					end
				end
			end
			airborneSince = nil
			doubleUsed = false
		end
	end)
end

UserInputService.JumpRequest:Connect(function()
	local hum, root, char = getHum()
	if not hum or doubleUsed or not airborneSince then
		return
	end
	if os.clock() - airborneSince < 0.18 or not canAct(hum) or hum.JumpPower <= 0 and hum.JumpHeight <= 0 then
		return
	end
	if stamina() < DJUMP_COST then
		return
	end
	doubleUsed = true
	remote:FireServer("djump")
	CameraFx.shake(0.08)
	dashBurst = math.max(dashBurst, 0.5)
	local v = root.AssemblyLinearVelocity
	root.AssemblyLinearVelocity = Vector3.new(v.X * 1.15, DJUMP_POWER, v.Z * 1.15)
	hum:ChangeState(Enum.HumanoidStateType.Jumping)
	ring(root.Position - Vector3.new(0, 2.5, 0), GOLD, 7, 0.35)
	afterimage(char, GOLD)
end)

if player.Character then
	task.spawn(hookCharacter, player.Character)
end
player.CharacterAdded:Connect(function(char)
	sprintWanted = false
	hookCharacter(char)
end)

---------------------------------------------------------------------
-- 질주 연출: 시야 넓히기 + 꼬리(Trail) + 발밑 먼지 — 모든 질주 중인 캐릭터
---------------------------------------------------------------------
local trails = setmetatable({}, { __mode = "k" }) -- [char] = { trail, emitter }

local function ensureTrail(char)
	local t = trails[char]
	if t and t.trail.Parent then
		return t
	end
	local root = char:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	local a0 = Instance.new("Attachment")
	a0.Name = "SprintTrailTop"
	a0.Position = Vector3.new(0, 0.9, 0.4)
	a0.Parent = root
	local a1 = Instance.new("Attachment")
	a1.Name = "SprintTrailBottom"
	a1.Position = Vector3.new(0, -1.4, 0.4)
	a1.Parent = root
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.Lifetime = 0.22
	trail.MinLength = 0.1
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.Color = ColorSequence.new(GOLD, WIND)
	trail.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	trail.WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.2) })
	trail.Enabled = false
	trail.Parent = root
	local feet = Instance.new("Attachment")
	feet.Name = "SprintDust"
	feet.Position = Vector3.new(0, -2.8, 0.6)
	feet.Parent = root
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(200, 184, 156))
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1.8) })
	e.Lifetime = NumberRange.new(0.35, 0.55)
	e.Speed = NumberRange.new(1, 3)
	e.SpreadAngle = Vector2.new(40, 40)
	e.Rate = 22
	e.Drag = 3
	e.Enabled = false
	e.Parent = feet
	t = { trail = trail, emitter = e }
	trails[char] = t
	return t
end

local fov = FOV_BASE
local speedLineGoal = 0
RunService.RenderStepped:Connect(function(dt)
	-- 모든 플레이어 캐릭터의 질주 꼬리
	for _, plr in ipairs(Players:GetPlayers()) do
		local char = plr.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			local on = char:GetAttribute("Sprinting") == true and hum.MoveDirection.Magnitude > 0.1
			local t = trails[char] or (on and ensureTrail(char))
			if t then
				t.trail.Enabled = on
				t.emitter.Enabled = on and hum.FloorMaterial ~= Enum.Material.Air
			end
		end
	end
	-- 내 시야: 질주하면 넓어지고, 보법 직후 튄 값도 부드럽게 돌아온다
	local cam = workspace.CurrentCamera
	local hum = getHum()
	if cam and hum and cam.CameraType == Enum.CameraType.Custom then
		local char = player.Character
		local running = char:GetAttribute("Sprinting") == true and hum.MoveDirection.Magnitude > 0.1
		local goal = running and FOV_SPRINT or FOV_BASE
		local cur = cam.FieldOfView
		if math.abs(cur - fov) > 0.5 then
			fov = cur -- 보법이 순간적으로 넓힌 값
		end
		fov += (goal - fov) * math.min(1, dt * 6)
		cam.FieldOfView = fov
		-- 질주하며 방향을 틀면 그쪽으로 화면이 살짝 기운다
		local root = char:FindFirstChild("HumanoidRootPart")
		if running and root then
			local look = cam.CFrame.RightVector
			local side = hum.MoveDirection:Dot(Vector3.new(look.X, 0, look.Z).Unit)
			CameraFx.lean(-side * math.rad(4))
		else
			CameraFx.lean(0)
		end
		speedLineGoal = (running and 0.45 or 0) + dashBurst
	else
		speedLineGoal = 0
	end
	dashBurst = math.max(0, dashBurst - dt * 2.5)
end)

---------------------------------------------------------------------
-- 기력(氣) 바 + 모바일 버튼
---------------------------------------------------------------------
local gui = Instance.new("ScreenGui")
gui.Name = "MovementUI"
gui.ResetOnSpawn = false
gui.DisplayOrder = 1
gui.IgnoreGuiInset = false
gui.Parent = player:WaitForChild("PlayerGui")

-- 속도선: 화면 가장자리에서 가운데를 향하는 가는 흰 줄 (질주·보법 때 흐른다)
local fxGui = Instance.new("ScreenGui")
fxGui.Name = "MovementFxUI"
fxGui.ResetOnSpawn = false
fxGui.IgnoreGuiInset = true
fxGui.DisplayOrder = 0
fxGui.Parent = gui.Parent
local lines = {}
for i = 1, 26 do
	local a = (i / 26) * math.pi * 2 + math.random() * 0.15
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.BackgroundColor3 = Color3.new(1, 1, 1)
	f.BorderSizePixel = 0
	f.BackgroundTransparency = 1
	f.Rotation = math.deg(a)
	f.Parent = fxGui
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.6, 0.3), NumberSequenceKeypoint.new(1, 0) })
	g.Parent = f
	table.insert(lines, { frame = f, angle = a, seed = math.random() * 10, len = 0.16 + math.random() * 0.14 })
end
local speedLines = 0
local linesShown = true
RunService.RenderStepped:Connect(function(dt)
	speedLines += (speedLineGoal - speedLines) * math.min(1, dt * 10)
	local show = speedLines > 0.02
	if not show and not linesShown then
		return -- 꺼진 채로 있으면 아무것도 하지 않는다
	end
	linesShown = show
	local vs = fxGui.AbsoluteSize
	local t = os.clock()
	for _, l in ipairs(lines) do
		local f = l.frame
		f.Visible = show
		if show then
			-- 줄마다 다른 박자로 가장자리→안쪽으로 미끄러진다
			local cycle = (t * 3 + l.seed) % 1
			local r = 0.62 - cycle * 0.12
			local len = l.len * vs.Magnitude * 0.5
			f.Size = UDim2.fromOffset(len, 2)
			f.Position = UDim2.fromScale(0.5 + math.cos(l.angle) * r, 0.5 + math.sin(l.angle) * r)
			f.BackgroundTransparency = 1 - math.clamp(speedLines, 0, 1) * 0.55 * (1 - cycle)
		end
	end
end)

-- 맞았을 때 붉은 테두리
local hurtEdges = {}
for _, spec in ipairs({
	{ UDim2.new(1, 0, 0.18, 0), UDim2.new(0, 0, 0, 0), 90 },
	{ UDim2.new(1, 0, 0.18, 0), UDim2.new(0, 0, 0.82, 0), 270 },
	{ UDim2.new(0.14, 0, 1, 0), UDim2.new(0, 0, 0, 0), 0 },
	{ UDim2.new(0.14, 0, 1, 0), UDim2.new(0.86, 0, 0, 0), 180 },
}) do
	local e = Instance.new("Frame")
	e.Size, e.Position = spec[1], spec[2]
	e.BackgroundColor3 = Color3.fromRGB(200, 20, 16)
	e.BorderSizePixel = 0
	e.BackgroundTransparency = 1
	e.Parent = fxGui
	local g = Instance.new("UIGradient")
	g.Rotation = spec[3]
	g.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) })
	g.Parent = e
	table.insert(hurtEdges, e)
end
hurtFlash = function(strength)
	for _, e in ipairs(hurtEdges) do
		e.BackgroundTransparency = 1 - 0.6 * strength
		TweenService:Create(e, TweenInfo.new(0.45, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	end
end

local BAR_HEIGHT = isMobile and 118 or 156
local holder = Instance.new("Frame")
holder.Name = "Stamina"
holder.AnchorPoint = Vector2.new(0.5, 1)
holder.Position = UDim2.new(0.5, 0, 1, -(BAR_HEIGHT + 58)) -- 하단 바 위 PK 마름모보다 위
holder.Size = UDim2.new(0, 240, 0, 22)
holder.BackgroundTransparency = 1
holder.Parent = gui

local glyph = Instance.new("TextLabel")
glyph.BackgroundTransparency = 1
glyph.Size = UDim2.new(0, 22, 1, 0)
glyph.Font = Enum.Font.GothamBlack
glyph.Text = "氣"
glyph.TextSize = 16
glyph.TextColor3 = GOLD
glyph.TextStrokeTransparency = 0.3
glyph.Parent = holder

local track = Instance.new("Frame")
track.Position = UDim2.new(0, 26, 0.5, -4)
track.Size = UDim2.new(1, -26, 0, 8)
track.BackgroundColor3 = Color3.fromRGB(16, 12, 10)
track.BackgroundTransparency = 0.15
track.BorderSizePixel = 0
track.Parent = holder
Instance.new("UICorner", track).CornerRadius = UDim.new(0, 4)
local edge = Instance.new("UIStroke")
edge.Color = Color3.fromRGB(150, 116, 60)
edge.Thickness = 1
edge.Parent = track
local fill = Instance.new("Frame")
fill.Size = UDim2.new(1, 0, 1, 0)
fill.BackgroundColor3 = Color3.new(1, 1, 1)
fill.BorderSizePixel = 0
fill.Parent = track
Instance.new("UICorner", fill).CornerRadius = UDim.new(0, 4)
local grad = Instance.new("UIGradient")
grad.Color = ColorSequence.new(Color3.fromRGB(60, 170, 140), Color3.fromRGB(240, 210, 120))
grad.Parent = fill

local hint = Instance.new("TextLabel")
hint.BackgroundTransparency = 1
hint.AnchorPoint = Vector2.new(0.5, 1)
hint.Position = UDim2.new(0.5, 0, 0, -2)
hint.Size = UDim2.new(0, isMobile and 460 or 360, 0, isMobile and 18 or 16)
hint.Font = Enum.Font.GothamMedium
hint.TextSize = isMobile and 14 or 12
hint.TextColor3 = Color3.fromRGB(236, 224, 200)
hint.TextStrokeTransparency = 0.3
hint.Text = isMobile and "疾 질주 · 閃 보법 · 騎 말 타기 · 공중에서 점프 = 이단 점프" or "Shift 질주 · Q 보법 · Z 말 타기 · 공중에서 Space = 이단 점프"
hint.Visible = false
hint.Parent = holder

local shownAlpha = 0
local fullSince = 0
local function setAlpha(a)
	glyph.TextTransparency = 1 - a
	glyph.TextStrokeTransparency = 1 - a * 0.7
	track.BackgroundTransparency = 1 - a * 0.85
	edge.Transparency = 1 - a
	fill.BackgroundTransparency = 1 - a
end
setAlpha(0)

RunService.Heartbeat:Connect(function(dt)
	local max = player:GetAttribute("StaminaMax") or 100
	local ratio = math.clamp(stamina() / max, 0, 1)
	fill.Size = fill.Size:Lerp(UDim2.new(ratio, 0, 1, 0), math.min(1, dt * 12))
	local hum = getHum()
	local now = os.clock()
	if ratio < 0.999 then
		fullSince = now
	end
	local want = (hum and now - fullSince < 1.2) and 1 or 0
	shownAlpha += (want - shownAlpha) * math.min(1, dt * 6)
	setAlpha(shownAlpha)
	-- 기력이 모자라면 붉게 깜빡인다
	if ratio < 0.22 then
		fill.BackgroundColor3 = Color3.fromRGB(255, 140 + 60 * math.sin(now * 12), 120)
	else
		fill.BackgroundColor3 = Color3.new(1, 1, 1)
	end
end)

-- 처음 들어왔을 때 조작법을 잠깐 보여 준다
player.CharacterAdded:Connect(function()
	hint.Visible = true
	hint.TextTransparency = 0
	fullSince = os.clock() + 5
	task.delay(7, function()
		TweenService:Create(hint, TweenInfo.new(1), { TextTransparency = 1, TextStrokeTransparency = 1 }):Play()
		task.wait(1)
		hint.Visible = false
	end)
end)

if isMobile then
	-- 오른손 엄지 자리: 공격(HUD, 가장 큼) 왼쪽 아래에 閃, 왼쪽 위에 疾, 위에 騎(MountClient). 서로 겹치지 않는다
	-- 모양은 TouchButton 공용 (금테 칠기 원 + 금박 한자 + 한글 이름)
	local TouchButton = require(ReplicatedStorage:WaitForChild("TouchButton"))
	local sprintBtn = TouchButton.new({
		parent = gui, name = "SprintButton", size = 56, glyph = "疾", label = "질주", tint = TouchButton.TINT.sprint,
		position = UDim2.new(1, -119, 1, -(BAR_HEIGHT + 107)),
	})
	local dashBtn = TouchButton.new({
		parent = gui, name = "DashButton", size = 56, glyph = "閃", label = "보법", tint = TouchButton.TINT.dash,
		position = UDim2.new(1, -125, 1, -(BAR_HEIGHT + 32)),
	})
	sprintBtn.Activated:Connect(function()
		setSprint(not sprintWanted)
	end)
	dashBtn.Activated:Connect(dash)
	RunService.Heartbeat:Connect(function()
		sprintBtn.setActive(sprintWanted) -- 질주 중이면 후광이 밝아진다
		dashBtn.setCooldown((dashReadyAt - os.clock()) / DASH_COOLDOWN) -- 보법 대기 시간이 차오른다
		local visible = player.Character ~= nil
		sprintBtn.setVisible(visible)
		dashBtn.setVisible(visible)
	end)
end
