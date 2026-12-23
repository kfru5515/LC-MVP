-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > MountClient
-- 탈것 (서버: Mounts)
--   Z 키 / 모바일 「騎」 버튼 → MountToggle (타기·내리기)
--   말 탄 캐릭터(속성 "Mounted")마다: 탄 자세(다리를 벌려 안장에 걸치고 두 손은 고삐)와
--   말 달리기 동작(네 다리 질주와 무릎 접기, 고개 끄덕임, 꼬리 흔들림, 몸 들썩임, 발굽 먼지)을 그린다. 내 캐릭터뿐 아니라 남의 캐릭터도.
--   탄 사람 몸통(Root·Waist)은 말 등을 따라 오르내리고 달릴수록 앞으로 숙인다. 물에 들어가면 내린다.
--   애니메이터가 돈 뒤(PreSimulation)에 관절 Transform을 덮어쓴다 (Motions와 같은 방식).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local toggleRemote = remotes:WaitForChild("MountToggle")

local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile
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
	-- 공격 버튼 바로 위 (Movement의 疾·閃과 겹치지 않게). 모양은 TouchButton 공용
	local TouchButton = require(ReplicatedStorage:WaitForChild("TouchButton"))
	local b = TouchButton.new({
		parent = gui, name = "MountButton", size = 52, glyph = "騎", label = "말", tint = TouchButton.TINT.mount,
		position = UDim2.new(1, -44, 1, -(BAR_HEIGHT + 122)),
	})
	b.Activated:Connect(toggle)
	-- 탈것(준마 고삐 등)이 가방에 있을 때만 버튼을 보인다 (처음 하는 사람 화면에 쓸 수 없는 버튼이 없게)
	local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
	local hasMount = false
	remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(state)
		if type(state) ~= "table" or type(state.inventory) ~= "table" then
			return
		end
		hasMount = false
		for _, it in ipairs(state.inventory) do
			local def = ItemData.items[it.id]
			if def and def.type == "mount" then
				hasMount = true
				break
			end
		end
	end)
	-- 이 스크립트가 늦게 떠서 첫 상태를 놓쳤을 수 있으니 한 번 더 받는다
	task.delay(3, function()
		remotes:WaitForChild("StateRequest"):FireServer()
	end)
	RunService.Heartbeat:Connect(function()
		local char = player.Character
		local mounted = char and char:GetAttribute("Mounted") ~= nil
		b.setVisible(char ~= nil and (hasMount or mounted))
		b.setActive(mounted)
		b.setText(nil, mounted and "내리기" or "말")
	end)
end

---------------------------------------------------------------------
-- 탄 자세 (R15 / R6)
---------------------------------------------------------------------
local r = math.rad
local A = CFrame.Angles
local function ZX(z, x) -- 먼저 옆으로 벌리고(Z) 그다음 앞뒤로(X)
	return A(0, 0, r(z)) * A(r(x), 0, 0)
