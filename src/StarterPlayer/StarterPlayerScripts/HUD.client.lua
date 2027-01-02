-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > HUD
-- 캐릭터 선택(5슬롯), 하단 바(HP/MP 구슬, 버튼, 로그, 채팅, 스킬 단축창 10칸 + 물약 버튼 2개), 스킬창(K), NPC 상점/대화,
-- 캐릭터 창(C), 인벤토리(I), 클릭/터치 타겟팅, 바닥 아이템 줍기, 강화부적
--
-- PC  : 몬스터 클릭 = 공격 / 바닥 아이템 클릭 = 줍기 / F1~F10 = 단축창 / R·T = 생기·마나 물약 / X = 타겟 해제
--       I 인벤토리 / C 캐릭터 / K 스킬창 / Enter 채팅
-- 모바일: 화면을 탭해서 타겟 지정 / "공격" 버튼 = 가까운 몬스터 자동 타겟(다시 누르면 해제) / 단축창 칸을 눌러 사용
-- 스킬 등록: 스킬창을 열고 스킬(또는 물약)을 누른 뒤 단축창 칸을 누른다.
--
-- 최적화: 화면에 안 보이는 창은 갱신하지 않고, 매 프레임 갱신 대신 0.1초 주기로 값이 바뀔 때만 갱신한다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")
local TweenService = game:GetService("TweenService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local mouse = player:GetMouse()
local playerGui = player:WaitForChild("PlayerGui")

local ItemData = require(ReplicatedStorage:WaitForChild("ItemData"))
local CombatRules = require(ReplicatedStorage:WaitForChild("CombatRules"))
local WorldConfig = require(ReplicatedStorage:WaitForChild("WorldConfig"))
local JobData = require(ReplicatedStorage:WaitForChild("JobData"))
local Motions = require(ReplicatedStorage:WaitForChild("Motions"))
local Costumes = require(ReplicatedStorage:WaitForChild("Costumes"))
Motions.start()
local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
Sfx.start()

local remotes = ReplicatedStorage:WaitForChild("Remotes")
local attackRemote = remotes:WaitForChild("AttackRequest")
local skillRemote = remotes:WaitForChild("SkillRequest")
local skillCooldownRemote = remotes:WaitForChild("SkillCooldown")
local useScrollRemote = remotes:WaitForChild("UseScrollRequest")
local pickupRemote = remotes:WaitForChild("PickupRequest")
local pvpRemote = remotes:WaitForChild("PvpToggle")
local equipRemote = remotes:WaitForChild("EquipRequest")
local unequipRemote = remotes:WaitForChild("UnequipRequest")
local statRemote = remotes:WaitForChild("StatRequest")
local chatSendRemote = remotes:WaitForChild("ChatSend")
local stateRequestRemote = remotes:WaitForChild("StateRequest")
local stateRemote = remotes:WaitForChild("StateUpdate")
local vitalsRemote = remotes:WaitForChild("VitalsUpdate")
local notifyRemote = remotes:WaitForChild("Notify")
local clanCreateRemote = remotes:WaitForChild("ClanCreate")
local charListRemote = remotes:WaitForChild("CharList")
local charCreateRemote = remotes:WaitForChild("CharCreate")
local charSelectRemote = remotes:WaitForChild("CharSelect")
local charDeleteRemote = remotes:WaitForChild("CharDelete")
local charSwitchRemote = remotes:WaitForChild("CharSwitch")
local hotbarSetRemote = remotes:WaitForChild("HotbarSet")
local useItemRemote = remotes:WaitForChild("UseItem")
local npcOpenRemote = remotes:WaitForChild("NpcOpen")
local shopBuyRemote = remotes:WaitForChild("ShopBuy")
local shopSellRemote = remotes:WaitForChild("ShopSell")
local npcServiceRemote = remotes:WaitForChild("NpcService")

local monstersFolder = workspace:WaitForChild("Monsters")
local groundFolder = workspace:WaitForChild("GroundItems")

local attackRange = 8 -- 직업에 따라 서버가 알려준다
local PICKUP_RANGE = 7

-- 터치 기기(키보드 없음)면 모바일 레이아웃
local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

-- 무림 테마 (어두운 칠기 + 금장). 색은 모두 여기서 바꾼다.
local C = {
	bg = Color3.fromRGB(22, 16, 14), -- 하단 바 (먹칠)
	panel = Color3.fromRGB(28, 21, 19), -- 창 바탕
	edge = Color3.fromRGB(206, 162, 84), -- 금장 테두리 (금속 광택 그라데이션이 더해진다)
	edgeDim = Color3.fromRGB(112, 86, 52),
	gold = Color3.fromRGB(240, 198, 112), -- 강조 글씨·테두리 (밝은 금)
	text = Color3.fromRGB(236, 224, 200), -- 상아색 글씨
	textDim = Color3.fromRGB(166, 146, 116),
	hp = Color3.fromRGB(214, 44, 40),
	mp = Color3.fromRGB(38, 118, 232),
	green = Color3.fromRGB(90, 190, 110),
	btn = Color3.fromRGB(78, 26, 22), -- 진홍 옷칠 버튼
	btnOn = Color3.fromRGB(150, 96, 36), -- 선택된 탭·직업 (호박)
	btnText = Color3.fromRGB(250, 230, 184), -- 버튼 글씨
	slot = Color3.fromRGB(42, 33, 29), -- 칸·줄·카드
	inner = Color3.fromRGB(14, 10, 9), -- 로그·안쪽 바탕
	jade = Color3.fromRGB(30, 96, 80),
	outline = Color3.fromRGB(8, 6, 5), -- 글씨 테두리
}


-- 기본 Roblox 채팅창은 끄고, 아래 로그창에 TextChatService 메시지를 보여 준다 (보내기도 TextChatService)
pcall(function()
	TextChatService.ChatWindowConfiguration.Enabled = false
	TextChatService.ChatInputBarConfiguration.Enabled = false
end)

---------------------------------------------------------------------
-- UI 헬퍼
---------------------------------------------------------------------
local function make(className, props, parent)
	local inst = Instance.new(className)
	for k, v in pairs(props) do
		inst[k] = v
	end
	inst.Parent = parent
	return inst
end

local function corner(inst, radius)
	make("UICorner", { CornerRadius = radius or UDim.new(0, 10) }, inst)
end

-- 스킬 아이콘: 종류별 빛나는 타일 색(바탕)과 한자의 빛(테두리)
--   공격 = 불길, 회복 = 비취, 강화 = 쪽빛
local SKILL_COLOR = {
	attack = Color3.fromRGB(214, 78, 26),
	heal = Color3.fromRGB(36, 150, 84),
	buff = Color3.fromRGB(46, 104, 214),
}
local SKILL_GLOW = {
	attack = Color3.fromRGB(255, 180, 70),
	heal = Color3.fromRGB(150, 255, 180),
	buff = Color3.fromRGB(140, 200, 255),
}

-- 위는 밝고 아래는 어두운 칠기 광택
local function shine(inst)
	if inst:FindFirstChildOfClass("UIGradient") then
		return
	end
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 140, 135)),
		}),
	}, inst)
end

-- 금속 광택: 테두리 색에 밝음/어둠 띠를 곱해 금판처럼 보이게 한다
local METAL = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
	ColorSequenceKeypoint.new(0.35, Color3.fromRGB(150, 150, 150)),
	ColorSequenceKeypoint.new(0.6, Color3.fromRGB(245, 245, 245)),
	ColorSequenceKeypoint.new(1, Color3.fromRGB(110, 110, 110)),
})

-- 버튼에 마우스를 올리면 커지고, 누르면 통 눌렸다 튀어오른다
local BOUNCE = TweenInfo.new(0.12, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
local function addBounce(b)
	if b:FindFirstChild("Bounce") then
		return
	end
	local sc = Instance.new("UIScale")
	sc.Name = "Bounce"
	sc.Parent = b
	local function to(v)
		TweenService:Create(sc, BOUNCE, { Scale = v }):Play()
	end
	b.MouseEnter:Connect(function()
		to(1.07)
	end)
	b.MouseLeave:Connect(function()
		to(1)
	end)
	b.MouseButton1Down:Connect(function()
		to(0.9)
	end)
	b.MouseButton1Up:Connect(function()
		to(1.07)
	end)
end

local function stroke(inst, color, thickness)
	local s = make("UIStroke", {
		Color = color,
		Thickness = thickness or 2,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, inst)
	if color == C.edge or color == C.gold then
		make("UIGradient", { Color = METAL, Rotation = 90 }, s)
	end
	return s
end

-- 창 네 귀퉁이 금 장식: ㄱ자 금 꺾쇠 두 줄 + 모서리 마름모
local function ornaments(f)
	for _, p in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
		local sx, sy = p[1] == 0 and 1 or -1, p[2] == 0 and 1 or -1
		for k, len in ipairs({ 22, 12 }) do
			local inset = (k - 1) * 5 - 3
			for _, horiz in ipairs({ true, false }) do
				local bar = make("Frame", {
					Size = horiz and UDim2.new(0, len, 0, k == 1 and 3 or 1) or UDim2.new(0, k == 1 and 3 or 1, 0, len),
					Position = UDim2.new(p[1], sx * inset, p[2], sy * inset),
					AnchorPoint = Vector2.new(p[1], p[2]),
					BackgroundColor3 = k == 1 and C.gold or C.edgeDim,
					BorderSizePixel = 0,
					ZIndex = 30,
				}, f)
				bar:SetAttribute("Ornament", true)
				if k == 1 then
					make("UIGradient", { Color = METAL, Rotation = horiz and 90 or 0 }, bar)
				end
			end
		end
		local gem = make("Frame", {
			Size = UDim2.new(0, 8, 0, 8),
			Position = UDim2.new(p[1], sx * -3, p[2], sy * -3),
			AnchorPoint = Vector2.new(0.5, 0.5),
			Rotation = 45,
			BackgroundColor3 = C.gold,
			BorderSizePixel = 0,
			ZIndex = 31,
		}, f)
		gem:SetAttribute("Ornament", true)
		make("UIStroke", { Color = C.outline, Thickness = 1 }, gem)
	end
end

-- 창 바깥으로 번지는 그림자 (테두리 바깥에만 그려지는 두꺼운 반투명 선 두 겹)
local function dropShadow(f)
	for i, t in ipairs({ { 6, 0.55 }, { 14, 0.82 } }) do
		local ring = make("Frame", {
			Name = "Shadow" .. i,
			Size = UDim2.new(1, 2 * t[1] - 2, 1, 2 * t[1] - 2),
			Position = UDim2.new(0.5, 0, 0.5, 4),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Active = false,
			ZIndex = 0,
		}, f)
		corner(ring, UDim.new(0, 10 + t[1]))
		local st = make("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = t[1], Transparency = t[2] }, ring)
		make("UIGradient", {
			Rotation = 90,
			Transparency = NumberSequence.new(0.35, 0),
		}, st)
	end
end

-- 마우스를 올리면 테두리 위에 금빛 고리가 떠오른다 (원래 테두리는 건드리지 않는다)
local function hoverGlow(b)
	local ring = make("Frame", {
		Name = "HoverGlow",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Active = false,
	}, b)
	local c = b:FindFirstChildOfClass("UICorner")
	if c then
		corner(ring, c.CornerRadius)
	end
	local st = make("UIStroke", { Color = C.gold, Thickness = 2, Transparency = 1 }, ring)
	b.MouseEnter:Connect(function()
		TweenService:Create(st, TweenInfo.new(0.15), { Transparency = 0.15 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(st, TweenInfo.new(0.25), { Transparency = 1 }):Play()
	end)
end

local function makeButton(parent, text, size, position)
	local b = make("TextButton", {
		Size = size,
		Position = position or UDim2.new(0, 0, 0, 0),
		BackgroundColor3 = C.btn,
		BorderSizePixel = 0,
		TextColor3 = C.btnText,
		Font = Enum.Font.GothamBold,
		TextSize = 15,
		Text = text,
		TextStrokeColor3 = C.outline,
		TextStrokeTransparency = 0.35,
	}, parent)
	corner(b, UDim.new(0, 8))
	local st = stroke(b, C.edgeDim, 1.5)
	make("UIGradient", { Color = METAL, Rotation = 90 }, st)
	shine(b)
	if not isMobile then
		hoverGlow(b)
	end
	local hl = make("Frame", {
		Name = "Highlight",
		Size = UDim2.new(1, -12, 0, 1),
		Position = UDim2.new(0, 6, 0, 2),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		Active = false,
	}, b)
	make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }, hl)
	return b
end

local function makeText(parent, text, size, position, props)
	local p = {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Font = Enum.Font.Gotham,
		TextSize = 14,
		Text = text,
	}
	for k, v in pairs(props or {}) do
		p[k] = v
	end
	return make("TextLabel", p, parent)
end

-- DisplayOrder 3: 오른쪽 위 의뢰 추적창(QuestUI, 2) 위에 인벤토리·캐릭터 창이 보이게
local gui = make("ScreenGui", { Name = "GameUI", ResetOnSpawn = false, DisplayOrder = 3, ZIndexBehavior = Enum.ZIndexBehavior.Sibling }, playerGui)
-- 모든 버튼에 통통 튀는 효과
local function hookButton(d)
	if d:IsA("GuiButton") then
		addBounce(d)
	end
end
gui.DescendantAdded:Connect(hookButton)
pcall(function()
	gui.ScreenInsets = Enum.ScreenInsets.DeviceSafeInsets -- 노치/둥근 모서리 피하기
end)

local function makePanel(title, size, position, anchor)
	local f = make("Frame", {
		Size = size,
		Position = position,
		AnchorPoint = anchor or Vector2.new(0, 0),
		BackgroundColor3 = C.panel,
		BackgroundTransparency = 0,
		BorderSizePixel = 0,
		Visible = false,
	}, gui)
	corner(f, UDim.new(0, 6))
	dropShadow(f)
	stroke(f, C.edge, 3)
	shine(f)
	ornaments(f)
	-- 안쪽 가는 테두리 (이중 테)
	local innerLine = make("Frame", {
		Size = UDim2.new(1, -10, 1, -10),
		Position = UDim2.new(0, 5, 0, 5),
		BackgroundTransparency = 1,
		Active = false,
	}, f)
	corner(innerLine, UDim.new(0, 4))
	stroke(innerLine, C.edgeDim, 1)
	-- 제목 띠: 진홍에서 오른쪽으로 사라지는 줄
	local band = make("Frame", {
		Size = UDim2.new(1, -12, 0, 28),
		Position = UDim2.new(0, 6, 0, 3),
		BackgroundColor3 = Color3.fromRGB(120, 28, 24),
		BorderSizePixel = 0,
	}, f)
	corner(band, UDim.new(0, 4))
	make("UIGradient", {
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(0.6, 0.75), NumberSequenceKeypoint.new(1, 1) }),
	}, band)
	-- 제목 아래 금줄 (양끝이 사라지는 금속 띠)
	local underline = make("Frame", {
		Size = UDim2.new(1, -24, 0, 2),
		Position = UDim2.new(0, 12, 0, 32),
		BackgroundColor3 = C.edge,
		BorderSizePixel = 0,
	}, f)
	make("UIGradient", {
		Color = METAL,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) }),
	}, underline)
	local titleGem = make("Frame", {
		Size = UDim2.new(0, 8, 0, 8),
		Position = UDim2.new(0, 17, 0, 17),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = 45,
		BackgroundColor3 = C.gold,
		BorderSizePixel = 0,
	}, f)
	make("UIStroke", { Color = C.outline, Thickness = 1 }, titleGem)
	local titleLabel = makeText(f, title, UDim2.new(1, -64, 0, 26), UDim2.new(0, 28, 0, 4), {
		Font = Enum.Font.GothamBold,
		TextSize = 18,
		TextColor3 = C.gold,
		TextStrokeColor3 = C.outline,
		TextStrokeTransparency = 0.4,
	})
	-- 모바일은 손가락으로 누르기 쉽게 크게
	local close = makeButton(f, "X", isMobile and UDim2.new(0, 34, 0, 34) or UDim2.new(0, 24, 0, 24), isMobile and UDim2.new(1, -40, 0, 1) or UDim2.new(1, -32, 0, 5))
	close.BackgroundColor3 = Color3.fromRGB(130, 30, 26)
	close.TextSize = isMobile and 16 or 13
	corner(close, UDim.new(0.5, 0))
	close.MouseButton1Click:Connect(function()
		f.Visible = false
	end)
	-- 열릴 때 아래에서 살짝 떠오르며 나타난다
	local rest, tw = nil, nil
	f:GetPropertyChangedSignal("Visible"):Connect(function()
		if tw then
			tw:Cancel()
			tw = nil
			if rest then
				f.Position = rest
			end
		end
		if f.Visible then
			rest = f.Position
			f.Position = rest + UDim2.new(0, 0, 0, 18)
			tw = TweenService:Create(f, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = rest })
			tw:Play()
		end
	end)
	return f, titleLabel
end

---------------------------------------------------------------------
-- 아이콘 그리기 (이미지가 있으면 이미지, 없으면 이모지)
---------------------------------------------------------------------
local function clearIcons(button)
	for _, child in ipairs(button:GetChildren()) do
		if child:GetAttribute("IconPart") then
			child:Destroy()
		end
	end
end

-- 무기의 3D 모델(ReplicatedStorage.WeaponModels)을 아이콘처럼 그린다. 모델이 없으면 nil
local WeaponModels = ReplicatedStorage:WaitForChild("WeaponModels", 10)
local ICON_POSE = CFrame.lookAt(Vector3.zero, Vector3.new(1, 1, 0), Vector3.zAxis) -- 날 끝이 오른쪽 위로
local function makeWeaponIcon(parent, def, size, position)
	local template = def and def.model and WeaponModels and WeaponModels:FindFirstChild(def.model)
	local grip = template and template.PrimaryPart and template.PrimaryPart:FindFirstChild("Grip")
	if not grip then
		return nil
	end
	local vp = Instance.new("ViewportFrame")
	vp.BackgroundTransparency = 1
	vp.Size = size
	vp.Position = position
	vp.Ambient = Color3.fromRGB(200, 200, 200)
	vp.LightColor = Color3.fromRGB(255, 245, 230)
	vp.LightDirection = Vector3.new(-1, -1, -1)
	local model = template:Clone()
	ItemData.tintModel(model, def)
	-- 날 끝 방향을 축으로 돌려가며 화면에 가장 넓게 보이는 각도를 고른다 (활이 옆으로 누워 안 보이는 것 방지)
	local parts = {}
	for _, d in ipairs(model:GetDescendants()) do
		if d:IsA("BasePart") then
			table.insert(parts, d)
		end
	end
	local bestPose, bestArea = ICON_POSE, -1
	for step = 0, 5 do
		local pose = ICON_POSE * CFrame.Angles(0, 0, math.rad(step * 30))
		model:PivotTo(pose * grip.CFrame:Inverse())
		local area = 0
		for _, p in ipairs(parts) do
			local s = p.Size
			local cf = p.CFrame
			-- 파트를 화면(XY)에 투영한 대략적 넓이
			local w = math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z
			local h = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
			local d = math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z
			area += w * h / math.max(d, 0.05)
		end
		if area > bestArea then
			bestArea, bestPose = area, pose
		end
	end
	model:PivotTo(bestPose * grip.CFrame:Inverse())
	model.Parent = vp
	-- 화면(월드 축) 기준 범위를 재서 카메라 거리를 맞춘다
	local lo, hi = Vector3.one * math.huge, -Vector3.one * math.huge
	for _, p in ipairs(parts) do
		local s = p.Size / 2
		for _, sx in ipairs({ -1, 1 }) do
			for _, sy in ipairs({ -1, 1 }) do
				for _, sz in ipairs({ -1, 1 }) do
					local c = p.CFrame:PointToWorldSpace(Vector3.new(s.X * sx, s.Y * sy, s.Z * sz))
					lo, hi = lo:Min(c), hi:Max(c)
				end
			end
		end
	end
	local center, ext = (lo + hi) / 2, hi - lo
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	local radius = math.max(ext.X, ext.Y) * 0.5
	local dist = radius / math.tan(math.rad(15)) * 1.05 + ext.Z * 0.5
	cam.CFrame = CFrame.lookAt(center + Vector3.new(0, 0, dist), center)
	cam.Parent = vp
	vp.CurrentCamera = cam
	vp.Parent = parent
	return vp
end

local function drawItem(button, def, caption, iconSize, captionSize)
	clearIcons(button)
	button.Text = ""

	local hasCaption = caption ~= nil and caption ~= ""
	local iconHeight = hasCaption and 0.62 or 1

	local vp = not def.image and makeWeaponIcon(button, def, UDim2.new(1, -4, iconHeight, -4), UDim2.new(0, 2, 0, 2))
	if vp then
		vp:SetAttribute("IconPart", true)
	elseif def.image then
		local img = make("ImageLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -8, iconHeight, -6),
			Position = UDim2.new(0, 4, 0, 3),
			Image = def.image,
			ScaleType = Enum.ScaleType.Fit,
		}, button)
		img:SetAttribute("IconPart", true)
	else
		local icon = make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, 0, iconHeight, 0),
			Text = def.icon or "?",
			TextSize = iconSize,
			Font = Enum.Font.Gotham,
			TextColor3 = Color3.new(1, 1, 1),
		}, button)
		icon:SetAttribute("IconPart", true)
	end

	if hasCaption then
		local cap = make("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.new(1, -4, 1 - iconHeight, 0),
			Position = UDim2.new(0, 2, iconHeight, 0),
			Text = caption,
			TextSize = captionSize,
			TextWrapped = true,
			TextTruncate = Enum.TextTruncate.AtEnd,
			Font = Enum.Font.Gotham,
			TextColor3 = C.text,
		}, button)
		cap:SetAttribute("IconPart", true)
	end
