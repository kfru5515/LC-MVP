-- LocalScript | 위치: StarterPlayer > StarterPlayerScripts > SettingsUI
-- 설정 창 (O 키 또는 화면 왼쪽 위 ⚙ 버튼). 계정에 저장되어 모든 캐릭터·다음 접속에도 유지된다 (서버: GameServer SettingsSave).
--   강화 빛 보기   : 모두 / 내 것만 / 끄기  (다른 사람 무기·방어구·장신구의 강화 빛)
--   강화 빛 세기   : 보통 / 은은하게      (파티클 수·빛 밝기를 줄인다)
--   화면 흔들림    : 켜기 / 끄기          (CameraFx)
--   배경 음악      : 켜기 / 끄기          (Sfx.setBgmMuted, 효과음은 그대로)
--   피해 숫자      : 켜기 / 끄기          (머리 위에 뜨는 데미지 숫자, CombatFxClient가 LocalPlayer 속성 HideDmgPop을 본다)
--   자동 물약      : 끄기 / 30% / 50%     (체력이 이만큼 아래로 떨어지면 체력 물약을 저절로 마신다. HUD가 속성 AutoPotion을 본다)
--   초식 외침      : 모두 / 보스만 / 끄기 (스킬을 쓸 때 초식 이름을 외친다. SkillVoice가 속성 SkillVoice를 본다)
--   자동 마나 물약 : 끄기 / 20% / 40%     (내공(MP)이 이만큼 아래로 떨어지면 마나 물약을 마신다. HUD가 속성 AutoMana를 본다)
-- 강화 빛은 서버가 캐릭터의 EquipVisuals 폴더 안에 만든다. 여기서는 내 화면에서만 켜고 끄거나 줄인다.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Sfx = require(ReplicatedStorage:WaitForChild("Sfx"))
local CameraFx = require(ReplicatedStorage:WaitForChild("CameraFx"))

local player = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")
local saveRemote = remotes:WaitForChild("SettingsSave")
local stateRemote = remotes:WaitForChild("StateUpdate")

local isMobile = require(ReplicatedStorage:WaitForChild("Device")).isMobile

local DEFAULTS = { enhanceFx = "all", enhanceDim = false, shake = true, bgm = true, damageNumbers = true, autoPotion = 30, autoMana = 0, skillVoice = "all" } -- 자동 물약은 처음부터 켜 둔다 (처음 하는 사람이 물약을 잊고 쓰러지지 않게)
local settings = table.clone(DEFAULTS)
local loaded = false

---------------------------------------------------------------------
-- 강화 빛 적용 (내 화면에서만)
---------------------------------------------------------------------
local DIM = 0.4 -- 은은하게: 파티클 수·빛 밝기 배율

local function isEnhanceFx(d)
	local n = d.Name
	return n:sub(1, 7) == "Enhance"
end

local function applyTo(d, owner)
	if not isEnhanceFx(d) then
		return
	end
	local visible = settings.enhanceFx == "all" or (settings.enhanceFx == "mine" and owner == player)
	local mul = settings.enhanceDim and DIM or 1
	if d:IsA("ParticleEmitter") then
		local base = d:GetAttribute("BaseRate")
		if base == nil then
			base = d.Rate
			d:SetAttribute("BaseRate", base)
		end
		d.Rate = base * mul
		d.Enabled = visible
		if not visible then
			d:Clear()
		end
	elseif d:IsA("PointLight") then
		local base = d:GetAttribute("BaseBrightness")
		if base == nil then
			base = d.Brightness
			d:SetAttribute("BaseBrightness", base)
		end
		d.Brightness = base * mul
		d.Enabled = visible
	elseif d:IsA("Trail") then
		d.Enabled = visible
	end
end

local watched = {} -- [EquipVisuals 폴더] = 연결
local function watchFolder(folder, owner)
	if watched[folder] then
		return
	end
	for _, d in ipairs(folder:GetDescendants()) do
		applyTo(d, owner)
	end
	watched[folder] = folder.DescendantAdded:Connect(function(d)
		applyTo(d, owner)
	end)
	folder.AncestryChanged:Connect(function(_, parent)
		if not parent and watched[folder] then
			watched[folder]:Disconnect()
			watched[folder] = nil
		end
	end)
end

local function watchCharacter(char, owner)
	local f = char:FindFirstChild("EquipVisuals")
	if f then
		watchFolder(f, owner)
	end
	char.ChildAdded:Connect(function(c)
		if c.Name == "EquipVisuals" then
			watchFolder(c, owner)
		end
	end)
end

local function watchPlayer(p)
	if p.Character then
		watchCharacter(p.Character, p)
	end
	p.CharacterAdded:Connect(function(char)
		watchCharacter(char, p)
	end)
end
for _, p in ipairs(Players:GetPlayers()) do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