end
-- R15: 넓적다리는 말 옆구리를 감싸게 벌리고, 무릎을 굽혀 정강이는 아래로 늘어뜨린다 (등자 자리)
local R15_POSE = {
	LeftHip = ZX(-50, 32),
	RightHip = ZX(50, 32),
	LeftKnee = ZX(42, -58),
	RightKnee = ZX(-42, -58),
	LeftAnkle = A(r(18), 0, 0),
	RightAnkle = A(r(18), 0, 0),
	LeftShoulder = ZX(-8, 40),
	RightShoulder = ZX(8, 40),
	LeftElbow = A(r(52), 0, 0),
	RightElbow = A(r(52), 0, 0),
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
		-- 아바타에 따라 관절이 Motor6D 또는 AnimationConstraint (둘 다 Transform이 있다)
		local isJoint = d:IsA("Motor6D") or d:IsA("AnimationConstraint")
		if isJoint and not (mount and d:IsDescendantOf(mount)) and d.Name ~= "MountRoot" then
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

-- 내 캐릭터가 말을 탄 채 물에 들어가면 내린다 (헤엄 상태는 클라이언트만 정확히 안다)
local function watchSwim(char)
	local hum = char:WaitForChild("Humanoid", 10)
	if not hum then
		return
	end
	hum.StateChanged:Connect(function(_, new)
		if new == Enum.HumanoidStateType.Swimming and char:GetAttribute("Mounted") then
			toggleRemote:FireServer()
		end
	end)
end
player.CharacterAdded:Connect(watchSwim)
if player.Character then
	task.spawn(watchSwim, player.Character)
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
		-- 말: 빠르기에 따라 걸음 → 질주
		local v = root.AssemblyLinearVelocity
		local speed = Vector3.new(v.X, 0, v.Z).Magnitude
		local want = math.clamp(speed / 30, 0, 1)
		info.amp += (want - info.amp) * math.min(1, dt * 8)
		local amp = info.amp
		info.phase += dt * (3 + speed * 0.42)
		local ph = info.phase
		local airborne = hum.FloorMaterial == Enum.Material.Air
		local horseBob = math.abs(math.sin(ph)) * 0.22 * amp + math.sin(now * 1.6) * 0.03
		if airborne then
			horseBob = 0.1
		end

		-- 탄 사람: 다리·팔은 고정 자세, 몸통은 말 등을 따라 오르내리고 달릴수록 앞으로 숙인다
		local r15 = hum.RigType == Enum.HumanoidRigType.R15
		local pose = r15 and R15_POSE or R6_POSE
		for name, cf in pairs(pose) do
			local jt = info.joints[name]
			if jt and jt.Parent then
				jt.Transform = cf
			end
		end
		if r15 then
			local rootJ = info.joints.Root
			if rootJ and rootJ.Parent then
				-- 말 등이 올라올 때 엉덩이도 따라 올라가고, 조금 늦게 상체가 흔들린다
				local lean = -(4 + 10 * amp) - (airborne and 10 or 0)
				rootJ.Transform = CFrame.new(0, horseBob * 0.9, 0) * A(r(lean) + math.sin(ph + 0.6) * r(3) * amp, 0, 0)
			end
			local waist = info.joints.Waist
			if waist and waist.Parent then
				waist.Transform = A(r(-4 * amp) + math.sin(ph + 1.2) * r(4) * amp, 0, 0)
			end
			-- 고삐를 쥔 손이 말 걸음에 맞춰 앞뒤로
			local swing = math.sin(ph * 2) * r(6) * amp
			for _, n in ipairs({ "LeftShoulder", "RightShoulder" }) do
				local jt = info.joints[n]
				if jt and jt.Parent then
					jt.Transform = pose[n] * A(swing, 0, 0)
				end
			end
		end

		-- 말 다리: 어깨·엉덩이는 앞뒤로, 무릎은 다리를 앞으로 가져올 때 접힌다
		for name, off in pairs(LEG_PHASE) do
			local jt = info.horse[name]
			local knee = info.horse["Knee" .. name:sub(4)]
			local front = name == "LegFL" or name == "LegFR"
			if airborne then
				-- 뛰어오르면 앞다리는 접어 올리고 뒷다리는 뒤로 뻗는다
				if jt then
					jt.Transform = A(front and r(50) or r(-35), 0, 0)
				end
				if knee then
					knee.Transform = A(front and r(-95) or r(-20), 0, 0)
				end
			else
				local a = ph + off
				if jt then
					jt.Transform = A(math.sin(a) * r(42) * amp + (front and r(4) or 0), 0, 0)
				end
				if knee then
					-- 다리가 앞으로 나아가는 동안(cos > 0) 굽힌다. 서 있을 때는 곧게
					local bend = math.max(0, math.cos(a)) * (front and 75 or 45) * amp
					knee.Transform = A(-r(bend), 0, 0)
				end
			end
		end
		local neck = info.horse.Neck
		if neck then
			local idle = math.sin(now * 1.3) * r(3)
			neck.Transform = A(math.sin(ph * 2) * r(7) * amp + idle - r(8) * amp, 0, 0)
		end
		local tail = info.horse.Tail
		if tail then
			tail.Transform = A(-r(40) * amp, math.sin(now * 2.2 + ph) * r(12), 0)
		end
		if info.rootJoint and info.rootJoint.Parent then
			info.rootJoint.Transform = CFrame.new(0, horseBob - 0.1 * amp, 0) * A(math.sin(ph) * r(4) * amp + (airborne and r(-8) or 0), 0, 0)
		end
		if info.dust then
			info.dust.Rate = (not airborne and speed > 12) and 26 * amp or 0
		end
	end
end)