end

---------------------------------------------------------------------
-- 하단 바
---------------------------------------------------------------------
local BAR_HEIGHT = isMobile and 118 or 156
local ORB = isMobile and 64 or 84

local bar = make("Frame", {
	Size = UDim2.new(1, 0, 0, BAR_HEIGHT),
	Position = UDim2.new(0, 0, 1, -BAR_HEIGHT),
	BackgroundColor3 = C.bg,
	BackgroundTransparency = 0.04,
	BorderSizePixel = 0,
}, gui)
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 220)),
		ColorSequenceKeypoint.new(0.18, Color3.fromRGB(190, 170, 160)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(70, 64, 62)),
	}),
}, bar)
-- 하단 바 가운데가 은은하게 밝은 칠기 광
local barSheen = make("Frame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(120, 40, 30),
	BackgroundTransparency = 0.82,
	BorderSizePixel = 0,
}, bar)
make("UIGradient", {
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }),
}, barSheen)
-- 위쪽 금테 (두 줄)
for i, y in ipairs({ 0, 5 }) do
	local trim = make("Frame", {
		Size = UDim2.new(1, 0, 0, i == 1 and 3 or 1),
		Position = UDim2.new(0, 0, 0, y),
		BackgroundColor3 = i == 1 and C.edge or C.edgeDim,
		BorderSizePixel = 0,
	}, bar)
	make("UIGradient", { Color = METAL }, trim)
end

-- 창이 하단 바(경험치 바)를 가리지 않도록, 화면이 작으면 창 전체를 줄인다
-- 모바일: 화면 높이가 낮아서 하단 바 위에만 맞추면 글씨가 9px까지 작아진다.
--   대신 Roblox 상단 바(메뉴 버튼) 아래부터 화면 끝까지 쓰고, 창이 열려 있는 동안은 하단 바를 덮는다.
--   (창 제목이 왼쪽 위 Roblox 메뉴 버튼에 가려지지 않게 위쪽도 피한다)
local function fitPanel(panel, panelHeight)
	local scale = make("UIScale", {}, panel)
	local base = panel.Position
	local GuiService = game:GetService("GuiService")
	local function update()
		if isMobile then
			local top = math.max(GuiService.TopbarInset.Height, 0)
			local available = gui.AbsoluteSize.Y - top - 8
			scale.Scale = math.clamp(available / panelHeight, 0.5, 1)
			if not panel.Visible then
				panel.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + top - 2)
			end
		else
			-- PC도 Roblox 상단 바(메뉴·톱니 버튼) 아래부터: 창 제목이 버튼에 가리지 않게
			local top = math.max(GuiService.TopbarInset.Height - 6, 0)
			local available = gui.AbsoluteSize.Y - BAR_HEIGHT - 12 - top
			scale.Scale = math.clamp(available / panelHeight, 0.5, 1)
			if not panel.Visible then
				panel.Position = UDim2.new(base.X.Scale, base.X.Offset, base.Y.Scale, base.Y.Offset + top)
			end
		end
	end
	update()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	if isMobile then
		panel.ZIndex = 20 -- 하단 바·단축창 위로
	end
end

local function makeOrb(position, color)
	-- 뒤에서 은은하게 번지는 색 후광
	local halo = make("Frame", {
		Size = UDim2.new(0, ORB + 26, 0, ORB + 26),
		Position = position + UDim2.new(0, -13, 0, -13),
		BackgroundColor3 = color,
		BackgroundTransparency = 0.78,
		BorderSizePixel = 0,
	}, bar)
	corner(halo, UDim.new(0.5, 0))
	make("UIGradient", {
		Rotation = 90,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 0.7) }),
	}, halo)
	-- 바깥 테두리(금색) + 안쪽은 둥글게 잘리는 CanvasGroup
	local holder = make("Frame", {
		Size = UDim2.new(0, ORB, 0, ORB),
		Position = position,
		BackgroundTransparency = 1,
	}, bar)
	corner(holder, UDim.new(0.5, 0))
	stroke(holder, C.edge, 5)
	-- 바깥 금테 두 겤 + 위아래 장식
	local ring = make("Frame", {
		Size = UDim2.new(1, 12, 1, 12),
		Position = UDim2.new(0, -6, 0, -6),
		BackgroundTransparency = 1,
	}, holder)
	corner(ring, UDim.new(0.5, 0))
	stroke(ring, C.edgeDim, 1)
	for _, y in ipairs({ 0, 1 }) do
		make("TextLabel", {
			Size = UDim2.new(0, 16, 0, 16),
			Position = UDim2.new(0.5, 0, y, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Text = "◆",
			TextSize = 15,
			Font = Enum.Font.GothamBold,
			TextColor3 = C.gold,
			TextStrokeColor3 = C.outline,
			TextStrokeTransparency = 0.2,
			ZIndex = 6,
		}, holder)
	end
	local orb = make("CanvasGroup", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = C.outline,
		BorderSizePixel = 0,
	}, holder)
	corner(orb, UDim.new(0.5, 0))
	local fill = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = color,
		BorderSizePixel = 0,
	}, orb)
	shine(fill)
	-- 액체 수면: 채움 윗변을 따라 밝은 선
	make("Frame", {
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
	}, fill)
	-- 사탕처럼 반짝이는 하이라이트
	local gloss = make("Frame", {
		Size = UDim2.new(0.5, 0, 0.22, 0),
		Position = UDim2.new(0.25, 0, 0.08, 0),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.82,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, orb)
	corner(gloss, UDim.new(0.5, 0))
	local text = makeText(orb, "", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), {
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBold,
		TextSize = isMobile and 13 or 16,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = C.outline,
		TextStrokeTransparency = 0,
		ZIndex = 3,
	})
	return fill, text
end

local orbY = (BAR_HEIGHT - ORB) / 2
local hpFill, hpText = makeOrb(UDim2.new(0, 6, 0, orbY), C.hp)
-- 체력 30% 이하: 화면 가장자리 붉은 맥동
do
	local vignette = make("Frame", {
		Name = "LowHpVignette",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Visible = false,
		ZIndex = 0,
		Active = false,
	}, gui)
	for _, d in ipairs({ { 0, 0, 1, 0.18, 90, false }, { 0, 0.82, 1, 0.18, 90, true }, { 0, 0, 0.12, 1, 0, false }, { 0.88, 0, 0.12, 1, 0, true } }) do
		local e = make("Frame", {
			Position = UDim2.new(d[1], 0, d[2], 0),
			Size = UDim2.new(d[3], 0, d[4], 0),
			BackgroundColor3 = Color3.fromRGB(170, 0, 10),
			BorderSizePixel = 0,
			Active = false,
		}, vignette)
		make("UIGradient", { Rotation = d[5], Transparency = NumberSequence.new(d[6] and 1 or 0.35, d[6] and 0.35 or 1) }, e)
	end
	local pulse
	hpFill:GetPropertyChangedSignal("Size"):Connect(function()
		local low = hpFill.Size.Y.Scale < 0.3 and hpFill.Size.Y.Scale > 0
		vignette.Visible = low
		if low and not pulse then
			local t = 0
			pulse = game:GetService("RunService").Heartbeat:Connect(function(dt)
				t += dt
				local a = 0.35 + 0.35 * (0.5 + 0.5 * math.sin(t * 5))
				for _, e in ipairs(vignette:GetChildren()) do
					e.BackgroundTransparency = a
				end
			end)
		elseif not low and pulse then
			pulse:Disconnect()
			pulse = nil
		end
	end)
end
local mpFill, mpText = makeOrb(
	isMobile and UDim2.new(0, 6 + ORB + 6, 0, orbY) or UDim2.new(1, -324, 0, 40), -- 단축창이 5칸으로 넓어져 44px 왼쪽으로
	C.mp
)

local center = make("Frame", {
	Position = UDim2.new(0, isMobile and (6 + 2 * ORB + 14) or 104, 0, isMobile and 6 or 10),
	-- 폭이 좁은 폰(iPhone SE 등 가로 667pt)에서는 단축창 칸을 40으로 줄인다 (아래 HOT_SIZE와 같은 조건)
	Size = isMobile and UDim2.new(1, -(6 + 2 * ORB + 14 + ((function()
		-- 화면 폭은 스크립트가 막 돌 때 아직 0일 수 있어 잠깐 기다렸다 잰다. 결과는 아래 단축창·버튼이 같이 쓴다
		local cam = workspace.CurrentCamera
		for _ = 1, 40 do
			if cam.ViewportSize.X > 10 then
				break
			end
			task.wait(0.05)
		end
		script:SetAttribute("Narrow", cam.ViewportSize.X > 10 and cam.ViewportSize.X < 780)
		return script:GetAttribute("Narrow")
	end)() and 317 or 347)), 1, -12) or UDim2.new(1, -444, 1, -20),
	BackgroundTransparency = 1,
}, bar)

-- 경험치 바
local expBack = make("Frame", {
	Size = UDim2.new(1, 0, 0, isMobile and 14 or 16),
	BackgroundColor3 = C.outline,
	BorderSizePixel = 0,
}, center)
corner(expBack, UDim.new(0.5, 0))
stroke(expBack, C.gold, 2)
local expFill = make("Frame", {
	Size = UDim2.new(0, 0, 1, 0),
	BackgroundColor3 = C.gold,
	BorderSizePixel = 0,
}, expBack)
corner(expFill, UDim.new(0.5, 0))
shine(expFill)
for i = 1, 9 do
	make("Frame", {
		Size = UDim2.new(0, 1, 1, -6),
		Position = UDim2.new(i / 10, 0, 0, 3),
		BackgroundColor3 = C.edgeDim,
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		ZIndex = 2,
	}, expBack)
end
local expShimmer = make("Frame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BackgroundTransparency = 0.3,
	BorderSizePixel = 0,
}, expFill)
corner(expShimmer, UDim.new(0.5, 0))
local expShimmerGrad = make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.42, 1), NumberSequenceKeypoint.new(0.5, 0.3),
		NumberSequenceKeypoint.new(0.58, 1), NumberSequenceKeypoint.new(1, 1),
	}),
	Offset = Vector2.new(-1, 0),
}, expShimmer)
task.spawn(function()
	while expShimmer.Parent do
		expShimmerGrad.Offset = Vector2.new(-1, 0)
		local t = TweenService:Create(expShimmerGrad, TweenInfo.new(1.6, Enum.EasingStyle.Sine), { Offset = Vector2.new(1, 0) })
		t:Play()
		t.Completed:Wait()
		task.wait(2.5)
	end
end)
local expText = makeText(expBack, "Lv.1", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), {
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 13,
	Font = Enum.Font.GothamBold,
	TextColor3 = Color3.new(1, 1, 1),
	TextStrokeColor3 = C.outline,
	TextStrokeTransparency = 0,
	ZIndex = 3,
})

-- 버튼 줄 (가운데에 플레이어 공격 버튼)
local buttonRow = make("Frame", {
	Position = UDim2.new(0, 0, 0, isMobile and 18 or 22),
	Size = UDim2.new(1, 0, 0, isMobile and 30 or 32),
	BackgroundTransparency = 1,
}, center)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Center,
	Padding = UDim.new(0, isMobile and 3 or 8),
}, buttonRow)