local function reapplyAll()
	for folder in pairs(watched) do
		local owner = Players:GetPlayerFromCharacter(folder.Parent)
		for _, d in ipairs(folder:GetDescendants()) do
			applyTo(d, owner)
		end
	end
end

local function applyAll()
	reapplyAll()
	CameraFx.setEnabled(settings.shake)
	Sfx.setBgmMuted(not settings.bgm)
	player:SetAttribute("HideDmgPop", not settings.damageNumbers)
	player:SetAttribute("AutoPotion", settings.autoPotion)
	player:SetAttribute("AutoMana", settings.autoMana)
	player:SetAttribute("SkillVoice", settings.skillVoice)
end

---------------------------------------------------------------------
-- 창
---------------------------------------------------------------------
local C = {
	panel = Color3.fromRGB(24, 18, 16),
	row = Color3.fromRGB(46, 34, 26),
	edge = Color3.fromRGB(206, 162, 84),
	gold = Color3.fromRGB(240, 198, 112),
	text = Color3.fromRGB(236, 224, 200),
	textDim = Color3.fromRGB(166, 146, 116),
	on = Color3.fromRGB(92, 70, 36),
	off = Color3.fromRGB(40, 32, 27),
}

local function make(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		o[k] = v
	end
	o.Parent = parent
	return o
end

local gui = make("ScreenGui", { Name = "SettingsUI", ResetOnSpawn = false, DisplayOrder = 7, IgnoreGuiInset = true }, player:WaitForChild("PlayerGui"))

-- 왼쪽 위 ⚙ 버튼 (Roblox 메뉴 버튼 오른쪽)
local gear = make("TextButton", {
	Size = UDim2.fromOffset(44, 44),
	Position = UDim2.fromOffset(isMobile and 180 or 216, 12),
	BackgroundColor3 = Color3.fromRGB(18, 14, 12),
	BackgroundTransparency = 0.25,
	Text = "⚙",
	Font = Enum.Font.GothamBold,
	TextSize = 22,
	TextColor3 = C.gold,
	AutoButtonColor = true,
}, gui)
make("UICorner", { CornerRadius = UDim.new(1, 0) }, gear)
do
	-- Roblox 상단 버튼(메뉴·채팅 등)이 차지한 자리 오른쪽에 붙인다. 기기·버튼 수마다 폭이 달라서 고정 좌표면 가려진다
	local GuiService = game:GetService("GuiService")
	local function place()
		local r = GuiService.TopbarInset
		local h = r.Height > 0 and r.Height or 58
		local size = math.clamp(h - 14, 36, 44)
		gear.Size = UDim2.fromOffset(size, size)
		gear.Position = UDim2.fromOffset(math.max(r.Min.X, 0) + 8, math.max(r.Min.Y, 0) + (h - size) / 2)
	end
	place()
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(place)
end

local W = isMobile and 380 or 440
local panel = make("Frame", {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(W, 470),
	BackgroundColor3 = C.panel,
	BackgroundTransparency = 0.04,
	Visible = false,
}, gui)
make("UICorner", { CornerRadius = UDim.new(0, 8) }, panel)
make("UIStroke", { Color = C.edge, Thickness = 2 }, panel)
make("TextLabel", {
	Size = UDim2.new(1, -60, 0, 40),
	Position = UDim2.fromOffset(18, 6),
	BackgroundTransparency = 1,
	Text = "⚙  설정",
	Font = Enum.Font.GothamBlack,
	TextSize = 21,
	TextColor3 = C.gold,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)
local closeBtn = make("TextButton", {
	Size = UDim2.fromOffset(32, 32),
	Position = UDim2.new(1, -40, 0, 8),
	BackgroundColor3 = C.row,
	Text = "X",
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextColor3 = C.text,
}, panel)
make("UICorner", { CornerRadius = UDim.new(0, 6) }, closeBtn)
make("TextLabel", {
	Size = UDim2.new(1, -36, 0, 18),
	Position = UDim2.new(0, 18, 1, -26),
	BackgroundTransparency = 1,
	Text = "설정은 계정에 저장되어 모든 캐릭터에 적용됩니다. (O 키)",
	Font = Enum.Font.Gotham,
	TextSize = 12,
	TextColor3 = C.textDim,
	TextXAlignment = Enum.TextXAlignment.Left,
}, panel)

local list = make("Frame", {
	Size = UDim2.new(1, -24, 1, -86),
	Position = UDim2.fromOffset(12, 52),
	BackgroundTransparency = 1,
}, panel)
make("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, list)

local refreshers = {}

local saveToken = 0
local function save()
	-- 여러 번 바꿔도 마지막 것만 0.6초 뒤에 한 번 보낸다
	saveToken += 1
	local my = saveToken
	task.delay(0.6, function()
		if my == saveToken then
			saveRemote:FireServer(settings)
		end
	end)
end

-- 한 줄: 이름 + 선택지 버튼들
local function addRow(order, label, key, options)
	local row = make("Frame", {
		Size = UDim2.new(1, 0, 0, 40),
		BackgroundColor3 = C.row,
		BackgroundTransparency = 0.2,
		LayoutOrder = order,
	}, list)
	make("UICorner", { CornerRadius = UDim.new(0, 6) }, row)
	make("TextLabel", {
		Size = UDim2.new(0.38, 0, 1, 0),
		Position = UDim2.fromOffset(12, 0),
		BackgroundTransparency = 1,
		Text = label,
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextColor3 = C.text,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)
	local holder = make("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Size = UDim2.new(0.6, -8, 0, 30),
		Position = UDim2.new(1, -6, 0.5, 0),
		BackgroundTransparency = 1,
	}, row)
	make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		Padding = UDim.new(0, 4),
	}, holder)
	local buttons = {}
	for i, opt in ipairs(options) do
		local b = make("TextButton", {
			Size = UDim2.new(1 / #options, -4, 1, 0),
			BackgroundColor3 = C.off,
			Text = opt[2],
			Font = Enum.Font.GothamBold,
			TextSize = 13,
			TextColor3 = C.textDim,
			LayoutOrder = i,
			AutoButtonColor = true,
		}, holder)
		make("UICorner", { CornerRadius = UDim.new(0, 5) }, b)
		local stroke = make("UIStroke", { Color = C.edge, Thickness = 1, Transparency = 1 }, b)
		buttons[i] = { b, stroke, opt[1] }
		b.Activated:Connect(function()
			Sfx.play2D("click")
			settings[key] = opt[1]
			applyAll()
			for _, f in ipairs(refreshers) do
				f()
			end
			save()
		end)
	end
	table.insert(refreshers, function()
		for _, t in ipairs(buttons) do
			local on = settings[key] == t[3]
			t[1].BackgroundColor3 = on and C.on or C.off
			t[1].TextColor3 = on and C.gold or C.textDim
			t[2].Transparency = on and 0.2 or 1
		end
	end)
end

addRow(1, "강화 빛 보기", "enhanceFx", { { "all", "모두" }, { "mine", "내 것만" }, { "off", "끄기" } })
addRow(2, "강화 빛 세기", "enhanceDim", { { false, "보통" }, { true, "은은하게" } })
addRow(3, "화면 흔들림", "shake", { { true, "켜기" }, { false, "끄기" } })
addRow(4, "배경 음악", "bgm", { { true, "켜기" }, { false, "끄기" } })
addRow(5, "피해 숫자", "damageNumbers", { { true, "켜기" }, { false, "끄기" } })
addRow(6, "자동 물약", "autoPotion", { { 0, "끄기" }, { 30, "체력 30%" }, { 50, "체력 50%" } })
addRow(7, "자동 마나 물약", "autoMana", { { 0, "끄기" }, { 20, "MP 20%" }, { 40, "MP 40%" } })
addRow(8, "초식 외침", "skillVoice", { { "all", "모두" }, { "boss", "보스만" }, { "off", "끄기" } })

-- 화면이 낮으면(폰) Roblox 상단 바 아래 남은 높이에 맞춰 창을 줄인다
do
	local GuiService = game:GetService("GuiService")
	local scale = make("UIScale", {}, panel)
	local function fit()
		local top = math.max(GuiService.TopbarInset.Height, 0)
		local room = gui.AbsoluteSize.Y - top - 12
		scale.Scale = math.clamp(room / 470, 0.5, 1)
		panel.Position = UDim2.new(0.5, 0, 0.5, top / 2)
	end
	fit()
	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
	GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(fit)
end

local function refreshButtons()
	for _, f in ipairs(refreshers) do
		f()
	end
end
refreshButtons()

local function setOpen(on)
	panel.Visible = on
	if on then
		refreshButtons()
	end
end
gear.Activated:Connect(function()
	Sfx.play2D("click")
	setOpen(not panel.Visible)
end)
closeBtn.Activated:Connect(function()
	Sfx.play2D("click")
	setOpen(false)
end)
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.O then
		setOpen(not panel.Visible)
	elseif input.KeyCode == Enum.KeyCode.Escape and panel.Visible then
		setOpen(false)
	end
end)

-- 서버가 보내는 상태에 저장된 설정이 실려 온다 (처음 한 번 받아 적용)
stateRemote.OnClientEvent:Connect(function(state)
	if loaded or type(state) ~= "table" then
		return
	end
	loaded = true
	if type(state.settings) == "table" then
		for k, v in pairs(state.settings) do
			if DEFAULTS[k] ~= nil and type(v) == type(DEFAULTS[k]) then
				settings[k] = v
			end
		end
	end
	applyAll()
	refreshButtons()
end)
