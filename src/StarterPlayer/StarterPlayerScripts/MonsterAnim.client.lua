-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > MonsterAnim
-- 몬스터가 움직일 때 다리·팔·꼬리(Weld 이름 "Swing")를 흔든다. (내 화면에서만, 서버 부담 없음)
-- Mode "bend" 관절(무릎·팔꿈치)은 한쪽으로만 굽는다: 다리가 앞으로 나갈 때 무릎을 접어 발을 든다.
-- 가까이(ANIM_RANGE) 있는 몬스터만 계산하고, 멈추면 천천히 제자리로 돌아온다.
-- 멈춰 있을 때도 꼬리·뱀 몸통은 천천히 살랑인다.
-- 죽으면: 옆으로 쓰러지고 → 몸이 흐려지며 → 혼백(빛 알갱이)이 피어오른다. (서버는 2초 뒤 모델을 지운다)

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local folder = workspace:WaitForChild("Monsters")
local ANIM_RANGE = 120
local SPEED_FOR_FULL = 10 -- 이 속도(스터드/초) 이상이면 최대로 흔든다
local IDLE_PARTS = { Tail = true, TailCurl = true } -- 멈춰 있어도 살랑이는 부위

local states = setmetatable({}, { __mode = "k" }) -- [model] = { joints, last, phase, amount }
local dying = setmetatable({}, { __mode = "k" })

---------------------------------------------------------------------
-- 죽음 연출
---------------------------------------------------------------------
local function spiritBurst(position, size)
	local a = Instance.new("Attachment")
	a.WorldPosition = position
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(255, 244, 210), Color3.fromRGB(170, 210, 255))
	e.LightEmission = 1
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) })
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25 + size * 0.05), NumberSequenceKeypoint.new(1, 0) })
	e.Lifetime = NumberRange.new(0.8, 1.4)
	e.Speed = NumberRange.new(2, 5)
	e.SpreadAngle = Vector2.new(35, 35)
	e.Acceleration = Vector3.new(0, 4, 0)
	e.Drag = 1.5
	e.Rate = 0
	e.Parent = a
	e:Emit(math.floor(10 + size * 3))
	local smoke = Instance.new("ParticleEmitter")
	smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
	smoke.Color = ColorSequence.new(Color3.fromRGB(200, 190, 175))
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(1, 1) })
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.4), NumberSequenceKeypoint.new(1, size * 0.9) })
	smoke.Lifetime = NumberRange.new(0.6, 1)
	smoke.Speed = NumberRange.new(1, 3)
	smoke.SpreadAngle = Vector2.new(80, 10)
	smoke.Rate = 0
	smoke.Parent = a
	smoke:Emit(6)
	task.delay(2, function()
		a:Destroy()
	end)
end

local function playDeath(model)
	if dying[model] then
		return
	end
	dying[model] = true
	local root = model.PrimaryPart
	if not root then
		return
	end
	local plate = model:FindFirstChild("NamePlate", true)
	if plate then
		plate.Enabled = false
	end
	local size = root.Size.Y
	-- 다리 흔들기를 멈춘다
	local s = states[model]
	if s then
		s.joints = {}
	end
	-- 옆으로 쓰러짐 (히트박스 기준으로 돌리면 용접된 몸 전체가 같이 넘어간다)
	local side = (math.random() < 0.5) and 1 or -1
	local goal = root.CFrame * CFrame.new(0, -size * 0.28, 0) * CFrame.Angles(0, 0, math.rad(84 * side))
	TweenService:Create(root, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { CFrame = goal }):Play()
	task.delay(0.42, function()
		if model.Parent then
			spiritBurst(root.Position, size)
		end
	end)
	-- 흐려지며 사라짐
	task.delay(0.75, function()
		if not model.Parent then
			return
		end
		local info = TweenInfo.new(1, Enum.EasingStyle.Quad)
		for _, p in ipairs(model:GetDescendants()) do
			if p:IsA("BasePart") and p ~= root then
				TweenService:Create(p, info, { Transparency = 1 }):Play()
			elseif p:IsA("ParticleEmitter") then
				p.Enabled = false
			elseif p:IsA("PointLight") then
				TweenService:Create(p, info, { Brightness = 0 }):Play()
			end
		end
	end)
end

---------------------------------------------------------------------
-- 다리·꼬리 흔들기
---------------------------------------------------------------------
local function setup(model)
	local joints = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Weld") and d.Name == "Swing" then
			local partName = d.Parent and d.Parent.Name or ""
			table.insert(joints, {
				weld = d,
				base = d.C0,
				amp = math.rad(d:GetAttribute("Amp") or 20),
				phase = (d:GetAttribute("Phase") or 0) * math.pi * 2,
				axis = d:GetAttribute("Axis") or "X",
				bend = d:GetAttribute("Mode") == "bend",
				idle = IDLE_PARTS[partName] or partName:sub(1, 3) == "Seg",
			})
		end
	end
	local root = model.PrimaryPart
	local s = { joints = joints, last = root and root.Position, phase = 0, amount = 0, count = #model:GetDescendants(), seed = math.random() * 10 }
	states[model] = s
	-- 죽음 감지
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and not s.deathHooked then
		s.deathHooked = true
		hum.HealthChanged:Connect(function(h)
			if h <= 0 then
				playDeath(model)
			end
		end)
		if hum.Health <= 0 then
			playDeath(model)
		end
	end
	return s
end

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	local now = os.clock()
	for _, model in ipairs(folder:GetChildren()) do
		local root = model.PrimaryPart
		if root and not dying[model] and (root.Position - camPos).Magnitude < ANIM_RANGE then
			local s = states[model]
			if not s or (#s.joints == 0 and #model:GetDescendants() ~= s.count) then
				s = setup(model) -- 파트가 아직 다 안 왔으면 다시 찾는다
			end
			if #s.joints > 0 then
				local pos = root.Position
				local moved = s.last and Vector3.new(pos.X - s.last.X, 0, pos.Z - s.last.Z).Magnitude or 0
				s.last = pos
				local speed = moved / math.max(dt, 1 / 240)
				local target = math.clamp(speed / SPEED_FOR_FULL, 0, 1)
				s.amount += (target - s.amount) * math.min(1, dt * 8)
				if s.amount > 0.01 then
					s.phase += dt * (6 + speed * 0.5)
				end
				local idleK = 1 - s.amount
				for _, j in ipairs(s.joints) do
					if j.weld.Parent then
						local wave = math.sin(s.phase + j.phase)
						local a = (j.bend and math.max(0, wave) or wave) * j.amp * s.amount
						if j.idle then
							-- 멈춰 있을 때 천천히 살랑
							a += math.sin(now * 1.7 + j.phase + s.seed) * j.amp * 0.45 * idleK
						end
						if j.axis == "Y" then
							j.weld.C0 = j.base * CFrame.Angles(0, a, 0)
						else
							j.weld.C0 = j.base * CFrame.Angles(a, 0, 0)
						end
					end
				end
			end
		end
	end
end)