local btnH = isMobile and 28 or 30
local invButton = makeButton(buttonRow, isMobile and "가방" or "인벤토리 (I)", UDim2.new(0, isMobile and 46 or 100, 0, btnH))
-- PK(플레이어 공격) 문장: 하단 바 가운데 위로 솟은 장식. 누르면 PK 모드 켜기/끄기
--   꺼짐: 어두운 쇠 문장 / 켜짐: 진홍으로 달아오르고 테두리에 빛이 돈다
local PK_SIZE = isMobile and 60 or 84
local pkHolder = make("Frame", {
	Name = "PkEmblem",
	Size = UDim2.new(0, PK_SIZE * 2.6, 0, PK_SIZE),
	Position = UDim2.new(0.5, 0, 0, -PK_SIZE - (isMobile and 0 or 4)),
	AnchorPoint = Vector2.new(0.5, 0),
	BackgroundTransparency = 1,
	ZIndex = 20,
}, center)
-- 양쪽 날개 (금 띠 + 끝 장식)
for _, side in ipairs({ -1, 1 }) do
	local wing = make("Frame", {
		Size = UDim2.new(0, PK_SIZE * 0.82, 0, 4),
		Position = UDim2.new(0.5, side * PK_SIZE * 0.36, 0.62, 0),
		AnchorPoint = Vector2.new(side == -1 and 1 or 0, 0.5),
		BackgroundColor3 = C.edge,
		BorderSizePixel = 0,
		ZIndex = 20,
	}, pkHolder)
	make("UIGradient", {
		Color = METAL,
		Rotation = 90,
		Transparency = NumberSequence.new(side == -1 and 0.6 or 0, side == -1 and 0 or 0.6),
	}, wing)
	make("TextLabel", {
		Size = UDim2.new(0, 16, 0, 16),
		Position = UDim2.new(side == -1 and 0 or 1, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Text = "◆",
		TextSize = 14,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.gold,
		ZIndex = 21,
	}, wing)
end
local pkGlow = make("Frame", {
	Size = UDim2.new(0, PK_SIZE * 1.15, 0, PK_SIZE * 1.15),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(255, 40, 70),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	ZIndex = 20,
}, pkHolder)
corner(pkGlow, UDim.new(0.5, 0))
make("UIGradient", {
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.2), NumberSequenceKeypoint.new(1, 1) }),
	Rotation = 90,
}, pkGlow)
local pkOuter = make("Frame", {
	Size = UDim2.new(0, PK_SIZE * 0.7, 0, PK_SIZE * 0.7),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	Rotation = 45,
	BackgroundColor3 = Color3.fromRGB(36, 28, 26),
	BorderSizePixel = 0,
	ZIndex = 22,
}, pkHolder)
corner(pkOuter, UDim.new(0, 6))
stroke(pkOuter, C.edge, 3)
shine(pkOuter)
local pkInner = make("Frame", {
	Size = UDim2.new(0.72, 0, 0.72, 0),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = Color3.fromRGB(58, 50, 46),
	BorderSizePixel = 0,
	ZIndex = 23,
}, pkOuter)
corner(pkInner, UDim.new(0, 4))
make("UIGradient", {
	Rotation = 45,
	Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(90, 90, 90)),
}, pkInner)
local pkRing = make("UIStroke", {
	Color = Color3.fromRGB(255, 150, 160),
	Thickness = 2,
	Transparency = 1,
}, pkInner)
local pkRingGrad = make("UIGradient", {
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.45, 1),
		NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(0.55, 1), NumberSequenceKeypoint.new(1, 1),
	}),
}, pkRing)
local pkGlyph = make("TextLabel", {
	Size = UDim2.new(0, PK_SIZE * 0.5, 0, PK_SIZE * 0.32),
	Position = UDim2.new(0.5, 0, 0.44, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Text = "殺",
	TextScaled = true,
	Font = Enum.Font.GothamBlack,
	TextColor3 = Color3.fromRGB(140, 128, 116),
	TextStrokeColor3 = Color3.new(0, 0, 0),
	TextStrokeTransparency = 0.6,
	ZIndex = 25,
}, pkHolder)
local pkStatus = make("TextLabel", {
	Size = UDim2.new(0, PK_SIZE * 0.6, 0, 12),
	Position = UDim2.new(0.5, 0, 0.7, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Text = "PK OFF",
	TextSize = isMobile and 9 or 11,
	Font = Enum.Font.GothamBlack,
	TextColor3 = C.textDim,
	TextStrokeColor3 = C.outline,
	TextStrokeTransparency = 0.2,
	ZIndex = 25,
}, pkHolder)
local pvpButton = make("TextButton", {
	Name = "PkButton",
	Size = UDim2.new(0, PK_SIZE * 0.86, 0, PK_SIZE * 0.86),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundTransparency = 1,
	Text = "",
	ZIndex = 26,
}, pkHolder)
corner(pvpButton, UDim.new(0.5, 0))

local pkAnim = nil
local function setPkVisual(on)
	pkInner.BackgroundColor3 = on and Color3.fromRGB(176, 22, 44) or Color3.fromRGB(58, 50, 46)
	pkGlyph.TextColor3 = on and Color3.fromRGB(255, 238, 226) or Color3.fromRGB(140, 128, 116)
	pkGlyph.TextStrokeColor3 = on and Color3.fromRGB(255, 60, 90) or Color3.new(0, 0, 0)
	pkGlyph.TextStrokeTransparency = on and 0.15 or 0.6
	pkStatus.Text = on and "PK ON" or "PK OFF"
	pkStatus.TextColor3 = on and Color3.fromRGB(255, 120, 130) or C.textDim
	pkRing.Transparency = on and 0 or 1
	if on and not pkAnim then
		local t = 0
		pkAnim = game:GetService("RunService").Heartbeat:Connect(function(dt)
			t += dt
			pkRingGrad.Rotation = (t * 200) % 360
			pkGlow.BackgroundTransparency = 0.68 + 0.18 * math.sin(t * 4)
		end)
	elseif not on and pkAnim then
		pkAnim:Disconnect()
		pkAnim = nil
		pkGlow.BackgroundTransparency = 1
	end
end
local charButton = makeButton(buttonRow, isMobile and "캐릭터" or "캐릭터 (C)", UDim2.new(0, isMobile and 54 or 100, 0, btnH))
local skillButton = makeButton(buttonRow, isMobile and "스킬" or "스킬 (K)", UDim2.new(0, isMobile and 42 or 90, 0, btnH))
-- 지도 버튼: 지도 창은 WorldMapUI가 그리고, 여기서는 열기 신호만 보낸다
local mapButton = makeButton(buttonRow, isMobile and "지도" or "지도 (M)", UDim2.new(0, isMobile and 42 or 90, 0, btnH))
if not isMobile then
	for _, pair in ipairs({ { invButton, "囊", "인벤토리 (I)" }, { charButton, "人", "캐릭터 (C)" }, { skillButton, "技", "스킬 (K)" }, { mapButton, "圖", "지도 (M)" } }) do
		local b = pair[1]
		b.RichText = true
		b.Text = string.format('<font color="#f0c670">%s</font>  %s', pair[2], pair[3])
		b.Size = b.Size + UDim2.new(0, 18, 0, 0)
	end
end
-- 남은 능력치 포인트 알림: 캐릭터 버튼 왼쪽 위에 붉은 점과 숫자 (레벨 업하고 포인트를 안 찍는 사람이 많다)
-- (이 파일은 지역 변수 레지스터가 200개 한도에 닿아 있어서 do 블록 안에서 만들고, 상태 수신은 플레이어 속성 StatPoints로 전한다)
do
	local badge = make("TextLabel", {
		Name = "StatBadge",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0, 6, 0, 4), -- 왼쪽 위 (오른쪽 위는 PK 문양에 가린다)
		Size = UDim2.fromOffset(18, 18),
		BackgroundColor3 = Color3.fromRGB(200, 40, 34),
		Font = Enum.Font.GothamBlack,
		TextSize = 11,
		TextColor3 = Color3.new(1, 1, 1),
		Text = "",
		Visible = false,
		ZIndex = (charButton.ZIndex or 1) + 2,
	}, charButton)
	corner(badge, UDim.new(0.5, 0))
	make("UIStroke", { Color = Color3.fromRGB(255, 220, 160), Thickness = 1.2 }, badge)
	badge:SetAttribute("TrSkip", true)
	player:GetAttributeChangedSignal("StatPoints"):Connect(function()
		local n = player:GetAttribute("StatPoints") or 0
		badge.Visible = n > 0
		badge.Text = n > 99 and "99+" or tostring(n)
	end)
end
mapButton.MouseButton1Click:Connect(function()
	local ui = script.Parent:FindFirstChild("WorldMapUI")
	local ev = ui and ui:FindFirstChild("ToggleMap")
	if ev then
		ev:Fire()
	end
end)
local chatButton
if isMobile then
	invButton.TextSize, charButton.TextSize, skillButton.TextSize = 12, 12, 12
	mapButton.TextSize = 12
	chatButton = makeButton(buttonRow, "채팅", UDim2.new(0, 42, 0, btnH))
	chatButton.TextSize = 12
	-- 좁은 폰: 버튼 다섯 개가 가운데 칸 폭을 넘어 구슬·단축창 위로 삐져나오지 않게 칸 폭에 맞춰 나눈다
	if script:GetAttribute("Narrow") then
		for _, b in ipairs({ invButton, charButton, skillButton, mapButton, chatButton }) do
			b.Size = UDim2.new(0.2, -3, 0, btnH)
			b.TextSize = 11 -- 칸 폭 약 37px: "캐릭터" 세 글자가 11pt로 들어간다
		end
	end
end

-- 로그 + 채팅 입력
local logFrame = make("Frame", {
	Position = UDim2.new(0, 0, 0, isMobile and 52 or 58),
	Size = UDim2.new(1, 0, 1, isMobile and -52 or -58),
	BackgroundColor3 = C.inner,
	BackgroundTransparency = 0.6,
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, center)
corner(logFrame, UDim.new(0, 6))
make("UIStroke", { Color = C.edgeDim, Thickness = 1, Transparency = 0.35 }, logFrame)
make("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new(0.2, 0),
}, logFrame)

local logLabel = makeText(logFrame, "", UDim2.new(1, -12, 1, -34), UDim2.new(0, 6, 0, 3), {
	TextYAlignment = Enum.TextYAlignment.Bottom,
	TextWrapped = true,
	TextSize = 13,
	RichText = true,
})

local chatBox = make("TextBox", {
	Size = UDim2.new(1, -12, 0, 24),
	Position = UDim2.new(0, 6, 1, -28),
	BackgroundColor3 = C.inner,
	BorderSizePixel = 0,
	TextColor3 = C.text,
	PlaceholderText = "Enter 키를 눌러 채팅",
	PlaceholderColor3 = C.textDim,
	ClearTextOnFocus = false,
	Text = "",
	Font = Enum.Font.Gotham,
	TextSize = 14,
	TextXAlignment = Enum.TextXAlignment.Left,
}, logFrame)
corner(chatBox, UDim.new(0, 6))
make("UIStroke", { Color = C.edgeDim, Thickness = 1, Transparency = 0.5 }, chatBox)
make("UIPadding", { PaddingLeft = UDim.new(0, 8) }, chatBox)

local MAX_LOG_LINES = isMobile and 3 or 4
if isMobile then
	-- 모바일: 채팅 입력칸은 평소에 숨기고 "채팅" 버튼을 누르면 나타난다
	chatBox.Visible = false
	logLabel.Size = UDim2.new(1, -10, 1, -6)
	logLabel.TextSize = 12
end

local function escapeRich(s)
	return (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local logLines = {}

local function pushLog(richLine)
	-- 같은 알림이 연달아 오면 줄을 늘리지 않고 "×2, ×3"으로 센다 (안전지대·MP 부족 같은 알림이 채팅창을 덮지 않게)
	if #logLines > 0 and logLines.last == richLine then
		logLines.rep = (logLines.rep or 1) + 1
		logLines[#logLines] = richLine .. ' <font color="#a89880">×' .. logLines.rep .. "</font>"
	else
		logLines.last, logLines.rep = richLine, 1
		table.insert(logLines, richLine)
		if #logLines > MAX_LOG_LINES then
			table.remove(logLines, 1)
		end
	end
	logLabel.Text = table.concat(logLines, "\n")
	-- 긴 줄이 접히거나 칸이 낮으면 맨 윗줄이 반쯤 잘려 보였다: 칸에 다 들어갈 때까지 오래된 줄부터 뺀다
	while not logLabel.TextFits and #logLines > 1 do
		table.remove(logLines, 1)
		logLabel.Text = table.concat(logLines, "\n")
	end
end

-- 알림 줄은 한 줄씩 번역한다 (해외 유저). 채팅 줄(플레이어가 쓴 글)은 번역하지 않는다 → Roblox 채팅 번역에 맡김
local Tr = require(ReplicatedStorage:WaitForChild("Tr"))
logLabel.AutoLocalize = false
logLabel:SetAttribute("TrSkip", true) -- 여러 줄이 합쳐진 글자라 통째로 번역하지 않는다

local function addLog(text)
	pushLog(escapeRich(Tr.t(text)))
end

notifyRemote.OnClientEvent:Connect(addLog)

-- 채팅: TextChatService의 기본 채널(RBXGeneral)로 보내고 받는다.
--   필터링·나이 확인·보호자 채팅 설정은 Roblox가 처리한다 (Roblox 규정상 플레이어 사이 채팅은 TextChatService 필수).
--   기본 채팅 창·입력줄은 끄고(장소 설정) 이 로그창에 보여 준다. 말풍선(BubbleChat)은 그대로 쓴다.
local IS_STUDIO = RunService:IsStudio()
local function generalChannel()
	local channels = TextChatService:FindFirstChild("TextChannels")
	return channels and channels:FindFirstChild("RBXGeneral")
end
-- 내가 이 채널에서 말할 수 있는가 (나이 확인을 안 했거나 채팅이 막힌 계정은 false)
local function canSend()
	local ch = generalChannel()
	if not ch then
		return false
	end
	for _, src in ipairs(ch:GetChildren()) do
		if src:IsA("TextSource") and src.UserId == player.UserId then
			return src.CanSend
		end
	end
	return false
end
local function refreshChatHint()
	chatBox.PlaceholderText = canSend() and "Enter 키를 눌러 채팅" or "채팅을 쓸 수 없습니다 (Roblox 채팅 설정·나이 확인)"
end
task.spawn(function()
	while true do -- 채널·권한은 접속 뒤에 생기거나 바뀔 수 있다
		refreshChatHint()
		task.wait(3)
	end
end)
TextChatService.MessageReceived:Connect(function(msg)
	local src = msg.TextSource
	if not src then
		return
	end
	local who = Players:GetPlayerByUserId(src.UserId)
	-- msg.Text는 Roblox가 이미 필터링하고 RichText 기호를 이스케이프한 글이다
	pushLog(string.format('<font color="#f0c670">%s</font>: %s', escapeRich(who and who.DisplayName or "?"), msg.Text))
end)

-- Enter로 채팅창을 열고, 다시 Enter로 전송한다
chatBox.FocusLost:Connect(function(enterPressed)
	local text = chatBox.Text:match("^%s*(.-)%s*$")
	if enterPressed and text ~= "" then
		if IS_STUDIO and text:sub(1, 1) == "/" then
			chatSendRemote:FireServer(text) -- Studio 시험용 개발 명령
		elseif canSend() then
			local ch = generalChannel()
			if ch then
				task.spawn(function()
					pcall(function()
						ch:SendAsync(text)
					end)
				end)
			end
		else
			addLog("채팅을 쓸 수 없는 계정입니다. Roblox 채팅 설정과 나이 확인을 확인해 주세요.")
		end
	end
	chatBox.Text = ""
	if isMobile then
		chatBox.Visible = false
	end
end)

-- 안전지대 표시
local safeLabel = makeText(gui, '<font color="#f0c670">安</font>  안전지대', UDim2.new(0, 160, 0, 26), UDim2.new(1, -170, 1, -BAR_HEIGHT - 32), {
	BackgroundColor3 = C.jade,
	BackgroundTransparency = 0.15,
	TextColor3 = Color3.fromRGB(190, 255, 230),
	TextXAlignment = Enum.TextXAlignment.Center,
	Font = Enum.Font.GothamBold,
	RichText = true,
	TextStrokeColor3 = C.outline,
	TextStrokeTransparency = 0.5,
	Visible = false,
})
corner(safeLabel, UDim.new(0, 13))
stroke(safeLabel, C.edge, 1.5)
shine(safeLabel)
if isMobile then
	safeLabel.Position = UDim2.new(0, 8, 1, -BAR_HEIGHT - 28)
end

-- 버프 표시: 아이콘 칸 (스킬 글자 + 남은 초 + 남은 시간 게이지). 예전에는 작은 초록 글씨 한 줄이라 잘 안 보였다
local buffLabel = make("Frame", {
	Name = "Buffs",
	Size = UDim2.new(0, 330, 0, 46),
	Position = UDim2.new(1, -340, 1, -BAR_HEIGHT - 84), -- 안전지대 표시(오른쪽 아래) 위
	BackgroundTransparency = 1,
}, gui)
make("UIListLayout", {
	FillDirection = Enum.FillDirection.Horizontal,
	HorizontalAlignment = Enum.HorizontalAlignment.Right,
	VerticalAlignment = Enum.VerticalAlignment.Bottom,
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 5),
}, buffLabel)
if isMobile then
	buffLabel.Position = UDim2.new(0, 8, 1, -BAR_HEIGHT - 76)
	buffLabel:FindFirstChildOfClass("UIListLayout").HorizontalAlignment = Enum.HorizontalAlignment.Left
end

---------------------------------------------------------------------
-- 공용 상태
---------------------------------------------------------------------
local lastState = nil
local currentJob = nil
local target = nil -- 몬스터 또는 플레이어 캐릭터 Model
-- 사냥 모드 (모바일 공격 버튼): 잡은 뒤 근처(30스터드) 다음 몬스터를 자동으로 노린다. 중지를 누르면 끝
local huntMode = false
local HUNT_RADIUS = 30
local pickupTarget = nil -- 바닥 아이템 Part
local pvpOn = false

---------------------------------------------------------------------
-- 스킬 단축창 (오른쪽 하단, 10칸 = F1~F10, 5칸 2줄). 물약은 HP·MP 구슬에 붙은 버튼으로 따로 (아래)
---------------------------------------------------------------------
-- 모바일은 손가락 크기에 맞춰 46px (권장 최소 44px)
local HOT_SIZE, HOT_GAP = isMobile and (script:GetAttribute("Narrow") and 40 or 46) or 40, isMobile and 3 or 4
local hotbar = make("Frame", {
	Size = UDim2.new(0, 5 * (HOT_SIZE + HOT_GAP) - HOT_GAP, 0, 2 * (HOT_SIZE + HOT_GAP) - HOT_GAP),
	-- 모바일은 오른쪽 아래 점프 버튼을 피해 왼쪽으로 띄운다
	Position = UDim2.new(1, -((isMobile and 112 or 10) + 5 * (HOT_SIZE + HOT_GAP) - HOT_GAP), 0, isMobile and 12 or 40),
	BackgroundTransparency = 1,
}, bar)

local skillTip = makeText(gui, "", UDim2.new(0, 250, 0, 64), UDim2.new(1, -260, 1, -BAR_HEIGHT - 70), {
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.1,
	TextWrapped = true,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 12,
	Visible = false,
})
corner(skillTip, UDim.new(0, 6))
stroke(skillTip, C.edge, 1)
make("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingTop = UDim.new(0, 4), PaddingRight = UDim.new(0, 6) }, skillTip)

local hotSlots = {}
local cooldownByEntry = {} -- [단축창 항목] = 재사용 가능 시각

for i = 1, 10 do
	local col = (i - 1) % 5
	local row = math.floor((i - 1) / 5)
	local b = make("TextButton", {
		Size = UDim2.new(0, HOT_SIZE, 0, HOT_SIZE),
		Position = UDim2.new(0, col * (HOT_SIZE + HOT_GAP), 0, row * (HOT_SIZE + HOT_GAP)),
		BackgroundColor3 = C.slot,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = true,
	}, hotbar)
	corner(b, UDim.new(0, 4))
	stroke(b, C.edge, 1.5)
	shine(b)

	-- 스킬이면 종류별 빛나는 바탕 타일
	local tile = make("Frame", {
		Size = UDim2.new(1, -4, 1, -4),
		Position = UDim2.new(0, 2, 0, 2),
		BorderSizePixel = 0,
		Visible = false,
	}, b)
	corner(tile, UDim.new(0, 3))
	make("UIGradient", {
		Rotation = 60,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170, 170, 170)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 40)),
		}),
	}, tile)

	local icon = make("TextLabel", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 22,
		Font = Enum.Font.Gotham,
		TextColor3 = Color3.new(1, 1, 1),
	}, b)
	local image = make("ImageLabel", {
		Size = UDim2.new(1, -6, 1, -6),
		Position = UDim2.new(0, 3, 0, 3),
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		Visible = false,
	}, b)
	make("TextLabel", {
		Size = UDim2.new(0, 16, 0, 12),
		Position = UDim2.new(0, 2, 0, 0),
		BackgroundTransparency = 1,
		Text = "F" .. i,
		Visible = not isMobile, -- 모바일엔 F키가 없다
		TextSize = 10,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 3,
	}, b)
	local countLabel = make("TextLabel", {
		Size = UDim2.new(1, -3, 0, 12),
		Position = UDim2.new(0, 0, 1, -13),
		BackgroundTransparency = 1,
		Text = "",
		TextSize = 11,
		Font = Enum.Font.GothamBold,
		TextColor3 = C.text,
		TextStrokeTransparency = 0.4,
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 3,
	}, b)
	local cover = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 5, -- 재사용 막(sweep, 4)보다 위: 예전에는 같은 층이라 나중에 만든 막이 숫자를 덮어 잘 안 보였다
	}, b)
	corner(cover, UDim.new(0, 4))
	cover.BackgroundTransparency = 0.65
	-- 재사용 대기: 아래에서 위로 줄어드는 어두운 막
	local sweep = make("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, 0),
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 4,
	}, b)
	corner(sweep, UDim.new(0, 4))
	-- 준비 완료 번쩍임
	local ready = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = C.gold,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, b)
	corner(ready, UDim.new(0, 4))
	local coverText = makeText(cover, "", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), {
		TextXAlignment = Enum.TextXAlignment.Center,
		Font = Enum.Font.GothamBlack,
		TextSize = 20,
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeColor3 = C.outline,
		TextStrokeTransparency = 0,
		ZIndex = 5,
	})

	hotSlots[i] = {
		button = b, icon = icon, image = image, countLabel = countLabel, tile = tile,
		cover = cover, coverText = coverText, sweep = sweep, ready = ready,
		entry = nil, skill = nil, itemId = nil, count = 0, coverShown = "",
	}
end

local useSlot -- 아래에서 정의

for i, slot in ipairs(hotSlots) do
	slot.button.MouseButton1Click:Connect(function()
		useSlot(i)
	end)
	if not isMobile then
		slot.button.MouseEnter:Connect(function()
			local sk = slot.skill
			if sk then
				skillTip.Text = string.format("%s  (Lv.%d)\nMP %d · 재사용 %d초\n%s", sk.name, sk.level, sk.mp, sk.cooldown, sk.desc or "")
				skillTip.Visible = true
			elseif slot.itemId then
				local def = ItemData.items[slot.itemId]
				skillTip.Text = def.name .. "\n보유: " .. slot.count
				skillTip.Visible = true
			end
		end)
		slot.button.MouseLeave:Connect(function()
			skillTip.Visible = false
		end)
	end
end

local function countItem(itemId)
	local n = 0
	if lastState then
		for _, it in ipairs(lastState.inventory) do
			if it.id == itemId then
				n += it.count or 1
			end
		end
	end
	return n
end

local function findSkillById(id)
	if not currentJob then
		return nil
	end
	for _, sk in ipairs(currentJob.skills) do
		if sk.id == id then
			return sk
		end
	end
	return nil
end

-- 서버가 보낸 단축창 내용을 칸에 그린다 (상태가 바뀔 때만 호출)
local function refreshHotbar()
	for i, slot in ipairs(hotSlots) do
		local entry = lastState and lastState.hotbar[i] or false
		slot.entry = entry or nil
		slot.skill, slot.itemId, slot.count = nil, nil, 0
		slot.image.Visible = false
		slot.icon.Text = ""
		slot.countLabel.Text = ""
		slot.tile.Visible = false

		if entry then
			local def
			if entry:sub(1, 5) == "item:" then
				slot.itemId = entry:sub(6)
				def = ItemData.items[slot.itemId]
				slot.count = countItem(slot.itemId)
				slot.countLabel.Text = tostring(slot.count)
			else
				slot.skill = findSkillById(entry)
				def = slot.skill
			end
			if def then
				if def.image then
					slot.image.Image = def.image
					slot.image.Visible = true
				else
					slot.icon.Text = def.icon or "?"
					if slot.skill then
						-- 스킬: 빛나는 타일 + 흰 한자에 색 번짐
						slot.tile.BackgroundColor3 = SKILL_COLOR[slot.skill.kind] or C.btn
						slot.tile.Visible = true
						slot.icon.TextColor3 = Color3.fromRGB(255, 246, 228)
						slot.icon.TextStrokeColor3 = SKILL_GLOW[slot.skill.kind] or C.gold
						slot.icon.TextStrokeTransparency = 0.1
					else
						slot.icon.TextColor3 = C.text
						slot.icon.TextStrokeColor3 = C.outline
						slot.icon.TextStrokeTransparency = 0.3
					end
				end
			end
		end
	end
end

-- 물약 버튼: HP·MP 구슬 오른쪽 아래에 붙은 작은 버튼 (PC: R 생기 / T 마나). 단축창 칸을 차지하지 않는다
-- 상급 물약이 있으면 그것부터 마신다 (자동 물약과 같은 순서). 숫자는 두 등급을 합친 개수
do
	-- 모바일: 구슬이 작아(64) 버튼이 숫자를 가리지 않게 구슬 아래 가운데에 붙인다
	local POT = isMobile and 32 or 30
	local defs = {
		{ ids = { "potion_hp2", "potion_hp" }, key = Enum.KeyCode.R, label = "R", color = C.hp,
			pos = isMobile and UDim2.new(0, 6 + ORB / 2 - POT / 2, 0, orbY + ORB - 10) or UDim2.new(0, 6 + ORB - POT + 8, 0, orbY + ORB - POT + 6) },
		{ ids = { "potion_mp2", "potion_mp" }, key = Enum.KeyCode.T, label = "T", color = C.mp,
			pos = isMobile and UDim2.new(0, 6 + ORB + 6 + ORB / 2 - POT / 2, 0, orbY + ORB - 10) or UDim2.new(1, -324 + ORB - POT + 8, 0, 40 + ORB - POT + 6) },
	}
	for _, d in ipairs(defs) do
		local b = make("TextButton", {
			Size = UDim2.new(0, POT, 0, POT),
			Position = d.pos,
			BackgroundColor3 = C.slot,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = true,
			ZIndex = 8,
		}, bar)
		corner(b, UDim.new(0.5, 0))
		stroke(b, C.edge, 1.5)
		local img = make("ImageLabel", {
			Size = UDim2.new(1, -6, 1, -6),
			Position = UDim2.new(0, 3, 0, 3),
			BackgroundTransparency = 1,
			ScaleType = Enum.ScaleType.Fit,
			Image = ItemData.items[d.ids[2]].image or "",
			Visible = ItemData.items[d.ids[2]].image ~= nil,
			ZIndex = 9,
		}, b)
		make("TextLabel", {
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			Text = ItemData.items[d.ids[2]].icon or "",
			Visible = ItemData.items[d.ids[2]].image == nil,
			TextSize = isMobile and 18 or 16,
			Font = Enum.Font.Gotham,
			ZIndex = 9,
		}, b)
		local num = make("TextLabel", { -- 개수는 버튼 안 오른쪽 아래 (밖으로 나가면 로그 글자와 겹친다)
			Size = UDim2.new(1, -3, 0, 12),
			Position = UDim2.new(0, 0, 1, -12),
			BackgroundTransparency = 1,
			Text = "0",
			TextSize = 11,
			Font = Enum.Font.GothamBold,
			TextColor3 = C.text,
			TextStrokeTransparency = 0.2,
			TextXAlignment = Enum.TextXAlignment.Right,
			ZIndex = 10,
		}, b)
		make("TextLabel", {
			Size = UDim2.new(0, 12, 0, 12),
			Position = UDim2.new(0, -2, 0, -3),
			BackgroundTransparency = 1,
			Text = d.label,
			Visible = not isMobile,
			TextSize = 10,
			Font = Enum.Font.GothamBold,
			TextColor3 = C.gold,
			TextStrokeTransparency = 0.2,
			ZIndex = 10,
		}, b)
		local last = 0
		local function drink()
			if os.clock() - last < 0.8 or not lastState then
				return
			end
			for _, want in ipairs(d.ids) do
				for _, it in ipairs(lastState.inventory) do
					if it.id == want then
						last = os.clock()
						useItemRemote:FireServer(it.uid)
						return
					end
				end
			end
			addLog((d.ids[2] == "potion_hp" and "생기" or "마나") .. " 물약이 없습니다. 마을 잡화상에서 살 수 있습니다.")
		end
		b.MouseButton1Click:Connect(drink)
		UserInputService.InputBegan:Connect(function(input, processed)
			if not processed and input.KeyCode == d.key and not UserInputService:GetFocusedTextBox() then
				drink()
			end
		end)
		task.spawn(function()
			while b.Parent do
				local n = 0
				for _, id in ipairs(d.ids) do
					n += countItem(id)
				end
				num.Text = tostring(math.min(n, 999))
				b.BackgroundTransparency = n > 0 and 0 or 0.5
				task.wait(0.5)
			end
		end)
	end
end

-- 0.1초마다 재사용 대기 표시 갱신 (표시가 바뀔 때만 속성을 건드린다)
local cooldownTotal = {} -- [단축창 항목] = 재사용 대기 전체 시간
local function updateHotbarCooldowns()
	local now = os.clock()
	for _, slot in ipairs(hotSlots) do
		local text = ""
		local frac = 0
		if slot.itemId and slot.count <= 0 then
			text = "0"
		elseif slot.entry then
			local left = (cooldownByEntry[slot.entry] or 0) - now
			if left > 0 then
				text = tostring(math.ceil(left))
				frac = math.clamp(left / (cooldownTotal[slot.entry] or left), 0, 1)
			end
		end

		if frac > 0 then
			slot.sweep.Visible = true
			slot.sweep.Size = UDim2.new(1, 0, frac, 0)
		elseif slot.sweep.Visible then
			slot.sweep.Visible = false
		end
		if text ~= slot.coverShown then
			-- 숫자가 사라지면(재사용 가능) 금빛으로 한 번 번쩍
			if text == "" and slot.coverShown ~= "" and slot.coverShown ~= "0" then
				slot.ready.BackgroundTransparency = 0.25
				TweenService:Create(slot.ready, TweenInfo.new(0.45), { BackgroundTransparency = 1 }):Play()
			end
			slot.coverShown = text
			slot.cover.Visible = text ~= ""
			slot.coverText.Text = text
		end
	end
end

skillCooldownRemote.OnClientEvent:Connect(function(slotIndex, seconds)
	local entry = lastState and lastState.hotbar[slotIndex]
	if entry then
		cooldownByEntry[entry] = os.clock() + seconds
		cooldownTotal[entry] = seconds
	end
end)

---------------------------------------------------------------------
-- 타겟창 (상단 중앙)
---------------------------------------------------------------------
local targetFrame = make("Frame", {
	Size = UDim2.new(0, 240, 0, 50),
	Position = UDim2.new(0.5, -120, 0, 10),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.15,
	BorderSizePixel = 0,
	Visible = false,
}, gui)
corner(targetFrame, UDim.new(0, 6))
stroke(targetFrame, C.edge, 2)
shine(targetFrame)
ornaments(targetFrame)

