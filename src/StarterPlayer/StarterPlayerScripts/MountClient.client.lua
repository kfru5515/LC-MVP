-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > MountClient
-- 탈것 (서버: Mounts)
--   Z 키 / 모바일 「騎」 버튼 → MountToggle (타기·내리기)
--   말 탄 캐릭터(속성 "Mounted")마다: 탄 자세(다리를 벌려 안장에 걸치고 두 손은 고삐)와
--   말 달리기 동작(네 다리 질주, 고개 끄덕임, 꼬리 흔들림, 몸 들썩임, 발굽 먼지)을 그린다. 내 캐릭터뿐 아니라 남의 캐릭터도.
--   애니메이터가 돈 뒤(PreSimulation)에 관절 Transform을 덮어쓴다 (Motions와 같은 방식).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local toggleRemote = remotes:WaitForChild("MountToggle")

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local BAR_HEIGHT = isMobile and 118 or 156
local GOLD = Color3.fromRGB(240, 198, 112)

local function toggle()
	toggleRemote:FireServer()
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.Z then
		toggle()
	end
end)

if isMobile then
	local gui = Instance.new("ScreenGui")
	gui.Name = "MountButton"
	gui.ResetOnSpawn = false
	gui.Parent = player:WaitForChild("PlayerGui")
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.new(1, -150, 1, -(BAR_HEIGHT + 132))
	b.Size = UDim2.new(0, 52, 0, 52)
	b.BackgroundColor3 = Color3.fromRGB(78, 26, 22)
	b.BackgroundTransparency = 0.15
	b.Font = Enum.Font.GothamBlack
	b.Text = "騎"
	b.TextSize = 22
	b.TextColor3 = GOLD
	b.Parent = gui
	Instance.new("UICorner", b).CornerRadius = UDim.new(1, 0)
	local st = Instance.new("UIStroke")
	st.Color = GOLD
	st.Thickness = 2
	st.Parent = b
	b.Activated:Connect(toggle)
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		b.Visible = char ~= nil
		st.Thickness = (char and char:GetAttribute("Mounted")) and 4 or 2
	end)
end

---------------------------------------------------------------------
-- 탄 자세 (R15 / R6)
---------------------------------------------------------------------
local r = math.rad
local A = CFrame.Angles
local R15_POSE = {
	LeftHip = A(r(62), 0, r(-28)),
	RightHip = A(r(62), 0, r(28)),
	LeftKnee = A(r(-82), 0, 0),
	RightKnee = A(r(-82), 0, 0),
	LeftAnkle = A(r(20), 0, 0),
	RightAnkle = A(r(20), 0, 0),
	LeftShoulder = A(r(38), 0, r(-6)),
	RightShoulder = A(r(38), 0, r(6)),
	LeftElbow = A(r(48), 0, 0),
	RightElbow = A(r(48), 0, 0),
	LeftWrist = CFrame.new(),
	RightWrist = CFrame.new(),
}
-- R6 엉덩이·어깨 관절은 옆을 보고 있어 Z축으로 돈다
local R6_POSE = {
	["Left Hip"] = A(0, 0, r(-55)) * A(r(-25), 0, 0),
	["Right Hip"] = A(0, 0, r(55)) * A(r(-25), 0, 0),
	["Left Shoulder"] = A(0, 0, r(-45)),
	["Right Shoulder"] = A(0, 0, r(45)),
}

local riders = {} -- [character] = { joints, horse = { name = Motor6D }, phase, dust }

local function collectJoints(char)
	local j = {}
	local mount = char:FindFirstChild("Mount")
	for _, d in ipairs(char:GetDescendants()) do
		if d:IsA("Motor6D") and not (mount and d:IsDescendantOf(mount)) and d.Name ~= "MountRoot" then
			j[d.Name] = d
		end
	end
	return j
end

local function horseJoints(mount)
	local h = {}
	for _, d in ipairs(mount:GetDescendants()) do
		if d:IsA("Motor6D") then
			h[d.Name] = d
		end
	end
	local body = mount.PrimaryPart or mount:FindFirstChild("Body")
	local at = body and body:FindFirstChild("Dust")
	return h, at and at:FindFirstChildOfClass("ParticleEmitter")
