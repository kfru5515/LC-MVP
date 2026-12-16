-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > MonsterAnim
-- 몬스터가 움직일 때 다리·팔·꼬리(Weld 이름 "Swing")를 흔든다. (내 화면에서만, 서버 부담 없음)
-- 가까이(ANIM_RANGE) 있는 몬스터만 계산하고, 멈추면 천천히 제자리로 돌아온다.

local RunService = game:GetService("RunService")

local folder = workspace:WaitForChild("Monsters")
local ANIM_RANGE = 120
local SPEED_FOR_FULL = 10 -- 이 속도(스터드/초) 이상이면 최대로 흔든다

local states = setmetatable({}, { __mode = "k" }) -- [model] = { joints, last, phase, amount }

local function setup(model)
	local joints = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("Weld") and d.Name == "Swing" then
			table.insert(joints, {
				weld = d,
				base = d.C0,
				amp = math.rad(d:GetAttribute("Amp") or 20),
				phase = (d:GetAttribute("Phase") or 0) * math.pi * 2,
				axis = d:GetAttribute("Axis") or "X",
			})
		end
	end
	local root = model.PrimaryPart
	local s = { joints = joints, last = root and root.Position, phase = 0, amount = 0, count = #model:GetDescendants() }
	states[model] = s
	return s
end

RunService.Heartbeat:Connect(function(dt)
	local cam = workspace.CurrentCamera
	if not cam then
		return
	end
	local camPos = cam.CFrame.Position
	for _, model in ipairs(folder:GetChildren()) do
		local root = model.PrimaryPart
		if root and (root.Position - camPos).Magnitude < ANIM_RANGE then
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
				for _, j in ipairs(s.joints) do
					if j.weld.Parent then
						local a = math.sin(s.phase + j.phase) * j.amp * s.amount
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