local targetName = makeText(targetFrame, "", UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 2), {
	TextXAlignment = Enum.TextXAlignment.Center,
	Font = Enum.Font.GothamBold,
})
local targetBack = make("Frame", {
	Size = UDim2.new(1, -16, 0, 16),
	Position = UDim2.new(0, 8, 0, 28),
	BackgroundColor3 = C.outline,
	BorderSizePixel = 0,
}, targetFrame)
corner(targetBack, UDim.new(0, 4))
stroke(targetBack, C.edgeDim, 1)
-- 맞은 만큼 잠시 남았다가 줄어드는 밝은 막대
local targetGhost = make("Frame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(255, 220, 160),
	BorderSizePixel = 0,
}, targetBack)
corner(targetGhost, UDim.new(0, 4))
local targetFill = make("Frame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = C.hp,
	BorderSizePixel = 0,
}, targetBack)
corner(targetFill, UDim.new(0, 4))
shine(targetFill)
do
	local ghostTween
	targetFill:GetPropertyChangedSignal("Size"):Connect(function()
		local s = targetFill.Size
		if s.X.Scale >= targetGhost.Size.X.Scale then
			if ghostTween then ghostTween:Cancel() end
			targetGhost.Size = s
			return
		end
		if ghostTween then ghostTween:Cancel() end
		ghostTween = TweenService:Create(targetGhost, TweenInfo.new(0.45, Enum.EasingStyle.Quad, Enum.EasingDirection.In, 0, false, 0.25), { Size = s })
		ghostTween:Play()
	end)
end
local targetText = makeText(targetBack, "", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), {
	TextXAlignment = Enum.TextXAlignment.Center,
	TextSize = 12,
})

---------------------------------------------------------------------
-- 캐릭터 창 (C): 장비 12칸 + 내 캐릭터 + 능력치
---------------------------------------------------------------------
local CHAR_W, CHAR_H = 330, 384
local charPanel = makePanel("캐릭터", UDim2.new(0, CHAR_W, 0, CHAR_H), UDim2.new(0, 10, 0, 6))
fitPanel(charPanel, CHAR_H + 6)

local switchButton = makeButton(charPanel, "캐릭터 변경", UDim2.new(0, 92, 0, 22), UDim2.new(1, -132, 0, 6))
switchButton.TextSize = 12
switchButton.MouseButton1Click:Connect(function()
	charSwitchRemote:FireServer()
end)

local levelLabel = makeText(charPanel, "", UDim2.new(1, -20, 0, 18), UDim2.new(0, 12, 0, 30), {
	Font = Enum.Font.GothamBold,
	TextSize = 14,
})
local pointsLabel = makeText(charPanel, "", UDim2.new(1, -20, 0, 18), UDim2.new(0, 12, 0, 48), {
	TextColor3 = C.gold,
	TextSize = 12,
})
local lawfulLabel = makeText(charPanel, "", UDim2.new(0, 150, 0, 18), UDim2.new(1, -162, 0, 48), {
	Font = Enum.Font.GothamBold,
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Right,
})

local SLOT_LAYOUT = {
	necklace = { 0, 0 },
	helmet = { 1, 0 },
	cloak = { 2, 0 },
	weapon = { 0, 1 },
	armor = { 1, 1 },
	shield = { 2, 1 },
	bracelet1 = { 0, 2 },
	belt = { 1, 2 },
	bracelet2 = { 2, 2 },
	ring1 = { 0, 3 },
	boots = { 1, 3 },
	ring2 = { 2, 3 },
}

local SLOT_SIZE, SLOT_GAP = 40, 3
local SLOT_X0, SLOT_Y0 = 12, 70

local slotButtons = {}
for _, slotInfo in ipairs(ItemData.slots) do
	local pos = SLOT_LAYOUT[slotInfo.id]
	local btn = makeButton(
		charPanel,
		slotInfo.label,
		UDim2.new(0, SLOT_SIZE, 0, SLOT_SIZE),
		UDim2.new(0, SLOT_X0 + pos[1] * (SLOT_SIZE + SLOT_GAP), 0, SLOT_Y0 + pos[2] * (SLOT_SIZE + SLOT_GAP))
	)
	btn.TextSize = 11
	btn.TextWrapped = true
	btn.TextColor3 = C.textDim
	btn.Font = Enum.Font.Gotham

	local ref = { button = btn, stroke = btn:FindFirstChildOfClass("UIStroke"), uid = nil, label = slotInfo.label }
	slotButtons[slotInfo.id] = ref

	btn.MouseButton1Click:Connect(function()
		if ref.uid then
			unequipRemote:FireServer(slotInfo.id)
		end
	end)
end

-- 내 캐릭터 미리보기 (장비 칸 오른쪽)
local PREVIEW_X = SLOT_X0 + 3 * SLOT_SIZE + 2 * SLOT_GAP + 10
local PREVIEW_W = CHAR_W - PREVIEW_X - 12
local PREVIEW_H = 4 * SLOT_SIZE + 3 * SLOT_GAP

local viewport = make("ViewportFrame", {
	Size = UDim2.new(0, PREVIEW_W, 0, PREVIEW_H),
	Position = UDim2.new(0, PREVIEW_X, 0, SLOT_Y0),
	BackgroundColor3 = C.inner,
	BorderSizePixel = 0,
	Ambient = Color3.fromRGB(150, 150, 150),
	LightColor = Color3.fromRGB(255, 255, 255),
	LightDirection = Vector3.new(0.3, -0.5, 1),
}, charPanel)
corner(viewport, UDim.new(0, 6))
stroke(viewport, C.edgeDim, 1)

local previewCamera = make("Camera", { FieldOfView = 40 }, viewport)
viewport.CurrentCamera = previewCamera
local previewModel = nil

local function refreshPreview()
	if previewModel then
		previewModel:Destroy()
		previewModel = nil
	end

	local char = player.Character
	if not char then
		return
	end

	-- 캐릭터를 복제해서 뷰포트에 넣는다. 스크립트는 제거하고, 모든 파트를 고정하고,
	-- 관절 포즈를 초기화해서 항상 똑바로 선 자세로 보이게 한다.
	local wasArchivable = char.Archivable
	char.Archivable = true
	local clone = char:Clone()
	char.Archivable = wasArchivable
	if not clone then
		return
	end

	for _, d in ipairs(clone:GetDescendants()) do
		if d:IsA("BaseScript") or d:IsA("BillboardGui") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.Anchored = true
		elseif d:IsA("Motor6D") or d:IsA("AnimationConstraint") then -- 2027-02부터 R15 관절은 AnimationConstraint
			d.Transform = CFrame.new()
		end
	end

	local cloneHum = clone:FindFirstChildOfClass("Humanoid")
	if cloneHum then
		cloneHum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	end

	clone:PivotTo(CFrame.new(0, 0, 0))
	clone.Parent = viewport
	previewModel = clone

	previewCamera.CFrame = CFrame.lookAt(Vector3.new(0, 0.3, -10.5), Vector3.new(0, 0.1, 0))
end

player.CharacterAdded:Connect(function()
	task.wait(1.5)
	if charPanel.Visible then
		refreshPreview()
	end
end)

-- 능력치 (아래쪽, 2열 배치)
local STAT_Y0 = SLOT_Y0 + PREVIEW_H + 8
local statRows = {}
for i, name in ipairs(CombatRules.statNames) do
	local col = (i - 1) % 2
	local row = math.floor((i - 1) / 2)
	local x = 12 + col * 158
	local y = STAT_Y0 + row * 26
	local label = makeText(charPanel, "", UDim2.new(0, 104, 0, 24), UDim2.new(0, x, 0, y), { TextSize = 14 })
	local plus = makeButton(charPanel, "+", UDim2.new(0, 24, 0, 22), UDim2.new(0, x + 108, 0, y + 1))
	plus.BackgroundColor3 = C.green
	plus.Visible = false
	plus.MouseButton1Click:Connect(function()
		statRemote:FireServer(name)
	end)
	statRows[name] = { label = label, plus = plus }
end

local derivedLabel = makeText(charPanel, "", UDim2.new(1, -24, 0, 52), UDim2.new(0, 12, 0, STAT_Y0 + 3 * 26 + 4), {
	TextColor3 = C.textDim,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 12,
})

-- 문파 창설 (문주만, 문파가 없을 때) - 빈 6번째 능력치 칸 자리
local clanBox = make("TextBox", {
	Size = UDim2.new(0, 96, 0, 22),
	Position = UDim2.new(0, 12 + 158, 0, STAT_Y0 + 2 * 26 + 1),
	BackgroundColor3 = C.inner,
	BorderSizePixel = 0,
	TextColor3 = C.text,
	PlaceholderText = "문파 이름",
	PlaceholderColor3 = C.textDim,
	Text = "",
	ClearTextOnFocus = false,
	Font = Enum.Font.Gotham,
	TextSize = 12,
	Visible = false,
}, charPanel)
corner(clanBox, UDim.new(0, 4))
local clanButton = makeButton(charPanel, "창설", UDim2.new(0, 44, 0, 22), UDim2.new(0, 12 + 158 + 100, 0, STAT_Y0 + 2 * 26 + 1))
clanButton.TextSize = 12
clanButton.Visible = false
clanButton.MouseButton1Click:Connect(function()
	local name = clanBox.Text:match("^%s*(.-)%s*$")
	if name ~= "" then
		clanCreateRemote:FireServer(name)
	end
end)

---------------------------------------------------------------------
-- 인벤토리 (I)
---------------------------------------------------------------------
local INV_W, INV_H = 270, 330
local invPanel = makePanel("인벤토리", UDim2.new(0, INV_W, 0, INV_H), UDim2.new(1, -10, 0, 6), Vector2.new(1, 0))
fitPanel(invPanel, INV_H + 6)

local grid = make("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 36),
	Size = UDim2.new(1, -16, 1, -72),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 4,
}, invPanel)
make("UIGridLayout", {
	CellSize = UDim2.new(0, 56, 0, 56),
	CellPadding = UDim2.new(0, 5, 0, 5),
	SortOrder = Enum.SortOrder.LayoutOrder,
}, grid)

local goldLabel = makeText(invPanel, "금전: 0", UDim2.new(1, -20, 0, 24), UDim2.new(0, 12, 1, -30), {
	TextColor3 = C.gold,
	Font = Enum.Font.GothamBold,
	TextSize = 14,
})

---------------------------------------------------------------------
-- 스킬창 (K): 스킬/물약을 고른 뒤 단축창 칸을 눌러 등록
---------------------------------------------------------------------
local SKILL_W, SKILL_H = 300, 340
local skillPanel = makePanel("스킬", UDim2.new(0, SKILL_W, 0, SKILL_H), UDim2.new(0.5, -SKILL_W / 2, 0, 6))
fitPanel(skillPanel, SKILL_H + 6)

local skillHint = makeText(skillPanel, "", UDim2.new(1, -20, 0, 28), UDim2.new(0, 10, 0, 36), { -- (제목 줄 아래로: 예전엔 윗부분이 가려졌다)
	TextWrapped = true,
	TextSize = 12,
	TextColor3 = C.gold,
	TextYAlignment = Enum.TextYAlignment.Top,
})
local skillList = make("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 66),
	Size = UDim2.new(1, -16, 1, -74),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 4,
}, skillPanel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, skillList)

local pendingEntry = nil -- nil = 선택 없음 / false = 칸 비우기 / 문자열 = 등록할 항목
local pendingName = ""

local function updateSkillHint()
	if pendingEntry == nil then
		skillHint.Text = "스킬이나 물약을 누른 뒤, 아래 단축창 칸을 누르면 등록됩니다."
	elseif pendingEntry == false then
		skillHint.Text = "비울 단축창 칸을 누르세요."
	else
		skillHint.Text = "「" .. pendingName .. "」 선택됨 - 등록할 단축창 칸을 누르세요."
	end
end

local rebuildSkills
local function setPending(entry, name)
	if pendingEntry == entry then
		pendingEntry = nil
	else
		pendingEntry, pendingName = entry, name or ""
	end
	updateSkillHint()
	rebuildSkills()
end

local function skillRow(order, height)
	local row = make("TextButton", {
		LayoutOrder = order,
		Size = UDim2.new(1, -6, 0, height),
		BackgroundColor3 = C.slot,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = true,
	}, skillList)
	corner(row, UDim.new(0, 4))
	return row
end

function rebuildSkills()
	for _, child in ipairs(skillList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	if not lastState or not currentJob then
		return
	end

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	-- 비우기
	local clear = skillRow(nextOrder(), 30)
	makeText(clear, "단축창 칸 비우기", UDim2.new(1, -10, 1, 0), UDim2.new(0, 10, 0, 0), { TextSize = 13 })
	stroke(clear, pendingEntry == false and C.gold or C.edgeDim, pendingEntry == false and 2 or 1)
	clear.MouseButton1Click:Connect(function()
		if pendingEntry == false then
			pendingEntry = nil
		else
			pendingEntry = false
		end
		updateSkillHint()
		rebuildSkills()
	end)

	makeText(skillList, "스킬", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 0), {
		LayoutOrder = nextOrder(), TextColor3 = C.gold, Font = Enum.Font.GothamBold, TextSize = 13,
	})

	for _, sk in ipairs(currentJob.skills) do
		local unlocked = lastState.level >= sk.level
		local row = skillRow(nextOrder(), 48)
		row.AutoButtonColor = unlocked
		stroke(row, pendingEntry == sk.id and C.gold or C.edgeDim, pendingEntry == sk.id and 2 or 1)

		local tile = make("Frame", {
			Size = UDim2.new(0, 38, 0, 38),
			Position = UDim2.new(0, 2, 0.5, -19),
			BackgroundColor3 = unlocked and (SKILL_COLOR[sk.kind] or C.btn) or Color3.fromRGB(70, 64, 60),
			BorderSizePixel = 0,
		}, row)
		corner(tile, UDim.new(0, 4))
		stroke(tile, C.edge, 1)
		make("UIGradient", {
			Rotation = 60,
			Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 255, 255)),
				ColorSequenceKeypoint.new(0.5, Color3.fromRGB(170, 170, 170)),
				ColorSequenceKeypoint.new(1, Color3.fromRGB(40, 40, 40)),
			}),
		}, tile)
		makeText(tile, sk.icon or "?", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), {
			TextSize = 24, TextXAlignment = Enum.TextXAlignment.Center,
			TextColor3 = Color3.fromRGB(255, 246, 228),
			TextStrokeColor3 = SKILL_GLOW[sk.kind] or C.gold, TextStrokeTransparency = unlocked and 0.1 or 0.8,
		})
		makeText(row, sk.name .. (unlocked and "" or "  (Lv." .. sk.level .. ")"), UDim2.new(1, -46, 0, 18), UDim2.new(0, 42, 0, 2), {
			Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = unlocked and C.text or C.textDim,
		})
		makeText(row, string.format("MP %d · 재사용 %d초 · %s", sk.mp, sk.cooldown, sk.desc or ""), UDim2.new(1, -46, 0, 26), UDim2.new(0, 42, 0, 20), {
			TextSize = 11, TextColor3 = C.textDim, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		})

		if unlocked then
			row.MouseButton1Click:Connect(function()
				setPending(sk.id, sk.name)
			end)
		end
	end

	-- 물약 등 소비 아이템
	local first = true
	for itemId, def in pairs(ItemData.items) do
		if def.type == "consumable" then
			local n = countItem(itemId)
			if first then
				first = false
				makeText(skillList, "소비 아이템", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, 0), {
					LayoutOrder = nextOrder(), TextColor3 = C.gold, Font = Enum.Font.GothamBold, TextSize = 13,
				})
			end
			local entry = "item:" .. itemId
			local row = skillRow(nextOrder(), 34)
			stroke(row, pendingEntry == entry and C.gold or C.edgeDim, pendingEntry == entry and 2 or 1)
			makeText(row, def.icon or "?", UDim2.new(0, 36, 1, 0), UDim2.new(0, 2, 0, 0), {
				TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center,
			})
			makeText(row, string.format("%s  (보유 %d)", def.name, n), UDim2.new(1, -46, 1, 0), UDim2.new(0, 42, 0, 0), { TextSize = 13 })
			row.MouseButton1Click:Connect(function()
				setPending(entry, def.name)
			end)
		end
	end
end

-- 단축창 칸 사용 / (스킬창이 열려 있고 선택한 항목이 있으면) 등록
-- 내 캐릭터를 대상 쪽으로 돌린다 (내 캐릭터는 내가 움직여야 부드럽게 보인다)
local function faceToward(pos)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local flat = Vector3.new(pos.X, root.Position.Y, pos.Z)
	if (flat - root.Position).Magnitude > 0.5 then
		root.CFrame = CFrame.lookAt(root.Position, flat)
	end
end

function useSlot(index)
	if skillPanel.Visible and pendingEntry ~= nil then
		hotbarSetRemote:FireServer(index, pendingEntry or nil)
		pendingEntry = nil
		updateSkillHint()
		return
	end

	local slot = hotSlots[index]
	if not slot or not slot.entry then
		return
	end
	local t = nil
	if target and target.Parent then
		t = target
		if target.PrimaryPart then
			faceToward(target.PrimaryPart.Position)
		end
	end
	skillRemote:FireServer(index, t)
end

---------------------------------------------------------------------
-- NPC 창 (상점 / 치료 / 안내)
---------------------------------------------------------------------
local NPC_W, NPC_H = 360, 350
-- PC에서는 가운데보다 조금 왼쪽: 오른쪽 위 의뢰창과 겹치지 않게
local npcPanel, npcTitle = makePanel("대화", UDim2.new(0, NPC_W, 0, NPC_H), UDim2.new(0.5, -NPC_W / 2 - (isMobile and 0 or 34), 0, 6))
fitPanel(npcPanel, NPC_H + 6)