end

local function refresh(char)
	local mount = char:FindFirstChild("Mount")
	if char:GetAttribute("Mounted") and mount then
		local info = riders[char]
		if not info or info.mount ~= mount then
			local h, dust = horseJoints(mount)
			local root = char:FindFirstChild("HumanoidRootPart")
			riders[char] = {
				mount = mount,
				joints = collectJoints(char),
				horse = h,
				dust = dust,
				rootJoint = root and root:FindFirstChild("MountRoot"),
				phase = 0,
				amp = 0,
			}
		end
	else
		riders[char] = nil
	end
end

local function watchCharacter(char)
	refresh(char)
	char:GetAttributeChangedSignal("Mounted"):Connect(function()
		task.wait() -- 말 모델이 복제될 때까지 한 프레임
		refresh(char)
	end)
	char.ChildAdded:Connect(function(c)
		if c.Name == "Mount" then
			task.wait()
			refresh(char)
		end
	end)
	char.ChildRemoved:Connect(function(c)
		if c.Name == "Mount" then
			refresh(char)
		end
	end)
	char.AncestryChanged:Connect(function()
		if not char.Parent then
			riders[char] = nil
		end
	end)
end

local function onPlayer(p)
	p.CharacterAdded:Connect(watchCharacter)
	if p.Character then
		watchCharacter(p.Character)
	end
end
Players.PlayerAdded:Connect(onPlayer)
for _, p in ipairs(Players:GetPlayers()) do
	onPlayer(p)
end

---------------------------------------------------------------------
-- 매 프레임: 탄 자세 + 말 달리기
---------------------------------------------------------------------
local LEG_PHASE = { LegFL = 0, LegFR = 0.55, LegBL = math.pi, LegBR = math.pi + 0.55 }

RunService.PreSimulation:Connect(function(dt)
	local now = os.clock()
	for char, info in pairs(riders) do
		if not char.Parent or not info.mount.Parent then
			riders[char] = nil
			continue
		end
		local root = char:FindFirstChild("HumanoidRootPart")
		local hum = char:FindFirstChildOfClass("Humanoid")
		if not root or not hum then
			continue
		end
		-- 탄 사람
		local pose = hum.RigType == Enum.HumanoidRigType.R15 and R15_POSE or R6_POSE
		for name, cf in pairs(pose) do
			local jt = info.joints[name]
			if jt and jt.Parent then
				jt.Transform = cf
			end
		end
		-- 말: 빠르기에 따라 걸음 → 질주
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local want = math.clamp(speed / 30, 0, 1)
		info.amp += (want - info.amp) * math.min(1, dt * 8)
		local amp = info.amp
		info.phase += dt * (3 + speed * 0.42)
		local ph = info.phase
		local airborne = hum.FloorMaterial == Enum.Material.Air
		for name, off in pairs(LEG_PHASE) do
			local jt = info.horse[name]
			if jt then
				if airborne then
					-- 뛰어오르면 앞다리는 접고 뒷다리는 뒤로 뻗는다
					local front = name == "LegFL" or name == "LegFR"
					jt.Transform = A(front and r(55) or r(-40), 0, 0)
				else
					jt.Transform = A(math.sin(ph + off) * r(48) * amp, 0, 0)
				end
			end
		end
		local neck = info.horse.Neck
		if neck then
			local idle = math.sin(now * 1.3) * r(3)
			neck.Transform = A(math.sin(ph * 2) * r(7) * amp + idle - r(6) * amp, 0, 0)
		end
		local tail = info.horse.Tail
		if tail then
			tail.Transform = A(-r(35) * amp, math.sin(now * 2.2 + ph) * r(12), 0)
		end
		if info.rootJoint and info.rootJoint.Parent then
			local bob = math.abs(math.sin(ph)) * 0.22 * amp + math.sin(now * 1.6) * 0.03
			info.rootJoint.Transform = CFrame.new(0, bob - 0.1 * amp, 0) * A(math.sin(ph) * r(4) * amp, 0, 0)
		end
		if info.dust then
			info.dust.Rate = (not airborne and speed > 12) and 26 * amp or 0
		end
	end
end)
