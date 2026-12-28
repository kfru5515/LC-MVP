-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > MountClient
-- 탈것 (서버: Mounts)
--   Z 키 / 모바일 「騎」 버튼 → MountToggle (타기·내리기)
--   V 키 / 모바일 「外」 버튼 → 외형 고르기 창 (보따리 외형 변경권으로 얻은 외형 / 원래 모습) → MountLook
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
		parent = gui, name = "MountButton", size = 52, glyph = "騎", label = "탈것", tint = TouchButton.TINT.mount,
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
		b.setText(nil, mounted and "내리기" or "탈것")
	end)
end

---------------------------------------------------------------------
-- 외형 고르기 창 (V 키 / 모바일 「外」): 기간이 남은 보따리 외형과 원래 모습 가운데 고른다 → MountLook (서버 Mounts)
---------------------------------------------------------------------
do
	local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
	local lookRemote = remotes:WaitForChild("MountLook")
	local state = nil

	local function new(class, props, parent)
		local o = Instance.new(class)
		for k, v in pairs(props) do
			o[k] = v
		end
		o.Parent = parent
		return o
	end

	local gui = new("ScreenGui", { Name = "MountLookUI", ResetOnSpawn = false, DisplayOrder = 8, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))
	local panel = new("Frame", {
		Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.new(0, 320, 0, 0), AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundColor3 = Color3.fromRGB(26, 21, 18), BackgroundTransparency = 0.04, Visible = false,
	}, gui)
	new("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
	new("UIStroke", { Color = GOLD, Thickness = 1.5, Transparency = 0.2 }, panel)
	new("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, panel)
	local title = new("TextLabel", {
		LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold, TextSize = 18, TextColor3 = GOLD, TextXAlignment = Enum.TextXAlignment.Left,
		Text = "🐎 탈것 외형 고르기",
	}, panel)
	local close = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 0), Size = UDim2.new(0, 28, 0, 28),
		BackgroundColor3 = Color3.fromRGB(60, 40, 32), Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.fromRGB(230, 210, 180), Text = "X",
	}, title)
	new("UICorner", { CornerRadius = UDim.new(0, 6) }, close)
	local rows = new("Frame", { LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 }, panel)
	new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, rows)
	local hint = new("TextLabel", {
		LayoutOrder = 3, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, TextWrapped = true,
		Font = Enum.Font.Gotham, TextSize = 13, TextColor3 = Color3.fromRGB(176, 160, 140), TextXAlignment = Enum.TextXAlignment.Left,
		Text = "",
	}, panel)

	-- 기간이 남은 외형 { id, 이름, 아이콘, 남은 초 } (ItemData.mountSkins 순서)
	local function activeSkins()
		local out = {}
		local skins = state and state.mountSkins
		if type(skins) ~= "table" then
			return out
		end
		local now = workspace:GetServerTimeNow()
		for _, e in ipairs(ItemData.mountSkins) do
			local left = (tonumber(skins[e[1]]) or 0) - now
			if left > 0 then
				table.insert(out, { id = e[1], name = e[2], icon = e[3], left = left })
			end
		end
		return out
	end

	-- 지금 적용되는 외형 (서버 Mounts.activeLook과 같은 규칙)
	local function currentLook(list)
		if not state or state.mountLookOff or #list == 0 then
			return nil
		end
		local best, bestLeft
		for _, e in ipairs(list) do
			if e.id == state.mountLook then
				return e.id
			end
			if not bestLeft or e.left > bestLeft then
				best, bestLeft = e.id, e.left
			end
		end
		return best
	end

	local function row(order, icon, name, sub, selected, id)
		local b = new("TextButton", {
			LayoutOrder = order, Size = UDim2.new(1, 0, 0, 42), AutoButtonColor = true, Text = "",
			BackgroundColor3 = selected and Color3.fromRGB(86, 64, 28) or Color3.fromRGB(44, 36, 31),
		}, rows)
		new("UICorner", { CornerRadius = UDim.new(0, 6) }, b)
		if selected then
			new("UIStroke", { Color = GOLD, Thickness = 1.5 }, b)
		end
		new("TextLabel", {
			Position = UDim2.new(0, 10, 0, 0), Size = UDim2.new(0.6, 0, 1, 0), BackgroundTransparency = 1,
			Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = Color3.fromRGB(240, 228, 206), TextXAlignment = Enum.TextXAlignment.Left,
			Text = icon .. "  " .. name,
		}, b)
		new("TextLabel", {
			AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 0), Size = UDim2.new(0.4, 0, 1, 0), BackgroundTransparency = 1,
			Font = Enum.Font.Gotham, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = selected and Color3.fromRGB(255, 220, 130) or Color3.fromRGB(176, 160, 140),
			Text = selected and ("✓ 적용 중" .. (sub ~= "" and (" · " .. sub) or "")) or sub,
		}, b)
		b.Activated:Connect(function()
			if not selected then
				lookRemote:FireServer(id)
			end
		end)
	end

	local function rebuild()
		for _, c in ipairs(rows:GetChildren()) do
			if c:IsA("GuiObject") then
				c:Destroy()
			end
		end
		local list = activeSkins()
		local cur = currentLook(list)
		row(1, "🐴", "원래 모습", "", cur == nil, "")
		for i, e in ipairs(list) do
			local left = math.floor(e.left)
			local sub = left >= 86400 and string.format("%d일 %d시간", left // 86400, (left % 86400) // 3600) or string.format("%d시간 %d분", left // 3600, (left % 3600) // 60)
			row(i + 1, e.icon, e.name, sub, cur == e.id, e.id)
		end
		hint.Text = #list == 0 and "보따리에서 나오는 「탈것 외형 변경권」을 가방에서 쓰면 여기서 골라 탈 수 있습니다." or "타고 있으면 바로 바뀝니다 · 빠르기는 그대로 · 쓴 외형은 기간 동안 언제든 다시 고를 수 있습니다 (V 키로 닫기)"
	end

	local function setOpen(v)
		panel.Visible = v
		if v then
			rebuild()
		end
	end
	close.Activated:Connect(function()
		setOpen(false)
	end)
	remotes:WaitForChild("StateUpdate").OnClientEvent:Connect(function(s)
		if type(s) == "table" and s.inventory then
			state = s
			if panel.Visible then
				rebuild()
			end
		end
	end)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.V then
			setOpen(not panel.Visible)
		elseif input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
			setOpen(false)
		end
	end)
	-- 창을 열어 둔 동안 남은 시간을 1분마다 새로
	task.spawn(function()
		while true do
			task.wait(60)
			if panel.Visible then
				rebuild()
			end
		end
	end)

	if isMobile then
		-- 「騎」 바로 위. 기간이 남은 외형이 있을 때만 보인다
		local TouchButton = require(ReplicatedStorage:WaitForChild("TouchButton"))
		local bg = new("ScreenGui", { Name = "MountLookButton", ResetOnSpawn = false }, player:WaitForChild("PlayerGui"))
		local b = TouchButton.new({
			parent = bg, name = "MountLookButton", size = 44, glyph = "外", label = "외형", tint = TouchButton.TINT.mount,
			position = UDim2.new(1, -48, 1, -(BAR_HEIGHT + 182)),
		})
		b.Activated:Connect(function()
			setOpen(not panel.Visible)
		end)
		RunService.Heartbeat:Connect(function()
			b.setVisible(player.Character ~= nil and #activeSkins() > 0)
			b.setActive(panel.Visible)
		end)
	end
end

---------------------------------------------------------------------
-- 탄 자세 (R15 / R6)
---------------------------------------------------------------------
local r = math.rad
local A = CFrame.Angles
local function ZX(z, x) -- 먼저 옆으로 벌리고(Z) 그다음 앞뒤로(X)
	return A(0, 0, r(z)) * A(r(x), 0, 0)
end
-- R15 탄 자세: 관절 각도를 순운동학으로 찾아 맞춘 값 (말 몸통 기준 위치)
--   넓적다리는 앞으로 내밀며 옆구리를 감싸고, 무릎은 말 옆구리 밖(|x| 1.17), 정강이는 거의 수직으로 늘어져
--   발이 등자(±1.24, 말 몸통 중심 높이) 위에 놓인다. 발끝은 조금 바깥.
--   팔은 팔꿈치를 조금 벌리고 아래팔을 안으로 모아, 두 손이 안장 앞 고삐 자리(±0.45, 가슴 아래, 몸 앞 1)에 온다.
--   예전 자세는 두 손이 양옆 위로 1.5씩 벌어져 날개처럼 보이고, 정강이가 말 몸통 속에 묻혔다.
local R15_POSE = {
	LeftHip = ZX(-58, 34),
	RightHip = ZX(58, 34),
	LeftKnee = ZX(65, -30),
	RightKnee = ZX(-65, -30),
	LeftAnkle = A(0, 0, r(-4)) * A(r(12), 0, 0) * A(0, r(60), 0),
	RightAnkle = A(0, 0, r(4)) * A(r(12), 0, 0) * A(0, r(-60), 0),
	LeftShoulder = A(0, 0, r(-30)) * A(r(15), 0, 0) * A(0, r(-80), 0),
	RightShoulder = A(0, 0, r(30)) * A(r(15), 0, 0) * A(0, r(80), 0),
	LeftElbow = A(r(55), 0, 0),
	RightElbow = A(r(55), 0, 0),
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
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
-- 다리에 입는 장비는 숨기지 않는다 (허벅지가 말 옆구리에 걸쳐 있어 숨기면 다리 모양이 이상해진다)
local LEG_GEAR = { Pants = true, Legging = true, Boot = true, UpToe = true }
local SUMMON_TIME = 0.9 -- 탈것을 부르면 이만큼 앞발을 들고 일어섰다가 내려선다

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

-- initial: 처음 보는 캐릭터(들어오기 전부터 타고 있던 사람)는 부르는 연출을 하지 않는다
local function refresh(char, initial)
	local mount = char:FindFirstChild("Mount")
	if char:GetAttribute("Mounted") and mount then
		local info = riders[char]
		if not info or info.mount ~= mount then
			local h, dust = horseJoints(mount)
			local root = char:FindFirstChild("HumanoidRootPart")
			info = {
				mount = mount,
				joints = collectJoints(char),
				horse = h,
				dust = dust,
				rootJoint = root and root:FindFirstChild("MountRoot"),
				phase = 0,
				amp = 0,
				step = 0,
			}
			riders[char] = info
			-- 옷자락·망토처럼 말 몸통 속으로 들어간 장비 파트는 타는 동안 숨긴다 (탄 자세가 잡힌 뒤에 잰다)
			info.hidden = {}
			for _, delay in ipairs({ 1, 3 }) do
				task.delay(delay, function()
					local body = mount:FindFirstChild("Body")
					if riders[char] ~= info or not body then
						return
					end
					local half = body.Size / 2
					local worn = char:FindFirstChild("EquipVisuals")
					for _, d in ipairs(worn and worn:GetDescendants() or {}) do
						if d:IsA("BasePart") and not info.hidden[d] and not LEG_GEAR[d.Name] then
							local v = body.CFrame:PointToObjectSpace(d.Position)
							if math.abs(v.X) < half.X - 0.05 and v.Y < half.Y and math.abs(v.Z) < half.Z then
								info.hidden[d] = true
								d.LocalTransparencyModifier = 1
							end
						end
					end
				end)
			end
			if not initial then
				-- 부르기: 말이 흐릿하게 나타나며 앞발을 들고 울음
				info.summon = os.clock()
				for _, d in ipairs(mount:GetDescendants()) do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 1
					end
				end
				-- 울음은 탈것마다 (말·기린 = 말 울음, 범 = 으르렁, 소·사슴 = 조용히: MountLooks Body 속성 Call)
				local body = mount:FindFirstChild("Body")
				local call = body and body:GetAttribute("Call")
				if call == nil then
					call = "neigh"
				end
				if root and call ~= "" then
					Sfx.play3D(call, root.Position)
				end
			end
		end
	else
		local info = riders[char]
		if info then
			for d in pairs(info.hidden or {}) do
				d.LocalTransparencyModifier = 0
			end
			-- 내리기: 말발굽 한 번
			local root = char:FindFirstChild("HumanoidRootPart")
			if root then
				Sfx.play3D("hoof_b", root.Position, 0.9)
			end
		end
		riders[char] = nil
	end
end

local function watchCharacter(char)
	refresh(char, true)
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
-- 다리 위상: 질주(갤럽)는 뒷다리 둘이 차례로 → 앞다리 둘이 차례로 땅을 딛는다 (왼뒤 → 오른뒤 → 왼앞 → 오른앞)
--   예전에는 앞다리 둘·뒷다리 둘이 거의 함께 움직여 토끼처럼 깡충거렸다
local LEG_PHASE = { LegBL = 0, LegBR = 0.7, LegFL = 2.1, LegFR = 2.8 }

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
		-- 말 관절은 말 모델보다 늦게 복제될 수 있다: 아직 못 찾았으면 다시 찾는다
		--   (예전에는 탈 때 한 번만 찾아서, 늦게 오면 다리가 굳은 채 미끄러졌다)
		if not info.horse.LegFL then
			info.horse, info.dust = horseJoints(info.mount)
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

		-- 부르기 연출: 나타나며(투명 → 보임) 앞발을 들고 일어섰다가 내려선다
		local rear = 0
		if info.summon then
			local s = (now - info.summon) / SUMMON_TIME
			if s >= 1 then
				info.summon = nil
				for _, d in ipairs(info.mount:GetDescendants()) do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 0
					end
				end
			else
				rear = math.sin(math.pi * s)
				local fade = math.clamp(1 - s * 3, 0, 1)
				for _, d in ipairs(info.mount:GetDescendants()) do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = fade
					end
				end
			end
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
				rootJ.Transform = CFrame.new(0, horseBob * 0.9 + 1.0 * rear, 0.3 * rear) * A(r(lean) + math.sin(ph + 0.6) * r(3) * amp + r(16) * rear, 0, 0)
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
		--   앞무릎은 발굽이 뒤로 접히고, 뒷다리 비절(무릎 자리)은 발굽이 앞으로 당겨지며 접힌다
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
					knee.Transform = A(front and r(-95) or r(20), 0, 0)
				end
			elseif rear > 0 then
				-- 일어서기: 앞다리는 접어 들고 휘젓고, 뒷다리는 몸을 받친다
				if jt then
					jt.Transform = A(front and r(65 + math.sin(now * 14 + off) * 12) * rear or -r(12) * rear, 0, 0)
				end
				if knee then
					knee.Transform = A(front and -r(100) * rear or r(15) * rear, 0, 0)
				end
			else
				local a = ph + off
				if jt then
					jt.Transform = A(math.sin(a) * r(front and 40 or 34) * amp + (front and r(4) or 0), 0, 0)
				end
				if knee then
					-- 다리가 앞으로 나아가는 동안(cos > 0) 굽힌다. 서 있을 때는 곧게
					local bend = math.max(0, math.cos(a)) * (front and 80 or 40) * amp
					knee.Transform = A(front and -r(bend) or r(bend), 0, 0)
				end
			end
		end
		-- 말발굽 소리: 한 걸음(위상 한 바퀴)에 두 번, 뒷다리·앞다리가 땅을 디딜 때
		local body = info.mount and info.mount:FindFirstChild("Body")
		if not airborne and amp > 0.35 and speed > 10 and not (body and body:GetAttribute("Paws")) then
			local step = math.floor((ph + 1.2) / math.pi)
			if step ~= info.step then
				info.step = step
				Sfx.play3D(step % 2 == 0 and "hoof_a" or "hoof_b", root.Position - Vector3.new(0, 4, 0), 0.9 + amp * 0.2, 0.5 + amp * 0.5)
			end
		end
		local neck = info.horse.Neck
		if neck then
			local idle = math.sin(now * 1.3) * r(3)
			neck.Transform = A(math.sin(ph * 2) * r(7) * amp + idle - r(8) * amp + r(28) * rear, 0, 0)
		end
		local tail = info.horse.Tail
		if tail then
			tail.Transform = A(-r(40) * amp, math.sin(now * 2.2 + ph) * r(12), 0)
		end
		if info.rootJoint and info.rootJoint.Parent then
			-- 일어설 때는 몸을 들어 올리며 앞을 든다 (뒷발이 땅에 박히지 않게 그만큼 올린다)
			info.rootJoint.Transform = CFrame.new(0, horseBob - 0.1 * amp + 0.9 * rear, 0.4 * rear) * A(math.sin(ph) * r(4) * amp + (airborne and r(-8) or 0) + r(20) * rear, 0, 0)
		end
		if info.dust then
			info.dust.Rate = (not airborne and speed > 12) and 26 * amp or 0
		end
	end
end)