local npcGreeting = makeText(npcPanel, "", UDim2.new(1, -20, 0, 36), UDim2.new(0, 10, 0, 36), {
	TextWrapped = true, TextSize = 13, TextYAlignment = Enum.TextYAlignment.Top,
})
local tabBuy = makeButton(npcPanel, "구매", UDim2.new(0, 70, 0, 24), UDim2.new(0, 10, 0, 74))
local tabSell = makeButton(npcPanel, "판매", UDim2.new(0, 70, 0, 24), UDim2.new(0, 86, 0, 74))
-- 제작 탭 (대장간·갑주점): HUD는 최상위 지역 변수가 한도(200)라 단추는 이름(CraftTab)으로 찾는다
makeButton(npcPanel, "⚒ 제작", UDim2.new(0, 80, 0, 24), UDim2.new(0, 162, 0, 74)).Name = "CraftTab"
local npcList = make("ScrollingFrame", {
	Position = UDim2.new(0, 8, 0, 104),
	Size = UDim2.new(1, -16, 1, -138),
	BackgroundTransparency = 1,
	BorderSizePixel = 0,
	CanvasSize = UDim2.new(0, 0, 0, 0),
	AutomaticCanvasSize = Enum.AutomaticSize.Y,
	ScrollBarThickness = 4,
}, npcPanel)
make("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, npcList)
local npcGold = makeText(npcPanel, "", UDim2.new(1, -20, 0, 24), UDim2.new(0, 12, 1, -28), {
	TextColor3 = C.gold, Font = Enum.Font.GothamBold,
})

local npcById = {}
for _, def in ipairs(WorldConfig.npcs) do
	npcById[def.id] = def
end

local currentNpc = nil
local npcTab = "buy"

local function npcRow(height)
	local row = make("Frame", {
		Size = UDim2.new(1, -6, 0, height),
		BackgroundColor3 = C.slot,
		BorderSizePixel = 0,
	}, npcList)
	corner(row, UDim.new(0, 4))
	return row
end

local function rowButton(row, text, width, rightOffset)
	local b = makeButton(row, text, UDim2.new(0, width, 0, 28), UDim2.new(1, -(rightOffset + width), 0.5, -14))
	b.TextSize = 12
	return b
end

local function rebuildNpc()
	for _, child in ipairs(npcList:GetChildren()) do
		if child:IsA("GuiObject") then
			child:Destroy()
		end
	end
	local npc = currentNpc
	if not npc or not lastState then
		return
	end

	npcTitle.Text = (npc.icon or "") .. " " .. npc.name
	-- 줄거리 진행(장)에 따라 주요 NPC의 대사가 바뀐다 (ReplicatedStorage.Story, 장 번호는 QuestUI가 정하는 StoryChapter 속성)
	local storyLine = require(ReplicatedStorage:WaitForChild("Story")).npcLine(npc.id, game:GetService("Players").LocalPlayer:GetAttribute("StoryChapter") or 1)
	npcGreeting.Text = (npc.title and ("〈" .. npc.title .. "〉 ") or "") .. (storyLine or npc.greeting or "")
	npcGold.Text = "금전: " .. lastState.gold

	local isShop = npc.kind == "shop"
	tabBuy.Visible, tabSell.Visible = isShop, isShop
	tabBuy.BackgroundColor3 = npcTab == "buy" and C.btnOn or C.btn
	tabSell.BackgroundColor3 = npcTab == "sell" and C.btnOn or C.btn
	local CraftData = require(ReplicatedStorage:WaitForChild("CraftData"))
	local craftList = isShop and CraftData.forShop(npc.shop) or {}
	npcPanel.CraftTab.Visible = #craftList > 0
	npcPanel.CraftTab.BackgroundColor3 = npcTab == "craft" and C.btnOn or C.btn
	-- 제작 목록 줄 (대장간·갑주점 제작 탭, 장문인의 문파 신물 제작이 같이 쓴다)
	local function craftRows(craftList)
		local inv = lastState.inventory
		local lastTier
		for _, r in ipairs(craftList) do
			local def = ItemData.items[r.id]
			if (def.job and def.job ~= lastState.job) or (def.jobs and not def.jobs[lastState.job]) then
				continue
			end
			if r.tier ~= lastTier then
				lastTier = r.tier
				makeText(npcList, "── " .. CraftData.tierNames[r.tier] .. " ──", UDim2.new(1, -6, 0, 20), UDim2.new(0, 0, 0, 0), {
					TextSize = 12, Font = Enum.Font.GothamBold, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center,
				})
			end
			local row = npcRow(70)
			if not makeWeaponIcon(row, def, UDim2.new(0, 36, 0, 36), UDim2.new(0, 1, 0, 4)) then
				makeText(row, def.icon or "?", UDim2.new(0, 34, 0, 36), UDim2.new(0, 2, 0, 4), { TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center })
			end
			local eff = {}
			if def.small then
				table.insert(eff, string.format("소형 1~%d · 대형 1~%d · 명중+%d", def.small, def.large or def.small, def.hit or 0))
			end
			if def.def then
				table.insert(eff, "AC-" .. def.def)
			end
			local b = def.bonus or {}
			if b.hp then
				table.insert(eff, "HP+" .. b.hp)
			end
			if b.dmg then
				table.insert(eff, "피해+" .. b.dmg)
			end
			local lowLevel = def.level and lastState.level < def.level
			makeText(row, def.name .. (def.level and ("  Lv." .. def.level) or "") .. '  <font color="#A69274" size="11">' .. table.concat(eff, " ") .. "</font>", UDim2.new(1, -100, 0, 18), UDim2.new(0, 38, 0, 2), {
				RichText = true, TextSize = 13, Font = Enum.Font.GothamBold, TextTruncate = Enum.TextTruncate.AtEnd,
				TextColor3 = lowLevel and Color3.fromRGB(220, 120, 100) or C.text,
			})
			local need = {}
			for _, c in ipairs(r.cost) do
				local md = ItemData.items[c[1]]
				local n = CraftData.countIn(inv, c[1])
				table.insert(need, string.format('<font color="%s">%s %d/%d</font>', n >= c[2] and "#8FBF7A" or "#D98A7A", md.name, math.min(n, 9999), c[2]))
			end
			table.insert(need, string.format('<font color="%s">금전 %d</font>', lastState.gold >= r.gold and "#E8C86A" or "#D98A7A", r.gold))
			makeText(row, table.concat(need, " · "), UDim2.new(1, -100, 0, 46), UDim2.new(0, 38, 0, 21), {
				RichText = true, TextSize = 11, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
			})
			local ok = CraftData.canCraft(r, inv, lastState.gold)
			local btn = rowButton(row, "제작", 52, 6)
			btn.BackgroundColor3 = ok and C.btnOn or C.btn
			btn.TextTransparency = ok and 0 or 0.45
			btn.MouseButton1Click:Connect(function()
				local rem = remotes:FindFirstChild("CraftRequest")
				if rem and ok then
					rem:FireServer(npc.id, r.id)
				end
			end)
		end
	end
	-- 인사말이 길면(별호 + 인사) 두세 줄이 된다: 높이를 재서 목록을 그만큼 아래로
	local greetH = game:GetService("TextService"):GetTextSize(npcGreeting.Text, 13, Enum.Font.Gotham, Vector2.new(NPC_W - 22, 1000)).Y + 2
	npcGreeting.Size = UDim2.new(1, -20, 0, math.max(36, greetH))
	local listTop = isShop and 104 or math.max(74, 36 + greetH + 6)
	npcList.Position = UDim2.new(0, 8, 0, listTop)
	npcList.Size = UDim2.new(1, -16, 1, -(listTop + 34))

	if isShop and npcTab == "buy" then
		local shop = ItemData.shops[npc.shop]
		local owned = {} -- 이미 가진 장비는 이름 옆에 「보유」 (시작 장비를 또 사는 일 방지)
		for _, it in ipairs(lastState.inventory) do
			owned[it.id] = true
		end
		for _, itemId in ipairs(shop.items) do
			local def = ItemData.items[itemId]
			-- 다른 직업 전용 무기는 목록에서 숨긴다
			if def.job and lastState.job and def.job ~= lastState.job then
				continue
			end
			local long = def.desc and utf8.len(def.desc) and utf8.len(def.desc) > 16 -- 설명이 길면 두 줄로
			local row = npcRow(long and 54 or 40)
			if not makeWeaponIcon(row, def, UDim2.new(0, 36, 0, 36), UDim2.new(0, 1, 0, 2)) then
				makeText(row, def.icon or "?", UDim2.new(0, 34, 1, 0), UDim2.new(0, 2, 0, 0), { TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center })
			end
			local lowLevel = def.level and lastState.level < def.level
			-- 글자 폭: 버튼이 둘(x10·x1)이면 150, 하나(구매)면 100을 비운다. 넘치면 … 으로 자른다 (버튼 밑으로 겹치지 않게)
			makeText(row, def.name .. (def.level and ("  Lv." .. def.level) or "") .. ((owned[itemId] and not def.stackable) and '  <font color="#8FBF7A" size="11">· 보유</font>' or ""), UDim2.new(1, def.stackable and -150 or -100, 0, 20), UDim2.new(0, 38, 0, 2), {
				RichText = true,
				TextSize = 13, Font = Enum.Font.GothamBold, TextColor3 = lowLevel and Color3.fromRGB(220, 120, 100) or C.text,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			-- 가격 + 효과 한 줄 (무기 피해 주사위 / 방어구 보너스 / 음식 효과)
			local effect = def.desc
			if not effect and def.dice then
				effect = string.format("소형 1~%d · 대형 1~%d%s", def.small or def.dice[1] * def.dice[2], def.large or def.small or def.dice[1] * def.dice[2], (def.hit or 0) > 0 and (" · 명중+" .. def.hit) or "")
			elseif not effect and (def.bonus or def.def) then
				-- (방어력만 있고 bonus가 없는 방어구도 효과가 보이게)
				local parts = {}
				local b = def.bonus or {}
				if b.hp then
					table.insert(parts, "HP+" .. b.hp)
				end
				if b.dmg then
					table.insert(parts, "피해+" .. b.dmg)
				end
				if def.def then
					table.insert(parts, "AC-" .. def.def)
				end
				effect = table.concat(parts, " ")
			end
			local affordable = lastState.gold >= def.price
			makeText(row, def.price .. " 금전" .. (effect and effect ~= "" and ("  ·  " .. effect) or ""), UDim2.new(1, def.stackable and -150 or -100, 0, long and 30 or 16), UDim2.new(0, 38, 0, 21), {
				TextSize = long and 11 or 12, TextColor3 = affordable and C.gold or Color3.fromRGB(205, 200, 200),
				TextWrapped = long or nil,
				TextYAlignment = Enum.TextYAlignment.Top,
				TextTruncate = Enum.TextTruncate.AtEnd,
			})
			local buy1 = rowButton(row, def.stackable and "x1" or "구매", 46, 6)
			buy1.MouseButton1Click:Connect(function()
				shopBuyRemote:FireServer(npc.id, itemId, 1)
			end)
			if def.stackable then
				local buy10 = rowButton(row, "x10", 46, 56)
				buy10.MouseButton1Click:Connect(function()
					shopBuyRemote:FireServer(npc.id, itemId, 10)
				end)
			end
		end
	elseif isShop and npcTab == "craft" then
		-- 제작: 재료 + 금전 → 장비 (항상 성공). 다른 직업 무기·보조 칸 물건은 숨긴다
		local inv = lastState.inventory
		local haveRow = npcRow(44)
		local parts = {}
		for _, mid in ipairs(CraftData.materials) do
			local md = ItemData.items[mid]
			local n = CraftData.countIn(inv, mid)
			table.insert(parts, string.format('<font color="%s">%s %s %d</font>', n > 0 and "#E8D9B8" or "#7D7466", md.icon or "", md.name, n))
		end
		makeText(haveRow, "보유 재료  " .. table.concat(parts, "  "), UDim2.new(1, -12, 1, -4), UDim2.new(0, 6, 0, 2), {
			RichText = true, TextSize = 11, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		})
		craftRows(craftList)
		makeText(npcList, "재료는 사냥에서 낮은 확률로, 주로 보물 상자에서 얻습니다. 제작은 항상 성공합니다.", UDim2.new(1, -6, 0, 30), UDim2.new(0, 0, 0, 0), {
			TextSize = 11, TextWrapped = true, TextColor3 = C.textDim,
		})
	elseif isShop then
		local equipped = {}
		for _, uid in pairs(lastState.equipment) do
			equipped[uid] = true
		end
		local any = false
		for _, item in ipairs(lastState.inventory) do
			if not equipped[item.uid] then
				any = true
				local def = ItemData.items[item.id]
				local unit = math.max(1, math.floor((def.price or 5) * (def.type == "scroll" and 0.1 or 0.4))) -- 서버와 같은 판매가
				local row = npcRow(40)
				if not makeWeaponIcon(row, def, UDim2.new(0, 36, 0, 36), UDim2.new(0, 1, 0, 2)) then
					makeText(row, def.icon or "?", UDim2.new(0, 34, 1, 0), UDim2.new(0, 2, 0, 0), { TextSize = 20, TextXAlignment = Enum.TextXAlignment.Center })
				end
				local title = def.name .. ((item.enhance or 0) > 0 and (" +" .. item.enhance) or "") .. (item.count and (" x" .. item.count) or "")
				makeText(row, title, UDim2.new(1, -150, 0, 20), UDim2.new(0, 38, 0, 2), { TextSize = 13, Font = Enum.Font.GothamBold })
				makeText(row, "개당 " .. unit .. " 금전", UDim2.new(1, -150, 0, 16), UDim2.new(0, 38, 0, 21), { TextSize = 12, TextColor3 = C.gold })
				local sell1 = rowButton(row, item.count and "x1" or "판매", 46, 6)
				sell1.MouseButton1Click:Connect(function()
					shopSellRemote:FireServer(npc.id, item.uid, 1)
				end)
				if item.count and item.count > 1 then
					local sellAll = rowButton(row, "전부", 46, 56)
					sellAll.MouseButton1Click:Connect(function()
						shopSellRemote:FireServer(npc.id, item.uid, item.count)
					end)
				end
			end
		end
		if not any then
			makeText(npcList, "팔 수 있는 물건이 없습니다.", UDim2.new(1, 0, 0, 24), UDim2.new(0, 0, 0, 0), { TextColor3 = C.textDim })
		end
	elseif npc.kind == "healer" then
		local row = npcRow(44)
		makeText(row, "치료 (무료) - HP/MP 전부 회복", UDim2.new(1, -90, 1, 0), UDim2.new(0, 10, 0, 0), { TextSize = 13 })
		rowButton(row, "받기", 60, 6).MouseButton1Click:Connect(function()
			npcServiceRemote:FireServer(npc.id, "heal")
		end)

		local row2 = npcRow(52)
		makeText(row2, "정화 (레벨 x 400 금전) - 협의 +20\n협의가 0보다 낮은 사도일 때만 받을 수 있습니다.", UDim2.new(1, -90, 1, 0), UDim2.new(0, 10, 0, 0), {
			TextSize = 12, TextWrapped = true,
		})
		rowButton(row2, "받기", 60, 6).MouseButton1Click:Connect(function()
			npcServiceRemote:FireServer(npc.id, "purify")
		end)
	elseif npc.kind == "master" then
		-- 장문인: 문파 소개 / 점령 현황 / 가호 / 점령전 안내
		local HQ = WorldConfig.hq
		local st = ReplicatedStorage:FindFirstChild("HqState")
		local owner = st and st:GetAttribute(npc.hq .. "_owner") or ""
		local untilT = st and st:GetAttribute(npc.hq .. "_until") or 0
		local loreRow = npcRow(50)
		makeText(loreRow, npc.lore or "", UDim2.new(1, -16, 1, 0), UDim2.new(0, 8, 0, 0), {
			TextSize = 12, TextWrapped = true, TextColor3 = C.gold,
		})
		-- 문파 비전: 시련 받기 → 지역 몬스터 처치 → 전수 → 장착 (아무 장문인 앞에서나 바꿔 끼기)
		-- (HUD는 최상위 지역 변수가 한도(200)에 가까워 여기서 불러온다)
		local SectArts = require(ReplicatedStorage:WaitForChild("SectArts"))
		local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
		local artRemote = remotes:FindFirstChild("SectArt")
		local function artAction(sect, action)
			if artRemote then
				artRemote:FireServer(sect, action)
			end
		end
		local arts = type(lastState.arts) == "table" and lastState.arts or {}
		local learned = type(arts.learned) == "table" and arts.learned or {}
		local equipped = type(arts.equipped) == "table" and arts.equipped or {}
		local trial = type(arts.trial) == "table" and arts.trial or nil
		local slots = SectArts.slots(lastState.level)
		local art = SectArts.bySect[npc.hq]
		if art then
			local artRow = npcRow(74)
			local status, btnText, action
			if learned[art.sect] then
				if table.find(equipped, art.sect) then
					status, btnText, action = "전수받음 · 장착 중", "해제", "unequip"
				else
					status, btnText, action = "전수받음", "장착", "equip"
				end
			elseif trial and trial.sect == art.sect then
				if (trial.n or 0) >= art.trial.count then
					status, btnText, action = "시련 완료!", "전수", "learn"
				else
					status = string.format("시련 중 %d / %d", trial.n or 0, art.trial.count)
				end
			elseif (lastState.level or 1) < art.level then
				status = string.format("Lv.%d부터 시련을 받을 수 있다", art.level)
			else
				status, btnText, action = (trial and "다른 문파 시련 중 (새로 받으면 그 시련은 사라짐)" or "시련을 받을 수 있다"), "시련", "trial"
			end
			local names = {}
			for _, id in ipairs(art.trial.monsters) do
				local d = MonsterData[id]
				table.insert(names, d and d.name or id)
			end
			makeText(artRow, string.format("비전 「%s」 %s\n%s\n<font color=\"#A6927A\">시련: %s %d마리 · %s</font>", art.name, art.han, art.desc, table.concat(names, "·"), art.trial.count, status),
				UDim2.new(1, btnText and -84 or -14, 1, 0), UDim2.new(0, 8, 0, 0), { TextSize = 12, TextWrapped = true, RichText = true, TextColor3 = C.text })
			if btnText then
				rowButton(artRow, btnText, 64, 8).MouseButton1Click:Connect(function()
					artAction(art.sect, action)
				end)
			end
		end
		-- 배운 비전 목록: 여기서도 장착·해제
		local learnedList = {}
		for _, a in ipairs(SectArts.list) do
			if learned[a.sect] then
				table.insert(learnedList, a)
			end
		end
		if #learnedList > 0 then
			makeText(npcList, string.format("배운 비전 %d/%d · 장착 %d/%d (Lv.20부터 3칸)", #learnedList, #SectArts.list, #equipped, slots), UDim2.new(1, -8, 0, 18), UDim2.new(0, 0, 0, 0), {
				TextSize = 12, TextColor3 = C.gold,
			})
			for _, a in ipairs(learnedList) do
				if a.sect ~= npc.hq then
					local on = table.find(equipped, a.sect) ~= nil
					local r = npcRow(34)
					makeText(r, string.format("%s%s — %s", on and "● " or "", a.name, a.desc), UDim2.new(1, -84, 1, 0), UDim2.new(0, 8, 0, 0), {
						TextSize = 12, TextWrapped = true, TextColor3 = on and C.gold or C.text,
					})
					rowButton(r, on and "해제" or "장착", 64, 8).MouseButton1Click:Connect(function()
						artAction(a.sect, on and "unequip" or "equip")
					end)
				end
			end
		end
		local ownerRow = npcRow(44)
		local ownerText
		if owner ~= "" then
			local left = untilT - os.time()
			ownerText = "점령 문파: [" .. owner .. "]" .. (left > 0 and string.format("\n보호 중 %d분 남음", math.ceil(left / 60)) or "\n지금 점령전 가능")
		else
			ownerText = "점령 문파 없음\n대전의 문파 신물을 차지해 보세요."
		end
		makeText(ownerRow, ownerText, UDim2.new(1, -16, 1, 0), UDim2.new(0, 8, 0, 0), { TextSize = 13, TextWrapped = true })
		local mine = lastState and lastState.clan and owner == lastState.clan
		local blessRow = npcRow(48)
		makeText(blessRow, string.format("가호 받기 (%d분)\n피해 +%d · 명중 +%d%% · 이동 +%d  —  %s", math.floor(HQ.blessDuration / 60), HQ.blessBuff.dmg, math.floor(HQ.blessBuff.hit * 100), HQ.blessBuff.speed,
			mine and "점령 문파원 무료" or (HQ.blessCost .. " 금전")), UDim2.new(1, -90, 1, 0), UDim2.new(0, 10, 0, 0), { TextSize = 12, TextWrapped = true })
		rowButton(blessRow, "받기", 60, 6).MouseButton1Click:Connect(function()
			local r = remotes:FindFirstChild("HqService")
			if r then
				r:FireServer(npc.hq, "bless")
			end
		end)
		-- 문파 신물 제작 (이 문파 비전을 전수받은 사람만)
		local sectList = CraftData.forShop("sect:" .. npc.hq)
		if #sectList > 0 then
			if learned[npc.hq] then
				craftRows(sectList)
			else
				makeText(npcList, "── 문파 신물 ──\n" .. (art and art.name or "비전") .. "을(를) 전수받으면 이 문파의 신물 무기·갑옷·투구를 만들 수 있습니다.", UDim2.new(1, -6, 0, 40), UDim2.new(0, 0, 0, 0), {
					TextSize = 12, TextWrapped = true, TextColor3 = C.gold,
				})
			end
		end
		makeText(npcList, string.format("점령전: 문파에 속한 무인이 대전의 문파 신물을 %d초 동안 누르고 버티면 본거지를 차지합니다. 버티는 동안 피해를 받으면 실패하고, 점령 뒤 %d분 동안은 빼앗을 수 없습니다.\n\n점령하면: 정문에 문파 깃발 · 영토(정문·사냥터 주변)에서 경험치·금전 +%d%% · 주문서 없이 무료 순간이동 · %d분마다 녹봉 %d 금전(가끔 주문서) · 가호 무료.",
			HQ.captureHold, math.floor(HQ.protectSeconds / 60), math.floor((HQ.huntBonus or 0.1) * 100 + 0.5), math.floor((HQ.incomeInterval or 600) / 60), HQ.incomeGold or 100), UDim2.new(1, -8, 0, 140), UDim2.new(0, 0, 0, 0), {
			TextWrapped = true, TextSize = 12, TextColor3 = C.textDim, TextYAlignment = Enum.TextYAlignment.Top,
		})
	elseif npc.kind == "martial" then
		-- 강호인 (구파일방·오대세가 무인): 대답을 고른다 → 비무 / 시비 / 부탁 / 그냥 지나간다
		local Wanderers = require(ReplicatedStorage:WaitForChild("Wanderers"))
		local MonsterData = require(ReplicatedStorage:WaitForChild("MonsterData"))
		local w = Wanderers.byId[npc.id]
		local act = remotes:FindFirstChild("WandererAct")
		local function send(action)
			if act then
				act:FireServer(npc.id, action)
			end
		end
		if w then
			local lv = lastState.level or 1
			local danger = lv + 2 < w.level and "  <font color=\"#FF7050\">(위험)</font>" or ""
			local r1 = npcRow(44)
			makeText(r1, string.format("「비무를 청합니다.」\n<font color=\"#A6927A\">예를 갖춘 대련 · 권장 Lv.%d%s · 이기면 강화부적 확률, 이 문파 비전 시련 +5</font>", w.level, danger),
				UDim2.new(1, -84, 1, 0), UDim2.new(0, 8, 0, 0), { TextSize = 12, TextWrapped = true, RichText = true })
			rowButton(r1, "비무", 64, 8).MouseButton1Click:Connect(function()
				send("duel")
			end)
			-- 부탁
			local q = type(lastState.wq) == "table" and lastState.wq or nil
			local done = type(lastState.wqDone) == "table" and lastState.wqDone[npc.id] or nil
			local md = MonsterData[w.quest.monster]
			local mname = md and md.name or w.quest.monster
			local r2 = npcRow(56)
			local text, btn, action
			if q and q.npc == npc.id then
				if (q.n or 0) >= w.quest.count then
					text, btn, action = string.format("「부탁하신 일, 마쳤습니다.」\n<font color=\"#A6927A\">%s %d/%d · 완료</font>", mname, q.n, w.quest.count), "보고", "claim"
				else
					text = string.format("「부탁하신 일은 하는 중입니다.」\n<font color=\"#A6927A\">%s %d/%d</font>", mname, q.n or 0, w.quest.count)
				end
			elseif done and os.time() < done + Wanderers.COOLDOWN then
				text = string.format("「또 도울 일은 없습니까?」\n<font color=\"#A6927A\">지금은 없다 (%d분 뒤)</font>", math.ceil((done + Wanderers.COOLDOWN - os.time()) / 60))
			else
				text, btn, action = string.format("「도울 일이 있소?」\n<font color=\"#A6927A\">%s</font>", w.quest.line), "부탁", "quest"
			end
			makeText(r2, text, UDim2.new(1, btn and -84 or -14, 1, 0), UDim2.new(0, 8, 0, 0), { TextSize = 12, TextWrapped = true, RichText = true })
			if btn then
				rowButton(r2, btn, 64, 8).MouseButton1Click:Connect(function()
					send(action)
				end)
			end
			local r3 = npcRow(40)
			makeText(r3, "「길을 비켜라. 거슬리는군.」\n<font color=\"#A6927A\">시비를 건다 · 화를 내며 덤빈다 (이기면 협의 -10)</font>", UDim2.new(1, -84, 1, 0), UDim2.new(0, 8, 0, 0), { TextSize = 12, TextWrapped = true, RichText = true })
			rowButton(r3, "시비", 64, 8).MouseButton1Click:Connect(function()
				send("provoke")
			end)
			local r4 = npcRow(30)
			makeText(r4, "「실례했습니다. 갈 길을 가지요.」", UDim2.new(1, -84, 1, 0), UDim2.new(0, 8, 0, 0), { TextSize = 12 })
			rowButton(r4, "떠난다", 64, 8).MouseButton1Click:Connect(function()
				npcPanel.Visible = false
				currentNpc = nil
			end)
		end
	elseif npc.kind == "trainer" then
		-- 무관 사범: 능력치 초기화
		local spent = 0
		local job = lastState.job and JobData.jobs[lastState.job]
		if job then
			for name, base in pairs(job.baseStats) do
				spent += math.max(0, (lastState.stats[name] or base) - base)
			end
		end
		local cost = 100 * lastState.level
		local row = npcRow(56)
		makeText(row, string.format("능력치 초기화 (%d 금전)\n찍은 포인트 %d점을 모두 돌려받습니다.", cost, spent), UDim2.new(1, -90, 1, 0), UDim2.new(0, 10, 0, 0), {
			TextSize = 12, TextWrapped = true,
		})
		rowButton(row, "받기", 60, 6).MouseButton1Click:Connect(function()
			npcServiceRemote:FireServer(npc.id, "reset")
		end)
		makeText(npcList, "레벨이 오를수록 비용이 늘어납니다. (레벨 × 100 금전)", UDim2.new(1, -8, 0, 30), UDim2.new(0, 0, 0, 0), {
			TextWrapped = true, TextSize = 12, TextColor3 = C.textDim,
		})
	elseif npc.kind == "guide" then
		-- 높이를 글에 맞춘다 (예전 220px 고정이라 뒤쪽 안내 다섯 줄이 잘려 안 보였다). 넘치면 목록이 스크롤된다
		-- (ScrollingFrame 안에서는 AutomaticSize가 창 높이에서 멈춰서 TextService로 직접 잰다)
		local tipText = table.concat(npc.tips or {}, "\n\n")
		local tipH = game:GetService("TextService"):GetTextSize(tipText, 13, Enum.Font.Gotham, Vector2.new(NPC_W - 30, 10000)).Y + 12
		makeText(npcList, tipText, UDim2.new(1, -8, 0, tipH), UDim2.new(0, 0, 0, 0), {
			TextWrapped = true, TextSize = 13, TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
end

tabBuy.MouseButton1Click:Connect(function()
	npcTab = "buy"
	rebuildNpc()
end)
tabSell.MouseButton1Click:Connect(function()
	npcTab = "sell"
	rebuildNpc()
end)
npcPanel.CraftTab.MouseButton1Click:Connect(function()
	npcTab = "craft"
	rebuildNpc()
end)

npcOpenRemote.OnClientEvent:Connect(function(npcId)
	currentNpc = npcById[npcId]
	npcTab = "buy"
	npcPanel.Visible = currentNpc ~= nil
	if currentNpc then
		rebuildNpc()
	end
end)

-- NPC에서 멀어지면 창을 닫는다
task.spawn(function()
	while true do
		task.wait(0.5)
		if npcPanel.Visible and currentNpc then
			local folder = workspace:FindFirstChild("NPCs")
			local model = folder and folder:FindFirstChild(currentNpc.id)
			local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
			if not (model and model.PrimaryPart and root) or (model.PrimaryPart.Position - root.Position).Magnitude > 24 then
				npcPanel.Visible = false
			end
		end
	end
end)

---------------------------------------------------------------------
-- 상태 수신 (보이는 창만 다시 그린다)
---------------------------------------------------------------------
local selectedScroll = nil
local lastEquipSignature = ""
local charDirty = true
local charSelectModal -- 아래에서 만든다

local function itemLabel(item)
	local text = item.name
	if item.enhance > 0 then
		text = "+" .. item.enhance .. " " .. text
	end
	return text
end

local function rebuildEquipment()
	local byUid = {}
	for _, it in ipairs(lastState.inventory) do
		byUid[it.uid] = it
	end

	for _, slotInfo in ipairs(ItemData.slots) do
		local ref = slotButtons[slotInfo.id]
		local uid = lastState.equipment[slotInfo.id]
		local item = uid and byUid[uid]
		ref.uid = item and uid or nil

		if item then
			local def = ItemData.items[item.id]
			drawItem(ref.button, def, item.enhance > 0 and ("+" .. item.enhance) or nil, 20, 10)
			ref.button.BackgroundColor3 = def.color and def.color:Lerp(C.slot, 0.55) or C.slot
			ref.stroke.Color = C.green
			ref.stroke.Thickness = 2
		else
			clearIcons(ref.button)
			ref.button.Text = ref.label
			ref.button.TextColor3 = C.textDim
			ref.button.TextStrokeTransparency = 1
			ref.button.BackgroundColor3 = C.slot
			ref.stroke.Color = C.edgeDim
			ref.stroke.Thickness = 1
		end
	end
end

local function refreshCharPanel()
	charDirty = false
	local state = lastState

	local jobDef = state.job and JobData.jobs[state.job]
	local title = string.format("Lv.%d  %s", state.level, jobDef and jobDef.name or "")
	if state.clan then
		title = title .. "  [" .. state.clan .. "]"
	end
	levelLabel.Text = title
	pointsLabel.Text = "남은 능력치 포인트: " .. state.statPoints

	local lw = state.lawful or 0
	-- 협의(俠義): 대협 / 협객 / 의인 / 범인 / 사도 / 마두
	if lw <= -100 then
		lawfulLabel.Text = "협의 -100 · 마두"
		lawfulLabel.TextColor3 = Color3.fromRGB(230, 60, 60)
	elseif lw < 0 then
		lawfulLabel.Text = "협의 " .. lw .. " · 사도"
		lawfulLabel.TextColor3 = Color3.fromRGB(196, 80, 70)
	elseif lw > 0 then
		lawfulLabel.Text = "협의 +" .. lw .. (lw >= 80 and " · 대협" or (lw >= 30 and " · 협객" or " · 의인"))
		lawfulLabel.TextColor3 = Color3.fromRGB(44, 98, 186)
	else
		lawfulLabel.Text = "협의 0 · 범인"
		lawfulLabel.TextColor3 = C.text
	end

	local canClan = jobDef ~= nil and jobDef.canCreateClan == true and state.clan == nil
	clanBox.Visible = canClan
	clanButton.Visible = canClan

	for _, name in ipairs(CombatRules.statNames) do
		local value = state.stats[name]
		local row = statRows[name]
		row.label.Text = string.format("%s  %d", CombatRules.statLabels[name], value)
		row.plus.Visible = state.statPoints > 0 and value < CombatRules.maxStat
	end
	derivedLabel.Text = string.format(
		"HP %d (장비 +%d)  MP %d  AC %d  명중 +%d%s\n공격 %s (평균 %d)  AC 방어 0~%d\n칭호 %s · %s",
		state.maxHp, state.bonusHp, state.maxMp,
		state.ac or 10, state.hitRate or 0,
		(state.critChance or 0) > 0 and string.format("  치명 %d%%", math.floor(state.critChance * 100 + 0.5)) or "",
		state.damageText, state.attack,
		math.floor(math.max(0, 10 - (state.ac or 10)) / (state.acDiv or 3)),
		state.title and ("〔" .. state.title .. "〕") or "없음", state.titleNext or ""
	)
	rebuildEquipment()
end

local rebuildInventory

local function onSlotClicked(item)
	if item.type == "scroll" then
		-- 강화 창(EnhanceUI)이 있으면 그 창을 연다
		local enhanceUi = script.Parent:FindFirstChild("EnhanceUI")
		local open = enhanceUi and enhanceUi:FindFirstChild("Open")
		if open then
			selectedScroll = nil
			Sfx.play2D("click")
			open:Fire(item.uid, lastState)
			return
		end
		if selectedScroll == item.uid then
			selectedScroll = nil
		else
			selectedScroll = item.uid
			addLog("강화할 무기를 누르세요.")
		end
		return
	end

	if item.type == "weapon" and selectedScroll then
		useScrollRemote:FireServer(selectedScroll, item.uid)
		selectedScroll = nil
		return
	end

	if selectedScroll then
		addLog("강화부적은 무기에만 사용할 수 있습니다.")
		selectedScroll = nil
		return
	end

	if item.type == "consumable" or item.type == "bundle" or item.type == "mountskin" then
		-- 보따리도 누르면 연다 (한 번씩, 6분마다) / 탈것 외형 변경권은 누르면 쓴다
		useItemRemote:FireServer(item.uid)
	elseif item.type == "mount" then
		-- 탈것: 이 탈것을 골라 타기 (타고 있는 것이면 내리기). Z 키는 마지막에 고른 탈것 (Mounts)
		local mr = remotes:FindFirstChild("MountToggle")
		if mr then
			mr:FireServer(item.uid)
		end
	elseif item.slot then
		equipRemote:FireServer(item.uid)
	end
end

-- 열린 창 위치를 LocalPlayer 속성으로 알린다 → 같은 자리의 다른 화면(의뢰 추적·현상수배 줄·보스 알림·미니맵)이 잠시 숨는다
--   PanelLeft: 캐릭터 창(왼쪽 위) / PanelRight: 인벤토리(오른쪽 위) / PanelCenter: 스킬·상점·대화 창(위쪽 가운데)
local function syncPanels()
	player:SetAttribute("PanelLeft", charPanel.Visible)
	player:SetAttribute("PanelRight", invPanel.Visible)
	player:SetAttribute("PanelCenter", skillPanel.Visible or npcPanel.Visible)
end
for _, p in ipairs({ charPanel, invPanel, skillPanel, npcPanel }) do
	p:GetPropertyChangedSignal("Visible"):Connect(syncPanels)
end
syncPanels()

-- 인벤토리 아이템 설명 (마우스를 올리면 커서 옆에 뜬다)
local itemTip = makeText(gui, "", UDim2.new(0, 220, 0, 0), UDim2.new(0, 0, 0, 0), {
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.05,
	TextWrapped = true,
	RichText = true,
	AutomaticSize = Enum.AutomaticSize.Y,
	TextYAlignment = Enum.TextYAlignment.Top,
	TextSize = 12,
	ZIndex = 50,
	Visible = false,
})
corner(itemTip, UDim.new(0, 6))
stroke(itemTip, C.edge, 1)
make("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingTop = UDim.new(0, 6), PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 6) }, itemTip)
local SLOT_NAMES = {}
for _, sl in ipairs(ItemData.slots) do
	SLOT_NAMES[sl.id] = sl.label
end
SLOT_NAMES.ring, SLOT_NAMES.bracelet = "반지", "팔찌"

local function itemTipText(item, def, equipped)
	local lines = { string.format('<b><font color="#F0C670">%s</font></b>%s', itemLabel(item), equipped and '  <font color="#82E696">[장착 중]</font>' or "") }
	if def.type == "weapon" then
		local job = def.job and JobData.jobs[def.job]
		table.insert(lines, string.format("무기 · %s 전용", job and job.name or "공용"))
		local sm = def.small or def.dice[1] * def.dice[2]
		table.insert(lines, string.format("공격 소형 1~%d · 대형 1~%d%s", sm, def.large or sm, (item.enhance or 0) > 0 and string.format(" +%d (강화)", item.enhance * ItemData.enhance.damagePerLevel) or ""))
		if (def.hit or 0) > 0 or (item.enhance or 0) >= 2 then
			table.insert(lines, string.format("명중 +%d", (def.hit or 0) + math.floor((item.enhance or 0) / 2)))
		end
		local _, glow = ItemData.weaponGlowTier(item.enhance or 0)
		if glow then
			table.insert(lines, "✦ 강화 빛: " .. glow.name)
		end
	elseif def.type == "equip" then
		local slotLine = SLOT_NAMES[def.slot] or "장비"
		if def.jobs then
			-- 보조 칸 물건은 쓸 수 있는 직업을 적는다 (방패: 검사·문주, 화살통: 궁수 …)
			local names = {}
			for _, jid in ipairs(JobData.order) do
				if def.jobs[jid] then
					table.insert(names, JobData.jobs[jid].name)
				end
			end
			slotLine ..= " · " .. table.concat(names, "·") .. " 전용"
		end
		table.insert(lines, slotLine)
		local addDef, addHp, addDmg = ItemData.enhanceBonus(def, item.enhance or 0)
		if def.def or addDef > 0 then
			table.insert(lines, string.format("AC -%d%s", def.def or 0, addDef > 0 and string.format(" (강화 -%d)", addDef) or ""))
		end
		local b = def.bonus or {}
		if (b.hp or 0) + addHp > 0 then
			table.insert(lines, string.format("최대 HP +%d", (b.hp or 0) + addHp))
		end
		if (b.dmg or 0) + addDmg > 0 then
			table.insert(lines, string.format("공격 +%d", (b.dmg or 0) + addDmg))
		end
	elseif def.type == "consumable" and def.use then
		local parts = {}
		if def.use.hp then
			table.insert(parts, "HP +" .. def.use.hp)
		end
		if def.use.mp then
			table.insert(parts, "MP +" .. def.use.mp)
		end
		if def.use.teleport then
			table.insert(parts, def.use.teleport == true and "순간이동" or "귀환")
		end
		table.insert(lines, "소모품 · " .. table.concat(parts, " · "))
	elseif def.type == "mount" then
		table.insert(lines, "탈것 · 누르면 이 탈것을 타고, Z 키는 마지막에 고른 탈것 · V 키: 외형 고르기")
		-- 기간제 외형이 있으면 남은 기간
		local skins = lastState and lastState.mountSkins
		if type(skins) == "table" then
			local now = workspace:GetServerTimeNow()
			for skin, t in pairs(skins) do
				local left = (tonumber(t) or 0) - now
				if left > 0 then
					table.insert(lines, string.format('<font color="#C8AAE6">외형 %s%s · %d일 %d시간 남음</font>', ItemData.mountSkinName[skin] or skin, (lastState.mountLook == skin and not lastState.mountLookOff) and " (적용 중)" or "", left // 86400, (left % 86400) // 3600))
				end
			end
		end
	elseif def.type == "mountskin" then
		table.insert(lines, string.format("탈것 외형 변경권 · 누르면 %d일 동안 탈것이 %s 모습 (빠르기는 그대로)", def.days, ItemData.mountSkinName[def.skin] or def.skin))
		table.insert(lines, "같은 외형을 또 쓰면 기간이 늘어난다 · 쓴 외형은 V 키로 골라 탄다 · 팔 수 없음")
	elseif def.type == "bundle" then
		local left = math.ceil((item.nextOpen or 0) - workspace:GetServerTimeNow())
		table.insert(lines, string.format("보따리 · 남은 개봉 %d/10 · 누르면 연다", item.uses or 10))
		table.insert(lines, left > 0 and string.format('<font color="#E8A060">다음 개봉까지 %d분 %d초</font>', left // 60, left % 60) or '<font color="#82E696">지금 열 수 있음</font>')
	elseif def.type == "material" then
		table.insert(lines, (def.rare and "귀한 " or "") .. "제작 재료 · 대장간·갑주점 「제작」에서 쓴다")
	end
	if def.crafted then
		table.insert(lines, '<font color="#E8C86A">제작 전용 장비</font>')
	end
	-- 문파 신물: 세트 효과 (같은 문파 무기·갑옷·투구 셋)
	local set = def.sect and require(ReplicatedStorage:WaitForChild("SectArts")).sets[def.sect]
	if set then
		local n = lastState and type(lastState.sectPieces) == "table" and lastState.sectPieces[def.sect] or 0
		local on = n >= 3
		table.insert(lines, string.format('<font color="%s">세트 (%d/3) 「%s」 %s</font>', on and "#82E696" or "#8C8070", math.min(n, 3), set.name, set.han))
		table.insert(lines, string.format('<font color="%s">  %s</font>', on and "#B8F0C0" or "#8C8070", set.desc))
	end
	if def.level then
		table.insert(lines, "착용 Lv." .. def.level .. " 이상")
	end
	if def.desc then
		table.insert(lines, '<font color="#A69274">' .. def.desc .. "</font>")
	end
	if def.price then
		table.insert(lines, string.format('<font color="#A69274">판매가 %d 금전</font>', math.floor(def.price * (def.type == "scroll" and 0.1 or 0.4))))
	end
	return table.concat(lines, "\n")
end

RunService.RenderStepped:Connect(function()
	if itemTip.Visible then
		local m = UserInputService:GetMouseLocation() -- GameUI는 IgnoreGuiInset이라 화면 좌표 그대로
		local screen = gui.AbsoluteSize
		local x = m.X + 16
		if x + itemTip.AbsoluteSize.X > screen.X - 4 then
			x = m.X - itemTip.AbsoluteSize.X - 12 -- 오른쪽 끝에서는 커서 왼쪽에
		end
		local y = math.min(m.Y + 12, screen.Y - itemTip.AbsoluteSize.Y - 4)
		itemTip.Position = UDim2.new(0, x, 0, y)
	end
end)

function rebuildInventory()
	for _, child in ipairs(grid:GetChildren()) do
		if child:IsA("TextButton") then
			child:Destroy()
		end
	end
	if not lastState then
		return
	end

	goldLabel.Text = "금전: " .. lastState.gold

	local equippedSet = {}
	for _, uid in pairs(lastState.equipment) do
		equippedSet[uid] = true
	end

	-- 보기 좋게 정렬: 무기 → 방어구·장신구 → 물약·음식·약초 → 주문서 → (맨 뒤) 장착 중, 같은 종류는 강화 높은 순·이름 순
	-- 장착 중인 것은 캐릭터 창에도 보이니 뒤로: 시작 장비 열세 개가 앞을 차지해 새로 주운 물건이 밀려나지 않게
	local TYPE_ORDER = { weapon = 1, equip = 2, consumable = 3, scroll = 4 }
	local sorted = table.clone(lastState.inventory)
	table.sort(sorted, function(a, b)
		local ea, eb = equippedSet[a.uid] == true, equippedSet[b.uid] == true
		if ea ~= eb then
			return eb
		end
		local da, db = ItemData.items[a.id], ItemData.items[b.id]
		local ta, tb = TYPE_ORDER[da and da.type] or 9, TYPE_ORDER[db and db.type] or 9
		if ta ~= tb then
			return ta < tb
		end
		if (a.enhance or 0) ~= (b.enhance or 0) then
			return (a.enhance or 0) > (b.enhance or 0)
		end
		if a.name ~= b.name then
			return a.name < b.name
		end
		return a.uid < b.uid
	end)

	for i, item in ipairs(sorted) do
		local def = ItemData.items[item.id]
		local equipped = equippedSet[item.uid] == true
		local selected = item.uid == selectedScroll

		local caption = itemLabel(item)
		if item.count then
			caption = caption .. " x" .. item.count
		elseif item.type == "bundle" then
			caption = caption .. " " .. (item.uses or 10) .. "/10"
		end

		local slot = make("TextButton", {
			LayoutOrder = i,
			BackgroundColor3 = def.color and def.color:Lerp(C.slot, 0.6) or C.slot,
			BorderSizePixel = 0,
			Text = "",
			AutoButtonColor = true,
		}, grid)
		corner(slot, UDim.new(0, 4))
		stroke(slot, equipped and C.green or (selected and C.gold or C.edgeDim), (equipped or selected) and 2 or 1)
		drawItem(slot, def, caption, 22, 10)

		slot.MouseButton1Click:Connect(function()
			itemTip.Visible = false
			onSlotClicked(item)
			if invPanel.Visible then
				rebuildInventory()
			end
		end)
		if not isMobile then
			slot.MouseEnter:Connect(function()
				itemTip.Text = itemTipText(item, def, equipped)
				itemTip.Visible = true
			end)
			slot.MouseLeave:Connect(function()
				itemTip.Visible = false
			end)
		end
	end
end

stateRemote.OnClientEvent:Connect(function(state)
	lastState = state
	pvpOn = state.pvp
	attackRange = state.attackRange or 8
	currentJob = state.job and JobData.jobs[state.job] or nil
	charSelectModal.Visible = false

	-- 항상 보이는 부분 (경험치 바, 버튼, 단축창)
	local ratio = math.clamp(state.exp / state.expNext, 0, 1)
	expFill.Size = UDim2.new(ratio, 0, 1, 0)
	expText.Text = string.format("Lv.%d   %.2f%%", state.level, ratio * 100)
	setPkVisual(pvpOn)
	refreshHotbar()
	player:SetAttribute("StatPoints", state.statPoints or 0) -- 캐릭터 버튼의 남은 포인트 표시 (아래 StatBadge)

	-- 선택해 둔 주문서가 사라졌으면 선택 해제
	if selectedScroll then
		local found = false
		for _, it in ipairs(state.inventory) do
			if it.uid == selectedScroll then
				found = true
				break
			end
		end
		if not found then
			selectedScroll = nil
		end
	end

	-- 열려 있는 창만 다시 그린다 (닫힌 창은 열 때 그린다)
	if charPanel.Visible then
		refreshCharPanel()
	else
		charDirty = true
	end
	if invPanel.Visible then
		rebuildInventory()
	end
	if skillPanel.Visible then
		rebuildSkills()
	end
	if npcPanel.Visible then
		rebuildNpc()
	end

	-- 장비가 바뀌면 내 캐릭터 미리보기를 다시 만든다 (서버가 외형을 붙일 시간을 잠깐 준다)
	local parts = {}
	for _, slotInfo in ipairs(ItemData.slots) do
		table.insert(parts, slotInfo.id .. ":" .. tostring(state.equipment[slotInfo.id] or 0))
	end
	local signature = table.concat(parts, ";")
	if signature ~= lastEquipSignature then
		lastEquipSignature = signature
		if charPanel.Visible then
			task.delay(0.4, refreshPreview)
		end
	end
end)

-- MP / 버프 (서버가 값이 바뀔 때만 보낸다. 버프 남은 시간은 여기서 직접 센다)
local buffs = {} -- { name, endAt, icon, dur }
local lastBuffText = ""

vitalsRemote.OnClientEvent:Connect(function(mp, maxMp, buffList)
	mpFill.Size = UDim2.new(1, 0, math.clamp(mp / math.max(maxMp, 1), 0, 1), 0)
	mpText.Text = string.format("%d/%d", mp, maxMp)
	player:SetAttribute("MpPct", mp / math.max(maxMp, 1) * 100) -- 자동 마나 물약이 본다

	buffs = {}
	local now = os.clock()
	for _, b in ipairs(buffList) do
		table.insert(buffs, { name = b.name, endAt = now + b.left, icon = b.icon, dur = b.dur })
	end
end)

---------------------------------------------------------------------
-- 열기/닫기, 버튼
---------------------------------------------------------------------
local function toggleInventory()
	invPanel.Visible = not invPanel.Visible
	itemTip.Visible = false
	Sfx.play2D("click")
	if invPanel.Visible then
		rebuildInventory()
	else
		selectedScroll = nil
	end
end

local function toggleCharacter()
	charPanel.Visible = not charPanel.Visible
	Sfx.play2D("click")
	if charPanel.Visible then
		if lastState and charDirty then
			refreshCharPanel()
		end
		refreshPreview()
	end
end

local function toggleSkills()
	skillPanel.Visible = not skillPanel.Visible
	Sfx.play2D("click")
	pendingEntry = nil
	updateSkillHint()
	if skillPanel.Visible then
		rebuildSkills()
	end
end

invButton.MouseButton1Click:Connect(toggleInventory)
charButton.MouseButton1Click:Connect(toggleCharacter)
skillButton.MouseButton1Click:Connect(toggleSkills)
pvpButton.MouseButton1Click:Connect(function()
	pvpRemote:FireServer()
end)
updateSkillHint()

---------------------------------------------------------------------
-- 캐릭터 선택 화면 (슬롯 5개)
---------------------------------------------------------------------
charSelectModal = make("Frame", {
	Size = UDim2.new(1, 0, 1, 0),
	BackgroundColor3 = Color3.fromRGB(10, 7, 5),
	BackgroundTransparency = 0,
	BorderSizePixel = 0,
	Visible = true,
	Active = true,
	ZIndex = 50, -- 하단 바·창들 위에 덮어 클릭이 새지 않게
}, gui)

local selBox = make("Frame", {
	Size = UDim2.new(0, 650, 0, 430),
	Position = UDim2.new(0.5, 0, 0.5, 0),
	AnchorPoint = Vector2.new(0.5, 0.5),
	BackgroundColor3 = C.panel,
	BorderSizePixel = 0,
}, charSelectModal)
corner(selBox, UDim.new(0, 18))
stroke(selBox, C.edge, 4)
shine(selBox)
do
	local scale = make("UIScale", {}, selBox)
	-- 위쪽 Roblox 상단 바(메뉴 버튼)를 피해서 그 아래 남은 높이에 맞춘다. 공간이 좁으면(폰) 위의 "武林" 제목은 숨긴다
	local GuiService = game:GetService("GuiService")
	local function update()
		local top = math.max(GuiService.TopbarInset.Height, 0)
		local roomY = gui.AbsoluteSize.Y - top
		local cramped = roomY < 520
		local s = math.min((gui.AbsoluteSize.X - 20) / 650, (roomY - (cramped and 24 or 90)) / 430)
		scale.Scale = math.clamp(s, 0.4, 1)
		selBox.Position = UDim2.new(0.5, 0, 0.5, top / 2 + (cramped and 0 or 33))
		selBox:SetAttribute("Cramped", cramped)
	end
	update()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(update)
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(update)
end

-- 배경: 낙양성 위를 천천히 도는 카메라 + 가장자리가 어두운 비네트 (세계가 비쳐 보인다)
-- 선택 화면이 떠 있는 동안 하단 바·퀘스트창·지도는 숨긴다 (닫히면 숨겼던 것만 되돌린다)
local hudHidden = {}
local function hideHud(on)
	if on then
		for _, c in ipairs(gui:GetChildren()) do
			if c:IsA("GuiObject") and c ~= charSelectModal and c.Visible then
				c.Visible = false
				hudHidden[c] = true
			end
		end
	else
		for c in pairs(hudHidden) do
			c.Visible = true
		end
		table.clear(hudHidden)
	end
	for _, n in ipairs({ "QuestUI", "WorldMapUI" }) do
		local g = playerGui:FindFirstChild(n)
		if g and g:IsA("ScreenGui") then
			g.Enabled = not on
		end
	end
end
make("UIGradient", {
	Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.05),
		NumberSequenceKeypoint.new(0.28, 0.62),
		NumberSequenceKeypoint.new(0.72, 0.62),
		NumberSequenceKeypoint.new(1, 0.05),
	}),
}, charSelectModal)
do
	local side = make("Frame", {
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 7, 5),
		BorderSizePixel = 0,
		ZIndex = 0,
		Active = false,
	}, charSelectModal)
	make("UIGradient", {
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.3, 1),
			NumberSequenceKeypoint.new(0.7, 1),
			NumberSequenceKeypoint.new(1, 0.1),
		}),
	}, side)
	-- 무협 제목
	local title = makeText(selBox, "武  林", UDim2.new(1, 0, 0, 44), UDim2.new(0, 0, 0, -66), {
		Font = Enum.Font.GothamBlack, TextSize = 40, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = C.outline, TextStrokeTransparency = 0.2,
	})
	make("UIGradient", { Color = METAL, Rotation = 90 }, title)
	local sub = makeText(selBox, "강호에 발을 들이다", UDim2.new(1, 0, 0, 18), UDim2.new(0, 0, 0, -24), {
		TextSize = 14, TextColor3 = C.text, TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = C.outline, TextStrokeTransparency = 0.4,
	})
	-- 폰처럼 세로 공간이 좁으면 창 위의 제목은 숨긴다 (상단 바와 겹치지 않게)
	local function applyCramped()
		local cramped = selBox:GetAttribute("Cramped") == true
		title.Visible, sub.Visible = not cramped, not cramped
	end
	applyCramped()
	selBox:GetAttributeChangedSignal("Cramped"):Connect(applyCramped)
	-- 시네마틱 카메라 (캐릭터가 없는 동안)
	local FOCUS = Vector3.new(-38, 12, 2)
	local cineConn
	local function startCine()
		if cineConn then
			return
		end
		task.spawn(function()
			pcall(function()
				player:RequestStreamAroundAsync(FOCUS, 8)
			end)
		end)
		hideHud(true)
		local cam = workspace.CurrentCamera
		local t0 = os.clock()
		cineConn = RunService.RenderStepped:Connect(function()
			cam.CameraType = Enum.CameraType.Scriptable
			local a = math.rad(40) + (os.clock() - t0) * 0.03
			local pos = FOCUS + Vector3.new(math.cos(a) * 150, 60, math.sin(a) * 150)
			cam.CFrame = CFrame.lookAt(pos, FOCUS - Vector3.new(0, 6, 0))
			cam.FieldOfView = 55
		end)
	end
	local function stopCine()
		if cineConn then
			cineConn:Disconnect()
			cineConn = nil
			hideHud(false)
			local cam = workspace.CurrentCamera
			cam.CameraType = Enum.CameraType.Custom
			cam.FieldOfView = 70
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				cam.CameraSubject = hum
			end
			-- 카메라를 캐릭터 등 뒤로: 소개 화면의 도는 카메라 각도가 남으면 캐릭터 앞(첫 의뢰 NPC 반대쪽)을 보게 된다
			task.spawn(function()
				local char = player.Character or player.CharacterAdded:Wait()
				local root = char:WaitForChild("HumanoidRootPart", 5)
				if root and cam.CameraType == Enum.CameraType.Custom then
					local look = root.CFrame.LookVector * Vector3.new(1, 0, 1)
					cam.CFrame = CFrame.lookAt(root.Position - look.Unit * 14 + Vector3.new(0, 6, 0), root.Position + Vector3.new(0, 2, 0))
				end
			end)
		end
	end
	charSelectModal:GetPropertyChangedSignal("Visible"):Connect(function()
		if charSelectModal.Visible then
			startCine()
		else
			stopCine()
		end
	end)
	if charSelectModal.Visible then
		startCine()
	end
end
dropShadow(selBox)
ornaments(selBox)
local selTitle = makeText(selBox, "캐릭터 선택", UDim2.new(1, 0, 0, 38), UDim2.new(0, 0, 0, 8), {
	Font = Enum.Font.GothamBold, TextSize = 26, TextColor3 = C.gold, TextXAlignment = Enum.TextXAlignment.Center,
	TextStrokeColor3 = C.outline, TextStrokeTransparency = 0.3,
})
for _, side in ipairs({ -1, 1 }) do
	local line = make("Frame", {
		Size = UDim2.new(0.3, 0, 0, 2),
		Position = UDim2.new(0.5, side * 150, 0, 27),
		AnchorPoint = Vector2.new(side == -1 and 1 or 0, 0.5),
		BackgroundColor3 = C.edge,
		BorderSizePixel = 0,
	}, selBox)
	make("UIGradient", { Color = METAL, Transparency = NumberSequence.new(side == -1 and 1 or 0, side == -1 and 0 or 1) }, line)
end

local listView = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1 }, selBox)
local jobView = make("Frame", { Size = UDim2.new(1, 0, 1, 0), BackgroundTransparency = 1, Visible = false }, selBox)

local slotCards = {}
local createSlot = nil
local makeJobPortrait -- 아래에서 만든다 (슬롯 카드 초상화에도 쓴다)

local function showJobView(slot)
	createSlot = slot
	listView.Visible = false
	jobView.Visible = true
	selTitle.Text = "직업 선택 - 슬롯 " .. slot
end

for i = 1, 5 do
	local card = make("Frame", {
		Size = UDim2.new(0, 118, 0, 336),
		Position = UDim2.new(0, 14 + (i - 1) * 126, 0, 60),
		BackgroundColor3 = C.slot,
		BorderSizePixel = 0,
	}, listView)
	corner(card, UDim.new(0, 12))
	local cst = stroke(card, C.edgeDim, 2)
	make("UIGradient", { Color = METAL, Rotation = 90 }, cst)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(120, 104, 96)),
	}, card)
	if not isMobile then
		hoverGlow(card)
	end
	-- 직업 색 띠 (위쪽)
	local accent = make("Frame", {
		Size = UDim2.new(1, -16, 0, 3),
		Position = UDim2.new(0, 8, 0, 0),
		BackgroundColor3 = C.edgeDim,
		BorderSizePixel = 0,
	}, card)
	corner(accent, UDim.new(0, 2))

	makeText(card, "슬롯 " .. i, UDim2.new(1, 0, 0, 22), UDim2.new(0, 0, 0, 6), {
		TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = C.gold, TextSize = 14, Font = Enum.Font.GothamBold,
	})
	-- 초상화 자리: 어두운 감실 + 바닥 빛
	local holder = make("Frame", {
		Size = UDim2.new(1, -12, 0, 170),
		Position = UDim2.new(0, 6, 0, 30),
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, card)
	corner(holder, UDim.new(0, 10))
	stroke(holder, C.outline, 1)
	make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 18, 16)),
			ColorSequenceKeypoint.new(0.7, Color3.fromRGB(70, 46, 30)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 96, 44)),
		}),
	}, holder)
	local plus = makeText(holder, "+", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, -6), {
		TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold, TextSize = 64,
		TextColor3 = C.edgeDim, TextTransparency = 0.35,
	})
	local info = makeText(card, "", UDim2.new(1, -10, 0, 64), UDim2.new(0, 5, 0, 204), {
		TextXAlignment = Enum.TextXAlignment.Center, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top,
		TextSize = 13, RichText = true,
	})
	local startBtn = makeButton(card, "입  장", UDim2.new(1, -16, 0, 32), UDim2.new(0, 8, 0, 270))
	startBtn.TextSize = 16
	local deleteBtn = makeButton(card, "삭제", UDim2.new(1, -40, 0, 22), UDim2.new(0, 20, 0, 308))
	deleteBtn.TextSize = 11
	deleteBtn.BackgroundColor3 = C.slot
	local createBtn = makeButton(card, "+ 새 캐릭터", UDim2.new(1, -16, 0, 40), UDim2.new(0, 8, 0, 270))

	local confirmUntil = 0
	startBtn.MouseButton1Click:Connect(function()
		selTitle.Text = "불러오는 중..."
		charSelectRemote:FireServer(i)
	end)
	deleteBtn.MouseButton1Click:Connect(function()
		-- 실수 방지: 3초 안에 한 번 더 눌러야 삭제된다
		if os.clock() < confirmUntil then
			confirmUntil = 0
			deleteBtn.Text = "삭제"
			charDeleteRemote:FireServer(i)
		else
			confirmUntil = os.clock() + 3
			deleteBtn.Text = "정말 삭제?"
			task.delay(3, function()
				if os.clock() >= confirmUntil then
					deleteBtn.Text = "삭제"
				end
			end)
		end
	end)
	createBtn.MouseButton1Click:Connect(function()
		showJobView(i)
	end)

	slotCards[i] = { info = info, startBtn = startBtn, deleteBtn = deleteBtn, createBtn = createBtn, holder = holder, plus = plus, accent = accent }
end

charListRemote.OnClientEvent:Connect(function(list)
	lastState = nil
	currentJob = nil
	target, pickupTarget = nil, nil
	npcPanel.Visible = false
	for _, entry in ipairs(list) do
		local card = slotCards[entry.slot]
		if card.portrait then
			card.portrait:Destroy()
			card.portrait = nil
		end
		if entry.empty then
			card.info.Text = "비어 있음"
			card.info.TextColor3 = C.textDim
			card.plus.Visible = true
			card.accent.BackgroundColor3 = C.edgeDim
			card.startBtn.Visible, card.deleteBtn.Visible, card.createBtn.Visible = false, false, true
		else
			local job = JobData.jobs[entry.job]
			local style = Costumes.STYLE[entry.job]
			local text = string.format('<font size="17" color="#F0C670"><b>%s</b></font>\n<b>Lv.%d</b>  <font color="#A69274">%s</font>',
				job and job.name or "?", entry.level, job and job.role or "")
			if entry.clan then
				text = text .. "\n<font color=\"#5AC08C\">[" .. entry.clan .. "]</font>"
			end
			card.info.Text = text
			card.info.TextColor3 = C.text
			card.plus.Visible = false
			card.accent.BackgroundColor3 = style and style.trim or C.gold
			if makeJobPortrait then
				card.portrait = makeJobPortrait(card.holder, entry.job, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))
			end
			card.startBtn.Visible, card.deleteBtn.Visible, card.createBtn.Visible = true, true, false
		end
	end
	selTitle.Text = "캐릭터 선택"
	listView.Visible = true
	jobView.Visible = false
	charSelectModal.Visible = true
	hideHud(true)
end)

-- 직업 미리보기 캐릭터 (ReplicatedStorage.JobPreviews): 직업 옷을 입고 무기를 든 모습을 카드에 그린다.
-- 돌려주는 함수를 부르면 그 직업의 공격 동작을 한 번 재생한다.
local JobPreviews = ReplicatedStorage:WaitForChild("JobPreviews", 10)
makeJobPortrait = function(parent, jobId, size, position)
	local template = JobPreviews and JobPreviews:FindFirstChild(jobId)
	if not template then
		return nil
	end
	local vp = make("ViewportFrame", {
		Size = size,
		Position = position,
		BackgroundTransparency = 1,
		Ambient = Color3.fromRGB(190, 180, 170),
		LightColor = Color3.fromRGB(255, 245, 230),
		LightDirection = Vector3.new(-0.6, -1, 0.8),
	}, parent)
	local world = make("WorldModel", {}, vp)
	local rig = template:Clone()
	rig:PivotTo(CFrame.new())
	rig.Parent = world
	Costumes.apply(rig, jobId, rig)
	local cf, ext = rig:GetBoundingBox()
	local cam = make("Camera", { FieldOfView = 30 }, vp)
	local dir = Vector3.new(0.35, 0.12, -1).Unit -- 캐릭터 앞쪽 살짝 오른쪽 위에서
	local dist = math.max(ext.Y, ext.X) * 0.5 / math.tan(math.rad(15)) * 1.05 + ext.Z * 0.5
	cam.CFrame = CFrame.lookAt(cf.Position + dir * dist, cf.Position)
	vp.CurrentCamera = cam

	-- 직업 공격 모션 (ReplicatedStorage.Motions, 게임 안과 같은 동작)
	local motionKey = Motions.JOB_ATTACK[jobId]
	return vp, function()
		if motionKey then
			Motions.play(rig, motionKey)
		end
	end
end

-- 직업 선택 (새 캐릭터)
local selectedJob = nil
local jobPlayers = {} -- [jobId] = 공격 동작 재생 함수
-- 고른 직업은 공격 동작을 반복해서 보여준다
task.spawn(function()
	while true do
		task.wait(2.2)
		if jobView.Visible and charSelectModal.Visible and selectedJob and jobPlayers[selectedJob] then
			jobPlayers[selectedJob]()
		end
	end
end)
local jobCards = {}
local jobPanel = make("Frame", {
	Size = UDim2.new(1, -28, 0, 146),
	Position = UDim2.new(0, 14, 0, 226),
	BackgroundColor3 = C.inner,
	BackgroundTransparency = 0.2,
	BorderSizePixel = 0,
}, jobView)
corner(jobPanel, UDim.new(0, 10))
make("UIGradient", { Color = METAL, Rotation = 90 }, stroke(jobPanel, C.edgeDim, 1.5))
local bigHolder = make("Frame", {
	Size = UDim2.new(0, 130, 1, -12),
	Position = UDim2.new(0, 6, 0, 6),
	BackgroundColor3 = Color3.new(1, 1, 1),
	BorderSizePixel = 0,
	ClipsDescendants = true,
}, jobPanel)
corner(bigHolder, UDim.new(0, 8))
make("UIGradient", {
	Rotation = 90,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(24, 18, 16)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(70, 46, 30)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(160, 104, 48)),
	}),
}, bigHolder)
local bigHint = makeText(bigHolder, "?", UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0), {
	TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold, TextSize = 52, TextColor3 = C.edgeDim,
})
local bigPortrait = nil
local jobInfo = makeText(jobPanel, "직업을 눌러 설명을 확인하세요.", UDim2.new(1, -156, 1, -16), UDim2.new(0, 146, 0, 8), {
	TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, TextSize = 16, RichText = true, LineHeight = 1.15,
})
-- 큰 미리보기는 천천히 돈다
RunService.RenderStepped:Connect(function()
	if bigPortrait and bigPortrait.Parent and jobView.Visible and charSelectModal.Visible then
		local wm = bigPortrait:FindFirstChildOfClass("WorldModel")
		local rig = wm and wm:FindFirstChildOfClass("Model")
		if rig then
			rig:PivotTo(CFrame.Angles(0, os.clock() * 0.7, 0))
		end
	end
end)
local function esc(s)
	return (tostring(s or ""):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end
local confirmJob = makeButton(jobView, "이 직업으로 생성", UDim2.new(0, 170, 0, 36), UDim2.new(0.5, 10, 1, -50))
confirmJob.Visible = false
local backJob = makeButton(jobView, "뒤로", UDim2.new(0, 100, 0, 36), UDim2.new(0.5, -120, 1, -50))

for i, id in ipairs(JobData.order) do
	local job = JobData.jobs[id]
	local card = makeButton(jobView, "", UDim2.new(0, 116, 0, 160), UDim2.new(0, 14 + (i - 1) * 126, 0, 56))
	card.BackgroundColor3 = C.slot
	card.ClipsDescendants = true
	-- 직업 옷을 입고 무기를 든 캐릭터 (없으면 무기만)
	local portrait, playAttack = makeJobPortrait(card, id, UDim2.new(1, -8, 0, 108), UDim2.new(0, 4, 0, 2))
	if portrait then
		jobPlayers[id] = playAttack
		card.MouseEnter:Connect(playAttack)
	else
		local starter = ItemData.starterWeapons and ItemData.items[ItemData.starterWeapons[id]]
		makeWeaponIcon(card, starter, UDim2.new(1, -20, 0, 100), UDim2.new(0, 10, 0, 4))
	end
	makeText(card, job.name, UDim2.new(1, 0, 0, 26), UDim2.new(0, 0, 0, 108), {
		TextXAlignment = Enum.TextXAlignment.Center, Font = Enum.Font.GothamBold, TextSize = 20,
		TextColor3 = C.text, TextStrokeTransparency = 1,
	})
	makeText(card, job.role, UDim2.new(1, -6, 0, 18), UDim2.new(0, 3, 0, 136), {
		TextXAlignment = Enum.TextXAlignment.Center, TextSize = 12, TextColor3 = C.gold, TextScaled = true,
	})
	jobCards[id] = card
	card.MouseButton1Click:Connect(function()
		selectedJob = id
		for otherId, c in pairs(jobCards) do
			local st = c:FindFirstChildOfClass("UIStroke")
			st.Color = otherId == id and C.gold or C.outline
			st.Thickness = otherId == id and 4 or 2
			c.BackgroundColor3 = otherId == id and C.btnOn or C.slot -- 고른 직업은 호박색
		end
		if jobPlayers[id] then
			jobPlayers[id]() -- 고른 직업의 공격 동작
		end
		local names = {}
		for _, sk in ipairs(job.skills) do
			table.insert(names, esc(sk.name))
		end
		local lines = {
			string.format('<font size="20" color="#F0C670"><b>%s</b></font>  <font color="#A69274">%s</font>', esc(job.name), esc(job.role)),
			esc(job.desc),
			'<font color="#F0C670">스킬</font>  ' .. table.concat(names, '<font color="#705634"> · </font>'),
		}
		if job.canCreateClan then
			table.insert(lines, '<font color="#5AC08C">※ 문파를 만들 수 있는 유일한 직업 (대신 공격력이 약함)</font>')
		end
		jobInfo.Text = table.concat(lines, "\n")
		if bigPortrait then
			bigPortrait:Destroy()
		end
		bigPortrait = makeJobPortrait(bigHolder, id, UDim2.new(1, 0, 1, 0), UDim2.new(0, 0, 0, 0))
		bigHint.Visible = bigPortrait == nil
		confirmJob.Visible = true
	end)
end

backJob.MouseButton1Click:Connect(function()
	jobView.Visible = false
	listView.Visible = true
	selTitle.Text = "캐릭터 선택"
end)
confirmJob.MouseButton1Click:Connect(function()
	if selectedJob and createSlot then
		charCreateRemote:FireServer(createSlot, selectedJob)
	end
end)

stateRequestRemote:FireServer()

---------------------------------------------------------------------
-- 타겟팅 / 줍기 / 자동 공격
---------------------------------------------------------------------
local function targetAlive(model)
	if not model or not model.Parent then
		return false
	end
	local hum = model:FindFirstChildOfClass("Humanoid")
	return hum ~= nil and hum.Health > 0 and model.PrimaryPart ~= nil
end

mouse.Button1Down:Connect(function()
	if isMobile then
		return
	end
	local part = mouse.Target
	if not part then
		return
	end

	if part.Parent == groundFolder then
		pickupTarget = part
		target = nil
		return
	end

	local model = part:FindFirstAncestorOfClass("Model")
	if not model then
		return
	end

	if model.Parent == monstersFolder then
		target = model
		pickupTarget = nil
		huntMode = true -- PC도 잡은 뒤 근처 다음 몬스터로 이어 간다 (WASD로 움직이면 멈춤)
		return
	end

	local other = Players:GetPlayerFromCharacter(model)
	if other and other ~= player then
		if pvpOn then
			target = model
			pickupTarget = nil
		else
			addLog("플레이어를 공격하려면 '플레이어 공격' 버튼을 켜세요.")
		end
	end
end)

-- 모바일 탭 타겟팅: 탭한 위치에서 가장 가까운 몬스터/바닥 아이템/(공격 모드일 때) 플레이어를 고른다
local function tapPick(screenPos)
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local bestKind, bestObj, bestDist = nil, nil, 70

	local function consider(kind, obj, position)
		local v, onScreen = camera:WorldToViewportPoint(position)
		if onScreen and v.Z > 0 then
			local d = (Vector2.new(v.X, v.Y) - screenPos).Magnitude
			if d < bestDist then
				bestKind, bestObj, bestDist = kind, obj, d
			end
		end
	end

	for _, g in ipairs(groundFolder:GetChildren()) do
		if g:IsA("BasePart") then
			consider("ground", g, g.Position)
		end
	end
	for _, m in ipairs(monstersFolder:GetChildren()) do
		if targetAlive(m) then
			consider("target", m, m.PrimaryPart.Position)
		end
	end
	if pvpOn then
		for _, other in ipairs(Players:GetPlayers()) do
			if other ~= player and other.Character and targetAlive(other.Character) then
				consider("target", other.Character, other.Character.PrimaryPart.Position)
			end
		end
	end

	if bestKind == "ground" then
		pickupTarget = bestObj
		target = nil
	elseif bestKind == "target" then
		target = bestObj
		pickupTarget = nil
		huntMode = bestObj.Parent == monstersFolder
	end
end

UserInputService.TouchTapInWorld:Connect(function(position, processedByUI)
	if not processedByUI then
		tapPick(position)
	end
end)

if isMobile then
	chatButton.MouseButton1Click:Connect(function()
		chatBox.Visible = true
		chatBox:CaptureFocus()
	end)

	-- 공격 버튼: 가장 가까운 몬스터를 타겟으로 잡는다 (이미 타겟이 있으면 해제)
	-- 모양은 TouchButton 공용 (질주·보법·말 버튼과 같은 금테 칠기 원). 자동 공격 중이면 "중지"로 바뀐다
	local TouchButton = require(ReplicatedStorage:WaitForChild("TouchButton"))
	local attack = TouchButton.new({
		parent = gui, name = "AttackButton", size = 74, glyph = "攻", label = "공격", tint = TouchButton.TINT.attack,
		position = UDim2.new(1, -48, 1, -BAR_HEIGHT - 44),
	})
	local attackButton = attack.button
	local wasBusy = false
	RunService.Heartbeat:Connect(function()
		local busy = huntMode or (target and targetAlive(target)) or pickupTarget ~= nil
		attack.setVisible(not charSelectModal.Visible)
		if busy ~= wasBusy then
			wasBusy = busy
			attack.setText(busy and "止" or "攻", busy and "중지" or "공격")
			attack.setTint(busy and TouchButton.TINT.stop or TouchButton.TINT.attack)
			attack.setActive(busy)
		end
	end)
	attackButton.MouseButton1Click:Connect(function()
		if huntMode or target or pickupTarget then
			huntMode = false
			target = nil
			pickupTarget = nil
			return
		end
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if not root then
			return
		end
		local best, bestDist = nil, attackRange + 25
		for _, m in ipairs(monstersFolder:GetChildren()) do
			if targetAlive(m) then
				local d = (m.PrimaryPart.Position - root.Position).Magnitude
				if d < bestDist then
					best, bestDist = m, d
				end
			end
		end
		if best then
			target = best
			huntMode = true
		else
			addLog("근처에 몬스터가 없습니다.")
		end
	end)
end

local FKEYS = {
	[Enum.KeyCode.F1] = 1, [Enum.KeyCode.F2] = 2, [Enum.KeyCode.F3] = 3, [Enum.KeyCode.F4] = 4,
	[Enum.KeyCode.F5] = 5, [Enum.KeyCode.F6] = 6, [Enum.KeyCode.F7] = 7, [Enum.KeyCode.F8] = 8,
	[Enum.KeyCode.F9] = 9, [Enum.KeyCode.F10] = 10,
}

-- 창 단축키 (I 인벤토리 / C 캐릭터 / K 스킬)
-- I는 로블록스 기본 카메라의 확대 키(I/O)라서, 카메라가 먼저 키를 가져가면 창이 안 열릴 때가 있다.
-- ContextActionService에 카메라보다 높은 우선순위로 등록해서 우리가 먼저 받고, 카메라로는 넘기지 않는다(Sink).
-- (채팅 등 글자 입력 중에는 ContextActionService가 알아서 호출하지 않는다)
local ContextActionService = game:GetService("ContextActionService")
local PANEL_KEYS = {
	[Enum.KeyCode.I] = function() toggleInventory() end,
	[Enum.KeyCode.C] = function() toggleCharacter() end,
	[Enum.KeyCode.K] = function() toggleSkills() end,
}
ContextActionService:BindActionAtPriority("LC_PanelKeys", function(_, state, input)
	if state ~= Enum.UserInputState.Begin then
		return Enum.ContextActionResult.Sink
	end
	local f = PANEL_KEYS[input.KeyCode]
	if f and not charSelectModal.Visible then
		f()
	end
	return Enum.ContextActionResult.Sink
end, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.I, Enum.KeyCode.C, Enum.KeyCode.K)

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	local fIndex = FKEYS[input.KeyCode]
	if fIndex then
		useSlot(fIndex)
	elseif input.KeyCode == Enum.KeyCode.Return then
		task.defer(function()
			chatBox:CaptureFocus()
		end)
	elseif input.KeyCode == Enum.KeyCode.X then
		target = nil
		pickupTarget = nil
	end
end)

-- 자동 줍기: 가까이(5스터드) 지나가면 내 몫의 금전·아이템, 주인 없는(시간이 지난) 금전을 저절로 줍는다
task.spawn(function()
	local AUTO_RANGE = 5
	local sent = setmetatable({}, { __mode = "k" }) -- 같은 것을 거듭 요청하지 않게
	while true do
		task.wait(0.25)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")
		local folder = workspace:FindFirstChild("GroundItems")
		if folder and hum and root and hum.Health > 0 and lastState then
			local now = workspace:GetServerTimeNow()
			for _, part in ipairs(folder:GetChildren()) do
				if part:IsA("BasePart") and not sent[part] and (part.Position - root.Position).Magnitude <= AUTO_RANGE then
					local owner = part:GetAttribute("OwnerId")
					local mine = owner == player.UserId
					local free = not owner or now >= (part:GetAttribute("OwnerUntil") or 0)
					if mine or (free and part:GetAttribute("Kind") == "gold") then
						sent[part] = true
						pickupRemote:FireServer(part)
					end
				end
			end
		end
	end
end)

-- 자동 물약 (설정 창에서 켬): 체력이 정한 비율 아래로 떨어지면 체력 물약을 마신다 (2.5초에 한 번)
task.spawn(function()
	local lastDrink = 0
	local lastMana = 0
	while true do
		task.wait(0.3)
		local pct = player:GetAttribute("AutoPotion")
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if type(pct) == "number" and pct > 0 and hum and hum.Health > 0 and hum.MaxHealth > 0 and lastState then
			if hum.Health / hum.MaxHealth * 100 <= pct and os.clock() - lastDrink >= 2.5 then
				local found = false
				-- 상급 생기 물약이 있으면 그것부터 (없으면 생기 물약)
				for _, want in ipairs({ "potion_hp2", "potion_hp" }) do
					for _, it in ipairs(lastState.inventory) do
						if not found and it.id == want then
							lastDrink = os.clock()
							useItemRemote:FireServer(it.uid)
							found = true
						end
					end
				end
				-- 물약이 다 떨어졌으면 알려 준다 (30초에 한 번까지)
				if not found and os.clock() - lastDrink >= 30 then
					lastDrink = os.clock()
					addLog("생기 물약이 다 떨어졌습니다. 마을 잡화상에서 살 수 있습니다.")
				end
			end
		end
		-- 자동 마나 물약 (설정 창에서 켬): 내공이 정한 비율 아래면 마나 물약 (3초에 한 번, 없으면 조용히 넘어간다)
		-- 물약 재사용 대기는 체력·마나 물약이 함께 쓰므로, 체력이 위험할 때는 체력 물약 차례로 남겨 둔다
		local mpct = player:GetAttribute("AutoMana")
		local cur = player:GetAttribute("MpPct")
		if type(mpct) == "number" and mpct > 0 and type(cur) == "number" and cur <= mpct and hum and hum.Health > 0 and lastState
			and hum.Health / math.max(hum.MaxHealth, 1) * 100 > (type(pct) == "number" and pct or 0) + 10
			and os.clock() - lastMana >= 3 then
			for _, want in ipairs({ "potion_mp2", "potion_mp" }) do
				for _, it in ipairs(lastState.inventory) do
					if os.clock() - lastMana >= 3 and it.id == want then
						lastMana = os.clock()
						useItemRemote:FireServer(it.uid)
					end
				end
			end
		end
	end
end)

-- 접근 / 공격 / 줍기 (0.2초마다)
task.spawn(function()
	local lastSend = 0
	local approaching = false
	local tried = setmetatable({}, { __mode = "k" }) -- 사냥 모드에서 주우러 간 바닥 물건
	-- 직접 움직이는 중인지 (WASD·조이스틱). 자동 공격이 몬스터 쪽으로 끌어당겨 조작이 엉키지 않게 직접 움직이면 자동을 푼다
	-- 자동으로 걷게 할 때(MoveTo)는 이동 방향이 목표 쪽이고, 플레이어가 조작하면 그와 다른 쪽이 된다
	local autoGoal = nil -- 자동으로 걸어가는 목표 (없으면 제자리)
	local handTicks = 0
	local function steeringByHand(hum, root)
		local md = hum.MoveDirection
		if md.Magnitude < 0.5 then
			return false
		end
		if not autoGoal then
			return true
		end
		local to = (autoGoal - root.Position) * Vector3.new(1, 0, 1)
		if to.Magnitude < 1 then
			return false
		end
		return md.Unit:Dot(to.Unit) < 0.3
	end
	while true do
		task.wait(0.2)

		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")

		-- 두 번 연속(0.4초) 직접 조작이 보일 때만 푼다 (멈춘 직후 남은 움직임에 잘못 풀리지 않게)
		if hum and root and (target or huntMode or pickupTarget) and steeringByHand(hum, root) then
			handTicks += 1
			if handTicks >= 2 then
				target, pickupTarget, huntMode = nil, nil, false
				approaching = false
				handTicks = 0
			end
		else
			handTicks = 0
		end
		autoGoal = nil

		if target and Players:GetPlayerFromCharacter(target) and not pvpOn then
			target = nil
		end

		if hum and root and hum.Health > 0 and lastState then
			if pickupTarget then
				if not pickupTarget.Parent then
					pickupTarget = nil
				else
					local dist = (pickupTarget.Position - root.Position).Magnitude
					if dist > PICKUP_RANGE then
						hum:MoveTo(pickupTarget.Position)
						autoGoal = pickupTarget.Position
					else
						pickupRemote:FireServer(pickupTarget)
						pickupTarget = nil
					end
				end
			elseif target or huntMode then
				if target and not targetAlive(target) then
					target = nil
				end
				if not target and huntMode then
					-- 사냥 모드: 쓰러뜨렸으면 먼저 근처(15스터드)에 떨어진 것을 줍고,
					-- 그다음 근처 다음 몬스터 (없으면 사냥 모드 끝)
					local loot, lootDist = nil, 15
					local now = workspace:GetServerTimeNow()
					for _, g in ipairs(groundFolder:GetChildren()) do
						local owner = g:GetAttribute("OwnerId")
						local mineOrFree = owner == player.UserId or not owner or now >= (g:GetAttribute("OwnerUntil") or 0)
						if g:IsA("BasePart") and not tried[g] and mineOrFree then
							local d = (g.Position - root.Position).Magnitude
							if d < lootDist then
								loot, lootDist = g, d
							end
						end
					end
					if loot then
						tried[loot] = true -- 남의 물건이라 못 줍는 경우 다시 시도하지 않게
						pickupTarget = loot
						continue
					end
					local best, bestDist = nil, HUNT_RADIUS
					for _, m in ipairs(monstersFolder:GetChildren()) do
						if targetAlive(m) then
							local d = (m.PrimaryPart.Position - root.Position).Magnitude
							if d < bestDist then
								best, bestDist = m, d
							end
						end
					end
					target = best
					if not best then
						huntMode = false
					end
				end
				if not target then
					-- 노릴 것이 없다
				else
					local pos = target.PrimaryPart.Position
					local dist = (pos - root.Position).Magnitude
					if dist > 90 then
						target = nil -- 너무 멀어지면 자동 해제
					elseif dist > attackRange - 1 then
						hum:MoveTo(pos)
						autoGoal = pos
						approaching = true
					else
						-- 사거리에 들어오면 걷기를 멈춘다 (안 멈추면 몬스터 쪽으로 계속 파고들어 덜덜 떨린다)
						if approaching then
							approaching = false
							hum:MoveTo(root.Position)
						end
						if os.clock() - lastSend >= 0.9 then
							lastSend = os.clock()
							faceToward(pos)
							attackRemote:FireServer(target)
						end
					end
				end
			end
		end
	end
end)

---------------------------------------------------------------------
-- 0.1초마다: HP 구슬 / 타겟창 / 재사용 대기 / 버프 / 안전지대 (값이 바뀔 때만 UI 갱신)
---------------------------------------------------------------------
local shown = { hp = -1, maxHp = -1, safe = nil, targetHp = -1, targetModel = nil }

task.spawn(function()
	while true do
		task.wait(0.1)

		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")

		if hum then
			local hp, maxHp = math.ceil(hum.Health), hum.MaxHealth
			if hp ~= shown.hp or maxHp ~= shown.maxHp then
				shown.hp, shown.maxHp = hp, maxHp
				hpFill.Size = UDim2.new(1, 0, math.clamp(hum.Health / maxHp, 0, 1), 0)
				hpText.Text = string.format("%d/%d", hp, maxHp)
			end
		end

		local safe = root ~= nil and WorldConfig.isInSafeZone(root.Position)
		if safe ~= shown.safe then
			shown.safe = safe
			safeLabel.Visible = safe
		end

		if target and targetAlive(target) then
			local tHum = target:FindFirstChildOfClass("Humanoid")
			local tHp = math.ceil(tHum.Health)
			if shown.targetModel ~= target or shown.targetHp ~= tHp then
				shown.targetModel, shown.targetHp = target, tHp
				targetFrame.Visible = true
				targetName.Text = target.Name
				targetFill.Size = UDim2.new(math.clamp(tHum.Health / tHum.MaxHealth, 0, 1), 0, 1, 0)
				targetText.Text = string.format("%d / %d", tHp, tHum.MaxHealth)
			end
		elseif shown.targetModel ~= nil or targetFrame.Visible then
			shown.targetModel, shown.targetHp = nil, -1
			targetFrame.Visible = false
		end

		updateHotbarCooldowns()

		-- 버프 아이콘: 버프 목록이 바뀌면 칸을 다시 만들고, 남은 초·게이지는 매번 갱신
		local now = os.clock()
		local names = {}
		for _, b in ipairs(buffs) do
			if b.endAt - now > 0 then
				table.insert(names, b.name)
			end
		end
		local key = table.concat(names, "|")
		if key ~= lastBuffText then
			lastBuffText = key
			for _, ch in ipairs(buffLabel:GetChildren()) do
				if ch:IsA("Frame") then
					ch:Destroy()
				end
			end
			for i, b in ipairs(buffs) do
				if b.endAt - now > 0 then
					local chip = make("Frame", {
						Name = "Buff" .. i,
						LayoutOrder = i,
						Size = UDim2.new(0, 38, 0, 46),
						BackgroundColor3 = C.inner,
						BackgroundTransparency = 0.15,
					}, buffLabel)
					make("UICorner", { CornerRadius = UDim.new(0, 6) }, chip)
					make("UIStroke", { Color = C.edge, Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
					-- 남은 시간 게이지 (아래에서 위로 줄어든다)
					make("Frame", {
						Name = "Fill",
						AnchorPoint = Vector2.new(0, 1),
						Position = UDim2.new(0, 0, 1, 0),
						Size = UDim2.new(1, 0, 1, 0),
						BackgroundColor3 = C.jade,
						BackgroundTransparency = 0.35,
						BorderSizePixel = 0,
					}, chip)
					make("TextLabel", {
						Name = "Icon",
						Size = UDim2.new(1, 0, 0, 28),
						Position = UDim2.new(0, 0, 0, 2),
						BackgroundTransparency = 1,
						Font = Enum.Font.GothamBold,
						TextSize = 20,
						TextColor3 = C.gold,
						TextStrokeColor3 = C.outline,
						TextStrokeTransparency = 0.2,
						Text = b.icon or utf8.char(utf8.codepoint(b.name, 1)),
						ZIndex = 2,
					}, chip)
					make("TextLabel", {
						Name = "Left",
						Size = UDim2.new(1, 0, 0, 14),
						Position = UDim2.new(0, 0, 1, -16),
						BackgroundTransparency = 1,
						Font = Enum.Font.GothamBold,
						TextSize = 11,
						TextColor3 = C.text,
						TextStrokeColor3 = C.outline,
						TextStrokeTransparency = 0,
						Text = "",
						ZIndex = 2,
					}, chip)
					-- 마우스를 올리면 위에 버프 이름
					local tip = make("TextLabel", {
						Name = "Tip",
						AnchorPoint = Vector2.new(0.5, 1),
						Position = UDim2.new(0.5, 0, 0, -4),
						Size = UDim2.new(0, 0, 0, 22),
						AutomaticSize = Enum.AutomaticSize.X,
						BackgroundColor3 = C.panel,
						BackgroundTransparency = 0.1,
						Font = Enum.Font.GothamBold,
						TextSize = 13,
						TextColor3 = C.text,
						Text = "  " .. b.name .. "  ",
						Visible = false,
						ZIndex = 5,
					}, chip)
					make("UICorner", { CornerRadius = UDim.new(0, 4) }, tip)
					chip.MouseEnter:Connect(function()
						tip.Visible = true
					end)
					chip.MouseLeave:Connect(function()
						tip.Visible = false
					end)
				end
			end
		end
		for i, b in ipairs(buffs) do
			local chip = buffLabel:FindFirstChild("Buff" .. i)
			if chip then
				local left = math.max(0, b.endAt - now)
				local secs = math.ceil(left)
				chip.Left.Text = secs >= 60 and string.format("%d분", math.ceil(secs / 60)) or (secs .. "초")
				chip.Fill.Size = UDim2.new(1, 0, b.dur and math.clamp(left / b.dur, 0, 1) or 1, 0)
				-- 5초 남으면 깜빡여 곧 끝남을 알린다
				chip.Icon.TextTransparency = (left < 5 and math.floor(now * 4) % 2 == 0) and 0.6 or 0
			end
		end
	end
end)

